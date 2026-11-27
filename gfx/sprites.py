"""Hand-drawn sprite art for CONTACTO 2010 (Sega Master System).
Palette chars (see pal.py): . transparent k black w white g lightgrey d darkgrey c cyan s sky
b blue n navy y yellow o orange r red m magenta p palepink v purple l lavender
"""
import math, random


# ---------------------------------------------------------------- helpers
def pad(rows, w=16, h=16, bottom=False):
    rows = [r.ljust(w, '.')[:w] for r in rows]
    while len(rows) < h:
        rows = (['.' * w] + rows) if bottom else (rows + ['.' * w])
    assert len(rows) == h, (len(rows), h)
    return rows


def symh(left, w=16, h=16):
    """left half rows (w/2) mirrored to the right"""
    return pad([r.ljust(w // 2, '.') + r.ljust(w // 2, '.')[::-1] for r in left], w, h)


def symv(top, shade=None):
    """top half mirrored downwards; shade = dict of char substitutions for the lower half"""
    bot = [r for r in reversed(top)]
    if shade:
        bot = [''.join(shade.get(c, c) for c in r) for r in bot]
    return top + bot


def vflip(g):
    return list(reversed(g))


def hflip(g):
    return [r[::-1] for r in g]


def sub(g, m):
    return [''.join(m.get(c, c) for c in r) for r in g]


def ground(g):
    """push drawing down so its last non-empty row is the bottom row"""
    g = list(g)
    while g[-1].strip('.') == '':
        g = [g[-1]] + g[:-1]
    return g


def canvas(w=16, h=16):
    return [['.'] * w for _ in range(h)]


def put(c, x, y, ch):
    if 0 <= y < len(c) and 0 <= x < len(c[0]):
        c[y][x] = ch


def disc(c, cx, cy, r, ch):
    for y in range(len(c)):
        for x in range(len(c[0])):
            if (x + .5 - cx) ** 2 + (y + .5 - cy) ** 2 <= r * r:
                c[y][x] = ch


def outline(c, ch='k'):
    h, w = len(c), len(c[0])
    o = [row[:] for row in c]
    for y in range(h):
        for x in range(w):
            if c[y][x] == '.':
                for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    xx, yy = x + dx, y + dy
                    if 0 <= xx < w and 0 <= yy < h and c[yy][xx] not in '.k':
                        o[y][x] = ch
                        break
    return o


def rows(c):
    return [''.join(r) for r in c]


# ================================================================ FIREBIRD 01 (24x16)
# top-down interceptor, nose to the right; gunmetal-white hull, cyan canopy, red flashes,
# twin engines with afterburner.
FB_TOP = [
    "........................",
    ".....kk.................",
    ".....kgk................",
    "....kgwrk...............",
    "...kdgwwrkk.............",
    "yok.kdgwwgddkk..........",
    "wyokdggwwwwggddkkkk.....",
    "..kdgwwwwwccswwwwwgggwwk",
]
FB_TOP_UP = [
    "........................",
    "........................",
    "........................",
    ".....kk.................",
    "....kdgrkk..............",
    "yok.kdgwwgddkk..........",
    "wyokdggwwwwggddkkkk.....",
    "..kdgwwwwwccswwwwwgggwwk",
]
FB_BOT = [   # lower half (row 8..15), darker shading
    "..kdgggggwsbbggggggddddk",
    "wyokddggggggddddkkkk....",
    "yok.kddggggddkk.........",
    "...kddgggrkk............",
    "....kdggrk..............",
    ".....kdgk...............",
    ".....kk.................",
    "........................",
]
FB_BOT_UP = [
    "..kdgggggwsbbggggggddddk",
    "wyokddggggggddddkkkk....",
    "yok.kddgggggddkk........",
    "...kddggggrkk...........",
    "...kdddgggrk............",
    "....kddgggk.............",
    ".....kddgk..............",
    "......kkk...............",
]


def _flame(g, alt):
    if not alt:
        return g
    out = []
    for r in g:
        head = r[:3].replace('w', '1').replace('y', 'w').replace('o', 'y').replace('1', 'o')
        out.append(head + r[3:])
    return out


def firebird(att, alt):
    if att == 0:
        g = FB_TOP + FB_BOT
    elif att == 1:          # climbing: upper wing foreshortened
        g = FB_TOP_UP + FB_BOT_UP
    else:                   # diving: mirror of climbing (shade swapped)
        g = vflip(FB_TOP_UP + FB_BOT_UP)
        g = sub(g, {})
    return _flame(g, alt)


FIREBIRD = {}
for att, nm in ((0, 'MID'), (1, 'UP'), (2, 'DN')):
    for alt in (0, 1):
        FIREBIRD['FB_%s%d' % (nm, alt)] = firebird(att, alt)

# ================================================================ player shots (8x8)
SHOT_P1 = pad(["", "", "", "..oyyww.", "..oyyww.", "", "", ""], 8, 8)
SHOT_P2 = pad(["", "", ".oyyw...", "oyywwww.", "oyywwww.", ".oyyw...", "", ""], 8, 8)
SHOT_P3 = pad(["", "..oyw...", ".oyywww.", "oyywwwww", "oyywwwww", ".oyywww.", "..oyw...", ""], 8, 8)
SHOT_VEC = pad(["", "", "", "sccwwww.", "sccwwww.", "", "", ""], 8, 8)
SHOT_LAS = pad(["", "", "cccccccc", "wwwwwwww", "wwwwwwww", "cccccccc", "", ""], 8, 8)
SHOT_LASH = pad(["", "", "...scccc", "..cwwwww", "..cwwwww", "...scccc", "", ""], 8, 8)  # beam head (left end)
SHOT_ORB1 = pad(["..oooo..", ".oyyyyo.", "oyywwyyo", "oywwwwyo", "oywwwwyo", "oyywwyyo", ".oyyyyo.", "..oooo.."], 8, 8)
SHOT_ORB2 = pad(["...oo...", ".ooyyoo.", ".oywwyo.", "oywwwwyo", "oywwwwyo", ".oywwyo.", ".ooyyoo.", "...oo..."], 8, 8)

# ================================================================ enemy bullets (8x8) magenta family
EB_A = pad(["", "..kmmk..", ".kmppmk.", ".mpwwpm.", ".mpwwpm.", ".kmppmk.", "..kmmk..", ""], 8, 8)
EB_B = pad(["", "..kmmk..", ".kmmmmk.", ".mmwwmm.", ".mmwwmm.", ".kmmmmk.", "..kmmk..", ""], 8, 8)
EB_BIG = pad(["..mmmm..", ".mppppm.", "mppwwppm", "mpwwwwpm", "mpwwwwpm", "mppwwppm", ".mppppm.", "..mmmm.."], 8, 8)
EB_RED = pad(["", "", "..rrrr..", ".rowwor.", ".rowwor.", "..rrrr..", "", ""], 8, 8)

# ================================================================ capsules (16x8)
LETTER = {
    'P': ["##.", "#.#", "##.", "#..", "#.."],
    'D': ["##.", "#.#", "#.#", "#.#", "##."],
    'L': ["#..", "#..", "#..", "#..", "###"],
    'O': [".#.", "#.#", "#.#", "#.#", ".#."],
    'S': [".##", "#..", ".#.", "..#", "##."],
}
CAPCOL = {'P': 'y', 'D': 'c', 'L': 'l', 'O': 'o', 'S': 's'}


def capsule(letter, glow):
    body = ["...kkkkkkkkkk...",
            "..kgwwwwwwwwgk..",
            ".kgw111111111dk.",
            "kgw11111111111dk",
            "kgw11111111111dk",
            ".kd111111111ddk.",
            "..kddddddddddk..",
            "...kkkkkkkkkk..."]
    col = CAPCOL[letter]
    if glow:
        col = 'w' if col != 'w' else 'g'
    g = [list(r.replace('1', col)) for r in body]
    for y, r in enumerate(LETTER[letter]):
        for x, ch in enumerate(r):
            if ch == '#':
                g[1 + y][7 + x] = 'k'
    return rows(g)


# ================================================================ explosions (16x16 x4, 8x8 spark x2)
def explosion(frame, seed=3):
    rnd = random.Random(seed + frame * 11)
    c = canvas()
    R = [3.2, 5.6, 7.2, 7.8][frame]
    for y in range(16):
        for x in range(16):
            d = math.hypot(x + .5 - 8, y + .5 - 8) + rnd.uniform(-1.3, 1.3)
            if d > R:
                continue
            t = d / R
            if frame == 0:
                ch = 'w' if t < .55 else 'y'
            elif frame == 1:
                ch = 'w' if t < .3 else 'y' if t < .65 else 'o'
            elif frame == 2:
                ch = 'y' if t < .25 else 'o' if t < .6 else 'r' if t < .9 else '.'
                if .35 < t < .55 and rnd.random() < .3:
                    ch = '.'
            else:
                ch = 'r' if t < .3 else 'd' if t < .8 else '.'
                if rnd.random() < .45:
                    ch = '.'
            c[y][x] = ch
    return rows(c)


SPARK1 = pad(["", "...w....", ".w.y.w..", "..yww...", ".wywy.w.", "..wy....", ".w..w...", ""], 8, 8)
SPARK2 = pad(["y......y", "...o....", ".o...o..", "...w....", "..o.o...", "o......o", "...o....", ""], 8, 8)
SHIELD1 = pad(["", "...w....", "...c....", ".wcwcw..", "...c....", "...w....", "", ""], 8, 8)
SHIELD2 = pad(["", ".w...w..", "..c.c...", "...w....", "..c.c...", ".w...w..", "", ""], 8, 8)
WARN = pad(["...ww...", "..wmmw..", "..wmmw..", "..wmmw..", "...ww...", "...mm...", "...ww...", ""], 8, 8)
BOLT1 = pad(["...wl...", "....wl..", "....lw..", "...lw...", "..lw....", "..wl....", "...lw...", "....wl.."], 8, 8)
BOLT2 = pad(["....lw..", "...wl...", "..wl....", "..lw....", "...wl...", "....lw..", "....wl..", "...lw..."], 8, 8)
TELE = pad(["...m....", "........", "...m....", "........", "...m....", "........", "...m....", "........"], 8, 8)


# ================================================================ boss overlays (common)
def core(frame):
    c = canvas()
    disc(c, 8, 8, 7.5, 'r' if frame == 0 else 'm')
    disc(c, 8, 8, 5.5, 'o' if frame == 0 else 'p')
    disc(c, 8, 8, 3.5, 'y' if frame == 0 else 'w')
    disc(c, 7, 7, 1.6, 'w')
    c = outline(c)
    return rows(c)


EYE1 = pad(["", "kkkkkkkk", "kmmmmmmk", "mpwwwwpm", "mpwwwwpm", "kmmmmmmk", "kkkkkkkk", ""], 8, 8)
EYE2 = pad(["", "", "kmmmmmmk", "mmppppmm", "mmppppmm", "kmmmmmmk", "", ""], 8, 8)

# ================================================================ ENEMIES (16x16 unless noted)
FRAG = pad([
    "................",
    ".......kk.......",
    ".....kkgwk......",
    "....kdgwwgk.....",
    "...kdggwwggkk...",
    "..kddgggggwgdk..",
    "..kddgdgggggdk..",
    ".kdddddgggddgdk.",
    ".kbbsdddgdddddk.",
    ".ksskkddddddddk.",
    "..kbbkdddddddk..",
    "...kk.kdddddk...",
    "......kkkdkk....",
    "........kk......",
])
FRAG2 = sub(FRAG, {'k': 'm', 'd': 'v'})


def monolith(lit):
    g = []
    for y in range(32):
        if y == 0:
            r = "...kkkkkkkkkk..."
        elif y == 31:
            r = "..klllllllllvk.."      # closed bottom: same frame bar as the top
        else:
            inner = list("kkkkkkkk")
            if y % 5 == 3 and 4 < y < 28:
                inner = list("knmmmmnk" if not lit else "kmppppmk")
                if lit and y % 10 == 3:
                    inner = list("kpwwwwpk")
            r = "..kl" + ''.join(inner) + "vk.."
            if y == 1:
                r = "..klllllllllvk.."
        g.append(r)
    return g


DRON_TOP = [
    "................",
    "..........kk....",
    ".........kgdk...",
    "........kgwgdk..",
    "....kkkkgwwgdkk.",
    "..kkddgggwwggddk",
    ".kroddggggbbgddk",
    "krrodgggbbsbgdkk",
]


def dron(alt):
    top = list(DRON_TOP)
    if alt:  # wings tilted
        top[1] = "................"
        top[2] = "...........kk..."
        top[3] = ".........kkgdk.."
    g = symv(top, {'w': 'g', 'g': 'd', 's': 'b'})
    if alt:
        g = [r[:15] + ('y' if 6 <= i <= 9 else r[15]) for i, r in enumerate(g)]
    return g


def rele(lit):
    c = canvas()
    for x in range(1, 15):
        put(c, x, 7, 'g'); put(c, x, 8, 'd')
    for y in range(1, 15):
        put(c, 7, y, 'g'); put(c, 8, y, 'd')
    for (x, y) in ((1, 7), (1, 8), (14, 7), (14, 8), (7, 1), (8, 1), (7, 14), (8, 14)):
        put(c, x, y, 'r' if not lit else 'm')
    disc(c, 8, 8, 5.3, 'g')
    disc(c, 7.5, 7.5, 4.3, 'w')
    disc(c, 8.3, 8.3, 4.1, 'g')
    disc(c, 8, 8, 3.2, 'd')
    disc(c, 8, 8, 2.2, 'r' if not lit else 'w')
    disc(c, 8, 8, 1.1, 'm' if not lit else 'w')
    return rows(outline(c))


RELE = rele(0)
RELE2 = rele(1)

SONDA = symh([
    "",
    "",
    "kkkk....",
    "ksbk...k",
    "kbsk..kg",
    "ksbkkkgw",
    "kbskddgr",
    "ksbkddgr",
    "kbskkkdg",
    "ksbk..kd",
    "kkkk...k",
    "......m.",
    ".....m..",
    "......m.",
])
SONDA2 = sub(SONDA, {'r': 'y', 'm': 'p'})

ESPECTRO = symh([
    "",
    ".....lll",
    "....lwww",
    "...lwwww",
    "...lwkkw",
    "...lwkkw",
    "...lwwww",
    "...lwwwk",
    "....lwww",
    "....lkwk",
    "....lwww",
    ".....lll",
    "....l..l",
    "...l..l.",
    "..l...l.",
])
ESPECTRO2 = symh([
    "",
    ".....lll",
    "....lwww",
    "...lwwww",
    "...lwkkw",
    "...lwkkw",
    "...lwwww",
    "...lwwwk",
    "....lwww",
    "....lkwk",
    "....lwww",
    ".....lll",
    "...l.l..",
    "..l...l.",
    "...l...l",
])

PORTA_Q = [
    "........",
    ".....kkk",
    "...kkdgg",
    "..kdgggw",
    ".kdgwooo",
    ".kdgoyyy",
    "kdgoyyww",
    "kdgoyyww",
]


def portador(alt):
    q = PORTA_Q
    if alt:
        q = sub(q, {'y': 'o', 'o': 'r', 'w': 'y'})
    top = [r + r[::-1] for r in q]
    return symv(top, {'g': 'd', 'w': 'y' if not alt else 'o'})


def parasito(alt):
    c = canvas()
    for a in range(8):
        ang = a * math.pi / 4 + (math.pi / 8 if alt else 0)
        for t in (5.0, 6.0, 7.0):
            put(c, int(8 + math.cos(ang) * t), int(8 + math.sin(ang) * t), 'v' if t < 7 else 'm')
    disc(c, 8, 8, 4.6, 'm')
    disc(c, 8, 8, 3.2, 'p')
    disc(c, 7.5, 7.5, 1.7, 'w')
    return rows(outline(c))


MAND_OPEN = ground(pad([
    "kk............kk",
    "kgk..........kgk",
    "kgdk........kdgk",
    "kgwdk......kdwgk",
    "kgwgdk....kdgwgk",
    ".kgwgdkwwkdgwgk.",
    ".kgwgdrrrrdgwgk.",
    "..kgwdrmmrdwgk..",
    "..kgwgdrrdgwgk..",
    "...kgggddgggk...",
    "..kddddddddddk..",
    ".kbbbbbbbbbbbbk.",
    ".kkkkkkkkkkkkkk.",
]))
MAND_SHUT = ground(pad([
    "......kkkk......",
    ".....kgwwgk.....",
    "....kgwgwwgk....",
    "....kgwgwwgk....",
    "....kgwgwwgk....",
    "...kgggdggggk...",
    "..kddddddddddk..",
    ".kbbbbbbbbbbbbk.",
    ".kkkkkkkkkkkkkk.",
]))

VAMP_L_UP = [
    "k.......",
    "vk......",
    "vvk.....",
    "vlvk..k.",
    "vvlvk.vk",
    "vvvlvkvv",
    ".vvvvvvr",
    "..vvvvvv",
    "...k.vvv",
    "......vw",
    "......k.",
]
VAMP_L_DN = [
    "",
    "",
    "",
    "......k.",
    "......vk",
    "..kkkkvv",
    ".kvvvvvr",
    "kvlvvvvv",
    "vlvk.vvv",
    "vvk...vw",
    "vk....k.",
    "k.......",
]

LARVA1 = pad([
    "",
    "",
    "",
    "",
    ".......kkkk.....",
    "...kkkkpppplkk..",
    "..kppkpwwplpppk.",
    ".kpkkpwwpplppppk",
    "krrkppppplpppppk",
    "krrkpppplppplpk.",
    ".kpkppplppkkkk..",
    "..kkkkkkkk......",
])
LARVA2 = pad([
    "",
    "",
    "",
    "",
    "",
    "...kkkk..kkkkk..",
    "..kppkpkkpppplk.",
    ".kpkkpwwpplpppk.",
    "krrkppwwplppppkk",
    "krrkpppplppplppk",
    ".kpkppplppkppppk",
    "..kkkkkkkk.kkkk.",
])

STALA = pad([
    "kkkkkkkkkkkkkkkk",
    ".kcwwccsscwwcsk.",
    "..kcwcsbscwcsk..",
    "..kcwcsbbscsk...",
    "...kcwsbbsck....",
    "...kcwsbbsk.....",
    "....kcsbsk......",
    "....kcwssk......",
    ".....kcsk.......",
    ".....kcsk.......",
    "......kck.......",
    "......kk........",
])
STALA2 = sub(STALA, {'c': 'w', 's': 'c', 'b': 's'})

OVULO = pad([
    ".....kkkkkk.....",
    "...kkmppppmkk...",
    "..kmpvnnnnvpmk..",
    ".kmpvnnnnnnvpmk.",
    ".kpvnnnpppnnvpk.",
    "kmpvnnpwwppnvpmk",
    "kmpvnnpwpkpnvpmk",
    "kmpvnppppppnvpmk",
    "kmpvnnpppppnvpmk",
    "kmpvnppnppnnvpmk",
    ".kpvnnppppnnvpk.",
    ".kmpvnnnnnnvpmk.",
    "..kmpvnnnnvpmk..",
    "...kkmppppmkk...",
    ".....kkkkkk.....",
])
OVULO2 = sub(OVULO, {'m': 'p', 'p': 'w', 'v': 'm'})

HIJO1 = pad([
    "................",
    "....kkkkk.......",
    "..kkpppppkk.....",
    ".kpppwwppppk....",
    ".kppwppppppk....",
    "kppkkppppppplk..",
    "kppkwkppppppplk.",
    "kpppppppppppplk.",
    ".kpmpppppppplk..",
    ".kppppppppplvk..",
    "..kkpppppplvvk..",
    "...kpkkpppllk...",
    "..kppk.kpplk....",
    "..kkk.kppkpk....",
    ".......kk.kk.vv.",
    "...........vv...",
])
HIJO2 = pad([
    "................",
    "....kkkkk.......",
    "..kkpppppkk.....",
    ".kpppwwppppk....",
    ".kppwppppppk....",
    "kppkkppppppplk..",
    "kppkwkppppppplk.",
    "kpppppppppppplk.",
    ".kpppppppppplk..",
    ".kpmmppppppllvk.",
    "..kkpppppplvvk..",
    "..kpkkkpppllk...",
    ".kppk..kpplk....",
    "..kk..kppkkpk...",
    "......kk...kk.v.",
    "............vv..",
])

CAPU_SHUT = ground(pad([
    ".......kk.......",
    "......kvlk......",
    ".....kvvllk.....",
    "....kvvvvlvk....",
    "....kvpvvvlk....",
    "...kvvvpvvvlk...",
    "...kvvvvvpvvk...",
    "...kvpvvvvvvk...",
    "....kvvvpvvk....",
    "...kmvvvvvvmk...",
    "..kmmkmmmmkmmk..",
    ".kkkkkkkkkkkkkk.",
]))
CAPU_OPEN = ground(pad([
    "..kk........kk..",
    ".kvlk......kvlk.",
    ".kvvlk....kvvlk.",
    "..kvvlkkkkkvvk..",
    "..kvvkpwwpkvvk..",
    "...kvkwwwwkvk...",
    "...kvkpwwpkvk...",
    "...kvvkppkvvk...",
    "....kvvvvvvk....",
    "...kmvvvvvvmk...",
    "..kmmkmmmmkmmk..",
    ".kkkkkkkkkkkkkk.",
]))


def nube(alt):
    c = canvas()
    disc(c, 8, 8, 7.2, 'v')
    disc(c, 8, 8, 5.4, 'l')
    disc(c, 8, 8, 3.4, 'p' if alt else 'w')
    disc(c, 8, 8, 1.8, 'w')
    rnd = random.Random(5 + alt)
    for i in range(10):
        a = rnd.uniform(0, 6.3)
        rr = rnd.uniform(5.5, 7.2)
        put(c, int(8 + math.cos(a) * rr), int(8 + math.sin(a) * rr), 'w' if i % 2 else 'm')
    return rows(outline(c))


SOMBRA1 = pad([
    "",
    "",
    "...kkkk.........",
    "..klwwlk........",
    ".klwkwkwl.......",
    ".klwwwwwlk......",
    ".klwkkwwllk.....",
    "..klwwwllllk....",
    "...kllllllvlk...",
    "....kkvllvvvlk..",
    "......kvvlvvvvk.",
    ".......kkvvkvvvk",
    "..........k.kvvk",
    ".............kvk",
    "..............k.",
])
SOMBRA2 = pad([
    "",
    "",
    "...kkkk.........",
    "..klwwlk........",
    ".klwkwkwl.......",
    ".klwwwwwlk......",
    ".klwkkwwllk.....",
    "..klwwwllllkk...",
    "...kllllllvvlk..",
    "....kkvlllvvvlk.",
    "......kkvvlvvvk.",
    "........kvvvkkk.",
    ".........kvvk...",
    "..........kvvk..",
    "...........kk...",
])


def vamp(frame):
    return symh(VAMP_L_UP if frame == 0 else VAMP_L_DN)


# ---------------------------------------------------------------- sprite set definitions
# (name, grid) ; grids are 8x8, 16x8, 16x16, 24x16 or 16x32
COMMON = [
    ('FB_MID0', FIREBIRD['FB_MID0']), ('FB_MID1', FIREBIRD['FB_MID1']),
    ('FB_UP0', FIREBIRD['FB_UP0']), ('FB_UP1', FIREBIRD['FB_UP1']),
    ('FB_DN0', FIREBIRD['FB_DN0']), ('FB_DN1', FIREBIRD['FB_DN1']),
    ('SHOT_P1', SHOT_P1), ('SHOT_P2', SHOT_P2), ('SHOT_P3', SHOT_P3), ('SHOT_VEC', SHOT_VEC),
    ('SHOT_LAS', SHOT_LAS), ('SHOT_LASH', SHOT_LASH), ('SHOT_ORB1', SHOT_ORB1), ('SHOT_ORB2', SHOT_ORB2),
    ('EB_A', EB_A), ('EB_B', EB_B), ('EB_BIG', EB_BIG), ('EB_RED', EB_RED),
    ('CAP_P', capsule('P', 0)), ('CAP_D', capsule('D', 0)), ('CAP_L', capsule('L', 0)),
    ('CAP_O', capsule('O', 0)), ('CAP_S', capsule('S', 0)), ('CAP_GLOW', capsule('S', 1)),
    ('EXP0', explosion(0)), ('EXP1', explosion(1)), ('EXP2', explosion(2)), ('EXP3', explosion(3)),
    ('SPARK1', SPARK1), ('SPARK2', SPARK2), ('SHIELD1', SHIELD1), ('SHIELD2', SHIELD2),
    ('WARN', WARN), ('CORE0', core(0)), ('CORE1', core(1)), ('EYE1', EYE1), ('EYE2', EYE2),
    ('PORTA0', portador(0)), ('PORTA1', portador(1)),
]

PHASE_SETS = {
    1: [('FRAG0', FRAG), ('FRAG1', FRAG2), ('MONO0', monolith(0)), ('MONO1', monolith(1)),
        ('DRON0', dron(0)), ('DRON1', dron(1)), ('SONDA0', SONDA), ('SONDA1', SONDA2),
        ('RELE0', RELE), ('RELE1', RELE2), ('ESPEC0', ESPECTRO), ('ESPEC1', ESPECTRO2)],
    2: [('SONDA0', SONDA), ('SONDA1', SONDA2), ('DRON0', dron(0)), ('DRON1', dron(1)),
        ('RELE0', RELE), ('RELE1', RELE2), ('RELEC0', vflip(RELE)), ('RELEC1', vflip(RELE2)),
        ('PARA0', parasito(0)), ('PARA1', parasito(1)),
        ('MAND0', MAND_SHUT), ('MAND1', MAND_OPEN), ('MANDC0', vflip(MAND_SHUT)), ('MANDC1', vflip(MAND_OPEN))],
    3: [('VAMP0', vamp(0)), ('VAMP1', vamp(1)), ('LARVA0', LARVA1), ('LARVA1', LARVA2),
        ('LARVAC0', vflip(LARVA1)), ('LARVAC1', vflip(LARVA2)),
        ('STALA0', STALA), ('STALA1', STALA2), ('PARA0', parasito(0)), ('PARA1', parasito(1))],
    4: [('OVULO0', OVULO), ('OVULO1', OVULO2), ('HIJO0', HIJO1), ('HIJO1', HIJO2),
        ('CAPU0', CAPU_SHUT), ('CAPU1', CAPU_OPEN), ('CAPUC0', vflip(CAPU_SHUT)), ('CAPUC1', vflip(CAPU_OPEN)),
        ('MONO0', monolith(0)), ('MONO1', monolith(1))],
    5: [('NUBE0', nube(0)), ('NUBE1', nube(1)), ('SOMBRA0', SOMBRA1), ('SOMBRA1', SOMBRA2),
        ('ESPEC0', ESPECTRO), ('ESPEC1', ESPECTRO2), ('VAMP0', vamp(0)), ('VAMP1', vamp(1)),
        ('BOLT1', BOLT1), ('BOLT2', BOLT2), ('TELE', TELE)],
}
