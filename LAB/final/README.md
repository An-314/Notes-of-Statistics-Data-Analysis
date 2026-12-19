# Shashlik 取样量能器实验

这份作业测量一台取样型量能器能把粒子的能量、位置和种类还原到什么程度。模拟给出每个探测格的信号，重建把这些信号合成粒子簇，物理分析用重建出的簇做粒子鉴别和双光子质量测量。[课程题目](docs/数据分析大作业2026.pdf) · [答辩 PDF](deliverables/Shashlik-final.pdf) · [带讲稿的 PowerPoint](deliverables/Shashlik-final.pptx)

## 项目目录

| 位置 | 内容 |
| --- | --- |
| [simulation/](simulation/README.md)、[reconstruction/](reconstruction/README.md)、[analysis/](analysis/README.md) | 三个独立模块的源码、Makefile 和各自的 `config/run.yaml`。在任一模块目录执行 `make` 即运行该模块。 |
| [simulation/vis/](simulation/vis/) → [simulation/figures/](simulation/figures/) | 可编辑的 Typst 框图、几何与径迹绘图代码，以及可直接插入报告的成图。 |
| [shared/](shared/) | 跨模块使用的配置、ROOT 数据接口与绘图样式。 |
| [runs/2000/](runs/2000/) | 当前正式运行。原始 ROOT 在 `data/`，重建 ROOT 和刻度常数在 `reconstruction/`，性能与物理分析报告在 `results/`，对应的 ROOT 图在 `figures/`。 |
| [defense/](defense/) → [deliverables/](deliverables/) | Typst 讲稿、图表清单和导出程序，以及最终的 PDF、PPTX。 |
| [defense/vis/project-map.typ](defense/vis/project-map.typ) → [defense/figures/](defense/figures/) | 三个模块的项目组织图与独立矢量 PDF。答辩直接引用同一图源。 |
| `simulation/build/` | 可再生的目标文件、可执行程序与几何中间文件。输运分片和日志按运行规模写在该目录的 `runs/{events}/parts/`。 |
| [archive/](archive/) | 上一次实验的原始及重建 ROOT、图、结果和答辩稿在 `runs/2000/`，早期模拟版本的增量 Git 备份在 `git/`。 |

## 模块接口

| 模块 | 本模块读取 | 本模块写出 | 独立运行（从 `LAB/final/` 起） |
| --- | --- | --- | --- |
| [模拟配置](simulation/config/run.yaml) | 材料、尺寸、物理列表、束流和分片设置 | 每组一份逐事例、逐格沉积的 ROOT 文件 | `make -C simulation` |
| [重建配置](reconstruction/config/run.yaml) | 原始 ROOT 文件、刻度光子样本列表、成簇窗口和参考深度 | 刻度 JSON、逐事例重建 ROOT、光子性能报告与图 | `make -C reconstruction` |
| [分析配置](analysis/config/run.yaml) | 重建 ROOT 文件、PID 和 π⁰ 的选样与拟合设置 | 两份物理报告、PID 和 π⁰ 的图 | `make -C analysis` |

模块之间通过 ROOT 文件及其内嵌元数据传递结果。以下数值来自按当前 YAML 生成的 [runs/2000](runs/2000/)。

例如，同一颗 50 GeV 光子在 `data/gamma_50.root` 的第 1 号事例中，其种子附近九格共有 **8.268 GeV 可见能量**。在 `reconstruction/gamma_50.root` 中，同一事例的刻度能量为 **49.97 GeV**。前一个文件用于尝试新的成簇或刻度方法。后一个文件保存了重建出的簇和分层信号，可以直接用来比较不同的 PID 判据。

## ① 模拟粒子如何在各格中沉积能量

模拟模块读取一份 YAML，每组束流向重建交付一份原始 ROOT。探测器模型和运行方式见[模拟模块文档](simulation/README.md)，分支名、类型、单位和格号约定见[模拟输出 ROOT 格式说明](simulation/docs/root-format.md)。

正式模拟在 [run.yaml](simulation/config/run.yaml) 中定义了 11 组束流，包括八档单光子（1、2、5、10、50、100、200、300 GeV）、50 GeV 的电子和 π⁺、10 GeV 的 π⁰，各 2000 个入射事例。粒子枪设定的是动能。发射点在 SPD 前表面上游 5 m，光子、电子和 π⁺ 在半角 0.01 rad 的锥内按立体角均匀入射，π⁰ 沿束流轴入射并由 Geant4 处理衰变。

[geometry.hh](simulation/geometry.hh) 从配置中的基本尺寸推导各层位置和总长，[detector.cc](simulation/detector.cc) 用同一组值构造实际的 Geant4 体积。默认 ECAL 长 $66(2+4)=396$ mm；总长是 SPD、转换层、PS、三个间隙和 ECAL 之和，即 $15+13+15+13+15+0+396=467$ mm。总长决定坐标原点，两端分别在 $z=\pm233.5$ mm。改变配置中的层数时，几何放置、读出和 ROOT 几何记录会一起更新。

[actions.cc](simulation/actions.cc) 发射粒子，累计 Geant4 每一步在各闪烁体格内的沉积。[readout.cc](simulation/readout.cc) 写出 `events` 树，每行保存入射种类、动能、发射点和方向。`spd`、`ps`、`ecal` 三个数组按横向格编号记录能量沉积（MeV），其中 `ecal` 加总同一格的所有闪烁体层。`ecz` 保存每格的纵向一阶矩 $\sum_j \Delta E_j z_j$（MeV·mm）。数组长度由阵列边长的平方决定，默认 $10\times10=100$。几何和分片信息分别写入 `geometry` 和 `shards` 树。

批量生产时，每个分片启动一个独立 Geant4 进程。各分片使用预先分配的随机种子，按批号合并并校验，最终文件保留包括零沉积在内的全部入射事例。[分片调度图](simulation/figures/sample-dispatch.pdf) · [单事例输运与读出](simulation/figures/action-flow.pdf)

## ② 从逐格能量沉积重建粒子簇

将同一格的 PS 与 ECAL 沉积相加，得到 $e_i$。以 $e_i$ 最大的格为种子，选取周围 $3\times3$ 个格子，到阵列边缘时截断。窗口内可见能量为 $E_{\rm vis}=\sum_i e_i$，能量加权质心为 $x_{\rm raw}=\sum_i e_i x_i/\sum_i e_i$，$y$ 同理。SPD 单独用于带电判别。[重建与刻度模块文档](reconstruction/README.md) · [用一个事例读代码](reconstruction/docs/code-walkthrough.md) · [重建 ROOT 格式](reconstruction/docs/root-format.md)

| 重建中的工作 | 实际计算 | 文件 |
| --- | --- | --- |
| **拟合刻度** | 用每档单光子的偶数编号事例拟合可见能谱的核心峰位，再用八个峰确定能量换算关系。用同批光子拟合质心随格内位置变化的偏差，横纵坐标共用三个正弦项。 | [calibration.py](reconstruction/calibration.py) 写入 `reconstruction/calibration.json`。只需求系数时运行 `make calibrate`。 |
| **逐事例应用** | 固定上一步的系数，对各束流重建簇能量和横向位置，同时保留原始质心和 PID 所需的分层读数。对 π⁰ 寻找两个分离的局部峰，各建一个窗口。共有格分给较近的种子，等距时均分。 | [events.py](reconstruction/events.py) 和 [pairs.py](reconstruction/pairs.py) 生成逐事例重建 ROOT。运行 `make apply-calibration` 可单独应用已有刻度。未形成有效双簇的事例也保留，供下游计算效率。 |
| **评价分辨率** | 用另外一半、即奇数编号的单光子比较重建与真值。能量分辨率取测试能谱的核心高斯宽度除以入射能量。把入射方向投影到 ECAL 前表面下游 175 mm 的参考平面，位置分辨率取同轴重建值减投影真值的样本标准差。 | [performance.py](reconstruction/performance.py) 生成 `results/photon.json`、光子能谱、质心与残差、能量响应和位置刻度，并在同一批测试事例上绘制[能量](runs/2000/figures/photon_energy_before_after.pdf)和[位置](runs/2000/figures/photon_position_before_after.pdf)的刻度前后对照。已有重建文件和刻度时，运行 `make resolution` 单独评价。 |

重建 ROOT 保留 `event` 编号，可以把同一事例与模拟 ROOT 逐行对应。下表列出 `events` 树中最常用的分支。

| 想查看的量 | 重建 ROOT 分支 |
| --- | --- |
| 单簇原始与刻度后能量（GeV） | `raw_GeV`、`energy_GeV`。单独的 `energy` 字段记录粒子枪设定的动能。 |
| 原始质心、修正后坐标与投影真值（mm） | `x_raw_mm`、`x_mm`、`truth_x_mm`，以及对应的三个 y 分支。 |
| 鉴别粒子用的三个读数 | `spd_max_MeV`、`ps_sum_MeV`、`ecal_sum_GeV`。 |
| π⁰ 样本的候选簇对 | `pair_status` 记录双簇重建状态，`pair_energy_GeV` 和 `pair_x_mm`、`pair_y_mm` 各保存两个簇的量。 |

重建文件自带名为 `calibration_json` 的 ROOT 对象，保存该次使用的几何和刻度参数，供下游核对。

**刻度**给出一个可重复使用的变换，**分辨率**是许多独立事例经过该变换后表现出的展宽。正式样本的主要测量如下。

| 项目 | 结果 |
| --- | --- |
| 能量刻度 | 两种能量均用 GeV，$E_{\rm rec}=6.04191 E_{\rm vis}+0.02149$。八档测试峰位相对束流能量的最大绝对偏差为 1.115%。训练样本的线性拟合 $\chi^2/\mathrm{ndf}=73.11/6$。 |
| 能量分辨率 | 1、50、300 GeV 分别为 10.28%、1.27%、0.71%。按 $(\sigma/E)^2=\alpha^2/E+\beta^2+\gamma^2/E^2$ 拟合，$E$ 用 GeV，$\alpha=0.08477$、$\beta=0.004936$、$\gamma=0.06232$，$\chi^2/\mathrm{ndf}=3.59/5$。 |
| 位置刻度 | 50 GeV 光子的 $x/y$ 残差标准差分别从 5.65/5.69 mm 降至 0.98/0.87 mm。束流主要覆盖阵列中心。 |

能标拟合用每档训练峰位的统计误差加权。50 GeV 处的可见能量峰比拟合直线高 18.0 MeV，相当于该峰位统计误差的 4.67 倍。直线能给出百分比量级的能标，但在这些峰位的统计精度下，拟合优度很差（$p\simeq9.4\times10^{-14}$）。分辨率拟合检验的是独立测试样本的峰宽随能量的变化，其 $p\simeq0.61$。

## ③ 利用重建簇进行粒子鉴别和质量测量

**50 GeV 粒子鉴别。** [pid.py](analysis/pid.py) 读取光子、电子、π⁺ 的重建样本，每类随机留出一半用于测试。训练样本确定阈值。若簇内 PS 总和超过 619.8 MeV，或 ECAL 总和超过 6.284 GeV，就进入电磁类，其余判为 π⁺。进入电磁类后，若窗口内任一 SPD 格超过 2.25 MeV，就判为电子，其余判为光子。每类独立测试 1000 例，按 γ、电子、π⁺ 排列，正确识别率为 **94.6%、99.8%、98.1%**，对应的误判率为 **5.4%、0.2%、1.9%**。三类平均鉴别效率为 97.50%。单独用 2.25 MeV 的 SPD 阈值区分光子和电子，在同一测试集里分别判对 947/1000 和 998/1000，两类平均效率为 97.25%。[混淆矩阵](runs/2000/figures/pid_matrix.pdf) · [各层信号分布](runs/2000/figures/pid_signals.pdf)

**10 GeV π⁰ 质量谱。** [pi0.py](analysis/pi0.py) 读取重建的两个簇，要求每簇刻度能量至少 1 GeV。从已知发射点连到两个簇质心，算出开角 $\theta$，对每个通过选择的事例计算 $m_{\gamma\gamma}=\sqrt{2 E_1 E_2(1-\cos\theta)}$。2000 个入射事例中有 1557 个通过，候选重建效率为 **77.85%**（68% Wilson 区间为 76.91% 至 78.76%）。分母是全部入射 π⁰，所以效率包含几何接受度和选择损失。候选按重建量选出，效率在质量拟合前统计。输出包括双簇事例图和质量谱。

双簇重建先在逐格沉积上找两个局部峰、划分窗口并计算每簇的能量加权质心，再对两个质心分别应用单光子得到的位置刻度。质量谱左栏用原始质心求开角，右栏用修正后的质心。两栏使用同一批候选和相同的已刻度能量，各自用高斯峰加均匀本底拟合。[双光子质量谱](runs/2000/figures/pi0_mass.pdf)

| 拟合量 | 原始质心 | 位置修正质心 |
| --- | ---: | ---: |
| 质量峰位 μ（MeV） | $(132.11 \pm 0.22)^{0}_{-0.358}$ | $(132.89 \pm 0.15)^{0}_{-0.174}$ |
| 质量峰宽 σ（MeV） | $(8.45 \pm 0.16)^{+0.240}_{0}$ | $(5.71 \pm 0.11)^{+0.132}_{0}$ |
| 相对质量分辨率 σ/μ（%） | $(6.40 \pm 0.12)^{+0.199}_{0}$ | $(4.30 \pm 0.08)^{+0.105}_{0}$ |

括号内给出 1 GeV 标称门槛下的拟合值和统计误差，σ/μ 的统计误差包含 σ 与 μ 的协方差。将每簇门槛分别放宽至 0.5 和 0.25 GeV，在同一质量区间重新拟合。上标、下标分别给出这两档结果相对标称值的最大上移和最大下移，用来估计选样门槛这一项系统效应。某一侧为 0，仅表示本次单向放宽门槛时未观察到该方向的偏移。末行的统计误差和系统偏移均以百分点计。[四档门槛的质量拟合](runs/2000/results/pi0.json)

## 运行与答辩

**单独运行。** 在相应目录中执行 `make` 会完成该模块全部工作。要选用另一份配置，在该目录执行 `make CONFIG=/路径/实验.yaml`。输出位置和文件间的对应关系都可以在 YAML 里查看、修改。

- **模拟**的 `paths.output_dir`、`parts_dir`、`build_dir` 相对于模拟配置文件。路径中的 `{events}` 展开为每组事例数。`make verify` 核对已有原始 ROOT 与当前清单。首个种子记录在 `geometry.seed`，各分片的种子记录在 `shards`。
- **重建**的 `paths.run_dir` 相对于重建配置，`raw_dir`、`events_dir`、`calibration`、`report` 和 `figures_dir` 均可指定。使用已有原始数据时，只需把 `raw_dir` 指向该目录。在该模块执行 `make calibrate`、`make apply-calibration` 或 `make resolution` 可分别运行一个环节。
- **分析**的 `paths.inputs`、`results`、`figures` 相对于分析配置。输入样本文件名、输出报告与图名由各任务在配置中指定。执行 `make pid` 或 `make pi0` 可以单独完成对应物理分析。
- **模拟插图**在 `simulation/` 执行 `make diagrams` 可重新编译三幅 Typst 图，`make figures` 还会生成几何剖面和一个簇射事例。Geant4 查看器导出的几何参考图随作业保存。[模拟插图](simulation/figures/)
- **答辩**在 [slides.yaml](defense/slides.yaml) 中指定三个模块的运行配置、三份正式报告及配图。配置页直接读取所选 YAML，结果页使用对应报告。正文用正式批次 `gamma_50` 的 1 号事例演示九格成簇和 PID 判别。在 `defense/` 中执行 `make`，或在作业根目录执行 `make slides`，即可从 [Typst 稿](defense/Shashlik-final.typ) 导出 [PDF](deliverables/Shashlik-final.pdf) 和带逐页讲稿的 [PowerPoint](deliverables/Shashlik-final.pptx)。

**顺序运行。** 在 `LAB/final/` 执行 `make all` 依次调用三个模块；`make analyze-existing` 从现有模拟 ROOT 开始，只调用重建和分析。各模块仍然使用自己的配置。若更换交付数据的位置，将下游输入路径指向上游输出路径即可。也可在顶层显式指定 `SIM_CONFIG`、`RECO_CONFIG` 和 `ANALYSIS_CONFIG`。

**运行环境。** 模拟需要 C++ 编译器、GNU Make、Geant4 及其物理数据、ROOT 和 yaml-cpp，分片调度及校验使用 Python、PyYAML、PyROOT 和 NumPy。重建和分析使用 Python、PyYAML、PyROOT、NumPy、SciPy 与 Ghostscript。重建从模拟 ROOT 读取完整的几何尺寸和材料。答辩导出使用 Typst、Poppler 和 Pandoc。

在 `simulation/` 运行 `make env` 可检查 Geant4 版本和物理数据集，`make editor` 为本机 clangd 生成编译参数。模块优先使用当前环境的 `geant4-config`。本机 Arch 软件包的环境脚本是 `/etc/profile.d/Geant4.sh`，在没有加载它的终端中，Make 会在构建和运行时自动加载。使用其他安装时可传入 `G4_CONFIG` 指定工具的完整路径。
