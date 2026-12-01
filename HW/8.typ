#import "@preview/scripst:1.1.2": *

#show: scripst.with(
  title: [统计数据分析第8次作业],
  author: "AnZreww",
  time: "2026年11月",
  cb-counter-depth: 1,
  matheq-depth: 1,
  font-size: 13pt,
  par-leading: 0.6em,
  counter-depth: 1,
)

// 题目来源：files/SDA_exercises2020-mark.pdf，第17页（印刷页码14）。

#exercise(subname: [6.1])[
  (a) 给定一组来自Gauss分布的数据样本 $x_1,dots,x_n$，求均值 $mu$ 和方差 $sigma^2$ 的最大似然估计量。

  (b) 将估计量 $hat(mu)$ 和 $hat(sigma^2)$ 同《统计数据分析》第5章定义的估计量 $overline(x)$ 和 $s^2$ 联系起来，计算 $hat(mu)$ 和 $hat(sigma^2)$ 的期待值和方差。

  (c) 通过计算
  $
    (V^(-1))_(i j)=-E[(partial^2 ln L)/(partial theta_i partial theta_j)]
  $
  近似求解协方差矩阵的逆（大统计样本有效）。其中 $theta_i$ 和 $theta_j$（$i,j=1,2$）分别为 $mu$ 和 $sigma^2$。对 $V^(-1)$ 求逆，计算出协方差矩阵，并将对角元素（方差）与(b)中求得的精确值比较。注意到，在大样本极限下，(b)和(c)的结果符合。
]

#solution[
  // 设各观测独立同分布于 $"Gauss"(mu,sigma^2)$，$n>=2$。
  记 $v=sigma^2>0$，以 $v$ 作为第二个待估参数。

  *(a)* 似然函数及其对数为
  $
    L(mu,v)=product_(i=1)^n 1/sqrt(2 pi v)
    exp(-(x_i-mu)^2/(2v))
  $
  $
    ell(mu, v)=ln L(mu,v)
    =-n/2 ln(2 pi v)-1/(2v)sum_(i=1)^n (x_i-mu)^2
  $
  两个似然方程给出
  $
    (partial ell)/(partial mu) & =1/v sum_i (x_i-mu)=0 \
     (partial ell)/(partial v) & =-n/(2v)+1/(2v^2)sum_i (x_i-mu)^2=0
  $
  因此
  $
    hat(mu)=overline(x)=1/n sum_i x_i, quad
    hat(sigma^2)=hat(v)=1/n sum_i (x_i-overline(x))^2
  $
  // 对固定 $v$，对数似然在 $mu=overline(x)$ 处最大。令残差平方和 $Q=sum_i (x_i-overline(x))^2>0$，代回后对 $v$ 的导数在 $v=Q/n$ 两侧分别为正、负，因此得到最大值。
  #newpara()

  *(b)* 与样本均值、无偏样本方差的关系为
  $
    hat(mu)=overline(x), quad
    hat(sigma^2)=(n-1)/n s^2, quad
    s^2=1/(n-1)sum_i (x_i-overline(x))^2
  $
  由样本均值的矩，
  $
    E[hat(mu)]=mu, quad
    "Var"[hat(mu)]=sigma^2/n
  $
  对Gauss样本，将标准化样本作正交变换，均值方向与其余 $n-1$ 个残差方向相互独立，且
  $
    Q/sigma^2=((n-1)s^2)/sigma^2 tilde chi_(n-1)^2
  $
  利用 $chi_k^2$ 分布的均值 $k$ 和方差 $2k$，有
  $
    E[s^2]=sigma^2, quad
    "Var"[s^2]=(2sigma^4)/(n-1)
  $
  从而
  $
        E[hat(sigma^2)] & =(n-1)/n E[s^2]=(n-1)/n sigma^2 \
    "Var"[hat(sigma^2)] & =((n-1)/n)^2 "Var"[s^2]
                          =(2(n-1)sigma^4)/n^2
  $
  均值估计无偏，方差估计的偏倚为 $-sigma^2/n$。由均值与残差平方和的独立性，还得到
  $
    "cov"(hat(mu),hat(sigma^2))=0
  $

  #newpara()
  *(c)* 对数似然的二阶导数为
  $
            (partial^2 ell)/(partial mu^2) & =-n/v \
    (partial^2 ell)/(partial mu partial v) & =-1/v^2 sum_i (x_i-mu) \
             (partial^2 ell)/(partial v^2) & =n/(2v^2)-1/v^3 sum_i (x_i-mu)^2
  $
  因为 $E[sum_i (x_i-mu)]=0$、$E[sum_i (x_i-mu)^2]=n v$，负二阶导数的期待值组成Fisher信息矩阵
  $
    I(mu,v)=mat(n/v, 0; 0, n/(2v^2))
  $
  求逆并恢复 $v=sigma^2$，得到题目所要求的大样本协方差近似
  $
    V approx I^(-1)
    =mat(v/n, 0; 0, 2v^2/n)
    =mat(sigma^2/n, 0; 0, 2sigma^4/n)
  $
  (b)给出的精确协方差矩阵则为
  $
    V_("exact")
    =mat(sigma^2/n, 0; 0, (2(n-1)sigma^4)/n^2)
  $
  均值的方差完全一致。方差估计量对应的精确结果与信息矩阵近似之比为
  $
    ("Var"[hat(sigma^2)])/((2sigma^4)/n)
    =(n-1)/n arrow 1 quad (n->oo)
  $
  因此二者在大样本极限下相符。有限样本的 $hat(sigma^2)$ 有偏，协方差取信息矩阵逆在这里属于渐近近似。
]


#exercise(subname: [6.2])[
  考虑某二项分布变量，即 $N$ 次试验中成功的次数 $n$，单个实验试验成功的概率为 $p$。如果只进行一次观测得到 $n$，$p$ 的最大似然估计量为多少？证明 $hat(p)$ 是无偏的，并求其方差。证明 $hat(p)$ 的方差等于最小方差边界（见《统计数据分析》(6.16)式）。
]

#solution[
  总试验次数 $N>=1$ 已知。对观测计数 $n$，二项分布似然为
  $
    L(p)=binom(N, n)p^n (1-p)^(N-n), quad 0<=p<=1
  $
  当 $0<n<N$ 时，
  $
    ell(p)=ln binom(N, n)+n ln p+(N-n)ln(1-p)
  $
  $
    (dif ell)/(dif p)=n/p-(N-n)/(1-p)
    =(n-N p)/(p(1-p))=0
  $
  解得 $hat(p)=n/N$，且
  $
    (dif^2 ell)/(dif p^2)
    =-n/p^2-(N-n)/(1-p)^2<0
  $
  当 $n=0$ 或 $n=N$ 时，最大值分别在 $p=0$ 或 $p=1$ 取得，因此统一有
  $
    hat(p)=n/N
  $
  利用二项分布的 $E[n]=N p$、$"Var"[n]=N p(1-p)$，得到
  $
    E[hat(p)]=E[n]/N=p, quad
    "Var"[hat(p)]=(N p(1-p))/N^2=(p(1-p))/N
  $
  所以 $hat(p)$ 无偏。

  在 $0<p<1$ 时，Fisher信息为
  $
    I(p) & =-E[(dif^2 ell)/(dif p^2)] \
         & =E[n]/p^2+(N-E[n])/(1-p)^2 \
         & =N/p+N/(1-p)=N/(p(1-p))
  $
  无偏估计的Cramér-Rao下界为
  $
    "Var"[hat(p)]>=1/I(p)=(p(1-p))/N
  $
  这恰好等于前面计算的精确方差，故 $hat(p)$ 达到最小方差边界。$p=0,1$ 时计数分布退化，估计量的方差直接为零。
]


#exercise(subname: [6.3])[
  (a) 重新考虑二项分布的随机变量 $n$，每次试验结果（成功或失败）的概率为 $p$ 和 $q=1-p$。利用习题6.2得到的 $p$ 的估计量，构造不对称度
  $
    alpha=p-q=2p-1
  $
  的最大似然估计量 $hat(alpha)$，并求标准差 $sigma_(hat(alpha))$。

  (b) 假设需要测量某个非常小的不对称度，预计大约是 $alpha approx 10^(-3)$ 水平。如果要求标准差不大于 $alpha$ 的三分之一，至少需要多少次试验？
]

#solution[
  #newpara()
  *(a)* $alpha=2p-1$ 与 $p$ 一一对应。由最大似然估计的不变性，
  $
    hat(alpha)=2hat(p)-1=(2n)/N-1=(2n-N)/N
  $
  线性变换给出
  $
    E[hat(alpha)]=2p-1=alpha
  $
  $
    "Var"[hat(alpha)]
    =4"Var"[hat(p)]
    =(4p(1-p))/N
    =(1-alpha^2)/N
  $
  因而标准差为
  $
    sigma_(hat(alpha))=sqrt((1-alpha^2)/N)
  $
  实际数据中，可用 $hat(alpha)$ 代入，给出标准差的估计
  $
    hat(sigma)_(hat(alpha))=sqrt((1-hat(alpha)^2)/N)
  $
  #newpara()
  *(b)* 要求 $sigma_(hat(alpha))<=abs(alpha)/3$，平方后得到
  $
    (1-alpha^2)/N<=alpha^2/9
    quad ==> quad N>=(9(1-alpha^2))/alpha^2
  $
  取 $alpha=10^(-3)$，有
  $
    N>=(9(1-10^(-6)))/10^(-6)
    =8 thin 999 thin 991
  $
  因此，按该不对称度计算的最少整数试验次数为 $8 thin 999 thin 991$，即约 $9 times 10^6$ 次。
]


#exercise(subname: [6.4])[
  考虑Poisson变量的单次观测值 $n$。均值 $nu$ 的最大似然估计量为多少？证明该估计量是无偏的并求其方差。证明 $hat(nu)$ 的方差等于最小方差边界。
]

#solution[
  似然函数为
  $
    L(nu)=(e^(-nu)nu^n)/(n!), quad nu>=0
  $
  当 $n>0$ 时，在 $nu>0$ 上取对数并求导，
  $
    ell(nu)=-nu+n ln nu-ln n!
  $
  $
    (dif ell)/(dif nu)=-1+n/nu=0, quad
    (dif^2 ell)/(dif nu^2)=-n/nu^2<0
  $
  因此最大值在 $hat(nu)=n$ 取得。若 $n=0$，则 $L(nu)=e^(-nu)$ 随 $nu$ 单调下降，在 $nu=0$ 最大，同样得到
  $
    hat(nu)=n
  $
  由Poisson分布的均值与方差，
  $
    E[hat(nu)]=E[n]=nu, quad
    "Var"[hat(nu)]="Var"[n]=nu
  $
  所以估计量无偏。

  对 $nu>0$，Fisher信息为
  $
    I(nu)=-E[(dif^2 ell)/(dif nu^2)]
    =E[n]/nu^2=1/nu
  $
  相应的无偏估计方差下界为
  $
    "Var"[hat(nu)]>=1/I(nu)=nu
  $
  精确方差恰好等于这个下界，故 $hat(nu)=n$ 是有效估计量。$nu=0$ 时必有 $n=0$，方差也为零。
]
