#import "@preview/scripst:1.1.2": *

#pagebreak(weak: true)
#show heading: it => block(sticky: true, it)
#show figure: set block(breakable: false)
#show raw.where(block: true): it => block(
  breakable: it.text.split("\n").len() > 45, it)

= 基于ROOT的拟合

// 第十一讲 lecture_11_Fit_v3.pdf，第1–5页。
此前已经用过直方图类 `TH1I`、`TH1F`、`TH1D` 和 `TH2F`，用 `gRandom` 和 `TFile` 生成随机数并保存结果，也使用过 `TMath`、`TF1`、`TF2`、`TF3` 以及 `TTree`、`TBranch` 和 `RDataFrame`。这些对象可以分别组织拟合用的计数、函数和逐事例数据。

把测量结果与模型放在一起，需要展示数据、估计模型参数，并量化数据与模型的一致性。参数估计包含点估计及不确定性的估计。最小二乘法和极大似然法都可以借助 ROOT 实现。

#figure(image("pic/chap10-lab/physics-fits.png", width: 96%), caption: [一维不变质量拟合与多维质量分布示例。对应 #link("https://doi.org/10.1103/PhysRevLett.128.162001")[PRL *128*, 162001 (2022)] 和 #link("https://doi.org/10.1103/PhysRevLett.131.071901")[PRL *131*, 071901 (2023)]。])

本章先介绍分箱直方图拟合及不分箱扩展极大似然，再讨论 `TMinuit` 和 `ROOT::Math::Minimizer`。RooFit 将 PDF、参数和数据组织为可组合的对象，便于进行联合拟合、轮廓似然扫描及玩具样本检验。

== 直方图拟合

=== 期望计数与目标函数

// 第6页。
设第 $i$ 个 bin 的范围为 $[a_i,b_i]$，观测事例数为 $n_i$，$f(x;theta)$ 在拟合区间内归一化。若期望总事例数为 $N$，则事件密度 $y(x)=N f(x;theta)$，每个 bin 的期望计数为
$
  nu_i = N integral_(a_i)^(b_i) f(x;theta) dif x
      approx N (b_i-a_i) f(x_i;theta).
$
$x_i$ 是 bin 中心。中心近似需要 PDF 在该 bin 内变化缓慢。`TH1::Fit()` 比较的是函数预测的 bin 内容与观测 bin 内容，给函数配参数时需要统一两者的单位。

默认采用带观测误差的卡方拟合
$ chi^2 = sum_i ((n_i-nu_i)/e_i)^2, quad e_i = "GetBinError"(i). $
未加权计数直方图默认 $e_i=sqrt(n_i)$。误差为零的 bin 在默认卡方拟合中被排除。加 `L` 选项可对每个未加权计数 bin 使用泊松概率进行似然拟合，目标函数等价于
$ -2 ln cal(L) = -2 sum_i ln "Poisson"(n_i;nu_i). $
有观测空 bin 时仍有泊松因子 $exp(-nu_i)$。每个 bin 只有少量事例时，泊松形式能直接保留计数模型。

=== FitPanel 与拟合显示

// 第7–8页。
在 ROOT 的交互画布上右击直方图，从上下文菜单打开 FitPanel，可选拟合函数、范围及算法。选定高斯函数后，在 Options 中启用 Fit Parameters，统计框会显示拟合系数、均值、标准差、对应误差及 $chi^2 / "ndf"$。例如图中的 `Sigma` 指高斯分布的标准差。

#figure(image("pic/chap10-lab/fit-panel.png", width: 90%), caption: [直方图的右键菜单与 FitPanel。])
#figure(image("pic/chap10-lab/fit-statistics.png", width: 69%), caption: [高斯拟合之后显示的统计框。])

交互面板适合快速查看数据。批量分析或自定义函数可以在宏中写明函数、参数设置及拟合选项。

=== TH1::Fit 接口与选项

// 第9–10页。
```cpp
TFitResultPtr TH1::Fit(TF1* f1,
                      Option_t* option = "",
                      Option_t* goption = "",
                      Double_t xxmin = 0,
                      Double_t xxmax = 0);
```

`f1` 指向拟合函数，`option` 控制拟合过程，`goption` 传递绘图选项，`xxmin` 和 `xxmax` 指定拟合区间的上下限。

#figure(three-line-table[
  | 选项 | 作用 |
  | --- | --- |
  | `L` | 采用泊松计数似然而非默认卡方目标函数 |
  | `WL` | 对加权直方图使用加权似然选项及相应的误差处理 |
  | `I` | 以 bin 内的函数平均值代替 bin 中心的函数值 |
  | `E` | 用 MINOS 估计参数的上下误差 |
  | `R` | 使用 `TF1` 定义的拟合区间 |
  | `S` | 保存完整的 `TFitResult` 供读取 |
])

`I` 使用函数在 bin 上的积分除以 bin 宽度。一维等宽直方图若直接拟合计数，并将密度形状乘以一个自由系数，则该系数也包含 bin 宽度。对于不等宽 bin，需要明确使用每个 bin 的积分计数，或把数据和模型统一为按宽度缩放的密度。#link("https://root.cern.ch/doc/master/classTH1.html")[TH1::Fit 选项及目标函数]

=== 简单高斯拟合与结果提取

// 第11–13页。
`gausn` 对应 $p_0 exp(-(x-p_1)^2/(2 p_2^2))/(sqrt(2 pi) p_2)$，其中 $p_0$ 是整条函数的积分，$p_1$ 和 $p_2$ 分别是均值和标准差。对等宽的原始计数直方图，若用中心近似并以全区间产额参数化，$p_0$ 约为总产额乘以 bin 宽度。普通 `gaus` 的参数 0 则是峰高。

```cpp
hpx->Fit("gausn");
auto result = hpx->Fit("gausn", "S", "", -3., 3.);
if (auto* gaus = hpx->GetFunction("gausn")) {
    gaus->SetLineColor(2);
    double chi2 = gaus->GetChisquare();
    double area = gaus->GetParameter(0);
    double areaError = gaus->GetParError(0);
}
```

`TFitResultPtr` 可转换为拟合状态码。使用 `S` 后，也能读取完整结果中的协方差矩阵、参数误差和拟合统计量。

```cpp
int fitStatus = result;
if (result.Get() && fitStatus == 0 && result->IsValid()) {
    TMatrixDSym cov = result->GetCovarianceMatrix();
    double chi2 = result->Chi2();
    double par0 = result->Parameter(0);
    double err0 = result->ParError(0);
    result->Print("V");

    TFile output("fit-result.root", "RECREATE");
    result->Write("fitResult");
}
```

直方图对数据分布的展示较直观。统计量充足时，可用它估计分布中心和宽度。分箱使同一个 bin 内的各事例共享一个计数，拟合精度可能依赖 bin 的边界和宽度。原教学示例为 `Lec11/ex1.C`，后面再给出显式定义 `TF1` 的写法。

== 不分箱与扩展极大似然

=== 不分箱似然与区间归一化

// 第14–16页。
独立观测 $x_1,...,x_N$ 有共同的概率密度 $f(x;theta)$。似然函数和负对数似然为
$
  cal(L)(bold(x);theta) = product_(i=1)^N f(x_i;theta), quad
  "NLL"(theta) = -sum_(i=1)^N ln f(x_i;theta).
$
极大似然估计是使 $cal(L)$ 取全局极大的参数，也可通过最小化 NLL 求得。每个事例的观测值分别进入似然。对于单次直接计算，求和工作量随样本大小近似线性增加。

设实际拟合区间为 $[x_"min",x_"max"]$。如果形状函数是 $F(x;theta)$，用于入选事例的 PDF 为
$ f(x;theta) = (F(x;theta)) / (integral_(x_"min")^(x_"max") F(u;theta) dif u). $
积分通常随参数变化，须在改变参数后重新计算。

以 $tau=1$ 的指数衰变为例，只保留 $0 <= t < 5$ 内的事例。全区间的 PDF 是 $exp(-t/tau)/tau$，条件在这个观测区间内的 PDF 是
$ f(t;tau) = exp(-t/tau)/(tau (1-exp(-5/tau))). $
若仍用前一个 PDF，极大似然估计就是截断样本的均值。其期望为 $tau - 5/(exp(5/tau)-1)$，比真值小，因此趋势上会低估 $tau$。

#figure(image("pic/chap10-lab/truncated-lifetime.png", width: 100%), caption: [截断指数分布与两种归一化下的 pull。使用全区间 PDF 时，pull 的中心出现负偏移。])

=== 两类事例的比例

// 第17页。
若两个过程的密度 $p_1(x)$ 和 $p_2(x)$ 都在同一拟合区间内归一化，则混合分布为
$ f(x;f_1) = f_1 p_1(x) + (1-f_1)p_2(x), quad 0 <= f_1 <= 1. $
归一化要求两个系数之和为 1，因此只需拟合一个比例。若还要估计绝对产额，则需在似然中纳入样本计数的信息。

=== 扩展极大似然

// 第18页。
记信号与本底的期望产额为 $N_s$、$N_b$，总期望为 $nu=N_s+N_b$。将总观测数 $N$ 的泊松概率乘以由归一化密度构造的形状似然，得到
$
  cal(L)(bold(x);nu,theta) =
    (exp(-nu) nu^N)/(N!) product_(i=1)^N f(x_i;theta).
$
用 $nu f(x;theta)=N_s p_s(x)+N_b p_b(x)$ 展开，并略去只依赖数据的常数 $ln(N!)$，有
$
  "NLL" = N_s+N_b - sum_(i=1)^N ln[N_s p_s(x_i)+N_b p_b(x_i)].
$
若总产额可自由变化，无约束项或额外参数关系，固定形状与组分比例时有 $(partial ln cal(L))/(partial nu) = N/nu-1$，故 $hat(nu)=N$。拟合产额是观测区间内的期望数，向其他区间外推需要相应的接受比例。

== TMinuit 与 ROOT::Math::Minimizer

=== 输入数据和 FCN

// 第19–22页。
`TMinuit` 是原 Minuit 的 ROOT C++ 实现。先准备数据，再提供固定签名的目标函数 `FCN`，随后设置起点、步长、参数区间和误差定义。指数样本示例生成 30 个寿命值，生成真值为 $tau=0.5$。实际分析时可将生成步骤换成读入数据。旧式回调通过匿名命名空间中的向量访问观测。

```cpp
#include <TMinuit.h>
#include <TRandom3.h>
#include <cmath>
#include <vector>

namespace {
std::vector<double> decayTimes;

void getData()
{
    TRandom3 random(1234);
    decayTimes.clear();
    for (int i = 0; i < 30; ++i) {
        decayTimes.push_back(random.Exp(0.5));
    }
}

void fcn(int& npar, double* deriv, double& f,
         double par[], int flag)
{
    const double tau = par[0];
    if (tau <= 0.) {
        f = 1.e100;
        return;
    }

    f = 0.;
    for (double time : decayTimes) {
        f += 2. * (std::log(tau) + time / tau);
    }
}
}
```

`par` 保存当前待计算的参数。通过引用 `f` 返回目标函数值，可使用 $chi^2$、$-ln cal(L)$ 或 $-2 ln cal(L)$。`npar` 是当前自由参数数，`deriv` 可用于传递显式导数，`flag` 表示回调的用途。此例由 Minuit 数值求导，直接计算 $-2 ln f(t;tau)$，因此小 PDF 值也无需先算出指数再取对数。若遇到模型在观测点的非法值，应检查模型支持域或排除该参数组合。忽略对应的观测会改变目标函数。

```cpp
getData();
TMinuit minuit(1);
minuit.SetFCN(fcn);
minuit.DefineParameter(0, "xi", 2., 0.01, 1.e-4, 20.);
minuit.SetErrorDef(1.);
minuit.SetMaxIterations(500);
```

`DefineParameter()` 的后两个参数是上下限，同时给 0 表示不设界。对应单参数的 $1 sigma$ 轮廓误差，目标函数用 $chi^2$ 或 $-2 ln cal(L)$ 时 `ErrorDef` 取 1，用 $-ln cal(L)$ 时取 0.5。这里隐含常规的局部或渐近统计条件。

=== MIGRAD、HESSE 与 MINOS

// 第23–27页。
MIGRAD 使用梯度和局部曲率信息迭代，寻找目标函数的极小值。HESSE 在解附近估计曲率，进而计算协方差和抛物线误差。MINOS 固定一个关注参数，其余参数随之重新极小化目标函数，找出目标函数上升到 `ErrorDef` 的上下交点，误差可以不对称。

```cpp
int migradStatus = minuit.Migrad();

double args[] = {500.};
int hesseStatus = 0;
int minosStatus = 0;
minuit.mnexcm("HESSE", args, 1, hesseStatus);
minuit.mnexcm("MINOS", args, 1, minosStatus);

double value, error;
minuit.GetParameter(0, value, error);

double fmin, edm, errdef;
int numVariable, numExternal, covarianceStatus;
minuit.mnstat(fmin, edm, errdef, numVariable,
              numExternal, covarianceStatus);

double errorPlus, errorMinus, errorParabolic, globalCorr;
minuit.mnerrs(0, errorPlus, errorMinus, errorParabolic, globalCorr);
```

输出先列出起点、步长和限界，再报告搜索过程、收敛状态及协方差质量。EDM（Estimated Distance to Minimum）估计当前点的目标函数值离极小值还有多远。应结合退出状态、EDM、协方差状态和参数边界检查拟合。示例输出曾在很小的寿命参数处警告 PDF 非正，日志中的 `CONVERGED` 仍需结合这些警告判断。更小的寿命会使直接计算出的指数下溢到 0，即使实际密度仍为正。

#figure(three-line-table[
  | 量 | 一次课程示例的输出 |
  | --- | --- |
  | 初始 `xi`、步长和范围 | $2$，$0.01$，$[10^(-4),20]$ |
  | 最优 `xi` | $0.574439$ |
  | HESSE 对称误差 | $0.104853$ |
  | MINOS 下、上误差 | $-0.0932292$，$+0.119088$ |
  | 最小 $-2 ln cal(L)$ | $26.7439$ |
  | MIGRAD 的 EDM | $5.20441 times 10^(-7)$ |
])

在这一简单全区间指数模型下，解析估计量是 $hat(tau)=overline(t)$。它也可以作为调试 FCN 的交叉检验。数值最小化器返回的是 FCN 的最小值，含义取决于 FCN 的定义和其中保留的常数。

=== 使用通用最小化接口

// 第28–29页。
`ROOT::Math::Minimizer` 提供统一接口，`ROOT::Math::Factory::CreateMinimizer()` 根据名字和算法创建实现。可以选 Minuit、Minuit2 等后端，具体选项取决于 ROOT 可用组件。例如 Minuit 或 Minuit2 常用 Migrad，也有 Simplex、Combined 和 Scan 等算法。GSLMultiMin 提供 ConjugateFR、ConjugatePR、BFGS、BFGS2 及 SteepestDescent 等方法，还可以按安装配置使用 GSLSimAn 或 Genetic 后端。

```cpp
#include <Math/Factory.h>
#include <Math/Minimizer.h>
#include <memory>

std::unique_ptr<ROOT::Math::Minimizer> minimizer(
    ROOT::Math::Factory::CreateMinimizer("Minuit2", "Migrad"));
```

随后用 `ROOT::Math::Functor` 包装目标函数，调用 `SetFunction()`、`SetVariable()` 或 `SetLimitedVariable()` 设置输入，再用 `Minimize()` 求解并通过 `X()`、`Errors()` 等读取结果。Minuit 和这里的通用最小化接口主要负责数值优化，数据管理及拟合图可在外部组织。#link("https://root.cern.ch/doc/master/classTMinuit.html")[TMinuit]、#link("https://root.cern.ch/doc/master/classROOT_1_1Math_1_1Minimizer.html")[ROOT::Math::Minimizer]、#link("https://root.cern.ch/doc/master/NumericalMinimization_8py.html")[数值最小化示例]

教学宏 `Lec11/minuit.C` 展示了回调式拟合。安装 ROOT 后，也可到 `root-config --tutdir` 返回位置的 `math/fit` 查看 `Ifit.C` 和 `NumericalMinimization.py`。#link("https://cds.cern.ch/record/2296388/files/minuit.pdf")[原 Minuit 手册]

== RooFit 的模型与对象

=== 构建可组合的 PDF

// 第30–33页。
RooFit 最初由 Wouter Verkerke 与 David Kirkby 为 BaBar 开发，后来成为粒子物理分析中广泛使用的 ROOT 工具包。多个信号、本底、参数关系和样本可以分别写成对象，再组成联合模型。RooFit 可以做不分箱极大似然拟合，将数据、总模型和组分叠加绘图，并从模型生成玩具蒙特卡罗样本。#link("https://root.cern/manual/roofit/")[RooFit 手册]

对每个允许的参数 $theta$，概率密度 $p(bold(x);theta)$ 在支持域上非负，且满足
$ integral_Omega p(bold(x);theta) dif bold(x) = 1. $
$bold(x)$ 是被测的可观测量，$theta$ 是决定模型形状的参数。模型可以有多个可观测量，归一化时同时对相应维数积分。在 RooFit 中，PDF 的归一化依赖所选可观测量集合和区间。定义拟合区间或改变系数的参考范围时，应确认产额对应的区域。

#figure(image("pic/chap10-lab/roofit-pdf.png", width: 77%), caption: [一维 PDF 与二维联合 PDF 在各自的支持域上归一化。])

#figure(three-line-table[
  | 数学或数据对象 | RooFit 类 |
  | --- | --- |
  | 实变量 $x$ | `RooRealVar` |
  | 实函数 $f(x)$ | `RooAbsReal` |
  | 概率密度 | `RooAbsPdf` |
  | 表示空间点的一组变量 | `RooArgSet` |
  | 实函数的积分 | `RooRealIntegral` |
  | 数据集接口 | `RooAbsData` |
])

=== 高斯及其他组分

// 第34–35页。
一个高斯 PDF 涉及四个对象，也就是可观测量、均值、标准差及 PDF 本身。下面的代码里，可观测量 $m_("ES")$ 的单位为 GeV，范围为 $[5.20,5.30]$。均值从 $5.28$ 开始，宽度从 $0.0027$ 开始。

```cpp
RooRealVar mes("mes", "m_{ES} (GeV)", 5.20, 5.30);
RooRealVar sigmean("sigmean", "B^{#pm} mass", 5.28, 5.20, 5.30);
RooRealVar sigwidth("sigwidth", "B^{#pm} width", 0.0027, 0.001, 1.);
RooGaussian signal("signal", "signal PDF", mes, sigmean, sigwidth);
```

#figure(three-line-table[
  | 组分 | 对应的模型 |
  | --- | --- |
  | `RooArgusBG` | Argus 阈值本底 |
  | `RooBCPEffDecay`、`RooBMixDecay` | 含 CP 破坏或混合的中性 $B$ 衰变 |
  | `RooBifurGauss` | 左右宽度不同的高斯 |
  | `RooBreitWigner` | Breit–Wigner 峰 |
  | `RooCBShape` | Crystal Ball 形状 |
  | `RooChebychev`、`RooPolynomial` | Chebyshev 多项式及普通多项式 |
  | `RooDecay`、`RooExponential` | 衰变及指数形状 |
  | `RooDircPdf` | DIRC 分辨率模型 |
  | `RooDstD0BG` | $D^*$ 本底 |
  | `RooGaussian` | 高斯分布 |
  | `RooKeysPdf`、`Roo2DKeysPdf` | 一维及二维核密度估计 |
  | `RooVoigtian` | Breit–Wigner 与高斯的卷积 |
])

`RooGenericPdf` 可以根据表达式定义形状。例如已有 `x`、`y`、`a`、`b` 这四个变量时，可以构造

```cpp
RooGenericPdf gp("gp", "Generic PDF", "exp(x*y+a)-b*x",
                 RooArgList(x, y, a, b));
```

使用这个表达式时须确保在可允许的变量和参数范围内非负，并且可归一化。RooFit 负责计算归一化因子。

=== 高斯信号与 Argus 本底

// 第36–38页。
用高斯函数描述信号，用 Argus 函数描述有端点的本底。给 `RooAddPdf` 提供与 PDF 数目相同的一组产额时，模型支持扩展拟合。例中组合模型按 $200:800$ 的比例产生固定的2000个事件，再拟合两个产额。

```cpp
#include "RooAddPdf.h"
#include "RooArgusBG.h"
#include "RooConstVar.h"
#include "RooDataSet.h"
#include "RooFitResult.h"
#include "RooGaussian.h"
#include "RooPlot.h"
#include "RooRealVar.h"
#include "TCanvas.h"
#include <memory>

using namespace RooFit;

void runArgusModel()
{
    RooRealVar mes("mes", "m_{ES} (GeV)", 5.20, 5.30);
    RooRealVar mean("sigmean", "B mass", 5.28, 5.20, 5.30);
    RooRealVar width("sigwidth", "B width", 0.0027, 0.001, 1.);
    RooGaussian signal("signal", "signal PDF", mes, mean, width);

    RooRealVar argpar("argpar", "Argus shape", -20., -100., -1.);
    RooArgusBG background("background", "Argus PDF",
                          mes, RooConst(5.291), argpar);
    RooRealVar nsig("nsig", "signal events", 200., 0., 10000.);
    RooRealVar nbkg("nbkg", "background events", 800., 0., 10000.);
    RooAddPdf model("model", "Gaussian + Argus",
                    RooArgList(signal, background), RooArgList(nsig, nbkg));

    std::unique_ptr<RooDataSet> data{model.generate(RooArgSet(mes), 2000)};
    std::unique_ptr<RooFitResult> result{
        model.fitTo(*data, Extended(true), Save(true))
    };
    result->Print("V");

    std::unique_ptr<RooPlot> frame{mes.frame()};
    data->plotOn(frame.get());
    model.plotOn(frame.get());
    model.plotOn(frame.get(), Components(background), LineStyle(kDashed));
    TCanvas canvas("argus", "Gaussian + Argus", 800, 600);
    frame->Draw();
    canvas.SaveAs("argus-fit.pdf");
}
```

`RooPlot` 同时显示事例计数和模型曲线，`Components()` 可单独画出本底。如果要模拟一个扩展模型在重复实验中的总计数涨落，可以使用扩展生成。以上的2000个事例则是固定总数的示例。#link("https://root.cern.ch/doc/master/classRooAddPdf.html")[RooAddPdf]、#link("https://root.cern.ch/doc/master/classRooAbsPdf.html")[RooAbsPdf]

#figure(image("pic/chap10-lab/argus-fit.png", width: 57%), caption: [高斯加 Argus 的拟合图，总模型与本底分别绘出。])

== 三体衰变质量谱和联合拟合

=== LHCb 直接 CP 破坏测量示例

// 第39–40页。
LHCb 在 $B^plus.minus arrow K^plus.minus K^+ K^-$ 衰变中测量了直接 CP 破坏。2011年样本和2011–2012年合并样本对应两项测量。#link("https://arxiv.org/abs/1306.1246")[PRL *111*, 101801 (2013)]、#link("https://arxiv.org/abs/1408.5373")[PRD *90*, 112004 (2014)]

#figure(image("pic/chap10-lab/lhcb-mass-fits.png", width: 83%), caption: [实验质量谱的两个电荷样本。原分析分别描述信号、组合本底和其他衰变贡献。])

教学模型只取高斯信号和指数型组合本底。第一组参数用来展示形状，取 $N_"sig"=100000$、$mu=5280 "MeV"$、$sigma=15 "MeV"$、$N_"bkg"=40000$ 和指数斜率 $a=-0.004 "MeV"^(-1)$。

#figure(image("pic/chap10-lab/toy-model.png", width: 72%), caption: [简化的信号、本底以及总模型。])

=== 单一样本的生成与拟合

// 第41–46页。
下面的代码用另一组配置生成并拟合样本。可观测量是 $B^-$ 候选粒子的三体不变质量，区间为 $[5080,5580] "MeV"$。初始形状参数为 $mu=5283.5 "MeV"$、$sigma=15.5 "MeV"$、$a=-0.003 "MeV"^(-1)$。代码直接用这些初值对应的 PDF 生成，因此这些值同时是这一组代码的生成真值。设置 `setBins(200)` 可供后续转成分箱数据，原始 `RooDataSet` 仍保存每个事例。

```cpp
// 接续前例的 RooFit 头文件，另包含 RooExponential.h 与 TLegend.h。
RooRealVar massMinus("mass_Bminus", "m(K^{-}K^{+}K^{-}) [MeV]",
                     5080., 5580.);
massMinus.setBins(200);
RooRealVar mu("mu", "mu", 5283.5, 5270., 5300.);
RooRealVar sigma("sigma", "sigma", 15.5, 5., 30.);
RooRealVar slope("slope", "slope", -3.e-3, -1.e-2, 0.);
RooRealVar nsigMinus("Nsig_Bminus", "B- signal", 100000., 0., 200000.);
RooRealVar nbkgMinus("Nbkg_Bminus", "B- background", 40000., 0., 200000.);

RooGaussian sigMinus("sig_Bminus", "B- signal", massMinus, mu, sigma);
RooExponential bkgMinus("bkg_Bminus", "B- background", massMinus, slope);
RooAddPdf modelMinus("model_Bminus", "B- model",
                     RooArgList(sigMinus, bkgMinus),
                     RooArgList(nsigMinus, nbkgMinus));

std::unique_ptr<RooDataSet> data{
    sigMinus.generate(RooArgSet(massMinus), 100000)
};
std::unique_ptr<RooDataSet> background{
    bkgMinus.generate(RooArgSet(massMinus), 40000)
};
data->append(*background);
std::unique_ptr<RooFitResult> result{
    modelMinus.fitTo(*data, RooFit::Extended(true), RooFit::Save(true))
};
result->Print("V");
```

两种组分分别生成固定的100000和40000个事例。用 `Save(true)` 获得 `RooFitResult`，可检查 `status()`、`covQual()`、`edm()` 及 `floatParsFinal()`。`MINIMIZE=0` 和 `HESSE=0` 分别表示此次最小化和曲率计算成功，还应结合协方差质量、误差大小及边界检查结果。一次示例输出为

#figure(three-line-table[
  | 参数 | 拟合值及对称误差 |
  | --- | --- |
  | $N_"bkg,B−"$ | $40028 plus.minus 224$ |
  | $N_"sig,B−"$ | $99972 plus.minus 332$ |
  | $mu$ (MeV) | $5283.5 plus.minus 0.0537$ |
  | $sigma$ (MeV) | $15.432 plus.minus 0.0435$ |
  | $a$ ($"MeV"^(-1)$) | $-0.0029818 plus.minus 0.0000367$ |
])

该例的最小 NLL 约为 $-799217$，EDM 约为 $5.23 times 10^(-6)$，并报告了完整的协方差矩阵。NLL 的绝对值随保留的常数及数据单位变化。

```cpp
using namespace RooFit;
std::unique_ptr<RooPlot> plot{
    massMinus.frame(Bins(50), Title("Example Fit"))
};
data->plotOn(plot.get(), Name("data"), MarkerSize(0.75));
modelMinus.plotOn(plot.get(), Components(bkgMinus), Name("background"),
                  FillStyle(3244), FillColor(kOrange),
                  LineColor(kOrange), DrawOption("FL"));
modelMinus.plotOn(plot.get(), Name("model"), LineColor(kBlue));
modelMinus.plotOn(plot.get(), Components(sigMinus), Name("signal"),
                  LineColor(kRed), LineStyle(kDashed));
data->plotOn(plot.get(), Name("data_top"), MarkerSize(0.75));

TCanvas canvas("canvas", "canvas", 1200, 675);
plot->Draw();
TLegend legend(0.60, 0.70, 0.90, 0.90);
legend.AddEntry(plot->findObject("data_top"), "Data", "lep");
legend.AddEntry(plot->findObject("model"), "Model", "l");
legend.AddEntry(plot->findObject("signal"), "Signal", "l");
legend.AddEntry(plot->findObject("background"), "Background", "f");
legend.Draw();
canvas.SaveAs("example_fit.pdf");
```

先绘制数据以确定模型曲线使用的归一化。可以在模型及组分之后再次绘制数据点，让它们出现在图层上方。这里的50个 bin 只用于绘图。

#figure(image("pic/chap10-lab/toy-single-fit.png", width: 79%), caption: [单个电荷样本的玩具拟合。数据、总模型、信号和本底使用不同符号和线型。])

=== 两个电荷样本的联合拟合

// 第47–50页。
以 $N_-$、$N_+$ 表示两种电荷的信号产额，定义玩具模型中的不对称参数
$ A_"CP" = (N_--N_+)/(N_-+N_+), quad N_+ = N_- (1-A_"CP")/(1+A_"CP"). $
若 $N_-=100000$ 且 $A_"CP"=-0.06$，则 $N_+ approx 112766$。真实数据中，由计数直接得到的是原始不对称，解释为物理 CP 不对称还要考虑探测、产生等效应。

这组代码接续单样本示例，并使用 `RooFormulaVar.h`、`RooAddition.h`、`RooMinimizer.h` 及 `TFile.h` 中的接口。为 $B^+$ 候选质量定义另一个可观测量。两种电荷的高斯均值和宽度、本底斜率设为同一组参数，而本底产额各自浮动。用公式变量令 $N_+$ 随 $N_-$ 与 $A_"CP"$ 改变。

```cpp
mu.setVal(5283.5);
sigma.setVal(15.5);
slope.setVal(-3.e-3);
nsigMinus.setVal(100000.);
nbkgMinus.setVal(40000.);

RooRealVar massPlus("mass_Bplus", "m(K^{+}K^{+}K^{-}) [MeV]", 5080., 5580.);
massPlus.setBins(200);
RooRealVar acp("ACP", "ACP", -0.06, -0.1, 0.1);
RooFormulaVar nsigPlus("Nsig_Bplus", "(1.-@0)*@1/(1.+@0)",
                       RooArgList(acp, nsigMinus));
RooRealVar nbkgPlus("Nbkg_Bplus", "B+ background", 40000., 0., 200000.);

RooGaussian sigPlus("sig_Bplus", "B+ signal", massPlus, mu, sigma);
RooExponential bkgPlus("bkg_Bplus", "B+ background", massPlus, slope);
RooAddPdf modelPlus("model_Bplus", "B+ model",
                    RooArgList(sigPlus, bkgPlus), RooArgList(nsigPlus, nbkgPlus));
```

分别从信号和本底生成两组数据，再在每组内合并事件。

```cpp
auto makeSample = [](RooAbsPdf& sig, RooAbsPdf& bkg, RooRealVar& mass,
                     int nSignal, int nBackground) {
    RooArgSet observables(mass);
    auto sample = std::make_unique<RooDataSet>("sample", "", observables);
    if (nSignal > 0) {
        std::unique_ptr<RooDataSet> signal{
            sig.generate(observables, nSignal)
        };
        sample->append(*signal);
    }
    if (nBackground > 0) {
        std::unique_ptr<RooDataSet> bg{
            bkg.generate(observables, nBackground)
        };
        sample->append(*bg);
    }
    return sample;
};

auto dataMinus = makeSample(sigMinus, bkgMinus, massMinus, 100000, 40000);
auto dataPlus  = makeSample(sigPlus,  bkgPlus,  massPlus,  112766, 40000);
```

两个数据集相互独立，似然相乘，NLL 相加。共享参数由两个样本共同约束。用 `RooMinimizer` 对总 NLL 执行 MIGRAD、HESSE，并对 $A_"CP"$ 运行 MINOS。`NumCPU(2)` 的行为取决于评估后端，例如现代 CPU 评估后端可能忽略这一选项。

```cpp
using namespace RooFit;
std::unique_ptr<RooAbsReal> nllMinus{
    modelMinus.createNLL(*dataMinus, Extended(true))
};
std::unique_ptr<RooAbsReal> nllPlus{
    modelPlus.createNLL(*dataPlus, Extended(true))
};
RooAddition totalNll("total_nll", "total NLL", RooArgList(*nllMinus, *nllPlus));
RooMinimizer optimizer(totalNll);
optimizer.setMinimizerType("Minuit2");
int migradCode = optimizer.migrad();
int hesseCode = optimizer.hesse();
int minosCode = optimizer.minos(RooArgSet(acp));

std::unique_ptr<RooFitResult> fitresult{optimizer.save()};
fitresult->Print("V");
fitresult->correlationMatrix().Print("V");
TFile output("cp-fit.root", "RECREATE");
fitresult->Write("nll");
```

原示例得到 $A_"CP" = -0.059551$，MINOS 的下、上误差分别为 $-0.00220$ 和 $+0.00230$。图中的 $B^+$ 样本信号峰更高，与负的不对称符号相符。质量谱的组分分解与最小化诊断应同时检查。#link("https://root.cern.ch/doc/master/classRooMinimizer.html")[RooMinimizer]

#figure(image("pic/chap10-lab/toy-cp-fit.png", width: 93%), caption: [两种电荷的玩具样本联合拟合。两图使用共同的质量峰形状参数。])

== 轮廓似然与玩具样本

=== 轮廓似然比

// 第51–52页。
把拟合参数分为感兴趣的 $p$ 和其余参数 $q$。$hat(p),hat(q)$ 是全局的极大似然估计。固定 $p$ 后，重新求最优的 $hat(hat(q))(p)$。轮廓似然比与固定干扰参数的比值分别为
$
  lambda(p) = (cal(L)(p,hat(hat(q))(p)))/(cal(L)(hat(p),hat(q))),
  quad
  Q(p) = (cal(L)(p,hat(q)))/(cal(L)(hat(p),hat(q))).
$
固定 $p$ 时，调整 $q$ 可以增加似然，因此 $Q(p) <= lambda(p)$ 且 $-ln Q(p) >= -ln lambda(p)$。当参数相关时，把 $q$ 固定在全局解可能使曲线偏陡，所得误差偏小。RooFit 可以用 `createProfile()` 让其余参数在每个点重新优化。

```cpp
std::unique_ptr<RooPlot> scanFrame{acp.frame(-0.065, -0.055)};
totalNll.plotOn(scanFrame.get(), RooFit::ShiftToZero(),
                RooFit::LineColor(kBlue), RooFit::LineWidth(1));
std::unique_ptr<RooAbsReal> profile{totalNll.createProfile(RooArgSet(acp))};
profile->plotOn(scanFrame.get(), RooFit::ShiftToZero(),
                RooFit::LineColor(kRed), RooFit::LineWidth(1));
scanFrame->Draw();
```

#figure(image("pic/chap10-lab/profile-compare.png", width: 79%), caption: [蓝色为固定其余参数得到的 NLL 差，红色为逐点重新优化得到的轮廓 NLL 差。])

也可先记录全局最小 NLL，在各扫描点固定 $p$ 并对其余参数重复运行 MIGRAD。比较时必须保留因子 2
$
  -2 ln lambda(p) = 2 ["NLL"_"profile"(p)-"NLL"_"min"].
$
在单参数及常规渐近条件下，该曲线跨过 $1,4,9$ 的位置近似给出 $1 sigma,2 sigma,3 sigma$ 的区间边界。例如以最优 $A_"CP"$ 为中心，在左右各取10个点，距离最远为 $0.008$，每点重拟合。用 `TGraph`（`TGraph.h`）画 $2 Delta "NLL"$ 后从交点读取区间。

```cpp
const double bestACP = acp.getVal();
const double bestNll = totalNll.getVal();
std::unique_ptr<RooArgSet> parameters{
    totalNll.getParameters(RooArgSet{})
};
std::unique_ptr<RooArgSet> snapshot{parameters->snapshot()};

const bool wasConstant = acp.isConstant();
acp.setConstant(true);
TGraph curve;
for (int i = -10; i <= 10; ++i) {
    parameters->assignValueOnly(*snapshot);
    const double point = bestACP + i * 0.0008;
    acp.setVal(point);
    RooMinimizer scanMinimizer(totalNll);
    scanMinimizer.setMinimizerType("Minuit2");
    if (scanMinimizer.migrad() == 0) {
        curve.AddPoint(point, 2. * (totalNll.getVal() - bestNll));
    }
}
parameters->assignValueOnly(*snapshot);
acp.setConstant(wasConstant);
```

扫描应覆盖两侧交点并检查各点收敛。若用于检验指定的 $p_0$，统计量取该点的 $-2 ln lambda(p_0)$。小样本、参数边界或缺乏可识别性时，显著性与区间覆盖率需要按具体模型验证。

#figure(image("pic/chap10-lab/profile-scan.png", width: 77%), caption: [手动扫描 $A_"CP"$ 得到的轮廓似然曲线以及 $1,4,9$ 三条水平线。])

=== 玩具数据集与 pull

// 第53–55页。
要检查联合拟合对 $A_"CP"$ 的偏差和误差估计，可以从相同的生成真值独立重复实验。每次重置生成参数，分别从泊松分布抽取两个电荷样本中的信号和本底数，再生成事件。这里的四个期望数是 $100000,40000,112765.95744,40000$。把逐事件数据转为 `RooDataHist` 后，目标函数主要按 bin 计算，便于重复拟合。需要包含 `TRandom3.h`、`RooDataHist.h` 和 `<vector>`，并沿用上面的模型和 `makeSample`。

```cpp
TRandom3 random(1234);
const int nToys = 1000;
std::vector<double> values, errors, pulls;
const double trueACP = -0.06;

for (int i = 0; i < nToys; ++i) {
    mu.setVal(5283.5);
    sigma.setVal(15.5);
    slope.setVal(-3.e-3);
    nsigMinus.setVal(100000.);
    nbkgMinus.setVal(40000.);
    nbkgPlus.setVal(40000.);
    acp.setVal(trueACP);

    auto toyMinus = makeSample(sigMinus, bkgMinus, massMinus,
                               random.Poisson(100000.),
                               random.Poisson(40000.));
    auto toyPlus = makeSample(sigPlus, bkgPlus, massPlus,
                              random.Poisson(112765.95744),
                              random.Poisson(40000.));
    std::unique_ptr<RooDataHist> histMinus{toyMinus->binnedClone()};
    std::unique_ptr<RooDataHist> histPlus{toyPlus->binnedClone()};

    std::unique_ptr<RooAbsReal> nllM{modelMinus.createNLL(
        *histMinus, Extended(true), Offset(true), IntegrateBins(0.))};
    std::unique_ptr<RooAbsReal> nllP{modelPlus.createNLL(
        *histPlus, Extended(true), Offset(true), IntegrateBins(0.))};
    RooAddition toyNll("toyNll", "", RooArgList(*nllM, *nllP));
    RooMinimizer fit(toyNll);
    fit.setMinimizerType("Minuit2");

    if (fit.migrad() == 0 && fit.hesse() == 0 && acp.getError() > 0.) {
        values.push_back(acp.getVal());
        errors.push_back(acp.getError());
        pulls.push_back((acp.getVal() - trueACP) / acp.getError());
    }
}
```

`IntegrateBins(0.)` 在适用的分箱拟合上启用默认精度的 bin 积分。`Offset(true)` 用偏移改善数值计算。代码示意1000次循环，图示结果来自10000个玩具样本。应同时统计失败的拟合次数，避免仅由通过筛选的子样本判断整套程序的可靠性。

第 $i$ 个玩具样本的 pull 定义为
$ "Pull"_i = (hat(A)_( "CP",i ) - A_"CP"^"true") / hat(sigma)_(A,i). $
在大样本的常规近似下，如果估计无明显偏差、误差标定合理，pull 应近似服从标准正态。其均值反映偏差，宽度反映估计误差与重复实验散布的比例。图中的高斯拟合中心为 $-0.0055 plus.minus 0.0101$，宽度为 $1.0097 plus.minus 0.0071$。

#figure(image("pic/chap10-lab/pull-acp.png", width: 78%), caption: [10000次玩具拟合示例的 $A_"CP"$ pull 分布。])

== 拟合结果的使用

=== 相关和误差传播

// 第56–57页。
`RooFitResult` 保存固定参数、浮动参数初值与终值、误差、协方差、相关系数与最小化诊断。可以画出相关系数矩阵，也可用 HESSE 局部二次近似构造定义在参数上的多元高斯。

```cpp
std::unique_ptr<TH2> corr{fitresult->correlationHist()};
corr->Draw("colz");
std::unique_ptr<RooAbsPdf> hessePdf{
    fitresult->createHessePdf(RooArgSet(frac, mean, sigma))
};
```

后一句的 `frac`、`mean` 和 `sigma` 应为该拟合中参与协方差估计的参数。该 PDF 可表示局部误差椭球。

#figure(grid(
  columns: (1fr, 1fr), gutter: 1em,
  align(center, image("pic/chap10-lab/correlation.png", width: 87%)),
  align(center, image("pic/chap10-lab/hesse-ellipsoid.png", width: 87%)),
), caption: [拟合参数的相关系数矩阵及多元高斯误差椭球。])

对拟合模型的投影或任意函数 $g(theta)$，用参数协方差矩阵 $V$ 做线性传播
$
  sigma_g^2 approx (gradient g)^T V (gradient g).
$
等价地，可用相关矩阵 $C$，并以各参数一个标准差的局部变化估计 $t_i approx sigma_i partial g / partial theta_i$，从而写为 $sigma_g^2 approx bold(t)^T C bold(t)$。这一误差带描述参数拟合的不确定性传到函数值后的影响。

```cpp
using namespace RooFit;
model.plotOn(frame, VisualizeError(*fitresult));
model.plotOn(frame, VisualizeError(*fitresult, RooArgSet(fsig)));
```

第一种用法考虑拟合结果中的浮动参数，第二种只传播所选参数的误差，此处假设 `fsig` 是信号比例。用 `getPropagatedError(*fitresult)` 可计算实函数在当前点的传播误差。#link("https://root.cern.ch/doc/master/classRooAbsReal.html")[RooAbsReal 误差传播]、#link("https://root.cern.ch/doc/master/classRooFitResult.html")[RooFitResult]

#figure(image("pic/chap10-lab/projection-errors.png", width: 80%), caption: [传播全部参数或参数子集的误差后所得的模型投影误差带。])

=== 从 TTree 导入数据

// 第58页。
`RooDataSet` 的构造函数接收一个 `RooArgSet` 以及 `Import()`、`Cut()` 等命名参数。定义的 `RooRealVar` 名称应与输入树中的分支或叶名称匹配。以下代码用到 `TFile.h`、`TTree.h`、`RooDataSet.h`、`RooRealVar.h` 和 `<stdexcept>`。原例从 `sPlot.root` 的 `DTree` 读取三个质量量。变量区间同时约束允许导入的数值。

```cpp
using namespace RooFit;
RooRealVar mkp("mkp", "m(K^{-}p)", 1.4, 2.6);
RooRealVar mjpsip("mjpsip", "", 4., 5.2);
RooRealVar mjpsik("mjpsik", "", 3., 5.2);
RooArgSet observables(mkp, mjpsip, mjpsik);

TFile input("sPlot.root", "READ");
auto* tree = input.Get<TTree>("DTree");
if (input.IsZombie() || !tree) {
    throw std::runtime_error("Cannot read DTree");
}
RooDataSet data("datars", "", observables, Import(*tree), Cut("mkp>0"));
```

若要读入权重，可在可观测量集合中加入对应的权重变量，再传入 `WeightVar("weight")`。导入后应检查 `numEntries()`、有效变量范围和权重统计。#link("https://root.cern.ch/doc/master/classRooDataSet.html")[RooDataSet 构造与导入]

=== 保存参数并用于下次拟合

// 第59–60页。
可以把蒙特卡罗样本拟合出的参数值保存为文本，下一次拟合时再读取，用来设置参数初值或模型配置。

```cpp
std::unique_ptr<RooArgSet> parameters{totalPdf.getParameters(*datars)};
parameters->writeToFile("func/signal.dat");
parameters->readFromFile("func/signal.dat");
```

也可以把 `RooFitResult` 写入 ROOT 文件。下面按参数名匹配旧结果和现有模型的变量，复制值、边界和可用的对称误差。

```cpp
void configureFromFitResult(RooArgSet& variables, const char* path)
{
    TFile input(path, "READ");
    auto* saved = input.Get<RooFitResult>("nll");
    if (input.IsZombie() || !saved) {
        throw std::runtime_error("Cannot read fit result nll");
    }

    for (const auto* group : {&saved->constPars(), &saved->floatParsFinal()}) {
        for (const auto* arg : *group) {
            const auto* source = dynamic_cast<const RooRealVar*>(arg);
            if (!source) continue;
            auto* target = dynamic_cast<RooRealVar*>(
                variables.find(source->GetName()));
            if (!target) continue;

            if (source->hasMin()) target->setMin(source->getMin());
            else target->removeMin();
            if (source->hasMax()) target->setMax(source->getMax());
            else target->removeMax();
            target->setVal(source->getVal());
            if (source->hasError()) target->setError(source->getError());
        }
    }
}
```

新拟合的参数是否固定、是否添加外部约束，需由当前分析决定。复制参数值和误差为初始设置，不会把旧协方差或似然信息纳入新数据的目标函数。

// 第61–63页。第62页为空白。
联合拟合用多个独立样本共同约束共享参数。轮廓似然用于考察某参数的区间或检验统计量，玩具样本用于检查拟合偏差、误差估计和失败率。课堂投票列出的拟合工具有 ROOT、RooFit、Minuit、Python 和其他选项。

== 自定义直方图模型与练习

=== 指定 TF1 的拟合区间和参数

// 第64页。
可以显式构造 `TF1` 并指定拟合区间，设置初值后再调用 `Fit()`。内置 `gaus` 使用 `B` 选项以保留给定的初值或限界。绘图选项中的 `SetOptFit(1111)` 设置显示参数、误差、拟合概率和卡方。

```cpp
TF1 fcn("fcn", "gaus", -3., 3.);
fcn.SetParameters(500., hpx->GetMean(), hpx->GetStdDev());
gStyle->SetOptFit(1111);
hpx->Fit(&fcn, "RB");
double parameters[3];
fcn.GetParameters(parameters);
double chi2 = fcn.GetChisquare();
```

可把拟合命令放在宏中执行，例如进入 `root -l` 后使用 `.x ex1.C`。#link("https://cloud.tsinghua.edu.cn/d/7411f9c6b0a44dba8d47/")[课程示例]

=== 共振峰和二次本底

// 第65页。
把二次多项式与 Breit–Wigner 峰相加。共使用六个参数，包含三个本底系数与峰的幅度、宽度和位置。下面按 `FittingDemo.C` 的 Lorentz 峰参数化写出这两个函数及其和。

```cpp
double background(double* x, double* p)
{
    return p[0] + p[1] * x[0] + p[2] * x[0] * x[0];
}

double lorentzianPeak(double* x, double* p)
{
    const double d = x[0] - p[2];
    const double halfWidth = p[1] / 2.;
    return p[0] * halfWidth / TMath::Pi() /
           (d * d + halfWidth * halfWidth);
}

double fitFunction(double* x, double* p)
{
    return background(x, p) + lorentzianPeak(x, p + 3);
}
```

```cpp
TF1 fitFcn("fitFcn", fitFunction, 0., 3., 6);
fitFcn.SetParameters(1., 1., -1., 10., 0.2, 1.);
fitFcn.FixParameter(4, 0.2);
fitFcn.SetParLimits(5, 0.6, 1.4);
hpx->Fit(&fitFcn, "R");
```

这里的 `hpx` 指向实际的共振谱直方图，函数范围是0到3。参数编号从0开始，编号4固定为峰宽0.2，编号5的峰位置限制在 $[0.6,1.4]$。课堂的 `ex2.C` 以这类模型为例。绘图时可用 `TLegend` 标识数据、本底、共振组分和总拟合曲线。#link("https://root.cern.ch/doc/master/FittingDemo_8C.html")[ROOT FittingDemo.C]

#figure(image("pic/chap10-lab/resonance-fit.png", width: 76%), caption: [Lorentz 共振峰与二次本底拟合的分解图。图示保留了原示例的参数配置。])

=== 从质量谱估计信号数与本底数

// 第66–67页。
#block(breakable: false)[
  #exercise(subname: [不分箱扩展极大似然拟合])[
    从 `Lec11/data.root` 读取 $x$，在 $[5280-100,5280+100]$ 内拟合信号和本底的混合样本。信号采用均值 $mu$、标准差 $sigma$ 的高斯，本底形状为 $exp(-b x)$。用 `TMinuit` 或 `ROOT::Math::Minimizer` 拟合 $mu,sigma,b,S,B$，报告区间内信号产额 $S$、本底产额 $B$ 及各自的误差。
  ]
]

设 $x_1=5180$、$x_2=5380$。区间内的高斯归一化因子为
$
  Z_s = [op("erf")((x_2-mu)/(sqrt(2) sigma)) -
         op("erf")((x_1-mu)/(sqrt(2) sigma))]/2.
$
因此 $p_s(x)=exp(-(x-mu)^2/(2 sigma^2))/(sqrt(2 pi) sigma Z_s)$。误差函数可用 `TMath::Erf()`。本底可用平移后的形状 $exp(-b(x-x_1))$ 计算，令 $Delta x=x_2-x_1$，则
$
  Z_b = cases(
    (1-exp(-b Delta x))/b & "若" b != 0,
    Delta x & "若" b = 0,
  ), quad
  p_b(x)=exp(-b(x-x_1))/Z_b.
$
$b$ 近零时可使用 `-std::expm1(-b * deltaX) / b` 计算第一支。两种 PDF 均在拟合区间内归一化。

泊松总计数因子乘上两个组分混合的形状似然后，有
$
  cal(L) = exp(-(S+B)) (S+B)^N/N!
    product_(i=1)^N (S p_s(x_i) + B p_b(x_i))/(S+B).
$
因此可以最小化
$ "NLL" = S+B - sum_(i=1)^N ln [S p_s(x_i)+B p_b(x_i)]. $
限定 $sigma>0$ 且 $S,B>=0$，从合理初值开始，按 NLL 约定取误差定义0.5。MIGRAD 收敛后可用 HESSE 读取误差和产额间的协方差，也可用 MINOS 检查上下误差。若两个产额均可自由变动，$hat(S)+hat(B)$ 应与区间内事例数相符。配套的 `Lec11/data.root` 未随当前仓库提供，数值结果需要读入该数据后求得。
