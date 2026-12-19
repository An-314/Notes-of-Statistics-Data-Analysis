"""Read fixed-size ROOT branches and exchange reconstruction metadata."""
import json
from pathlib import Path
from tempfile import TemporaryDirectory

import numpy as np
import ROOT


# Simulation writes these geometry leaves and file-level TNamed materials for every beam.
GEOMETRY_BRANCHES = (
    "cells_per_side", "ecal_layers", "pitch_mm", "tile_gap_mm",
    "spd_thickness_mm", "converter_thickness_mm", "ps_thickness_mm",
    "spd_converter_gap_mm", "converter_ps_gap_mm", "ps_ecal_gap_mm",
    "absorber_thickness_mm", "scintillator_thickness_mm",
    "source_distance_mm", "cone_half_angle_rad", "world_width_mm", "world_end_margin_mm",
    "spd_front_mm", "converter_front_mm", "ps_front_mm", "ecal_front_mm", "length_mm",
)
MATERIAL_NAMES = ("world_material", "absorber_material", "scintillator_material")
# Reconstruction adds its own clustering window and the reference plane for positions.
RECONSTRUCTION_GEOMETRY = {*GEOMETRY_BRANCHES, *MATERIAL_NAMES, "window_radius_cells", "plane_z_mm"}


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
        record = json.loads(metadata.GetTitle())
        missing = RECONSTRUCTION_GEOMETRY - record["geometry"].keys()
        if missing:
            raise ValueError(f"{path}: missing geometry fields {', '.join(sorted(missing))}")
        return record


def same_geometry(first, second):
    """Compare the stored detector and clustering parameters, with a tolerance for rounded lengths."""
    if first.keys() != RECONSTRUCTION_GEOMETRY or second.keys() != RECONSTRUCTION_GEOMETRY:
        return False
    numeric_fields = RECONSTRUCTION_GEOMETRY.difference(MATERIAL_NAMES)
    return (all(first[name] == second[name] for name in MATERIAL_NAMES)
            and all(np.isclose(first[name], second[name], rtol=0, atol=1e-8) for name in numeric_fields))


def write_json(path, payload):
    """Publish a complete JSON file, including when an existing run is updated."""
    path = Path(path)
    path.parent.mkdir(parents=True, exist_ok=True)
    with TemporaryDirectory(dir=path.parent) as temp:
        candidate = Path(temp) / path.name
        candidate.write_text(json.dumps(payload, indent=2, allow_nan=False) + "\n", encoding="utf-8")
        candidate.replace(path)
