#include <Math/BrentMinimizer1D.h>
#include <Math/Functor.h>
#include <TMath.h>

#include <algorithm>
#include <array>
#include <cmath>
#include <iomanip>
#include <iostream>
#include <limits>
#include <stdexcept>

// Run from HW/10: root -l -b -q 'ex7_1.C()'
void ex7_1() {
  constexpr std::array<double, 5> h{1000, 828, 800, 600, 300};
  constexpr std::array<double, 5> d{1500, 1340, 1328, 1172, 800};
  constexpr double sigma = 15.0;
  constexpr double h0 = 1000.0;

  const auto fittedAmplitude = [&](double beta) {
    double numerator = 0.0;
    double denominator = 0.0;
    for (std::size_t i = 0; i < h.size(); ++i) {
      const double shape = std::pow(h[i] / h0, beta);
      numerator += d[i] * shape;
      denominator += shape * shape;
    }
    return numerator / denominator;
  };

  const auto profile = [&](double beta) {
    const double amplitude = fittedAmplitude(beta);
    double chi2 = 0.0;
    for (std::size_t i = 0; i < h.size(); ++i) {
      const double prediction = amplitude * std::pow(h[i] / h0, beta);
      const double pull = (d[i] - prediction) / sigma;
      chi2 += pull * pull;
    }
    return chi2;
  };

  // The pairwise log slopes bound every minimum of the profiled objective.
  double betaMin = std::numeric_limits<double>::infinity();
  double betaMax = -betaMin;
  for (std::size_t i = 0; i < h.size(); ++i) {
    for (std::size_t j = i + 1; j < h.size(); ++j) {
      const double slope = std::log(d[i] / d[j]) / std::log(h[i] / h[j]);
      betaMin = std::min(betaMin, slope);
      betaMax = std::max(betaMax, slope);
    }
  }

  const ROOT::Math::Functor1D objective(profile);
  ROOT::Math::BrentMinimizer1D minimizer;
  minimizer.SetNpx(400);
  minimizer.SetFunction(objective, betaMin, betaMax);
  if (!minimizer.Minimize(200, 1e-10, 1e-10)) {
    throw std::runtime_error("Power-law chi-square minimization failed");
  }

  const double beta = minimizer.XMinimum();
  const double alpha = fittedAmplitude(beta) / std::pow(h0, beta);
  const double chi2 = profile(beta);
  constexpr int ndf = static_cast<int>(h.size()) - 2;

  std::cout << std::setprecision(12) << "beta bracket = [" << betaMin
            << ", " << betaMax << "]\n"
            << "alpha = " << alpha << "\n"
            << "beta = " << beta << "\n"
            << "chi2_min = " << chi2 << "\n"
            << "ndf = " << ndf << "\n"
            << "approximate p = " << TMath::Prob(chi2, ndf) << "\n";
}
