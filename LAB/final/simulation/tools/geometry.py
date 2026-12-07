"""模拟清单中的基本尺寸，以及校验 ROOT 几何所需的全局坐标。"""
from dataclasses import dataclass, fields
from math import isfinite, isqrt, pi
from sys import float_info


@dataclass(frozen=True)
class Geometry:
    """长度均为 mm。层数、材料名和束流半角分别使用整数、字符串和 rad。"""

    cells_per_side: int
    ecal_layers: int
    pitch_mm: float
    tile_gap_mm: float
    spd_thickness_mm: float
    spd_converter_gap_mm: float
    converter_thickness_mm: float
    converter_ps_gap_mm: float
    ps_thickness_mm: float
    ps_ecal_gap_mm: float
    absorber_thickness_mm: float
    scintillator_thickness_mm: float
    source_distance_mm: float
    cone_half_angle_rad: float
    world_width_mm: float
    world_end_margin_mm: float
    world_material: str
    absorber_material: str
    scintillator_material: str

    @classmethod
    def from_mapping(cls, values):
        """校验几何参数，使所有盒子有正尺寸，探测器和前向源均在世界体内。"""
        required = {f.name for f in fields(cls)}
        if not isinstance(values, dict) or set(values) != required:
            raise ValueError(f"geometry requires fields: {', '.join(sorted(required))}")
        values = dict(values)
        for f in fields(cls):
            v = values[f.name]
            if f.type is int:
                if type(v) is not int or not 0 < v <= 2**31 - 1:
                    raise ValueError(f"geometry.{f.name} must be a positive integer")
            elif f.type is str:
                if not isinstance(v, str) or not v.strip():
                    raise ValueError(f"geometry.{f.name} requires a Geant4 material name")
            else:
                if type(v) not in (int, float) or not 0 <= v <= float_info.max:
                    raise ValueError(f"geometry.{f.name} must be a finite nonnegative length or angle")
                if v == 0 and not (f.name.endswith("gap_mm") or f.name == "cone_half_angle_rad"):
                    raise ValueError(f"geometry.{f.name} must be positive")
                values[f.name] = float(v)
        g = cls(**values)
        if g.cells_per_side > isqrt(2**31 - 1):
            raise ValueError("cell count exceeds the ROOT fixed-array limit")
        if g.tile_gap_mm >= g.pitch_mm or g.cells_per_side * g.pitch_mm >= g.world_width_mm:
            raise ValueError("tiles must have positive width and the array must fit inside the world")
        if g.cone_half_angle_rad >= pi / 2:
            raise ValueError("cone_half_angle_rad must be smaller than pi/2")
        world_length = g.faces()["length_mm"] + 2 * (g.source_distance_mm + g.world_end_margin_mm)
        if not isfinite(world_length):
            raise ValueError("the computed world length must be finite")
        return g

    def faces(self):
        """从各层全厚度逐层求前表面坐标，探测器中点为世界坐标原点。"""
        ecal = self.ecal_layers * (self.absorber_thickness_mm + self.scintillator_thickness_mm)
        spd_to_converter = self.spd_thickness_mm + self.spd_converter_gap_mm
        converter_to_ps = self.converter_thickness_mm + self.converter_ps_gap_mm
        ps_to_ecal = self.ps_thickness_mm + self.ps_ecal_gap_mm
        length = spd_to_converter + converter_to_ps + ps_to_ecal + ecal
        front = -length / 2
        converter = front + spd_to_converter
        ps = converter + converter_to_ps
        return dict(spd_front_mm=front, converter_front_mm=converter,
                    ps_front_mm=ps, ecal_front_mm=ps + ps_to_ecal, length_mm=length)
