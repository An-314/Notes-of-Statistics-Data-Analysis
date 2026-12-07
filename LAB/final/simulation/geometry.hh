#pragma once
#include <filesystem>
#include <string>

/// 几何输入来自模拟配置
struct Geometry {
  int cells_per_side, ecal_layers; // 每层横向格数、ECAL层数
  double pitch_mm, tile_gap_mm;    // 格距、相邻格间的间隙
  double spd_thickness_mm, converter_thickness_mm,
      ps_thickness_mm; // SPD、铅转换层、PS厚度
  double spd_converter_gap_mm, converter_ps_gap_mm,
      ps_ecal_gap_mm; // SPD-铅、铅-PS、PS-ECAL间隙
  double absorber_thickness_mm,
      scintillator_thickness_mm; // ECAL吸收层、闪烁层厚度
  double source_distance_mm, cone_half_angle_rad, world_width_mm,
      world_end_margin_mm; // 光源到SPD入射面距离、束流锥角、世界体宽度、末端空隙
  std::string world_material, absorber_material,
      scintillator_material; // 世界体、ECAL吸收层、闪烁层材料

  /// 从模拟清单读取几何与束流角度
  explicit Geometry(const std::filesystem::path &manifest);
  int cells() const { return cells_per_side * cells_per_side; }
  double cellWidth() const { return pitch_mm - tile_gap_mm; }
  double gridWidth() const { return cells_per_side * pitch_mm; }
  double cellCenter(int column) const {
    return (column - (cells_per_side - 1) / 2.0) * pitch_mm;
  }
  double layerThickness() const {
    return absorber_thickness_mm + scintillator_thickness_mm;
  }
  double ecalThickness() const { return ecal_layers * layerThickness(); }

  /// 从 SPD 入射面到 ECAL 后表面的距离，包括三个上游部件和它们之间的间隙。
  double length() const {
    return spd_thickness_mm + spd_converter_gap_mm + converter_thickness_mm +
           converter_ps_gap_mm + ps_thickness_mm + ps_ecal_gap_mm +
           ecalThickness();
  }
  double spdFront() const { return -length() / 2; }
  double converterFront() const {
    return spdFront() + spd_thickness_mm + spd_converter_gap_mm;
  }
  double psFront() const {
    return converterFront() + converter_thickness_mm + converter_ps_gap_mm;
  }
  double ecalFront() const {
    return psFront() + ps_thickness_mm + ps_ecal_gap_mm;
  }
  double sourceZ() const { return spdFront() - source_distance_mm; }
};
