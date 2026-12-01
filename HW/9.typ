#import "@preview/scripst:1.1.2": *

#show: scripst.with(
  title: [统计数据分析第9次作业],
  author: "Anzrew",
  time: "2026年11月",
  cb-counter-depth: 1,
  matheq-depth: 1,
  font-size: 13pt,
  par-leading: 0.6em,
  counter-depth: 1,
)

// 题目来源：files/SDA_exercises2020-mark.pdf，第17–19页（印刷页码14–16）。
#let source-eq(tag, body) = math.equation(block: true, numbering: (..nums) => "(" + tag + ")", body)
#exercise(subname: [6.5])[
  支持粒子物理标准模型的早期证据是观测到左手（R）和右手（L）极化的电子与氘靶的非弹散射截面 $sigma_R$ 和 $sigma_L$ 不同。对于给定积分亮度 $L$（正比于电子束流密度以及取数时间），两种类型的事例数 $n_R$ 和 $n_L$ 均为泊松变量，平均值分别为 $nu_R$ 和 $nu_L$。均值与散射截面的关系为 $nu_R=sigma_R L$ 和 $nu_L=sigma_L L$，并且实验中两种情形的亮度 $L$ 相同。利用习题的结果，构造计划不对称度的估计量 $hat(alpha)$，
  #source-eq("6.3", $alpha=(sigma_R-sigma_L)/(sigma_R+sigma_L)$)
  利用误差传递，求标准差 $sigma_(hat(alpha))$，用 $alpha$ 和 $nu_("tot")=nu_R+nu_L$ 表示。将此与习题6.3的结果进行比较。预计不对称度大约为 $10^(-4)$ 水平，要想使 $sigma_(hat(alpha))$ 比不对称度小一个数量级，需要多少散射事例？（事例数非常大，以至于事例不能单独记录下来，而是测量探测器输出电流。参见 C.Y. Prescott et al., _Parity non-conservation in inelastic electron scattering_, Phys. Lett. B77(1978)347.）
]

#solution[
  因积分亮度相同，有
  $
    alpha=(nu_R-nu_L)/(nu_R+nu_L)
  $
  由习题6.4，Poisson 均值的最大似然估计为 $hat(nu)_R=n_R$、$hat(nu)_L=n_L$。当 $n_R+n_L>0$ 时，由最大似然估计的不变性得到
  $
    hat(alpha)=(n_R-n_L)/(n_R+n_L)
  $
  两组计数都为零时，总率的估计为零，数据无法确定不对称度。

  对两个均值求偏导，得
  $
    (partial alpha)/(partial nu_R)=(2nu_L)/(nu_("tot")^2)=(1-alpha)/nu_("tot"),
    quad
    (partial alpha)/(partial nu_L)=-(2nu_R)/(nu_("tot")^2)=-(1+alpha)/nu_("tot")
  $
  各计数的方差等于其均值。代入 $nu_R=nu_("tot")(1+alpha)/2$、$nu_L=nu_("tot")(1-alpha)/2$，一阶误差传递给出
  $
    "Var"[hat(alpha)] & approx ((1-alpha)^2 nu_R+(1+alpha)^2 nu_L)/(nu_("tot")^2) \
                      & =(1-alpha^2)/nu_("tot"),
                        quad sigma_(hat(alpha)) approx sqrt((1-alpha^2)/nu_("tot"))
  $
  #newpara()
  与习题6.3的联系来自条件分布。给定总计数 $N=N_R+N_L=m>0$，其中的 $R$ 计数服从 $"Binomial"(m, (1+alpha)/2)$。此时 $hat(alpha)=2N_R/m-1$，条件方差恰为 $(1-alpha^2)/m$，与6.3的固定试验次数结果相同。本题的总计数会涨落，大计数下用平均总数 $nu_("tot")$ 给出上式的近似。

  代入 $abs(alpha)approx 10^(-4)$，要求 $sigma_(hat(alpha))<=10^(-5)$，需
  $
    nu_("tot") >= (1-alpha^2)/(10^(-5))^2 approx 10^10
  $
  因此两种极化加起来约需 $10^10$ 个散射事例。
]
#exercise(subname: [6.6])[
  随机变量 $x$ 服从分布 $f(x;theta)$，其中 $theta$ 为未知参数。考虑样本空间 $bold(x)=(x_1,dots,x_n)$，以此构造 $theta$ 的估计量 $hat(theta)(bold(x))$（不限于最大似然估计量）。证明 Rao-Cramér-Frechet（RCF）不等式
  #source-eq("6.4", $V[hat(theta)] >= (1+(partial b)/(partial theta))^2/(-E[(partial^2 log L)/(partial theta^2)])$)
  其中 $b=E[hat(theta)]-theta$ 为估计量的偏置。可分以下几步证明：

  (a) 首先，证明 Cauchy-Schwarz 不等式，即对任意两个随机变量 $u$ 和 $v$，
  #source-eq("6.5", $V[u]V[v] >= ("cov"[u,v])^2$)
  其中 $V[u]$ 和 $V[v]$ 为方差，$"cov"[u,v]$ 为协方差。利用 $alpha u+v$ 的方差必定大于等于零（对任意 $alpha$）。然后考虑特殊情形 $alpha=(V[v]/V[u])^(1/2)$。

  #block(sticky: true)[(b) 利用 Cauchy-Schwarz 不等式，令]
  #source-eq(
    "6.6",
    $
      u & = hat(theta) \
      v & = (partial)/(partial theta) log L
    $,
  )
  其中 $L=f_("joint") (bold(x);theta)$ 为似然函数，也是 $bold(x)$ 的联合概率密度函数。代入(6.5)，表示出 $V[hat(theta)]$ 的下界。这里要注意的是，我们将似然函数看成 $bold(x)$ 的函数，即似然函数本身也是一个随机变量。

  (c) 假设对 $theta$ 的微分可以移到积分的外面，证明
  #source-eq(
    "6.7",
    $
      E[(partial)/(partial theta)log L]
      =integral dots integral f_("joint") (bold(x);theta)
      (partial)/(partial theta) log f_("joint") (bold(x);theta) dd(x_1) dots dd(x_n)=0
    $,
  )
  我们将推导的 RCF 不等式的形式依赖于该假设，这在感兴趣的问题中一般都成立。（只要积分的极限不依赖于 $theta$，该假设总是成立的。）利用(6.7)与(6.5)、(6.6)，证明
  #source-eq(
    "6.8",
    $
      V[hat(theta)] >= (E[hat(theta) (partial log L)/(partial theta)])^2/
      E[((partial log L)/(partial theta))^2]
    $,
  )
  #newpara()
  (d) 证明(6.8)的分子可以表示为
  #source-eq("6.9", $E[hat(theta) (partial log L)/(partial theta)] = 1+(partial b)/(partial theta)$)
  分母可以表示为
  #source-eq("6.10", $E[((partial log L)/(partial theta))^2]=-E[(partial^2 log L)/(partial theta^2)]$)
  再次假设对 $theta$ 的微分与对 $bold(x)$ 的积分可以互换次序。将(c)和(d)的结果放到一起即可证明(6.4)。
]

#solution[


  *(a)* 记 $A=V[u]$、$B=V[v]$、$C="cov"[u,v]$。若任一方差为零，该变量几乎处处为常数，故 $C=0$。以下设 $A,B>0$。对任意实数 $alpha$，
  $
    V[alpha u+v]=alpha^2 A+2alpha C+B>=0
  $
  分别取 $alpha=plus.minus sqrt(B/A)$，得到 $2B plus.minus 2 sqrt(B/A) C>=0$，从而 $abs(C)<=sqrt(A B)$。平方即得(6.5)。

  *(b)* 记 $f_theta=f_("joint") (bold(x);theta)$、$ell=log f_theta$、$U=partial_theta ell$。这里 $U$ 是由样本计算的随机变量，称为 score。令 $u=hat(theta)$、$v=U$，在 $V[U]>0$ 时，
  $
    V[hat(theta)] >= ("cov"[hat(theta),U])^2/V[U]
  $
  #newpara()
  *(c)*
  // 以下假设密度有共同支撑，且相应的求导与积分可交换。固定积分限时，仍需检查被积函数的正则性，例如导数有可积上界。
  由归一化条件和 $U f_theta=partial_theta f_theta$，
  $
    E[U]=integral U f_theta dd(bold(x))
    =partial_theta integral f_theta dd(bold(x))=0
  $
  所以 $"cov"[hat(theta),U]=E[hat(theta) U]$ 且 $V[U]=E[U^2]$，代回(b)即得(6.8)。

  *(d)* 估计量 $hat(theta)(bold(x))$ 是固定的样本函数。对 $E[hat(theta)]=theta+b(theta)$ 求导，得到
  $
    E[hat(theta)U]
    =integral hat(theta) partial_theta f_theta dd(bold(x))
    =partial_theta E[hat(theta)]=1+b'(theta)
  $
  // 再对 $E[U]=0$ 求导。$U$ 与权重 $f_theta$ 都随参数改变，所以
  $
    0=partial_theta E[U] & =integral ((partial_theta U) f_theta+U partial_theta f_theta) dd(bold(x)) \
                         & =E[partial_theta^2 ell]+E[U^2]
  $
  于是 Fisher 信息 $I(theta)=E[U^2]=-E[partial_theta^2 ell]$。两式代入(6.8)给出
  $
    V[hat(theta)] >= (1+b'(theta))^2/I(theta)
  $
  若估计量在整个参数区间无偏，则 $b(theta)=0$，下界化为 $1/I(theta)$。
]

#exercise(subname: [6.7])[
  写一段程序，根据指数分布
  #source-eq("6.11", $f(t;tau)=1/tau e^(-t/tau), quad t>=0,$)
  产生样本容量为 $n$ 的样本 $(t_1,dots,t_n)$。

  (a) 证明 $tau$ 的最大似然估计量由样本平均 $hat(tau)=1/n sum_(i=1)^n t_i$ 给出。产生1000个 $tau=1$，$n=10$ 的样本。对每个样本计算 $hat(tau)$ 并做直方图。比较 $hat(tau)$ 的均值与真值 $tau=1$。

  (b) 假设 $t$ 的概率密度函数的参数为 $lambda=1/tau$，即
  #source-eq("6.12", $f(t;lambda)=lambda e^(-lambda t), quad t>=0,$)
  证明 $lambda$ 的最大似然估计量为 $hat(lambda)=1/(sum_(i=1)^n t_i)$。修改(a)中的程序，加入 $hat(lambda)$ 的直方图。比较 $hat(lambda)$ 的均值与真值 $lambda=1$。对 $n=5,10,100$ 三种情况，分别数值计算偏置 $b=E[hat(lambda)]-lambda$。
]

#solution[
  *(a)* 设 $S=sum_(i=1)^n t_i$，对数似然及其导数为
  $
    ell(tau)=-n ln tau-S/tau, quad
    (partial ell)/(partial tau)=(S-n tau)/tau^2
  $
  对 $S>0$，导数在 $tau=S/n$ 两侧分别为正和负，所以 $hat(tau)=S/n$。因为 $E[t_i]=tau$，所以 $E[hat(tau)]=tau$。

  *(b)* 用率参数表示时，
  $
    ell(lambda)=n ln lambda-lambda S, quad
    (partial ell)/(partial lambda)=n/lambda-S, quad
    (partial^2 ell)/(partial lambda^2)=-n/lambda^2
  $
  因此
  $
    hat(lambda)=n/S=1/hat(tau)
  $
  题面漏写了分子 $n$。这里也可以直接用最大似然估计的不变性，从 $lambda=1/tau$ 得到相同结果。

  程序用ROOT的 `TRandom3::Exp(tau)` 生成指数随机数。取 $tau=1$、$n=10$，用种子607生成1000组，每组分别填入 $S/n$ 和 $n/S$。样本均值及其Monte Carlo标准误差分别为
  $
    overline(hat(tau))=1.01490 plus.minus 0.00994, quad
    overline(hat(lambda))=1.09512 plus.minus 0.01274
  $
  $hat(tau)$ 的均值与真值1相容。$hat(lambda)$ 的均值高于真值1，取倒数后会产生向上的偏置。

  由独立指数变量之和的分布 $S tilde "Gamma"(n,tau)$（形状参数 $n$、尺度参数 $tau$），当 $n>1$ 时
  $
    E[1/S]=Gamma(n-1)/(tau Gamma(n))=1/((n-1)tau)
  $
  所以 $E[hat(lambda)]=n lambda/(n-1)$，精确偏置为 $b=lambda/(n-1)$。用种子608对每个 $n$ 另模拟100000组。用 $hat(lambda)$ 的模拟均值减去真值1估计偏置，用模拟标准差除以 $sqrt(100000)$ 估计Monte Carlo标准误差。

  #table(
    columns: (0.62fr, 1.35fr, 1.6fr, 1.1fr),
    stroke: none,
    inset: 5pt,
    align: center,
    table.hline(stroke: 0.7pt),
    table.header([$n$], [模拟均值], [偏置及标准误差], [精确偏置]),
    table.hline(stroke: 0.4pt),
    [5], [1.24863], [$0.24863 plus.minus 0.00228$], [0.25000],
    [10], [1.11080], [$0.11080 plus.minus 0.00124$], [0.11111],
    [100], [1.00995], [$0.00995 plus.minus 0.00032$], [0.01010],
    table.hline(stroke: 0.7pt),
  )
  三组估计均与对应的精确偏置相符，且偏置随样本容量增大而趋近于零。
]

#figure(
  image("pic/9/6-7-estimates.svg", width: 100%),
  caption: [$tau=1$、$n=10$ 时，1000组样本的 $hat(tau)$（左）和 $hat(lambda)$（右）分布。红色虚线表示真值1。],
)

#exercise(subname: [6.9])[
  考虑 $N$ 个独立的Poisson变量 $n_1,dots,n_N$，均值为 $nu_1,dots,nu_N$。假设均值依赖于某可控变量 $x$
  #source-eq(
    "6.13",
    $
      nu(x)=theta a(x)
    $.body,
  )
  其中 $theta$ 为未知参数，$a(x)$ 为任意已知函数。$N$ 个 $nu_i$ 因而可以由 $nu(x_i)=theta a(x_i)$ 给出，其中假设 $x_1,dots,x_N$ 已知。证明 $theta$ 的最大似然估计量为
  #source-eq(
    "6.14",
    $
      hat(theta)=(sum_(i=1)^N n_i)/(sum_(i=1)^N a(x_i))
    $.body,
  )
  证明 $hat(theta)$ 为无偏的，并且其方差由最小方差边界给出（参见习题6.6）。
]

#solution[

  记 $a_i=a(x_i)$、$A=sum_i a_i$，用 $N_i$ 表示随机计数，令 $s=sum_i n_i$。

  // 假设存在使各均值非负、总均值为正的参数，故 $A!=0$。$a_i=0$ 的格恒有 $N_i=0$，可从似然中略去。

  联合似然是各格Poisson概率的乘积，取对数得到
  $
    ell(theta)=s ln(theta A)-theta A+"const", quad theta A>0
  $
  当 $s>0$ 时，驻点满足
  $
    (dif ell)/(dif theta)=s/theta-A=0, quad
    (dif^2 ell)/(dif theta^2)=-s/theta^2<0
  $
  所以最大似然估计值为 $s/A$。当 $s=0$ 时，似然为 $e^(-theta A)$，在边界 $theta=0$ 处最大，也得到 $s/A$。独立Poisson计数之和 $S=sum_i N_i$ 服从 $"Poisson"(theta A)$，所以估计量 $hat(theta)=S/A$ 满足
  $
    E[hat(theta)]=(theta A)/A=theta, quad
    "Var"[hat(theta)]=(theta A)/A^2=theta/A
  $
  #block(sticky: true)[在参数域内部 $theta A>0$ 时，Fisher信息为]
  $
    I(theta)=-E[(dif^2 ell)/(dif theta^2)]
    =E[S]/theta^2=A/theta
  $
  由习题6.6，方差下界 $1/I(theta)=theta/A$ 恰好等于这里的精确方差。边界上 $theta=0$，各计数及估计量恒为零。
]

#exercise(subname: [6.10])[
  习题6.9描述的状况的例子之一为（反）中微子-核子散射。根据夸克-部分子模型，反应 $nu N arrow mu^- X$ 和 $overline(nu) N arrow mu^+ X$ 的截面为
  #source-eq(
    "6.15",
    $
      sigma(nu N arrow mu^- X)
      &= (G^2 M E)/pi lr((chevron.l chevron.l q chevron.r + 1/3 chevron.l overline(q) chevron.r)) equiv theta_nu E \
      sigma(overline(nu) N arrow mu^+ X)
      &= (G^2 M E)/pi lr((1/3 chevron.l chevron.l q chevron.r + chevron.l overline(q) chevron.r)) equiv theta_(overline(nu)) E
    $.body,
  )
  其中 $E$ 为入射（反）中微子的能量，$M=0.938 "GeV"$ 为靶核子的质量，$G=1.16 times 10^(-6) "GeV"^(-2)$ 为费米常数。（取自然单位制 $c=1$。）这里变量 $x$ 对应于能量 $E$，式(6.15)右端的参数对应两个不同的参数 $theta_nu$ 和 $theta_(overline(nu))$。

  假设在 $N$ 个不同能量值处收集了数据。每个能量点，事例数的期待值为
  #source-eq(
    "6.16",
    $
      nu_i=sigma(E_i) epsilon(E_i) cal(L)_i
    $.body,
  )
  其中 $sigma(E_i)$ 为（反）中微子在能量为 $E_i$ 时的截面，$cal(L)_i$ 为积分亮度，$epsilon(E_i)$ 为记录事例的概率（效率），效率通常为能量的函数。出于本习题的目的，我们假设能量 $E_i$，积分亮度 $cal(L)_i$ 以及效率 $epsilon(E_i)$ 精确已知没有不确定度。（再假设没有本底事例。）确定参数 $theta_nu$ 和 $theta_(overline(nu))$ 的最大似然估计量，并据此求 $chevron.l q chevron.r$ 和 $chevron.l overline(q) chevron.r$ 的估计量。在夸克-部分子模型中，它们分别对应夸克和反夸克携带的动量占核子动量的份额。确定除了正反夸克外其它粒子（即，胶子）携带的动量份额 $chevron.l g chevron.r=1-chevron.l q chevron.r-chevron.l overline(q) chevron.r$。
]

#solution[
  // 原题截面式中，两处 $chevron.l q chevron.r$ 前各多印了一个左尖括号。题面所列费米常数的指数有误。#link("https://pdg.lbl.gov/2025/reviews/rpp2025-rev-phys-constants.pdf")[Particle Data Group] 给出 $G_F=1.1663785(6) times 10^(-5) "GeV"^(-2)$，以下推导以 $G$ 表示。

  用 $j=nu,overline(nu)$ 区分中微子和反中微子数据。能量点 $i$ 的观测计数记为 $n_(j i)$，模型均值为
  $
    nu_(j i)=theta_j a_(j i), quad
    a_(j i)=E_(j i) epsilon_j (E_(j i)) cal(L)_(j i)
  $
  各通道的总计数与总权重分别记作 $s_j=sum_i n_(j i)$ 和 $A_j=sum_i a_(j i)$。两组独立计数的似然分别只依赖各自的 $theta_j$。由习题6.9，
  $
    hat(theta)_nu=s_nu/A_nu, quad
    hat(theta)_(overline(nu))=s_(overline(nu))/A_(overline(nu))
  $
  $A_nu$ 和 $A_(overline(nu))$ 分别由各组的能量、效率与积分亮度求和。

  令 $C=G^2 M/pi$，$Q=chevron.l q chevron.r$，$overline(Q)=chevron.l overline(q) chevron.r$，则两个截面斜率满足
  $
    theta_nu=C(Q+overline(Q)/3), quad
    theta_(overline(nu))=C(Q/3+overline(Q))
  $
  两式的系数矩阵除去公因子 $C$ 后，行列式为 $1-1/9=8/9$。联立求解，并代入各斜率的估计值，得到
  $
              hat(Q) & =9/(8C) lr((hat(theta)_nu-hat(theta)_(overline(nu))/3)) \
    hat(overline(Q)) & =9/(8C) lr((hat(theta)_(overline(nu))-hat(theta)_nu/3))
  $
  两截面斜率相加给出 $theta_nu+theta_(overline(nu))=(4C)/3 (Q+overline(Q))$。由动量份额之和为1，胶子的动量份额估计为
  $
    hat(chevron.l g chevron.r)=1-hat(Q)-hat(overline(Q))
    =1-(3 pi)/(4 G^2 M) lr((hat(theta)_nu+hat(theta)_(overline(nu))))
  $
]
