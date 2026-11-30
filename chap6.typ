#import "@preview/scripst:1.1.2": *

// 来源：第6讲-极大似然法，2026-11-01版，共51页；末页手写推导亦纳入。
#pagebreak(weak: true)

= 极大似然法

参数估计把数据所包含的信息转化为参数的取值和不确定度。前面可以不指定完整分布，只用样本均值、方差和相关系数描述数据；现在进一步假设分布的函数形式已知，未知的是其中的参数。*极大似然法*利用整个概率模型，寻找使已观测数据最有可能出现的参数。

本章始终区分三件事：模型参数 $theta$、由随机样本计算的估计量 $hat(theta)$，以及一次实验得到的估计值 $hat(theta)_("obs")$。拟合给出一个最佳值，并不自动回答模型是否正确；误差估计与拟合优度仍须分别研究。

== 从概率模型到似然函数

=== 数据、参数与估计量

// 来源：第3—6页。
设独立同分布的样本为 $bold(X)=(X_1,dots,X_n)$，单次观测服从归一化密度 $f(x;bold(theta))$，其中 $bold(theta)=(theta_1,dots,theta_m)$。参数拟合就是根据观测 $bold(x)$ 确定 $bold(theta)$。

统计量是只依赖样本及已知量的函数；用来估计参数或分布属性的统计量称为估计量。重复相同实验，样本改变，估计量也随之改变，其抽样分布记为 $g(hat(theta);theta)$。例如
$
  E_theta [hat(theta)]
  =integral hat(theta)g(hat(theta);theta)dif hat(theta)
  =integral hat(theta)(bold(x))
  product_(i=1)^n f(x_i;theta)dif x_1 dots dif x_n
$
这里对所有可能的数据积分，而不是围绕一次实验的观测值给未知参数分配概率。

评价估计量仍须考虑一致性、偏倚与方差：
$
  P_theta (|hat(theta)_n-theta|>epsilon) arrow 0
  quad (n arrow oo, epsilon>0)\
  b(theta)=E_theta [hat(theta)]-theta, quad
  "MSE"_theta (hat(theta))="Var"_theta [hat(theta)]+b(theta)^2
$
极大似然法给出一套构造规则，其无偏性和有效性仍需要证明或检验。

=== 似然函数

如果 $theta$ 为真，在各个很小的区间 $[x_i,x_i+dif x_i]$ 中分别观测到数据的联合概率近似为
$
  P_theta (X_i in [x_i,x_i+dif x_i], i=1,dots,n)
  approx product_(i=1)^n f(x_i;theta)dif x_i
$
区间宽度固定时，不同参数的相对支持程度由密度的乘积决定。如果假设(包括$theta$的取值)为真，则观测到的联合密度 $product_i f(x_i;theta)$ 具有高的概率；如果假设不为真，则这个数通常更小。把联合密度看作参数的函数，得到似然函数

#definition(subname: [似然函数])[
  固定已经观测的数据 $bold(x)$，把联合密度看作参数的函数，得到
  $
    L(bold(theta);bold(x))=product_(i=1)^n f(x_i;bold(theta)), quad
    ell(bold(theta))=ln L(bold(theta))
    =sum_(i=1)^n ln f(x_i;bold(theta))
  $
  $L$称为似然函数，$ell$称为对数似然函数。数据相关但已知联合分布时，应直接用联合密度，不能继续假定为独立乘积。
]

同一个表达式有不同的使用方向：固定参数、改变数据，得到抽样分布；固定数据、改变参数，得到似然。频率学派中参数是真实但未知的固定量，$L(theta)$不是 $theta$ 的概率密度，一般也不满足 $integral L(theta)dif theta=1$。Bayes方法将在最后把似然与先验相乘，再归一化为参数的后验密度。

// 与参数无关的正乘因子不会改变似然的最大值位置；例如独立观测的固定测量单位带来的密度因子，可以在求参数时略去。与参数有关的归一化因子则必须保留。

=== 极大似然估计与参数变换

// 来源：第7—9页。
#definition(subname: [极大似然估计])[
  在允许的参数空间 $Theta$ 中，极大似然估计（maximum likelihood，ML）定义为
  $
    hat(bold(theta)) in op("arg max")_(bold(theta) in Theta) L(bold(theta))
    =op("arg max")_(bold(theta) in Theta) ell(bold(theta))
  $
  若最大值位于内部且函数可微，则满足似然方程
  $
    (partial ell)/(partial theta_j)=0, quad j=1,dots,m
  $
]

对数是单调递增函数，故取对数不改变最大值位置，却将许多很小的概率密度的乘积化为求和，便于求导和数值计算。似然方程只是内部极值的必要条件；还要检查是否为极大值、是否有其它更大的局部极值，以及边界是否给出更大值。最大值也可能不存在，或由多个参数值共同达到。

- 该方法利用了所有信息，与如何划分数据分布区间无关。
- 定义的最大似然估计量并不保证它们总是最优的。这不意味着任何ML估计在有限样本下都无偏或达到最小方差。
- 它的许多优良性质是满足正则条件时的大样本结论。

#theorem(subname: [极大似然估计的不变性])[
  对一一对应的重新参数化 $eta=h(theta)$，若 $hat(theta)$ 使 $L(theta)$ 达到全局最大，则
  $
    hat(eta)=h(hat(theta))
  $
  更换参数坐标不会改变最佳拟合所表示的模型。
]

#proof[
  一一对应的映射把原参数空间和新参数空间中的候选模型逐一配对，所以两个最大化问题具有相同的最大值。若 $h$可微且 $h'(theta)!=0$，也可由
  $
    (partial ell)/(partial theta)
    =(partial ell)/(partial eta)(dif eta)/(dif theta)
  $
  看出内部驻点相互对应。
]

#note[
  不变性不是唯一性的证明：原似然若有多个全局最大值，重新参数化后仍可能有多个。似然重写为 $L(theta(eta))$时不乘参数变换的Jacobian，因为此时没有变换参数的概率密度。后验密度的变量变换则需要Jacobian。
]

== 两个基本模型与有限样本偏倚

=== 指数寿命模型

// 来源：第10—14页。
#example(subname: [平均寿命及衰变常数])[
  对完整记录、没有截断或选择效应的独立寿命测量，设
  $
    f(t;tau)=1/tau exp(-t/tau), quad t>=0, tau>0
  $
  对数似然与其导数为
  $
    ell(tau)=-n ln tau-1/tau sum_(i=1)^n t_i, quad
    (dif ell)/(dif tau)=-n/tau+1/tau^2 sum_(i=1)^n t_i
  $
  对通常的 $sum_i t_i>0$ 情形，求得
  $
    hat(tau)=overline(t)=1/n sum_(i=1)^n t_i
  $
  它给出全局最大值：当 $tau arrow 0^+$ 或 $tau arrow oo$ 时，$ell$都趋向负无穷，且内部只有这一个驻点。
]

#figure(
  image("pic/chap6/exponential-sample.png", width: 50%),
  caption: [平均寿命为1的指数分布及一次50事例样本。样本均值、也就是寿命的ML估计为1.062。],
)

估计值偏离生成真值并不表示估计量有偏。偏倚比较的是重复实验平均，而不是一次实验的差值。利用独立性及各密度的归一化，
$
  E[hat(tau)] & =1/n sum_(i=1)^n integral_0^oo dots integral_0^oo
                t_i product_(j=1)^n f(t_j;tau)dif t_1 dots dif t_n \
              & =1/n sum_(i=1)^n
                (integral_0^oo t_i f(t_i;tau)dif t_i)
                product_(j!=i) (integral_0^oo f(t_j;tau)dif t_j)
                =tau
$
所以 $hat(tau)$ *无偏*，而
$
  "Var"[hat(tau)]=1/n^2 sum_(i=1)^n "Var"[t_i]=tau^2/n
$
单次寿命的方差为 $tau^2$，平均 $n$ 次后缩小为原来的 $1/n$。

若改用*衰变常数* $lambda=1/tau$，由不变性可直接得到
$
  f(t;lambda)=lambda exp(-lambda t), quad
  hat(lambda)=1/(hat(tau))=n/(sum_i t_i)
$
这个ML估计*并不无偏*。令 $S=sum_i t_i$，则
$
  f_S (s)=lambda^n/(Gamma(n)) s^(n-1)exp(-lambda s), quad s>0
$
对 $n>1$，
$
  E[hat(lambda)]
  =n lambda^n/(Gamma(n)) integral_0^oo s^(n-2)exp(-lambda s)dif s
  =n/(n-1) lambda
$
偏倚为 $lambda/(n-1)$，随 $n$增大趋于零。$n=1$时该期望发散；只有 $n>2$时其方差才有限。若要无偏，可改用 $(n-1)/S$，但它不再是原模型的ML估计。

#note[
  非线性变换通常不保持无偏性：$E[h(hat(theta))]$一般不等于 $h(E[hat(theta)])$。因此，“先拟合寿命再取倒数”与“直接拟合衰变常数”给出相同的ML值，但前者的无偏性不会自动传给后者。
]

=== Gauss模型的均值与方差

// 来源：第15—16页。
对 $X_i tilde "Gauss"(mu,sigma^2)$，同时拟合 $mu$ 和 $v=sigma^2>0$：
$
  L(mu,v)=product_(i=1)^n 1/sqrt(2 pi v) exp(-(x_i-mu)^2/(2 v))
$
则
$
  ell(mu, v)=-n/2 ln(2 pi)-n/2 ln v
  -1/(2 v)sum_(i=1)^n (x_i-mu)^2
$
似然方程为
$
  (partial ell)/(partial mu) & =1/v sum_i (x_i-mu)=0 \
   (partial ell)/(partial v) & =-n/(2 v)+1/(2 v^2)sum_i (x_i-mu)^2=0
$
由此得到
$
  hat(mu)=overline(x), quad
  hat(v)=1/n sum_i (x_i-overline(x))^2
$
这里假定样本离散度非零；所有读数完全相同时，似然可在 $v arrow 0^+$发散，没有正方差域内的通常内部最大值。样本均值无偏，但方差的ML估计有偏。因为
$
  sum_i (X_i-overline(X))^2
  =sum_i (X_i-mu)^2-n(overline(X)-mu)^2
$
取期望后得到
$
  E[sum_i (X_i-overline(X))^2]=n sigma^2-sigma^2=(n-1)sigma^2
$
所以 $E[hat(v)]=(n-1)/n sigma^2$。除以 $n-1$ 的样本方差
$
  s^2=1/(n-1) sum_i (x_i-overline(x))^2
$
则无偏。这个无偏性并不要求Gauss分布，只要求独立同分布且具有有限方差。ML规则与无偏规则是两种不同的构造原则，有限样本下不必给出同一个估计量。

== 估计量的误差与信息不等式

=== 解析计算与重复实验模拟

// 来源：第17—19页。
误差描述的是估计量的抽样分布宽度，而不是原始观测分布宽度。指数寿命例子中，真实标准差为
$
  sigma_(hat(tau))=tau/sqrt(n)
$
由于 $tau$ 未知，用拟合值代入得到标准误差估计
$
  hat(sigma)_(hat(tau))=hat(tau)/sqrt(n)
$
对前面的 $n=50$、$hat(tau)=1.062$，有
$
  hat(tau) plus.minus hat(sigma)_(hat(tau))=1.062 plus.minus 0.150
$
这两个数分别估计参数真值和该估计规则在重复实验中的标准差；0.150不是生成分布中单个寿命的标准差。

若解析抽样分布难以求出 $g(hat(theta); theta, n)$，可在给定模型中作*参数化Monte Carlo*：
+ 用 $hat(theta)$ 作为生成参数，按实际实验方案产生一批大小为 $n$ 的模拟数据。
+ 对每批数据重复完整拟合，保存其估计值。
+ 重复许多次，以估计值分布的样本标准差和协方差估计统计误差，并检查偏倚及分布形状。

#figure(
  image("pic/chap6/lifetime-toys.png", width: 49%),
  caption: [以 $tau=1.062$生成1000次、每次50事例的实验。拟合寿命的样本标准差约为0.151，与解析标准误差0.150相符。],
)

指数寿命均值的精确抽样分布是缩放后的Gamma分布；随着 $n$ 增大，中心极限定理使它趋向Gauss形状。若估计量近似无偏、抽样分布近似Gauss且标准误差可靠，$hat(theta) plus.minus hat(sigma)$才近似构成覆盖率68%的置信区间。小样本、边界或明显偏斜时，不能仅靠“正负一个误差”获得这个覆盖率。

#note[
  用拟合值生成模拟，是以一个估计模型近似未知的真实抽样分布；它能检验这个模型内部的误差评估，不能代替对模型失配和系统误差的检查。考察偏倚时，还可以在多个候选真值下重复模拟。
]

=== Score与Fisher信息

// 来源：第20—24页。
概率模型对参数变化越*敏感*，相同数量的数据通常越能分辨相邻参数。这个敏感度可以用对数似然的导数描述。

#definition(subname: [Score与Fisher信息])[
  对标量参数，定义score和样本的Fisher信息
  $
    U_theta (bold(X))=(partial ln L(theta;bold(X)))/(partial theta), quad
    I_n (theta)=E_theta [U_theta^2]
  $
  在可交换求导与积分等正则条件下，
  $
    E_theta [U_theta]=0, quad
    I_n (theta)=-E_theta [(partial^2 ell)/(partial theta^2)]
  $
  独立同分布时 $I_n (theta)=n I_1 (theta)$。
]

#proof[
  由
  $
    integral L dif bold(x)=1
  $
  对 $theta$ 求导得到
  $
    integral (partial L)/(partial theta) dif bold(x)
    =integral U_theta L dif bold(x)
    =E_theta [U_theta]=0
  $
  再对其求导，利用正则条件交换积分与求导，得到
  $
    0=E_theta [(partial U_theta)/(partial theta)]+E_theta [U_theta^2]
    =E_theta [(partial^2 ell)/(partial theta^2)]+I_n (theta)
  $
]

// 这里的期望在参数为 $theta$ 的所有可能样本上计算。它是模型对参数的平均分辨能力，与一次实验中恰好出现的曲率不同。
可以得到Rao–Cramér–Fréchet信息不等式，它给出任何估计量的方差下界。它是一个大样本结论，但在某些模型中也适用于有限样本。

#theorem(subname: [Rao–Cramér–Fréchet信息不等式])[
  设统计量$T=T(bold(X))$用于估计真值$h(theta)$，偏倚为
  $
    b(theta)=E_theta [T]-h(theta)
  $
  若模型满足所需正则条件，则
  $
    "Var"_theta [T]
    >=((h'(theta)+b'(theta))^2)/(I_n (theta))
  $
  特别地，$T=hat(theta)$时，
  $
    "Var"_theta [hat(theta)]
    >=((1+b'(theta))^2)/(-E_theta [(partial^2 ell)/(partial theta^2)])
  $
  若 $b(theta)=0$，下界简化为 $1/(I_n (theta))$。
]
#proof[
  记样本联合密度为 $L(theta;bold(x))$。首先有
  $
    integral L dif bold(x)=1, quad
    E_theta [T]=integral T L dif bold(x)=h(theta)+b(theta)
  $
  其中$h(theta)$是无偏估计的真值。由于统计量 $T$ 本身不含未知参数，对两式求导得到
  $
    integral U_theta L dif bold(x)=0, quad
    integral T U_theta L dif bold(x)=h'(theta)+b'(theta)
  $
  因而
  $
    E_theta [(T-E_theta [T])U_theta] & = integral (T-E_theta [T])U_theta L dif bold(x) \
                                     & = integral T U_theta L dif bold(x)-E_theta [T] integral U_theta L dif bold(x) \
                                     & = h'(theta)+b'(theta)
  $
  对两个随机变量 $T-E_theta [T]$和 $U_theta$使用Cauchy–Schwarz不等式，
  $
    (h'+b')^2
    <= E_theta [(T-E_theta [T])^2] E_theta [U_theta^2]
    ="Var"_theta [T] I_n (theta)
  $
  最后再次对 $integral U_theta L dif bold(x)=0$求导，
  $
    0=integral ((partial^2 ell)/(partial theta^2)+U_theta^2)L dif bold(x)
  $
  所以 $I_n=-E_theta [(partial^2 ell)/(partial theta^2)]$，得到所需形式。
]
若 $T$是无偏估计量，信息不等式给出方差下界
$
  "Var"_theta [T] >= 1/(I_n (theta)) = 1/(-E_theta [(partial^2 ell)/(partial theta^2)])
$
如果估计量达到这个下界，则称为*有效估计量*。在前面的讨论中我们用$hat(theta)$表示ML估计量，$hat(theta)_("obs")$表示一次实验的估计值。信息不等式给出任何估计量的方差下界，而ML估计在满足正则条件时渐近达到这个下界。

#note(subname: [正则条件与下界的含义])[
  上述证明要求参数附近的密度可微、求导与积分可以交换、有关期望及方差有限，且支持集通常应不随参数改变。参数应处于可辨识模型的内部，信息需非零。支持集依赖参数或参数位于边界时，要重新检查证明，而不能机械套用下界。

  达到相应下界的估计量称为有效估计量；等号要求中心化统计量与score几乎处处成比例。信息不等式适用于满足条件的各类估计量，并非ML方法专用；ML估计也并非在所有有限样本问题中都能达到等号。
]

=== 指数模型、信息矩阵与观测曲率

// 来源：第25—26页。
指数模型中
$
  (partial^2 ell)/(partial tau^2)
  =n/tau^2-2/tau^3 sum_i t_i
  =n/tau^2(1-(2 hat(tau))/tau)
$
由 $E[hat(tau)]=tau$，得到
$
  I_n (tau)=n/tau^2, quad
  "Var"[hat(tau)]=tau^2/n=1/(I_n (tau))
$
因此这个寿命ML估计对任意正整数样本量都无偏且有效，不必等到大样本。

对多个参数，Fisher信息成为矩阵
$
  I_(i j) (bold(theta))
  =-E[(partial^2 ell)/(partial theta_i partial theta_j)]
  =-n integral f(x;bold(theta))
  (partial^2 ln f(x;bold(theta)))/(partial theta_i partial theta_j)dif x
$
对无偏估计，矩阵形式的信息不等式说明 $V-I^(-1)$半正定；不能逐元素比较所有非对角项。有效估计达到 $V=I^(-1)$，因此常见的方差随 $1/n$缩小、标准误差随 $1/sqrt(n)$缩小。

真实期望中的参数未知，实际常使用最佳拟合点处的负Hessian：
$
  J_(i j)=-[(partial^2 ell)/(partial theta_i partial theta_j)]_(bold(theta)=hat(bold(theta))), quad
  hat(V)=J^(-1)
$
单参数时为
$
  hat(sigma)^2_(hat(theta))
  =[-1/((partial^2 ell)/(partial theta^2))]_(theta=hat(theta))
$
这称为观测信息的*曲率误差估计*。它将一次实验的局部曲率作为平均信息的近似，通常依赖大样本与局部二次近似。数值拟合可用有限差分求Hessian，例如CERN的MINUIT的HESSE；若 $J$不是正定、接近奇异或对差分步长敏感，应检查极值、参数退化和数值稳定性。

#example(subname: [估计极化测量所需的事例数])[
  假设我们想通过质子与反质子弹性散射来研究反质子的极化，观测量为散射角变量 $x=cos phi in [-1,1]$服从
  $
    f(x;alpha)=1/2(1+alpha x), quad |alpha|<=1
  $
  参数 $alpha$ 反映反质子极化。已有结果约为 $0.10 plus.minus 0.02$；希望将相对统计误差从20%降至5%，也就是目标绝对误差 $sigma_(hat(alpha))=0.10 times 0.05=0.005$。

  似然函数为
  $
                         L(alpha) & =product_(i=1)^n 1/2(1+alpha x_i) \
                       ell(alpha) & =sum_(i=1)^n ln(1+alpha x_i)-n ln 2 \
    (partial ell)/(partial alpha) & =sum_(i=1)^n x_i/(1+alpha x_i) \
  $
  单事例的score为 $x/(1+alpha x)$，因此
  $
    I_n (alpha) & =n/2 integral_(-1)^1 x^2/(1+alpha x)dif x \
                & =n/(2 alpha^3)(ln((1+alpha)/(1-alpha))-2 alpha)
  $
  其中 $alpha=0$处取连续极限 $I_n=n/3$。用
  $
    ln((1+alpha)/(1-alpha))=2(alpha+alpha^3/3+alpha^5/5+dots)
  $
  可看出 $alpha=0.10$时每事例信息接近 $1/3$。无偏或渐近有效估计所需的样本量至少约为
  $
    n>=1/((0.005)^2 I_1 (0.10)) approx 1.2 times 10^5
  $
  这是理想模型下的统计学估算；探测效率、接受度、极化分析能力及系统误差若改变模型，还须重新计算信息。样本量需求相对原来的20%误差约增加 $(20/5)^2=16$倍。
]

== 似然形状、渐近正态性与相关误差

=== 对数似然下降量与非对称误差

// 来源：第29—30页。
在*内部最大值* $hat(theta)$ 附近作Taylor展开，一阶导数为零：
$
  ell(theta)=ell(hat(theta))
  +1/2 [(partial^2 ell)/(partial theta^2)]_(theta=hat(theta))
  (theta-hat(theta))^2+dots
$
若二次项足以描述有关范围，
$
  ell(theta) approx ell_("max")
  -(theta-hat(theta))^2/(2 hat(sigma)^2_(hat(theta)))
$
因此离最大值下降 $1/2$ 的位置对应约一个标准误差：
$
  ell(hat(theta) plus.minus hat(sigma)_(hat(theta)))
  approx ell_("max")-1/2
$
这给出了图解误差估计，而不需要显式微分。

#figure(
  image("pic/chap6/likelihood-drop.png", width: 49%),
  caption: [对数似然及下降 $1/2$的水平线。两个交点给出左右误差，曲线偏斜时二者不同。],
)

指数样本中 $hat(tau)=1.062$，两个交点约为 $hat(tau)-0.137$和 $hat(tau)+0.165$，与曲率标准误差0.150接近。可报告
$
  hat(tau)=1.062_(-0.137)^(+0.165)
$
非对称误差保留了似然的非抛物线形状；它本身仍不保证精确68%覆盖率，后者还取决于似然比统计量的抽样分布。

#theorem(subname: [ML估计的渐近正态性])[
  对满足可辨识性、内部真值及有关光滑性等正则条件的模型，当 $n$充分大时，
  $
    sqrt(n)(hat(theta)-theta_0)
    arrow^d "Gauss"(0,I_1 (theta_0)^(-1))
  $
  因而近似有
  $
    hat(theta) tilde "Gauss"(theta_0,I_n (theta_0)^(-1))
  $
  多参数时推广为协方差矩阵 $I_n^(-1)$的多元Gauss分布。
]

用score方程可以理解这个结果。将 $U_n (hat(theta))=0$在真实参数 $theta_0$附近展开，
$
  0 approx U_n (theta_0)
  +(hat(theta)-theta_0)ell''(theta_0)
$
从而
$
  sqrt(n)(hat(theta)-theta_0)
  approx ((U_n (theta_0))/sqrt(n))/(-(ell''(theta_0))/n)
$
独立score之和的中心极限定理使分子趋向Gauss，分母趋向 $I_1 (theta_0)$，于是得到上面的方差。相同论证说明ML估计在这些条件下渐近无偏且渐近有效。

在推断大样本的最大似然估计误差时，可以利用测量误差理论中最常见的正态分布进行推断。

=== 双参数拟合及模拟检验

// 来源：第31—32页；模型在第42页明确给出。
#example(subname: [角分布的两个形状参数])[
  在 $x in [-1,1]$上考虑
  $
    f(x;alpha,beta)=(1+alpha x+beta x^2)/(2+(2 beta)/3)
  $
  参数须使分子非负且归一化分母为正。

  对实验的2000个事例构造未分箱似然$L(alpha,beta)=product_i f(x_i;alpha,beta)$，数值拟合的一次结果为
  $
    hat(alpha)=0.50 plus.minus 0.05,
    hat(beta)=0.51 plus.minus 0.11, hat("cov")[hat(alpha),hat(beta)]=0.0024,
    hat(rho) approx 0.42
  $
  这些误差来自逆Hessian。
]

#figure(
  image("pic/chap6/two-parameter-fit.png", width: 50%),
  caption: [两参数模型的一次2000事例样本及未分箱ML拟合曲线。],
)

以相同生成参数重复500次、每次2000事例，得到
$
  overline(hat(alpha))=0.499, quad overline(hat(beta))=0.498,\
  s_(hat(alpha))=0.051, quad s_(hat(beta))=0.111, quad
  hat("cov")[hat(alpha),hat(beta)]=0.0024, quad r=0.42
$
重复实验的散布与Hessian误差一致，边缘分布近似Gauss。联合散点的倾斜说明两个估计量存在正相关；知道其中一个偏大，会对另一个偏大的可能性提供信息。

#figure(
  image("pic/chap6/two-parameter-toys.png", width: 59%),
  caption: [500次模拟拟合得到的参数联合散点及边缘分布。联合分布倾斜，而两个边缘分布各自近似Gauss。],
)

=== 误差椭圆、剖面与联合覆盖

// 来源：第33—34页。
在前面MC样本中，其中的一次拟合结果在$alpha,beta$平面上给出一个局部二次近似的椭圆。用 $u=alpha-hat(alpha)$、$v=beta-hat(beta)$ 表示位移，局部二次形式为
$
  ell(alpha, beta) &approx ell_("max")
  -1/(2(1-rho^2))
  (u^2/(sigma_alpha^2)+v^2/(sigma_beta^2)
    -2 (rho u v)/(sigma_alpha sigma_beta))\
  & =ell_("max")-1/(2(1-rho^2)) mat(u/sigma_alpha, v/sigma_beta) mat(1, -rho; -rho, 1) mat(u/sigma_alpha; v/sigma_beta)
$
其中各 $sigma$ 和 $rho$ 均为拟合协方差的估计值。令
$
  q=-2(ell-ell_("max"))
$
则 $q=1$、也就是 $Delta ell=1/2$为一个椭圆：
$
  1/(1-rho^2)
  (u^2/(sigma_alpha^2)+v^2/(sigma_beta^2)
    -(2 rho u v)/(sigma_alpha sigma_beta))=1
$
它在两个坐标轴上的投影端点分别为 $hat(alpha) plus.minus sigma_alpha$ 和 $hat(beta) plus.minus sigma_beta$。相关系数影响椭圆的倾斜及主轴，主轴角度满足
$
  tan(2 phi)=(2 rho sigma_alpha sigma_beta)/(sigma_alpha^2-sigma_beta^2)
$
角度的象限及哪一条是长轴，还须根据协方差矩阵的本征矢量判断。

#figure(
  image("pic/chap6/two-parameter-contour.png", width: 50%),
  caption: [双参数似然的 $Delta ell=1/2$等高线。平行于坐标轴的外切线给出参数的一维标准误差范围。],
)

固定 $alpha$ 时，让 $beta$ 重新优化，得到*剖面对数似然*
$
  ell_("prof") (alpha)=max_beta ell(alpha, beta)
$
由 $(partial ell)/(partial beta)=0$求得 $v=rho(sigma_beta/sigma_alpha)u$，代回后
$
  ell_("prof") (alpha)=ell_("max")-u^2/(2 sigma_alpha^2)
$
因此剖面的下降 $1/2$给出 $sigma_alpha$。若将 $beta$固定在 $hat(beta)$，截面误差则为 $sigma_alpha sqrt(1-rho^2)$，通常更小。允许其它未知参数随之调整，与假定它们已知，是不同的问题。

#figure(
  image("pic/chap6/profile-and-joint.svg", width: 98%),
  caption: [二维联合区域与一维误差的关系。左图区分 $q=1$和 $q=2.30$的椭圆；右图比较固定另一参数的截面与允许其重拟合的剖面。图中坐标已按各参数的标准误差标准化。],
)

#note[
  两个参数的 $q=1$椭圆不是联合68%置信区域。在二维Gauss近似下，$q$服从 $chi_2^2$，所以 $P(q<=1)=1-exp(-1/2) approx 39.3%$；联合68.3%区域对应 $q approx 2.30$，即 $Delta ell approx 1.15$。一维标准误差、二维联合覆盖和固定其它参数的截面误差，不能混为一谈。
]

== 扩展似然与事例数信息

=== 总事例数也作为随机观测

// 来源：第35—36页。
此前把*样本量* $n$ 视为固定值，只利用各事例的分布形状。若实验在固定曝光下采集，观测到的总数本身也含有信息，可令
$
  N tilde "Poisson"(nu)
$
并在给定 $N=n$ 时按归一化密度 $f(x;bold(theta))$ 独立产生各事例。

#definition(subname: [扩展极大似然])[
  同时使用总数与事例观测的似然为
  $
    L_("ext") (nu,bold(theta))
    =(nu^n exp(-nu))/(n!) product_(i=1)^n f(x_i;bold(theta))
  $
  若模型给出 $nu=nu(bold(theta))$，略去与参数无关的常数，有
  $
    ell_("ext") (bold(theta)) & =-nu(bold(theta))+n ln nu(bold(theta))
                                +sum_i ln f(x_i;bold(theta)) \
                              & =-nu(bold(theta))+sum_i ln(nu(bold(theta))f(x_i;bold(theta)))
  $
]

这里的“扩展”表示增加了*Poisson总数*这一部分，而不是改变ML的最大化原则。若 $nu$ 和形状参数是独立的参数坐标、$f$ 不依赖 $nu$，则
$
  (partial ell_("ext"))/(partial nu)=n/nu-1=0
  quad arrow quad hat(nu)=n
$
而形状的似然方程与固定 $n$ 时相同。因此可以分解为*总产额*和*形状*两个拟合问题。适用于对处理$f(x;vb(theta))$是已知分量叠加的情况，例如是信号与本底分量的叠加。

=== 信号、本底与物理边界

// 来源：第37页。
若归一化形状 $f_s (x)$、$f_b (x)$已知，信号和本底期望产额为 $mu_s,mu_b$，则
$
  f(x)=(mu_s f_s (x)+mu_b f_b (x))/(mu_s+mu_b)
$
总期望为 $nu=mu_s+mu_b$，扩展似然可直接写成
$
  L(mu_s,mu_b)
  =(exp(-nu))/(n!)
  product_i (mu_s f_s (x_i)+mu_b f_b (x_i))
$
物理模型要求 $mu_s>=0$、$mu_b>=0$。

当真实信号很弱，向下的统计涨落可能使允许负系数的数学延拓拟合得到 $hat(mu)_s<0$；它表示数据在信号形状方向上低于所拟合本底，不能解释为负数量的粒子。报告时必须说明使用的参数空间。可以报告无约束拟合值作为带符号的统计诊断，并另给物理参数的区间；也可以在物理域内最大化，报告边界处的最佳值及适当校准的区间或上限。允许负系数时仍须保证所用的总密度在有关定义域非负，不能把失去概率意义的表达式当成正常模型。

#figure(
  image("pic/chap6/negative-signal.png", width: 81%),
  caption: [相同信号加本底模型在两组样本中的拟合：左图给出正信号，右图的无约束数学延拓给出负信号系数。],
)



== 分箱似然与信息损失

=== 固定总数的多项式似然

*对直方图拟合*是将连续分布分箱后，使用每个区间的频数作为观测。

// 来源：第38—39页。
将测量范围分为 $N$ 个互不重叠的区间 $B_i$，频数为 $n_i$，总数 $n_("tot")=sum_i n_i$。模型给出的区间概率和*期望频数*为
$
  p_i (bold(theta))=integral_(B_i) f(x;bold(theta))dif x, quad
  nu_i=nu_("tot") p_i, quad sum_i p_i=1
$
若区间只覆盖选定范围，$f$应先按该选择范围归一化，或者在扩展模型中明确计入范围外的概率与接受率。

总数固定时，频数联合分布为多项式：
$
  L_M (bold(theta))
  =(n_("tot") !)/(product_i n_i !)
  product_i p_i (bold(theta))^(n_i)
$
故略去常数后
$
  ell_M (bold(theta))=sum_i n_i ln p_i (bold(theta))
$
若使用 $nu_i=n_("tot")p_i$，也可以写成 $sum_i n_i ln nu_i$加一个与形状参数无关的常数。一般情况下不能随意丢掉归一化项：用 $p_i=nu_i/nu_("tot")$表示时，原式还包含 $-n_("tot")ln nu_("tot")$。

=== 独立Poisson分箱与扩展模型

若总数服从Poisson分布，则各区间计数可视为独立Poisson变量：
$
  L_P (bold(theta))=product_i
  (nu_i (bold(theta))^(n_i)exp(-nu_i (bold(theta))))/(n_i !)
$
$
  ell_P (bold(theta))
  =-nu_("tot") (bold(theta))
  +sum_i n_i ln nu_i (bold(theta))+"常数"
$
这个式子等价于“总数的Poisson概率”乘以“给定总数后的多项式概率”：
$
  L_P=(nu_("tot")^(n_("tot"))exp(-nu_("tot")))/(n_("tot") !)
  (n_("tot") !)/(product_i n_i !)
  product_i (nu_i/nu_("tot"))^(n_i)
$
条件多项式中的归一化分母是模型的总期望 $nu_("tot")$；只有在 $nu_("tot")=n_("tot")$时，才与观测总数数值相同。空分箱仍有 $exp(-nu_i)$因子，会约束模型，不能无故删除。

=== 区间内的形状信息

// 来源：第40—42页。
#example(subname: [同一个寿命样本的两种拟合])[
  一次指数寿命样本的未分箱拟合给出 $hat(tau)=1.06 plus.minus 0.15$，分箱拟合给出 $hat(tau)=1.07 plus.minus 0.17$。两者相容，但分箱后的误差略大，因为同一区间内的具体位置已被压缩成一个计数。
]

#figure(
  image("pic/chap6/exponential-binned.png", width: 52%),
  caption: [指数样本的直方图及分箱ML曲线；与前面的逐事例寿命图对应。],
)

在区间足够窄时，
$
  p_i (theta)=integral_(B_i) f(x;theta)dif x
  approx f(x_i^*;theta)Delta x_i
$
分箱对数似然中的 $sum_i n_i ln Delta x_i$与参数无关，因此细分箱极限与未分箱拟合趋于一致。这里的 $x_i^*$只是窄区间近似；实际计算优先使用积分，宽分箱时不能把中点密度乘宽度当成精确期望。

有时输入的本底谱或校准结果只以直方图保存，这时只能使用分箱信息。数据一旦只保留频数，区间内的详细位置就无法从计数中恢复。

#figure(
  image("pic/chap6/polynomial-shapes.svg", width: 59%),
  caption: [两参数角分布的形状比较：$alpha=0.5$时改变 $beta=0.25,0.5,0.75$，以及 $beta=0.5$时改变 $alpha=0.25,0.5,0.75$。],
)

对前面的角分布模型，一次分箱比较给出：50区间时 $hat(alpha)=0.47 plus.minus 0.05$、$hat(beta)=0.39 plus.minus 0.11$；200区间时 $hat(alpha)=0.50 plus.minus 0.05$、$hat(beta)=0.50 plus.minus 0.11$。形状参数对细节的敏感度不同，因此应检查分箱大小对拟合和误差是否产生明显影响。

#note[
  正确积分得到的区间概率仍定义一个有效的概率模型。粗分箱通常减少信息，使不同样本的估计值及误差发生变化，但这不等于“分箱必然造成系统偏倚”。中点近似不准确、模型失配或分箱规则依赖数据，也可能额外造成偏差；要用模拟和分箱稳定性检查区分这些效应。
]

== 拟合优度：最佳值并非模型检验

// === 未分箱拟合为什么仍需额外检查

// 来源：第43页。
一个模型即使不能描述数据，通常也有使似然最大的参数。拟合算法找到的最大值，只说明该参数比同一模型内其它参数更受支持。判断整个模型是否与数据相容，还须选择检验统计量并建立它的抽样分布。

可以尝试使用 $T=ell_("max")$，把很小的最大对数似然视为不相容，但其参考分布通常未知，须用Monte Carlo计算 $p$ 值。每次模拟应使用相同样本方案、重复拟合，再计算同一个统计量，不能直接把拟合后的模型当成事前完全指定的模型而忽略拟合步骤。

// 这种统计量也有局限：密度值依赖数据变量和测量单位，改变变量时的Jacobian可能改变统计量的含义；某些模型的 $ell_("max")$只反映少数汇总量，不能有效检验所有形状偏离。因此须事先明确统计量、偏离方向和评价目标，并检查其功效。把拟合结果画成直方图后作分箱检验，是一种常用的补充。

=== 饱和模型与似然比偏差

对分区或对拟合非分区数据后所做的直方图情况
$
  hat(nu)_i=nu_("tot")p_i (hat(theta))
$
可以考虑研究比值的分布情况。

// 来源：第43—44页。
对分箱数据，饱和模型允许每个区间的期望独立调整到观测频数，因而给出可达到的最大似然。定义
$
  Lambda=(L(bold(n);hat(bold(nu))))/(L(bold(n);bold(n))), quad
  D=-2 ln Lambda>=0
$
这里分子是待检验模型拟合后的似然，分母是饱和模型的似然；比值越小，模型为了遵守自身形状约束而损失的拟合能力越大。

#definition(subname: [多项式与Poisson偏差统计量])[
  固定总数的多项式模型中，$hat(nu)_i=n_("tot")hat(p)_i$，有
  $
    D_M=2 sum_(i=1)^N n_i ln(n_i/(hat(nu)_i))
  $
  独立Poisson模型中，有
  $
    D_P=2 sum_(i=1)^N
    (n_i ln(n_i/(hat(nu)_i))+hat(nu)_i-n_i)
  $
  约定 $0 ln(0/hat(nu)_i)=0$；若正观测频数对应严格为零的模型期望，模型对该数据给出零概率，偏差发散。
]

多项式模型的总观测数与总期望相同，所以 $sum_i (hat(nu)_i-n_i)=0$，Poisson式中的线性项相消。两种形式反映了不同的采样方案，不能在总率受模型约束时任意改用固定总数的统计量。对于大统计量样本，两者都服从最小二乘的渐近 $chi^2$ 分布，偏差的自由度为
$
  N-m
$
其中 $m$为拟合的独立参数数目。

也可以使用Pearson统计量
$
  chi^2=sum_(i=1)^N ((n_i-hat(nu)_i)^2)/(hat(nu)_i)
$
固定总数时等价于把 $hat(nu)_i=n_("tot")hat(p)_i$ 代入。若模型正确、样本足够大且拟合参数可辨识并位于内部，则偏差和Pearson统计量渐近服从 $chi^2$ 分布。自由度为

#table(
  columns: (1fr, 1fr),
  stroke: none,
  inset: 5pt,
  table.hline(stroke: 0.7pt),
  table.header([*计数模型*], [*渐近自由度*]),
  table.hline(stroke: 0.4pt),
  [总数固定的多项式模型], [$N-1-m$],
  [独立Poisson模型], [$N-m$],
  table.hline(stroke: 0.7pt),
)

这里 $m$ 为用同一批计数数据估计的独立参数数目。

// 若Poisson模型另拟合一个自由总归一化，该归一化也计入 $m$，于是与只拟合形状的固定总数情况对应。参数约束、稀疏计数、边界或使用未分箱数据拟合后再分箱检验时，简单的自由度计数可能不足，应由重复完整分析的模拟校准。

=== 从Poisson偏差到Pearson形式

// 来源：末页第51页的手写推导。
令 $n_i=hat(nu)_i+delta_i$，并在 $(|delta_i|)/hat(nu)_i$较小时展开
$
  ln(1+delta_i/(hat(nu)_i))
  =delta_i/(hat(nu)_i)-delta_i^2/(2 hat(nu)_i^2)
  +O(delta_i^3/(hat(nu)_i^3))
$
则
$
  D_P & =2 sum_i [-delta_i+(hat(nu)_i+delta_i)
          ln(1+delta_i/(hat(nu)_i))] \
      & =2 sum_i [-delta_i+delta_i
          +delta_i^2/(hat(nu)_i)-delta_i^2/(2 hat(nu)_i)
          +O(delta_i^3/(hat(nu)_i^2))] \
      & approx sum_i delta_i^2/(hat(nu)_i)=chi^2
$
因此大计数时两者具有相同的二次主项，而小计数或大相对偏差时高阶项不可忽略。此时依然可以用 $D$ 或 $chi^2$ 衡量偏离，但不能保证它们服从渐近 $chi^2$ 分布；$p$值须由适当的精确分布或Monte Carlo参考分布求出。

== 不等精度测量的并合

=== 逆方差加权平均

// 来源：第45—46页。
设 $x_1,dots,x_n$ 是对同一个固定量 $mu$ 的独立测量，各测量具有已知Gauss误差 $sigma_i$，即 $X_i tilde "Gauss"(mu,sigma_i^2)$。联合似然为
$
  L(mu)=product_i 1/(sqrt(2 pi)sigma_i)
  exp(-(x_i-mu)^2/(2 sigma_i^2))
$
对数似然方程给出
$
  (partial ell)/(partial mu)=sum_i (x_i-mu)/(sigma_i^2)=0
$
所以
$
  hat(mu)=(sum_i w_i x_i)/(sum_i w_i), quad
  w_i=1/(sigma_i^2), quad
  "Var"[hat(mu)]=1/(sum_i w_i)
$
测量误差较小的结果权重较大，但它仍通过归一化权重参与同一个平均。逆方差权重既可以从似然推导，也可通过最小化无偏线性组合的方差得到。

#example(subname: [$mu$子平均寿命的测量并合])[
  以下五项精密测量用于演示加权平均，数值单位均为 $10^(-9)"s"$；这是给定数据集的并合，不表示当前最新的世界平均值。

  #table(
    columns: (1.25fr, 0.85fr, 0.9fr, 0.85fr),
    stroke: none,
    inset: 5pt,
    table.hline(stroke: 0.7pt),
    table.header([*测量 $tau_i$*], [*$w_i$*], [*$tau_i-hat(tau)$*], [*$chi_i^2$*]),
    table.hline(stroke: 0.4pt),
    [$2197.078 plus.minus 0.073$], [187.65], [0.048], [0.432],
    [$2197.025 plus.minus 0.155$], [41.62], [−0.005], [0.001],
    [$2196.95 plus.minus 0.06$], [277.78], [−0.08], [1.778],
    [$2197.11 plus.minus 0.08$], [156.25], [0.08], [1.000],
    [$2197.3 plus.minus 0.3$], [11.11], [0.27], [0.810],
    table.hline(stroke: 0.7pt),
  )

  加权平均及其误差约为
  $
    hat(tau)=(2197.03 plus.minus 0.04) times 10^(-9)"s"
  $
  表中各项采用显示精度下的残差，故
  $
    chi_("min")^2=sum_(i=1)^5 w_i (tau_i-hat(tau))^2 approx 4.02, quad
    chi_("min")^2/(5-1) approx 1.005
  $
  若保留输入精度，计算得到 $hat(tau)=2197.03308$、标准误差0.03851，且 $chi_("min")^2=4.01477$、约化 $chi^2=1.00369$，与表中近似结果一致。四个自由度下约化 $chi^2$接近1，与所报误差相容。并合前还须确认各实验测量同一物理量、没有遗漏相关误差。
]

若测量存在已知相关性，协方差矩阵为 $V$，则应推广为
$
  hat(mu)=(bold(1)^T V^(-1)bold(x))/(bold(1)^T V^(-1)bold(1)), quad
  "Var"[hat(mu)]=1/(bold(1)^T V^(-1)bold(1))
$
共同系统误差不能因增加实验数而按独立误差的方式任意缩小。并合后，还应检查各输入对同一个真值假设是否相容。

== 似然、Bayes估计与先验选择

=== 从似然得到后验

// 来源：第47—48页。
频率学派在固定参数下讨论数据和估计量的重复实验分布；Bayes方法则用概率描述在现有信息下对未知参数的认识。先验密度 $pi(theta)$ 代表观测本次数据之前的信息，似然 $L(bold(x)|theta)$ 描述参数给定时数据的生成。

#definition(subname: [Bayes后验密度])[
  由Bayes公式，
  $
    p(theta|bold(x))
    =(L(bold(x)|theta)pi(theta))
    /(integral L(bold(x)|theta')pi(theta')dif theta')
  $
  分母使后验对参数归一化。先验可以来自独立数据、物理限制或明确约定的建模选择；其含义和敏感性应随结果一起说明。
]

后验通常包含比一个点更多的信息。可按不同损失函数用后验均值、中位数或众数概括，不能把它们当成同一个“Bayes估计”。如果在所选参数坐标和允许范围内采用常数先验，且后验可以归一化，则*后验众数*（maximum a posteriori，MAP）与ML估计相同；后验均值和中位数一般仍不同。

常数先验也依赖参数化。若 $lambda=1/theta$，概率守恒要求
$
  pi_lambda (lambda)=pi_theta (1/lambda)abs((dif theta)/(dif lambda))
  =((pi_theta (1/lambda)))/lambda^2
$
在 $theta$ 上均匀不意味着在 $lambda$ 上均匀。非线性变换后，密度众数也通常不按ML不变性那样变换。无界区间上的常数密度不可归一化；若把它作为非正规先验使用，至少必须检验所得后验是否正规。

当一个参数在总体中本来就有已知分布，例如已知总体特征下预测某个个体参数，把这类层次信息纳入Bayes模型十分自然。对于固定未知参数，先验也可以表达已有知识，但其选择不能由“ML最大化”本身唯一确定。

=== 中微子质量与物理参数空间

// 来源：第49页。
#example(subname: [氚 $beta$衰变端点])[
  氚衰变为
  $
    ""^3"H" arrow ""^3"He"+e^-+overline(nu)_e
  $
  微观过程对应 $n arrow p+e^-+overline(nu)_e$。忽略核反冲等修正、采用 $c=1$单位时，电子能谱包含因子
  $
    (dif N)/(dif E)=C F(Z,E)p E(E_0-E)
    sqrt((E_0-E)^2-m_nu^2)
  $
  仅在 $E_0-E>=m_nu$的运动学允许区有贡献。$E$为电子总能量，$p$为电子动量，$E_0$为同一能量约定下的端点；若横轴用电子动能，须同时平移相应端点。有效电子反中微子质量主要改变端点附近极少量事例的谱形。
]

#figure(
  image("pic/chap6/neutrino-endpoint.png", width: 86%),
  caption: [氚 $beta$谱及端点附近的放大比较：非零中微子质量使端点附近的谱形和允许能区改变，端点区仅占总衰变率的一小部分。],
)

对物理质量 $m_nu$，先验至少应明确非负的物理域。若依据外部知识或建模约定采用有限上界 $M$，例如
$
  pi(m_nu) prop cases(1 & quad 0<=m_nu<=M, 0 & quad "其它"),
$
应说明 $M$的来源并检查结果对它是否敏感，不能把本次数据得到的上限直接当作事前已知的截断。均匀于 $m_nu$和均匀于 $m_nu^2$也是不同的先验选择。

实际端点拟合有时以 $m_nu^2$作为便于计算的带符号参数，统计涨落可能给出负的无约束最佳值；这不等于物理质量平方为负。与前面的负信号问题一样，最佳估计、物理边界和区间构造应分别交代。

== 本章小结

似然固定数据、比较参数，最大化给出模型内的最佳参数点，并不自动检验模型是否正确。不变性不等于无偏性；有限样本的偏倚、方差和有效性要按模型评价。

统计误差来自估计量的抽样分布，可由解析计算、重复模拟或局部Hessian估计。信息不等式给出正则条件下的方差下界；大样本似然通常近似二次，但参数相关、物理边界和非对称性会改变误差与置信区域的解释。

扩展似然利用总数信息，分箱似然利用区间频数；两者都须按实际采样方案归一化，并检查信息损失。拟合优度另需参考分布，偏差与Pearson统计量的 $chi^2$近似依赖计数和拟合条件。测量并合使用不等精度权重，Bayes推断使用先验信息；相关误差、参数化及物理域都应明确。
