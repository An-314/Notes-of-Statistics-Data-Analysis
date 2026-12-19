"""用已有光子刻度重建一份模拟样本，每个入射事例写成重建 ROOT 树的一行。"""
import json
from pathlib import Path
from tempfile import TemporaryDirectory

import numpy as np
import ROOT

from reconstruction.clusters import (DEFAULT_BRANCHES, MEV_PER_GEV, cluster, geometry, load,
                                     position_harmonics, projected_truth)
from reconstruction.pairs import PAIR_STATUS, pair_columns
from shared.rootio import same_geometry


def calibration_for_geometry(calibration, geom, harmonics_order):
    """核对几何、格距和谐波阶数，取出本文件重建所需的刻度及随树保存的元数据。"""
    reference = calibration["geometry"]
    position = calibration["position_calibration"]
    if (not same_geometry(geom["record"], reference)
            or not np.isclose(geom["pitch_mm"], position["pitch_mm"], rtol=0, atol=1e-8)):
        raise ValueError("Input sample geometry and photon calibration disagree")
    energy = calibration["calibration"]
    coeff = np.asarray(position["coefficients_mm"], dtype=float)
    if coeff.shape != (harmonics_order,) or energy["a"] <= 0:
        raise ValueError("Invalid photon calibration coefficients")
    return {"geometry": geom["record"], "calibration": energy,
            "position_calibration": {key: position[key] for key in ("pitch_mm", "coefficients_mm")}}


def reconstruct_events(events, geom, calibration):
    """把 N 个事例的 C 格读数转成逐事例输出列，π⁰ 样本还计算两个候选簇。"""
    leading = cluster(events, geom)
    hit = leading["raw"] > 0
    window = leading["window"]
    xy_truth = projected_truth(events, geom)
    fit = calibration["calibration"]
    coeff = np.asarray(calibration["position_calibration"]["coefficients_mm"])

    # 输入的事例号与真值分支各为 [N]。xy_truth 是 [N, 2]，两列依次为参考面上的 x、y。
    columns = {key: events[key] for key in ("event", "pdg", "energy", "x0", "y0", "z0", "dx", "dy", "dz")}
    columns.update(
        seed=np.where(hit, leading["seed"], -1),
        raw_GeV=leading["raw"],
        energy_GeV=np.where(hit, fit["a"] * leading["raw"] + fit["b"], 0.),
        # window 和各层读数都是 [N, C]。沿格子轴取最大值或求和，每个事例留下一个量 [N]。
        spd_max_MeV=np.max(np.where(window, events["spd"], 0.), axis=1),
        ps_sum_MeV=np.sum(window * events["ps"], axis=1),
        ecal_sum_GeV=np.sum(window * events["ecal"], axis=1) / MEV_PER_GEV,
        truth_x_mm=xy_truth[:, 0],
        truth_y_mm=xy_truth[:, 1],
    )
    # x、y 各自计算一次。[N, H] @ [H] 得到 N 个位置偏差，H 为谐波阶数。
    # 无信号的行用 0 填质心。正弦基在 0 处也为 0，修正后的坐标仍为 0。
    for axis in ("x", "y"):
        raw = np.where(hit, leading[axis], 0.)
        columns[f"{axis}_raw_mm"] = raw
        columns[f"{axis}_mm"] = raw - position_harmonics(raw, geom["pitch_mm"], len(coeff)) @ coeff

    if events["pdg"][0] == 111:
        cells = events["ps"] + events["ecal"]
        columns.update(pair_columns(cells, geom, calibration))
        columns["cells_MeV"] = cells  # [N, C]，供下游绘制 π⁰ 事例的逐格沉积图。
    return columns


def write_events(path, columns, metadata):
    """逐行写出 events 树，将本次所用刻度保存为 calibration_json，关闭文件后再发布。"""
    path.parent.mkdir(parents=True, exist_ok=True)
    with TemporaryDirectory(dir=path.parent, prefix=".reconstruct-") as temp:
        candidate = Path(temp) / path.name
        with ROOT.TFile.Open(str(candidate), "CREATE") as output:
            tree = ROOT.TTree("events", "Calibrated clusters; one row per generated event")
            buffers = []
            for name, values in columns.items():
                if not np.isfinite(values).all():
                    raise ValueError(f"Nonfinite reconstructed values in {name}")
                is_int = np.issubdtype(values.dtype, np.integer)
                # values 保存整列。标量列 [N]、双簇列 [N, 2]、逐格列 [N, C] 每行分别写 1、2、C 个数。
                size = values.shape[1] if values.ndim == 2 else 1
                buffer = np.empty(size, dtype=np.int32 if is_int else np.float64)
                dimension = f"[{size}]" if values.ndim == 2 else ""
                tree.Branch(name, buffer, f"{name}{dimension}/{'I' if is_int else 'D'}")
                buffers.append((buffer, values))
            # 各分支绑定固定缓冲区，把同一事例的所有分支填好后，Fill() 一次写入这一行。
            for row in range(len(columns["event"])):
                for buffer, values in buffers:
                    buffer[:] = values[row]
                if tree.Fill() < 0:
                    raise OSError(f"Cannot write reconstructed event {row}")
            info = ROOT.TNamed("calibration_json", json.dumps(metadata, allow_nan=False))
            if tree.Write() <= 0 or info.Write() <= 0:
                raise OSError("Cannot write reconstructed tree or calibration metadata")
        if output.TestBit(ROOT.TFile.kWriteError):
            raise OSError(f"Could not finish writing {candidate}")
        candidate.replace(path)


def reconstruct_file(source, constants, destination, reference_depth_mm, window_radius_cells, harmonics_order):
    """读取一份单粒子种类的样本，保留原事例编号，按已有刻度写出重建树。"""
    events = load(source, (*DEFAULT_BRANCHES, "pdg", "energy", "spd"))
    ids, pdg = events["event"], events["pdg"]
    if not ids.size or np.unique(ids).size != ids.size:
        raise ValueError(f"{source}: expected a nonempty sample with unique event IDs")
    if np.any(pdg != pdg[0]):
        raise ValueError(f"{source}: expected one primary species per ROOT file")
    geom = geometry(source, events["ecal"].shape[1], reference_depth_mm, window_radius_cells)
    calibration = calibration_for_geometry(json.loads(constants.read_text()), geom, harmonics_order)
    columns = reconstruct_events(events, geom, calibration)
    if "pair_status" in columns:
        calibration["pair_status_codes"] = PAIR_STATUS
    write_events(destination, columns, calibration)
