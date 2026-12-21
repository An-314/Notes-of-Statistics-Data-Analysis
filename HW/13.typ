#import "@preview/scripst:1.1.2": *

#show: scripst.with(
  title: [统计数据分析第13次作业],
  author: "Anzreww",
  time: "2026年12月",
  cb-counter-depth: 1,
  matheq-depth: 1,
  font-size: 13pt,
  par-leading: 0.6em,
  counter-depth: 1,
)

// 题目来源：files/SDA_exercises2020-mark.pdf，第31页（印刷页码28）。
#let source-eq(tag, body) = math.equation(block: true, numbering: (..nums) => "(" + tag + ")", body)

#exercise(subname: [10.1])[
  证明高斯分布
  #source-eq("10.1", $f(x;mu,sigma^2)=1/sqrt(2 pi sigma^2) exp(- (x-mu)^2/(2 sigma^2))$)
  的特征函数为
  #source-eq("10.2", $phi(k)=exp(i mu k-1/2 sigma^2 k^2)$)
]

#solution[
  对式 (10.1) 中的密度 $f(x)$ 求导，可得 $x f(x)=mu f(x)-sigma^2 f'(x)$。由特征函数的定义，
  $
    phi(k)=E[e^(i k X)]=integral_(-oo)^oo e^(i k x) f(x) dif x
  $
  由于 $E[abs(X)]<oo$，可在积分号下对 $k$ 求导，得到
  $
    phi'(k) & = i integral_(-oo)^oo x e^(i k x) f(x) dif x \
            & = i mu phi(k)-i sigma^2 integral_(-oo)^oo e^(i k x) f'(x) dif x
  $
  对最后一项分部积分。因 $x -> plus.minus oo$ 时 $e^(i k x) f(x) -> 0$，故
  $
    integral_(-oo)^oo e^(i k x) f'(x) dif x
    =-i k integral_(-oo)^oo e^(i k x) f(x) dif x=-i k phi(k)
  $
  代回得 $phi'(k)=(i mu-sigma^2 k) phi(k)$。由初始条件 $phi(0)=1$，解得
  $
    phi(k)=exp(integral_0^k (i mu-sigma^2 t) dif t)
    =exp(i mu k-1/2 sigma^2 k^2)
  $
]

#exercise(subname: [10.2])[
  证明指数分布
  #source-eq("10.3", $f(x;xi)=1/xi e^(-x\/xi)$)
  的特征函数为
  #source-eq("10.4", $phi(k)=1/(1-i k xi)$)
]

#solution[
  设 $xi>0$，$x>=0$。令 $t=x/xi$。因 $1-i k xi$ 的实部为 1，故
  $
    phi(k)=integral_0^oo e^(i k x) 1/xi e^(-x\/xi) dif x
    =integral_0^oo e^(-(1-i k xi)t) dif t=1/(1-i k xi)
  $
]

#exercise(subname: [10.4])[
  假设随机变量 $x_1,dots,x_n$ 是独立的，并且都服从均值为 $mu$，方差为 $sigma^2$ 的高斯分布。第 5 章和第 6 章给出，可以用样本平均
  #source-eq("10.8", $overline(x)=1/n sum_(i=1)^n x_i$)
  作为均值 $mu$ 的估计量。

  (a) 求样本平均的特征函数。

  (b) 利用特征函数证明 $overline(x)$ 本身服从高斯分布，并求其均值和方差。
]

#solution[
  *(a)* 记单次观测的特征函数为 $phi(k)$。由独立性及式 (10.2)，得
  $
    phi_(overline(X))(k) & = E[product_(j=1)^n e^(i (k\/n) X_j)]
                           = product_(j=1)^n E[e^(i (k\/n) X_j)] \
                         & = [phi(k/n)]^n
                           = exp(i mu k-(sigma^2 k^2)/(2n))
  $

  *(b)* 与式 (10.2) 比较，由特征函数的唯一性，$overline(X)$ 服从高斯分布，均值为 $mu$，方差为 $sigma^2/n$。这一结论对任意正整数 $n$ 都成立。
]

#exercise(subname: [10.5])[
  利用特征函数，证明高斯分布的前 4 阶代数矩为
  #source-eq(
    "10.9",
    $
        E[x] & = mu \
      E[x^2] & = mu^2+sigma^2 \
      E[x^3] & = mu^3+3 mu sigma^2 \
      E[x^4] & = 3(mu^2+sigma^2)^2-2 mu^4
    $,
  )
]

#solution[
  记 $m_r=E[X^r]$。高斯分布的各阶绝对矩均有限，故可在期望号内对 $e^(i k X)$ 求导，得到
  $
    phi^((r))(k)=E[(i X)^r e^(i k X)], quad phi^((r))(0)=i^r m_r
  $

  由习题 10.1，$phi'(k)=(i mu-sigma^2 k) phi(k)$。对两边再求 $r$ 阶导数。由于因子 $i mu-sigma^2 k$ 关于 $k$ 是一次式，乘积求导后仅有两项
  $
    phi^((r+1))(k)=(i mu-sigma^2 k) phi^((r))(k)-r sigma^2 phi^((r-1))(k)
  $
  令 $k=0$，代入各阶导数与代数矩的关系，得到
  $
    i^(r+1) m_(r+1)=i mu dot i^r m_r-r sigma^2 i^(r-1) m_(r-1), quad r>=1
  $
  两边同除以 $i^(r+1)$，由 $i^2=-1$ 得递推关系
  $
    m_(r+1)=mu m_r+r sigma^2 m_(r-1)
  $
  又 $m_0=phi(0)=1$，$m_1=-i phi'(0)=mu$，故依次得到
  $
    m_2 & = mu m_1+sigma^2 m_0=mu^2+sigma^2, \
    m_3 & = mu m_2+2 sigma^2 m_1=mu^3+3 mu sigma^2, \
    m_4 & = mu m_3+3 sigma^2 m_2=mu^4+6 mu^2 sigma^2+3 sigma^4 \
        & = 3(mu^2+sigma^2)^2-2 mu^4
  $
]
