"""Head socket patterns in portrait-local coordinates (+Z faces the glasses)."""

from math import cos, sin, pi, tau
import numpy as np
from portrait_fit import fit

SHELL, SECOND, BAND, LINING, METAL, IVORY = (
    "shell",
    "second",
    "band",
    "lining",
    "metal",
    "ivory",
)
Z = -0.050


def brim(g, mat, width, depth, curl=0.0, visor=False, drop=0.0):
    # An inner sweatband, underside, rolled rim and top cover share one cross section.
    start, end = (0.05, pi - 0.05) if visor else (0, tau)

    def point(v, u):
        a = start + (end - start) * u
        amount, height = [(0, -0.005), (1, -0.005), (1.008, 0), (1, 0.004), (0, 0.004)][
            round(v * 4)
        ]
        reach = max(sin(a), 0.0) ** 0.68 if visor else 1.0
        x = (0.154 + amount * (width - 0.154) * reach) * cos(a)
        z = (0.173 + amount * (depth - 0.173) * reach) * sin(a)
        y = (
            0.246
            + 0.014 * sin(a)
            + height
            + amount * (curl * abs(cos(a)) ** 3 - drop * max(sin(a), 0.0) ** 2)
        )
        return (x, y, Z + z)

    g.grid(mat, point, 4, 72)
    g.pipe(mat, [point(0.5, u) for u in np.linspace(0, 1, 73)], 0.0033, 7)


def crown(g, mat, rows, flutes=0.0):
    g.rings(mat, [(y, w, d, 0) for y, w, d in rows], centre=(0, Z), n=64, flutes=flutes)


def band(g, mat, y, h, w=0.155, d=0.176):
    crown(
        g,
        mat,
        [
            (y, w, d),
            (y + 0.004, w + 0.002, d + 0.002),
            (y + h - 0.003, w + 0.002, d + 0.002),
            (y + h, w, d),
        ],
    )


def dome(g, mat, cap_height=0.408):
    crown(
        g,
        mat,
        [
            (0.24, 0.148, 0.170),
            (0.258, 0.155, 0.175),
            (0.29, 0.152, 0.166),
            (0.33, 0.139, 0.149),
            (cap_height - 0.035, 0.104, 0.112),
            (cap_height - 0.009, 0.058, 0.066),
            (cap_height, 0.001, 0.001),
        ],
    )


def kerchief(g, style):
    # It crosses above the temples, then drops below the occiput into a tied knot.
    def wrap(v, u):
        a = tau * u
        y = 0.219 + 0.038 * sin(a) + 0.042 * v + 0.004 * sin(2 * a + v)
        return (
            (0.153 + 0.003 * sin(pi * v)) * cos(a),
            y,
            Z + (0.178 + 0.003 * sin(pi * v)) * sin(a),
        )

    g.grid(SECOND, wrap, 9, 72)
    for v in [0.12, 0.87]:
        g.pipe(
            IVORY if style == "festival" else BAND,
            [wrap(v, u) for u in np.linspace(0, 1, 73)],
            0.0026,
            6,
        )
    g.ellipsoid(SECOND, (0.034, 0.207, -0.228), (0.030, 0.021, 0.025))
    for side in [-1, 1]:

        def tail(v, u):
            return (
                0.033 + side * (0.013 + 0.070 * v) + (u - 0.5) * 0.036 * (1 - 0.50 * v),
                0.211 - 0.110 * v + 0.006 * sin(pi * u) + 0.011 * v * u,
                -0.224 - 0.035 * sin(pi * v) - 0.028 * v + side * 0.008 * v,
            )

        g.grid(SECOND, tail, 12, 6)
        g.pipe(BAND, [tail(v, 0.12) for v in np.linspace(0, 1, 14)], 0.0021, 5)


def felt(g, style):
    western = style == "frontier"
    brim(
        g,
        SHELL,
        0.272 if western else 0.216,
        0.259 if western else 0.223,
        0.060 if western else 0.018,
        drop=0.019,
    )

    def top(v, u):
        a = tau * u
        levels = [
            (0.24, 0.151, 0.173),
            (0.285, 0.157, 0.178),
            (0.353, 0.149, 0.169),
            (0.405, 0.136, 0.151),
            (0.426, 0.110, 0.126),
            (0.431, 0.066, 0.081),
            (0.413, 0.001, 0.001),
        ]
        i = min(int(v * 6), 5)
        y, w, d = np.array(levels[i]) * (1 - v * 6 + i) + np.array(levels[i + 1]) * (
            v * 6 - i
        )
        crease = max(0.0, (v - 0.40) / 0.60)
        y -= (
            crease
            * (0.028 if western else 0.016)
            * (1 - abs(cos(a)))
            * (0.4 + 0.6 * sin(pi * v))
        )
        return (w * cos(a), y + (0 if western else -0.024 * v), Z + d * sin(a))

    g.grid(SHELL, top, 24, 72)
    band(g, LINING, 0.251, 0.040)
    if western:
        for a in np.linspace(0, tau, 11)[:-1]:
            g.ellipsoid(
                METAL,
                (0.159 * cos(a), 0.272, Z + 0.180 * sin(a)),
                (0.007, 0.009, 0.007),
                12,
                8,
            )
    else:
        g.box(SECOND, (-0.156, 0.270, Z + 0.007), (0.012, 0.036, 0.072))


def make(g, style):
    if style in ("original", "rider", "diver"):
        return
    g.joint = "Headwear"
    if style in ("festival", "ronin"):
        kerchief(g, style)
    elif style in ("noir", "frontier"):
        felt(g, style)
    elif style == "regent":
        brim(g, SHELL, 0.192, 0.208, 0.012)
        crown(
            g,
            SHELL,
            [
                (0.241, 0.148, 0.170),
                (0.271, 0.157, 0.178),
                (0.385, 0.148, 0.161),
                (0.440, 0.166, 0.179),
                (0.449, 0.160, 0.173),
                (0.454, 0.095, 0.105),
                (0.454, 0.001, 0.001),
            ],
        )
        band(g, SECOND, 0.253, 0.040)
        band(g, BAND, 0.287, 0.007)
    elif style == "harbor":
        brim(g, LINING, 0.188, 0.238, visor=True, drop=0.014)
        crown(
            g,
            IVORY,
            [
                (0.24, 0.148, 0.17),
                (0.275, 0.155, 0.178),
                (0.318, 0.189, 0.196),
                (0.344, 0.178, 0.177),
                (0.373, 0.122, 0.132),
                (0.389, 0.001, 0.001),
            ],
        )
        band(g, SHELL, 0.245, 0.047)
        g.pipe(
            BAND,
            [
                (0.16 * cos(a), 0.264 - 0.012 * sin(a), Z + 0.183 * sin(a))
                for a in np.linspace(0, pi, 33)
            ],
            0.0044,
        )
        g.ellipsoid(METAL, (0, 0.291, 0.136), (0.019, 0.023, 0.006))
    elif style == "rescue":
        brim(g, BAND, 0.189, 0.214, 0.008)
        dome(g, SHELL)
        g.ellipsoid(SHELL, (0, 0.365, -0.056), (0.027, 0.073, 0.127))
        band(g, BAND, 0.267, 0.012)
        g.box(LINING, (0, 0.314, 0.122), (0.066, 0.057, 0.016))
        g.box(IVORY, (0, 0.316, 0.134), (0.036, 0.013, 0.007))
        g.box(IVORY, (0, 0.316, 0.134), (0.012, 0.036, 0.007))
    elif style == "polar":
        dome(g, SECOND, 0.422)
        band(g, SHELL, 0.240, 0.051)
        for a in np.linspace(0, tau, 65)[:-1]:
            g.pipe(
                SHELL,
                [
                    (0.158 * cos(a), 0.247, Z + 0.179 * sin(a)),
                    (0.158 * cos(a + 0.018), 0.286, Z + 0.179 * sin(a + 0.018)),
                ],
                0.0027,
                5,
            )
        g.ellipsoid(BAND, (0, 0.428, Z - 0.011), (0.035, 0.027, 0.031))
    elif style == "pilot":
        dome(g, SHELL)
        band(g, LINING, 0.255, 0.026)
        for sign in (-1, 1):
            g.ellipsoid(SHELL, (sign * 0.137, 0.219, -0.061), (0.025, 0.064, 0.061))
            g.ellipsoid(BAND, (sign * 0.063, 0.303, 0.107), (0.054, 0.038, 0.020))
            g.ellipsoid(LINING, (sign * 0.063, 0.303, 0.119), (0.043, 0.028, 0.016))
        g.box(LINING, (0, 0.304, 0.126), (0.037, 0.014, 0.013))
    elif style in ("relay", "signal"):
        dome(g, SHELL, 0.394 if style == "relay" else 0.402)
        brim(
            g,
            SECOND if style == "relay" else BAND,
            0.180,
            0.245,
            visor=True,
            drop=0.018,
        )
        band(g, SECOND, 0.246, 0.018)
        for a in [0.72, 2.42, 4.1, 5.3]:
            g.pipe(
                SECOND,
                [
                    (r * cos(a), y, Z + d * sin(a))
                    for y, r, d in [
                        (0.269, 0.156, 0.176),
                        (0.301, 0.151, 0.165),
                        (0.332, 0.140, 0.150),
                        (0.361, 0.109, 0.119),
                        (0.382, 0.061, 0.068),
                        (0.392, 0.008, 0.010),
                    ]
                ],
                0.0026,
                6,
            )
        g.ellipsoid(BAND, (0, 0.395, Z), (0.012, 0.007, 0.012))
        if style == "signal":
            g.box(BAND, (0, 0.298, 0.12), (0.062, 0.019, 0.008))
    fit(g, style)
    g.joint = "Body"
