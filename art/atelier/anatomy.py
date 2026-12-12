"""Hand in wrist space. X is dorsal, D points down, Z towards the index.
Coordinates here are thousandths of a game unit. Both sides use the same mould.
"""

from functools import lru_cache
import fast_simplification
import numpy as np
from numpy import exp, sin, cos
from scipy.interpolate import PchipInterpolator
from skimage.measure import marching_cubes


def smooth(lo, hi, x):
    q = np.clip((x - lo) / (hi - lo), 0.0, 1.0)
    return q * q * (3 - 2 * q)


def bell(v, w):
    return exp(-((v / w) ** 2))


def normal(v):
    return np.asarray(v) / np.linalg.norm(v)


# MCP arc, extension, phalanx lengths and radius. The thumb begins at the CMC.
rays = [
    ((2, 87, -39.5), (-0.045, 1, -0.127), (35, 23, 20), 11.65),
    ((7, 95, -14.6), (-0.049, 1, -0.059), (43, 29, 24), 13.2),
    ((9, 99, 13), (-0.038, 1, 0.017), (46, 31, 25), 13.85),
    ((6, 94, 40.2), (-0.057, 1, 0.096), (43, 27, 24), 13.4),
    ((-14, 24, 30), (-0.325, 1, 0.57), (48, 33, 28), 16.3),
]


class Digit:
    def __init__(self, i):
        self.index = i
        self.thumb = i == 4
        start, axis, lengths, self.width = rays[i]
        self.p = np.array(start)
        self.d = normal(axis)
        self.length = np.cumsum(lengths)
        # Nails turn inwards on the little finger and out across the thumb.
        angle = [0.25, 0.084, -0.037, -0.16, 1.71][i]
        self.b = normal(np.cross([cos(angle), 0, sin(angle)], self.d))
        self.n = normal(np.cross(self.d, self.b))
        self.frame = np.array([self.d, self.n, self.b])
        self.joints = self.p + np.r_[0, self.length[:2], self.length[2] - 4][:, None] * self.d

    def local(self, x, y, z):
        return tuple(sum(a * (b - k) for a, b, k in zip(row, (x, y, z), self.p)) for row in self.frame)


digits = [Digit(i) for i in range(5)]


def offset(side):
    return np.array([0.269 * side, 1.241, -0.002])


def to_game(v, side):
    return v * np.array([side, -1, 1]) * 0.001 + offset(side)


def blend(a, b, k):
    return np.minimum(a, b) - 0.25 * k * np.maximum(0, 1 - np.abs(a - b) / k) ** 2


class Sculpture:
    def __init__(self, short):
        # Keep a fine grid at finger webs and relax the sampling under clothing.
        step = 1.12
        self.xyz = [
            np.arange(-98, 97, step, dtype="f"),
            np.r_[np.arange(-560 if short else -66, -31, 5.6), np.arange(-31, 211, step)].astype("f"),
            np.arange(-108, 112, step, dtype="f"),
        ]
        self.sdf = np.full(tuple(map(len, self.xyz)), 100.0, "f")
        self.arm(short)
        self.flesh()
        for f in digits:
            self.finger(f)

    def region(self, lo, hi):
        idx = tuple(
            slice(np.searchsorted(v, low), np.searchsorted(v, h)) for low, h, v in zip(lo, hi, self.xyz)
        )
        return self.sdf[idx], *np.ix_(*(a[s] for a, s in zip(self.xyz, idx)))

    def arm(self, short):
        # Width, depth, offset of the centre and oval-to-rounded-rectangle exponent.
        rows = np.array(
            [
                [-558, 1, 1, 0, 0, 2],
                [-546, 34, 40, -3, 0, 2],
                [-484, 68, 81, -3, 1, 2],
                [-407, 67, 73, -3, 1, 2],
                [-344, 57, 61, 0, -7, 2],
                [-295, 63, 69, 1, 0, 2],
                [-246, 66, 70, 4, 6, 2],
                [-148, 49, 57, 1, 3, 2],
                [-59, 37, 44, 0, -1, 2.1],
                [-25, 33, 41, 1, 0, 2.15],
                [-9, 32, 40, 1, 0, 2.18],
                [3, 30, 39, 1, 1, 2.27],
                [17, 27, 43, 0, 1, 2.4],
                [36, 24.6, 49, 1, 0, 2.5],
                [65, 21.1, 54.5, 2, 0, 2.78],
                [85, 20, 54, 1.5, 1, 2.99],
                [94, 17, 52, 2, 3, 2.9],
                [104, 11, 42, 3, 5, 2.6],
                [109, 5, 28, 3, 6, 2.3],
                [112, 0.3, 12, 2, 7, 2],
            ]
        )
        volume, x, y, z = self.region([-98, -600, -110], [98, 112, 112])
        w, r, ox, oz, p = PchipInterpolator(rows[:, 0], rows[:, 1:], axis=0)(y.ravel()).T[:, :, None]
        if not short:
            w = w * smooth(-65, -7, y) * 0.41 + 0.59 * w
            r = r * smooth(-65, -7, y) * 0.41 + 0.59 * r
        q = (z - oz) / r
        # Transverse arch, taper on the ulnar side and a concave palm.
        sag = (6.3 * q * q - 1.7 * q) * smooth(7, 66, y)
        a = (x - ox + sag) / w
        field = (np.power(np.abs(a) ** p + np.abs(q) ** p, 1 / p) - 1) * w
        field -= 3.7 * bell(y + 17, 12) * bell(q + 0.87, 0.25) * smooth(-0.28, 0.45, a)
        field -= 2.4 * bell(y + 4, 11) * bell(q - 0.87, 0.23)
        field += 2.8 * bell(y + 341 + 12 * a, 9) * smooth(0.24, 0.92, q)
        field -= 1.9 * sin(4 * np.arctan2(q, a) - 0.009 * y + 4.89) * bell(y + 164, 101)
        field += 4 * bell(z - 2, 23) * bell(y - 56, 30) * smooth(-0.2, -0.8, a)
        field += 0.95 * bell(y - 6 - 0.08 * z, 2.5) * smooth(-0.38, -0.82, a)
        # Curved termination closes the hidden end of the forearm.
        volume[:] = np.maximum(field, (-549 if short else -57) - y)

    def pad(self, center, size, soft=9, turn=0):
        c = np.array(center)
        w = np.array(size)
        pad = w + soft + np.array([0, 10, 10])
        vol, x, d, z = self.region(c - pad, c + pad)
        y = d - c[1]
        q = z - c[2]
        field = (
            np.sqrt(
                ((x - c[0]) / w[0]) ** 2
                + ((cos(turn) * y + sin(turn) * q) / w[1]) ** 2
                + ((cos(turn) * q - sin(turn) * y) / w[2]) ** 2
            )
            - 1
        ) * min(w)
        vol[:] = blend(vol, field, soft)

    def flesh(self):
        self.pad((-17, 39, 26), (20, 36, 21), 13, 0.31)
        self.pad((-14, 46, -33), (14, 42, 20), 12, -0.17)
        self.pad((-18, 65, 50), (13, 24, 19), 10, -0.63)
        self.pad((-8, 84, 4), (13, 18, 45), 8)
        for f in digits[:4]:
            x, y, z = f.p
            self.pad((x + 3, y - 2, z), (f.width * 1.16, 20, f.width * 0.98), 8)
            self.pad((-8, y + 2, z), (12.5, 15, f.width), 7)
        for i in range(3):
            c = (digits[i].p + digits[i + 1].p) * 0.5
            self.pad((0, c[1] + 6, c[2]), (12, 13, 16), 7)

    def finger(self, f):
        a, b, end = f.length
        w = f.width
        start = f.p
        tip = start + f.d * end
        vol, x, d, z = self.region(np.minimum(start, tip) - 32, np.maximum(start, tip) + 32)
        t, n, h = f.local(x, d, z)
        # Offset fleshy pads to the palm side. Tendon side runs flatter across
        # each phalanx, with a wider base and a small, rounded terminal tuft.
        knots = [
            -30,
            -8,
            0,
            a * 0.47,
            a - 7,
            a,
            a + 7,
            (a + b) * 0.5,
            b - 4,
            b,
            b + 6,
            end - 11,
            end - 5,
            end - 2,
            end,
        ]
        widths = [
            0.86,
            1.04,
            1.056,
            1,
            0.974,
            1.001,
            0.949,
            0.927,
            0.914,
            0.939,
            0.885,
            0.851,
            0.721,
            0.524,
            0.12,
        ]
        if f.thumb:
            widths[:5] = [0.95, 1.09, 1.16, 1.19, 1.09]
        rr = np.interp(t, knots, widths) * w
        pulp = (
            1.78 * bell(t - end + 11, 12) + 0.75 * bell(t - a * 0.5, 14) + 1.03 * bell(t - (a + b) * 0.5, 11)
        )
        rn = rr * (1.02 - 0.115 * smooth(b, end, t))
        top = (n + 0.88 + pulp - 1.08 * bell(t - a, 8) - 0.58 * bell(t - b, 6)) / rn
        field = (np.sqrt(top * top + (h / rr) ** 2) - 1) * rr
        field = np.maximum(field, t - end) + 20 * smooth(-3, -28, t)
        # Do not merge phalanges below the webs, even on adjacent fingertips.
        soft = 1.2 + (14 if f.thumb else 10) * smooth(33, 3, t)
        vol[:] = blend(vol, field, soft)

    def extract(self, short):
        v, t, *_ = marching_cubes(self.sdf, 0, allow_degenerate=False)
        v = np.stack([np.interp(q, np.arange(len(a)), a) for q, a in zip(v.T, self.xyz)], 1)
        v, t = fast_simplification.simplify(v, t, target_count=49500 if short else 42600, agg=5)
        # Alternating Laplacian passes smooth voxel artefacts without shrinkage.
        i, j = t.ravel(), t[:, [1, 2, 0]].ravel()
        count = np.bincount(i, minlength=len(v))[:, None]
        assert np.min(count) > 0
        for k in [0.54, -0.48, 0.51, -0.42, 0.38] + [0.45] * 6:
            avg = np.stack([np.bincount(i, q[j], minlength=len(v)) for q in v.T], 1) / count
            v += k * (avg - v)
        a, b, c = v[t].transpose(1, 0, 2)
        if np.sum(a * np.cross(b, c)) < 0:
            t = t[:, ::-1]
        edges = np.sort(np.stack([i, j], 1), 1)
        _, incidence = np.unique(edges, axis=0, return_counts=True)
        assert np.all(incidence == 2) and len(v) - len(incidence) + len(t) == 2, (
            "Hand must be a closed genus-zero shell"
        )
        return v, t


def detail(v):
    x, y, z = v.T.copy()
    back = smooth(1, 16, x)
    palm = smooth(-5, -16, x)
    base = np.ones((len(v), 3)) * [0.766, 0.551, 0.437]
    base += np.array([0.076, 0.096, 0.087]) * ((0.25 + 0.75 * palm) * smooth(-72, 46, y))[:, None]
    colour = np.zeros(len(x))
    groove = np.zeros(len(x))
    finger = np.zeros(len(x))
    uv = np.stack([v[:, 2] + v[:, 0] * 0.57, v[:, 1] + 0.24 * v[:, 0]], 1)
    lift = np.zeros_like(v)

    # Tendons fan out from the extensor retinaculum. A pair of fine winding
    # traces cross it, with most of the effect in colour rather than relief.
    for f in digits[:4]:
        px, py, pz = f.p
        centre = (pz * 0.4 + 2) + (pz * 0.60 - 2) * smooth(-46, py, y)
        tendon = bell(z - centre, 4.4) * bell(y - 38, 70) * back
        lift[:, 0] += 0.98 * tendon
        colour += 0.035 * tendon
    vein = bell(z + 11 + 8 * sin(y * 0.061) + y * 0.065, 2.6) + 0.73 * bell(
        z - 20 + sin(y * 0.091) * 3 - y * 0.12, 2.6
    )
    vein *= bell(y + 19, 102) * back
    lift[:, 0] += 0.45 * vein
    base += np.array([-0.043, -0.013, -0.002]) * vein[:, None]
    # The transverse creases stop abruptly before the edge of the palm.
    for dy, w in [
        (y - 2 - 0.12 * z, 29),
        (y - 8 - 0.08 * z, 33),
        (y - 81 + 0.22 * z + 0.004 * z * z, 39),
        (y - 67 - 0.18 * z + 0.005 * z * z, 32),
        (z - 4 - 0.011 * (y - 52) ** 2, 25),
    ]:
        amt = bell(dy, 1.5) * palm * bell(y - 48, w) if w == 25 else bell(dy, 1.45) * palm * bell(z, w)
        lift[:, 0] += 0.69 * amt
        groove += amt * 0.102
    for f in digits:
        t, n, h = f.local(x, y, z)
        w = f.width
        a, b, end = f.length
        # Only displace the skin on this finger. In particular a distal fold
        # must not be projected across the next finger or the opposite palm.
        envelope = smooth(w * 1.6, w * 0.94, np.hypot(h, n)) * smooth(-20, 3, t)
        dorsal = smooth(0.22 * w, 0.67 * w, n) * envelope
        volar = smooth(-0.18 * w, -0.79 * w, n) * envelope
        crease = np.zeros(len(v))
        warmth = np.zeros(len(v))
        for at in (a, b):
            line = t - at + 0.012 * h * h
            wrinkle = bell(line, 1.3) + 0.67 * bell(line - 3.2, 1.03) + 0.55 * bell(line + 3.0, 1.15)
            crease += wrinkle * dorsal * bell(h, w * 0.74)
            warmth += bell(line, 8.3) * envelope
        warmth += 0.86 * bell(t, 13) * dorsal + 0.91 * bell(t - end, 14) * envelope
        base += np.array([0.028, -0.023, -0.016]) * warmth[:, None]
        base += np.array([0.027, 0.027, 0.025]) * dorsal[:, None] * bell(t[:, None] - a, 9)
        flex = (
            bell(t - a - 1 - 0.014 * h * h, 1.52) + bell(t - b - 0.011 * h * h, 1.38) + bell(t - 12, 1.8)
        ) * volar
        groove += 0.112 * crease + 0.135 * flex
        lift += (-0.285 * crease + 0.50 * flex)[:, None] * f.n

        # Recess the lateral folds and seat a curved nail directly in the bed,
        # without a separate surface that can lift off during distal flexion.
        reach = 17.9 if f.thumb else 15.25 if f.index else 13.2
        u = (t - end + reach * 0.5 + 3.5) / (0.5 * reach)
        q = h / (w * (0.601 if f.thumb else 0.552))
        radius = (np.abs(u) ** 3.25 + np.abs(q) ** 3.05) ** (1 / 3.14)
        bed = dorsal * smooth(1.10, 0.87, radius)
        rim = dorsal * bell(radius - 1.12, 0.104)
        cuticle = dorsal * bell(radius - 1.29, 0.11)
        groove += 0.19 * rim
        lift += (bed * (0.59 + 0.21 * bell(q, 0.54)) - 0.23 * rim + 0.18 * cuticle)[:, None] * f.n
        edge = smooth(0.53, 0.79, u) + 0.38 * smooth(-0.50, -0.78, u + 0.21 * q * q)
        tint = np.array([0.879, 0.615, 0.559]) + edge[:, None] * [0.053, 0.207, 0.172]
        base += (tint - base) * bed[:, None]
        # The two distal joints, proximal fold and nail bed use continuous
        # anatomical coordinates for close-up shading in the game.
        zone = smooth(a - 20, a - 10, t) * envelope
        tip = np.interp(t, [a - 22, a, b, end], [73, 51, 24, 0])
        finger += zone * smooth(0.025 * w, 0.56 * w, n)
        uv += (np.stack([h * 13 / w, tip], 1) - uv) * zone[:, None]
    v += lift
    base *= (1 + colour - groove - 0.067 * bell(y + 334, 44) - 0.023 * bell(y + 3, 18))[:, None]
    return base, np.clip(finger, 0, 1), uv * 0.001


@lru_cache(maxsize=2)
def cast(short):
    v, t = Sculpture(short).extract(short)
    col, mask, uv = detail(v)
    return v, t, col, mask, uv


def hands(g, side, s):
    v, t, col, mask, uv = cast(g.style in ("ronin", "festival", "original"))
    g.bind = "Hand" + side
    g.add((col, 7), to_game(v, s), t, uv, flip=s > 0)
    g.parts[g.bind][-1][3][:, 3] = 1 - mask


def articulate(v, side, w, names, tri):
    # Resolve the closest ray before easing along its axis. Soft assignment
    # across the four web spaces becomes rigid by the first phalanx.
    sign = 1 if side == "R" else -1
    q = (v - offset(sign)) * [sign * 1000, -1000, 1000]
    x, y, z = q.T
    distances = []
    for f in digits:
        t, n, h = f.local(x, y, z)
        distances.append(
            (n * n + h * h + np.minimum(t, 0) ** 2 + np.maximum(t - f.length[-1], 0) ** 2) / (f.width**2)
        )
    dist = np.array(distances)
    softness = 0.016 + 0.43 * smooth(120, 60, y)
    influence = exp((dist.min(0) - dist) / softness)
    influence /= influence.sum(0)
    wrist = names.index("Wrist" + side)
    palm = names.index("Palm" + side)
    # Move a substantial part of the metacarpals as one unit. The thumb
    # saddle keeps a separate hinge near the wrist for opposition.
    active = w[:, wrist] * smooth(-6, 54, y)
    w[:, wrist] -= active
    w[:, palm] += active
    for f, portion in zip(digits, influence):
        t, n, h = f.local(x, y, z)
        root = smooth(-23, 12, t) if f.thumb else smooth(-18, 14, t)
        follow = active * root * portion
        w[:, palm] -= follow
        a, b, end = f.length
        # Dorsal skin stretches further around the outside of a bent joint.
        spread = 8 + 5 * smooth(-8, 12, n)
        pip = smooth(a - spread, a + spread, t)
        dip = smooth(b - 0.86 * spread, b + 0.86 * spread, t)
        for j, amount in enumerate([1 - pip, pip - dip, dip]):
            w[:, names.index("Digit" + side + str(f.index) + str(j))] += amount * follow

    # Relax skin influence along the surface only. This spreads thumb opposition
    # over the thenar eminence without bridging the thumb-index gap.
    from scipy.sparse import csr_matrix

    i, j = tri.ravel(), tri[:, [1, 2, 0]].ravel()
    lap = csr_matrix((np.ones(len(i), dtype="f"), (i, j)), shape=(len(v), len(v)))
    alpha = (0.74 * smooth(134, 85, y) * smooth(-30, 13, y))[:, None]
    divisor = np.maximum(1, lap.sum(axis=1).A)
    ids = np.where(np.any(w > 0, axis=0))[0]
    local = w[:, ids].copy()
    for _ in range(13):
        local += (lap @ local / divisor - local) * alpha
    w[:, ids] = local
