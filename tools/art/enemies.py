"""Alien-hell enemies. 48x48 (bosses 96x96), front-facing, single frame
(the game adds a procedural wobble)."""
import math
from px import *

OUT = (14, 6, 24)
EYE = (255, 235, 90)


def eyes2(S, x, y, gap, col=EYE, size=2):
    for sgn in (-1, 1):
        for a in range(size):
            for b in range(size):
                S.px(x + sgn * gap + a - (size - 1 if sgn < 0 else 0), y + b, col)


def imp():
    S = Spr(48, 48)
    red = (200, 50, 50)
    S.part(lambda d, f: (ell(d, 24, 28, 12, 13, f)), red)
    S.part(lambda d, f: (poly(d, [(14, 18), (11, 8), (19, 15)], f), poly(d, [(34, 18), (37, 8), (29, 15)], f)), (240, 220, 190), (180, 150, 130))
    S.part(lambda d, f: (limb(d, 12, 28, 7, 34, 3, f), limb(d, 36, 28, 41, 34, 3, f), limb(d, 19, 40, 18, 45, 4, f), limb(d, 29, 40, 30, 45, 4, f)), red)
    eyes2(S, 24, 22, 5)
    S.paint(lambda d, f: rect(d, 19, 30, 29, 31, f), (40, 8, 12))
    for k in (20, 23, 26):
        S.px(k, 31, (250, 250, 250))
    S.outline(OUT); return S


def crawler():
    S = Spr(48, 48)
    body = (96, 50, 140)
    for sgn in (-1, 1):
        for k, (dx, dy) in enumerate([(10, -6), (13, 0), (12, 7)]):
            S.part(lambda d, f: (limb(d, 24 + sgn * 6, 26 + k * 3, 24 + sgn * dx, 24 + dy + k * 3, 2, f), limb(d, 24 + sgn * dx, 24 + dy + k * 3, 24 + sgn * (dx + 3), 36 + k * 2, 2, f)), (60, 30, 90), False, False)
    S.part(lambda d, f: ell(d, 24, 28, 9, 8, f), body)
    S.part(lambda d, f: ell(d, 24, 20, 6, 5, f), (120, 70, 170))
    for sgn in (-1, 1):
        S.px(24 + sgn * 3, 19, (120, 255, 130)); S.px(24 + sgn * 3, 20, (120, 255, 130))
        S.px(24 + sgn * 5, 21, (120, 255, 130))
    S.outline(OUT); return S


def brute():
    S = Spr(48, 48)
    bone = (214, 206, 180)
    S.part(lambda d, f: (rect(d, 12, 20, 36, 40, f), ell(d, 24, 20, 12, 4, f)), (110, 90, 100), rim=2)
    S.part(lambda d, f: (limb(d, 10, 24, 5, 38, 6, f), limb(d, 38, 24, 43, 38, 6, f)), (120, 100, 110))
    S.part(lambda d, f: (rect(d, 14, 40, 20, 46, f), rect(d, 28, 40, 34, 46, f)), (80, 64, 76))
    S.part(lambda d, f: (ell(d, 24, 13, 9, 9, f), rect(d, 19, 18, 29, 23, f)), bone)
    S.part(lambda d, f: (poly(d, [(16, 9), (10, 1), (19, 5)], f), poly(d, [(32, 9), (38, 1), (29, 5)], f)), (160, 140, 120))
    S.paint(lambda d, f: (rect(d, 18, 11, 21, 14, f), rect(d, 27, 11, 30, 14, f)), (20, 6, 12))
    S.px(19, 12, (255, 60, 60)); S.px(28, 12, (255, 60, 60))
    for k in (20, 22, 24, 26, 28):
        S.px(k, 20, (30, 20, 20))
    for yy in (27, 31, 35):
        S.paint(lambda d, f: rect(d, 16, yy, 32, yy, f), (190, 170, 150))
    S.outline(OUT); return S


def eye():
    S = Spr(48, 48)
    for sgn in (-1, 1):
        S.part(lambda d, f: poly(d, [(24 + sgn * 8, 22), (24 + sgn * 21, 14), (24 + sgn * 19, 26), (24 + sgn * 10, 28)], f), (110, 40, 110))
    S.part(lambda d, f: ell(d, 24, 24, 12, 12, f), (240, 235, 230), (200, 190, 200))
    S.paint(lambda d, f: ell(d, 24, 25, 6, 6, f), (200, 30, 40))
    S.paint(lambda d, f: ell(d, 24, 25, 3, 3, f), (15, 5, 10))
    S.px(22, 23, (255, 255, 255))
    for k in (-8, -4, 0, 4, 8):
        S.px(24 + k, 14 if abs(k) > 3 else 12, (200, 80, 90)); S.px(24 + k // 2, 13, (200, 80, 90))
    for k in range(4):
        S.part(lambda d, f: limb(d, 17 + k * 4.5, 34, 16 + k * 5.5, 43, 2, f), (140, 50, 120), False, False)
    S.outline(OUT); return S


def blob(size=48, col=(90, 200, 90)):
    S = Spr(48, 48)
    r = 15 if size == 48 else 9
    cy = 30 if size == 48 else 34
    S.part(lambda d, f: (ell(d, 24, cy, r, r - 3, f), ell(d, 24, cy - 4, r - 4, r - 2, f)), col, rim=2)
    S.paint(lambda d, f: ell(d, 24 - r // 3, cy - r // 2, 2, 2, f), light_of(col, 0.6))
    if size == 48:
        for (x, y) in ((16, 34), (30, 36), (28, 24)):
            S.paint(lambda d, f: ell(d, x, y, 2, 2, f), shade_of(col, 0.3))
    ex = 4 if size == 48 else 3
    for sgn in (-1, 1):
        S.paint(lambda d, f: ell(d, 24 + sgn * ex, cy - 3, 2, 2, f), (250, 250, 250))
        S.px(24 + sgn * ex, cy - 3, (20, 10, 20))
    S.outline(OUT); return S


def charger():
    S = Spr(48, 48)
    fur = (160, 90, 50)
    S.part(lambda d, f: (ell(d, 24, 30, 14, 11, f)), fur)
    S.part(lambda d, f: (ell(d, 24, 22, 10, 9, f)), (190, 110, 62))
    S.part(lambda d, f: (poly(d, [(14, 20), (3, 12), (4, 22), (14, 26)], f), poly(d, [(34, 20), (45, 12), (44, 22), (34, 26)], f)), (240, 230, 210), (170, 160, 140))
    S.paint(lambda d, f: rect(d, 21, 25, 27, 29, f), (230, 150, 150))
    S.px(22, 27, (30, 10, 10)); S.px(26, 27, (30, 10, 10))
    for sgn in (-1, 1):
        S.px(24 + sgn * 5, 20, (255, 70, 40)); S.px(24 + sgn * 5, 21, (255, 70, 40)); S.px(24 + sgn * 4, 19, (30, 10, 10))
    for x in (14, 20, 28, 34):
        S.part(lambda d, f: rect(d, x - 1, 38, x + 2, 45, f), (100, 60, 40))
    S.outline(OUT); return S


def winged():
    S = Spr(48, 48)
    for sgn in (-1, 1):
        S.part(lambda d, f: poly(d, [(24 + sgn * 4, 22), (24 + sgn * 22, 8), (24 + sgn * 18, 20), (24 + sgn * 22, 30), (24 + sgn * 12, 28), (24 + sgn * 4, 32)], f), (120, 50, 150), rim=1)
    S.part(lambda d, f: ell(d, 24, 26, 6, 9, f), (170, 80, 190))
    S.part(lambda d, f: ell(d, 24, 18, 5, 5, f), (190, 100, 210))
    S.part(lambda d, f: (poly(d, [(20, 15), (18, 8), (23, 13)], f), poly(d, [(28, 15), (30, 8), (25, 13)], f)), (240, 220, 200))
    S.px(22, 18, (255, 255, 90)); S.px(26, 18, (255, 255, 90)); S.px(24, 22, (255, 255, 255))
    S.outline(OUT); return S


def hound():
    S = Spr(48, 48)
    S.part(lambda d, f: ell(d, 24, 33, 11, 11, f), (130, 24, 40))
    S.part(lambda d, f: (ell(d, 24, 22, 11, 10, f), poly(d, [(14, 16), (12, 5), (21, 13)], f), poly(d, [(34, 16), (36, 5), (27, 13)], f)), (170, 40, 50))
    S.paint(lambda d, f: rect(d, 17, 26, 31, 33, f), (30, 8, 14))
    for k in (18, 21, 24, 27, 30):
        S.px(k, 27, (250, 250, 250)); S.px(k, 28, (250, 250, 250)) if k % 2 else None
    for sgn in (-1, 1):
        S.px(24 + sgn * 5, 19, (255, 190, 40)); S.px(24 + sgn * 5, 20, (255, 120, 20)); S.px(24 + sgn * 6, 19, (255, 190, 40))
    S.paint(lambda d, f: (poly(d, [(22, 24), (26, 24), (24, 26)], f)), (20, 6, 10))
    S.outline(OUT); return S


def shaman():
    S = Spr(48, 48)
    robe = (70, 30, 100)
    S.part(lambda d, f: poly(d, [(24, 8), (36, 14), (40, 44), (8, 44), (12, 14)], f), robe, rim=2)
    S.paint(lambda d, f: ell(d, 24, 18, 7, 7, f), (14, 4, 20))
    S.px(21, 18, (255, 80, 220)); S.px(27, 18, (255, 80, 220)); S.px(21, 19, (255, 80, 220)); S.px(27, 19, (255, 80, 220))
    S.part(lambda d, f: limb(d, 40, 14, 40, 44, 2, f), (140, 110, 70), False, False)
    S.paint(lambda d, f: ell(d, 40, 12, 4, 4, f), (255, 90, 220)); S.paint(lambda d, f: ell(d, 40, 12, 2, 2, f), (255, 230, 255))
    S.part(lambda d, f: (limb(d, 12, 26, 6, 32, 3, f)), robe)
    for k in (16, 24, 32):
        S.px(k, 36, (255, 90, 220))
    S.outline(OUT); return S


def golem():
    S = Spr(64, 64)
    rock = (80, 60, 64)
    S.part(lambda d, f: (rect(d, 16, 22, 48, 52, f), ell(d, 32, 22, 16, 6, f)), rock, rim=2)
    S.part(lambda d, f: (rect(d, 4, 24, 14, 46, f), rect(d, 50, 24, 60, 46, f), rect(d, 6, 46, 16, 54, f), rect(d, 48, 46, 58, 54, f)), (100, 76, 78), rim=2)
    S.part(lambda d, f: rect(d, 18, 52, 28, 62, f), (70, 52, 56)); S.part(lambda d, f: rect(d, 36, 52, 46, 62, f), (70, 52, 56))
    S.part(lambda d, f: (rect(d, 22, 8, 42, 22, f)), (110, 86, 88), rim=2)
    S.paint(lambda d, f: (rect(d, 25, 13, 29, 16, f), rect(d, 35, 13, 39, 16, f)), (255, 180, 40))
    for pts in (((20, 28), (28, 34), (24, 44)), ((44, 30), (38, 38), (42, 48)), ((30, 46), (34, 52))):
        for a, b in zip(pts, pts[1:]):
            S.paint(lambda d, f: d.line([a, b], fill=f, width=1), (255, 120, 20))
    S.outline(OUT); return S


def warden():
    S = Spr(96, 96)
    S.part(lambda d, f: (ell(d, 48, 60, 34, 30, f)), (90, 36, 60), rim=3)
    for sgn in (-1, 1):
        S.part(lambda d, f: (poly(d, [(48 + sgn * 22, 34), (48 + sgn * 42, 6), (48 + sgn * 34, 38)], f)), (230, 220, 190), (170, 150, 130), rim=2)
        S.part(lambda d, f: limb(d, 48 + sgn * 30, 62, 48 + sgn * 44, 84, 9, f), (110, 46, 74), rim=2)
    S.part(lambda d, f: (ell(d, 48, 40, 24, 24, f), rect(d, 36, 54, 60, 64, f)), (222, 212, 188), (170, 156, 138), rim=2)
    for (x, y, r) in ((38, 36, 6), (58, 36, 6), (48, 26, 4), (48, 44, 5)):
        S.paint(lambda d, f: ell(d, x, y, r, r, f), (250, 245, 240))
        S.paint(lambda d, f: ell(d, x, y, max(2, r - 3), max(2, r - 3), f), (210, 30, 40))
        S.px(x, y, (10, 4, 8))
    for k in range(36, 62, 4):
        S.paint(lambda d, f: rect(d, k, 56, k + 1, 63, f), (30, 14, 18))
    for k in range(5):  # chains
        S.paint(lambda d, f: ell(d, 14 + k * 3, 70 + k * 3, 2, 2, f), (170, 170, 190))
        S.paint(lambda d, f: ell(d, 82 - k * 3, 70 + k * 3, 2, 2, f), (170, 170, 190))
    S.outline(OUT); return S


def xhul():
    """The Tech Billionaire: a steel spider mech steered by a smug, invented cartoon head in a glass dome."""
    S = Spr(96, 96)
    STEEL = (96, 104, 134)
    # eight articulated legs (two segments each)
    for side in (-1, 1):
        for k in range(4):
            sx, sy = 48 + side * (10 + k * 3), 58 + k * 3
            kx, ky = 48 + side * (30 + k * 3), 36 + k * 7
            fx, fy = 48 + side * (42 + k * 1.5), 82 + (k % 2) * 4
            S.part(lambda d, f, sx=sx, sy=sy, kx=kx, ky=ky: limb(d, sx, sy, kx, ky, 4, f), (74, 80, 108), rim=1)
            S.part(lambda d, f, kx=kx, ky=ky, fx=fx, fy=fy: limb(d, kx, ky, fx, fy, 3, f), (58, 64, 92), rim=1)
            S.paint(lambda d, f, fx=fx, fy=fy: ell(d, fx, fy, 2, 2, f), (255, 190, 60))      # glowing foot
    # abdomen + thorax
    S.part(lambda d, f: ell(d, 48, 68, 24, 17, f), STEEL, rim=3)
    S.part(lambda d, f: ell(d, 48, 54, 20, 10, f), (112, 120, 152), rim=2)
    for k in range(5):     # armour plates
        S.paint(lambda d, f, k=k: rect(d, 30 + k * 8, 64, 33 + k * 8, 66, f), (70, 76, 104))
    S.paint(lambda d, f: ell(d, 48, 72, 6, 5, f), (255, 205, 70))                             # gold coin emblem
    S.paint(lambda d, f: ell(d, 48, 72, 3, 2, f), (200, 150, 30))
    for k in range(4):     # red sensor eyes
        S.paint(lambda d, f, k=k: ell(d, 34 + k * 9, 60, 1, 1, f), (255, 60, 60))
    # cables from the dome to the body
    for sgn in (-1, 1):
        S.paint(lambda d, f, sgn=sgn: d.line([(48 + sgn * 11, 46), (48 + sgn * 17, 58)], fill=f, width=2), (150, 60, 200))
    # glass dome
    S.part(lambda d, f: ell(d, 48, 33, 20, 20, f), (150, 215, 245), (110, 170, 215), (225, 245, 255), rim=2)
    # the head
    S.paint(lambda d, f: rect(d, 43, 42, 53, 50, f), (214, 176, 140))                         # neck
    S.paint(lambda d, f: poly(d, [(39, 56), (48, 49), (57, 56), (48, 60)], f), (240, 240, 245))  # collar
    S.paint(lambda d, f: poly(d, [(46, 51), (50, 51), (51, 57), (48, 61), (45, 57)], f), (200, 40, 60))  # tie
    S.paint(lambda d, f: ell(d, 48, 34, 11, 13, f), (232, 192, 154))                          # face
    S.paint(lambda d, f: (ell(d, 37, 36, 2, 3, f), ell(d, 59, 36, 2, 3, f)), (214, 172, 136))   # ears
    S.paint(lambda d, f: (ell(d, 48, 24, 11, 6, f), rect(d, 37, 24, 59, 28, f)), (74, 52, 40))   # slicked hair
    S.paint(lambda d, f: ell(d, 48, 28, 11, 3, f), (232, 192, 154))                           # forehead line under the hair
    for sgn in (-1, 1):    # round glasses + eyes
        cx = 48 + sgn * 5
        S.paint(lambda d, f, cx=cx: ell(d, cx, 34, 4, 4, f), (40, 40, 60))
        S.paint(lambda d, f, cx=cx: ell(d, cx, 34, 3, 3, f), (230, 240, 250))
        S.px(cx + sgn, 34, (20, 10, 30)); S.px(cx + sgn, 35, (20, 10, 30))
        S.paint(lambda d, f, sgn=sgn: d.line([(48 + sgn * 5, 29), (48 + sgn * 9, 30)], fill=f, width=1), (60, 40, 30))  # smug brow
    S.paint(lambda d, f: rect(d, 47, 36, 48, 40, f), (200, 150, 120))                         # nose
    S.paint(lambda d, f: ell(d, 48, 42, 6, 3, f), (250, 250, 250))                            # wide grin
    S.paint(lambda d, f: d.line([(42, 42), (54, 42)], fill=f, width=1), (120, 30, 40))
    S.paint(lambda d, f: ell(d, 48, 41, 5, 1, f), (250, 250, 250))
    # glass shine over the head
    S.paint(lambda d, f: d.arc([30, 15, 66, 51], 200, 260, fill=f, width=2), (235, 250, 255))
    S.paint(lambda d, f: ell(d, 38, 22, 2, 3, f), (245, 252, 255))
    S.outline(OUT); return S


ENEMIES = {1: imp, 2: crawler, 3: brute, 4: eye, 5: lambda: blob(48), 6: lambda: blob(24, (120, 220, 110)),
           7: charger, 8: winged, 9: hound, 10: shaman, 11: golem, 12: warden, 13: xhul}


def build(out):
    import os
    os.makedirs(out, exist_ok=True)
    for k, fn in ENEMIES.items():
        fn().image().save(os.path.join(out, f'alien{k}.png'))
