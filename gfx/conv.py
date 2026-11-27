"""conv.py - image -> SMS tiles helpers (palette pick, quantize, flip dedupe, tile reduction)."""
import numpy as np
from PIL import Image

LEV = np.array([0, 85, 170, 255])
ALL64 = [(r, g, b) for r in range(4) for g in range(4) for b in range(4)]
ALL64_RGB = np.array([[LEV[r], LEV[g], LEV[b]] for r, g, b in ALL64], float)


def to_rgb(c):
    return tuple(int(LEV[v]) for v in c)


def load(path, box=None, size=None, resample=Image.LANCZOS):
    im = Image.open(path).convert('RGB')
    if box:
        im = im.crop(box)
    if size:
        im = im.resize(size, resample)
    return np.array(im).astype(float)


def nearest64(arr):
    """arr (...,3) -> index into ALL64"""
    a = arr.reshape(-1, 3)
    d = ((a[:, None, :] - ALL64_RGB[None, :, :]) ** 2).sum(2)
    return d.argmin(1).reshape(arr.shape[:-1])


def pick_palette(arrs, n, fixed=(), dark=40, weights=None):
    """choose n SMS colours (2-bit tuples) for the given images, keeping `fixed` colours.
    pixels with luminance below `dark` are ignored (they map to the background colour)."""
    pix = []
    for i, a in enumerate(arrs):
        p = a.reshape(-1, 3)
        p = p[p.max(1) > dark]
        if weights:
            p = np.repeat(p, weights[i], axis=0)
        pix.append(p)
    pix = np.concatenate(pix)
    if len(pix) > 60000:
        pix = pix[np.random.RandomState(1).choice(len(pix), 60000, replace=False)]
    chosen = [ALL64.index(tuple(c)) for c in fixed]
    d_all = ((pix[:, None, :] - ALL64_RGB[None, :, :]) ** 2).sum(2)  # P x 64
    best = np.full(len(pix), 1e12)
    for c in chosen:
        best = np.minimum(best, d_all[:, c])
    while len(chosen) < n:
        gain = np.maximum(0, best[:, None] - d_all).sum(0)
        gain[chosen] = -1
        c = int(gain.argmax())
        chosen.append(c)
        best = np.minimum(best, d_all[:, c])
    # k-means style refinement on the non-fixed entries
    for it in range(6):
        P = ALL64_RGB[chosen]
        lab = ((pix[:, None, :] - P[None]) ** 2).sum(2).argmin(1)
        new = list(chosen)
        for k in range(len(fixed), len(chosen)):
            sel = pix[lab == k]
            if len(sel):
                m = sel.mean(0)
                cand = int(((ALL64_RGB - m) ** 2).sum(1).argmin())
                if cand not in new:
                    new[k] = cand
        if new == chosen:
            break
        chosen = new
    return [ALL64[c] for c in chosen]


def quantize(arr, pal, base=0, dark=40, dither=0.0):
    """arr HxWx3 -> index array with values base..base+len(pal)-1; dark pixels -> 0"""
    P = np.array([to_rgb(c) for c in pal], float)
    h, w, _ = arr.shape
    out = np.zeros((h, w), np.uint8)
    bay = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) / 16.0 - 0.5
    for y in range(h):
        for x in range(w):
            p = arr[y, x]
            if p.max() <= dark:
                out[y, x] = 0
                continue
            q = p + dither * 85 * bay[y & 3, x & 3]
            d = ((P - q) ** 2).sum(1)
            out[y, x] = base + int(d.argmin())
    return out


def tile_bytes(t):
    out = bytearray()
    for row in t:
        for plane in range(4):
            b = 0
            for x in range(8):
                if int(row[x]) >> plane & 1:
                    b |= 0x80 >> x
            out.append(b)
    return bytes(out)


def cut_tiles(idx):
    h, w = idx.shape
    return [[idx[ty * 8:ty * 8 + 8, tx * 8:tx * 8 + 8] for tx in range(w // 8)] for ty in range(h // 8)]


class TileBank:
    """dedupe tiles with h/v flips. entries returned as (index, hflip, vflip)."""

    def __init__(self, allow_flip=True):
        self.tiles = []
        self.keys = {}
        self.uses = []
        self.flip = allow_flip

    def add(self, t):
        t = np.asarray(t, np.uint8)
        variants = [(t, 0, 0)]
        if self.flip:
            variants += [(t[:, ::-1], 1, 0), (t[::-1, :], 0, 1), (t[::-1, ::-1], 1, 1)]
        for v, hf, vf in variants:
            k = v.tobytes()
            if k in self.keys:
                i = self.keys[k]
                self.uses[i] += 1
                return (i, hf, vf)
        i = len(self.tiles)
        self.tiles.append(t)
        self.uses.append(1)
        self.keys[t.tobytes()] = i
        return (i, 0, 0)

    def data(self):
        return b''.join(tile_bytes(t) for t in self.tiles)


def reduce_map(grid_entries, bank, maxn, pal_rgb):
    """merge similar tiles until bank has <= maxn tiles. grid_entries: list of lists of (i,hf,vf).
    pal_rgb: array 16x3 for distance (indices are raw palette indices)."""
    n = len(bank.tiles)
    if n <= maxn:
        return grid_entries, bank
    pal_rgb = np.asarray(pal_rgb, float)
    rgbt = [pal_rgb[t.astype(int)] for t in bank.tiles]  # 8x8x3

    def var(i, hf, vf):
        a = rgbt[i]
        if hf: a = a[:, ::-1]
        if vf: a = a[::-1]
        return a

    alive = list(range(n))
    rep = {i: (i, 0, 0) for i in range(n)}   # tile -> (target, hf, vf)
    uses = list(bank.uses)
    # distance matrix with best flip
    D = np.full((n, n), 1e18)
    flips = np.zeros((n, n, 2), int)
    flat = np.array([rgbt[i].reshape(-1) for i in range(n)])
    flatH = np.array([rgbt[i][:, ::-1].reshape(-1) for i in range(n)])
    flatV = np.array([rgbt[i][::-1].reshape(-1) for i in range(n)])
    flatHV = np.array([rgbt[i][::-1, ::-1].reshape(-1) for i in range(n)])
    for (F, hf, vf) in ((flat, 0, 0), (flatH, 1, 0), (flatV, 0, 1), (flatHV, 1, 1)):
        d = ((flat[:, None, :] - F[None, :, :]) ** 2).sum(2)
        better = d < D
        D = np.where(better, d, D)
        flips[better] = (hf, vf)
    np.fill_diagonal(D, 1e18)
    aliveset = set(alive)
    while len(aliveset) > maxn:
        # cost of merging i into j = uses[i] * D[i,j]
        idx = sorted(aliveset)
        sub = D[np.ix_(idx, idx)] * np.array([uses[i] for i in idx])[:, None]
        k = int(sub.argmin())
        a, b = idx[k // len(idx)], idx[k % len(idx)]
        # merge a into b: a ~ flip(b)
        hf, vf = flips[a, b]
        for t, (tg, h0, v0) in list(rep.items()):
            if tg == a:
                rep[t] = (b, h0 ^ hf, v0 ^ vf)
        uses[b] += uses[a]
        aliveset.discard(a)
        D[a, :] = 1e18
        D[:, a] = 1e18
    keep = sorted(aliveset)
    remap = {old: new for new, old in enumerate(keep)}
    nb = TileBank()
    nb.tiles = [bank.tiles[i] for i in keep]
    nb.uses = [uses[i] for i in keep]
    out = []
    for row in grid_entries:
        r2 = []
        for (i, hf, vf) in row:
            tg, h0, v0 = rep[i]
            r2.append((remap[tg], hf ^ h0, vf ^ v0))
        out.append(r2)
    return out, nb


def preview(idx, pal_rgb, scale=3):
    pal_rgb = np.asarray(pal_rgb, np.uint8)
    im = Image.fromarray(pal_rgb[idx])
    return im.resize((im.width * scale, im.height * scale), Image.NEAREST)
