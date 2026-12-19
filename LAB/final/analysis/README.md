# 粒子鉴别与 π⁰ 质量谱

分析的输入是重建后的逐事例 ROOT 文件。进入 `LAB/final/analysis/` 执行 `make` 完成两项分析，`make pid` 和 `make pi0` 可分别运行。输入目录、样本名、选样参数和输出文件名均由 [config/run.yaml](config/run.yaml) 指定，三个目录路径相对于这份 YAML。使用其他配置时执行 `make CONFIG=/路径/run.yaml`。

## 每个程序读写什么

默认使用 [runs/2000](../runs/2000/) 中的数据。下表以该目录为基准。输入 ROOT 的 `events` 树保存逐事例重建量，`calibration_json` 保存重建时使用的几何、刻度常数和双簇状态码。分支的形状和单位见[重建 ROOT 格式](../reconstruction/docs/root-format.md)。

| 入口 | 重建输入 | 数值结果 | ROOT 输出图（每图各有 PDF、PNG） |
| --- | --- | --- | --- |
| `make pid` | `reconstruction/` 下的 `gamma_50.root`、`electron_50.root`、`piplus_50.root` | [pid.json](../runs/2000/results/pid.json) | [三层信号和阈值](../runs/2000/figures/pid_signals.pdf)、[鉴别混淆矩阵](../runs/2000/figures/pid_matrix.pdf) |
| `make pi0` | `reconstruction/pi0_10.root` | [pi0.json](../runs/2000/results/pi0.json) | [一个双簇事例](../runs/2000/figures/pi0_event.pdf)、[较低簇能量与选择门槛](../runs/2000/figures/pi0_min_energy.pdf)、[位置刻度前后的质量谱](../runs/2000/figures/pi0_mass.pdf) |

[Makefile](Makefile) 调用 [run.py](run.py) 读取配置。两项分析各自生成报告和图，可以用 `make -j2` 并行运行。[efficiency.py](efficiency.py) 统一计算二项效率和 68% Wilson 区间，用于报告 PID 的逐类鉴别率和 π⁰ 候选选择效率。

## PID 如何区分三种粒子

[pid.py](pid.py) 从每个事例读三个数，依次为簇窗口内最大的 SPD 单格沉积（MeV）、PS 总沉积（MeV）和 ECAL 总沉积（GeV）。训练和测试分别在每种粒子内部随机划分。程序在训练集上扫描三个阈值，使三类鉴别效率的算术平均最大。

对于一个测试事例，若 PS 或 ECAL 超过相应阈值，先判为电磁簇，再用 SPD 信号区分电子和光子。SPD 超过阈值判为电子，其余电磁簇判为光子。两个电磁阈值均未超过时判为 π⁺。报告 `counts_true_rows_pred_columns` 的行是真实粒子，列是鉴别结果。第 $i$ 个对角元除以第 $i$ 行总数，得到该粒子的鉴别效率。报告还在同一批测试光子和电子上用 SPD 阈值单独判别，结果存入 `spd_only_heldout`。

## π⁰ 如何从两个簇得到质量谱

[pi0.py](pi0.py) 读取成功重建的双簇，要求两簇的刻度能量都达到配置的下限。对每个候选，从已知发射点分别连到两个簇在参考面上的质心，用两条射线的夹角 $\theta$ 和簇能量计算

$$
m_{\gamma\gamma} = \sqrt{2E_1 E_2 (1-\cos\theta)}.
$$

同一对簇分别用原始坐标和刻度后坐标计算两次开角，得到并排展示的两份质量谱。程序在指定质量范围内对两份谱分别拟合高斯峰和均匀本底，报告的 `peak` 和 `position_corrected_peak` 分别保存峰位、峰宽和相对质量分辨率。若拟合给出协方差，`sigma_over_mean_stat` 保存由峰位与峰宽的协方差传播得到的 σ/μ 统计误差。候选效率 `efficiency_all_generated` 的分母为全部入射 π⁰，分子为通过双簇选择的事例数，在拟合前计数。

### 每簇能量门槛对质量拟合的影响

[较低簇能量分布](../runs/2000/figures/pi0_min_energy.pdf) 取施加能量门槛前的全部有效双簇候选，每个候选填一次。横轴是两簇刻度能量中的较小值，分箱宽度取自 `min_energy_bin_GeV`。阴影区内共有 442 个候选，其中 366 个落在 0 至 0.25 GeV 的第一箱。该分布只使用重建量。

程序保留每个有效候选的较低簇能量 $\min(E_1,E_2)$，按 `efficiency_thresholds_GeV` 中的门槛重新选样。在每个门槛下，两种质心方案都使用相同的质量分箱、拟合区间和模型。`mass_fits_by_min_each_GeV` 中的 `selected` 是选中的候选总数，各方案的 `events_in_fit_range` 是参与该次拟合的事例数。样本数不足时报告拟合状态。

本次扫描将正式门槛 1 GeV 放宽至 0.5、0.25 和 0 GeV。对位置刻度后的质量谱，以 0.25 和 0.5 GeV 两档相对正式结果的最大绝对变化衡量门槛敏感性，峰位下移最多 0.174 MeV，峰宽增大最多 0.132 MeV。各门槛下的样本相互嵌套。零门槛时弱次峰也能入选。将门槛从 0 提至 0.25 GeV 排除的 366 个候选在两种质心的拟合区间外，所以这两行给出相同的峰拟合。
