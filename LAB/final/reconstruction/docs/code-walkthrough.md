# 逐文件读懂重建与刻度

打开模拟的 `gamma_50.root`，一个光子对应 `events` 的一行，行中有 100 个 PS 读数和 100 个 ECAL 读数。打开重建后的同名文件，同一个光子有了一个簇能量和一对位置坐标。下面逐个打开参与这次转换的文件，并跟踪默认样本中 `event=1` 的这一行。

文中用 `[N,C]` 表示数组的形状。左边是第 0 轴，右边是第 1 轴。`[N]` 表示一维数组，`[N,1]` 表示保留了第二个轴的二维数组。

| 记号 | 这项计数的含义 | 默认样本 |
| --- | --- | --- |
| `N` | 当前一批的事例数 | 整份样本 2000，选出奇数或偶数后各 1000 |
| `L`、`C` | 横向每边格数、总格数，`C = L²` | 10、100 |
| `K` | 用来拟合的光子束流能量档数 | 8 |
| `H` | 位置偏差模型的正弦谐波数 | 3 |
| `M` | 合并所有能量档后，有信号的训练光子总数 | 8000，每个光子贡献两个坐标 |

## 1. Makefile 把目标名交给 Python

在模块目录执行 `make calibrate`，下列两行就决定了运行哪段程序。[Makefile](../Makefile)

```make
reconstruct calibrate apply-calibration resolution:
	$(PYTHON) -m reconstruction.run $@ --config "$(CONFIG)"
```

`$@` 取当前目标名，这次展开后就是 `python3 -m reconstruction.run calibrate --config config/run.yaml`。直接输入 `make` 时，`.DEFAULT_GOAL` 选择 `reconstruct`。`.PHONY` 让这些名字作为命令执行。`PYTHONPATH` 包含上一级 `LAB/final`，Python 因此能找到同级的 `reconstruction` 和 `shared`。两条线程变量把相关数值库的并行线程设成 1。

## 2. config/run.yaml 决定读哪些文件、用哪些物理参数

| 配置块 | 代码怎样使用 | 一个例子 |
| --- | --- | --- |
| `paths` | 先从 YAML 所在目录找到 `run_dir`，再拼接输入和输出的相对路径 | 原始样本在 `runs/2000/data`，生成的同名文件在 `runs/2000/reconstruction` |
| `samples` | `calibration_photons` 用于刻度、应用和分辨率，`additional` 只应用已有刻度 | `gamma_50` 的 50 GeV 从 ROOT 的 `energy` 分支读出。电子、π⁺、π⁰ 在附加清单中 |
| `clustering` | 确定窗口半径、位置参考深度和谐波数 | 半径 1 对应最多 3×3 格。175 mm 从 ECAL 入射面沿 $+z$ 量起。3 个谐波对应 3 个待拟合系数 |
| `figures` | 给各组图指定文件名 | `energy_comparison` 和 `position_comparison` 分别给能量和位置的刻度前后对照图命名，示例束流由 `samples.comparison_photon` 选择 |

改变输出目录、样本清单或窗口时，直接看这份配置。[config/run.yaml](../config/run.yaml)

## 3. run.py 决定哪些函数会被调用

从文件底部向上读。`__main__` 取得目标和 YAML 路径，`read_settings()` 整理为一个 `Settings` 对象，然后调用 `run(stage, cfg)`。`OUT`、`DATA`、`RECO` 等环境变量可以覆盖 YAML 的路径。`photon_beams()` 负责从每个光子文件的第一行取能量，返回按能量递增的「样本名 → GeV」映射。[run.py](../run.py)

| `run()` 走到的分支 | 第一层调用 | 再往下一层 |
| --- | --- | --- |
| `calibrate` | `photon_beams()`、`fit_calibration()`、`write_json()` | 从输入树读出每组束流能量；训练光子经过成簇、能谱拟合与位置残差拟合，结果写入刻度 JSON |
| `apply-calibration` | 对每份模拟文件调用 `reconstruct_file()` | 读模拟事例和刻度系数，依次调用 `reconstruct_events()`、`write_events()` |
| `resolution` | `analyze()` | 从重建 ROOT 读光子，调用 `read_sample()`、`fit_gaussian_core()`、`position()`、`fit_resolution()`，写报告和图 |

默认目标 `reconstruct` 顺次走完三步。`photon_beams()` 从模拟 ROOT 读一次束流能量，刻度和分辨率拟合共用这组能量点。单独运行 `make resolution` 时，它从已有的重建 ROOT 取束流能量。单独运行 `make apply-calibration` 时，只需给出要处理的样本以及已有的刻度。

## 4. clusters.py 将逐格沉积变成一个簇

[clusters.py](../clusters.py) 的 `load()` 从 ROOT 读出所选分支。对 2000 个事例、100 格的样本，`events["ps"]` 与 `events["ecal"]` 的形状都是 `(2000, 100)`。`geometry()` 则只为 100 个格各算一个中心，`geom["xx"]` 和 `geom["yy"]` 都是 `(100,)`。于是 `cluster()` 可以用同一套格心坐标处理整批事例。

`geometry()` 从模拟 ROOT 的 `geometry` 树读取完整几何，从三个 `TNamed` 读取世界、吸收体和闪烁体的材料名。方阵边长 `L` 取自树中的 `cells_per_side`，要求每行读数恰有 `L²` 个。`np.divmod(格号, L)` 同时给出行号和列号。例如默认方阵的格号 45 对应 `(row, col) = (4, 5)`，两个下标都从零起。列向右时 $x$ 增大，行向下时 $y$ 减小。每个事例共用这张「格号 → 坐标」表。

```python
visible = events["ps"] + events["ecal"]
seed = np.argmax(visible, axis=1)
windows = window_masks(geom, seed)
selected = visible * windows
total = selected.sum(axis=1)
```

选一个事例，把上面每一行读作如下操作：

1. `visible` 保持二维，每个元素是同一事例、同一格的 PS 与 ECAL 之和，单位 MeV。
2. `argmax(..., axis=1)` 沿格子这一维寻找最大值的**列号**。`seed` 形状变成 `(2000,)`，每个事例一个格号。
3. `window_masks()` 中，`rows[seeds][..., None]` 把每个种子的行号排成一列 `(2000, 1)`。减去所有格子的行号 `rows`，NumPy 就会为每个事例分别算出 100 个行号差；列号差同理。两种差的绝对值均不超过 1 的位置为真。因此 `windows` 又是 `(2000, 100)` 的布尔数组。
4. 掩码乘法把窗外信号置零，`sum(axis=1)` 把窗内信号加起来。结果 `total` 每个事例一个值。函数返回的 `raw` 是 `total / 1000`，单位 GeV。
5. 在求和前再乘格心横坐标，就得到 $\sum e_ix_i$；除以同一个 `total` 得到 `x`，另一次乘纵坐标得到 `y`。若总能量为零，内部质心暂记为 NaN，写成品时用 `seed=-1` 和零值标明该行没有有效簇。

以 `gamma_50` 的 `event=1` 为例，`seed=35`，中心为 $(20.2,60.6)$ mm。表中给出九个格子的编号和沉积，第二行第二列是种子。

| 格号（从左至右） | 左格沉积（MeV） | 中格沉积（MeV） | 右格沉积（MeV） |
| --- | ---: | ---: | ---: |
| 24、25、26 | 76.24 | 65.42 | 32.05 |
| 34、35、36 | 2318.14 | **2959.03** | 78.15 |
| 44、45、46 | 1302.77 | 1368.33 | 67.59 |

第 34 格位于种子的左边，沉积了 2318.14 MeV。第 44、45 格位于种子下方，两格合计沉积 2671.10 MeV。因此质心落在种子格心的左下方。用未舍入的九格读数计算，窗内 PS 加起来为 230.475 MeV，ECAL 为 8037.248 MeV，得到 `raw=8.267723` GeV、`x=3.002707` mm、`y=48.066289` mm。

这个文件的最后两个函数会在刻度中再次用到。`projected_truth()` 逐事例计算 $t=(z_{\rm ref}-z_0)/d_z$，并把 $x_0+td_x$、$y_0+td_y$ 拼成 `[N,2]`，每行一对真值。`position_harmonics()` 给输入坐标追加一个长度为 `H` 的轴。输入一维的 `[N]` 就得到 `[N,H]`，每一行是同一坐标在各阶谐波上的取值。

## 5. calibration.py 用偶数编号的光子拟合两套刻度

[calibration.py](../calibration.py) 的 `fit_calibration()` 先调用 `read_training_samples()`。它按 `event % 2 == 0` 取偶数事例，成簇后保留窗内有沉积的行，每档保存为一个 `TrainingSample`。如果某档有 `m` 个有效光子，这个对象包含束流能量 `beam_energy`（GeV 标量）、原始能量 `raw_energy[m]`（GeV）、原始质心 `centroids[m,2]` 和投影真值 `truth[m,2]`（mm）。同一行的四个坐标属于同一个光子。示例中的 `event=1` 在奇数测试集中。

有了这批簇，`fit_calibration()` 分别调用 `fit_energy_calibration(samples)` 和 `fit_position_calibration(samples, pitch_mm, harmonics_order)`，最后将两套系数与对应的几何写入同一份刻度记录。

**能量刻度。** 在 `fit_energy_calibration()` 中，每档光子的一千个原始簇能量形成一条谱。`fit_gaussian_core()` 用中位数和第 16、84 百分位选取核心区间，拟合时对高斯在该区间内重新归一化。`mu` 是原始能谱峰位，`sigma` 是峰宽，`mu_se` 是峰位的标准误。以 50 GeV 训练光子为例，拟合核心内有 949 个事例，得到 $\mu=8.2900$ GeV、峰宽 0.1041 GeV、峰位标准误 0.00386 GeV。

`fit_gaussian_core()` 内的 `p=(m, log_s)` 是标准化坐标中的两个参数。`objective(p)` 对选中的每个能量读数计算负对数似然，并用 `prob` 校正只观察核心区间带来的归一化。最优点附近有两个参数方向，因而二阶导数排成 `hess[2,2]`。取逆得到参数协方差，再换回 GeV，得到峰位和峰宽各自的标准误。

拿到各档峰位后，一档能量只占设计矩阵的一行。`design` 的两列是束流能量和常数 1。代码将每行和对应的 $\mu$ 都除以该点的 `mu_se`，因此普通最小二乘等价于用 $1/\sigma_\mu^2$ 加权拟合 $\mu=sE_{\rm true}+t$。函数最后返回反解系数 $a=1/s$、$b=-t/s$，因为应用时已知的是可见能量。`cov_ab` 记录反解后的二参数协方差。

**位置刻度。** `fit_position_calibration()` 使用 `centroids` 和 `truth`。保存训练样本时，`projected_truth()` 已用生成点、入射方向和公共参考面 $z_{\rm ref}=12.5$ mm 算好每个光子的真值。把八档样本沿事例轴拼接为 `[M,2]`，再展平为 `[2M]`，就得到依次排列的 $x_1,y_1,x_2,y_2,\ldots$。原始坐标和“原始减真值”的残差以相同顺序排列。每个坐标占设计矩阵的一行，三列分别是

$$
\sin(2\pi u/p),\quad\sin(4\pi u/p),\quad\sin(6\pi u/p),\qquad p=40.4\ \mathrm{mm}.
$$

这里 $u$ 是原始质心的世界坐标。普通最小二乘给出 $c=(6.99181,-1.48320,0.73296)$ mm，使三列的线性组合预测 $u_{\rm raw}-u_{\rm true}$。这个残差的定义决定了应用时要**减去**预测值。

| 代码中的求解 | 矩阵的一行代表什么 | 默认样本的规模 |
| --- | --- | --- |
| `lstsq(design, means / errors)` | 一档束流，两列是束流能量与常数 1，都除以这档的峰位标准误 | `[8,2] @ [2] → [8]`，求斜率和截距 |
| `lstsq(design, residuals)` | 一枚训练光子的一个坐标，各列为该坐标的 H 个正弦值 | `[16000,3] @ [3] → [16000]`，求三个位置修正系数 |

表里的箭头表示用参数产生预测值。给定矩阵 $A$ 和观测 $y$，`lstsq(A, y)` 求使 $\|A\theta-y\|^2$ 最小的参数 $\theta$。能量拟合中的 `design.T @ design` 是 `[2,2]`，取逆得到斜率、截距的协方差。`jacobian @ cov @ jacobian.T` 把它换算成 $a,b$ 的协方差。`validate_photons()` 核对样本真值和事例号。查看刻度文件时，按配置中的样本名取这一档，例如 `entry = constants["train_raw_GeV"]["gamma_50"]`。`entry["energy_GeV"]` 是束流能量，`entry["fit"]["mu"]` 是拟合得到的原始峰位。

## 6. events.py 将刻度应用到每一行并写回 ROOT

[events.py](../events.py) 的 `reconstruct_file()` 读入原始 ROOT 和刻度 JSON，检查几何与系数是否适用，再把它们交给 `reconstruct_events()`。后者重新调用 `cluster()` 得到 `leading`，向待写出的 `columns` 添加三组量：

| 输入 | 在 `reconstruct_events()` 内的运算 | `event=1` 的实际输出 |
| --- | --- | --- |
| `leading["raw"]` | 有信号时计算 `a * raw + b` | `energy_GeV = 49.974363`；另存的 `energy = 50` 是粒子枪动能 |
| `leading["x"]`、`leading["y"]` | `position_harmonics(...) @ coeff` 做三列与三个系数的点积，分别算出要减的 2.677668、5.169270 mm | `x_mm = 0.325039`、`y_mm = 42.897018`。投影真值为 $(-0.014915,43.700546)$ mm |
| `leading["window"]` | 用同一窗口取 SPD 最大值、PS 沉积和、ECAL 沉积和 | `spd_max_MeV`、`ps_sum_MeV`、`ecal_sum_GeV`，供 PID 使用 |

`calibration_for_geometry()` 先核对输入样本与训练样本的几何、格距及系数阶数。`reconstruct_events()` 中 `hit` 是 `[N]` 布尔数组。一维坐标 `raw[N]` 的位置修正写作 `raw - position_harmonics(raw, pitch, H) @ coeff`，其中 `[N,H] @ [H] → [N]`，每个事例各减去一个偏差。无信号事例保留原编号，种子为 −1。

`write_events()` 完成从「按列计算」到「按行写出」的转换。例如 `columns["energy_GeV"]` 在内存中包含全样本的 `[N]` 个值，ROOT 为这个标量分支绑定一个长度为 1 的缓冲区。写第 `i` 行时，从每个分支的数组取 `values[i]` 填入各自的缓冲区，然后一次 `tree.Fill()` 写下这一整个事例。π⁰ 的双簇能量分支有长度为 2 的缓冲区，一次取同一行的两个数。文件还带有 `calibration_json`，记录实际使用的系数。[重建 ROOT 的分支、单位和状态码](root-format.md)

## 7. pairs.py 在同一个 π⁰ 事例里寻找两个簇

只有 π⁰ 样本再进入 [pairs.py](../pairs.py) 的 `pair_columns()`。对单个事例，`two_showers()` 先取沉积最高的局部峰，再从其窗口外选第二个局部峰。没有第二峰就返回 `no_two_seeds`。找到两枚种子时，各簇都保留自己种子的正沉积，因此下一步可以直接计算能量和质心。

两个窗口重叠时，`weights` 把共有格分给较近的种子，两项权重之和为 1。代码比较的是以毫米计算的浮点距离平方。只有计算值相等才会各取一半，几何上位于中点的格子有时会因舍入而全部分给一侧。最后对两个簇分别做能量和位置刻度，分析模块从 `pair_status == 3` 的行选候选。

| 变量或运算 | 形状 | 用手处理一个事例时，对应的操作 |
| --- | --- | --- |
| `cells`、`grid` | `[C] → [L,L]` | 将同一组读数排成探测器的行、列。`maximum_filter` 给出各格邻域内的最大沉积，`label` 将相邻的平顶峰格并成一枚种子 |
| `distances`、`weights` | 各 `[2,C]` | 第 0 行对应第一簇，第 1 行对应第二簇。每一列记录同一格到两种子的距离平方，或分给两簇的权重 |
| `deposits = weights * cells` | `[2,C] * [C] → [2,C]` | `*` 是逐格相乘，这一步保留格子轴。对每行求和得到两簇各自的可见沉积 |
| `deposits @ x` | `[2,C] @ [C] → [2]` | `@` 在格子轴上做点积，已经完成求和。再除以各簇的可见沉积就得到两枚簇的横向质心；换成 `y` 得到纵向质心 |
| `xy`、`corrected` | 各 `[2,2]` | 第一维是簇，第二维是 $x,y$。修正时 `[2,2,H] @ [H] → [2,2]`，只沿谐波轴求和。`xy.T` 的第一行就是可写入 `pair_x_raw_mm` 的两个值 |

以 `pi0_10` 的 `event=0` 为例，两个完整的 3×3 窗口互不重叠。种子是格 56 和 43，种子格沉积分别为 600.613 和 589.152 MeV。把各自窗口相加并刻度后，两个簇的能量是 **4.829305 和 5.068889 GeV**。第二个簇的总能量反而更高，因为排种子时比较的是峰顶那个格子的读数。这一行的两个修正后位置依次为 $(65.223,-8.152)$ mm 和 $(-66.083,6.205)$ mm。

## 8. performance.py 用奇数编号的光子测分辨率

[performance.py](../performance.py) 的 `read_sample()` 读取带有刻度的 ROOT，检查内嵌刻度，选择 `(event % 2 == 1) & (raw_GeV > 0)`。`analyze()` 将测试能量送回 `fit_gaussian_core()`。这次输入已经是 `energy_GeV`，输出宽度除以束流能量就是能量分辨率。位置部分由 `position()` 直接计算残差的均值、样本标准差及中央 68% 区间的半宽。报告中用于位置分辨率的 `sigma` 对应 `np.std(residual, ddof=1)`。

例如 50 GeV 测试光子的能谱核心宽 0.6346 GeV，所以能量分辨率为 $0.6346/50=1.27\%$。最后 `fit_resolution()` 用各能量点及其统计误差拟合

$$
\frac{\sigma_E}{E}=\sqrt{\frac{\alpha^2}{E}+\beta^2+\frac{\gamma^2}{E^2}}.
$$

取 $E$ 的数值单位为 GeV，默认样本的报告给出 $(\alpha,\beta,\gamma)=(0.08477,0.004936,0.06232)$，$\chi^2/\mathrm{ndf}=3.59/5$。这个拟合使用独立测试光子；能量标尺的直线拟合使用八档训练峰，两者各有自己的 $\chi^2$。[响应与分辨率图](../../runs/2000/figures/photon_response.pdf)

`fit_resolution()` 中的 `design[K,3]` 每行是 $(1/E,1,1/E^2)$。`q * unit` 是缩放后还原的 $(\alpha^2,\beta^2,\gamma^2)$。矩阵与这个向量相乘得到每档的**分辨率平方**。函数开平方，用预测值减去观测值，再除以该点标准误，把这 `K` 个残差交给拟合器。内部的 `profile(qi)` 固定一个参数，再拟合另外两个，寻找 $\chi^2$ 比最小值增加 1 的区间边界。

回到 `analyze()`，每个能量点的 `resolution_se` 来自测试能谱峰宽的不确定度，拟合三项分辨率时使用这个值。`resolution_se_total` 另计入所有能量点共有的能标斜率误差。相对峰位偏差的误差还依赖截距，代码用 `gradient @ cov_ab @ gradient` 传播 $a,b$ 的协方差，形状为 `[2] @ [2,2] @ [2] → 标量`。

这个文件后半段主要在画图。遇到绘图函数，可以从想看的图倒着找。

| 默认输出（PNG 和 PDF） | 代码入口 | 在图上读什么 |
| --- | --- | --- |
| `photon_energy` | `plot_distributions() → plot_energy_spectrum()` | 每档的测试能谱、核心高斯拟合与束流真值参考线；标出拟合峰位 μ 和宽度 σ 及其统计误差 |
| `photon_position` | `plot_distributions() → plot_centroids()`、`plot_position_residuals()` | 每档原始质心的二维分布，以及原始 $x,y$ 残差的直方图 |
| `photon_response` | `plot_response()` | 八档测试光子的能量分辨率及三项拟合、峰位相对束流能量的偏差 |
| `photon_position_calibration` | `evaluate_positions() → plot_position_calibration()` | 左侧画一个格距内要减去的位置偏差，右侧比较修正前后的测试位置分辨率 |
| [photon_energy_before_after](../../runs/2000/figures/photon_energy_before_after.pdf) | `plot_energy_comparison()` | 左、中两栏分别画同一批奇数事例的 `raw_GeV`、`energy_GeV`。右栏将训练得到的 $aE_{\rm raw}+b$ 与八档测试光子的“原始峰位、已知束流能量”点对照 |
| [photon_position_before_after](../../runs/2000/figures/photon_position_before_after.pdf) | `plot_position_comparison()` | 左、中两栏用同一套坐标和色标分别画 `(x_raw_mm, y_raw_mm)` 和 `(x_mm, y_mm)`。右栏的 $u$ 表示单个横向坐标，取 $x$ 或 $y$。曲线为 $u-\sum_k c_k\sin(2\pi k u/p)$，并用按原始坐标分箱的测试真值均值检验它 |

看 50 GeV 的同一批光子时，在 `photon.json` 的 `points` 中找到 `energy_GeV = 50`。该行的 `train_raw_GeV.mu` 是偶数训练事例的原始峰位 8.2900 GeV。两张测试能谱对应的字段是 `test_raw_GeV.mu`（8.2934 GeV）与 `test_cal_GeV.mu`（50.1294 GeV）。对于位置，在 `position_calibration.points` 找同一档，`x.raw_mm.sigma` 是 5.6521 mm，`x.corrected_mm.sigma` 是 0.9802 mm。前者来自原始质心减真值，后者来自修正质心减同一真值。

`panel_title()`、`frame()`、`draw_graph()`、`reference_line()` 分别绘制面板标题、坐标框、数据曲线和参考线，`log_energy_bounds()` 给对数能量轴留白。`analyze()` 最后把各档统计量、分辨率拟合和位置检验写入 [photon.json](../../runs/2000/results/photon.json)。

## 在 Python 中跟踪同一事例

从 `LAB/final/` 启动 Python，运行下面的代码即可直接调用项目函数。示例读取已有样本和系数，打印的是计算得到的数值。

```python
from pathlib import Path
import json
import numpy as np

from reconstruction.run import read_settings
from reconstruction.clusters import DEFAULT_BRANCHES, load, geometry, cluster, position_harmonics
from reconstruction.events import reconstruct_events

cfg = read_settings(Path("reconstruction/config/run.yaml"))
sample = cfg.raw_dir / "gamma_50.root"
events = load(sample, (*DEFAULT_BRANCHES, "pdg", "energy", "spd"))
geom = geometry(sample, events["ecal"].shape[1],
                cfg.reference_depth_mm, cfg.window_radius_cells)
row = np.flatnonzero(events["event"] == 1).item()
leading = cluster(events, geom)
constants = json.loads(cfg.calibration.read_text())
reco = reconstruct_events(events, geom, constants)

print(events["ps"].shape, np.flatnonzero(leading["window"][row]).tolist())
print(f'seed={leading["seed"][row]}, raw={leading["raw"][row]:.6f} GeV')
print(f'E={reco["energy_GeV"][row]:.6f} GeV, '
      f'x={reco["x_mm"][row]:.6f} mm, y={reco["y_mm"][row]:.6f} mm')

xy = np.array([leading["x"][row], leading["y"][row]])
coeff = np.asarray(constants["position_calibration"]["coefficients_mm"])
basis = position_harmonics(xy, geom["pitch_mm"], len(coeff))
print("基函数", basis.shape, "系数", coeff.shape, "要减去的偏差/mm", np.round(basis @ coeff, 3))
```

```text
(2000, 100) [24, 25, 26, 34, 35, 36, 44, 45, 46]
seed=35, raw=8.267723 GeV
E=49.974363 GeV, x=0.325039 mm, y=42.897018 mm
基函数 (2, 3) 系数 (3,) 要减去的偏差/mm [2.678 5.169]
```

[README](../README.md) 汇总运行命令、输入输出和默认结果。[root-format.md](root-format.md) 按 ROOT 分支列出类型、单位及无信号时的取值。阅读时遇到的 `shared` 导入来自相邻目录，其中 [config.py](../../shared/config.py) 读 YAML 和路径，[rootio.py](../../shared/rootio.py) 读树及交换元数据，[rootplot.py](../../shared/rootplot.py) 设置 ROOT 样式并导出图。
