"""App icon in every size + the Play Store feature graphic.

    python3 tools/art/store_assets.py          # run from the project root (needs Pillow + numpy)

Writes
  store/icon/icon.svg                       vector version of the pixel-art icon (one rect per pixel run)
  store/icon/icon_512.png                   Play Store listing icon (512x512, full square, 32-bit)
  store/icon/icon_1024.png, icon_256.png    extra sizes (web, social media)
  Assets/Icon/launcher_192.png              Android launcher icon (export preset: main 192x192)
  Assets/Icon/adaptive_foreground_432.png   adaptive icon layers (export preset)
  Assets/Icon/adaptive_background_432.png
  Assets/Icon/adaptive_monochrome_432.png
  store/feature_graphic_1024x500.png        Play Store feature graphic (24-bit, no alpha)
"""
import os
import sys
import numpy as np
from PIL import Image, ImageDraw, ImageFont

here = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, here)
import ui
from px import upscale

ROOT = os.path.abspath(os.path.join(here, '..', '..'))
BG = (22, 8, 24)          # dark hell purple behind the portal


def icon32():
    """the 32x32 pixel-art icon (same drawing as res://icon.png)"""
    return ui.icon(32)


def icon_svg(img, path):
    a = np.array(img)
    h, w = a.shape[:2]
    rects = []
    for y in range(h):
        x = 0
        while x < w:
            if a[y, x, 3] == 0:
                x += 1
                continue
            col = tuple(a[y, x, :3])
            x0 = x
            while x < w and a[y, x, 3] > 0 and tuple(a[y, x, :3]) == col:
                x += 1
            rects.append(f'<rect x="{x0}" y="{y}" width="{x - x0}" height="1" fill="#{col[0]:02x}{col[1]:02x}{col[2]:02x}"/>')
    svg = (f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {w} {h}" width="512" height="512" '
           f'shape-rendering="crispEdges">\n<title>AlienHellRift</title>\n'
           f'<rect width="{w}" height="{h}" fill="#{BG[0]:02x}{BG[1]:02x}{BG[2]:02x}"/>\n' + '\n'.join(rects) + '\n</svg>\n')
    with open(path, 'w') as f:
        f.write(svg)


def on_bg(img32, size, art_px, bg=BG, alpha=True):
    """icon art scaled with nearest neighbour to art_px, centred on a square of `size`"""
    art = img32.resize((art_px, art_px), Image.NEAREST)
    out = Image.new('RGBA', (size, size), (*bg, 255) if bg else (0, 0, 0, 0))
    o = (size - art_px) // 2
    out.paste(art, (o, o), art)
    return out if alpha else out.convert('RGB')


def save(img, *p):
    path = os.path.join(ROOT, *p)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    img.save(path)
    print('  ', os.path.relpath(path, ROOT), img.size)


def icons():
    i32 = icon32()
    os.makedirs(os.path.join(ROOT, 'store', 'icon'), exist_ok=True)
    icon_svg(i32, os.path.join(ROOT, 'store', 'icon', 'icon.svg'))
    print('   store/icon/icon.svg')
    save(on_bg(i32, 512, 512), 'store', 'icon', 'icon_512.png')         # Play Store: full square, Google rounds it
    save(on_bg(i32, 1024, 1024), 'store', 'icon', 'icon_1024.png')
    save(on_bg(i32, 256, 256), 'store', 'icon', 'icon_256.png')
    save(on_bg(i32, 192, 192), 'Assets', 'Icon', 'launcher_192.png')
    # adaptive icons: 108dp canvas, the inner 66dp are always visible -> art 256 of 432
    save(on_bg(i32, 432, 256, bg=None), 'Assets', 'Icon', 'adaptive_foreground_432.png')
    save(Image.new('RGBA', (432, 432), (*BG, 255)), 'Assets', 'Icon', 'adaptive_background_432.png')
    a = np.array(on_bg(i32, 432, 256, bg=None))
    mono = np.zeros_like(a)
    mono[..., :3] = 255
    mono[..., 3] = a[..., 3]
    save(Image.fromarray(mono, 'RGBA'), 'Assets', 'Icon', 'adaptive_monochrome_432.png')


def pixel_text(draw, xy, text, font, fill, outline, ow):
    x, y = xy
    for dx in range(-ow, ow + 1):
        for dy in range(-ow, ow + 1):
            if dx * dx + dy * dy <= ow * ow:
                draw.text((x + dx, y + dy), text, font=font, fill=outline)
    draw.text((x, y), text, font=font, fill=fill)


def feature_graphic():
    W, H = 1024, 500
    bg = Image.open(os.path.join(ROOT, 'Assets', 'UI', 'menu_bg.png')).convert('RGB')
    s = max(W / bg.width, H / bg.height)
    bg = bg.resize((int(bg.width * s) + 1, int(bg.height * s) + 1), Image.NEAREST)
    bg = bg.crop(((bg.width - W) // 2, (bg.height - H) // 2, (bg.width - W) // 2 + W, (bg.height - H) // 2 + H))
    img = bg.copy()
    # warm rift glow behind the heroes
    yy, xx = np.mgrid[0:H, 0:W]
    glow = np.exp(-(((xx - W / 2) / 420.0) ** 2 + ((yy - 360) / 170.0) ** 2))
    arr = np.array(img).astype(float)
    arr = arr * (1 - glow[..., None] * 0.55) + np.array([255, 70, 40]) * glow[..., None] * 0.55
    img = Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), 'RGB')
    # a few aliens in the back
    for k, (ex, ey, sc) in enumerate(((60, 250, 4), (930, 240, 4), (170, 330, 3), (840, 330, 3))):
        p = os.path.join(ROOT, 'Assets', 'Enemies', f'alien{[3, 5, 1, 7][k]}.png')
        if os.path.exists(p):
            e = Image.open(p).convert('RGBA')
            e = e.resize((e.width * sc // 2, e.height * sc // 2), Image.NEAREST)
            img.paste(e, (ex - e.width // 2, ey - e.height // 2), e)
    # the five heroes (idle frame 0), the same size they have in the game
    order = ['voozaah', 'donjimbo', 'estrag0n', 'jrxd', 'vmaschine']
    scales = {'voozaah': 2.45, 'donjimbo': 2.6, 'estrag0n': 2.0, 'jrxd': 2.0, 'vmaschine': 2.0}
    xs = [250, 380, 512, 644, 774]
    for name, x in zip(order, xs):
        fr = Image.open(os.path.join(ROOT, 'Assets', 'Heroes', name, 'idle.png')).convert('RGBA')
        k = scales[name] * 1.7
        fr = fr.resize((int(fr.width * k), int(fr.height * k)), Image.NEAREST)
        img.paste(fr, (x - fr.width // 2, 480 - fr.height), fr)
    d = ImageDraw.Draw(img)
    font = ImageFont.truetype(os.path.join(ROOT, 'Assets', 'Fonts', 'PixelCustom', 'pixel_clean_zero.ttf'), 104)
    title = 'ALIENHELLRIFT'
    tw = d.textlength(title, font=font)
    pixel_text(d, ((W - tw) / 2, 28), title, font, (255, 76, 52), (40, 0, 12), 7)
    sub = ImageFont.truetype(os.path.join(ROOT, 'Assets', 'Fonts', 'PixelCustom', 'pixel_clean_zero.ttf'), 34)
    st = 'Survive the waves. Escape the Rift.'
    sw = d.textlength(st, font=sub)
    pixel_text(d, ((W - sw) / 2, 150), st, sub, (255, 226, 180), (30, 0, 12), 3)
    save(img, 'store', 'feature_graphic_1024x500.png')


if __name__ == '__main__':
    icons()
    feature_graphic()
