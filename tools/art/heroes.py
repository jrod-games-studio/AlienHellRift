"""The four AlienHellRift heroes: estrag0n, jrxd, donjimbo, voozaah.

Each hero is drawn front-facing on a 64x64 canvas and animated with a small
procedural rig: idle (4 frames), walk (6 frames) and attack (4 frames).
Output per hero: <out>/<name>/sheet.png (6 columns x 3 rows) and idle.png.
"""
import math
import os
import numpy as np
from PIL import Image
from px import *

W = H = 64
CX = 32
GROUND = 60
OUT = (14, 6, 24)

# Frame order inside sheet.png - rows are animations
ANIMS = [('idle', 4), ('walk', 6), ('attack', 4), ('walk_attack', 6)]
COLS = 6


# ----------------------------------------------------------------- poses --
def pose_idle(i, n=4, bob_amp=1):
    t = i / n
    return dict(bob=round(math.sin(t * 2 * math.pi) * 0.5 + 0.5) * bob_amp,
                foot_l=(0, 0), foot_r=(0, 0), hand_l=(0, round(math.sin(t * 6.28) * 0.9)),
                hand_r=(0, round(math.sin(t * 6.28 + 0.5) * 0.9)), blink=(i == 3), sway=i,
                flash=0, lean=0, sx=0)


def pose_walk(i, n=6, bob_amp=2, swing=3, lift=3, sway=0):
    t = i / n * 2 * math.pi
    s = math.sin(t)
    c = math.cos(t)
    return dict(bob=-abs(s) * bob_amp * 0.5 + bob_amp * 0.5,
                foot_l=(round(s * swing * 0.5), max(0, round(c * lift))),
                foot_r=(round(-s * swing * 0.5), max(0, round(-c * lift))),
                hand_l=(round(-s * 1.5), round(s * 2.5)), hand_r=(round(s * 1.5), round(-s * 2.5)),
                blink=False, sway=i * 2, flash=0, lean=round(s * sway), sx=round(s * sway))


def pose_attack(i, n=4):
    # wind-up, fire, fire (flash), recover
    f = [0.0, 1.0, 0.8, 0.3][i]
    return dict(bob=[0, 1, 0, 0][i], foot_l=(-1, 0), foot_r=(1, 0), hand_l=(-1, 0),
                hand_r=(round(5 + 4 * f), round(-7 - 1 * f)) if i > 0 else (3, -3),
                blink=False, sway=i, flash=f, lean=[0, 1, 1, 0][i], sx=[0, 1, 1, 0][i], attack=True)


def pose_walk_attack(i, n=6, **wk):
    # legs / body bob of the walk cycle + the firing arm and muzzle flash of the attack
    p = pose_walk(i, n, **wk)
    f = [1.0, 0.8, 0.3, 1.0, 0.8, 0.3][i % 6]
    p['hand_r'] = (round(5 + 4 * f), round(-7 - 1 * f))
    p['flash'] = f
    p['attack'] = True
    return p


# ----------------------------------------------------------- body parts --
def legs(S, spec, pose, pants, pants_sh, shoe, shoe_hi, shoe_sole=None):
    hip_y = spec['hip_y'] + round(pose['bob'])
    for side, key in ((-1, 'foot_l'), (1, 'foot_r')):
        fx, lift = pose[key]
        x0 = CX + side * spec['hip_w'] + pose.get('sx', 0)
        x1 = CX + side * spec['hip_w'] + fx
        y1 = GROUND - 3 - lift
        S.part(lambda d, f, x0=x0, x1=x1, y1=y1: limb(d, x0, hip_y, x1, y1, spec['leg_w'], f), pants, pants_sh, False)
        # shoe
        sy = GROUND - lift
        sw = spec['shoe_w']
        S.part(lambda d, f, x1=x1, sy=sy, sw=sw: (rect(d, x1 - sw // 2, sy - 4, x1 + sw // 2 + 1, sy - 1, f),
                                                   rect(d, x1 - sw // 2 + (0 if side < 0 else -1), sy - 2, x1 + sw // 2 + (1 if side > 0 else 0) + (0 if side > 0 else 0) , sy, f)),
               shoe, shade_of(shoe), shoe_hi)


def leg_masks(S, spec, pose):
    """mask of each leg (same geometry as legs()) -> [(mask, hip_y, foot_y, foot_x, lift)]"""
    hip_y = spec['hip_y'] + round(pose['bob'])
    out = []
    for side, key in ((-1, 'foot_l'), (1, 'foot_r')):
        fx, lift = pose[key]
        x0 = CX + side * spec['hip_w'] + pose.get('sx', 0)
        x1 = CX + side * spec['hip_w'] + fx
        y1 = GROUND - 3 - lift
        m = S.mask(lambda d, f, x0=x0, x1=x1, y1=y1: limb(d, x0, hip_y, x1, y1, spec['leg_w'], f))
        out.append((m, hip_y, y1, x1, lift))
    return out


def striped(S, m, y0, y1, ca, cb):
    """vertical 1px stripes inside mask m between rows y0..y1 (knee socks)"""
    ys, xs = np.mgrid[0:S.h, 0:S.w]
    band = m & (ys >= y0) & (ys <= y1)
    S.fill(band & (xs % 2 == 0), ca)
    S.fill(band & (xs % 2 == 1), cb)


def torso_mask(S, spec, pose, top_extra=0):
    sh_y = spec['sh_y'] + round(pose['bob'])
    bot = spec['hip_y'] + round(pose['bob'])
    sx = pose.get('sx', 0)
    sw, ww = spec['sh_w'], spec['waist_w']
    belly = spec.get('belly', 0)

    def fn(d, f):
        poly(d, [(CX + sx - sw, sh_y), (CX + sx + sw, sh_y), (CX + sx + ww, bot), (CX + sx - ww, bot)], f)
        if belly:
            ell(d, CX + sx, (sh_y + bot) // 2 + 2, ww + belly, (bot - sh_y) // 2 + 1, f)
        ell(d, CX + sx, sh_y + 1, sw, 3, f)       # rounded shoulders
    return S.mask(fn)


def arms(S, spec, pose, sleeve, sleeve_sh, skin, skin_sh, sleeve_len=0.5, glove=None, tattoo=None):
    sh_y = spec['sh_y'] + 2 + round(pose['bob'])
    sx = pose.get('sx', 0)
    for side, key in ((-1, 'hand_l'), (1, 'hand_r')):
        hx, hy = pose[key]
        sxp = CX + sx + side * (spec['sh_w'] - 1)
        # rest hand position: hanging down a bit outwards
        rest_x = sxp + side * 3
        rest_y = sh_y + spec['arm_len']
        if pose.get('attack') and side == 1:
            hand = (sxp + hx + 3, sh_y + hy + 6)
            elbow = (sxp + 5, sh_y + 3)
        else:
            hand = (rest_x + hx * (1 if side > 0 else -1) * 1, rest_y + hy)
            elbow = (sxp + side * 3 + (hx // 2) * side, sh_y + spec['arm_len'] // 2 + 1)
        w = spec['arm_w']
        mid = (elbow[0] * sleeve_len + hand[0] * (1 - sleeve_len), elbow[1] * sleeve_len + hand[1] * (1 - sleeve_len)) if False else None
        # forearm (skin or sleeve)
        S.part(lambda d, f: limb(d, sxp, sh_y, elbow[0], elbow[1], w, f), sleeve, sleeve_sh, False)
        S.part(lambda d, f: limb(d, elbow[0], elbow[1], hand[0], hand[1], w, f), skin if sleeve_len < 1 else sleeve,
               skin_sh if sleeve_len < 1 else sleeve_sh, False)
        # hand
        S.part(lambda d, f: ell(d, hand[0], hand[1], w // 2 + 1, w // 2 + 1, f), glove or skin, shade_of(glove or skin), False)
        if tattoo:
            tattoo(S, sxp, sh_y, elbow, hand, side)
    return


def head(S, spec, pose, skin, skin_sh, ear=True):
    hx = CX + pose.get('sx', 0) + pose.get('lean', 0) // 2
    hy = spec['head_y'] + round(pose['bob'])
    rx, ry = spec['head_rx'], spec['head_ry']
    # neck
    S.paint(lambda d, f: rect(d, hx - 1, hy + ry - 1, hx + 1, hy + ry + 2, f), skin_sh)
    if ear:
        S.part(lambda d, f: (ell(d, hx - rx, hy + 1, 1, 2, f), ell(d, hx + rx, hy + 1, 1, 2, f)), skin, skin_sh, False)
    S.part(lambda d, f: ell(d, hx, hy, rx, ry, f), skin, skin_sh, light_of(skin, 0.18))
    return hx, hy


def eyes(S, hx, hy, pose, iris=(30, 20, 20), spacing=3, wide=False, brow=None, brow_slant=0, dy=1):
    ey = hy + dy
    if pose.get('blink'):
        for sgn in (-1, 1):
            S.px(hx + sgn * spacing, ey, (40, 20, 20))
            S.px(hx + sgn * spacing + (1 if sgn > 0 else -1), ey, (40, 20, 20))
        return
    for sgn in (-1, 1):
        ex = hx + sgn * spacing
        if wide:
            # big white eye with tiny pupil -> crazy look
            S.px(ex, ey, (250, 250, 250)); S.px(ex + 1, ey, (250, 250, 250))
            S.px(ex, ey - 1, (250, 250, 250)); S.px(ex + 1, ey - 1, (250, 250, 250))
            S.px(ex + (0 if sgn < 0 else 1), ey, iris)
            S.px(ex + (0 if sgn < 0 else 1), ey - 1, (120, 255, 120))
        else:
            S.px(ex, ey, (245, 245, 245))
            S.px(ex + (1 if sgn > 0 else -1), ey, iris)
    if brow:
        for sgn in (-1, 1):
            for k in range(3):
                S.px(hx + sgn * (spacing - 1 + k) , ey - 2 - (brow_slant if (k == 0 if sgn < 0 else k == 2) else 0) * (1 if sgn else 0), brow)


# ------------------------------------------------------- hero: estrag0n --
ESTRAGON = dict(
    name='estrag0n', head_y=14, head_rx=6, head_ry=7, sh_y=23, sh_w=8, waist_w=6, hip_y=38, hip_w=3,
    leg_w=3, arm_w=3, arm_len=14, shoe_w=5)


RED, YEL = (196, 38, 36), (244, 202, 58)
MEANDER = ["1110", "1010", "1011"]


def meander(S, x0, x1, y0, bg=RED, fg=YEL):
    """Red band with a yellow Amazon-style meander (stepped key) pattern, 3px high."""
    for y in range(3):
        for x in range(x0, x1 + 1):
            on = MEANDER[y][(x - x0) % 4] == "1"
            S.px(x, y0 + y, fg if on else bg)


ROBE, ROBE_SH = (58, 36, 64), (30, 18, 40)   # deep occult violet-black


def draw_estragon(pose):
    spec = ESTRAGON
    S = Spr(W, H)
    S.tagmap = {(58, 38, 28): 1, ROBE: 2, (26, 18, 36): 3}
    skin, skin_sh = (232, 186, 148), (190, 140, 112)
    hair, hair_hi = (58, 38, 28), (104, 72, 48)
    cloth, cloth_sh = (226, 208, 168), (172, 150, 120)
    pants, pants_sh = (150, 44, 34), (96, 26, 24)
    sw = pose['sway']
    bob = round(pose['bob'])
    sxo = pose.get('sx', 0)
    # shoes peek out below the robe; the long robe hides the legs entirely
    legs(S, spec, pose, ROBE, ROBE_SH, (60, 40, 40), (110, 80, 70))
    # torso + long robe down to the floor (sways when walking)
    tm = torso_mask(S, spec, pose)
    S.part(tm, ROBE, ROBE_SH, light_of(ROBE, 0.18))
    sy = spec['hip_y'] + bob - 6
    sway_x = pose['foot_l'][0] // 2 - pose['foot_r'][0] // 2
    bot = GROUND - 2
    S.part(lambda d, f: poly(d, [(CX + sxo - 7, sy), (CX + sxo + 7, sy), (CX + sxo + 10 + sway_x, bot), (CX + sxo - 10 + sway_x, bot)], f), ROBE, ROBE_SH, light_of(ROBE, 0.15))
    # meander bands: collar, hem
    hemx = CX + sxo + sway_x
    meander(S, hemx - 10, hemx + 9, bot - 3, RED, YEL)
    meander(S, hemx - 9, hemx + 8, bot - 8, RED, YEL)
    # coat opening down the front: dark inner tunic + trousers show, edges trimmed red/yellow
    top = spec['sh_y'] + bob + 1
    INNER = (26, 18, 36)
    def opening(d, f):
        poly(d, [(CX + sxo - 2, top), (CX + sxo + 2, top), (CX + sxo + 4 + sway_x, bot), (CX + sxo - 4 + sway_x, bot)], f)
    S.paint(opening, INNER)
    for yy in range(top, bot):
        t = (yy - top) / max(1, bot - top)
        xo = int(round(t * (2 + 0.0))) + 2
        xs = int(round(t * sway_x))
        c = RED if yy % 2 == 0 else YEL
        S.px(CX + sxo - xo + xs, yy, c)
        S.px(CX + sxo + xo + xs, yy, c)
    # inner belt cord
    S.paint(lambda d, f: rect(d, CX + sxo - 3, sy, CX + sxo + 3, sy + 1, f), (190, 150, 60))
    # high stand-up collar (coat-like) with meander
    S.paint(lambda d, f: poly(d, [(CX + sxo - 7, top - 1), (CX + sxo - 2, top + 3), (CX + sxo - 2, top - 1)], f), ROBE_SH)
    S.paint(lambda d, f: poly(d, [(CX + sxo + 7, top - 1), (CX + sxo + 2, top + 3), (CX + sxo + 2, top - 1)], f), ROBE_SH)
    meander(S, CX + sxo - 7, CX + sxo - 3, top + 1, RED, YEL)
    meander(S, CX + sxo + 3, CX + sxo + 7, top + 1, RED, YEL)
    # seed necklace + jaguar-tooth pendant
    py = spec['sh_y'] + bob + 7
    S.px(CX + sxo - 1, py - 1, (240, 236, 220)); S.px(CX + sxo + 1, py - 1, (240, 236, 220))
    S.px(CX + sxo, py, (250, 246, 230)); S.px(CX + sxo, py + 1, (230, 220, 200))
    # full-length sleeves with meander cuffs, bare hands
    arms(S, spec, pose, ROBE, ROBE_SH, ROBE, ROBE_SH, sleeve_len=1.0, glove=skin)
    # head
    hx, hy = head(S, spec, pose, skin, skin_sh)
    # undercut: shaved sides, dreads pulled up into one ball-shaped topknot
    S.part(lambda d, f: (ell(d, hx, hy - 4, 5, 3, f), rect(d, hx - 4, hy - 6, hx + 4, hy - 3, f)), hair, shade_of(hair), hair_hi)
    kx, ky = hx + pose.get('lean', 0) // 2, hy - 8
    S.part(lambda d, f: ell(d, kx, ky, 5, 4, f), hair, shade_of(hair), hair_hi)
    # dread rope texture winding around the ball
    for k in range(-4, 5):
        yy = ky + int(round(math.sin(k * 0.9 + 1) * 1.6))
        S.px(kx + k, yy, shade_of(hair, 0.55))
        S.px(kx + k, yy - 2, hair_hi)
    # tie: red band with yellow beads where the knot meets the head
    for k in range(-4, 5):
        S.px(hx + k, hy - 6, RED if k % 2 else YEL)
    # undercut: sides are the same colour as the skin (very short stubble), with a few darker dots
    sides = mix(skin, hair, 0.10)
    S.paint(lambda d, f: (ell(d, hx - 6, hy - 1, 1, 3, f), ell(d, hx + 6, hy - 1, 1, 3, f), rect(d, hx - 6, hy - 3, hx - 5, hy, f), rect(d, hx + 5, hy - 3, hx + 6, hy, f)), sides)
    for sgn in (-1, 1):
        S.px(hx + sgn * 6, hy - 2, mix(skin, hair, 0.35)); S.px(hx + sgn * 5, hy - 1, mix(skin, hair, 0.25))
    # face: calm eyes, thin brows, small mouth, trimmed beard shadow
    eyes(S, hx, hy, pose, iris=(30, 190, 220), spacing=3, brow=(60, 40, 30))
    S.px(hx, hy + 3, skin_sh)
    for k in (-1, 0, 1):
        S.px(hx + k, hy + 5, (150, 90, 84))
    for k in (-3, -2, 2, 3):
        S.px(hx + k, hy + 5 if abs(k) < 3 else hy + 4, (96, 64, 52))
    # red/yellow face paint stripes under the eyes (shaman)
    for sgn in (-1, 1):
        S.px(hx + sgn * 3, hy + 3, RED); S.px(hx + sgn * 4, hy + 3, YEL)
    S.px(hx, hy - 3, (120, 235, 255))   # tiny third-eye mark
    if pose['flash']:
        aura(S, pose, spec, (110, 240, 255), (255, 255, 255))
    S.outline(OUT)
    global LAST_REG
    LAST_REG = S.reg.copy()
    return S.image()


def aura(S, pose, spec, col, core):
    f = pose['flash']
    sxo = pose.get('sx', 0)
    ox = CX + sxo + spec['sh_w'] + 7 + int(2 * f)
    oy = spec['sh_y'] + 2 + int(-2 * f) + round(pose['bob'])
    r = 2 + int(2 * f)
    S.paint(lambda d, fl: ell(d, ox, oy, r, r, fl), col)
    S.paint(lambda d, fl: ell(d, ox, oy, max(1, r - 2), max(1, r - 2), fl), core)
    for k in range(6):
        a = k / 6 * 6.28 + pose['sway']
        S.px(ox + int(math.cos(a) * (r + 3)), oy + int(math.sin(a) * (r + 3)), col)
    S.paint(lambda d, fl: limb(d, ox + r, oy, min(W - 2, ox + r + 5), oy - 1, 1, fl), col)


# ---------------------------------------------------------- hero: jrxd ---
JRXD = dict(
    name='jrxd', head_y=15, head_rx=6, head_ry=7, sh_y=24, sh_w=8, waist_w=7, hip_y=38, hip_w=4,
    leg_w=4, arm_w=4, arm_len=13, shoe_w=7)


BLEACH = [(176, 160, 176), (130, 150, 190), (196, 128, 120), (210, 200, 205)]


def bleach(S, clip, sxo, side, hb, seed=1, pants=False):
    """chaotic chlorine-bleach splotches, streaks and drips on dark cloth (same pattern every frame)"""
    import random
    r = random.Random(seed)
    n = 11 if pants else 14
    for i in range(n):
        x = CX + sxo + r.randint(-11, 11) + (side * 3 if pants else 0)
        y = (hb - 12 + r.randint(0, 14)) if not pants else (hb + 3 + r.randint(0, 38))
        rad = r.choice([1, 1, 2, 2, 3])
        col = BLEACH[r.randrange(len(BLEACH))]
        S.paint(lambda d, f, x=x, y=y, rad=rad: ell(d, x, y, rad + r.random(), max(1, rad - 0.5), f), col, clip=clip)
        if r.random() < 0.5:                                   # drip running down
            for t in range(r.randint(2, 6)):
                S.paint(lambda d, f, x=x, y=y, t=t: rect(d, x, y + 2 + t, x, y + 2 + t, f), mix(col, (30, 26, 44), 0.35), clip=clip)


def draw_jrxd(pose):
    spec = JRXD
    S = Spr(W, H)
    S.tagmap = {(58, 38, 28): 1, (34, 30, 46): 2, (44, 40, 58): 3}
    skin, skin_sh = (222, 174, 142), (176, 130, 112)
    hair = (58, 38, 28)
    neon = (90, 255, 120)
    black, black_sh = (34, 30, 46), (16, 12, 26)
    purple = (150, 50, 210)
    silver = (225, 228, 235)
    bob = round(pose['bob'])
    sxo = pose.get('sx', 0)
    hx = CX + sxo + pose.get('lean', 0) // 2
    hy = spec['head_y'] + bob
    hb = spec['hip_y'] + bob
    # black shorts over bare thighs, knee-high neon-green / black striped socks, short blue sneaker socks on top
    legs(S, spec, pose, skin, skin_sh, (58, 190, 170), (160, 240, 225))
    for m, hip_y, y1, x1, lift in leg_masks(S, spec, pose):
        knee = hip_y + int((y1 - hip_y) * 0.5)
        striped(S, m, knee, y1 - 2, (90, 255, 120), (16, 14, 22))
    for side, key in ((-1, 'foot_l'), (1, 'foot_r')):
        fx, lift = pose[key]
        x1 = CX + side * spec['hip_w'] + fx
        sy = GROUND - lift
        sw = spec['shoe_w']
        S.paint(lambda d, f, x1=x1, sy=sy, sw=sw: rect(d, x1 - sw // 2, sy - 3, x1 + sw // 2 + 1, sy - 3, f), (70, 120, 235))
        S.paint(lambda d, f, x1=x1, sy=sy, sw=sw: rect(d, x1 - sw // 2, sy - 1, x1 + sw // 2 + 1, sy - 1, f), (70, 120, 235))
        S.paint(lambda d, f, x1=x1, sy=sy, sw=sw: rect(d, x1 - sw // 2 + 1, sy - 5, x1 + sw // 2, sy - 5, f), (70, 120, 235))
    SHORTS, SHORTS_SH = (44, 40, 58), (20, 16, 30)
    for side, key in ((-1, 'foot_l'), (1, 'foot_r')):
        fx, lift = pose[key]
        c0 = CX + sxo + side * spec['hip_w']
        c1 = CX + side * spec['hip_w'] + fx // 2
        S.part(lambda d, f, c0=c0, c1=c1: poly(d, [(c0 - 4, hb - 1), (c0 + 4, hb - 1), (c1 + 4 + side, hb + 5), (c1 - 4 + side, hb + 5)], f),
               SHORTS, SHORTS_SH, (70, 64, 92))
        S.paint(lambda d, f, c1=c1: rect(d, c1 - 3 + side, hb + 4, c1 + 3 + side, hb + 4, f), SHORTS_SH)       # hem
    S.part(lambda d, f: rect(d, CX + sxo - 8, hb - 3, CX + sxo + 8, hb + 2, f), SHORTS, SHORTS_SH, (70, 64, 92))
    # torso: regular t-shirt
    tm = torso_mask(S, spec, pose)
    S.part(tm, black, black_sh, (62, 56, 84))
    cy = spec['sh_y'] + bob + 6
    # tattooed bare arms
    def tats(S_, sxp, sh_y, elbow, hand, side):
        # purple nails
        hx, hy = int(round(hand[0])), int(round(hand[1]))
        for k in (-1, 0, 1):
            S_.px(hx + k, hy + 2, (176, 70, 255))
    arms(S, spec, pose, black, black_sh, skin, skin_sh, sleeve_len=0.5, glove=skin, tattoo=tats)
    # head
    hx, hy = head(S, spec, pose, skin, skin_sh)
    # undercut sides + short dreads that radiate like spider legs around the head
    # (anchor offset), (knee offset), (tip offset) per leg, mirrored left/right
    legs_ = [((3, -6), (8, -12), (13, -8)), ((4, -4), (11, -8), (15, -2)),
             ((5, -2), (12, -2), (15, 5)), ((4, 0), (10, 3), (12, 9))]
    def spider_legs(d, f):
        for sgn in (-1, 1):
            for k, (a_, kn, tp) in enumerate(legs_):
                wob = round(math.sin((pose['sway'] + k + (2 if sgn > 0 else 0)) * 1.1) * 0.8)
                limb(d, hx + sgn * a_[0], hy + a_[1], hx + sgn * kn[0], hy + kn[1] + wob, 2, f)
                limb(d, hx + sgn * kn[0], hy + kn[1] + wob, hx + sgn * tp[0], hy + tp[1] + wob, 2, f)
    S.part(spider_legs, hair, shade_of(hair), (104, 74, 52))
    S.part(lambda d, f: (ell(d, hx, hy - 4, 6, 4, f), rect(d, hx - 5, hy - 6, hx + 5, hy - 3, f)), hair, shade_of(hair), (104, 74, 52))
    for sgn in (-1, 1):
        for k, (a_, kn, tp) in enumerate(legs_):
            wob = round(math.sin((pose['sway'] + k + (2 if sgn > 0 else 0)) * 1.1) * 0.8)
            for t in (0, 1):
                S.px(hx + sgn * tp[0], hy + tp[1] + wob - t, neon)
                S.px(hx + sgn * (tp[0] - 1), hy + tp[1] + wob - t, neon)
    # undercut: sides are the same colour as the skin (very short stubble)
    sides = mix(skin, hair, 0.12)
    S.paint(lambda d, f: (ell(d, hx - 6, hy - 1, 1, 3, f), ell(d, hx + 6, hy - 1, 1, 3, f), rect(d, hx - 6, hy - 3, hx - 5, hy, f), rect(d, hx + 5, hy - 3, hx + 6, hy, f)), sides)
    for sgn in (-1, 1):
        S.px(hx + sgn * 6, hy - 2, mix(skin, hair, 0.4)); S.px(hx + sgn * 5, hy - 1, mix(skin, hair, 0.3))
    # face: crazy wide eyes, slanted brows, grin, piercings, face tattoo
    eyes(S, hx, hy, pose, iris=(10, 10, 10), spacing=3, wide=True, brow=(20, 14, 30), brow_slant=1, dy=1)
    # black dot under his right eye
    S.px(hx - 4, hy + 3, (10, 8, 14)); S.px(hx - 3, hy + 3, (10, 8, 14))
    for k in (-2, -1, 0, 1, 2):
        S.px(hx + k, hy + 4, (250, 250, 250))                                        # grin
    S.px(hx - 2, hy + 5, (150, 60, 70)); S.px(hx + 2, hy + 5, (150, 60, 70)); S.px(hx, hy + 5, (150, 60, 70))
    S.px(hx + 1, hy + 3, silver)                                                     # nose ring
    S.px(hx + 4, hy - 1, silver); S.px(hx + 5, hy - 1, silver)                       # eyebrow piercing
    S.px(hx - 6, hy + 2, silver); S.px(hx + 6, hy + 2, silver); S.px(hx + 6, hy + 3, silver)  # ear studs
    S.px(hx - 1, hy + 6, silver)                                                     # lip ring
    # attack: green/purple dark energy
    if pose['flash']:
        aura(S, pose, spec, (140, 60, 230), (120, 255, 140))
    S.outline(OUT)
    global LAST_REG
    LAST_REG = S.reg.copy()
    return S.image()


# ------------------------------------------------------- hero: donjimbo --
DONJIMBO = dict(
    name='donjimbo', head_y=14, head_rx=7, head_ry=7, sh_y=23, sh_w=11, waist_w=4, hip_y=38, hip_w=4,
    leg_w=5, arm_w=4, arm_len=14, shoe_w=8)


def draw_donjimbo(pose):
    spec = DONJIMBO
    S = Spr(W, H)
    S.tagmap = {(176, 122, 90): 1, (255, 190, 214): 2, (242, 240, 232): 3}
    skin, skin_sh = (214, 150, 106), (166, 106, 78)
    jeans, jeans_sh = (242, 240, 232), (188, 184, 204)
    bob = round(pose['bob'])
    sxo = pose.get('sx', 0)
    # acrobatic: whole body leaves the ground a bit in attack/walk -> already via bob
    FLUFF, FLUFF_HI = (255, 190, 214), (255, 235, 245)
    legs(S, spec, pose, jeans, jeans_sh, FLUFF, FLUFF_HI)
    # toy-bunny shoes: long upright ears, little face on the toe, cotton tails
    for sgn in (-1, 1):
        fx, lift = pose['foot_l' if sgn < 0 else 'foot_r']
        x1 = CX + sgn * spec['hip_w'] + fx
        top = GROUND - lift - 4
        for ex in ((-5, -2) if sgn < 0 else (2, 5)):
            S.part(lambda d, f, ex=ex: ell(d, x1 + ex, top - 6, 1, 6, f), FLUFF, (150, 70, 110), FLUFF_HI)
            
            for yy in range(top - 9, top - 3):
                S.px(x1 + ex, yy, (235, 90, 150))
        S.px(x1 - 2 + (1 if sgn > 0 else 0), top + 1, (20, 10, 20)); S.px(x1 + 1 + (1 if sgn > 0 else 0), top + 1, (20, 10, 20))   # eyes
        S.px(x1 - 1 + (1 if sgn > 0 else 0), top + 2, (255, 120, 170)); S.px(x1 + (1 if sgn > 0 else 0), top + 2, (255, 120, 170))  # nose
        S.px(x1 - 3 + (1 if sgn > 0 else 0), top + 2, (255, 190, 210)); S.px(x1 + 2 + (1 if sgn > 0 else 0), top + 2, (255, 190, 210))  # cheeks
    # shorts ends & belt
    hy_ = spec['hip_y'] + bob
    # torso: bare, muscular V-shape
    tm = torso_mask(S, spec, pose)
    S.part(tm, skin, skin_sh, light_of(skin, 0.22))
    sy = spec['sh_y'] + bob
    # pecs
    for sgn in (-1, 1):
        S.paint(lambda d, f: ell(d, CX + sxo + sgn * 4, sy + 5, 4, 3, f), light_of(skin, 0.12))
        for k in range(-3, 4):
            S.px(CX + sxo + sgn * 4 + k, sy + 8, skin_sh)
    # lats / obliques give the V-taper
    for sgn in (-1, 1):
        for r in range(6):
            S.px(CX + sxo + sgn * (9 - r), sy + 6 + r * 2, skin_sh)
    # abs
    for r in range(3):
        yy = sy + 11 + r * 3
        S.px(CX + sxo - 2, yy, skin_sh); S.px(CX + sxo - 3, yy, skin_sh)
        S.px(CX + sxo + 2, yy, skin_sh); S.px(CX + sxo + 3, yy, skin_sh)
        S.px(CX + sxo, yy - 1, skin_sh); S.px(CX + sxo, yy, skin_sh)
    for k in range(-4, 5):
        pass
    # jeans waist + belt (covers hip joint)
    S.part(lambda d, f: rect(d, CX + sxo - 6, hy_ - 4, CX + sxo + 6, hy_ + 3, f), jeans, jeans_sh, False)
    S.paint(lambda d, f: rect(d, CX + sxo - 6, hy_ - 4, CX + sxo + 6, hy_ - 3, f), (206, 202, 214))
    S.px(CX + sxo - 1, hy_ - 2, (150, 146, 170)); S.px(CX + sxo + 1, hy_ - 2, (150, 146, 170)); S.px(CX + sxo - 1, hy_ - 1, (150, 146, 170)); S.px(CX + sxo + 1, hy_ - 1, (150, 146, 170))
    arms(S, spec, pose, skin, skin_sh, skin, skin_sh, sleeve_len=1.0)
    # shoulders highlight
    for sgn in (-1, 1):
        S.px(CX + sxo + sgn * 9, sy + 2, light_of(skin, 0.3)); S.px(CX + sxo + sgn * 8, sy + 1, light_of(skin, 0.3))
    # head: shaved
    hx, hy = head(S, spec, pose, skin, skin_sh)
    # stubble cap
    S.paint(lambda d, f: (ell(d, hx, hy - 2, 7, 5, f)), (176, 122, 90),
            clip=S.mask(lambda d, f: ell(d, hx, hy, 7, 7, f)) & S.mask(lambda d, f: rect(d, 0, 0, W, hy - 3, f)))
    for k in (-4, -2, 0, 2, 4):
        S.px(hx + k, hy - 6 if abs(k) < 4 else hy - 5, (150, 104, 78))
    # jaw stubble / light beard shadow
    for k in range(-4, 5):
        S.px(hx + k, hy + 5 if abs(k) < 4 else hy + 4, (170, 116, 88))
    S.px(hx - 5, hy + 3, (170, 116, 88)); S.px(hx + 5, hy + 3, (170, 116, 88))
    # crazy face: wide eyes that both look straight ahead, mad slanted brows, huge toothy grin
    ey = hy - 1
    BR = (50, 30, 24)
    if pose.get('blink'):
        for k in (-4, -3, -2, 2, 3, 4):
            S.px(hx + k, ey + 1, (40, 20, 20))
    else:
        for sgn in (-1, 1):
            cx_ = hx + sgn * 3
            for dx in (-1, 0, 1):
                S.px(cx_ + dx, ey, (250, 250, 250)); S.px(cx_ + dx, ey + 1, (250, 250, 250))
            S.px(cx_, ey, (30, 16, 10)); S.px(cx_, ey + 1, (30, 16, 10))      # pupil dead centre = looking at you
            S.px(cx_ - 1, ey - 1, (250, 250, 250)); S.px(cx_ + 1, ey - 1, (250, 250, 250))
    # brows: inner ends pulled down (mad), one a bit higher (unhinged)
    for k in range(3):
        S.px(hx - 5 + k, ey - 2 + (0 if k < 2 else 1) - 1 + (1 if k == 0 else 0), BR)
        S.px(hx + 3 + k, ey - 2 - (1 if k == 0 else 0) + (1 if k == 2 else 0) - 1 + 1, BR)
    S.px(hx, hy + 2, skin_sh)
    # grin
    for k in range(-3, 4):
        S.px(hx + k, hy + 3, (250, 250, 250)); S.px(hx + k, hy + 4, (250, 250, 250))
    for k in range(-3, 4, 2):
        S.px(hx + k, hy + 4, (205, 205, 215))
    S.px(hx - 4, hy + 3, (60, 20, 24)); S.px(hx + 4, hy + 3, (60, 20, 24)); S.px(hx - 4, hy + 2, (60, 20, 24)); S.px(hx + 4, hy + 2, (60, 20, 24))
    for k in range(-2, 3):
        S.px(hx + k, hy + 5, (60, 20, 24))
    if pose['flash']:
        aura(S, pose, spec, (255, 170, 60), (255, 250, 200))
    S.outline(OUT)
    global LAST_REG
    LAST_REG = S.reg.copy()
    return S.image()


# ------------------------------------------------------- hero: voozaah ---
VOOZAAH = dict(
    name='voozaah', head_y=19, head_rx=8, head_ry=7, sh_y=27, sh_w=12, waist_w=11, belly=3, hip_y=44, hip_w=5,
    leg_w=5, arm_w=4, arm_len=12, shoe_w=8)


def draw_voozaah(pose):
    spec = VOOZAAH
    S = Spr(W, H)
    S.tagmap = {(232, 220, 196): 1, (46, 18, 30): 2, (30, 12, 24): 3}
    skin, skin_sh = (212, 168, 138), (170, 126, 104)
    armor, armor_sh, armor_hi = (46, 18, 30), (22, 8, 16), (150, 34, 44)
    under, under_sh = (30, 12, 24), (14, 6, 12)
    gold = (196, 28, 36)
    bone = (232, 220, 196)
    bob = round(pose['bob'])
    sxo = pose.get('sx', 0)
    # armoured greaves + heavy boots
    legs(S, spec, pose, armor, armor_sh, (24, 12, 20), (110, 30, 40))
    for sgn in (-1, 1):
        fx, lift = pose['foot_l' if sgn < 0 else 'foot_r']
        xx = CX + sgn * spec['hip_w'] + fx
        S.paint(lambda d, f: rect(d, xx - 3, GROUND - lift - 14, xx + 3, GROUND - lift - 12, f), gold)       # knee guard trim
        S.paint(lambda d, f: rect(d, xx - 4, GROUND - lift - 6, xx + 4, GROUND - lift - 5, f), armor_hi)     # boot cuff
    # torso: big chest plate over a dark undersuit
    tm = torso_mask(S, spec, pose)
    S.part(tm, under, under_sh, (110, 30, 40), rim=2)
    sy = spec['sh_y'] + bob
    S.part(lambda d, f: poly(d, [(CX + sxo - 11, sy + 1), (CX + sxo + 11, sy + 1), (CX + sxo + 9, sy + 15), (CX + sxo - 9, sy + 15)], f), armor, armor_sh, armor_hi, rim=2)
    for k in range(-9, 10):
        S.px(CX + sxo + k, sy + 15, gold if k % 2 == 0 else armor_sh)
    # belt + purity seal buckle
    by = spec['hip_y'] + bob - 5
    S.paint(lambda d, f: rect(d, CX + sxo - 12, by, CX + sxo + 12, by + 2, f), (14, 6, 12))
    S.paint(lambda d, f: rect(d, CX + sxo - 2, by - 1, CX + sxo + 2, by + 3, f), gold)
    # arms: armoured sleeves + dark gauntlets
    arms(S, spec, pose, armor, armor_sh, armor, armor_sh, sleeve_len=1.0, glove=(18, 8, 14))
    # big round pauldrons
    for sgn in (-1, 1):
        px_ = CX + sxo + sgn * 11
        S.part(lambda d, f: ell(d, px_, sy + 3, 5, 5, f), armor, armor_sh, armor_hi, rim=2)
        S.part(lambda d, f: poly(d, [(px_ - 2, sy - 1), (px_, sy - 8), (px_ + 2, sy - 1)], f), armor, armor_sh, bone, rim=1)   # spike
        S.paint(lambda d, f: d.arc([px_ - 5, sy - 2, px_ + 5, sy + 8], 200 if sgn < 0 else 300, 340 if sgn < 0 else 80, fill=f, width=1), gold)
    # high collar + bare, round head
    S.paint(lambda d, f: rect(d, CX + sxo - 6, sy - 1, CX + sxo + 6, sy + 1, f), armor_hi)
    hx, hy = head(S, spec, pose, skin, skin_sh)
    # space marine helmet (open face): dome, brow band, cheek guards, red visor lamp
    rx, ry = spec['head_rx'], spec['head_ry']
    dome = S.mask(lambda d, f: ell(d, hx, hy - 1, rx + 1.5, ry + 1.5, f)) & S.mask(lambda d, f: rect(d, 0, 0, W, hy - 2, f))
    S.part(dome, armor, armor_sh, armor_hi, rim=2)
    S.part(lambda d, f: (rect(d, hx - rx - 1, hy - 3, hx - rx + 1, hy + 4, f), rect(d, hx + rx - 1, hy - 3, hx + rx + 1, hy + 4, f)), armor, armor_sh, armor_hi)
    S.paint(lambda d, f: rect(d, hx - rx, hy - 3, hx + rx, hy - 2, f), gold)                 # brow band
    for sgn in (-1, 1):   # curved devil horns sweeping up and out of the helmet
        bx = hx + sgn * (rx - 1)
        S.part(lambda d, f: poly(d, [(bx - 2, hy - 4), (bx + 2, hy - 4), (bx + sgn * 5, hy - 10), (bx + sgn * 6, hy - 15), (bx + sgn * 3, hy - 11), (bx, hy - 7)], f), bone, (170, 150, 130), (255, 250, 235), rim=1)
    S.px(hx, hy - 6, (255, 70, 60)); S.px(hx - 1, hy - 5, (255, 70, 60)); S.px(hx + 1, hy - 5, (255, 70, 60))   # glowing brand
    # MAD face: eyes blazing wide, brows slammed down, mouth open in a battle roar
    ey = hy
    if pose.get('blink'):
        for k in (-4, -3, 3, 4):
            S.px(hx + k, ey, (30, 20, 20))
    else:
        for sgn in (-1, 1):
            S.px(hx + sgn * 3, ey, (250, 250, 250)); S.px(hx + sgn * 4, ey, (250, 250, 250))
            S.px(hx + sgn * 3, ey + 1, (250, 250, 250)); S.px(hx + sgn * 4, ey + 1, (250, 250, 250))
            S.px(hx + sgn * 3 + (-sgn if sgn else 0) * 0, ey, (200, 20, 30)); S.px(hx + sgn * 3, ey + 1, (200, 20, 30))   # red pupils
    for sgn in (-1, 1):   # thick black brows, inner end low = furious
        S.px(hx + sgn * 5, ey - 2, (14, 10, 16)); S.px(hx + sgn * 4, ey - 1, (14, 10, 16)); S.px(hx + sgn * 3, ey - 1, (14, 10, 16)); S.px(hx + sgn * 2, ey, (14, 10, 16))
        S.px(hx + sgn * 5, ey - 1, (14, 10, 16))
    S.px(hx - 1, hy + 3, skin_sh); S.px(hx, hy + 3, skin_sh)
    # roaring mouth: dark opening with teeth
    for k in range(-3, 4):
        S.px(hx + k, hy + 4, (250, 250, 250))
        S.px(hx + k, hy + 5, (60, 12, 20)); S.px(hx + k, hy + 6, (60, 12, 20))
    for k in range(-2, 3):
        S.px(hx + k, hy + 7, (60, 12, 20))
    S.px(hx - 3, hy + 6, (250, 250, 250)); S.px(hx + 3, hy + 6, (250, 250, 250))   # fangs
    S.px(hx, hy + 6, (200, 70, 80))   # tongue
    S.px(hx - 5, hy + 3, (226, 110, 110)); S.px(hx + 5, hy + 3, (226, 110, 110))   # flushed with rage
    if pose['flash']:
        aura(S, pose, spec, (255, 60, 50), (255, 230, 150))
    S.outline(OUT)
    global LAST_REG
    LAST_REG = S.reg.copy()
    return S.image()


# ------------------------------------------------------ hero: vmaschine --
# About one head smaller than jrxd (same canvas scale in game), slim female figure.
VMASCHINE = dict(
    name='vmaschine', head_y=23, head_rx=5, head_ry=6, sh_y=30, sh_w=5, waist_w=3, hip_y=43, hip_w=3,
    leg_w=3, arm_w=2, arm_len=10, shoe_w=4)

VM_HAIR, VM_HAIR_HI = (236, 206, 112), (255, 238, 170)
VM_NET = (255, 112, 104)          # neon orange / pink fishnet top
VM_SKIRT, VM_SKIRT_SH = (30, 26, 38), (12, 10, 18)


def draw_vmaschine(pose):
    spec = VMASCHINE
    S = Spr(W, H)
    S.tagmap = {VM_HAIR: 1, VM_NET: 2, VM_SKIRT: 3}
    skin, skin_sh = (246, 238, 234), (210, 196, 200)          # almost white
    black, black_hi = (18, 14, 22), (70, 62, 80)
    bob = round(pose['bob'])
    sxo = pose.get('sx', 0)
    hb = spec['hip_y'] + bob
    sy = spec['sh_y'] + bob
    # legs: bare thighs, knee-high orange / black striped socks, black boots
    legs(S, spec, pose, skin, skin_sh, black, black_hi)
    for m, hip_y, y1, x1, lift in leg_masks(S, spec, pose):
        knee = hip_y + int((y1 - hip_y) * 0.5)
        striped(S, m, knee, y1 - 2, (255, 128, 30), (16, 12, 18))
    for side, key in ((-1, 'foot_l'), (1, 'foot_r')):           # boot shafts
        fx, lift = pose[key]
        x1 = CX + side * spec['hip_w'] + fx
        bt = GROUND - lift
        S.part(lambda d, f, x1=x1, bt=bt: rect(d, x1 - 2, bt - 5, x1 + 1, bt - 3, f), black, (6, 4, 10), black_hi)
    # hourglass torso: shoulders, narrow waist, round hips
    wy = sy + 8
    def body(d, f):
        poly(d, [(CX + sxo - spec['sh_w'], sy), (CX + sxo + spec['sh_w'], sy), (CX + sxo + 3, wy), (CX + sxo + 6, hb), (CX + sxo - 6, hb), (CX + sxo - 3, wy)], f)
        ell(d, CX + sxo, sy + 1, spec['sh_w'], 2, f)
        ell(d, CX + sxo, hb - 1, 5, 2, f)
    tm = S.part(body, skin, skin_sh, light_of(skin, 0.1))
    # black bra
    for sgn in (-1, 1):
        S.part(lambda d, f, sgn=sgn: ell(d, CX + sxo + sgn * 2, sy + 3, 1.6, 1.6, f), black, (6, 4, 10), black_hi)
    S.paint(lambda d, f: rect(d, CX + sxo - 4, sy + 4, CX + sxo + 4, sy + 4, f), black)
    S.px(CX + sxo - 3, sy + 1, black); S.px(CX + sxo + 3, sy + 1, black); S.px(CX + sxo - 3, sy + 2, black); S.px(CX + sxo + 3, sy + 2, black)  # straps
    # neon fishnet top over everything from the shoulders to the waist (diagonal net)
    ys, xs = np.mgrid[0:H, 0:W]
    net = ((xs + ys) % 4 == 0) | ((xs - ys) % 4 == 0)
    bra = (S.img[:, :, 0] < 40) & (S.img[:, :, 3] > 0)
    S.paint(tm & net & (ys <= hb - 3) & ~bra, VM_NET)
    S.paint(lambda d, f: rect(d, CX + sxo - 4, hb - 3, CX + sxo + 4, hb - 3, f), VM_NET)     # hem
    # short flared black skirt with pleats
    S.part(lambda d, f: poly(d, [(CX + sxo - 6, hb - 2), (CX + sxo + 6, hb - 2), (CX + sxo + 8, hb + 3), (CX + sxo - 8, hb + 3)], f),
           VM_SKIRT, VM_SKIRT_SH, (64, 56, 78))
    for k in (-4, 0, 4):
        S.px(CX + sxo + k, hb + 1, VM_SKIRT_SH); S.px(CX + sxo + k, hb + 2, VM_SKIRT_SH)
    # slim bare arms, black nails
    def nails(S_, sxp, sh_y, elbow, hand, side):
        S_.px(int(round(hand[0])), int(round(hand[1])) + 2, (20, 10, 20))
    arms(S, spec, pose, skin, skin_sh, skin, skin_sh, sleeve_len=1.0, tattoo=nails)
    # net on the upper arms too
    for side in (-1, 1):
        sxp = CX + sxo + side * (spec['sh_w'] - 1)
        S.paint(lambda d, f, sxp=sxp: limb(d, sxp, sy + 2, sxp + side * 2, sy + 5, 2, f), VM_NET, clip=net)
    # head
    hx, hy = head(S, spec, pose, skin, skin_sh)
    # undercut: shaved, slightly darker sides; longer blond hair on top swept to one side with a fringe
    sides = mix(skin, VM_HAIR, 0.35)
    S.paint(lambda d, f: (rect(d, hx - 5, hy - 3, hx - 4, hy + 1, f), rect(d, hx + 4, hy - 3, hx + 5, hy + 1, f)), sides)
    S.part(lambda d, f: (ell(d, hx, hy - 4, 5, 3, f), rect(d, hx - 4, hy - 6, hx + 4, hy - 4, f)), VM_HAIR, shade_of(VM_HAIR, 0.25), VM_HAIR_HI)
    sweep_ = pose.get('lean', 0) // 2
    S.part(lambda d, f: poly(d, [(hx - 5, hy - 6), (hx + 1, hy - 9), (hx + 6 + sweep_, hy - 8), (hx + 6 + sweep_, hy - 4), (hx + 2, hy - 2), (hx - 3, hy - 3)], f),
           VM_HAIR, shade_of(VM_HAIR, 0.25), VM_HAIR_HI)
    for k in range(-2, 5):                                       # strand texture
        S.px(hx + k, hy - 7 + (k % 2), VM_HAIR_HI)
    S.px(hx + 4, hy - 2, VM_HAIR); S.px(hx + 5, hy - 2, VM_HAIR); S.px(hx + 5, hy - 1, shade_of(VM_HAIR, 0.25))   # fringe tip
    # face: dark lined eyes with lashes, small nose, dark lips
    ey = hy + 1
    if pose.get('blink'):
        for k in (-3, -2, 2, 3):
            S.px(hx + k, ey, (40, 20, 30))
    else:
        for sgn in (-1, 1):
            S.px(hx + sgn * 2, ey, (250, 250, 250)); S.px(hx + sgn * 3, ey, (60, 150, 200))
            S.px(hx + sgn * 2, ey - 1, (20, 10, 20)); S.px(hx + sgn * 3, ey - 1, (20, 10, 20)); S.px(hx + sgn * 4, ey - 2, (20, 10, 20))   # liner + lash
    S.px(hx, hy + 3, skin_sh)
    S.px(hx - 1, hy + 4, (200, 60, 100)); S.px(hx, hy + 4, (200, 60, 100))
    if pose['flash']:
        aura(S, pose, spec, (255, 110, 150), (255, 220, 160))
    S.outline(OUT)
    global LAST_REG
    LAST_REG = S.reg.copy()
    return S.image()


HEROES = {
    'estrag0n': (draw_estragon, dict(bob_amp=1, swing=3, lift=2, sway=0)),
    'jrxd': (draw_jrxd, dict(bob_amp=2, swing=3, lift=3, sway=1)),
    'donjimbo': (draw_donjimbo, dict(bob_amp=4, swing=4, lift=4, sway=0)),
    'voozaah': (draw_voozaah, dict(bob_amp=2, swing=2, lift=2, sway=2)),
    'vmaschine': (draw_vmaschine, dict(bob_amp=2, swing=3, lift=3, sway=2)),
}


TAGS = {   # base colour of every recolourable region per hero (hair, top/outfit, pants)
    'estrag0n': {'hair': (58, 38, 28), 'top': (58, 36, 64), 'pants': (26, 18, 36)},
    'jrxd': {'hair': (58, 38, 28), 'top': (34, 30, 46), 'pants': (44, 40, 58)},
    'donjimbo': {'hair': (176, 122, 90), 'top': (255, 190, 214), 'pants': (242, 240, 232)},
    'voozaah': {'hair': (232, 220, 196), 'top': (46, 18, 30), 'pants': (30, 12, 24)},
    'vmaschine': {'hair': VM_HAIR, 'top': VM_NET, 'pants': VM_SKIRT},
}
SPECS = {'estrag0n': ESTRAGON, 'jrxd': JRXD, 'donjimbo': DONJIMBO, 'voozaah': VOOZAAH, 'vmaschine': VMASCHINE}


def hero_frames(name, with_meta=False):
    fn, wk = HEROES[name]
    poses = []
    for i in range(4):
        poses.append(pose_idle(i, 4, 1))
    for i in range(6):
        poses.append(pose_walk(i, 6, **wk))
    for i in range(4):
        poses.append(pose_attack(i, 4))
    for i in range(6):
        poses.append(pose_walk_attack(i, 6, **wk))
    frames, regs, anchors = [], [], []
    for p in poses:
        global LAST_REG
        LAST_REG = None
        img = fn(p)
        frames.append(img)
        regs.append(LAST_REG)
        sp = SPECS[name]
        bob = round(p['bob'])
        hx = CX + p.get('sx', 0) + p.get('lean', 0) // 2
        anchors.append([hx, sp['head_y'] + bob + PAD, sp['head_rx'], sp['head_ry'], CX + p.get('sx', 0), sp['sh_y'] + bob + 6 + PAD])
    return (frames, regs, anchors) if with_meta else frames


LAST_REG = None
PAD = 12      # empty rows above every frame so tall head items fit


def build(out_dir, preview=None):
    import json
    os.makedirs(out_dir, exist_ok=True)
    allsheets = {}
    meta = {'tags': TAGS, 'anchors': {}}
    for name in HEROES:
        d = os.path.join(out_dir, name)
        os.makedirs(d, exist_ok=True)
        frames, regs, anchors = hero_frames(name, True)
        meta['anchors'][name] = anchors
        rows = []
        k = 0
        for anim, n in ANIMS:
            rows.append((frames[k:k + n], regs[k:k + n]))
            k += n
        FH = H + PAD
        sh = Image.new('RGBA', (W * COLS, FH * len(ANIMS)), (0, 0, 0, 0))
        mk = np.zeros((FH * len(ANIMS), W * COLS, 3), np.uint8)
        for r, (row, rrow) in enumerate(rows):
            for c, f in enumerate(row):
                sh.paste(f, (c * W, r * FH + PAD), f)
                reg = rrow[c]
                sub = mk[r * FH + PAD:r * FH + PAD + H, c * W:(c + 1) * W]
                for ch in range(3):
                    sub[:, :, ch] = np.where(reg == ch + 1, 255, 0)
        sh.save(os.path.join(d, 'sheet.png'))
        Image.fromarray(mk, 'RGB').save(os.path.join(d, 'mask.png'))
        pad0 = Image.new('RGBA', (W, FH), (0, 0, 0, 0)); pad0.paste(frames[0], (0, PAD), frames[0])
        pad0.save(os.path.join(d, 'idle.png'))
        allsheets[name] = sh
    with open(os.path.join(out_dir, 'dress_meta.json'), 'w') as fh:
        json.dump(meta, fh)
    return allsheets


if __name__ == '__main__':
    import sys
    out = sys.argv[1] if len(sys.argv) > 1 else '/tmp/heroes'
    s = build(out)
    # contact sheet for review (6x upscale, one hero per image)
    for name, sh in s.items():
        bg = Image.new('RGBA', sh.size, (58, 20, 40, 255))
        bg.paste(sh, (0, 0), sh)
        upscale(bg, 4).save(f'/tmp/preview/{name}.png')
    print('done')
