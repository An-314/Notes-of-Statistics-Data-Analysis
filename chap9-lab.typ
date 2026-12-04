#import "@preview/scripst:1.1.2": *

#pagebreak(weak: true)
#show figure: set block(breakable: true)

= 粒子物理模拟（五）

// 第十讲 lecture_10_Simulation5_v3.pdf，第1–2页。
一次完整的物理模拟把理论模型给出的初始事例逐步转化为可与实验比较的观测量。产生子给出初级粒子，Geant4模拟粒子在探测器中的输运，电子学模拟将能量沉积、到达的光子或收集电荷转化为读出量，最后通过刻度、重建和分析得到所需的物理量。BESIII飞行时间探测器（TOF）的例子从入射粒子开始，一直算到时间分辨率。

== 物理产生子

=== 从物理模型到初始事例

// 第3–6页。
物理产生子（Event Generator）依据物理模型模拟对撞、相互作用和衰变，给出反应截面、末态粒子的能量和动量分布、衰变道及其产物。截面具有面积量纲，结合入射通量及靶条件可预测反应率。生成的事例用于实验设计、分析方法验证和理论研究。

- 研究Higgs或$Z$的产生与衰变时，需要模拟产生截面和末态分布，评估实验对目标过程的灵敏度。
- 大亚湾的反贝塔反应、正负电子对撞机的Bhabha散射，以及LHCb的$B$强子衰变，可以利用已知过程的性质研究其他问题，并验证可达到的测量精度。

Geant4接收能够在探测器中继续输运的粒子，例如$K$、$pi$、电子和光子。事例记录给出粒子类型、四动量，以及所需的顶点位置和时间。同一事例中各粒子的四动量应保留运动学关联。Higgs等短寿命粒子通常先由产生子模拟衰变，末态夸克和胶子经强子化后，再把适当的产物交给Geant4。

=== 反贝塔反应

// 第7页。
大亚湾反应堆反中微子在探测器中通过反贝塔反应产生正电子和中子。
$
  overline(nu)_e+p -> e^+ + n
$
在核子反冲的零阶近似下，微分截面可写成
$
  lr(((dif sigma)/(dif cos theta)))^(0)
  = sigma_0/2 [(f^2+3g^2)+(f^2-g^2)v_e^(0) cos theta]
  E_e^(0) p_e^(0)
$
$theta$为正电子相对入射反中微子的夹角，$v_e^(0)$、$E_e^(0)$和$p_e^(0)$为零阶的正电子速度（取$c=1$）、总能量和动量大小。$f$、$g$分别代表矢量和轴矢量耦合，$sigma_0$包含弱相互作用的总体归一化。较精确的角分布包含核子反冲和弱磁性修正。#link("https://doi.org/10.1103/PhysRevD.60.053003")[Vogel 与 Beacom，Phys. Rev. D 60, 053003 (1999)]。

MeV能区的反应截面约为$10^(-42) "cm"^2$量级。若从入射反中微子开始逐个等待相互作用，绝大多数事例不会留下信号。可对已发生反应的事例直接抽样顶点和末态运动学，再把相关联的正电子、中子四动量交给Geant4。预测绝对事例率时另计通量、截面和靶质子数。

=== Bhabha散射与亮度

// 第8页。
Bhabha散射为$e^+e^- -> e^+e^-$。产生子直接生成散射后的正负电子对。这个过程有高阶QED计算，常用于对撞机亮度监测和刻度。
$
  R=cal(L) sigma
$
$cal(L)$是瞬时亮度，$sigma$是所选过程的截面。用选中的事例计数反推积分亮度时，需要在相同相空间定义下计入接受度、选择效率和本底。

#figure(image("pic/chap9-lab/bhabha.png", width: 77%), caption: [Bhabha散射在最低阶的湮灭道和交换道。])

== 探测器模拟

=== 输运提供的观测量

// 第9–11页。
探测器设计需要回答三个问题。装置对目标物理过程是否敏感？新探测器能否达到预期性能？给定的屏蔽材料能否有效减小本底？Geant4通过输运与相互作用提供这些问题所需的模拟输入。

例如，入射电子和光子在量能器晶体中产生簇射。根据探测器的几何和材料，可记录能量沉积、粒子数和对应的空间、时间分布。若要从能量沉积预测后端硅光二极管的信号，还需描述闪烁发光、反射膜、光收集、光电转换和电子学响应。光学过程可用Geant4模拟，所需的读出模型由应用定义。

#figure(
  image("pic/chap9-lab/emc-crystal.png", height: 130pt),
  caption: [BESIII量能器晶体。外部有反射材料包裹，后端的读出盒内有硅光二极管。],
)

=== 次级粒子的产生阈

// 第12页。
电离和轫致辐射等过程可能产生大量低能次级粒子。Geant4用长度指定建议的产生阈（production cut），并在初始化时对每个材料与阈值的组合计算对应的动能阈。$e^-$与$e^+$的转换与估计射程相关，$gamma$的转换使用有效吸收长度，质子的阈主要用于强子弹性散射的反冲离子产生。转换可由`G4VRangeToEnergyConverter`的派生类处理。

物理过程仍有各自的产生条件。电离和轫致辐射可把阈下的能量转移计入沿步能损和局部沉积。衰变等过程可以采用自身条件。产生阈作用于*次级粒子的产生*，已被接受的粒子按正常规则继续输运，直到停止、离开几何或发生使径迹终止的过程。#link("https://geant4.web.cern.ch/documentation/dev/bfad_html/ForApplicationDevelopers/TrackingAndPhysics/thresholdVScut.html")[Geant4 应用开发手册]与#link("https://geant4.web.cern.ch/documentation/dev/prm_html/PhysicsReferenceManual/electromagnetic/energy_loss/setcuts.html")[射程阈到能量阈的转换]。

许多参考物理列表的默认射程阈为$0.7 "mm"$。用`/run/verbose 1`可查看运行信息。下表为同一组$700 mu"m"$射程阈在两种材料中的转换示例，数值取决于物理配置。

#figure(
  three-line-table[
    | 材料 | $gamma$ | $e^-$ | $e^+$ | 质子 |
    | --- | --- | --- | --- | --- |
    | `G4_AIR` | 990 eV | 990 eV | 990 eV | 70 keV |
    | `G4_Pb` | 94.6952 keV | 1.00699 MeV | 946.936 keV | 70 keV |
  ],
  caption: [示例物理列表输出中的能量阈。],
)

=== 能量阈与射程阈的比较

// 第13页。
考虑动量$500 "MeV"\/c$的质子穿过取样量能器，液氩灵敏层和铅吸收层各厚$4 "mm"$。Geant3的例子采用固定能量阈$450 "keV"$，在铅层跟踪了较多短程次级。Geant4的例子采用$0.7 "mm"$射程阈，转换后的电子阈在液氩约为$270 "keV"$，在铅约为$1 "MeV"$。液氩保留较细致的显式输运，铅中需要跟踪的短程次级较少。射程阈使不同材料中的输运精度基于相近的空间尺度。

#figure(
  image("pic/chap9-lab/cut-comparison.png", width: 68%),
  caption: [取样量能器中固定能量阈（上）与固定射程阈（下）的比较。],
)

=== 轫致辐射与薄探测器

// 第14–15页。
轫致辐射的软光子谱近似随光子能量$k$按$1/k$增长。显式生成和输运每个很软的光子会增加计算成本。若相关软光子的吸收长度远短于关心的空间尺度，可将其能量计入母粒子所在步的局部沉积。高于适用产生阈的辐射则可生成光子并单独输运。

#figure(
  grid(
    columns: (1fr, 1fr),
    gutter: 8pt,
    image("pic/chap9-lab/brems-dcs.png", width: 100%), image("pic/chap9-lab/photon-attenuation.png", width: 100%),
  ),
  caption: [左图表示轫致辐射软光子区的处理，右图给出不同材料中的光子衰减尺度。],
)

例如，可把全局射程阈设为$0.1 "mm"$，或者单独指定电子的射程阈。下面两行为两种设置方式，应在合适的运行状态下选择使用。

```text
/run/setCut 0.1 mm
/run/setCutForAGivenParticle e- 0.1 mm
```

薄探测器中，次级粒子可能带着能量离开敏感层。把其能量留在母粒子所在步会高估层内沉积。$45 "MeV"$电子穿过$5 mu"m"$硅层的例子显示，射程阈从小于层厚增加到大于层厚后，平均沉积能量随阈值上升。经验上先把射程阈取在灵敏层厚度以下，可从半厚度量级开始，再减小阈值检查观测量是否稳定。射程阈与控制单步长度的设置各自作用于不同阶段。

#figure(
  image("pic/chap9-lab/thin-silicon.png", width: 94%),
  caption: [45 MeV电子在5 μm硅层中的沉积能量随产生阈的变化。原图附有不同阈值的结果表。],
)

== 电子学模拟

=== 从模拟命中到数字读出

// 第16–18页。
电子学模拟的目标是从输运输出得到实验中可读取的电荷、时间和波形。ADC将模拟幅度或积分电荷转换为数字量，TDC记录时间，FADC按固定时间间隔采集波形。可以逐级模拟光电转换、放大、整形和数字化，也可以直接用标定数据对读出响应作参数化。

#figure(image("pic/chap9-lab/pmt-fadc.png", width: 90%), caption: [光电倍增管（PMT）与FADC读出的示例波形。])

在大亚湾的电荷脉冲例子中，Geant4逐个输运光学光子并记录其到达PMT光阴极的时间。由量子效率等因素决定是否产生有效光电子。每个光电子以具有典型宽度的高斯脉冲表示，按相应的到达时刻平移后叠加。再模拟阈值、积分及电路的数字化测量，给出ADC的电荷读数和TDC的时间读数。

#figure(
  image("pic/chap9-lab/single-electron-pulse.png", width: 83%),
  caption: [从单个光电子的到达时间到具有有限宽度的电信号脉冲。],
)

=== ADC的积分窗口与波形

// 第19页。
以负极性脉冲为例，积分电荷由去基线后的脉冲面积决定。阈值影响触发时刻，有限窗口会截去脉冲的一部分。若窗口宽度为25 ns，窗口的起点及其相对脉冲尾部的位置都会影响读数。峰高可作为另一种观测量，当波形随幅度、位置或电子学条件改变时，峰高和面积的对应关系也会改变。

可用对数正态形状拟合时间轴移位后的正变量$x$。记$x$为以固定时间单位表示的无量纲数值，其形状函数为
$
  f_X(x)= 1/(sigma x sqrt(2pi))
  exp(-(ln x-mu)^2/(2sigma^2)), quad x>0.
$
描述实际电压还需给定基线、极性、幅度与时间原点。

#figure(
  image("pic/chap9-lab/adc-window.png", width: 73%),
  caption: [脉冲数据与对数正态波形的比较。竖线表示示例积分窗口。],
)

=== TDC的过阈时间

// 第20页。
前沿鉴别器把脉冲第一次达到阈值的时刻作为时间读数。形状相近时，绝对幅度较大的脉冲在前沿较早越过同一阈值。这个随幅度或总电荷变化的时移称为time walk。TOF要求亚纳秒精度，因而需要在模拟中保留幅度与过阈时间的相关性，并在分析时校正。

#figure(
  image("pic/chap9-lab/tdc-crossing.png", width: 70%),
  caption: [负极性脉冲的前沿过阈时刻。水平线表示阈值，竖线标出对应时刻。],
)

=== 波长匹配与电荷收集

// 第21页。
光阴极量子效率随波长变化。若$S(lambda)$为进入光收集系统前的光子数谱，$T(lambda)$包含光传输和几何收集的概率，则光电子数的期望为
$ overline(N)_"pe"=integral S(lambda) T(lambda) "QE"(lambda) dif lambda. $
若谱已在光阴极处统计，光传输损失已包含在$S(lambda)$中，积分中可取$T(lambda)=1$。两种光谱的波长范围有差别时，同一常数量子效率未必适用。左下图给出玻璃色散$n(lambda)$，它影响Cherenkov光的产生条件与传播。

#figure(
  grid(
    columns: (1fr, 1fr),
    gutter: 9pt,
    align: horizon,
    stack(dir: ttb, spacing: 5pt, image("pic/chap9-lab/scintillator-spectrum.png", width: 100%), image(
      "pic/chap9-lab/glass-dispersion.png",
      width: 95%,
    )),
    image("pic/chap9-lab/pmt-qe.png", width: 96%),
  ),
  caption: [左上为闪烁光波长谱，左下为不同玻璃的色散曲线，右图给出PMT的光阴极灵敏度和量子效率。],
)

== 刻度、重建与分析

// 第22–23页。
*刻度*（Calibration）利用具有已知能量、时间或位置的粒子或信号确定探测器响应。能量、时间等刻度函数把电子学读数转换到一致的物理尺度，并修正依赖于读出单元、位置和信号幅度的偏差。

*重建*（Reconstruction）从电荷、时间和波形提取物理量，包括径迹、顶点和能量重建，以及利用不同探测器响应进行粒子鉴别（Particle Identification，PID）。原始读数到粒子种类、方向和动量之间，需要经过与探测器相适应的重建算法。

*分析*（Analysis）使用重建得到的粒子种类、动量和其他信息搜索新粒子、测量已知粒子的性质或检验理论模型。对模拟使用与实验一致的重建和选择，可评估相应的效率和分辨率。

== BESIII塑料闪烁体TOF模拟

=== 飞行时间与粒子鉴别

// 第24–26页。
BESIII的桶部TOF位于主漂移室（MDC）之外、电磁量能器之内，图中的半径约为$0.8 "m"$。先通过磁场中的径迹得到带电粒子的动量$p$及飞行路程$L$，再将实测飞行时间和各质量假设下的预期值比较。对于质量为$m$的粒子，
$
  t(L,p,m) = L/(beta c) = L/c sqrt(1+((m c)/p)^2)
$
同一$p$和$L$下，质量越大，飞行时间越长。TOF可用塑料闪烁体或电阻板室（RPC）等探测器实现快速测时。模拟既用于比较设计，也用于理解时间响应中各项贡献。#link("https://arxiv.org/abs/0911.4960")[BESIII探测器设计与建造]。

#figure(
  image("pic/chap9-lab/besiii-detector.png", width: 91%),
  caption: [BESIII探测器剖面。红圈标出桶部TOF在主漂移室外的位置。],
)

图中列出的设计量级是时间分辨小于$70 "ps"$、在$p approx 1 "GeV"/c$处达到约$3sigma$的$K/pi$分离。若取$L=0.8 "m"$，按$K^(plus.minus)$、$pi^(plus.minus)$的质量估算，两者相差约$282 "ps"$。例如，两种假设的时间误差各为$70 "ps"$，差值除以合成误差$sqrt(sigma_K^2+sigma_pi^2)$约为2.9。实际分离能力还取决于径迹长度、起始时间与采用的分离度定义。

#figure(
  image("pic/chap9-lab/tof-pid.png", width: 59%),
  caption: [质子、$K$和$pi$的飞行时间随动量的变化。相同动量处的曲线间距可与测时误差比较。],
)

=== 单块闪烁体的设计研究

// 第27–28页。
单块塑料闪烁体模拟比较了BC404与BC408、4 cm与5 cm厚度，以及PMT用空气或硅脂耦合时的响应。入射粒子产生的光子可到达PMT、在界面反射，或从闪烁体逸出。材料、几何和耦合条件共同决定光收集和时间分布。#link("https://doi.org/10.1088/0957-0233/15/7/N02")[Zhang 等，Simulation study for a single TOF scintillator using GEANT4，Meas. Sci. Technol. 15 (2004) N54–N57]。

#figure(
  image("pic/chap9-lab/single-tof-bar.png", width: 89%),
  caption: [入射电子穿过闪烁体。闪烁光沿不同路径传播，部分光子到达端面的PMT。],
)

#figure(
  three-line-table[
    | 闪烁体参数 | BC404 | BC408 |
    | --- | --- | --- |
    | 基材 | 聚乙烯基甲苯 | 聚乙烯基甲苯 |
    | 原子数比 H:C | 11:10 | 11:10 |
    | 密度（g/cm³） | 1.032 | 1.032 |
    | 折射率 | 1.58 | 1.58 |
    | 光输出（相对蒽，%） | 68 | 64 |
    | 快成分上升时间（ns） | 0.7 | 0.9 |
    | 快成分衰减时间（ns） | 1.8 | 2.1 |
    | 光衰减长度（cm） | 140 | 210 |
    | 发射峰值波长（nm） | 408 | 425 |
  ],
  caption: [设计研究中采用的两种塑料闪烁体参数。],
)

#figure(
  three-line-table[
    | FM-PMT R5924 参数 | 数值 |
    | --- | --- |
    | 有效光阴极直径 | 39 mm |
    | 增益（1 T磁场） | $2.5 times 10^5$ |
    | 渡越时间 | 9.5 ns |
    | 渡越时间涨落（FWHM） | 440 ps |
    | 上升时间 | 2.5 ns |
  ],
  caption: [设计研究中采用的细网型光电倍增管参数。],
)

=== 从Hit时间到TDC时间

// 第29–30页。
$t_"Hit"$是入射粒子到达探测器的时刻，测得的$t_"TDC"$对应PMT电压脉冲的过阈时间。两者之差包含粒子从入射到沉积能量的时间、闪烁发光延迟、光传播时间、PMT渡越时间和脉冲前沿形成的时间。过阈延迟受光电子数、增益和波形影响，有随幅度变化的time walk，同时存在逐事例涨落。

#figure(
  image("pic/chap9-lab/hit-to-tdc.png", width: 87%),
  caption: [入射粒子抵达闪烁体的Hit时间与PMT脉冲的TDC过阈时间。],
)

模拟从入射粒子信息出发，先逐步计算沉积能量并生成闪烁光，再跟踪光子的反射与折射，记录到达PMT的光子数及时间，最后进行光电转换、脉冲叠加、ADC/TDC读出和时间刻度。

#figure(
  image("pic/chap9-lab/tof-workflow.png", height: 283pt),
  caption: [从Geant4输运到TOF本征时间分辨估计的处理顺序。],
)

=== 闪烁发光的时间分布

// 第31页。
在线性光产额模型中，平均闪烁光子数正比于该步沉积的能量。`G4Scintillation`按材料参数生成光子，出射方向各向同性。若还考虑淬灭，光产额使用相应的可见沉积能量。光子的发光时刻要从材料的时间响应抽样，设计研究中采用的模型为
$
  P(t_"emit") = 1/(1+R) lr(
    [
      (e^(-t_"emit"/tau_2)-e^(-t_"emit"/tau_1))/(tau_2-tau_1)
      + R/tau_3 e^(-t_"emit"/tau_3) ]
  ), quad t_"emit" >= 0
$
$tau_1$与$tau_2$分别是快成分的上升和衰减常数，$tau_3$是慢成分的衰减常数，$R$是慢成分与快成分的积分权重之比。

可为模块化物理列表注册光学物理，并参阅Geant4的`examples/extended/optical`。下面的片段放在物理列表初始化之前。

```cpp
#include "G4OpticalPhysics.hh"

auto opticalPhysics = new G4OpticalPhysics();
physicsList->RegisterPhysics(opticalPhysics);
```

在`DetectorConstruction`中还需设置材料的闪烁光谱、光产额、时间常数、折射率和吸收长度，并按几何设置相关光学表面。TOF模型的发光时间式用于说明快、慢成分。数值实现需采用与所配置的Geant4版本和实际材料一致的时间分布。#link("https://geant4.web.cern.ch/documentation/dev/bfad_html/ForApplicationDevelopers/TrackingAndPhysics/physicsProcess.html")[Geant4光学过程说明]。

=== 光传播与PMT耦合

// 第32–33页。
闪烁光在介质中的传播、体吸收、瑞利散射与边界相互作用分别涉及`G4Transportation`、`G4OpAbsorption`、`G4OpRayleigh`与`G4OpBoundaryProcess`。需要记录光子进入PMT玻璃窗的概率及时间。对这组设计，两种耦合介质为空气（$n approx 1$）和硅脂（$n=1.43$）。

在直条与镜面反射的近似下，设$d$为发光点沿初始光线方向到第一个端面的轴向距离，$L$为闪烁体长度，$n$为端面反射后完整跨越条长的次数，$theta$为光线与条轴的夹角，则条内的光程和传播时间为
$
  l_"pro"=(d+n L)/(cos theta), quad
  t_"pro"=n_"scint" l_"pro"/c
$
这里按常折射率$n_"scint"$估计传播速度。在端面处，若$n_"couple"<n_"scint"$，由Snell定律得到临界角
$
  theta_"cut"=arcsin(n_"couple"/n_"scint")
$
小于临界角的光才可能透射到耦合介质，透射率还受界面反射和几何条件影响。硅脂使两侧折射率更接近，扩大可以透射的入射角范围。

#figure(image("pic/chap9-lab/reflected-paths.png", width: 82%), caption: [闪烁光在直条中的反射、逸出及端面耦合。])

对于厚5 cm的BC404，假设在$z=0$发光，研究得到空气和硅脂耦合的光收集效率分别为$(2.54 plus.minus 0.06)%$和$(5.9 plus.minus 0.1)%$。空气耦合的光程分布范围较窄，硅脂耦合接收了更多长光程光子。时间分辨还受有效光电子统计、光传播时间分布、电子学和读出算法影响。

#figure(
  image("pic/chap9-lab/coupling-distance.png", width: 72%),
  caption: [不同耦合介质下到达BC404前向PMT的光传播距离分布。绿色填充为空气耦合，线框为硅脂耦合。],
)

=== PMT单光电子响应

// 第34页。
到达PMT的光子按量子效率转化为光电子，再经过收集、倍增和读出电路形成脉冲。该例使用由脉冲电路响应与高斯时间展宽组合得到的单光电子电压函数。记$C_e$为单电子电荷幅值，$G$为PMT增益，$sigma$描述该脉冲模型中高斯项的时间展宽，电容$C$、$C_a$及电阻参数$R$、$Z$由读出电路决定。脉冲写为
$
  v(t) & = (G C_e)/(2 C_a) 1/(b-a) lr(
           [
             b e^(b t+b^2 sigma^2/2) op("erfc") lr(((-b sigma-t/sigma)/sqrt(2))) \
             & quad - a e^(a t+a^2 sigma^2/2) op("erfc") lr(((-a sigma-t/sigma)/sqrt(2))) ]
         )
$
其中$op("erfc")$为互补误差函数。实际输出的电压极性由读出电路确定，图中的负脉冲按对应极性叠加。
$
     a & = - (beta+sqrt(beta^2-4gamma))/2, quad
         b = - (beta-sqrt(beta^2-4gamma))/2, \
  beta & = ((R+Z)C+2 C_a R)/(2 C C_a R Z), quad
         gamma=1/(2 C C_a R Z)
$
单光电子响应的增益$G$按高斯分布取样，相对RMS为33%。脉冲模型参考Jones的CDF Note 5358，具体参数取所研究的PMT与读出电路。#link("https://cpc.ihep.ac.cn/article/id/e2979eb5-9dc8-4837-8049-4d2592e17c79")[单块TOF闪烁体模拟的并行研究]。

=== 脉冲叠加与读出

// 第35–36页。
一个事例的PMT输出是所有有效光电子响应的叠加。第$i$个光电子的延迟由四项组成，
$
  V_"PMT"(t) = sum_(i=1)^(N_"pe") v_i
  lr((t-(t_"TT"+t_"dep"+t_"emit"+t_"pro")_i))
$
$t_"dep"$是入射粒子从Hit到该步沉积能量所用的时间。$t_"emit"$与$t_"pro"$对应发光延迟及光传播时间。$t_"TT"$是PMT渡越时间，在此按高斯分布采样。若将R5924的$440 "ps"$ FWHM用于这一高斯分布，标准差约为$187 "ps"$，其均值由渡越时间参数给出。

#figure(
  image("pic/chap9-lab/pmt-superposition.png", width: 68%),
  caption: [第一倍增极处的光电子到达时间、叠加后的PMT脉冲和单光电子电压响应。],
)

以前沿第一次越过幅值$30 "mV"$的时刻作为TDC信号。ADC的积分电荷按本例读出电路的归一化，由积分门内去基线后的电压脉冲面积除以$2 Z$得到。
$
  Q=1/(2 Z) abs(integral_(t_1)^(t_2) [V_"PMT"(t)-V_"base"] dif t)
$
取绝对值表示此处采用负脉冲的正电荷幅值。积分门与电路阻抗由实际配置决定。

=== 时间刻度与本征分辨

// 第37–38页。
经电荷和位置刻度后，从TOF的测量时间$t_"TOF"$估计真实Hit时间。用$z$表示命中在闪烁体长度方向上的坐标，采用
$
  hat(t)_"Hit" & = t_"TOF"-t_"corr", \
      t_"corr" & = S/Q^x+P_5(z), quad P_5(z)=sum_(j=0)^5 a_j z^j
$
第一项描述随电荷$Q$变化的time walk，第二项描述位置依赖的时间偏差。在有效电荷的事例上，以模拟真值$t_("Hit", "true")^i$与经刻度的重建值$t_("Hit", "exp")^i$的绝对残差和为目标，
$
  d t= sum_i abs(t_("Hit", "true")^i - t_("Hit", "exp")^i)
$
遍历模拟事例，调节$S$、$x$及$P_5$的系数使目标最小。完成刻度后，从残差分布的宽度估计本征时间分辨$sigma$。目标函数用于定参数，分辨率则用残差分布评估。

#figure(
  image("pic/chap9-lab/tof-calibration.png", width: 95%),
  caption: [由测得时间和位置修正Hit时间，再考察重建时间与真值的残差。],
)

=== 耦合、厚度与材料的比较

// 第39页。
在该单块闪烁体设计的模拟条件下，本征时间分辨达到71–75 ps量级，结果还需束流测试验证。硅脂耦合明显优于空气耦合。4 cm与5 cm厚度差别不大，BC404与BC408在本例中的总体差别也不大。

#figure(
  image("pic/chap9-lab/coupling-resolution.png", width: 89%),
  caption: [时间分辨随命中位置的变化。三种符号分别表示前向PMT、后向PMT及双端加权平均。实心与空心符号比较有硅脂与无硅脂的情形。],
)

== 小结与补充

// 第40页。
- 产生子按模型生成初级事例并提供入射粒子的种类、顶点与四动量。
- 探测器模拟利用几何、材料和物理过程输运粒子，记录能量沉积、时空信息或到达读出面的光子。
- 电子学模拟把光或收集电荷转化为波形、ADC/TDC数字读出。
- 刻度、重建和分析用读出数据估计物理量，评估效率与分辨率。

=== 光信号与直接电荷读出

// 第41页。
闪烁体的能量沉积先转化为光，再按光收集与光电转换的响应得到电信号。阳极丝或阳极板等装置则在电荷收集后由读出电路产生电子学信号，可用等效RC响应描述脉冲形状。晶体量能器后端的硅光二极管信号由到达它的光谱和器件响应决定。

#figure(image("pic/chap9-lab/emc-readout.png", width: 49%), caption: [晶体后端的硅光二极管读出盒。])

=== TOF系统的分辨预算

// 第42页。
从单元本征分辨到系统分辨，还要计入电子学、束团时空分布、命中位置和预期飞行时间的不确定度。下表是设计阶段针对1 GeV缪子的预算。图中将非TOF贡献概括为约60 ps量级。若有两层或双端读出，组合分辨取决于各贡献的大小及相关性，共享的起始时间误差会保留在组合结果中。

#figure(
  three-line-table[
    | 贡献 | 桶部 | 端盖 |
    | --- | --- | --- |
    | 单层TOF本征分辨 | 80–90 ps | 80 ps |
    | 电子学 | 25 ps | 25 ps |
    | 束团长度 | 15 mm，35 ps | 15 mm，35 ps |
    | 束团时间 | 约20 ps | 约20 ps |
    | $z$位置误差 | 5 mm，25 ps | 10 mm，50 ps |
    | 预期飞行时间分辨 | 30 ps | 30 ps |
    | 单层TOF总分辨 | 100–110 ps | 110–120 ps |
    | 双层TOF总分辨 | 80–90 ps |  |
  ],
  caption: [桶部与端盖TOF的设计分辨预算。],
)

表中的总分辨是系统指标，前面单块闪烁体模拟的71–75 ps是在对应光学条件和刻度方法下得到的本征结果。

=== 地下实验的宇宙线缪子产生子

// 第43页。
先用地表宇宙线缪子产额产生初始粒子，再用Geant4模拟缪子穿过山体。地表能量和天顶角的联合分布可由修正Gaisser参数化给出。用$I^*$表示每单位面积、时间和立体角的强度，参考的能谱写作
$
  (dif I^*)/(dif E_mu) & = 0.14 lr((E_mu^* / "GeV"))^(-2.7) \
                       & quad times lr(
                           [
                             1/(1+(1.1 E_mu cos theta^*)/(115 "GeV"))
                             +0.054/(1+(1.1 E_mu cos theta^*)/(850 "GeV")) ]
                         )
$
其中
$ E_mu^*=E_mu+(3.64 "GeV")/(cos theta^*)^1.29. $
$E_mu$是地表缪子能量，$theta$是地表天顶角，$theta^*$计入大气曲率修正。按每单位立体角定义，上式强度谱的单位为$"cm"^(-2) "s"^(-1) "sr"^(-1) "GeV"^(-1)$。如果对方位角积分而改用$cos theta$作抽样变量，需要计入相应的立体角测度。通过一个给定平面产生入射缪子时，还应采用与通量定义一致的面积投影。#link("https://arxiv.org/abs/1509.06176")[Guan 等，海平面宇宙线缪子通量参数化]。

#figure(image("pic/chap9-lab/muon-mountain.png", width: 75%), caption: [缪子穿过山体的Geant4输运示意。])

在地下选定记录面，保存到达该处的缪子能量、动量和方向分布，作为地下探测器模拟的产生子。厚度和能损随入射方向变化，保存事例时应保留地下能量与方向的关联。
