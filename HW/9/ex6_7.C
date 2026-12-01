#include <TCanvas.h>
#include <TH1D.h>
#include <TLine.h>
#include <TRandom3.h>
#include <TStyle.h>
#include <TVirtualPad.h>

#include <cmath>
#include <iomanip>
#include <iostream>

// Run from HW/9: root -l -b -q 'ex6_7.C()'
namespace {
struct SampleMoments {
  double sum = 0;
  double sumSquares = 0;
  int count = 0;

  void add(double value) {
    sum += value;
    sumSquares += value * value;
    ++count;
  }

  double mean() const { return sum / count; }

  double meanError() const {
    return std::sqrt((sumSquares - sum * mean()) / (count * (count - 1.0)));
  }
};

double meanLifetime(TRandom3 &random, int n, double tau) {
  double total = 0;
  for (int i = 0; i < n; ++i)
    total += random.Exp(tau);
  return total / n;
}

void drawHistogram(TH1D &histogram, TLine &truth, double trueValue) {
  gPad->SetMargin(.13, .04, .14, .075);
  gPad->SetTicks(1, 1);
  histogram.SetLineColor(kAzure + 2);
  histogram.SetFillColor(kAzure - 9);
  histogram.SetLineWidth(2);
  histogram.SetMaximum(1.13 * histogram.GetMaximum());
  histogram.GetXaxis()->CenterTitle();
  histogram.GetYaxis()->CenterTitle();
  histogram.GetXaxis()->SetTitleSize(.052);
  histogram.GetYaxis()->SetTitleSize(.052);
  histogram.GetXaxis()->SetLabelSize(.047);
  histogram.GetYaxis()->SetLabelSize(.047);
  histogram.GetYaxis()->SetTitleOffset(1.08);
  histogram.Draw("HIST");

  truth.SetX1(trueValue);
  truth.SetX2(trueValue);
  truth.SetY1(0);
  truth.SetY2(histogram.GetMaximum());
  truth.SetLineColor(kRed + 1);
  truth.SetLineWidth(2);
  truth.SetLineStyle(2);
  truth.Draw("SAME");
}
} // namespace

void ex6_7(const char *figure = "../pic/9/6-7-estimates.svg") {
  constexpr double tau = 1.0;
  constexpr double lambda = 1.0 / tau;
  constexpr int plotSampleSize = 10;
  constexpr int plotReplicates = 1000;
  constexpr int biasReplicates = 100000;

  gStyle->SetOptStat(0);
  gStyle->SetOptTitle(0);
  TRandom3 plotRandom(607);
  TH1D tauHist("tauHist", ";#hat{#tau};Pseudo-experiments", 27, .2, 2.9);
  TH1D lambdaHist("lambdaHist", ";#hat{#lambda};Pseudo-experiments", 30, .2, 5);
  SampleMoments tauStats, lambdaStats;
  for (int i = 0; i < plotReplicates; ++i) {
    const double tauHat = meanLifetime(plotRandom, plotSampleSize, tau);
    const double lambdaHat = 1.0 / tauHat;
    tauHist.Fill(tauHat);
    lambdaHist.Fill(lambdaHat);
    tauStats.add(tauHat);
    lambdaStats.add(lambdaHat);
  }

  TCanvas canvas("ex67", "", 1050, 440);
  TLine tauTruth, lambdaTruth;
  canvas.Divide(2, 1, .003, .003);
  canvas.cd(1);
  drawHistogram(tauHist, tauTruth, tau);
  canvas.cd(2);
  drawHistogram(lambdaHist, lambdaTruth, lambda);
  canvas.SaveAs(figure);

  std::cout << std::fixed << std::setprecision(8)
            << "estimator,mean,mc_se,off_plot\n"
            << "tau," << tauStats.mean() << ',' << tauStats.meanError() << ','
            << plotReplicates - tauHist.Integral() << '\n'
            << "lambda," << lambdaStats.mean() << ',' << lambdaStats.meanError()
            << ',' << plotReplicates - lambdaHist.Integral() << '\n'
            << "n,mean_lambda,estimated_bias,mc_se,exact_bias\n";

  TRandom3 biasRandom(608);
  for (const int n : {5, 10, 100}) {
    SampleMoments stats;
    for (int i = 0; i < biasReplicates; ++i)
      stats.add(1.0 / meanLifetime(biasRandom, n, tau));
    std::cout << n << ',' << stats.mean() << ',' << stats.mean() - lambda << ','
              << stats.meanError() << ',' << lambda / (n - 1) << '\n';
  }
}
