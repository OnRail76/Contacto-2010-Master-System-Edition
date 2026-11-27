"""Render sprite sheet preview (on a dark backdrop, scaled)."""
import sys, os
sys.path.insert(0, os.path.dirname(__file__))
from PIL import Image, ImageDraw
from pal import SPAL, SCH, rgb
import sprites as S

def img(grid, bg=(8, 12, 30)):
    h, w = len(grid), len(grid[0])
    im = Image.new('RGB', (w, h), bg)
    for y, r in enumerate(grid):
        assert len(r) == w, (r, w)
        for x, ch in enumerate(r):
            if ch != '.':
                im.putpixel((x, y), rgb(SPAL[SCH.index(ch)]))
    return im

def sheet(items, out, scale=5, cols=8):
    cell = 34
    rowsn = (len(items) + cols - 1) // cols
    W = Image.new('RGB', (cols * cell * scale, rowsn * (cell + 6) * scale), (8, 12, 30))
    d = ImageDraw.Draw(W)
    for i, (n, g) in enumerate(items):
        im = img(g).resize((len(g[0]) * scale, len(g) * scale), Image.NEAREST)
        x = (i % cols) * cell * scale; y = (i // cols) * (cell + 6) * scale
        W.paste(im, (x + 4, y + 4))
        d.text((x + 4, y + (cell + 1) * scale), n, fill=(200, 200, 200))
    W.save(out)

if __name__ == '__main__':
    allitems = list(S.COMMON)
    seen = set(n for n, _ in allitems)
    for k in sorted(S.PHASE_SETS):
        for n, g in S.PHASE_SETS[k]:
            if n not in seen:
                seen.add(n); allitems.append((n, g))
    sheet(allitems, sys.argv[1] if len(sys.argv) > 1 else '/home/claude/view/sheet.png', scale=4, cols=10)
