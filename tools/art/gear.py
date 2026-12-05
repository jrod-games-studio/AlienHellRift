"""Weapons, bullets, item icons, stat icons, hell floor/wall tiles."""
import math, os
import numpy as np
from PIL import Image
from px import *

OUT = (14, 6, 24)
METAL = (120, 128, 150)
DARK = (50, 52, 70)


# ------------------------------------------------------------------ guns --
def gun(body_len=12, body_h=6, barrel_len=10, barrel_h=3, col=(90, 96, 120), accent=(255, 90, 60),
        grip=True, mag=False, stock=False, scope=False, fat_barrel=False, glow=False, double=False, w=36, h=18):
    S = Spr(w, h)
    cy = h // 2
    x0 = 6 if stock else 3
    if stock:
        S.part(lambda d, f: rect(d, 1, cy - 2, x0 + 2, cy + 3, f), (110, 70, 50))
    S.part(lambda d, f: rect(d, x0, cy - body_h // 2, x0 + body_len, cy + body_h // 2, f), col)
    bx = x0 + body_len
    bh = barrel_h + (2 if fat_barrel else 0)
    if double:
        S.part(lambda d, f: (rect(d, bx, cy - 3, bx + barrel_len, cy - 1, f), rect(d, bx, cy + 1, bx + barrel_len, cy + 3, f)), (70, 74, 96))
    else:
        S.part(lambda d, f: rect(d, bx, cy - bh // 2, bx + barrel_len, cy + bh // 2, f), (70, 74, 96))
    if grip:
        S.part(lambda d, f: poly(d, [(x0 + 2, cy + body_h // 2), (x0 + 6, cy + body_h // 2), (x0 + 5, cy + body_h // 2 + 6), (x0 + 1, cy + body_h // 2 + 6)], f), (70, 50, 50))
    if mag:
        S.part(lambda d, f: rect(d, x0 + body_len // 2, cy + body_h // 2, x0 + body_len // 2 + 3, cy + body_h // 2 + 5, f), (60, 62, 80))
    if scope:
        S.part(lambda d, f: rect(d, x0 + 3, cy - body_h // 2 - 3, x0 + body_len - 2, cy - body_h // 2 - 1, f), (40, 44, 60))
        S.px(x0 + body_len - 2, cy - body_h // 2 - 2, (120, 255, 255))
    if glow:
        for k in range(0, body_len - 2, 3):
            S.px(x0 + 2 + k, cy, accent)
    S.px(bx + barrel_len, cy, accent) if not double else None
    S.outline(OUT)
    return S


def build_kit(kind, w=36, h=18):
    """engineering kit icons: spike trap, turret, tesla coil"""
    S = Spr(w, h)
    if kind == 'trap':
        S.part(lambda d, f: rect(d, 4, 11, 31, 16, f), (92, 96, 120))
        for i in range(5):
            x = 7 + i * 5
            S.part(lambda d, f, x=x: poly(d, [(x - 2, 11), (x, 2), (x + 2, 11)], f), (206, 212, 230), (120, 126, 150), (255, 255, 255), rim=1)
    elif kind == 'turret':
        S.part(lambda d, f: rect(d, 8, 12, 28, 16, f), (88, 92, 120))
        S.part(lambda d, f: rect(d, 12, 6, 24, 12, f), (126, 140, 180))
        S.part(lambda d, f: rect(d, 24, 7, 33, 9, f), (70, 74, 96))
        S.paint(lambda d, f: ell(d, 17, 9, 1.6, 1.6, f), (255, 90, 60))
    else:
        S.part(lambda d, f: rect(d, 10, 13, 26, 16, f), (92, 80, 130))
        S.part(lambda d, f: rect(d, 16, 5, 20, 13, f), (150, 150, 190))
        S.paint(lambda d, f: ell(d, 18, 4, 4, 4, f), (120, 210, 255))
        S.paint(lambda d, f: ell(d, 18, 4, 1.8, 1.8, f), (255, 255, 255))
        S.px(11, 3, (180, 240, 255)); S.px(10, 4, (180, 240, 255)); S.px(25, 4, (180, 240, 255)); S.px(26, 3, (180, 240, 255))
    S.outline(OUT)
    return S


GUN_SPRITES = {
    1: lambda: gun(9, 5, 7, 3, (96, 110, 150), mag=True, accent=(120, 220, 255)),                              # rift repeater
    2: lambda: gun(8, 5, 6, 3, (150, 70, 50), accent=(255, 150, 60)),                                          # hellfire pistol
    3: lambda: gun(10, 8, 10, 6, (80, 40, 120), fat_barrel=True, glow=True, accent=(200, 120, 255)),          # void canon
    4: lambda: gun(11, 7, 9, 5, (90, 100, 90), fat_barrel=True, mag=True, accent=(255, 200, 80)),             # heavy blaster
    5: lambda: gun(10, 6, 12, 3, (120, 80, 60), stock=True, double=False, fat_barrel=True),                    # shotgun
    6: lambda: gun(12, 4, 16, 2, (70, 90, 70), stock=True, scope=True),                                       # sniper
    7: lambda: gun(10, 6, 5, 3, (70, 60, 130), mag=True, glow=True, accent=(130, 255, 255)),                  # plasma smg
    8: lambda: gun(9, 7, 9, 4, (150, 60, 40), fat_barrel=True, accent=(255, 160, 40)),                        # flamethrower
    9: lambda: gun(14, 5, 10, 3, (100, 60, 150), glow=True, accent=(255, 90, 255), stock=True),               # rift rifle
    10: lambda: gun(9, 5, 4, 2, (130, 100, 70), stock=True, scope=False),                                     # crossbow-ish
    11: lambda: gun(10, 8, 9, 6, (80, 100, 70), fat_barrel=True, grip=True),                                  # grenade launcher
    12: lambda: gun(12, 7, 12, 5, (70, 72, 90), mag=True, fat_barrel=True, accent=(255, 220, 60)),            # minigun
    13: lambda: gun(9, 6, 11, 3, (110, 80, 60), double=True, stock=True),                                      # double barrel
    14: lambda: gun(11, 8, 9, 5, (60, 30, 80), glow=True, accent=(190, 255, 120), fat_barrel=True),           # soul cannon
    15: lambda: build_kit('trap'),
    16: lambda: build_kit('turret'),
    17: lambda: build_kit('tesla'),
}


# ----------------------------------------------------------------- melee --
def melee_blade(kind):
    S = Spr(32, 32)
    # drawn pointing up-right (the game rotates it 45 degrees clockwise)
    def line(d, f, x0, y0, x1, y1, w):
        limb(d, x0, y0, x1, y1, w, f)
    if kind == 'dagger':
        S.part(lambda d, f: poly(d, [(14, 18), (26, 5), (28, 8), (17, 21)], f), (200, 210, 230))
        S.part(lambda d, f: line(d, f, 9, 25, 15, 19, 3), (110, 60, 50))
        S.part(lambda d, f: line(d, f, 11, 17, 18, 24, 2), (230, 200, 90))
    elif kind == 'sword':
        S.part(lambda d, f: poly(d, [(12, 20), (27, 3), (30, 6), (16, 23)], f), (170, 190, 230))
        S.paint(lambda d, f: line(d, f, 14, 20, 28, 5, 1), (255, 255, 255))
        S.part(lambda d, f: line(d, f, 7, 27, 13, 21, 3), (110, 40, 50))
        S.part(lambda d, f: line(d, f, 9, 15, 18, 24, 3), (210, 60, 60))
    elif kind == 'spear':
        S.part(lambda d, f: line(d, f, 3, 29, 23, 9, 2), (130, 90, 60), False, False)
        S.part(lambda d, f: poly(d, [(21, 11), (28, 2), (30, 4), (23, 13), (27, 14), (19, 7)], f), (210, 215, 235))
    elif kind == 'chainsaw':
        S.part(lambda d, f: poly(d, [(12, 20), (24, 6), (27, 9), (15, 23)], f), (150, 150, 165))
        for k in range(0, 5):
            S.px(14 + k * 3, 19 - k * 3, (40, 40, 50)); S.px(17 + k * 3, 21 - k * 3 - 0, (40, 40, 50))
        S.part(lambda d, f: rect(d, 4, 20, 14, 28, f), (230, 120, 30))
    elif kind == 'hammer':
        S.part(lambda d, f: line(d, f, 5, 27, 20, 12, 2), (120, 80, 56), False, False)
        S.part(lambda d, f: poly(d, [(16, 6), (25, 3), (29, 12), (20, 15)], f), (130, 134, 150), rim=2)
    elif kind == 'scythe':
        S.part(lambda d, f: line(d, f, 4, 29, 22, 11, 2), (90, 70, 90), False, False)
        S.part(lambda d, f: (d.arc([10, -2, 31, 19], 270, 60, fill=f, width=3)), (210, 220, 240))
    elif kind == 'claws':
        for k in range(3):
            S.part(lambda d, f: poly(d, [(8 + k * 4, 28 - k * 2), (14 + k * 4, 10 - k * 2), (17 + k * 4, 12 - k * 2), (13 + k * 4, 29 - k * 2)], f), (230, 235, 245))
        S.part(lambda d, f: line(d, f, 5, 29, 14, 29, 3), (110, 60, 50))
    elif kind == 'whip':
        S.part(lambda d, f: (d.arc([4, 4, 28, 28], 270, 20, fill=f, width=2)), (200, 90, 220))
        S.part(lambda d, f: line(d, f, 3, 30, 8, 25, 3), (90, 50, 60))
    elif kind == 'tendril':
        S.part(lambda d, f: (d.arc([4, 6, 28, 30], 270, 10, fill=f, width=3)), (90, 220, 140))
        S.part(lambda d, f: ell(d, 27, 17, 3, 3, f), (210, 255, 180))
        S.part(lambda d, f: line(d, f, 3, 30, 8, 25, 3), (60, 100, 80))
    elif kind == 'stick':
        S.part(lambda d, f: line(d, f, 5, 28, 25, 7, 3), (150, 100, 66), False, False)
        S.part(lambda d, f: ell(d, 26, 6, 4, 4, f), (120, 80, 56))
        S.px(27, 5, (255, 120, 60)); S.px(25, 7, (255, 120, 60))
    elif kind == 'axe':
        S.part(lambda d, f: line(d, f, 5, 28, 21, 12, 2), (120, 80, 56), False, False)
        S.part(lambda d, f: poly(d, [(14, 5), (27, 2), (27, 14), (18, 16)], f), (180, 190, 210), rim=2)
    elif kind.startswith('flowersticks'):
        # flower sticks (devil sticks): centre stick with flower tassels on both ends + two hand sticks
        stick, petal, core = {
            'flowersticks': ((196, 140, 90), (255, 120, 190), (255, 220, 80)),
            'flowersticks_neon': ((30, 26, 40), (90, 255, 140), (255, 110, 200)),
            'flowersticks_fire': ((60, 26, 24), (255, 110, 30), (255, 230, 120)),
        }[kind]
        S.part(lambda d, f: line(d, f, 7, 25, 25, 7, 2), stick, False, False)
        for (fx, fy) in ((6, 26), (26, 6)):
            for k in range(5):
                a_ = k / 5 * 6.283 + 0.3
                S.part(lambda d, f, a_=a_, fx=fx, fy=fy: ell(d, fx + math.cos(a_) * 2.6, fy + math.sin(a_) * 2.6, 1.6, 1.6, f), petal)
            S.paint(lambda d, f, fx=fx, fy=fy: ell(d, fx, fy, 1, 1, f), core)
        for (x0, y0, x1, y1) in ((3, 14, 12, 23), (14, 3, 23, 12)):          # hand sticks
            S.part(lambda d, f, x0=x0, y0=y0, x1=x1, y1=y1: line(d, f, x0, y0, x1, y1, 2), (40, 34, 50) if kind != 'flowersticks' else (120, 80, 56), False, False)
    S.outline(OUT)
    return S


MELEE_SPRITES = {1: 'tendril', 2: 'stick', 3: 'dagger', 4: 'sword', 5: 'spear', 6: 'chainsaw', 7: 'hammer', 8: 'scythe', 9: 'claws', 10: 'whip', 11: 'axe',
                 12: 'flowersticks', 13: 'flowersticks_neon', 14: 'flowersticks_fire'}


# --------------------------------------------------------------- bullets --
def orb(col, core, r=5, size=16):
    S = Spr(size, size)
    c = size // 2
    S.paint(lambda d, f: ell(d, c, c, r, r, f), col)
    S.paint(lambda d, f: ell(d, c, c, r - 2, r - 2, f), core)
    S.outline(shade_of(col, 0.6)); return S


def bolt(col, core, size=16, long=True):
    S = Spr(size, size)
    S.paint(lambda d, f: poly(d, [(1, 8), (6, 5), (14, 7), (14, 9), (6, 11)], f), col)
    S.paint(lambda d, f: rect(d, 5, 7, 13, 8, f), core)
    S.outline(shade_of(col, 0.6)); return S


def flame():
    S = Spr(16, 16)
    S.paint(lambda d, f: poly(d, [(2, 8), (8, 3), (14, 8), (8, 13)], f), (255, 110, 20))
    S.paint(lambda d, f: poly(d, [(5, 8), (8, 5), (12, 8), (8, 11)], f), (255, 230, 90))
    S.outline((120, 30, 10)); return S


def shard():
    S = Spr(16, 16)
    S.paint(lambda d, f: poly(d, [(1, 8), (7, 4), (15, 8), (7, 12)], f), (170, 230, 255))
    S.paint(lambda d, f: poly(d, [(4, 8), (8, 6), (12, 8), (8, 9)], f), (255, 255, 255))
    S.outline((40, 90, 140)); return S


def rocket():
    S = Spr(16, 16)
    S.paint(lambda d, f: rect(d, 3, 6, 11, 10, f), (190, 190, 200))
    S.paint(lambda d, f: poly(d, [(11, 6), (15, 8), (11, 10)], f), (220, 50, 50))
    S.paint(lambda d, f: poly(d, [(3, 6), (0, 4), (3, 8)], f), (255, 160, 40)); S.paint(lambda d, f: poly(d, [(3, 8), (0, 12), (3, 10)], f), (255, 160, 40))
    S.outline((40, 30, 50)); return S


BULLETS = {
    'b1': lambda: orb((60, 140, 255), (200, 240, 255)),
    'b2': flame,
    'b3': lambda: bolt((255, 230, 90), (255, 255, 255)),
    'b4': shard,
    'b5': lambda: orb((90, 220, 80), (210, 255, 150)),
    'b6': lambda: bolt((255, 60, 90), (255, 220, 230)),
    'b7': rocket,
    'b8': lambda: orb((180, 80, 255), (240, 200, 255), r=6),
    'e1': lambda: orb((230, 40, 60), (255, 190, 140), r=6),
    'e2': lambda: orb((200, 60, 230), (255, 190, 255), r=5),
    'e3': lambda: orb((120, 255, 100), (230, 255, 200), r=5),
}


# ----------------------------------------------------------------- icons --
def glyph(kind, col, size=32):
    S = Spr(size, size)
    c = size // 2
    col2 = light_of(col, 0.45)
    if kind == 'heart':
        S.part(lambda d, f: (ell(d, 11, 12, 6, 6, f), ell(d, 21, 12, 6, 6, f), poly(d, [(5, 14), (27, 14), (16, 28)], f)), col)
    elif kind == 'plus':
        S.part(lambda d, f: (rect(d, 12, 4, 19, 27, f), rect(d, 4, 12, 27, 19, f)), col)
    elif kind == 'potion':
        S.part(lambda d, f: (ell(d, 16, 21, 9, 8, f), rect(d, 13, 8, 18, 14, f)), col)
        S.part(lambda d, f: rect(d, 12, 4, 19, 8, f), (150, 110, 70))
        S.paint(lambda d, f: ell(d, 12, 19, 2, 2, f), col2)
    elif kind == 'shield':
        S.part(lambda d, f: poly(d, [(5, 6), (27, 6), (26, 18), (16, 29), (6, 18)], f), col, rim=2)
        S.paint(lambda d, f: poly(d, [(9, 9), (23, 9), (22, 17), (16, 24), (10, 17)], f), col2)
    elif kind == 'skull':
        S.part(lambda d, f: (ell(d, 16, 14, 10, 9, f), rect(d, 10, 18, 22, 26, f)), col)
        S.paint(lambda d, f: (ell(d, 12, 15, 3, 3, f), ell(d, 20, 15, 3, 3, f)), (20, 6, 14))
        for k in (12, 15, 18, 21):
            S.px(k, 24, (20, 6, 14))
    elif kind == 'eye':
        S.part(lambda d, f: ell(d, 16, 16, 13, 7, f), (240, 240, 240))
        S.paint(lambda d, f: ell(d, 16, 16, 6, 6, f), col); S.paint(lambda d, f: ell(d, 16, 16, 3, 3, f), (10, 5, 15))
    elif kind == 'gear':
        for k in range(8):
            a = k * math.pi / 4
            S.part(lambda d, f: limb(d, 16, 16, 16 + math.cos(a) * 12, 16 + math.sin(a) * 12, 5, f), col, False, False)
        S.part(lambda d, f: ell(d, 16, 16, 9, 9, f), col)
        S.paint(lambda d, f: ell(d, 16, 16, 4, 4, f), (20, 10, 30))
    elif kind == 'boot':
        S.part(lambda d, f: (rect(d, 9, 5, 17, 22, f), rect(d, 9, 18, 26, 26, f)), col)
        S.paint(lambda d, f: rect(d, 9, 5, 17, 8, f), col2)
    elif kind == 'ring':
        S.part(lambda d, f: ell(d, 16, 18, 10, 10, f), col)
        S.paint(lambda d, f: ell(d, 16, 18, 6, 6, f), (0, 0, 0, 0)) if False else None
        S.paint(lambda d, f: ell(d, 16, 18, 5, 5, f), (30, 15, 40))
        S.paint(lambda d, f: poly(d, [(16, 2), (21, 8), (16, 11), (11, 8)], f), (120, 240, 255))
    elif kind == 'amulet':
        S.paint(lambda d, f: (limb(d, 6, 3, 16, 14, 1, f), limb(d, 26, 3, 16, 14, 1, f)), (200, 190, 150))
        S.part(lambda d, f: poly(d, [(16, 11), (25, 20), (16, 29), (7, 20)], f), col)
        S.paint(lambda d, f: ell(d, 16, 20, 3, 3, f), col2)
    elif kind == 'fang':
        S.part(lambda d, f: poly(d, [(8, 5), (24, 5), (21, 14), (16, 28), (11, 14)], f), (245, 240, 225))
        S.paint(lambda d, f: poly(d, [(12, 6), (20, 6), (18, 12), (14, 12)], f), col)
    elif kind == 'star':
        pts = []
        for k in range(10):
            r = 13 if k % 2 == 0 else 5.5
            a = -math.pi / 2 + k * math.pi / 5
            pts.append((16 + math.cos(a) * r, 16 + math.sin(a) * r))
        S.part(lambda d, f: poly(d, pts, f), col)
    elif kind == 'bolt':
        S.part(lambda d, f: poly(d, [(18, 2), (6, 18), (14, 18), (11, 30), (26, 12), (17, 12)], f), col)
    elif kind == 'flame':
        S.part(lambda d, f: (ell(d, 16, 20, 9, 9, f), poly(d, [(8, 18), (16, 2), (24, 18)], f)), col)
        S.paint(lambda d, f: (ell(d, 16, 22, 4, 5, f), poly(d, [(12, 20), (16, 10), (20, 20)], f)), (255, 240, 120))
    elif kind == 'crystal':
        S.part(lambda d, f: poly(d, [(16, 2), (26, 12), (22, 28), (10, 28), (6, 12)], f), col)
        S.paint(lambda d, f: poly(d, [(16, 4), (19, 12), (16, 26), (13, 12)], f), col2)
    elif kind == 'book':
        S.part(lambda d, f: rect(d, 6, 5, 25, 27, f), col)
        S.paint(lambda d, f: rect(d, 8, 7, 23, 9, f), (240, 230, 200)); S.paint(lambda d, f: ell(d, 16, 17, 4, 4, f), (240, 200, 90))
    elif kind == 'mask':
        S.part(lambda d, f: (ell(d, 16, 15, 11, 12, f), poly(d, [(9, 22), (23, 22), (16, 29)], f)), col)
        S.paint(lambda d, f: (poly(d, [(7, 13), (14, 15), (7, 17)], f), poly(d, [(25, 13), (18, 15), (25, 17)], f)), (15, 5, 20))
    elif kind == 'coin':
        S.part(lambda d, f: ell(d, 16, 16, 12, 12, f), col)
        S.paint(lambda d, f: ell(d, 16, 16, 8, 8, f), col2); S.paint(lambda d, f: rect(d, 15, 10, 17, 22, f), col)
    elif kind == 'claw':
        for k in range(3):
            S.part(lambda d, f: poly(d, [(7 + k * 7, 28), (9 + k * 7, 4), (13 + k * 7, 28)], f), col)
    elif kind == 'clover':
        for (x, y) in ((11, 11), (21, 11), (11, 21), (21, 21)):
            S.part(lambda d, f: ell(d, x, y, 6, 6, f), col)
        S.paint(lambda d, f: limb(d, 16, 16, 20, 29, 2, f), (60, 120, 60))
    elif kind == 'helm':
        S.part(lambda d, f: (ell(d, 16, 16, 12, 11, f), rect(d, 4, 16, 28, 26, f)), col, rim=2)
        S.paint(lambda d, f: rect(d, 8, 17, 24, 21, f), (15, 5, 20)); S.paint(lambda d, f: rect(d, 15, 4, 17, 14, f), col2)
    elif kind == 'fist':
        S.part(lambda d, f: (rect(d, 7, 10, 24, 25, f), rect(d, 9, 5, 24, 11, f)), col)
        for k in (12, 16, 20):
            S.paint(lambda d, f: rect(d, k, 5, k, 12, f), shade_of(col))
    elif kind == 'wing':
        S.part(lambda d, f: poly(d, [(4, 24), (6, 8), (14, 4), (28, 6), (20, 12), (26, 14), (16, 18), (20, 24), (10, 22)], f), col)
    elif kind == 'bomb':
        S.part(lambda d, f: ell(d, 15, 19, 10, 10, f), col)
        S.paint(lambda d, f: limb(d, 20, 10, 25, 4, 2, f), (170, 130, 80)); S.px(26, 3, (255, 220, 60)); S.px(25, 2, (255, 160, 40))
    elif kind == 'crosshair':
        S.paint(lambda d, f: (d.ellipse([5, 5, 26, 26], outline=f, width=2), rect(d, 15, 1, 16, 10, f), rect(d, 15, 21, 16, 30, f), rect(d, 1, 15, 10, 16, f), rect(d, 21, 15, 30, 16, f)), col)
    elif kind == 'magnet':
        S.part(lambda d, f: (d.arc([5, 5, 26, 26], 180, 360, fill=f, width=6), rect(d, 5, 14, 10, 24, f), rect(d, 21, 14, 26, 24, f)), col)
        S.paint(lambda d, f: (rect(d, 5, 21, 10, 24, f), rect(d, 21, 21, 26, 24, f)), (230, 230, 240))
    elif kind == 'drop':
        S.part(lambda d, f: (ell(d, 16, 19, 9, 9, f), poly(d, [(8, 17), (16, 3), (24, 17)], f)), col)
    elif kind == 'sword':
        S.part(lambda d, f: poly(d, [(10, 22), (25, 4), (28, 7), (13, 25)], f), (200, 210, 235))
        S.part(lambda d, f: limb(d, 5, 28, 12, 22, 3, f), col)
    elif kind == 'bullet':
        S.part(lambda d, f: (rect(d, 12, 10, 20, 26, f), ell(d, 16, 10, 4, 5, f)), col)
    S.outline(OUT)
    return S


# item id -> (glyph, color).  Must match Singletons/Content/items.gd
ITEM_ICONS = {
    1: ('drop', (120, 230, 120)), 2: ('shield', (150, 160, 190)), 3: ('fang', (170, 40, 80)), 4: ('amulet', (110, 220, 220)),
    5: ('ring', (230, 190, 90)), 6: ('potion', (255, 120, 60)),
    7: ('heart', (230, 60, 90)), 8: ('shield', (130, 150, 200)), 9: ('fang', (200, 40, 60)), 10: ('amulet', (120, 220, 130)),
    11: ('ring', (240, 200, 90)), 12: ('flame', (255, 110, 30)), 13: ('skull', (220, 215, 200)), 14: ('eye', (120, 255, 200)),
    15: ('gear', (160, 170, 190)), 16: ('boot', (170, 110, 70)), 17: ('crystal', (120, 200, 255)), 18: ('book', (120, 60, 160)),
    19: ('mask', (200, 70, 70)), 20: ('coin', (240, 200, 70)), 21: ('claw', (230, 230, 240)), 22: ('clover', (90, 200, 90)),
    23: ('helm', (150, 156, 180)), 24: ('fist', (220, 150, 110)), 25: ('wing', (190, 120, 230)), 26: ('bomb', (80, 80, 100)),
    27: ('star', (255, 230, 90)), 28: ('bolt', (255, 240, 90)), 29: ('drop', (90, 200, 255)), 30: ('potion', (150, 70, 220)),
    31: ('heart', (140, 255, 170)), 32: ('shield', (230, 190, 90)), 33: ('skull', (170, 255, 120)), 34: ('eye', (255, 120, 220)),
    35: ('crystal', (255, 110, 150)), 36: ('flame', (130, 220, 255)), 37: ('gear', (255, 170, 60)), 38: ('boot', (120, 220, 240)),
    39: ('crosshair', (255, 90, 90)), 40: ('magnet', (220, 70, 80)), 41: ('sword', (255, 120, 200)), 42: ('bullet', (240, 200, 90)),
    43: ('mask', (170, 90, 240)), 44: ('book', (255, 90, 90)), 45: ('wing', (255, 250, 200)), 46: ('star', (140, 220, 255)),
}

STAT_ICONS = {
    'hp_max': ('heart', (230, 60, 90)), 'damage': ('sword', (255, 150, 90)),
    'hp_regeneration': ('plus', (110, 230, 130)), 'life_steal': ('fang', (200, 40, 60)), 'speed': ('boot', (110, 200, 240)),
    'range_collectible': ('magnet', (220, 70, 80)), 'dodge': ('wing', (190, 140, 240)), 'armor': ('shield', (130, 150, 200)),
    'crit_chance': ('star', (255, 220, 90)), 'attack_speed': ('bolt', (255, 240, 90)), 'melee_damage': ('fist', (220, 150, 110)),
    'ranged_damage': ('bullet', (240, 200, 90)), 'elemental_damage': ('flame', (255, 110, 30)), 'engineering': ('gear', (160, 170, 190)),
    'range': ('crosshair', (255, 100, 100)), 'luck': ('clover', (90, 200, 90)), 'harvesting': ('coin', (240, 200, 70)),
}


# ------------------------------------------------------------------ tiles --
def noise(h, w, scale, seed):
    rng = np.random.RandomState(seed)
    gh, gw = h // scale + 2, w // scale + 2
    g = rng.rand(gh, gw)
    im = Image.fromarray((g * 255).astype(np.uint8)).resize((gw * scale, gh * scale), Image.BICUBIC)
    return np.array(im)[:h, :w] / 255.0


def hell_floor(w=980, h=640):
    n = noise(h, w, 64, 1) * 0.5 + noise(h, w, 24, 2) * 0.3 + noise(h, w, 8, 3) * 0.2
    base = np.zeros((h, w, 3))
    c0, c1 = np.array([38, 12, 26]), np.array([88, 30, 40])
    base[:] = c0 + (c1 - c0) * n[:, :, None]
    # lava veins: thin ridges where a second noise is near 0.5
    v = noise(h, w, 40, 7) * 0.7 + noise(h, w, 14, 8) * 0.3
    vein = np.clip(1 - np.abs(v - 0.5) * 18, 0, 1) ** 2
    base += vein[:, :, None] * np.array([210, 80, 20])
    base = np.clip(base, 0, 255)
    # posterize a bit for a pixel feel
    base = (base // 14) * 14
    yy, xx = np.mgrid[0:h, 0:w]
    vig = 1 - 0.55 * (((xx - w / 2) / (w / 2)) ** 2 + ((yy - h / 2) / (h / 2)) ** 2) ** 1.2
    base *= np.clip(vig, 0.35, 1)[:, :, None]
    return Image.fromarray(np.clip(base, 0, 255).astype(np.uint8), 'RGB')


def hell_wall():
    n = noise(64, 64, 8, 11)
    img = np.zeros((64, 64, 3))
    img[:] = np.array([54, 34, 46]) + n[:, :, None] * np.array([40, 24, 30])
    img[0:3] = img[0:3] * 0.6; img[:, 0:3] *= 0.7
    img[60:64] *= 0.5; img[:, 60:64] *= 0.6
    for (x, y) in ((14, 20), (40, 44), (28, 8)):
        img[y:y + 6, x:x + 2] = [200, 60, 30]
    return Image.fromarray(np.clip(img, 0, 255).astype(np.uint8), 'RGB')


def build(root):
    def sv(img, *p):
        path = os.path.join(root, *p)
        os.makedirs(os.path.dirname(path), exist_ok=True)
        img.save(path)
    for k, fn in GUN_SPRITES.items():
        sv(fn().image(), 'Weapons', f'gun{k}.png')
    for k, kind in MELEE_SPRITES.items():
        sv(melee_blade(kind).image(), 'Weapons', f'melee{k}.png')
    for k, fn in BULLETS.items():
        sv(fn().image(), 'Bullets', f'{k}.png')
    for k, (g, c) in ITEM_ICONS.items():
        sv(glyph(g, c).image(), 'Items', f'item{k}.png')
    for k, (g, c) in STAT_ICONS.items():
        sv(glyph(g, c).image(), 'Stats', f'{k}.png')
    sv(hell_floor(), 'Maps', 'hell_floor.png')
    sv(hell_wall(), 'Tiles', 'wall2.png')
