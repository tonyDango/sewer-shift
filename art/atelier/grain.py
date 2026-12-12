"""Tileable material data: leather valleys, dye variation, wool nap."""

from pathlib import Path
import numpy as np
from scipy.ndimage import gaussian_filter
from scipy.spatial import cKDTree
from PIL import Image


def grain():
    rng = np.random.default_rng(2397)
    n = 512

    def noise(radius):
        v = gaussian_filter(rng.standard_normal((n, n)), radius, mode="wrap")
        return v / v.std()

    y, x = np.mgrid[:n, :n]
    sites = rng.random((5300, 2)) * n
    uv = np.stack(((x + 1.14 * noise(2)) % n, (y + 1.14 * noise(2)) % n), axis=-1)
    dist = cKDTree(sites, boxsize=n).query(uv, 2)[0]
    valley = 1 - np.exp(-(dist[:, :, 1] - dist[:, :, 0]) * 0.83)
    leather = 0.15 + 0.5 * valley + 0.054 * noise(0.48) + 0.08 * noise(5.0)
    dye = 0.50 + 0.076 * noise(1.0) + 0.061 * noise(10.0) + 0.084 * noise(27.0) + 0.10 * noise(0.1)
    pile = 0.49 + 0.132 * noise(0.7) + 0.09 * noise(2.0) + 0.104 * noise(0.16)
    return np.uint8(np.clip(np.stack([leather, dye, pile], axis=-1) * 255, 0, 255))


if __name__ == "__main__":
    Image.fromarray(grain()).save(Path(__file__).resolve().parents[2] / "character/outfits/fibre.png")
