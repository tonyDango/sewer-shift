"""Check type coverage, counter shapes and the HUD timer. Requires fonttools and Pillow."""

import subprocess
from pathlib import Path

from fontTools.ttLib import TTFont
from PIL import ImageFont

ROOT = Path(__file__).resolve().parents[2]
FACE = ROOT / "ui/type/ShiftSansSC.ttf"


def counters(size):
    """Count fully enclosed regions in the rasterized glyph, including at small sizes."""
    mask = ImageFont.truetype(str(FACE), size).getmask("回", mode="L")
    w, h = mask.size
    pixels = {(x, y) for y in range(h) for x in range(w) if mask[y * w + x] < 128}
    total = 0
    while pixels:
        stack = [pixels.pop()]
        inside = True
        while stack:
            x, y = stack.pop()
            if x in (0, w - 1) or y in (0, h - 1):
                inside = False
            for point in ((x - 1, y), (x + 1, y), (x, y - 1), (x, y + 1)):
                if point in pixels:
                    pixels.remove(point)
                    stack.append(point)
        total += inside
    return total


def main():
    paths = (
        subprocess.check_output(
            ["git", "ls-files", "-z", "*.gd", "*.tscn", "*.tres", "*.json", "*.csv", "*.cpp", "*.h", "*.inl"],
            cwd=ROOT,
        )
        .decode()
        .split("\0")
    )
    chars = set()
    for path in paths:
        if path and not path.startswith(("tools/", "art/")):
            chars.update((ROOT / path).read_text("utf-8-sig"))
    with TTFont(FACE) as font:
        cmap = font.getBestCmap()
        missing = sorted(c for c in chars if ord(c) > 32 and ord(c) not in cmap)
        assert not missing, f"Missing characters: {''.join(missing)}"
        widths = {font["hmtx"][cmap[ord(c)]][0] for c in "0123456789"}
        assert len(widths) == 1, "Timer digits must be tabular"
    for size in (12, 14, 16, 18, 19, 22, 28, 32, 48):
        assert counters(size) == 2, f"Lost a counter in 回 at {size}px"
    print(
        f"Type checks passed, {len(chars)} unique source characters, {len(cmap)} font entries"
    )


if __name__ == "__main__":
    main()
