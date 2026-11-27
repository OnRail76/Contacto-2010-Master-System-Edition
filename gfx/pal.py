"""Shared palettes for CONTACTO 2010 (SMS: 2 bits per channel)."""
# sprite palette (CRAM 16..31); index 0 = transparent
SPAL = [(0, 0, 0),   # . transparent
        (0, 0, 0),   # k black (outline)
        (3, 3, 3),   # w white
        (2, 2, 2),   # g light grey
        (1, 1, 1),   # d dark grey
        (2, 3, 3),   # c light cyan
        (1, 2, 3),   # s sky blue
        (0, 1, 2),   # b blue
        (0, 0, 1),   # n navy
        (3, 3, 1),   # y yellow
        (3, 2, 0),   # o orange
        (3, 0, 0),   # r red
        (3, 0, 2),   # m magenta (enemy fire)
        (3, 2, 3),   # p pale pink
        (2, 0, 2),   # v purple
        (2, 1, 3)]   # l lavender
SCH = '.kwgdcsbnyormpvl'
SCHAR = {c: i for i, c in enumerate(SCH)}


def rgb(c):
    return tuple(v * 85 for v in c)


def sms(c):
    # CRAM output: push each 2-bit channel away from the colour's mean so the chosen
    # hues stay the same but read more saturated on the Master System
    m = sum(c) / 3.0
    v = [min(3, max(0, int(round(m + (x - m) * 2.2)))) for x in c]
    return v[0] | v[1] << 2 | v[2] << 4
