#include "readout.hh"
#include "G4Version.hh"
#include "TNamed.h"
#include "TTree.h"
#include "geometry.hh"
#include <algorithm>
#include <stdexcept>

void Event::bind(TTree &t) {
  t.Branch("event", &event, "event/I");
  t.Branch("pdg", &pdg, "pdg/I");
  t.Branch("energy", &energy, "energy/D");
  t.Branch("x0", &x0, "x0/D");
  t.Branch("y0", &y0, "y0/D");
  t.Branch("z0", &z0, "z0/D");
  t.Branch("dx", &dx, "dx/D");
  t.Branch("dy", &dy, "dy/D");
  t.Branch("dz", &dz, "dz/D");
  // 保持固定长度的 Double_t 数组分支，长度来自当前几何。
  auto cells = [&t](const std::string &name, std::vector<double> &values) {
    const auto leaf = name + "[" + std::to_string(values.size()) + "]/D";
    t.Branch(name.c_str(), values.data(), leaf.c_str());
  };
  cells("spd", spd);
  cells("ps", ps);
  cells("ecal", ecal);
  cells("ecz", ecz);
}

void Event::clearHits() {
  for (auto *channel : {&spd, &ps, &ecal, &ecz})
    std::fill(channel->begin(), channel->end(), 0.0);
}

void writeGeometry(const Geometry &g, int seed, int requested,
                   const char *physicsList) {
  TTree geo("geometry", "Uniform grid in mm; z faces in world coordinates");
  // 存各层朝向粒子源的前表面，后续可用同一套坐标把入射方向投影到指定平面。
  double spd = g.spdFront(), converter = g.converterFront(), ps = g.psFront();
  double ecal = g.ecalFront(), length = g.length();
  auto inputs = g;
  geo.Branch("cells_per_side", &inputs.cells_per_side);
  geo.Branch("ecal_layers", &inputs.ecal_layers);
  geo.Branch("pitch_mm", &inputs.pitch_mm);
  geo.Branch("tile_gap_mm", &inputs.tile_gap_mm);
  geo.Branch("spd_thickness_mm", &inputs.spd_thickness_mm);
  geo.Branch("converter_thickness_mm", &inputs.converter_thickness_mm);
  geo.Branch("ps_thickness_mm", &inputs.ps_thickness_mm);
  geo.Branch("spd_converter_gap_mm", &inputs.spd_converter_gap_mm);
  geo.Branch("converter_ps_gap_mm", &inputs.converter_ps_gap_mm);
  geo.Branch("ps_ecal_gap_mm", &inputs.ps_ecal_gap_mm);
  geo.Branch("absorber_thickness_mm", &inputs.absorber_thickness_mm);
  geo.Branch("scintillator_thickness_mm", &inputs.scintillator_thickness_mm);
  geo.Branch("source_distance_mm", &inputs.source_distance_mm);
  geo.Branch("cone_half_angle_rad", &inputs.cone_half_angle_rad);
  geo.Branch("world_width_mm", &inputs.world_width_mm);
  geo.Branch("world_end_margin_mm", &inputs.world_end_margin_mm);
  geo.Branch("spd_front_mm", &spd, "spd_front_mm/D");
  geo.Branch("converter_front_mm", &converter, "converter_front_mm/D");
  geo.Branch("ps_front_mm", &ps, "ps_front_mm/D");
  geo.Branch("ecal_front_mm", &ecal, "ecal_front_mm/D");
  geo.Branch("length_mm", &length, "length_mm/D");
  geo.Branch("seed", &seed, "seed/I");
  geo.Branch("requested", &requested, "requested/I");
  if (geo.Fill() < 0 || geo.Write() <= 0)
    throw std::runtime_error("Geometry write failed");
  TNamed physics("physics_list", physicsList);
  TNamed version("geant4_version", G4Version.c_str());
  TNamed world("world_material", g.world_material.c_str());
  TNamed absorber("absorber_material", g.absorber_material.c_str());
  TNamed scintillator("scintillator_material", g.scintillator_material.c_str());
  if (physics.Write() <= 0 || version.Write() <= 0 || world.Write() <= 0 ||
      absorber.Write() <= 0 || scintillator.Write() <= 0)
    throw std::runtime_error("Metadata write failed");
}
