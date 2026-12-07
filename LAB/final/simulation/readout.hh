#pragma once
#include <vector>
class TTree;
struct Geometry;

/// 一个初级粒子及其次级粒子共享的读出缓冲区，对应 events 树的一行
struct Event {
  int event{},                       // 本次运行内的事例编号
      pdg{};                         // 初级粒子的 PDG 编码
  double energy{},                   // 粒子枪真值：动能（GeV）
      x0{}, y0{}, z0{},              // 粒子枪真值：世界坐标中的发射点（mm）
      dx{}, dy{}, dz{};              // 粒子枪真值：入射方向的单位向量
  std::vector<double> spd, ps, ecal, // spd、ps、ecal 以 MeV 计
      ecz;                           // ecz 是 ECAL 的 Σ(ΔE·z)，单位 MeV·mm

  /// 按本次阵列的横向格数分配，绑定 ROOT 后不再调整大小
  explicit Event(int cells) : spd(cells), ps(cells), ecal(cells), ecz(cells) {}

  /// 把成员地址绑定到 ROOT 分支；每次 tree.Fill() 都写入这些地址当时保存的值
  void bind(TTree &tree);
  /// 每个事例开始时清零逐格累加量，保留粒子枪的入射条件
  void clearHits();
};

/// 记录各层前表面、格距、随机种子、请求的事例数及 Geant4 模型信息
void writeGeometry(const Geometry &geometry, int seed, int requested,
                   const char *physicsList);
