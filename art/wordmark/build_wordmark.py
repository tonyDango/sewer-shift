"""Build the title directly from the in-game font, preserving its original curves.

From the project root run python art/wordmark/build_wordmark.py [preview.png].
The marker face is Maoken Assorted Sans v1.70, see ui/type/OFL.txt.
"""
import sys
from pathlib import Path

from fontTools.pens.svgPathPen import SVGPathPen
from fontTools.ttLib import TTFont

FONT = "ui/type/MaokenAssortedSans.ttf"
OUT = "ui/wordmark.svg"
TEXT = "又是类涂"
# Angle and baseline offset, with slight variations like a hand-lettered sign.
PLACEMENT = [(-4, 10), (2, -14), (-2, 15), (3, -8)]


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
    glyphs = font.getGlyphSet()
    cmap = font.getBestCmap()
    layers = [[], []]
    for i, ch in enumerate(TEXT):
        rotation, shift = PLACEMENT[i]
        pen = SVGPathPen(glyphs)
        glyphs[cmap[ord(ch)]].draw(pen)
        path = pen.getCommands()
        transform = f"translate({i * 932},{994 + shift}) rotate({rotation} 510 -380) scale(1 -1)"
        layers[0].append(f'<path transform="{transform} translate(17,-34)" d="{path}"/>')
        layers[1].append(f'<path transform="{transform}" d="{path}"/>')
    svg = f"""<svg xmlns="http://www.w3.org/2000/svg" width="1112" height="315" viewBox="0 0 4448 1260">
<title>{TEXT}</title>
<metadata>Maoken Assorted Sans v1.70, ZERO子 and Umihotaru, SIL OFL 1.1. See ui/type/OFL.txt.</metadata>
<g fill="#08100e" stroke="#08100e" stroke-width="42" stroke-linejoin="round">{"".join(layers[0])}</g>
<g fill="#f7edd6">{"".join(layers[1])}</g>
{face_svg(3880, 170)}
</svg>
"""
    Path(OUT).write_bytes(svg.encode("utf-8"))
    if len(sys.argv) > 1:
        preview(sys.argv[1])


def preview(png):
    import cairosvg  # optional
    cairosvg.svg2png(url=OUT, write_to=png, output_width=1400)


if __name__ == "__main__":
    main()
