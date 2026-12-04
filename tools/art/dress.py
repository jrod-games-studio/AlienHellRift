"""Dress-room accessories.  Everything is mirror-symmetric (the hero sprite is flipped when he turns, so a
symbol must look the same both ways): the left half is mirrored onto the right half around the centre column.
head items 21x14 (anchor bottom-centre), face items 15x8 (anchor centre), chest symbols odd width (anchor centre)."""
import os, math
from px import *

OUT = (14, 6, 24)


def _fin(S, outline=True):
    c = S.w // 2
    S.img[:, c + 1:] = S.img[:, :c][:, ::-1]
    if outline:
        S.outline(OUT)
    return S.image()


def head_items():
    items = {}
    def mk(name, fn):
        S = Spr(21, 14); fn(S); items[name] = _fin(S)
    def crown(S):
        g, gs = (250, 200, 50), (190, 130, 30)
        S.part(lambda d, f: (rect(d, 4, 8, 10, 12, f), poly(d, [(4, 8), (4, 3), (7, 7), (10, 2), (10, 8)], f)), g, gs, (255, 240, 150))
        S.px(6, 10, (230, 40, 60)); S.px(10, 10, (60, 200, 240))
    def party(S):
        S.part(lambda d, f: poly(d, [(5, 12), (10, 0), (10, 12)], f), (240, 80, 170), (170, 40, 120), (255, 170, 220))
        for y, x in ((4, 9), (7, 8), (9, 6), (11, 9)):
            S.px(x, y, (255, 230, 80))
        S.paint(lambda d, f: ell(d, 10, 0.5, 1.6, 1.6, f), (255, 240, 120))
    def cone(S):
        S.part(lambda d, f: poly(d, [(6, 12), (9, 1), (10, 1), (10, 12)], f), (255, 120, 20), (190, 70, 10), (255, 180, 90))
        S.paint(lambda d, f: poly(d, [(7, 8), (8, 5), (10, 5), (10, 8)], f), (245, 245, 245))
        S.part(lambda d, f: rect(d, 4, 12, 10, 13, f), (255, 120, 20), (190, 70, 10), False)
    def duck(S):
        Y, Ys = (255, 214, 40), (210, 150, 20)
        S.part(lambda d, f: (ell(d, 10, 10, 6, 3, f), ell(d, 10, 5, 4, 4, f)), Y, Ys, (255, 245, 150))
        S.px(8, 4, (20, 10, 20)); S.px(9, 4, (20, 10, 20))
        S.paint(lambda d, f: rect(d, 8, 7, 10, 7, f), (255, 120, 30))
    def cowboy(S):
        b, bs = (150, 100, 56), (100, 62, 34)
        S.part(lambda d, f: (rect(d, 0, 10, 10, 12, f), rect(d, 5, 3, 10, 10, f)), b, bs, (200, 150, 90))
        S.paint(lambda d, f: rect(d, 5, 8, 10, 8, f), (60, 36, 24))
    def halo(S):
        S.paint(lambda d, f: d.ellipse([3, 4, 17, 9], outline=f, width=2), (255, 235, 110))
        S.paint(lambda d, f: d.ellipse([4, 5, 16, 8], outline=f, width=1), (255, 250, 200))
    def horns(S):
        r, rs = (190, 30, 40), (120, 14, 24)
        S.part(lambda d, f: poly(d, [(2, 12), (6, 12), (2, 2)], f), r, rs, (255, 120, 110))
    def pot(S):
        S.part(lambda d, f: poly(d, [(5, 7), (10, 7), (10, 13), (6, 13)], f), (190, 90, 56), (130, 56, 34), (230, 140, 100))
        S.paint(lambda d, f: rect(d, 4, 6, 10, 7, f), (210, 110, 70))
        for (x, y) in ((8, 3), (10, 1), (9, 5), (10, 4)):
            S.paint(lambda d, f, x=x, y=y: ell(d, x, y, 1.6, 2, f), (70, 190, 90))
        S.px(10, 0, (255, 90, 160)); S.px(9, 0, (255, 90, 160))
    for n, f in (('crown', crown), ('party', party), ('cone', cone), ('duck', duck), ('cowboy', cowboy), ('halo', halo), ('horns', horns), ('pot', pot)):
        mk(n, f)
    return items


def face_items():
    items = {}
    def mk(name, fn):
        S = Spr(15, 8); fn(S); items[name] = _fin(S)
    def shades(S):
        S.paint(lambda d, f: (rect(d, 1, 3, 5, 5, f), rect(d, 5, 3, 7, 3, f)), (14, 14, 24))
        S.px(2, 4, (120, 140, 200))
    def clown(S):
        S.paint(lambda d, f: ell(d, 7, 5.5, 1.5, 1.5, f), (240, 30, 40))
        S.px(7, 5, (255, 170, 160))
    def stache(S):
        S.paint(lambda d, f: (rect(d, 4, 6, 7, 6, f), rect(d, 3, 7, 3, 7, f)), (50, 30, 20))
    def mask(S):
        S.paint(lambda d, f: (rect(d, 0, 3, 7, 5, f), rect(d, 5, 2, 7, 2, f)), (20, 20, 28))
        S.px(2, 4, (250, 250, 250)); S.px(3, 4, (250, 250, 250))
    def nerd(S):
        S.paint(lambda d, f: rect(d, 2, 3, 4, 5, f), (200, 230, 255))
        S.paint(lambda d, f: (d.rectangle([1, 2, 5, 6], outline=f), rect(d, 5, 4, 7, 4, f)), (30, 30, 40))
    def groucho(S):
        S.paint(lambda d, f: (d.rectangle([1, 2, 5, 5], outline=f), rect(d, 5, 3, 7, 3, f)), (20, 20, 20))
        S.paint(lambda d, f: rect(d, 6, 4, 8, 6, f), (240, 160, 130))
        S.paint(lambda d, f: rect(d, 3, 6, 7, 7, f), (40, 26, 20))
    for n, f in (('shades', shades), ('clown', clown), ('stache', stache), ('mask', mask), ('nerd', nerd), ('groucho', groucho)):
        mk(n, f)
    return items


def chest_items():
    items = {}
    def mk(name, fn, w=11, h=11, outline=True):
        S = Spr(w, h); fn(S); items[name] = _fin(S, outline)
    def skull(S):
        S.paint(lambda d, f: (ell(d, 5, 4, 4, 4, f), rect(d, 3, 6, 7, 9, f)), (238, 232, 220))
        S.px(3, 4, (20, 10, 20)); S.px(4, 4, (20, 10, 20)); S.px(5, 6, (150, 140, 130)); S.px(4, 8, (20, 10, 20))
    def heart(S):
        S.paint(lambda d, f: (ell(d, 3, 3, 2.5, 2.5, f), ell(d, 7, 3, 2.5, 2.5, f), poly(d, [(0.5, 4), (9.5, 4), (5, 10)], f)), (240, 40, 80))
        S.px(3, 2, (255, 170, 190))
    def star(S):
        pts = []
        for i in range(10):
            a = -math.pi / 2 + i * math.pi / 5
            r = 5 if i % 2 == 0 else 2.2
            pts.append((5 + r * math.cos(a), 5.2 + r * math.sin(a)))
        S.paint(lambda d, f: poly(d, pts, f), (255, 230, 90))
    def alien(S):
        S.paint(lambda d, f: poly(d, [(2, 1), (8, 1), (10, 4), (6, 10), (4, 10), (0, 4)], f), (90, 230, 120))
        S.paint(lambda d, f: poly(d, [(1, 4), (4, 5), (3, 6), (1, 5)], f), (14, 6, 24))
    def smiley(S):
        S.paint(lambda d, f: ell(d, 5, 5, 4.8, 4.8, f), (255, 224, 60))
        S.px(3, 3, (30, 20, 10))
        for x, y in ((2, 6), (3, 7), (4, 8), (5, 8)):
            S.px(x, y, (30, 20, 10))
    def pizza(S):
        S.paint(lambda d, f: poly(d, [(0, 1), (10, 1), (5, 10)], f), (250, 190, 60))
        S.paint(lambda d, f: rect(d, 0, 0, 10, 1, f), (190, 110, 40))
        S.px(3, 3, (210, 40, 40)); S.px(5, 6, (210, 40, 40)); S.px(4, 4, (60, 160, 60))
    def eye(S):
        S.paint(lambda d, f: ell(d, 5, 5, 5, 3, f), (245, 245, 250))
        S.paint(lambda d, f: ell(d, 5, 5, 2.2, 2.2, f), (60, 160, 230))
        S.px(5, 5, (10, 10, 20)); S.px(4, 4, (255, 255, 255))
    def cat(S):
        S.paint(lambda d, f: (ell(d, 5, 6, 4.5, 3.6, f), poly(d, [(1, 5), (1, 0), (4, 3)], f)), (250, 170, 70))
        S.px(3, 6, (20, 10, 10)); S.px(5, 8, (240, 100, 120)); S.px(4, 7, (240, 100, 120))
    for n, f in (('skull', skull), ('heart', heart), ('star', star), ('alien', alien), ('smiley', smiley), ('pizza', pizza), ('eye', eye), ('cat', cat)):
        mk(n, f)
    def logo_alien(S):   # JRod Games logo head: domed bell narrowing to a point, antenna, slanted eyes
        teal, teal_hi = (70, 205, 195), (160, 245, 230)
        cy = 9
        S.paint(lambda d, f: poly(d, [(2, cy - 5), (5, cy - 7), (7, cy - 7), (7, cy + 8), (6, cy + 8), (3, cy + 2), (0, cy - 1)], f), teal)
        for k in range(4, 8):
            S.px(k, cy - 6, teal_hi)
        S.px(7, cy - 8, teal); S.px(7, cy - 9, teal_hi)
        S.paint(lambda d, f: poly(d, [(2, cy - 2), (6, cy), (5, cy + 1), (2, cy)], f), (14, 6, 24))
    mk('logo_alien', logo_alien, 15, 18)
    def pentagram(S):    # inverted, thin lines, no outline
        pts = [(8 + 7.6 * math.sin(math.radians(180 + 144 * k)), 8.8 - 7.6 * math.cos(math.radians(180 + 144 * k))) for k in range(5)]
        for i in range(5):
            (x0, y0), (x1, y1) = pts[i], pts[(i + 1) % 5]
            for t in range(25):
                S.px(round(x0 + (x1 - x0) * t / 24), round(y0 + (y1 - y0) * t / 24), (232, 220, 196))
    mk('pentagram', pentagram, 17, 17, outline=False)
    return items


def build(root):
    d = os.path.join(root, 'Dress')
    os.makedirs(d, exist_ok=True)
    for f in os.listdir(d):
        if f.endswith('.png'):
            os.remove(os.path.join(d, f))
    for kind, items in (('head', head_items()), ('face', face_items()), ('chest', chest_items())):
        for i, (n, im) in enumerate(items.items(), start=1):
            im.save(os.path.join(d, f'{kind}_{i}.png'))
