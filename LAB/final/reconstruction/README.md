# Shashlik 量能器的重建与刻度

本模块读取模拟的逐格能量沉积，用已知能量的单光子建立能量标尺和位置修正，再为每个入射事例写出簇的能量、位置及分层信号。π⁰ 样本额外记录两个候选光子簇，供分析模块计算不变质量。重建直接读取模拟 ROOT 中的几何、材料和逐格沉积。[逐文件讲解、矩阵形状与事例演算](docs/code-walkthrough.md) · [重建 ROOT 数据格式](docs/root-format.md)

## 运行与文件接口

在 `LAB/final/reconstruction/` 执行 `make` 会依次完成下表三步。选用另一份配置可运行 `make CONFIG=/路径/run.yaml`。默认目录以 [config/run.yaml](config/run.yaml) 的 `paths.run_dir` 为基准，即 `LAB/final/runs/2000/`。运行依赖 Python、PyYAML、NumPy、SciPy、PyROOT 与 GNU Make；图像由 ROOT 按课程的 LHCb 样式绘制，PDF 嵌入字体使用 Ghostscript。

| 独立命令 | 输入 | 输出（相对运行目录） |
| --- | --- | --- |
| `make calibrate` | `data/` 下八档单光子的模拟 ROOT，默认 1、2、5、10、50、100、200、300 GeV | `reconstruction/calibration.json`，含能量与位置系数、各能量点的训练峰和参考几何 |
| `make apply-calibration` | 模拟 ROOT 和已有刻度 JSON | `reconstruction/<样本名>.root`，默认八档光子加电子、π⁺、π⁰ 共 11 份 |
| `make resolution` | 上述八档光子的**重建** ROOT 和同一份刻度 JSON | `results/photon.json` 以及 `figures/` 下六组 PNG 和矢量 PDF，含能量、位置的刻度前后对照 |

样本名决定 ROOT 文件名，入射动能从文件的 `events.energy` 分支读取。`fit_calibration()` 读入每档训练光子一次。`fit_energy_calibration()` 使用每档的可见能谱和入射能量，`fit_position_calibration()` 使用同一批簇的原始质心和投影真值。默认成簇半径为一格，位置参考面在 ECAL 前表面下游 175 mm，位置偏差模型保留三个谐波。这三个参数分别由 `clustering.window_radius_cells`、`reference_depth_mm`、`position_harmonics` 设置。[模拟 ROOT 数据格式](../simulation/docs/root-format.md)

## 重建量的定义

**簇能量与质心。** 对横向第 $i$ 格取 $e_i=E_i^{\rm PS}+E_i^{\rm ECAL}$。选择 $e_i$ 最大的格子为种子，以它为中心取 $3\times3$ 窗口 $W$，在阵列边缘截断。输入沉积用 MeV，分支 `raw_GeV` 中的可见能量用 GeV。SPD 的窗内最大沉积单独保存，供后续带电粒子判别。

$$
E_{\rm vis}[\mathrm{GeV}]=\frac{\sum_{i\in W}e_i[\mathrm{MeV}]}{1000},\qquad
(x_{\rm raw},y_{\rm raw})=\frac{\sum_{i\in W} e_i(x_i,y_i)}{\sum_{i\in W}e_i}.
$$

**能量刻度。** 每档单光子取偶数编号且有信号的事例。对该档可见能谱的核心做截断高斯极大似然拟合，得到峰位 $\mu$ 及其标准误。八个束流能量已知，以峰位方差的倒数为权重拟合 $\mu=sE_{\rm true}+t$。应用时反解 $E_{\rm rec}=aE_{\rm vis}+b$，其中 $a=1/s$、$b=-t/s$。输出 JSON 的 `calibration` 保存两个系数及其协方差，`train_raw_GeV` 以样本名为键。例如，`train_raw_GeV["gamma_50"]["energy_GeV"]` 对应束流能量，`train_raw_GeV["gamma_50"]["fit"]` 对应该档的峰位、宽度与拟合区间。[刻度实现](calibration.py)

**位置刻度。** 训练时把初级光子从源点沿已知方向投影到参考面，得到横向真值。默认几何下 $z_{\rm ref}=-162.5+175=12.5$ mm。对原始质心 $u$（取 $x$ 或 $y$），用三个正弦项拟合 $u-u_{\rm true}$ 随格内位置重复出现的偏差。两轴与八档能量合用一套系数，应用时只需原始质心、格距 $p$ 和训练得到的 $c_k$。

$$
u_{\rm rec}=u-\sum_{k=1}^{3}c_k\sin(2\pi k u/p).
$$

**π⁰ 双簇。** 在每个事例的二维沉积阵列中选择两个分开的局部峰，按到两枚种子的距离分配共有格的能量，再分别计算簇能量和位置。输出保留所有初级 π⁰ 的事例号及双簇重建状态。双簇通过分析选样后的效率和质量谱由分析模块计算。[双簇实现及等距格的处理](docs/code-walkthrough.md)

## 独立样本检验

分辨率使用奇数编号、可见能量大于零的单光子事例。能量分辨率取刻度后能谱核心的高斯宽度除以**入射能量**。位置分辨率取同轴残差 $u_{\rm rec}-u_{\rm true}$ 的样本标准差。本次运行中，每档 2000 个光子事例有 1000 个用于训练，另 1000 个用于检验。下表给出八档合用的刻度及其在 50 GeV 测试样本上的表现。

| 量 | 结果 |
| --- | --- |
| 八档训练光子得到的能量刻度 | $a=6.04191$，$b=0.02149$ GeV。直线拟合 $\chi^2/\mathrm{ndf}=73.11/6$，八档测试峰位相对束流能量的最大绝对偏差为 1.115%。 |
| 八档训练光子得到的位置修正 | $p=40.4$ mm，$(c_1,c_2,c_3)=(6.99181,-1.48320,0.73296)$ mm。 |
| 50 GeV 测试光子的能量 | 峰位 50.129 GeV，宽度 0.635 GeV，分辨率 1.27%。 |
| 50 GeV 测试光子的位置 | $x$ 残差标准差由 5.65 降至 0.98 mm，$y$ 由 5.69 降至 0.87 mm。该束流主要照射阵列中心。 |

[刻度系数 JSON](../runs/2000/reconstruction/calibration.json) · [性能报告 JSON](../runs/2000/results/photon.json) · [能谱](../runs/2000/figures/photon_energy.pdf) · [能量分辨率与峰位偏差](../runs/2000/figures/photon_response.pdf) · [质心与残差](../runs/2000/figures/photon_position.pdf) · [位置刻度](../runs/2000/figures/photon_position_calibration.pdf)

### 在同一批光子上看刻度前后

两张图都按“刻度前、刻度后、前后对应关系”的顺序排列。前两栏默认取 `gamma_50` 中奇数编号且窗内有沉积的 1000 个光子。第三栏横轴是原始读数，纵轴是刻度后的量，曲线使用偶数光子拟合的系数。要看另一档，在 `config/run.yaml` 中将 `samples.comparison_photon` 改为 `calibration_photons` 里的样本名，再运行 `make resolution`。

| 图 | 刻度前 | 刻度后 | 如何读对应关系 |
| --- | --- | --- | --- |
| [能量对照](../runs/2000/figures/photon_energy_before_after.pdf) | 可见能谱核心峰位 8.293 GeV，宽度 0.1050 GeV | 核心峰位 50.129 GeV，宽度 0.6346 GeV | 直线给出 $E_{\rm cal}=aE_{\rm raw}+b$。八个测试点以各档原始能谱峰位为横坐标、已知束流能量为纵坐标。左、中两条谱各自放大峰附近区域，横轴单位均为 GeV |
| [位置对照](../runs/2000/figures/photon_position_before_after.pdf) | 原始二维质心分布，$x,y$ 残差标准差为 5.652、5.692 mm | 修正后的二维位置分布，残差标准差分别为 0.980、0.869 mm | 两幅分布图共用分箱、坐标范围和色标。右图的 $u$ 取原始质心的 $x$ 或 $y$，两轴共用 $u_{\rm raw}\mapsto u_{\rm cal}$，曲线与等值对角线的纵向距离就是坐标改变量。测试光子的投影真值用于核对曲线 |

例如，能量左图的峰位是 8.293 GeV。在右图以它为横坐标，沿刻度直线读到的 50.129 GeV 就是中图的峰位，同一档测试点的纵坐标是已知束流能量 50.000 GeV。位置曲线可以按事例查两次。`gamma_50` 中 `event=1` 的原始质心为 $(3.003,48.066)$ mm，将两个坐标分别代入同一条曲线，得到中图中的位置 $(0.325,42.897)$ mm。这个光子的投影真值是 $(-0.015,43.701)$ mm。

## 源文件

| 文件 | 主要职责 |
| --- | --- |
| [Makefile](Makefile)、[run.py](run.py) | 定义模块入口、解析配置，按阶段传递文件与参数 |
| [clusters.py](clusters.py) | 读 ROOT 分支、建立格心坐标与窗口、计算可见能量和质心、投影真值 |
| [calibration.py](calibration.py) | 拟合能谱核心，计算能量与位置刻度系数 |
| [events.py](events.py) | 校验几何、应用系数、写出逐事例 ROOT 和内嵌元数据 |
| [pairs.py](pairs.py) | 为 π⁰ 寻找两个候选簇，分配重叠窗口的沉积 |
| [performance.py](performance.py) | 在留出的光子上测量分辨率、拟合能量依赖、绘制 ROOT 图 |
