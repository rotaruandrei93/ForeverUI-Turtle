"""Shapes of the settings window (src/Kit.lua), drawn here: white, colored by the addon. art/ui/*.tga"""
import math, os
from PIL import Image, ImageDraw
import art

K = 8


def shape(w, h, draw):
    im = Image.new("L", (w * K, h * K), 0)
    draw(ImageDraw.Draw(im))
    im = im.resize((w, h), Image.LANCZOS)
    out = Image.new("RGBA", (w, h), (255, 255, 255, 0))
    out.putalpha(im)
    return out


def line(d, points, width):
    p = [(x * K, y * K) for x, y in points]
    d.line(p, fill=255, width=int(width * K), joint="curve")
    r = width * K / 2
    for x, y in (p[0], p[-1]):
        d.ellipse((x - r, y - r, x + r, y + r), fill=255)


def field(w, h, alpha):
    im = Image.new("RGBA", (w, h))
    im.putdata([(255, 255, 255, int(255 * max(0, min(1, alpha((x + .5) / w, (y + .5) / h))))) for y in range(h) for x in range(w)])
    return im


def reset(d):
    d.arc((7 * K, 7 * K, 25 * K, 25 * K), 200, 130, fill=255, width=3 * K)
    d.polygon([(x * K, y * K) for x, y in ((3, 13), (13, 13), (8, 5))], fill=255)


def search(d):
    d.ellipse((6 * K, 6 * K, 20 * K, 20 * K), outline=255, width=int(2.6 * K))
    line(d, ((19, 19), (26, 26)), 3)


def knob():
    im = shape(32, 32, lambda d: d.ellipse((2 * K, 2 * K, 30 * K, 30 * K), fill=255))
    a = im.getchannel("A")
    shade = Image.new("L", (32, 32))
    shade.putdata([255 - y * 2 for y in range(32) for _ in range(32)])
    im = Image.merge("RGB", (shade,) * 3).convert("RGBA")
    im.putalpha(a)
    return im


def make(dst):
    os.makedirs(dst, exist_ok=True)
    files = {
        "pill": shape(64, 32, lambda d: d.rounded_rectangle((0, 0, 64 * K - 1, 32 * K - 1), 16 * K, fill=255)),
        "knob": knob(),
        "disc": shape(64, 64, lambda d: d.ellipse((K, K, 63 * K, 63 * K), fill=255)),
        "chevron": shape(32, 32, lambda d: line(d, ((9, 13), (16, 20), (23, 13)), 3)),
        "check": shape(32, 32, lambda d: line(d, ((7, 17), (13, 23), (25, 9)), 4)),
        "close": shape(32, 32, lambda d: (line(d, ((10, 10), (22, 22)), 3), line(d, ((22, 10), (10, 22)), 3))),
        "reset": shape(32, 32, reset),
        "search": shape(32, 32, search),
        "pointer": shape(32, 32, lambda d: d.polygon([(x * K, y * K) for x, y in
                         ((3, 2), (3, 24), (9, 19), (13, 28), (17, 26), (13, 17), (21, 17))], fill=255)),
        "glow": field(64, 64, lambda x, y: (1 - min(1, 2 * math.hypot(x - .5, y - .5))) ** 1.6),
        "right": field(64, 8, lambda x, y: x),
        "up": field(8, 64, lambda x, y: 1 - y),
    }
    for name, im in files.items():
        art.tga(im, os.path.join(dst, name + ".tga"))
    return {os.path.normpath(os.path.join(dst, n + ".tga")) for n in files}
