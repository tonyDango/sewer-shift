"""Generate the game meshes from garment patterns, with a common anatomical rig.
Run under Python 3.12 with NumPy, SciPy, Pillow and embreex installed."""

import json
from pathlib import Path
import os
import sys
from math import pi, tau
import numpy as np
from numpy import sin, cos, exp, abs
from scipy.interpolate import PchipInterpolator, CubicSpline
from skeleton import unit, skin, bake, save, eased as S

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "art" / "wardrobe"))
from cut_patterns import Garment, CUTS, detail, fit_headwear  # noqa: E402
from cloth_mesh import Pattern  # noqa: E402


def G(x, w):
    return exp(-((x / w) ** 2))


def sp(x, t):
    return np.sign(x) * abs(x) ** t


def xyz(x, y, z):
    return np.stack(np.broadcast_arrays(x, y, z), axis=-1)


def spline(rows):
    v = np.array(rows)
    return PchipInterpolator(v[:, 0], v[:, 1:], axis=0)


def lines(points, n):
    return CubicSpline(np.linspace(0, 1, len(points)), points)(np.linspace(0, 1, n))


def profile(x, rows):
    return np.moveaxis(spline(rows)(x), -1, 0)


def cloth(style):
    if style in ("frontier", "pilot", "rider"):
        return 3
    if style in ("harbor", "noir", "regent"):
        return 2
    if style in ("relay", "polar", "signal", "rescue"):
        return 4
    if style == "diver":
        return 5
    return 0


# Cotton, denim, wool, hide, nylon, rubber, metal, skin, nail, shearling, ribbing, shirt print.
def palette(entry):
    k = entry["id"]
    c1, c2, c3 = [entry[a][1:] for a in ["primary", "secondary", "trim"]]
    leg = dict(
        harbor="283345",
        pilot="948064",
        regent="C6B899",
        relay="DBD4C5",
        festival="243352",
        diver="182D36",
        original="A29783",
        noir="4F473F",
        frontier="364D62",
    ).get(k, c2)
    return dict(
        shell=(c1, cloth(k)),
        second=(c2, {"frontier": 1, "pilot": 9, "noir": 2, "regent": 2}.get(k, cloth(k))),
        band=(c3, 6 if k in ["regent", "harbor", "diver"] else 0),
        ivory=("E8DFCB", 0),
        metal=("D2AB65" if k in ["regent", "harbor", "pilot", "diver"] else "B4BBC2", 6),
        lining=("262529", 3),
        cotton=("DFDFE1", 11),
        rib=("DDDDE0", 10),
        thread=("C1B9A6", 0),
        pants=(
            leg,
            5 if k == "diver" else 3 if k == "rider" else 2 if k in ["regent", "harbor", "noir"] else 1,
        ),
        skin=("C28C70", 7),
        nail=("D7A285", 8),
        rubber=("28292A", 5),
        chrome=("858581", 6),
        boot=("714327" if k == "frontier" else "503A30" if k in ["pilot", "noir"] else "252629", 3),
        suede=("ABA79F", 2),
        sneaker=("888C8D", 4),
        sole=("D5D2C7", 5),
        lace=("ECE7DB", 0),
        heel=("646B6C", 5),
        felt=(c1, 2),
        ink=("F1EDD8", 0),
        sherpa=("DEC698", 9),
    )


class Tailor:
    def __init__(self, entry):
        self.pal = palette(entry)
        self.style = entry["id"]
        self.parts = {}
        self.bind = "Body"
        self.tee = self.style == "original"

    def add(self, mat, v, t, uv=None, tone=1.0, flip=False):
        v = np.array(v).reshape(-1, 3)
        t = np.array(t).reshape(-1, 3)
        if flip:
            t = t[:, ::-1]
        assert np.all(np.isfinite(v))
        if self.bind in ("ShoeL", "ShoeR"):
            assert np.all(v[:, 0] * (-1 if self.bind == "ShoeL" else 1) > 0.01), (
                "Foot crosses the mirror plane"
            )
        if uv is None:
            uv = np.column_stack((v[:, 0] + v[:, 2], -v[:, 1]))
        col, kind = self.pal[mat] if isinstance(mat, str) else mat
        if isinstance(col, str):
            col = np.frombuffer(bytes.fromhex(col), np.uint8) / 255.0
        tint = np.empty((len(v), 4))
        tint[:, :3] = np.array(col) * np.array(tone).reshape(-1, 1)
        tint[:, 3] = 1.0
        self.parts.setdefault(self.bind, []).append((v, t, np.asarray(uv).reshape(-1, 2), tint, kind))

    def grid(self, mat, v, shade=1.0, flip=False, uv=None):
        m, n = v.shape[:2]
        i = (np.arange(m - 1)[:, None] * n + np.arange(n - 1)).ravel()
        f = i[:, None] + np.array([0, n, 1, 1, n, n + 1])
        if uv is None:
            u = np.cumsum(np.linalg.norm(np.diff(v, axis=1), axis=-1).mean(axis=0))
            w = np.cumsum(np.linalg.norm(np.diff(v, axis=0), axis=-1).mean(axis=1))
            uv = np.stack(np.meshgrid(np.r_[0, u], -np.r_[0, w]), axis=-1)
        self.add(mat, v, f, uv, shade, flip)

    def pipe(self, mat, points, r=0.0016, n=6, shade=1.0):
        points = np.asarray(points)
        direction = unit(np.gradient(points, axis=0))
        starter = np.eye(3)[np.argmin(np.max(abs(direction), axis=0))]
        u = unit(np.cross(direction, starter))
        z = np.cross(u, direction)
        a = np.linspace(0, tau, n + 1)[None, :, None]
        v = points[:, None, :] + np.asarray(r).reshape(-1, 1, 1) * (
            u[:, None, :] * cos(a) + z[:, None, :] * sin(a)
        )
        self.grid(mat, v, shade)

    def seam(self, mat, line, r=0.0013, fade=0.84):
        self.pipe(mat, line, r, 5, fade)

    def finalize(self, path, rays):
        # Bake hats separately in socket coordinates. Avoid self-shadowing
        # arms against the torso in bind pose (hanging vertically).
        buckets = {}
        for k in self.parts:
            name = (
                "Headwear"
                if k == "Headwear"
                else ("Sleeved" + k[-1] if k.startswith(("Sleeve", "Arm", "Hand", "Digit")) else "Foundation")
            )
            buckets.setdefault(name, []).append(k)
        groups = {}
        for label, keys in buckets.items():
            count = 0
            vs = []
            ts = []
            uvs = []
            tints = []
            channels = []
            ids = []
            ws = []
            for group in keys:
                for v, t, uv, tint, kind in self.parts[group]:
                    vs.append(v)
                    ts.append(t + count)
                    uvs.append(uv)
                    tints.append(tint)
                    channels.append(np.full(len(v), kind))
                    count += len(v)
                if label != "Headwear":
                    idx, wt = skin(group, np.vstack(vs[-len(self.parts[group]) :]))
                    ids.append(idx)
                    ws.append(wt)
            v = np.vstack(vs)
            t = np.vstack(ts)
            # Weld the normals at UV seams; leave disconnected details intact.
            f = np.cross(v[t[:, 1]] - v[t[:, 0]], v[t[:, 2]] - v[t[:, 0]])
            keep = np.linalg.norm(f, axis=1) > 1.0e-12
            t = t[keep]
            f = f[keep]
            _, inv = np.unique(np.round(v * 1000000).astype(int), axis=0, return_inverse=True)
            inv = inv.ravel()
            n = np.zeros((len(v), 3))
            for i in range(3):
                np.add.at(n, inv[t[:, i]], f)
            n = unit(n[inv])
            n[(n * n).sum(axis=-1) < 0.1] = [0.0, 1.0, 0.0]
            occ = bake(v, n, t, rays) if rays else np.ones(count)
            chan = np.column_stack((np.concatenate(channels), occ))
            groups[label] = (
                v,
                n,
                np.vstack(uvs),
                np.vstack(tints),
                chan,
                t,
                (np.vstack(ids), np.vstack(ws)) if ids else None,
            )
        save(path, groups)
        print(
            self.style,
            "faces",
            sum(len(b[5]) for b in groups.values()),
            "bytes",
            path.stat().st_size,
            flush=True,
        )


def tshirt(g):
    # The front is slightly longer through the abdomen. Compression radiates
    # from the armholes; on the back the weight falls from the shoulder blades.
    k = g.style
    tee = g.tee
    hem, ease = (1.179, 0.004) if tee else CUTS[k][:2]
    width = 0.30 + ease
    fit = k in ("relay", "diver", "rider")
    rows = [
        (hem, width * 1.018, 0.208 + ease * 0.43, -0.001),
        (hem + 0.029, width * 1.009, 0.203 + ease * 0.43, 0.0),
        (1.402, width * 0.964, 0.186 + ease * 0.47, 0.007),
        (1.506, width * 0.95, 0.180 + ease * 0.50, 0.003),
        (1.703, width * 0.989, 0.197 + ease * 0.59, 0),
        (1.814, width * 1.034, 0.207 + ease * 0.6, 0.002),
        (1.916, width * 1.045, 0.189 + ease * 0.45, -0.005),
        (1.965, width * 0.976, 0.159 + ease * 0.42, -0.017),
        (2.004, 0.245 + ease * 0.45, 0.134, -0.022),
        (2.038, 0.169, 0.111, -0.033),
        (2.053, 0.106, 0.089, -0.040),
    ]
    body = spline(rows)

    def shape(y, a, push=0):
        h = np.clip(y, hem, 2.053)
        w, d, z = np.moveaxis(body(h), -1, 0)
        front = sin(a)
        c = cos(a)
        x = w * sp(c, 0.90)
        dip = S(1.936, 2.053, y)
        height = y - dip * (0.006 + 0.031 * front + 0.008 * np.maximum(front, 0) ** 3)
        height -= S(hem + 0.13, hem, y) * (0.003 * sin(14 * x + front) + 0.006 * front + 0.003 * c)
        if k == "polar":
            push = push + 0.021 * np.sqrt(abs(sin((h - 1.235) * pi / 0.106)))
        return xyz(x + push * c, height, z + d * sp(front, 0.906) + push * front)

    def press(v):
        x, y, z = v.T
        a = np.arctan2(z / 0.192, x / 0.305)
        front = S(-0.04, 0.08, z)
        m = abs(x)
        # Hanging flutes and paired stress folds; different phases on the back.
        folds = (
            0.0039 * sin(11 * a + y * 3.6)
            + 0.0029 * sin(17 * a - y * 4 + 2 * sin(4 * a))
            + 0.0015 * sin(28 * a + y * 6)
        ) * S(0.08, 0.28, m)
        folds += 0.0058 * sin(39 * x + sin(y * 6 + x * 5)) * (0.3 + 0.7 * (1 - front)) * G(y - 1.63, 0.38)
        for b, slope, mag, thick, xc, extent in [
            (1.305, 0.32, 0.006, 0.026, -0.1, 0.16),
            (1.356, -0.43, 0.008, 0.019, 0.183, 0.128),
            (1.398, -0.32, 0.006, 0.025, 0.18, 0.098),
            (1.505, 0.74, 0.005, 0.021, -0.227, 0.087),
            (1.6, -0.65, 0.005, 0.024, 0.24, 0.106),
            (1.70, 0.91, 0.008, 0.024, 0.218, 0.087),
            (1.65, -0.99, 0.008, 0.022, -0.228, 0.085),
            (1.75, -1.3, 0.004, 0.015, -0.197, 0.062),
            (1.25, -0.17, 0.007, 0.020, 0.02, 0.176),
        ]:
            d = y - b - slope * (x - xc) - 0.081 * (1 - front) + 0.009 * sin(23 * x + 3 * y)
            folds += mag * (G(d, thick) - 0.68 * G(d - thick * 1.26, thick * 0.64)) * G(x - xc, extent)
        folds += 0.0024 * sin(75 * y + 28 * x + sin(20 * x)) * S(0.08, 0.26, m) * G(y - 1.44, 0.18)
        folds *= 0.74 * S(2.02, 1.89, y) * S(hem - 0.035, hem + 0.016, y) * (0.46 if fit else 1.0)
        if k == "polar":
            folds *= 0.5
        x += folds * cos(a)
        z += folds * sin(a)
        return v

    g.press = press
    g.shape = shape
    g.rows = rows
    yy = np.unique(np.r_[np.linspace(hem, 2.053, 104), hem + 0.004, hem + 0.023, hem + 0.026, hem + 0.029])[
        :, None
    ]
    a = np.linspace(-pi, pi, 113)[None, :]
    v = shape(yy, a, 0.0027 * G(yy - hem - 0.026, 0.003))
    u = np.stack([np.broadcast_to(a * 0.254, v.shape[:-1]), -v[:, :, 1]], axis=2)
    g.grid("cotton" if tee else "shell", press(v.reshape(-1, 3)).reshape(v.shape), uv=u)

    def pipe(y, r, shade):
        g.pipe("rib" if tee else "shell", press(shape(y, a[0], 0.001)), r, 5, shade)

    pipe(hem + 0.003, 0.0028, 0.95)
    for rise in [0.020, 0.025]:
        pipe(hem + rise, 0.00094, 0.90)
    # Side seams and rolled neckline.
    for angle in [0, pi]:
        g.pipe(
            "rib" if tee else "shell", press(shape(np.linspace(hem, 1.96, 81), angle, 0.001)), 0.0018, 6, 0.80
        )
    ring = shape(
        np.array([2.041, 2.043, 2.047, 2.052, 2.053])[:, None],
        a,
        np.array([0.0005, 0.0018, 0.0028, 0.003, 0.001])[:, None],
    )
    ring[-1, :, 1] += 0.004
    ring = np.concatenate(
        (
            ring,
            ring[[-1]] * np.array([0.79, 1.0, 0.78]) + [0, -0.003, -0.008],
            ring[[-1]] * np.array([0.70, 1.0, 0.68]) + [0, -0.045, -0.014],
        )
    )
    g.grid("rib" if tee else "shell", ring)
    pipe(2.040, 0.0011, 0.93)


def hands(g, side, s):
    # One continuous surface from the deltoid to the metacarpals. Rotate
    # the radial bulge to the thumb side and hollow the inside of the wrist.
    g.bind = "Arm" + side
    stop = 1.79 if g.style in ("ronin", "festival", "original") else 1.298
    h = np.linspace(1.122, stop, 91 if stop > 1.65 else 37)[:, None]
    a = np.linspace(-pi, pi, 49)[None, :]
    c = cos(a)
    q = sin(a)
    w, d, z, offset = profile(
        h,
        [
            (1.122, 0.003, 0.029, 0.003, 0),
            (1.135, 0.019, 0.046, 0.002, 0.002),
            (1.154, 0.026, 0.056, 0.001, 0.001),
            (1.186, 0.032, 0.053, 0.004, -0.001),
            (1.224, 0.037, 0.041, 0.001, 0),
            (1.26, 0.038, 0.042, 0, 0.001),
            (1.300, 0.039, 0.044, -0.001, 0),
            (1.389, 0.050, 0.057, 0.003, 0.001),
            (1.487, 0.066, 0.070, 0.006, 0.004),
            (1.536, 0.063, 0.069, 0, 0.001),
            (1.585, 0.057, 0.061, -0.007, 0.0),
            (1.648, 0.067, 0.073, 0.001, -0.003),
            (1.776, 0.083, 0.096, 0.001, -0.004),
            (1.917, 0.067, 0.074, 0, 0),
            (1.928, 0.024, 0.039, 0, 0),
        ],
    )
    thumb = 0.012 * G(h - 1.186, 0.029) * G(q - 0.81, 0.37)
    bump = 0.0035 * G(h - 1.258, 0.013) * G(q + 0.86, 0.23) + 0.003 * G(h - 1.54, 0.019) * G(c - 0.72, 0.21)
    bump += 0.0016 * cos(q * 14.0 + h * 6.0) * G(h - 1.207, 0.065) * S(0.24, 0.9, c)
    bump += 0.0019 * sin(4 * a + 9 * h) * G(h - 1.405, 0.101)
    bump -= 0.0028 * G(h - 1.582 - 0.012 * c, 0.009) * S(0.24, 0.92, q)
    x = 0.269 + offset + c * (w + bump) - thumb * 0.58
    if stop > 1.65:
        # Taper underneath the sleeve facing, including overhead poses.
        tuck = 1.0 - 0.56 * S(1.691, 1.79, h)
        x = 0.269 + (x - 0.269) * tuck
        d *= tuck
    if stop < 1.4:
        x = 0.269 + (x - 0.269) * (1.0 - 0.36 * S(1.236, stop, h))
        d = d * (1.0 - 0.36 * S(1.236, stop, h))
    tint = (
        0.98 + 0.035 * sin(h * 19 + q) + 0.04 * c - 0.064 * G(h - 1.575, 0.044) - 0.04 * G(h - 1.248, 0.018)
    )
    g.grid("skin", xyz(s * x, h, -0.002 + z + (d + bump + thumb) * q), tint, s < 0)
    # Tapered individual digits with their own root, middle and tip weights.
    for i in range(5):
        thumb = i == 4
        g.bind = "Digit" + str(i) + side
        length = [0.078, 0.094, 0.101, 0.093, 0.092][i]
        width = [0.0116, 0.0129, 0.0133, 0.0123, 0.0161][i]
        z0 = [-0.038, -0.012, 0.014, 0.039, 0.061][i]
        origin = 1.241 - (0.042 if thumb else 0.096)

        def digit(t, a, nail=0):
            radius = np.interp(
                t,
                [-0.38, -0.1, 0.13, 0.32, 0.444, 0.62, 0.729, 0.844, 0.905, 0.97, 1.0],
                [1.23, 1.12, 1.0, 0.92, 1.01, 0.878, 0.899, 0.819, 0.78, 0.57, 0.075],
            )
            r = width * radius
            z = z0 * (1.0 + t * 0.122)
            offset = 0.010 - 0.005 * t
            if thumb:
                z = 0.043 + 0.030 * sin((t + 0.12) * 1.42)
                offset = -0.003 - 0.018 * t
            yy = origin - length * t
            return xyz(s * (0.269 + offset + (r + nail) * cos(a)), yy, z - 0.002 + (r * 0.95 + nail) * sin(a))

        t = np.linspace(-0.34, 1.0, 28)[:, None]
        a = np.linspace(0, tau, 17)[None, :]
        tone = 1.0 - 0.08 * G(t - 0.442, 0.042) - 0.065 * G(t - 0.732, 0.04)
        g.grid("skin", digit(t, a), np.broadcast_to(tone, (28, 17)), s > 0)
        v = np.linspace(0.765, 0.948, 9)[:, None]
        angle = np.linspace(-0.786, 0.786, 11)[None, :] * (1 - 0.25 * ((v - 0.857) / 0.097) ** 4)
        if thumb:
            angle += 0.81
        g.grid("nail", digit(v, angle, 0.00097), flip=s > 0)


def sleeves(g, side, s):
    k = g.style
    g.bind = "Sleeve" + side
    short = k in ["ronin", "festival", "original"]
    mat = "second" if k == "frontier" else "shell"
    width, cuff = (0.121, 0.061) if g.tee else CUTS[k][2:4]
    if short:
        width = min(0.167, width)
    bottom = 1.626 if g.tee else 1.546 if short else 1.234
    elbow = max(0.083, width * 0.855)
    rows = [
        (1.23, cuff * 0.742, cuff * 0.819),
        (1.256, cuff * 0.87, cuff * 0.92),
        (1.310, cuff * 0.89, cuff * 0.966),
        (1.338, cuff * 1.02, cuff * 1.10),
        (1.419, cuff * 1.10, cuff * 1.14),
        (1.52, elbow, elbow * 1.07),
        (1.586, elbow * 1.036, elbow * 1.126),
        (1.68, width * 0.962, width),
        (1.802, max(0.106, width * 0.96), max(0.113, width * 1.04)),
        (1.895, max(0.109, width * 0.91), max(0.121, width)),
        (1.936, 0.108, 0.116),
        (1.982, 0.078, 0.090),
        (2.014, 0.048, 0.065),
        (2.030, 0.001, 0.001),
    ]
    shape = spline(rows)
    a = np.linspace(-pi, pi, 65)[None, :]

    def shell(h, a, d=0):
        w, r = np.moveaxis(shape(h), -1, 0)
        if short:
            w += S(1.786, 1.557, h) * width * 0.13
            r += S(1.75, 1.58, h) * width * 0.036
        q = sin(a)
        c = cos(a)
        vol = S(1.992, 1.89, h)
        fold = 0.0032 * sin(7 * a + h * 6) + 0.002 * sin(12 * a - 9 * h + s)
        fold += 0.0054 * G(h - 1.89, 0.118) * sin(37 * h - 2.6 * s * q + 0.8 * c)
        if not short:
            for height, tilt, fat in [
                (1.354, 0.027, 0.004),
                (1.398, -0.045, 0.003),
                (1.526, -0.066, 0.006),
                (1.578, 0.028, 0.008),
                (1.626, -0.046, 0.007),
                (1.73, 0.034, 0.004),
            ]:
                dz = h - height - tilt * c + 0.013 * q * s
                fold += fat * (G(dz, 0.022) - 0.81 * G(dz + 0.021, 0.013)) * (0.83 + 0.30 * q)
        if k == "polar":
            fold += 0.013 * abs(sin((h - 1.305) * pi / 0.081)) ** 0.5
        fold *= vol * S(bottom, bottom + 0.045, h)
        tilt = S(1.80, 2.025, h)
        radial = 0.269 - 0.045 * tilt + 0.012 * G(h - 1.681, 0.149)
        y = (
            h
            - (0.013 + 0.017 * c) * tilt
            - 0.018 * S(1.951, 2.03, h)
            + 0.022 * c * S(bottom + 0.148, bottom, h) * float(short)
        )
        return xyz(s * (radial + (w + d + fold) * c), y, -0.002 + (r + d + fold) * q)

    def loop(y, d=0.001, r=0.0015, tone=0.76, m=mat):
        g.pipe(m, shell(y, a[0], d), r, 6, tone)

    def band(y1, y2, m, depth=0.004):
        span = np.linspace(y1, y2, 10)[:, None]
        g.grid(m, shell(span, a, depth), flip=s < 0)
        for yy in (y1, y2):
            loop(yy, depth, 0.002, 0.86, m)

    span = np.linspace(bottom, 2.03, 59 if short else 91)[:, None]
    v = shell(span, a)
    v = np.vstack((shell(span[:1] + 0.006, a, -0.018), shell(span[:1] - 0.002, a, -0.006), v))
    g.grid(mat, v, flip=s < 0)
    if short:
        facing = shell(np.linspace(bottom + 0.005, bottom + 0.080, 9)[:, None], a, -0.009)
        facing[-1] = facing[-1] * [0.58, 1, 0.58] + np.array([s * 0.117, 0.0, 0.0])
        g.grid(mat, facing, 0.62, flip=s > 0)
    if k in ("polar", "rider", "festival", "ronin", "pilot"):
        band(bottom, bottom + (0.031 if short else 0.074), "second")
    else:
        loop(bottom + 0.006, 0.001, 0.0014, 0.94)
    loop(bottom + 0.028, 0.001, 0.00097, 0.90)
    for angle in [2.52, -1.76]:
        g.seam(mat, shell(np.linspace(bottom + 0.029, 1.952, 54), angle, 0.001))
    a0 = np.linspace(-pi, pi, 95)
    g.pipe(mat, shell(1.825 + 0.103 * cos(a0), a0, 0.0006), 0.0013, 7, 0.91)
    if k in (
        "regent",
        "harbor",
        "rescue",
        "relay",
        "noir",
        "frontier",
        "festival",
        "ronin",
        "rider",
        "pilot",
    ):
        for j in range(2 if k in ("regent", "harbor", "rescue") else 1):
            h = bottom + (0.037 if short else 0.09) + j * 0.034
            band(h, h + (0.008 if short else 0.018), "band" if k != "noir" else "second")
    if short and k != "original":
        for j in range(3):
            h = 1.315 + 0.054 * j
            g.grid(
                "lining",
                xyz(
                    s * (0.269 + (0.054 + j * 0.008) * cos(a)),
                    np.linspace(h, h + 0.021, 5)[:, None],
                    (0.060 + j * 0.008) * sin(a),
                ),
                flip=s < 0,
            )
    if not short and k not in ("diver", "polar"):
        path = np.linspace(1.248, 1.307, 17)
        g.pipe(mat, shell(path, -0.13, 0.004), 0.002, 6, 0.71)
        q = np.linspace(0, tau, 23)
        g.pipe("metal", shell(1.273 + 0.0064 * sin(q), 0.122 + 0.089 * cos(q), 0.008), 0.0025, 7)
    if k in ("rescue", "signal", "rider", "diver", "relay", "regent", "pilot", "harbor", "noir", "frontier"):
        if k in ("rescue", "rider", "diver", "signal"):
            for j in range(4):
                b = np.linspace(-1.07, 1.03, 22)[None, :]
                y = np.linspace(1.473 + j * 0.041, 1.512 + j * 0.041, 8)[:, None]
                g.grid(
                    "lining", shell(y, b, 0.006 + 0.008 * sin((y - y[0]) / 0.039 * pi) * cos(b)), flip=s < 0
                )
        a1 = np.linspace(-0.893, 0.88, 22)[None, :]
        y = np.linspace(1.817, 1.981, 20)[:, None] + 0.028 * cos(a1 * 1.5)
        panel = "second" if k in ("relay", "rider", "signal", "rescue") else mat
        g.grid(panel, shell(y, a1, 0.005), flip=s < 0)
        g.pipe(
            "band" if k in ("regent", "relay", "harbor") else panel,
            shell(y[0], a1[0], 0.006),
            0.0022,
            7,
            0.83,
        )
        if k == "regent":
            for angle in np.linspace(-0.72, 0.72, 14):
                g.pipe("band", shell(np.linspace(1.732, 1.845, 12), angle, 0.008), 0.0034, 7)
    hands(g, side, s)


def trousers(g, side, s):
    g.bind = "Leg" + side
    k = g.style
    narrow = k in ("diver", "rider", "relay")
    formal = k in ("harbor", "noir", "regent")
    wide = k in ("festival", "ronin")
    cargo = k in ("original", "pilot", "polar", "rescue", "signal", "diver")
    tall = k in ("frontier", "rescue", "diver", "rider", "polar")
    calf = 0.113 if not narrow else 0.089
    foot = 0.102 if not narrow else 0.082
    if wide:
        calf = 0.139
    if tall or wide:
        foot = 0.076
    w = 0.134 if narrow else 0.147 if wide else 0.14
    ky = 0.103 if narrow else 0.137 if wide else 0.114
    data = spline(
        [
            (0.114, foot * 0.9, foot * 0.95, 0.015),
            (0.152, foot, foot, 0.013),
            (0.188, foot * 0.97, foot * 1.03, 0.005),
            (0.218, foot * 1.093, foot * 1.10, 0.009),
            (0.305, foot * 1.04, foot * 1.14, -0.005),
            (0.414, calf, calf * 1.14, -0.016),
            (0.514, calf * 1.025, calf * 1.13, -0.012),
            (0.632, ky, ky * 1.043, 0.001),
            (0.705, ky, ky * 1.116, 0.010),
            (0.816, ky * 1.077, ky * 1.16, 0.008),
            (0.97, w * 0.979, w * 0.954, -0.001),
            (1.08, w, w * 1.03, -0.006),
            (1.203, w, w * 1.054, -0.012),
            (1.373, w * 0.93, w, -0.014),
        ]
    )

    def surface(y, a, lift=0.0):
        c = cos(a)
        q = sin(a)
        width, depth, off = np.moveaxis(data(y), -1, 0)
        dx = sp(c, 0.905)
        dz = sp(q, 0.925)
        fold = 0.0026 * sin(7 * a + 4 * y) + 0.0014 * sin(13 * a - 6 * y + s)
        for height, grade, amp, scale in [
            (0.195, -0.016, 0.009, 0.011),
            (0.234, 0.028, 0.012, 0.016),
            (0.26, 0.017, 0.009, 0.023),
            (0.321, 0.061, 0.006, 0.016),
            (0.403, -0.10, 0.005, 0.019),
            (0.563, 0.09, 0.007, 0.023),
            (0.627, -0.041, 0.012, 0.017),
            (0.654, 0.028, 0.008, 0.013),
            (0.726, -0.082, 0.009, 0.022),
            (0.80, 0.086, 0.005, 0.021),
            (0.958, -0.112, 0.006, 0.014),
            (1.067, 0.081, 0.008, 0.017),
            (1.107, 0.052, 0.006, 0.016),
        ]:
            dist = y - height - grade * (c + 0.38 * s * q) - 0.024 * q - 0.008 * sin(4 * a + height * 7) * s
            fold += (
                amp
                * (G(dist, scale) - 0.67 * G(dist + scale * 1.20, scale * 0.78))
                * (0.77 + 0.26 * sin(2 * a + height * 16 + s))
            )
        if formal or narrow:
            fold *= 0.57
        if formal:
            fold += 0.006 * G(c, 0.09)
        if wide:
            fold += 0.006 * cos(10 * a) * G(y - 0.849, 0.4)
        fold *= 0.84 * S(0.15, 0.196, y) * S(1.165, 1.09, y)
        join = S(1.008, 1.203, y)
        # Merge both inseams progressively into the seat. The front and
        # rear crotch vertices meet on the median plane above the fork.
        x = 0.145 + (width + fold) * dx - 0.007 * G(y - 1.069, 0.085)
        z = off + (depth + fold) * dz
        cut = S(1.012, 1.11, y) * S(1.305, 1.09, y)
        x -= cut * 0.010 * S(-0.67, -1, c)
        x = np.maximum(x, 0.0)
        x *= 1.0 - S(1.049, 1.102, y) * S(-0.83, -1, c)
        x = x * (1 - join) + join * ((0.272 - 0.046 * S(1.19, 1.36, y)) * sp(cos(a * 0.5), 0.87))
        z = z * (1 - join) + join * (-0.008 + (0.150 - 0.022 * S(1.218, 1.355, y)) * sp(sin(a * 0.5), 0.83))
        if tall:
            high = 0.414 if k == "frontier" else 0.32
            ease = S(high + 0.066, high - 0.008, y)
            x = x * (1 - ease) + (0.151 + 0.064 * c) * ease
            z = z * (1 - ease) + (0.064 * q) * ease
        # Let the pressed cuff dip slightly towards the instep.
        y = y + 0.012 * sin(2 * a + s) * G(y - 0.232, 0.064) - 0.020 * q * G(y - 0.155, 0.064)
        return xyz(s * (x + lift * cos(a * (1 - 0.5 * join))), y, z + lift * sin(a * (1 - 0.5 * join)))

    bottom = 0.147 if not tall else (0.34 if k == "frontier" else 0.263)
    a = np.linspace(-pi, pi, 73)[None, :]
    y = np.unique(np.r_[np.linspace(bottom, 1.36, 145), bottom + 0.004, bottom + 0.024, bottom + 0.027])[
        :, None
    ]
    v = surface(y, a)
    g.grid("pants", v, flip=s < 0)
    for th in [0.012, -0.025]:
        g.seam("pants", surface(y[:, 0], th, 0.001), 0.0016, 0.78)
    for h in [bottom, bottom + 0.023]:
        g.seam("pants", surface(h, a[0], 0.001), 0.002, 0.89)
    if k in ("regent", "relay", "festival", "rider", "signal", "ronin"):
        g.grid("band", surface(y, np.linspace(-0.063, 0.063, 5)[None, :], 0.003), flip=s < 0)
    if not narrow:
        # Rear patch pocket and a folded welt at the hip.
        u = np.linspace(-2.32, -0.98, 25)[None, :]
        yy = np.linspace(1.046, 1.19, 20)[:, None] + 0.016 * abs(u + 1.65) ** 2
        pocket = surface(yy, u, 0.004)
        g.grid("pants", pocket, flip=s < 0)
        for line in [pocket[0], pocket[-1], pocket[:, 0], pocket[:, -1]]:
            g.seam("pants", line)
        g.seam("pants", surface(np.linspace(1.04, 1.22, 28), np.linspace(0.235, 1.08, 28), 0.003), 0.003)
    if cargo:
        # Bellow pocket, piping, double topstitch and a second overlapping flap.
        u = np.linspace(-1.16, 1.224, 40)[None, :]
        for i in range(2):
            t = np.linspace(0, 1, 11 if i else 27)[:, None]
            y = (
                0.764 + t * 0.235 + 0.024 * abs(u * 0.81) ** 6 * (1 - t)
                if not i
                else 0.947 + 0.066 * t + 0.008 * abs(u)
            )
            offset = (0.021 + i * 0.012) * (0.41 + 0.59 * np.maximum(0, cos((u - 0.03) * 1.314)) ** 0.3)
            offset = offset * (0.46 + 0.54 * S(0, 0.08, t) * S(1, 0.88, t))
            patch = surface(y, u, offset * 0.75)
            g.grid("pants", patch, flip=s < 0)
            for line in [patch[0], patch[-1], patch[:, 0], patch[:, -1], patch[1]]:
                g.seam("pants", line, 0.0015, 0.88)
            if i:
                g.seam("pants", patch[2], 0.001, 0.96)
    if k in ("rescue", "diver", "signal", "rider", "polar"):
        for i in range(3):
            y = np.linspace(0.594 + i * 0.054, 0.639 + i * 0.054, 8)[:, None]
            u = np.linspace(0.66, 2.50, 24)[None, :]
            g.grid(
                "lining",
                surface(y, u, 0.010 + 0.010 * sin(pi * (y - y.min()) / 0.045) * sin((u - 0.66) * 1.7)),
                flip=s < 0,
            )
    if k == "original" and s == 1:
        # Small stitched monogram on the cargo flap.
        for path in [
            [(0.92, 1.014), (0.97, 0.951)],
            [(0.94, 1.012), (1.19, 0.956)],
            [(1.16, 1.021), (1.19, 0.956)],
        ]:
            g.pipe(
                "ink",
                surface(
                    np.linspace(path[0][1], path[1][1], 10), np.linspace(path[0][0], path[1][0], 10), 0.022
                ),
                0.003,
                7,
            )


def footwear(g, side, s):
    g.bind = "Shoe" + side
    k = g.style
    runner = k in ("original", "relay", "signal")
    cowboy = k == "frontier"
    tall = k in ("frontier", "diver", "rescue", "polar", "rider")
    boot = "sneaker" if runner else "boot"
    mid = "sole" if runner else "rubber"
    height = 0.418 if cowboy else 0.32 if tall else 0.183
    a = np.linspace(-pi, pi, 65)[None, :]

    def shape(h, a, depth=0):
        dx, dz, z = profile(
            h,
            [
                (0.002, 0.092, 0.183, 0.071),
                (0.014, 0.101, 0.204, 0.072),
                (0.041, 0.102, 0.20, 0.072),
                (0.059, 0.100, 0.195, 0.071),
                (0.084, 0.098, 0.184, 0.064),
                (0.096, 0.097, 0.172, 0.054),
                (0.113, 0.093, 0.146, 0.027),
                (0.148, 0.087, 0.120, 0.009),
                (0.184, 0.079, 0.101, 0.002),
                (0.242, 0.093, 0.108, 0),
                (0.322, 0.103, 0.118, -0.003),
                (0.431, 0.119, 0.126, -0.008),
            ],
        )
        q = sin(a)
        c = cos(a)
        w = dx * (1 + 0.073 * q - 0.105 * G(q - 0.03, 0.35) * S(0.15, 0.083, h)) + depth
        x = w * sp(c, 0.84) - 0.009 * S(0.73, 1.0, q) * S(0.153, 0.092, h)
        y = h + S(0.15, 0.032, h) * (
            0.024 * S(0.69, 1.0, q) + 0.009 * S(-0.87, -1, q) + 0.010 * G(q + 0.074, 0.287)
        )
        if cowboy:
            y += 0.026 * cos(2 * a) * S(0.36, 0.418, h)
        return xyz(s * (0.151 + x), y, z + (dz + depth) * sp(q, 0.88))

    def rim(h, m, r, depth):
        g.pipe(m, shape(h, a[0], depth), r, 6)

    def band(lo, hi, mat, lift):
        g.grid(mat, shape(np.linspace(lo, hi, 7)[:, None], a, lift), flip=s < 0)

    # Curved toe spring, cupsole, folded welt and segmented tread.
    g.grid(
        "rubber",
        np.vstack((xyz(s * 0.151, 0.009, a * 0 + 0.077), shape(np.linspace(0.004, 0.023, 7)[:, None], a))),
        flip=s < 0,
    )
    band(0.021, 0.061, mid, 0.001)
    rim(0.022, "rubber", 0.003, 0.001)
    rim(0.05, mid, 0.002, 0.001)
    rim(0.061, mid, 0.003, 0.004)
    for z in np.linspace(-0.089, 0.221, 13):
        xs = np.linspace(-1, 1, 9)
        half = 0.079 * np.sqrt(max(0.2, 1.0 - ((z - 0.07) / 0.202) ** 2))
        g.pipe(
            "rubber",
            xyz(s * 0.151 + xs * half, 0.006 + 0.011 * G(z - 0.055, 0.053), z + 0.014 * abs(xs)),
            0.006,
            6,
        )
    y = np.linspace(0.06, height, 43)[:, None]
    g.grid(boot, shape(y, a), flip=s < 0)
    # Tongue, side quarter overlays, counter and vamp seams.
    for lo, hi, h1, h2 in [
        (-2.93, -0.25, 0.06, 0.143),
        (0.714, 2.446, 0.057, 0.093),
        (-0.54, 0.61, 0.061, 0.129),
        (2.53, 3.67, 0.061, 0.129),
    ]:
        u = np.linspace(lo, hi, 39)[None, :]
        t = np.linspace(0, 1, 10)[:, None]
        v = shape(h1 + (h2 - h1) * t + 0.012 * sin((u - lo) * pi / (hi - lo)) * t, u, 0.0038)
        mat = "suede" if runner else boot
        g.grid(mat, v, flip=s < 0)
        g.seam(mat, v[-1], 0.0018, 0.77)
        g.seam(mat, v[-3], 0.001, 0.96)
    if runner:
        for offset in [0.0, pi]:
            for pts in [
                [(-0.29, 0.073), (-0.081, 0.125)],
                [(-0.081, 0.125), (0.189, 0.078)],
                [(0.189, 0.078), (0.37, 0.133)],
            ]:
                q = np.linspace(*[a[0] for a in pts], 10) + offset
                y = np.linspace(*[a[1] for a in pts], 10)
                for thickness, m in [(0.009, "heel"), (0.0057, "sole")]:
                    g.pipe(m, shape(y, q, 0.009 + (0.004 if m == "sole" else 0)), thickness, 7)
        g.grid(
            "heel",
            shape(np.linspace(0.031, 0.045, 6)[:, None], np.linspace(-2.97, -0.24, 29)[None, :], 0.004),
            flip=s < 0,
        )
    if runner:
        # Bound lace knot and asymmetric loops over the tongue.
        for j in [-1, 1]:
            path = np.array(
                [
                    [0, 0.165, 0.075],
                    [0.024 * j, 0.173, 0.087],
                    [0.053 * j, 0.169, 0.093],
                    [0.062 * j, 0.163, 0.081],
                    [0.042 * j, 0.165, 0.077],
                    [0.021 * j, 0.170, 0.073],
                    [0.001 * j, 0.167, 0.074],
                ]
            )
            path[:, 2] += 0.029
            g.pipe("lace", lines(path, 34) + [s * 0.151, 0, 0], 0.0029, 8)
            path = np.array(
                [
                    [0.0, 0.172, 0.112],
                    [0.022 * j, 0.159, 0.125],
                    [0.044 * j, 0.139, 0.152],
                    [0.058 * j, 0.115, 0.169],
                ]
            )
            g.pipe("lace", lines(path, 17) + [s * 0.151, 0, 0], 0.0027, 7)
    if tall:
        band(height - 0.04, height, boot, 0.004)
        for h in [height - 0.04, height]:
            rim(h, "boot", 0.003, 0.006)
        if cowboy:
            for j in [-1, 1]:
                x = np.linspace(0, 1, 32)
                for offset in [0, 0.016]:
                    g.pipe(
                        "thread",
                        shape(
                            height - 0.083 - 0.079 * x + offset, pi / 2 + j * (x + 0.19 * sin(5 * x)), 0.002
                        ),
                        0.0018,
                        6,
                    )
        else:
            for level in [0.192, 0.246]:
                band(level, level + 0.027, "lining", 0.007)
                g.pipe("chrome", shape(level + 0.013, np.linspace(-0.15, 0.16, 10), 0.012), 0.0065, 7)
    if not cowboy:
        u = np.linspace(1.13, 2.013, 17)[None, :]
        g.grid(boot, shape(np.linspace(0.09, 0.173, 16)[:, None], u, 0.005), flip=s < 0)
        for sign in [-1, 1]:
            g.seam(boot, shape(np.linspace(0.091, 0.159, 20), pi / 2 + 0.52 * sign, 0.005), 0.0036)
            for j in range(5):
                u = np.linspace(0, 1, 17)
                h = 0.090 + j * 0.012 + u * 0.011
                angle = pi / 2 + sign * (0.493 - u * 0.986)
                g.pipe(
                    "lace" if runner else "lining",
                    shape(h, angle, 0.01 + 0.003 * sin(pi * u) + 0.0016 * sign),
                    0.0031,
                    7,
                )
                q = np.linspace(0, tau, 13)
                g.pipe("chrome", shape(h[0] + 0.004 * sin(q), angle[0] + 0.043 * cos(q), 0.008), 0.0013, 5)


class Accessories(Garment):
    """Adapt the character's signature motifs to the reconstructed cuts."""

    def __init__(self, g):
        self.g = Pattern()
        self.rows = g.rows
        self.style = g.style
        self.block = g

    def surface(self, x, y, face=1, lift=0.009):
        w, d, z = [np.interp(y, np.array(self.rows)[:, 0], np.array(self.rows)[:, j]) for j in [1, 2, 3]]
        a = np.arccos(sp(np.clip(x / w, -0.999, 0.999), 1 / 0.90)) * face
        return tuple(self.block.shape(np.array(y), a, lift * 0.65))

    def panel(self, mat, rows, face=1, lift=0.012, edge=None):
        rows = [(h, min(left, r), max(left, r)) for h, left, r in rows]
        # Shape raised panels upon the drafted block with a turned edge.
        rows = np.array(rows)
        v = np.linspace(0, len(rows) - 1, 11 * (len(rows) - 1) + 1)
        h, left, r = [np.interp(v, np.arange(len(rows)), row)[:, None] for row in rows.T]
        u = np.linspace(0.0, 1.0, 25)[None, :]
        w = np.interp(h, np.array(self.rows)[:, 0], np.array(self.rows)[:, 1])
        a = np.arccos(sp(np.clip((left + (r - left) * u) / w, -0.998, 0.998), 1 / 0.90)) * face
        raised = 0.002 + 0.65 * lift + 0.0026 * sin(pi * u) + 0.00074 * sin(17 * u + 42 * h)
        points = self.block.shape(h, a, raised)
        points = self.block.press(points.reshape(-1, 3)).reshape(points.shape)
        self.block.grid(mat, points, flip=face > 0)
        for j in [0, -1]:
            self.block.seam(edge or mat, points[:, j], 0.002 if edge else 0.0013, 0.92)
        for j in [1, -2]:
            self.block.seam(mat, points[:, j], 0.0008, 0.8)

    def tail(self, side, length, fullness, formal=False):
        s = -1 if side == "L" else 1
        g = self.block
        g.bind = "Tail" + side
        # A true skirt joining the belt line. Two separated halves let the
        # vent follow the strides, with shorter backs for the formal coat.
        t = np.linspace(0, 1, 54)[:, None]
        u = np.linspace(0, 1, 63)[None, :]
        over = self.style == "noir"
        a = (
            -pi / 2
            + 0.022 * (1 - t)
            + (pi - 0.006 - 0.14 * (1 - t) if over else 1.79 if formal else 2.16) * u
        )
        h = 1.22 - length + (0.152 * sin(pi * u) ** 2 if formal else 0.017 * sin(5 * u))
        h += 0.31 * S(0.46, 1.0, u) if formal else 0.026 * abs(cos(pi * u))
        y = h + (1.284 - h) * t
        p = (0.018 * sin(13 * a + 3 * t) + 0.009 * sin(21 * a - 2 * t)) * (1.0 - t)
        w = 0.321 + (fullness + 0.014) * (1 - t) + p
        d = 0.215 + 0.059 * (1 - t) + p
        v = xyz(s * w * sp(cos(a), 0.9), y, d * sp(sin(a), 0.95) - 0.009)
        g.grid("shell", v, flip=s < 0)
        for edge in [v[0], v[:, 0], v[:, -1]]:
            g.seam("shell", edge, 0.0025)
        g.seam("shell", v[1], 0.0011, 0.86)
        g.bind = "Body"

    def button(self, x, y, mat="metal", width=0.013, face=1):
        pos = np.array(self.surface(x, y, face, 0.041))
        self.g.ellipsoid(mat, pos, (width, width, 0.005), 18, 8)
        a = np.linspace(0, tau, 21)
        self.g.pipe(mat, xyz(width * 0.75 * cos(a), width * 0.75 * sin(a), face * 0.0038) + pos, 0.0013, 6)
        for xx in [-0.21, 0.21]:
            self.g.ellipsoid("lining", pos + [xx * width, 0, face * 0.005], (0.0015, 0.0015, 0.0008), 7, 4)

    def hem(self, y, h, mat="band", extra=0.012):
        a = np.linspace(-pi, pi, 97)[None, :]
        v = self.block.shape(np.linspace(y, y + h, 7)[:, None], a, extra * 0.81)
        self.block.grid(mat, self.block.press(v.reshape(-1, 3)).reshape(v.shape))
        for yy in (y, y + h):
            self.block.pipe(mat, self.block.press(self.block.shape(yy, a[0], extra * 0.81)), 0.0018, 6, 0.79)

    def collar(self, mat, height=0.062, flared=0):
        a = np.linspace(-pi, pi, 81)[None, :]
        t = np.linspace(0, 1, 17)[:, None]
        r = 0.142 + 0.013 * G(t, 0.21) + flared * t + 0.004 * sin(a * 8 + 2 * t)
        if self.style == "pilot":
            r += 0.005 * sin(a * 31) * sin(t * 16)
        h = 2.002 + (height + 0.059) * t - 0.026 * sin(a)
        v = xyz(r * cos(a), h, -0.032 + 1.014 * r * sin(a))
        v = np.concatenate(
            (
                v,
                v[[-1]] * [0.91, 1, 0.90] + [0, 0.003, 0],
                v[[-1]] * [0.64, 1, 0.65] + [0, -0.005, 0],
                v[[-1]] * [0.63, 1, 0.63] + [0, -0.06, 0],
            )
        )
        self.block.grid(mat, v)
        self.block.seam(mat, v[-4], 0.0026)

    def finish(self):
        k = self.style
        g = self.block
        detail(self)
        fit_headwear(self.g, k)
        for joint, group in self.g.parts.items():
            g.bind = "Tail" + joint[-1] if joint.startswith("Hip") else joint
            for mat, blocks in group.items():
                for v, n, uv, t in blocks:
                    m = mat
                    if joint == "Body":
                        # The polar channels are sewn into the base shell.
                        if k == "polar" and len(v) == 225:
                            continue
                        if k == "polar" and v[:, 2].min() > 0:
                            v[:, 2] -= 0.011
                        if k == "noir" and abs(v[:, 0]).max() > 0.34 and v[:, 1].min() > 1.75:
                            v[:, 0] *= 0.874
                            v[:, 1] -= 0.078 * S(0.156, 0.293, abs(v[:, 0])) * S(1.805, 2.005, v[:, 1])
                        v = g.press(v)
                    elif joint.startswith("Hip"):
                        sign = 1 if joint[-1] == "R" else -1
                        v += [0.151 * sign, 1.244, -0.007]
                        v[:, 2] += 0.019 * sin(v[:, 0] * 62 + v[:, 1] * 4) * S(1.29, 0.83, v[:, 1])
                    elif joint == "Headwear":
                        if k in ("frontier", "noir", "regent") and mat == "shell":
                            m = "felt"
                    # Refine the decoration using midpoint subdivision. Keep
                    # piping edges sharp, but round the hat and curved patches.
                    if (len(v) > 60 and joint == "Headwear") or (90 < len(v) < 550 and mat != "metal"):
                        edges = np.sort(np.vstack((t[:, [0, 1]], t[:, [1, 2]], t[:, [2, 0]])), axis=1)
                        e, idx = np.unique(edges, axis=0, return_inverse=True)
                        mid = (v[e[:, 0]] + v[e[:, 1]]) * 0.5
                        if joint == "Headwear":
                            mid += (
                                0.092
                                * np.sum(
                                    (v[e[:, 0]] - v[e[:, 1]]) * (n[e[:, 0]] - n[e[:, 1]]),
                                    axis=1,
                                    keepdims=True,
                                )
                                * unit(n[e[:, 0]] + n[e[:, 1]])
                            )
                        a, b, c = t.T
                        ab, bc, ca = idx.reshape(3, -1) + len(v)
                        v = np.vstack((v, mid))
                        t = np.column_stack((a, ab, ca, ab, b, bc, ca, bc, c, ab, bc, ca)).reshape(-1, 3)
                    # On the front x increases to the right. The original
                    # paper panels wind opposite to a closed lathed surface.
                    reverse = False
                    if (
                        joint == "Body"
                        and (np.all(v[:, 2] > 0) or np.all(v[:, 2] < 0))
                        and np.std(v[:, 1]) > 0.006
                    ):
                        reverse = abs(n[:, 2].mean()) > 0.28 and n[:, 2].mean() * v[:, 2].mean() < 0
                    g.add(m, v, t, flip=reverse)
        g.bind = "Body"
        if k in ("pilot", "relay", "rescue", "polar", "rider", "signal"):
            # Alternating zipper teeth and puller conform to the opening.
            for i in range(63):
                y = 1.36 + 0.0098 * i
                x = (
                    -0.112 + 0.413 * (y - 1.36)
                    if k == "rider"
                    else -0.01
                    if k == "pilot"
                    else 0.014
                    if k == "polar"
                    else 0.0
                )
                x += 0.003 * (-1) ** i
                pt = g.press(np.array([self.surface(x, y, 1, 0.037)]))[0]
                g.pipe("metal", pt + np.array([[-0.004, 0, 0], [0.004, 0, 0.001]]), 0.0019, 5)
            g.pipe(
                "metal",
                pt
                + np.array(
                    [
                        [-0.005, 0, 0.004],
                        [-0.006, -0.033, 0.011],
                        [0.006, -0.033, 0.011],
                        [0.005, 0, 0.004],
                        [-0.005, 0, 0.004],
                    ]
                ),
                0.0026,
                6,
            )
        if k in ("noir", "harbor", "regent", "rider"):
            # Woven inset and tie knot inside the lapels.
            if k != "regent":
                self.panel(
                    "ivory" if k == "noir" else "lining",
                    [
                        (1.666, -0.014, 0.014),
                        (1.813, -0.043, 0.043),
                        (1.926, -0.066, 0.066),
                        (2.044, -0.104, 0.104),
                    ],
                    lift=0.014,
                )
                if k != "rider":
                    self.panel(
                        "band",
                        [
                            (1.69, -0.005, 0.005),
                            (1.795, -0.017, 0.017),
                            (1.962, -0.013, 0.013),
                            (2.012, -0.028, 0.028),
                        ],
                        lift=0.027,
                    )
            for s in (-1, 1):
                self.block.seam(
                    "second",
                    g.press(
                        np.array([self.surface(0.057 * s, y, 1, 0.018) for y in np.linspace(1.35, 1.65, 26)])
                    ),
                )
        if k in ("noir", "frontier", "harbor", "regent"):
            for x in [-0.055, 0.055]:
                self.block.seam(
                    "shell",
                    g.press(np.array([self.surface(x, y, 1, 0.007) for y in np.linspace(1.348, 1.80, 28)])),
                    0.0018,
                )
        if k in ("noir", "regent", "harbor"):
            for x in [-1, 1]:
                self.block.seam(
                    "shell",
                    g.press(
                        np.array([self.surface(0.15 * x, y, -1, 0.006) for y in np.linspace(1.3, 1.86, 43)])
                    ),
                    0.0014,
                )


def build(entry):
    g = Tailor(entry)
    tshirt(g)
    if not g.tee:
        Accessories(g).finish()
    for side, sign in [("L", -1), ("R", 1)]:
        sleeves(g, side, sign)
        trousers(g, side, sign)
        footwear(g, side, sign)
    out = Path(os.getenv("CUT_DIR", ROOT / "character" / "outfits"))
    out.mkdir(parents=True, exist_ok=True)
    g.finalize(out / (g.style + ".glb"), int(os.getenv("RAYS", "40")))


if __name__ == "__main__":
    catalog = (ROOT / "wardrobe_catalog.gd").read_text(encoding="utf8").split("const OUTFITS :=", 1)[1]
    choices, _ = json.JSONDecoder().raw_decode(catalog.lstrip())
    for entry in choices:
        if len(sys.argv) == 1 or entry["id"] in sys.argv[1:]:
            build(entry)
