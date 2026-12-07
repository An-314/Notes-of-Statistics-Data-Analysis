#include "G4PhysListFactory.hh"
#include "G4RunManager.hh"
#include "Randomize.hh"
#include "TFile.h"
#include "TTree.h"
#include "actions.hh"
#include "detector.hh"
#include "readout.hh"
#include <cmath>
#include <filesystem>
#include <iostream>
#include <sstream>
#include <stdexcept>
#include <string>

namespace {
/// 将分片任务传入的整个数值字符串转换为指定类型。
template <typename T> T number(const char *text, const char *name) {
  std::istringstream input(text);
  T result{};
  if (!(input >> std::dec >> result) ||
      input.peek() != std::char_traits<char>::eof())
    throw std::invalid_argument(std::string("Invalid ") + name + ": " + text);
  return result;
}
} // namespace

/**
 * 运行一批束流条件相同的事例，每个初级粒子及其所有次级粒子共同构成一个事例。
 */
int main(int argc, char **argv) {
  try {
    if (argc != 8)
      throw std::invalid_argument("Run make in the simulation directory to "
                                  "start the configured simulation.");

    // 调度器传入本批束流及几何配置文件
    const Geometry g(argv[6]);
    const G4String physicsListName(argv[7]);
    G4PhysListFactory physics(0);
    if (!physics.IsReferencePhysList(physicsListName))
      throw std::invalid_argument("Unknown Geant4 reference physics list: " +
                                  physicsListName);
    Event e(g.cells());
    e.pdg = number<int>(argv[1], "pdg");
    e.energy = number<double>(argv[2], "kinetic_GeV");
    const int count = number<int>(argv[3], "events"); // 请求的事例数
    const int seed = number<int>(argv[4], "seed");    // 随机数种子
    const std::filesystem::path destination(argv[5]); // 输出文件名
    // 检查参数合法性
    if (!std::isfinite(e.energy) || e.energy <= 0)
      throw std::invalid_argument("kinetic_GeV must be finite and positive");
    if (count <= 0 || seed <= 0)
      throw std::invalid_argument("events and seed must be positive integers");
    if (!destination.has_filename() || destination.filename() == "." ||
        destination.filename() == "..")
      throw std::invalid_argument("output must name a file");

    /// 读取几何参数并初始化 Geant4
    e.z0 = g.sourceZ();
    auto partial = destination;
    partial += ".partial"; // 在写入完成前使用临时文件名，避免其他进程误读
    if (std::filesystem::exists(destination))
      throw std::runtime_error("Output already exists: " +
                               destination.string());
    if (destination.has_parent_path())
      std::filesystem::create_directories(destination.parent_path());
    TFile output(partial.string().c_str(), "CREATE");
    if (output.IsZombie())
      throw std::runtime_error("Cannot create " + partial.string());
    {
      // 在 TFile 作用域内创建 TTree，确保写入后关闭文件
      TTree events("events",
                   "Deposits in MeV; source in mm; kinetic energy in GeV");
      e.bind(events);
      G4Random::setTheSeed(seed);
      G4RunManager run;
      auto detector = new Detector(g);
      run.SetUserInitialization(detector);
      run.SetUserInitialization(physics.GetReferencePhysList(physicsListName));
      registerActions(run, e, events, *detector, g.cone_half_angle_rad);

      run.Initialize();  // 建立几何并初始化物理过程
      run.BeamOn(count); // 启动逐事例的发射、输运和读出
      if (events.GetEntries() != count)
        throw std::runtime_error("Missing events");
      output.cd();
      if (events.Write() <= 0)
        throw std::runtime_error("ROOT tree write failed");
      writeGeometry(g, seed, count, physicsListName.c_str());
    }
    output.Close();
    if (output.TestBit(TFile::kWriteError))
      throw std::runtime_error("ROOT output write failed");
    // 关闭并检查ROOT文件后才创建最终文件名；若另一进程已生成同名文件，硬链接会失败
    std::filesystem::create_hard_link(partial, destination);
    std::filesystem::remove(partial);
    return 0;
  } catch (const std::exception &error) {
    std::cerr << error.what() << '\n';
    return 1;
  }
}
