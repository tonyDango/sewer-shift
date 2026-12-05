"""Render original contact foley for the five survival nozzles (NumPy, stdlib)."""
from pathlib import Path
import wave
import numpy as np

RATE = 32000
OUT = Path(__file__).resolve().parents[2] / "audio"
TIME = np.arange(int(.40 * RATE)) / RATE


def oscillator(frequency):
    return np.sin(2 * np.pi * np.cumsum(frequency) / RATE)


def render(element, variant):
    rng = np.random.default_rng(350 + "PLFIW".index(element) * 11 + variant)
    t = TIME
    noise = rng.standard_normal(t.size)
    pitch = 1 + variant * .047
    soft = np.convolve(noise, np.ones(12) / 12, "same")
    hiss = noise - np.roll(noise, 1)
    body = oscillator((78 + 133 * np.exp(-t * 45)) * pitch) * np.exp(-t * 26)
    if element == "P":
        # A sticky seal breaking, followed by two wet air pockets.
        signal = .68 * body + soft * np.exp(-t * 15)
        for at, freq in [(.043, 390), (.11, 245)]:
            age = np.maximum(0, t - at)
            signal += .54 * oscillator((freq + 620 * np.exp(-age * 60)) * pitch) * np.exp(-age * 40) * (t > at)
    elif element == "L":
        train = np.maximum(0, np.cos(t * 2 * np.pi * (57 + 90 * np.exp(-t * 20)))) ** 5
        signal = body * .55 + hiss * train * np.exp(-t * 19) + .39 * np.sign(oscillator((180 + 1100 * np.exp(-t * 24)) * pitch)) * np.exp(-t * 28)
    elif element == "I":
        signal = .30 * body + .48 * hiss * np.exp(-t * 114)
        for at, freq in [(.0, 1470), (.012, 2315), (.034, 3280), (.060, 1820)]:
            age = np.maximum(0, t - at)
            signal += .37 * np.sin(2*np.pi*freq*pitch*age) * np.exp(-age * (16 + freq / 190)) * (t >= at)
    elif element == "F":
        signal = .63 * body + (.42 * noise + .58 * soft) * np.exp(-t * 12)
        for at in rng.uniform(.025, .19, 7):
            signal += hiss * np.exp(-np.abs(t - at) * 880) * .51
    else:
        signal = .58 * body + 1.3 * soft * np.exp(-t * 25)
        for at, freq in [(.018, 710), (.046, 440), (.089, 970)]:
            age = np.maximum(0, t - at)
            signal += .34 * oscillator((freq + 350 * np.exp(-age * 95)) * pitch) * np.exp(-age * 78) * (t > at)
    signal *= np.minimum(t / .0014, 1) * np.minimum((t[-1]-t) / .018, 1)
    signal = np.tanh(signal * 1.45)
    path = OUT / f"contact_{element.lower()}{variant}.wav"
    with wave.open(str(path), "wb") as dest:
        dest.setparams((1, 2, RATE, 0, "NONE", "not compressed"))
        dest.writeframes((signal * (26700 / max(abs(signal)))).astype("<i2").tobytes())


if __name__ == "__main__":
    for material in "PLFIW":
        for take in range(2):
            render(material, take)
