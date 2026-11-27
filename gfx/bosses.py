"""Boss artwork: crops of Tony's phase illustrations, masked, converted to SMS tiles."""
import numpy as np
from scipy import ndimage
from conv import load
F = '/home/claude/in/zip/CONTACTO_2010/Fases/Fase_0%d.png'
import os
if os.environ.get('CONTACTO_ART'):
    F = os.environ['CONTACTO_ART'] + '/Fase_0%d.png'


def _fill(mask, close=2):
    m = ndimage.binary_closing(mask, iterations=close)
    m = ndimage.binary_fill_holes(m)
    lab, n = ndimage.label(m)
    if n > 1:
        sizes = ndimage.sum(m, lab, range(1, n + 1))
        keep = [i + 1 for i, s in enumerate(sizes) if s >= sizes.max() * 0.08]
        m = np.isin(lab, keep)
    return m


def boss_image(k):
    """returns (rgb array, mask) at final pixel size - all original procedural art"""
    import bosses2 as B2
    return {2: B2.odisea, 3: B2.bat, 4: B2.hijo, 5: B2.ghost}[k]()


def boss_image_from_art(k):
    """(unused) early tests converting the phase illustrations"""
    if k == 1:
        a = load(F % 1, (1510, 80, 1890, 890), (64, 128))
        r, g, b = a[..., 0], a[..., 1], a[..., 2]
        pinkarc = (r > 150) & (b > 150) & (g < 140)
        m = (a.max(2) > 45)
        m = _fill(m & ~pinkarc, 1) | (m & ~pinkarc)
        m[:, :7] = False
        return a, m
    if k == 2:
        return odisea()
    if k == 3:
        a = load(F % 3, (580, 20, 1880, 500), (144, 64))
        r, g, b = a[..., 0], a[..., 1], a[..., 2]
        ice = (b > r + 25) & (g > r - 10)
        jup = (r > b + 30) & (g > b + 10) & (g > 0.45 * r)
        body = (a.max(2) > 50) & ~ice & ~jup
        m = _fill(body, 2) & ~ice
        m[:22, 100:] = False
        return a, m
    if k == 4:
        return hijo()
    if k == 44:
        a = load(F % 4, (1340, 170, 1910, 900), (88, 112))
        r, g, b = a[..., 0], a[..., 1], a[..., 2]
        skin = (r > 150) & (b > 120)
        eye = (g > 160) & (b > 160)
        m = _fill(skin | eye, 2)
        m = ndimage.binary_dilation(m, iterations=1)
        return a, m
    if k == 5:
        a = load(F % 5, (1060, 20, 1820, 600), (104, 88))
        r, g, b = a[..., 0], a[..., 1], a[..., 2]
        cloud = (r > b + 25)
        m = (a.max(2) > 70) & ~cloud
        m = ndimage.binary_opening(m, iterations=1) | ((b > 170) & ~cloud)
        m = _fill(m, 1) & ~cloud
        return a, m


def odisea():
    """ODISEA II: spherical command module, segmented spine, dish antenna, rear engine,
    infected by organic tendrils. Original pixel art (procedural), 136x80."""
    from PIL import Image, ImageDraw
    import math, random
    W, H, S = 136, 80, 4
    im = Image.new('RGB', (W * S, H * S), (0, 0, 0))
    d = ImageDraw.Draw(im)
    # spine (behind the sphere)
    sy = 44
    for i in range(14):
        x0 = (52 + i * 6) * S
        c = (150, 150, 140) if i % 2 == 0 else (110, 108, 100)
        d.rectangle((x0, (sy - 6) * S, x0 + 5 * S, (sy + 6) * S), fill=c)
        d.rectangle((x0, (sy - 6) * S, x0 + 5 * S, (sy - 4) * S), fill=(200, 200, 190))
        d.rectangle((x0, (sy + 4) * S, x0 + 5 * S, (sy + 6) * S), fill=(70, 66, 60))
    # engine block at the rear
    d.rectangle((118 * S, (sy - 10) * S, 134 * S, (sy + 10) * S), fill=(120, 116, 106))
    d.rectangle((118 * S, (sy - 10) * S, 134 * S, (sy - 7) * S), fill=(190, 186, 176))
    d.rectangle((126 * S, (sy - 6) * S, 135 * S, (sy + 6) * S), fill=(60, 56, 50))
    # mast + dish antenna
    d.rectangle((92 * S, 14 * S, 95 * S, (sy - 6) * S), fill=(120, 116, 106))
    d.ellipse((82 * S, 4 * S, 106 * S, 20 * S), fill=(170, 166, 156))
    d.ellipse((84 * S, 6 * S, 104 * S, 14 * S), fill=(220, 216, 206))
    d.ellipse((76 * S, 12 * S, 84 * S, 20 * S), fill=(150, 146, 136))
    d.ellipse((104 * S, 12 * S, 112 * S, 20 * S), fill=(150, 146, 136))
    im = im.resize((W, H), Image.LANCZOS)
    a = np.array(im).astype(float)
    # sphere with lighting from upper left
    cx, cy, R = 32, 42, 30
    for y in range(H):
        for x in range(W):
            dx, dy = (x + .5 - cx) / R, (y + .5 - cy) / R
            r2 = dx * dx + dy * dy
            if r2 <= 1:
                nz = math.sqrt(1 - r2)
                l = max(0, -dx * .55 - dy * .6 + nz * .6)
                v = 50 + 190 * l
                a[y, x] = (v * 1.0, v * .97, v * .9)
    rnd = random.Random(2)
    # panel lines
    for y in range(14, 72, 7):
        for x in range(4, 62):
            if (x - cx) ** 2 + (y - cy) ** 2 < (R - 1) ** 2 and rnd.random() < .8:
                a[y, x] *= .78
    # dark window band
    for y in range(26, 30):
        for x in range(10, 50):
            if (x - cx) ** 2 + (y - cy) ** 2 < (R - 2) ** 2:
                a[y, x] = (20, 24, 40) if x % 5 else (90, 110, 150)
    # pod bay hatch (left, lower) and second hatch
    for (hx, hy, hr, col) in ((16, 46, 7, (40, 30, 30)), (44, 50, 6, (90, 86, 80))):
        for y in range(H):
            for x in range(W):
                dd = math.hypot(x - hx, y - hy)
                if dd <= hr:
                    a[y, x] = col if dd < hr - 1 else (200, 196, 186)
    # organic infection: magenta tendrils + red nodules
    tendr = Image.new('L', (W * S, H * S), 0)
    td = ImageDraw.Draw(tendr)
    rnd = random.Random(7)
    for k in range(9):
        x, y = rnd.uniform(10, 120), rnd.uniform(18, 70)
        ang = rnd.uniform(0, 6.28)
        pts = [(x * S, y * S)]
        for j in range(10):
            ang += rnd.uniform(-.7, .7)
            x += math.cos(ang) * 3.2
            y += math.sin(ang) * 2.4
            pts.append((x * S, y * S))
        td.line(pts, fill=255, width=S + 1)
    tm = np.array(tendr.resize((W, H), Image.LANCZOS)) > 90
    lit = a.max(2) > 30
    a[tm & lit] = (200, 40, 150)
    for (nx, ny) in ((94, 11), (74, 44), (124, 44), (16, 46)):
        for y in range(H):
            for x in range(W):
                dd = math.hypot(x - nx, y - ny)
                if dd <= 4:
                    a[y, x] = (255, 80, 60) if dd < 2.5 else (160, 20, 40)
    m = a.max(2) > 30
    return a, m


MOAI_REF = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'ref', 'moai_ref.webp')


def moai():
    """Tony's Moai sheet: frame 1 (intact) + crack masks from frames 2 and 4. 64x128."""
    def fr(x0):
        return load(MOAI_REF, (x0, 10, x0 + 214, 430), (64, 128))
    f1, f2, f4 = fr(119), fr(564), fr(1457)
    def lava(a):
        r, g, b = a[..., 0], a[..., 1], a[..., 2]
        return (r > g + 55) & (r > 110)
    m = _fill(f1.sum(2) < 690, 1)
    m = ndimage.binary_erosion(m, iterations=1)
    eyes = lava(f1)
    ca = lava(f2) & ~eyes & m
    cb = lava(f4) & ~eyes & ~ca & m
    return f1, m, ca, cb


def hijo():
    """HIJO DE LAS ESTRELLAS: giant baby head fused into an organic wall (original art). 96x112."""
    from PIL import Image, ImageDraw
    import math, random
    W, H, S = 96, 112, 4
    im = Image.new('RGB', (W * S, H * S), (0, 0, 0))
    d = ImageDraw.Draw(im)
    rnd = random.Random(11)
    # organic wall mass on the right / top / bottom (shaded blobs)
    for i in range(70):
        x = rnd.uniform(62, 100) if rnd.random() < .7 else rnd.uniform(30, 100)
        y = rnd.uniform(-6, 118)
        if 30 < x < 62 and 14 < y < 104:
            continue
        r = rnd.uniform(5, 11)
        d.ellipse(((x - r) * S, (y - r) * S, (x + r) * S, (y + r) * S), fill=(130, 70, 30))
        d.ellipse(((x - r * .8) * S, (y - r * .85) * S, (x + r * .6) * S, (y + r * .45) * S), fill=(200, 130, 50))
        d.ellipse(((x - r * .55) * S, (y - r * .7) * S, (x - r * .05) * S, (y - r * .25) * S), fill=(250, 200, 110))
    # umbilical cords into the wall
    for (y0, y1) in ((80, 92), (96, 104)):
        d.line(((40 * S, y0 * S), (60 * S, y1 * S), (90 * S, y1 * S + 8)), fill=(170, 60, 90), width=4 * S)
    # head
    cx, cy, rx, ry = 44, 58, 34, 40
    d.ellipse(((cx - rx) * S, (cy - ry) * S, (cx + rx) * S, (cy + ry) * S), fill=(150, 80, 120))
    d.ellipse(((cx - rx + 2) * S, (cy - ry + 2) * S, (cx + rx - 3) * S, (cy + ry - 3) * S), fill=(230, 160, 190))
    d.ellipse(((cx - rx + 4) * S, (cy - ry + 4) * S, (cx + rx - 14) * S, (cy + ry - 18) * S), fill=(255, 200, 220))
    # exposed cranium folds
    for j in range(14):
        x = rnd.uniform(cx - 26, cx + 22)
        y = rnd.uniform(cy - 36, cy - 20)
        pts = []
        a0 = rnd.uniform(0, 6.3)
        for t in range(6):
            pts.append(((x + math.cos(a0 + t * .9) * 4) * S, (y + math.sin(a0 + t * .9) * 2.5) * S))
        d.line(pts, fill=(200, 50, 70), width=2 * S)
    # cheeks
    for ex in (cx - 18, cx + 14):
        d.ellipse(((ex - 7) * S, (cy + 12) * S, (ex + 7) * S, (cy + 22) * S), fill=(255, 150, 170))
    # big eyes
    for ex in (cx - 13, cx + 12):
        d.ellipse(((ex - 8) * S, (cy - 4) * S, (ex + 8) * S, (cy + 10) * S), fill=(40, 20, 50))
        d.ellipse(((ex - 6) * S, (cy - 2) * S, (ex + 6) * S, (cy + 8) * S), fill=(20, 120, 160))
        d.ellipse(((ex - 3) * S, (cy) * S, (ex + 3) * S, (cy + 6) * S), fill=(5, 5, 20))
        d.ellipse(((ex - 4) * S, (cy - 1) * S, (ex - 1) * S, (cy + 2) * S), fill=(255, 255, 255))
    # third eye (closed slit) on the forehead
    d.ellipse(((cx - 5) * S, (cy - 18) * S, (cx + 5) * S, (cy - 10) * S), fill=(150, 80, 120))
    d.line(((cx - 4) * S, (cy - 14) * S, (cx + 4) * S, (cy - 14) * S), fill=(60, 20, 50), width=S)
    # tiny nose and open mouth
    d.ellipse(((cx - 2) * S, (cy + 12) * S, (cx + 2) * S, (cy + 15) * S), fill=(220, 130, 160))
    d.ellipse(((cx - 5) * S, (cy + 20) * S, (cx + 5) * S, (cy + 28) * S), fill=(120, 30, 60))
    d.ellipse(((cx - 3) * S, (cy + 22) * S, (cx + 3) * S, (cy + 27) * S), fill=(60, 10, 30))
    a = np.array(im.resize((W, H), Image.LANCZOS)).astype(float)
    m = a.max(2) > 25
    return a, m


# ======================================================================
# shared look: supersampled shapes, light from the upper left, dark outline
# ======================================================================
from PIL import Image as _I, ImageDraw as _D
import math as _m, random as _r


def _canvas(W, H, S=4):
    im = _I.new('RGB', (W * S, H * S), (0, 0, 0))
    return im, _D.Draw(im)


def _ell(d, S, x0, y0, x1, y1, c):
    d.ellipse((x0 * S, y0 * S, x1 * S, y1 * S), fill=c)


def _poly(d, S, pts, c):
    d.polygon([(x * S, y * S) for x, y in pts], fill=c)


def _line(d, S, pts, c, w=1):
    d.line([(x * S, y * S) for x, y in pts], fill=c, width=max(1, int(w * S)))


def _finish(im, W, H, thr=25):
    a = np.array(im.resize((W, H), _I.LANCZOS)).astype(float)
    m = a.max(2) > thr
    return a, m


def _crack(rnd, x, y, n, step=4):
    pts = [(x, y)]
    ang = rnd.uniform(0, 6.28)
    for i in range(n):
        ang += rnd.uniform(-1.0, 1.0)
        x += _m.cos(ang) * step
        y += _m.sin(ang) * step * 1.3
        pts.append((x, y))
    return pts


def moai_p():
    """MONOLITO MOAI: basalt slab with a carved face; returns (rgb, mask, crackA, crackB). 64x128"""
    W, H, S = 64, 128, 4
    im, d = _canvas(W, H, S)
    # slab with chipped corners
    _poly(d, S, [(6, 4), (54, 0), (62, 10), (62, 122), (52, 128), (4, 126), (2, 12)], (70, 60, 80))
    _poly(d, S, [(6, 4), (54, 0), (50, 8), (10, 10)], (130, 120, 140))        # top bevel
    _poly(d, S, [(2, 12), (6, 4), (10, 10), (8, 122), (4, 126)], (110, 100, 120))  # lit left side
    _poly(d, S, [(62, 10), (62, 122), (56, 120), (56, 14)], (40, 34, 50))     # shaded right side
    # brow ridge
    _poly(d, S, [(12, 30), (52, 28), (54, 40), (10, 42)], (120, 110, 130))
    _poly(d, S, [(12, 30), (52, 28), (52, 32), (12, 34)], (170, 160, 175))
    # eye sockets
    _ell(d, S, 14, 40, 30, 50, (20, 10, 25))
    _ell(d, S, 36, 40, 52, 50, (20, 10, 25))
    # nose
    _poly(d, S, [(28, 40), (36, 40), (40, 74), (24, 74)], (110, 100, 125))
    _poly(d, S, [(28, 40), (31, 40), (27, 74), (24, 74)], (165, 155, 175))
    _ell(d, S, 24, 72, 30, 77, (20, 10, 25))
    _ell(d, S, 34, 72, 40, 77, (20, 10, 25))
    # cheek planes
    _poly(d, S, [(12, 50), (24, 52), (22, 80), (12, 78)], (90, 80, 105))
    _poly(d, S, [(40, 52), (52, 50), (52, 78), (42, 80)], (55, 48, 68))
    # lips + chin
    _poly(d, S, [(18, 84), (46, 84), (44, 90), (20, 90)], (120, 110, 130))
    _line(d, S, [(19, 90), (45, 90)], (20, 10, 25), 1.5)
    _poly(d, S, [(20, 92), (44, 92), (42, 98), (22, 98)], (90, 80, 105))
    _poly(d, S, [(16, 102), (48, 102), (46, 116), (18, 116)], (110, 100, 125))
    _poly(d, S, [(16, 102), (48, 102), (48, 105), (16, 105)], (160, 150, 170))
    # glowing eyes
    for ex in (22, 44):
        _ell(d, S, ex - 5, 43, ex + 5, 47, (255, 40, 30))
        _ell(d, S, ex - 2, 44, ex + 2, 46, (255, 230, 200))
    a, m = _finish(im, W, H)
    # stone grain
    rnd = _r.Random(3)
    for i in range(260):
        x, y = rnd.randrange(W), rnd.randrange(H)
        if m[y, x] and a[y, x, 0] < 200:
            a[y, x] *= rnd.choice((.7, 1.25))
    # crack layers
    ca = np.zeros((H, W), bool)
    cb = np.zeros((H, W), bool)
    for layer, starts in ((ca, ((30, 2), (8, 60), (58, 90))), (cb, ((50, 6), (6, 100), (40, 118), (58, 40), (20, 20)))):
        cim, cd = _canvas(W, H, S)
        for (x, y) in starts:
            _line(cd, S, _crack(rnd, x, y, 7), (255, 255, 255), 1.2)
        layer |= np.array(cim.resize((W, H), _I.BILINEAR))[..., 0] > 90
    eyes = (a[..., 0] > a[..., 1] + 80)
    ca &= m & ~eyes
    cb &= m & ~eyes & ~ca
    return a, m, ca, cb


def bat():
    """MURCIELAGO ESPACIAL: wide membrane wings, fanged head, glowing heart. 144x64"""
    W, H, S = 144, 64, 4
    im, d = _canvas(W, H, S)
    cx = 72
    for side in (-1, 1):
        tip = (cx + side * 70, 6)
        knuckle = (cx + side * 40, 4)
        fingers = [(cx + side * 70, 30), (cx + side * 58, 50), (cx + side * 40, 58)]
        # membrane between fingers, scalloped bottom
        pts = [(cx + side * 8, 20), knuckle, tip, fingers[0], (cx + side * 62, 40), fingers[1],
               (cx + side * 46, 48), fingers[2], (cx + side * 26, 50), (cx + side * 10, 40)]
        _poly(d, S, pts, (90, 20, 90))
        _poly(d, S, [(cx + side * 8, 20), knuckle, (cx + side * 30, 24), (cx + side * 10, 30)], (150, 50, 140))
        # translucent veins
        for f in fingers:
            _line(d, S, [knuckle, f], (200, 90, 170), 1.5)
        _line(d, S, [(cx + side * 8, 20), knuckle, tip], (230, 180, 230), 2)
        _ell(d, S, knuckle[0] - 2, knuckle[1] - 2, knuckle[0] + 2, knuckle[1] + 2, (230, 200, 240))
        # ears
        _poly(d, S, [(cx + side * 4, 14), (cx + side * 10, 2), (cx + side * 12, 16)], (120, 40, 120))
    # torso
    _ell(d, S, cx - 12, 22, cx + 12, 58, (100, 40, 110))
    _ell(d, S, cx - 9, 24, cx + 5, 50, (150, 80, 160))
    # glowing heart (weak point area)
    _ell(d, S, cx - 6, 40, cx + 6, 52, (200, 30, 60))
    _ell(d, S, cx - 3, 43, cx + 3, 49, (255, 140, 140))
    # head
    _ell(d, S, cx - 11, 8, cx + 11, 32, (120, 50, 130))
    _ell(d, S, cx - 9, 9, cx + 5, 24, (170, 100, 180))
    for ex in (cx - 5, cx + 5):
        _ell(d, S, ex - 3, 14, ex + 3, 19, (255, 30, 30))
        _ell(d, S, ex - 1, 15, ex + 1, 17, (255, 240, 200))
    _ell(d, S, cx - 6, 21, cx + 6, 33, (40, 0, 20))
    for fx in (cx - 4, cx + 3):
        _poly(d, S, [(fx, 21), (fx + 2, 21), (fx + 1, 30)], (255, 255, 255))
    return _finish(im, W, H)


def ghost():
    """FANTASMA DE JUPITER: screaming skull of gas, wisps and a reaching claw. 104x88"""
    W, H, S = 104, 88, 4
    im, d = _canvas(W, H, S)
    rnd = _r.Random(9)
    # trailing gas wisps flowing back (right)
    for i in range(26):
        y = rnd.uniform(4, 84)
        x = rnd.uniform(30, 60)
        pts = []
        amp = rnd.uniform(2, 6)
        for t in range(14):
            pts.append((x + t * 4, y + _m.sin(t * .7 + i) * amp - t * .6 * (1 if y < 44 else -1) * .5))
        col = rnd.choice(((90, 40, 160), (130, 80, 220), (170, 140, 255)))
        _line(d, S, pts, col, rnd.uniform(1.2, 3.2))
    # skull
    _ell(d, S, 18, 8, 58, 56, (120, 70, 200))
    _ell(d, S, 21, 10, 50, 44, (190, 160, 255))
    _ell(d, S, 24, 12, 40, 30, (235, 220, 255))
    # sockets + glowing eyes
    for ex in (30, 46):
        _ell(d, S, ex - 6, 20, ex + 6, 30, (30, 0, 60))
        _ell(d, S, ex - 2, 23, ex + 2, 27, (255, 255, 255))
    # nose cavity
    _poly(d, S, [(37, 32), (40, 32), (38.5, 38)], (30, 0, 60))
    # screaming mouth (stretched)
    _ell(d, S, 28, 40, 46, 68, (30, 0, 60))
    _ell(d, S, 31, 44, 43, 64, (80, 0, 70))
    for tx in range(30, 45, 4):
        _poly(d, S, [(tx, 41), (tx + 3, 41), (tx + 1.5, 45)], (235, 220, 255))
    # jaw / neck gas
    _poly(d, S, [(24, 52), (52, 52), (58, 84), (18, 84)], (110, 60, 190))
    _poly(d, S, [(28, 56), (40, 56), (36, 84), (22, 84)], (160, 120, 240))
    # reaching claw (left)
    for k, ang in enumerate((-.5, -.2, .1, .4)):
        base = (14, 60 + k * 3)
        pts = [base]
        x, y = base
        for t in range(5):
            x -= 2.4
            y += _m.sin(ang) * 2.2 - .3
            pts.append((x, y))
        _line(d, S, pts, (200, 180, 255), 1.6)
    _ell(d, S, 10, 56, 22, 74, (120, 70, 200))
    a, m = _finish(im, W, H)
    return a, m
