# Shashlik 量能器模拟模块

本模块用 Geant4 输运入射粒子及其次级粒子，记录它们在 SPD、PS 和 ECAL 闪烁体中留下的能量。每组束流生成一份 ROOT 文件，每个入射事例对应一行，包括未击中探测器的事例。重建模块从这些文件计算簇的位置和能量，随后才能进行刻度、分辨率测量和粒子鉴别。

## 输入与输出

模拟从[一份 YAML 配置](config/run.yaml)启动，无需上游数据文件。默认设置生成 11 组束流，每组 2000 个事例。

| 配置项 | 内容 |
| --- | --- |
| `geometry` | 横向格数与格距、各层厚度和间距、ECAL 采样周期数、材料、世界体尺寸，以及源到 SPD 的距离和束流锥半角。长度用 mm，角度用 rad。 |
| `physics_list` | Geant4 参考物理列表，默认为 `FTFP_BERT`。 |
| `samples` | 每组的样本名、初级粒子 PDG 编码、粒子枪动能 `kinetic_GeV` 和首批种子。默认有 1、2、5、10、50、100、200、300 GeV 的 γ，50 GeV 的电子与 π⁺，以及 10 GeV 的 π⁰。 |
| `events`、`chunk_size`、`seed_stride` | 每组事例总数、每批最多事例数、相邻两批的种子增量。 |
| `paths` | 成品、分片、构建目录和示意图输出路径。相对路径以定义它的 YAML 所在目录为基准，`{events}` 展开为每组事例数。 |

下表路径相对于 `LAB/final/`，对应仓库所附配置。

| 产物 | 默认位置 | 用途 |
| --- | --- | --- |
| 每组束流的原始 ROOT | `runs/2000/data/<样本名>.root` | **交给重建的文件。** 单份样本含全部 2000 个入射事例的真值、读出和运行记录。 |
| 分片 ROOT 和输运日志 | `simulation/build/runs/2000/parts/<样本名>/` 下的版本目录 | 保存独立输运结果，用于中断后续跑、检查失败分片。 |
| 可执行文件及目标文件 | `simulation/build/` | 批量输运使用 `shashlik`，几何和径迹导出使用 `sim-display-data`。 |
| GDML 几何中间文件 | `simulation/build/geometry/detector.gdml` | 从实际放置的 Geant4 物理体导出，供绘制整机剖面和单事例簇射。 |
| 模拟图 | `simulation/figures/` | 三张框图、两种整机视图以及一张单事例簇射图的 PDF，可直接插入幻灯片。 |
| 转换板验证记录 | `simulation/validation/converter-check.csv` | 1024 对相同初态下整板与拼板的可见沉积，用于复核下文的比较。 |

### 原始 ROOT 文件格式

完整的[模拟输出 ROOT 格式说明](docs/root-format.md)列出每个分支的名称、ROOT 类型、数组长度和单位，并给出 PyROOT 读回示例。

| 树或对象 | 内容与单位 |
| --- | --- |
| `events`，一行一个事例 | `event` 是样本内从 0 开始的连续编号。`pdg` 是初级粒子种类，`energy` 是其**动能**（GeV）。`x0,y0,z0` 是发射点的世界坐标（mm），`dx,dy,dz` 是入射单位方向。 |
| `events.spd`、`events.ps`、`events.ecal` | 三个定长数组，各格的闪烁体能量沉积（MeV）。一次事例的所有次级粒子均计入。`ecal[i]` 加总第 i 座塔的全部闪烁层。SPD 保留原始沉积，后续可用不同阈值产生带电判别所需的 1 bit。 |
| `events.ecz` | 与能量数组等长，第 i 格保存 ECAL 中的纵向一阶矩 $\sum_j \Delta E_j z_j$（MeV·mm），$z_j$ 取该步两端世界坐标的中点。若该格有沉积，`ecz[i] / ecal[i]` 即能量加权的纵向位置（mm）。 |
| `geometry`，一行 | 几何尺寸、各层前表面、源距、锥半角等，以及首批种子 `seed` 和样本总事例数 `requested`。 |
| `shards`，一行一个分片 | `first` 为该批首个事例在合并样本中的编号，`count` 为事例数，`seed` 为本批种子。默认每个样本 20 行。 |
| 文件级元数据 | 物理列表、Geant4 版本、世界体与两种量能器材料的名称，以及用于复用成品的输运签名 `transport_signature`。 |

每个数组长度为 $N^2$，$N$ 是 `geometry.cells_per_side`，默认每层 100 格。格号从 0 起，按 $i=N i_y+i_x$ 排列。$i_x$ 增大对应世界坐标 $+x$，$i_y$ 增大对应 $-y$。三个读出层采用相同的格号，因此重建可直接计算每格的 $E_i^{\rm PS}+E_i^{\rm ECAL}$。

## 探测器与输运

源点位于束流轴上，默认在 SPD 前表面上游 5 m。π⁰ 沿 $+z$ 发射，由 Geant4 处理衰变；其他束流在半角 0.01 rad 的锥内按立体角均匀采样。默认探测器横截面为 $404\times404$ mm²，总长 467 mm，纵向中点为 $z=0$。

![整机几何、沿束流的剖面与单个 ECAL 采样周期](figures/detector-model.png)

| 部件（沿束流排列） | 默认几何 | 世界坐标 z（mm） | 物理作用 |
| --- | --- | --- | --- |
| SPD | $10\times10$ 个闪烁格，厚 15 mm | −233.5 至 −218.5 | 记录转换前的带电粒子信号 |
| 前置转换层 | 一块厚 15 mm 的铅板 | −205.5 至 −190.5 | 使部分光子在 PS 上游转换 |
| PS | $10\times10$ 个闪烁格，厚 15 mm | −177.5 至 −162.5 | 记录预簇射的可见沉积 |
| ECAL | $10\times10$ 座塔，每塔沿 $z$ 依次重复 66 对 2 mm 铅、4 mm 聚苯乙烯 | −162.5 至 +233.5 | 铅促成簇射，闪烁层采样其能量，按塔累加 |

`World` 容纳 SPD、转换板、PS 和 ECAL 塔。每座塔内的铅片与闪烁片是子体积。SPD 和 PS 以当前体积的副本号确定格号；ECAL 闪烁片以母塔的副本号确定格号。模型直接计量能量沉积，未模拟光纤传光、光电器件与电子学响应。[体积嵌套图](figures/detector-hierarchy.pdf) · [整机和纵剖面](figures/detector-model.pdf)

![默认配置中 Geant4 体积的母子关系](figures/detector-hierarchy.png)

[作业第 3–6 页](../docs/数据分析大作业2026.pdf)规定了横向阵列、采样层厚度和逐格能量重建，未指定前置转换板的横向拼法。正式几何使用整板。对 1024 对 5 GeV 单光子的检验中，仅把前置铅板换成同种材料的 100 块无缝拼板，保持每对入射条件和种子一致。全阵列 PS 与 ECAL 的平均可见沉积从 873.265 变为 873.946 MeV，配对差为 $+0.681\pm0.859$ MeV（均值标准误）。有 612 对事例的沉积差超过 $10^{-6}$ MeV，额外体积边界可改变输运步长。该检验只覆盖这一束流的平均可见沉积。[逐对数据](validation/converter-check.csv)

## 事例处理与样本生产

![事例循环、粒子输运与三个用户回调](figures/action-flow.png)

图中 `Scoring` 的 `switch (hit.channel)` 按**步起点所在的读出层**给沉积分流。SPD 与 PS 写本层格号，ECAL 闪烁片写母塔格号，同时累加纵向一阶矩。铅片与空隙对应 `none`，跳过本步读出。[逐个 case 的源码说明与两步实测例子](docs/step-scoring.md)

| 实现 | 职责 |
| --- | --- |
| [geometry.cc](geometry.cc)、[geometry.hh](geometry.hh)、[detector.cc](detector.cc) | 读取几何参数、推导前表面与格心、放置 Geant4 体积，将输运步起点所在的闪烁体对应到读出格。 |
| [main.cc](main.cc) | 为一个分片建立 ROOT 文件和 Geant4 运行管理器，注册探测器、物理列表和用户回调；初始化后调用 `BeamOn(count)`。 |
| [actions.cc](actions.cc) | `Primary` 逐事例生成初态。`Events` 在输运开始时清空沉积缓冲区，结束时写一行。`Scoring` 在每个 step 后累加闪烁体正沉积和 ECAL 纵向矩。粒子输运和次级粒子的产生由 Geant4 执行。 |
| [readout.hh](readout.hh)、[readout.cc](readout.cc) | 定义事例缓冲区，绑定 ROOT 分支，写出几何和模型信息。 |
| [config.py](tools/config.py)、[geometry.py](tools/geometry.py) | 解析 YAML，检查束流、尺寸和路径，推导校验时使用的预期几何。 |
| [sample.py](tools/sample.py)、[partition.py](tools/partition.py) | 将每组束流拆成独立分片，启动 C++ 进程，保存日志。第 $i$ 批使用种子 `seed + i × seed_stride`，并行完成顺序不改变批号。 |
| [merge.py](tools/merge.py)、[validate.py](tools/validate.py) | 按批号合并、连续编号，核对样本的真值、几何、逐格读出与分片清单。通过校验后发布成品；重试会复用合格的样本或分片。 |

[Geant4 回调流程图](figures/action-flow.pdf) · [分片、合并与校验流程图](figures/sample-dispatch.pdf)

## 运行与出图

在 `LAB/final/simulation/` 下运行。生产与校验需要 GNU Make、C++ 编译器、Geant4 及其物理数据、ROOT、yaml-cpp、Python、PyYAML、NumPy 和 PyROOT。几何与径迹制图还需要 Geant4 的 GDML 支持、Ghostscript 和 Poppler，编辑框图时使用 Typst。

| 命令 | 结果 |
| --- | --- |
| `make -j4` | 生成配置中的全部原始 ROOT 样本，最多同时输运四个分片。用 `CONFIG=/路径/run.yaml` 可指定另一份实验配置。 |
| `make verify` | 逐项核对已有成品和选定配置，包括种子，并报告有 PS 或 ECAL 信号的事例数。全零沉积的完整事例同样有效。 |
| `make smoke` | 每组运行两个事例，默认将结果写入临时目录。 |
| `make diagrams` | 依据当前配置，用 Typst 编译三张框图，另为正文内嵌的两张图生成 PNG 预览。输出到配置项 `model_pdf` 所在目录。 |
| `make geometry`、`make render` | 前者导出 GDML，后者同时从 GDML 绘制整机和单塔纵剖面的 PDF、PNG。 |
| `make shower SAMPLE=pi0_10` | 用指定束流的首批种子输运一个事例，从真实径迹绘制 PDF、PNG。省略 `SAMPLE` 时优先使用第一组 π⁰；配置中没有 π⁰ 时使用第一组束流。 |
| `make figures` | 重绘三张框图、整机纵剖面图和一个簇射事例。 |

**样本与种子。** [本次生产](../runs/2000/data/)使用当前 YAML，1、2、5、10、50 GeV 光子的首批种子依次为 2201、2202、2205、2210、2250。[早期实验归档](../archive/runs/2000/)保留原有结果，那次生产的五个种子依次为 261201、261202、261205、261210、261250。两次生产中相同的事例编号可能对应不同的簇射。

三张框图的 Typst 源码及两张物理图的绘制程序都在 [vis/](vis/)。供幻灯片插入的文件位于 [figures/](figures/)。其中的 `detector-geant4.pdf` 保存了默认配置由 Geant4 查看器通过 GL2PS 导出的原生视图。这个参考视图随项目提供，几何变化可用 `make render` 查看新模型。

| 图 | 来源 | 矢量 PDF |
| --- | --- | --- |
| 探测器体积嵌套 | [detector-hierarchy.typ](vis/detector-hierarchy.typ) | [detector-hierarchy.pdf](figures/detector-hierarchy.pdf) |
| 事例循环与用户回调 | [action-flow.typ](vis/action-flow.typ) | [action-flow.pdf](figures/action-flow.pdf) |
| 分片调度 | [sample-dispatch.typ](vis/sample-dispatch.typ) | [sample-dispatch.pdf](figures/sample-dispatch.pdf) |
| Geant4 原生整机视图 | 默认几何的查看器导出 | [detector-geant4.pdf](figures/detector-geant4.pdf) |
| 整机与纵剖面 | [render_geometry.py](vis/render_geometry.py) | [detector-model.pdf](figures/detector-model.pdf) |
| 单事例簇射与入射点 | [export_event.cc](vis/export_event.cc)、[render_shower.py](vis/render_shower.py) | [shower-event.pdf](figures/shower-event.pdf) |

在本目录重新编译任一框图，例如 `typst compile --root . vis/sample-dispatch.typ figures/sample-dispatch.pdf`。三张图使用同一份[字体与配色](vis/diagram-theme.typ)。默认 π⁰ 簇射图中的两个标记是两颗衰变光子与 SPD 前表面的模拟径迹交点，相距 133.3 mm。

![10 GeV π⁰ 单事例簇射和衰变光子的入射位置](figures/shower-event.png)
