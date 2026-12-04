"""Original synthesized instruments and circular stereo mix for the pump station."""

from functools import lru_cache

import numpy as np
from scipy import signal

RATE = 44100
TAU = 2.0 * np.pi


def tone_filter(samples, hz, kind="lowpass"):
    sos = signal.butter(2, hz, btype=kind, fs=RATE, output="sos")
    return signal.sosfilt(sos, samples)


def envelope(t, held, attack, release):
    onset = np.minimum(1.0, t / attack)
    tail = np.clip((t - held) / release, 0.0, 1.0)
    return np.sin(onset * np.pi / 2) ** 2 * np.cos(tail * np.pi / 2) ** 2


@lru_cache(maxsize=192)
def note(voice, midi, milliseconds):
    hz = 440.0 * 2 ** ((midi - 69) / 12)
    held = milliseconds / 1000
    release = {
        "keys": 0.36,
        "mute": 0.11,
        "bass": 0.12,
        "rubber": 0.065,
        "horn": 0.15,
        "wire": 0.29,
        "cello": 0.28,
        "mist": 0.75,
        "drop": 0.32,
    }[voice]
    t = np.arange(round((held + release) * RATE)) / RATE
    phase = TAU * hz * t
    decay = np.exp
    rand = np.random.default_rng(1379 + midi)
    if voice == "keys":
        tine = np.sin(phase + (1.45 * decay(-t * 8) + 0.12) * np.sin(2.003 * phase))
        body = 0.76 * tine + 0.20 * np.sin(0.9986 * phase) + 0.105 * np.sin(4.012 * phase) * decay(-t * 5)
        wave = body * (0.35 + 0.65 * decay(-t * 1.8))
        attack = 0.006
    elif voice in ("bass", "rubber", "wire", "mute"):
        # A pluck point off the string centre suppresses selected harmonics.
        wire = voice == "wire"
        bass = voice in ("bass", "rubber")
        position = {"wire": 0.184, "bass": 0.241, "rubber": 0.319, "mute": 0.227}[voice]
        bends = 0.007 if bass else 0.002
        phase = phase + TAU * hz * bends * 0.028 * (1 - decay(-t / 0.028))
        wave = np.zeros(len(t))
        for h in range(1, 15 if wire else 11):
            gain = np.sin(h * np.pi * position) / h ** (1.30 if wire else 1.53)
            lifetime = (0.30 if wire else 0.39) + h * (0.62 if bass else 1.17)
            wave += gain * np.sin(phase * h * (1 + (h * h * 0.000014 if wire else 0))) * decay(-t * lifetime)
        if voice == "rubber":
            wave = np.tanh(1.37 * (wave + 0.19 * np.sin(phase * 2) * decay(-t * 12)))
        elif voice == "wire":
            wave += 0.11 * np.sin(phase * 1.0033) * decay(-t * 2.3)
        elif voice == "mute":
            wave *= decay(-t * 4)
        attack = 0.0045
    elif voice in ("horn", "cello", "mist"):
        bowed = voice == "cello"
        soft = voice == "mist"
        vibrato = np.minimum(1.0, t * 3.3) * np.sin(TAU * (4.6 if bowed else 5.1) * t)
        vibrato *= 0.0028 if bowed else 0.0019
        slide = (0.012 if bowed else 0.009) * decay(-t * 22)
        phase = np.cumsum(TAU * hz / RATE * (1.0 + vibrato - slide))
        wave = np.zeros(len(t))
        for h in range(1, 9 if not soft else 6):
            partial = h * hz
            formant = 0.67 + 0.54 * np.exp(-(((partial - (590 if bowed else 860)) / 320) ** 2))
            colour = formant / h ** (1.39 if bowed else 1.53)
            wave += np.sin(phase * h + 0.14 * h) * colour
        grain = tone_filter(rand.normal(0, 1, len(t)), [250, 1410], "bandpass")
        wave = wave * (0.83 + 0.09 * np.sin(t * 4.3)) + grain * (0.12 if bowed else 0.06)
        if soft:
            wave = 0.68 * wave + 0.20 * np.sin(phase * 0.996) + 0.19 * np.sin(phase * 1.004)
        attack = 0.058 if bowed else (0.14 if soft else 0.033)
    else:
        phase = phase + TAU * hz * 0.032 * (1 - decay(-t * 38))
        wave = np.sin(phase) * decay(-t * 9) + 0.16 * np.sin(2.67 * phase) * decay(-t * 21)
        attack = 0.005
    return (wave * envelope(t, held, attack, release)).astype("float32")


@lru_cache(maxsize=64)
def percussion(name, variation):
    rand = np.random.default_rng(7343 + variation * 117 + sum(ord(c) for c in name))
    duration = {
        "kick": 0.34,
        "snare": 0.21,
        "brush": 0.25,
        "shaker": 0.14,
        "rim": 0.095,
        "drum": 0.77,
        "tom": 0.53,
        "knock": 0.16,
        "boot": 0.24,
    }[name]
    t = np.arange(round(duration * RATE)) / RATE
    noise = rand.normal(0, 1, len(t))
    if name == "kick":
        phase = TAU * (48 * t + 72 * 0.029 * (1 - np.exp(-t / 0.029)))
        wave = np.sin(phase) * np.exp(-t * 14) + 0.10 * tone_filter(noise, 980) * np.exp(-t * 80)
    elif name in ("drum", "tom", "boot"):
        base = {"drum": 57, "tom": 110, "boot": 73}[name] * (1 + 0.013 * variation)
        phase = TAU * (base * t + 0.55 * (1 - np.exp(-t * 20)))
        wave = (np.sin(phase) + 0.44 * np.sin(1.57 * phase) + 0.23 * np.sin(2.24 * phase)) * np.exp(
            -t * (6 if name == "drum" else 12)
        )
        wave += 0.46 * tone_filter(noise, 1180) * np.exp(-t * 44)
    elif name in ("snare", "brush"):
        brush = name == "brush"
        skin = np.sin(TAU * 184 * t + 0.5 * (1 - np.exp(-t * 40))) * np.exp(-t * 27)
        snare = tone_filter(noise, [600, 4000 if brush else 5000], "bandpass")
        wave = (0.21 if brush else 0.54) * skin + snare * np.exp(-t * (15 if brush else 24)) * 0.95
        if not brush:
            wave += 0.30 * np.roll(snare, 487) * np.exp(-abs(t - 0.013) * 53)
    elif name == "shaker":
        grains = tone_filter(noise, [2300, 6100], "bandpass")
        wave = grains * np.exp(-t * 30) * (0.70 + 0.3 * np.sin(355 * t))
    else:
        base = (679 if name == "rim" else 271) * (1 + 0.008 * variation)
        wave = (np.sin(TAU * base * t) + 0.43 * np.sin(TAU * base * 1.71 * t)) * np.exp(-t * 49)
        wave += 0.22 * tone_filter(noise, 2600) * np.exp(-t * 76)
    return (wave * envelope(t, duration * 0.76, 0.0025, duration * 0.24)).astype("float32")


class Session:
    def __init__(self, bpm, bars, seed):
        self.beat = 60 / bpm
        self.bars = bars
        self.length = round(RATE * 4 * bars * self.beat)
        self.mix = np.zeros((self.length, 2), dtype="float32")
        self.room = np.zeros(self.length, dtype="float32")
        self.rng = np.random.default_rng(seed)

    def place(self, source, beat, gain, pan, send, human):
        time = beat * self.beat + self.rng.uniform(-human, human)
        start = round(time * RATE) % self.length
        gain *= self.rng.uniform(0.964, 1.036)
        pan_radians = (pan + 1) * np.pi / 4
        stereo = np.array([np.cos(pan_radians), np.sin(pan_radians)], dtype="float32")
        part = min(self.length - start, len(source))
        for region, src in [
            (slice(start, start + part), source[:part]),
            (slice(0, len(source) - part), source[part:]),
        ]:
            self.mix[region] += src[:, None] * (gain * stereo)
            self.room[region] += src * (gain * send)

    def play(self, instrument, beat, key, hold, gain, pan=0.0, send=0.14):
        wave = note(instrument, key, max(24, round(hold * self.beat * 1000)))
        self.place(wave, beat, gain, pan, send, 0.0035)

    def kit(self, instrument, beat, gain, pan=0.0, send=0.10):
        wave = percussion(instrument, int(self.rng.integers(0, 5)))
        self.place(wave, beat, gain, pan, send, 0.0012 if instrument in ("kick", "drum") else 0.0035)

    def master(self, space):
        # Print an already-running room. Delays and late reflections wrap at the loop boundary.
        send = tone_filter(self.room, 2700).astype("float32")
        for channel in (0, 1):
            impulse = self.rng.normal(size=round(RATE * space)).astype("float32")
            t = np.arange(len(impulse)) / RATE
            impulse = tone_filter(impulse * np.exp(-t * 6.7 / space), 2100)
            impulse[: round(0.025 * RATE)] = 0
            impulse *= 0.36 / np.sqrt(np.sum(impulse**2))
            for delay, level in [(0.023, 0.25), (0.049, 0.19), (0.082, 0.12), (0.137, 0.075)]:
                impulse[round((delay + channel * 0.007) * RATE)] += level
            tail = signal.fftconvolve(send, impulse).astype("float32")
            self.mix[:, channel] += tail[: self.length]
            self.mix[: len(impulse) - 1, channel] += tail[self.length :]
        # A tilted low cut; preroll from the previous pass keeps the filter periodic.
        highpass = signal.butter(2, 36.0, "highpass", fs=RATE, output="sos")
        for channel in (0, 1):
            wave = np.concatenate([self.mix[-RATE:, channel], self.mix[:, channel]])
            self.mix[:, channel] = signal.sosfilt(highpass, wave)[RATE:]
        self.mix = np.tanh(self.mix * 0.85).astype("float32")
        return self.mix
