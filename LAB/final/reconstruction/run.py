"""从本模块配置运行能量/位置刻度、逐事例重建和独立样本检验。"""
import argparse
from dataclasses import dataclass
from math import isfinite
import os
from pathlib import Path

import ROOT

from reconstruction.calibration import fit_calibration
from reconstruction.events import reconstruct_file
from reconstruction.performance import analyze
from shared.config import load_yaml, resolve_path
from shared.rootio import write_json


@dataclass(frozen=True)
class Settings:
    raw_dir: Path
    events_dir: Path
    calibration: Path
    report: Path
    figures: dict[str, Path]
    photons: list[str]
    additional: list[str]
    reference_depth_mm: float
    window_radius_cells: int
    harmonics_order: int
    comparison_photon: str


def read_settings(path):
    """将 YAML 转为 Settings。run_dir 相对配置文件，各数据目录相对 run_dir，图名相对 figures_dir。

    环境变量传入的相对路径从调用 Python 的工作目录解析。
    """
    cfg = load_yaml(path)
    base = resolve_path(path, cfg["paths"]["run_dir"])
    if os.environ.get("OUT"):
        base = Path(os.environ["OUT"]).resolve()

    def resolve(directory, value):
        return (directory / Path(value).expanduser()).resolve()

    paths = {key: resolve(base, cfg["paths"][key])
             for key in ("raw_dir", "events_dir", "calibration", "report", "figures_dir")}
    for key, variable in (("raw_dir", "DATA"), ("events_dir", "RECO"),
                          ("calibration", "CALIBRATION"), ("figures_dir", "FIGURES")):
        if os.environ.get(variable):
            paths[key] = Path(os.environ[variable]).resolve()
    if os.environ.get("RESULTS"):
        paths["report"] = Path(os.environ["RESULTS"]).resolve() / paths["report"].name
    figures_dir = paths.pop("figures_dir")
    figures = {key: resolve(figures_dir, filename) for key, filename in cfg["figures"].items()}
    photons = cfg["samples"]["calibration_photons"]
    additional = cfg["samples"]["additional"]
    if not isinstance(photons, list) or not isinstance(additional, list):
        raise ValueError("calibration_photons and additional must be sample lists")
    names = photons + additional
    if any(not name or name == ".." or Path(name).name != name for name in names):
        raise ValueError("Sample names must be file stems")
    source_files = {(paths["raw_dir"] / f"{name}.root").resolve() for name in names}
    source_files.add(path.resolve())
    destinations = [paths["calibration"], paths["report"], *(paths["events_dir"] / f"{n}.root" for n in names)]
    destinations.extend(figure.with_suffix(ext) for figure in figures.values() for ext in (".png", ".pdf"))
    outputs = {p.resolve() for p in destinations}
    if len(outputs) != len(destinations) or not outputs.isdisjoint(source_files):
        raise ValueError("Raw inputs and reconstruction products must have separate paths")
    cluster = cfg["clustering"]
    radius, order = cluster["window_radius_cells"], cluster["position_harmonics"]
    if type(radius) is not int or radius < 0 or type(order) is not int or order <= 0:
        raise ValueError("Expected a nonnegative integer window radius and positive harmonic order")
    return Settings(**paths, figures=figures, photons=photons, additional=additional,
                    reference_depth_mm=cluster["reference_depth_mm"],
                    window_radius_cells=radius, harmonics_order=order,
                    comparison_photon=cfg["samples"]["comparison_photon"])


def photon_beams(directory, names):
    """读取光子真值，按能量排列各刻度点；各文件内所有事例还会逐行核验。"""
    energies = {}
    for name in names:
        path = directory / f"{name}.root"
        with ROOT.TFile.Open(str(path), "READ") as source:
            tree = source.Get("events")
            if not tree or tree.GetEntry(0) <= 0:
                raise ValueError(f"{path}: missing first event")
            energy = float(tree.energy)
        if not isfinite(energy) or energy <= 0 or energy in energies.values():
            raise ValueError(f"{path}: expected a positive, distinct calibration energy")
        energies[name] = energy
    return dict(sorted(energies.items(), key=lambda entry: entry[1]))


def run(stage, cfg):
    """完整运行依次拟合刻度、写各样本的重建 ROOT、用留出的光子评价分辨率。"""
    if stage != "apply-calibration":
        minimum = 2 if stage == "calibrate" else 3
        if len(cfg.photons) < minimum:
            raise ValueError(f"{stage} requires at least {minimum} photon energies")
        # 独立评价时从重建 ROOT 取束流能量，完整运行从模拟 ROOT 读一次，供两次拟合共用
        directory = cfg.events_dir if stage == "resolution" else cfg.raw_dir
        photons = photon_beams(directory, cfg.photons)
    if stage in ("reconstruct", "calibrate"):
        constants = fit_calibration(cfg.raw_dir, photons, cfg.reference_depth_mm,
                                    cfg.window_radius_cells, cfg.harmonics_order)
        write_json(cfg.calibration, constants)
    if stage in ("reconstruct", "apply-calibration"):
        for name in cfg.photons + cfg.additional:
            filename = f"{name}.root"
            reconstruct_file(cfg.raw_dir / filename, cfg.calibration, cfg.events_dir / filename,
                             cfg.reference_depth_mm, cfg.window_radius_cells, cfg.harmonics_order)
    if stage in ("reconstruct", "resolution"):
        analyze(cfg.events_dir, cfg.calibration, cfg.report, cfg.figures, photons, cfg.comparison_photon)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("stage", choices=("reconstruct", "calibrate", "apply-calibration", "resolution"))
    parser.add_argument("--config", type=Path, required=True)
    args = parser.parse_args()
    run(args.stage, read_settings(args.config))
