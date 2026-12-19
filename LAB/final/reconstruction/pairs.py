"""从 π⁰ 事例的 PS + ECAL 沉积重建两个候选光子簇。"""
import numpy as np
from scipy.ndimage import generate_binary_structure, label, maximum_filter

from reconstruction.clusters import MEV_PER_GEV, position_harmonics, window_masks


PAIR_STATUS = {"no_two_seeds": 0, "nonpositive_calibrated_energy": 2, "reconstructed": 3}


def two_showers(cells, geom, a, b):
    """在单个 π⁰ 事例中寻找两个分开的局部极大值，各自建立能量窗口。

    cells [C] 是本事例的逐格沉积（MeV），按原格号顺序还原成 [L, L] 方阵，C = L²。
    成功时返回两簇的刻度能量 [2]、原始质心 [2, 2]（行是簇，列是 x、y）及种子格号 [2]。
    """
    side = geom["cells_per_side"]
    grid = cells.reshape(side, side)
    x, y = geom["xx"], geom["yy"]
    # 局部极大值至少要比较相邻八格，即使配置选择只读取种子格本身
    neighbors = generate_binary_structure(grid.ndim, grid.ndim)
    window_width = max(neighbors.shape[0], 2 * geom["window_radius_cells"] + 1)
    peaks = (grid > 0) & (grid == maximum_filter(grid, size=window_width, mode="constant", cval=0))
    # 八邻域连通的平顶只算一个局部峰，每个连通区取行优先的第一个格号作种子
    labels, groups = label(peaks, structure=neighbors)
    if groups < 2:
        return "no_two_seeds", None
    maxima = np.array([np.flatnonzero(labels == i)[0] for i in range(1, groups+1)], dtype=int)
    ranked = maxima[np.argsort(-cells[maxima], kind="stable")]
    seed1 = ranked[0]
    rest = ranked[~window_masks(geom, seed1)[ranked]]
    if not len(rest):
        return "no_two_seeds", None
    seeds = np.array([seed1, rest[0]])
    masks = window_masks(geom, seeds)
    # 格心 x[None, :] 为 [1, C]，两个种子的位置 x[seeds, None] 为 [2, 1]，广播得到 distances [2, C]，行是种子，列是格子，元素为距离平方（mm²）
    distances = (x[None,:]-x[seeds,None])**2 + (y[None,:]-y[seeds,None])**2
    weights = masks.astype(float)
    # shared [C] 标出两个窗口共有的格子：每个共有格归给较近的种子，算得的距离平方相等时平分
    shared = masks.all(axis=0)
    delta = distances[0,shared] - distances[1,shared]
    weights[0,shared] = np.where(delta < 0, 1., np.where(delta > 0, 0., .5))
    weights[1,shared] = 1 - weights[0,shared]
    deposits = weights*cells
    # deposits [2, C] 沿格子轴求和得 sums [2]，两簇分别保留各自种子的正沉积
    sums = deposits.sum(axis=1)
    energies = a*sums/MEV_PER_GEV + b
    if np.min(energies) <= 0 or not np.isfinite(energies).all():
        return "nonpositive_calibrated_energy", None
    # deposits @ x 是 [2, C] @ [C] → [2]，每个簇各有一个能量加权和，再除以对应的 sums
    xy = np.column_stack((deposits @ x / sums, deposits @ y / sums))
    return "reconstructed", (energies, xy, seeds)


def pair_columns(cells, geom, calibration):
    """逐行处理 N 个事例的沉积 [N, C]。状态写进 [N]，每个双簇分支形如 [N, 2]。"""
    n = len(cells)
    columns = {"pair_status": np.zeros(n, dtype=np.int32),
               "pair_seed": np.full((n, 2), -1, dtype=np.int32)}
    for name in ("pair_energy_GeV", "pair_x_raw_mm", "pair_y_raw_mm", "pair_x_mm", "pair_y_mm"):
        columns[name] = np.zeros((n, 2), dtype=np.float64)
    a, b = (calibration["calibration"][key] for key in ("a", "b"))
    coeff = calibration["position_calibration"]["coefficients_mm"]
    for i, deposits in enumerate(cells):
        status, pair = two_showers(deposits, geom, a, b)
        columns["pair_status"][i] = PAIR_STATUS[status]
        if pair is None:
            continue
        energies, xy, seeds = pair
        # [2 簇, 2 坐标, H 谐波] @ [H] → [2 簇, 2 坐标]，四个坐标分别减去各自的偏差
        corrected = xy - position_harmonics(xy, geom["pitch_mm"], len(coeff)) @ coeff
        columns["pair_seed"][i] = seeds
        columns["pair_energy_GeV"][i] = energies
        # xy.T 的第一行是两簇的 x，第二行是两簇的 y，分别写入当前事例的对应分支
        columns["pair_x_raw_mm"][i], columns["pair_y_raw_mm"][i] = xy.T
        columns["pair_x_mm"][i], columns["pair_y_mm"][i] = corrected.T
    return columns
