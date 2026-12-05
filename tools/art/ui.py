"""GUI graphics (buttons, panels, HUD bars, coin, joystick, app icon) in the same
dark-hell pixel style as the sprites.  Drawn small, upscaled with NEAREST."""
import math, os
import numpy as np
from PIL import Image
from px import *

OUT = (14, 6, 24)


def _finish(S, size):
    return S.image().resize(size, Image.NEAREST)


def panel(w, h, fill_top, fill_bot, edge, hi, out_size, corner=3):
    S = Spr(w, h)
    for y in range(h):
        t = y / max(1, h - 1)
        col = mix(fill_top, fill_bot, t)
        S.paint(lambda d, f, y=y: rect(d, 0, y, w - 1, y, f), col)
    # cut corners
    a = S.img[:, :, 3]
    for c in range(corner):
        for k in range(corner - c):
            for (x, y) in ((k, c), (w - 1 - k, c), (k, h - 1 - c), (w - 1 - k, h - 1 - c)):
                a[y, x] = 0
    m = S.alpha()
    inner = shift(m, 1, 1) & shift(m, -1, -1) & shift(m, 1, -1) & shift(m, -1, 1)
    S.fill(m & ~inner, edge)
    # bevel
    top = inner & ~shift(inner, 0, 1)
    S.fill(top, hi)
    bot = inner & ~shift(inner, 0, -1)
    S.fill(bot, shade_of(fill_bot, 0.4))
    S.outline(OUT)
    return S.image().resize(out_size, Image.NEAREST) if False else S


def button(pressed, h=38, scale=4):
    # 126x38 hexagon art + 1px outline = 128x40 -> x4.  Diagonal sunset gradient, no glints.
    w = 126
    if pressed:
        c0, c1, edge = (200, 70, 80), (70, 40, 120), (255, 160, 70)
    else:
        c0, c1, edge = (255, 150, 60), (110, 52, 150), (255, 220, 110)
    H = h + 2
    # hexagon: flat top and bottom, pointed left / right ends, corners only slightly rounded
    rad = 2.5
    yy, xx = np.mgrid[0:h, 0:w]
    px_c, py_c = xx + 0.5, yy + 0.5
    run = (h * 0.5 - rad) * 0.62
    core = [(rad + run, rad), (w - rad - run, rad), (w - rad, h / 2 - 1), (w - rad, h / 2 + 1),
            (w - rad - run, h - rad), (rad + run, h - rad), (rad, h / 2 + 1), (rad, h / 2 - 1)]
    dist = np.full((h, w), 1e9)
    inside = np.ones((h, w), bool)
    n = len(core)
    for i in range(n):
        (x0, y0), (x1, y1) = core[i], core[(i + 1) % n]
        ex, ey = x1 - x0, y1 - y0
        L2 = ex * ex + ey * ey
        t_ = np.clip(((px_c - x0) * ex + (py_c - y0) * ey) / L2, 0, 1)
        dist = np.minimum(dist, np.hypot(px_c - (x0 + t_ * ex), py_c - (y0 + t_ * ey)))
        inside &= ((px_c - x0) * ey - (py_c - y0) * ex) <= 0       # same side of every edge (polygon is clockwise in image space)
    dist = np.where(inside, 0.0, dist)
    m = dist <= rad
    er2 = dist <= rad - 1.7
    im = Image.new('RGBA', (128, H), (0, 0, 0, 0))
    px_ = im.load()
    for y in range(h):
        for x in range(w):
            if not m[y, x]:
                continue
            if not er2[y, x]:
                col = edge
            else:
                t = ((x / w) * 0.55 + (y / h) * 0.45)
                t = round(t * 9) / 9.0                     # pixel-art banding
                col = mix(c0, c1, t)
            px_[x + 1, y + 1] = (*[int(v) for v in col], 255)
    # dark outline
    base = im.copy()
    bp = base.load()
    for y in range(H):
        for x in range(128):
            if bp[x, y][3] == 0:
                for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    nx, ny = x + dx, y + dy
                    if 0 <= nx < 128 and 0 <= ny < H and bp[nx, ny][3] > 0:
                        px_[x, y] = (*OUT, 255)
                        break
    return upscale(im, scale)


def square_button(pressed, n=30, scale=2):
    """Square icon button (shop "Stats"): same sunset gradient and edge as the hexagon buttons, a bar-chart glyph.
    Drawn at its final size, so it is never stretched (no 9-slice artefacts)."""
    if pressed:
        c0, c1, edge = (200, 70, 80), (70, 40, 120), (255, 160, 70)
    else:
        c0, c1, edge = (255, 150, 60), (110, 52, 150), (255, 220, 110)
    N = n + 2
    im = Image.new('RGBA', (N, N), (0, 0, 0, 0))
    px_ = im.load()
    for y in range(n):
        for x in range(n):
            if (x in (0, n - 1)) and (y in (0, n - 1)):
                continue                                   # 1px chamfered corners
            if x in (0, 1, n - 2, n - 1) or y in (0, 1, n - 2, n - 1):
                col = edge
            else:
                t = round(((x / n) * 0.55 + (y / n) * 0.45) * 9) / 9.0
                col = mix(c0, c1, t)
            px_[x + 1, y + 1] = (*[int(v) for v in col], 255)
    # bar chart: three bars + base line, light with a dark outline
    off = 1 if pressed else 0
    bars = [(8, 18), (14, 11), (20, 15)]                    # (x, top)
    for bx, top in bars:
        for y in range(top + off, 23 + off):
            for x in range(bx, bx + 4):
                px_[x, y] = (255, 246, 220, 255)
    for x in range(6, 26):
        px_[x, 23 + off] = (255, 246, 220, 255)
    base = im.copy()
    bp = base.load()
    for y in range(N):
        for x in range(N):
            if bp[x, y][:3] == (255, 246, 220):
                for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    nx, ny = x + dx, y + dy
                    if 0 <= nx < N and 0 <= ny < N and bp[nx, ny][:3] != (255, 246, 220) and bp[nx, ny][3] > 0:
                        px_[nx, ny] = (60, 18, 40, 255)
    # dark outline around the whole button
    base = im.copy()
    bp = base.load()
    for y in range(N):
        for x in range(N):
            if bp[x, y][3] == 0:
                for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    nx, ny = x + dx, y + dy
                    if 0 <= nx < N and 0 <= ny < N and bp[nx, ny][3] > 0:
                        px_[x, y] = (*OUT, 255)
                        break
    return upscale(im, scale)


def panel_bg(size, scale):
    w, h = size
    S = panel(w - 2, h - 2, (46, 16, 36), (28, 8, 24), (120, 40, 50), (74, 28, 50), None, corner=2)
    im = Image.new('RGBA', (w, h), (0, 0, 0, 0))
    im.paste(S.image(), (1, 1), S.image())
    return upscale(im, scale)


def slot_bg(variant=0):
    S = panel(38, 38, (52, 20, 44), (30, 10, 28), (150, 56, 60), (86, 34, 60), None, corner=2)
    im = Image.new('RGBA', (40, 40), (0, 0, 0, 0))
    im.paste(S.image(), (1, 1), S.image())
    return upscale(im, 4)


def hp_bars():
    fill = Image.new('RGBA', (30, 4))
    px_ = fill.load()
    rows = [(255, 255, 255), (255, 255, 255), (206, 190, 200), (150, 130, 150)]
    for y in range(4):
        for x in range(30):
            px_[x, y] = (*rows[y], 255)
    over = Image.new('RGBA', (30, 4), (0, 0, 0, 0))
    po = over.load()
    for x in range(30):
        po[x, 0] = po[x, 3] = (*OUT, 255)
    for y in range(4):
        po[0, y] = po[29, y] = (*OUT, 255)
    return fill, over


def coin(size=16, out=112):
    S = Spr(size, size)
    c = size / 2 - 0.5
    gold, gold_d, gold_l = (244, 190, 40), (176, 110, 22), (255, 240, 150)
    S.part(lambda d, f: ell(d, c, c, 6, 6, f), gold, gold_d, gold_l)
    S.paint(lambda d, f: d.ellipse([c - 3.5, c - 3.5, c + 3.5, c + 3.5], outline=f, width=1), gold_d)
    S.px(7, 6, gold_l); S.px(8, 6, gold_l); S.px(7, 7, gold_d); S.px(8, 8, gold_d)
    S.outline(OUT)
    return upscale(S.image(), out // size)


def joystick(kind, out=128):
    S = Spr(16, 16)
    if kind == 'body':
        S.paint(lambda d, f: d.ellipse([1, 1, 14, 14], outline=f, width=2), (170, 60, 70))
        S.paint(lambda d, f: d.ellipse([3, 3, 12, 12], outline=f, width=1), (60, 16, 40))
        for (x, y) in ((7, 0), (8, 0), (7, 15), (8, 15), (0, 7), (0, 8), (15, 7), (15, 8)):
            S.px(x, y, (255, 180, 90))
    else:
        S.part(lambda d, f: ell(d, 7.5, 7.5, 5, 5, f), (214, 70, 60), (120, 26, 40), (255, 170, 120))
        S.px(6, 6, (255, 230, 190))
    S.outline(OUT)
    return upscale(S.image(), out // 16)


def icon(size=128):
    S = Spr(32, 32)
    # a glowing red rift portal with a horned alien skull silhouette
    for r, col in ((15, (60, 8, 36)), (12, (140, 30, 40)), (9, (230, 80, 40)), (6, (255, 190, 80))):
        S.paint(lambda d, f, r=r: ell(d, 15.5, 15.5, r, r, f), col)
    S.paint(lambda d, f: (ell(d, 15.5, 16, 5, 6, f), poly(d, [(11, 19), (20, 19), (17, 25), (14, 25)], f)), (20, 8, 28))
    S.paint(lambda d, f: (poly(d, [(11, 11), (9, 5), (14, 10)], f), poly(d, [(20, 11), (22, 5), (17, 10)], f)), (20, 8, 28))
    S.paint(lambda d, f: (ell(d, 13, 15, 1.5, 2, f), ell(d, 18, 15, 1.5, 2, f)), (120, 255, 140))
    S.outline(OUT)
    return upscale(S.image(), size // 32)


def spawn_marker(size=16, out=128):
    S = Spr(size, size)
    S.paint(lambda d, f: d.ellipse([1, 1, 14, 14], outline=f, width=2), (255, 70, 60))
    S.paint(lambda d, f: (rect(d, 7, 4, 8, 9, f), rect(d, 7, 11, 8, 12, f)), (255, 220, 120))
    S.outline(OUT)
    return upscale(S.image(), out // size)


def heart(full=True, size=16, out=48):
    S = Spr(size, size)
    col, sh, hi = ((236, 40, 72), (150, 20, 50), (255, 170, 190)) if full else ((70, 52, 66), (44, 30, 44), (96, 80, 92))
    S.part(lambda d, f: (ell(d, 4.5, 5, 3.6, 3.6, f), ell(d, 10.5, 5, 3.6, 3.6, f), poly(d, [(1, 6.5), (14, 6.5), (7.5, 14)], f)), col, sh, hi)
    if full:
        S.px(3, 3, (255, 230, 235)); S.px(4, 3, (255, 210, 220))
    S.outline(OUT)
    return upscale(S.image(), out // size)


def powerup(kind, col, glyph_kind):
    import gear
    S = Spr(32, 32)
    S.paint(lambda d, f: ell(d, 15.5, 15.5, 15, 15, f), shade_of(col, 0.75))
    S.paint(lambda d, f: ell(d, 15.5, 15.5, 13, 13, f), shade_of(col, 0.45))
    S.paint(lambda d, f: d.ellipse([2.5, 2.5, 28.5, 28.5], outline=f, width=1), light_of(col, 0.4))
    g = gear.glyph(glyph_kind, light_of(col, 0.25), 32).image().resize((22, 22), Image.NEAREST)
    im = S.image()
    im.paste(g, (5, 5), g)
    S2 = Spr(32, 32); S2.img = np.array(im); S2.outline(OUT)
    return upscale(S2.image(), 2)


POWERUPS = {'rage': ((255, 120, 40), 'bolt'), 'haste': ((70, 210, 255), 'wing'),
            'shield': ((120, 150, 255), 'shield'), 'heal': ((90, 240, 120), 'heart')}


def build(root):
    def sv(img, *p):
        path = os.path.join(root, *p)
        os.makedirs(os.path.dirname(path), exist_ok=True)
        img.save(path)
    sv(button(False), 'UI', 'button.png')
    sv(button(True), 'UI', 'button_pressed.png')
    sv(button(False, 38, 2), 'UI', 'button_s.png')
    sv(button(True, 38, 2), 'UI', 'button_s_pressed.png')
    sv(square_button(False), 'UI', 'button_square.png')
    sv(square_button(True), 'UI', 'button_square_pressed.png')
    sv(panel_bg((128, 40), 4), 'UI', 'panel.png')
    sv(slot_bg(), 'UI', 'slot.png')
    f, o = hp_bars()
    sv(f, 'HUD', 'hp_bar.png')
    sv(o, 'HUD', 'hp_bar_frame.png')
    sv(coin(), 'HUD', 'coin.png')
    sv(heart(True), 'HUD', 'heart.png')
    sv(heart(False), 'HUD', 'heart_empty.png')
    sv(joystick('body'), 'HUD', 'joystick_body.png')
    sv(joystick('head'), 'HUD', 'joystick_head.png')
    sv(icon(), '..', 'icon.png')
    sv(spawn_marker(), 'FX', 'spawn_marker.png')
    for k, (c, g) in POWERUPS.items():
        sv(powerup(k, c, g), 'Powerups', k + '.png')
