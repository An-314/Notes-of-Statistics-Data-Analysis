# 重建输出的 ROOT 文件格式

默认输出为 `LAB/final/runs/2000/reconstruction/<样本名>.root`。每份文件对应一组束流，含一棵 `TTree`（`events`）和一个 `TNamed`（`calibration_json`）。`events` 保留每个入射事例，包括未能重建出簇的事例。用**样本名和事例号**可以找到对应的[模拟输入记录](../../simulation/docs/root-format.md)。

## 所有束流共用的 21 个分支

下表各字段都是标量，一行中列出的多个名称表示相互独立的分支。`Int_t` 为 32 位有符号整数，`Double_t` 为 64 位浮点数。用到的单簇窗口以可见沉积最大的格为种子，默认取其周围 $3\times3$ 格，在阵列边缘截断。[单簇构造](../clusters.py) · [分支写出](../events.py)

| 分支名 | 类型 | 单位 | 每个事例记录的量 |
| --- | --- | --- | --- |
| `event`、`pdg` | 各 `Int_t` | — | 模拟输入中的事例号与初级粒子的 PDG 编码。 |
| `energy` | `Double_t` | GeV | 入射初级粒子的动能真值。π⁰ 样本记录母粒子动能。 |
| `x0`、`y0`、`z0` | 各 `Double_t` | mm | 初级粒子在世界坐标系中的发射点。 |
| `dx`、`dy`、`dz` | 各 `Double_t` | 1 | 初级粒子入射单位方向的三个分量。 |
| `seed` | `Int_t` | — | 种子格号，从 0 起。行优先编号，列号沿 $+x$ 增大，行号沿 $-y$ 增大。 |
| `raw_GeV` | `Double_t` | GeV | 单簇窗口中 PS 与 ECAL 的可见沉积之和。 |
| `energy_GeV` | `Double_t` | GeV | 使用光子能标得到的单簇能量。有簇时为 $a\,E_{\rm raw}+b$。 |
| `spd_max_MeV` | `Double_t` | MeV | 窗口内各格 SPD 沉积中的最大值，供 PID 作阈值判断。 |
| `ps_sum_MeV`、`ecal_sum_GeV` | 各 `Double_t` | MeV、GeV | 窗口内两层各自的总沉积。`raw_GeV = ps_sum_MeV / 1000 + ecal_sum_GeV`（浮点舍入范围内）。 |
| `x_raw_mm`、`y_raw_mm` | 各 `Double_t` | mm | 以各格 PS 与 ECAL 沉积之和为权重计算的横向质心。 |
| `x_mm`、`y_mm` | 各 `Double_t` | mm | 从原始质心减去格内周期性偏差得到的重建位置。两轴共用一组位置刻度系数。 |
| `truth_x_mm`、`truth_y_mm` | 各 `Double_t` | mm | 将初级粒子的发射点和入射方向外推到参考面得到的真值。π⁰ 事例中这两个量对应母粒子方向。 |

参考面是全文件共用的 $z$ 坐标，由元数据的 `geometry.plane_z_mm` 给出。默认值为 $+12.5$ mm，即 ECAL 前表面下游 175 mm。如整层 PS 和 ECAL 均无沉积，则 `seed = -1`，`raw_GeV`、`energy_GeV` 以及四个簇位置均写 0，初级粒子真值照常保存。读取簇能量、位置或簇内 SPD 信号时，应先检查 `seed >= 0`。

## π⁰ 样本的 8 个附加分支

π⁰ 样本同时保存上面的单簇结果和下面的双簇候选。长度为 2 的定长数组用下标 0 和 1 对应两枚种子，顺序由**种子格沉积**从高到低确定。共有格归给计算距离较近的种子，两个浮点距离平方相等时各取一半。因此双簇数组中的第一项可能与单簇结果不同。[双簇实现](../pairs.py)

| 分支名 | 类型 | 单位 | 含义 |
| --- | --- | --- | --- |
| `pair_status` | `Int_t` | — | 双簇重建状态，代码值见下表。 |
| `pair_seed` | `Int_t[2]` | — | 两个横向种子格号。 |
| `pair_energy_GeV` | `Double_t[2]` | GeV | 分配交叠格后，分别对两个簇应用能量刻度得到的能量。 |
| `pair_x_raw_mm`、`pair_y_raw_mm` | 各 `Double_t[2]` | mm | 两个簇各自的能量加权原始质心。相同下标的 $x,y$ 属于同一簇。 |
| `pair_x_mm`、`pair_y_mm` | 各 `Double_t[2]` | mm | 两个簇经过位置刻度的横向坐标。 |
| `cells_MeV` | `Double_t[C]` | MeV | 事例全阵列的逐格 PS + ECAL 沉积，供绘制事例图。数组长度 $C=N^2$，默认 100；元素顺序与模拟输入相同。 |

| `pair_status` | 元数据中的名称 | 含义 |
| ---: | --- | --- |
| 0 | `no_two_seeds` | 未找到满足分离条件的两枚局部峰种子。 |
| 2 | `nonpositive_calibrated_energy` | 至少一个候选簇的刻度能量非正或非有限。 |
| 3 | `reconstructed` | 两个簇均已重建，可以读取双簇能量与坐标。 |

状态为 0 或 2 时，`pair_seed` 为 `[-1, -1]`，双簇能量和位置数组均为零。`cells_MeV` 和单簇分支仍保存各自的结果。默认 `pi0_10.root` 中，2000 个事例有 1999 个得到双簇，余下的第 173 号事例只得到单簇。后续分析要求两个簇的刻度能量各至少 1 GeV，样本中 1557 例满足这一选择。

## 刻度元数据

读取 `json.loads(sample.Get("calibration_json").GetTitle())` 即可取得该文件写出时使用的参数。其中 `calibration` 来自 `fit_energy_calibration()`，`position_calibration` 的格距与谐波系数来自 `fit_position_calibration()`。`make calibrate` 另行生成的 [calibration.json](../../runs/2000/reconstruction/calibration.json) 还包含各样本的训练峰拟合详情。例如 `entry = constants["train_raw_GeV"]["gamma_50"]` 取出这一档，`entry["energy_GeV"]` 保存束流能量，`entry["fit"]` 保存原始峰位 `mu`、宽度 `sigma` 及拟合统计量。

| JSON 键 | 保存的内容 |
| --- | --- |
| `geometry` | 模拟 ROOT 中的 21 个数值几何字段（包括阵列边长、层数、厚度、间隙、前表面、源距及世界尺寸）和三个材料名 `world_material`、`absorber_material`、`scintillator_material`。重建另外写入窗口半径 `window_radius_cells` 和参考面的世界坐标 `plane_z_mm`。字段与单位见[模拟 ROOT 格式](../../simulation/docs/root-format.md)。 |
| `calibration` | 能量刻度的斜率 `a`（无量纲）、截距 `b`（GeV）、参数标准误 `a_se` 和 `b_se`、协方差矩阵 `cov_ab`（顺序 $a,b$）、拟合统计量 `chi2`、自由度 `dof` 和公式 `equation`。 |
| `position_calibration` | 格距 `pitch_mm` 和正弦展开系数数组 `coefficients_mm`，单位均为 mm。系数按谐波阶数 $k=1,2,\ldots$ 排列。 |
| `pair_status_codes` | π⁰ 文件中的双簇状态名与整数代码的对应表。 |

## PyROOT 读回示例

在 `LAB/final/` 目录运行。示例先读第 1 号 50 GeV 光子，再从 π⁰ 文件统计完成双簇重建的事例数。

```python
import json
import ROOT

with ROOT.TFile.Open("runs/2000/reconstruction/gamma_50.root") as sample:
    events = sample.Get("events")
    events.GetEntry(1)
    print(f"event={events.event}, seed={events.seed}, beam={events.energy:g} GeV")
    print(f"visible={events.raw_GeV:.3f} GeV, calibrated={events.energy_GeV:.3f} GeV")
    print(f"x={events.x_mm:.3f} mm, y={events.y_mm:.3f} mm")

with ROOT.TFile.Open("runs/2000/reconstruction/pi0_10.root") as sample:
    events = sample.Get("events")
    info = json.loads(sample.Get("calibration_json").GetTitle())
    success = info["pair_status_codes"]["reconstructed"]
    count = events.GetEntries(f"pair_status == {success}")
    print(f"two clusters: {count}/{events.GetEntries()}")
```

默认 2000 事例样本的实际输出如下。

```text
event=1, seed=35, beam=50 GeV
visible=8.268 GeV, calibrated=49.974 GeV
x=0.325 mm, y=42.897 mm
two clusters: 1999/2000
```
