"""Rebuild the archived pre-v5.10 faces, outside the Godot project import. Run from repo root.
Requires Pillow, numpy, opencv-python and fonttools. Source faces are bundled under OFL.
Hand-lettered paths use pairs of hexadecimal grid coordinates, top left to bottom right.
"""

from pathlib import Path
import math
import re
import subprocess

import cv2
import numpy as np
from PIL import Image, ImageDraw, ImageFont
from fontTools.fontBuilder import FontBuilder
from fontTools.pens.ttGlyphPen import TTGlyphPen
from fontTools.ttLib import TTFont

BASE = Path(__file__).resolve().parent
SOURCES = [BASE / "ZCOOLXiaoWei-Regular.ttf", BASE / "StationLedgerSerif.ttf"]
# The broad nib follows the brush path. Ends of long strokes flick up and taper.
SIGNS = {
    "更": "21d1 4383c3 c3b8 4389b8 4348 4666b6 8188795a3c1d 398abcde",
    "衣": "6183 24d3 84765a2b 666c6e9c 9698c6 8599bbde",
    "设": "2133 1454555c89 7282b2 b2b6d6 727566 6787c7 c7a9896b4d 799bbbde",
    "置": "2141d1 c1c4 2224c4 5154 9194 1676d5 8278 3978b8 b8bc 383c 3a7aba 3c7cbc 1e8ddd",
    "纪": "411543 64592766 182659 1c6a 82d2d7 86c6 868c9dddde",
    "录": "4383b2 b2b7 4575b5 1787d7 878d7e6d 396b 6a4c2d b9aaba 99bbde",
    "操": "311d 1454 183752 6171b1 b1b4 6164b4 56668689895956 a6d6d9a9a6 4babeb 999e 9b7d5e abcded",
    "作": "611622 434e 917454 7585e4 858e 8898d8 8bcb",
    "速": "2143 1555555a3b 8a8c 6272d2 6569c9c565 948e 696ac7 9acbdb 1d3b6daded",
    "查": "8188 2474d3 7475592a 8585a7d8 4979b8 b8bc 494cbc 4a8aba 1e8ddd",
    "退": "2143 1454555a3b 6272c2c7 626c8a 6585c5 6767b7 c8aa 88aacc 1d3b7daded",
    "出": "818d 353959b8 b8b4 1a1d8cdd ddd9",
}
DIGITS = [
    "4171a3ac8e4e2c2341",
    "3471818e 4ebe",
    "234183a5a7582dae",
    "224183a3a58668 6886a8ab8d4e2c",
    "929e 9282262aaa",
    "b232286797aaac8e4e2c",
    "a2825447282b4e8eab998747",
    "22b2a4584e",
    "4181a3a5876947272341 69492b2c4e8eacaa8769",
    "a787474524234181a3a8 a8abad8e5e",
]
# Compact numeric signs use a square-shouldered, open-counter construction.
FILES = (
    subprocess.check_output(["git", "ls-files", "--cached", "--others", "--exclude-standard", "*.gd", "*.tscn"]).decode().splitlines()
)
text = "".join(Path(p).read_text("utf-8-sig") for p in FILES if not p.startswith("tools/"))
chars = set(re.findall(r"[\u3000-\u9fff\uff01-\uffef]", text)) | set(
    chr(i) for i in range(32, 127)
)
chars.update("∞—–·×…°％「」『』、。；：！？，【】〈〉／←→↑↓　")
cmaps = [TTFont(f).getBestCmap() for f in SOURCES]
faces = [ImageFont.truetype(str(f), 160) for f in SOURCES]


def nib(image, paths):
    for stroke in paths.split():
        points = [
            (22 + int(stroke[i], 16) * 9, 22 + int(stroke[i + 1], 16) * 9)
            for i in range(0, len(stroke), 2)
        ]
        for i, (p, q) in enumerate(zip(points, points[1:])):
            a, b = np.array(p), np.array(q)
            for k in range(14):
                t = k / 13
                center = tuple(np.rint(a * (1 - t) + b * t).astype(int))
                width = 7 if i < len(points) - 2 else int(7 - 2 * t * t)
                cv2.ellipse(image, center, (width + 1, width), -28, 0, 360, 255, -1)


def build(display):
    family = "Sluice Signcut" if display else "Sluice Ink"
    glyphs = {".notdef": TTGlyphPen(None).glyph()}
    metrics = {".notdef": (1000, 0)}
    cmap = {}
    for ch in sorted(chars):
        code = ord(ch)
        src = next((i for i, m in enumerate(cmaps) if code in m), None)
        if src is None and ch != "∞":
            continue
        face = faces[src or 0]
        img = Image.new("L", (230, 220))
        ImageDraw.Draw(img).text((20, 160), ch, font=face, fill=255, anchor="ls")
        mask = np.asarray(img).copy()
        adv = round(face.getlength(ch) * 6.25)
        if ch == "回":
            # The XiaoWei source maps this character to a solid block. Cut both
            # enclosures explicitly, preserving the open counters at HUD sizes.
            mask.fill(0)
            for points, ink in [
                ([(32,28),(165,25),(163,152),(30,155)],255),
                ([(46,42),(149,40),(148,137),(45,139)],0),
                ([(65,59),(132,58),(130,121),(64,122)],255),
                ([(79,73),(117,72),(116,107),(78,108)],0),
            ]:
                cv2.fillPoly(mask,[np.array(points,np.int32)],ink)
            adv=1000
        elif ch == "∞":
            mask.fill(0)
            angles = np.linspace(0, 2 * math.pi, 97)
            curve = np.column_stack(
                (96 + 61 * np.sin(angles), 105 + 29 * np.sin(2 * angles))
            )
            cv2.polylines(mask, [curve.astype("int32")], True, 255, 11)
            adv = 990
        elif ch in "0123456789" or display and ch in SIGNS:
            mask.fill(0)
            nib(mask, SIGNS[ch] if ch in SIGNS else DIGITS[int(ch)])
            if ch.isascii():
                mask = cv2.warpAffine(
                    mask, np.float32([[0.76, 0, -3], [0, 0.86, 13]]), (230, 220)
                )
                adv = 685
            else:
                adv = 1000
        else:
            # Ink swell and chisel facets differ between small ticket print and large enamel type.
            mask = cv2.dilate(
                mask,
                cv2.getStructuringElement(
                    cv2.MORPH_ELLIPSE, (8, 6) if display else (4, 4)
                ),
            )
            if display and 0x4E00 <= code <= 0x9FFF:
                for y in range(60 + code % 9, 108, 7):
                    xs = np.flatnonzero(mask[y] > 180)
                    if len(xs) < 12:
                        continue
                    k = int(xs[-1])
                    if np.count_nonzero(mask[y, k - 9 : k] > 180) >= 7:
                        cv2.line(mask, (k - 7, y + 3), (k + 2, y - 2), 0, 3)
                        break
        contours, _ = cv2.findContours(
            (mask > 95).astype("uint8"), cv2.RETR_LIST, cv2.CHAIN_APPROX_SIMPLE
        )
        pen = TTGlyphPen(None)
        left = 9999
        for contour in contours:
            polygon = cv2.approxPolyDP(contour, 1.65 if display else 0.9, True)[:, 0]
            if len(polygon) < 3:
                continue
            pts = []
            for x, y in polygon[::-1]:
                height = (160 - int(y)) * 6.25
                flare = (0.068 if display else 0.027) * height
                xx = round((int(x) - 20) * 6.25 + flare + 2.8 * math.sin(y / 24))
                pts.append((xx, round(height + 3.5 * math.sin(x / 28))))
                left = min(left, xx)
            pen.moveTo(pts[0])
            for pt in pts[1:]:
                pen.lineTo(pt)
            pen.closePath()
        name = f"uni{code:04X}"
        cmap[code] = name
        glyphs[name] = pen.glyph()
        metrics[name] = (adv, left if left != 9999 else 0)
    fb = FontBuilder(1000, isTTF=True)
    fb.setupGlyphOrder(list(glyphs))
    fb.setupCharacterMap(cmap)
    fb.setupGlyf(glyphs)
    fb.setupHorizontalMetrics(metrics)
    fb.setupHorizontalHeader(ascent=890, descent=-150)
    fb.setupNameTable(
        dict(
            familyName=family,
            styleName="Regular",
            psName=family.replace(" ", "") + "-Regular",
            fullName=family,
            uniqueFontIdentifier=family + " 1.0",
            version="Version 1.0",
            copyright="OFL 1.1. ZCOOL XiaoWei Project Authors (2018), Adobe (2017-2023), Sewer Shift contributors.",
        )
    )
    fb.setupOS2(
        sTypoAscender=890, sTypoDescender=-150, usWinAscent=1040, usWinDescent=230
    )
    fb.font.recalcTimestamp = False
    fb.font["head"].created = fb.font["head"].modified = 3847737600
    fb.setupPost()
    fb.setupMaxp()
    fb.save(BASE / (family.replace(" ", "") + ".ttf"))
    for px in (16, 22, 42):
        rendered = ImageFont.truetype(BASE / (family.replace(" ", "") + ".ttf"), px).getmask("回")
        bitmap = np.asarray(rendered).reshape(rendered.size[::-1])
        counters, _ = cv2.findContours((bitmap > 120).astype("uint8"), cv2.RETR_TREE, cv2.CHAIN_APPROX_SIMPLE)
        assert len(counters) == 4, (family, px, "回 lost an enclosure")
    missing = [c for c in chars if "\u4e00" <= c <= "\u9fff" and ord(c) not in cmap]
    assert not missing, missing
    print(family, len(cmap))


if __name__ == "__main__":
    build(False)
    build(True)
