#import "@preview/scripst:1.1.2": *

#show: scripst.with(
  title: [统计数据分析第12次作业],
  author: "Anzreww",
  time: "2026年12月",
  cb-counter-depth: 1,
  matheq-depth: 1,
  font-size: 13pt,
  par-leading: 0.6em,
  counter-depth: 1,
)

// 题目来源：files/SDA_exercises2020-mark.pdf，第28、29页（印刷页码25、26）。
#let source-eq(tag, body) = math.equation(block: true, numbering: (..nums) => "(" + tag + ")", body)

#exercise(subname: [9.1])[
  假设估计量 $hat(theta)$ 服从高斯分布，高斯分布的参数分别为 $hat(theta)$ 的真值 $theta$ 和标准偏差 $sigma_(hat(theta))$。假设 $sigma_(hat(theta))$ 已知。

  (a) 画出定义置信带的函数 $u_alpha (theta)$ 和 $v_beta (theta)$（参见 _Statistical Data Analysis_ 第 9.2 节）。

  (b) 证明置信水平为 $1-gamma$ 时参数 $theta$ 的中心置信区间由下式给出
  #source-eq(
    "9.1",
    $[hat(theta)-sigma_(hat(theta)) phi^(-1)(1-gamma/2), hat(theta)+sigma_(hat(theta)) phi^(-1)(1-gamma/2)]$,
  )
  其中 $phi^(-1)$ 是标准高斯分布的分位数。
]

#solution[
  *(a)* 记标准高斯分布的累积分布函数为 $phi$，$z_q=phi^(-1)(q)$。给定 $theta$，要求
  $
    P_theta (hat(theta)>u_alpha (theta))=alpha, quad
    P_theta (hat(theta)<v_beta (theta))=beta
  $
  由于 $(hat(theta)-theta)/sigma_(hat(theta))$ 服从标准高斯分布，故
  $
    u_alpha (theta)=theta+sigma_(hat(theta)) z_(1-alpha), quad
    v_beta (theta)=theta+sigma_(hat(theta)) z_beta
  $
  两条直线的斜率均为 1，其间的区域即为所求的置信带。
  #figure(
    image("pic/12/gauss.svg", width: 73%),
    caption: [高斯分布的置信带。两个交点的横坐标给出区间端点。],
  )

  *(b)* 取 $alpha=beta=gamma/2$。由对称性，$z_(gamma/2)=-z_(1-gamma/2)$。令 $d=sigma_(hat(theta)) z_(1-gamma/2)$，则
  $
    1-gamma & = P_theta (theta-d <= hat(theta) <= theta+d) \
            & = P_theta (hat(theta)-d <= theta <= hat(theta)+d)
  $
  因此 $theta$ 的中心置信区间为 $[hat(theta)-d,hat(theta)+d]$，即式 (9.1)。
]

#exercise(subname: [9.2])[
  随机变量 $x$ 服从均值为 $xi$ 的指数分布，考虑对 $x$ 的 $n$ 次观测。参数 $xi$ 的最大似然估计量（见 _Statistical Data Analysis_ (6.6)）由下式给出
  #source-eq("9.2", $hat(xi)=1/n sum_(i=1)^n x_i$)
  并且 $hat(xi)$ 的 p.d.f.（参见 _Statistical Data Analysis_ (10.25) 式）为
  #source-eq("9.3", $g(hat(xi);xi)=(n^n)/((n-1)!) (hat(xi)^(n-1))/(xi^n) e^(-(n hat(xi))/xi)$)

  (a) 证明定义置信带的曲线 $u_alpha (xi)$ 和 $v_beta (xi)$ 为
  #source-eq(
    "9.4",
    $
      u_alpha (xi) & = xi/(2n) F_(chi^2)^(-1)(1-alpha;2n), \
       v_beta (xi) & = xi/(2n) F_(chi^2)^(-1)(beta;2n)
    $,
  )
  其中 $F_(chi^2)^(-1)$ 为 $chi^2$ 分布的分位数。利用 $chi^2$ 分布的累积分布可以与不完全伽马函数 $P(n,x)$ 联系起来（见习题 2.5），
  #source-eq("9.5", $F_(chi^2)(2x;2n)=P(n,x) equiv 1/Gamma(n) integral_0^x e^(-t) t^(n-1) dif t$)
  取 $alpha=beta=0.159$，$n=5$，画出 $u_alpha (xi)$ 和 $v_beta (xi)$。（$chi^2$ 分布的分位数可以从标准分布表中查出，或者在 ROOT 中调用函数计算得到。）

  (b) 求出置信区间 $[a,b]$ 作为估计量 $hat(xi)$、样本容量 $n$ 以及置信水平 $alpha$ 和 $beta$ 的函数。假设估计量为 $hat(xi)=1.0$，在 $u_alpha (xi)$ 和 $v_beta (xi)$ 的图上画出该估计量的值。取 $n=5$，$alpha=beta=0.159$，计算 $a$ 和 $b$。将计算结果与估计量加减一个标准偏差得到的区间进行比较。
]

#solution[
  *(a)* 对式 (9.3) 积分，令 $t=n y/xi$，得到
  $
    P_xi (hat(xi)<=x) & = integral_0^x g(y;xi) dif y
                        =1/Gamma(n) integral_0^(n x/xi) e^(-t) t^(n-1) dif t \
                      & = F_(chi^2)((2n x)/xi;2n)
  $
  因此 $(2n hat(xi))/xi$ 服从自由度为 $2n$ 的 $chi^2$ 分布。记 $q_r=F_(chi^2)^(-1)(r;2n)$，则
  $
    P_xi (q_beta <= (2n hat(xi))/xi <= q_(1-alpha))=1-alpha-beta
  $
  两端同乘 $xi/(2n)$，得到 $v_beta (xi)=xi q_beta/(2n)$，$u_alpha (xi)=xi q_(1-alpha)/(2n)$，即式 (9.4)。

  当 $n=5$ 时，$q_(0.841)=14.31740$，$q_(0.159)=5.68497$，故
  $
    u_alpha (xi)=1.43174 xi, quad v_beta (xi)=0.56850 xi
  $
  #figure(
    image("pic/12/exp.svg", width: 79%),
    caption: [指数分布均值的置信带及观测值 $hat(xi)=1.0$。],
  )

  *(b)* 固定 $hat(xi)$，由 $u_alpha (a)=hat(xi)$、$v_beta (b)=hat(xi)$ 解得
  $
    a=(2n hat(xi))/(F_(chi^2)^(-1)(1-alpha;2n)), quad
    b=(2n hat(xi))/(F_(chi^2)^(-1)(beta;2n))
  $
  代入 $hat(xi)=1.0$，得到置信水平为 $1-2 times 0.159=68.2%$ 的中心置信区间
  $
    [a,b]=[10/14.31740,10/5.68497] approx [0.6985,1.7590]
  $
  由 $"Var"[x]=xi^2$ 得 $sigma_(hat(xi))=xi/sqrt(n)$，用 $hat(xi)$ 代替 $xi$，得到 $1 plus.minus 1/sqrt(5)$，即 $[0.5528,1.4472]$。抽样分布右偏，且标准差随 $xi$ 增大，故精确区间向上延伸得更远。
]

#exercise(subname: [9.3])[
  证明二项分布的参数 $p$ 的上限和下限为
  #source-eq(
    "9.6",
    $
      p_"lo" & = (n F_F^(-1)[alpha;2n,2(N-n+1)])/(N-n+1+n F_F^(-1)[alpha;2n,2(N-n+1)]) \
      p_"up" & = ((n+1) F_F^(-1)[1-beta;2(n+1),2(N-n)])/((N-n)+(n+1) F_F^(-1)[1-beta;2(n+1),2(N-n)])
    $,
  )
  其中下限和上限的置信水平分别为 $1-alpha$ 和 $1-beta$，$n$ 为 $N$ 次试验中成功的次数，$F_F^(-1)$ 为 $F$ 分布的分位数，由 $F$ 分布定义
  // 原题式 (9.7) 中第一项的指数 n_1/n_2 应为 n_1/2。
  #{
    set text(size: 12pt)
    source-eq(
      "9.7",
      $
        f(x;n_1,n_2) = (n_1/n_2)^(n_1 \/ 2)
        (Gamma((n_1+n_2)/2))/(Gamma(n_1 \/ 2) Gamma(n_2 \/ 2))
        x^(n_1 \/ 2-1) (1+n_1/n_2 x)^(-(n_1+n_2)/2)
      $,
    )
  }
  其中 $x>0$，参数 $n_1$ 和 $n_2$ 为整数（自由度）。利用二项分布累积分布函数与自由度为 $n_1=2(n+1)$ 和 $n_2=2(N-n)$ 的累积分布函数 $F_F(x)$ 的关系
  #{
    set text(size: 11pt)
    source-eq(
      "9.8",
      $
        sum_(k=0)^n (N!)/(k!(N-k)!) p^k (1-p)^(N-k)
        = 1-F_F [((N-n)p)/((n+1)(1-p));2(n+1),2(N-n)]
      $,
    )
  }
  $F$ 分布的分位数可以从标准分布表中查得，或者调用 ROOT 中的函数进行计算。
]

#solution[
  设 $K$ 为 $N$ 次独立试验中成功的次数，观测值为 $n$。当 $0<n<N$ 时，下限 $p_"lo"$ 满足 $P_(p_"lo") (K>=n)=alpha$。在式 (9.8) 中将求和上限换为 $n-1$，取补集即得
  $
    alpha = 1-P_(p_"lo") (K<=n-1)
    = F_F [((N-n+1)p_"lo")/(n(1-p_"lo"));2n,2(N-n+1)]
  $
  同理，上限 $p_"up"$ 满足
  $
    beta = P_(p_"up") (K<=n)
    = 1-F_F [((N-n)p_"up")/((n+1)(1-p_"up"));2(n+1),2(N-n)]
  $
  分别取 $F$ 分布的分位数，得到
  $
    p_"lo"/(1-p_"lo") & = n/(N-n+1) F_F^(-1)[alpha;2n,2(N-n+1)] \
    p_"up"/(1-p_"up") & = (n+1)/(N-n) F_F^(-1)[1-beta;2(n+1),2(N-n)]
  $
  由 $r=p/(1-p)$ 得 $p=r/(1+r)$，代入即得式 (9.6)。当 $n=0$ 时，$p_"lo"=0$，由 $(1-p_"up")^N=beta$ 得 $p_"up"=1-beta^(1\/N)$。当 $n=N$ 时，同理可得 $p_"lo"=alpha^(1\/N)$，$p_"up"=1$。
]

#exercise(subname: [9.4])[
  在 CERN 的 Gargamelle 气室中进行了反中微子-核子散射实验。选择的事例是只产生强子的事例（通过中性流过程 $overline(nu)_mu N arrow overline(nu)_mu X$），或者是产生强子和一个 $mu$ 子的事例（通过带电流过程 $overline(nu)_mu N arrow mu^+ X$）。从 212 个事例样本中，64 个事例归类为中性流 (NC) 过程，148 个归类为带电流 (CC) 过程。估计事例为中性流 (NC) 的概率，并求出 68.3% 的中心置信区间。求 NC 与 CC 过程概率之比的估计量和置信区间。
]

#solution[
  记事例为中性流的概率为 $p$。给定总事例数 $N=212$，中性流事例数服从二项分布，似然函数 $L(p) prop p^64 (1-p)^148$。令对数似然函数的一阶导数为零，得
  $
    (dif ln L)/(dif p)=64/p-148/(1-p)=0, quad hat(p)=64/212 approx 0.3019
  $
  取 $alpha=beta=(1-0.683)/2=0.1585$，将 $N=212$、$n=64$ 代入式 (9.6)，得到 $p$ 的 68.3% 中心置信区间
  $
    [p_"lo",p_"up"] approx [0.2691,0.3367]
  $
  因为 $R=P("NC")/P("CC")=p/(1-p)$ 在 $0<p<1$ 上单调递增，故对估计值及区间两端作同一变换，得到
  $
    hat(R)=hat(p)/(1-hat(p))=64/148 approx 0.4324, quad
    [p_"lo"/(1-p_"lo"), p_"up"/(1-p_"up")] approx [0.3681,0.5077]
  $
]

#exercise(subname: [9.6（a）])[
  假设为了产生习题 (9.5) 中的事例，收集的总数据对应于积分亮度为 $L=1 thin "pb"^(-1)$（误差可以忽略）。产生的给定类型事例总数可以看作均值为 $nu=sigma L$ 的泊松随机变量 $n$，其中 $sigma$ 为产生截面。（为什么是泊松分布？）

  (a) 对于高 $x$ 值事例以及高 $x$ 值的 $mu$ 子事例，假设观测到的事例数分别为 $n_x=10$ 和 $n_(x mu)=2$，求事例数期待值 $nu_x$ 和 $nu_(x mu)$ 的 68.3% 中心置信区间。对应的产生截面 $sigma_x$ 和 $sigma_(x mu)$ 的置信区间为多少？
]

#solution[
  将积分亮度等分为 $m$ 份。设各份内发生的事例相互独立，每份中产生一个所选事例的概率约为 $sigma L/m$，产生两个及以上事例的概率可以忽略。令 $m arrow oo$，由二项分布的泊松极限，
  $
    P(N=n)=lim_(m arrow oo) binom(m, n) (nu/m)^n (1-nu/m)^(m-n)
    =e^(-nu) (nu^n)/(n!), quad nu=sigma L
  $
  含 $mu$ 子的高 $x$ 值事例是全部高 $x$ 值事例的子集。两种计数有关联，但分别求区间时只需用各自的泊松分布。

  *(a)* 记 $Q_k(r)=F_(chi^2)^(-1)(r;k)$，取 $delta=(1-0.683)/2=0.1585$。观测到 $n>0$ 个事例时，所求下限和上限分别满足
  $
    P_(nu_"lo") (N>=n)=delta, quad P_(nu_"up") (N<=n)=delta
  $
  利用 $P_nu (N<=n)=e^(-nu) sum_(j=0)^n nu^j/(j!)=1-F_(chi^2)(2nu;2n+2)$，解得
  $
    nu_"lo"=1/2 Q_(2n)(delta), quad nu_"up"=1/2 Q_(2n+2)(1-delta)
  $
  将 $n_x=10$ 和 $n_(x mu)=2$ 分别代入，再由 $sigma=nu/L$ 将区间两端同除以 $L$，得到
  $
         nu_x & in [6.8897,14.2695], &      sigma_x & in [6.8897,14.2695] thin "pb" \
    nu_(x mu) & in [0.7077,4.6394],  & sigma_(x mu) & in [0.7077,4.6394] thin "pb"
  $
]

#exercise(subname: [补充题])[
  计算或画出泊松分布信号强度的置信区间。

  (a) $"bkg"=0$，经典方法的 90% 对称置信带（上下各有 5%），以及单边上限。

  (b) $"bkg"=3$，经典方法的 90% 对称置信带（上下各有 5%），以及单边上限。

  (c) $"bkg"=3$，候选事例数为 0，1，2，3，4，5，利用贝叶斯方法计算信号强度的 90% 上限，验前分布对大于 0 的部分是均匀的，小于 0 的部分概率为 0。
]

#solution[
  设信号强度为 $s>=0$，已知本底为 $b$，则 $N$ 服从均值 $lambda=s+b$ 的泊松分布。记
  $
    C_n(lambda)=P_lambda (N<=n)=e^(-lambda) sum_(k=0)^n (lambda^k)/(k!)
  $

  *(a)* 当 $b=0$ 时，$lambda=s$。双侧各留 5%，当 $n>0$ 时有 $1-C_(n-1)(s_"lo")=0.05$，$C_n(s_"up")=0.05$。对于 90% 的单边上限 $U$，全部 10% 取在计数偏小的一侧，故 $C_n(U)=0.10$。由习题 9.6 的结果，
  $
    s_"lo"=1/2 Q_(2n)(0.05), quad s_"up"=1/2 Q_(2n+2)(0.95), quad U=1/2 Q_(2n+2)(0.90)
  $
  当 $n=0$ 时，$C_0(s)=e^(-s)$，故中心区间为 $[0,-ln 0.05]$，$U=-ln 0.10$。

  *(b)* 把 (a) 的三个端点记为 $l_n,h_n,U_n$。当 $b=3$ 时，将总均值的端点减去 3，再与物理区域取交集，得到中心区间和单边区间
  $
    I_3(n)=[l_n-3,h_n-3] inter [0,oo), quad J_3(n)=[0,oo) inter (-oo,U_n-3]
  $

  #figure(
    image("pic/12/poisson.svg", width: 94%),
    caption: [蓝色区域为 90% 中心置信带，红点为 90% 单边上限。],
  )

  #figure(numbering: none, kind: table, [
    #set text(size: 11.5pt)
    #table(
      columns: (auto, auto, auto, auto, auto),
      align: center,
      stroke: none,
      inset: (x: 7pt, y: 2.6pt),
      table.hline(),
      table.header([$n$], [$b=0$ 中心区间], [单边上限], [$b=3$ 中心区间], [单边上限]),
      table.hline(),
      [0], [$[0,2.9957]$], [2.3026], [$emptyset$], [$emptyset$],
      [1], [$[0.0513,4.7439]$], [3.8897], [$[0,1.7439]$], [0.8897],
      [2], [$[0.3554,6.2958]$], [5.3223], [$[0,3.2958]$], [2.3223],
      [3], [$[0.8177,7.7537]$], [6.6808], [$[0,4.7537]$], [3.6808],
      [4], [$[1.3663,9.1535]$], [7.9936], [$[0,6.1535]$], [4.9936],
      [5], [$[1.9701,10.5130]$], [9.2747], [$[0,7.5130]$], [6.2747],
      [6], [$[2.6130,11.8424]$], [10.5321], [$[0,8.8424]$], [7.5321],
      [7], [$[3.2853,13.1481]$], [11.7709], [$[0.2853,10.1481]$], [8.7709],
      [8], [$[3.9808,14.4346]$], [12.9947], [$[0.9808,11.4346]$], [9.9947],
      [9], [$[4.6952,15.7052]$], [14.2060], [$[1.6952,12.7052]$], [11.2060],
      [10], [$[5.4254,16.9622]$], [15.4066], [$[2.4254,13.9622]$], [12.4066],
      table.hline(),
    )
  ])
  计数是离散的，以上区间的实际覆盖率至少为 90%。当 $b=3$、$n=0$ 时，即使 $s=0$，也只有 $P(N=0)=e^(-3) approx 0.04979<0.05$。此时两个形式上限分别为 $-ln 0.05-3 approx -0.0043$ 和 $-ln 0.10-3 approx -0.6974$，故两种构造均没有满足条件的非负信号强度。

  *(c)* 取验前分布 $pi(s) prop 1$（$s>=0$），$s<0$ 时 $pi(s)=0$。由 Bayes 公式，$s>=0$ 时的验后概率密度为
  $
    p(s|n)=(e^(-(s+3)) (s+3)^n)/(integral_0^oo e^(-(t+3)) (t+3)^n dif t)
  $
  记 90% 上限为 $U_"B"$。令其右侧的验后概率为 0.10，换元 $lambda=s+3$，得
  $
    0.10 & = integral_(U_"B")^oo p(s|n) dif s
           = (integral_(U_"B"+3)^oo e^(-lambda) lambda^n dif lambda)/(integral_3^oo e^(-lambda) lambda^n dif lambda) \
         & = (C_n(U_"B"+3))/(C_n(3))
           = e^(-U_"B") (sum_(k=0)^n (U_"B"+3)^k/(k!))/(sum_(k=0)^n 3^k/(k!))
  $
  分别代入 $n=0,1,dots,5$，数值求解得到
  #align(center)[
    #table(
      columns: 7,
      align: center,
      stroke: none,
      inset: (x: 5pt, y: 4pt),
      table.hline(),
      [$n$], [0], [1], [2], [3], [4], [5],
      table.hline(),
      [$U_"B"$], [2.3026], [2.8389], [3.5228], [4.3624], [5.3447], [6.4371],
      table.hline(),
    )
  ]
  当 $n=0$ 时，归一化后本底因子 $e^(-3)$ 约去，$p(s|0)=e^(-s)$，所以 $U_"B"=-ln 0.10 approx 2.3026$。
]
