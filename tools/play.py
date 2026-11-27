import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from run import *
S = syms()
def start(m, cheat=False):
    m.run_frames(60)
    if cheat:
        m.run_frames(3, pad=lambda f: DOWN); m.run_frames(3)
        m.run_frames(3, pad=lambda f: DOWN); m.run_frames(3)
    m.run_frames(4, pad=lambda f: B1)
def ram(m, name, n=1):
    o = S[name] - 0xC000
    return m.ram[o] if n == 1 else bytes(m.ram[o:o + n])
