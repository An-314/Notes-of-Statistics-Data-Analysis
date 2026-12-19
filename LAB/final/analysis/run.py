"""从本模块 YAML 读取重建数据文件和分析参数，执行一次 PID 或 π⁰ 分析。"""
import argparse
from pathlib import Path

from shared.config import load_yaml, resolve_path
from shared.rootio import write_json


def plan_outputs(tasks, config, results, figures):
    """在写文件前核对本次任务共用的输出空间，包括每张图的配套 PDF。"""
    owners, plans = {}, {}
    for task in tasks:
        options = config[task]["outputs"]
        report = results / options["report"]
        if report.suffix != ".json":
            raise ValueError(f"Expected a JSON report path: {report}")
        plots = {name: figures / filename for name, filename in options.items() if name != "report"}
        targets = [(report, "report")]
        for name, path in plots.items():
            if path.suffix != ".png":
                raise ValueError(f"Expected a .png figure path (a companion PDF is also written): {path}")
            targets.extend([(path, name), (path.with_suffix(".pdf"), name)])
        for path, name in targets:
            path = path.resolve()
            label = f"{task}.{name}"
            if path in owners:
                raise ValueError(f"Output collision: {owners[path]} and {label} both write {path}")
            owners[path] = label
        plans[task] = report, plots
    return plans


def run(task, config_path, *, check_both=False, run_dir=None, inputs=None, results=None, figures=None):
    """按 config_path 中的目录与文件名读写；显式目录参数供已有 Make 调用使用。"""
    config = load_yaml(config_path)
    paths = config["paths"]
    options = config[task]
    configured = {name: resolve_path(config_path, paths[name]) for name in ("inputs", "results", "figures")}
    if run_dir:
        configured = {name: run_dir / path.name for name, path in configured.items()}
    inputs = inputs or configured["inputs"]
    results = results or configured["results"]
    figures = figures or configured["figures"]
    tasks = ("pid", "pi0") if check_both else (task,)
    report, plots = plan_outputs(tasks, config, results, figures)[task]
    for path in plots.values():
        path.parent.mkdir(parents=True, exist_ok=True)

    if task == "pid":
        from .pid import run_pid
        samples = {name: inputs / filename for name, filename in options["samples"].items()}
        summary = run_pid(samples, options, plots)
    else:
        from .pi0 import run_pi0
        summary = run_pi0(inputs / options["sample"], options, plots)
    write_json(report, summary)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("task", choices=("pid", "pi0"))
    parser.add_argument("config", type=Path)
    parser.add_argument("--check-both", action="store_true", help="Check output paths for both scheduled analyses")
    parser.add_argument("--run-dir", type=Path, help="Use configured directory names below this run directory")
    for key in ("inputs", "results", "figures"):
        parser.add_argument(f"--{key}", type=Path)
    args = parser.parse_args()
    run(args.task, args.config, check_both=args.check_both, run_dir=args.run_dir,
        inputs=args.inputs, results=args.results, figures=args.figures)
