"""Builds ui/wordmark.svg: stencil-cut station lettering for 又是类涂 plus a
hand-drawn vomiting face. Run from the repository root:

    python art/wordmark/build_wordmark.py [preview.png]

Glyph outlines come from ui/type/StationLedgerSerif.ttf (Noto Serif SC
Semibold subset, SIL OFL 1.1). Every point is pushed through a slow wobble so
the letters read as painted through a cut stencil, and bridges are masked out
of each character the way a sign shop's stencil leaves them.
"""
import math
import sys
from fontTools.ttLib import TTFont
from fontTools.pens.basePen import BasePen

FONT = "ui/type/StationLedgerSerif.ttf"
OUT = "ui/wordmark.svg"
TEXT = "又是类涂"
# advance, rotation (deg), baseline shift, scale
SET = [(930, -3.2, 10, 1.00), (900, 1.6, -18, 1.04), (905, -1.4, 6, 0.98), (950, 2.4, -6, 1.02)]
# Stencil bridges per glyph in font units: (x, y, w, h, angle).
BRIDGES = {
    "又": [(300, 300, 54, 260, -40), (480, 690, 54, 140, 0)],
    "是": [(500, 650, 54, 300, 0), (690, 160, 54, 200, 30)],
    "类": [(500, 180, 54, 220, 0), (500, 640, 54, 200, 0)],
    "涂": [(130, 330, 230, 50, -50), (640, 150, 54, 220, 0), (640, 720, 54, 160, 0)],
}


class FlatPen(BasePen):
    def __init__(self, glyphset):
        super().__init__(glyphset)
        self.contours = []
        self.cur = None

    def _moveTo(self, p):
        self.cur = [p]
        self.contours.append(self.cur)

    def _lineTo(self, p):
        a = self.cur[-1]
        n = max(1, int(math.dist(a, p) / 18))
        for i in range(1, n + 1):
            t = i / n
            self.cur.append((a[0] + (p[0] - a[0]) * t, a[1] + (p[1] - a[1]) * t))

    def _curveToOne(self, p1, p2, p3):
        p0 = self.cur[-1]
        n = max(4, int((math.dist(p0, p1) + math.dist(p1, p2) + math.dist(p2, p3)) / 14))
        for i in range(1, n + 1):
            t = i / n
            u = 1 - t
            self.cur.append((u**3 * p0[0] + 3 * u * u * t * p1[0] + 3 * u * t * t * p2[0] + t**3 * p3[0],
                             u**3 * p0[1] + 3 * u * u * t * p1[1] + 3 * u * t * t * p2[1] + t**3 * p3[1]))

    def _qCurveToOne(self, p1, p2):
        p0 = self.cur[-1]
        n = max(4, int((math.dist(p0, p1) + math.dist(p1, p2)) / 14))
        for i in range(1, n + 1):
            t = i / n
            u = 1 - t
            self.cur.append((u * u * p0[0] + 2 * u * t * p1[0] + t * t * p2[0],
                             u * u * p0[1] + 2 * u * t * p1[1] + t * t * p2[1]))

    def _closePath(self):
        pass


def wobble(x, y, seed):
    a = 2.6 * math.sin(x * 0.009 + y * 0.004 + seed) + 1.6 * math.sin(y * 0.061 - x * 0.017 + seed * 2.1)
    b = 2.6 * math.sin(y * 0.010 - x * 0.003 + seed * 1.7) + 1.6 * math.sin(x * 0.057 + y * 0.021 + seed * 0.6)
    return x + a, y + b


def path_for(contours, seed):
    parts = []
    for c in contours:
        pts = [wobble(x, y, seed) for x, y in c]
        parts.append("M" + " L".join(f"{x:.1f},{-y:.1f}" for x, y in pts) + " Z")
    return " ".join(parts)


def face_svg(x, y):
    # A sick little face, eyes screwed shut, spraying the same water-light green.
    return f'''<g transform="translate({x},{y})">
  <path d="M-8,412 C-30,250 70,96 236,92 C420,88 520,228 510,392 C500,560 380,672 236,676 C84,680 8,560 -8,412 Z" fill="#0b1513" transform="translate(16,22)"/>
  <path d="M-8,412 C-30,250 70,96 236,92 C420,88 520,228 510,392 C500,560 380,672 236,676 C84,680 8,560 -8,412 Z" fill="#e7c65a" stroke="#0b1513" stroke-width="26"/>
  <path d="M60,300 C110,250 190,240 236,250" fill="none" stroke="#f4dc86" stroke-width="22" stroke-linecap="round"/>
  <path d="M98,318 L176,356 L104,400" fill="none" stroke="#0b1513" stroke-width="30" stroke-linecap="round" stroke-linejoin="round"/>
  <path d="M398,312 L318,352 L392,398" fill="none" stroke="#0b1513" stroke-width="30" stroke-linecap="round" stroke-linejoin="round"/>
  <path d="M160,480 C200,452 290,452 330,486 C318,540 280,566 246,566 C206,566 168,536 160,480 Z" fill="#0b1513"/>
  <path d="M196,520 C210,600 160,690 196,800 C214,850 270,860 300,820 C330,770 270,700 300,620 C318,566 300,520 290,512 Z" fill="#76e8cf" stroke="#0b1513" stroke-width="22" stroke-linejoin="round"/>
  <path d="M238,560 C236,620 222,690 246,760" fill="none" stroke="#d9fff4" stroke-width="16" stroke-linecap="round"/>
  <circle cx="360" cy="840" r="34" fill="#76e8cf" stroke="#0b1513" stroke-width="16"/>
  <circle cx="140" cy="880" r="22" fill="#76e8cf" stroke="#0b1513" stroke-width="14"/>
</g>'''


def main():
    font = TTFont(FONT)
    gs = font.getGlyphSet()
    cmap = font.getBestCmap()
    defs = []
    body = []
    shadow = []
    x = 40
    for i, ch in enumerate(TEXT):
        adv, rot, shift, scale = SET[i]
        pen = FlatPen(gs)
        gs[cmap[ord(ch)]].draw(pen)
        d = path_for(pen.contours, seed=i * 2.7 + 1.3)
        mask = f"cut{i}"
        cuts = "".join(
            f'<rect x="{bx - bw / 2}" y="{-by - bh / 2}" width="{bw}" height="{bh}" transform="rotate({ang} {bx} {-by})" fill="black"/>'
            for bx, by, bw, bh, ang in BRIDGES[ch])
        defs.append(f'<mask id="{mask}" maskUnits="userSpaceOnUse" x="-200" y="-1200" width="1400" height="1600"><rect x="-200" y="-1200" width="1400" height="1600" fill="white"/>{cuts}</mask>')
        tf = f"translate({x},{960 + shift}) rotate({rot} 450 -400) scale({scale})"
        shadow.append(f'<g transform="{tf} translate(22,26)"><path d="{d}" fill="#08100e" mask="url(#{mask})"/></g>')
        body.append(f'<g transform="{tf}"><path d="{d}" fill="#f1e8d0" mask="url(#{mask})"/></g>')
        x += adv
    width = x + 700
    svg = f'''<svg xmlns="http://www.w3.org/2000/svg" width="{width // 4}" height="{1260 // 4}" viewBox="0 0 {width} 1260">
<title>又是类涂</title>
<desc>七号泵站搪瓷站牌上的镂空字标与一张呕吐脸。</desc>
<metadata>Letterforms traced from Noto Serif SC Semibold (StationLedgerSerif subset), Copyright 2017-2023 Adobe, SIL Open Font License 1.1. Wobble, stencil bridges and the face are drawn by build_wordmark.py.</metadata>
<defs>{"".join(defs)}</defs>
{"".join(shadow)}
{"".join(body)}
{face_svg(x + 140, 170)}
</svg>
'''
    open(OUT, "w", encoding="utf-8").write(svg)
    print(OUT, width, "x 1180")
    if len(sys.argv) > 1:
        preview(sys.argv[1])


def preview(png):
    import cairosvg  # optional
    cairosvg.svg2png(url=OUT, write_to=png, output_width=1400)


if __name__ == "__main__":
    main()
