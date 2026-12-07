#include "actions.hh"
#include "G4Event.hh"
#include "G4ParticleGun.hh"
#include "G4ParticleTable.hh"
#include "G4RunManager.hh"
#include "G4Step.hh"
#include "G4SystemOfUnits.hh"
#include "G4UserEventAction.hh"
#include "G4UserSteppingAction.hh"
#include "G4VUserPrimaryGeneratorAction.hh"
#include "Randomize.hh"
#include "TTree.h"
#include "detector.hh"
#include "readout.hh"
#include <algorithm>
#include <cmath>
#include <stdexcept>

namespace {
class Primary final : public G4VUserPrimaryGeneratorAction {
public:
  /// 绑定束流真值记录，将粒子枪设为每次发射一个初级粒子
  Primary(Event &record, double halfAngle)
      : e(record), gun(1), coneAngle(halfAngle) {}

  /// 为当前事例生成初级顶点：按记录设置粒子种类、动能（GeV）和源点（mm），并保存入射单位方向
  void GeneratePrimaries(G4Event *target) override {
    auto definition = G4ParticleTable::GetParticleTable()->FindParticle(e.pdg);
    if (!definition)
      throw std::runtime_error("Primary PDG missing from physics list");
    gun.SetParticleDefinition(definition);
    gun.SetParticleEnergy(e.energy * GeV);
    gun.SetParticlePosition({e.x0 * mm, e.y0 * mm, e.z0 * mm});
    e.dx = 0.;
    e.dy = 0.;
    e.dz = 1.;
    if (e.pdg != 111) {
      // π⁰沿+z垂直入射；其余束流均匀抽取cosθ和φ，使方向在配置的圆锥内按立体角均匀
      e.dz = 1 - G4UniformRand() * (1 - std::cos(coneAngle));
      const double sine = std::sqrt(std::max(0., 1 - e.dz * e.dz));
      const double phi = CLHEP::twopi * G4UniformRand();
      e.dx = sine * std::cos(phi);
      e.dy = sine * std::sin(phi);
    }
    gun.SetParticleMomentumDirection({e.dx, e.dy, e.dz});
    gun.GeneratePrimaryVertex(target);
  }

private:
  Event &e;
  G4ParticleGun gun;
  double coneAngle;
};

class Events final : public G4UserEventAction {
public:
  /// 关联事例缓冲区和已绑定该缓冲区的ROOT树
  Events(Event &record, TTree &events) : e(record), t(events) {}

  /// 在本事例开始输运前清零各格沉积，保留粒子枪已写入的真值
  void BeginOfEventAction(const G4Event *) override { e.clearHits(); }

  /// 本事例的所有径迹跟踪结束后，记录本次运行内的事例编号并写入一行
  void EndOfEventAction(const G4Event *ev) override {
    if (ev->IsAborted())
      throw std::runtime_error("Aborted physics event");
    e.event = ev->GetEventID();
    if (t.Fill() < 0)
      throw std::runtime_error("ROOT event write failed");
  }

private:
  Event &e;
  TTree &t;
};

class Scoring final : public G4UserSteppingAction {
public:
  /// 关联读出几何和当前事例的沉积缓冲区
  Scoring(Event &record, const Detector &detector) : e(record), d(detector) {}

  /// Geant4每输运一步调用一次，将各径迹在闪烁体内的正能量沉积（MeV）加到所属格
  void UserSteppingAction(const G4Step *step) override {
    const double energy = step->GetTotalEnergyDeposit() / MeV;
    if (energy <= 0.)
      return;
    const Deposit hit = d.identify(*step);
    if (hit.channel == Deposit::none)
      return;
    if (hit.cell < 0 || static_cast<std::size_t>(hit.cell) >= e.ecal.size())
      throw std::runtime_error("Invalid cell ID");
    switch (hit.channel) {
    case Deposit::SPD:
      e.spd[hit.cell] += energy;
      break;
    case Deposit::PS:
      e.ps[hit.cell] += energy;
      break;
    case Deposit::ECAL: {
      e.ecal[hit.cell] += energy;
      // 用步中点的全局z近似沉积位置：ecz累加ΔE·z（MeV·mm），除以该塔总沉积可得纵向质心
      const double z = (step->GetPreStepPoint()->GetPosition().z() +
                        step->GetPostStepPoint()->GetPosition().z()) /
                       (2 * mm);
      e.ecz[hit.cell] += energy * z;
      break;
    }
    case Deposit::none:
      break;
    }
  }

private:
  Event &e;
  const Detector &d;
};

} // namespace

void registerPrimary(G4RunManager &run, Event &e, double coneAngle) {
  run.SetUserAction(new Primary(e, coneAngle));
}

void registerActions(G4RunManager &run, Event &e, TTree &tree,
                     const Detector &detector, double coneAngle) {
  registerPrimary(run, e, coneAngle);
  run.SetUserAction(new Events(e, tree));
  run.SetUserAction(new Scoring(e, detector));
}
