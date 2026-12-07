"""Validate a Geant4 sample against the assignment geometry and requested beam."""
import argparse
import math
import sys
from dataclasses import fields
from pathlib import Path

import numpy as np
import ROOT


from config import DEFAULT_CONFIG, read_config
from geometry import Geometry


def get_tree(file, name, expected_entries):
    """取得指定名称的 TTree，同时核对条目数，防止把不完整的样本带入后续检查。"""
    tree = file.Get(name)
    if not tree or not tree.InheritsFrom("TTree"):
        raise ValueError(f"missing tree {name}")
    if tree.GetEntries() != expected_entries:
        raise ValueError(f"{name}: expected {expected_entries} entries, found {tree.GetEntries()}")
    return tree


def leaves(tree, names, leaf_type, size=1):
    """核对指定叶子的 ROOT 类型和固定元素数，返回以叶名检索的对象字典。"""
    result = {}
    for name in names:
        leaf = tree.GetLeaf(name)
        if (not leaf or leaf.GetTypeName() != leaf_type or leaf.GetLeafCount()
                or leaf.GetLenStatic() != size):
            raise ValueError(f"{tree.GetName()}.{name} must contain {size} fixed {leaf_type} value(s)")
        result[name] = leaf
    return result


def check_geometry(file, count, seed, model):
    """将 ROOT 几何记录与本次清单比较，兼容仅保存前表面、格距和世界材料的旧文件。"""
    tree = get_tree(file, "geometry", 1)
    lengths = {"pitch_mm": model.pitch_mm, "tile_gap_mm": model.tile_gap_mm, **model.faces()}
    integers = {"requested": count, "seed": seed}
    materials = {"world_material": model.world_material}

    if tree.GetLeaf("cells_per_side"):
        typed_fields = {str: materials, int: integers, float: lengths}
        for field in fields(model):
            typed_fields[field.type][field.name] = getattr(model, field.name)
    else:
        from shared.legacy import legacy_geometry
        dimensions = legacy_geometry()
        if any(tree.GetLeaf(k) for k in dimensions if k.endswith("_mm")):
            raise ValueError("incomplete geometry metadata")
        for key, old_value in dimensions.items():
            if hasattr(model, key) and key not in materials and getattr(model, key) != old_value:
                raise ValueError(f"v1 ROOT geometry.{key} is fixed to {old_value}")

    floats = leaves(tree, lengths, "Double_t")
    ints = leaves(tree, integers, "Int_t")
    if tree.GetEntry(0) <= 0:
        raise ValueError("unreadable geometry entry")
    for name, expected in lengths.items():
        if not math.isclose(floats[name].GetValue(), expected, rel_tol=1e-12, abs_tol=1e-8):
            raise ValueError(f"geometry.{name}: expected {expected}, found {floats[name].GetValue()}")
    for name, expected in integers.items():
        if ints[name].GetValue() != expected:
            raise ValueError(f"geometry.{name}: expected {expected}, found {ints[name].GetValue()}")
    for name, expected in materials.items():
        entry = file.Get(name)
        if not entry or entry.GetTitle() != expected:
            raise ValueError(f"geometry.{name}: expected {expected}")


def check_shards(file, expected_parts):
    """逐批核对合并文件保存的起始事例编号、事例数和实际使用的随机种子。"""
    tree = get_tree(file, "shards", len(expected_parts))
    fields = leaves(tree, ("first", "count", "seed"), "Int_t")
    first = 0
    for index, (count, seed) in enumerate(expected_parts):
        if tree.GetEntry(index) <= 0:
            raise ValueError(f"unreadable shard {index}")
        actual = tuple(int(fields[key].GetValue()) for key in ("first", "count", "seed"))
        if actual != (first, count, seed):
            raise ValueError(f"shard {index}: expected (first,count,seed) {(first, count, seed)}, found {actual}")
        first += count


def validate(path: Path, pdg: int, energy: float, count: int, seed: int, *, expected_parts=None,
             expected_geometry: Geometry | None = None, expected_physics: str | None = None):
    """核对几何并逐事例检查编号、入射真值和逐格读数。energy 是束流动能（GeV）。

    合并样本还可传入预期的分片清单。返回总事例数和 PS 或 ECAL 有信号的事例数。
    """
    if pdg not in (22, 11, 211, 111) or not math.isfinite(energy) or energy <= 0 or count <= 0 or seed <= 0:
        raise ValueError("expected primary PDG 22/11/211/111 and positive energy, count and seed")
    path = Path(path)
    if not path.is_file():
        raise FileNotFoundError(path)
    with ROOT.TFile.Open(str(path), "READ") as file:
        if file.IsZombie() or file.TestBit(ROOT.TFile.kRecovered):
            raise ValueError(f"{path}: damaged or recovered ROOT file")
        if expected_geometry is None or expected_physics is None:
            defaults = read_config(DEFAULT_CONFIG)
            expected_geometry = expected_geometry or defaults.geometry
            expected_physics = expected_physics or defaults.physics_list
        physics = file.Get("physics_list")
        if not physics or physics.GetTitle() != expected_physics:
            raise ValueError(f"physics_list: expected {expected_physics}, found {physics.GetTitle() if physics else 'missing'}")
        model = expected_geometry
        check_geometry(file, count, seed, model)
        if expected_parts is not None:
            check_shards(file, expected_parts)
        tree = get_tree(file, "events", count)
        fields = leaves(tree, ["event", "pdg"], "Int_t")
        fields.update(leaves(tree, ["energy", "x0", "y0", "z0", "dx", "dy", "dz"], "Double_t"))
        channels = ("spd", "ps", "ecal", "ecz")
        n_cells = model.cells_per_side ** 2
        leaves(tree, channels, "Double_t", n_cells)
        buffers = np.empty((len(channels), n_cells), dtype=np.float64)
        for name, row in zip(channels, buffers):
            if tree.SetBranchAddress(name, row) < 0:
                raise ValueError(f"cannot read {name}")

        faces = model.faces()
        source_z = faces["spd_front_mm"] - model.source_distance_mm
        front_scint = faces["ecal_front_mm"] + model.absorber_thickness_mm
        back_scint = faces["length_mm"] / 2
        cone_cos = math.cos(model.cone_half_angle_rad)
        active_events = 0
        for i in range(count):
            if tree.GetEntry(i) <= 0:
                raise ValueError(f"cannot read event {i}")
            if fields["event"].GetValue() != i or fields["pdg"].GetValue() != pdg:
                raise ValueError(f"entry {i}: wrong event ID or primary PDG")
            if not math.isclose(fields["energy"].GetValue(), energy, rel_tol=1e-12):
                raise ValueError(f"event {i}: wrong primary kinetic energy")
            vertex = tuple(fields[key].GetValue() for key in ("x0", "y0", "z0"))
            if math.dist(vertex, (0, 0, source_z)) > 1e-8 or not all(map(math.isfinite, vertex)):
                raise ValueError(f"event {i}: invalid primary vertex {vertex}")
            dx, dy, dz = (fields[key].GetValue() for key in ("dx", "dy", "dz"))
            if not math.isclose(dx*dx + dy*dy + dz*dz, 1., rel_tol=1e-12) or dz < cone_cos - 1e-12:
                raise ValueError(f"event {i}: beam direction outside unit cone")
            if pdg == 111 and math.dist((dx, dy, dz), (0, 0, 1)) > 1e-12:
                raise ValueError(f"event {i}: non-axial pi0")
            if not np.isfinite(buffers).all() or (buffers[:3] < 0).any():
                raise ValueError(f"event {i}: nonfinite readout or negative deposit")
            _, ps, ecal, ecz = buffers
            # 各塔 ecz 是 Σ(ΔE·z)，单位 MeV·mm。世界坐标 z 可为负。
            # 将两个 z 边界乘以各塔能量后再与 ecz 比较，零沉积时也能检查。
            margin = 1e-8 * ecal
            if ((ecz < front_scint*ecal - margin) |
                    (ecz > back_scint*ecal + margin)).any():
                raise ValueError(f"event {i}: ECAL z moment inconsistent with its energy or geometry")
            # 穿出阵列或未发生相互作用的事例可以有零响应，包括整个小分片。
            active_events += bool(np.any(ps) or np.any(ecal))
    return {"events": count, "active_events": active_events}


if __name__ == "__main__":
    # 直接运行此脚本时也能读取相邻 shared 目录中的 v1 ROOT 格式定义。
    sys.path.append(str(Path(__file__).resolve().parents[2]))
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("file", type=Path)
    parser.add_argument("pdg", type=int)
    parser.add_argument("energy", type=float, help="primary kinetic energy [GeV]")
    parser.add_argument("count", type=int)
    parser.add_argument("seed", type=int)
    args = parser.parse_args()
    try:
        result = validate(args.file, args.pdg, args.energy, args.count, args.seed)
    except (OSError, ValueError, RuntimeError) as error:
        sys.exit(f"Validation failed: {error}")
    print(f"{args.file.name}: {result['events']} events, PDG {args.pdg}, "
          f"{args.energy:g} GeV, seed {args.seed}, {result['active_events']} with PS/ECAL signal")
