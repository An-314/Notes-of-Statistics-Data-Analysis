#import "@preview/scripst:1.1.2": *

#pagebreak(weak: true)

= 置信区间

第六至八章讨论怎样从一批数据得到点估计。若一次测量报告
$
  hat(theta)_("obs") plus.minus hat(sigma)_(hat(theta))=5.73 plus.minus 0.21
$
5.73 是这批数据给出的估计值，0.21 估计的是重复整个实验时这些估计值的标准差。能否据此把 $[5.52,5.94]$ 称为 68.3% 的置信区间？要回答这个问题，必须知道估计量怎样涨落，以及怎样由读数确定区间。

以寻找稀有衰变为例，即使一次实验中没有找到候选事例，衰变仍可能发生。可以逐一假定分支比，判断在哪些假定下“零事例”已经罕见到足以拒绝该假定。把未被拒绝的分支比收集起来，就得到了由检验反演出的置信区间。若给定先验，也可以从同一批数据计算分支比的后验分布。两种方法中，概率所描述的随机对象不同。

== 从标准误差到置信带

=== 抽样分布与测量结果

// 第3–4页。
记 $theta$ 为固定真参数，$bold(X)$ 为随机样本，$hat(theta)=t(bold(X))$ 为估计量，实际观测的估计值记为 $hat(theta)_("obs")$。固定 $theta$ 重复测量时，估计量的抽样密度 $g(u;theta)$ 描述可能值 $u$ 的分布。抽样标准差及其估计分别记为 $sigma_(hat(theta))$ 和 $hat(sigma)_(hat(theta))$。样本量固定，故 $g$ 的下标 $n$ 可省去。若单次观测的密度为 $f(x;theta)$，则 $g$ 由整批数据通过规则 $t$ 诱导。对于独立同分布的样本，其累积分布为
$
  G(u;theta)=P_theta (hat(theta)<=u)
  =integral_(t(bold(x))<=u) product_i f(x_i;theta) dif bold(x)
$
在连续有密度的情形下，对 $u$ 求导即为 $g(u;theta)$。例如 $t$ 取样本均值时，每一批 $n$ 个读数只给这个分布贡献一个均值。

多参数拟合通常报告估计值 $hat(bold(theta))_("obs")$ 和估计的协方差矩阵 $hat(U)$，其中 $U_(i j)="Cov"(hat(theta)_i,hat(theta)_j)$。在抽样分布近似多元 Gauss 时，这些量连同近似无偏的条件足以描述分布的中心、宽度和相关方向，可用于误差传播和最小二乘合并。明显非 Gauss 时，仅报告估计值与协方差会省去偏斜和尾部信息。合并不同实验或求精确区间时，就需要相应的完整概率模型或似然。

对于无偏的 Gauss 估计量，已知 $sigma_(hat(theta))$ 时，观测值两边各加减一个标准差给出 $68.27%$ 的中心区间。用估计的标准误差代入时，这个覆盖率通常是近似值。有限样本或未知方差时，覆盖率需用完整的抽样模型计算。抽样分布偏斜时，等尾区间可给出不对称误差。

=== Neyman 构造与反演

经典置信区间的定义如下给出。

// 第5–10页。图中的 alpha,beta 分别表示估计量的高值尾和低值尾。
对每个候选真值 $theta$，令 $G(u;theta)=P_theta (hat(theta)<=u)$ 为抽样分布的累积分布函数。连续情形中预先分配高值尾概率 $gamma_R$、低值尾概率 $gamma_L$，两尾之和记为 $gamma$。选取分位点 $v(theta)$ 和 $u(theta)$，使
$
  gamma_L & = P_theta (hat(theta)<=v(theta))
            = integral_(-oo)^(v(theta)) g(z;theta) dif z
            = G(v(theta);theta) \
  gamma_R & = P_theta (hat(theta)>=u(theta))
            = integral_(u(theta))^oo g(z;theta) dif z
            = 1-G(u(theta);theta)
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

这与第四章的逐个假设检验相通。固定候选 $theta$ 时，落入两个尾部等价于按水平 $gamma$ 拒绝该真值。反演同一族检验，得到这次数据未能排除的参数集合。覆盖概率以重复得到的新样本为随机对象。实际样本给定时，区间已经确定，固定真值是否被它包含也随之确定。

若 $u(theta)$ 与 $v(theta)$ 严格递增，可定义两条端点函数
$
  a(z)=u^(-1)(z), quad b(z)=v^(-1)(z)
$
在反函数存在的范围内，$v(theta)<=hat(theta)<=u(theta)$ 可解为 $a(hat(theta))<=theta<=b(hat(theta))$。高值尾 $hat(theta)>u(theta)$ 对应 $a(hat(theta))>theta$，低值尾 $hat(theta)<v(theta)$ 对应 $b(hat(theta))<theta$。因此高值尾决定*下限*，低值尾决定*上限*。代入所观测到的估计值，解
$
  gamma_R & =1-G(hat(theta)_("obs");a) \
  gamma_L & =G(hat(theta)_("obs");b)
$
即可得到端点 $a,b$。若固定观测与非单调的接受带相交，直接使用集合反演仍适用。

// #note[
//   判断上限时，试着把候选真值往上调。若测量的分布也随之右移，实际读数就越来越靠近分布的左尾。当“读到这么小或更小”的概率降到 $gamma_L$ 时，便到达参数的上端点。这样看，*数据的左尾给出参数的上限*，方向并没有矛盾。
// ]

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
  quad G(z;theta)=Phi((z-theta)/sigma)
$
$Phi(s)=integral_(-oo)^s exp(-z^2/2)/(sqrt(2 pi)) dif z$ 是标准 Gauss 的累积分布函数。记标准 Gauss 分位点为 $z_p=Phi^(-1)(p)$，可查表或用 ROOT 计算。把观测值记为 $z$，端点方程为
$
  1-Phi((z-a)/sigma)=gamma_R, quad Phi((z-b)/sigma)=gamma_L
$
利用 $Phi^(-1)(p)=-Phi^(-1)(1-p)$，得
$
  a=hat(theta)_("obs")-sigma z_(1-gamma_R),
  quad b=hat(theta)_("obs")+sigma z_(1-gamma_L)
$
两端各取 $gamma/2$ 时，区间在估计值两侧对称，半宽 $sigma z_(1-gamma/2)$。单边上限的偏移为 $sigma z_(1-gamma)$，与同水平中心区间的半宽不同。

例如，若开头的测量确实满足上述模型，且 $sigma=0.21$ 已知，则 68.27% 的中心区间为 $[5.52,5.94]$。90% 的中心区间为 $[5.385,6.075]$，90% 的单边上限为 $5.999$。给出上限时，允许的 10% 失覆盖概率全部留在一端。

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
            =1-sum_(n=0)^(n_("obs")-1) P_n (a) \
  gamma_L & = P_b (N<=n_("obs"))
            =sum_(n=0)^(n_("obs")) P_n (b)
$
计数的离散性使接受域的概率随端点跳跃，这种尾部反演保证实际覆盖率至少为 $1-gamma_R-gamma_L$，一般会略高于名义值。$n_("obs")=0$ 时高值尾等于 1，下限方程无解。此时数据没有提供正的下限，区间从物理端点 0 开始。

令 $F_d$ 为自由度 $d$ 的 $chi^2$ 累积分布。利用 $chi^2_(2(m+1))$ 的 Gamma 形式，有
$
  sum_(n=0)^m e^(-nu) nu^n/n! = 1-F_(2(m+1)) (2nu)
$
证明如下：自由度为 $2(m+1)$ 时，作变量代换 $t=s/2$ 可得
$
  F_(2(m+1))(2nu) & =1/Gamma(m+1) integral_0^nu t^m e^(-t) dif t \
                  & =1/m! integral_0^nu t^m e^(-t) dif t
$
令 $I_m (nu)=integral_0^nu t^m e^(-t) (dif t)/m!$。分部积分得到
$
  I_m (nu)=1-e^(-nu) sum_(n=0)^m nu^n/n!
$
其中递推式为
$
  I_m (nu)=I_(m-1)(nu)-e^(-nu) nu^m/m!, quad I_0(nu)=1-e^(-nu)
$
因此 $F_(2(m+1))(2nu)=1-e^(-nu) sum_(n=0)^m nu^n/n!$，移项即得上述尾部恒等式。

其中
$
  F_d (s)=P(chi^2_d<=s)=1/Gamma(d/2) integral_0^(s/2) t^(d/2-1) e^(-t) dif t
$
有
$
  F_(2(m+1)) (2nu) = 1-e^(-nu) sum_(n=0)^m nu^n/n!
$
故*标准的 Garwood 端点为*
$
  a=1/2 F_(2n_("obs"))^(-1)(gamma_R) quad (n_("obs")>=1),
  quad b=1/2 F_(2(n_("obs")+1))^(-1)(1-gamma_L)
$
零计数时，$gamma_L=P_b (N=0)=e^(-b)$，故 $b=-ln gamma_L$。单边95%上限是 $2.996 approx 3$ 个期望事例，90%和99%上限分别约为2.30和4.61。常用端点如下，每列给出相应单尾的限值。

#figure(
  table(
    columns: 7,
    inset: 2pt,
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

// 第19页。
#example(subname: [无本底稀有衰变的分支比])[
  对 $K^+ arrow pi^+ nu overline(nu)$，设单事例灵敏度为 $1/(N_("parent") epsilon)=1/(3.93 times 10^9)$。其中 $N_("parent")$ 是母粒子数，$epsilon$ 是信号效率。若分支比为 $cal(B)$，则入选信号的期望数是 $nu=N_("parent") epsilon cal(B)$，故把计数端点乘以单事例灵敏度即可换算成分支比端点。若观察到零个事例，90%上限对应 $nu_("up")=-ln(0.10)=2.30259$，分支比上限为 $5.86 times 10^(-10)$。

  若观察到一个事例，68%中心区间两尾各为0.16。解 $1-e^(-a)=0.16$ 与 $e^(-b)(1+b)=0.16$，得 $[a,b]=[0.17435,3.28852]$。按相同灵敏度换算，分支比的观测估计和非对称统计误差为 $(1^(+2.28852)_(-0.82565))/(3.93 times 10^9) = (2.54_(-2.10)^(+5.82)) times 10^(-10)$。
]

== 含本底的计数与物理边界

// 第20–25页。
设信号和本底是两个独立的 Poisson 过程。$nu_s>=0$ 为待估信号期望，$nu_b$ 为已知本底期望，则总计数服从 $"Poisson"(nu_s+nu_b)$。本底的平均值已知，实际混入了多少个本底事例仍是随机的。对总均值用前述尾部反演，再把两个端点各减 $nu_b$，最后与物理参数空间 $[0,oo)$ 相交。等价地，直接用
$
  gamma_R & =1-sum_(n=0)^(n_("obs")-1)
            e^(-(a+nu_b))(a+nu_b)^n/n! \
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

连续观测也会遇到同样的边界。取自然单位 $c=1$，粒子的真实质量平方 $m^2=E^2-p^2$ 非负。对于接近光速的粒子，$E$ 与动量大小 $p$ 非常接近，测量误差足以改变两者的大小次序，重建的质量平方就可能为负。设一般物理参数 $theta=x-y>=0$，估计量在边界处服从均值为0、标准差为1的 Gauss 分布。观测到 $hat(theta)_("obs")=-2$，同样低或更低的单尾概率约为2.28%，两侧偏离至少两个标准差的总概率约为 4.55%。可报告带标准误差的未约束估计。若用经典单边公式，95%上限为
$
  theta_("up")=hat(theta)_("obs")+sigma z_0.95=-2+1.64485 approx -0.355
$
负上限表示这次向下的涨落已使所有物理上允许的真值在给定水平下被排除。

有一种保守处理先把负估计值改为0，再加上 Gauss 的尾分位点
$
  u_("clip")=max(hat(theta)_("obs"), 0)+sigma z_(1-gamma)
$
这条曲线在 $hat(theta)_("obs")=0$ 连续但有折角。在已知 $sigma$ 的 Gauss 模型内，对 $0<gamma<1/2$，若 $0<=theta<=sigma z_(1-gamma)$，用这条规则报告上限时覆盖率为 1。超过该阈值时，覆盖率恢复到 $1-gamma$。所以对应的覆盖率会在真值跨过阈值时跳变。另一个问题来自看过数据后才选择报告单边上限还是双边区间。两套分别校准的规则拼接后，整体覆盖率须重新计算，区间端点也可能随观测跳变。

例如令 $sigma=1$，以读数 $z=3$ 为分界。小于 3 时报告保守的 90% 单边上限，大于或等于 3 时改报 90% 中心区间。读数从略小于 3 变为 3，上端点就从约 $4.282$ 跳到 $4.645$，下端点也从 0 跳到 $1.355$。若真值为 2，读数小于 $2-1.282$ 或大于 $2+1.645$ 都会漏掉真值，概率分别为 10% 和 5%，拼接后覆盖率只有 85%。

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

=== 固定观测后，概率分配给谁

// 第26页。
在 Neyman 构造中，先固定候选 $theta$，对可能出现的*数据*积分。现在反过来，给定已经观测到的 $bold(x)$，希望回答“*$theta$小于某个上限的概率有多大*”。这需要给参数指定先验密度 $pi(theta)$。把第六章的似然 $L(theta;bold(x))$ 乘上先验，再对*参数*归一化，得到
$
  p(theta|bold(x)) =
  (L(theta;bold(x)) pi(theta))/
  (integral_Theta L(t;bold(x)) pi(t) dif t)
$
假设物理参数空间为 $Theta=[0,oo)$。给定先验与数据，$1-gamma$ 的 Bayes 可信上限 $theta_("up")$ 满足
$
  integral_0^(theta_("up")) p(t|bold(x)) dif t=1-gamma,
  quad
  (integral_(theta_("up"))^oo L(t;bold(x)) pi(t) dif t)/
  (integral_0^oo L(t;bold(x)) pi(t) dif t)=gamma
$
右式便于计算上限。分母是整个物理区的权重，分子是上限以外剩下的权重。

非负参数常有两种不同的尺度选择。*平坦先验*在 $theta>=0$ 上取 $pi(theta) prop 1$，给等长区间相同的权重。若希望所有相同倍数的区间有相同的先验权重，可考虑在 $ln(theta/theta_0)$ 上平坦，$theta_0>0$ 为参考量。这时
$
  dif ln(theta/theta_0)=(dif theta)/theta,
  quad pi(theta) prop 1/theta quad (theta>0)
$
于是 $[c,2c]$ 与 $[2c,4c]$ 的权重相同。两种先验在负半轴上均取零。

#note[
  在无界正半轴上，这两个先验本身都不可归一化。使用它们之前，须检查归一化积分是否有限且非零。若似然在零点连续且 $L(0)>0$，则 $L(theta)/theta$ 在原点附近的积分发散。下面的 Gauss 测量和有正本底的 Poisson 计数都属于这种情形。若要使用对数平坦先验，需给出有物理依据的尺度范围，并检查上限对截断位置的依赖。
]

=== Gauss 测量在物理边界处的后验

// 第27页。
设 $z=hat(theta)_("obs")$，测量标准差为已知的 $sigma$。固定读数后，似然关于 $theta$ 是以 $z$ 为中心的 Gauss 曲线。取非负半轴上的平坦先验，只保留 $theta>=0$ 的部分。记 $phi$、$Phi$ 分别为标准 Gauss 密度和累积分布函数，$overline(Phi)=1-Phi$，则
$
  integral_0^oo 1/sigma phi((t-z)/sigma) dif t
  =overline(Phi)(-z/sigma)=Phi(z/sigma)
$
所以后验密度和右尾条件为
$
  p(theta|z) & = (phi((theta-z)/sigma))/(sigma Phi(z/sigma)), quad theta>=0, \
       gamma & = (overline(Phi) ((theta_("up")-z)/sigma))/
               (overline(Phi) (-z/sigma))
$
特别地，$z=-2$、$sigma=1$ 时，原来那条曲线在物理区域内只剩 $overline(Phi)(2) approx 0.02275$ 的面积。要求这部分面积的 $5%$ 落在上限以外，解得
$
  theta_("up")=-2+Phi^(-1)(1-0.05 overline(Phi)(2)) approx 1.052
$
同一读数的经典 95% 上限落在物理区外，先把负读数改成零的规则则给出 $1.645$。这里的 $1.052$ 取决于选择的先验及物理边界。

#figure(
  image("pic/chap9/gauss-data-posterior.svg", width: 96%),
  caption: [左图固定 $theta=0$，在读数轴上算出 $z<=-2$ 的概率。右图固定 $z=-2$，在参数轴上归一化后验，绿色面积为 95%。两图的横轴和积分对象都变了。],
)

=== 有已知本底的 Poisson 计数

// 第28–30页。
用同样的计数模型 $N tilde "Poisson"(nu_s+nu_b)$，给定实际观测 $m=n_("obs")$ 后，似然为
$
  L(nu_s;m)=(nu_s+nu_b)^m e^(-(nu_s+nu_b))/(m!)
$
取 $nu_s>=0$ 上的平坦先验，则 $p(nu_s|m)=(L(nu_s;m))/(integral_0^oo L(v;m) dif v)$，其中分母为似然在整个物理区的积分。记信号的上限为 $s_("up")$。把积分变量换成总均值 $lambda=nu_s+nu_b$，得
$
  gamma =
  (integral_(nu_b+s_("up"))^oo lambda^m e^(-lambda) dif lambda)/
  (integral_(nu_b)^oo lambda^m e^(-lambda) dif lambda)
$
分部积分一次便可把幂次降低一阶。由 $I_0 (x)=e^(-x)$ 和
$
  I_m (x)=integral_x^oo lambda^m e^(-lambda) dif lambda
  =x^m e^(-x)+m I_(m-1)(x) quad (m>=1)
$
得到
$
  I_m (x)=m! e^(-x) sum_(j=0)^m x^j/(j!) = P_(x) (N<=m) m!
$
因此
$
  gamma & = (P_(nu_b+s_("up")) (N<=m))/(P_(nu_b) (N<=m)) \
        & = e^(-s_("up"))
          (sum_(j=0)^m (nu_b+s_("up"))^j/(j!))/(sum_(j=0)^m nu_b^j/(j!))
$
随 $s_("up")$ 从零增加到无穷大，分子积分严格递减到零，分母为正常数，比值从 1 降到 0。因此 $0<gamma<1$ 时有唯一正解，可用二分法求得。

#example(subname: [没有候选事例时，本底去了哪里])[
  取 $m=0$，似然为 $e^(-nu_s) e^(-nu_b)$。因子 $e^(-nu_b)$ 对所有信号假设都相同，归一化后消去，得到 $p(nu_s|0)=e^(-nu_s)$。即使 $nu_b=3$，90% 可信上限仍是 $-ln 0.10 approx 2.303$。经典方法要检验在各候选均值下出现零事例的绝对概率 $e^(-(nu_s+3))$，即使没有信号也只有约 $4.98%$，于是 90% 单边区间为空。
]

若 $nu_b=0$，分母概率为 1，平坦先验给出的上限对任意 $m$ 都与经典上限数值相同。两者的概率解释依旧不同。有正本底且 $m>0$ 时，$(nu_s+nu_b)^m$ 一般不能分成只依赖信号和只依赖本底的两个因子，本底仍会影响上限。

#figure(
  image("pic/chap9/bayes-vs-classical.png", width: 98%),
  caption: [固定观测计数从 0 到 6，比较不同本底期望下的 95% 上限。左图的经典上限随本底线性下降，右图的平坦先验 Bayes 上限保持为正。右图最下方的水平线对应零计数。],
)

== Feldman–Cousins 的统一构造

=== 似然比排序

// 第31–34页。
Neyman 构造需要为每个候选参数选择一个接受域。Feldman–Cousins 方法用似然比对可能的观测排序，并在拟合时把参数约束在物理范围。#footnote[Gary J. Feldman、Robert D. Cousins，#link("https://doi.org/10.1103/PhysRevD.57.3873")[Unified approach to the classical statistical analysis of small signals]，Phys. Rev. D 57, 3873 (1998)。计数例亦见 Yongsheng Zhu，p. 377。]

以本底 $nu_b$ 已知的 Poisson 计数为例。对于某个可能的整数观测 $n$，物理区间上的最佳信号期望是
$
  nu_("best")(n)=max(0, n-nu_b)
$
在候选 $nu_s$ 下，用该观测的概率与最佳值处的概率之比作为排序统计量
$
  R(n;nu_s)=(P_(nu_s+nu_b) (N=n))/(P_(nu_("best") (n)+nu_b) (N=n))
  =((nu_s+nu_b)/(nu_("best")(n)+nu_b))^n
  exp(nu_("best")(n)-nu_s)
$
遇到零均值与零计数，直接用概率的原定义取比。分母对每个 $n$ 都重新拟合一次。例如在本底为 3 时，零事例对任何物理信号都很罕见。此时要看的是候选信号与能最好解释零事例的信号相比，概率下降了多少。

每个 $nu_s$ 下按 $R$ 从大到小纳入观测，直到这些观测在候选模型下的概率之和达到 $1-gamma$。并列比值的处理须预先规定。最后把观测的 $n_("obs")$ 代入，以是否进入接受域反演信号区间。Poisson 的离散性使实际概率可超过名义水平。

#example(subname: [本底为3时的计数排序])[
  取候选信号 $nu_s=0.5$、已知本底 $nu_b=3$。表内 $p=P_(3.5) (N=n)$，$p_("best")$ 是物理范围内可达到的最大概率。按比值顺序纳入 $4,3,2,5,1,0$ 时，概率和为 $0.8576$，再纳入 6 后达到 $0.9347$。所以 90% 的接受域是 $0<=N<=6$。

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

  对照同一候选点的经典构造。因为 $P(N=0)=0.0302$、$P(N<=1)=0.1359$，90% 单边上限的接受域为 $N>=1$。等尾时再考察右尾，$P(N>=8)=0.0267$ 而 $P(N>=7)=0.0653$，故接受 $1<=N<=7$。这两个接受域的概率分别为 $0.9698$ 和 $0.9431$。

  若实际观测到 0 个事例，前两种经典尾部规则都排除 $nu_s=0.5$。似然比排序却保留它，因为相对于最佳信号 0，零计数的概率只下降到原来的 $e^(-0.5) approx 0.607$。要得到完整区间，须对所有候选 $nu_s$ 重复这一判断。
]

同一排序规则自然处理有显著过量和没有明显过量的结果。在图示的 90% Poisson 置信带中，低计数得到从0开始的上限区间，高计数得到两侧区间，且零计数也得到非空区间。在实际观测的最佳拟合点，$R=1$。若最高分的并列观测全部纳入，该点一定保留在反演所得的集合中。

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

// 第35页。
本底由辅助测量估得时，可将其作为干扰参数。设 $b'$ 为可能的真本底均值，辅助信息给出以 $nu_b$ 为中心、宽度为 $sigma_b$ 的 Gauss 形权重。为使 $b'$ 非负，对 Gauss 在 $[0,oo)$ 上截断并归一化，
$
  w_b (b')=
  (exp(-(b'-nu_b)^2/(2 sigma_b^2)))/
  (sqrt(2 pi) sigma_b Phi(nu_b/sigma_b)), quad b'>=0
$
以此加权各 Poisson 模型，所得混合计数概率为
$
  q_n (nu_s)=integral_0^oo P_(nu_s+b') (N=n) w_b (b') dif b'
$
若信号效率也有不确定度，把 $nu_s$ 解释为按名义效率得到的信号期望，并用 $eta$ 表示真实效率与名义效率之比。若效率与本底的权重独立，且效率的权重 $w_e$ 在其允许范围 $D_e$ 上归一化，则
$
  q_n (nu_s)=integral_0^oo integral_(D_e)
  P_(eta nu_s+b') (N=n) w_b (b') w_e (eta) dif eta dif b'
$
$w_e$ 可取以1为中心的截断 Gauss。若直接使用绝对效率，则其物理范围为 $[0,1]$。效率比的上界应由名义效率换算。有关联时使用归一化的联合权重。要看出这种加权对计数的影响，令 $Lambda=eta nu_s+b'$。给定 $Lambda$ 后，Poisson 计数的条件期望和条件方差都等于 $Lambda$。利用全方差公式，
$
  "Var"(N) & = E["Var"(N|Lambda)] + "Var"(E[N|Lambda]) \
           & = E[Lambda] + "Var"(Lambda)
$
第一项来自给定计数率下的 Poisson 涨落。第二项来自计数率本身的不确定度，在权重独立时为 $nu_s^2 "Var"(eta)+"Var"(b')$。例如信号接近零时，效率不确定度对计数方差的贡献也趋于零，本底不确定度却仍然存在。

由此得到的分布可用于排序或校准，但覆盖率对应选定的混合模型。若要求在每个固定干扰参数处都保证名义覆盖，要为该要求另行构造和验证，例如把辅助数据纳入联合实验模型。

== 从似然或最小二乘函数定区间

// 第36页。
对单参数，若对数似然在最佳值附近可写为二次型，
$
  ell(theta) = ell_("max")
  -(theta-hat(theta)_("obs"))^2/(2 hat(sigma)_(hat(theta))^2)
$
则在最佳值两侧各偏离 $z_(1-gamma/2)$ 个曲率标准差，对数似然下降 $z_(1-gamma/2)^2/2$。更一般地，定义
$
  q(theta)=2[ell_("max")-ell(theta)]
$
在模型可辨识、真参数在内部等正则条件下，样本量足够大时，Wilks 定理给出 $q(theta)$ 的近似 $chi_1^2$ 分布。以 $q(theta)<=z_(1-gamma/2)^2$ 取区域，允许因似然偏斜出现不对称端点。

对协方差固定的 Gauss 误差，最小二乘满足
$
  ell="const"-chi^2/2
$
相同规则对应
$
  chi^2(theta)-chi_("min")^2<=z_(1-gamma/2)^2
$
有干扰参数 $bold(eta)$ 时，对每个候选 $theta$ 都重新寻找最能解释数据的 $bold(eta)$，得到剖面对数似然
$
  ell_("p")(theta)=max_(bold(eta)) ell(theta, bold(eta)),
  quad q(theta)=2[ell_("max")-ell_("p")(theta)]
$
固定干扰参数会忽略它与 $theta$ 的相关性，得到的区间可能偏窄。

$68.27%$ 的单参数区间取 $Delta ell=1/2$ 或 $Delta chi^2=1$，其中 $Delta ell$ 表示从最大值向下的变化。若样本少、参数在边界、似然有多个极值或模型局部不可辨识，应使用抽样分布校准。按固定下降量得到的集合也可能有多个连通区间。

#note[
  第七章用 $chi^2_("min")$ 检查拟合优度，自由度来自独立残差数。这里用 $Delta chi^2$ 衡量固定某个参数后拟合变差了多少。即使拟合了许多数据点，只要增加一个独立限制，在上述条件下仍按一个自由度定阈值。
]

#figure(
  image("pic/chap9/likelihood-interval.png", width: 38%),
  caption: [寿命的对数似然下降 $1/2$，从图上读得 $hat(tau)_("obs") approx 0.85_(-0.30)^(+0.52)$。],
)

#example(subname: [指数寿命的两个区间])[
  为看清图中的不对称性，设完整记录了 $n=5$ 次独立衰变，样本均值 $t_0=0.85$。由第六章的指数似然，
  $
    q(tau)=2n [ln(tau/t_0)+t_0/tau-1]
  $
  数值解 $q(tau)=1$，得 $[0.561,1.378]$。若改用精确的抽样分布，第十章将证明 $2n overline(T)/tau$ 服从 $chi^2_(2n)$ 分布。两个尾部各取 $1-Phi(1)$，反演得
  $
    [ (2 n t_0)/(F_(2n)^(-1)(Phi(1))), (2 n t_0)/(F_(2n)^(-1)(1-Phi(1))) ]
    approx [0.593,1.496]
  $
  前者取同一条似然曲线上等高的两点，后者要求两种漏掉真值的概率相同。有限样本下，这两个条件通常会给出不同的端点。
]

== 多参数联合置信域

=== Gauss 椭球与分位点

// 第37–39页。
设有 $d$ 个待估参数，$hat(bold(theta))$ 的抽样分布是多元 Gauss，中心为真值 $bold(theta)$，协方差为已知且正定的 $U$。密度可以写成
$
  g(bold(u);bold(theta)) =
  1/((2 pi)^(d/2) sqrt(det U)) exp(-Q(bold(u),bold(theta))/2)
$
$
  Q(bold(u),bold(theta))
  =(bold(u)-bold(theta))^TT U^(-1) (bold(u)-bold(theta))
$
这里 $U$ 是协方差矩阵，$U^(-1)$ 是精度矩阵。沿着 $U$ 的第 $i$ 个主轴，若特征值为 $lambda_i$，则同一 $Q$ 的椭球半轴长为 $sqrt(Q lambda_i)$。误差大的方向允许更大的偏移。因为用 $U^(-1/2)$ 变换后分量成为独立标准 Gauss，$Q(hat(bold(theta)),bold(theta))$ 服从 $chi_d^2$。令 $f_d$ 为其密度，分位点 $Q_gamma$ 满足
$
  P_(bold(theta))(Q(hat(bold(theta)),bold(theta))<=Q_gamma)
  =integral_0^(Q_gamma) f_d (z) dif z=1-gamma
$
观察到 $hat(bold(theta))_("obs")$ 后，取 $Q(hat(bold(theta))_("obs"),bold(theta))<=Q_gamma$ 的参数集合。原分布在估计量空间以真值为中心，反演后的置信域在参数空间以实际估计值为中心。若只有局部 Gauss 近似，在正则情形下可用相应的似然比联合区域，阈值自由度取同时限制的参数个数。

#{
  set text(size: 10.5pt)
  grid(
    columns: (1fr, 1fr),
    gutter: 1.2em,
    table(
      columns: (1.12fr, 1fr, 1fr, 1fr, 1fr, 1fr),
      inset: (x: 1.5pt, y: 4pt),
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
    ),
    table(
      columns: (1.12fr, 1fr, 1fr, 1fr, 1fr, 1fr),
      inset: (x: 1.5pt, y: 4pt),
      align: center,
      stroke: none,
      table.hline(),
      table.header([$1-gamma$], [$d=1$], [$d=2$], [$d=3$], [$d=4$], [$d=5$]),
      table.hline(stroke: 0.4pt),
      [0.683], [1.00], [2.30], [3.53], [4.72], [5.89],
      [0.90], [2.71], [4.61], [6.25], [7.78], [9.24],
      [0.95], [3.84], [5.99], [7.81], [9.49], [11.07],
      [0.99], [6.63], [9.21], [11.34], [13.28], [15.09],
      table.hline(),
    ),
  )
}

左表给出固定 $Q_gamma$ 时的联合覆盖概率，右表给出固定置信水平时的分位点。沿着左表的第一行看，$Q<=1$ 在一维包含约 68.3% 的概率，到了二维只包含约 39.3%。若想在二维同时覆盖两个参数并保持 68.3% 的置信水平，需要把阈值提高到约 2.30。

二维的差别可以直接算出来。把坐标沿主轴旋转并除以各自的标准差后，$Q=r^2$，联合密度只依赖半径 $r$。半径相差 $dif r$ 的圆环面积为 $2pi r dif r$，因此
$
  P(Q<=q)=integral_0^(sqrt(q)) 1/(2pi) e^(-r^2/2) 2pi r dif r=1-e^(-q/2)
$
多出一个可以涨落的方向，同样半径包围的概率便改变了。

#figure(
  image("pic/chap9/joint-coverage.svg", width: 95%),
  caption: [左图为相关系数 0.7 的二维 Gauss 分布，$z_1,z_2$ 是分别用各自标准差量度的偏差。右图把阈值 $q$ 换算成联合覆盖率。],
)

固定一个参数、允许另一个自由拟合时，只要求区间覆盖前者。此时 $Q<=1$ 的椭圆在该坐标轴上的投影就给出约 68.3% 的单参数区间。若把 68.3% 的联合椭圆投影到同一坐标轴上，半宽会增至约 $sqrt(2.30) approx 1.52$ 个标准差。

=== 非线性参数与物理边界

// 第40页。
两味中微子的振荡转变概率为 $P(nu_mu arrow nu_tau)=sin^2(2 theta) sin^2(1.27 Delta m^2 L/E_nu)$。相位采用 $Delta m^2$ 以 $"eV"^2$ 计、基线 $L$ 以 km 计、能量 $E_nu$ 以 GeV 计的单位约定。

令 $A=sin^2(2 theta)$，$psi=1.27 Delta m^2 L/E_nu$。当所有事例均满足 $abs(psi) ≪ 1$ 时，转变概率近似 $A psi^2$，实验主要限制乘积 $A (Delta m^2)^2$。减小振幅可以由增大质量平方差部分补偿。反之，当振荡快到能量分辨率已无法分辨波峰和波谷时，平均后的 $sin^2 psi$ 接近 $1/2$，对频率的灵敏度又会下降。这两种极限都使参数约束偏离简单的椭圆。

同时拟合 $sin^2(2 theta)$ 与 $Delta m^2$ 时，有 $0<=sin^2(2 theta)<=1$ 的边界，且振荡相位随质量平方差周期变化。在振幅趋零时，不同质量平方差的模型甚至难以区分。此时可对每个参数点生成模拟实验，用约束最佳拟合的似然比定接受域，再反演出区域。该点的阈值由模拟分位点给出。#footnote[中微子例见 Gary J. Feldman、Robert D. Cousins，#link("https://arxiv.org/abs/physics/9711021")[Phys. Rev. D 57, 3873 (1998)]。]

#figure(
  image("pic/chap9/oscillation-region.png", width: 41%),
  caption: [两味振荡玩具模型的90%联合区间。横轴为混合振幅 $sin^2(2 theta)$，纵轴为 $Delta m^2$。边界与非线性使轮廓明显偏离二次型椭圆。],
)

== 预期上限与重复实验散布

// 第41页。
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

读上图中 ATLAS 的结果时，先固定横轴上的一个质量 $m_a$，再沿竖直方向比较各条曲线。在 $m_a$ 约为 $52 thin "GeV"$ 处，实际的上限比仅本底假设下的中位上限高，表示这一点的排除能力弱于预期。色带是在各个质量点分别计算的。扫描多个质量时，曲线在某处越过色带的概率还取决于相邻质量点的相关性，不能由该处的颜色直接换算出全局显著性。

== 本章小结

// 第42–43页。
读一个测量结果，先辨认误差所描述的量。标准误差描述估计量在重复实验中的宽度，协方差还保留不同估计量如何共同涨落。已知宽度的无偏 Gauss 测量中，左右各一个标准差恰好给出约 68.3% 的中心区间。对无本底的 Poisson 计数，即使观测为零，95% 单边上限也约为 3 个期望事例。

要保证覆盖率，就为每个候选真值规定数据接受域，再反演每个检验。有物理边界时，经典尾部反演可能得到空集，Feldman–Cousins 用同一套排序处理上限和双侧区间。要描述给定数据后的参数概率，则需说明先验。使用 $Delta ell=1/2$ 定单参数区间时，还须判断大样本近似是否可靠。

到这里还有一个计算问题。知道单次衰变的密度 $f$，怎样求五次寿命平均值的精确抽样密度 $g_5$？下一章利用特征函数把独立随机量的求和化成乘法。
