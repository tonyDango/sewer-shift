"""Render the fitting-room spot effects against the beats in entrance_clips.gd."""

import wave
from pathlib import Path

import numpy as np

RATE = 24000
OUT = Path(__file__).resolve().parents[2] / "audio" / "atelier"

# Hit time, source, pitch, gain. Use uneven beats, e.g. the four hoof contacts.
CUES = {
    "original": [
        (0.09, "step", 120),
        (0.37, "step", 102),
        (0.56, "scuff", 460),
        (1.18, "bell", 1320, 0.56),
    ],
    "harbor": [
        (0.16, "rope", 430),
        (0.82, "rope", 326),
        (1.29, "wash", 885),
        (1.92, "tap", 583),
    ],
    "relay": [
        (0.3, "scuff", 500),
        (0.49, "step", 158),
        (0.66, "step", 144),
        (0.75, "tear", 2100),
        (0.99, "scuff", 1100),
        (1.89, "step", 104),
    ],
    "rescue": [
        (0.02, "rope", 640),
        (0.52, "rope", 588),
        (0.91, "air", 680),
        (1.17, "step", 75, 1.33),
        (1.26, "tap", 267),
    ],
    "ronin": [
        (0.49, "tap", 350),
        (0.61, "air", 1160),
        (0.78, "bell", 831, 0.72),
        (1.53, "scuff", 481),
        (1.81, "tap", 440),
    ],
    "pilot": [
        (0.28, "tear", 1400, 0.52),
        (0.54, "air", 480),
        (1.31, "step", 94),
        (1.63, "air", 868),
    ],
    "polar": [
        (0.05, "wash", 570),
        (0.46, "scuff", 1700),
        (1.18, "step", 110),
        (1.22, "glass", 1680),
    ],
    "noir": [
        (0.26, "step", 88, 0.8),
        (0.63, "scuff", 552),
        (1.28, "step", 114),
        (2.05, "bell", 1046, 0.6),
    ],
    "diver": [
        (0.17, "wash", 375),
        (0.49, "bubbles", 330),
        (1.38, "bubbles", 427),
        (2.03, "bubbles", 622),
    ],
    "rider": [
        (0.01, "motor", 79),
        (0.51, "scuff", 1080),
        (1.08, "air", 212),
        (1.72, "step", 100),
    ],
    "signal": [
        (0.43, "air", 946),
        (1.28, "step", 132),
        (1.53, "tear", 1560),
        (2.07, "tap", 540),
    ],
    "festival": [
        (0.24, "tear", 1085),
        (0.55, "tap", 377),
        (0.89, "air", 600),
        (1.84, "tear", 1550, 0.6),
    ],
    "regent": [
        (0.27, "tap", 310),
        (0.48, "air", 700),
        (0.79, "air", 950),
        (1.14, "tap", 367),
        (1.19, "bell", 1175),
        (1.91, "scuff", 344),
    ],
    "frontier": [
        (n + d, "hoof", f)
        for n in (0.0, 0.55, 1.1)
        for d, f in ((0.01, 271), (0.124, 206), (0.222, 175), (0.289, 248))
    ]
    + [(0.19, "air", 800), (0.78, "air", 820), (1.71, "air", 505), (2.31, "step", 85)],
    "bunny": [
        (0.15, "bubbles", 561, 0.6),
        (0.55, "step", 159),
        (0.87, "tear", 1820),
        (1.49, "step", 119),
        (1.57, "tear", 2040),
        (1.7, "glass", 990),
        (2.06, "bell", 1318, 0.6),
        (2.31, "bell", 1661, 0.55),
    ],
    "host": [
        (0.24, "step", 123),
        (0.69, "scuff", 654),
        (0.96, "bell", 493, 0.73),
        (1.95, "air", 573),
        (2.19, "bell", 740),
        (2.36, "bell", 987),
        (2.57, "wash", 1140),
    ],
}


def render(key, score):
    rng = np.random.default_rng(sum(map(ord, key)))
    song = np.zeros(4 * RATE)
    for at, kind, hz, level in (tuple(c) if len(c) == 4 else (*c, 1) for c in score):
        dur = {
            "motor": 1.6,
            "rope": 0.49,
            "air": 0.35,
            "scuff": 0.23,
            "tear": 0.244,
            "wash": 0.63,
            "step": 0.21,
            "hoof": 0.128,
            "tap": 0.14,
        }.get(kind, 0.57)
        t = np.arange(round(dur * RATE)) / RATE
        u = t / dur
        w = np.pi * 2 * hz * t
        noise = rng.normal(size=t.size)
        freq = np.fft.rfftfreq(t.size, 1 / RATE)
        band = np.exp(-(((freq - hz) / (hz * 0.71 + 40)) ** 2))
        hiss = np.fft.irfft(np.fft.rfft(noise) * band, t.size)
        hiss /= np.std(hiss)
        if kind in ("step", "hoof", "tap"):
            decay = np.exp(-u * 6.0)
            y = (
                0.6 * np.sin(w * (1.3 - u * 0.6))
                + 0.28 * np.sin(1.71 * w)
                + 0.27 * hiss
            ) * decay
            y += 0.27 * noise * decay**4
        elif kind == "bell":
            y = (
                0.23
                * (np.sin(w) + 0.47 * np.sin(w * 2.02) + 0.25 * np.sin(w * 3.79))
                * np.exp(-u * 4)
            )
        elif kind in ("bubbles", "glass"):
            y = np.zeros_like(u)
            for start in (0.0, 0.076, 0.144, 0.18, 0.275):
                a = np.maximum(0, t - start)
                pitch = rng.uniform(0.72, 1.75) * hz
                phase = (
                    2 * np.pi * pitch * a * (1 + (5.8 if kind == "bubbles" else 0) * a)
                )
                y += (
                    0.29
                    * np.sin(phase)
                    * np.exp(-a * (46 if kind == "bubbles" else 17))
                )
        elif kind == "motor":
            spin = w * (1.0 - 0.64 * u + 0.53 * u * u)
            y = (
                0.1 * hiss
                + 0.14 * np.sin(spin)
                + 0.1 * np.sin(2.0 * spin)
                + 0.09 * np.sin(3.99 * spin)
            ) * (1 - u**4)
        elif kind == "tear":
            y = (
                (0.124 * hiss + 0.037 * noise)
                * np.mod(u * 7, 0.96) ** 2
                * (1.0 - u) ** 0.53
                * 2.7
            )
        elif kind == "rope":
            y = 0.118 * hiss * (0.75 + 0.25 * np.sin(178 * t)) * np.sin(np.pi * u)
        else:
            y = 0.123 * hiss * np.sin(np.pi * u) ** (1.5 if kind == "wash" else 3)
        y *= np.minimum(1.0, t * 730) * np.minimum(1.0, (dur - t) * 40)
        a = int(at * RATE)
        song[a : a + len(t)] += level * y
    song = song[: np.flatnonzero(np.abs(song) > 0.001)[-1] + 1]
    with wave.open(str(OUT / (key + ".wav")), "wb") as stream:
        stream.setparams((1, 2, RATE, 0, "NONE", ""))
        stream.writeframes((np.tanh(song * 0.69) * 32767).astype("<i2").tobytes())


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    for skin, cues in CUES.items():
        render(skin, cues)
