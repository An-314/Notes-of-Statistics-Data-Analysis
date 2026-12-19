"""量能器主簇重建。N 是事例数，L 是方阵边长（格数），C = L² 是读出格数。"""
import numpy as np
import ROOT

from shared.rootio import GEOMETRY_BRANCHES, MATERIAL_NAMES, read_tree


DEFAULT_BRANCHES = ("event", "ps", "ecal", "x0", "y0", "z0", "dx", "dy", "dz")
CELL_BRANCHES = {"spd", "ps", "ecal", "ecz"}
MEV_PER_GEV = 1000.


def load(path, branches=DEFAULT_BRANCHES):
    """读取 events 树。事例号、入射位置等标量分支为 [N]，各层读数为 [N, C]。"""
    data = read_tree(path, "events", branches)
    channels = data.keys() & CELL_BRANCHES
    if any(data[name].ndim != 1 for name in data.keys() - channels):
        raise ValueError(f"{path}: expected scalar event and truth branches")
    for name in channels:
        # C = 1 时 read_tree 返回 [N]，补回格子轴后仍可按行成簇。
        if data[name].ndim == 1:
            data[name] = data[name][:, None]
    if len({data[name].shape[1] for name in channels}) > 1:
        raise ValueError(f"{path}: incompatible readout dimensions")
    return data


def geometry(path, cell_count, reference_depth_mm, window_radius_cells):
    """从数据的几何树和读出宽度建方阵。第 0 格在左上，行号沿 −y 增加。"""
    with ROOT.TFile.Open(str(path), "READ") as source:
        tree = source.Get("geometry")
        if not tree or tree.GetEntries() != 1 or tree.GetEntry(0) <= 0:
            raise ValueError(f"{path}: expected one readable geometry row")
        record = {name: getattr(tree, name) for name in GEOMETRY_BRANCHES}
        record.update({name: str(source[name].GetTitle()) for name in MATERIAL_NAMES})
    side = record["cells_per_side"]
    if side * side != cell_count:
        raise ValueError(f"{path}: readout width and square grid disagree")
    pitch = record["pitch_mm"] # 格距 mm
    if not 0 < pitch < np.inf:
        raise ValueError(f"{path}: invalid cell pitch")
    plane = record["ecal_front_mm"] + reference_depth_mm
    if not record["ecal_front_mm"] <= plane <= record["length_mm"] / 2:
        raise ValueError(f"{path}: configured reconstruction plane is outside the ECAL")

    record.update(window_radius_cells=window_radius_cells, plane_z_mm=plane)
    # 格号 i = 行号 * L + 列号，centers [L] 是单轴格心，按行、列索引得到各格的 yy、xx [C]
    rows, cols = np.divmod(np.arange(cell_count), side) # [C]，格号对应的行列号
    # 将方阵中心设为坐标原点：第 j 列的 x 坐标为 (j - (L-1)/2) * pitch，因此奇数边长的中间格在 0、偶数边长的两格对称地落在 ±pitch/2
    centers = (np.arange(side) - (side - 1) / 2) * pitch # [L]，单轴格心坐标
    # 列号向右对应正 x；行号向下对应负 y，所以 yy 取单轴格心坐标的相反数
    return {**record, "record": record, "xx": centers[cols], "yy": -centers[rows],
            "rows": rows, "cols": cols}


def window_masks(geom, seeds):
    """返回窗口布尔掩码。单枚种子得到 [C]，一批事例的一列种子得到 [N, C]。"""
    rows, cols = geom["rows"], geom["cols"] # [C]，格号对应的行列号
    radius = geom["window_radius_cells"] # 种子周围的方窗半边长，单位格数
    # 以 N 枚种子为例，rows[seeds][..., None] 为 [N, 1]，减去 rows [C] 广播成 [N, C]。
    # 元素 [i, j] 表示第 i 枚种子和第 j 格的行号差。列号同理，两者共同确定方窗。
    return ((abs(rows[seeds][..., None] - rows) <= radius) &
            (abs(cols[seeds][..., None] - cols) <= radius))


def cluster(events, geom):
    """从 PS 和 ECAL 读数 [N, C] 计算主簇能量（GeV）和质心（mm）。

    axis=1 沿格号找种子、求和，每行始终对应同一个事例。零沉积时能量为零，横向质心未定义。
    """
    visible = events["ps"] + events["ecal"]
    seed = np.argmax(visible, axis=1) # [N], N 是事例数，seed[i] 是第 i 事例的主簇种子格号
    windows = window_masks(geom, seed) # [N, C]，C 是格子数，每行 True 的格子在种子周围的方窗内
    selected = visible * windows
    total = selected.sum(axis=1)
    denominator = np.where(total > 0, total, np.nan) # 避免零沉积时除以零
    # 格心 xx [C] 对每一行重复使用，逐格乘以窗内沉积后按格求和，每个事例得到一个质心 x
    return {"raw": total / MEV_PER_GEV, "seed": seed, "window": windows,
            "x": (selected * geom["xx"]).sum(axis=1) / denominator,
            "y": (selected * geom["yy"]).sum(axis=1) / denominator,
            "z": np.full(total.shape, geom["plane_z_mm"])}


def projected_truth(events, geom):
    """将每个初级粒子沿入射方向投影到参考面。返回 [N, 2]，两列依次为真值 x、y（mm）。"""
    if np.any(events["dz"] <= 0):
        raise ValueError("Primary direction must point towards the detector")
    distance = (geom["plane_z_mm"] - events["z0"]) / events["dz"]
    return np.column_stack((events["x0"] + distance * events["dx"],
                            events["y0"] + distance * events["dy"]))


def position_harmonics(coordinates, pitch, order):
    """给每个坐标 u 计算 sin(2πku/p)，k 从 1 到谐波阶数 H，格距 p 与 u 同单位。

    末尾添加谐波轴。单轴坐标 [N] 得到 [N, H]，两个簇的 xy [2, 2] 得到 [2, 2, H]。
    """
    phase = (2 * np.pi / pitch) * np.asarray(coordinates)[..., None]
    return np.sin(phase * np.arange(1, order + 1))
