#import "@preview/scripst:1.1.2": *

// 对照资料：第9讲-置信区间，2026-11-22版，共39页。
#pagebreak(weak: true)

= 置信区间

第六至八章从一批数据构造估计量。本章关注怎样把这一批数据变成参数区间。以 $hat(theta)_("obs") plus.minus hat(sigma)_(hat(theta))=5.73 plus.minus 0.21$ 为例，5.73 是参数的点估计，0.21 是估计量的抽样标准差的估计值。要赋予某个区间明确的覆盖率，还须知道估计量的抽样分布，以及预先规定的区间构造规则。

== 从标准误差到置信带

=== 抽样分布与测量结果

// 第3–4页。
记 $theta$ 为固定真参数，$bold(X)$ 为随机样本，$hat(theta)=t(bold(X))$ 为估计量，实际观测的估计值记为 $hat(theta)_("obs")$。固定 $theta$ 重复测量时，估计量的抽样密度 $g(u;theta)$ 描述可能值 $u$ 的分布。抽样标准差及其估计分别记为 $sigma_(hat(theta))$ 和 $hat(sigma)_(hat(theta))$。样本量固定，故 $g$ 的下标 $n$ 可省去。若单次观测的密度为 $f(x;theta)$，则 $g$ 由整批数据通过规则 $t$ 诱导。对于独立样本，其累积分布为
$
  G(u;theta)=P_theta (hat(theta)<=u)
  =integral_(t(bold(x))<=u) product_i f(x_i;theta) dif bold(x).
$
在连续有密度的情形下，对 $u$ 求导即为 $g(u;theta)$。

多参数拟合通常报告估计值 $hat(bold(theta))_("obs")$ 和估计的协方差矩阵 $hat(U)$，其中 $U_(i j)="Cov"(hat(theta)_i,hat(theta)_j)$。在抽样分布近似多元 Gauss 时，这些量连同近似无偏的条件足以描述分布的中心、宽度和相关方向，可用于误差传播和最小二乘合并。明显非 Gauss 时，仅报告估计值与协方差会省去偏斜和尾部信息。合并不同实验或求精确区间时，就需要相应的完整概率模型或似然。

对于无偏的 Gauss 估计量，已知 $sigma_(hat(theta))$ 时，观测值两边各加减一个标准差给出 $68.27%$ 的中心区间。用估计的标准误差代入时，这个覆盖率通常是近似值。有限样本或未知方差时，覆盖率需用完整的抽样模型计算。抽样分布偏斜时，等尾区间可给出不对称误差。

=== Neyman 构造与反演

// 第5–10页。图中的 alpha,beta 分别表示估计量的高值尾和低值尾。
对每个候选真值 $theta$，令 $G(u;theta)=P_theta (hat(theta)<=u)$ 为抽样分布的累积分布函数。连续情形中预先分配高值尾概率 $gamma_R$、低值尾概率 $gamma_L$，两尾之和记为 $gamma$。选取分位点 $v(theta)$ 和 $u(theta)$，使
$
  gamma_L & = P_theta (hat(theta)<=v(theta))
            = integral_(-oo)^(v(theta)) g(z;theta) dif z
            = G(v(theta);theta), \
  gamma_R & = P_theta (hat(theta)>=u(theta))
            = integral_(u(theta))^oo g(z;theta) dif z
            = 1-G(u(theta);theta).
$
每个 $theta$ 对应一个数据接受域 $A(theta)=[v(theta),u(theta)]$，其抽样概率为 $1-gamma$。例如两尾各 $0.05$ 时，接受域留下 $90%$ 的数据概率。

#figure(
  grid(
    columns: (1fr, 1fr),
    gutter: 0.6em,
    align: center + horizon,
    image("pic/chap9/tail-allocation.png", width: 100%), image("pic/chap9/belt-inversion.png", width: 100%),
  ),
  caption: [左图在固定 $theta$ 下标出估计量两尾，图中的 $alpha,beta$ 分别是正文的 $gamma_R,gamma_L$。右图把各个候选 $theta$ 的接受域连成置信带。固定实际观测的估计值，横向切过置信带即可读出参数区间。],
)

#definition(subname: [频率学派置信区间])[
  观察到 $hat(theta)_("obs")$ 后，保留所有接受域包含该观测的参数值
  $
    C(hat(theta)_("obs"))={theta in Theta:hat(theta)_("obs") in A(theta)}
  $
  因为事件 $theta in C(hat(theta))$ 与事件 $hat(theta) in A(theta)$ 等价，此规则在每个固定真值下都有
  $
    P_theta (theta in C(hat(theta)))=1-gamma
  $
  离散数据常采用 $P_theta (hat(theta) in A(theta))>=1-gamma$。此时名义置信水平是构造保证的覆盖率下界。
]

这与第四章的逐个假设检验相通。固定候选 $theta$ 时，落入两个尾部等价于按水平 $gamma$ 拒绝该真值。反演同一族检验，得到这次数据仍能接受的参数集合。覆盖概率以重复得到的新样本为随机对象。实际样本给定时，区间已确定，固定真值是否被该区间包含也随之确定。

若 $u(theta)$ 与 $v(theta)$ 严格递增，可定义两条端点函数
$
  a(z)=u^(-1)(z), quad b(z)=v^(-1)(z).
$
在反函数存在的范围内，$v(theta)<=hat(theta)<=u(theta)$ 可解为 $a(hat(theta))<=theta<=b(hat(theta))$。高值尾 $hat(theta)>u(theta)$ 对应 $a(hat(theta))>theta$，低值尾 $hat(theta)<v(theta)$ 对应 $b(hat(theta))<theta$。因此高值尾决定*下限*，低值尾决定*上限*。代入所观测到的估计值，解
$
  gamma_R & =1-G(hat(theta)_("obs");a), \
  gamma_L & =G(hat(theta)_("obs");b)
$
即可得到端点 $a,b$。若固定观测与非单调的接受带相交，直接使用集合反演仍适用。

#figure(
  grid(
    columns: (1.45fr, 1fr),
    gutter: 0.8em,
    align: center + horizon,
    [
      #grid(
        columns: (1fr, 1fr),
        gutter: 0.25em,
        image("pic/chap9/lower-tail-equation.png", width: 100%),
        image("pic/chap9/upper-tail-equation.png", width: 100%),
      )
    ],
    image("pic/chap9/belt-grid.png", width: 90%),
  ),
  caption: [左侧两图在同一观测处求端点 $a,b$ 的不同尾面积。右图采用横轴为观测 $x$、纵轴为参数真值 $mu$ 的画法。固定 $mu$ 的水平段给出其接受域，固定 $x$ 的竖线截出观测区间。],
)

只分配 $gamma_L=gamma$ 时可构造单边上限，只分配 $gamma_R=gamma$ 时可构造单边下限。两端各取 $gamma/2$ 得到中心区间，也叫等尾区间。等尾约束的是两端失覆盖的概率，分布偏斜时区间两侧的长度可以不同。粒子与核物理通常把 $68.3%$ 作为单标准误差对应的中心置信水平。

== Gauss 与 Poisson 情形

=== 已知标准差的 Gauss 区间

// 第11–14页。
若 $hat(theta)$ 服从均值为 $theta$、标准差为 $sigma=sigma_(hat(theta))$ 的 Gauss 分布，且 $sigma$ 已知并与 $theta$ 无关，则
$
  g(z;theta)=1/(sqrt(2 pi) sigma) exp(-(z-theta)^2/(2 sigma^2)),
  quad G(z;theta)=Phi((z-theta)/sigma).
$
$Phi(s)=integral_(-oo)^s exp(-z^2/2)/(sqrt(2 pi)) dif z$ 是标准 Gauss 的累积分布函数。记标准 Gauss 分位点为 $z_p=Phi^(-1)(p)$，可查表或用 ROOT 计算。将累积分布代入两个端点方程，并利用 $Phi^(-1)(p)=-Phi^(-1)(1-p)$，得
$
  a=hat(theta)_("obs")-sigma z_(1-gamma_R),
  quad b=hat(theta)_("obs")+sigma z_(1-gamma_L).
$
两端各取 $gamma/2$ 时，区间在估计值两侧对称，半宽 $sigma z_(1-gamma/2)$。单边上限的偏移为 $sigma z_(1-gamma)$，与同水平中心区间的半宽不同。

#table(
  columns: (1fr, 1.25fr, 1.25fr),
  inset: 4pt,
  align: center,
  stroke: none,
  table.hline(),
  table.header([偏移以 $sigma$ 为单位], [中心覆盖率], [单边覆盖率]),
  table.hline(stroke: 0.4pt),
  [1], [0.6827], [0.8413],
  [2], [0.9545], [0.9772],
  [3], [0.9973], [0.9987],
  table.hline(),
)
#table(
  columns: (1fr, 1.25fr, 1.25fr),
  inset: 4pt,
  align: center,
  stroke: none,
  table.hline(),
  table.header([名义置信水平], [中心 $z_(1-gamma/2)$], [单边 $z_(1-gamma)$]),
  table.hline(stroke: 0.4pt),
  [90%], [1.645], [1.282],
  [95%], [1.960], [1.645],
  [99%], [2.576], [2.326],
  table.hline(),
)

#figure(
  image("pic/chap9/gauss-tails.png", width: 88%),
  caption: [标准 Gauss 的中心区间将拒绝概率分到两尾，单边界限把全部拒绝概率放进同一尾。两尾阴影之间的面积给出中央概率。],
)

#figure(
  grid(
    columns: (1fr, 1fr),
    gutter: 0.6em,
    align: center + horizon,
    image("pic/chap9/gauss-upper.png", width: 95%), image("pic/chap9/gauss-central.png", width: 95%),
  ),
  caption: [标准差为1时的90% Gauss 上限（左）及中心置信带（右），横轴为估计值，纵轴为真均值。边界是斜率为1的直线，图中的纵轴画出非负的真均值区域。],
)

=== Poisson 均值的精确尾部反演

// 第15–18页。
设 $N tilde "Poisson"(nu)$，$P_n (nu)=e^(-nu) nu^n/n!$。将 $N$ 作为均值估计量，观测计数为 $n_("obs")$。分别用两个包含观测的离散尾部确定端点
$
  gamma_R & = P_a (N>=n_("obs"))
            =1-sum_(n=0)^(n_("obs")-1) P_n (a), \
  gamma_L & = P_b (N<=n_("obs"))
            =sum_(n=0)^(n_("obs")) P_n (b).
$
计数的离散性使接受域的概率随端点跳跃，这种尾部反演保证实际覆盖率至少为 $1-gamma_R-gamma_L$，一般会略高于名义值。$n_("obs")=0$ 时高值尾等于 1，下限直接取物理端点 0。

令 $F_d$ 为自由度 $d$ 的 $chi^2$ 累积分布。利用 $chi^2_(2(m+1))$ 的 Gamma 形式，有
$
  sum_(n=0)^m e^(-nu) nu^n/n! = 1-F_(2(m+1)) (2nu).
$
故标准的 Garwood 端点为
$
  a=1/2 F_(2n_("obs"))^(-1)(gamma_R) quad (n_("obs")>=1),
  quad b=1/2 F_(2(n_("obs")+1))^(-1)(1-gamma_L).
$
零计数时，$gamma_L=P_b (N=0)=e^(-b)$，故 $b=-ln gamma_L$。单边95%上限是 $2.996 approx 3$ 个期望事例，90%和99%上限分别约为2.30和4.61。常用端点如下，每列给出相应单尾的限值。

#figure(
  table(
    columns: 7,
    inset: 4pt,
    align: center,
    stroke: none,
    table.hline(),
    table.header(
      [$n_("obs")$],
      [$a$，$gamma_R=0.10$],
      [$a$，$gamma_R=0.05$],
      [$a$，$gamma_R=0.01$],
      [$b$，$gamma_L=0.10$],
      [$b$，$gamma_L=0.05$],
      [$b$，$gamma_L=0.01$],
    ),
    table.hline(stroke: 0.4pt),
    [0], [0], [0], [0], [2.30], [3.00], [4.61],
    [1], [0.105], [0.051], [0.010], [3.89], [4.74], [6.64],
    [2], [0.532], [0.355], [0.149], [5.32], [6.30], [8.41],
    [3], [1.10], [0.818], [0.436], [6.68], [7.75], [10.05],
    [4], [1.74], [1.37], [0.823], [7.99], [9.15], [11.60],
    [5], [2.43], [1.97], [1.28], [9.27], [10.51], [13.11],
    [6], [3.15], [2.61], [1.79], [10.53], [11.84], [14.57],
    [7], [3.89], [3.29], [2.33], [11.77], [13.15], [16.00],
    [8], [4.66], [3.98], [2.91], [12.99], [14.43], [17.40],
    [9], [5.43], [4.70], [3.51], [14.21], [15.71], [18.78],
    [10], [6.22], [5.43], [4.13], [15.41], [16.96], [20.14],
    table.hline(),
  ),
  caption: [Poisson 均值的常用尾部端点。],
)

#example(subname: [无本底稀有衰变的分支比])[
  对 $K^+ arrow pi^+ nu overline(nu)$，设单事例灵敏度为 $1/(N_("parent") epsilon)=1/(3.93 times 10^9)$。其中 $N_("parent")$ 是母粒子数，$epsilon$ 是信号效率。若观察到零个事例，90%上限对应 $nu_("up")=-ln(0.10)=2.30259$，分支比上限为 $5.86 times 10^(-10)$。

  若观察到一个事例，68%中心区间两尾各为0.16。解 $1-e^(-a)=0.16$ 与 $e^(-b)(1+b)=0.16$，得 $[a,b]=[0.17435,3.28852]$。按相同灵敏度换算，分支比的观测估计和非对称统计误差为 $(2.54_(-2.10)^(+5.82)) times 10^(-10)$。
]

== 含本底的计数与物理边界

// 第19–24页。
已知本底期望 $nu_b$ 时，令 $nu_s>=0$ 为待估信号期望，总计数服从 $"Poisson"(nu_s+nu_b)$。对总均值用前述尾部反演，再把两个端点各减 $nu_b$，最后与物理参数空间 $[0,oo)$ 相交。等价地，直接用
$
  gamma_R & =1-sum_(n=0)^(n_("obs")-1)
            e^(-(a+nu_b))(a+nu_b)^n/n!, \
  gamma_L & =sum_(n=0)^(n_("obs"))
            e^(-(b+nu_b))(b+nu_b)^n/n!
$
求候选信号端点。若形式上的上端点也小于零，物理区间为空。观测为零时，单边上限的未截取值为 $-ln gamma_L-nu_b$。取 $nu_b=3$ 时，90%单边上限为 $-0.6974$，90%中心区间的上限为 $-0.0043$，两种构造都得到空集。

#figure(
  grid(
    columns: (1fr, 1fr),
    gutter: 0.6em,
    align: center + horizon,
    image("pic/chap9/poisson-central-b3.png", width: 100%), image("pic/chap9/poisson-upper-b3.png", width: 100%),
  ),
  caption: [已知本底均值为3时的90%中心区间（左）和90%单边上限（右）。纵轴为信号期望 $nu_s$。红线标出观测7个事例，分别给出约 $[0.285,10.148]$ 和 $8.771$。两种阶梯边界都在观测为零时留下空集。],
)

连续观测也会遇到同样的边界。取自然单位 $c=1$，质量平方 $m^2=E^2-p^2$ 是非负量；实际测得的两个量的差可为负。设一般物理参数 $theta=x-y>=0$，估计量在边界处服从均值为0、标准差为1的 Gauss 分布。观测到 $hat(theta)_("obs")=-2$，同样低或更低的单尾概率约为2.28%，双尾的两倍标准差概率约为4.55%。可报告带标准误差的未约束估计。若用经典单边公式，95%上限为
$
  theta_("up")=hat(theta)_("obs")+sigma z_0.95=-2+1.64485 approx -0.355.
$
负上限表示该次下涨落在给定尾概率下使全部物理参数被排除。

有一种保守处理先把负估计值改为0，再加上 Gauss 的尾分位点
$
  u_("clip")=max(hat(theta)_("obs"), 0)+sigma z_(1-gamma).
$
它在 $hat(theta)_("obs")=0$ 连续但有折角。在已知 $sigma$ 的 Gauss 模型内，若 $0<=theta<=sigma z_(1-gamma)$，用这条规则报告上限时覆盖率为1；超过该阈值时，覆盖率恢复到 $1-gamma$。所以对应的覆盖率会在真值跨过阈值时跳变。另一个问题来自看过数据后才选择报告单边上限还是双边区间。两套分别校准的规则拼接后，整体覆盖率须重新计算，区间端点也可能随观测跳变。

#figure(
  grid(
    columns: (1fr, 1fr),
    gutter: 0.6em,
    align: center + horizon,
    image("pic/chap9/boundary-upper.png", width: 100%), image("pic/chap9/boundary-flip.png", width: 100%),
  ),
  caption: [左图比较允许负值的经典95%上限、截去负估计值后的保守限值及平坦先验的 Bayes 上限。右图展示在物理边界附近人为拼接区间的例子，水平段对应人为设置的保守区间，折转处可发生区间跳变。],
)

== Bayes 上限

// 第25–27页。
用同样的计数模型 $N tilde "Poisson"(nu_s+nu_b)$，给定实际观测后，似然为
$
  L(nu_s;n_("obs"))=(nu_s+nu_b)^(n_("obs")) e^(-(nu_s+nu_b))/(n_("obs") !).
$
选定先验 $pi(nu_s)$ 后，信号期望的后验密度为
$
  p(nu_s | n_("obs"))=
  (L(nu_s;n_("obs")) pi(nu_s))/
  (integral_0^oo L(v;n_("obs")) pi(v) dif v).
$
取非负半轴上的平坦先验 $pi(nu_s) prop 1$，负半轴密度为零。这个先验在无界半轴上本身不可归一化，当前 Poisson 似然在半轴上的积分有限，因此后验可归一化。

上限 $s_("up")$ 定义为后验的 $1-gamma$ 分位点。代入平坦先验并把变量移至总均值 $lambda=nu_s+nu_b$，
$
  1-gamma & = integral_0^(s_("up")) p(v | n_("obs")) dif v, \
    gamma & =
            (integral_(nu_b+s_("up"))^oo lambda^(n_("obs")) e^(-lambda) dif lambda)/
            (integral_(nu_b)^oo lambda^(n_("obs")) e^(-lambda) dif lambda) \
          & = (P_(nu_b+s_("up")) (N<=n_("obs")))/(P_(nu_b) (N<=n_("obs"))).
$
最后一式用到不完全 Gamma 函数的整数阶公式，每个尾积分除以 $n_("obs") !$ 就是相应的 Poisson 累积概率。$0<gamma<1$ 时解在 $s_("up")>0$。无本底时分母为1，平坦先验下的 Bayes 上限与经典单边上限数值相同。有本底且零计数时比值为 $e^(-s_("up"))$，故 $s_("up")=-ln gamma$，与本底均值无关。这个可信水平是给定数据和所选先验后的参数概率。

#figure(
  image("pic/chap9/bayes-vs-classical.png", width: 98%),
  caption: [固定观测计数从0到6，比较不同本底期望下的95%上限。左图的经典上限随本底线性下降并可达到物理边界，右图的平坦先验 Bayes 上限保持为正。两图在零本底处取值相同。],
)

对前节的 Gauss 边界模型，同样可取非负半轴平坦先验。后验是以 $hat(theta)_("obs")$ 为中心的 Gauss 密度截在 $[0,oo)$ 并归一化。记 $overline(Phi)(z)=1-Phi(z)$，则上限满足
$
  gamma=(overline(Phi) ((theta_("up")-hat(theta)_("obs"))/sigma))/
  (overline(Phi) (-hat(theta)_("obs")/sigma)).
$
若 $hat(theta)_("obs")=-2$ 且 $sigma=1$，95% Bayes 上限约为 $1.052$，保守截取规则为 $1.645$。它们分别由后验分位点与频率学派的覆盖规则给出。

== Feldman–Cousins 的统一构造

=== 似然比排序

// 第28–31页。
Neyman 构造需要为每个候选参数选择一个接受域。Feldman–Cousins用似然比对可能的观测排序，并在拟合时把参数约束在物理范围。#footnote[Gary J. Feldman、Robert D. Cousins，#link("https://doi.org/10.1103/PhysRevD.57.3873")[Unified approach to the classical statistical analysis of small signals]，Phys. Rev. D 57, 3873 (1998)。计数例亦见 Yongsheng Zhu，p. 377。]

以本底 $nu_b$ 已知的 Poisson 计数为例。对于某个可能的整数观测 $n$，物理区间上的最佳信号期望是
$
  nu_("best")(n)=max(0, n-nu_b).
$
在候选 $nu_s$ 下，用该观测的概率与最佳值处的概率之比作为排序统计量
$
  R(n;nu_s)=(P_(nu_s+nu_b) (N=n))/(P_(nu_("best") (n)+nu_b) (N=n))
  =((nu_s+nu_b)/(nu_("best")(n)+nu_b))^n
  exp(nu_("best")(n)-nu_s).
$
遇到零均值与零计数，直接用概率的原定义取比。每个 $nu_s$ 下按 $R$ 从大到小纳入观测，直到这些观测在候选模型下的概率之和达到 $1-gamma$。并列比值的处理须预先规定。最后把观测的 $n_("obs")$ 代入，以是否进入接受域反演信号区间。Poisson 的离散性使实际概率可超过名义水平。

#example(subname: [本底为3时的计数排序])[
  取候选信号 $nu_s=0.5$、已知本底 $nu_b=3$。表内 $p=P_(3.5) (N=n)$，$p_("best")$ 是物理范围内可达到的最大概率。按比值顺序纳入 $4,3,2,5,1,0,6$，得到 $N=0,dots,6$ 的接受域，概率和约为 $0.9347$。在同一候选点，90%经典上限的接受域为 $N>=1$，90%等尾规则接受 $1<=N<=8$。

  #table(
    columns: (0.55fr, 1fr, 1fr, 1.1fr, 0.95fr, 0.73fr),
    inset: 3pt,
    stroke: none,
    align: center,
    table.hline(),
    table.header([$n$], [$p$], [$nu_("best")$], [$p_("best")$], [$R$], [入选顺序]),
    table.hline(stroke: 0.4pt),
    [0], [0.030], [0], [0.050], [0.607], [6],
    [1], [0.106], [0], [0.149], [0.708], [5],
    [2], [0.185], [0], [0.224], [0.826], [3],
    [3], [0.216], [0], [0.224], [0.963], [2],
    [4], [0.189], [1], [0.195], [0.966], [1],
    [5], [0.132], [2], [0.175], [0.753], [4],
    [6], [0.077], [3], [0.161], [0.480], [7],
    [7], [0.039], [4], [0.149], [0.259], [—],
    [8], [0.017], [5], [0.140], [0.121], [—],
    [9], [0.007], [6], [0.132], [0.050], [—],
    [10], [0.002], [7], [0.125], [0.018], [—],
    [11], [0.001], [8], [0.119], [0.006], [—],
    table.hline(),
  )
]

同一排序规则自然处理有显著过量和没有明显过量的结果。在图示的 90% Poisson 置信带中，低计数得到从0开始的上限区间，高计数得到两侧区间，且零计数也得到非空区间。允许的最佳值可给实际观测以最大的排序比值，取物理范围内的最大值也避免了把非物理的最佳参数作为比较基准。

对已知标准差的 Gauss 模型，若测得估计值为 $z$，候选均值为 $theta>=0$，则物理范围内的最佳值为 $max(0, z)$。排序等价于优先纳入
$
  -2 ln R(z;theta)=((z-theta)^2-(z-max(0, z))^2)/sigma^2
$
较小的观测。对每个候选真值积分到规定的接受概率，再反演得到区间。远离物理边界时，置信带趋近 Gauss 中心区间。靠近边界时，非对称带自然产生单边上限。

#figure(
  grid(
    columns: (1fr, 1fr),
    gutter: 0.6em,
    align: center + horizon,
    image("pic/chap9/fc-poisson.png", width: 98%), image("pic/chap9/fc-gauss.png", width: 98%),
  ),
  caption: [似然比排序构造的90%置信带。左图取已知本底为3的 Poisson 模型，横轴为观测计数。与前面的经典置信带比较，低计数也有正的信号上端点。右图取标准差为1、真均值非负的 Gauss 模型。固定实际观测值，竖切各自的置信带即可得到区间。],
)

=== 效率与本底的不确定度

// 第32页。
本底由辅助测量估得时，可将其作为干扰参数。设 $b'$ 为可能的真本底均值，辅助信息给出以 $nu_b$ 为中心、宽度为 $sigma_b$ 的 Gauss 形权重。为使 $b'$ 非负，对 Gauss 在 $[0,oo)$ 上截断并归一化，
$
  w_b(b')=
  (exp(-(b'-nu_b)^2/(2 sigma_b^2)))/
  (sqrt(2 pi) sigma_b Phi(nu_b/sigma_b)), quad b'>=0.
$
以此加权各 Poisson 模型，所得混合计数概率为
$
  q_n (nu_s)=integral_0^oo P_(nu_s+b') (N=n) w_b(b') dif b'.
$
若信号效率也有不确定度，把 $nu_s$ 解释为按名义效率得到的信号期望，并用 $eta$ 表示真实效率与名义效率之比。若效率与本底的权重独立，且效率的权重 $w_e$ 在其允许范围 $D_e$ 上归一化，则
$
  q_n (nu_s)=integral_0^oo integral_(D_e)
  P_(eta nu_s+b') (N=n) w_b(b') w_e(eta) dif eta dif b'.
$
$w_e$ 可取以1为中心的截断 Gauss。若直接使用绝对效率，则其物理范围为 $[0,1]$；效率比的上界应由名义效率换算。有关联时使用归一化的联合权重。由此得到的分布可用于排序或校准，但覆盖率对应选定的混合模型。若要求在每个固定干扰参数处都保证名义覆盖，要为该要求另行构造和验证，例如把辅助数据纳入联合实验模型。

== 从似然或最小二乘函数定区间

// 第33页。
对单参数，若对数似然在最佳值附近可写为二次型，
$
  ell(theta) = ell_("max")
  -(theta-hat(theta)_("obs"))^2/(2 hat(sigma)_(hat(theta))^2),
$
则在最佳值两侧各偏离 $z_(1-gamma/2)$ 个曲率标准差，对数似然下降 $z_(1-gamma/2)^2/2$。更一般地，定义
$
  q(theta)=2[ell_("max")-ell(theta)].
$
在正则的大样本条件下，真参数在内部时，Wilks 定理给出 $q(theta)$ 的近似 $chi_1^2$ 分布。以 $q(theta)<=z_(1-gamma/2)^2$ 取区域，允许因似然偏斜出现不对称端点。Gauss 误差的最小二乘满足 $ell="const"-chi^2/2$，相同规则对应 $chi^2(theta)-chi_("min")^2<=z_(1-gamma/2)^2$。有其他参数时，先在每个候选 $theta$ 下对其他参数剖面优化。

$68.27%$ 的单参数区间取 $Delta ell=1/2$ 或 $Delta chi^2=1$，其中 $Delta ell$ 表示从最大值向下的变化。若样本少、参数在边界、似然有多个极值或模型局部不可辨识，应使用抽样分布校准。按固定下降量得到的集合也可能有多个连通区间。

#figure(
  image("pic/chap9/likelihood-interval.png", width: 45%),
  caption: [指数寿命例。对数似然曲线与下降 $1/2$ 的水平线相交，由图得到 $hat(tau)_("obs")=0.85_(-0.30)^(+0.52)$。左右偏移对应不同宽度。],
)

== 多参数联合置信域

=== Gauss 椭球与分位点

// 第34–36页。
设有 $d$ 个待估参数，$hat(bold(theta))$ 的抽样分布是多元 Gauss，中心为真值 $bold(theta)$，协方差为已知且正定的 $U$。密度可以写成
$
  g(bold(u);bold(theta)) =
  1/((2 pi)^(d/2) sqrt(det U)) exp(-Q(bold(u),bold(theta))/2),
$
$
  Q(bold(u),bold(theta))
  =(bold(u)-bold(theta))^T U^(-1) (bold(u)-bold(theta)).
$
等密度面是同一个 $Q$ 对应的椭圆或高维椭球。因为用 $U^(-1/2)$ 变换后分量成为独立标准 Gauss，$Q(hat(bold(theta)),bold(theta))$ 服从 $chi_d^2$。令 $f_d$ 为其密度，分位点 $Q_gamma$ 满足
$
  P_(bold(theta))(Q(hat(bold(theta)),bold(theta))<=Q_gamma)
  =integral_0^(Q_gamma) f_d (z) dif z=1-gamma.
$
观察到 $hat(bold(theta))_("obs")$ 后，取 $Q(hat(bold(theta))_("obs"),bold(theta))<=Q_gamma$ 的参数集合。原分布在估计量空间以真值为中心，反演后的置信域在参数空间以实际估计值为中心。若只有局部 Gauss 近似，在正则情形下可用相应的似然比联合区域，阈值自由度取同时限制的参数个数。

#table(
  columns: 6,
  inset: 4pt,
  align: center,
  stroke: none,
  table.hline(),
  table.header([$Q_gamma$], [$d=1$], [$d=2$], [$d=3$], [$d=4$], [$d=5$]),
  table.hline(stroke: 0.4pt),
  [1], [0.683], [0.393], [0.199], [0.090], [0.037],
  [2], [0.843], [0.632], [0.428], [0.264], [0.151],
  [4], [0.954], [0.865], [0.739], [0.594], [0.451],
  [9], [0.997], [0.989], [0.971], [0.939], [0.891],
  table.hline(),
)
#table(
  columns: 6,
  inset: 4pt,
  align: center,
  stroke: none,
  table.hline(),
  table.header([$1-gamma$], [$d=1$], [$d=2$], [$d=3$], [$d=4$], [$d=5$]),
  table.hline(stroke: 0.4pt),
  [0.683], [1.00], [2.30], [3.53], [4.72], [5.89],
  [0.90], [2.71], [4.61], [6.25], [7.78], [9.24],
  [0.95], [3.84], [5.99], [7.82], [9.49], [11.07],
  [0.99], [6.63], [9.21], [11.34], [13.28], [15.09],
  table.hline(),
)

上表给出固定 $Q_gamma$ 时的联合覆盖概率，下表给出固定置信水平时的分位点。也可直接对标准化后的多元 Gauss 密度积分。二维时 $Q=1$ 的椭圆只包含约39.3%的概率，约68.3%的联合椭圆需要 $Q=2.30$。单参数剖面区间和多参数联合区域使用的阈值由各自要求的覆盖事件决定。

=== 非线性参数与物理边界

// 第37页。
两味中微子的振荡转变概率为 $P(nu_mu arrow nu_tau)=sin^2(2 theta) sin^2(1.27 Delta m^2 L/E_nu)$。相位采用 $Delta m^2$ 以 $"eV"^2$ 计、基线 $L$ 以 km 计、能量 $E_nu$ 以 GeV 计的单位约定。

同时拟合 $sin^2(2 theta)$ 与 $Delta m^2$ 时，有 $0<=sin^2(2 theta)<=1$ 的边界，且振荡相位随质量平方差周期变化。在振幅趋零时，不同质量平方差的模型甚至难以区分。此时可对每个参数点生成模拟实验，用约束最佳拟合的似然比定接受域，再反演出区域。该点的阈值由模拟分位点给出。#footnote[中微子例见 Gary J. Feldman、Robert D. Cousins，#link("https://arxiv.org/abs/physics/9711021")[Phys. Rev. D 57, 3873 (1998)]。]

#figure(
  image("pic/chap9/oscillation-region.png", width: 45%),
  caption: [两味振荡玩具模型的90%联合区间。横轴为混合振幅 $sin^2(2 theta)$，纵轴为 $Delta m^2$。边界与非线性使轮廓明显偏离二次型椭圆。],
)

== 预期上限与重复实验散布

// 第38–39页。
上限 $u_("up")(bold(X))$ 自身也是统计量。“误差的误差”可以理解为同一实验重做时，这个上限会有怎样的变化。做搜寻时，常在仅本底假设下生成很多套数据，每套都按同样的规则计算上限。由所得分布报告中位数作为预期上限，约16%至84%的分位带表示常用的 $1 sigma$ 散布，约2.3%至97.7%的分位带表示 $2 sigma$ 散布。带宽不要求对称。实际数据只产生一条观测上限曲线，可以和预期曲线比较。#footnote[Glen Cowan、Kyle Cranmer、Eilam Gross、Ofer Vitells，#link("https://arxiv.org/abs/1007.1727")[Asymptotic formulae for likelihood-based tests of new physics]，Eur. Phys. J. C 71, 1554 (2011)。]

#figure(
  grid(
    columns: (1fr, 1fr),
    gutter: 0.7em,
    align: center + horizon,
    image("pic/chap9/atlas-limit.png", width: 100%), image("pic/chap9/toy-limit.png", width: 100%),
  ),
  caption: [95%上限随假设质量的变化。绿色和黄色带分别描述仅本底重复实验下上限的常见 $1 sigma$ 和 $2 sigma$ 涨落。左图显示实际测得的限制及预期限制，右图蓝点是在一次仅本底的伪实验中得到的上限。95%水平用于构造每个上限，色带的分位数用于描述上限本身的散布。],
)

== 本章小结

标准误差是估计量在重复实验中的散布。构造频率学派区间时，对每个候选真值先在数据轴上保留规定的概率，再按实际数据反演到参数轴。已知标准差的 Gauss 模型给出分位点公式，Poisson 均值可用精确尾部反演。边界处可用预先规定的 Feldman–Cousins 排序统一上限和双边区间，也可结合先验构造 Bayes 后验可信上限。似然或最小二乘的下降量方法依赖抽样近似，联合区域的阈值随所限制的参数维数变化。
