#import "@preview/scripst:1.1.2": *

// 对照资料：第10讲-特征函数，共19页。
#pagebreak(weak: true)

= 特征函数

第九章的寿命测量中，单个粒子的衰变时间服从指数分布。若每批只记录平均寿命，许多批实验的平均值会怎样分布？第五章给出它的均值和方差，第九章构造精确置信区间还需要它的尾概率。要从一次测量的密度 $f$ 求出平均值的抽样密度 $g_n$，关键是先求出 $n$ 个随机变量之和的分布。

== 从概率分布到特征函数

=== 概率加权的相位平均

// 第3页。
#definition(subname: [特征函数])[
  对实随机变量 $X$，定义其*特征函数*为
  $
    phi_X (k)=E[e^(i k X)]=E[cos(k X)]+i E[sin(k X)], quad k in RR
  $
  其中 $i^2=-1$。若 $X$ 有密度 $f_X$，则
  $
    phi_X (k)=integral_(-oo)^oo e^(i k x) f_X (x) dif x
  $
  若 $X$ 只取离散值 $x_j$，则 $phi_X (k)=sum_j e^(i k x_j) P(X=x_j)$。
]

每个读数 $x$ 对应复平面上的单位矢量 $e^(i k x)$。固定 $k$，矢量的方向随 $x$ 改变，再按各读数出现的概率取平均。$k=0$ 时全部同向，故 $phi_X (0)=1$。当不同读数的相位相差较大时，矢量可以相互抵消。$k$ 的量纲与 $x$ 互为倒数，$abs(k)$ 越大，越小的读数差就足以产生显著的相位差。

由 $abs(e^(i k X))=1$ 可知特征函数总是存在，且 $abs(phi_X (k))<=1$。由复共轭和支配收敛定理还得到
$
  phi_X (-k)=overline(phi_X (k)), quad lim_(h->0) phi_X (k+h)=phi_X (k)
$
即使 $X$ 没有有限均值，这些性质也成立。用复指数还有一个好处。对两个相加的读数，$e^(i k (x+y))=e^(i k x) e^(i k y)$。这样就把求和问题变成了求两个有界量乘积的期望，后面可以直接利用独立性。

#example(subname: [两个等可能的读数])[
  设 $X$ 以相同的概率取 $a$ 或 $-a$，其中 $a>0$。两个矢量的虚部相消，平均只剩实部
  $
    phi_X (k)=1/2 (e^(i k a)+e^(-i k a))=cos(k a)
  $
  当 $k a=pi/2$ 时，两个矢量方向相反，平均恰为零。再增大 $k$，平均甚至可以为负。特征函数的值描述相位怎样叠加，它没有概率密度所要求的非负性。
]

#figure(
  image("pic/chap10/phase-average.svg", width: 92%),
  caption: [单位圆上两个箭头的端点对应两个可能的读数。等概率平均取连线的中点，红点在实轴上的位置给出 $cos(k a)$。],
)

对连续密度，特征函数就是它的 Fourier 变换。本文正变换取正号，逆变换取负号。若 $phi_X$ 绝对可积，由反演公式得到密度的一个连续版本
$
  f_X (x)=1/(2 pi) integral_(-oo)^oo e^(-i k x) phi_X (k) dif k
$
一般地，*概率分布与它的特征函数一一对应*。即使上述积分不能按通常的绝对收敛积分来算，只要认出了某个分布的特征函数，就唯一确定了分布。离散的整数计数也适用，例如从 $phi_N (k)$ 提取第 $m$ 个 Fourier 系数就得到
$
  P(N=m)=1/(2 pi) integral_(-pi)^pi e^(-i k m) phi_N (k) dif k
$

=== 独立求和与卷积

// 第4–5页。
平移和改变尺度可直接代入定义。对实常数 $a,b$，
$
  phi_(a X+b)(k)=e^(i k b) phi_X (a k)
$
例如平移只改变相位，特征函数的模保持不变。若只记录模，便丢失了分布的位置。

#theorem(subname: [独立随机变量的和])[
  设 $X_1,dots,X_n$ 相互独立，允许有不同的分布。令 $Z=sum_(j=1)^n X_j$，则
  $
    phi_Z (k)=product_(j=1)^n phi_(X_j)(k)
  $
]

#proof[
  若各变量有密度 $f_j$，独立性使联合密度分解为乘积。又因指数中的和可拆成指数函数的积，
  $
    phi_Z (k) & =integral dots integral
                exp(i k sum_(j=1)^n x_j) product_(j=1)^n f_j (x_j) dif x_1 dots dif x_n \
              & =product_(j=1)^n (integral_(-oo)^oo e^(i k x_j) f_j (x_j) dif x_j)
                =product_(j=1)^n phi_(X_j)(k)
  $
  直接对 $product_j e^(i k X_j)$ 取期望并利用独立性，可将结论推广到任意分布。
]

以 $Z=X+Y$ 为例。固定和为 $z$，若 $X$ 取值 $x$，则 $Y$ 应取值 $z-x$。对所有这样的配对积分，得到*卷积*
$
  f_Z (z)=(f_X ast f_Y)(z)
  =integral_(-oo)^oo f_X (x) f_Y (z-x) dif x
$
因而密度的卷积在 Fourier 变换后成为普通乘法。反过来，要得到和的密度，只需对 $phi_Z (k)=phi_X (k) phi_Y (k)$ 做一次逆变换。

#note[
  变量相加时，相位相加，复指数相乘。独立性保证乘积的期望等于期望的乘积。例如 $Y=X$ 时，$phi_(X+Y)(k)=phi_X (2k)$。把同一读数抄两次再平均，原有的测量误差不会减小。
]

现在令 $X_j$ 独立同分布，单次密度为 $f(x;theta)$，简写为 $f_theta (x)$。对和 $S_n=sum_(j=1)^n X_j$ 与样本平均 $overline(X)=S_n/n$，有
$
  phi_(S_n)(k)=[phi_X (k)]^n, quad
  phi_(overline(X))(k)=[phi_X (k/n)]^n
$
记 $f_theta^(ast n)$ 为 $f_theta$ 的 $n$ 重卷积。从 $S_n$ 到 $overline(X)$ 还需变换密度的自变量，因此
$
  g_n (u;theta) & =n f_theta^(ast n)(n u) \
                & =1/(2 pi) integral_(-oo)^oo e^(-i k u) [phi_X (k/n)]^n dif k
$
第二行在反演公式适用时成立。第一行的因子 $n$ 来自 $dif (n u)=n dif u$，保证总概率仍为 1。对任意有限的 $n$，第一行都给出了样本平均的精确密度。

=== 原点附近的导数与矩

// 第5、9页。
若 $E[abs(X)^m]<oo$，可把对 $k$ 的前 $m$ 阶导数移入期望。每求导一次，指数函数就多出一个因子 $i X$，故
$
  phi_X^((m))(k) & = E[(i X)^m e^(i k X)], \
  phi_X^((m))(0) & = i^m E[X^m]=i^m mu'_m
$
即使逆变换很难计算，也可直接求出第八章所用的代数矩。特别地，
$
  E[X]=-i phi'_X (0), quad
  "Var"[X]=-phi''_X (0)-(E[X])^2
$
对于中心化后的变量 $X-mu$，原点的一阶导数为零，二阶导数为 $-sigma^2$。因此，中心化后特征函数实部在原点的曲率大小直接给出原变量的方差。

== 常用分布及其运算

=== Gauss 分布与独立误差的合成

// 第6、9、11页。
设 $X tilde "Gauss"(mu,sigma^2)$，其中第二个参数为方差。将密度代入特征函数的定义，在指数中配方，
$
  - (x-mu)^2/(2 sigma^2) + i k x
  =- (x-mu-i sigma^2 k)^2/(2 sigma^2)+i mu k-1/2 sigma^2 k^2
$
于是
$
  phi_X (k) & =e^(i mu k-(sigma^2 k^2)/2)
              integral_(-oo)^oo 1/sqrt(2 pi sigma^2)
              exp(- (x-mu-i sigma^2 k)^2/(2 sigma^2)) dif x \
            & =exp(i mu k-1/2 sigma^2 k^2)
$
配方后的积分路径相对实轴平移了一个纯虚常数。被积函数在整个复平面解析，固定 $k$ 时，连接两条路径的竖边积分随实部趋于正负无穷而消失，故可把路径移回实轴。余下的积分就是归一化的 Gauss 积分。

对上式求导可直接核对均值和方差
$
   phi'_X (k) & =(i mu-sigma^2 k) phi_X (k), \
  phi''_X (k) & =[(i mu-sigma^2 k)^2-sigma^2] phi_X (k)
$
故 $-i phi'_X (0)=mu$，$-phi''_X (0)=mu^2+sigma^2$，减去均值的平方得到 $sigma^2$。

#example(subname: [两个独立 Gauss 量的和])[
  设 $X,Y$ 分别具有均值 $mu_X,mu_Y$ 和方差 $sigma_X^2,sigma_Y^2$。若二者独立且均服从 Gauss 分布，令 $Z=X+Y$，则
  $
    phi_Z (k) & =phi_X (k) phi_Y (k) \
              & =exp(i(mu_X+mu_Y)k-1/2 (sigma_X^2+sigma_Y^2) k^2)
  $
  因此 $Z$ 也服从 Gauss 分布，均值相加，方差相加。若 $Y$ 是独立的零均值读出误差，则峰中心不动，宽度从 $sigma_X$ 增至 $sqrt(sigma_X^2+sigma_Y^2)$。若两项相关，方差还须加 $2"Cov"(X,Y)$，仅知两个边缘分布为 Gauss 也不能确定和的形状。
]

=== Poisson 计数与稀有事例极限

// 第7、10页。
设 $N$ 服从均值为 $nu$ 的 Poisson 分布。按可能的计数值求和，利用指数函数的幂级数，
$
  phi_N (k) & =sum_(m=0)^oo e^(i k m) e^(-nu) nu^m/(m!)
              =e^(-nu) sum_(m=0)^oo (nu e^(i k))^m/(m!) \
            & =exp[nu(e^(i k)-1)]
$
两个独立的 Poisson 计数相加仍是 Poisson 计数，因为相乘时指数中的 $nu$ 直接相加。这解释了第九章中独立信号和本底的总计数模型。

再考虑 $M$ 次独立试验。每次以概率 $p$ 成功，单次成功指示变量的特征函数为 $1-p+p e^(i k)$，故总成功次数 $N_M$ 的特征函数为
$
  phi_(N_M)(k)=[1+p(e^(i k)-1)]^M
$
取 $M arrow oo$，$p=nu/M arrow 0$，保持期望次数 $M p=nu$ 不变，则
$
  [1+nu/M (e^(i k)-1)]^M arrow exp[nu(e^(i k)-1)]
$
这给出了二项分布的 Poisson 极限。这里用了 *Lévy 连续性定理*，若一列特征函数逐点收敛到某个在原点连续的函数，极限就是一个概率分布的特征函数，原来的随机变量依分布收敛到该分布。

=== 常用变换对

// 第8页。
下表中离散变量列出概率质量，连续变量列出密度。只在指定范围内取非零值的分布，其范围外的概率质量或密度均取零。

#{
  set text(size: 11pt)
  table(
    columns: (0.82fr, 2.38fr, 1.6fr),
    align: horizon + center,
    inset: (x: 3pt, y: 6pt),
    stroke: none,
    table.hline(),
    table.header([分布], [概率质量或密度], [特征函数 $phi(k)$]),
    table.hline(stroke: 0.4pt),
    [二项], [$binom(M, m) p^m (1-p)^(M-m)$], [$[1+p(e^(i k)-1)]^M$],
    [Poisson], [$e^(-nu) nu^m/(m!)$], [$exp[nu(e^(i k)-1)]$],
    [均匀], [$1/(beta-alpha), quad alpha<=x<=beta$], [$(e^(i beta k)-e^(i alpha k))/(i k(beta-alpha))$],
    [指数], [$xi^(-1)e^(-x/xi), quad x>=0$], [$1/(1-i k xi)$],
    [Gauss], [$1/sqrt(2 pi sigma^2) e^(-(x-mu)^2/(2 sigma^2))$], [$e^(i mu k-(sigma^2 k^2)/2)$],
    [$chi^2_r$], [$(x^(r\/2-1)e^(-x/2))/(2^(r\/2) Gamma(r\/2)), quad x>0$], [$(1-2i k)^(-r\/2)$],
    [标准 Cauchy], [$1/(pi(1+x^2))$], [$e^(-abs(k))$],
    table.hline(),
  )
}

二项计数 $m=0,dots,M$，Poisson 计数 $m=0,1,dots$。均匀分布的特征函数在 $k=0$ 处按极限取 1。$chi^2_r$ 中的 $r$ 是自由度。标准 Cauchy 分布的特征函数在原点有尖点，一阶导数不存在，这与它没有有限均值一致。

== 中心极限定理

=== 涨落的尺度与样本量

// 第12–14页。
设 $X_j$ 相互独立，均值为 $mu_j$，方差为 $sigma_j^2$。为观察各项之和在期望附近的涨落，定义
$
  Y_(n j)=(X_j-mu_j)/sqrt(n), quad
  Z_n=sum_(j=1)^n Y_(n j)
$
于是 $E[Y_(n j)]=0$，$E[Y_(n j)^2]=sigma_j^2/n$。若各项有相同方差 $sigma^2>0$，则
$
  "Var"[Z_n]=sum_(j=1)^n sigma^2/n=sigma^2
$
原来 $n$ 个独立变量的和具有 $sqrt(n) sigma$ 量级的涨落。除以 $sqrt(n)$ 后，随着 $n$ 增大，分布仍有有限的非零宽度，才便于比较形状。

若变量独立同分布，$Z_n=sqrt(n)(overline(X)-mu)$。大数定律描述 $overline(X)$ 向 $mu$ 的集中。中心极限定理把已缩小的偏差放大 $sqrt(n)$ 倍，研究这种涨落服从什么分布。

=== 从小参数展开到极限分布

先看各阶矩在乘积中的作用。若可逐项取期望并且级数收敛到原特征函数，在原点附近有
$
  phi_(Y_(n j))(k) & =sum_(m=0)^oo (phi_(Y_(n j))^((m))(0))/(m!) k^m
                     =sum_(m=0)^oo (i k)^m/(m!) E[Y_(n j)^m] \
                   & =1-(sigma^2 k^2)/(2n)
                     - (i k^3)/(3! n^(3\/2)) E[(X_j-mu_j)^3]+dots
$
独立性给出 $phi_(Z_n)(k)=product_(j=1)^n phi_(Y_(n j))(k)$。一次项因减去均值而消失。每个二次项为 $1/n$ 量级，累积 $n$ 次仍留下有限贡献。若三阶绝对中心矩有统一上界，二次项以后的余项在每个因子中至多为 $O(n^(-3\/2))$，总影响至多为 $1/sqrt(n)$ 量级。

实际上，对于独立同分布的变量，只需有限方差。这可以从原点附近的二阶展开直接证明。

#theorem(subname: [独立同分布的中心极限定理])[
  若 $X_j$ 独立同分布，$E[X_j]=mu$，$0<"Var"[X_j]=sigma^2<oo$，则
  $
    sqrt(n) (overline(X)-mu) arrow^d "Gauss"(0,sigma^2), quad
    (overline(X)-mu)/(sigma/sqrt(n)) arrow^d "Gauss"(0,1)
  $
]

#proof[
  记 $W=X_1-mu$。由原点的前两阶导数，
  $
    phi_W (t)=1-1/2 sigma^2 t^2+o(t^2), quad t arrow 0
  $
  固定 $k$，令 $t=k/sqrt(n)$，独立求和给出
  $
    phi_(Z_n)(k) & =[phi_W (k/sqrt(n))]^n \
                 & =[1-(sigma^2 k^2)/(2n)+o(1/n)]^n
                   arrow e^(-(sigma^2 k^2)/2)
  $
  这里 $o(1/n)$ 乘以 $n$ 后趋于零。极限为零均值、方差 $sigma^2$ 的 Gauss 特征函数，由 Lévy 连续性定理得到结论。
]

各 $X_j$ 分布不同时，即使方差相同，仍需控制每一项的大涨落。更一般地，令 $s_n^2=sum_(j=1)^n sigma_j^2$，用 $s_n$ 标度化中心化的和。一条充分条件是对任意 $epsilon>0$，都有
$
  1/s_n^2 sum_(j=1)^n
  E[(X_j-mu_j)^2 bold(1)_{abs(X_j-mu_j)>epsilon s_n}] arrow 0
$
这是 *Lindeberg 条件*。指示函数挑出单项偏差超过整个和的标准差某个固定比例的事例，要求它们对总方差的相对贡献趋于零。满足这一条件时，$sum_j (X_j-mu_j)/s_n$ 依分布趋于标准 Gauss 分布。

#example(subname: [平均后仍有长尾的情形])[
  若每次独立测量均服从标准 Cauchy 分布，则
  $
    phi_(overline(X))(k)=[e^(-abs(k/n))]^n=e^(-abs(k))
  $
  样本平均与单次读数有完全相同的分布。大偏差足以抵消平均带来的缩小，均值和方差也不存在。使用 $sigma/sqrt(n)$ 之前应先检查单次测量的尾部。
]

== 寿命估计量的抽样分布与置信区间

=== 指数分布的和

// 第15–17页。
回到粒子寿命的测量。设各粒子的固有衰变时间 $X_j$ 独立同分布，忽略本底、时间分辨率和选择效率的影响。将第九章的平均寿命 $tau$ 记作 $xi>0$。单次密度与极大似然估计量分别为
$
  f(x;xi)=1/xi e^(-x/xi), quad x>=0, quad
  hat(xi)=1/n sum_(j=1)^n X_j
$
每重复一次实验就得到 $n$ 个衰变时间和一个新的 $hat(xi)$。固定 $xi$，要求的是 $hat(xi)$ 的抽样密度 $g_n (u;xi)$。

直接积分得到单个衰变时间的特征函数
$
  phi_X (k)
  =integral_0^oo e^(i k x) 1/xi e^(-x/xi) dif x
  =1/(1-i k xi)
$
令 $S_n=n hat(xi)$，则 $phi_(S_n)(k)=(1-i k xi)^(-n)$。对 $z>0$ 做逆变换得到
$
  f_(S_n)(z)
  =1/(2 pi) integral_(-oo)^oo e^(-i k z)/(1-i k xi)^n dif k
  =z^(n-1)/((n-1)! xi^n) e^(-z/xi)
$
对于 $z<0$ 密度为零。这个结果也可以用正变换核对。令 $c=1/xi-i k$，其实部为正，反复分部积分给出
$
  integral_0^oo z^(n-1) e^(-c z) dif z=((n-1)!)/c^n
$
两边除以 $(n-1)! xi^n$，右边恰好是 $(1-i k xi)^(-n)$。根据特征函数的唯一性，这就确定了上面的密度，$n=1$ 时也可直接验证。

=== 从和到平均寿命

// 第17页。
代入 $z=n u$，连同变量变换的 Jacobian 因子，得到
$
  g_n (u;xi)
  = f_(S_n)(n u) abs((dif z)/(dif u))
  = (n^n u^(n-1))/((n-1)! xi^n) e^(-(n u)/xi), quad u>0
$
这正是形状参数为 $n$、尺度参数为 $xi/n$ 的 Gamma 分布。$hat(xi)$ 的均值为 $xi$，方差为 $xi^2/n$。对 $n>1$，令 $(partial ln g_n)/(partial u)=0$ 可知峰位为 $(1-1/n)xi$。曲线的最高处在均值左侧，因为少数很晚才衰变的粒子会拉长右尾。

#figure(
  image("pic/chap10/lifetime-mean.png", width: 53%),
  caption: [固定 $xi=4$，每批分别测量 $n=2,5,10,20$ 个粒子。横轴为每批算出的 $hat(xi)$，纵轴为抽样密度。随 $n$ 增大，峰位从 2 移向 4，标准差按 $4/sqrt(n)$ 缩小。],
)

同一现象还可以从特征函数直接看出。将 $hat(xi)$ 中心化并标准化，令 $T_n=sqrt(n)(hat(xi)-xi)/xi$，则
$
  phi_(T_n)(k)=e^(-i k sqrt(n)) (1-i k/sqrt(n))^(-n)
$
在原点附近取 $ln 1=0$ 的连续分支。对固定 $k$，当 $n$ 增大时，
$
  ln phi_(T_n)(k)=-i k sqrt(n)-n ln(1-i k/sqrt(n))
  =-k^2/2-(i k^3)/(3 sqrt(n))+O(1/n)
$
一次项相消，二次项给出标准 Gauss 分布。三次项反映有限样本的偏斜。由于 $E[T_n]=0$，$ln phi_(T_n)$ 与 $phi_(T_n)$ 在原点的三阶导数相同，由此得偏度 $E[T_n^3]=2/sqrt(n)$。

=== 用抽样分布反演区间

// 第18页。
把实际测得的平均寿命记为 $u_0=hat(xi)_("obs")$。沿用第九章的记号，预先指定高值尾概率 $gamma_R$ 和低值尾概率 $gamma_L$。对候选平均寿命 $a,b$ 分别要求
$
  gamma_R & = P_a (hat(xi)>=u_0)=integral_(u_0)^oo g_n (u;a) dif u, \
  gamma_L & = P_b (hat(xi)<=u_0)=integral_0^(u_0) g_n (u;b) dif u
$
若真寿命很短，测到 $u_0$ 这么大的平均值就很少见，所以高值尾确定下限 $a$。反过来，真寿命很长时低值尾确定上限 $b$。

求解的关键是消掉未知的尺度。把 $hat(xi)$ 除以真寿命 $xi$，再乘上 $2n$，令 $W=(2n hat(xi))/xi$。在 $g_n$ 中代入 $u=(xi w)/(2n)$，得到
$
  f_W (w)=xi/(2n) g_n ((xi w)/(2n);xi)
  =w^(n-1)/(2^n Gamma(n)) e^(-w/2), quad w>0
$
这正是自由度为 $2n$ 的 $chi^2$ 密度。$W$ 同时含有观测量和未知参数，其分布却与 $xi$ 无关，这样的量称为*枢轴量*。沿用第九章的 $F_d$，记 $q_r=F_(2n)^(-1)(r)$，则
$
  P_xi (q_(gamma_L) <= (2n hat(xi))/xi <= q_(1-gamma_R))=1-gamma_L-gamma_R
$
固定观测值 $u_0$，将不等式对 $xi$ 反解，可得精确区间
$
  [a,b]=[(2n u_0)/q_(1-gamma_R), (2n u_0)/q_(gamma_L)]
$

#figure(
  image("pic/chap10/lifetime-interval.png", width: 54%),
  caption: [固定 $u_0=1$，改变样本量。圆点是 68.3% 等尾置信区间的上下端点，三角形是 $u_0 plus.minus u_0/sqrt(n)$。同一横坐标上的两个圆点给出一次区间估计。],
)

取 $n=5$、$u_0=1$，令 $gamma_R=gamma_L=0.1585$，精确区间约为 $[0.698,1.761]$，加减一个估计标准误差则为 $[0.553,1.447]$。两者在上限的差别尤其明显。较大的候选寿命同时意味着较大的抽样标准差，观测到较短的平均时间仍有一定可能。随 $n$ 增大，抽样分布变得近似对称，区间内标准差随参数的变化也变小，两种做法逐渐接近。将 $u_0$ 换为第九章中的 $0.85$，两端各取 $1-Phi(1)$，即可复现那里的精确区间。

== 分辨率对测量谱的影响

// 第19页小结，并衔接第11章的响应函数。
平均寿命的计算从单次测量出发，求许多随机量相加后会看到什么分布。在探测器中还常遇到反向的问题。设真实物理量为 $Y$，测量值为 $X=Y+Z$，其中读出误差 $Z$ 独立于 $Y$。若误差密度为 $f_Z$，在探测效率为 1 且没有本底时，
$
  f_X (x)=integral f_Z (x-y) f_Y (y) dif y, quad
  phi_X (k)=phi_Y (k) phi_Z (k)
$
若误差服从均值为零、标准差为 $sigma$ 的 Gauss 分布，则 $phi_Z (k)=e^(-(sigma^2 k^2)/2)$。小 $abs(k)$ 处这个因子接近 1，保留了谱的整体轮廓。大 $abs(k)$ 处它很小，对应于精细结构被抹平。

#figure(
  image("pic/chap10/resolution.svg", width: 97%),
  caption: [等权双峰谱与 Gauss 分辨率的卷积。蓝线为真实量 $Y$，红线为测量量 $X$。左图为密度，右图为相应的实特征函数。横轴分别以同一物理量的单位及其倒数计。],
)

图中两个真实峰的中心在 $plus.minus 1$，各自标准差为 $0.3$。把章首两点分布的 $a$ 取为 1，再给每个点叠加独立的 Gauss 展宽。由独立求和公式，$phi_Y (k)=cos(k) e^(-(0.3^2 k^2)/2)$。取 $sigma=1$，每个峰的标准差增至 $sqrt(0.3^2+1) approx 1.04$，两个峰合为一个宽峰。

实际只有 $n$ 个读数。用样本平均估计测量谱的特征函数，再除去分辨率的影响，会得到
$
  hat(phi)_X (k)=1/n sum_(j=1)^n e^(i k X_j), quad
  hat(phi)_Y (k)=(hat(phi)_X (k))/(phi_Z (k))
$
每个相位因子的模长都是 1，故 $E[abs(e^(i k X)-phi_X (k))^2]=1-abs(phi_X (k))^2$。对 $n$ 个独立事例取平均，均方偏差缩小为原来的 $1/n$。在 $phi_Z (k)!=0$ 处再作除法，得到
$
  E[abs(hat(phi)_Y (k)-phi_Y (k))^2]
  =(1-abs(phi_X (k))^2)/(n abs(phi_Z (k))^2)
$
在 $k=3$ 处要除以 $e^(-9/2)$，测量中统计涨落的均方根随之放大约 90 倍。即使分辨率函数完全已知，有限事例也会限制能恢复的细节。

== 本章小结

特征函数把独立求和变为乘法。原点附近的导数给出矩，缩放后在原点附近的展开解释了中心极限定理。若要确定小样本的尾概率，还可以保留完整的特征函数，通过反演或辨认分布得到精确的抽样密度。

从寿命测量到探测器读出，正向计算都用到了卷积。反过来从测量谱推断真实谱，除以很小的响应因子会放大涨落。下一章将讨论在一般的探测器响应下怎样解谱，并估计恢复出来的谱有多大的不确定度。
