"""各阶段配置共用的 YAML 读取和相对路径解析。"""
from pathlib import Path

import yaml


def load_yaml(path):
    """读一个以键值映射为顶层的 UTF-8 YAML 文件。"""
    with Path(path).open(encoding="utf-8") as stream:
        config = yaml.safe_load(stream)
    if not isinstance(config, dict):
        raise ValueError(f"{path}: expected a YAML mapping")
    return config


def resolve_path(config_file, value):
    """配置中的相对路径从该 YAML 所在目录起算，绝对路径保留原位置。"""
    if not isinstance(value, (str, Path)) or not str(value).strip():
        raise ValueError(f"{config_file}: expected a nonempty path")
    return (Path(config_file).resolve().parent / Path(value).expanduser()).resolve()
