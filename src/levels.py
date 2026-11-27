#!/usr/bin/env python3
"""levels.py - CONTACTO 2010 stage layouts (terrain maps + attack-wave scripts) -> build/phaseN.inc

Terrain map: run-length segments (count, top_thickness 0..6, bottom_thickness 0..8); count 0 = hold.
Script record (8 bytes): dw column; db type, y, count, gap, param, flags
  column = world column streamed at the right edge (camera_x/8 + 31)
  flags bits 0-2 = capsule dropped (1 P, 2 D, 3 L, 4 O, 5 S)
"""
import os, json
HERE = os.path.dirname(os.path.abspath(__file__))
B = os.path.join(HERE, '..', 'build')
meta = json.load(open(os.path.join(B, 'meta.json')))
SPR_TOTAL = meta['spr_total']

ET = {n: i for i, n in enumerate(['NONE', 'FRAG', 'MONO', 'DRON', 'SONDA', 'RELE', 'ESPEC', 'PORTA', 'PARA',
                                  'MAND', 'MANDC', 'VAMP', 'LARVA', 'LARVAC', 'STALA', 'OVULO', 'HIJO', 'CAPU',
                                  'CAPUC', 'NUBE', 'SOMBRA', 'RAYO'])}
BOSS = 100
CAP = {'P': 1, 'D': 2, 'L': 3, 'O': 4, 'S': 5}


def bg_vram(i):
    return i if i < 256 else 256 + SPR_TOTAL + (i - 256)


def segs(first, count):
    """split logical tile range into (vram_byte_addr, byte_count) x2"""
    out = []
    i = first
    left = count
    while left > 0:
        if i < 256:
            n = min(left, 256 - i)
        else:
            n = left
        out.append((bg_vram(i) * 32, n * 32))
        i += n
        left -= n
    while len(out) < 2:
        out.append((0, 0))
    assert len(out) == 2
    return out


class Terrain:
    def __init__(self):
        self.cols = []          # (top, bot) per column

    def run(self, n, top, bot):
        self.cols += [(top, bot)] * n
        return self

    def ramp(self, n, t0, b0, t1, b1):
        for i in range(n):
            f = (i + 1) / n
            self.cols.append((round(t0 + (t1 - t0) * f), round(b0 + (b1 - b0) * f)))
        return self

    def at(self, c):
        return self.cols[min(c, len(self.cols) - 1)]

    def rle(self):
        out = []
        prev, n = None, 0
        for c in self.cols:
            if c == prev and n < 255:
                n += 1
            else:
                if prev:
                    out.append((n,) + prev)
                prev, n = c, 1
        out.append((n,) + prev)
        out.append((0,) + self.cols[-1])
        return out


# sprite heights of the ground types (etype_tab in enemy.asm)
CEIL_ROWS = 4
# measured on the 16x16 sprite art: last drawn row + 1 (floor types), first drawn row (ceiling types)
FLOOR_H = {'MAND': 16, 'LARVA': 12, 'CAPU': 16}
CEIL_TOP = {'MANDC': 0, 'LARVAC': 4, 'STALA': 0, 'CAPUC': 0}


class Script:
    def __init__(self, terr=None):
        self.r = []
        self.t = terr

    def add(self, col, typ, y, count=1, gap=0, param=0, cap=0):
        self.r.append((col, ET[typ] if isinstance(typ, str) else typ, y, count, gap, param & 255,
                       CAP.get(cap, 0) if isinstance(cap, str) else cap))

    def floor(self, col, typ, **kw):
        # sprite stands on the floor: its base sits on the top row of the floor (24-b)*8
        t, b = self.t.at(col)
        h = FLOOR_H.get(typ, 12) if isinstance(typ, str) else 12
        self.add(col, typ, (24 - b) * 8 - h, **kw)

    def ceil(self, col, typ, **kw):
        # hang from the real lower edge of the ceiling: rows 2 .. 2+t-1 are solid (t = terrain top there)
        t, b = self.t.at(col)
        self.add(col, typ, (2 + t) * 8 - CEIL_TOP.get(typ, 0), **kw)

    def data(self):
        self.r.sort(key=lambda x: x[0])
        return self.r


# ---------------------------------------------------------------- PHASE 1  LA SEÑAL IMPOSIBLE
def phase1():
    t = Terrain()
    t.run(1000, 3, 4)     # shipped Jovian ceiling and metal floor, flat
    s = Script(t)
    c = 40
    s.add(c, 'DRON', 60, 5, 12, 24)
    s.add(c + 24, 'DRON', 120, 5, 12, 24)
    s.add(c + 50, 'FRAG', 40, 3, 20, 10)
    s.add(c + 62, 'FRAG', 150, 3, 20, -10)
    s.add(c + 80, 'PORTA', 90, cap='P')
    s.add(c + 96, 'SONDA', 50, 2, 30)
    s.add(c + 110, 'SONDA', 140, 2, 30)
    s.add(c + 130, 'DRON', 40, 6, 10, 16)
    s.add(c + 150, 'DRON', 140, 6, 10, 16)
    s.add(c + 175, 'RELE', 70, param=60)
    s.add(c + 190, 'FRAG', 30, 4, 16, 14)
    s.add(c + 205, 'RELE', 130, param=40)
    s.add(c + 225, 'MONO', 60)
    s.add(c + 240, 'PORTA', 120, cap='D')
    s.add(c + 255, 'DRON', 100, 6, 10, 40)
    s.add(c + 275, 'FRAG', 170, 4, 16, -14)
    s.add(c + 290, 'SONDA', 40, 3, 24)
    s.add(c + 310, 'MONO', 100)
    s.add(c + 325, 'MONO', 30)
    s.add(c + 345, 'DRON', 60, 6, 10, 30)
    s.add(c + 350, 'DRON', 130, 6, 10, 30)
    s.add(c + 380, 'ESPEC', 80, 2, 50)
    s.add(c + 400, 'PORTA', 80, cap='S')
    s.add(c + 420, 'RELE', 40, param=40)
    s.add(c + 425, 'RELE', 150, param=50)
    s.add(c + 440, 'FRAG', 30, 6, 12, 18)
    s.add(c + 470, 'MONO', 50)
    s.add(c + 480, 'MONO', 120)
    s.add(c + 500, 'SONDA', 90, 4, 20)
    s.add(c + 530, 'DRON', 30, 8, 9, 20)
    s.add(c + 545, 'DRON', 160, 8, 9, 20)
    s.add(c + 575, 'PORTA', 100, cap='P')
    s.add(c + 590, 'ESPEC', 50, 3, 40)
    s.add(c + 610, 'FRAG', 100, 6, 10, 0)
    s.add(c + 640, 'MONO', 80)
    s.add(c + 650, 'RELE', 30, param=30)
    s.add(c + 655, 'RELE', 160, param=30)
    s.add(c + 680, 'DRON', 90, 8, 8, 48)
    s.add(c + 710, 'SONDA', 40, 3, 20)
    s.add(c + 712, 'SONDA', 150, 3, 20)
    s.add(c + 750, 'PORTA', 90, cap='S')
    s.add(c + 790, BOSS, 0)
    return t, s


# ---------------------------------------------------------------- PHASE 2  LA NAVE DEL SILENCIO
def phase2():
    t = Terrain()
    t.run(1000, 3, 4)     # flat, continuous floor and ceiling (no ramps)
    s = Script(t)
    c = 40
    s.add(c, 'SONDA', 70, 3, 24)
    s.add(c + 20, 'DRON', 100, 5, 12, 16)
    s.floor(c + 40, 'MAND')
    s.ceil(c + 50, 'MANDC')
    s.add(c + 60, 'PORTA', 90, cap='P')
    s.add(c + 75, 'RELE', 80, param=50)
    s.add(c + 95, 'PARA', 60, 3, 30)
    s.floor(c + 110, 'MAND')
    s.floor(c + 118, 'MAND')
    s.add(c + 130, 'DRON', 70, 6, 10, 20)
    s.ceil(c + 150, 'MANDC')
    s.ceil(c + 158, 'MANDC')
    s.add(c + 170, 'SONDA', 110, 3, 20)
    s.add(c + 190, 'RELE', 100, param=40)
    s.add(c + 205, 'PORTA', 80, cap='D')
    s.add(c + 220, 'PARA', 90, 4, 24)
    s.floor(c + 240, 'MAND')
    s.ceil(c + 244, 'MANDC')
    s.add(c + 260, 'DRON', 60, 6, 10, 12)
    s.add(c + 275, 'DRON', 110, 6, 10, 12)
    s.add(c + 300, 'SONDA', 80, 4, 18)
    s.add(c + 330, 'RELE', 70, param=30)
    s.add(c + 335, 'RELE', 120, param=40)
    s.floor(c + 355, 'MAND')
    s.floor(c + 362, 'MAND')
    s.floor(c + 369, 'MAND')
    s.add(c + 380, 'PORTA', 90, cap='S')
    s.add(c + 400, 'PARA', 70, 5, 20)
    s.ceil(c + 420, 'MANDC')
    s.ceil(c + 427, 'MANDC')
    s.add(c + 445, 'DRON', 90, 8, 9, 24)
    s.add(c + 480, 'SONDA', 60, 3, 16)
    s.add(c + 482, 'SONDA', 120, 3, 16)
    s.add(c + 510, 'RELE', 90, param=30)
    s.add(c + 530, 'PORTA', 70, cap='L')
    s.add(c + 545, 'PARA', 100, 5, 18)
    s.floor(c + 565, 'MAND')
    s.ceil(c + 570, 'MANDC')
    s.floor(c + 580, 'MAND')
    s.add(c + 600, 'DRON', 70, 8, 8, 20)
    s.add(c + 640, 'RELE', 60, param=30)
    s.add(c + 645, 'RELE', 120, param=30)
    s.add(c + 680, 'PORTA', 90, cap='P')
    s.add(c + 700, 'SONDA', 90, 5, 14)
    s.add(c + 790, BOSS, 0)
    return t, s


# ---------------------------------------------------------------- PHASE 3  LAS CRIPTAS DE EUROPA
def phase3():
    t = Terrain()
    t.run(1000, 3, 4)     # flat, continuous floor and ceiling (no ramps)
    s = Script(t)
    c = 40
    s.add(c, 'VAMP', 70, 5, 12, 30)
    s.ceil(c + 20, 'STALA')
    s.ceil(c + 26, 'STALA')
    s.floor(c + 40, 'LARVA')
    s.add(c + 55, 'VAMP', 100, 6, 10, 24)
    s.add(c + 75, 'PORTA', 80, cap='P')
    s.ceil(c + 90, 'STALA')
    s.ceil(c + 94, 'STALA')
    s.ceil(c + 98, 'STALA')
    s.floor(c + 110, 'LARVA')
    s.ceil(c + 125, 'LARVAC')
    s.add(c + 140, 'PARA', 90, 3, 24)
    s.add(c + 160, 'VAMP', 60, 8, 8, 30)
    s.floor(c + 185, 'LARVA')
    s.floor(c + 192, 'LARVA')
    s.add(c + 205, 'PORTA', 90, cap='D')
    s.ceil(c + 220, 'STALA')
    s.ceil(c + 225, 'STALA')
    s.add(c + 240, 'VAMP', 90, 8, 8, 20)
    s.ceil(c + 265, 'LARVAC')
    s.floor(c + 270, 'LARVA')
    s.add(c + 290, 'PARA', 80, 4, 20)
    s.ceil(c + 310, 'STALA')
    s.ceil(c + 314, 'STALA')
    s.ceil(c + 318, 'STALA')
    s.add(c + 330, 'VAMP', 70, 8, 8, 36)
    s.add(c + 360, 'PORTA', 90, cap='S')
    s.floor(c + 380, 'LARVA')
    s.ceil(c + 384, 'LARVAC')
    s.add(c + 400, 'VAMP', 100, 10, 7, 24)
    s.add(c + 440, 'PARA', 90, 5, 18)
    s.ceil(c + 470, 'STALA')
    s.ceil(c + 476, 'STALA')
    s.floor(c + 490, 'LARVA')
    s.floor(c + 496, 'LARVA')
    s.add(c + 520, 'PORTA', 80, cap='O')
    s.add(c + 540, 'VAMP', 60, 10, 7, 30)
    s.add(c + 560, 'VAMP', 120, 10, 7, 30)
    s.ceil(c + 600, 'STALA')
    s.ceil(c + 604, 'STALA')
    s.add(c + 620, 'PARA', 80, 5, 16)
    s.floor(c + 650, 'LARVA')
    s.ceil(c + 655, 'LARVAC')
    s.add(c + 680, 'PORTA', 90, cap='P')
    s.add(c + 700, 'VAMP', 90, 12, 6, 28)
    s.add(c + 800, BOSS, 0)
    return t, s


# ---------------------------------------------------------------- PHASE 4  LA CUNA DE LAS ESTRELLAS
def phase4():
    t = Terrain()
    t.run(1000, 3, 4)     # flat, continuous floor and ceiling (no ramps)
    s = Script(t)
    c = 40
    s.add(c, 'HIJO', 60, 4, 16, -24)
    s.add(c + 20, 'OVULO', 90, 2, 40)
    s.floor(c + 40, 'CAPU')
    s.ceil(c + 50, 'CAPUC')
    s.add(c + 65, 'PORTA', 90, cap='P')
    s.add(c + 80, 'HIJO', 120, 5, 14, -32)
    s.add(c + 100, 'OVULO', 70, 3, 30)
    s.floor(c + 125, 'CAPU')
    s.floor(c + 133, 'CAPU')
    s.add(c + 150, 'MONO', 60)
    s.add(c + 170, 'HIJO', 50, 6, 12, -16)
    s.add(c + 195, 'PORTA', 80, cap='D')
    s.ceil(c + 210, 'CAPUC')
    s.ceil(c + 218, 'CAPUC')
    s.add(c + 235, 'OVULO', 100, 3, 24)
    s.add(c + 260, 'MONO', 90)
    s.add(c + 270, 'HIJO', 130, 6, 12, -40)
    s.floor(c + 295, 'CAPU')
    s.ceil(c + 300, 'CAPUC')
    s.add(c + 320, 'PORTA', 90, cap='S')
    s.add(c + 340, 'OVULO', 60, 4, 20)
    s.add(c + 370, 'HIJO', 80, 8, 10, -24)
    s.add(c + 400, 'MONO', 50)
    s.add(c + 410, 'MONO', 110)
    s.floor(c + 440, 'CAPU')
    s.floor(c + 446, 'CAPU')
    s.ceil(c + 452, 'CAPUC')
    s.add(c + 470, 'PORTA', 80, cap='L')
    s.add(c + 490, 'OVULO', 90, 4, 18)
    s.add(c + 520, 'HIJO', 60, 8, 9, -20)
    s.add(c + 525, 'HIJO', 120, 8, 9, -36)
    s.add(c + 570, 'MONO', 80)
    s.floor(c + 590, 'CAPU')
    s.ceil(c + 596, 'CAPUC')
    s.add(c + 620, 'OVULO', 70, 5, 16)
    s.add(c + 660, 'PORTA', 90, cap='P')
    s.add(c + 690, 'HIJO', 90, 10, 8, -28)
    s.add(c + 800, BOSS, 0)
    return t, s


# ---------------------------------------------------------------- PHASE 5  EL CORAZÓN DE JÚPITER
def phase5():
    t = Terrain()
    t.run(1000, 3, 4)     # flat, continuous floor and ceiling (no ramps)
    s = Script(t)
    c = 40
    s.add(c, 'NUBE', 70, 3, 30)
    s.add(c + 20, 'SOMBRA', 30, 4, 16, 20)
    s.add(c + 45, 'RAYO', 0, param=150)
    s.add(c + 60, 'PORTA', 90, cap='P')
    s.add(c + 75, 'ESPEC', 100, 3, 36)
    s.add(c + 100, 'VAMP', 80, 8, 8, 30)
    s.add(c + 125, 'RAYO', 0, param=120)
    s.add(c + 130, 'RAYO', 0, param=200)
    s.add(c + 150, 'NUBE', 110, 4, 24)
    s.add(c + 175, 'SOMBRA', 160, 5, 14, -20)
    s.add(c + 200, 'PORTA', 80, cap='S')
    s.add(c + 215, 'ESPEC', 60, 4, 30)
    s.add(c + 240, 'RAYO', 0, param=100)
    s.add(c + 244, 'RAYO', 0, param=180)
    s.add(c + 260, 'VAMP', 120, 10, 7, 24)
    s.add(c + 290, 'NUBE', 60, 5, 20)
    s.add(c + 320, 'SOMBRA', 30, 6, 12, 24)
    s.add(c + 330, 'SOMBRA', 160, 6, 12, -24)
    s.add(c + 360, 'PORTA', 90, cap='O')
    s.add(c + 380, 'RAYO', 0, param=90)
    s.add(c + 384, 'RAYO', 0, param=150)
    s.add(c + 388, 'RAYO', 0, param=210)
    s.add(c + 410, 'ESPEC', 90, 5, 24)
    s.add(c + 440, 'NUBE', 90, 6, 16)
    s.add(c + 480, 'VAMP', 60, 10, 6, 30)
    s.add(c + 490, 'VAMP', 130, 10, 6, 30)
    s.add(c + 520, 'PORTA', 80, cap='P')
    s.add(c + 540, 'SOMBRA', 30, 8, 10, 28)
    s.add(c + 560, 'RAYO', 0, param=110)
    s.add(c + 566, 'RAYO', 0, param=190)
    s.add(c + 590, 'NUBE', 70, 6, 14)
    s.add(c + 600, 'ESPEC', 120, 4, 24)
    s.add(c + 640, 'PORTA', 90, cap='S')
    s.add(c + 660, 'SOMBRA', 160, 8, 10, -28)
    s.add(c + 680, 'RAYO', 0, param=130)
    s.add(c + 700, 'NUBE', 100, 8, 12)
    s.add(c + 800, BOSS, 0)
    return t, s


# boss placement: (screen row of top, target screen x of the left edge)
BOSSPOS = {1: (8, 184), 2: (6, 112), 3: (5, 104), 4: (4, 160), 5: (6, 152)}
# band scroll modes per phase: 0 cam, 1 cam/2, 2 cam/4, 3 cam/16
BANDS = {1: (0, 0, 1, 1, 0, 0), 2: (0, 0, 1, 1, 0, 0), 3: (0, 0, 1, 1, 0, 0), 4: (0, 0, 1, 1, 0, 0),
         5: (0, 0, 1, 1, 0, 0)}
# bands that switch to the boss scroll during the fight (bit n = band n)
BOSSBANDS = {1: 0b111100, 2: 0b011110, 3: 0b011110, 4: 0b011110, 5: 0b011110}
SPEED = {1: 0x0100, 2: 0x0100, 3: 0x00E0, 4: 0x0100, 5: 0x0120}
TERRAIN = {1: 1, 2: 1, 3: 1, 4: 1, 5: 1}

PHASES = {1: phase1, 2: phase2, 3: phase3, 4: phase4, 5: phase5}


def emit(k):
    m = meta['p%d' % k]
    terr, scr = PHASES[k]()
    L = ['; generated by levels.py - phase %d (bank %d)' % (k, k + 1)]
    p = 'p%d_' % k
    ts = segs(m['tbase'], m['tiles'])
    bs = segs(m['bbase'], m['btiles'])
    brow, bx = BOSSPOS[k]
    extra = m['spr_extra']
    L += [p + 'header:',
          ' dw %stiles' % p,
          ' dw %d,%d,%d,%d' % (ts[0][0], ts[0][1], ts[1][0], ts[1][1]),
          ' dw %sbtiles' % p,
          ' dw %d,%d,%d,%d' % (bs[0][0], bs[0][1], bs[1][0], bs[1][1]),
          ' dw %spal, %sbackdrop, %sspr, %d, %ssprtab' % (p, p, p, m['sprn'] * 32, p),
          ' dw %sterr0, %sterr1' % (p, p),
          ' db %d,%d' % (m['top_h'], m['bot_h']),
          ' dw %smap, %sscript, %sbmap' % (p, p, p),
          ' db %d,%d,%d,%d' % (m['boss_w'], m['boss_h'], brow, bx),
          ' db %s' % ','.join(str(v) for v in BANDS[k]),
          ' db %d' % (m['solid']),
          ' dw %d' % SPEED[k],
          ' db %d' % BOSSBANDS[k],
          ' db %d' % TERRAIN[k],
          ' db %d,%d,%d' % (extra.get('BOLT1', 0), extra.get('BOLT2', 0), extra.get('TELE', 0)),
          ]
    for nm in ('tiles', 'btiles', 'pal', 'backdrop', 'spr', 'sprtab'):
        L += [p + nm + ':', ' incbin "../build/p%d_%s.bin"' % (k, nm)]
    for i in (0, 1):
        L.append('%sterr%d:' % (p, i))
        if os.path.exists(os.path.join(B, 'p%d_terr%d.bin' % (k, i))):
            L.append(' incbin "../build/p%d_terr%d.bin"' % (k, i))
        else:
            L.append(' dw 0')
    L += [p + 'bmap:', ' incbin "../build/p%d_bmap.bin"' % k]
    L.append(p + 'map:')
    if terr:
        for n, a, b in terr.rle():
            L.append(' db %d,%d,%d' % (n, a, b))
    else:
        L.append(' db 0,0,0')
    L.append(p + 'script:')
    for (col, typ, y, cnt, gap, par, cap) in scr.data():
        L.append(' dw %d\n db %d,%d,%d,%d,%d,%d' % (col, typ, y, cnt, gap, par, cap))
    L.append(' dw $FFFF')
    L.append(p + 'end:')
    L.append(' assert %send <= $C000, "phase %d bank overflow"' % (p, k))
    open(os.path.join(B, 'phase%d.inc' % k), 'w').write('\n'.join(L) + '\n')
    return len(scr.r), (len(terr.cols) if terr else 0)


for k in PHASES:
    n, cols = emit(k)
    print('phase %d: %d script records, %d terrain cols' % (k, n, cols))
print('levels ok')

# ---------------------------------------------------------------- math tables
import math
T = ['; generated by levels.py - math tables']
sinv = [int(round(127 * math.sin(i * 2 * math.pi / 64))) & 255 for i in range(64)]
T.append('sin64:\n db ' + ','.join(str(v) for v in sinv))
for name, sp in (('vel_slow', 1.25), ('vel_med', 1.75), ('vel_fast', 2.4)):
    vs = []
    for i in range(64):
        a = i * 2 * math.pi / 64
        vs += [int(round(math.cos(a) * sp * 16)) & 255, int(round(math.sin(a) * sp * 16)) & 255]
    T.append(name + ':\n db ' + ','.join(str(v) for v in vs))
open(os.path.join(B, 'tables.inc'), 'w').write('\n'.join(T) + '\n')
