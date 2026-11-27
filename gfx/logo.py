"""Adapt Tony's CONTACTO 2010 logo for a dark SMS title screen (white lettering, blue orbit + plate)."""
import os
import numpy as np
from PIL import Image
from scipy import ndimage
HERE = os.path.dirname(os.path.abspath(__file__))
LOGO = os.path.join(HERE, '..', 'ref', 'logo.webp')


def logo_rgb(width=240):
    im = Image.open(LOGO).convert('RGBA')
    a = np.array(im).astype(float)
    rgb, al = a[..., :3], a[..., 3]
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    lum = rgb.mean(2)
    whiteish = (lum > 200) | (al < 40)
    lab, n = ndimage.label(whiteish)
    border = set(np.unique(np.r_[lab[0], lab[-1], lab[:, 0], lab[:, -1]])) - {0}
    bg = np.isin(lab, list(border)) | (al < 40)
    digits = whiteish & ~bg
    navy = (lum < 70) & ~bg
    blue = ~bg & ~navy & ~digits
    H, W = lum.shape
    out = np.zeros_like(rgb)
    yy = np.arange(H)[:, None] / H
    # lettering: bright, slightly cool gradient top -> bottom
    grad = np.dstack([255 - 90 * yy, 255 - 60 * yy, 255 - 10 * yy]) * np.ones((1, W, 1))
    out[navy] = grad[navy]
    out[digits] = (255, 255, 255)
    out[blue] = rgb[blue]
    h = int(round(width * H / W))
    small = np.array(Image.fromarray(out.astype(np.uint8)).resize((width, h), Image.LANCZOS)).astype(float)
    letters = np.array(Image.fromarray((navy * 255).astype(np.uint8)).resize((width, h), Image.BILINEAR)) > 100
    mask = np.array(Image.fromarray((~bg * 255).astype(np.uint8)).resize((width, h), Image.BILINEAR)) > 90
    # dark-blue outline around the letters so they read on the starfield
    ring = ndimage.binary_dilation(letters, iterations=1) & ~letters
    small[ring & ~(np.array(Image.fromarray((blue * 255).astype(np.uint8)).resize((width, h))) > 120)] = (0, 0, 120)
    mask |= ring
    small[~mask] = 0
    return small, mask


# ---------------------------------------------------------------- hand-drawn logo
# Redrawn from scratch (no photo crop): heavy italic lettering, a two-tone orbit and a
# blue plate for "2010". Drawn at 4x and box-reduced so edges stay clean on the SMS.
FONT = '/usr/share/fonts/truetype/google-fonts/ofl/montserrat/Montserrat-Italic[wght].ttf'


def _font(size, weight=800):
    from PIL import ImageFont
    f = ImageFont.truetype(FONT, size)
    try:
        f.set_variation_by_axes([weight])
    except Exception:
        pass
    return f


def _fit(text, width, weight=800):
    from PIL import ImageDraw
    lo, hi = 10, 400
    while lo < hi:
        mid = (lo + hi + 1) // 2
        f = _font(mid, weight)
        if f.getlength(text) <= width:
            lo = mid
        else:
            hi = mid - 1
    return _font(lo, weight)


def logo_drawn(width=240):
    from PIL import ImageDraw
    S = 4                                   # supersampling against the final width
    W, H = 240 * S, 80 * S
    k = W / 960.0                           # design canvas is 960x320
    def p(x, y):
        return (x * k, y * k)
    lay = Image.new('RGBA', (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(lay)
    # orbit: two-tone ring, tilted, passing behind the lettering
    ring = Image.new('RGBA', (W, H), (0, 0, 0, 0))
    rd = ImageDraw.Draw(ring)
    bb = (80 * k, 40 * k, 560 * k, 280 * k)
    wdt = int(24 * k)
    rd.arc(bb, 196, 344, fill=(70, 170, 245, 255), width=wdt)   # upper arc: light blue
    rd.arc(bb, 16, 164, fill=(12, 70, 170, 255), width=wdt)     # lower arc: deep blue
    ring = ring.rotate(12, resample=Image.BICUBIC, center=(320 * k, 160 * k))
    lay.alpha_composite(ring)
    # plate for "2010"
    plate = [p(628, 112), p(940, 104), p(918, 222), p(640, 228)]
    d.polygon(plate, fill=(22, 98, 214, 255))
    d.line(plate + [plate[0]], fill=(120, 196, 250, 255), width=int(4 * k))
    # digits
    fd = _fit('2010', 250 * k, 900)
    bx = d.textbbox((0, 0), '2010', font=fd)
    tx = 640 * k + (290 * k - (bx[2] - bx[0])) / 2 - bx[0]
    ty = 166 * k - (bx[3] - bx[1]) / 2 - bx[1]
    d.text((tx, ty), '2010', font=fd, fill=(255, 255, 255, 255),
           stroke_width=int(3 * k), stroke_fill=(8, 24, 60, 255))
    # CONTACTO lettering: light face, navy outline, blue drop shadow
    word = 'CONTACTO'
    fw = _fit(word, 588 * k, 800)
    wb = d.textbbox((0, 0), word, font=fw)
    wx = 33 * k - wb[0]
    wy = 161 * k - (wb[1] + wb[3]) / 2
    d.text((wx + 5 * k, wy + 5 * k), word, font=fw, fill=(12, 70, 170, 255),
           stroke_width=int(6 * k), stroke_fill=(12, 70, 170, 255))
    d.text((wx, wy), word, font=fw, fill=(236, 248, 255, 255),
           stroke_width=int(6 * k), stroke_fill=(8, 22, 56, 255))
    small = lay.resize((240, 80), Image.BOX)
    a = np.array(small).astype(float)
    mask = a[..., 3] >= 128
    rgb = a[..., :3].copy()
    rgb[~mask] = 0
    return rgb, mask
