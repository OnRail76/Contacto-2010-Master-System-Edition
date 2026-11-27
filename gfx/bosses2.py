"""bosses2.py - the five guardians, sculpted and lit with the same renderer (original art)."""
import math, random
import numpy as np
from sculpt import Sculpt


def _crack_pts(rnd, x, y, n, step=4.0):
    pts = [(x, y)]
    ang = rnd.uniform(0, 6.28)
    for i in range(n):
        ang += rnd.uniform(-1.0, 1.0)
        x += math.cos(ang) * step
        y += math.sin(ang) * step * 1.3
        pts.append((x, y))
    return pts


def moai():
    """64x128 basalt slab with a carved face. returns rgb, mask, crackA, crackB"""
    s = Sculpt(64, 128)
    s.poly([(5, 3), (56, 1), (62, 9), (62, 123), (54, 127), (3, 126), (2, 10)], 6, 1, bevel=3)
    s.noise(.04, scale=4, seed=3)
    s.tube([(10, 36), (54, 35)], 5, 15, 1)
    s.ellipsoid(19, 60, 10, 14, 12, 1)
    s.ellipsoid(45, 60, 10, 14, 12, 1)
    s.ellipsoid(32, 22, 26, 14, 9, 1)
    s.poly([(27, 37), (37, 37), (42, 78), (22, 78)], 18, 1, bevel=6)
    s.carve_ellipse(27.5, 76, 2.6, 1.6, 5, 3)
    s.carve_ellipse(36.5, 76, 2.6, 1.6, 5, 3)
    s.tube([(19, 87), (45, 87)], 2.7, 9, 1)
    s.tube([(21, 93), (43, 93)], 2.5, 8.5, 1)
    s.carve_ellipse(32, 90, 13, 1.0, 5, 3)
    s.ellipsoid(32, 108, 18, 11, 15, 1)
    s.carve_ellipse(22, 45, 7, 4.2, 7, 3)
    s.carve_ellipse(42, 45, 7, 4.2, 7, 3)
    s.glow(22, 45, 5, (255, 50, 20), 1.2)
    s.glow(42, 45, 5, (255, 50, 20), 1.2)
    s.glow(22, 45, 2, (255, 230, 180), 1.0)
    s.glow(42, 45, 2, (255, 230, 180), 1.0)
    rgb, m = s.render({1: (120, 105, 140), 3: (30, 20, 40)}, spec=.5)
    rnd = random.Random(5)
    layers = []
    for starts in (((30, 2), (8, 62), (58, 92)), ((50, 6), (6, 102), (40, 120), (58, 40), (18, 20))):
        c = Sculpt(64, 128)
        for (x, y) in starts:
            c.tube(_crack_pts(rnd, x, y, 7), .7, 1, 1)
        _, cm = c.render({1: (255, 255, 255)})
        layers.append(cm)
    eyes = rgb[..., 0] > rgb[..., 1] + 80
    ca = layers[0] & m & ~eyes
    cb = layers[1] & m & ~eyes & ~ca
    return rgb, m, ca, cb


def odisea():
    """136x80 ODISEA II: sphere, spine, dish, engine; infected by tendrils and nodules"""
    s = Sculpt(136, 80)
    sy = 44
    for i in range(14):
        x0 = 52 + i * 6
        s.poly([(x0, sy - 7), (x0 + 5, sy - 7), (x0 + 5, sy + 7), (x0, sy + 7)], 8, 1 if i % 2 else 5, bevel=1.5)
    s.poly([(117, sy - 11), (134, sy - 11), (134, sy + 11), (117, sy + 11)], 11, 1, bevel=2.5)
    s.carve_ellipse(131, sy, 3, 6, 6, 2)
    s.tube([(93, 14), (93, 37)], 1.7, 6, 5)
    s.ellipsoid(94, 11, 12, 6, 7, 1)
    s.carve_ellipse(94, 9.5, 9, 3.5, 4, 1)
    s.ellipsoid(80, 16, 4, 4, 5, 1)
    s.ellipsoid(108, 16, 4, 4, 5, 1)
    s.ellipsoid(32, 42, 30, 30, 30, 1)
    for y in range(16, 72, 7):
        band = (abs(s.Y - y) < .35) & (np.hypot(s.X - 32, s.Y - 42) < 29)
        s.carve(band, 1.2)
    s.carve((s.Y > 25.5) & (s.Y < 30) & (s.X > 9) & (s.X < 52) & (np.hypot(s.X - 32, s.Y - 42) < 28), 2.5)
    s.mat[(s.Y > 25.5) & (s.Y < 30) & (s.X > 9) & (s.X < 52) & (np.hypot(s.X - 32, s.Y - 42) < 28)] = 2
    s.carve_ellipse(16, 48, 7, 7, 3, 5)
    s.carve_ellipse(16, 48, 5.5, 5.5, 2, 2)
    s.carve_ellipse(44, 52, 5, 5, 2, 5)
    rnd = random.Random(7)
    for k in range(9):
        x, y = rnd.uniform(10, 120), rnd.uniform(18, 70)
        ang = rnd.uniform(0, 6.28)
        pts = [(x, y)]
        for j in range(9):
            ang += rnd.uniform(-.7, .7)
            x += math.cos(ang) * 3.4
            y += math.sin(ang) * 2.4
            pts.append((x, y))
        s.tube(pts, 1.1, 34, 3)
    for (nx, ny) in ((94, 11), (74, 44), (124, 44), (16, 48)):
        s.ellipsoid(nx, ny, 3.6, 3.6, 38, 4)
        s.glow(nx, ny, 3, (255, 90, 40), .8)
    rgb, m = s.render({1: (180, 176, 165), 2: (25, 30, 50), 3: (200, 40, 150), 4: (220, 50, 50), 5: (110, 104, 98)})
    return rgb, m


def bat():
    """144x64 MURCIELAGO ESPACIAL"""
    s = Sculpt(144, 64)
    cx = 72
    for side in (-1, 1):
        K = (cx + side * 38, 4)
        tip = (cx + side * 70, 7)
        f1, f2, f3 = (cx + side * 70, 30), (cx + side * 57, 50), (cx + side * 40, 57)
        s.poly([(cx + side * 8, 20), K, tip, f1, (cx + side * 62, 41), f2, (cx + side * 47, 49), f3,
                (cx + side * 27, 50), (cx + side * 10, 42)], 2.2, 1, bevel=1.5)
        for f in (f1, f2, f3):
            s.tube([K, f], 1.1, 5, 2)
        s.tube([(cx + side * 8, 20), K, tip], 1.6, 6, 2)
        s.ellipsoid(K[0], K[1], 2.2, 2.2, 7, 2)
        s.poly([(cx + side * 3, 15), (cx + side * 10, 1), (cx + side * 12, 17)], 9, 3, bevel=2)
    s.noise(.08, mat=1, scale=3, seed=4)
    s.ellipsoid(cx, 40, 11, 18, 14, 3)
    s.noise(.2, mat=3, scale=.8, seed=6)
    s.ellipsoid(cx, 19, 11, 12, 16, 3)
    s.ellipsoid(cx, 26, 6.5, 5.5, 18, 3)
    for ex in (cx - 5, cx + 5):
        s.carve_ellipse(ex, 16.5, 3.2, 2.5, 5, 5)
        s.glow(ex, 16.5, 3, (255, 30, 30), 1.2)
        s.glow(ex, 16.5, 1.2, (255, 230, 200), 1)
    s.carve_ellipse(cx, 29, 5.5, 4.5, 10, 5)
    for fx in (cx - 3.5, cx + 3.5):
        s.tube([(fx, 25.5), (fx, 31)], .9, 20, 4)
    s.ellipsoid(cx, 46, 5, 6, 17, 6)
    s.glow(cx, 46, 5, (255, 60, 80), .9)
    rgb, m = s.render({1: (100, 25, 100), 2: (215, 180, 230), 3: (130, 60, 145), 4: (245, 240, 245),
                       5: (40, 0, 30), 6: (230, 40, 70)})
    return rgb, m


def hijo():
    """96x112 HIJO DE LAS ESTRELLAS: a vast infant head grown into the living wall"""
    s = Sculpt(96, 112)
    rnd = random.Random(11)
    for i in range(80):
        x = rnd.uniform(62, 100) if rnd.random() < .7 else rnd.uniform(28, 100)
        y = rnd.uniform(-6, 118)
        if 30 < x < 64 and 14 < y < 102:
            continue
        r = rnd.uniform(5, 11)
        s.blob(x, y, r, r * 1.1, 3)
    s.noise(.25, mat=3, scale=1.2, seed=2)
    for (y0, y1) in ((84, 94), (96, 104)):
        s.tube([(44, y0), (62, y1), (96, y1 + 2)], 2.6, 16, 6)
    s.ellipsoid(44, 58, 34, 40, 32, 1)
    for j in range(16):
        x = rnd.uniform(18, 66)
        y = rnd.uniform(22, 40)
        a0 = rnd.uniform(0, 6.3)
        pts = [(x + math.cos(a0 + t * .9) * 4, y + math.sin(a0 + t * .9) * 2.5) for t in range(6)]
        s.tube(pts, 1.2, 1.8, 2, mode='add')
    s.ellipsoid(27, 76, 9, 7, 3.5, 1, mode='add')
    s.ellipsoid(61, 76, 9, 7, 3.5, 1, mode='add')
    s.ellipsoid(44, 72, 3, 2.6, 3, 1, mode='add')
    for ex in (31, 57):
        s.carve_ellipse(ex, 61, 8.5, 7.5, 11, 5)
        s.glow(ex, 62, 2.2, (80, 220, 255), 1.4)
    s.carve_ellipse(44, 87, 5.5, 4.2, 9, 5)
    s.carve_ellipse(44, 43, 5, 1.6, 4, 5)
    for k in range(5):     # translucent veins
        x, y = rnd.uniform(20, 68), rnd.uniform(46, 92)
        pts = [(x, y)]
        for j in range(5):
            x += rnd.uniform(-3, 3)
            y += rnd.uniform(-3, 3)
            pts.append((x, y))
        s.tube(pts, .5, .4, 7, mode='add')
    rgb, m = s.render({1: (235, 190, 225), 2: (215, 95, 135), 3: (125, 45, 120), 5: (20, 5, 30),
                       6: (175, 60, 110), 7: (160, 110, 200)})
    return rgb, m


def ghost():
    """104x88 FANTASMA DE JUPITER: a screaming skull of gas with a reaching claw"""
    s = Sculpt(104, 88)
    rnd = random.Random(9)
    for i in range(30):
        y = rnd.uniform(2, 86)
        x = rnd.uniform(30, 58)
        amp = rnd.uniform(2, 6)
        pts = [(x + t * 4, y + math.sin(t * .7 + i) * amp + (t * .5 if y > 44 else -t * .5)) for t in range(14)]
        s.tube(pts, rnd.uniform(1.0, 2.6), rnd.uniform(3, 7), rnd.choice((1, 4)))
    for i in range(10):
        s.blob(rnd.uniform(22, 54), rnd.uniform(56, 88), rnd.uniform(5, 9), 8, 1)
    s.ellipsoid(38, 29, 19, 22, 22, 2)
    s.ellipsoid(37, 54, 12, 17, 16, 2)
    for ex in (30, 46):
        s.carve_ellipse(ex, 26, 6, 5, 12, 3)
        s.glow(ex, 26, 3.5, (255, 255, 255), 1.3)
    s.carve_ellipse(38, 35, 1.8, 3, 8, 3)
    s.carve_ellipse(37, 56, 8, 14, 16, 3)
    for tx in range(31, 44, 3):
        s.tube([(tx, 42.5), (tx, 45)], .8, 18, 2)
    s.ellipsoid(14, 64, 7, 8, 9, 1)
    for k, ang in enumerate((-.5, -.2, .1, .4)):
        x, y = 12, 60 + k * 3
        pts = [(x, y)]
        for t in range(5):
            x -= 2.4
            y += math.sin(ang) * 2.2 - .3
            pts.append((x, y))
        s.tube(pts, .9, 7, 4)
    rgb, m = s.render({1: (130, 90, 225), 2: (225, 215, 255), 3: (25, 0, 50), 4: (185, 160, 255)},
                      amb=.35)
    return rgb, m
