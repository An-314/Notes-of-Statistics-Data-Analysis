"""Merge independently seeded Geant4 shards into one ROOT sample."""
import os
import tempfile
from array import array
from pathlib import Path

import ROOT


MODEL_KEYS = ("world_material", "physics_list", "geant4_version")
MATERIAL_KEYS = ("absorber_material", "scintillator_material")


def model_keys(source):
    """早期文件只保存世界材料，新格式同时记录吸收体和闪烁体材料。"""
    return MODEL_KEYS + tuple(key for key in MATERIAL_KEYS if source.GetKey(key))


def shard_signature(path, count, seed):
    """核对分片条目数和种子，返回束流、几何及模型信息供分片间比对。束流信息取自首个事例。"""
    with ROOT.TFile.Open(str(path), "READ") as source:
        if source.IsZombie() or source.TestBit(ROOT.TFile.kRecovered) or source.GetKey("shards"):
            raise ValueError(f"{path}: expected an intact, unmerged shard")
        events = source.Get("events")
        geo = source.Get("geometry")
        if not events or events.GetEntries() != count or events.GetEntry(0) <= 0:
            raise ValueError(f"{path}: expected {count} readable events")
        if not geo or geo.GetEntries() != 1 or geo.GetEntry(0) <= 0:
            raise ValueError(f"{path}: missing geometry")
        if geo.requested != count or geo.seed != seed:
            raise ValueError(f"{path}: expected count {count} and seed {seed}")
        dimensions = {leaf.GetName(): leaf.GetValue() for leaf in geo.GetListOfLeaves()
                      if leaf.GetName() not in ("requested", "seed")}
        physics = {}
        for key in model_keys(source):
            obj = source.Get(key)
            if not obj:
                raise ValueError(f"{path}: missing {key}")
            physics[key] = obj.GetTitle()
        return events.pdg, events.energy, dimensions, physics


def write_tree(tree):
    """把 TTree 写入 ROOT 当前目录。写入失败时抛出 OSError。"""
    if tree.Write() <= 0:
        raise OSError(f"could not write {tree.GetName()}")


def write_metadata(output, first, counts, seeds):
    """复制首批的几何和模型，更新总事例数，并记录各批的起始编号、事例数和种子。"""
    with ROOT.TFile.Open(str(first), "READ") as source:
        input_geo = source.Get("geometry")
        input_geo.SetBranchStatus("requested", False)
        output.cd()
        geo = input_geo.CloneTree(-1)
        total = array("i", [sum(counts)])
        if not geo or geo.Branch("requested", total, "requested/I").Fill() < 0:
            raise OSError("could not set the merged sample count")
        write_tree(geo)
        for key in model_keys(source):
            if source.Get(key).Write() <= 0:
                raise OSError(f"could not write {key}")
    output.cd()
    manifest = ROOT.TTree("shards", "Independent Geant4 runs; first is a zero-based event offset")
    first_id, count, seed = array("i", [0]), array("i", [0]), array("i", [0])
    manifest.Branch("first", first_id, "first/I")
    manifest.Branch("count", count, "count/I")
    manifest.Branch("seed", seed, "seed/I")
    for n, run_seed in zip(counts, seeds):
        count[0], seed[0] = n, run_seed
        if manifest.Fill() < 0:
            raise OSError("could not write a shard manifest entry")
        first_id[0] += n
    write_tree(manifest)


def merge_parts(parts: list[Path], destination: Path, expected_counts: list[int], seeds: list[int], *, signature=None):
    """按 parts 顺序合并束流与模型一致的分片，写入新 ROOT 文件，保留各批输运产生的读数。"""
    if not parts or len(parts) != len(expected_counts) or len(parts) != len(seeds):
        raise ValueError("a count and seed are required for each shard")
    if min(expected_counts) <= 0 or min(seeds) <= 0 or len(set(seeds)) != len(seeds):
        raise ValueError("shards require positive counts and distinct positive seeds")
    total = sum(expected_counts)
    if max(total, max(seeds)) > 2**31 - 1:
        raise ValueError("event IDs and seeds must fit in a ROOT Int_t")
    destination = Path(destination)
    if destination.exists():
        raise FileExistsError(destination)
    chain = ROOT.TChain("events")
    reference = None
    for path, count, seed in zip(parts, expected_counts, seeds):
        metadata = shard_signature(path, count, seed)
        if reference is not None and metadata != reference:
            raise ValueError(f"{path}: geometry, beam or physics metadata do not match first shard")
        reference = metadata
        if chain.AddFile(str(Path(path).resolve()), count) != 1:
            raise OSError(f"could not add {path}")

    # 先加载第一棵输入树，再切换到输出目录，让 CloneTree 将新树建在目标文件中。
    if chain.LoadTree(0) < 0:
        raise OSError("could not load first event tree")
    # 每个 Geant4 批次都从 event=0 开始。复制其余分支，再按合并顺序生成全样本编号。
    chain.SetBranchStatus("event", False)
    with tempfile.TemporaryDirectory(dir=destination.parent, prefix=".merge-") as temp:
        staging = Path(temp) / "merged.root"
        with ROOT.TFile.Open(str(staging), "CREATE") as output:
            output.cd()
            events = chain.CloneTree(-1, "fast")
            if not events or events.GetEntries() != total:
                raise OSError("failed to concatenate shard event trees")
            event_id = array("i", [0])
            branch = events.Branch("event", event_id, "event/I")
            for i in range(total):
                event_id[0] = i
                if branch.Fill() < 0:
                    raise OSError(f"could not set event ID {i}")
            write_tree(events)
            write_metadata(output, parts[0], expected_counts, seeds)
            if signature and ROOT.TNamed("transport_signature", signature).Write() <= 0:
                raise OSError("could not write the transport signature")
        if output.TestBit(ROOT.TFile.kWriteError):
            raise OSError("ROOT failed to finish the merged file")
        os.link(staging, destination)
