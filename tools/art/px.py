"""Tiny pixel-art toolkit used by the AlienHellRift asset generators.

Everything is drawn at 1x on a small canvas with PIL's un-antialiased drawing
primitives, then shaded with a 1px bevel (light top-left, shadow bottom-right)
and wrapped in a dark outline - that keeps every sprite in one consistent style.
"""
import numpy as np
from PIL import Image, ImageDraw


def hexc(h):
    h = h.lstrip('#')
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


def mix(a, b, t):
    return tuple(int(round(a[i] * (1 - t) + b[i] * t)) for i in range(3))


def shade_of(c, amt=0.35):
    return mix(c, (10, 5, 30), amt)


def light_of(c, amt=0.30):
    return mix(c, (255, 250, 235), amt)


def shift(m, dx, dy):
    """Shift a boolean mask by (dx, dy) filling with False."""
    out = np.zeros_like(m)
    h, w = m.shape
    xs0, xs1 = max(0, dx), min(w, w + dx)
    ys0, ys1 = max(0, dy), min(h, h + dy)
    out[ys0:ys1, xs0:xs1] = m[ys0 - dy:ys1 - dy, xs0 - dx:xs1 - dx]
    return out


class Spr:
    def __init__(self, w=64, h=64):
        self.w, self.h = w, h
        self.img = np.zeros((h, w, 4), np.uint8)
        self.reg = np.zeros((h, w), np.uint8)    # recolour regions: 1 hair, 2 top, 3 pants (see tagmap)
        self.tagmap = {}                          # base colour -> region id

    # -- masks -------------------------------------------------------------
    def mask(self, fn):
        im = Image.new('L', (self.w, self.h), 0)
        d = ImageDraw.Draw(im)
        fn(d, 255)
        return np.array(im) > 127

    def fill(self, m, color):
        self.img[m] = (*color, 255)
        self.reg[m] = 0

    # -- shaded part -------------------------------------------------------
    def part(self, fn, base, shade=None, hi=None, rim=1, clip=None):
        m = self.mask(fn) if callable(fn) else fn
        if clip is not None:
            m = m & clip
        shade = shade or shade_of(base)
        hi = hi or light_of(base)
        self.fill(m, base)
        if shade is not False:
            s = m & ~shift(m, -rim, -rim)       # bottom-right rim
            self.fill(s, shade)
        if hi is not False:
            hmask = m & ~shift(m, rim, rim) & ~(m & ~shift(m, -rim, -rim))
            self.fill(hmask, hi)
        r = self.tagmap.get(tuple(base))
        if r:
            self.reg[m] = r
        return m

    def paint(self, fn, color, clip=None):
        """Flat paint (no bevel)."""
        m = self.mask(fn) if callable(fn) else fn
        if clip is not None:
            m = m & clip
        self.fill(m, color)
        r = self.tagmap.get(tuple(color))
        if r:
            self.reg[m] = r
        return m

    def px(self, x, y, color):
        if 0 <= x < self.w and 0 <= y < self.h:
            self.img[int(y), int(x)] = (*color, 255)
            self.reg[int(y), int(x)] = 0

    def alpha(self):
        return self.img[:, :, 3] > 0

    def outline(self, color=(14, 6, 24), diag=False):
        a = self.alpha()
        ring = (shift(a, 1, 0) | shift(a, -1, 0) | shift(a, 0, 1) | shift(a, 0, -1))
        if diag:
            ring |= shift(a, 1, 1) | shift(a, -1, -1) | shift(a, 1, -1) | shift(a, -1, 1)
        ring &= ~a
        self.fill(ring, color)

    def image(self):
        return Image.fromarray(self.img, 'RGBA')


# -- little drawing helpers (operate on an ImageDraw) -----------------------
def ell(d, cx, cy, rx, ry, fill=255):
    d.ellipse([cx - rx, cy - ry, cx + rx, cy + ry], fill=fill)


def rect(d, x0, y0, x1, y1, fill=255):
    d.rectangle([x0, y0, x1, y1], fill=fill)


def limb(d, x0, y0, x1, y1, w, fill=255):
    d.line([(x0, y0), (x1, y1)], fill=fill, width=w)
    r = w / 2.0
    if w >= 3:
        d.ellipse([x0 - r + 0.5, y0 - r + 0.5, x0 + r - 0.5, y0 + r - 0.5], fill=fill)
        d.ellipse([x1 - r + 0.5, y1 - r + 0.5, x1 + r - 0.5, y1 + r - 0.5], fill=fill)


def poly(d, pts, fill=255):
    d.polygon(pts, fill=fill)


def upscale(img, k):
    return img.resize((img.width * k, img.height * k), Image.NEAREST)


def sheet(frames, cols, bg=None):
    w, h = frames[0].size
    rows = (len(frames) + cols - 1) // cols
    out = Image.new('RGBA', (w * cols, h * rows), bg or (0, 0, 0, 0))
    for i, f in enumerate(frames):
        out.paste(f, ((i % cols) * w, (i // cols) * h), f)
    return out
