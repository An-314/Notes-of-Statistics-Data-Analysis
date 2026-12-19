"""Measure neutral-pion mass and selection efficiency from reconstructed photon pairs."""

import ROOT
import numpy as np
from scipy.optimize import minimize
from scipy.special import ndtr

from .efficiency import fraction
from shared.rootio import read_metadata, read_tree
from shared.rootplot import canvas, histogram, legend, save

MEV_PER_GEV = 1000.
# 拟合器内部的参数缩放，把质量、宽度和信号比例都约化到 1 的量级。
MEAN_SCALE_MEV = 100.
WIDTH_SCALE_MEV = 10.


def invariant_mass(energies, positions, vertex):
    rays = positions - vertex
    lengths = np.linalg.norm(rays, axis=1)
    if np.min(lengths) <= 0 or not np.isfinite(lengths).all():
        return np.nan
    rays /= lengths[:, None]
    # |u1-u2|^2 = 2*(1-cos(theta)); stable for small opening angles.
    return MEV_PER_GEV*np.sqrt(energies.prod())*np.linalg.norm(rays[0]-rays[1])


def mass_edges(limits, width):
    """由配置的质量范围（含右边界）和 bin 宽生成等宽直方图边界，单位 MeV。"""
    low, high = limits
    if not np.isfinite([low, high, width]).all() or low >= high or width <= 0:
        raise ValueError("Mass ranges must be increasing, with finite positive bin width")
    bins = (high - low) / width
    if round(bins) < 1 or not np.isclose(bins, round(bins), rtol=0, atol=1e-8):
        raise ValueError(f"Range {limits} must contain a whole number of {width:g} MeV bins")
    return np.linspace(low, high, round(bins) + 1)


def mass_peak(masses, edges, fit_options):
    """用拟合区间内的所有 bin 拟合高斯峰和均匀本底。"""
    counts = np.histogram(masses, bins=edges)[0]
    n = int(counts.sum())
    base = {"fit_range_MeV": [float(edges[0]), float(edges[-1])], "events_in_fit_range": n,
            "model": "binned multinomial Gaussian + uniform, integrated over each bin"}
    minimum_entries = fit_options["min_events"]
    if type(minimum_entries) is not int or minimum_entries <= 0:
        raise ValueError("fit.min_events must be a positive integer")
    if n < minimum_entries:
        return {**base, "status": "insufficient events for peak fit"}, None

    def expected(q):
        mu, sigma, mix = MEAN_SCALE_MEV*q[0], WIDTH_SCALE_MEV*q[1], q[2]
        g = np.diff(ndtr((edges-mu)/sigma))
        g /= g.sum()
        return n*(mix*g + (1-mix)*np.diff(edges)/(edges[-1]-edges[0]))

    def nll(q):
        return -np.dot(counts, np.log(np.maximum(expected(q), 1e-250)))

    # 将均值、宽度缩放到相近的数值量级，配置和结果仍用 MeV。
    bounds = [tuple(x / MEAN_SCALE_MEV for x in fit_options["mean_bounds_MeV"]),
              tuple(x / WIDTH_SCALE_MEV for x in fit_options["sigma_bounds_MeV"]), (.001, .99999)]
    initial = [fit_options["initial_mean_MeV"] / MEAN_SCALE_MEV,
               fit_options["initial_sigma_MeV"] / WIDTH_SCALE_MEV, .85]
    if bounds[1][0] <= 0 or any(not lo < x < hi for x, (lo, hi) in zip(initial, bounds)):
        raise ValueError("Fit initial values must lie inside the bounds, and all fitted widths must be positive")
    fit = minimize(nll, initial, bounds=bounds, method="L-BFGS-B", options={"ftol": 1e-13})
    if not fit.success:
        return {**base, "status": str(fit.message)}, None
    q = fit.x
    mu, sigma, f = MEAN_SCALE_MEV*q[0], WIDTH_SCALE_MEV*q[1], q[2]
    if any(min(v-lo, hi-v) < 1e-4 for v, (lo, hi) in zip(q[:2], bounds[:2])) or f <= .0011:
        return {**base, "status": "peak fit at boundary"}, None
    pred = expected(q)
    step_size = 1e-5
    steps = step_size*np.eye(len(q))
    jac = np.stack([(expected(q+d)-expected(q-d)) / (2*step_size) for d in steps], axis=1)
    fisher = jac.T @ (jac / np.maximum(pred[:,None], 1e-100))
    errors = {}
    if f >= .9998:
        # With a vanishing flat component, quote errors conditional on its fitted fraction.
        fisher = fisher[:2, :2]
    if np.linalg.cond(fisher) < 1e10:
        cov = np.linalg.inv(fisher)
        if np.all(np.diag(cov) > 0):
            # σ/μ 对拟合器缩放参数 (q₀, q₁) 的梯度；协方差保留峰位与宽度的相关性。
            ratio_gradient = np.array([-sigma / mu * MEAN_SCALE_MEV, WIDTH_SCALE_MEV]) / mu
            errors = {"mu_stat_MeV": float(MEAN_SCALE_MEV*np.sqrt(cov[0,0])),
                      "sigma_stat_MeV": float(WIDTH_SCALE_MEV*np.sqrt(cov[1,1])),
                      "sigma_over_mean_stat": float(np.sqrt(ratio_gradient @ cov[:2, :2] @ ratio_gradient)),
                      "errors_conditional_on_signal_fraction": bool(f >= .9998)}
    occupied = counts > 0
    deviance = 2*np.sum(counts[occupied]*np.log(counts[occupied]/pred[occupied]))
    return {**base, "status": "ok", "mean_MeV": float(mu), "sigma_MeV": float(sigma),
            "sigma_over_mean": float(sigma/mu), "gaussian_fraction_in_fit_range": float(f),
            "multinomial_deviance": float(deviance), **errors}, (edges, pred)


def event_display(cells, candidate, geometry, output_path):
    """按重建文件记录的格数和格距画一个事例的逐格沉积。"""
    side = geometry["cells_per_side"]
    cells = np.atleast_1d(cells)
    if cells.size != side**2:
        raise ValueError("Reconstructed cell array does not match the square detector grid")
    pitch = geometry["pitch_mm"]
    centers = (np.arange(side) - (side - 1) / 2) * pitch
    x, y = np.tile(centers, side), np.repeat(-centers, side)
    half_side = side * pitch / 2
    plot = canvas("pi0_event", 1000, 850)
    plot.SetTopMargin(.20)
    plot.SetRightMargin(.23)
    plot.SetLeftMargin(.17)
    plot.SetBottomMargin(.14)
    ROOT.gStyle.SetPalette(ROOT.kViridis)
    heatmap = ROOT.TH2D("pi0_cell_energies", ";x [mm];y [mm];log_{10}(1 + E_{cell}/MeV)",
                        side, -half_side, half_side, side, -half_side, half_side)
    heatmap.SetDirectory(0)
    for px, py, energy in zip(x, y, cells):
        heatmap.SetBinContent(heatmap.FindBin(px, py), np.log10(1 + energy))
    heatmap.SetMinimum(-1e-9)
    heatmap.SetMaximum(max(float(np.log10(1 + cells.max())), .1))
    heatmap.SetContour(100)
    heatmap.GetYaxis().SetTitleSize(.063)
    heatmap.GetZaxis().SetTitleSize(.05)
    heatmap.GetZaxis().SetLabelSize(.043)
    heatmap.Draw("COLZ")
    label = ROOT.TLatex()
    label.SetTextAlign(12)
    label.SetTextSize(.046)
    if candidate is None:
        label.DrawLatexNDC(.14, .92, "First generated event: no selected pair")
    else:
        mass, energies, positions, seeds = candidate
        label.DrawLatexNDC(.14, .95, f"First selected event, m_{{#gamma#gamma}} = {mass:.1f} MeV")
        seed_markers = ROOT.TGraph(2)
        for i in range(2):
            seed_markers.SetPoint(i, x[seeds[i]], y[seeds[i]])
        seed_markers.SetMarkerStyle(25)
        seed_markers.SetMarkerSize(2.4)
        seed_markers.SetMarkerColor(ROOT.kBlack)
        seed_markers.Draw("P SAME")
        # 质心常落在种子格内。空心方框标种子，两种十字标质心，能量在图例中对应。
        centroids = []
        key = legend(.05, .82, .98, .90)
        key.SetNColumns(3)
        key.SetTextSize(.034)
        key.SetMargin(.16)
        key.AddEntry(seed_markers, "Seed cell", "p")
        for i, (style, color) in enumerate(((2, "#174e8c"), (5, "#991650"))):
            centroid = ROOT.TMarker(positions[i, 0], positions[i, 1], style)
            centroid.SetMarkerColor(ROOT.TColor.GetColor(color))
            centroid.SetMarkerSize(2.)
            centroid.Draw()
            centroids.append(centroid)
            key.AddEntry(centroid, f"Raw centroid {i + 1} ({energies[i]:.2f} GeV)", "p")
        key.Draw()
    save(plot, output_path)


def plot_min_energy(values, threshold, bin_width, output_path):
    """在能量门槛之前画每对有效候选的较低簇能量，并标出正式选择边界（GeV）。"""
    if not np.isfinite(bin_width) or bin_width <= 0:
        raise ValueError("min_energy_bin_GeV must be finite and positive")
    extent = max(values.max(initial=0.), threshold + bin_width)
    edges = np.arange(int(np.ceil(extent / bin_width)) + 1) * bin_width
    counts = np.histogram(values, bins=edges)[0]
    plot = canvas("pi0_min_energy", 950, 570)
    plot.SetLeftMargin(.14)
    plot.SetRightMargin(.045)
    plot.SetBottomMargin(.17)
    plot.SetTopMargin(.05)
    spectrum = histogram("pi0_pair_min_energy", edges, counts,
                         "min(E_{1}, E_{2}) [GeV]", f"Candidates / {bin_width:g} GeV")
    spectrum.GetXaxis().SetNdivisions(506)
    top = 1.10 * max(1, counts.max())
    spectrum.SetMinimum(0.)
    spectrum.SetMaximum(top)
    spectrum.SetLineColor(ROOT.kBlack)
    spectrum.SetLineWidth(3)
    spectrum.Draw("AXIS")
    rejected = ROOT.TBox(0., 0., threshold, top)
    rejected.SetFillColor(ROOT.TColor.GetColor("#eee4f4"))
    rejected.Draw()
    spectrum.Draw("HIST SAME")
    cut = ROOT.TLine(threshold, 0., threshold, top)
    cut.SetLineColor(ROOT.TColor.GetColor("#660099"))
    cut.SetLineStyle(2)
    cut.SetLineWidth(3)
    cut.Draw()
    n_below = int(np.count_nonzero(values < threshold))
    label = ROOT.TLatex()
    label.SetTextFont(132)
    label.SetTextSize(.055)
    label.DrawLatexNDC(.48, .84, f"E_{{min}} < {threshold:g} GeV: {n_below}")
    label.DrawLatexNDC(.48, .76, f"E_{{min}} #geq {threshold:g} GeV: {len(values) - n_below}")
    plot.RedrawAxis()
    save(plot, output_path)


def plot_mass(masses, corrected_masses, raw_fit, corrected_fit, generated, edges, beam_energy, output_path):
    """相同坐标范围内并排比较用原始、刻度后质心算出的质量及各自的拟合。"""
    plot = canvas("pi0_mass", 1340, 610)
    plot.Divide(2, 1, .003, .003)
    spectra = []
    models = []
    for name, sample, fit in (("raw", masses, raw_fit), ("corrected", corrected_masses, corrected_fit)):
        hist = histogram(f"pi0_mass_{name}", edges, np.histogram(sample, bins=edges)[0],
                         "m_{#gamma#gamma} [MeV]", f"Events / {edges[1] - edges[0]:g} MeV")
        hist.GetYaxis().SetNdivisions(505)
        hist.SetLineColor(ROOT.kBlack)
        hist.SetLineWidth(3)
        spectra.append(hist)
        model = None
        if fit is not None:
            bin_edges, expected_counts = fit
            model = histogram(f"pi0_fit_{name}", bin_edges, expected_counts)
            model.SetLineColor(ROOT.TColor.GetColor("#c24527"))
            model.SetLineStyle(2)
            model.SetLineWidth(3)
        models.append(model)

    fits = [model for model in models if model is not None]
    maximum = max(1., 1.12 * max(h.GetMaximum() for h in spectra + fits))
    label = ROOT.TLatex()
    label.SetTextAlign(12)
    titles = ("Before position calibration", "After position calibration")
    for i, (hist, model, title) in enumerate(zip(spectra, models, titles), start=1):
        pad = plot.cd(i)
        pad.SetTopMargin(.22)
        hist.SetMinimum(0.)
        hist.SetMaximum(maximum)
        hist.Draw("HIST")
        if model is not None:
            model.Draw("HIST SAME")
        label.SetTextSize(.055)
        label.DrawLatexNDC(.16, .83, title)
        pad.RedrawAxis()

    plot.cd()
    label.SetTextSize(.043)
    label.DrawLatexNDC(.08, .95, f"{beam_energy:g} GeV #pi^{{0}}, {len(masses)}/{generated} selected")
    key = legend(.44, .90, .98, .995)
    key.SetNColumns(2)
    key.SetTextSize(.043)
    key.AddEntry(spectra[0], "Mass spectrum", "l")
    if fits:
        key.AddEntry(fits[0], "Gaussian + uniform fit", "l")
    key.Draw()
    save(plot, output_path)


def run_pi0(path, settings, plots):
    """从双簇候选求质量、选择效率及峰宽，方向使用该文件记录的顶点和平面。"""
    beam_energy = settings["kinetic_GeV"]
    min_shower = settings["min_shower_GeV"]
    thresholds = [float(value) for value in settings["efficiency_thresholds_GeV"]]
    if not thresholds or min_shower < 0 or min(thresholds) < 0 or not np.isfinite([min_shower, *thresholds]).all():
        raise ValueError("Shower thresholds must be finite, nonnegative GeV values")
    fit_options = settings["fit"]
    fit_edges = mass_edges(fit_options["range_MeV"], settings["mass_bin_MeV"])
    plot_edges = mass_edges(settings["plot_range_MeV"], settings["mass_bin_MeV"])
    metadata = read_metadata(path)
    geom = metadata["geometry"]
    codes = metadata["pair_status_codes"]
    z_plane = geom["plane_z_mm"]
    e = read_tree(path, "events", ("pdg", "energy", "dx", "dy", "dz", "x0", "y0", "z0",
                                  "cells_MeV", "pair_status", "pair_seed", "pair_energy_GeV",
                                  "pair_x_raw_mm", "pair_y_raw_mm", "pair_x_mm", "pair_y_mm"))
    n = len(e["pdg"])
    if (not n or not np.all(e["pdg"] == 111) or not np.allclose(e["energy"], beam_energy, rtol=0, atol=1e-7)
            or not np.allclose(np.column_stack([e[k] for k in ("dx", "dy", "dz")]), [0., 0., 1.])):
        raise ValueError(f"{path}: expected a nonempty {beam_energy:g} GeV pi0 beam along +z")
    status = e["pair_status"]
    rejected = ("no_two_seeds", "nonpositive_calibrated_energy")
    if not np.isin(status, [codes[name] for name in (*rejected, "reconstructed")]).all():
        raise ValueError(f"{path}: unknown pair reconstruction status")
    counts = {name: int(np.count_nonzero(status == codes[name])) for name in rejected}
    counts.update(nonfinite_mass=0, low_shower_energy=0, reconstructed=0)
    vertex = np.column_stack((e["x0"], e["y0"], e["z0"]))
    plane = np.full((n, 2), z_plane)
    raw_positions = np.stack((e["pair_x_raw_mm"], e["pair_y_raw_mm"], plane), axis=-1)
    positions = np.stack((e["pair_x_mm"], e["pair_y_mm"], plane), axis=-1)
    raw_masses, corrected_masses, min_energies = [], [], []
    display_index, display_pair = 0, None
    for i in np.flatnonzero(status == codes["reconstructed"]):
        energies = e["pair_energy_GeV"][i]
        mass = invariant_mass(energies, raw_positions[i], vertex[i])
        corrected_mass = invariant_mass(energies, positions[i], vertex[i])
        if not np.isfinite([mass, corrected_mass]).all():
            counts["nonfinite_mass"] += 1
            continue
        min_energy = float(energies.min())
        raw_masses.append(mass)
        corrected_masses.append(corrected_mass)
        min_energies.append(min_energy)
        if min_energy >= min_shower and display_pair is None:
            display_index = i
            display_pair = (mass, energies, raw_positions[i], e["pair_seed"][i])
    event_display(e["cells_MeV"][display_index], display_pair, geom, plots["event"])
    raw_masses = np.asarray(raw_masses)
    corrected_masses = np.asarray(corrected_masses)
    min_energies = np.asarray(min_energies)
    if "min_energy" in plots:
        plot_min_energy(min_energies, min_shower, settings["min_energy_bin_GeV"], plots["min_energy"])
    # 三个数组逐项对应同一候选。在各门槛上仅改变选择，沿用同一套质量分箱和拟合模型。
    scan = {}
    for cut in sorted(set(thresholds) | {float(min_shower)}):
        keep = min_energies >= cut
        raw, corrected = raw_masses[keep], corrected_masses[keep]
        peak, curve = mass_peak(raw, fit_edges, fit_options)
        corrected_peak, corrected_curve = mass_peak(corrected, fit_edges, fit_options)
        scan[str(cut)] = {"selected": len(raw), "peak": peak, "position_corrected_peak": corrected_peak}
        if cut == min_shower:
            plot_mass(raw, corrected, curve, corrected_curve, n, plot_edges, beam_energy, plots["spectrum"])
    nominal = scan[str(float(min_shower))]
    selected = nominal["selected"]
    counts["reconstructed"] = selected
    counts["low_shower_energy"] = len(min_energies) - selected
    summary = {"kinetic_GeV": beam_energy, "generated": n, "selected_event_display_available": bool(selected), "stage_counts_exclusive": counts, "efficiency_all_generated": fraction(selected, n),
               "positive_candidates_all_generated": fraction(len(min_energies), n),
               "efficiency_by_min_each_GeV": {str(t): fraction(scan[str(t)]["selected"], n)
                                              for t in thresholds},
               "mass_fits_by_min_each_GeV": scan,
               "two_seeds_fraction": fraction(n-counts["no_two_seeds"], n), "mass_window_used_for_efficiency": False,
               "min_each_calibrated_shower_GeV": min_shower,
               "selection_note": f"Both calibrated showers must have at least {min_shower:g} GeV; the loosest row can include fake second peaks.",
               "pitch_mm": geom["pitch_mm"], "effective_global_z_mm": z_plane, "ecal_front_mm": geom["ecal_front_mm"],
               "energy_calibration": {"a": metadata["calibration"]["a"], "b_GeV": metadata["calibration"]["b"]}, "peak": nominal["peak"],
               "position_corrected_peak": nominal["position_corrected_peak"]}
    if selected:
        p16, p50, p84 = np.percentile(raw_masses[min_energies >= min_shower], [16,50,84])
        summary.update({"median_MeV": float(p50), "central68_halfwidth_MeV": float((p84-p16)/2)})
    return summary
