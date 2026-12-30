"""Forever art on the layout of the 1.12 client's own files, for the frames ShaguTweaks works on.

Each file made here takes the place of one client texture (src/Skin.lua): same proportions, same
openings, so the client's and ShaguTweaks' sizes, crops and texture coordinates stay right. The
numbers are pixels of the client's file; everything is drawn twice as large.
"""
import glob, os, re
from PIL import Image, ImageChops, ImageDraw, ImageFilter
import art

Z = 2


class Atlas:
    def __init__(self, src, out):
        self.src, self.entries, self.sheets = src, {}, {}
        for f in sorted(glob.glob(os.path.join(out, "UIAtlas_0*.lua"))):
            t = open(f, encoding="utf-8").read()
            s = {int(a): b.replace("\\\\", "/") for a, b in
                 re.findall(r'\[(\d+)\] = "Interface\\\\AddOns\\\\ForeverUI\\\\art\\\\([^"]+)"', t)}
            for n, v in re.findall(r'\["([^"]+)"\] = \{([^}"]*)\}', t):
                v = [float(x) for x in v.split(",") if x.strip()]
                if len(v) >= 7 and int(v[0]) in s:
                    self.entries[n] = (s[int(v[0])], *v[1:7])

    def file(self, path):
        if path not in self.sheets:
            d = os.path.dirname(os.path.join(self.src, path))
            name = os.path.basename(path).lower() + ".blp"
            self.sheets[path] = art.load(os.path.join(d, next(x for x in os.listdir(d) if x.lower() == name)))
        return self.sheets[path]

    def __call__(self, name):
        path, u1, u2, v1, v2 = self.entries[name][:5]
        im = self.file(path)
        w, h = im.size
        return im.crop((round(u1 * w), round(v1 * h), round(u2 * w), round(v2 * h)))


def canvas(w, h):
    return Image.new("RGBA", (w * Z, h * Z), (0, 0, 0, 0))


def put(im, piece, x, y, w, h):
    """piece on im, in the client file's pixels"""
    x1, y1, x2, y2 = (round(v * Z) for v in (x, y, x + w, y + h))
    if x2 <= x1 or y2 <= y1:
        return
    # Pillow has no premultiplied resize: without it dark or light fringes appear
    piece = piece.convert("RGBa").resize((x2 - x1, y2 - y1), Image.LANCZOS).convert("RGBA")
    layer = Image.new("RGBA", im.size, (0, 0, 0, 0))
    layer.paste(piece, (x1, y1))
    im.alpha_composite(layer)


def warp(im, piece, xs, ys):
    """xs, ys: pairs (pixel of the piece, pixel of the client's file); what lies between is stretched"""
    for (a, x1), (b, x2) in zip(xs, xs[1:]):
        for (c, y1), (d, y2) in zip(ys, ys[1:]):
            if b > a and d > c:
                put(im, piece.crop((a, c, b, d)), x1, y1, x2 - x1, y2 - y1)


def clear(im, x1, y1, x2, y2):
    im.paste((0, 0, 0, 0), tuple(round(v * Z) for v in (x1, y1, x2, y2)))


def disc(im, cx, cy, r):
    """makes a round hole"""
    size = [s * 4 for s in im.size]
    mask = Image.new("L", size, 255)
    k = Z * 4
    ImageDraw.Draw(mask).ellipse([(cx - r) * k, (cy - r) * k, (cx + r) * k, (cy + r) * k], fill=0)
    im.putalpha(ImageChops.multiply(im.getchannel("A"), mask.resize(im.size, Image.LANCZOS)))


def nine(im, piece, x, y, w, h, edge, size):
    """a frame of any size: corners of `edge` pixels of the piece, drawn `size` large"""
    p, q = piece.size
    warp(im, piece, [(0, x), (edge, x + size), (p - edge, x + w - size), (p, x + w)],
         [(0, y), (edge, y + size), (q - edge, y + h - size), (q, y + h)])


def gray(im):
    """the shading alone, light: takes any color well"""
    a = im.getchannel("A")
    v = im.convert("RGB").convert("HSV").getchannel("V")
    top = sorted(p for p, q in zip(v.tobytes(), a.tobytes()) if q > 200)
    top = top[len(top) * 9 // 10]
    v = v.point(lambda p: int(min(255, 90 + 165 * p / top)))
    return Image.merge("RGBA", (v, v, v, a))


# --------------------------------------------------------------------------- unit frames

def big_frame(A, dragon=None, rows=((24, 41), (42.5, 52.5), (54, 63.5))):
    """player and target: rows are the openings for name, health and power"""
    im = canvas(256, 128)
    box, ring = A("ui-hud-unitframe-target-portraiton"), A("ui-hud-unitframe-target-portraiton")
    lines = ((9, 12), (26, 29), (42, 45), (53, 57))
    if len(rows) == 2:
        lines = (lines[0], lines[2], lines[3])
    xs = [(0, 26.5), (5, 31), (125, 148), (133, 153)]
    ys = [(lines[0][0] - 2, rows[0][0] - 5)]
    for i, (top, bottom) in enumerate(rows):
        ys += [(lines[i][1], top), (lines[i + 1][0], bottom)]
    ys.append((lines[-1][1] + 1, rows[-1][1] + 4))
    warp(im, box.crop((0, 0, 133, 68)), xs, ys)
    for top, bottom in rows:
        clear(im, 31, top, 150, bottom)
    # ring: opening 27 wide around 181, 45
    k = 27 / 25.6
    x, y = 181 - 159 * k, 45 - 33.5 * k
    ringed = ring.copy()
    ringed.paste((0, 0, 0, 0), (0, 0, 126, 68))
    round_ring = canvas(256, 128)
    put(round_ring, ringed, x, y, 194 * k, 68 * k)
    disc(im, 181, 45, 30)
    im.alpha_composite(round_ring)
    disc(im, 181, 45, 26.6)
    if dragon:
        name, dx, dy = dragon
        d = A(name)
        put(im, d, 181 + dx * k, 45 + dy * k, d.width * k, d.height * k)
    put(im, A("ui-hud-unitframe-smallcircle"), 203.5 - 16, 65.5 - 16, 32, 32)
    return im


def small_frame(A, ring, right, rows, r):
    """pet, target of target and party: a ring on the left and two bars, without the name's row"""
    im = canvas(128, 64)
    piece = A("ui-hud-unitframe-party-portraiton")
    (a, b), (c, d) = rows
    left = ring[0] + r + 6
    warp(im, piece, [(42, left - 2), (46, left + 1), (114, right), (119, right + 4)],
         [(15, a - 4), (19, a), (28, b), (31, c), (36, d), (44, d + 6)])
    clear(im, left - 2, a, right, b)
    clear(im, left - 2, c, right, d)
    k = r / 16.6
    round_ring = canvas(128, 64)
    put(round_ring, piece.crop((0, 0, 45, 49)), ring[0] - 22.6 * k, ring[1] - 22.8 * k, 45 * k, 49 * k)
    outer = Image.new("RGBA", im.size, (0, 0, 0, 255))
    disc(outer, ring[0], ring[1], r + 4.6)
    round_ring.putalpha(ImageChops.multiply(round_ring.getchannel("A"), ImageChops.invert(outer.getchannel("A"))))
    disc(im, ring[0], ring[1], r + 3)
    im.alpha_composite(round_ring)
    disc(im, ring[0], ring[1], r - 0.4)
    return im


def bronze(size, top, bottom):
    """from light to dark, downwards"""
    line = Image.new("RGBA", (1, 256))
    for y in range(256):
        line.putpixel((0, y), (*(round(a + (b - a) * y / 255) for a, b in zip(top, bottom)), 255))
    return line.resize(size)


def modern(w, h, ring, r, corner, bars, strip=None, circle=None, edge=3, dragon=None, start=None):
    """the other look of WoW Forever, drawn after its sheet hud/uiunitframe: a thin rim around bars side
    by side with a ring that may have one square corner (-1 left, 1 right, at the bottom).
    bars: x1, x2, and the rows (top, bottom); strip: rows of the shade behind the name"""
    K = 8
    big = lambda: Image.new("L", (w * K, h * K), 0)
    im = Image.new("RGBA", (w * K, h * K), (0, 0, 0, 0))
    at = lambda *v: [round(x * K) for x in v]
    cx, cy = ring
    x1, x2, rows = bars

    def shape(radius):
        m = big()
        d = ImageDraw.Draw(m)
        d.ellipse(at(cx - radius, cy - radius, cx + radius, cy + radius), fill=255)
        if corner:
            d.rectangle(at(min(cx, cx + corner * radius), cy, max(cx, cx + corner * radius), cy + radius), fill=255)
        return m

    def ink(mask, color):
        layer = color if isinstance(color, Image.Image) else Image.new("RGBA", im.size, color)
        a = ImageChops.multiply(layer.getchannel("A"), mask)
        layer = layer.copy()
        layer.putalpha(a)
        im.alpha_composite(layer)

    def frame(top, bottom, grow):
        m = big()
        ImageDraw.Draw(m).rounded_rectangle(at(x1 - grow, top - grow, x2 + grow, bottom + grow), radius=(1.5 + grow) * K, fill=255)
        return m

    # soft shadow of everything
    top, bottom = rows[0][0], rows[-1][1]
    under = ImageChops.lighter(frame(top, bottom, 2.4), shape(r + 1))
    ink(under.filter(ImageFilter.GaussianBlur(1.6 * K)).point(lambda v: v * 6 // 10), (0, 0, 0, 255))
    if strip:
        m = big()
        ImageDraw.Draw(m).rounded_rectangle(at(x1 - 1, strip[0], x2 + 1, strip[1] + 3), radius=2 * K, fill=255)
        ImageDraw.Draw(m).rectangle(at(0, strip[1], w, h), fill=0)
        ink(m, (0, 0, 0, 95))
    # the rim: dark, light, dark
    ink(frame(top, bottom, 2.1), (5, 4, 4, 235))
    ink(frame(top, bottom, 1.5), bronze(im.size, (176, 170, 156), (138, 131, 120)))
    ink(frame(top, bottom, 0.5), (5, 4, 4, 255))
    for (_, a), (b, _) in zip(rows, rows[1:]):
        m = big()
        ImageDraw.Draw(m).rectangle(at(x1, (a + b) / 2 - 0.5, x2, (a + b) / 2 + 0.5), fill=255)
        ink(m, (128, 122, 111, 255))
    hole = big()
    for i, (a, b) in enumerate(rows):
        ImageDraw.Draw(hole).rounded_rectangle(at(start or x1, a, x2, b), radius=(0 if start else 1.2) * K, fill=255)
    im.putalpha(ImageChops.multiply(im.getchannel("A"), ImageChops.invert(hole)))
    # the ring; the portrait is round, a square corner behind it is dark
    ink(shape(r + 0.7), (12, 8, 5, 235))
    ink(shape(r), bronze(im.size, (206, 142, 70), (112, 70, 32)))
    ink(shape(r - edge + 0.5), (12, 8, 5, 255))
    inner = big()
    ImageDraw.Draw(inner).ellipse(at(cx - r + edge, cy - r + edge, cx + r - edge, cy + r - edge), fill=255)
    im.putalpha(ImageChops.multiply(im.getchannel("A"), ImageChops.invert(inner)))
    if dragon:
        k = 27 / 25.6
        d = dragon[0]
        d = d.convert("RGBa").resize(tuple(at(d.width * k, d.height * k)), Image.LANCZOS).convert("RGBA")
        im.alpha_composite(d, tuple(at(cx + dragon[1] * k, cy + dragon[2] * k)))
    if circle:
        ox, oy, o = circle
        for radius, color in ((o + 0.7, (12, 8, 5, 235)), (o, (164, 102, 58, 255)), (o - 1.6, (24, 20, 18, 255))):
            m = big()
            ImageDraw.Draw(m).ellipse(at(ox - radius, oy - radius, ox + radius, oy + radius), fill=255)
            ink(m, color)
    return im.convert("RGBa").resize((w * Z, h * Z), Image.LANCZOS).convert("RGBA")


# --------------------------------------------------------------------------- action bar

SLOT = 42        # from one button to the next


def slot(im, A, x, y, name="ui-hud-actionbar-iconframe-c60-2x"):
    """x, y: corner of the 36 pixel button"""
    put(im, A("ui-hud-actionbar-iconframe-slot-c60-2x"), x - 0.5, y - 0.5, 37, 37)
    put(im, A(name), x - 3.5, y - 3.2, 44, 43)


def bar(A, keyring):
    """the bar's 1024 by 43 pixels"""
    im = canvas(1024, 43)
    frame = A("ui-hud-actionbar-frame").crop((4, 5, 106, 107))
    dark = Image.new("RGBA", (8, 8), (14, 10, 7, 255))
    put(im, dark, 2, 2, 1020, 41)
    key = 14 if keyring else 0
    parts = [(0, 512), (512, 772 - (8 if keyring else 0)), (772 - (8 if keyring else 0), 808), (806, 1024)]
    for a, b in parts:
        nine(im, frame, a, 0, b - a, 46, 24, 9)
    for i in range(12):
        slot(im, A, 8 + SLOT * i, 3)
    for i in range(5):
        slot(im, A, 813.5 + SLOT * i, 3, "ui-hud-actionbar-iconframe-bags-c60-2x")
    # the gauge of the connection shines through three openings
    x = 775 if keyring else 783
    for y1, y2 in ((4, 15), (18, 28), (31, 41)):
        clear(im, x, y1, x + 7, y2)
    return im


def bar_file(A, keyring):
    """the client keeps the bar as four strips of 256, from the last to the first, under the
    openings of the experience bar"""
    whole, xp = bar(A, keyring), xp_frame(A, 10)
    n = 2 if keyring else 4
    im = canvas(256, 64 * n)
    for i in range(n):
        strip = 3 - i
        im.paste(whole.crop((strip * 256 * Z, 0, (strip + 1) * 256 * Z, 43 * Z)), (0, (i * 64 + 21) * Z))
        im.paste(xp.crop((strip * 256 * Z, 0, (strip + 1) * 256 * Z, 10 * Z)), (0, (i * 64 + 11) * Z))
    return im


def xp_frame(A, h):
    im = canvas(1024, h)
    frame = A("ui-hud-experiencebar-frame-camelot")
    line = Image.new("RGBA", (8, 8), (128, 122, 112, 235))
    warp(im, frame, [(0, 0), (8, 8), (1012, 1016), (1020, 1024)], [(0, 0), (4, 2.6), (9, h - 2.6), (13, h)])
    for i in range(1, 20):
        put(im, line, 1024 * i / 20 - 0.5, 2, 1, h - 4)
    return im


def rep_file(A):
    whole = xp_frame(A, 11)
    im = canvas(256, 64)
    for i in range(4):
        im.paste(whole.crop((i * 256 * Z, 0, (i + 1) * 256 * Z, 11 * Z)), (0, i * 11 * Z))
    return im


def max_level(A):
    """the ledge in place of the bars at the highest level: a plain rail"""
    whole = canvas(1024, 8)
    frame = A("ui-hud-experiencebar-frame-camelot")
    put(whole, Image.new("RGBA", (8, 8), (14, 10, 7, 255)), 1, 2, 1022, 6)
    warp(whole, frame, [(0, 0), (8, 8), (1012, 1016), (1020, 1024)], [(0, 1), (4, 3), (9, 6), (13, 8)])
    im = canvas(256, 32)
    for i in range(4):
        im.paste(whole.crop((i * 256 * Z, 0, (i + 1) * 256 * Z, 7 * Z)), (0, i * 8 * Z))
    return im


def button_border(A):
    """on a button of 36 the client draws this file 66 wide"""
    im = canvas(64, 64)
    k = 64 / 66
    put(im, A("ui-hud-actionbar-iconframe-c60-2x"), 32 - 22 * k + 0.5, 32 - 21.5 * k + 0.5, 44 * k, 43 * k)
    return im


def free_border(A):
    """a button of a bar without ground: a thin frame of its own, a little space to the next one"""
    im = canvas(64, 64)
    k = 64 / 66
    rim = A("ui-hud-actionbar-iconframe-c60-2x").convert("RGBA")
    grey = Image.merge("RGBA", (*[rim.convert("L")] * 3, rim.getchannel("A")))
    put(im, Image.blend(rim, grey, 0.45), 32 - 19.5 * k + 0.5, 32 - 19.2 * k + 0.5, 39 * k, 38.4 * k)
    return im


def slot_ground(A):
    """an empty slot of such a bar: clear, a breath darker than the world behind it"""
    im = canvas(32, 32)
    n = im.size[0]
    c = n * 0.13
    ImageDraw.Draw(im).polygon([(c, 1), (n - c, 1), (n - 2, c), (n - 2, n - c), (n - c, n - 2), (c, n - 2), (1, n - c), (1, c)],
                               fill=(8, 10, 12, 60))
    return im


def micro(A, icon, state):
    im = canvas(32, 64)
    if state == "down":
        bg = A("ui-hud-micromenu-buttonbg-down-c60-2x")
    else:
        bg = A("ui-hud-micromenu-buttonbg-up-c60-2x")
    box = bg.getchannel("A").point(lambda v: 255 if v > 60 else 0).getbbox()
    put(im, bg.crop(box), 1, 24, 27, 36)
    if icon == "globe":
        i = globe(A)
        if state != "up":
            i = Image.blend(i, Image.new("RGBA", i.size, (0, 0, 0, 0)), 0.3 if state == "down" else 0.6)
        put(im, i, 5.5, 33, 18, 18)
    elif icon:
        i = A("ui-hud-micromenu-%s-%s-c60-2x" % (icon, {"disabled": "disable"}.get(state, state)))
        i = i.crop((4, 12, 60, 74))
        put(im, i, 14.5 - 14, 42 - 15.5, 28, 31)
    return im


def globe(A):
    side = 96
    sea = A.file("taxiframe/taximap1-classic").convert("RGBA")
    w, h = sea.size
    m = sea.crop((w // 5, h // 6, w * 4 // 5, h * 5 // 6)).resize((side, side), Image.LANCZOS)
    im = Image.new("RGBA", (side, side), (0, 0, 0, 0))
    for y in range(side):
        for x in range(side):
            dx, dy = (x - side / 2 + .5) / (side / 2), (y - side / 2 + .5) / (side / 2)
            d = (dx * dx + dy * dy) ** 0.5
            if d < 1:
                r, g, b, _ = m.getpixel((x, y))
                light = 1.75 - 0.95 * min(1, ((dx + .35) ** 2 + (dy + .4) ** 2) ** 0.5)
                if d > 0.88:
                    r, g, b, light = 40, 28, 16, 1
                im.putpixel((x, y), (*(int(min(255, c * light)) for c in (r * .8, g, min(255, b * 1.25))), int(255 * min(1, (1 - d) * 20))))
    return im


def arrow(A, name, state):
    """a bare gold hook: it lies on the statue at the left of the bar"""
    im = canvas(32, 32)
    piece = A("ui-hud-actionbar-%s-%s" % (name, state))
    put(im, piece, 16 - 7.6, 16 - 6.3, 15.2, 12.6)
    return im


def keyring(A, down):
    """18 by 39 of a file of 32 by 64"""
    im = canvas(32, 64)
    key = A("ui-hud-actionbar-keyring-small-c60-2x")
    if down:
        key = Image.blend(key, Image.new("RGBA", key.size, (0, 0, 0, 255)), 0.35)
    put(im, key, 1.5, 1.5, 15, 36)
    put(im, A("ui-hud-actionbar-iconframe-small-c60-2x"), 0, 0, 18, 39)
    return im


def end_cap(A, name):
    im = canvas(128, 128)
    put(im, A(name), 0, 54, 127, 74)
    return im


# --------------------------------------------------------------------------- minimap, cast bar

def minimap(A):
    im = canvas(256, 256)
    ring = A("ui-hud-minimap-frame-c60")
    k = 128.5 / 187
    put(im, ring, 168 - 126.5 * k, 105.5 - 126.5 * k, 253 * k, 253 * k)
    disc(im, 168, 105.5, 64)
    header = A("ui-hud-minimap-header-button-c60")
    warp(im, header, [(0, 84), (10, 94), (142, 239), (152, 249)], [(0, 2), (8, 9), (15, 16), (23, 24)])
    return im


def tracking(A):
    im = canvas(64, 64)
    ring = A("ui-hud-minimap-frame-cycle-c60")
    k = 20.5 / 22
    put(im, ring, 19.5 - 21 * k, 19.3 - 21 * k, 42 * k, 42 * k)
    return im


def cast_border(A, name="ui-castingbar-frame"):
    im = canvas(256, 64)
    warp(im, A(name), [(0, 26), (8, 34), (206, 222), (214, 230)], [(0, 21.5), (4, 25.5), (12, 39.5), (16, 43.5)])
    return im


def status(frame):
    """the light around the player's frame while resting or fighting: from the frame's own outline"""
    im = frame.copy()
    # the small circle of the level is not part of it
    shape = im.getchannel("A").point(lambda v: 255 if v > 90 else 0)
    # filled: what cannot be reached from the corner
    full = Image.new("L", (shape.width + 2, shape.height + 2), 0)
    full.paste(shape, (1, 1))
    ImageDraw.floodfill(full, (0, 0), 128)
    full = full.point(lambda v: 0 if v == 128 else 255).crop((1, 1, 1 + shape.width, 1 + shape.height))
    outer = ImageChops.subtract(full.filter(ImageFilter.MaxFilter(3)), full.filter(ImageFilter.MinFilter(5)))
    soft = ImageChops.add(outer.filter(ImageFilter.GaussianBlur(5)).point(lambda v: min(255, int(v * 1.7))),
                          outer.filter(ImageFilter.GaussianBlur(1)).point(lambda v: int(v * 0.6)))
    white = Image.new("L", soft.size, 255)
    return Image.merge("RGBA", (white, white, white, soft))


def dragonui(name, w, h, x=None):
    """one of tools/dragonui, stretched to w x h: the ends (x pixels) keep their shape"""
    im = Image.open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "dragonui", name + ".png")).convert("RGBA")
    if not x:
        return im.convert("RGBa").resize((w, h), Image.LANCZOS).convert("RGBA")
    k = h / im.height
    out = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    e = round(x * k)
    for box, at, wide in (((0, 0, x, im.height), 0, e), ((x, 0, im.width - x, im.height), e, w - 2 * e),
                          ((im.width - x, 0, im.width, im.height), w - e, e)):
        out.paste(im.crop(box).convert("RGBa").resize((wide, h), Image.LANCZOS).convert("RGBA"), (at, 0))
    return out


def onto(im, w, h):
    """at the upper left of a canvas of w x h"""
    out = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    out.paste(im, (0, 0))
    return out


def compact(piece):
    """a DragonUI frame without its portrait, on the client's bars (119 x 12, one above the other, 19 for the name)"""
    im = Image.open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "dragonui", "compact-" + piece + ".png")).convert("RGBA")
    out = canvas(128, 64)
    warp(out, im, ((124, 0), (132, 3), (134, 4), (384, 123), (386, 124), (394, 127)),
         ((21, 1), (24, 4), (50, 22), (52, 23), (92, 34.5), (94, 35.5), (114, 47), (116, 48), (124, 52)))
    return out


def outline(im, spread, color):
    """a soft light around the shape of an image"""
    a = im.getchannel("A").point(lambda v: 255 if v > 60 else 0)
    wide = a.filter(ImageFilter.MaxFilter(spread * 2 + 1)).filter(ImageFilter.GaussianBlur(spread / 2))
    wide = ImageChops.subtract(wide, a.filter(ImageFilter.MinFilter(3)).filter(ImageFilter.GaussianBlur(1)).point(lambda v: v * 9 // 10))
    flat = Image.new("RGBA", im.size, color + (0,))
    flat.putalpha(wide)
    return flat


def rounded_mask(frame):
    """what shows through a round-cornered minimap frame, as the client's mask: white, clear outside"""
    a = frame.getchannel("A").point(lambda v: 255 if v > 150 else 0)
    ImageDraw.floodfill(a, (a.width // 2, a.height // 2), 128)
    hole = a.point(lambda v: 255 if v == 128 else 0).filter(ImageFilter.MaxFilter(7))
    x1, y1, x2, y2 = hole.getbbox()
    hole = hole.crop((x1, y1, x2, y2)).resize((256, 256), Image.LANCZOS)
    out = Image.new("RGBA", (256, 256), (255, 255, 255, 0))
    out.putalpha(hole)
    return out


def bare_stone(im):
    """the swing bar's stone, gray and light enough to take a color"""
    a = im.getchannel("A")
    g = im.convert("L").point(lambda v: min(255, int(v * 1.55)))
    return Image.merge("RGBA", (g, g, g, a))


def make(src, out, dst):
    A = Atlas(src, out)
    files = {
        "frame": big_frame(A),
        "frame-elite": big_frame(A, ("ui-hud-unitframe-target-portraiton-boss-gold-c60", -46, -50.5)),
        "frame-rare": big_frame(A, ("ui-hud-unitframe-target-portraiton-boss-rare-silver-c60", -46, -50.5)),
        "pet": small_frame(A, (24, 23.5), 112.5, ((22, 28), (30, 36)), 15.5),
        "tot": small_frame(A, (24, 23), 88.5, ((16, 22), (24, 30)), 17),
        "party": small_frame(A, (25, 24), 114.5, ((11, 17), (19, 25)), 15.5),
        "bar": bar_file(A, False),
        "bar-keys": bar_file(A, True),
        "reputation": rep_file(A),
        "maxlevel": max_level(A),
        "button": button_border(A),
        "button-free": free_border(A),
        "slot": slot_ground(A),
        "gryphon": end_cap(A, "ui-hud-actionbar-gryphon-left-c60-2x"),
        "wyvern": end_cap(A, "ui-hud-actionbar-wyvern-left-c60-2x"),
        "keyring-up": keyring(A, False),
        "keyring-down": keyring(A, True),
        "minimap": minimap(A),
        "tracking": tracking(A),
        "cast": cast_border(A),
        "cast-flash": cast_border(A, "ui-castingbar-full-glow-standard"),
        "fill": gray(A("ui-hud-unitframe-target-portraiton-bar-health").crop((4, 3, 120, 16))).resize((128, 32), Image.LANCZOS),
        "fill-cast": gray(A("ui-castingbar-filling-standard").crop((3, 1, 206, 10))).resize((256, 16), Image.LANCZOS),
    }
    two = ((24, 52.5), (54, 63.5))
    files["frame-big"] = big_frame(A, None, two)
    files["frame-big-elite"] = big_frame(A, ("ui-hud-unitframe-target-portraiton-boss-gold-c60", -46, -50.5), two)
    files["frame-big-rare"] = big_frame(A, ("ui-hud-unitframe-target-portraiton-boss-rare-silver-c60", -46, -50.5), two)
    files["status"] = status(files["frame"])
    # src/Modern.lua puts the bars in these rows
    look = lambda corner, dragon=None: modern(256, 128, (181, 45), 30.5, corner, (28, 153, ((36, 55), (57, 66))), (20, 34),
                                              (203.5, 65.5, 12.5), dragon=dragon)
    files["modern-player"], files["modern-target"] = look(-1), look(0)
    for name, piece in (("elite", "gold"), ("rare", "rare-silver")):
        files["modern-" + name] = look(0, (A("ui-hud-unitframe-target-portraiton-boss-%s-c60" % piece), -46, -50.5))
    files["modern-status"] = status(files["modern-player"])
    files["modern-pet"] = modern(128, 64, (24, 23.5), 18.5, 1, (40, 112, ((22, 28), (30, 36))), start=44, edge=2.2)
    files["modern-tot"] = modern(128, 64, (24, 23), 19.5, 0, (41, 88, ((16, 22), (24, 30))), start=43, edge=2.2)
    files["modern-party"] = modern(128, 64, (25, 24), 18.5, 1, (41, 114, ((11, 17), (19, 25))), start=46, edge=2.2)
    files["modern-fill"] = gray(A.file("hud/uiunitframe").crop((696, 240, 812, 255))).resize((128, 32), Image.LANCZOS)
    files["plate-back"], files["plate-rim"] = dragonui("plate-back", 256, 32, 8), dragonui("plate-rim", 256, 32, 8)
    files["levelup-shade"], files["levelup-line"] = dragonui("levelup-shade", 256, 128), dragonui("levelup-line", 512, 8)
    files["swing-frame"] = onto(dragonui("swing-frame", 474, 41, 16), 512, 64)
    for hand in ("main", "off", "ranged"):
        files["swing-" + hand] = dragonui("swing-" + hand, 512, 32, 6)
    files["swing-tint"] = bare_stone(files["swing-main"])
    files["swing-pip"] = dragonui("swing-pip", 16, 64)
    files["resource-back"], files["resource-rim"] = (onto(dragonui("resource-" + n, 264, 32), 512, 32) for n in ("back", "rim"))
    files["resource-fill"] = dragonui("resource-fill", 512, 32)
    files["minimap-square"] = dragonui("minimap-square", 256, 256)
    files["newitem-glow"], files["newitem-flash"] = dragonui("newitem-glow", 512, 64), dragonui("newitem-flash", 64, 64)
    files["dragonbreath"], files["eye"] = dragonui("dragonbreath", 512, 256), dragonui("eye", 512, 256)
    for side in ("alliance", "horde"):
        files["battleground-" + side] = dragonui("battleground-" + side, 64, 64)
    files["dial"], files["pvp"] = dragonui("dial", 256, 128), dragonui("pvp", 256, 128)
    files["level"], files["marker"] = dragonui("level", 128, 128), dragonui("marker", 128, 64)
    files["power-fx"] = dragonui("power-fx", 128, 64)
    rounded = dragonui("minimap-rounded", 512, 512).crop((40, 40, 472, 472))
    files["minimap-rounded"], files["minimap-mask"] = rounded.convert("RGBa").resize((256, 256), Image.LANCZOS).convert("RGBA"), rounded_mask(rounded)
    for state in ("standard", "channel", "interrupted"):
        files["cast-" + state] = dragonui("cast-" + state, 512, 32)
    files["compact-back"], files["compact-rim"] = compact("back"), compact("rim")
    files["compact-status"] = outline(compact("back"), 3, (255, 255, 255))
    for dragon in ("gold", "goldwinged", "silverwinged"):
        files["compact-" + dragon] = dragonui("compact-" + dragon, 256, 256)
    for name, icon in (("character", None), ("spellbook", "spellbookabilities"), ("talents", "spectalents"), ("quest", "questlog"),
                       ("socials", "guildcommunities"), ("world", "globe"), ("mainmenu", "shop"), ("help", "gamemenu")):
        for state in ("up", "down", "disabled"):
            files["micro-%s-%s" % (name, state)] = micro(A, icon, state)
    for name, piece in (("pageup", "pageuparrow"), ("pagedown", "pagedownarrow")):
        for state in ("up", "down", "disabled"):
            files["%s-%s" % (name, state)] = arrow(A, piece, state)
    made = set()
    os.makedirs(os.path.join(dst, "skin"), exist_ok=True)
    for name, im in files.items():
        path = os.path.join(dst, "skin", name + ".tga")
        art.tga(im, path)
        made.add(os.path.normpath(path))
    return made


if __name__ == "__main__":
    root = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
    out = os.path.join(root, "turtle", "ForeverUI")
    print(len(make(os.path.join(root, "data", "art", "interface", "foreverui"), out, os.path.join(out, "art"))), "files")
