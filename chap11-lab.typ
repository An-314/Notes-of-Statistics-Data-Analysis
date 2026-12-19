#import "@preview/scripst:1.1.2": *

#pagebreak(weak: true)
#show figure: set block(breakable: true)

= 置信区间估计与 RooStats

// lecture_12_CLs_v3.pdf，封面题作“第十三讲：置信区间估计”，示例目录为 Lec13。
// 第1–4页。计数实验部分取材于 Wouter Verkerke 的 Advanced Statistics Course (2012)。
前一章从质量谱拟合得到了信号产额及其误差。若在预期有 5 个本底事例的区间内实际看到 7 个事例，信号产额的最佳估计是 2。这个结果离发现信号还有多远？数据又允许多大的信号？两问都可以由同一个计数模型回答，但检验的假设和计算尾概率的方向不同。

- *发现*（discovery）检验纯本底假设。在这个假设下，观测到当前这么多或更多事例的概率有多大？
- *排除*（exclusion）逐个检验假定的信号强度。如果信号有这么强，观测到当前这么少或更少事例的概率有多大？

== 泊松计数实验

=== 计数模型与检验方向

// 第5–7页。
在给定的观测时间和选择条件下，记信号、本底的期望事例数为 $s$、$b$，观测计数为 $N$，本次得到 $N=n$。两个独立泊松计数之和仍服从泊松分布。先设 $b$ 已知，$s>=0$，则
$
  P(N=k|s,b)=frac((s+b)^k, k!) e^(-(s+b)), quad
  F_n (u) = P_u (N<=n) = e^(-u) sum_(k=0)^n u^k/k!
$
下标 $u$ 表示总的泊松均值。纯本底假设 $H_0$ 取 $s=0$，信号加本底假设取 $s>0$。似然在物理范围内的极大值点为 $hat(s)=max(0, n-b)$。

给定待检验的假设，重复实验中得到与观测同样极端或更极端的结果的概率称为 $p$ 值。计算前要指定哪些结果算作更极端。例如抛一枚硬币 10 次，出现 9 次正面。若只检验正面偏多，公平硬币给出的概率是
$
  P(X>=9) = (binom(10, 9)+binom(10, 10))/2^10 = 11/1024 approx 1.07%
$
若正反两个方向的偏差都计入，还需加上 $X<=1$ 的概率，得到 $22/1024 approx 2.15%$。

#figure(
  image("pic/chap11-lab/poisson-tails.png", width: 100%),
  caption: [固定 $b=5$，依次取 $s=0,5,10,15$ 的计数分布。左图标出纯本底的上尾，右图标出假设 $s=5$ 时的下尾。两幅图的阴影都包含观测值 $n=7$。],
)

=== 从 $p$ 值到显著性

// 第7–8页。
寻找正信号时，纯本底向上涨落的单边概率为
$
  p_0=P_b (N>=n) = sum_(k=n)^oo e^(-b) b^k/k! = 1-F_(n-1)(b)
$
约定 $F_(-1)(b)=0$。把同样的尾面积放到标准正态分布上，令 $Phi$ 为其累积分布函数，得到单边高斯等效显著性
$
  p_0 = 1-Phi(Z), quad Z=Phi^(-1)(1-p_0)
$
以 $n=7,b=5$ 为例，$p_0=0.23782$，$Z=0.713$。若从示意图读成 $p_0 approx 0.23$，则对应 $Z approx 0.74$。纯本底实验中约有四分之一能给出至少 7 个事例，观测到的超出量并不显著。高能物理通常用单边 $5 sigma$ 作为发现标准，对应 $p_0 approx 2.87 times 10^(-7)$。

双边检验给出两尾合计的 $p$ 值。每侧取一半，得到$abs(Z)=Phi^(-1)(1-p/2)$。在 ROOT 中相应调用 `RooStats::PValueToSignificance(p)` 或 `RooStats::PValueToSignificance(p/2)`。

#figure(
  three-line-table[
    | $p$ 值 | 单边 $Z$ | 双边 $abs(Z)$ |
    | --- | --- | --- |
    | $2.7 times 10^(-3)$ | 2.78 | 3.00 |
    | $1.3 times 10^(-3)$ | 3.01 | 3.22 |
    | $5.7 times 10^(-7)$ | 4.87 | 5.00 |
    | $2.8 times 10^(-7)$ | 5.00 | 5.14 |
  ],
  caption: [用第一列给定的尾概率换算高斯显著性。],
)

=== 单边上限的构造

// 第9–10页。
对于给定的 $s$，若 $s+b$ 很大，而观测到的计数很少，这一假设就受到数据的限制。取下尾概率
$
  p_(s+b)(s)=P_(s+b)(N<=n)=F_n (s+b)
$
固定 $n$ 后，$frac(dif F_n (u), dif u) = -e^(-u) u^n \/ n!$，故随 $s$ 增大，$p_(s+b)$ 单调减小。给定显著性水平 $alpha$，把满足 $p_(s+b)<=alpha$ 的假设排除。若有物理解，单边上限 $s_"lim"$ 由 $F_n (s_"lim"+b)=alpha$ 确定。

#figure(
  three-line-table[
    | 假定的 $s$ | 0 | 2 | 5 | 8 | 8.15 | 10 |
    | --- | --- | --- | --- | --- | --- | --- |
    | $P_(s+5)(N<=7)$ | 0.8666 | 0.5987 | 0.2202 | 0.0540 | 0.04995 | 0.0180 |
  ],
  caption: [观测到 7 个事例时，逐点计算不同信号假设的下尾概率。],
)

取 $alpha=0.05$，在 8 与 8.15 之间继续求根，得 $s_"lim"=8.1481$。若实际信号期望为 10，则重复实验中只有约 1.8% 会得到 7 个或更少的事例。上限给出的是信号*期望数*的界限，可以取非整数。置信水平描述构造在重复实验中的覆盖性质，计数的离散性使实际覆盖率可以高于标称值。

=== 本底向下涨落与物理边界

// 第11–12页。
仍取 $b=5$，若只观测到 $n=1$，即使取 $s=0$ 也有
$
  F_1(5) = e^(-5)(1+5)=0.04043 < 0.05
$
增加任何非负信号都会使这个概率更小。方程 $F_1(s+5)=0.05$ 的形式解为 $s=-0.2561$，与物理范围 $s>=0$ 相交后，接受的参数集合为空。这里一次罕见的本底下涨落使所有非负假设都落入同一个拒绝域。要衡量实验对弱信号的排除能力，还需考察纯本底本身产生这种下涨落的概率。

== 非负信号的上限

=== 平坦先验下的Bayes上限

// 第13页。
取先验 $pi(s) prop Theta(s)$，其中 $Theta(s)$ 在 $s>=0$ 时为 1，在 $s<0$ 时为 0。先验在整个非负半轴上为常数，与似然相乘后可以归一化。后验密度和 95% 可信上限满足
$
                          p(s|n,b) & = (P(N=n|s,b) Theta(s)) /
                                     (integral_0^oo P(N=n|t,b) dif t) \
  integral_0^(s_95) p(s|n,b) dif s & = 0.95
$
当 $n=1,b=5$ 时，似然正比于 $(s+5)e^(-(s+5))$。消去与 $s$ 无关的因子并归一化，得
$
                           p(s|1,5) & = ((s+5)e^(-s))/6 \
  integral_(s_95)^oo p(s|1,5) dif s & = ((s_95+6)e^(-s_95))/6 = 0.05
$
解得 $s_95=3.4500$。给定观测和这一先验，信号期望落在 $[0,3.45]$ 内的后验概率为 95%。

#figure(
  image("pic/chap11-lab/poisson-upper.png", width: 100%),
  caption: [左图在 $n=7$ 时求泊松下尾与 5% 水平线的交点。右图在 $n=1$ 时积分归一化的后验密度，竖线右侧的面积为 5%。两图的纵轴分别为概率和概率密度。],
)

=== 带干扰参数的轮廓似然

// 第14–15页。
在质量谱拟合中，待估参数通常有多个。记感兴趣的参数（parameter of interest，POI）为 $mu$，干扰参数（nuisance parameters）为 $theta$。例如 $mu$ 可以是信号产额，$theta$ 包括本底产额、形状参数及探测效率。给定 $mu$ 后重新拟合 $theta$，得到条件极大似然估计 $hat(hat(theta))(mu)$。用全局最佳拟合值归一化，轮廓似然比为
$
  lambda(mu) =
  (cal(L)(x;mu,hat(hat(theta))(mu))) /
  (cal(L)(x;hat(mu),hat(theta)))
$
若做频率论区间估计，可以用 $-2 ln lambda(mu)$ 构造检验，再用相应的抽样分布确定接受域。若做贝叶斯推断，给定联合先验 $pi(mu, theta)$ 后，$mu$ 的边缘后验由积分给出
$
  p(mu|x) prop integral cal(L)(x;mu,theta) pi(mu, theta) dif theta
$
实际分析还有一种近似做法，即将轮廓似然曲线乘上 $mu$ 的先验权重后归一化，再计算面积。轮廓化对干扰参数取最大值，边缘化则把给定 $mu$ 下各个 $theta$ 的贡献加起来。当似然沿干扰参数方向的宽度随 $mu$ 改变时，两种曲线的形状也会不同。

在 $Lambda_b^0 -> eta_c p K^-$ 衰变中，可以从 $m(eta_c p)$ 谱寻找五夸克态 $P_c (4312)^+$。用 Breit–Wigner 线形描述共振并计入质量分辨，非共振部分取相空间形状。以 $n_s$ 表示拟合的信号产额，例中 $hat(n)_s=16.3^(+12.0)_(-9.1)$。固定不同的 $n_s$ 拟合其余参数，得到右图的轮廓曲线。

#figure(
  grid(
    columns: (1fr, 1fr),
    gutter: 0.8em,
    align: center + horizon,
    image("pic/chap11-lab/pc-mass.png", width: 100%), image("pic/chap11-lab/pc-profile.png", width: 100%),
  ),
  caption: [$eta_c p$ 不变质量分布与信号产额的轮廓似然。右图峰位给出最佳拟合产额，曲线下的面积用于计算示例中的产额上限。],
)

在 $n_s>=0$ 区间内取平坦权重，解
$
  (integral_0^(n_95) lambda(n_s) dif n_s) /
  (integral_0^oo lambda(n_s) dif n_s) = 0.95 ,
  quad n_95 approx 41
$
这里的 41 表示产额上限。进一步考虑效率、归一化道及系统误差后，LHCb 给出的相对分支比上限为
$
  (cal(B)(Lambda_b^0 -> P_c^+ K^-) cal(B)(P_c^+ -> eta_c p)) /
  (cal(B)(Lambda_b^0 -> eta_c p K^-)) < 0.24 quad (95% " CL")
$
其中 $P_c^+$ 指 $P_c (4312)^+$。#link("https://doi.org/10.1103/PhysRevD.102.112012")[LHCb，Phys. Rev. D *102*, 112012 (2020)]。

== 修正的频率论方法 $"CL"_s$

我们知道$s>=0$一定是事实，但我们不想使用$P("theo")$，用频率论方法将其纳入我们的结果中。

=== 用纯本底的下尾作参照

// 第16–18页。
为减小低灵敏度实验中本底下涨落造成的过强排除，可以比较信号加本底和纯本底在*同一侧*的尾概率。对已知本底的单通道计数实验，定义
$
  "CL"_(s+b) & = P_(s+b)(N<=n) = F_n (s+b) \
      "CL"_b & = P_b (N<=n) = F_n (b) \
      "CL"_s & = "CL"_(s+b)/"CL"_b = (F_n (s+b))/(F_n (b))
$
两种假设都很难产生当前这样少的事例时，分子和分母都小。若它们的下尾概率相近，$"CL"_s$ 就接近 1，说明这组数据很难区分两种假设。只有信号加本底的下尾相对纯本底足够小时，才排除这个信号强度。通常取 $"CL"_s<=0.05$ 定义 95% 置信水平下的排除区域。

由于 $"CL"_b<=1$，有 $"CL"_s >= "CL"_(s+b)$，用相同临界值时这种构造更保守。取 $s=0$，两种假设重合，故 $"CL"_s (0)=1$。这一方法在 LEP 的搜索中得到应用，后来也用于 ATLAS 和 CMS 的 Higgs 搜索。#link("https://doi.org/10.1088/0954-3899/28/10/313")[A. L. Read，Presentation of search results: the CLs technique]。

#block(breakable: false)[
  #note(subname: [离散计数的端点])[
    若写成 $"CL"_s=p_(s+b) \/ (1-p_b)$，上式中 $p_b=P_b (N>n)$。发现检验使用的 $p_0=P_b (N>=n)$ 还多出一项 $P_b (N=n)$。例如 $b=5,n=7$ 时，$p_b=0.13337$，$p_0=0.23782$，分母应取 $1-p_b=0.86663$。
  ]
]

=== 与平坦先验结果的关系

在已知本底的泊松模型中，令 $u=t+b$，对整数 $n$ 分部积分可得
$
  integral_s^oo P(N=n|t,b) dif t & = integral_(s+b)^oo u^n/n! e^(-u) dif u \
                                 & = e^(-(s+b)) sum_(k=0)^n (s+b)^k/k! = F_n (s+b)
$
将下限改为 0，得到归一化因子 $F_n (b)$。因此非负平坦先验下的后验上尾概率恰好等于 $"CL"_s$。这个等式依赖于单一泊松计数、已知本底、信号期望上的平坦先验和上述尾部定义。一般的多通道或含干扰参数问题需要分别计算。

回到 $n=1,b=5$ 的例子。即使 $s=0$，下尾概率也只有 $6e^(-5)$。用它归一化后，
$
  "CL"_s (s) = ((s+6)e^(-(s+5)))/(6e^(-5)) = ((s+6)e^(-s))/6
$
解 $"CL"_s (s)=0.05$ 再次得到 $s_95=3.45$。这个数值在这里由两组抽样分布的尾概率之比确定。

#figure(
  three-line-table[
    | $n$ | $b$ | 直接解 $F_n (s+b)=0.05$ | 平坦先验 | $"CL"_s$ |
    | --- | --- | --- | --- | --- |
    | 1 | 0 | 4.744 | 4.744 | 4.744 |
    | 1 | 2 | 2.744 | 3.816 | 3.816 |
    | 1 | 3 | 1.744 | 3.643 | 3.643 |
    | 1 | 5 | $-0.256$ | 3.450 | 3.450 |
    | 7 | 5 | 8.148 | 8.418 | 8.418 |
  ],
  caption: [单通道泊松计数的 95% 上限。第三列给出截取到物理范围前的形式解，负值对应空的物理区间。],
)

若 $n=0$，比值进一步化成 $e^(-(s+b))/e^(-b)=e^(-s)$。此时对任意已知本底，95% 的 $"CL"_s$ 上限都是 $-ln 0.05 approx 2.996$。

=== 用似然比和玩具实验计算上限

// 第19–20页。
同一个计数可以改写为检验统计量。固定 $s>0,b>0$，对两种简单假设取
$
  Q(N;s) = -2 ln (cal(L)(N;s+b))/(cal(L)(N;b))
  = 2 lr([s-N ln(1+s/b)]), cal(L) = P(n|x) = frac((x)^n, n!) e^(-x)
$
$Q$ 随 $N$ 增大而减小。计数的下尾 $N<=n$ 对应统计量的上尾 $Q>=Q_"obs"$，其中 $Q_"obs"=Q(n;s)$。给定同一测试点 $s$，可以按如下步骤求出上限。

+ 在 $s+b$ 假设下产生大量泊松计数，逐个算出 $Q$，用 $Q>=Q_"obs"$ 的比例估计 $p_(s+b)$。
+ 在 $b$ 假设下重新产生计数，仍用同一个 $Q(N;s)$ 计算。用 $Q<Q_"obs"$ 的比例估计 $p_b$，或直接用 $Q>=Q_"obs"$ 的比例估计 $"CL"_b$。
+ 将两组的上尾比例相除，得到 $"CL"_s$。改变 $s$ 重复计算，在曲线穿过 0.05 处加密扫描或插值。

#figure(
  grid(
    columns: (1.12fr, 1fr),
    gutter: 0.7em,
    align: center + horizon,
    image("pic/chap11-lab/q-tails.png", width: 100%), image("pic/chap11-lab/cls-scan.png", width: 100%),
  ),
  caption: [左图中绿色为 $p_(s+b)$，黄色为 $p_b$，分母是本底曲线在竖线右边的面积。右图固定 $b=5,n=7$，扫描信号期望 $N_s$。],
)

图中取 $s=8.5$ 时，$"CL"_s approx 0.05$。直接求和得到 $"CL"_s (8.5)=0.04787$，精确交点为 $8.4185$。有限的扫描间隔和玩具实验次数都会影响读数。单通道计数的例子见 `Lec13/Possion.C`。可以先用泊松累积分布求根，再与玩具实验相互检验。

=== 用 ROOT 复算计数例子

下面的宏计算 $b=5$ 时两种观测的上限。`poisson_cdf(n, b)` 包含第 `n` 项，`poisson_cdf_c(6, b)` 给出 $P_b (N>6)$。
```cpp
#include <Math/ProbFuncMathCore.h>
#include <RooStats/RooStatsUtils.h>
#include <iostream>

void poissonLimits()
{
    const double b = 5.;
    for (unsigned n : {1u, 7u}) {
        const double clb = ROOT::Math::poisson_cdf(n, b);
        auto cls = [=](double s) {
            return ROOT::Math::poisson_cdf(n, s + b) / clb;
        };

        double lo = 0., hi = 20.;
        for (int i = 0; i < 50; ++i) {
            const double mid = (lo + hi) / 2.;
            if (cls(mid) > 0.05) lo = mid;
            else hi = mid;
        }
        std::cout << n << "  CLb = " << clb
                  << "  s95 = " << (lo + hi) / 2. << '\n';
    }
    const double p0 = ROOT::Math::poisson_cdf_c(6, b);
    std::cout << p0 << "  Z = "
              << RooStats::PValueToSignificance(p0) << '\n';
}
```

这里选取的初始区间 $[0,20]$ 已夹住两个例子的交点。更换观测计数和本底期望后，应先确认扫描范围已跨过目标水平。#link("https://root.cern.ch/doc/master/group__ProbFunc.html")[ROOT 概率分布函数]。

== LHCb 对 $B_c^+$ 激发态的搜索

=== 两条衰变链与重建峰位

// 第21–23页。
$B_c^+$ 由 $c$ 和 $overline(b)$ 组成。势模型和格点 QCD 可以预言不同自旋及径向激发态的质量。ATLAS 在 $B_c^+ pi^+ pi^-$ 系统中报告了一个激发态结构。LHCb 随后利用质心能量 $8 "TeV"$、积分亮度 $2 "fb"^(-1)$ 的 $p p$ 碰撞数据搜索两个 $2S$ 态。#link("https://doi.org/10.1103/PhysRevLett.113.212004")[ATLAS，Phys. Rev. Lett. *113*, 212004 (2014)]，#link("https://doi.org/10.1007/JHEP01(2018)138")[LHCb，JHEP *01* (2018) 138]。

#figure(
  grid(
    columns: (1.65fr, 1fr),
    gutter: 0.8em,
    align: center + horizon,
    image("pic/chap11-lab/bc-spectrum.png", width: 100%), image("pic/chap11-lab/atlas-bc.png", width: 100%),
  ),
  caption: [左图为 #link("https://doi.org/10.1103/PhysRevD.70.054017")[$B_c$ 能谱的理论预言]，右图为 ATLAS 在 7 和 8 TeV 数据中得到的质量差谱。],
)

先重建 $B_c^+ -> J\/psi pi^+$，再与一对异号的 $pi^+ pi^-$ 组合。观测到的同一组带电粒子可以来自两条衰变链
$
     B_c^+ (2S) & -> B_c^+ pi^+ pi^- \
  B_c^(*+) (2S) & -> B_c^(*+) pi^+ pi^-, quad B_c^(*+) -> B_c^+ gamma
$
第一条对应赝标量态 $2 thin attach(S, tl: 1, br: 0)$，第二条对应矢量态 $2 thin attach(S, tl: 3, br: 1)$。第二条衰变链中的软光子很难重建，因而只用 $B_c^+ pi^+ pi^-$ 计算的不变质量比母粒子质量低。

记赝标量态和矢量态的质量分别为 $M(j S)$ 和 $M^* (j S)$，其中 $j=1,2$。忽略软光子反冲带来的小修正，第二条链的重建质量和两峰间距为
$
  M_"rec"^* (2S) & approx M^* (2S) - [M^* (1S)-M(1S)] \
         Delta M & = M(2S)-M_"rec"^* (2S) \
                 & approx [M^* (1S)-M(1S)]-[M^* (2S)-M(2S)]
$
因此重建峰的间距由两组超精细劈裂之差决定。取 $M(2S)$ 的搜索范围为 $[6830,6890] "MeV"\/c^2$，$Delta M$ 的范围为 $[0,35] "MeV"\/c^2$，相应的 $M_"rec"^* (2S)$ 范围为 $[6795,6890] "MeV"\/c^2$。

=== 归一化道和相对产生率

// 第23–24页。
设激发态为 $X$，在上述两条链中分别取 $Y=B_c^+$ 或 $B_c^(*+)$。要限制的物理量是激发态产生截面与所研究衰变分支比的乘积相对于基态产生截面的比值
$
  cal(R)_X = (sigma(X) cal(B)(X -> Y pi^+ pi^-))/(sigma(B_c^+))
$
以 $B_c^+ -> J\/psi pi^+$ 为归一化道，可以消去积分亮度及共同的末态衰变分支比。设 $N_"ref"$ 为重建的基态产额，$N_X$ 为重建的激发态产额，则
$
  cal(R)_X = N_X/N_"ref" dot
  epsilon_"ref"/epsilon_X, quad
  epsilon_X = epsilon_(pi pi)^X dot epsilon_(B_c)^X
$
这里 $epsilon_"ref"$ 为归一化道的效率。$epsilon_(B_c)^X$ 是在激发态衰变中重建 $B_c^+$ 的效率，$epsilon_(pi pi)^X$ 是在此基础上进一步重建并选取激发态的条件效率。两种来源的 $B_c^+$ 动量分布可能不同，保留各自的效率。

#figure(
  image("pic/chap11-lab/bc-normalization.png", width: 68%),
  caption: [$J\/psi pi^+$ 不变质量分布的扩展极大似然拟合。除了信号和组合本底，还包括 $B_c^+ -> J\/psi K^+$ 中 $K^+$ 被误认为 $pi^+$ 的贡献。归一化产额为 $N_"ref"=3325 plus.minus 73$。],
)

=== 多变量选择与分组

// 第25–28页。
用多层感知机（multilayer perceptron，MLP）区分信号与随机组合本底。两种激发态的输入变量分布相近，可以合并两种信号的模拟样本进行训练。本底训练样本取自数据的两段质量边带
$
  m(B_c^+ pi^+ pi^-) in ([6555,6785] union [6900,7500]) "MeV"\/c^2
$
输入量包括 $B_c^+$ 的横动量、激发态候选粒子的顶点拟合 $chi^2$、$B_c^+$ 和两个 $pi$ 的衰变角、各子粒子在横平面上的夹角，以及子粒子两两夹角余弦的最小值。

#figure(
  image("pic/chap11-lab/mlp-inputs.png", width: 91%),
  caption: [MLP 的输入变量。蓝色和红色分别表示信号与本底，单个变量只有部分区分能力。],
)

把分类器输出作单调变换，使信号在 $[0,1]$ 上近似均匀分布。具体地，若原输出为 $y$，信号的累积分布为 $F_"sig"$，则可取 $u=F_"sig" (y)$。本底大多集中在 $u$ 很小的区域。去掉 $u<=0.02$ 后，保留约 98% 的信号，再分为四组
$
  (0.02,0.2), quad [0.2,0.4), quad [0.4,0.6), quad [0.6,1] .
$

#figure(
  image("pic/chap11-lab/mlp-bins.png", width: 72%),
  caption: [变换后的 MLP 输出。信号近似平坦，边带本底与同号样本均随输出增大而迅速减少。],
)

#figure(
  image("pic/chap11-lab/mlp-spectra.png", width: 86%),
  caption: [四组 $B_c^+ pi^+ pi^-$ 候选事例的不变质量分布。纵轴的计数范围随组别变化。],
)

各组的信号与本底之比不同。若直接把四组相加，就会丢失一个事例来自高纯度组还是低纯度组的信息。这批数据的质量谱没有显示显著的窄峰，因而对每个假定质量分别计算 $cal(R)_X$ 的上限。

=== 质量扫描和本底外推

// 第29–30页。
在 $[6830,6890] "MeV"\/c^2$ 内以 $4 "MeV"\/c^2$ 为步长扫描赝标量态的质量。矢量态的重建峰位由该质量减去 $Delta M$ 得到。

- $Delta M=0$ 时两个重建峰完全重合，用合并信号限制两个相对产生率之和。
- $Delta M=15,25,35 "MeV"\/c^2$ 时，两个重建峰可以分开，分别对两个态给出上限。

对给定峰位 $M$，取计数窗口 $[M-1.4 sigma_M,M+1.4 sigma_M]$。窗口过窄会损失信号，过宽又会引入更多本底，例中以预期灵敏度选择窗口宽度。由模拟确定的质量分辨 $sigma_M$ 对赝标量态约为 $2.1 "MeV"\/c^2$，对部分重建的矢量态约为 $3.2 "MeV"\/c^2$。例如取赝标量态峰位 $6850 "MeV"\/c^2$，则在 $[6847.06,6852.94] "MeV"\/c^2$ 内计数。

对每一组分别估计窗口内的本底。用同号组合 $B_c^+ pi^+ pi^+$ 和 $B_c^+ pi^- pi^-$ 确定本底形状，在异号组合的质量边带拟合后向信号区外推。阈值函数可写成如下两项之和，在各自阈值以上取
$
  g(m)=sum_(j=1)^2 A_j (m-m_(0,j))^(a_j)
  exp[-c_j (m-m_(0,j))] .
$
对窗口内的本底事件密度积分，得到该组的预期本底计数 $b_i$。

#figure(
  image("pic/chap11-lab/bc-background.png", width: 91%),
  caption: [各 MLP 组的本底形状与边带外推。红色直方图为同号组合，蓝线给出拟合形状，绿色竖线之间为搜索区域。],
)

=== 合并四组的检验

// 第31–32页。
在固定质量假设下，记第 $i$ 组窗口内的实际计数为 $n_i$，信号总效率 $epsilon_(X,i)$ 包含该组的 MLP 选择和质量窗口要求。给定待检验的 $cal(R)_X$ 后，窗口内预期信号数为
$
  r_(epsilon,i)=epsilon_"ref"/epsilon_(X,i), quad
  s_i=(cal(R)_X N_"ref")/r_(epsilon,i)
$
各组互斥。在给定各组期望、采用独立泊松计数模型时，联合似然是各组似然的乘积，故对数似然比可以相加
$
  Q & = -2 ln product_(i=1)^4
      (P(N_i=n_i|s_i+b_i))/(P(N_i=n_i|b_i)) \
    & = 2 sum_(i=1)^4 lr([s_i-n_i ln(1+s_i/b_i)])
$
同样增加一个观测事例，$Q$ 减少 $2 ln(1+s_i/b_i)$。信号与本底之比越大的组，这一个事例对检验的影响就越大。

对两个假设分别产生四组赝计数，计算合并的 $Q$ 和两个模型各自的上尾概率。模拟时还要计入归一化产额、效率和本底估计的统计与系统误差。若多组共用同一个干扰参数，应在一次玩具实验中按同一取值处理。固定质量扫描 $cal(R)_X$ 得到上限，逐个改变假设质量，得到整条上限曲线。

#figure(
  image("pic/chap11-lab/bc-upper.png", width: 73%),
  caption: [$Delta M=0$ 时两态相对产生率之和的 95% 上限。红线为观测上限，黑色虚线为纯本底下的预期中位数。此图内层黄色和外层绿色分别表示 $1 sigma$ 和 $2 sigma$ 预期带。],
)

在所研究的质量和峰间距假设下，各点得到的 95% 上限从 0.02 到 0.14 不等。读图时先指定横坐标处的质量假设，再读出红线给出的界限。

=== 预期上限及其涨落

// 第33页和第56页。
若实验中实际只有本底，重复测量得到的上限也会涨落。固定一个质量点，用纯本底模型产生许多组模拟数据，每组都代替观测数据重新求一次上限。记所得上限的分布函数为 $G$，预期上限取中位数 $G^(-1)(0.5)$。通常用以下分位数给出预期带
$
  1 sigma & : quad [G^(-1)(0.1587), G^(-1)(0.8413)] \
  2 sigma & : quad [G^(-1)(0.0228), G^(-1)(0.9772)]
$
重复上述步骤得到每个质量点的中位数和分位数，连起来就画出了预期上限及其色带。上限分布可以偏斜，因此上下带宽可以不同。

#figure(
  grid(
    columns: (1.18fr, 1fr),
    gutter: 0.8em,
    align: center + horizon,
    image("pic/chap11-lab/background-toy.png", width: 100%), image("pic/chap11-lab/expected-bands.png", width: 100%),
  ),
  caption: [左图为一次纯本底玩具实验，右上为固定质量下重复实验得到的上限分布，右下为各质量点的预期带与观测上限。此例内绿外黄。],
) <cls-expected>

这里 95% 指每次实验中求上限所用的置信水平，$1 sigma$、$2 sigma$ 则描述纯本底假设下*上限本身*的散布。若某处有额外的信号状事例，观测上限通常比预期中位数高。相邻质量窗口可能共用事例，逐点的带宽也不直接给出整条曲线的同时覆盖概率。#link("https://arxiv.org/abs/1007.1727")[G. Cowan、K. Cranmer、E. Gross 和 O. Vitells，渐近检验公式]。

=== 增大统计量后的结果

// 第34–35页。
LHCb 后来合并 7、8 和 13 TeV 数据，可用的统计量约增至原来的 7 倍，积分亮度为 $8.5 "fb"^(-1)$。以 $m(B_c^+ pi^+ pi^-)-m(B_c^+)$ 为横坐标，低、高两峰分别位于约 566.2 和 $597.2 "MeV"\/c^2$。这里横坐标是各候选粒子相对基态的质量差，前面定义的 $Delta M$ 则是两峰的间距。

#figure(
  image("pic/chap11-lab/bc-update.png", width: 74%),
  caption: [LHCb 合并 Run 1 和 Run 2 数据的拟合。低质量峰与漏掉软光子的矢量激发态相符，高质量峰与赝标量激发态相符。],
)

低质量峰的局部显著性为 $6.8 sigma$，计入搜索范围后全局显著性为 $6.3 sigma$。高质量峰的局部、全局显著性分别为 $3.2 sigma$ 和 $2.2 sigma$。前一次搜索限制了当时数据允许的相对产生率，增加统计量后就可能在原来仍允许的范围内观察到峰。#link("https://doi.org/10.1103/PhysRevLett.122.232001")[LHCb，Phys. Rev. Lett. *122*, 232001 (2019)]。

== RooStats 与检验统计量

=== 从质量谱到一个检验统计量

// 第36页。
计数实验用一个数 $n$ 描述数据。质量谱还给出了每个候选粒子的不变质量。即使事例总数相同，集中在预期峰位附近的事例也可能为信号提供更强的证据。检验统计量把多维数据 $bold(x)$ 映到一个实数，并按所检验的假设给各种可能的实验结果排序。

用标准模型的预期信号数 $s_"SM"$ 作单位，定义信号强度 $mu=s/s_"SM"$。$mu=0$ 对应纯本底，$mu=1$ 对应标准模型预言。记似然为 $cal(L)(mu,theta)$，其中 $theta$ 表示本底产额、谱形等干扰参数。对固定的 $mu$，用 $hat(hat(theta))(mu)$ 表示干扰参数的条件极大似然估计。

- *简单似然比（LEP）*　将干扰参数固定在给定值 $theta_0$，比较两个指定的信号强度。例如
  $
    Q_"LEP" = (cal(L)(1,theta_0))/(cal(L)(0,theta_0))
  $
- *两个轮廓似然之比（Tevatron）*　在两个假设下分别拟合干扰参数，得到
  $
    Q_"TeV" = (cal(L)(1,hat(hat(theta))(1)))/(cal(L)(0,hat(hat(theta))(0)))
  $
- *轮廓似然比*　分母允许信号强度与干扰参数一同变化，取全局最优值
  $
    lambda(mu) = (cal(L)(mu,hat(hat(theta))(mu)))/(cal(L)(hat(mu),hat(theta))),
    quad t_mu = -2 ln lambda(mu)
  $

$lambda(mu)$ 越小，指定的 $mu$ 与数据越不相容。$t_mu$ 对信号的上、下涨落都敏感。发现和排除关心的涨落方向不同，可分别取单边统计量
$
  q_0 = cases(t_0 & quad hat(mu) >= 0, 0 & quad hat(mu) < 0),
  quad q_mu = cases(t_mu & quad hat(mu) <= mu, 0 & quad hat(mu) > mu).
$
这里先允许无约束估计 $hat(mu)$ 取负值。发现时，数据向下涨落不支持正信号。求上限时，若数据偏好的信号比待检验的 $mu$ 还大，则这次涨落不作为排除 $mu$ 的证据。若物理范围限定 $mu >= 0$，无约束最优值落到负半轴时，求上限的分母改用 $mu=0$ 处的条件极大似然，对应 $tilde(q)_mu$。

在固定质量、单个信号强度及适用的渐近条件下，单边发现检验的局部显著性近似为 $Z=sqrt(q_(0,"obs"))$。渐近公式可以减少反复生成玩具样本和拟合的计算量。小样本或模型参数在零假设下不可辨识时，应检验近似的适用性。#link("https://arxiv.org/abs/1007.1727")[G. Cowan 等，Eur. Phys. J. C *71*, 1554 (2011)]

=== 区间估计与假设检验的接口

// 第37–40页。
RooStats 由 ATLAS、CMS、ROOT 和 RooFit 等团队共同开发，随 ROOT 发布。RooFit 描述概率模型和数据，RooStats 利用这些对象进行统计推断。区间计算器用 `GetInterval()` 返回区间，假设检验计算器用 `GetHypoTest()` 返回检验结果。对一系列参数值重复检验，保留未被排除的点，就能由检验反演得到区间。

#figure(
  image("pic/chap11-lab/roo-classes.png", width: 97%),
  caption: [RooStats 的计算器与结果类。`HypoTestInverter` 调用假设检验计算器，输出区间及扫描结果。],
)

#figure(three-line-table[
  | 计算器 | 主要方法 |
  | --- | --- |
  | `ProfileLikelihoodCalculator` | 利用轮廓似然的渐近性质估计区间 |
  | `BayesianCalculator` | 用自适应数值积分计算后验概率和可信区间 |
  | `MCMCCalculator` | 用马尔可夫链蒙特卡罗抽取后验样本 |
  | `NeymanConstruction`、`FeldmanCousins` | 由接受域构造频率论置信区间 |
  | `FrequentistCalculator` | 在指定假设下确定干扰参数值，生成玩具样本 |
  | `HybridCalculator` | 按给定分布抽取干扰参数，再生成玩具样本 |
  | `AsymptoticCalculator` | 用轮廓似然的渐近分布计算检验结果 |
  | `HypoTestInverter` | 扫描感兴趣的参数，反演检验求区间或上限 |
])

ROOT 的 `tutorials/roofit/roostats` 目录提供了 C++ 和 Python 示例。可用 `root-config --tutdir` 查找教程根目录。常用的两个宏是 `StandardHypoTestDemo.C` 和 `StandardHypoTestInvDemo.C`，前者计算发现显著性，后者反演检验。#link("https://root.cern.ch/doc/master/group__tutorial__roostats.html")[RooStats 示例目录]

== 双光子质量谱的拟合与模型配置

=== 建立信号和本底模型

// 第41–44页。
以 CMS 的 $H -> gamma gamma$ 质量谱拟合程序 `Lec13/fitHgg.C` 为例。先在 RooFit 中建立信号加本底的扩展似然并拟合数据，再用 `ModelConfig` 指明各参数的统计意义，最后把模型和数据存入 `RooWorkspace`，供显著性和上限计算共用。

取 $x=m_(gamma gamma)$，以 GeV 为单位，拟合区间为 $[110,160]$。信号峰用均值为 $m$、标准差为 $sigma$ 的高斯分布描述，本底用指数函数描述。记 $u=x/100$，有
$
  f_s (x) prop exp(- (x-m)^2/(2 sigma^2)), quad
  f_b (x) prop exp[-(a_1 u+a_2 u^2)].
$
两项分别在拟合区间归一化。单位质量的期望事例数为 $N_b f_b (x)+N_s f_s (x)$。下列三段代码依次组成 `fitHgg.C`。输入文件 `Hgg.txt` 每行给出一个双光子不变质量。用进入拟合区间的事例数 $n$ 设置本底产额的初值和范围。

```cpp
#include <RooWorkspace.h>
#include <RooDataSet.h>
#include <RooDataHist.h>
#include <RooFitResult.h>
#include <RooPlot.h>
#include <RooStats/ModelConfig.h>
#include <TTree.h>
#include <TCanvas.h>
#include <memory>

void fitHgg()
{
    using namespace RooFit;
    TTree tree("tree", "tree");
    if (tree.ReadFile("Hgg.txt", "x/D") <= 0) return;

    RooWorkspace w("w");
    w.factory("x[110,160]");
    auto& x = *w.var("x");
    RooDataSet data("data", "data", RooArgSet(x), Import(tree));
    double n = data.sumEntries();
    if (n <= 0) return;

    RooRealVar nb("nbackground", "nbackground", n, 0.1*n, 2*n);
    w.import(nb);
    w.factory("a1[7.5,-500,500]");
    w.factory("a2[-1.5,-500,500]");
    w.factory("expr::expz('-(a1*x/100+a2*(x/100)^2)',a1,a2,x)");
    w.factory("Exponential::bmodel(expz,1)");
```

信号产额范围为 $[0,1000]$，峰位在 $[110,150]$ GeV 内浮动，峰宽在 $[0.5,5]$ GeV 内浮动。拟合后同时画出数据、总模型、连续本底和信号峰。

```cpp
    w.factory("nsignal[100,0,1000]");
    w.factory("mass[130,110,150]");
    w.factory("width[1,0.5,5]");
    w.factory("Gaussian::smodel(x,mass,width)");
    w.factory("SUM::model(nbackground*bmodel,nsignal*smodel)");
    auto& model = *w.pdf("model");
    std::unique_ptr<RooFitResult> fit{
        model.fitTo(data, Minimizer("Minuit2"), Save(), Offset(true))
    };
    if (!fit || fit->status() != 0) return;

    std::unique_ptr<RooPlot> frame{x.frame()};
    data.plotOn(frame.get());
    model.plotOn(frame.get());
    model.plotOn(frame.get(), Components("bmodel"), LineStyle(kDashed));
    model.plotOn(frame.get(), Components("smodel"), LineColor(kRed));
    TCanvas canvas("c", "Hgg");
    frame->Draw();
    canvas.SaveAs("Hgg.pdf");
```

#figure(
  image("pic/chap11-lab/roo-mass.png", width: 70%),
  caption: [双光子不变质量分布。蓝实线为总模型，蓝虚线为本底，红线为高斯信号。该例拟合得到 $N_s=275 plus.minus 73$。],
)

=== 指定感兴趣的参数与干扰参数

// 第45页。
`ModelConfig` 记录模型中各个量的角色。这里观测量是 `x`，感兴趣的参数（parameter of interest，POI）是以事例数为单位的 `nsignal`，对应 $N_s$。干扰参数为 `a1`、`a2` 和 `nbackground`。若改用无量纲强度 $mu$ 作 POI，还需指定 $N_s=mu s_"SM"$。

例中先拟合峰位和峰宽，再固定它们研究给定峰形下的信号产额。`SetSnapshot()` 保存参数在指定假设下的数值。工作区同时保存逐事例数据 `data` 和分成 100 个 bin 的 `obsData`，后者可以减少重复拟合的计算量。改变分箱时应检查窄峰的描述是否足够精细。

```cpp
    w.var("mass")->setConstant(true);
    w.var("width")->setConstant(true);
    RooStats::ModelConfig mc("ModelConfig", &w);
    mc.SetPdf(model);
    mc.SetObservables(RooArgSet(x));
    mc.SetParametersOfInterest(RooArgSet(*w.var("nsignal")));
    w.defineSet("nuisParams", "a1,a2,nbackground");
    mc.SetNuisanceParameters(*w.set("nuisParams"));
    mc.SetSnapshot(*mc.GetParametersOfInterest());

    x.setBins(100);
    RooDataHist obsData("obsData", "obsData", RooArgSet(x), data);
    w.import(mc);
    w.import(data);
    w.import(obsData);
    w.writeToFile("HggModel.root");
}
```

峰位由同一份数据寻找时，还要考察扫描质量范围带来的影响。固定在某个峰位上的检验给出该处的局部结果，整个搜索区间的显著性需要考虑其他质量处也可能出现涨落。

== 用 RooStats 求显著性和上限

=== 纯本底假设下的发现显著性

// 第46–48页。
在 ROOT 中载入示例宏。以下命令假定宏文件可由 ROOT 找到，`HggModel.root` 位于当前工作目录。前五个参数依次指定文件、工作区、信号加本底模型、纯本底模型和数据集。纯本底模型名留空时，宏复制信号加本底的配置，把 POI 设为零并保存快照。

```cpp
.L StandardHypoTestDemo.C
StandardHypoTestDemo("HggModel.root", "w", "ModelConfig",
                     "", "data", 0, 3, 1000);
StandardHypoTestDemo("HggModel.root", "w", "ModelConfig",
                     "", "data", 2, 3);
```

计算器编号 0、1、2 依次为频率论玩具实验、混合方法和渐近方法。检验统计量编号 0、1、2、3 依次对应 LEP、Tevatron、双边轮廓似然和单边轮廓似然。第一次调用以纯本底为零假设，使用单边发现统计量和 1000 次零假设玩具实验。第二次调用使用渐近分布。

#figure(
  grid(
    columns: (1fr, 1fr),
    gutter: 8pt,
    align: horizon,
    image("pic/chap11-lab/roo-discovery.png", width: 100%), image("pic/chap11-lab/roo-local.png", width: 100%),
  ),
  caption: [左图中红线和蓝线分别表示纯本底及信号加本底下的统计量分布，黑线标出观测值。右图为不同质量假设下的局部 $p_0$。],
)

发现检验要看纯本底分布在观测值及更大统计量处的概率。渐近计算的一次示例输出为
$
  p_0 = 8.58174 times 10^(-5), quad Z = Phi^(-1)(1-p_0) approx 3.75748.
$
这里读 `Null p-value` 和 `Significance`。该次输出还列出 $0.497041/(8.58174 times 10^(-5)) approx 5791.84$。此时零假设是纯本底，直接将这个比值与排除阈值 $0.05$ 比较会混淆两个检验的方向。若直接用 1000 次玩具实验估计上述尾概率，预期只有约 $0.086$ 次落入尾部，计数精度不足。

在 `p0Plot.C` 的质量扫描示例中，约 $125$ GeV 和 $135$ GeV 附近的局部显著性分别标为 $3.9 sigma$ 和 $2.5 sigma$。若要计算全局 $p$ 值，可对每个纯本底玩具样本重复相同的质量扫描，比较各自最显著的涨落与实际数据中最显著的涨落。

=== 反演检验求信号产额上限

// 第49–53页。
求上限时，每个扫描点的零假设为给定 $N_s$ 的信号加本底，备择假设为纯本底。`StandardHypoTestInvDemo.C` 前七个参数与发现示例的排列相同，随后指定是否采用 $"CL"_s$、扫描点数、扫描区间的下限和上限，还可指定玩具实验数及是否为单次计数实验。编号 3 的单边统计量在这里取上限方向。

```cpp
.L StandardHypoTestInvDemo.C
StandardHypoTestInvDemo("HggModel.root", "w", "ModelConfig",
                        "", "data", 0, 3, true, 10, 0, 100);
StandardHypoTestInvDemo("HggModel.root", "w", "ModelConfig",
                        "", "data", 2, 3, true, 20, 0, 100);
StandardHypoTestInvDemo("HggModel.root", "w", "ModelConfig",
                        "", "data", 0, 2, false, 10, 0, 15);
```

前两次调用分别演示玩具实验和渐近方法的 $"CL"_s$ 扫描。第三次调用采用双边轮廓似然排序，以 $"CL"_(s+b)$ 反演检验，演示 Feldman–Cousins 型区间的构造。反演宏还提供计算器编号 3，按模型标称参数生成 Asimov 数据。统计量编号 4、5、6 分别是带符号的轮廓似然统计量、极大似然估计值和观测事例数。渐近计算器使用轮廓似然统计量。#link("https://root.cern.ch/doc/master/StandardHypoTestInvDemo_8C.html")[标准反演宏的参数说明]

上面的 $[0,100]$ 和 $[0,15]$ 用于说明接口。双光子示例拟合的信号数已在 275 附近，应扩大扫描区间，直至覆盖 $"CL"_s=0.05$ 的交点，再在交点附近加密。例如用分箱数据在 $[0,1000]$ 上扫描 101 个点。ROOT 6.42 的反演宏默认会降低最小化器的策略等级以加速扫描。可以关闭这项优化，复核交点位置是否稳定。

```cpp
optHTInv.optimize = false;
StandardHypoTestInvDemo("HggModel.root", "w", "ModelConfig",
                        "", "obsData", 2, 3, true, 101, 0, 1000);
```

#figure(
  image("pic/chap11-lab/roo-scan.png", width: 78%),
  caption: [横轴为信号产额，黑点为观测 $"CL"_s$，虚线及色带为纯本底假设下的预期结果。黑线与 $0.05$ 水平线的交点给出约 400 个事例的 95% 上限。],
)

=== 从工作区读回模型并扫描

// 第54页为空白。第55页，补全模型读回后的扫描。
下面两段代码合起来构成 `scanHgg.C`。直接使用 RooStats 接口时，要区分参数的当前值和快照。克隆 `ModelConfig` 后，两份配置仍引用工作区中的同一套变量。先保存 `nsignal` 的当前值，再将它设为零并为纯本底模型保存快照，最后恢复原值。

```cpp
#include <RooStats/AsymptoticCalculator.h>
#include <RooStats/HypoTestInverter.h>
#include <RooStats/ModelConfig.h>
#include <RooWorkspace.h>
#include <TFile.h>
#include <memory>
#include <iostream>

void scanHgg()
{
    using namespace RooStats;
    TFile input("HggModel.root");
    auto* w = input.Get<RooWorkspace>("w");
    if (!w) return;
    auto* data = w->data("obsData");
    auto* sb = dynamic_cast<ModelConfig*>(w->obj("ModelConfig"));
    auto* s = w->var("nsignal");
    if (!data || !sb || !s) return;

    std::unique_ptr<ModelConfig> b{
        static_cast<ModelConfig*>(sb->Clone("bModel"))
    };
    double old = s->getVal();
    s->setVal(0);
    b->SetSnapshot(RooArgSet(*s));
    s->setVal(old);
```

`AsymptoticCalculator` 的构造函数依次接收数据、备择模型和零假设模型。求上限时依次传入 `*data`、`*b`、`*sb`。`HypoTestInverter` 在每个指定的 $N_s$ 上检验，最后把各点的结果组合起来。

```cpp
    AsymptoticCalculator calc(*data, *b, *sb);
    calc.SetOneSided(true);
    HypoTestInverter inv(calc);
    inv.SetConfidenceLevel(0.95);
    inv.UseCLs(true);
    inv.SetFixedScan(101, 0., 1000.);
    std::unique_ptr<HypoTestInverterResult> scan{inv.GetInterval()};
    if (!scan) return;
    std::cout << "Observed " << scan->UpperLimit() << '\n';
    for (int k = -2; k <= 2; ++k)
        std::cout << k << ' ' << scan->GetExpectedUpperLimit(k) << '\n';
}
```

#pagebreak(weak: true)

=== 读取预期上限的分位数

// 第56–57页。
在 @cls-expected 中，固定质量假设后，每个纯本底玩具样本给出一个上限。所有上限的中位数表示典型的排除能力，分位数给出绿色和黄色的预期带。上例 `UpperLimit()` 读取实际输入数据得到的上限，`GetExpectedUpperLimit(k)` 对应标准正态累积分布 $Phi(k)$ 处的预期上限分位数。令 $k=-2,-1,0,1,2$ 即可读出两个色带的边界和中位数。渐近方法可利用 Asimov 数据近似这些结果，其中各 bin 的计数取模型期望值。

固定质量扫描 $N_s$ 时，纵轴是 $"CL"_s$。若横轴改为假设的粒子质量，则应先对每个质量分别求出交点，纵轴才是相应的信号上限。两种图都可以有预期带，读图时要先看清纵轴。

#figure(
  three-line-table[
    | 要回答的问题 | 固定的条件 | 读取的结果 |
    | --- | --- | --- |
    | 某处是否有信号 | 峰位和峰形 | 纯本底的 $p_0$ 及局部 $Z$ |
    | 信号可以有多强 | 质量假设 | 观测 $"CL"_s$ 曲线与 0.05 的交点 |
    | 实验的预期灵敏度如何 | 纯本底模型 | 重复实验的上限中位数及分位数 |
  ],
  caption: [同一个质量谱模型可以用于发现检验、计算观测上限和评估预期灵敏度。],
)

泊松计数实验可参考 #link("https://root.cern.ch/doc/master/rs101__limitexample_8C.html")[`rs101_limitexample.C`]。该例还对本底率和信号效率引入约束。质量谱建模、拟合与绘图可查阅 #link("https://root.cern.ch/doc/master/group__tutorial__roofit.html")[RooFit 教程]，以及 W. Verkerke 的 #link("https://roofit.sourceforge.net/docs/tutorial/")[RooFit 教学资料]。
