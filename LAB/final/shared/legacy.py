"""旧版 ROOT 文件省略的固定字段。新模拟的配置和写出过程独立于此处。"""
from functools import cache
import json
from pathlib import Path


@cache
def legacy_geometry():
    """读取 v1 格式中的隐含尺寸和材料，供校验归档文件与比较新旧数据使用。"""
    return json.loads(Path(__file__).with_name("geometry-v1.json").read_text(encoding="utf-8"))
