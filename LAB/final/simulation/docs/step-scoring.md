# 一步能量沉积分给哪个读出格

Geant4 算完一步，将 `G4Step` 交给本实验的 `Scoring::UserSteppingAction()`。这里的 `switch (hit.channel)` 决定**把这一步的本地沉积累加到哪个数组**。同一格可以接收许多步，初级粒子和次级粒子都可以贡献。[actions.cc](../actions.cc) · [事例与读出流程图](../figures/action-flow.pdf)

## 进入 switch 前

1. `energy = step->GetTotalEnergyDeposit() / MeV` 取本步的局部沉积。若 `energy <= 0`，回调直接返回。
2. `d.identify(*step)` 从 **步起点** 的 `GetTouchableHandle()` 读取逻辑体和副本号，返回 `Deposit {cell, channel}`。即使终点恰好落到下一层，沉积仍归给起点所在体积。
3. 若 `channel == Deposit::none`，直接返回。对于有读出的体积，代码确认格号在数组范围内，再进入 `switch`。[体积与格号的映射](../detector.cc) · [Deposit 定义](../detector.hh)

## 各个 case 做什么

下表用 `i` 表示 `hit.cell`，`energy` 是当前输运步的局部沉积，单位为 MeV。

| `hit.channel` | 起点在哪，格号从哪取 | 本步写入的量 |
| --- | --- | --- |
| `Deposit::SPD` | SPD 闪烁格，`GetCopyNumber(0)` 取当前格的编号 | `e.spd[i] += energy` |
| `Deposit::PS` | PS 闪烁格，`GetCopyNumber(0)` 取当前格的编号 | `e.ps[i] += energy` |
| `Deposit::ECAL` | 塔内闪烁片，`GetCopyNumber(1)` 取母塔编号。深度 0 的编号标识该塔内的采样层 | `e.ecal[i] += energy`，同时 `e.ecz[i] += energy * z` |
| `Deposit::none` | 铅转换板、ECAL 铅片、世界体等，`identify()` 返回格号 −1 | 在 `switch` 前直接返回。源码中对应的 `case Deposit::none` 只有 `break`，正常路径不会走到它 |

ECAL 分支中 `z` 取步起点与终点的**世界坐标中点**，单位 mm。`ecal[i]` 是这一塔累积的可见能量（MeV），`ecz[i]` 是累积的一阶矩（MeV·mm）。只要 `ecal[i] > 0`，二者相除就得到这座塔的能量加权纵向位置。数组在事例开始时清零，在所有径迹处理完后一起填入 ROOT 的一行。[读出分支格式](root-format.md)

## 一个电子的相邻两步

用课程配置 `electron_50`、种子 262050 和 `FTFP_BERT` 重放事例 0，在回调入口读取同一条初级电子径迹（track 1）的两步。两步中本地沉积都大于零，因而都会调用 `identify()`。

| 步号 | 起点 → 终点 | 本地沉积 | 执行结果 |
| ---: | --- | ---: | --- |
| 38 | 铅片 → ECAL 闪烁片前表面 | 1.810266 MeV | 起点在铅，得到 `none`，返回 |
| 39 | ECAL 闪烁片 → 同一片内 | 0.442242 MeV | 起点在 45 号塔的闪烁片，进入 `ECAL`，给 `ecal[45]` 和 `ecz[45]` 各加一项 |

第 39 步两端在 $z=-160.500000$ 和 $-157.752389$ mm。用未舍入的数值计算，`ecal[45]` 增加 0.4422415 MeV，`ecz[45]` 增加 −70.372206 MeV·mm。这个事例的逐格读数与归档 ROOT 一致。若想继续追踪本步沉积怎样由 Geant4 得到，可以从内核的 `G4SteppingManager::Stepping()` 读到此回调。[Geant4 跟踪文档](https://geant4.web.cern.ch/documentation/dev/bfad_html/ForApplicationDevelopers/TrackingAndPhysics/tracking.html)
