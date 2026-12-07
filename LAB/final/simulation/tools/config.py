"""读取模拟 YAML，向 Make 和分片程序提供一致的束流设置。"""
import argparse
from dataclasses import dataclass
from pathlib import Path
import re
import sys

import yaml

from geometry import Geometry


DEFAULT_CONFIG = Path(__file__).resolve().parents[1] / "config/run.yaml"
INT_MAX = 2**31 - 1  # ROOT Int_t


@dataclass(frozen=True)
class Beam:
    """一组入射束的 PDG 编码、动能（GeV）和首个分片的随机种子。"""

    pdg: int
    energy: float
    seed: int


@dataclass(frozen=True)
class RunConfig:
    """每组的事例数、分片大小和按样本名索引的束流参数。"""

    events: int
    chunk_size: int
    seed_stride: int
    physics_list: str
    samples: dict[str, Beam]
    output_dir: Path
    parts_dir: Path
    build_dir: Path
    geometry: Geometry
    geometry_file: Path
    gdml_file: Path
    model_pdf: Path
    shower_pdf: Path


class ConfigLoader(yaml.SafeLoader):
    """同名样本或字段会导致数据被覆盖，因此读取时检查每一个映射。"""

    def construct_mapping(self, node, deep=False):
        """要求映射的键是互不重复的字符串。"""
        result = {}
        for key_node, value_node in node.value:
            key = self.construct_object(key_node, deep=deep)
            if not isinstance(key, str) or key in result:
                raise ValueError(f"invalid or duplicate key {key!r} on line {key_node.start_mark.line + 1}")
            result[key] = self.construct_object(value_node, deep=deep)
        return result


def check_fields(mapping, required, location, *, optional=()):
    """检查一个映射所需的字段是否齐全，指出拼写错误的字段。"""
    if (not isinstance(mapping, dict) or not set(required) <= mapping.keys()
            or not mapping.keys() <= set(required).union(optional)):
        extra = f"; optional: {', '.join(optional)}" if optional else ""
        raise ValueError(f"{location}: expected fields {', '.join(required)}{extra}")


def positive_int(value, field):
    """返回严格为正且可写入 ROOT Int_t 的整数。"""
    if type(value) is not int or not 1 <= value <= INT_MAX:
        raise ValueError(f"{field} must be an integer between 1 and {INT_MAX}")
    return value


def read_config(path, *, events=None, chunk_size=None, run_dir=None, output_dir=None, parts_dir=None):
    """读取完整配置，验证每组束流可输运且其末批种子仍在有效范围内。"""
    path = Path(path).resolve()
    with path.open(encoding="utf-8") as stream:
        data = yaml.load(stream, Loader=ConfigLoader)
    # 旧版束流清单可沿用模块配置中的几何和目录；每个路径都相对于实际定义它的文件。
    if not isinstance(data, dict):
        raise ValueError(f"{path} must contain one configuration mapping")
    geometry_file = path if "geometry" in data else DEFAULT_CONFIG
    path_base = path.parent if "paths" in data else DEFAULT_CONFIG.parent
    additions = ("geometry", "paths", "seed_stride", "physics_list")
    if path != DEFAULT_CONFIG and any(name not in data for name in additions):
        defaults = yaml.load(DEFAULT_CONFIG.read_text(encoding="utf-8"), Loader=ConfigLoader)
        for name in additions:
            data.setdefault(name, defaults[name])
    check_fields(data, ("events", "chunk_size", "samples", *additions), path)
    physics_list = data["physics_list"]
    if not isinstance(physics_list, str) or not physics_list.strip() or "\0" in physics_list:
        raise ValueError("physics_list must be a Geant4 reference physics list name")
    geometry = Geometry.from_mapping(data["geometry"])
    events = positive_int(data["events"] if events is None else events, "events")
    chunk_size = positive_int(data["chunk_size"] if chunk_size is None else chunk_size, "chunk_size")
    stride = positive_int(data["seed_stride"], "seed_stride")
    paths = data["paths"]
    check_fields(paths, ("output_dir", "parts_dir", "build_dir"), "paths",
                 optional=("gdml_file", "model_pdf", "shower_pdf"))
    if any(not isinstance(value, str) or not value.strip() for value in paths.values()):
        raise ValueError("paths must contain directory names")
    dirs = {name: (path_base / value.format(events=events)).resolve() for name, value in paths.items()}
    if run_dir is not None:
        for key in ("output_dir", "parts_dir"):
            dirs[key] = Path(run_dir).resolve() / dirs[key].name
    if not isinstance(data["samples"], dict) or not data["samples"]:
        raise ValueError("samples must contain at least one named beam")
    samples = {}
    for name, row in data["samples"].items():
        if not re.fullmatch(r"[a-zA-Z0-9][a-zA-Z0-9_-]*", name):
            raise ValueError(f"invalid sample name {name!r}: use letters, digits, '_' or '-'")
        check_fields(row, ("pdg", "kinetic_GeV", "seed"), name)
        pdg = row["pdg"]
        if type(pdg) is not int or pdg not in (22, 11, 211, 111):
            raise ValueError(f"{name}.pdg must be 22, 11, 211 or 111")
        energy = row["kinetic_GeV"]
        if type(energy) not in (int, float) or not 0 < energy <= sys.float_info.max:
            raise ValueError(f"{name}.kinetic_GeV must be a positive finite number")
        seed = positive_int(row["seed"], f"{name}.seed")
        if seed + stride * ((events - 1) // chunk_size) > INT_MAX:
            raise ValueError(f"{name}: final shard seed exceeds {INT_MAX}")
        samples[name] = Beam(pdg, float(energy), seed)
    gdml = dirs.get("gdml_file", dirs["build_dir"] / "detector.gdml")
    return RunConfig(events, chunk_size, stride, physics_list, samples,
                     Path(output_dir).resolve() if output_dir else dirs["output_dir"],
                     Path(parts_dir).resolve() if parts_dir else dirs["parts_dir"],
                     dirs["build_dir"], geometry, geometry_file,
                     gdml, dirs.get("model_pdf", gdml.with_name(gdml.stem + "-model.pdf")),
                     dirs.get("shower_pdf", gdml.with_name("shower-event.pdf")))


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("config", type=Path)
    group = parser.add_mutually_exclusive_group()
    for field in ("build_dir", "geometry_file", "gdml_file", "model_pdf", "shower_pdf"):
        group.add_argument("--" + field.replace("_", "-"), dest="path_field", action="store_const", const=field)
    args = parser.parse_args()
    try:
        run = read_config(args.config)
        print(getattr(run, args.path_field) if args.path_field else " ".join(run.samples))
    except (KeyError, OSError, ValueError, yaml.YAMLError) as exc:
        parser.exit(1, f"{args.config}: {exc}\n")
