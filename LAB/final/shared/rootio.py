"""Read fixed-size ROOT branches and exchange reconstruction metadata."""
import json
from pathlib import Path
from tempfile import TemporaryDirectory

import numpy as np
import ROOT
from .legacy import legacy_geometry


def read_tree(path, tree_name, branches):
    """Read only requested scalar and fixed-length TTree branches into NumPy arrays."""
    path = Path(path)
    if not path.is_file():
        raise FileNotFoundError(path)
    arrays = {}
    with ROOT.TFile.Open(str(path), "READ") as source:
        tree = source.Get(tree_name)
        if not tree or not tree.InheritsFrom("TTree"):
            raise ValueError(f"{path}: missing TTree {tree_name}")
        buffers = {}
        tree.SetBranchStatus("*", False)
        rows = tree.GetEntries()
        for name in branches:
            leaf = tree.GetLeaf(name)
            if not leaf:
                raise ValueError(f"{path}: missing {tree_name}/{name}")
            size = int(leaf.GetLenStatic())
            dtype = {"Int_t": np.int32, "Double_t": np.float64}.get(leaf.GetTypeName())
            if dtype is None or leaf.GetLeafCount() or size < 1:
                raise ValueError(f"{path}: unexpected leaf type or size for {name}")
            buffers[name] = np.empty(size, dtype=dtype)
            tree.SetBranchStatus(name, True)
            if tree.SetBranchAddress(name, buffers[name]) < 0:
                raise ValueError(f"{path}: cannot bind buffer to {name}")
            arrays[name] = np.empty((rows, size), dtype=dtype)
        for row in range(rows):
            if tree.GetEntry(row) <= 0:
                raise IOError(f"{path}: unreadable {tree_name} entry {row}")
            for name, buffer in buffers.items():
                arrays[name][row] = buffer
        tree.ResetBranchAddresses()
    for name, array in arrays.items():
        if not np.isfinite(array).all():
            raise ValueError(f"{path}: non-finite values in {tree_name}/{name}")
        if array.shape[1] == 1:
            arrays[name] = array[:, 0]
    return arrays


def read_metadata(path):
    """Return the reconstruction constants embedded in an event file."""
    with ROOT.TFile.Open(str(path), "READ") as source:
        metadata = source.Get("calibration_json")
        if not metadata or not metadata.InheritsFrom("TNamed"):
            raise ValueError(f"{path}: missing reconstruction metadata")
        return json.loads(metadata.GetTitle())


def compatible_geometry(first, second):
    """比较写入数据的几何与重建约定，允许使用原课程文件中未逐项记录的旧格式。"""
    faces = {"pitch_mm", "tile_gap_mm", "length_mm", "spd_front_mm", "converter_front_mm",
             "ps_front_mm", "ecal_front_mm", "plane_z_mm"}
    if not (faces <= first.keys() and faces <= second.keys()):
        return False

    def expand(record):
        # 早期 ROOT 只记载格距与各层前表面，以下是旧文件格式的固定约定。
        # 新格式所有物理参数从文件读取，校准和比较都不依赖磁盘上的模拟配置。
        record = dict(record)
        if "ecal_layers" not in record:
            for key, value in legacy_geometry().items():
                record.setdefault(key, value)
            for gap, upstream, downstream in (("spd_converter", "spd", "converter"),
                                              ("converter_ps", "converter", "ps"),
                                              ("ps_ecal", "ps", "ecal")):
                record[f"{gap}_gap_mm"] = (record[f"{downstream}_front_mm"] -
                                           record[f"{upstream}_front_mm"] -
                                           record[f"{upstream}_thickness_mm"])
        return record

    a, b = expand(first), expand(second)
    if a.keys() != b.keys():
        return False
    for name, value in a.items():
        if isinstance(value, str) or isinstance(b[name], str):
            if value != b[name]:
                return False
        elif not np.isclose(value, b[name], rtol=0, atol=1e-8):
            return False
    return True


def write_json(path, payload):
    """Publish a complete JSON file, including when an existing run is updated."""
    path = Path(path)
    path.parent.mkdir(parents=True, exist_ok=True)
    with TemporaryDirectory(dir=path.parent) as temp:
        candidate = Path(temp) / path.name
        candidate.write_text(json.dumps(payload, indent=2, allow_nan=False) + "\n", encoding="utf-8")
        candidate.replace(path)
