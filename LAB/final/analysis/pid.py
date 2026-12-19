"""Optimize photon, electron and pion identification on a stratified holdout."""

import ROOT
import numpy as np

from .efficiency import fraction
from shared.rootio import same_geometry, read_metadata, read_tree
from shared.rootplot import canvas, histogram, legend, save


# 混淆矩阵的行和列均按以下物理类别排列。
PARTICLES = {"gamma": (22, "#gamma"), "electron": (11, "e^{-}"), "piplus": (211, "#pi^{+}")}
NAMES = list(PARTICLES)
PARTICLE_LABELS = [label for _, label in PARTICLES.values()]
N_CLASSES = len(PARTICLES)
GAMMA, ELECTRON, PIPLUS = range(N_CLASSES)


def features(path, pdg, kinetic_GeV):
    """取三个读出特征并按配置核对入射粒子与动能。"""
    branches = ("spd_max_MeV", "ps_sum_MeV", "ecal_sum_GeV")
    e = read_tree(path, "events", ("pdg", "energy", *branches))
    if not np.all(e["pdg"] == pdg) or not np.allclose(e["energy"], kinetic_GeV, atol=1e-7, rtol=0):
        raise ValueError(f"{path}: expected PDG {pdg} at {kinetic_GeV:g} GeV")
    return np.column_stack([e[name] for name in branches])


def classify(x, cuts):
    spd, ps, ecal = cuts
    em = (x[:, 1] > ps) | (x[:, 2] > ecal)
    return np.where(em, np.where(x[:, 0] > spd, ELECTRON, GAMMA), PIPLUS)


def tune_pid(x, y, scan):
    """扫描训练样本的三维阈值，使三种粒子召回率的算术平均最大。"""
    low, high = scan["spd_grid_MeV"]
    points = [scan[k] for k in ("spd_grid_points", "spd_quantiles", "em_quantiles")]
    preferred_spd = scan["spd_tiebreak_MeV"]
    if not np.isfinite([low, high, preferred_spd]).all() or preferred_spd < 0:
        raise ValueError("SPD scan thresholds must be finite and nonnegative")
    if not 0 <= low < high or any(type(n) is not int or n < 2 for n in points):
        raise ValueError("PID scan needs an increasing nonnegative SPD range and at least two points per grid")
    spd_grid = np.linspace(low, high, scan["spd_grid_points"])
    spd_quantiles = np.linspace(0, 1, scan["spd_quantiles"])
    em_quantiles = np.linspace(0, 1, scan["em_quantiles"])
    spd = np.unique(np.r_[spd_grid, np.quantile(x[:, 0], spd_quantiles)])
    ps = np.unique(np.r_[0., np.quantile(x[:, 1], em_quantiles)])
    ec = np.unique(np.r_[0., np.quantile(x[:, 2], em_quantiles)])
    groups = [x[y == i] for i in range(N_CLASSES)]
    n = [len(g) for g in groups]
    best, cuts = (-1., -np.inf), None
    for p in ps:
        for e in ec:
            em = [g[(g[:, 1] > p) | (g[:, 2] > e), 0] for g in groups]
            correct_g = np.searchsorted(np.sort(em[GAMMA]), spd, side="right") / n[GAMMA]
            charged_e = len(em[ELECTRON]) - np.searchsorted(np.sort(em[ELECTRON]), spd, side="right")
            score = (correct_g + charged_e/n[ELECTRON] + 1 - len(em[PIPLUS])/n[PIPLUS]) / N_CLASSES
            winners = np.flatnonzero(score == score.max())
            j = winners[np.argmin(abs(spd[winners] - preferred_spd))]
            key = (float(score[j]), -abs(float(spd[j])-preferred_spd))
            if key > best:
                best, cuts = key, (float(spd[j]), float(p), float(e))
    return cuts, best[0]


def plot_confusion_matrix(counts, rates, kinetic_GeV, output_path):
    plot = canvas("pid_matrix", 880, 740)
    plot.SetLeftMargin(.18)
    plot.SetRightMargin(.23)
    plot.SetBottomMargin(.17)
    ROOT.gStyle.SetPalette(ROOT.kViridis)
    matrix = ROOT.TH2D("pid_fractions", ";Identified as;True particle;Fraction of true class",
                       N_CLASSES, 0., N_CLASSES, N_CLASSES, 0., N_CLASSES)
    matrix.SetDirectory(0)
    # A slightly negative minimum also colors cells with exactly zero entries.
    matrix.SetMinimum(-1e-9)
    matrix.SetMaximum(1.)
    matrix.SetContour(100)
    for i, name in enumerate(PARTICLE_LABELS):
        matrix.GetXaxis().SetBinLabel(i + 1, name)
        matrix.GetYaxis().SetBinLabel(N_CLASSES - i, name)
    for truth, pred in np.ndindex(rates.shape):
        matrix.SetBinContent(pred + 1, N_CLASSES - truth, rates[truth, pred])
    matrix.GetXaxis().SetLabelSize(.075)
    matrix.GetYaxis().SetLabelSize(.075)
    matrix.GetZaxis().SetTitleSize(.05)
    matrix.GetZaxis().SetLabelSize(.043)
    matrix.LabelsOption("h", "X")
    matrix.Draw("COLZ")
    label = ROOT.TLatex()
    label.SetTextAlign(22)
    label.SetTextSize(.057)
    for truth, pred in np.ndindex(rates.shape):
        rate = rates[truth, pred]
        label.SetTextColor(ROOT.kBlack if rate > .54 else ROOT.kWhite)
        label.DrawLatex(pred + .5, N_CLASSES - .5 - truth,
                        f"#splitline{{{counts[truth, pred]}}}{{{100 * rate:.1f}%}}")
    label.SetTextColor(ROOT.kBlack)
    label.SetTextAlign(12)
    label.SetTextSize(.05)
    label.DrawLatexNDC(.18, .96, f"{kinetic_GeV:g} GeV, held-out events")
    save(plot, output_path)


def plot_signals(features, classes, cuts, output_path):
    plot = canvas("pid_signals", 1680, 540)
    plot.Divide(3, 1, .003, .003)
    colors = ["#185b84", "#c24527", "#218058"]
    line_styles = [1, 7, 3]
    titles = ["Maximum SPD pad energy [MeV]", "PS cluster energy [MeV]", "ECAL cluster energy [GeV]"]
    objects = []
    for j, (title, cut) in enumerate(zip(titles, cuts)):
        pad = plot.cd(j + 1)
        pad.SetLeftMargin(.21)
        pad.SetTopMargin(.15)
        pad.SetLogy()
        high = 1.06 * max(float(np.quantile(features[:, j], .995)), cut) + 1e-6
        edges = np.linspace(0, high, 55)
        spectra = []
        for i, color in enumerate(colors):
            values = features[classes == i, j]
            # Normalize to the whole class, including the tail above the displayed range.
            fractions = np.histogram(values, bins=edges)[0] / len(values)
            hist = histogram(f"pid_signal_{j}_{i}", edges, fractions, title, "Fraction per bin")
            hist.GetYaxis().SetLabelSize(.052)
            hist.GetYaxis().SetTitleSize(.062)
            hist.GetYaxis().SetTitleOffset(1.5)
            hist.SetLineColor(ROOT.TColor.GetColor(color))
            hist.SetLineStyle(line_styles[i])
            hist.SetLineWidth(3)
            spectra.append(hist)
        lower = .5 / np.bincount(classes).max()
        upper = max(hist.GetMaximum() for hist in spectra) * 1.6
        spectra[0].SetMinimum(lower)
        spectra[0].SetMaximum(upper)
        for i, hist in enumerate(spectra):
            hist.Draw("HIST" if i == 0 else "HIST SAME")
        threshold = ROOT.TLine(cut, lower, cut, upper)
        threshold.SetLineWidth(2)
        threshold.SetLineStyle(2)
        threshold.Draw()
        pad.RedrawAxis()
        objects.extend([*spectra, threshold])
    plot.cd()
    key = legend(.29, .88, .93, .98)
    key.SetNColumns(4)
    key.SetTextSize(.052)
    for hist, name in zip(spectra, PARTICLE_LABELS):
        key.AddEntry(hist, name, "l")
    key.AddEntry(threshold, "PID cut", "l")
    key.Draw()
    save(plot, output_path)


def run_pid(samples, settings, plots):
    """按粒子种类划分训练与检验集，拟合阈值，返回在留出集上的鉴别结果。"""
    train, test, yt, yv = [], [], [], []
    rng = np.random.default_rng(settings["split_seed"])
    energy = settings["kinetic_GeV"]
    train_fraction = settings["training_fraction"]
    if set(samples) != set(NAMES) or not 0 < train_fraction < 1:
        raise ValueError("PID needs gamma, electron and piplus samples and a training fraction between 0 and 1")
    reference_geometry = None
    for i, name in enumerate(NAMES):
        path = samples[name]
        geom = read_metadata(path)["geometry"]
        if reference_geometry is None:
            reference_geometry = geom
        elif not same_geometry(geom, reference_geometry):
            raise ValueError(f"{path}: geometry differs from the photon sample")
        v = features(path, PARTICLES[name][0], energy)
        if len(v) < 4 or not np.isfinite(v).all():
            raise ValueError(f"Invalid PID sample: {path}")
        n_train = int(np.ceil(len(v) * train_fraction))
        if n_train >= len(v):
            raise ValueError(f"{path}: training fraction leaves no test events")
        train_ids, test_ids = np.split(rng.permutation(len(v)), [n_train])
        for ids, xx, yy in [(train_ids, train, yt), (test_ids, test, yv)]:
            xx.append(v[ids])
            yy.append(np.full(len(ids), i, int))
    cuts, score = tune_pid(np.concatenate(train), np.concatenate(yt), settings["scan"])
    x, y = np.concatenate(test), np.concatenate(yv)
    pred = classify(x, cuts)
    cm = np.bincount(N_CLASSES*y + pred, minlength=N_CLASSES**2).reshape(N_CLASSES, N_CLASSES)
    rates = cm / cm.sum(axis=1)[:, None]
    # 同一批留出 γ、e⁻ 另做 SPD 单层判别：每行对应真值，列依次为无信号、有信号。
    spd_counts = []
    for species in (GAMMA, ELECTRON):
        signals = test[species][:, 0] > cuts[0]
        charged = np.count_nonzero(signals)
        spd_counts.append([len(signals) - charged, charged])
    spd_counts = np.asarray(spd_counts)
    plot_confusion_matrix(cm, rates, energy, plots["matrix"])
    plot_signals(x, y, cuts, plots["signals"])
    per_class = {}
    for i, name in enumerate(NAMES):
        per_class[name] = {"efficiency": fraction(cm[i,i], cm[i].sum()),
                           "misidentified": fraction(cm[i].sum()-cm[i,i], cm[i].sum()),
                           "false_positive_among_other_truth": fraction(cm[:,i].sum()-cm[i,i], cm.sum()-cm[i].sum())}
    zero_signals = (x == 0).all(axis=1)
    return {
        "kinetic_GeV": energy,
        "order": NAMES,
        "rule": "EM when PS > cut OR ECAL > cut; among EM, classify as electron when any SPD pad > cut",
        "zero_signal_policy": "All events are classified. With zero PS and ECAL signals the rule predicts piplus.",
        "cuts": dict(zip(["spd_MeV", "ps_MeV", "ecal_GeV"], cuts)),
        "split_seed": settings["split_seed"],
        "training_counts": [len(v) for v in train],
        "heldout_counts": cm.sum(axis=1).tolist(),
        "heldout_all_three_features_zero_by_class": np.bincount(y[zero_signals], minlength=N_CLASSES).tolist(),
        "training_macro_recall": score,
        "heldout_macro_recall": float(np.diag(rates).mean()),
        "spd_only_heldout": {
            "order": [NAMES[GAMMA], NAMES[ELECTRON]],
            "threshold_MeV": cuts[0],
            "counts_true_rows_pred_columns": spd_counts.tolist(),
            "macro_recall": float(np.mean(spd_counts.diagonal() / spd_counts.sum(axis=1))),
        },
        "counts_true_rows_pred_columns": cm.tolist(),
        "rates_true_rows_pred_columns": rates.tolist(),
        "per_class": per_class,
    }
