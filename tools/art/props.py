"""Destroyable alien plants / hell objects (64x64, one per tile)."""
import os, math
from px import *

OUT = (14, 6, 24)


def pod():
    S = Spr(64, 64)
    body, sh, hi = (120, 50, 170), (64, 24, 100), (190, 120, 230)
    S.part(lambda d, f: ell(d, 32, 38, 17, 19, f), body, sh, hi, rim=2)
    S.part(lambda d, f: ell(d, 32, 52, 10, 5, f), (70, 40, 90), (36, 18, 56), (100, 70, 120))
    for x, y in [(26, 32), (38, 36), (31, 44), (40, 28), (24, 42)]:
        S.paint(lambda d, f, x=x, y=y: ell(d, x, y, 2.5, 2.5, f), (120, 255, 150))
        S.px(x, y, (230, 255, 230))
    for k in range(5):                                   # veins
        S.px(32 + (k - 2) * 3, 24 + abs(k - 2), (200, 90, 140))
    S.outline(OUT)
    return S


def bloom():
    S = Spr(64, 64)
    stem, st_sh = (40, 130, 70), (20, 70, 44)
    S.paint(lambda d, f: limb(d, 32, 56, 31, 36, 3, f), stem)
    S.paint(lambda d, f: (poly(d, [(31, 50), (22, 44), (28, 48)], f), poly(d, [(32, 46), (42, 40), (35, 45)], f)), st_sh)
    col, sh, hi = (230, 60, 40), (140, 24, 30), (255, 140, 70)
    for k in range(8):
        a = k / 8 * math.tau
        px_, py_ = 32 + math.cos(a) * 12, 28 + math.sin(a) * 11
        S.part(lambda d, f, px_=px_, py_=py_: ell(d, px_, py_, 6, 5, f), col, sh, hi, rim=1)
    S.part(lambda d, f: ell(d, 32, 28, 7, 7, f), (255, 200, 60), (200, 120, 30), (255, 250, 170), rim=1)
    S.px(30, 27, (60, 10, 20)); S.px(34, 27, (60, 10, 20)); S.px(32, 31, (60, 10, 20))
    S.outline(OUT)
    return S


def tentacles():
    S = Spr(64, 64)
    col, sh, hi = (40, 170, 160), (20, 90, 100), (130, 240, 220)
    S.part(lambda d, f: ell(d, 32, 55, 14, 5, f), (60, 50, 70), (30, 24, 44), (90, 80, 100))
    for base, lean, ht in [(24, -9, 38), (32, 2, 46), (41, 11, 36)]:
        pts = []
        for t in range(12):
            u = t / 11
            pts.append((base + lean * u + math.sin(u * 5 + base) * 3, 54 - ht * u))
        for i in range(len(pts) - 1):
            w = 5 - 3 * i / 11
            S.part(lambda d, f, a=pts[i], b=pts[i + 1], w=w: limb(d, a[0], a[1], b[0], b[1], max(1, int(round(w))), f), col, sh, hi, rim=0)
        for i in range(2, 10, 3):
            S.px(int(pts[i][0]), int(pts[i][1]), (255, 120, 190))
    S.outline(OUT)
    return S


def bones():
    S = Spr(64, 64)
    col, sh, hi = (226, 214, 190), (150, 136, 120), (255, 250, 235)
    S.part(lambda d, f: ell(d, 32, 54, 18, 5, f), (80, 40, 40), (44, 20, 28), (120, 70, 60))
    for x, ht, lean in [(20, 28, -3), (32, 44, 0), (44, 32, 3), (27, 20, -2), (38, 22, 2)]:
        S.part(lambda d, f, x=x, ht=ht, lean=lean: poly(d, [(x - 5, 54), (x + 5, 54), (x + lean + 1, 54 - ht), (x + lean - 1, 54 - ht)], f), col, sh, hi, rim=1)
    S.px(32, 50, (160, 30, 30)); S.px(31, 48, (160, 30, 30))
    S.outline(OUT)
    return S


def eyestalk():
    S = Spr(64, 64)
    stem, sh, hi = (170, 70, 120), (96, 30, 70), (230, 130, 180)
    S.part(lambda d, f: ell(d, 32, 55, 12, 5, f), (60, 40, 70), (30, 20, 44), (90, 70, 100))
    S.paint(lambda d, f: [limb(d, 32 + math.sin(t / 3) * 3, 54 - t * 2.1, 32 + math.sin((t + 1) / 3) * 3, 54 - (t + 1) * 2.1, 4, f) for t in range(14)], stem)
    S.part(lambda d, f: ell(d, 32, 20, 13, 12, f), (240, 240, 235), (190, 190, 200), (255, 255, 255), rim=1)
    S.paint(lambda d, f: ell(d, 33, 21, 6, 6, f), (230, 40, 60))
    S.paint(lambda d, f: ell(d, 33, 21, 2.5, 4, f), (20, 6, 16))
    S.px(35, 18, (255, 255, 255))
    for x in (22, 42):
        S.px(x, 14, (190, 60, 90)); S.px(x + (1 if x > 30 else -1), 17, (190, 60, 90))
    S.outline(OUT)
    return S


def fungus():
    S = Spr(64, 64)
    for cx, cy, r, col in [(22, 44, 11, (70, 120, 220)), (40, 40, 13, (140, 70, 220)), (32, 50, 8, (60, 200, 200))]:
        S.part(lambda d, f, cx=cx, cy=cy: rect(d, cx - 2, cy, cx + 2, 56, f), (200, 190, 210), (130, 120, 150), (240, 235, 245), rim=0)
        sh_, hi_ = shade_of(col, 0.4), light_of(col, 0.3)
        S.part(lambda d, f, cx=cx, cy=cy, r=r: ell(d, cx, cy, r, r * 0.65, f), col, sh_, hi_, rim=1)
        for k in (-1, 1):
            S.px(cx + k * 4, cy - 1, (255, 255, 200))
    S.outline(OUT)
    return S


PROPS = {1: pod, 2: bloom, 3: tentacles, 4: bones, 5: eyestalk, 6: fungus}


def build(root):
    d = os.path.join(root, 'Props')
    os.makedirs(d, exist_ok=True)
    for k, fn in PROPS.items():
        fn().image().save(os.path.join(d, f'prop{k}.png'))
