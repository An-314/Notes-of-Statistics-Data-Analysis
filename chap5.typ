#import "@preview/scripst:1.1.2": *

// 对照资料：第5讲-参数估计的一般概念，共18页。
#pagebreak(weak: true)

= 参数估计的一般概念

第四章给定模型，研究观测结果有多反常。本章给定一批观测，研究怎样估计模型里未知的量，以及这个估计在重复实验中有多稳定。寿命、质量和分辨率都是这个问题的例子。

推理从一次数据开始。用规则 $t_n$ 把整批数据变成一个数，就得到估计值。固定真参数与样本量 $n$，重新抽取许多批数据，每批都按同一规则计算，便得到估计量的*抽样分布*。抽样分布的中心和宽度决定偏倚和统计误差。最后把这套方法用于均值、方差、协方差和相关系数。

#table(
  columns: (1fr, 2.5fr),
  stroke: none,
  inset: 5pt,
  table.hline(stroke: 0.7pt),
  table.header([*符号*], [*含义*]),
  table.hline(stroke: 0.4pt),
  [$theta, Theta$], [模型的固定未知参数及其取值范围],
  [$X_i, x_i, n$], [第 $i$ 个随机观测、它的实际读数、每批样本的观测数],
  [$bold(X), bold(x)_("obs")$], [随机样本与实际观测到的整批数据],
  [$hat(theta)_n, hat(theta)_("obs")$], [估计量与它在实际数据上算出的值],
  [$P_theta, E_theta, "Var"_theta$], [在真参数固定为 $theta$ 的模型下计算概率、期望和方差],
  [$sigma_T, hat(sigma)_T$], [任意统计量 $T$ 的抽样标准差及其样本估计],
  table.hline(stroke: 0.7pt),
)

== 从数据到参数

=== 参数、样本与估计量

// 对照第3—4页。
模型中的参数表征概率分布。例如，若衰变时间 $X$ 的密度为
$
  f(x;theta)=1/theta exp(-x/theta), quad x>=0, quad theta>0
$
则 $theta$ 是平均寿命，$x$ 是某次衰变时间的可能值。实际探测器会读到一个衰变时间 $x_i$。估计平均寿命需要对一批这样的读数使用某条计算规则。

设独立、同分布地测量 $n$ 次。抽样前用 $bold(X)=(X_1,dots,X_n)$ 表示随机样本，抽样后用 $bold(x)_("obs")=(x_1,dots,x_n)$ 表示实际数据。一般用 $bold(x)$ 表示一组可能的数据。参数估计包含构造规则、评价其表现和择优三个问题。

#pagebreak(weak: true)

#definition(subname: [估计量与估计值])[
  用数据估计 $theta$ 的计算规则记为 $t_n$。它只使用观测数据及已知量。对随机样本应用此规则，得到*估计量*（estimator）
  $
    hat(theta)_n=t_n (bold(X))
  $
  代入实际观测数据，得到*估计值*（estimate）
  $
    hat(theta)_("obs")=t_n (bold(x)_("obs"))
  $
  下文固定样本量时，$hat(theta)$ 可省略下标 $n$。
]

#example(subname: [以平均衰变时间估计寿命])[
  对上述模型，可取 $t_n (bold(x))=sum_(i=1)^n x_i/n$。估计量 $hat(theta)_n=overline(X)$ 是随机的样本均值。一次实验得到的估计值 $hat(theta)_("obs")=overline(x)$ 是这批衰变时间的平均值。判断这种规则的表现，需要看固定条件下重复抽样得到的各个均值。
]

=== 估计量的抽样分布

// 对照第5、8页。
固定真参数 $theta$ 和样本容量 $n$，重复整个实验会得到不同的 $hat(theta)$。若它是连续变量，用 $g_n (u;theta)$ 表示其*抽样分布*的密度，$u$ 是估计量的一个可能取值。$f(x;theta)$ 描述一个读数怎样涨落，$g_n (u;theta)$ 描述一批读数经过规则 $t_n$ 后得到的结果怎样涨落。

#definition(subname: [偏倚与统计不确定度])[
  *偏倚*（bias）是重复实验的平均估计与固定真值的差
  $
    b(theta,n)=E_theta [hat(theta)]-theta
  $
  *方差*和*标准差*描述抽样分布围绕其中心的宽度
  $
    "Var"_theta [hat(theta)]
    =E_theta [(hat(theta)-E_theta [hat(theta)])^2], quad
    sigma_(hat(theta))=sqrt("Var"_theta [hat(theta)])
  $
  这里的抽样标准差也称为估计量的标准误差。$hat(sigma)_(hat(theta))$ 表示用实际样本估计出来的标准误差。
]

#figure(
  image("pic/chap5/bias-variance.svg", width: 90%),
  caption: [三种估计量的抽样分布，横轴是估计量的可能取值 $u$，真值取 $theta=0$。中心相对真值的偏移是偏倚，宽度是统计散布。窄但偏移的分布可给出稳定而长期偏高或偏低的结果。],
)

$E_theta$ 是在模型规定的所有可能数据上取概率加权平均。随着重复次数增加，估计值的平均接近 $E_theta [hat(theta)]$。实际只掌握一批数据时，可以用估计值代入误差公式，或者在候选参数下重复模拟整批数据。

#note[
  估计量偏倚来自计算规则在指定模型下的长期偏移，例如用同一批数据确定均值后再除以 $n$ 估计方差。仪器刻度、效率和本底模型的不确定度来自相应测量或模型输入。评价估计量的偏倚与估计实验的系统不确定度是两项计算。
]

== 怎样评价估计量

=== 相合性与无偏性

// 对照第6—8页。
#definition(subname: [一致性])[
  若估计量序列 $hat(theta)_n$ 随着 $n$ 增大依概率收敛到真值，即
  $
    forall epsilon>0, quad
    lim_(n->oo) P_theta (abs(hat(theta)_n-theta)>epsilon)=0
  $
  则称其*相合*（consistent），也称一致。简记为 $hat(theta)_n arrow^P theta$。
]

相合性考察增大每批样本后，估计值跑到预定容许偏差 $epsilon$ 之外的概率。对任意有限的 $n$，单次估计仍可能出现较大的偏差。

#definition(subname: [无偏性])[
  在给定样本容量 $n$ 下，若对每个 $theta in Theta$ 都有
  $
    E_theta [hat(theta)_n]=theta
  $
  则称该估计量在这个样本容量下*无偏*，即 $b(theta,n)=0$。
]

#example(subname: [无偏与相合不能互相替代])[
  设 $X_i$ 独立同分布，总体均值为 $mu$，方差为有限的 $sigma^2>0$。规则 $hat(mu)_n=X_1$ 对任意 $n$ 都无偏，但每次只看第一个观测，所以相同的涨落一直存在。规则 $hat(mu)_n=overline(X)+c/n$ 在与 $mu$ 同量纲的已知非零常数 $c$ 时有有限样本偏倚，随 $n$ 增大，$c/n->0$ 且 $overline(X) arrow^P mu$，所以它相合。
]

#definition(subname: [有效性])[
  固定 $n$，若一个无偏估计量在每个参数值处的方差都不大于同一比较类中其他无偏估计量，就具有*一致最小方差*性质。本章在无偏估计量的比较中使用有效性这一说法。
]

若偏倚和方差随 $n$ 增大都趋于零，则估计量相合。由下节的均方误差分解及 Markov 不等式，误差超过 $epsilon$ 的概率满足
$
  P_theta (abs(hat(theta)_n-theta)>epsilon)
  <= ("Var"_theta [hat(theta)_n]+b(theta,n)^2)/epsilon^2
$
右侧趋于零。这是判断相合性的一个充分条件。仅有相合性时，矩的收敛还需要其他条件。许多正则估计方法满足
$
  sigma_(hat(theta)_n)=O(n^(-1/2)), quad b(theta,n)=O(n^(-1))
$
这里 $O(n^(-a))$ 表示该量的绝对值在充分大的 $n$ 下至多为常数乘 $n^(-a)$。在这样的条件下，统计散布的尺度通常是 $1/sqrt(n)$，偏倚可以更快减小。

=== 均方误差与偏倚、方差的折中

// 对照第9—10页。
#definition(subname: [均方误差])[
  *均方误差*（mean square error，MSE）为 $"MSE"_theta (hat(theta))=E_theta [(hat(theta)-theta)^2]$，即估计值相对真值的平方误差在重复实验中的平均。
]

#theorem(subname: [均方误差的分解])[
  $
    "MSE"_theta (hat(theta))="Var"_theta [hat(theta)]+b(theta,n)^2
  $
]
#proof[
  记抽样分布的中心为 $a_theta=E_theta [hat(theta)]$。在误差中加减 $a_theta$，有
  $
    E_theta [(hat(theta)-theta)^2] & = E_theta [((hat(theta)-a_theta)+(a_theta-theta))^2] \
                                   & = E_theta [(hat(theta)-a_theta)^2]
                                     +2(a_theta-theta)E_theta [hat(theta)-a_theta]
                                     +(a_theta-theta)^2 \
                                   & = "Var"_theta [hat(theta)]+b(theta,n)^2
  $
  中间交叉项为零，因为 $E_theta [hat(theta)-a_theta]=0$。
]

无偏时，MSE 等于方差。允许有偏时，小幅的中心偏移有时能换来更窄的抽样分布。若评价标准是平方误差，应比较二者的 MSE。

=== 有效性的比较范围

// 对照第6、10页。
比较方差时必须说明约束条件。固定常数的方差为零，但在大部分参数值处都有偏倚。有限样本中可以在无偏估计量之间比较。若关心大样本表现，则需要在满足相应正则条件、具有可比较渐近方差的相合估计量中比较。例如当两种估计量的方差均有正的 $1/n$ 首项系数时，
$
  lim_(n->oo) ("Var"_theta [hat(theta)_n])/("Var"_theta [tilde(theta)_n])<=1
$
表示在该参数点，$hat(theta)_n$ 的渐近方差不大于另一估计量 $tilde(theta)_n$ 的渐近方差。对整个指定比较类都达到最小渐近方差，才称为渐近有效。第六章还会用信息不等式给出方差下界，达到这一界是有效性的一个具体标准。
== 样本均值及其不确定度

=== 不预先指定分布形状的矩估计

// 对照第11页。
均值、方差等量是总体分布的属性。即使不知道总体密度的具体函数形式，也可以用样本计算它们的估计值。记 $X$ 为代表一次观测的随机变量。以下假设各次观测 $X_i$ 与 $X$ 同分布、彼此独立，并且所用的总体矩存在。

$f$ 是单次观测的密度，$f_("sample")$ 是整批样本的联合密度，独立性使它分解为
$
  f_("sample") (bold(x))=product_(i=1)^n f(x_i)
$
这个乘积把“$n$ 次独立测量”与“$n$ 维随机样本的一次实现”联系起来。

=== 样本均值的期望和方差

// 对照第12—13页。
#definition(subname: [样本均值])[
  对总体均值 $mu=E[X]$ 和总体方差 $sigma^2="Var"[X]$，定义样本均值及其观测值
  $
    hat(mu)=overline(X)=1/n sum_(i=1)^n X_i,
    quad overline(x)=1/n sum_(i=1)^n x_i
  $
  一批有 $n$ 个独立同分布的观测时，
  $
    E[overline(X)]=mu, quad "Var"[overline(X)]=sigma^2/n
  $
]

期望的线性性给出
$
  E[overline(X)]=1/n sum_(i=1)^n E[X_i]=mu
$
所以样本均值无偏。对 $i!=j$，由独立性得 $E[X_i X_j]=mu^2$，同一观测的二阶矩为 $E[X_i^2]=mu^2+sigma^2$，因此
$
  "Var"[overline(X)] & =E[overline(X)^2]-mu^2 \
                     & =1/n^2 sum_(i,j=1)^n E[X_i X_j]-mu^2 \
                     & =((n^2-n)mu^2+n(mu^2+sigma^2))/n^2-mu^2 \
                     & =sigma^2/n
$
也可直接利用独立观测的方差相加。求和将方差乘以 $n$，再除以 $n$ 取均值时，方差除以 $n^2$，因此
$
  sigma_(overline(X))=sigma/sqrt(n)
$
这里有两个不同的宽度。$sigma$ 是单次观测围绕 $mu$ 的散布，$sigma_(overline(X))$ 是一批 $n$ 个观测的均值围绕 $mu$ 的散布。每批样本量变成四倍时，独立统计涨落所致的均值标准误差减半。

#theorem(subname: [弱大数定理的有限方差形式])[
  若 $X_i$ 独立同分布，且具有有限均值 $mu$ 和有限方差 $sigma^2$，则
  $
    forall epsilon>0, quad
    P(abs(overline(X)-mu)>=epsilon)
    <=sigma^2/(n epsilon^2) arrow 0
  $
  因而样本均值是 $mu$ 的相合估计量。
]
#proof[
  对 $overline(X)$ 应用 Chebyshev 不等式，再代入 $E[overline(X)]=mu$ 和 $"Var"[overline(X)]=sigma^2/n$，即得结论。
  #theorem(subname: [Chebyshev不等式])[
    对任意具有有限方差的随机变量 $W$，有
    $
      forall epsilon>0, quad
      P(abs(W-E[W])>=epsilon)<="Var"[W]/epsilon^2
    $
  ]
]

弱大数定理说明均值集中到哪里。中心极限定理说明把缩窄后的分布重新标准化后，会得到怎样的形状。在上述条件下，若 $sigma^2>0$，
$
  (sqrt(n)(overline(X)-mu))/sigma arrow^d "Gauss"(0,1)
$
其中 $arrow^d$ 表示依分布收敛，Gauss 分布的两个参数分别是均值和方差。所以大样本时可以用 $"Gauss"(mu,sigma^2/n)$ 近似 $overline(X)$ 的抽样分布。

#note[
  若观测之间相关，均值的方差应由所有成对协方差求出
  $
    "Var"[overline(X)]=1/n^2 sum_(i,j=1)^n "Cov"(X_i,X_j)
  $
  其中 $"Cov"(X_i,X_i)="Var"[X_i]$。正的共同涨落会使均值误差大于独立抽样的计算值。若每次都共享同一个刻度偏移，简单增加事例数也不会平均掉它。
]

=== 单次分辨率与均值精度

// 对照第14—15页。
#example(subname: [$J"/"psi$质量的测量精度])[
  Samuel C. C. Ting及合作者发现 $J"/"psi$ 的实验可用于区分两种宽度。设有25个独立的 $J"/"psi arrow e^+ e^-$ 事例，平均质量约为 $3100 "MeV"$。若事例间的质量散布主要来自仪器 1% 的相对质量分辨率，记单个事例的质量读数为 $M$，得
  $
    sigma_M=3100 times 1%=31 "MeV", quad
    sigma_(overline(M))=31/sqrt(25)=6.2 "MeV"
  $
  报告平均质量时可写约 $(3100 plus.minus 6)"MeV"$，其中误差来自有限事例的随机涨落。31 MeV 是单事例的质量分辨率。共同的质量刻度不确定度需要另行传播。
]

#figure(
  image("pic/chap5/jpsi-spectrum.png", width: 33%),
  caption: [发现 $J "/" psi$ 时的质量谱示例，Phys. Rev. Lett. 33, 1404 (1974)。计算平均质量的统计误差时使用上例给定的25个独立事例。],
)

#example(subname: [指数寿命样本与重复实验])[
  沿用开头的指数分布，真实平均寿命 $mu=theta=1$，以下所有时间使用同一单位。单次实验抽取 $n=100$ 个衰变时间。某次观测得到 $hat(mu)_("obs")=overline(x)=1.073$。偏倚要用同一规则的抽样期望来判断。

  将整个实验独立重复 $10^4$ 次，每次仍用100个事例。把各批的样本均值填入直方图，得到模拟均值约0.9981、模拟标准差约0.0995。指数分布的总体标准差为 $sigma=mu=1$，所以理论抽样标准差为 $sigma_(overline(X))=1/sqrt(100)=0.1$。两种宽度的比较检验了模拟是否复现均值的统计涨落。
]

#figure(
  block(width: 91%, grid(
    columns: (1fr, 1fr),
    gutter: 1em,
    image("pic/chap5/exponential-sample.png", width: 100%), image("pic/chap5/exponential-means.png", width: 100%),
  )),
  caption: [左为一批衰变时间 $x_i$，右为多批实验得到的样本均值。右图横轴标为 $hat(mu)$，即正文中 $overline(X)$ 的可能取值。0.9981 与真值1之间的差受有限模拟次数影响，理论上的无偏性由 $E[overline(X)]=mu$ 给出。],
)
== 样本方差及其不确定度

=== 均值未知时的方差估计

// 对照第16页。
设 $X_1,dots,X_n$ 独立同分布，总体均值为 $mu$、方差为 $sigma^2$。当均值也未知时，先用 $overline(X)$ 估计均值，再计算残差平方和
$
  Q_("res")=sum_(i=1)^n (X_i-overline(X))^2.
$
将 $X_i-overline(X)=(X_i-mu)-(overline(X)-mu)$ 展开，并利用 $sum_i (X_i-mu)=n(overline(X)-mu)$，得到
$
  Q_("res")=sum_(i=1)^n (X_i-mu)^2-n(overline(X)-mu)^2.
$
取期望后，由 $"Var"[overline(X)]=sigma^2/n$ 可得
$
  E[Q_("res")]=n sigma^2-n "Var"[overline(X)]=(n-1)sigma^2.
$
因此直接用 $Q_("res")/n$ 估计总体方差，会平均低估 $sigma^2/n$。这里的 $Q_("res")$ 与 $X^2$ 同量纲；除以 $sigma^2$ 后才是无量纲的统计量。

#pagebreak(weak: true)

#definition(subname: [无偏样本方差])[
  对 $n>=2$，
  $
    S^2=1/(n-1) sum_(i=1)^n (X_i-overline(X))^2,
    quad E[S^2]=sigma^2.
  $
  代入实际数据，得到观测值
  $
    s^2=1/(n-1) sum_(i=1)^n (x_i-overline(x))^2
    =n/(n-1)(overline(x^2)-overline(x)^2),
  $
  其中 $overline(x^2)=1/n sum_i x_i^2$。$S^2$ 是随重复抽样变化的随机变量，$s^2$ 是这次数据计算出的数值。
]

分母的 $n-1$ 称为*Bessel校正*。残差满足 $sum_i (X_i-overline(X))=0$。一旦给出其中 $n-1$ 个残差，最后一个就被确定，这给出自由度减少1的直观。上面的期望计算证明了无偏性，条件是独立同分布和有限方差。

总体方差未知时，用同一批数据估计均值的标准误差，可取
$
  hat(sigma)_(overline(X))=s/sqrt(n).
$
样本标准差 $S=sqrt(S^2)$ 的观测值是 $s=sqrt(s^2)$，用来估计 $sigma$。开平方一般会引入偏倚。

=== 均值预先已知时的方差估计

若总体均值 $mu$ 确实由实验外部预先给定，就不必用这批样本估计它。对 $n>=1$，定义
$
  S_mu^2=1/n sum_(i=1)^n (X_i-mu)^2,
  quad s_mu^2=1/n sum_(i=1)^n (x_i-mu)^2.
$
每一项的期望都是 $sigma^2$，所以 $E[S_mu^2]=sigma^2$，此时分母用 $n$。对具体数据有恒等式
$
  s_mu^2=overline(x^2)-2mu overline(x)+mu^2
  =((n-1)/n)s^2+(overline(x)-mu)^2.
$
与未知均值的情形相比，这里利用了额外已知的信息，没有从同一批数据中估计并扣除均值。

#note[
  对一批实际数据，$s_mu^2$ 的展开式包含 $-2mu overline(x)$。另一种估计规则 $overline(X^2)-mu^2$ 在 $mu$ 确实已知时也有期望 $sigma^2$，但所得数值可能为负。

  若用于中心化的数只是待检验假设给出的 $mu_0$，真实均值仍为 $mu$，则平方残差平均的期望为 $sigma^2+(mu-mu_0)^2$。只有 $mu_0=mu$ 时，它才对总体方差无偏。
]

=== 样本方差的方差与中心矩

用一批数据标定探测器分辨率时，换一批同样大小的数据就会得到另一条谱宽。若每批都计算一次 $s^2$，这些数值在重复抽样间的方差就是 $"Var"[S^2]$。$sigma^2$ 的单位是观测量单位的平方，$"Var"[S^2]$ 则是四次方。取平方根后，$sigma_(S^2)$ 才能作为 $s^2$ 的统计误差尺度。

设总体第四阶中心矩有限。以 $k$ 表示矩的阶数，记
$
  mu_k=E[(X-mu)^k], quad mu_2=sigma^2.
$
#theorem(subname: [样本方差的统计散布])[
  对独立同分布样本、$n>=2$，有精确关系
  $
    "Var"[S^2]=(1/n) (mu_4-(n-3)/(n-1)mu_2^2).
  $
]
#proof[
  令 $Z_i=X_i-mu$，$A=sum_i Z_i^2$、$B=sum_i Z_i$，则 $Q_("res")=A-B^2/n$。利用独立性及 $E[Z_i]=0$，可得
  $
      E[A^2] & =n mu_4+n(n-1)mu_2^2, \
    E[A B^2] & =E[A^2], \
      E[B^4] & =n mu_4+3n(n-1)mu_2^2.
  $
  因此
  $
    E[Q_("res")^2]=E[A^2]-2/n E[A B^2]+1/n^2 E[B^4].
  $
  再代入 $S^2=Q_("res")/(n-1)$、$E[S^2]=mu_2$，从 $"Var"[S^2]=E[(S^2)^2]-mu_2^2$ 得到结论。
]

式中的 $mu_4$ 表明方差估计对尾部敏感。少量远离均值的观测在四次方中被显著放大；即使总体方差相同，尾部较重的分布也可能给出更不稳定的样本方差。仅有有限二阶矩，不足以保证 $"Var"[S^2]$ 有限。

对Gauss总体，$mu_4=3sigma^4$，于是
$
  "Var"[S^2]=2sigma^4/(n-1), quad
  sigma_(S^2)/sigma^2=sqrt(2/(n-1)).
$
在 Gauss 模型下，有精确分布 $((n-1)S^2)/sigma^2 tilde chi^2_(n-1)$。

以 $J"/"psi$ 质量例子为例。若单事例质量响应近似 Gauss，且用这25个事例同时估计均值和方差，则 $s^2$ 在重复标定中的相对标准差为 $sqrt(2/24) approx 28.9%$。同一批数据估计平均质量的标准误差为 $sigma/5$。

若均值真正已知，$S_mu^2$ 是独立变量 $(X_i-mu)^2$ 的平均，故
$
  "Var"[S_mu^2]=(mu_4-sigma^4)/n.
$
Gauss情形为 $2sigma^4/n$。已知均值提供的信息，在这里减小了方差估计的统计散布。

总体中心矩 $mu_k$ 衡量总体中距均值的 $k$ 次幂的平均。总体未知时，用样本均值作为中心，再在这批数据上做平均，得到*经验中心矩*及其观测值
$
  M_k=1/n sum_(i=1)^n (X_i-overline(X))^k, quad
  m_k=1/n sum_(i=1)^n (x_i-overline(x))^k.
$
特别地，$m_2=((n-1)/n)s^2$，而 $m_4$ 是这批数据给出的四阶中心矩估计。为什么能这样替代，可从大数定律理解。若 $E[abs(X)^k]<oo$，对 $j=1,dots,k$，样本原点矩 $n^(-1)sum_i X_i^j$ 依概率收敛到 $E[X^j]$，而 $overline(X)$ 收敛到 $mu$。将中心幂展开后，由连续映射得到 $M_k arrow^P mu_k$。用 $overline(x^j)=1/n sum_i x_i^j$ 写出四阶矩的例子
$
  m_4=overline(x^4)-4overline(x)overline(x^3)
  +6overline(x)^2overline(x^2)-3overline(x)^4.
$
将总体矩换成这些样本量，便得到可计算的误差估计
$
  hat(sigma)_(S^2)=sqrt(1/n (m_4-(n-3)/(n-1)(s^2)^2)).
$
当要报告分辨率平方的统计误差，而总体形状未指定时，可用这条代入公式。小样本中的 $m_4$ 对尾部观测敏感，误差估计也可能随样本明显变化。若 Gauss 模型适用，可直接用 $hat(sigma)_(S^2)=s^2 sqrt(2/(n-1))$。

带 $n-1$ 分母的形式可写为 $tilde(M)_k=n/(n-1)M_k$，其观测值为 $tilde(m)_k=n/(n-1)m_k$。当 $k=2$ 时正好得到 $S^2$ 与 $s^2$；一般高阶中心矩的有限样本无偏校正还需要其他项，不能把Bessel校正推广成任意中心矩的统一无偏公式。两种中心矩写法在适当矩存在时，都可作为相合估计。

== 样本协方差与相关系数

=== 成对观测的协方差

// 对照第17页。
设每次观测同时记录两个量 $(X_i,Y_i)$，各对独立同分布，同一对内可以相关。设 $X,Y$ 都有有限二阶矩，总体均值分别为 $mu_X=E[X]$、$mu_Y=E[Y]$，总体标准差分别为 $sigma_X$、$sigma_Y$。总体协方差记为
$
  C_(X Y)="Cov"(X,Y)=E[(X-mu_X)(Y-mu_Y)].
$
#definition(subname: [无偏样本协方差])[
  对 $n>=2$，使用各自的样本均值，定义
  $
    S_(X Y)=1/(n-1) sum_(i=1)^n (X_i-overline(X))(Y_i-overline(Y)).
  $
  对一批实际数据，计算得到
  $
    s_(x y)=1/(n-1) sum_(i=1)^n (x_i-overline(x))(y_i-overline(y))
    =n/(n-1)(overline(x y)-overline(x)overline(y)),
  $
  其中 $overline(x y)=1/n sum_i x_i y_i$。
]

与方差的推导类似，
$
  sum_i (X_i-overline(X))(Y_i-overline(Y)) & =sum_i (X_i-mu_X)(Y_i-mu_Y) \
                                           & quad-n(overline(X)-mu_X)(overline(Y)-mu_Y).
$
由于 $"Cov"(overline(X),overline(Y))=C_(X Y)/n$，右侧取期望得到 $(n-1)C_(X Y)$，故 $E[S_(X Y)]=C_(X Y)$。这里同样只要求有关二阶矩存在，不要求联合Gauss分布。

计算时需要保留每次观测的配对关系。打乱 $y_i$ 与 $x_i$ 的配对，就改变了要估计的联合分布。

=== 相关系数的估计及其偏倚

总体相关系数为 $rho=C_(X Y)/(sigma_X sigma_Y)$，其中 $sigma_X,sigma_Y>0$。用 $S_X^2,S_Y^2$ 表示两个变量各自的无偏样本方差，$S_X=sqrt(S_X^2)$、$S_Y=sqrt(S_Y^2)$ 是随机的样本标准差；其观测值分别为 $s_x,s_y$。

Pearson样本相关系数及其观测值为
$
  R=S_(X Y)/(S_X S_Y), quad
  r=s_(x y)/(s_x s_y).
$
代入样本方差与协方差，公共的 $n-1$ 因子相消，得到
$
  r & =(sum_(i=1)^n (x_i-overline(x))(y_i-overline(y)))/
      sqrt((sum_(i=1)^n (x_i-overline(x))^2)(sum_(k=1)^n (y_k-overline(y))^2)) \
    & =(overline(x y)-overline(x)overline(y))/
      sqrt((overline(x^2)-overline(x)^2)(overline(y^2)-overline(y)^2)).
$
两个样本方差都非零时，Cauchy–Schwarz不等式保证 $-1<=r<=1$；若某个变量在样本中为常数，则分母为零，相关系数没有定义。

样本方差和协方差各自无偏，但 $R$ 还涉及开方和除法。先计算每批数据的相关系数再取期望，通常会得到与 $rho$ 略有差别的结果。对非退化的*联合二元Gauss总体*，在大样本、固定 $abs(rho)<1$ 时，
$
      E[R] & =rho-(rho(1-rho^2))/(2n)+O(n^(-2)), \
  "Var"[R] & =(1/n) (1-rho^2)^2+O(n^(-2)).
$
偏倚的一阶项与 $rho$ 符号相反，且随 $n$ 增大消失，因此重复实验的平均相关系数会略向零收缩。实际可用
$
  sigma_R approx (1-rho^2)/sqrt(n), quad
  hat(sigma)_R approx (1-r^2)/sqrt(n)
$
分别表示理论标准差的近似及其代入估计。

#note[
  上述展开要求联合二元Gauss分布，而不只是两个边缘分布分别为Gauss。一般总体中，$R$ 的抽样分布可很复杂，其误差取决于更高阶联合矩；小样本或 $abs(rho)$ 接近1时，也不能仅用这一阶展开就把 $R$ 当成无界Gauss变量。
]
== 本章小结

// 对照第18页。
估计值来自一批数据。固定样本量，偏倚是重复实验的平均估计与真值之差，标准误差是估计值的散布，两者通过 $"MSE"="Var"+b^2$ 联系起来。样本量增大时，相合性要求估计集中到真值附近。

独立样本均值的标准误差是 $sigma/sqrt(n)$，可用 $s/sqrt(n)$ 估计。用同一批数据定中心时，无偏方差和协方差用 $n-1$ 作分母。均值准确给定时，平方残差平均用 $n$。方差估计的精度可用第四阶中心矩计算。样本相关系数是方差与协方差的非线性组合，通常有有限样本偏倚。第六章将用具体的概率模型构造估计量。
