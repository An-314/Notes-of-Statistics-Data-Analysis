#import "@preview/scripst:1.1.2": *

#show: scripst.with(
  title: [统计数据分析第11次作业],
  author: "Anzreww",
  time: "2026年12月",
  cb-counter-depth: 1,
  matheq-depth: 1,
  font-size: 13pt,
  par-leading: 0.6em,
  counter-depth: 1,
)

// 题目来源：files/SDA_exercises2020-mark.pdf，第27页（印刷页码24）。
#let source-eq(tag, body) = math.equation(block: true, numbering: (..nums) => "(" + tag + ")", body)

#exercise(subname: [8.1])[
  考虑服从高斯分布的随机变量 $x$，均值 $mu$ 和方差 $sigma^2$ 未知，并假设样本为 $x_1,dots,x_n$。

  (a) 利用矩方法构造 $mu$ 和 $sigma^2$ 的估计量。利用函数 $a_1=x$，$a_2=x^2$，使得期待值 $E[a_i (x)]$ 对应于 $x$ 的一阶和二阶代数矩。

  (b) 计算 (a) 中得到的估计量 $hat(mu)$ 与 $hat(sigma^2)$ 的期待值。这两个估计量是否是无偏的？
]

#solution[

  *(a)* 将随机样本记为 $X_1,dots,X_n$，设各观测独立同分布。取 $a_1(X)=X$、$a_2(X)=X^2$，相应的总体矩为 $E[X]=mu$、$E[X^2]=mu^2+sigma^2$。把总体矩与对应的样本矩相等，得到
  $
    hat(mu)=overline(X), quad
    hat(mu)^2+hat(sigma^2)=overline(X^2), quad
    overline(X^2)=1/n sum_(i=1)^n X_i^2
  $
  联立求得
  $
    hat(mu)=overline(X)=1/n sum_(i=1)^n X_i = E[a_1 (X)],
    quad
    hat(sigma^2)=overline(X^2)-overline(X)^2 = E[a_2 (X)]-E[a_1 (X)]^2
  $
  #newpara()

  *(b)* 由期望的线性性，$E[hat(mu)]=E[overline(X)]=mu$。又因为
  $
    E[overline(X^2)] & = E[1/n sum_(i=1)^n X_i^2] = 1/n sum_(i=1)^n E[X_i^2] = mu^2+sigma^2 \
  $
  $
    E[overline(X)^2] & = E[1/n sum_(i=1)^n X_i]^2 = 1/n^2 sum_(i=1)^n E[X_i]^2 + 1/n^2 sum_(i,j=1,i!=j)^n E[X_i]E[X_j] \
                     & = 1/n (mu^2+sigma^2) + (n-1)/n mu^2 = mu^2+sigma^2/n
  $
  所以
  $
    E[hat(sigma^2)]
    =(mu^2+sigma^2)-(mu^2+sigma^2/n)
    =((n-1)/n)sigma^2
  $
  因此 $hat(mu)$ 无偏，$hat(sigma^2)$ 的偏倚为 $-sigma^2/n$。当 $n>=2$ 时，将 $hat(sigma^2)$ 乘以 $n/(n-1)$，得到以 $n-1$ 为分母的无偏样本方差。
]

#exercise(subname: [8.2])[
  考虑粒子反应中产生的 $rho^0$ 介子衰变为两个带电 $pi$ 介子（$pi^+ pi^-$）。衰变角定义为，在 $pi^+ pi^-$ 质心系中 $pi^+$ 运动方向与 $rho$ 的原初方向的夹角，见图 (8.1)。由于 $rho^0$ 的自旋为1，$pi$ 介子的自旋为0，可以证明 $cos theta$ 的分布具有如下形式

  #figure(
    image("pic/11/8-2-decay-angle.png", width: 69%),
    numbering: (..nums) => "8.1",
    caption: [$rho^0 arrow pi^+ pi^-$ 中衰变角的定义。],
  )

  #source-eq("8.1", $f(cos theta;eta)=1/2 (1-eta)+3/2 eta cos^2 theta$)
  其中自旋排列参数 $eta$ 的取值范围为 $-1/2<=eta<=1$。

  (a) 假设某反应产生的 $rho^0$ 中，测量到 $n$ 个 $cos theta$ 值。利用矩方法，取 $a=x^2$，构造自旋排列参数的估计量 $hat(eta)$。为什么不能用 $a=x$ 构造估计量？

  (b) 计算 $hat(eta)$ 的期待值和方差。
]

#solution[

  *(a)* 令 $X=cos theta in [-1,1]$，设 $n$ 个观测独立同分布。取 $a(X)=X^2$，得到
  $
    E_eta [X^2]
    =integral_(-1)^1 x^2 (1/2 (1-eta)+3/2 eta x^2) dif x
    =(1-eta)/3+3eta/5=(5+4eta)/15
  $
  令理论矩 $(5+4hat(eta))/15$ 等于样本矩 $overline(X^2)=1/n sum_(i=1)^n X_i^2$，解得
  $
    hat(eta)=15/4 overline(X^2)-5/4
  $
  #newpara()
  密度 $f(x;eta)$ 关于 $x=0$ 对称，故对任意 $eta$ 都有 $E_eta [X]=0$。因此一阶矩方程无法区分不同的 $eta$。

  *(b)* 因为 $E_eta [overline(X^2)]=E_eta [X^2]$，所以
  $
    E_eta [hat(eta)]=15/4 E_eta [X^2]-5/4=eta
  $
  估计量无偏。计算方差还需要四阶代数矩
  $
    E_eta [X^4]=(1-eta)/5+(3eta)/7=(7+8eta)/35
  $
  各事例独立，故 $"Var"_eta [overline(X^2)]=(E_eta [X^4]-(E_eta [X^2])^2)/n$。代入得
  $
    "Var"_eta [hat(eta)] & =225/(16n)
                           ((7+8eta)/35-((5+4eta)/15)^2) \
                         & =(35+20eta-28eta^2)/(28n)
  $
  // 有限样本的 $overline(X^2)$ 可在 $[0,1]$ 内取值，直接解得的 $hat(eta)$ 有时会超出参数的物理范围。上述期望和方差针对这个未截断的矩估计量。
]
