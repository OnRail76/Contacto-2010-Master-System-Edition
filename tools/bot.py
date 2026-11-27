import sys, os, random
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from play import *
EN = S['enemies']
def ents(m):
    out = []
    for i in range(12):
        o = EN - 0xC000 + 32 * i
        r = m.ram
        if r[o]:
            out.append((r[o], r[o + 3], r[o + 5]))
    return out
class Bot:
    def __init__(s): s.t = 0
    def __call__(s, m):
        s.t += 1
        py = ram(m, 'p_y'); px = ram(m, 'p_x')
        es = [e for e in ents(m) if e[0] != 21 and e[1] > px]
        pad = B1 if (s.t % 2) else 0
        ty = 90
        if es:
            e = min(es, key=lambda e: e[1])
            ty = e[2]
        if ram(m, 'stage_state') >= 2:
            ty = 60 + (s.t // 90 % 3) * 30
            # aim at the first open weak point that still has hp
            op = ram(m, 'b_open'); by = ram(m, 'b_y')
            for k in range(4):
                if (op >> k) & 1 and ram(m, 'b_wphp') if False else False:
                    pass
            for k in range(4):
                if (op >> k) & 1 and m.ram[S['b_wphp'] - 0xC000 + k] > 0:
                    ty = by + m.ram[S['b_wpy'] - 0xC000 + k] + 4
                    break
        if py < ty - 3: pad |= DOWN
        elif py > ty + 3: pad |= UP
        if px > 70: pad |= LEFT
        elif px < 50: pad |= RIGHT
        return pad
