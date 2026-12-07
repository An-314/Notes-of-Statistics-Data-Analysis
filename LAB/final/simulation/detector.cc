#include "detector.hh"
#include "G4Box.hh"
#include "G4LogicalVolume.hh"
#include "G4NistManager.hh"
#include "G4PVPlacement.hh"
#include "G4Step.hh"
#include "G4SystemOfUnits.hh"
#include <cmath>
#include <stdexcept>

namespace {
/// 创建指定材料的方截面逻辑体：width和thickness是以mm计的全尺寸，G4Box需要半尺寸
G4LogicalVolume *box(const G4String &name, double width, double thickness,
                     G4Material *material) {
  auto solid =
      new G4Box(name, width * mm / 2, width * mm / 2, thickness * mm / 2);
  return new G4LogicalVolume(solid, material, name);
}

/// 在母体局部坐标 (x,y,z)（mm）处放置子体的中心
void place(G4LogicalVolume *daughter, G4LogicalVolume *mother, double x,
           double y, double z, int copy) {
  new G4PVPlacement(nullptr, G4ThreeVector(x * mm, y * mm, z * mm), daughter,
                    daughter->GetName(), mother, false, copy, false);
}
} // namespace

G4VPhysicalVolume *Detector::Construct() {
  auto nist = G4NistManager::Instance();
  auto background = nist->FindOrBuildMaterial(g.world_material);
  auto scint = nist->FindOrBuildMaterial(g.scintillator_material);
  auto absorberMaterial = nist->FindOrBuildMaterial(g.absorber_material);
  if (!background || !scint || !absorberMaterial)
    throw std::runtime_error("Missing material");

  // 世界体的纵向尺寸必须足够大，以容纳光源、SPD、铅转换层、PS和ECAL，并留出末端空隙
  const double worldLength =
      2 * (std::abs(g.sourceZ()) + g.world_end_margin_mm);
  auto world = box("World", g.world_width_mm, worldLength, background);
  auto physicalWorld = new G4PVPlacement(nullptr, G4ThreeVector(), world,
                                         "World", nullptr, false, 0);
  const double tile = g.cellWidth();
  spd = box("SPD", tile, g.spd_thickness_mm, scint);
  ps = box("PS", tile, g.ps_thickness_mm, scint);
  auto converter = box("Converter", g.gridWidth(), g.converter_thickness_mm,
                       absorberMaterial);
  place(converter, world, 0, 0,
        g.converterFront() + g.converter_thickness_mm / 2, 0);

  auto tower = box("Tower", tile, g.ecalThickness(), background);
  auto absorber =
      box("Absorber", tile, g.absorber_thickness_mm, absorberMaterial);
  ecal = box("EcalScint", tile, g.scintillator_thickness_mm, scint);
  // 塔的局部 z=0 在塔中心：每组从上游起先放吸收层，再放闪烁体
  for (int layer = 0; layer < g.ecal_layers; ++layer) {
    const double front = -g.ecalThickness() / 2 + layer * g.layerThickness();
    place(absorber, tower, 0, 0, front + g.absorber_thickness_mm / 2, layer);
    place(ecal, tower, 0, 0,
          front + g.absorber_thickness_mm + g.scintillator_thickness_mm / 2,
          layer);
  }
  for (int iy = 0; iy < g.cells_per_side; ++iy) {
    for (int ix = 0; ix < g.cells_per_side; ++ix) {
      const int cell = g.cells_per_side * iy + ix;
      // 面向阵列看，从左上角按行编号
      const double x = g.cellCenter(ix);
      const double y = -g.cellCenter(iy);
      place(spd, world, x, y, g.spdFront() + g.spd_thickness_mm / 2, cell);
      place(ps, world, x, y, g.psFront() + g.ps_thickness_mm / 2, cell);
      place(tower, world, x, y, g.ecalFront() + g.ecalThickness() / 2, cell);
    }
  }
  return physicalWorld;
}

Deposit Detector::identify(const G4Step &step) const {
  const auto &touch = step.GetPreStepPoint()->GetTouchableHandle();
  const auto logical = touch->GetVolume()->GetLogicalVolume();
  if (logical == spd)
    return {touch->GetCopyNumber(0), Deposit::SPD};
  if (logical == ps)
    return {touch->GetCopyNumber(0), Deposit::PS};
  // ECAL闪烁层嵌在塔里：深度1的母塔编号是横向格号
  if (logical == ecal)
    return {touch->GetCopyNumber(1), Deposit::ECAL};
  return {-1, Deposit::none};
}
