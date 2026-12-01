#import "@preview/scripst:1.1.2": *

#show: scripst.with(
  title: [统计数据分析第10次作业],
  author: "Anzreww",
  time: "2026年11月",
  cb-counter-depth: 1,
  matheq-depth: 1,
  font-size: 13pt,
  par-leading: 0.6em,
  counter-depth: 1,
)

// 题目来源：files/SDA_exercises2020-mark.pdf，第22–25页（印刷页码19–22）。
#let source-eq(tag, body) = math.equation(block: true, numbering: (..nums) => "(" + tag + ")", body)

#exercise(subname: [7.1])[
  Galileo 研究运动的实验之一是小球和斜坡的实验。在离开斜坡边缘之前，小球的轨迹变成水平，如图7.1所示。对于不同的高度 $h$，测量从斜坡边缘到落地点的水平距离 $d$。1608 年，Galileo 测量了 5 组数据，如表7.1所示。#footnote[参见 Stillman Drake and Maclachlan, _Galileo’s discovery of the parabolic trajectory_, Scientific American *232* (March 1975) 102. Stillman Drake, _Galileo at Work_, University of Chicago Press, Chicago (1978).]

  #grid(
    columns: (1.25fr, 1fr),
    gutter: 0.8em,
    align: center + horizon,
    [
      #figure(
        image("pic/10/7-1-setup.png", width: 89%),
        caption: [Galileo 小球和斜坡实验的示意图。],
        numbering: (..nums) => "7.1",
      )
    ],
    [
      #figure(
        table(
          columns: (3.5em, 3.5em),
          align: center,
          stroke: none,
          inset: (x: 5pt, y: 2pt),
          table.hline(),
          table.header([$h$], [$d$]),
          table.hline(),
          [1000], [1500],
          [828], [1340],
          [800], [1328],
          [600], [1172],
          [300], [800],
          table.hline(),
        ),
        caption: [Galileo 斜坡实验的 5 组数据。给定初始高度 $h$，$d$ 为落地前的水平距离。单位为 punti，$1$ punto $approx 1$ mm。],
        numbering: (..nums) => "7.1",
      )
    ],
  )

  假设高度 $h$ 的误差可以忽略，水平距离 $d$ 可以看做独立的标准差 $sigma=15$ punti 的高斯随机变量。（实际上我们不清楚 Galileo 如何估计测量误差，但是 $1%$–$2%$ 的误差是可以接受的。）此外，我们知道如果 $h=0$，则水平距离 $d$ 将为零，即，如果球从斜坡边缘出发，它将垂直落到地上。

  (a) 考虑 $h$ 和 $d$ 的关系为如下形式
  #source-eq("7.1", $d=alpha h$)
  以及
  #source-eq("7.2", $d=alpha h+beta h^2$)
  求参数 $alpha$ 和 $beta$ 的最小二乘估计量。对应于这两个假设的最小 $chi^2$ 和 $P$ 值分别为多少？

  (b) 假设 $d$ 和 $h$ 的关系为如下形式
  #source-eq("7.3", $d=alpha h^beta$)
  写一段程序对 $alpha$ 和 $beta$ 进行最小二乘拟合。注意这是参数的非线性函数，必须数值求解。

  (c) Galileo 认为运动是水平分量和垂直分量的叠加，其中水平运动是匀速运动，垂直速度在斜坡的最低处为零，随后随时间线性增加。证明这将导致关系式
  #source-eq("7.4", $d=alpha sqrt(h)$)
  求 $alpha$ 的最小二乘估计量以及最小 $chi^2$。该假设的 $P$ 值是多少？
]

#solution[
  令 $d_i$ 为观测值，$d(h_i)$ 为模型预测。五组观测的标准差相同，因此最小化
  $
    chi^2=sum_(i=1)^5 ((d_i-d(h_i))/sigma)^2
  $
  等价于最小化残差平方和。题面给出 $d(0)=0$，以下拟合均无常数项。

  *(a)* 对 $d=alpha h$，由 $(dif chi^2)/(dif alpha)=0$ 得
  $
    hat(alpha)=(sum_i h_i d_i)/(sum_i h_i^2)=1.6627564
  $
  对 $d=alpha h+beta h^2$，记 $S_k=sum_i h_i^k$、$T_k=sum_i h_i^k d_i$。令两个参数的一阶导数都为零，得到正规方程
  $
    mat(S_2, S_3; S_3, S_4) vec(hat(alpha), hat(beta))=vec(T_1, T_2)
  $
  设 $Delta=S_2 S_4-S_3^2$，解为
  $
    hat(alpha) & =(S_4 T_1-S_3 T_2)/Delta=2.7929208 \
     hat(beta) & =(S_2 T_2-S_3 T_1)/Delta=-1.3505469 times 10^(-3) thin "punti"^(-1)
  $
  各待检验的均值模型成立时，题设独立、已知方差的 Gauss 误差使两个拟合的最小 $chi^2$ 分别服从自由度 $5-1=4$ 和 $5-2=3$ 的 $chi^2$ 分布。取右尾概率得到下表。

  #align(center, table(
    columns: (auto, auto, auto, auto),
    align: center,
    stroke: none,
    table.hline(),
    table.header([模型], [$chi^2_("min")$], [自由度], [$p$ 值]),
    table.hline(),
    [$alpha h$], [661.9901], [4], [$5.91 times 10^(-142)$],
    [$alpha h+beta h^2$], [64.7418], [3], [$5.70 times 10^(-14)$],
    table.hline(),
  ))

  #newpara()
  *(b)* 取 $h_0=1000$ punti，令 $u_i=(h_i/h_0)^beta$，把模型写为 $A u_i$，其中 $A=alpha h_0^beta$。对每个给定的 $beta$，振幅方向的极小值可直接求出
  $
    hat(A)(beta)=(sum_i d_i u_i)/(sum_i u_i^2)
  $
  将 $hat(A)(beta)$ 代回 $chi^2$，程序用 ROOT 的 Brent 方法数值最小化，再按 $hat(alpha)=hat(A)/h_0^hat(beta)$ 换回原参数。

  // 数值搜索区间取各对数据的对数斜率 $ln(d_i/d_j)/ln(h_i/h_j)$ 的最小值与最大值，约为 $[0.26149,0.59762]$。剖面 $chi^2$ 等价于最大化
  // $
  //   C(beta)=(sum_i d_i u_i)/sqrt(sum_i u_i^2).
  // $
  // 对 $beta$ 求导，$C'(beta)$ 的符号由 $d_i/u_i$ 和 $ln(h_i/h_0)$ 的加权协方差决定，权重正比于 $u_i^2$。在上述区间左侧，$d_i/u_i$ 随 $h_i$ 递增，$C'(beta)>0$。在右侧关系反过来，$C'(beta)<0$。因此区间涵盖了极小值所在的范围。

  得到
  $
    hat(alpha)=43.76059 thin "punti"^(1-hat(beta)), quad
    hat(beta)=0.5110560, quad chi^2_("min")=3.75593.
  $
  程序以约定的 punti 数值为输入。若采用自由度 3 的 $chi^2$ 近似来评估这个非线性拟合，右尾概率约为 $0.289$。

  *(c)* 设小球从静止开始，沿固定斜坡降低高度 $h$，无滑动地滚至水平出口。忽略能量损失，记球的质量、转动惯量和半径为 $m,I,R$，离开斜坡时的水平速度为 $v$。能量守恒给出
  $
    m g h=frac(1, 2) m v^2+frac(1, 2) I (v/R)^2,
    quad
    v=sqrt((2g)/(1+I/(m R^2))) sqrt(h)
  $
  出口离地的高度 $H$ 固定，且竖直初速度为零。因此下落时间 $t=sqrt(2H/g)$ 与释放高度 $h$ 无关。水平方向匀速运动给出 $d=v t=alpha sqrt(h)$，其中 $alpha$ 含有装置高度和小球转动的影响。

  该模型对 $alpha$ 线性，最小二乘解为
  $
    hat(alpha)=(sum_i sqrt(h_i) d_i)/(sum_i h_i)=47.08577 thin "punti"^(1/2)
  $
  代回得 $chi^2_("min")=4.20755$。自由度为 $4$，因此 $p=P(chi_4^2>=4.20755)=0.37864$。
]

#exercise(subname: [7.3(a)])[
  考虑对直方图的最小二乘拟合，第 $i$ 个区间的事例数为 $y_i$，$i=1,dots,N$，对应的期待值为 $lambda_i (theta)$。假设总事例数 $n$ 可以看作常数，于是 $y_i$ 为多项分布。

  (a) 求协方差矩阵 $V_(i j)="Cov"(y_i,y_j)$。为什么该矩阵的逆不存在？
]

#solution[
  令 $p_i=(lambda_i (theta))/n$ 为一个事例落入第 $i$ 个区间的概率，满足 $sum_i p_i=1$。将随机计数记为 $Y_i$，并用 $I_(k i)$ 表示第 $k$ 个事例落入区间 $i$ 的指示变量，则
  $
    Y_i=sum_(k=1)^n I_(k i), quad E[I_(k i)]=p_i
  $
  不同事例相互独立。同一事例只能落在一个区间，故 $E[I_(k i) I_(k j)]=delta_(i j) p_i$，其中 $delta_(i j)$ 在 $i=j$ 时为1，其余为0。因此
  $
    V_(i j) & =sum_(k=1)^n "Cov"(I_(k i), I_(k j)) \
            & =n(p_i delta_(i j)-p_i p_j) \
            & =lambda_i delta_(i j)-(lambda_i lambda_j)/n
  $
  对角元是 $n p_i (1-p_i)$，非对角元是 $-n p_i p_j$。负协方差来自总数约束，一个事例计入某个区间，就无法同时计入另一个区间。

  每次重复实验的总事例数 $sum_j Y_j=n$ 固定。
  $
    sum_(j=1)^N V_(i j)="Cov"(Y_i,sum_(j=1)^N Y_j)
    ="Cov"(Y_i,n)=0
  $
  所以全1列向量 $bold(1)$ 满足 $V bold(1)=bold(0)$。矩阵有零特征值，因而不可逆。这对应于总数固定带来的一条线性约束。
]

#exercise(subname: [7.5])[
  考虑随机变量 $x$ 的两个部分重叠的样本空间，其样本容量分别为 $n$ 和 $m$，共有部分为 $c$。假设已知 $x$ 的方差 $V[x]=sigma^2$。考虑样本平均
  #source-eq("7.11", $y_1=1/n sum_(i=1)^n x_i$)
  和
  #source-eq("7.12", $y_2=1/m sum_(i=1)^m x_i$)

  (a) 证明协方差为
  #source-eq("7.13", $"Cov"(y_1,y_2)=(c sigma^2)/(n m)$)

  (b) 利用7.6节的结果，求 $y_1$ 和 $y_2$ 的加权平均以及方差。
]

#solution[

  *(a)* 令 $A,B$ 为两批数据的观测编号集合，满足 $|A|=n$、$|B|=m$、$|A inter B|=c$。设不同编号的观测独立，具有共同均值 $mu$ 和方差 $sigma^2$。共享编号代表在两个均值中使用了同一个随机观测。记随机的样本均值为
  $
    Y_1=1/n sum_(i in A) X_i, quad
    Y_2=1/m sum_(j in B) X_j
  $
  只有在 $i=j$ 且该观测同时属于两批数据时，交叉项才有非零协方差。因此
  $
    "Cov"(Y_1,Y_2)
    =1/(n m) sum_(i in A) sum_(j in B) "Cov"(X_i,X_j)
    =(c sigma^2)/(n m)
  $
  两个均值各自的方差分别为 $sigma^2/n$ 和 $sigma^2/m$，于是
  $
    V=sigma^2 mat(1/n, c/(n m); c/(n m), 1/m)
  $

  *(b)* 两个样本均值都估计同一个 $mu$。记 $bold(Y)=(Y_1,Y_2)^TT$，$bold(1)=(1,1)^TT$。在 $sigma^2>0$ 且两批观测并非完全相同时，$V$ 可逆，最小方差的线性无偏估计量和它的方差为
  $
    hat(mu)=(bold(1)^T V^(-1) bold(Y))/(bold(1)^T V^(-1) bold(1)),
    quad
    "Var"[hat(mu)]=1/(bold(1)^T V^(-1) bold(1))
  $
  代入 $V$，对二阶矩阵求逆，得
  $
    V^(-1)=(n m)/(sigma^2 (n m-c^2)) mat(n, -c; -c, m)
  $
  因此，把观测值代入时，合并结果及其方差为
  $
    hat(mu)_("obs")=((n-c)y_1+(m-c)y_2)/(n+m-2c),
    quad
    "Var"[hat(mu)]=(sigma^2 (n m-c^2))/(n m (n+m-2c))
  $
  //   两个权重分别与各批中独有的观测数 $n-c$ 和 $m-c$ 成正比。若 $c=0$，结果为 $(n y_1+m y_2)/(n+m)$，方差为 $sigma^2/(n+m)$。若第二批完整包含在第一批且第一批更大（$c=m<n$），合并结果就是 $y_1$，方差为 $sigma^2/n$。若两批完全相同（$n=m=c$），两个均值逐次相等，直接取其中之一，方差仍是 $sigma^2/n$。
]

#exercise(subname: [7.6])[
  天文学家 Claudius Ptolemy 利用圆盘进行了光折射的实验，他把圆盘的一半浸入水中，圆心正好在水面处，如图7.2所示。大约公元140年，Ptolemy 对8组不同的入射角 $theta_i$ 测量了折射角 $theta_r$，结果如表7.2所示。#footnote[取自 Pedersen and Mogens Pihl, _Early Physics and Astronomy: A Historical Introduction_, MacDonald and Janes, London, 1974.]

  #figure(
    image("pic/10/7-6-setup.png", width: 48%),
    numbering: (..nums) => "7.2",
    caption: [Ptolemy 用来研究光折射的设备。],
  )

  #figure(
    table(
      columns: 9,
      align: center,
      stroke: none,
      inset: (x: 6pt, y: 4pt),
      table.hline(),
      [$theta_i$], [10], [20], [30], [40], [50], [60], [70], [80],
      [$theta_r$], [8], [15.5], [22.5], [29], [35], [40.5], [45.5], [50],
      table.hline(),
    ),
    supplement: [表],
    numbering: (..nums) => "7.2",
    caption: [入射角和折射角（单位：度）。],
  )

  本练习中，我们将认为入射角已知并且误差可以忽略，而将折射角看作标准差为 $sigma=1/2 degree$ 的高斯随机变量。（这是一个合理的假设，记录的角度精确到最邻近的半度。注意到我们可以将 $theta_i$ 的误差吸收到 $theta_r$ 的有效误差中。）

  (a) 直到17世纪才发现正确的折射定律，在此之前，通常的假设是
  #source-eq("7.14", $theta_r=alpha theta_i,$)
  #block(sticky: true)[然而 Ptolemy 更喜欢用下面的形式]
  #source-eq("7.15", $theta_r=alpha theta_i-beta theta_i^2.$)
  对两种不同的假设，求参数的最小二乘估计量，并计算最小 $chi^2$ 值。评论一下两个假设的拟合优度。是否可以相信所有的数据都是从实际测量得来的？#sym.wj#footnote[参见 R. Feynman, R. Leighton and M. Sands, _The Feynman Lectures on Physics_, Vol. I, Addison-Wesley, Menlo Park, 1963, Section 26-2.]

  (b) 1621年 Snell 发现了折射定律
  #source-eq("7.16", $theta_r=sin^(-1)((sin theta_i)/r),$)
  其中 $r=n_r/n_i$ 为两种介质折射率之比。求 $r$ 的最小二乘估计量并计算出最小 $chi^2$ 值。评价对 $theta_r$ 进行 $sigma=1/2 degree$ 假设的合理性。
]

#solution[

  用 $x_j$、$y_j$ 记第 $j$ 组给出的入射角和折射角数值，单位为度，$j=1,dots,8$。按题设取固定 $x_j$、独立的 Gauss 误差和共同标准差 $sigma=0.5$。对预测 $m_j$，目标函数为
  $
    chi^2=sum_(j=1)^8 ((y_j-m_j)/sigma)^2
  $

  #newpara()
  *(a)* 对过原点的直线 $m_j=alpha x_j$，令 $chi^2$ 对 $alpha$ 的导数为零，得到
  $
    hat(alpha)=(sum_j x_j y_j)/(sum_j x_j^2)
    =13590/20400=453/680 approx 0.666176,
    quad chi^2_min=2289/17 approx 134.647
  $
  自由度为 $8-1=7$，$p=P(chi^2_7>=134.647) approx 6.71 times 10^(-26)$。线性关系与题设误差下的数据显著不符。

  对 $m_j=alpha x_j-beta x_j^2$，令两个偏导数为零，得到正规方程
  $
    mat(
      sum_j x_j^2, -sum_j x_j^3;
      -sum_j x_j^3, sum_j x_j^4
    )
    vec(hat(alpha), hat(beta))
    = vec(sum_j x_j y_j, -sum_j x_j^2 y_j)
  $
  解得 $hat(alpha)=33/40=0.825$、$hat(beta)=1/400=0.0025$（单位为 $"deg"^(-1)$）。将 $x_j=10j$ 代入，得 $m_j=8.25j-0.25j^2$，逐点等于表中 $y_j$。因此 $chi^2_min=0$，自由度为 $8-2=6$。

  二次模型的右尾 $p$ 值为1，表示观测的残差没有偏大的证据。在独立连续 Gauss 误差假定下，最小 $chi^2$ 的期望为6，而左尾概率 $P(chi^2_6<=0)$ 为零。
  // 八个按半度记录的数值恰好落在一条简单二次曲线上，拟合异常整齐，可怀疑某些值经过平滑或插值。角度值的舍入也会影响小残差的概率，单凭这个拟合无法判定哪些角度曾被直接测量。

  *(b)* 记 $c=pi/180$ 为从角度数值到弧度数值的换算因子，并令 $a_j=sin(c x_j)$。Snell 预测及其导数（角度以度计）为
  $
    m_j (r)=arcsin(a_j/r)/c, quad
    m'_j (r)=-(a_j)/(c r^2 sqrt(1-(a_j/r)^2))
  $
  对单个点，预测随 $r$ 单调减小，且在 $r_j=a_j/sin(c y_j)$ 处正好穿过观测。$r$ 小于所有 $r_j$ 时，增大 $r$ 会使各点残差平方减小。$r$ 大于所有 $r_j$ 时，情况相反。故只需在 $[min_j r_j,max_j r_j] approx [1.24771,1.33556]$ 内数值最小化。由
  $
    (dif chi^2)/(dif r)=(2)/(sigma^2)
    sum_(j=1)^8 (m_j (r)-y_j) m'_j (r)=0
  $
  得
  $
    hat(r) approx 1.311612, quad chi^2_min approx 14.0022
  $
  按非线性拟合的通常 $chi^2_7$ 近似，$chi^2_min/7 approx 2.00$，右尾 $p approx 0.0511$。最大残差出现在 $80 degree$，约为 $1.337 degree$（$2.67 sigma$）。

  // 在 Snell 模型下，$0.5 degree$ 的误差假定使结果接近 $5%$ 检验界限。使约化 $chi^2$ 等于1的误差尺度约为 $0.707 degree$。半度是读数的量化步长，测量标准差还取决于装置、入射角误差及数据处理。
]
