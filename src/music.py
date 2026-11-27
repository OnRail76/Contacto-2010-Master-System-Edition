#!/usr/bin/env python3
"""CONTACTO 2010 - original PSG music + SFX -> build/sound.inc
Style brief (Tony): cold, synthetic, technological; like the Mega SWIV "Stage 4" track
(dark minor keys ~140 bpm, sequenced 16th bass with octave jumps, fast arpeggios, tight drums).

Stream bytes (tone channels):
  n (1..63) note + duration (16ths)   0 = rest + duration
  $F0 v  volume (attenuation 0..15)   $F1 e  envelope (0 hold 1 slow 2 staccato 3 pluck)
  $F3 a  arpeggio chord (0 off, 1 min 2 maj 3 power 4 m7 5 phryg 6 oct 7 sus4 8 dim)
  $FF loop   $FE end
Drums: (1 kick 2 snare 3 hat 4 crash 5 open hat, 0 rest) + duration
Channels: ch0 lead, ch1 bass, ch2 arpeggio/pad (shared with tonal SFX), noise drums
"""
import os
CLOCK = 3579545
BASE_MIDI = 44
NAMES = {'C': 0, 'C#': 1, 'D': 2, 'D#': 3, 'E': 4, 'F': 5, 'F#': 6, 'G': 7, 'G#': 8, 'A': 9, 'A#': 10, 'B': 11}
FLAT = {'DB': 'C#', 'EB': 'D#', 'GB': 'F#', 'AB': 'G#', 'BB': 'A#'}
ARP = {'m': 1, 'M': 2, '5': 3, 'm7': 4, 'ph': 5, 'o': 6, 's4': 7, 'd': 8}


def midi(n):
    o = int(n[-1])
    p = n[:-1]
    p = FLAT.get(p.upper(), p)
    return 12 * (o + 1) + NAMES[p]


def name(m):
    return [k for k, v in NAMES.items() if v == m % 12][0] + str(m // 12 - 1)


def note_idx(n):
    i = midi(n) - BASE_MIDI
    assert 1 <= i <= 63, n
    return i


def period_table():
    out = [0]
    for i in range(1, 64):
        f = 440 * 2 ** ((i + BASE_MIDI - 69) / 12)
        out.append(min(1023, round(CLOCK / (32 * f))))
    return out


def seq(text, vol=None, env=None):
    b = []
    if vol is not None: b += [0xF0, vol]
    if env is not None: b += [0xF1, env]
    for tok in text.replace('|', ' ').split():
        if tok.startswith('v'):
            b += [0xF0, int(tok[1:])]; continue
        if tok.startswith('e'):
            b += [0xF1, int(tok[1:])]; continue
        if tok.startswith('a'):
            b += [0xF3, int(tok[1:])]; continue
        n, d = tok.split(':')
        d = int(d)
        while d > 255:
            b += [0 if n == 'r' else note_idx(n), 255]; d -= 255
        b += [0 if n == 'r' else note_idx(n), d]
    return b


def blen(text):
    return sum(int(t.split(':')[1]) for t in text.replace('|', ' ').split() if ':' in t)


def check(bars, L=16):
    for x in bars:
        assert blen(x) == L, (blen(x), x)


# ---------------------------------------------------------------- generators
BASS = {
    'pump': [0, 12, 0, 12, 0, 12, 0, 12, 0, 12, 0, 12, 0, 12, 0, 12],
    'drive': [0, 0, 12, 0, 0, 12, 0, 12, 0, 0, 12, 0, 0, 12, 7, 12],
    'gallop': [0, 0, 12, 0, 0, 12, 0, 0, 12, 0, 0, 12, 0, 12, 10, 12],
    'slow': [0, None, 12, None, 0, None, 7, None, 0, None, 12, None, 10, None, 7, None],
}


def bass_bar(root, style='pump'):
    r = midi(root)
    if r < midi('A2'):
        r += 12
    toks = []
    pat = BASS[style]
    i = 0
    while i < 16:
        k = pat[i]
        d = 1
        while i + d < 16 and pat[i + d] is None:
            d += 1
        toks.append('%s:%d' % (name(r + k), d) if k is not None else 'r:%d' % d)
        i += d
    return ' '.join(toks)


def arp_bars(chords, octave=4):
    """chords like 'Dm', 'Bb', 'A', 'C#m', 'Eph', 'Bbd' - one per bar ('X/Y' = half bars)"""
    import re
    out = []
    for c in chords:
        halves = c.split('/')
        toks = []
        for h in halves:
            m = re.match(r'([A-G])([#b]?)(.*)$', h)
            root = m.group(1) + m.group(2)
            root = FLAT.get(root.upper(), root.upper().replace('B', 'B') if '#' not in root else root)
            kind = m.group(3) or 'M'
            toks.append('a%d %s%d:%d' % (ARP[kind], root, octave, 16 // len(halves)))
        out.append(' '.join(toks))
    return out


def drums(text):
    D = {'r': 0, 'K': 1, 'S': 2, 'H': 3, 'C': 4, 'O': 5}
    b = []
    for tok in text.split():
        b += [D[tok[0]], int(tok[1:])]
    return b


GROOVE = 'K2 H1 H1 S2 H1 K1 K2 H2 S2 H2'
GROOVE2 = 'K1 H1 K1 H1 S1 H1 H1 K1 H1 K1 K1 H1 S1 H1 O2'
FOUR = 'K2 H2 K2 O2 K2 H2 K2 O2'
FILL = 'K2 H1 H1 S2 H2 K1 K1 S1 S1 S2 S2'
FILL2 = 'K1 S1 S1 S1 K1 S1 S1 S1 S1 S1 S1 S1 C4'
for g in (GROOVE, GROOVE2, FOUR, FILL, FILL2):
    assert sum(int(t[1:]) for t in g.split()) == 16, g


def drum_loop(n, groove=GROOVE, fill=FILL, crash_first=True):
    bars = []
    for i in range(n):
        g = fill if i % 4 == 3 else groove
        if i % 8 == 0 and crash_first:
            g = 'C' + g[1:]
        bars.append(g)
    return drums(' '.join(bars))


def song(lead, bass, arps, drm, lv=1, bv=2, av=7, lenv=1, aenv=0):
    check(lead); check(bass); check(arps)
    assert len(lead) == len(bass) == len(arps), (len(lead), len(bass), len(arps))
    return {'ch0': seq(' '.join(lead), vol=lv, env=lenv) + [0xFF],
            'ch1': seq(' '.join(bass), vol=bv, env=3) + [0xFF],
            'ch2': seq(' '.join(arps), vol=av, env=aenv) + [0xFF],
            'drum': drm + [0xFF]}


# ================================================================ STAGE 1  D minor, 150 bpm
s1_chords = ['Dm', 'Dm', 'Bb', 'C', 'Dm', 'Dm', 'Bb', 'A', 'Gm', 'Gm', 'Dm', 'Dm', 'Bb', 'C', 'A', 'A']
s1_roots = ['D3', 'D3', 'A#2', 'C3', 'D3', 'D3', 'A#2', 'A2', 'G2', 'G2', 'D3', 'D3', 'A#2', 'C3', 'A2', 'A2']
s1_lead = [
    'D5:3 A4:1 D5:2 F5:2 E5:2 D5:2 A4:4', 'C5:2 D5:2 F5:2 A5:4 G5:2 F5:2 E5:2',
    'F5:4 D5:2 A#4:2 D5:4 F5:4', 'E5:3 C5:1 G4:2 C5:2 E5:4 G5:4',
    'D5:3 A4:1 D5:2 F5:2 E5:2 D5:2 A4:4', 'A5:2 G5:2 F5:2 E5:2 F5:4 D5:4',
    'D5:2 F5:2 A#5:4 A5:2 G5:2 F5:4', 'E5:4 C#5:4 A4:4 r:4',
    'G4:2 A#4:2 D5:4 G5:6 F5:2', 'D#5:2 D5:2 A#4:4 G4:8',
    'A4:2 D5:2 F5:4 A5:6 G5:2', 'F5:2 E5:2 D5:4 A4:8',
    'A#4:2 D5:2 F5:2 A#5:6 A5:2 G5:2', 'G5:4 E5:2 C5:2 G4:4 C5:4',
    'C#5:2 E5:2 A5:4 G5:2 F5:2 E5:4', 'A5:8 r:4 A4:2 C#5:2']
STAGE1 = song(s1_lead, [bass_bar(r, 'drive') for r in s1_roots], arp_bars(s1_chords), drum_loop(16))

# ================================================================ STAGE 2  E phrygian, mechanical
s2_chords = ['Em', 'F', 'Em', 'D', 'Em', 'F', 'G', 'F', 'Am', 'G', 'F', 'Em', 'Am', 'G', 'F', 'Eph']
s2_roots = ['E2', 'F2', 'E2', 'D3', 'E2', 'F2', 'G2', 'F2', 'A2', 'G2', 'F2', 'E2', 'A2', 'G2', 'F2', 'E2']
s2_lead = [
    'E5:6 F5:2 E5:4 B4:4', 'C5:4 A4:2 F4:2 A4:4 C5:4',
    'B4:2 E5:2 G5:4 F5:2 E5:2 B4:4', 'D5:4 A4:4 F#4:4 D5:4',
    'E5:2 E5:1 E5:1 F5:2 E5:2 G5:4 E5:4', 'F5:2 A5:2 C6:4 A5:4 F5:4',
    'G5:4 D5:2 B4:2 G4:4 B4:4', 'A4:2 C5:2 F5:4 E5:4 F5:4',
    'E5:4 A5:4 C6:4 B5:2 A5:2', 'G5:6 D5:2 B4:8',
    'C5:2 F5:2 A5:4 G5:2 F5:2 E5:4', 'B4:2 E5:2 G5:4 F5:4 E5:4',
    'A5:4 E5:2 C5:2 A4:4 C5:4', 'D5:4 G5:4 B5:4 A5:2 G5:2',
    'F5:6 E5:2 C5:4 A4:4', 'E5:2 F5:2 E5:4 r:8']
STAGE2 = song(s2_lead, [bass_bar(r, 'pump') for r in s2_roots], arp_bars(s2_chords),
              drum_loop(16, GROOVE2, FILL), av=8)

# ================================================================ STAGE 3  C# minor, fast & icy
s3_chords = ['C#m', 'A', 'B', 'G#m', 'C#m', 'A', 'F#m', 'G#', 'Am', 'B', 'C#m', 'C#m', 'A', 'B', 'G#', 'G#']
s3_roots = ['C#3', 'A2', 'B2', 'G#2', 'C#3', 'A2', 'F#2', 'G#2', 'A2', 'B2', 'C#3', 'C#3', 'A2', 'B2', 'G#2', 'G#2']
s3_lead = [
    'G#5:2 C#6:2 E5:2 G#5:2 C#5:4 E5:4', 'C#5:2 E5:2 A5:4 G#5:2 E5:2 C#5:4',
    'D#5:2 F#5:2 B5:4 A5:2 G#5:2 F#5:4', 'G#5:8 D#5:4 B4:4',
    'C#6:2 B5:2 G#5:2 E5:2 C#5:4 G#5:4', 'A5:4 E5:2 C#5:2 A4:4 C#5:4',
    'F#5:2 A5:2 C#6:4 B5:2 A5:2 F#5:4', 'G#5:4 C6:4 D#6:4 C6:4',
    'E5:2 A5:2 C6:4 B5:2 A5:2 E5:4', 'F#5:4 D#5:2 B4:2 F#5:4 B5:4',
    'G#5:6 E5:2 C#5:8', 'E5:2 G#5:2 C#6:4 B5:4 G#5:4',
    'A5:2 C#6:2 E6:4 C#6:2 A5:2 E5:4', 'F#5:2 B5:2 D#6:4 B5:2 F#5:2 D#5:4',
    'C6:4 G#5:4 D#5:4 C5:4', 'G#5:8 r:8']
STAGE3 = song(s3_lead, [bass_bar(r, 'gallop') for r in s3_roots], arp_bars(s3_chords, 5),
              drum_loop(16, GROOVE, FILL2), av=8, lenv=2)

# ================================================================ STAGE 4  F minor, slow & eerie
s4_chords = ['Fm', 'Fm', 'Db', 'Db', 'Bbm', 'Bbm', 'C', 'C', 'Fm', 'Ab', 'Db', 'Bbm', 'Fm', 'Db', 'Cd', 'C']
s4_roots = ['F2', 'F2', 'C#3', 'C#3', 'A#2', 'A#2', 'C3', 'C3', 'F2', 'G#2', 'C#3', 'A#2', 'F2', 'C#3', 'C3', 'C3']
s4_lead = [
    'C5:8 G#4:4 F4:4', 'C5:2 C#5:2 C5:4 G#4:8',
    'F5:8 C#5:4 G#4:4', 'F5:2 G#5:2 F5:4 C#5:8',
    'C#5:8 A#4:4 F4:4', 'C#5:2 D#5:2 C#5:4 A#4:8',
    'E5:8 C5:4 G4:4', 'A#4:4 C5:4 E5:4 G5:4',
    'G#5:8 F5:4 C5:4', 'D#5:6 C5:2 G#4:8',
    'F5:4 G#5:4 C#6:4 C6:4', 'A#5:6 G#5:2 F5:8',
    'C6:8 G#5:4 F5:4', 'G#5:4 F5:4 C#5:4 F5:4',
    'D#5:4 F#5:4 A5:4 C6:4', 'E5:8 r:8']
STAGE4 = song(s4_lead, [bass_bar(r, 'slow') for r in s4_roots], arp_bars(s4_chords),
              drum_loop(16, 'K4 H2 H2 S4 H2 O2', 'K2 K2 S2 H2 S2 S2 S2 S2'), av=8)

# ================================================================ STAGE 5  A minor harmonic, intense
s5_chords = ['Am', 'F', 'Dm', 'E', 'Am', 'F', 'G', 'E', 'Dm', 'Am', 'Bbd', 'E', 'F', 'G', 'E', 'E']
s5_roots = ['A2', 'F2', 'D3', 'E2', 'A2', 'F2', 'G2', 'E2', 'D3', 'A2', 'A#2', 'E2', 'F2', 'G2', 'E2', 'E2']
s5_lead = [
    'A5:2 E5:2 A5:2 C6:2 B5:2 A5:2 G#5:2 E5:2', 'F5:4 A5:2 C6:2 F6:4 E6:4',
    'D6:2 A5:2 F5:2 D5:2 F5:2 A5:2 D6:4', 'B5:4 G#5:2 E5:2 G#5:4 B5:4',
    'C6:2 B5:2 A5:2 E5:2 A5:4 C6:4', 'A5:2 C6:2 F6:4 E6:2 C6:2 A5:4',
    'B5:4 G5:2 D5:2 G5:4 B5:4', 'G#5:2 B5:2 E6:4 D6:4 B5:4',
    'F5:4 D5:2 A4:2 D5:4 F5:4', 'E5:2 A5:2 C6:4 B5:2 A5:2 E5:4',
    'A#5:4 G5:2 E5:2 C#5:4 E5:4', 'G#5:4 B5:4 D6:4 E6:4',
    'F6:4 C6:2 A5:2 F5:4 A5:4', 'G5:4 D6:4 B5:4 G5:4',
    'E6:4 D6:2 C6:2 B5:4 G#5:4', 'E5:8 r:4 E5:2 G#5:2']
STAGE5 = song(s5_lead, [bass_bar(r, 'drive') for r in s5_roots], arp_bars(s5_chords, 4),
              drum_loop(16, GROOVE2, FILL2), av=7, lenv=2)

# ================================================================ BOSS  G minor, menacing
b_chords = ['Gm', 'Gm', 'Abph', 'Gm', 'Gm', 'Eb', 'Cm', 'D']
b_roots = ['G2', 'G2', 'G#2', 'G2', 'G2', 'D#3', 'C3', 'D3']
b_lead = [
    'G4:2 G4:1 G4:1 A#4:2 G4:2 C#5:1 D5:3 A#4:2 G4:2', 'D5:4 C#5:2 C5:2 A#4:4 A4:4',
    'G#4:2 C5:2 D#5:2 G#5:4 G5:2 F5:2 D#5:2', 'D5:8 G4:8',
    'G5:2 F#5:2 G5:2 D5:2 A#4:4 G4:4', 'D#5:4 G5:4 A#5:4 G5:4',
    'C5:2 D#5:2 G5:4 F5:2 D#5:2 C5:4', 'D5:2 F#5:2 A5:4 C6:4 A5:4']
BOSS = song(b_lead, [bass_bar(r, 'gallop') for r in b_roots], arp_bars(b_chords),
            drum_loop(8, GROOVE2, FILL2), av=8)

# ================================================================ FINAL BOSS  D phrygian dominant
f_chords = ['Dph', 'Eb', 'Dph', 'Cm', 'Dph', 'Eb', 'Bbd', 'A']
f_roots = ['D3', 'D#3', 'D3', 'C3', 'D3', 'D#3', 'A#2', 'A2']
f_lead = [
    'D5:2 D#5:2 F#5:2 G5:2 A5:4 F#5:4', 'G5:2 D#5:2 A#4:2 D#5:2 G5:4 A#5:4',
    'A5:2 F#5:2 D#5:2 D5:2 F#5:2 A5:2 D6:4', 'C6:4 G5:4 D#5:4 C5:4',
    'D6:2 A5:2 F#5:2 D5:2 D#5:2 F#5:2 A5:4', 'A#5:4 G5:4 D#5:4 A#5:4',
    'C#6:4 A#5:4 G5:4 E5:4', 'A5:8 C#5:4 E5:4']
FINAL = song(f_lead, [bass_bar(r, 'drive') for r in f_roots], arp_bars(f_chords), drum_loop(8, GROOVE2, FILL2))

# ================================================================ TITLE  D minor, slow pads
t_chords = ['Dm', 'Bb', 'Gm', 'A', 'Dm', 'Bb', 'C', 'A']
t_roots = ['D3', 'A#2', 'G2', 'A2', 'D3', 'A#2', 'C3', 'A2']
t_lead = ['D5:12 A4:4', 'A#4:8 D5:4 F5:4', 'G5:12 F5:2 E5:2', 'C#5:12 r:4',
          'A5:8 G5:4 F5:4', 'F5:8 D5:8', 'E5:4 G5:4 C6:8', 'A5:12 r:4']
TITLE = song(t_lead, [bass_bar(r, 'slow') for r in t_roots], arp_bars(t_chords),
             drum_loop(8, 'K4 H4 S4 H2 H2', 'K4 S2 S2 S2 S2 C4', False), av=9)


def jingle(lead, bass, arp, drm):
    return {'ch0': seq(lead, vol=1, env=1) + [0xFE], 'ch1': seq(bass, vol=2, env=3) + [0xFE],
            'ch2': seq(arp, vol=8, env=1) + [0xFE], 'drum': drums(drm) + [0xFE]}


READY = jingle('D5:2 F5:2 A5:2 D6:2 C6:2 A5:2 F5:2 A5:2 D6:16',
               bass_bar('D3', 'pump') + ' D3:16', 'a1 D4:16 a1 D4:16', 'K2 H2 S2 H2 K2 K2 S1 S1 S2 C16')
CLEAR = jingle('A4:2 D5:2 F#5:2 A5:2 G5:2 E5:2 C#5:2 E5:2 F#5:16',
               bass_bar('D3', 'pump') + ' D3:16', 'a2 D4:8 a2 A3:8 a2 D4:16', 'K2 H2 S2 H2 K2 K2 S1 S1 S2 C16')
OVER = jingle('A4:4 G#4:4 G4:4 F#4:4 F4:8 E4:8 D4:16', 'D3:16 A#2:16 A2:16',
              'a1 D4:16 a4 A#3:16 a8 A3:16', 'K16 S16 C16')
ENDING = song(['D5:6 F#5:2 A5:8', 'G5:6 B5:2 D6:8', 'C6:6 A5:2 E5:8', 'F#5:16',
               'D5:4 E5:4 F#5:4 A5:4', 'B5:8 G5:8', 'A5:4 G5:4 E5:4 C#5:4', 'D5:12 r:4'],
              [bass_bar(r, 'slow') for r in ['D3', 'G2', 'A2', 'D3', 'D3', 'G2', 'A2', 'D3']],
              arp_bars(['D', 'G', 'A', 'D', 'D', 'G', 'A', 'D']),
              drum_loop(8, 'K4 H4 S4 H4', 'K4 S2 S2 S2 S2 C4', False), av=8)
ENDING = {k: (v[:-1] + [0xFE]) for k, v in ENDING.items()}

SONGS = [('MUS_TITLE', TITLE, 7), ('MUS_STAGE1', STAGE1, 6), ('MUS_STAGE2', STAGE2, 6),
         ('MUS_STAGE3', STAGE3, 5), ('MUS_STAGE4', STAGE4, 7), ('MUS_STAGE5', STAGE5, 5),
         ('MUS_BOSS', BOSS, 5), ('MUS_FINAL', FINAL, 5), ('MUS_READY', READY, 6), ('MUS_CLEAR', CLEAR, 6),
         ('MUS_OVER', OVER, 8), ('MUS_ENDING', ENDING, 8)]


# ================================================================ SFX
# frames: (tone2 period, tone2 att, noise ctl or None, noise att); header: priority, flags
def sweep(p0, p1, n, v0=2, v1=12, nctl=None, nv=15):
    return [(int(p0 + (p1 - p0) * i / max(1, n - 1)), int(v0 + (v1 - v0) * i / max(1, n - 1)), nctl, nv)
            for i in range(n)]


def noise(n, ctl, v0, v1):
    return [(0, 15, ctl, int(v0 + (v1 - v0) * i / max(1, n - 1))) for i in range(n)]


SFX = [  # name, priority, flags, frames
    ('SFX_SHOT', 1, 2, noise(1, 4, 7, 7) + noise(3, 5, 8, 13)),
    ('SFX_LASER', 2, 1, sweep(60, 200, 8, 3, 13)),
    ('SFX_ORB', 2, 2, noise(2, 7, 5, 5) + noise(6, 6, 6, 13)),
    ('SFX_HIT', 2, 2, noise(3, 4, 6, 12)),
    ('SFX_EXPL', 4, 2, noise(2, 4, 1, 1) + noise(14, 6, 2, 14)),
    ('SFX_BIGBOOM', 8, 3, [(900 + i * 6, min(15, 4 + i // 3), 6 if i > 2 else 4, min(15, i // 3))
                           for i in range(36)]),
    ('SFX_DEATH', 9, 3, [(200 + i * 20, min(15, i // 4), 6, min(15, i // 5)) for i in range(50)]),
    ('SFX_POWER', 6, 1, sum([sweep(300 - 40 * k, 200 - 30 * k, 4, 3, 7) for k in range(5)], [])),
    ('SFX_EXTEND', 7, 1, sum([sweep(p, p, 4, 2, 6) for p in (254, 213, 190, 160, 127, 107, 95)], [])),
    ('SFX_SHIELD', 7, 1, sweep(120, 400, 12, 2, 14)),
    ('SFX_SELECT', 5, 1, sweep(150, 150, 5, 3, 12)),
    ('SFX_ALARM', 9, 1, sum([sweep(180, 180, 10, 2, 4) + sweep(240, 240, 10, 2, 4) for k in range(4)], [])),
    ('SFX_WARN', 3, 1, sweep(500, 480, 8, 4, 12) + sweep(400, 380, 8, 4, 12)),
    ('SFX_STATIC', 3, 2, [(0, 15, 4 + (i & 1), 6 + (i % 3) * 2) for i in range(14)]),
    ('SFX_THUNDER', 7, 2, noise(3, 4, 0, 2) + noise(24, 6, 1, 15)),
    ('SFX_CLANG', 1, 1, sweep(40, 44, 5, 5, 14)),
    ('SFX_BOSSHIT', 3, 3, [(900 - i * 30, 3 + i, 5, 4 + i) for i in range(8)]),
    ('SFX_OPEN', 6, 1, sweep(600, 120, 20, 3, 12)),
    ('SFX_CRACK', 7, 3, [(800 + i * 40, 2 + i // 2, 6, 1 + i // 2) for i in range(24)]),
]

per = period_table()
out = ['; generated by music.py - do not edit', 'note_periods:', ' dw ' + ','.join(str(p) for p in per)]
total = 0
for nm, sg, tempo in SONGS:
    lab = nm.lower()
    out.append('%s_data:' % lab)
    out.append(' dw %s_c0, %s_c1, %s_c2, %s_d' % ((lab,) * 4))
    for key, sfx in (('ch0', 'c0'), ('ch1', 'c1'), ('ch2', 'c2'), ('drum', 'd')):
        out.append('%s_%s:' % (lab, sfx))
        data = sg[key]
        total += len(data)
        for i in range(0, len(data), 24):
            out.append(' db ' + ','.join(str(x) for x in data[i:i + 24]))
for i, (nm, _, _) in enumerate(SONGS):
    out.append('%s equ %d' % (nm, i))
out.append('song_tempo:\n db ' + ','.join(str(t) for _, _, t in SONGS))
out.append('song_table:\n dw ' + ','.join('%s_data' % n.lower() for n, _, _ in SONGS))
for i, (nm, _, _, _) in enumerate(SFX):
    out.append('%s equ %d' % (nm, i + 1))
out.append('sfx_table:\n dw ' + ','.join('%s_data' % n.lower() for n, _, _, _ in SFX))
for nm, pri, fl, frames in SFX:
    out.append('%s_data:\n db %d,%d' % (nm.lower(), pri, fl))
    for (p, v2, nc, nv) in frames:
        out.append(' dw %d\n db %d,%d,%d' % (p, min(15, v2), 255 if nc is None else nc, min(15, nv)))
    out.append(' dw $FFFF')
    total += len(frames) * 5 + 4
os.makedirs(os.path.join(os.path.dirname(__file__), '..', 'build'), exist_ok=True)
open(os.path.join(os.path.dirname(__file__), '..', 'build', 'sound.inc'), 'w').write('\n'.join(out) + '\n')
print('sound data bytes ~', total)
