#import "@preview/scripst:1.1.2": *

// 第11讲-解谱法，第1–3页。以下页码均指 2026-12-13 版。
#pagebreak(weak: true)

= 解谱法

设一束粒子的能量在两个端点之间均匀分布。即使每次测量都没有系统性的高估或低估，有限的能量分辨率仍会把一些事例移到两个端点外。于是，单次测量的误差可以是无偏的，测得的能谱却会改变形状。如果已通过模拟或标定知道探测器会怎样改变一个谱，能否从实测谱推断入射粒子的能谱？

#figure(
  grid(
    columns: (1fr, 1fr, 1fr),
    gutter: 0.6em,
    image("pic/chap11/pulse-true.png", width: 100%),
    image("pic/chap11/resolution.png", width: 100%),
    image("pic/chap11/pulse-smeared.png", width: 100%),
  ),
  caption: [从左到右为矩形脉冲、测量误差的分布和展宽后的脉冲。中图的横轴是测量值减真值，卷积使两条陡边变缓。],
)

第十章中，有限分辨率能把两个窄峰合成一个宽峰。矩形脉冲的边沿变缓，也可以用同一个卷积解释。记真值为 $Y$，观测值为 $X$。若 $X=Y+Z$，测量误差 $Z$ 与 $Y$ 独立，且每个事例都能被记录，则
$
  f_X (x)=integral f_Z (x-y) f_Y (y) dif y, quad
  phi_X (k)=phi_Y (k) phi_Z (k)
$
要恢复脉冲的陡边，恰好需要那些被分辨率压低的高频分量。第十章已经看到，用测量谱的特征函数除以很小的 $phi_Z (k)$ 会放大统计涨落。如果分辨率还随能量改变，连这种简单的除法也不再适用。*解谱法*（unfolding）要解决的正是怎样在有限统计量下，估计探测器作用前的分布，并说明其中哪些细节有数据支持。

== 从真实谱到观测谱

=== 连续响应与分箱

// 第4–7页。
真实探测器的分辨率往往随能量变化，而且有些事例会漏掉。定义*响应函数* $R(x|y)$，使给定真值 $y$ 时，事例被记录并落入 $[x,x+dif x]$ 的概率为 $R(x|y) dif x$。它的量纲是观测量单位的倒数。对全部观测范围 $cal(X)$ 积分得到效率
$
  epsilon(y)=integral_(cal(X)) R(x|y) dif x <= 1
$
按每个产生的信号事例计，观测谱为
$
  f_"meas" (x)=integral R(x|y) f_"true" (y) dif y
$
这里 $f_"true"$ 归一到 1，$f_"meas"$ 的积分等于平均效率。若要得到已被记录的信号事例的条件密度，还需除以该平均效率。仅当响应只依赖 $x-y$ 时，这一积分才具有通常的卷积形式。

若已知 $f_"true" (y;bold(theta))$ 的函数形式，可以把它代入上式，用极大似然法估计少数参数 $bold(theta)$。当我们不愿预设峰的数目、位置和形状时，可以先指定分箱，把各箱的期望事例数作为待估参数。

#grid(
  columns: (1.32fr, 1fr),
  gutter: 1em,
  align: left + horizon,
  [#newpara()
    设真实空间分成 $M$ 个区间 $B_j$，产生的信号总数的期望为 $mu_"tot"$，则
    $
       p_j & = integral_(B_j) f_"true" (y) dif y, \
      mu_j & = mu_"tot" p_j, quad sum_(j=1)^M mu_j=mu_"tot"
    $
    若同时估计总量与形状，共有 $M$ 个参数。若只估计概率 $p_j$，归一化条件留下 $M-1$ 个独立的形状参数。
  ],
  figure(
    image("pic/chap11/bin-integral.png", width: 90%),
    caption: [第 $j$ 箱的期望计数来自对该区间积分。],
  ),
)
#newpara()
把观测空间分成 $N$ 个区间 $A_i$，记 $n_i$ 为第 $i$ 箱的计数，$nu_i=E[n_i]$ 为其期望，$beta_i$ 为其中的预期本底。各向量均写作列向量。用 $bold(n)_"obs"$ 表示实际取得的整张直方图。

观测分箱取决于仪器的读出方式，真实分箱取决于希望报告的物理量，二者不必相同。即使两边都用等宽能量区间，一个能量接近分界线的事例也可能被重建到邻箱。为追踪这种迁移，先固定它来自哪个真实箱，再记录它最终落到哪个观测箱。

#definition(subname: [响应矩阵与正向折叠])[
  响应矩阵（反应矩阵）$R$ 有 $N$ 行、$M$ 列。每列描述一个真实箱的事例将如何分配到各观测箱
  $
    R_(i j) = P(X in A_i, "被记录" | Y in B_j), quad
    epsilon_j=sum_(i=1)^N R_(i j)
  $
  第 $j$ 箱贡献给第 $i$ 箱的平均事例数是 $R_(i j) mu_j$。叠加各真实箱及本底，得到
  $
    nu_i=sum_(j=1)^M R_(i j) mu_j+beta_i, quad
    E[bold(n)]=bold(nu)=R bold(mu)+bold(beta)
  $
  在给定物理模型和探测器条件时，$bold(mu)$ 和 $bold(nu)$ 固定，重复实验发生涨落的是 $bold(n)$。
]

#figure(
  grid(
    columns: (0.9fr, 1fr),
    gutter: 0.7em,
    align: center + horizon,
    image("pic/chap11/double-true.png", width: 70%), image("pic/chap11/double-measured.png", width: 70%),
  ),
  caption: [左图是真实双峰谱 $bold(mu)$，右图是观测期望 $bold(nu)$ 和一次实验的计数 $bold(n)$。两峰之间的谷被填高，来自相邻箱的事例迁移。两条观测曲线间的差异来自统计涨落。],
)

效率由列和给出，漏失概率为 $1-epsilon_j$。即使 $epsilon_j=1$，非对角元仍可使峰展宽。把所有观测箱相加，可分辨迁移与漏失的影响
$
  sum_i (nu_i-beta_i)=sum_j epsilon_j mu_j
$
纯迁移改变形状而保持总数，随 $y$ 变化的效率则会同时改变两者。

#figure(
  image("pic/chap11/efficiency.png", width: 90%),
  caption: [左图中效率随真值的增大而降低，右图中高端的峰因而损失了更多事例。若只用一个平均效率修正，峰高之比仍会有偏。],
)

实际用 Monte Carlo 模拟得到 $R_(i j)$ 时，分母为在 $B_j$ 内产生的信号数，分子为其中通过选择且重建在 $A_i$ 内的数目。分母包括漏掉的事例。若只在通过选择的事例中求比例，得到的是给定已被记录时的迁移概率，还要乘以 $epsilon_j$。对 $p_j>0$ 的箱，准确的分箱平均为
$
  R_(i j)=1/p_j integral_(B_j) f_"true" (y)
  (integral_(A_i) R(x|y) dif x) dif y
$
这说明探测器本身即使已校准，有限箱宽下的响应矩阵也可能依赖模拟中各箱内部的谱形。可改变模拟谱的权重，检查这种依赖对结果的影响。

=== 先明确要比较的物理量

// 第7–8页。
若要检验一个给定的理论谱 $bold(mu)(bold(theta))$，直接把理论预言折叠到观测空间，比较 $bold(nu)(bold(theta))$ 和 $bold(n)_"obs"$ 即可。这样既保留了原始计数的统计模型，也不必先把观测数据反演一遍。
$
  bold(mu) = bold(mu)(bold(theta)), quad
  E[bold(n)] = bold(nu) = R bold(mu) + bold(beta)
$
对独立的 Poisson 计数，省略与 $bold(mu)$ 无关的项，有
$
    P(n_i;nu_i) & = (nu_i^(n_i))/(n_i !) e^(-nu_i), \
    L(bold(mu)) & = product_(i=1)^N P(n_i;nu_i), \
  ell(bold(mu)) & = ln L(bold(mu)) = sum_(i=1)^N (n_i ln nu_i-nu_i)
$
若可用多元 Gauss 近似，且计数协方差矩阵 $V$ 已知、固定并可逆，则
$
  V_(i k)="Cov"(n_i,n_k), quad
  chi^2=(bold(n)-bold(nu))^TT V^(-1)(bold(n)-bold(nu))
$
此时 $ell=-chi^2/2+"常数"$。若条件化于观测总数，各箱计数会相关，可直接用多项分布，或只在独立的形状变量上构造 $chi^2$。

解谱的价值在于让不同实验的结果可以在相同的物理定义下比较，也便于检验将来提出的理论。若响应资料散失，将来就很难用新理论与观测直方图比较。发表解谱结果时还应保留响应、分箱、效率、本底、完整协方差以及解谱所加的约束，说明哪些结构仍受方法选择影响。

== 直接求逆及其统计代价

=== 无偏性与信息下界

// 第9、11–12页。
先假设 $N=M$，$R$ 可逆，且 $R$ 和 $bold(beta)$ 已知。独立 Poisson 似然按每个 $nu_i$ 分别最大化似然
$
  ell=sum_i (n_i ln nu_i-nu_i)
$
在 $hat(nu)_i=n_i$ 处取最大值，零计数时取边界值零。若允许按线性关系自由反解，就得到
$
  hat(bold(mu))=R^(-1)(bold(n)-bold(beta))
$
若某些分量为负，该解不符合真实计数期望非负的要求。此时要在物理区域内重新最大化似然，简单地将负数置零通常不能解出这一受约束问题。

对于未截断的线性反解，期望与协方差可以精确地写出
$
        E[hat(bold(mu))] & = R^(-1)(bold(nu)-bold(beta))=bold(mu), \
  U="Cov"(hat(bold(mu))) & = R^(-1) V (R^(-1))^TT
$
当 $V_(i k)=delta_(i k) nu_i$ 时，
$
  U_(j l)=sum_(i=1)^N (R^(-1))_(j i) (R^(-1))_(l i) nu_i
$
这正是第六章中信息不等式取等号的一个例子。对 $nu_i>0$ 的内部点，
$
                             (partial ell)/(partial mu_j) & =sum_i R_(i j) (n_i/nu_i-1), \
  I_(j l)=-E[(partial^2 ell)/(partial mu_j partial mu_l)] & =sum_i (R_(i j) R_(i l))/nu_i
$
从而 $I=R^TT V^(-1) R$，直接求逆得 $I^(-1)=U$。这里达到 Rao–Cramér–Fréchet 下界的是上述特定模型中的无偏反解。若探测器对某种谱形变化极不敏感，该方向的信息很小，连无偏估计的方差下界也会很大。

为了减小方差，必须引入一些偏置量，我们采取策略：接受小的偏置量(系统误差)以换取大幅减小方差(统计误差)。

#figure(
  image("pic/chap11/inverse.png", width: 67%),
  caption: [上排为真实期望与折叠后的期望，下排为一次观测和直接求逆的结果。注意右下角纵轴另有 $times 10^2$ 的倍率。观测谱中的细小起伏，在反解后成为正负交替的大振荡。],
)

=== 为什么相邻箱会反向涨落

// 第9–11页。
当真实分箱比探测器分辨率还细时，相邻两列响应可能极为相似。把一个真实箱的计数加大，同时从隔壁减去近似相同的计数，观测期望几乎不变。反过来，同一张观测谱便容许差别很大的真实谱。

#figure(
  grid(
    columns: (1fr, auto, 1fr),
    gutter: 1em,
    align: center + horizon,
    image("pic/chap11/fine-true.png", width: 79%),
    [$arrow.r.long^R$],
    image("pic/chap11/fine-measured.png", width: 79%),
  ),
  caption: [左图的交替细结构在右图中已经很弱。若精确知道 $bold(nu)$ 且 $R$ 可逆，可以还原它。实验中只能将含统计涨落的 $bold(n)$ 代入反解。],
)

#example(subname: [两箱之间的迁移])[
  两个真实箱均无漏失和本底，事例以概率 $r$ 被分到另一箱。此时
  $
    R=mat(1-r, r; r, 1-r), quad
    cases(nu_1+nu_2=mu_1+mu_2, nu_1-nu_2=(1-2r)(mu_1-mu_2))
  $
  总数不受影响，反演两箱之差却要除以 $1-2r$。设两个观测箱的计数相互独立，均服从 Poisson 分布。若 $r != 1/2$，则
  $
    "Var"(hat(mu)_1-hat(mu)_2)=(nu_1+nu_2)/(1-2r)^2
  $
  例如 $r=0.45$ 时，总计数期望为 $10^4$，观测差的标准差为 100，反演后差的标准差达到 1000。若实测 $(n_1,n_2)=(5050,4950)$，反解得 $(hat(mu)_1,hat(mu)_2)=(5500,4500)$。两箱相差 1000，看似很大，实际只偏离等高假设一个标准差。两箱反向涨落的程度可由协方差看出
  $
    "Cov"(hat(mu)_1,hat(mu)_2)
    = (nu_1+nu_2)/4 (1-1/(1-2r)^2)
  $
  当 $r=1/2$ 时，两列完全相同。即使知道精确的观测期望，也只能确定总量。
]

一般地，对 $R$ 作奇异值分解。设 $bold(v)_a$ 和 $bold(u)_a$ 分别为一对单位右、左奇异向量，$s_a$ 为对应奇异值。由 $R bold(v)_a=s_a bold(u)_a$ 及 $R^TT bold(u)_a=s_a bold(v)_a$ 得
$
  bold(u)_a^TT (bold(nu)-bold(beta))=s_a bold(v)_a^TT bold(mu)
$
当 $s_a>0$ 时，反演会将这一方向上的统计误差乘以 $1/s_a$。极小的奇异值对应不稳定的方向，零奇异值对应完全无法从观测区分的方向。第十章卷积问题中的高频分量，在这里有了矩阵形式的对应物。

== 逐箱修正因子

// 第13–15页。
当真值和观测值采用同一分箱时，可以在模拟中逐箱比较产生谱 $bold(mu)^"MC"$ 与经过探测器和选择条件的信号谱 $bold(nu)^"MC"=R bold(mu)^"MC"$。后者不含本底。对 $nu_i^"MC">0$ 的箱，定义
$
  C_i=mu_i^"MC"/nu_i^"MC", quad
  hat(mu)_i=C_i (n_i-beta_i)
$
若把 $C_i$ 与 $beta_i$ 视为已知，统计协方差为 $U_(i j)=C_i C_j V_(i j)$。特别地，$U_(i i)=C_i^2 V_(i i)$。修正因子常为 1 的量级，因而不会像病态求逆那样强烈地放大统计涨落。效率很低或模拟分母很小时，这一优点会消失。

复原矩形脉冲时，要特别留意边缘。探测器的响应在真值范围外仍然非零，用这张脉冲谱导出的修正因子会把模拟所设定的边界带到结果中。

#example(subname: [恢复矩形脉冲])[
  #figure(
    grid(
      columns: (1fr, auto, 1fr, auto, 1fr),
      gutter: 0.4em,
      align: center + horizon,
      image("pic/chap11/pulse-true.png", width: 100%),
      [$÷$],
      image("pic/chap11/pulse-smeared.png", width: 100%),
      [$=$],
      image("pic/chap11/factor.png", width: 100%),

      image("pic/chap11/pulse-data.png", width: 100%),
      [$times$],
      image("pic/chap11/factor.png", width: 100%),
      [$=$],
      image("pic/chap11/pulse-corrected.png", width: 100%),
    ),
    caption: [上排用模拟中的真实谱与展宽谱逐箱相除，下排将实测谱逐箱乘以修正因子。],
  )
  脉冲内部，迁入与迁出近似抵消。边缘以内的事例会向外迁移，外侧却没有等量事例补入，故修正因子在边缘内侧增大。若模拟假定某个外侧箱的真实计数恰为零，而迁入使分母非零，该箱的修正因子就是零。即使数据真的含有一条延伸到那里的尾巴，修正后它也会消失。
]

记 $nu_i^"sig"=nu_i-beta_i=sum_j R_(i j) mu_j$。对于 $nu_i^"sig">0$，偏倚（偏置）为
$
  b_i & = E[hat(mu)_i]-mu_i = C_i nu_i^"sig"-mu_i \
      & = (mu_i^"MC"/nu_i^"MC"-mu_i/nu_i^"sig") nu_i^"sig"
$
无迁移时 $R_(i j)=epsilon_j delta_(i j)$，于是 $nu_i^"sig"=epsilon_i mu_i$，修正因子就是效率的倒数。存在迁移时，分母依赖周围各箱的谱形。即使效率已知，也不能一般地用 $epsilon_i mu_i$ 代替 $nu_i^"sig"$。当模拟和真实谱只相差整体归一化时，两个比值仍相等。

逐箱修正算得快，在箱宽达到分辨率的几倍、谱形变化缓慢时很实用，常见于事例形状变量的研究。若要用修正后的结果检验生成模拟的同一模型，必须注意修正会把结果拉向该模型。改变模拟谱的峰宽、位置和尾部再作检验，可以估计这一模型依赖带来的系统误差。

== 正规化解谱

=== 似然与附加约束

// 第16–18页。
直接求逆让每个观测箱都得到精确拟合，逐箱修正则可能写入模拟谱的细节。另一条途径是先问，若允许拟合质量稍有下降，哪些尖锐结构仍是数据必需的？

设在所考虑的参数域中，对数似然的最大值为 $ell_"max"$。允许的候选谱满足 $ell(bold(mu))>=ell_"max"-Delta ell$。若 Poisson 模型能取到 $hat(bold(nu))=bold(n)$，则
$
  2(ell_"max"-ell)=2 sum_i (nu_i-n_i+n_i ln (n_i/nu_i))
$
其中 $n_i=0$ 时最后一项按零处理。这个量衡量预言与实测计数的偏离。允许少量偏离，就不必把每一个随机凸起都解释成真实谱中的窄峰。

#definition(subname: [正规化（正则化）解谱])[
  用函数 $S(bold(mu))$ 度量对候选谱的偏好。在允许的似然下降范围内选取 $S$ 尽可能大的谱。把似然限制用乘子引入，常写为在 $mu_j>=0$ 下最大化
  $
    Phi(bold(mu))=alpha ell(bold(mu))+S(bold(mu)), quad alpha>=0
  $
  这里 $alpha$ 是*数据项的权重*。给定 $S$ 时，可扫描 $alpha$，求出相应的似然下降量。若写成最小化 $-ell+tau P$，其中 $P=-S$，则 $tau=1/alpha$（$alpha>0$）。
]

当 $alpha arrow oo$ 时，趋向相同约束下的极大似然解。若 $alpha=0$，仅凭 $S$ 和约束选谱，可能有多个解。固定总量且唯一的最优形状完全由规则指定时，这个形状的统计方差为零，却可能有很大偏倚。若总量也从数据估计，归一化仍会涨落。

为使拟合的总事例数与观测一致，可以另加约束。记 $n_"tot"=sum_i n_i$，引入 Lagrange 乘子 $lambda$，令
$
  phi.alt(bold(mu), lambda)=alpha ell(bold(mu))+S(bold(mu))
  +lambda (n_"tot"-sum_i nu_i)
$
于是 $(partial phi.alt)/(partial lambda)=0$ 给出
$
  sum_i nu_i=sum_j epsilon_j mu_j+sum_i beta_i=n_"tot"
$
拟合的观测总量因而是其真期望的无偏估计。若效率为常数 $epsilon>0$，还可直接得到 $hat(mu)_"tot"=(n_"tot"-sum_i beta_i)/epsilon$。当效率随真值变化时，等式只约束效率加权的总量。若观测总数低于已知本底之和，此约束与信号非负不相容，应保留计数的似然涨落。

=== Tikhonov 规则

// 第19–20页。
若物理上预期真实谱在一定尺度内平滑，可抑制导数过大的解。对连续函数取#footnote[A. N. Tikhonov，Sov. Math. Dokl. *5* (1963) 1035。]
$
  S[f_"true"]=-integral ((dif^k f_"true" (y))/(dif y^k))^2 dif y, quad k=1,2,dots
$
一阶导数惩罚斜率，二阶导数惩罚斜率的变化。取常用的 $k=2$，等宽分箱下把固定的箱宽和归一化因子吸收到权重中，得到
$
  (D bold(mu))_j & = mu_j-2mu_(j+1)+mu_(j+2), quad j=1,dots,M-2, \
     S(bold(mu)) & = -norm(D bold(mu))^2
                   =-sum_(j=1)^(M-2) (mu_j-2mu_(j+1)+mu_(j+2))^2
$
直线谱的二阶差分为零，交替升降的谱却受到很强的惩罚。这解释了为什么二阶规则能保留一定斜率。最外两箱没有居中的三点差分，边界处理会影响结果。不等宽分箱时，应先区分箱内计数和单位区间的密度，再按实际间距构造差分。

当 $ell=-chi^2/2+"常数"$ 且 $V$ 固定时，取 $alpha>0$，先不加总数和非负约束。最大化 $Phi$ 等价于最小化
$
  1/2 (bold(n)-R bold(mu)-bold(beta))^TT V^(-1)(bold(n)-R bold(mu)-bold(beta))
  +1/alpha norm(D bold(mu))^2
$
第一项惩罚折叠后与数据的差异，第二项惩罚真实谱的弯曲。对 $bold(mu)$ 求导，令梯度为零，得到
$
  (R^TT V^(-1) R + 2/alpha D^TT D) hat(bold(mu))
  =R^TT V^(-1)(bold(n)-bold(beta))
$
设左边括号内的矩阵为 $K$。若它可逆，记 $T=K^(-1)R^TT V^(-1)$，便可直接看见方差和偏倚从哪里来
$
  hat(bold(mu)) & = T (bold(n)-bold(beta)), \
              U & = T V T^TT, quad bold(b)=(T R-I_M)bold(mu)
$
其中 $I_M$ 是 $M$ 阶单位阵。若真实谱满足 $D bold(mu)=0$，此处的偏倚为零。若存在窄峰，峰顶往往会被压低，附近各箱则可能被抬高。即使解对数据完全线性，偏倚依然可以存在。高能物理中常见的实现包括 Blobel 的 RUN 程序和 Höcker 等人的奇异值分解（SVD）解谱法。

=== 最大熵规则

// 第21–22页。
另一种选择来自信息论。若落在第 $j$ 箱的概率为 $p_j$，观察到该结果提供的信息量为 $-ln p_j$，它的期望就是熵。对 $mu_"tot">0$ 定义#footnote[参见 Ann. Rev. Astron. Astrophys. *24* (1986) 127。]
$
  S(bold(mu))=H(bold(p))=-sum_(j=1)^M p_j ln p_j,
  quad p_j=mu_j/mu_"tot", quad 0 ln 0 equiv 0
$
全部集中在一个箱时 $H=0$。在 $sum_j p_j=1$ 下，熵是凹函数，令 $-ln p_j-1$ 对各箱相同即得最大值点 $p_j=1/M$，此时 $H=ln M$。

还可把熵理解为微观排布数的对数。设有 $m$ 个可区分事例，各箱整数占据数为 $m_j$，$p_j=m_j/m$。用 Stirling 公式，
$
  ln frac(m!, product_j m_j !) approx m ln m-sum_j m_j ln m_j=m H(bold(p))
$
因而在总量固定时，最大熵（MaxEnt）倾向于选择可由更多排布实现的分布。

#note[
  熵只看各箱概率的大小，交换两个箱的位置不会改变它。把高箱和低箱交错排列，与把高箱排到一起，最大熵规则给出相同的 $S$，二阶差分却能区分两者。等概率也只在等宽分箱时对应平坦的密度。

  若采用 Bayes 解释，在固定 $alpha>0$ 和给定参数测度下，当 $pi(bold(mu)) prop exp(S(bold(mu))/alpha)$ 能定义合适的先验时，最大化 $Phi$ 等价于求后验众数。这里进入对数先验的是 $S/alpha$。以下仍用重复实验中的偏倚和方差评价解谱结果。
]

== 方差、偏倚与正规化参数

=== 从观测计数的涨落推到解谱结果

// 第23–24页。
对于 Poisson 似然或最大熵规则，估计量 $hat(bold(mu))=bold(h)(bold(n))$ 一般是非线性的。用误差传递求解谱结果的协方差，需要知道每个观测箱多一个事例会怎样改变各真实箱。即使写不出 $bold(h)$ 的显式形式，也可以对决定它的方程求导。

先固定 $alpha$、$R$ 和 $bold(beta)$。保留总数约束，把未知量与乘子合成 $bold(z)=(mu_1,dots,mu_M,lambda)^TT$。假设最优谱在非负约束的内部且解局部唯一，驻点条件为
$
  F_a (bold(z),bold(n))=(partial phi.alt)/(partial z_a)=0,
  quad a=1,dots,M+1
$
在观测数据和相应的解处，定义
$
  A_(a b)=(partial^2 phi.alt)/(partial z_a partial z_b), quad
  B_(a i)=(partial^2 phi.alt)/(partial z_a partial n_i)
$
$A$ 是 $(M+1) times (M+1)$ 矩阵，$B$ 是 $(M+1) times N$ 矩阵。令 $bold(epsilon)=R^TT bold(1)_N$ 为效率向量，$bold(1)_N$ 的每个分量均为 1。将乘子对应的行列单独写出，
$
  A=mat(H, -bold(epsilon); -bold(epsilon)^TT, 0),
  quad B=mat(G; bold(1)_N^TT)
$
其中 $H$ 和 $G$ 分别为对真实谱的二阶导数矩阵和对真实谱、数据的混合导数矩阵。总数约束中 $mu_j$ 前的系数为 $-epsilon_j$，效率为 1 时才简化成 $-1$。若不用总数约束，删去相应的行和列即可。

对独立 Poisson 计数，利用 $(partial nu_i)/(partial mu_j)=R_(i j)$，在 $hat(nu)_i>0$ 时有
$
  H_(j l) & = -alpha sum_i (n_i R_(i j) R_(i l))/(hat(nu)_i^2)
            +(partial^2 S)/(partial mu_j partial mu_l), \
  G_(j i) & = alpha R_(i j)/hat(nu)_i,
            quad hat(bold(nu))=R hat(bold(mu))+bold(beta)
$
扰动观测计数以后，新的解仍要满足驻点条件。把 $bold(F)=bold(0)$ 展开到一阶得到
$
  A dif hat(bold(z))+B dif bold(n)=bold(0)
$
因此，当 $A$ 可逆时，$dif hat(bold(z))=-A^(-1)B dif bold(n)$。只取前 $M$ 个分量，定义灵敏度矩阵 $J$，则
$
                 J_(j i) & =(partial hat(mu)_j)/(partial n_i)=-(A^(-1)B)_(j i), quad j=1,dots,M, \
  hat(bold(mu))(bold(n)) & approx hat(bold(mu))_"obs"+J(bold(n)-bold(n)_"obs"), \
                       U & approx J V J^TT
$
乘子的涨落不属于谱的协方差。对独立 Poisson 计数，可用 $hat(nu)_i$ 估计 $V$ 的对角元。若多个箱被约束在零处，微小扰动可能改变哪些约束起作用，此时需用重复模拟检验线性近似。

=== 偏倚怎样估计

// 第24–25页。
定义 $bold(b)=E[bold(h)(bold(n))]-bold(mu)$。若在平均数据附近作一阶近似，$E[bold(n)-bold(nu)]=bold(0)$，故 $bold(b) approx bold(h)(bold(nu))-bold(mu)$。真实谱未知时，暂以 $hat(bold(mu))_"obs"$ 作为真谱，折叠得到 $hat(bold(nu))$，再把这个没有统计涨落的期望谱送进相同的解谱过程。这样得到一个偏倚估计
$
  hat(bold(b)) & = bold(h)(hat(bold(nu)))-hat(bold(mu))_"obs" \
               & approx J(hat(bold(nu))-bold(n)_"obs")
$
解谱后再折叠，一般无法逐箱重现实测数据。上式把这部分差异沿灵敏度矩阵传回真实空间。对于无约束的精确求逆，$hat(bold(nu))=bold(n)_"obs"$，相应的估计为零。

这一估计有两个限制。首先，用拟合谱代替真谱本身就有误差。其次，线性展开忽略了估计量作为数据函数的曲率，不能保证偏倚估计本身无偏。

#note[
  若某个窄峰已被平滑掉，把平滑后的谱当作真值再试一遍，无法检验那个窄峰损失了多少。应另选有物理动机的谱形做*闭合检验*。给定已知真谱 $bold(mu)^*$，从 $R bold(mu)^*+bold(beta)$ 生成许多组带涨落的数据。逐次解谱，用解的平均值与 $bold(mu)^*$ 之差估计偏倚，用各次结果的散布估计协方差。再改变峰位、峰宽或尾部，检验结论是否稳健。
]

=== 选择数据项权重

// 第25页。
当 $alpha$ 太大时，数据中的随机起伏容易被还原为细结构，方差增大。$alpha$ 太小时，解受到附加规则的强烈影响，真实的细结构也可能被抹去。以第 $j$ 箱为例，将误差拆成相对自身期望的涨落和偏倚，交叉项的期望为零，因而
$
  E[(hat(mu)_j-mu_j)^2]=U_(j j)+b_j^2
$
可以对多个 $alpha$ 值分别解谱，用估计的方差和偏倚构造平均均方误差及其加权形式，选取使相应量最小的 $alpha$
$
      hat("MSE") & = 1/M sum_(j=1)^M (hat(U)_(j j)+hat(b)_j^2), \
  hat("MSE")_"w" & = 1/M sum_(j=1)^M (hat(U)_(j j)+hat(b)_j^2)/hat(mu)_j
$
普通均方误差更容易受到高计数箱绝对误差的支配。加权式用 Poisson 方差的尺度衡量误差，要求各 $hat(mu)_j>0$，低计数箱的权重需谨慎处理。

另一种准则是比较偏倚估计与它自身的统计误差。记 $W="Cov"(hat(bold(b)))$。在线性近似下，若把 $J$ 视为固定，由 $dif hat(bold(nu))=R J dif bold(n)$ 得
$
  W approx D_b V D_b^TT, quad D_b=J(R J-I_N)
$
其中 $I_N$ 是 $N$ 阶单位阵。可寻找使下式近似成立的 $alpha$
$
  chi_b^2=sum_(j=1)^M hat(b)_j^2/hat(W)_(j j) approx M
$
若偏倚估计以零为中心，各项在各自方差尺度上的均方约为 1。这个准则只要求各箱平均达到此量级，不保证每个箱的偏倚都小。由于箱间相关、方差需要估计，不能直接把 $chi_b^2$ 当成自由度为 $M$ 的拟合优度统计量。若分母为零，该项也无法使用。

这些准则衡量的损失不同，没有普遍最优的选择。上面的 $J V J^TT$ 对应预先固定的 $alpha$。若实际依靠数据选 $alpha$，则每次闭合检验都应重新执行选择步骤，以计入这一步带来的额外涨落。同样，有限模拟统计量、效率校准和本底估计的不确定度也需要传播。

== 从解谱结果读出物理信息

// 第26–28页。
#example(subname: [同一双峰谱的两种正规化])[
  #figure(
    image("pic/chap11/tikhonov.png", width: 85%),
    caption: [二阶 Tikhonov 规则。三行依次采用加权均方误差最小、均方误差最小和 $chi_b^2 approx M$。左列比较估计谱与真谱，右列给出各箱偏倚估计及其误差。],
  )
  两个峰与中间的谷在三种选择下都能辨认。若只看左列，几条谱线几乎重合。右列放大了它们的差别，第二行的两个峰附近偏低，中间的谷附近偏高，正是抑制曲率会留下的偏倚。

  #figure(
    image("pic/chap11/maxent.png", width: 88%),
    caption: [最大熵规则。上排取均方误差最小，下排取 $chi_b^2 approx M$，两列的含义同上图。],
  )
  上排的偏倚在峰顶附近为负，在谷底附近为正，体现了熵对较均匀分配的偏好。下排的偏倚估计相对误差棒较小，但误差棒也明显变长。若要用第 $j$ 箱和第 $l$ 箱的峰谷之差判断两个峰能否分开，其方差为
  $
    "Var"(hat(mu)_j-hat(mu)_l)=U_(j j)+U_(l l)-2U_(j l)
  $
  单看两根误差棒就会遗漏相关项。若两箱负相关，忽略它会低估差值的统计误差。
]

还可以回到前面两箱的例子，直接算出平滑的代价。记 $d=mu_1-mu_2$，$q=n_1-n_2$，$a=1-2r != 0$，则 $E[q]=a d$。只看这个差值，在大计数下作 Gauss 近似，把方差 $v=nu_1+nu_2$ 视为已知，暂不加非负约束。取一阶差分惩罚 $d^2$，最小化
$
  alpha/(2v) (q-a d)^2+d^2
$
令导数为零，得到
$
  hat(d)=w q/a, quad w=(alpha a^2)/(alpha a^2+2v)
$
代入 $E[q]=a d$ 和 $"Var"(q)=v$，得到
$
  E[hat(d)]-d=(w-1)d, quad "Var"(hat(d))=(w^2 v)/a^2
$
当 $w=1/2$ 时，方差降为直接反解的四分之一，但估计的峰谷差平均只有真值的一半。对前面的 $(5050,4950)$，直接反解得到 $1000 plus.minus 1000$，平滑后得到 $500 plus.minus 500$。两者距零都是一个标准差。误差棒变短的同时，想测的差值也被压小了。

若以均方误差衡量对 $d$ 的估计，固定 $w$ 时有
$
  "MSE"(hat(d))=(1-w)^2 d^2+w^2 v/a^2, quad
  w_"opt"=d^2/(d^2+v/a^2)
$
第二式由对 $w$ 求导得到。真实两箱等高时，强制等高就没有偏倚。若真实差值远大于直接反解的标准差，最优的 $w$ 接近 1。最优权重恰好依赖未知的 $d$，这也是要用多种可能的真谱做闭合检验的原因。

#example(subname: [从一维谱到二维图像])[
  将真实像素和观测像素各自编号，点扩散函数就给出了响应矩阵的一列。一个理想点源经过仪器后会向邻近像素扩散。最大熵规则不用指定一维的箱顺序，容易推广到二维和更高维，常用于天文图像重建。在适当条件下，对孤立点源也可获得较小的偏倚。

  #figure(
    image("pic/chap11/maxent-image.png", width: 66%),
    caption: [从上到下为原图、模糊图和解谱图。右列是左图箭头所在第 36 行的光强。展宽使相邻尖峰合并，解谱后部分峰重新分开，峰高和细节仍有差别。],
  )
]

== 本章小结

// 第29页。
解谱始终从 $bold(nu)=R bold(mu)+bold(beta)$ 出发。$R$ 的每一列说明一个真实箱在探测器中留下怎样的分布，两列越相似，数据就越难辨别相应的两个真实箱。直接求逆会放大两箱之差的涨落。逐箱修正依赖模拟中的谱形，正规化则把对斜率、曲率或熵的要求写入目标函数。比较方法时，要同时检查统计方差与引入的偏倚。

检验给定理论时，可将它折叠到观测空间。若要让解谱结果可供其他实验使用，还需报告协方差和所加的约束。已知响应使我们能预言任一候选谱的观测结果，能否反推某一细节还取决于响应对它的灵敏度和数据的统计精度。

下一章测量稀有衰变的分支比 $cal(B)$。若有 $N_K$ 个母粒子，且信号的归一化谱形 $p_j$ 已由理论给定，则 $mu_j=N_K cal(B) p_j$。将它代入正向方程，
$
  nu_i=N_K cal(B) cal(A)_i+beta_i, quad cal(A)_i=sum_j R_(i j) p_j
$
这里 $cal(A)_i$ 表示一个信号事例被选中并落入第 $i$ 个观测区的概率。即使 $R$ 不可逆，只要有非零接受度且本底受到独立约束，仍可用各区的计数联合估计同一个 $cal(B)$。这时最重要的是在看到候选事例之前确定哪些区域要计数，以及如何估计其中的本底。
