"""用奇数编号的单光子事例测量能量与位置分辨率，并绘制 ROOT 图。"""
from dataclasses import dataclass
import json

import numpy as np
import ROOT
from scipy.optimize import least_squares, brentq
from scipy.special import ndtr

from reconstruction.calibration import fit_gaussian_core, validate_photons
from reconstruction.clusters import position_harmonics
from shared.rootio import same_geometry, read_metadata, read_tree, write_json
from shared.rootplot import canvas, histogram, legend, save


def fit_resolution(energy, resolution, error):
    """用 K 档能量的相对分辨率和标准误拟合随机项 α、常数项 β、噪声项 γ。"""
    # design [K,3] 每行是 (1/E, 1, 1/E²)。q * unit [3] 对应 (α²,β²,γ²)，
    # 相乘得到 K 个分辨率平方。unit 把三个待拟合参数缩放到相近量级。
    design = np.column_stack((1/energy, np.ones_like(energy), 1/energy**2))
    unit = np.array([.01,.0001,.001])

    def residual(q):
        return (np.sqrt(np.maximum(design@(q*unit), 1e-24))-resolution)/error

    fit = least_squares(residual, [1.,1.,1.], bounds=(0,np.inf), max_nfev=3000)
    if not fit.success:
        raise RuntimeError("Three-term resolution fit failed")
    best = fit.x
    minimum = np.sum(fit.fun**2)
    terms = {}
    for i, name in enumerate(("alpha","beta","gamma")):
        other = np.arange(3) != i

        def profile(qi):
            # 固定第 i 项，把剩余两项 rest [2] 重新拟合到 K 个测量值。
            # 返回 Δχ² − 1，其零点给出该项区间端点，下限可落到物理边界 0。
            def equation(rest):
                q = best.copy()
                q[i] = qi
                q[other] = rest
                return residual(q)
            trial = least_squares(equation, np.maximum(best[other],1e-6),
                                  bounds=(0,np.inf), max_nfev=1500)
            if not trial.success:
                raise RuntimeError(f"Profile fit failed for {name}")
            return np.sum(trial.fun**2)-minimum-1

        lower = brentq(profile, 0, best[i]) if profile(0)>0 and best[i]>0 else 0.
        upper = max(1.,2*best[i])
        while profile(upper) < 0:
            upper *= 2
        upper = brentq(profile, best[i], upper)
        terms[name] = dict(value=float(np.sqrt(best[i]*unit[i])),
            profile_low=float(np.sqrt(lower*unit[i])), profile_high=float(np.sqrt(upper*unit[i])),
            compatible_with_zero=bool(lower == 0))
    return dict(terms=terms, chi2=float(minimum), dof=int(len(energy)-3),
                convention="E in GeV; fractional sigma/Etrue; profile delta-chi2=1; errors conditional on calibration")


def position(residual):
    """对单轴的“重建 − 真值”残差计算偏差、样本标准差与 16% 至 84% 分位区间半宽。"""
    low, high = np.percentile(residual,[16,84])
    return dict(bias=float(np.mean(residual)), sigma=float(np.std(residual,ddof=1)),
                width68=float((high-low)/2))


@dataclass
class PhotonSample:
    """一档光子的数据。数组逐项对应有信号的奇数事例，三个计数分别覆盖全样本、有簇、奇数。"""
    raw_energy: np.ndarray
    energy: np.ndarray
    x: np.ndarray
    y: np.ndarray
    corrected_x: np.ndarray
    corrected_y: np.ndarray
    residual_x: np.ndarray
    residual_y: np.ndarray
    corrected_residual_x: np.ndarray
    corrected_residual_y: np.ndarray
    n: int
    n_reconstructed: int
    n_test: int


def read_sample(path, energy, constants):
    """核对该文件使用的刻度，取出独立测试事例的能量、原始质心和校正前后的位置残差。"""
    metadata = read_metadata(path)
    position_keys = ("pitch_mm", "coefficients_mm")
    if (not same_geometry(metadata["geometry"], constants["geometry"])
            or metadata["calibration"] != constants["calibration"]
            or any(metadata["position_calibration"][key] != constants["position_calibration"][key]
                   for key in position_keys)):
        raise ValueError(f"{path}: reconstructed sample and supplied calibration do not match")
    branches = ("event", "pdg", "energy", "raw_GeV", "energy_GeV", "x_raw_mm", "y_raw_mm",
                "x_mm", "y_mm", "truth_x_mm", "truth_y_mm")
    events = read_tree(path, "events", branches)
    validate_photons(events, energy, path)
    odd = events["event"] % 2 == 1
    valid = events["raw_GeV"] > 0
    selected = odd & valid
    x, y = events["x_raw_mm"][selected], events["y_raw_mm"][selected]
    corrected_x, corrected_y = events["x_mm"][selected], events["y_mm"][selected]
    truth_x, truth_y = events["truth_x_mm"][selected], events["truth_y_mm"][selected]
    return PhotonSample(raw_energy=events["raw_GeV"][selected], energy=events["energy_GeV"][selected],
                       x=x, y=y, corrected_x=corrected_x, corrected_y=corrected_y,
                       residual_x=x-truth_x, residual_y=y-truth_y,
                       corrected_residual_x=corrected_x-truth_x,
                       corrected_residual_y=corrected_y-truth_y,
                       n=len(odd), n_reconstructed=int(valid.sum()), n_test=int(odd.sum()))


def evaluate_positions(energies, samples, correction, figures):
    """每档能量分别统计 x、y 修正前后的残差，汇入报告并画位置刻度图。"""
    points = []
    for energy, sample in zip(energies, samples):
        points.append({"energy_GeV": float(energy),
                       "x": {"raw_mm": position(sample.residual_x),
                             "corrected_mm": position(sample.corrected_residual_x)},
                       "y": {"raw_mm": position(sample.residual_y),
                             "corrected_mm": position(sample.corrected_residual_y)}})
    plot_position_calibration(points, correction["pitch_mm"], correction["coefficients_mm"], figures)
    return {**correction,
            "evaluation": "Odd photon events; same coefficients for both axes and all energies",
            "points": points}


def panel_title(title):
    label = ROOT.TLatex()
    label.SetNDC()
    label.SetTextFont(132)
    label.SetTextSize(.064)
    label.DrawLatex(ROOT.gPad.GetLeftMargin(), .935, title)


def frame(xmin, xmax, ymin, ymax, xlabel, ylabel, title, logx=False):
    ROOT.gPad.SetLogx(logx)
    axes = ROOT.gPad.DrawFrame(xmin, ymin, xmax, ymax, f";{xlabel};{ylabel}")
    axes.GetYaxis().SetMaxDigits(3)
    panel_title(title)


def draw_graph(x, y, option, color, marker=20, line_style=1, xerr=None, yerr=None):
    """Draw a pad-owned copy so the graph survives until its canvas is exported."""
    x = np.ascontiguousarray(x, dtype=np.float64)
    y = np.ascontiguousarray(y, dtype=np.float64)
    if xerr is None and yerr is None:
        graph = ROOT.TGraph(len(x), x, y)
    else:
        ex = np.zeros_like(x) if xerr is None else np.ascontiguousarray(xerr, dtype=np.float64)
        ey = np.zeros_like(y) if yerr is None else np.ascontiguousarray(yerr, dtype=np.float64)
        graph = ROOT.TGraphErrors(len(x), x, y, ex, ey)
    graph.SetMarkerStyle(marker)
    graph.SetMarkerColor(color)
    graph.SetLineColor(color)
    graph.SetLineStyle(line_style)
    graph.SetLineWidth(2)
    return graph.DrawClone(option)


def reference_line(x1, y1, x2, y2):
    line = ROOT.TLine()
    line.SetLineColor(ROOT.kGray + 2)
    line.SetLineStyle(3)
    return line.DrawLine(x1, y1, x2, y2)


AXES = (("x", ROOT.kBlue + 2, 20), ("y", ROOT.kRed + 1, 25))


def plot_position_calibration(points, pitch, coeff, figures):
    """在一个格距内画出要减去的偏差，并比较测试光子修正前后的位置分辨率。"""
    energies = np.array([point["energy_GeV"] for point in points])
    plot = canvas("photon_position_calibration", 1500, 610)
    plot.Divide(2, 1)
    plot.cd(1)
    coordinate = np.linspace(-pitch / 2, pitch / 2, 301)
    # 每个横坐标取 H 阶谐波，[301,H] @ [H] 得到曲线的 301 个偏差值（mm）。
    correction = position_harmonics(coordinate, pitch, len(coeff)) @ coeff
    limit = max(1., 1.16 * np.max(np.abs(correction)))
    frame(coordinate[0], coordinate[-1], -limit, limit,
          "Reconstructed position modulo pitch [mm]", "Bias to subtract [mm]",
          "Periodic correction from training photons")
    reference_line(coordinate[0], 0., coordinate[-1], 0.)
    draw_graph(coordinate, correction, "L", ROOT.kBlue + 2)

    plot.cd(2)
    peak = max(p[axis][method]["sigma"] for p in points
               for axis, _, _ in AXES for method in ("raw_mm", "corrected_mm"))
    frame(*log_energy_bounds(energies), 0., 1.35 * peak, "True energy [GeV]", "Residual width #sigma [mm]",
          "Position resolution on test photons", logx=True)
    key = legend(.40, .69, .93, .88)
    key.SetNColumns(2)
    for method, style, caption in (("raw_mm", 2, "raw"), ("corrected_mm", 1, "corrected")):
        for axis, color, marker in AXES:
            widths = [p[axis][method]["sigma"] for p in points]
            curve = draw_graph(energies, widths, "LP", color, marker, style)
            key.AddEntry(curve, f"{axis}, {caption}", "lp")
    key.DrawClone()
    save(plot, figures["position_calibration"])


def plot_energy_spectrum(sample, point, show_legend):
    """绘制单档刻度能谱，高斯曲线按拟合区间事例数和直方图箱宽归一化。"""
    energy = point["energy_GeV"]
    core = point["test_cal_GeV"]
    ROOT.gPad.SetTopMargin(.25)
    counts, edges = np.histogram(sample.energy, bins=55)
    spectrum = histogram(f"energy_{energy}", edges, counts, "Calibrated energy [GeV]", "Events / bin")
    grid = np.linspace(core["low"], core["high"], 150)
    z = (grid - core["mu"]) / core["sigma"]
    area = ndtr(z[-1]) - ndtr(z[0])
    norm = core["n_core"] * (edges[1] - edges[0]) / (core["sigma"] * np.sqrt(2*np.pi) * area)
    top = 1.17 * max(spectrum.GetMaximum(), norm)
    spectrum.SetMinimum(0)
    spectrum.SetMaximum(top)
    spectrum.DrawCopy("HIST")
    truth = reference_line(energy, 0., energy, top)
    fit = draw_graph(grid, norm * np.exp(-.5 * z**2), "L", ROOT.kRed + 1)
    if show_legend:
        key = legend(.56, .77, .95, .905)
        key.SetTextSize(.041)
        key.AddEntry(fit, "Gaussian core fit", "l")
        key.AddEntry(truth, "True energy", "l")
        key.DrawClone()
    panel_title(f"{energy:g} GeV photon")
    label = ROOT.TLatex()
    label.SetNDC()
    label.SetTextFont(132)
    label.SetTextSize(.043)
    for name, y in (("mu", .857), ("sigma", .789)):
        error = core[f"{name}_se"]
        # 误差保留两位有效数字，拟合值保留到相同的小数位。
        digits = max(0, 1 - int(np.floor(np.log10(error))))
        label.DrawLatex(ROOT.gPad.GetLeftMargin(), y,
                        f"#{name} = {core[name]:.{digits}f} #pm {error:.{digits}f} GeV")


def plot_energy_comparison(sample, point, points, calibration, path):
    """并排显示测试能谱和实际使用的能标，用各档测试光子的原始峰位与束流真值核对能标。"""
    plot = canvas("photon_energy_comparison", 1680, 540)
    plot.Divide(3, 1)
    beam = f"{point['energy_GeV']:g}"
    stages = (("test_raw_GeV", "Before", sample.raw_energy, "Visible cluster energy [GeV]", ROOT.kBlue + 2),
              ("test_cal_GeV", "After", sample.energy, "Calibrated energy [GeV]", ROOT.kRed + 1))
    for pad, (field, stage, values, axis, color) in enumerate(stages, start=1):
        plot.cd(pad)
        core = point[field]
        mu, sigma = core["mu"], core["sigma"]
        # 各画峰位两侧四个核心宽度，拟合窗口由完整测试数组确定。
        counts, edges = np.histogram(values, bins=44, range=(mu - 4*sigma, mu + 4*sigma))
        hist = histogram(f"comparison_{field}", edges, counts, axis, "Events / bin")
        hist.SetMinimum(0.)
        hist.SetMaximum(1.42 * counts.max())
        hist.SetLineColor(color)
        hist.DrawCopy("HIST")
        panel_title(f"{stage} calibration, {beam} GeV #gamma")
        label = ROOT.TLatex()
        label.SetNDC()
        label.SetTextFont(132)
        label.SetTextSize(.049)
        label.DrawLatex(.21, .84, f"Core #mu = {mu:.4g} GeV, #sigma = {sigma:.3g} GeV")

    plot.cd(3)
    a, b = calibration["a"], calibration["b"]
    peaks = np.array([p["test_raw_GeV"]["mu"] for p in points])
    errors = np.array([p["test_raw_GeV"]["mu_se"] for p in points])
    beams = np.array([p["energy_GeV"] for p in points])
    outputs = np.r_[a * peaks + b, beams]
    # 对数轴可分开低能端的各档点。跨过零的刻度用线性轴显示。
    log_axes = peaks.min() > 0 and outputs.min() > 0
    if log_axes:
        xlim, ylim = log_energy_bounds(peaks), log_energy_bounds(outputs)
    else:
        xlim = (min(0., peaks.min()) - .05*np.ptp(peaks), peaks.max() + .05*np.ptp(peaks))
        ylim = (min(0., outputs.min()) - .05*np.ptp(outputs), outputs.max() + .05*np.ptp(outputs))
    frame(*xlim, *ylim, "Visible cluster energy [GeV]", "Calibrated energy [GeV]",
          "Applied energy calibration", logx=bool(log_axes))
    ROOT.gPad.SetLogy(bool(log_axes))
    grid = np.linspace(peaks.min(), peaks.max(), 400)
    curve = draw_graph(grid, a * grid + b, "L", ROOT.kRed + 1)
    check = draw_graph(peaks, beams, "P", ROOT.kBlack, marker=24, xerr=errors)
    key = legend(.18, .70, .81, .89)
    key.SetTextSize(.041)
    key.AddEntry(curve, f"E_{{cal}} = {a:.4g} E_{{raw}} {b:+.3g} GeV", "l")
    key.AddEntry(check, "(Test peak, beam energy)", "p")
    key.DrawClone()
    selected = draw_graph([point["test_raw_GeV"]["mu"]], [point["energy_GeV"]], "P", ROOT.kBlue + 2, marker=21)
    example = legend(.49, .20, .91, .27)
    example.SetTextSize(.041)
    example.AddEntry(selected, f"{beam} GeV test beam", "p")
    example.DrawClone()
    save(plot, path)


def centroid_map(name, x, y, span):
    """将 N 对质心坐标各填一次，两个坐标轴使用相同的毫米范围及分箱。"""
    density = ROOT.TH2D(name, ";x [mm];y [mm]", 32, -span, span, 32, -span, span)
    density.SetDirectory(0)
    x, y = np.ascontiguousarray(x), np.ascontiguousarray(y)
    density.FillN(len(x), x, y, np.ones_like(x))
    return density


def plot_centroids(sample, energy):
    """把每个测试事例的原始质心 (x,y) 填入二维占据图。"""
    span = max(1., 1.05 * np.max(np.abs(np.r_[sample.x, sample.y])))
    density = centroid_map(f"centroids_{energy}", sample.x, sample.y, span)
    ROOT.gPad.SetRightMargin(.155)
    ROOT.gPad.SetTopMargin(.14)  # Match physical x and y scales in the centroid map.
    density.GetZaxis().SetLabelSize(.045)
    density.DrawCopy("COLZ")
    panel_title(f"{energy:g} GeV photon, events / bin")


def plot_position_residuals(sample, energy):
    """对 x 和 y 的原始位置残差使用相同分箱，在同一幅图上比较。"""
    edges = np.histogram_bin_edges(np.r_[sample.residual_x, sample.residual_y], bins=40)
    x_counts = np.histogram(sample.residual_x, edges)[0]
    y_counts = np.histogram(sample.residual_y, edges)[0]
    key = legend(.64, .926, .92, .989)
    key.SetNColumns(2)
    key.SetTextSize(.057)
    for (axis, color, _), counts in zip(AXES, (x_counts, y_counts)):
        residual = histogram(f"residual_{axis}_{energy}", edges, counts,
                             "Reco. #minus projected truth [mm]", "Events / bin")
        residual.SetMinimum(0)
        residual.SetMaximum(1.15 * max(x_counts.max(), y_counts.max()))
        residual.SetLineColor(color)
        residual.SetLineStyle(1 if axis == "x" else 2)
        series = residual.DrawCopy("HIST" if axis == "x" else "HIST SAME")
        key.AddEntry(series, axis, "l")
    panel_title("Position residuals")
    key.DrawClone()


def plot_position_comparison(sample, energy, calibration, path):
    """在相同范围比较测试光子的两幅质心图，并用分箱投影真值核对逐坐标的位置映射。"""
    plot = canvas("position_before_after", 1680, 540)
    plot.Divide(3, 1)
    raw = np.r_[sample.x, sample.y]
    span = max(1., 1.05 * np.max(np.abs(np.r_[raw, sample.corrected_x, sample.corrected_y])))
    before = centroid_map("comparison_before", sample.x, sample.y, span)
    after = centroid_map("comparison_after", sample.corrected_x, sample.corrected_y, span)
    maximum = max(before.GetMaximum(), after.GetMaximum())
    stages = (("Before", before, sample.residual_x, sample.residual_y),
              ("After", after, sample.corrected_residual_x, sample.corrected_residual_y))
    for pad, (stage, density, dx, dy) in enumerate(stages, start=1):
        plot.cd(pad)
        ROOT.gPad.SetTopMargin(.18)
        ROOT.gPad.SetRightMargin(.17)
        density.SetMinimum(0.)
        density.SetMaximum(maximum)
        density.GetZaxis().SetLabelSize(.043)
        density.DrawCopy("COLZ")
        panel_title(f"{stage} calibration, {energy:g} GeV #gamma")
        label = ROOT.TLatex()
        label.SetNDC()
        label.SetTextFont(132)
        label.SetTextSize(.039)
        label.DrawLatex(.16, .86, f"Residual #sigma_{{x,y}} = "
                        f"({np.std(dx, ddof=1):.2f}, {np.std(dy, ddof=1):.2f}) mm")

    plot.cd(3)
    pitch, coefficients = calibration["pitch_mm"], calibration["coefficients_mm"]
    grid = np.linspace(raw.min(), raw.max(), 601)
    mapped = grid - position_harmonics(grid, pitch, len(coefficients)) @ coefficients
    # x、y 使用同一条曲线。每个非空箱都以真实的平均原始坐标为横坐标。
    truth = raw - np.r_[sample.residual_x, sample.residual_y]
    counts, edges = np.histogram(raw, bins=32)
    occupied = counts > 0
    raw_sum = np.histogram(raw, bins=edges, weights=raw)[0]
    truth_sum = np.histogram(raw, bins=edges, weights=truth)[0]
    mean_raw = raw_sum[occupied] / counts[occupied]
    mean_truth = truth_sum[occupied] / counts[occupied]
    limit = max(span, 1.05 * np.max(np.abs(np.r_[mapped, mean_truth])))
    frame(-limit, limit, -limit, limit, "Raw x or y [mm]", "Calibrated x or y [mm]",
          "Applied position calibration")
    identity = reference_line(-limit, -limit, limit, limit)
    curve = draw_graph(grid, mapped, "L", ROOT.kRed + 1)
    check = draw_graph(mean_raw, mean_truth, "P", ROOT.kBlack, marker=24)
    key = legend(.18, .69, .66, .90)
    key.SetTextSize(.040)
    key.AddEntry(curve, "Calibration for x and y", "l")
    key.AddEntry(check, "Binned test truth", "p")
    key.AddEntry(identity, "Identity", "l")
    key.DrawClone()
    save(plot, path)


def plot_distributions(samples, result, figures):
    """按能量档排列面板，每档绘制一幅能谱及上下相邻的质心图和残差图。"""
    columns = min(4, len(samples))
    rows = (len(samples) + columns - 1) // columns
    energy_plot = canvas("photon_energy", 550 * columns, 475 * rows)
    energy_plot.Divide(columns, rows)
    positions = canvas("photon_position", 500 * columns, 990 * rows)
    positions.Divide(columns, 2 * rows)
    for i, (sample, point) in enumerate(zip(samples, result["points"])):
        energy_plot.cd(i + 1)
        plot_energy_spectrum(sample, point, show_legend=(i == 0))
        row, col = divmod(i, columns)
        pad = 2 * columns * row + col + 1
        positions.cd(pad)
        plot_centroids(sample, point["energy_GeV"])
        positions.cd(pad + columns)
        plot_position_residuals(sample, point["energy_GeV"])
    save(energy_plot, figures["energy"])
    save(positions, figures["position"])


def log_energy_bounds(energies):
    """Extend a logarithmic energy axis by 5% at each end."""
    low, high = np.min(energies), np.max(energies)
    margin = (high / low) ** .05
    return low / margin, high * margin


def plot_response(result, figures):
    """并排比较各档测试光子的能量分辨率及刻度后的峰位偏差。"""
    points = result["points"]
    energies = np.array([point["energy_GeV"] for point in points])
    xmin, xmax = log_energy_bounds(energies)
    grid = np.geomspace(energies.min(), energies.max(), 250)
    plot = canvas("photon_response", 1500, 610)
    plot.Divide(2, 1)

    terms = result["energy_resolution"]["terms"]
    alpha, beta, gamma = [terms[s]["value"] for s in ("alpha", "beta", "gamma")]
    resolution = np.array([100*p["resolution"] for p in points])
    error = np.array([100*p["resolution_se"] for p in points])
    plot.cd(1)
    frame(xmin, xmax, 0., 1.1*max(resolution+error), "True energy [GeV]", "#sigma / E_{true} [%]",
          "Photon energy resolution", logx=True)
    fit = draw_graph(grid, 100*np.sqrt(alpha**2/grid + beta**2 + gamma**2/grid**2), "L", ROOT.kRed + 1)
    points_graph = draw_graph(energies, resolution, "P", ROOT.kBlack, yerr=error)
    key = legend(.53, .69, .91, .87)
    key.SetTextSize(.046)
    key.AddEntry(points_graph, "Test photons", "pe")
    key.AddEntry(fit, "Three-term fit", "l")
    key.DrawClone()

    bias = np.array([100*p["relative_bias"] for p in points])
    error = np.array([100*p["relative_bias_se"] for p in points])
    limit = 1.2 * max(abs(bias) + error)
    plot.cd(2)
    frame(xmin, xmax, -limit, limit, "True energy [GeV]", "(#mu / E_{true} #minus 1) [%]",
          "Calibrated peak bias", logx=True)
    reference_line(xmin, 0., xmax, 0.)
    draw_graph(energies, bias, "P", ROOT.kBlack, yerr=error)

    save(plot, figures["response"])


def analyze(data_dir, calibration_file, report_path, figures, photon_samples, comparison_photon):
    """用按入射能量排列的单光子样本测量分辨率并出图。"""
    constants = json.loads(calibration_file.read_text(encoding="utf-8"))
    calibration = constants["calibration"]
    energies = np.array(list(photon_samples.values()))
    example = list(photon_samples).index(comparison_photon)
    samples = [read_sample(data_dir / f"{name}.root", energy, constants)
               for name, energy in photon_samples.items()]
    a, b = calibration["a"], calibration["b"]
    result = {"calibration": calibration, "points": [], "comparison_energy_GeV": photon_samples[comparison_photon],
              "geometry": constants["geometry"],
              "method": {"gaussian": "Truncated unbinned Gaussian on median ± 2*(q84-q16)/2; curvature errors conditional on fit window.",
                         "samples": "Even event IDs train the calibration; positive-signal odd events measure resolution.",
                         "position": "Resolution = sample standard deviation of reconstructed minus projected primary position.",
                         "resolution_errors": "resolution_se uses evaluation data only. Calibration slope uncertainty is a common multiplicative error across energies; resolution_se_total includes it.",
                         "bias_errors": "relative_bias_se includes statistical peak and independent calibration covariance."}}
    for (name, energy), sample in zip(photon_samples.items(), samples):
        training = constants["train_raw_GeV"][name]
        if training["energy_GeV"] != energy:
            raise ValueError(f"{name}: training and test beam energies differ")
        core = fit_gaussian_core(sample.energy)
        resolution = core["sigma"] / energy
        sample_error = core["sigma_se"] / energy
        # 峰位 μ = a·μ_vis + b，对 (a,b) 的梯度为 [μ_vis,1]。
        # [2] @ [2,2] @ [2] 给出刻度误差对峰位方差的贡献（GeV²）。
        gradient = np.array([(core["mu"] - b)/a, 1.])
        cal_mu_var = gradient @ np.asarray(calibration["cov_ab"]) @ gradient
        point = dict(energy_GeV=float(energy), n=sample.n, n_reconstructed=sample.n_reconstructed,
                     n_test=sample.n_test, n_test_reconstructed=int(sample.energy.size),
                     train_raw_GeV=training["fit"], test_raw_GeV=fit_gaussian_core(sample.raw_energy), test_cal_GeV=core,
                     resolution=float(resolution), resolution_se=float(sample_error),
                     resolution_se_total=float(np.hypot(sample_error, resolution*calibration["a_se"]/a)),
                     sigma_over_fitted_mean=float(core["sigma"]/core["mu"]),
                     relative_bias=float(core["mu"]/energy - 1),
                     relative_bias_se=float(np.sqrt(core["mu_se"]**2 + max(0., cal_mu_var)) / energy),
                     x_mm=position(sample.residual_x), y_mm=position(sample.residual_y))
        result["points"].append(point)
    points = result["points"]
    result["energy_resolution"] = fit_resolution(energies, np.array([p["resolution"] for p in points]),
                                                np.array([p["resolution_se"] for p in points]))
    result["position_calibration"] = evaluate_positions(energies, samples, constants["position_calibration"], figures)
    plot_distributions(samples, result, figures)
    plot_response(result, figures)
    plot_energy_comparison(samples[example], points[example], points, calibration, figures["energy_comparison"])
    plot_position_comparison(samples[example], energies[example], constants["position_calibration"],
                             figures["position_comparison"])
    write_json(report_path, result)
