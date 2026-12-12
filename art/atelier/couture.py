"""Evening wear. All panels follow the fitted trunk or the trouser block.
Local +Z faces the camera. The headband is made in portrait socket space.
"""

import numpy as np
from numpy import pi, sin, cos

STAGE = {"bunny": (1.21, -0.027, 0.092, 0.061, 0.62), "host": (1.185, -0.009, 0.108, 0.065, 0.71)}
PEARL = ("FFF0DE", 4)
SATIN = ("191322", 4)
BAIZE = ("330D23", 2)
FLUSH = ("F35786", 4)
RED = ("C31642", 4)


def xyz(x, y, z):
    return np.stack(np.broadcast_arrays(x, y, z), axis=-1)


def ball(g, m, at, scale, n=20, tuft=False):
    u = np.linspace(-pi, pi, n + 1)[None, :]
    v = np.linspace(-pi / 2, pi / 2, n // 2 + 2)[:, None]
    radius = (
        1 + 0.058 * sin(13 * u + 4 * v) * cos(21 * v) + 0.036 * cos(17 * u - 5 * v) * sin(16 * v)
        if tuft
        else 1
    )
    g.grid(
        m,
        np.asarray(at)
        + np.asarray(scale) * xyz(cos(u) * cos(v), sin(v), sin(u) * cos(v)) * np.asarray(radius)[..., None],
    )


def rose(g, at, size):
    # Overlapping, rolled petals spiral out of the satin knot.
    p = np.array(at)
    ball(g, BAIZE, p, size * np.array([0.87, 0.91, 0.41]))
    for j in range(20):
        angle = 2.39996 * j
        t = np.linspace(-1, 1, 16)[None, :]
        u = np.linspace(0, 1, 10)[:, None]
        a = angle + t * (1.35 - 0.038 * j)
        r = (0.035 * j + 0.04 + (0.16 + 0.007 * j) * u) * (1 - 0.16 * t * t)
        z = 0.17 + 0.37 * (1 - j / 28) + 0.24 * sin(u * 2.09) - 0.16 * t * t + 0.036 * sin(7 * t)
        petal = p + size * xyz(cos(a) * r, sin(a) * r, z)
        g.grid(("DA1F4A" if j % 3 else "AB173E", 4), petal, 0.63 + 0.41 * u + 0.04 * t)
        g.seam(("F3516D", 4), petal[-1], 0.00065)
    for s in [-1, 1]:
        t = np.linspace(0, 1, 14)[:, None]
        a = np.linspace(-1, 1, 7)[None, :] * sin(t * pi) * 0.28
        g.grid(
            ("225142", 4),
            p + size * xyz(s * (0.36 + t * 0.91 + a), 0.29 + t * 0.75 - a, 0.08 + 0.08 * t - 0.22 * abs(a)),
        )


def bow(g, at, scale):
    for s in [-1, 1]:
        t = np.linspace(0, 1, 26)[:, None]
        a = np.linspace(-pi, pi, 35)[None, :]
        width = (0.46 + 0.52 * sin(t * 1.75)) * (1 - 0.25 * t**9)
        g.grid(
            FLUSH,
            at
            + scale
            * xyz(
                s * (0.09 + 0.96 * t + 0.1 * sin(a) * t**3),
                0.49 * width * cos(a) + 0.09 * t,
                0.26 * width * sin(a) + 0.046 * cos(a * 4),
            ),
            flip=s < 0,
        )
    ball(g, RED, at, scale * np.array([0.21, 0.235, 0.24]))
    ball(g, "metal", at + [0, 0, scale * 0.22], scale * np.array([0.102, 0.114, 0.048]))


def ears(g):
    g.bind = "Headwear"
    a = np.linspace(-0.11, pi + 0.11, 71)[:, None]
    q = np.linspace(-pi, pi, 17)[None, :]
    g.grid(
        SATIN,
        xyz(
            (0.147 + 0.009 * cos(q)) * cos(a),
            0.21 + (0.192 + 0.009 * cos(q)) * sin(a),
            0.018 + 0.024 * sin(q),
        ),
    )
    for s in [-1, 1]:
        t = np.linspace(0, 1, 60)[:, None]
        a = np.linspace(-pi, pi, 45)[None, :]

        def ear(t, a, depth=0):
            bend = np.maximum(t - 0.63, 0) / 0.37 if s < 0 else np.zeros_like(t)
            width = 0.065 * (0.43 + 0.73 * sin(t * pi * 0.86)) * (1 - t**7) ** 0.53
            x = s * (0.071 + 0.065 * t + 0.031 * t * t + 0.058 * bend**2)
            y = 0.345 + 0.324 * t - 0.107 * bend**2
            z = 0.019 - 0.043 * sin(t * pi) + 0.102 * bend**2
            ridge = (0.56 - 0.21 * np.maximum(0, sin(a)) ** 6) * width
            return xyz(
                x + cos(a) * (width + depth),
                y - s * cos(a) * (0.022 * sin(t * pi) + 0.065 * bend * (1 - t**7) ** 0.53),
                z + ridge * sin(a) + depth * sin(a),
            )

        g.grid(("221427", 12), ear(t, a))
        u = np.linspace(0.092, 0.944, 49)[:, None]
        a = pi / 2 + np.linspace(-1, 1, 21)[None, :] * 0.773 * sin(pi * (u - 0.092) / 0.852) ** 0.4
        g.grid(("F07492", 12), ear(u, a, 0.003))
        for j in [0, -1]:
            g.pipe(("B12B5C", 12), ear(u, a, 0.0035)[:, j], 0.0016)
        ball(g, SATIN, [0.080 * s, 0.368, 0.019], [0.044, 0.031, 0.043])
    rose(g, [0.099, 0.38, 0.06], 0.042)


def stage_sleeve(g, sign, shell, band, loop):
    rabbit = g.style == "bunny"
    band(1.234, 1.315, PEARL if rabbit else "second")
    band(1.303, 1.311, "metal", 0.008)
    loop(1.241, 0.006, 0.0016, 0.96, "metal")
    if rabbit:
        band(1.791, 1.807, FLUSH)
        band(1.786, 1.79, "metal", 0.006)
    else:
        band(1.231, 1.254, PEARL, 0.007)
    for y in [1.274] if rabbit else [1.277, 1.304, 1.331]:
        ball(g, "metal", shell(y, 0.32, 0.011), [0.006, 0.012, 0.011], 14)


def stage_legs(g, sign, surface, y, a, v):
    if g.style == "host":
        g.grid(("201B29", 2), v, flip=sign < 0)
        g.grid(SATIN, surface(y, np.linspace(-0.094, 0.094, 7)[None, :], 0.003), flip=sign < 0)
        for angle in (-0.087, 0.087):
            g.pipe(BAIZE, surface(y[:, 0], angle, 0.004), 0.0016, 6)
        return
    # Opaque diamond patterned tights, over-the-knee detailing and patent gaiters.
    g.grid(("754557", 13), v, flip=sign < 0, uv=xyz(a * 0.105, y, 0)[:, :, :2])

    def welt(lo, hi, m, lift):
        t = np.linspace(lo, hi, int((hi - lo) * 92) + 3)[:, None]
        g.grid(m, surface(t, a, lift), flip=sign < 0)
        for h in [lo, hi]:
            g.pipe(m, surface(h, a[0], lift + 0.0007), 0.0025)

    welt(0.29, 0.583, SATIN, 0.006)
    welt(0.561, 0.606, ("1D1422", 3), 0.010)
    welt(0.592, 0.599, "metal", 0.013)
    welt(0.861, 0.917, SATIN, 0.006)
    welt(0.872, 0.881, FLUSH, 0.009)
    for s in [-1, 1]:
        line = np.linspace(0.332, 0.557, 18)
        g.pipe(("802648", 4), surface(line, pi / 2 + s * 0.2, 0.009), 0.003)
    for start in np.linspace(0.34, 0.529, 7):
        u = np.linspace(0, 1, 8)
        for s in [-1, 1]:
            g.pipe(("C74671", 4), surface(start + 0.026 * u, pi / 2 + s * (0.2 - 0.4 * u), 0.010), 0.0017)


def evening(g, draft):
    g.bind = "Body"

    def anchor(x, y, d=0.024):
        return g.press(np.array([draft.surface(x, y, 1, d)]))[0]

    def cord(x, y, m="metal", r=0.002):
        g.pipe(m, np.array([anchor(xx, yy, 0.034) for xx, yy in zip(x, y)]), r)

    def panel(m, rows, s, lift=0.016, trim=None):
        draft.panel(m, [(y, left * s, right * s) for y, left, right in rows], lift=lift, edge=trim)

    if g.style == "bunny":
        draft.collar(PEARL, 0.012)
        panel(PEARL, [(1.807, 0, 0), (1.93, -0.131, 0.131), (2.035, -0.117, 0.117)], 1)
        for s in [-1, 1]:
            panel(
                ("421733", 4),
                [
                    (1.26, 0.034, 0.182),
                    (1.54, 0.043, 0.147),
                    (1.768, 0.084, 0.188),
                    (1.859, 0.161, 0.241),
                    (1.89, 0.194, 0.212),
                ],
                s,
                0.019,
                FLUSH,
            )
            panel(
                SATIN,
                [(1.237, 0.0, 0.074), (1.556, 0.0, 0.076), (1.77, 0.0, 0.097), (1.841, 0.155, 0.178)],
                s,
                0.024,
            )
            for x in [0.056, 0.186]:
                y = np.linspace(1.352, 1.782, 31)
                cord(s * (x + 0.015 * sin((y - 1.56) * 7)), y, FLUSH, 0.0035)
            for y in np.linspace(1.411, 1.69, 6):
                ball(g, "metal", anchor(s * 0.054, y, 0.044), [0.009, 0.009, 0.004], 12)
                cord(
                    np.linspace(s * 0.054, -s * 0.054, 10),
                    np.linspace(y, y + 0.054, 10),
                    ("E98099", 4),
                    0.0029,
                )
        bow(g, anchor(0, 1.955, 0.036), 0.105)
        draft.hem(1.307, 0.065, SATIN, 0.028)
        draft.hem(1.321, 0.013, "metal", 0.032)
        # Scalloped two-layer bustle, short in front and long at the back.
        g.bind = "Bustle"
        for layer in range(2):
            t = np.linspace(0, 1, 37)[:, None]
            a = np.linspace(-pi, pi, 177)[None, :]
            depth = (1 - sin(a)) * 0.5
            pleat = (0.015 * cos(20 * a) + 0.005 * cos(40 * a)) * t**1.35
            width = 0.278 + 0.068 * t + pleat + 0.008 * layer
            hem = 1.342 - t * (0.35 + 0.139 * depth - 0.061 * layer + 0.014 * cos(20 * a))
            skirt = xyz(width * cos(a), hem, (width - 0.082 + 0.062 * t * depth) * sin(a))
            g.grid(FLUSH if layer == 0 else SATIN, skirt, flip=True)
            g.pipe("metal" if layer else PEARL, skirt[-1], 0.0035)
            g.pipe(FLUSH if layer else SATIN, skirt[-3], 0.0023)
        g.bind = "Body"
        ball(g, ("F9EFE0", 9), [0, 1.267, -0.237], [0.099, 0.103, 0.106], 58, True)
        ears(g)
    else:
        draft.collar(PEARL, 0.014, 0.008)
        panel(PEARL, [(1.48, -0.012, 0.012), (1.85, -0.179, 0.179), (2.024, -0.111, 0.111)], 1)
        panel(BAIZE, [(1.709, -0.003, 0.003), (1.968, -0.072, 0.072), (2.004, -0.066, 0.066)], 1, 0.023)
        for s in [-1, 1]:
            panel(
                SATIN,
                [
                    (1.427, 0, 0.016),
                    (1.75, 0.081, 0.176),
                    (1.937, 0.158, 0.255),
                    (1.91, 0.148, 0.178),
                    (1.985, 0.102, 0.176),
                    (2.025, 0.1, 0.122),
                ],
                s,
                0.032,
                "metal",
            )
            panel(PEARL, [(1.809, 0.138, 0.143), (1.939, 0.043, 0.186), (2.016, 0.071, 0.127)], s, 0.048)
            panel(BAIZE, [(1.329, 0.116, 0.247), (1.37, 0.108, 0.242)], s, 0.019, "metal")
            y = np.linspace(1.213, 1.425, 28)
            cord(s * (0.018 + 0.076 * (1.425 - y) ** 0.64), y, SATIN, 0.004)
            for yy in [1.29, 1.41, 1.53]:
                ball(g, "metal", anchor(s * 0.057, yy, 0.039), [0.014, 0.014, 0.006])
        for j in range(3):
            u = np.linspace(-1, 1, 52)
            cord(0.068 * u, 1.915 - (0.067 + 0.043 * j) * (1 - u * u), "metal", 0.0025)
        ball(g, "metal", anchor(0, 1.751, 0.048), [0.013, 0.025, 0.006])
        for j in range(2):
            u = np.linspace(0, 1, 48)
            cord(-0.067 - 0.153 * u, 1.601 - 0.182 * u - (0.068 + 0.061 * j) * sin(pi * u), "metal", 0.0027)
        rose(g, anchor(-0.171, 1.803, 0.062), 0.058)
