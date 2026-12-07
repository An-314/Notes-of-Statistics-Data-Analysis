"""依照本模块的 YAML 分片模拟、合并和核对原始 ROOT 样本。"""
import argparse
from concurrent.futures import ThreadPoolExecutor
from contextlib import ExitStack
from dataclasses import asdict
import fcntl
import hashlib
import json
import os
from pathlib import Path
import sys
import tempfile

import ROOT
import yaml

from config import DEFAULT_CONFIG, positive_int, read_config
from merge import merge_parts
from partition import run_partition
from validate import validate


def shard_plan(seed, events, chunk_size, seed_stride):
    """按事例顺序给出每个分片的事例数和随机种子。"""
    return [(min(chunk_size, events - first), seed + seed_stride * index)
            for index, first in enumerate(range(0, events, chunk_size))]


def transport_signature(revision, config, beam):
    """同一输运程序、几何、束流和分片方式可复用同一批分片。"""
    settings = (revision, config.physics_list, asdict(config.geometry), asdict(beam), config.events, config.chunk_size, config.seed_stride)
    return hashlib.sha256(json.dumps(settings, sort_keys=True).encode()).hexdigest()


def check(path, config, beam, plan):
    """逐事例检查合并样本，同时核对配置中的几何和分片清单。"""
    return validate(path, beam.pdg, beam.energy, config.events, beam.seed,
                    expected_geometry=config.geometry, expected_physics=config.physics_list, expected_parts=plan)


def reusable_sample(path, config, beam, plan, signature, legacy_signature):
    """按实际 ROOT 数据核对归档样本；有生产记录时一并核对输运版本。"""
    if not path.is_file():
        return False
    try:
        with ROOT.TFile.Open(str(path)) as source:
            saved = source.Get("transport_signature")
            if saved and saved.GetTitle() != signature:
                return False
            is_legacy = not saved
        if is_legacy and legacy_signature.exists() and legacy_signature.read_text() != signature:
            return False
        check(path, config, beam, plan)
    except (OSError, RuntimeError, ValueError) as error:
        print(f"Rebuilding {path.name}: {error}", flush=True)
        return False
    # 早期文件没有输运版本字段，初次接收后记录已核对的版本，供后续变更检查。
    if is_legacy:
        legacy_signature.write_text(signature)
    return True


def simulate_sample(name, config, binary, revision, pool):
    """保存可复用的独立分片，按事例顺序合并，校验后原子发布最终文件。"""
    beam = config.samples[name]
    plan = shard_plan(beam.seed, config.events, config.chunk_size, config.seed_stride)
    signature = transport_signature(revision, config, beam)
    output = config.output_dir / f"{name}.root"
    work = config.parts_dir / name
    work.mkdir(parents=True, exist_ok=True)
    config.output_dir.mkdir(parents=True, exist_ok=True)
    with (work / "run.lock").open("a") as lock:
        fcntl.flock(lock, fcntl.LOCK_EX)
        if reusable_sample(output, config, beam, plan, signature, work / "legacy.signature"):
            print(f"{output}: {config.events} verified events (cached)")
            return
        # 不同参数的运行使用独立目录；重试只需补齐当前版本损坏或缺失的分片。
        directory = work / signature
        parts = []
        tasks = []
        for index, (count, seed) in enumerate(plan):
            part = directory / f"{index}.root"
            parts.append(part)
            if part.is_file():
                try:
                    validate(part, beam.pdg, beam.energy, count, seed,
                             expected_geometry=config.geometry, expected_physics=config.physics_list)
                    continue
                except (OSError, RuntimeError, ValueError) as error:
                    print(f"Regenerating {part}: {error}", flush=True)
            tasks.append(pool.submit(run_partition, binary, beam, count, seed, config.geometry_file, config.physics_list, part))
        for task in tasks:
            task.result()
        with tempfile.TemporaryDirectory(dir=output.parent, prefix=f".{name}-") as temp:
            candidate = Path(temp) / output.name
            counts, seeds = zip(*plan)
            merge_parts(parts, candidate, list(counts), list(seeds), signature=signature)
            check(candidate, config, beam, plan)
            candidate.replace(output)
        print(f"{output}: {config.events} verified events in {len(parts)} partitions")


def main():
    """由模拟模块的 Make 入口运行或复核配置声明的全部样本。"""
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("action", choices=["simulate", "verify", "smoke", "tracks"])
    parser.add_argument("--config", type=Path, default=DEFAULT_CONFIG)
    parser.add_argument("--binary", type=Path)
    parser.add_argument("--sample", help="Beam for the event display (default: first configured pi0, else first beam)")
    parser.add_argument("--track-file", type=Path, help="Output ROOT file for a single event's trajectories")
    parser.add_argument("--run-dir", type=Path)
    parser.add_argument("--output-dir", type=Path)
    parser.add_argument("--parts-dir", type=Path)
    parser.add_argument("--events", type=int)
    parser.add_argument("--chunk-size", type=int)
    parser.add_argument("--jobs", type=int, default=1)
    args = parser.parse_args()
    with ExitStack() as resources:
        if args.action == "smoke":
            # 两个事例足以检查逐事例计数和写出；默认的快速测试不占用生产目录。
            args.events = 2
            if args.run_dir is None:
                args.run_dir = Path(resources.enter_context(tempfile.TemporaryDirectory()))
        run(args)


def run(args):
    """执行一次模拟或校验，采用本次运行解析出的路径和束流。"""
    config = read_config(args.config, events=args.events, chunk_size=args.chunk_size, run_dir=args.run_dir,
                         output_dir=args.output_dir, parts_dir=args.parts_dir)
    if args.action == "tracks":
        if args.track_file is None:
            raise ValueError("tracks requires --track-file")
        name = args.sample or next((n for n, b in config.samples.items() if b.pdg == 111), next(iter(config.samples)))
        if name not in config.samples:
            raise ValueError(f"Unknown sample {name!r}. Choose from {', '.join(config.samples)}")
        beam = config.samples[name]
        binary = (args.binary or config.build_dir / "sim-display-data").resolve()
        print(f"Event display: {name}, {beam.energy:g} GeV, seed {beam.seed}", flush=True)
        os.execv(binary, [str(binary), "tracks", str(config.geometry_file), config.physics_list,
                          str(beam.pdg), str(beam.energy), str(beam.seed), str(args.track_file)])
    if args.action == "verify":
        for name, beam in config.samples.items():
            plan = shard_plan(beam.seed, config.events, config.chunk_size, config.seed_stride)
            result = check(config.output_dir / f"{name}.root", config, beam, plan)
            print(f"{name}: {config.events} verified events, {result['active_events']} with PS/ECAL signal")
        return
    positive_int(args.jobs, "jobs")
    binary = (args.binary or config.build_dir / "shashlik").resolve()
    revision = hashlib.sha256(binary.read_bytes()).hexdigest()
    with ThreadPoolExecutor(max_workers=args.jobs) as pool:
        for name in config.samples:
            simulate_sample(name, config, binary, revision, pool)


if __name__ == "__main__":
    try:
        main()
    except (OSError, ValueError, RuntimeError, yaml.YAMLError) as exc:
        sys.exit(str(exc))
