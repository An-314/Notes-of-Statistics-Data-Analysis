"""从同一批训练光子分别拟合量能器的能量标尺和位置修正。"""
from dataclasses import dataclass

import numpy as np
from scipy.optimize import minimize
from scipy.special import ndtr

from reconstruction.clusters import (DEFAULT_BRANCHES, cluster, geometry,
                                     load, position_harmonics, projected_truth)
from shared.rootio import same_geometry


@dataclass
class TrainingSample:
    """一档单能光子中有信号的 m 个偶数编号事例。数组的第 i 行对应同一个簇。"""
    beam_energy: float        # GeV，这一档的入射能量
    raw_energy: np.ndarray    # [m]，簇的可见能量，GeV
    centroids: np.ndarray     # [m, 2]，原始质心 (x, y)，mm
    truth: np.ndarray         # [m, 2]，投影到重建参考面的 (x, y)，mm


def fit_calibration(data_dir, photon_samples, reference_depth_mm, window_radius_cells, harmonics_order):
    """共用一次读数和成簇，分别拟合两套刻度，组装 calibration.json。"""
    samples, detector = read_training_samples(data_dir, photon_samples, reference_depth_mm, window_radius_cells)
    energy_scale, training_peaks = fit_energy_calibration(samples)
    position_correction = fit_position_calibration(samples, detector["pitch_mm"], harmonics_order)
    return {"calibration": energy_scale, "position_calibration": position_correction,
            "geometry": detector, "train_raw_GeV": training_peaks}


def read_training_samples(data_dir, photon_samples, reference_depth_mm, window_radius_cells):
    """读取各档样本并成簇，为两种刻度选择相同的偶数编号、正沉积事例。"""
    samples = {}
    detector = None
    for name, beam_energy in photon_samples.items():
        path = data_dir / f"{name}.root"
        events = load(path, (*DEFAULT_BRANCHES, "pdg", "energy"))
        geom = geometry(path, events["ecal"].shape[1], reference_depth_mm, window_radius_cells)
        if detector is None:
            detector = geom["record"]
        elif not same_geometry(geom["record"], detector):
            raise ValueError(f"{path}: photon geometry does not match the calibration runs")
        validate_photons(events, beam_energy, path)
        even = events["event"] % 2 == 0
        training = {branch: values[even] for branch, values in events.items()}
        clusters = cluster(training, geom)
        hit = clusters["raw"] > 0
        samples[name] = TrainingSample(
            beam_energy=beam_energy,
            raw_energy=clusters["raw"][hit],
            centroids=np.column_stack((clusters["x"][hit], clusters["y"][hit])),
            truth=projected_truth(training, geom)[hit],
        )
    return samples, detector


def fit_energy_calibration(samples):
    """每档拟合一个可见能量峰，以 K 个峰拟合能量标尺。返回能标参数及各样本的训练峰。"""
    peaks = {}
    for name, sample in samples.items():
        peaks[name] = {"energy_GeV": sample.beam_energy, "fit": fit_gaussian_core(sample.raw_energy)}

    # K 档束流对应 K 行。拟合 μ = slope × E + offset，以峰位方差的倒数为权重。
    energies = np.array([point["energy_GeV"] for point in peaks.values()])
    means = np.array([point["fit"]["mu"] for point in peaks.values()])
    errors = np.array([point["fit"]["mu_se"] for point in peaks.values()])
    design = np.column_stack((energies, np.ones_like(energies))) / errors[:, None]  # [K, 2]
    slope, offset = np.linalg.lstsq(design, means / errors, rcond=None)[0]
    if slope <= 0:
        raise ValueError("Nonpositive calorimeter response slope")

    # 反解 E_cal = a × E_raw + b，用雅可比矩阵将 [2, 2] 协方差换到 (a, b)。
    a, b = 1 / slope, -offset / slope
    cov = np.linalg.inv(design.T @ design)
    jacobian = np.array([[-1 / slope**2, 0.], [offset / slope**2, -1 / slope]])
    ab_cov = jacobian @ cov @ jacobian.T
    pulls = (means - (slope * energies + offset)) / errors
    scale = {"a": float(a), "b": float(b), "cov_ab": ab_cov.tolist(),
             "a_se": float(np.sqrt(ab_cov[0, 0])), "b_se": float(np.sqrt(ab_cov[1, 1])),
             "chi2": float(np.sum(pulls**2)), "dof": len(energies) - 2,
             "equation": "Ecal_GeV = a * raw_GeV + b"}
    return scale, peaks


def fit_position_calibration(samples, pitch_mm, harmonics_order):
    """合用各档的 M 个质心，以 x、y 两个方向的残差拟合 H 阶位置修正。返回格距与系数。"""
    centroids = np.concatenate([sample.centroids for sample in samples.values()])  # [M, 2]
    truth = np.concatenate([sample.truth for sample in samples.values()])          # [M, 2]
    # 每个坐标占一行，顺序为 x₁, y₁, x₂, y₂, …，两轴共用一组位置系数。
    residuals = (centroids - truth).ravel()                                       # [2M]
    design = position_harmonics(centroids.ravel(), pitch_mm, harmonics_order)     # [2M, H]
    coefficients = np.linalg.lstsq(design, residuals, rcond=None)[0]              # [H]
    return {"pitch_mm": pitch_mm, "coefficients_mm": coefficients.tolist(),
            "equation": f"u_corrected = u - sum(c[k]*sin(2*pi*k*u/pitch)), k=1..{harmonics_order}, global u in mm",
            "training": "Even photon events, all configured energies and both axes pooled"}


def fit_gaussian_core(values):
    """在能谱核心区间做无分箱高斯极大似然拟合，返回峰位、宽度及其标准误。

    values 的每一项是同一档束流中一个簇的能量。先把能量标准化为 t 并截取 |t| ≤ 2，
    再拟合标准化峰位 m 和对数宽度 log_s。prob 用于将候选高斯在截取区间内重新归一化。
    """
    values = np.asarray(values, float)
    if values.size < 20:
        raise ValueError("Gaussian fit requires at least 20 reconstructed events in each split")
    q16, center, q84 = np.percentile(values, [16, 50, 84])
    scale = (q84 - q16) / 2
    if scale <= 0:
        raise ValueError("Degenerate energy spectrum")
    t = (values - center) / scale
    width = 2.
    t = t[np.abs(t) <= width]

    def objective(p):
        m, log_s = p
        s = np.exp(log_s)
        prob = ndtr((width - m) / s) - ndtr((-width - m) / s)
        return t.size * (log_s + np.log(prob) + .5 * np.mean(((t - m) / s)**2))

    bounds = [(-1.8, 1.8), (-2., 1.4)]
    fit = minimize(objective, [0., 0.], method="L-BFGS-B", bounds=bounds)
    if not fit.success:
        # 能谱核心较平时，改用无需梯度的 Powell 法从上次解继续拟合。
        fit = minimize(objective, fit.x, method="Powell", bounds=bounds)
        if not fit.success:
            raise RuntimeError(f"Gaussian core fit failed: {fit.message}")
    if np.isclose(fit.x[:, None], bounds, atol=1.e-4).any():
        raise RuntimeError("Gaussian core optimum on numerical boundary; inspect the energy spectrum")
    p = fit.x
    # u、v 分别沿 m、log_s 微移。负对数似然的二阶差分给出 Hessian [2,2]，
    # 其逆近似为两参数的协方差，转换回能量单位后得到 mu_se 和 sigma_se。
    u, v = 5.e-4 * np.eye(2)
    f0 = objective(p)
    curvature_m = (objective(p + u) + objective(p - u) - 2 * f0) / u[0]**2
    curvature_log_s = (objective(p + v) + objective(p - v) - 2 * f0) / v[1]**2
    mixed = (objective(p + u + v) - objective(p + u - v)
             - objective(p - u + v) + objective(p - u - v)) / (4 * u[0] * v[1])
    hess = [[curvature_m, mixed], [mixed, curvature_log_s]]
    if min(np.linalg.eigvalsh(hess)) <= 0:
        raise RuntimeError("Unresolved Gaussian core; inspect this energy point")
    cov = np.linalg.inv(hess)
    sigma = scale * np.exp(p[1])
    return dict(mu=float(center + scale * p[0]), sigma=float(sigma),
                mu_se=float(scale * np.sqrt(cov[0, 0])), sigma_se=float(sigma * np.sqrt(cov[1, 1])),
                n=int(values.size), n_core=int(t.size), low=float(center - width * scale),
                high=float(center + width * scale))


def validate_photons(events, energy, path):
    """同一能量档须为单能光子样本，事例编号用于独立划分训练与检验。"""
    if len(np.unique(events["event"])) != len(events["event"]):
        raise ValueError(f"{path}: duplicate event IDs")
    if not np.all(events["pdg"] == 22) or not np.allclose(events["energy"], energy):
        raise ValueError(f"{path}: expected {energy:g} GeV primary photons")
