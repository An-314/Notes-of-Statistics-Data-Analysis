"""Binomial efficiency and uncertainty used in the physics analyses."""
import numpy as np


def fraction(k, n):
    """Fraction and Wilson score interval with z=1 (~68% nominal coverage)."""
    k, n = int(k), int(n)
    if not 0 <= k <= n or n == 0:
        raise ValueError(f"Expected a binomial count with 0 <= k <= n and n > 0, got {k}/{n}")
    p = k / n
    denominator = 1 + 1/n
    center = (p + 0.5/n) / denominator
    radius = np.sqrt(p*(1-p)/n + 0.25/n**2) / denominator
    return {"numerator": k, "denominator": n, "fraction": p,
            "interval_68": [max(0., center - radius), min(1., center + radius)]}
