#include "geometry.hh"
#include <yaml-cpp/yaml.h>

/// Python 调度器在开始输运前已检查取值范围；工作进程只取同一清单中的几何字段。
Geometry::Geometry(const std::filesystem::path &manifest) {
  const auto config = YAML::LoadFile(manifest.string())["geometry"];
  cells_per_side = config["cells_per_side"].as<int>();
  ecal_layers = config["ecal_layers"].as<int>();
  pitch_mm = config["pitch_mm"].as<double>();
  tile_gap_mm = config["tile_gap_mm"].as<double>();
  spd_thickness_mm = config["spd_thickness_mm"].as<double>();
  spd_converter_gap_mm = config["spd_converter_gap_mm"].as<double>();
  converter_thickness_mm = config["converter_thickness_mm"].as<double>();
  converter_ps_gap_mm = config["converter_ps_gap_mm"].as<double>();
  ps_thickness_mm = config["ps_thickness_mm"].as<double>();
  ps_ecal_gap_mm = config["ps_ecal_gap_mm"].as<double>();
  absorber_thickness_mm = config["absorber_thickness_mm"].as<double>();
  scintillator_thickness_mm = config["scintillator_thickness_mm"].as<double>();
  source_distance_mm = config["source_distance_mm"].as<double>();
  cone_half_angle_rad = config["cone_half_angle_rad"].as<double>();
  world_width_mm = config["world_width_mm"].as<double>();
  world_end_margin_mm = config["world_end_margin_mm"].as<double>();
  world_material = config["world_material"].as<std::string>();
  absorber_material = config["absorber_material"].as<std::string>();
  scintillator_material = config["scintillator_material"].as<std::string>();
}
