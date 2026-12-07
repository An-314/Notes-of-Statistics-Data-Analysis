#pragma once
#include "G4VUserDetectorConstruction.hh"
#include "geometry.hh"

class G4LogicalVolume;
class G4Step;

/// 一步沉积所属的读出层和横向格号；无读出的体积对应 {−1, none}
struct Deposit {
  int cell;
  enum Channel { none, SPD, PS, ECAL } channel;
};

class Detector final : public G4VUserDetectorConstruction {
public:
  /// 保存本次运行的几何参数，供初始化时构建探测器
  explicit Detector(const Geometry &config) : g(config) {}
  /// Geant4在初始化时调用此函数：按束流方向放置SPD、铅转换层、PS和ECAL，返回世界物理体
  G4VPhysicalVolume *Construct() override;
  /// 用步起点所在体积及其副本编号定位读出格，供逐步计分使用
  Deposit identify(const G4Step &step) const;

private:
  Geometry g;
  G4LogicalVolume *spd = nullptr, *ps = nullptr, *ecal = nullptr;
};
