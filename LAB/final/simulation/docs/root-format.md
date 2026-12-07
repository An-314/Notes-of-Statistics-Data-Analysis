# 模拟输出的 ROOT 文件格式

适用于 `make simulate` 交给重建的 `LAB/final/runs/<每组事例数>/data/<样本名>.root`。一个文件对应一组束流。以归档的 [gamma_50.root](../../runs/2000/data/gamma_50.root) 为例，文件含 2000 个初级光子事例，每个光子的入射动能为 50 GeV。

| 文件内的对象 | ROOT 类型 | 条目数 | 每条记录表示什么 |
| --- | --- | ---: | --- |
| `events` | `TTree` | 每个入射事例一条，示例为 2000 | 一次发射的真值及它和全部次级粒子在各格留下的信号 |
| `geometry` | `TTree` | 1 | 整组样本共用的几何与运行参数 |
| `shards` | `TTree` | 每个输运分片一条，示例为 20 | 合并后的编号范围及各分片初始随机种子 |
| 材料、物理列表及版本等 | 各自独立的 `TNamed` | 每个名称一个对象 | 字符串值保存在对象的 `GetTitle()` 中 |

## `events` 的 13 个分支

下表中一组名称代表多个独立分支。`Int_t` 是 32 位有符号整数，`Double_t` 是 64 位浮点数。四个逐格读数在文件中都是定长数组，长度 $C=N^2$ 在建树时由每边格数 $N$ 决定。默认 $N=10$，例如 ROOT 显示的 `ecal[100]/D` 表示每个事例存 100 个双精度数。所有格都占一个元素，未记录沉积的格取零。整条事例的读数都为零时仍保留该行。

| 分支名 | 每个事例的类型 | 单位 | 物理意义 |
| --- | --- | --- | --- |
| `event` | `Int_t` | — | 样本内的事例编号，合并后从 0 连续递增。不同样本各自从 0 起。 |
| `pdg` | `Int_t` | — | 初级粒子的 PDG 编码。γ 为 22，电子为 11，π⁺ 为 211，π⁰ 为 111。 |
| `energy` | `Double_t` | GeV | 粒子枪设置的**初级粒子动能**，包括 π⁰ 样本在内均用同一约定。 |
| `x0`、`y0`、`z0` | 各 `Double_t` | mm | 初级粒子发射点的世界坐标。默认源点为 $(0,0,-5233.5)$ mm。 |
| `dx`、`dy`、`dz` | 各 `Double_t` | 1 | 初级粒子的入射单位方向，默认束流轴沿 $+z$。 |
| `spd` | `Double_t[C]` | MeV | 各 SPD 闪烁格的原始沉积。分析时可用阈值转换为有无信号。 |
| `ps` | `Double_t[C]` | MeV | 各 PS 闪烁格的沉积。 |
| `ecal` | `Double_t[C]` | MeV | 各 ECAL 塔内所有闪烁层的沉积之和。铅中沉积不计入读出。 |
| `ecz` | `Double_t[C]` | MeV·mm | 各塔的纵向一阶矩 $\sum_j\Delta E_j z_j$。$z_j$ 取各输运步的世界坐标中点。`ecal[i] > 0` 时，`ecz[i] / ecal[i]` 给出沉积的能量加权平均 $z$（mm），可为负值。 |

**格号和坐标。** 四个数组共用编号 $i=i_y N+i_x$，行列均从 0 开始。$i_x$ 增大时向 $+x$ 移动，$i_y$ 增大时向 $-y$ 移动。设格距为 $p$，第 $i$ 格的中心是 $x_i=(i_x-(N-1)/2)p$、$y_i=((N-1)/2-i_y)p$。默认配置下，第 45 格对应 $i_x=5$、$i_y=4$，中心位于 $(+20.2,+20.2)$ mm。重建时用 `ps[i] + ecal[i]` 得到同一格的可见能量（MeV）。

## `geometry` 的字段与归档兼容

每个分支都是单个标量。下表的“归档”指仓库中现有的 `runs/2000/data/` 文件；当前程序新生成的样本包含表中所有字段。

| 分支名 | ROOT 类型 | 单位 | 含义 | 归档含有 |
| --- | --- | --- | --- | --- |
| `requested`、`seed` | 各 `Int_t` | — | 合并样本的总事例数、首个分片的种子 | 是 |
| `pitch_mm`、`tile_gap_mm` | 各 `Double_t` | mm | 横向格心间距、相邻格边缘的间隙 | 是 |
| `spd_front_mm`、`converter_front_mm`、`ps_front_mm`、`ecal_front_mm` | 各 `Double_t` | mm | 四个部件上游表面的世界坐标 $z$ | 是 |
| `length_mm` | `Double_t` | mm | 从 SPD 前表面到 ECAL 后表面的总长 | 是 |
| `cells_per_side`、`ecal_layers` | 各 `Int_t` | — | 每边格数 $N$、每塔沿 $z$ 的采样周期数 | 否 |
| `spd_thickness_mm`、`converter_thickness_mm`、`ps_thickness_mm` | 各 `Double_t` | mm | SPD、前置转换板、PS 各自的全厚度 | 否 |
| `spd_converter_gap_mm`、`converter_ps_gap_mm`、`ps_ecal_gap_mm` | 各 `Double_t` | mm | 相邻部件表面沿束流方向的间距 | 否 |
| `absorber_thickness_mm`、`scintillator_thickness_mm` | 各 `Double_t` | mm | ECAL 单个周期中吸收片、闪烁片各自的厚度 | 否 |
| `source_distance_mm`、`cone_half_angle_rad` | 各 `Double_t` | mm、rad | 源点到 SPD 前表面的距离、束流锥半角 | 否 |
| `world_width_mm`、`world_end_margin_mm` | 各 `Double_t` | mm | 世界体横向全宽、确定世界体纵向边界时在源点外预留的距离 | 否 |

要同时读两种格式，可用 `events.GetLeaf("ecal").GetLenStatic()` 取得实际数组长度。归档格式把每边 10 格、66 个采样周期等约定保存在[旧格式定义](../../shared/geometry-v1.json)中。两种格式的 `events`、`shards` 分支名、类型和物理含义相同。

## `shards` 与文件级元数据

`shards` 有三个 `Int_t` 标量分支。`first` 是该分片在成品中的起始事例编号，`count` 是该分片的事例数，`seed` 是输运该分片时设置的随机种子。该分片覆盖编号区间 $[\mathrm{first},\mathrm{first}+\mathrm{count})$。归档 `gamma_50.root` 的首行为 `first=0, count=100, seed=261250`，即第 0 至 99 号事例共用一个分片的随机数序列。

| `TNamed` 对象名 | 字符串内容 | 归档含有 |
| --- | --- | --- |
| `physics_list`、`geant4_version` | Geant4 参考物理列表的名称、生成该样本的 Geant4 版本 | 是 |
| `world_material` | 世界体材料名 | 是 |
| `absorber_material`、`scintillator_material` | 吸收体和闪烁体材料名 | 否 |
| `transport_signature` | 调度器写入的输运程序与配置签名，用于判断样本能否复用 | 否 |

生产过程中，`parts/` 目录下的单个分片也有 `events` 和 `geometry`。其中 `event` 在每个分片内从 0 开始，`geometry.requested` 和 `geometry.seed` 对应该分片。合并时才写入 `shards`、重编全样本的事例号，并在新成品中保存 `transport_signature`。

## 用 PyROOT 读取一个事例

从 `LAB/final/` 目录运行下面的 Python 代码。它读取归档样本的第 1 号事例，以 PS 与 ECAL 之和找到沉积最大的格。

```python
import ROOT

with ROOT.TFile.Open("runs/2000/data/gamma_50.root") as sample:
    events = sample.Get("events")
    cells = events.GetLeaf("ecal").GetLenStatic()
    events.GetEntry(1)
    visible = [events.ps[i] + events.ecal[i] for i in range(cells)]
    cell = max(range(cells), key=visible.__getitem__)
    print(f"event={events.event}, pdg={events.pdg}, kinetic={events.energy:g} GeV")
    print(f"cell={cell}, PS={events.ps[cell]:.3f} MeV, ECAL={events.ecal[cell]:.3f} MeV")
```

该文件的实际输出为

```text
event=1, pdg=22, kinetic=50 GeV
cell=45, PS=59.904 MeV, ECAL=5692.885 MeV
```

第 45 格的可见沉积为 5752.790 MeV。50 GeV 是这颗光子入射时的动能，两个数对应不同的物理量。
