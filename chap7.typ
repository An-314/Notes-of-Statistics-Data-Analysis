#import "@preview/scripst:1.1.2": *

// 来源：第7讲-最小二乘法，2026-11-22版，共35页。
// 公式按随机量、观测值、真参数及拟合值之间的关系重新表述。
#pagebreak(weak: true)

= 最小二乘法

前一章从观测数据的联合分布构造似然。本章从数据与模型的*残差*出发，用测量协方差给残差定权，再调整模型参数使加权平方和最小。在已知协方差的 Gauss 模型中，这恰好给出极大似然估计。残差平方和的最小位置、谷底附近的曲率和谷底高度，分别回答最佳参数、统计误差和拟合优度三个问题。

数据的随机矢量记为 $bold(Y)$、实际读数为 $bold(y)$，模型参数记为 $bold(theta)$，模型预言为 $bold(lambda)(bold(theta))$。$V$ 是观测量的协方差矩阵，$U$ 是参数估计量的协方差矩阵。$N$ 表示观测点或区间数，$m$ 表示待估参数数目，$K$ 表示独立等式约束数。

== 已知协方差的最小二乘估计

=== 残差与 Gauss 似然

// 来源：第3—5页。
在已知的设计点 $x_i$ 上观测响应 $Y_i$，其均值为
$
  E[Y_i] = lambda_i=lambda(x_i; bold(theta))
$
当各响应独立且服从 Gauss 分布，令 $sigma_i^2="Var"[Y_i]$，联合密度为
$
  f(bold(y);bold(theta))
  =product_(i=1)^N 1/(sqrt(2 pi) sigma_i)
  exp(-(y_i-lambda_i)^2/(2 sigma_i^2))
$
由 $sigma_i$ 已知且与 $bold(theta)$ 无关，取对数后只保留随参数变化的项
$
  ell(bold(theta))=-1/2 chi^2(bold(theta))+"const", quad
  chi^2(bold(theta))=sum_(i=1)^N (y_i-lambda_i)^2/sigma_i^2
$
同样大小的残差在测量越精确时贡献越大。

联合 Gauss 测量允许相关。若 $V_(i j)="Cov"(Y_i,Y_j)$ 组成的矩阵 $V$ 正定，则
$
  f(bold(y);bold(theta))
  =1/((2 pi)^(N/2) sqrt(det(V))) exp(-1/2 bold(r)^TT V^(-1) bold(r)),
  quad bold(r)=bold(y)-bold(lambda)(bold(theta))
$
在固定 $V$ 时，$-2ell$ 与以下目标只差常数。

#figure(
  image("pic/chap7/weighted-points.png", width: 50%),
  caption: [已知设计点、带误差的响应与拟合曲线。改变曲线参数会改变各点的残差。],
)

#definition(subname: [最小二乘估计])[
  对给定的 $V$，定义残差平方和
  $
    chi^2(bold(theta))=bold(r)^TT V^(-1) bold(r)
    =sum_(i,j=1)^N r_i (V^(-1))_(i j) r_j, quad
    bold(r)=bold(y)-bold(lambda)(bold(theta))
  $
  在允许的参数空间内使它最小的解记为 $hat(bold(theta))$，观察到的最小值记为 $chi_("min")^2$。将 $bold(y)$ 换成随机矢量 $bold(Y)$，同一规则就给出随机估计量，再由观测模型确定它的抽样分布。
]

这个定义也适用于非 Gauss 观测，只要给出了适当的误差权重。许多由大量独立贡献形成的测量误差可以用 Gauss 近似，正态性仍需结合数据来源判断。

=== 线性模型、正规方程与方差

// 来源：第5—8页。
*线性*指预言对待估参数是线性的，即
$
  lambda(x; bold(theta))=sum_(j=1)^m a_j (x) theta_j
$
基函数 $a_j (x)$ 本身可以是 $x$ 的非线性函数。令设计矩阵 $A_(i j)=a_j (x_i)$，则 $bold(lambda)=A bold(theta)$。在实际设计点上 $A$ 必须列满秩，各参数才可分别确定。

目标函数是关于参数的二次式
$
  chi^2(bold(theta))=(bold(y)-A bold(theta))^TT V^(-1) (bold(y)-A bold(theta))
$
其梯度及正规方程为
$
               nabla_theta chi^2 & =-2 A^TT V^(-1) (bold(y)-A bold(theta)) \
  A^TT V^(-1) A hat(bold(theta)) & = A^TT V^(-1) bold(y)
$
因此最小二乘解为
$
  hat(bold(theta))=B bold(y), quad
  B=(A^TT V^(-1) A)^(-1) A^TT V^(-1)
$
它是观测值的线性函数。由 $B A=I$，若真实均值为 $E[bold(Y)]=A bold(theta)$，则 $E[B bold(Y)]=bold(theta)$。误差传播给出
$
  U_(i j)="Cov"(hat(theta)_i,hat(theta)_j), quad
  U=B V B^TT=(A^TT V^(-1) A)^(-1)
$

#theorem(subname: [Gauss-Markov 定理])[
  在线性均值模型、正确的固定协方差及列满秩条件下，最佳线性无偏估计是
  $
    hat(bold(theta))=B bold(Y), quad
    B=(A^TT V^(-1) A)^(-1) A^TT V^(-1)
  $
  对任意线性无偏规则 $B' bold(Y)$，有 $B' A=I$。令 $D=B'-B$，则 $D A=0$、$B V D^TT=0$，从而
  $
    "Cov"(B' bold(Y))=U+D V D^TT
  $
  后一项半正定，所以任意参数线性组合的方差均无法由其他线性无偏规则降低。这一结论只需一、二阶矩。
]

#proof[
  设 $hat(theta)_i=bold(b)_i^TT bold(Y)$，$hat(theta)_j=bold(b)_j^TT bold(Y)$，则
  $
    "Cov"(hat(theta)_i,hat(theta)_j)
    =bold(b)_i^TT V bold(b)_j
    =bold(b)_i^TT V (bold(b)_j-D bold(b)_j)
    =bold(b)_i^TT V bold(b)_j-bold(b)_i^TT V D bold(b)_j
  $
  后一项为零，因为 $D A=0$ 且 $B' A=I$。因此
  $
    "Cov"(B' bold(Y))=U+D V D^TT
  $
  对任意非零向量 $bold(c)$，有
  $
    bold(c)^TT D V D^TT bold(c)
    =(D^TT bold(c))^TT V (D^TT bold(c))>=0
  $
  因此 $D V D^TT$ 半正定。
]

=== 曲率、误差线与联合区域

// 来源：第7—11页。
最优点的梯度为零。线性模型的 Hessian 矩阵
$
  pdv(, vb(theta))(pdv(chi^2, vb(theta))) = - 2 pdv(, vb(theta))(A^TT V^(-1) (bold(y)-A bold(theta))) = 2 A^TT V^(-1) A = U^(-1)
$
为常数，二阶展开是精确恒等式
$
  chi^2(bold(theta))-chi_("min")^2
  =(bold(theta)-hat(bold(theta)))^TT U^(-1)(bold(theta)-hat(bold(theta)))
$
即
$
  1/2 (partial^2 chi^2)/(partial theta_i partial theta_j)=(U^(-1))_(i j)
$
#newpara()

上面的展开式可以给出
$
  chi^2 (hat(bold(theta)) plus.minus hat(sigma)_(hat(bold(theta)))) = chi_("min")^2+1
$
只有一个自由参数时，令 $chi^2=chi_("min")^2+1$，两个交点是 $hat(theta) plus.minus sqrt(U_(1 1))$。与上一章的图像法对应，Gauss 对数似然在这两点较峰值下降 $1/2$。

多参数时，扫描 $Delta chi^2=1$ 得到误差椭圆。沿坐标轴投影到 $theta_j$ 得 $hat(theta)_j plus.minus sqrt(U_(j j))$，等价于固定 $theta_j$ 并在剩余参数上重新最小化。两参数相关系数为 $rho_(i j)=U_(i j)/sqrt(U_(i i) U_(j j))$，由椭圆主轴的方向与轴长共同决定。由联合 Gauss 模型，单参数的这个误差区间覆盖率约为 $68.3%$，两参数的同一椭圆联合覆盖率约为 $39.3%$。若要给出 $m$ 个自由参数的联合覆盖区域，应选 $chi_m^2$ 的相应分位点作阈值。

#figure(
  grid(
    columns: (1fr, 1fr, 1fr),
    gutter: 0.55em,
    align: horizon,
    image("pic/chap7/polynomial-fits.png", width: 100%),
    image("pic/chap7/constant-parabola.png", width: 100%),
    image("pic/chap7/linear-ellipse.png", width: 100%),
  ),
  caption: [多项式拟合、单参数的 $chi^2$ 扫描，以及双参数的 $Delta chi^2=1$ 误差椭圆。右图的轴向切线间距给出各参数的剖面误差。],
)

#example(subname: [同一组五点的多项式拟合])[
  如上图，取 $lambda(x; bold(theta))=sum_(j=0)^d theta_j x^j$，比较 $d=0,1,4$。水平线拟合得 $hat(theta)_0=2.66 plus.minus 0.13$、$chi_("min")^2=45.5$，抛物线扫描的 $+1$ 交点给出误差。直线拟合得 $hat(theta)_0=0.93 plus.minus 0.30$、$hat(theta)_1=0.68 plus.minus 0.10$、$U_(0 1)=-0.028$、$hat(rho)approx -0.90$、$chi_("min")^2=3.99$。误差与相关系数取了显示精度的舍入。五个系数的四次插值曲线通过全部五点，$chi_("min")^2=0$，也用尽了残差自由度。

  $chi^2_"min"$值的大小反映了数据与假设之间的符合程度，可以用来检验拟合优度。
]

== 非线性最小二乘

// 来源：第12、32—33页。
若模型无法在所选参数下写成
$
  lambda(x; bold(theta))=sum_(j=1)^m a_j (x) theta_j = A bold(theta)
$
最小值通常须数值求解。令
$
  F(bold(theta))=chi^2(bold(theta)) = (bold(y)-bold(lambda)(bold(theta)))^TT V^(-1) (bold(y)-bold(lambda)(bold(theta)))
$
令 $bold(g)=nabla F$，$G=nabla^2 F$。

可以用Newton迭代法求解。在当前迭代点 $bold(theta)^((k))$ 附近，对位移 $bold(delta)$ 展开
$
  F(bold(theta)^((k))+bold(delta))
  approx F(bold(theta)^((k)))+bold(g)^TT bold(delta)+1/2 bold(delta)^TT G bold(delta)
$
这里 $g_i=(partial F)/(partial theta_i)$、$G_(i j)=(partial^2 F)/(partial theta_i partial theta_j)$，均在 $bold(theta)^((k))$ 处求值。局部梯度近似为 $bold(g)+G bold(delta)$，令其为零得到 Newton 更新
$
  bold(theta)^((k+1))=bold(theta)^((k))-G^(-1) bold(g)
$
若 $G$ 正定，每个非零方向 $bold(d)$ 都有 $bold(d)^TT G bold(d)>0$，故二次近似的驻点是极小点。对正定二次目标，这个展开全域精确，一步即可到达极小点。对一般非线性模型，可以在步长
$
  norm(bold(theta)^((k+1))-bold(theta)^((k)))_2
  =sqrt(sum_(j=1)^m (theta_j^((k+1))-theta_j^((k)))^2)<epsilon
$
时停止，并检查梯度及目标值是否也已收敛。初值远离峰区、曲率近奇异或不正定时，需检查多初值结果或采用阻尼等改进。数值实现通常解线性方程 $G bold(delta)=-bold(g)$。

在极小点附近，若二次近似成立，可以用 $U approx (G/2)^(-1)$ 估计参数协方差，或扫描 $Delta chi^2=1$ 读出剖面误差。非线性较强时两侧交点可不对称。该误差解释取决于局部形状、权重模型及抽样分布，可用重复完整拟合的 Monte Carlo 实验检验。

== 带物理约束的拟合

=== 从观测点到允许的参数空间

// 来源：第13—16、34—35页；运动学拟合见 Yongsheng Zhu，§9.8。
一个事例的 $m$ 个观测读数记为 $bold(x)_("obs")$，其未知真值用 $bold(x)$ 表示。实际问题中会遇到测量量本身要受到某些物理定律的约束。例如，粒子四动量守恒、公共衰变顶点和已知不变质量会限制其中若干组合。所以需要拟合在满足 $K$ 个等式 $bold(psi)(bold(x))=bold(0)$ 的候选点中，寻找最接近实际读数的点。

#definition(subname: [Lagrange 乘子与约束驻点])[
  对 $K$ 个约束各引入一个乘子，合记为 $bold(eta)$。设 $F_x=(partial bold(psi)) / (partial bold(x))$ 是 $K times m$ 的约束 Jacobian 矩阵，构造
  $
    cal(L)(bold(x),bold(eta))
    =(bold(x)-bold(x)_("obs"))^TT V^(-1)(bold(x)-bold(x)_("obs"))
    +2 bold(eta)^T bold(psi)(bold(x))
  $
  令分量偏导数为零，得到
  $
    V^(-1)(bold(x)-bold(x)_("obs"))+F_x^T bold(eta) & = bold(0) \
                                 bold(psi)(bold(x)) & = bold(0)
  $
]

在二维且只有一个约束 $psi=0$ 时，可行方向沿约束曲线的切线。极值点上目标函数沿着这条切线的一阶变化为零，故目标梯度和约束梯度平行，最小目标等高线与约束曲线相切。因而上式给出约束极值的必要条件，实际还须在可行集合上检查所找到的极值。

#figure(
  image("pic/chap7/lagrange-tangent.png", width: 86%),
  caption: [二维等式约束极值。约束曲线与能达到的最低目标等高线相切，两个梯度沿同一法线。],
)

=== 非线性约束的迭代

为了找到最小值，可以通过求微商方法。从当前拟合点 $bold(x)^((k))$ 出发，计算 $bold(psi)^((k))$ 和 $F_x^((k))$。对约束的一阶近似为
$
  bold(psi)^((k))+F_x^((k)) (bold(x)^((k+1))-bold(x)^((k))) & =bold(0) \
$
有
$
  pdv(chi^2, vb(x)) = - 2 V^(-1)(bold(x)_("obs") - bold(x)^((k+1))) + 2 (F_x^((k)))^TT bold(eta)^((k+1)) = bold(0)
$
得到目标的驻点条件
$
  bold(x)^((k+1)) & =bold(x)_("obs")-V(F_x^((k)))^TT bold(eta)^((k+1))
$
联立后消去新拟合点，得到
$
  bold(eta)^((k+1))
  = [F_x^((k)) V (F_x^((k)))^TT]^(-1)
  [bold(psi)^((k))+F_x^((k)) (bold(x)_("obs")-bold(x)^((k)))]
$
再代回第二式更新 $bold(x)$。约束线性且独立时，一次投影满足全部约束；非线性时反复更新，直到平方和的相对变化小于 $epsilon_1$，且每个 $|psi_i|$ 小于相应的容许量 $epsilon_(2,i)$。相对变化可写成 $(|chi_(k+1)^2-chi_k^2|)/max(chi_(k+1)^2, epsilon_0)$，小量 $epsilon_0>0$ 避免目标值接近零时分母不稳定。若各约束量纲不同，先按物理尺度选容许量。

在 Gauss 测量、已知正确协方差和独立线性约束下，重复拟合得到的随机最小值 $Q_("min")$ 服从 $chi_K^2$ 分布。对光滑非线性约束，它是在误差范围内将约束线性化的近似。四动量守恒给四条独立约束时是 4C fit；一个独立质量约束对应 1C fit。顶点拟合按实际独立约束数计数。

#example(subname: [$pi^0$ 质量约束改善动量分辨率])[
  在 $rho^plus.minus arrow pi^plus.minus pi^0$、$pi^0 arrow gamma gamma$ 中，光子的能量误差会传给 $pi^0$ 的重建动量。对每个光子测得 $E_j,theta_j,phi_j$ 及相应标准误差，取 $bold(x)=(E_1,theta_1,phi_1,E_2,theta_2,phi_2)^TT$。若这六项互不相关，$V$ 是六个观测方差组成的对角矩阵。用自然单位
  $
    bold(p)_j=E_j (sin theta_j cos phi_j, sin theta_j sin phi_j, cos theta_j)^TT, \
    E_pi=E_1+E_2, quad bold(p)_pi=bold(p)_1+bold(p)_2
  $
  以 $m_pi=134.9766 "MeV"$ 为此例的固定输入，施加一条不变质量约束
  $
    (E_1+E_2)^2-norm(bold(p)_1+bold(p)_2)_2^2-m_pi^2=0
  $
  亦可将总四动量的质量平方开根后减去 $m_pi$。用修正后的光子四动量和带电 pion 重建 $rho$ 峰，比较质量谱宽度。
]

// 来源：第17—18页。
#figure(
  grid(
    columns: (0.78fr, 1.62fr),
    gutter: 0.8em,
    align: horizon,
    image("pic/chap7/two-photons.png", width: 100%), image("pic/chap7/rho-mass.png", width: 100%),
  ),
  caption: [左为双光子的横向方向示意，右为质量约束前后的 $rho^plus.minus$ 不变质量谱。约束后的谱峰更集中。],
)

== 用最小平方和检验拟合优度

=== 残差自由度

// 来源：第19—22页；参见 Yongsheng Zhu，p. 323。
设均值模型对 $m$ 个参数 $theta_i$ 线性，$N$ 个观测 $y_i$ 服从联合 Gauss 分布
$
  f(bold(y);bold(theta))
  =1/((2 pi)^(N/2) sqrt(det(V))) exp(-1/2 (bold(y)-A bold(theta))^TT V^(-1) (bold(y)-A bold(theta)))\
  chi^2(bold(theta))=(bold(y)-A bold(theta))^TT V^(-1) (bold(y)-A bold(theta))
$
协方差矩阵正定且已知，真均值位于约束模型中。若参数受 $K$ 个独立线性等式约束，且剩下的参数方向均可辨识，则重复拟合所得的随机最小值满足
$
  Q_("min") tilde chi_(n_("dof"))^2, quad n_("dof")=N-m+K
$
原因是用 $V^(-1/2)$ 标准化后，观测的随机误差成为 $N$ 个独立标准 Gauss 分量。拟合从中去掉 $m-K$ 个可自由调节的方向。剩余部分是向正交补空间的投影，其平方长度是 $N-m+K$ 个标准 Gauss 平方的和。等价地，扣除的自由度是约束模型的设计矩阵秩。

#example(subname: [两个观测的残差方向])[
  对 $chi^2=(y_1-mu_1)^2/sigma_1^2+(y_2-mu_2)^2/sigma_2^2$。
  - 若$mu_1,sigma_1,mu_2,sigma_2$已知，$N=2, m=0, K=0$，自由度为 $2$。
  - 若$mu_1,mu_2$待拟合，$N=2, m=2, K=0$，自由度为 $0$。

    拟合结果会使$chi^2_"min" =0$，因为两个观测点本身就是两个待拟合参数的运动学拟合。
  - 若$mu_1,mu_2$待拟合，且有约束$mu_1=mu_2$，$N=2, m=2, K=1$，自由度为 $1$。

    拟合结果会使$chi^2_"min" = (y_1-y_2)^2/(sigma_1^2+sigma_2^2)$，因为两个观测点本身就是两个待修正量的运动学拟合。
]

对于 $m$ 个读数本身就是 $m$ 个待修正量的运动学拟合，$N=m$，自由度等于有效约束数。因此 1C 与 4C 分别对应 1 与 4 个自由度，在引入未测量自由参数或约束不独立时应重新计算。

=== 右尾概率与误差曲率

给定观测值 $q_("obs")=chi_("min")^2$，拟合优度的 $p$ 值是重复整个拟合流程时取得至少这么大最小平方和的概率
$
  p_"obs"=P(Q_("min")>=q_("obs"))
  =integral_(q_("obs"))^oo f_(chi^2)(z;n_("dof")) dif z
$
前面的五点双参数拟合中：
- 直线给出 $q_("obs")=3.99$、$n_("dof")=3$、$p_"obs"approx 0.263$
- 水平线拟合给出 $q_("obs")=45.5$、$n_("dof")=4$、$p_"obs"approx 3.1 times 10^(-9)$
这说明在水平线模型及假定误差下，观察到如此大的偏离极为少见。较小的 $p$ 值提示应检查模型、误差及系统影响。非线性、参数边界、权重估计等都会改变参考分布，需要相应近似或 Monte Carlo 校准。

#figure(
  image("pic/chap7/chi2-toys.png", width: 56%),
  caption: [直线模型下的 1000 次伪实验。每次重新生成数据再拟合，所得最小平方和的直方图与 $chi_3^2$ 密度叠加。],
)

#example(subname: [同一参数误差对应不同拟合优度])[
  水平线拟合时，保持各点的误差棒不变，只调整纵坐标，得到 $hat(theta)_0=2.84 plus.minus 0.13$、$chi_("min")^2=4.48$。原先的结果为 $2.66 plus.minus 0.13$ 与 $45.5$。用各自的最优值对齐横轴后，两条平方和曲线只差一个竖直位移。相同的设计矩阵和协方差决定了相同的曲率与误差，新数据的残差更符合水平线模型。
]

#figure(
  image("pic/chap7/constant-good-fit.png", width: 42%),
  caption: [保持误差棒、调整观测位置后得到的水平线拟合。与原水平线相比，谷底更低，曲率保持相同。],
)

估计量方差量化固定模型下重复拟合的散布，即$theta$分布有多宽，但不会告诉我们假设是否正确；拟合优度 $p$ 衡量数据对该模型的偏离。因而报告参数误差时还应给出最小平方和、自由度和相应的参考分布。

== 直方图的最小二乘拟合

=== 分箱概率与计数方差

// 来源：第23—24页。
在一个有 $N$ 个区间，共填入 $n$ 次的直方图中：设第 $i$ 个区间为 $[x_i^("min"),x_i^("max"))$，概率密度为 $f(x;bold(theta))$。二者给出
$
  p_i (bold(theta))=integral_(x_i^("min"))^(x_i^("max")) f(x;bold(theta)) dif x,
  quad lambda_i (bold(theta))=n p_i (bold(theta))
$
其中 $n=sum_i y_i$ 是观测总计数，$y_i$ 是区间频数，拟合范围内取 $sum_i p_i=1$。最小二乘法拟合使下式有最小值
$
  chi^2 (bold(theta))=sum_i (y_i-lambda_i (bold(theta)))^2/sigma_i^2
$
#newpara()

若总数真的固定，$bold(Y)$ 服从多项式分布，$V_(i j)=n(p_i delta_(i j)-p_i p_j)$。总数约束使 $V bold(1)=bold(0)$。可在 $N-1$ 个独立方向上拟合，或使用多项式似然。若总数是 Poisson 随机变量且事例独立进入各区间，分箱计数为独立 Poisson 变量，此时其方差等于期望。

常见的分箱平方和都是 $sum_i (y_i-lambda_i)^2/sigma_i^2$，但方差的代入规则不同：

- *模型频数定权*（LS，Pearson 形式）取 $sigma_i^2=lambda_i (bold(theta))$，因而权重会随模型参数变化。
- *观测频数定权*（修正最小二乘 MLS，Neyman 形式）取 $sigma_i^2=y_i$，在数据固定后权重固定，却会因较小的观测计数而偏大，遇空箱则无定义。

两种形式的最小统计量在足够高的计数和正则条件下才可用 $chi^2$ 近似。低计数时可直接用 Poisson 或多项式似然，并通过精确参考分布或模拟判断拟合优度。

#figure(
  image("pic/chap7/binned-pdf.png", width: 47%),
  caption: [归一化直方图与拟合密度。用理论密度在每个区间的积分预测计数。],
)

=== 自由归一化的偏倚

把总期望数也作为待拟合参数 $nu$，取
$
  lambda_i = nu p_i (bold(theta))
$
对给定的形状参数，在正的内部解处，两个目标可展开为
$
  chi^2_"LS" & = sum_i (y_i-nu p_i)^2/(nu p_i) \
             & =1/nu sum_i y_i^2/p_i-2n+nu \
$
$
  chi^2_"MLS" & = sum_i (y_i-nu p_i)^2/y_i \
              & =n-2nu+nu^2 sum_i p_i^2/y_i
$
分别对 $nu$ 求导并代回，得到在最优点的数值关系
$
  hat(nu)_"LS"=n+chi_(min,"LS")^2/2,
  quad hat(nu)_"MLS"=n-chi_(min,"MLS")^2
$
前者总是给出不小于 $n$ 的归一化，后者给出不大于 $n$ 的归一化。若二者与形状参数联合拟合，上述恒等式仍适用于内部极小解。分箱多而总统计量小时，这类偏移可占较大比例；MLS 还要求参与计算的区间有正计数。在固定总数的形状拟合中直接用 $n$。在总数随机的归一化 Poisson 模型中，乘积似然对 $nu$ 的项为 $exp(-nu)nu^n$，模型的极大似然估计是 $hat(nu)=n$。

#figure(
  image("pic/chap7/normalization.png", width: 94%),
  caption: [左图允许最小二乘归一化浮动，右图比较固定归一化与扩展极大似然的结果。],
)

#example(subname: [二十个区间的归一化比较])[
  对 $n=400$、$N=20$ 的同一组计数，分别处理归一化可得如下结果。

  #table(
    columns: (1.65fr, 0.7fr, 1.1fr),
    stroke: none,
    inset: 4pt,
    table.hline(stroke: 0.7pt),
    table.header([*拟合方法*], [*平方和*], [*归一化*]),
    table.hline(stroke: 0.4pt),
    [LS，自由 $nu$], [17.1], [$408.5 plus.minus 20.2$],
    [MLS，自由 $nu$], [17.8], [$382.2 plus.minus 19.5$],
    [LS，固定 $nu$], [17.3], [400（固定）],
    [极大似然], [$chi_P^2=17.6$], [$400.0 plus.minus 20.0$],
    table.hline(stroke: 0.7pt),
  )

  极大似然行的 $chi_P^2$ 是在该拟合结果处计算的 Pearson 统计量。其归一化误差由 Poisson 计数给出，约为 $sqrt(400)$。
]

== 不等精度的相关测量并合

=== 协方差已知时的权重

// 来源：第25—26页。
设 $Y_i$ 对同一个常数 $lambda$ 无偏，误差协方差 $V$ 已知且正定。用设计矩阵的一列 $bold(1)$ 拟合共同均值，最小化
$
  chi^2(lambda)=(bold(y)-lambda bold(1))^TT V^(-1)(bold(y)-lambda bold(1))
$
则并合估计与权重为
$
  hat(lambda)=bold(w)^TT bold(y), quad
  bold(w)=(V^(-1) bold(1))/(bold(1)^TT V^(-1) bold(1))
$
权重和为 1，分量 $w_i=(sum_j (V^(-1))_(i j))/(sum_(k,l) (V^(-1))_(k l))$。并合方差等于
$
  sigma_(hat(lambda))^2=bold(w)^TT V bold(w)
  =1/(bold(1)^TT V^(-1) bold(1))
$
由 Gauss-Markov 定理，这是线性无偏估计中的最小方差。独立测量时 $V$ 为对角阵，权重退化为归一化的逆方差权重；若同时满足 Gauss 条件，与极大似然的合并一致。

特别地，设两次测量的标准差为 $sigma_1,sigma_2$，相关系数为 $rho$（$|rho|<1$），并记
$
  V=mat(
    sigma_1^2, rho sigma_1 sigma_2;
    rho sigma_1 sigma_2, sigma_2^2
  ), quad
  D=det(V)=sigma_1^2+sigma_2^2-2rho sigma_1 sigma_2
$
则有
$
            hat(lambda) & =w y_1+(1-w)y_2, quad
                          w=(sigma_2^2-rho sigma_1 sigma_2)/D \
  sigma_(hat(lambda))^2 & =((1-rho^2)sigma_1^2 sigma_2^2)/D
$
加入第二项后，方差倒数的变化为
$
  1/sigma_(hat(lambda))^2-1/sigma_1^2
  =(rho/sigma_1-1/sigma_2)^2/(1-rho^2)>=0
$
因此使用正确协方差时，第二项可提高精度；等号时其权重为零。如果 $rho>sigma_1/sigma_2$，第二个权重 $1-w$ 为负，并合值可落在两读数之外。这种外推可能来自消除共同误差，也对方差和相关假设特别敏感。若两读数是同方差原始数据的部分重叠均值，$rho=c/sqrt(n m)$（$c$ 为共享观测数），且 $c<=min(n, m)$，故两个权重非负。

=== 近完全相关与共同误差消除

// 来源：第27—29页。
#example(subname: [不同尺子的温度修正])[
  两把尺子的读数为 $L_i$，按温度修正得到 $y_i=L_i+c_i (T-T_0)$。若原始读数误差互相独立且与共同温度误差独立，修正后的读数均无偏
  $
    E(y_i)=lambda\
    V_(i j)=V(y_i,y_j)=E((y_i-lambda)(y_j-lambda))=E((L_i-lambda)(L_j-lambda))+c_i c_j E((T-T_0)^2)
  $
  则
  $
    sigma_i^2 & =sigma_(L_i)^2+c_i^2 sigma_T^2, quad V_(1 2)=c_1 c_2 sigma_T^2 \
          rho & =(c_1 c_2 sigma_T^2)/
                sqrt((sigma_(L_1)^2+c_1^2 sigma_T^2)(sigma_(L_2)^2+c_2^2 sigma_T^2))
  $
  因而
  $
    hat(lambda)=
    ((sigma_(L_2)^2+(c_2^2-c_1 c_2)sigma_T^2)y_1
    +(sigma_(L_1)^2+(c_1^2-c_1 c_2)sigma_T^2)y_2)/
    (sigma_(L_1)^2+sigma_(L_2)^2+(c_1-c_2)^2 sigma_T^2)
  $
  #newpara()
  如果温度误差可忽略，估计值在两读数之间。

  若同号且不等的 $c_1,c_2$ 使温度项占主导，$rho$ 接近 1，而
  $
    hat(lambda) approx (c_2 y_1-c_1 y_2)/(c_2-c_1)
  $
  这个组合消去共同温度涨落。若独立尺误差也趋于零，理想模型下方差趋于零；$c_1=c_2$ 时同一温度偏移无法用差异消去。这种情况通常是温度测量极不可靠造成的。
]

#figure(
  image("pic/chap7/ruler-temperature.png", width: 40%),
  caption: [温度与长度的几何示意。$T$ 是测量温度，$T_0$ 是参考温度，$hat(T)$ 是在共同长度假设下与两条温度响应一致的温度。$y_1,y_2$ 在测得温度处不同，外推的并合长度 $hat(lambda)$ 可落在两者之外。],
)

此例的相容性统计量为 $chi_("min")^2=10.7$，自由度只有 1。近奇异问题应先核查观测是否独立取得、误差大小以及共同效应的相关性模型。高度相关时，$V$ 的小特征值会放大舍入及协方差估计误差；直接求逆可能失败，且这一现象可能表现为 ROOT 拟合报告矩阵不可逆。数值求解成功后仍须核查物理假设。实际可通过稳定的方程求解、特征值检查以及显式建模共同扰动来诊断。

=== 未知相关与尺度修正

// 来源：第30页。
如果以报告的独立误差并合得到 $chi_("min")^2>N-1$，首先检查测量是否相容。若主要问题可由全部标准差同倍低估解释，设 $f=chi_("min")^2/(N-1)$ 为*方差*倍率，将 $V$ 乘以 $f$。各权重及中心值原样保留，并合标准误差乘以 $sqrt(f)$，重算后最小平方和为 $N-1$。偏差很大时，单一倍率无法定位误差来源，应单独检查输入是否适合并合。

如果暂按独立处理时 $chi_("min")^2<N-1$，可能存在共同涨落，此时忽略正相关可能低估并合不确定度。在一个等相关模型中，令
$
  V_(i i) (r_c)=sigma_i^2, quad
  V_(i j) (r_c)=r_c sigma_i sigma_j quad (i!=j)
$
每选一个 $r_c$ 都重新求 $hat(lambda)(r_c)$，再解 $chi_("min")^2(r_c)=N-1$，最后计算该 $V(r_c)$ 下的并合方差。等相关矩阵必须满足 $-1/(N-1)<r_c<1$ 才正定。这样的方程未必在允许区间内有解或有唯一解，一个小的最小平方和也可能只是统计涨落；拟合优度不能单独确定真实的相关结构。

== 本章小结

// 来源：第2、31页。
- 已知固定 Gauss 协方差时，最小化加权残差平方和等价于最大化似然。
- 线性模型由正规方程求解，估计量的协方差由曲率精确给出。非线性模型常需迭代，局部误差与覆盖率须检验近似。
- 物理等式约束可用 Lagrange 乘子加入拟合。独立约束减少可调方向，增加残差自由度。
- 协方差和均值模型给定时，$chi_("min")^2$ 及 $N-m+K$ 描述拟合优度，曲率则描述参数估计的统计误差。
- 分箱数据应先明确总数固定还是随机。LS 与 MLS 的权重及浮动归一化会影响结果，低计数需要恰当的计数模型。
- 并合相关测量时，权重和误差都依赖协方差。近完全相关和异常的残差大小应结合误差来源检查。
