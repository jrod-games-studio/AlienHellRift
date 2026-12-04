"""Dark alien / bionic menu background (1200x800), same palette as the hell floor but much calmer."""
import numpy as np
from PIL import Image, ImageDraw
from gear import noise


def menu_bg(w=600, h=400):
    n = noise(h, w, 50, 21) * 0.5 + noise(h, w, 18, 22) * 0.3 + noise(h, w, 6, 23) * 0.2
    base = np.zeros((h, w, 3))
    c0, c1 = np.array([14, 5, 12]), np.array([34, 12, 26])
    base[:] = c0 + (c1 - c0) * n[:, :, None]
    # organic ribs: curved bands
    yy, xx = np.mgrid[0:h, 0:w]
    rib = np.sin((yy * 0.09) + np.sin(xx * 0.017) * 3.2 + noise(h, w, 40, 24) * 4.0)
    base += np.clip(rib, 0, 1)[:, :, None] * np.array([10, 3, 7])
    # veins
    v = noise(h, w, 36, 25) * 0.7 + noise(h, w, 12, 26) * 0.3
    vein = np.clip(1 - np.abs(v - 0.5) * 22, 0, 1) ** 2
    base += vein[:, :, None] * np.array([52, 14, 24])
    img = Image.fromarray(np.clip(base, 0, 255).astype(np.uint8), 'RGB').convert('RGBA')
    d = ImageDraw.Draw(img)
    rng = np.random.RandomState(5)
    # bionic circuit traces: right-angle lines with solder nodes, dim magenta/teal
    for i in range(46):
        x, y = int(rng.randint(0, w)), int(rng.randint(0, h))
        col = (60, 24, 52, 255) if rng.rand() < 0.7 else (22, 56, 62, 255)
        node = (110, 44, 80, 255) if col[0] > 40 else (44, 120, 120, 255)
        for seg in range(rng.randint(2, 5)):
            L = int(rng.randint(10, 46))
            if rng.rand() < 0.5:
                x2, y2 = x + L * (1 if rng.rand() < 0.5 else -1), y
            else:
                x2, y2 = x, y + L * (1 if rng.rand() < 0.5 else -1)
            d.line([x, y, x2, y2], fill=col, width=1)
            x, y = x2, y2
        d.rectangle([x - 1, y - 1, x + 1, y + 1], fill=node)
    # cell/hex-ish pods
    for i in range(14):
        x, y, r = int(rng.randint(0, w)), int(rng.randint(0, h)), int(rng.randint(6, 16))
        d.ellipse([x - r, y - r, x + r, y + r], outline=(46, 18, 40, 255))
        d.ellipse([x - r // 3, y - r // 3, x + r // 3, y + r // 3], fill=(70, 26, 54, 255))
    a = np.array(img).astype(float)
    vig = 1 - 0.55 * (((xx - w / 2) / (w / 2)) ** 2 + ((yy - h / 2) / (h / 2)) ** 2) ** 1.1
    a[:, :, :3] *= np.clip(vig, 0.3, 1)[:, :, None]
    a[:, :, :3] = (a[:, :, :3] // 3) * 3
    return Image.fromarray(np.clip(a, 0, 255).astype(np.uint8), 'RGBA').convert('RGB').resize((w * 2, h * 2), Image.NEAREST)


def build(root):
    import os
    p = os.path.join(root, 'UI', 'menu_bg.png')
    menu_bg().save(p)
