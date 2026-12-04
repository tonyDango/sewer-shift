"""Render the three original game scores. Requires NumPy, SciPy and FFmpeg with libvorbis.

Run from anywhere: python art/music/compose.py [station|current|iron ...]
Set FFMPEG to an executable if needed. Assets go into the project's music/ folder.
"""

import argparse
import json
import os
from pathlib import Path
import re
import shutil
import subprocess
import tempfile

from scipy.io import wavfile

from instruments import RATE, Session


# Voicings are written bottom to top. The D-A-G-E contour travels from the
# flugelhorn part into the water groove, and finally into the low bowed strings.
CHORDS = {
    "Dm9": (38, [53, 57, 60, 64]),
    "G13": (43, [53, 59, 64, 69]),
    "Cmaj9": (36, [52, 55, 59, 62]),
    "Fmaj9": (41, [52, 57, 60, 67]),
    "Bb6": (34, [50, 55, 58, 65]),
    "Em7": (40, [50, 55, 59, 64]),
    "A7": (33, [49, 55, 59, 64]),
    "Am7": (33, [52, 55, 60, 67]),
    "Gm9": (43, [53, 58, 62, 69]),
    "Eb6": (39, [51, 55, 58, 60]),
    "F6": (41, [53, 57, 60, 62]),
    "D5": (38, [50, 57, 62, 65]),
    "C5": (36, [48, 55, 60, 64]),
    "Bb5": (34, [46, 53, 58, 62]),
}


def line(s, bar, instrument, phrase, gain, pan, send=0.22):
    for when, pitch, held in phrase:
        s.play(instrument, 4 * bar + when, pitch, held, gain, pan, send)


def chord(s, when, notes, voice, hold, gain, spread=0.24):
    for i, pitch in enumerate(notes):
        pan = -spread + i * (2 * spread / (len(notes) - 1))
        s.play(voice, when + 0.012 * i, pitch, hold * (1 - 0.025 * i), gain, pan, 0.25)


def station():
    s = Session(96, 24, 9403)
    harmony = (
        "Dm9 G13 Cmaj9 Fmaj9 Dm9 G13 Em7 A7 Dm9 G13 Cmaj9 Fmaj9 Bb6 Gm9 Em7 A7 Dm9 G13 Cmaj9 Fmaj9 Gm9 A7 Dm9 A7"
    ).split()
    answer = [
        [(0.5, 62, 0.55), (1.22, 69, 0.75), (2.35, 67, 0.48), (3, 64, 0.80)],
        [(0.04, 62, 0.91), (1.65, 59, 0.40), (2.33, 62, 0.59), (3.3, 64, 0.38)],
        [(0.14, 67, 1.22), (1.7, 71, 0.55), (2.5, 69, 0.50), (3.2, 67, 0.39)],
        [(0.10, 64, 0.78), (1.33, 60, 0.57), (2.25, 57, 1.16)],
        [(0.66, 62, 0.53), (1.38, 65, 0.45), (2.05, 69, 1.09), (3.42, 72, 0.36)],
        [(0.04, 71, 0.94), (1.48, 69, 0.66), (2.49, 67, 0.40), (3.05, 64, 0.59)],
        [(0.13, 67, 0.95), (1.51, 66, 0.46), (2.24, 64, 0.82)],
        [(0.05, 61, 0.77), (1.27, 59, 0.49), (2.12, 57, 0.80), (3.54, 60, 0.29)],
    ]
    bridge = [
        [(0.27, 65, 0.71), (1.36, 62, 0.49), (2.12, 58, 1.48)],
        [(0.53, 62, 0.66), (1.61, 65, 0.52), (2.52, 69, 0.95)],
        [(0.16, 67, 0.71), (1.32, 64, 1.06), (3.39, 62, 0.33)],
        [(0.04, 61, 1.15), (1.73, 64, 0.54), (2.85, 67, 0.71)],
    ]
    for b, name in enumerate(harmony):
        root, notes = CHORDS[name]
        next_root = CHORDS[harmony[(b + 1) % len(harmony)]][0]
        q = 4 * b
        sparse = b < 4 or b >= 22
        chord(s, q + 0.04, notes, "keys", 1.52 if sparse else 1.14, 0.126)
        if b % 4 != 3:
            chord(s, q + 2.64 if b % 2 == 0 else q + 2.33, notes[1:], "keys", 0.73, 0.083, 0.31)
        else:
            chord(s, q + 2.09, notes[:3], "keys", 0.58, 0.095)
        for at, pitch, held, vol in [
            (0, root, 1.1, 0.48),
            (1.69, root + 7, 0.49, 0.27),
            (2.66, root + 12 if b % 2 == 0 else root + 7, 0.65, 0.31),
            (3.68, next_root - 1, 0.28, 0.23),
        ]:
            if sparse and at in (1.69, 3.68):
                continue
            s.play("bass", q + at, pitch, held, vol, -0.07, 0.12)
        if b < 4:
            line(s, b, "keys", answer[b], 0.127, 0.26, 0.28)
        elif 12 <= b < 16:
            line(s, b, "keys", bridge[b - 12], 0.179, 0.26, 0.29)
            s.play("horn", q + 2.32, notes[1] + 12, 1.38, 0.102, -0.23, 0.29)
        elif b < 22:
            idx = (b - 4) % 8 if b < 12 else b - 16
            line(s, b, "horn", answer[idx], 0.245, -0.20, 0.32)
        elif b == 22:
            line(s, b, "horn", [(0.1, 65, 0.69), (1.13, 64, 0.49), (2, 62, 1.45)], 0.207, -0.2, 0.32)
        else:
            line(
                s, b, "keys", [(0.12, 61, 0.65), (1.0, 64, 0.50), (2.02, 67, 0.63), (3.53, 61, 0.29)], 0.141, 0.28
            )
        if b in (7, 11, 15, 19, 21):
            line(s, b, "drop", [(2.62, notes[-1] + 12, 0.38), (3.33, notes[-2] + 12, 0.28)], 0.070, 0.51, 0.42)
        if b < 2:
            continue
        s.kit("kick", q, 0.34)
        s.kit("brush", q + 1.02, 0.213, -0.18, 0.26)
        s.kit("kick", q + 2.01, 0.22)
        s.kit("rim", q + 3.01, 0.104, 0.26, 0.21)
        if not sparse:
            for i, pos in enumerate([0, 0.65, 1, 1.65, 2, 2.65, 3, 3.65]):
                s.kit("shaker", q + pos, 0.103 if i % 2 else 0.071, 0.36, 0.13)
            if b % 4 == 3:
                s.kit("brush", q + 3.66, 0.12, -0.2, 0.25)
    return s, 0.90, -19.0


def current():
    s = Session(120, 32, 9835)
    harmony = (
        "Dm9 Dm9 G13 Am7 Dm9 F6 G13 Am7 "
        "Dm9 C5 G13 Am7 Dm9 F6 Em7 A7 "
        "Bb6 F6 C5 G13 Bb6 Gm9 Em7 A7 "
        "Dm9 F6 C5 G13 Gm9 Am7 Dm9 A7"
    ).split()
    lead = [
        [(0, 62, 0.32), (0.75, 69, 0.37), (1.5, 67, 0.28), (2.25, 64, 0.75), (3.52, 62, 0.28)],
        [(0.48, 65, 0.26), (1.0, 67, 0.65), (2.25, 69, 0.37), (3.0, 72, 0.47)],
        [(0.11, 71, 0.56), (1.25, 69, 0.29), (1.75, 67, 0.65), (3.27, 64, 0.48)],
        [(0.02, 64, 0.36), (0.76, 60, 0.56), (1.75, 57, 0.41), (2.5, 60, 0.54), (3.54, 61, 0.27)],
        [(0.26, 62, 0.49), (1.02, 65, 0.34), (1.76, 69, 0.65), (2.76, 72, 0.31), (3.26, 74, 0.55)],
        [(0.01, 72, 0.54), (1.25, 69, 0.54), (2.49, 65, 0.72)],
        [(0.25, 67, 0.52), (1.0, 64, 0.35), (1.75, 62, 0.72), (2.98, 59, 0.55)],
        [(0.04, 61, 0.40), (0.78, 64, 0.38), (1.52, 67, 0.47), (2.52, 64, 0.64), (3.66, 61, 0.18)],
    ]
    lift = [
        [(0.15, 65, 0.72), (1.51, 69, 0.45), (2.38, 70, 0.77)],
        [(0.15, 69, 1.27), (2.20, 67, 0.57), (3.27, 65, 0.48)],
        [(0.23, 64, 0.73), (1.77, 67, 0.63), (2.87, 72, 0.64)],
        [(0.20, 71, 0.78), (1.52, 69, 0.47), (2.42, 67, 0.91)],
        [(0.19, 65, 0.77), (1.52, 62, 0.61), (2.43, 58, 0.94)],
        [(0.29, 62, 0.89), (1.76, 65, 0.54), (2.66, 69, 0.79)],
        [(0.07, 67, 0.86), (1.56, 64, 0.62), (2.48, 62, 0.75)],
        [(0.13, 61, 1.29), (2.36, 64, 0.47), (3.51, 67, 0.30)],
    ]
    bass_patterns = [
        [(0, 0, 0.44), (0.72, 12, 0.22), (1.5, 7, 0.42), (2.26, 0, 0.36), (2.99, 12, 0.27), (3.49, 7, 0.33)],
        [(0, 0, 0.66), (1.25, 7, 0.25), (1.74, 12, 0.43), (2.5, 0, 0.60), (3.49, 7, 0.33)],
        [(0, 0, 0.39), (0.74, 7, 0.36), (1.50, 12, 0.57), (2.49, 0, 0.41), (3.24, 7, 0.44)],
    ]
    for b, name in enumerate(harmony):
        root, notes = CHORDS[name]
        q = 4 * b
        middle = 16 <= b < 24
        for at, interval, hold in bass_patterns[b % 3]:
            if b in (0, 1, 22, 31) and interval == 12:
                continue
            s.play("rubber", q + at, root + interval, hold, 0.51 if interval == 0 else 0.33, -0.045, 0.07)
        pattern = (0.5, 2.48, 3.72) if b % 2 == 0 else (0.72, 1.48, 2.74)
        for i, at in enumerate(pattern):
            if (middle or b >= 30) and i == 2:
                continue
            chord(s, q + at, notes, "mute", 0.36 if i == 1 else 0.24, 0.118, 0.49)
        if b >= 2:
            melody = lift[b - 16] if middle else lead[b % 8]
            line(
                s,
                b,
                "horn" if middle else "keys",
                melody,
                0.186 if middle else 0.223,
                0.16 if middle else -0.19,
                0.21,
            )
        if b in (7, 11, 15, 23, 27):
            line(
                s,
                b,
                "drop",
                [(1.76, notes[1] + 12, 0.23), (2.50, notes[2] + 12, 0.24), (3.26, notes[1] + 12, 0.35)],
                0.117,
                0.47,
                0.29,
            )
        kick_times = [0, 1.5, 2.76] if b % 2 == 0 else [0, 0.75, 2, 3.47]
        if middle:
            kick_times = [0, 2.52]
        for i, at in enumerate(kick_times):
            s.kit("kick", q + at, 0.60 if not i else 0.46)
        for at in [2] if 16 <= b < 20 else [1, 3]:
            s.kit("snare", q + at, 0.40, -0.12, 0.17)
        for i in range(8):
            if b in (0, 15, 31) and i > 5:
                continue
            s.kit("shaker", q + i * 0.5 + 0.015 * (i % 2), 0.123 if i % 2 else 0.083, 0.35, 0.10)
        if b % 4 == 3:
            s.kit("tom", q + 3.49, 0.27, -0.32, 0.16)
            if b not in (15, 31):
                s.kit("knock", q + 3.77, 0.17, 0.39, 0.20)
        if 24 <= b < 30:
            s.play("keys", q + 2.76, notes[2] + 12, 0.39, 0.079, 0.42, 0.26)
    return s, 0.62, -18.3


def iron():
    s = Session(112, 28, 1541)
    harmony = (
        "D5 D5 Eb6 D5 Bb5 C5 Gm9 A7 D5 Eb6 D5 C5 Bb5 Gm9 Eb6 A7 Bb5 F6 Gm9 A7 D5 D5 Eb6 C5 Bb5 Gm9 D5 A7"
    ).split()
    theme = [
        [(0, 50, 0.62), (0.80, 57, 0.69), (1.66, 55, 0.51), (2.55, 52, 0.85)],
        [(0.18, 50, 1.72), (2.74, 53, 0.70)],
        [(0.08, 51, 0.88), (1.37, 55, 0.56), (2.30, 58, 1.11)],
        [(0.23, 57, 0.82), (1.37, 53, 0.50), (2.26, 50, 1.17)],
        [(0.02, 53, 1.00), (1.54, 50, 0.54), (2.41, 46, 1.07)],
        [(0.16, 48, 0.74), (1.24, 55, 0.59), (2.35, 52, 1.13)],
        [(0.12, 50, 0.72), (1.18, 53, 0.61), (2.17, 55, 1.22)],
        [(0.07, 52, 0.63), (1.07, 49, 0.75), (2.39, 45, 1.12)],
    ]
    for b, name in enumerate(harmony):
        root, notes = CHORDS[name]
        q = 4 * b
        bridge = 16 <= b < 20
        # The two low drums divide the pulse 3+3+2 against a held bowed melody.
        for i, at in enumerate([0, 1.5, 3]):
            if b in (1, 17, 27) and i == 2:
                continue
            s.kit("drum" if not i else "tom", q + at, [0.58, 0.36, 0.31][i], [-0.15, 0.17, -0.20][i], 0.32)
        if b % 4 == 3 and not bridge:
            s.kit("boot", q + 3.53, 0.30, 0.15, 0.26)
            if b in (7, 15, 23):
                s.kit("knock", q + 3.79, 0.18, -0.35, 0.31)
        s.play("cello", q, root, 1.48 if not bridge else 2.34, 0.36, -0.15, 0.22)
        if b % 2 == 0:
            s.play("cello", q + 2.09, root + 7, 1.28, 0.213, 0.18, 0.22)
        if b > 1 and b != 27:
            arpeggio = [
                (0, root + 12, 0.49),
                (0.76, root + 19, 0.29),
                (1.49, notes[1], 0.49),
                (2.32, root + 12, 0.36),
                (3.00, notes[2], 0.47),
            ]
            if b % 3 == 1:
                arpeggio = [
                    (0.51, root + 12, 0.37),
                    (1.51, root + 19, 0.69),
                    (2.72, notes[2], 0.39),
                    (3.47, root + 12, 0.39),
                ]
            for i, (at, p, hold) in enumerate(arpeggio):
                if bridge and i % 2:
                    continue
                s.play("wire", q + at, p, hold, 0.27 if i % 2 == 0 else 0.18, 0.29, 0.33)
        if 4 <= b < 16 or 20 <= b < 27:
            phrase = theme[(b - 4) % 8] if b >= 20 else theme[b % 8]
            line(s, b, "cello", phrase, 0.290, -0.23, 0.27)
        elif bridge:
            s.play("cello", q + 0.15, notes[1] + 5, 2.58, 0.188, 0.22, 0.32)
            line(s, b, "wire", [(1.55, notes[2] + 5, 0.68), (2.74, notes[1] + 5, 0.65)], 0.209, -0.28, 0.34)
        else:
            s.play("wire", q + 2.37, notes[1] + 5, 0.83, 0.202, 0.32, 0.36)
        if b in (7, 11, 15, 21, 25):
            s.play("wire", q + 3.50, notes[1] + 7, 0.35, 0.106, -0.48, 0.28)
        if 20 <= b < 26:
            s.kit("knock", q + 0.77, 0.145, 0.34, 0.24)
            s.kit("boot", q + 2.48, 0.175, 0.06, 0.26)
    return s, 1.05, -19.1


def encoder():
    if os.environ.get("FFMPEG"):
        return os.environ["FFMPEG"]
    try:
        import imageio_ffmpeg

        return imageio_ffmpeg.get_ffmpeg_exe()
    except ImportError:
        return shutil.which("ffmpeg") or "ffmpeg"


def loudness(exe, path):
    cmd = [
        exe,
        "-hide_banner",
        "-nostdin",
        "-i",
        str(path),
        "-af",
        "loudnorm=print_format=json",
        "-f",
        "null",
        "-",
    ]
    log = subprocess.run(cmd, stdout=subprocess.DEVNULL, stderr=subprocess.PIPE, check=True).stderr.decode(
        errors="replace"
    )
    return json.loads(re.findall(r'\{[^{}]+"input_i"[^{}]+\}', log)[-1])


def render(name, build, destination, exe):
    session, room, target_level = build()
    mix = session.master(room)
    with tempfile.TemporaryDirectory(prefix="sewer-scores-") as tmp:
        wave = Path(tmp) / "mix.wav"
        wavfile.write(wave, RATE, mix)
        stats = loudness(exe, wave)
        gain_db = min(target_level - float(stats["input_i"]), -2.2 - float(stats["input_tp"]))
        wavfile.write(wave, RATE, (mix * 10 ** (gain_db / 20)).astype("float32"))
        target = destination / (name + ".ogg")
        subprocess.run(
            [
                exe,
                "-nostdin",
                "-loglevel",
                "error",
                "-y",
                "-i",
                str(wave),
                "-map_metadata",
                "-1",
                "-c:a",
                "libvorbis",
                "-q:a",
                "5",
                "-metadata",
                "TITLE=" + name,
                "-metadata",
                "COMPOSER=Sewer Shift",
                str(target),
            ],
            check=True,
        )
        stats = loudness(exe, target)
        print(
            f"{name}: {session.length / RATE:.3f}s, {60 / session.beat:.0f} BPM, {session.bars} bars, "
            f"{stats['input_i']} LUFS-I, {stats['input_tp']} dBTP",
            flush=True,
        )


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("titles", nargs="*")
    args = parser.parse_args()
    scores = {"station": station, "current": current, "iron": iron}
    destination = Path(__file__).resolve().parents[2] / "music"
    destination.mkdir(exist_ok=True)
    for title in args.titles or scores:
        if title not in scores:
            parser.error("unknown title " + title)
        render(title, scores[title], destination, encoder())
