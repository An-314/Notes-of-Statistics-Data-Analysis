#include "actions.hh"
#include "detector.hh"
#include "readout.hh"
#include "G4Event.hh"
#include "G4EventManager.hh"
#include "G4PhysListFactory.hh"
#include "G4RunManager.hh"
#include "G4RunManagerKernel.hh"
#include "G4SystemOfUnits.hh"
#include "G4TrackingManager.hh"
#include "G4TrajectoryContainer.hh"
#include "G4UserEventAction.hh"
#include "G4VTrajectory.hh"
#include "G4VTrajectoryPoint.hh"
#include "Randomize.hh"
#ifdef SHASHLIK_HAS_GDML
#include "G4GDMLParser.hh"
#endif
#include "TFile.h"
#include "TTree.h"
#include <filesystem>
#include <iostream>
#include <stdexcept>
#include <string>
#include <vector>

namespace {
/// 从当前探测器的实际物理体树导出 ROOT 显示用的 GDML。
void exportGeometry(const Geometry &geometry, const std::filesystem::path &path) {
#ifdef SHASHLIK_HAS_GDML
  if (path.extension() != ".gdml")
    throw std::invalid_argument("Geometry output must have the .gdml extension.");
  if (path.has_parent_path()) std::filesystem::create_directories(path.parent_path());
  G4RunManager run;
  run.SetUserInitialization(new Detector(geometry));
  run.InitializeGeometry();
  auto world = G4RunManagerKernel::GetRunManagerKernel()->GetCurrentWorld();
  G4GDMLParser writer;
  writer.SetOutputFileOverwrite(true);
  writer.Write(path.string(), world);
#else
  throw std::runtime_error("Geometry export requires Geant4 with GDML support.");
#endif
}

/// 单事例的径迹在事例结束时才完整。直接读取内核保存的轨迹点，无需另做输运或拟合。
class WriteTrajectories final : public G4UserEventAction {
public:
  WriteTrajectories(TFile &file, Event &beam) : output(file), primary(beam) {}

  /// 在 Geant4 释放事例前，逐 track 遍历全部轨迹点；每个坐标向量对应一条折线。
  void EndOfEventAction(const G4Event *event) override {
    auto *trajectories = event->GetTrajectoryContainer();
    if (event->IsAborted() || !trajectories || trajectories->entries() == 0)
      throw std::runtime_error("No complete Geant4 trajectories in this event.");
    primary.event = event->GetEventID();
    output.cd();
    int id, parent, pdg;
    double charge, momentum;
    std::vector<double> x, y, z;
    TTree tracks("tracks", "Geant4 trajectories; one row per track; world coordinates in mm");
    tracks.Branch("id", &id);
    tracks.Branch("parent", &parent);
    tracks.Branch("pdg", &pdg);
    tracks.Branch("charge_e", &charge);
    tracks.Branch("p0_MeV", &momentum);
    tracks.Branch("x_mm", &x);
    tracks.Branch("y_mm", &y);
    tracks.Branch("z_mm", &z);
    for (std::size_t i = 0; i < trajectories->entries(); ++i) {
      const auto *track = (*trajectories)[i];
      id = track->GetTrackID();
      parent = track->GetParentID();
      pdg = track->GetPDGEncoding();
      charge = track->GetCharge() / eplus;
      momentum = track->GetInitialMomentum().mag() / MeV;
      x.clear();
      y.clear();
      z.clear();
      for (int j = 0; j < track->GetPointEntries(); ++j) {
        const auto position = track->GetPoint(j)->GetPosition();
        x.push_back(position.x() / mm);
        y.push_back(position.y() / mm);
        z.push_back(position.z() / mm);
      }
      if (tracks.Fill() < 0) throw std::runtime_error("Failed to write track.");
    }
    if (tracks.Write() <= 0) throw std::runtime_error("Failed to write tracks tree.");
  }

private:
  TFile &output;
  Event &primary;
};

/// 使用与生产模拟相同的几何、物理列表、源点、方向采样及首批种子。额外保存一个事例的径迹。
void exportTracks(const Geometry &geometry, const std::string &physicsList,
                  int pdg, double energyGeV, int seed, const char *destination) {
  G4PhysListFactory physics(0);
  if (!physics.IsReferencePhysList(physicsList))
    throw std::invalid_argument("Unknown Geant4 reference physics list: " + physicsList);
  Event beam(geometry.cells());
  beam.pdg = pdg;
  beam.energy = energyGeV;
  beam.z0 = geometry.sourceZ();
  TFile output(destination, "CREATE");
  if (output.IsZombie()) throw std::runtime_error("Could not create trajectory ROOT file.");
  G4Random::setTheSeed(seed);
  G4RunManager run;
  run.SetUserInitialization(new Detector(geometry));
  run.SetUserInitialization(physics.GetReferencePhysList(physicsList));
  registerPrimary(run, beam, geometry.cone_half_angle_rad);
  run.SetUserAction(new WriteTrajectories(output, beam));
  run.Initialize();
  G4EventManager::GetEventManager()->GetTrackingManager()->SetStoreTrajectory(1);
  run.BeamOn(1);
  if (!output.GetKey("tracks")) throw std::runtime_error("Missing trajectory ROOT tree.");

  // 写入本次粒子枪真值，使图例可直接从同一个 ROOT 文件中读取。
  output.cd();
  {
    TTree metadata("beam", "Primary beam for the displayed event");
    metadata.Branch("event", &beam.event);
    metadata.Branch("pdg", &beam.pdg);
    metadata.Branch("kinetic_GeV", &beam.energy);
    metadata.Branch("seed", &seed);
    if (metadata.Fill() < 0 || metadata.Write() <= 0)
      throw std::runtime_error("Failed to write trajectory event metadata.");
  }
  writeGeometry(geometry, seed, 1, physicsList.c_str());
  output.Close();
  if (output.TestBit(TFile::kWriteError)) throw std::runtime_error("Failed to finalize trajectory ROOT file.");
}
} // namespace

/// 命令参数由本模块的 Make 入口从同一份模拟 YAML 取得。
int main(int argc, char **argv) {
  try {
    if (argc == 4 && std::string(argv[1]) == "geometry") {
      exportGeometry(Geometry(argv[2]), argv[3]);
    } else if (argc == 8 && std::string(argv[1]) == "tracks") {
      exportTracks(Geometry(argv[2]), argv[3], std::stoi(argv[4]),
                   std::stod(argv[5]), std::stoi(argv[6]), argv[7]);
    } else {
      throw std::invalid_argument("Use the simulation Makefile to export the geometry or display an event.");
    }
  } catch (const std::exception &error) {
    std::cerr << error.what() << '\n';
    return 1;
  }
}
