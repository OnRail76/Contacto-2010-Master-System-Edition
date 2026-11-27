"""sculpt.py - tiny height-field renderer for the bosses: one shared look for all five.
Shapes add height + material; lighting from the upper left; emissive parts glow.
"""
import numpy as np
import math


class Sculpt:
    def __init__(self, w, h, ss=3):
        self.w, self.h, self.ss = w, h, ss
        W, H = w * ss, h * ss
        self.H = np.zeros((H, W))          # height
        self.mat = np.zeros((H, W), int)   # material index (0 = empty)
        self.emit = np.zeros((H, W, 3))
        yy, xx = np.mgrid[0:H, 0:W]
        self.X = (xx + .5) / ss
        self.Y = (yy + .5) / ss

    # ------------------------------------------------------------- primitives
    def ellipsoid(self, cx, cy, rx, ry, height, mat, mode='max', flat=0.0):
        d2 = ((self.X - cx) / rx) ** 2 + ((self.Y - cy) / ry) ** 2
        inside = d2 < 1
        z = height * np.sqrt(np.clip(1 - d2, 0, 1)) ** (1 - flat)
        self._apply(inside, z, mat, mode)
        return inside

    def blob(self, cx, cy, r, height, mat, mode='max'):
        return self.ellipsoid(cx, cy, r, r, height, mat, mode)

    def poly(self, pts, height, mat, mode='max', bevel=2.0):
        from matplotlib.path import Path
        p = Path(pts)
        inside = p.contains_points(np.c_[self.X.ravel(), self.Y.ravel()]).reshape(self.X.shape)
        # bevel: distance to edge approximated by erosion steps
        z = np.where(inside, height, 0.0)
        if bevel > 0:
            from scipy import ndimage
            dist = ndimage.distance_transform_edt(inside) / self.ss
            z = np.where(inside, height * np.clip(dist / bevel, 0, 1) ** .6, 0)
        self._apply(inside, z, mat, mode)
        return inside

    def tube(self, pts, r, height, mat, mode='max'):
        best = np.full(self.X.shape, 1e9)
        for (x0, y0), (x1, y1) in zip(pts[:-1], pts[1:]):
            dx, dy = x1 - x0, y1 - y0
            L2 = dx * dx + dy * dy or 1e-9
            t = np.clip(((self.X - x0) * dx + (self.Y - y0) * dy) / L2, 0, 1)
            px, py = x0 + t * dx, y0 + t * dy
            best = np.minimum(best, np.hypot(self.X - px, self.Y - py))
        inside = best < r
        z = height * np.sqrt(np.clip(1 - (best / r) ** 2, 0, 1))
        self._apply(inside, z, mat, mode)
        return inside

    def carve(self, inside_fn_mask, depth):
        self.H = np.where(inside_fn_mask, self.H - depth, self.H)

    def carve_ellipse(self, cx, cy, rx, ry, depth, mat=None):
        d2 = ((self.X - cx) / rx) ** 2 + ((self.Y - cy) / ry) ** 2
        m = d2 < 1
        self.H = np.where(m, self.H - depth * np.sqrt(np.clip(1 - d2, 0, 1)), self.H)
        if mat is not None:
            self.mat[m & (self.mat > 0)] = mat
        return m

    def glow(self, cx, cy, r, col, strength=1.0):
        d = np.hypot(self.X - cx, self.Y - cy) / r
        g = np.clip(1 - d, 0, 1) ** 1.5 * strength
        self.emit += g[..., None] * np.array(col, float)[None, None]
        return d < 1

    def noise(self, amount, mat=None, scale=1.0, seed=1):
        rnd = np.random.RandomState(seed)
        n = rnd.rand(*self.H.shape)
        from scipy import ndimage
        n = ndimage.gaussian_filter(n, scale * self.ss / 2)
        n = (n - n.mean()) / (n.std() + 1e-9)
        m = (self.mat > 0) if mat is None else (self.mat == mat)
        self.H += np.where(m, n * amount, 0)

    def _apply(self, inside, z, mat, mode):
        if mode == 'max':
            upd = inside & (z >= self.H - 1e-6)
            self.H = np.where(upd, z, self.H)
            self.mat = np.where(upd, mat, self.mat)
        elif mode == 'add':
            self.H = np.where(inside, self.H + z, self.H)
            self.mat = np.where(inside & (self.mat == 0), mat, self.mat)
        elif mode == 'over':
            self.H = np.where(inside, np.maximum(z, 0.01), self.H)
            self.mat = np.where(inside, mat, self.mat)

    # ------------------------------------------------------------- render
    def render(self, mats, light=(-1.0, -1.25, 1.6), amb=.28, spec=.35):
        """mats: {id: (r,g,b) base colour 0..255}. returns rgb (h,w,3) and mask."""
        gy, gx = np.gradient(self.H * self.ss)
        n = np.dstack([-gx, -gy, np.ones_like(gx) * 1.0])
        n /= np.linalg.norm(n, axis=2, keepdims=True)
        L = np.array(light, float)
        L /= np.linalg.norm(L)
        diff = np.clip((n * L).sum(2), 0, 1)
        Hh = np.array([L[0], L[1], L[2] + 1.0])
        Hh /= np.linalg.norm(Hh)
        sp = np.clip((n * Hh).sum(2), 0, 1) ** 24
        base = np.zeros(self.H.shape + (3,))
        for k, c in mats.items():
            base[self.mat == k] = c
        shade = amb + (1 - amb) * diff
        rgb = base * shade[..., None] + spec * 255 * sp[..., None] * (self.mat > 0)[..., None]
        rgb += self.emit
        rgb = np.clip(rgb, 0, 255)
        mask = (self.mat > 0) | (self.emit.max(2) > 40)
        # downsample (box filter)
        s = self.ss
        h, w = self.h, self.w
        rgb = rgb.reshape(h, s, w, s, 3).mean((1, 3))
        mk = mask.reshape(h, s, w, s).mean((1, 3)) > .45
        return rgb, mk
