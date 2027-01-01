"""Forever art on the layout of the 1.12 client's own files, for the frames ShaguTweaks works on.

Each file made here takes the place of one client texture (src/Skin.lua): same proportions, same
openings, so the client's and ShaguTweaks' sizes, crops and texture coordinates stay right. The
numbers are pixels of the client's file; everything is drawn twice as large.
"""
import glob, math, os, re
from PIL import Image, ImageChops, ImageDraw, ImageFilter
import art

Z = 2


class Atlas:
    def __init__(self, src, out):
        self.src, self.entries, self.sheets = src, {}, {}
        # (upstream's own lists first: those of the addon here hold only what it shows itself)
        whole = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "data", "addon", "ForeverUI")
        for f in sorted(glob.glob(os.path.join(whole, "UIAtlas_0*.lua"))) + sorted(glob.glob(os.path.join(out, "Atlas", "UIAtlas_0*.lua"))):
            t = open(f, encoding="utf-8").read()
            s = {int(a): b.replace("\\\\", "/") for a, b in
                 re.findall(r'\[(\d+)\] = "[Ii]nterface\\\\(?:AddOns\\\\ForeverUI\\\\art|ForeverUI)\\\\([^"]+)"', t)}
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
    # the bracket at the ring is of one piece with the lines: its edges go on in theirs
    k = 27 / 25.6
    # (at the other end the rim alone: its shade would be a dark strip beside a full bar)
    xs = [(0, 27), (4, 31), (124, 145.4), (126, 147), (148, 181 - 11 * k)]
    ys = [(lines[0][0] - 2, rows[0][0] - 5)]
    for i, (top, bottom) in enumerate(rows):
        ys += [(lines[i][1], top), (lines[i + 1][0], bottom)]
    ys.append((lines[-1][1] + 1, rows[-1][1] + 4))
    warp(im, box.crop((0, 0, 148, 68)), xs, ys)
    for top, bottom in rows:
        clear(im, 31, top, 146, bottom)
    # ring: opening 27 wide around 181, 45, without what the piece has of the bracket
    x, y = 181 - 159 * k, 45 - 33.5 * k
    ringed = ring.copy()
    ringed.paste((0, 0, 0, 0), (0, 0, 126, 68))
    round_ring = canvas(256, 128)
    put(round_ring, ringed, x, y, 194 * k, 68 * k)
    cut = Image.new("RGBA", im.size, (0, 0, 0, 255))
    disc(cut, 181, 45, 34.4)
    cut.paste((0, 0, 0, 0), (160 * Z, 0, 256 * Z, 128 * Z))
    round_ring.putalpha(ImageChops.multiply(round_ring.getchannel("A"), ImageChops.invert(cut.getchannel("A"))))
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
    # its rim goes on upwards at the right, to the name: the upper edge as the lower one
    piece = piece.copy()
    piece.paste(piece.crop((46, 33, 120, 40)).transpose(Image.FLIP_TOP_BOTTOM), (46, 15))
    # (from behind the ring on, and without the piece's own bracket, which would stick out of the lines)
    warp(im, piece, [(48, ring[0]), (60, left + 1), (115, right), (119, right + 4)],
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


MODERN_FILL = 137      # alpha of the sheet's dark ground, behind which the client has its bars


def opened(piece, x1, x2, rows):
    """the bars' rows of a piece without their ground; shadows and rims at their edges stay"""
    piece = piece.copy()
    for top, bottom in rows:
        for y in range(top, bottom):
            for x in range(x1, x2):
                r, g, b, a = piece.getpixel((x, y))
                if (r, g, b) != (0, 0, 0) and max(r, g, b) < 30:
                    piece.putpixel((x, y), (r, g, b, max(0, a - MODERN_FILL) * 255 // (255 - MODERN_FILL)))
    return piece


def modern_big(A, player, dragon=None):
    """the other look of WoW Forever, from the sheet it ships: openings of the bars at y 37 to 56 and 58 to 67"""
    sheet = A.file("hud/uiunitframe").convert("RGBA")
    im = canvas(256, 128)
    if player:
        piece = opened(sheet.crop((0, 86, 200, 160)), 66, 193, ((27, 46), (48, 58))).transpose(Image.FLIP_LEFT_RIGHT)
        # the portrait is round in 1.12: dark in the square corner
        corner = Image.new("L", im.size, 0)
        d = ImageDraw.Draw(corner)
        d.rectangle([(181 - 30) * Z, 45 * Z, 181 * Z, 75 * Z], fill=255)
        d.ellipse([(181 - 27) * Z, (45 - 27) * Z, (181 + 27) * Z, (45 + 27) * Z], fill=0)
        im.paste((10, 8, 6, 255), (0, 0), corner)
        put(im, piece, 18.5, 9.5, 200, 74)
    else:
        put(im, opened(sheet.crop((0, 226, 194, 294)), 4, 130, ((26, 45), (47, 57))), 24, 10.5, 194, 68)
    if dragon:
        k = 27 / 25.6
        d = A(dragon)
        put(im, d, 181 - 46 * k, 45 - 50.5 * k, d.width * k, d.height * k)
    ImageDraw.Draw(im).ellipse([(203.5 - 12) * Z, (65.5 - 12) * Z, (203.5 + 12) * Z, (65.5 + 12) * Z], fill=(20, 17, 14, 255))
    put(im, sheet.crop((194, 308, 223, 337)), 203.5 - 14.5, 65.5 - 14.5, 29, 29)
    return im


def name_strip():
    """the ground behind a name, the color comes in the game: the upper left corner cut"""
    im = Image.new("RGBA", (256 * 4, 32 * 4), (255, 255, 255, 0))
    a = Image.linear_gradient("L").resize(im.size).point(lambda v: 225 - v * 45 // 255)
    im = Image.merge("RGBA", (a, a, a, Image.new("L", im.size, 0)))
    m = Image.new("L", im.size, 0)
    ImageDraw.Draw(m).polygon([(10 * 4, 0), (im.width, 0), (im.width, im.height), (3, im.height), (3, 13 * 4)], fill=255)
    im.putalpha(m)
    return im.resize((256, 32), Image.LANCZOS)


def group_tab(soft=False):
    """the tab with the group's number over the player's frame, 64 by 16 pixels in three pieces: open below.
    soft: goes over into the row of the name, as clear as that and with sides that fade away"""
    k = 16
    im = Image.new("RGBA", (64 * k, 16 * k), (0, 0, 0, 0))
    def shape(i):
        return [(int(x * k), int(y * k)) for x, y in ((7 + i, 17), (7 + i, 5 + i * 0.4), (11 + i * 0.4, 1 + i), (53 - i * 0.4, 1 + i), (57 - i, 5 + i * 0.4), (57 - i, 17))]
    if soft:
        line = Image.new("L", im.size, 0)
        d = ImageDraw.Draw(line)
        d.polygon(shape(0.4), fill=255)
        d.polygon(shape(1.3), fill=0)
        # from half its height on
        fade = Image.new("L", (1, 16 * k))
        fade.putdata([max(0, min(255, int(255 * (15 - y / k) / 8))) for y in range(16 * k)])
        line = ImageChops.multiply(line, fade.resize(im.size))
        ImageDraw.Draw(im).polygon(shape(0.4), fill=(0, 0, 0, 74))
        metal = Image.new("RGBA", im.size, (190, 188, 184, 0))
        metal.putalpha(line)
        im.alpha_composite(metal)
        return im.resize((256, 64), Image.LANCZOS)
    d = ImageDraw.Draw(im)
    d.polygon(shape(0), fill=(20, 18, 16, 255))
    d.polygon(shape(0.4), fill=(190, 188, 184, 255))
    d.polygon(shape(1.3), fill=(20, 18, 16, 255))
    d.polygon(shape(1.7), fill=(22, 21, 20, 190))
    return im.resize((256, 64), Image.LANCZOS)


def modern_small(A, ring, right, rows, r):
    """pet, target of target and party in the same look, without the name's row"""
    piece = opened(A.file("hud/uipartyframe").convert("RGBA").crop((122, 56, 244, 108)), 41, 115, ((18, 28), (29, 36)))
    im = canvas(128, 64)
    (a, b), (c, d) = rows
    left = ring[0] + r + 3
    warp(im, piece, [(46, left - 3), (50, left + 1), (111, right - 3), (120, right + 6)],
         [(15, a - 3.5), (19, a), (27, b), (30, c), (35, d), (41, d + 6)])
    # (the client's bars begin a little beside the ring: src/Modern.lua lets them go on under it)
    k = r / 17.5
    round_ring = canvas(128, 64)
    put(round_ring, piece.crop((0, 0, 50, 50)), ring[0] - 25 * k, ring[1] - 24 * k, 50 * k, 50 * k)
    outer = Image.new("RGBA", im.size, (0, 0, 0, 255))
    disc(outer, ring[0], ring[1], r + 3)
    round_ring.putalpha(ImageChops.multiply(round_ring.getchannel("A"), ImageChops.invert(outer.getchannel("A"))))
    disc(im, ring[0], ring[1], r + 2)
    im.alpha_composite(round_ring)
    return im


# --------------------------------------------------------------------------- action bar

SLOT = 42        # from one button to the next


def slot(im, A, x, y, name="ui-hud-actionbar-iconframe-c60-2x"):
    """x, y: corner of the 36 pixel button"""
    put(im, A("ui-hud-actionbar-iconframe-slot-c60-2x"), x - 0.5, y - 0.5, 37, 37)
    put(im, A(name), x - 3.5, y - 3.2, 44, 43)


def bar(A):
    """the bar's 1024 by 43 pixels"""
    im = canvas(1024, 43)
    frame = A("ui-hud-actionbar-frame").crop((4, 5, 106, 107))
    dark = Image.new("RGBA", (8, 8), (14, 10, 7, 255))
    # up to the edge: the experience bar behind must not shine through where the frames meet
    put(im, dark, 0, 0, 1024, 8)
    put(im, dark, 3, 0, 1018, 43)
    # under the menu: stone, and a little of the world through it, as in Forever
    x1, x2 = 512, 806
    rock = A.file("framegeneral/ui-background-rock").convert("L").crop((0, 0, int((x2 - x1) * 1.8), 77))
    low, high = rock.getextrema()
    grain = rock.point(lambda v: int(255 * (v - low) / max(1, high - low)))
    stone = Image.merge("RGBA", (grain.point(lambda v: 30 + v * 44 // 255), grain.point(lambda v: 28 + v * 40 // 255),
                                 grain.point(lambda v: 25 + v * 36 // 255), Image.new("L", rock.size, 226)))
    clear(im, x1 + 2, 2, x2 - 2, 43)
    put(im, stone, x1 + 2, 2, x2 - x1 - 4, 40)
    # the menu has one ground from the last action button to the bags; the key ring is its last button
    # (side by side as on the left: where they overlapped, the two borders ran into one)
    parts = [(0, 512), (512, 806), (806, 1024)]
    for a, b in parts:
        nine(im, frame, a, 0, b - a, 43, 24, 9)
    for i in range(12):
        slot(im, A, 8 + SLOT * i, 3)
    for i in range(5):
        slot(im, A, 813.5 + SLOT * i, 3, "ui-hud-actionbar-iconframe-bags-c60-2x")
    return im


def bar_file(A, keyring):
    """the client keeps the bar as four strips of 256, from the last to the first, under the
    openings of the experience bar"""
    whole, xp = bar(A), xp_frame(A, 10)
    n = 2 if keyring else 4
    im = canvas(256, 64 * n)
    for i in range(n):
        strip = 3 - i
        im.paste(whole.crop((strip * 256 * Z, 0, (strip + 1) * 256 * Z, 43 * Z)), (0, (i * 64 + 21) * Z))
        im.paste(xp.crop((strip * 256 * Z, 0, (strip + 1) * 256 * Z, 10 * Z)), (0, (i * 64 + 11) * Z))
    return im


def bar_cut(im):
    """the bar for when its three parts stand on their own: nothing outside the cut corners of their rims"""
    whole = canvas(1024, 43)
    for i in range(4):
        whole.paste(im.crop((0, (i * 64 + 21) * Z, 256 * Z, (i * 64 + 64) * Z)), ((3 - i) * 256 * Z, 0))
    px, high = whole.load(), 43 * Z
    for a, b in ((0, 512), (512, 806), (806, 1024)):
        for side in (0, 1):
            at = lambda x: a * Z + x if side == 0 else b * Z - 1 - x
            # the ground beside the rim went up to the experience bar: as further down
            for y in range(16):
                px[at(0), y] = px[at(0), 24]
            for x in range(12):
                for y in range(12):
                    # (a little of the dark stays as the shadow of the rim)
                    k = max(0.0, min(1.0, (x + y - 7.0) / 2))
                    for Y in (y, high - 1 - y):
                        c = px[at(x), Y]
                        px[at(x), Y] = c[:3] + (int(c[3] * k),)
    out = canvas(256, 256)
    for i in range(4):
        out.paste(whole.crop(((3 - i) * 256 * Z, 0, (4 - i) * 256 * Z, high)), (0, (i * 64 + 21) * Z))
    return out


def xp_frame(A, h):
    im = canvas(1024, h)
    frame = A("ui-hud-experiencebar-frame-camelot")
    line = Image.new("RGBA", (8, 8), (128, 122, 112, 235))
    # the fill is square: nothing of it outside the round ends
    for x in (0, 1021):
        put(im, Image.new("RGBA", (8, 8), (14, 10, 7, 255)), x, 0, 3, h)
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
    elif icon == "keyring":
        i = A("ui-hud-actionbar-keyring-small-c60-2x")
        if state == "down":
            i = Image.blend(i, Image.new("RGBA", i.size, (0, 0, 0, 255)), 0.35)
        # its picture has a black ground, which stood as a box inside the frame
        r, g, b, a = i.split()
        light = ImageChops.lighter(ImageChops.lighter(r, g), b).point(lambda v: max(0, min(255, (v - 14) * 7)))
        i.putalpha(ImageChops.multiply(a, light))
        put(im, i, 8.5, 28.5, 12, 27)
    elif icon:
        name = "ui-hud-micromenu-%s-%s-c60-2x" % (icon, state)
        i = A(name if name in A.entries else name.replace("disabled", "disable"))
        i = i.crop((4, 12, 60, 74))
        put(im, i, 14.5 - 14, 42 - 15.5, 28, 31)
    return im


def micro_rim(A):
    """the metal around a micro button, without its ground and picture"""
    im = micro(A, None, "up")
    a = im.getchannel("A")
    inner = a.point(lambda v: 255 if v > 200 else 0)
    n = round(2.6 * im.width / 32) * 2 + 1
    inner = inner.filter(ImageFilter.MinFilter(n)).filter(ImageFilter.GaussianBlur(im.width / 64))
    im.putalpha(ImageChops.subtract(a, inner))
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
    # in the frame of the menu's buttons: its own was a thin dark line, hardly seen on the bar
    bg = A("ui-hud-micromenu-buttonbg-%s-c60-2x" % ("down" if down else "up"))
    box = bg.getchannel("A").point(lambda v: 255 if v > 60 else 0).getbbox()
    bg = bg.crop(box)
    k = 27 / bg.width
    warp(im, bg, [(0, 0), (8 / k, 6.5), (bg.width - 8 / k, 11.5), (bg.width, 18)],
         [(0, 0), (8 / k, 6.5), (bg.height - 8 / k, 32.5), (bg.height, 39)])
    put(im, key, 3, 4.5, 12, 30)
    return im


def keyring_light(A):
    """under the mouse: the light of the menu's buttons in the size of the key ring"""
    im = keyring(A, False)
    a = im.getchannel("A")
    return Image.merge("RGBA", (*im.convert("RGB").point(lambda v: v * 6 // 10).split(), a))


def bubble():
    """a speech bubble: corners of 8 of 32 pixels; its tail is a picture of its own"""
    im = canvas(32, 32)
    d = ImageDraw.Draw(im)
    d.rounded_rectangle([0, 0, 32 * Z - 1, 32 * Z - 1], 5 * Z, fill=(8, 7, 6, 230))
    d.rounded_rectangle([Z, Z, 31 * Z - 1, 31 * Z - 1], 4 * Z, fill=(134, 126, 112, 255))
    d.rounded_rectangle([2 * Z, 2 * Z, 30 * Z - 1, 30 * Z - 1], 3 * Z, fill=(24, 22, 18, 235))
    return im


def bubble_tail():
    big = 8
    im = Image.new("RGBA", (16 * big, 16 * big), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    def tail(grow, color):
        d.polygon([(int(x * big), int(y * big)) for x, y in ((3 - grow, 0), (11 + grow, 0), (10 + grow, 5), (12 + grow, 11 + grow), (7 - grow / 2, 8 + grow / 2))],
                  fill=color)
    tail(1.6, (8, 7, 6, 230))
    tail(0.8, (134, 126, 112, 255))
    tail(-0.2, (24, 22, 18, 255))
    # nothing over the lower line of the box beside it
    d.rectangle([0, 0, 16 * big, int(0.5 * big)], fill=(0, 0, 0, 0))
    return im.resize((16 * Z, 16 * Z), Image.LANCZOS)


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
    warp(im, A(name), [(0, 26), (8, 34), (206, 222), (214, 230)], [(0, 24.2), (4, 28.2), (12, 40.8), (16, 44.8)])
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


def red_ground(A):
    im = A("redbutton-exit").convert("RGBA").resize((128, 128), Image.LANCZOS)
    # the cross goes: every row takes the red of its ends
    px = im.load()
    for y in range(24, 104):
        a, b = px[23, y], px[104, y]
        for x in range(24, 104):
            px[x, y] = tuple((a[c] * (104 - x) + b[c] * (x - 23)) // 81 for c in range(4))
    return im


def gear(A):
    """the button with the settings of a window, as the padlock beside it"""
    from PIL import ImageDraw
    im = red_ground(A)
    big = Image.new("RGBA", (512, 512), (0, 0, 0, 0))
    d = ImageDraw.Draw(big)
    gold, dark, light = (255, 206, 40, 255), (48, 12, 4, 255), (255, 236, 130, 255)
    m = 256
    for color, r, tip, half, wide in ((dark, 116, 160, 0.27, 0.17), (gold, 102, 146, 0.2, 0.11)):
        for i in range(8):
            a = math.pi / 4 * i
            d.polygon([(m + q * math.cos(a + t), m + q * math.sin(a + t)) for q, t in
                       ((r - 20, -half - 0.08), (tip, -wide), (tip, wide), (r - 20, half + 0.08))], fill=color)
        d.ellipse((m - r, m - r, m + r, m + r), fill=color)
    d.arc((m - 96, m - 96, m + 96, m + 96), 200, 340, fill=light, width=12)
    d.ellipse((m - 46, m - 46, m + 46, m + 46), fill=dark)
    im.alpha_composite(big.resize((128, 128), Image.LANCZOS))
    return im.convert("RGBa").resize((64, 64), Image.LANCZOS).convert("RGBA")


def people(A):
    """the button with one's characters: two gold heads, one behind the other"""
    from PIL import ImageDraw
    im = red_ground(A)
    big = Image.new("RGBA", (512, 512), (0, 0, 0, 0))
    d = ImageDraw.Draw(big)
    gold, dark, light, far = (255, 206, 40, 255), (48, 12, 4, 255), (255, 236, 130, 255), (206, 150, 30, 255)
    for x, y, k, color in ((322, 190, 0.84, far), (216, 212, 1.0, gold)):
        for fill, more in ((dark, 16), (color, 0)):
            r = 58 * k + more
            d.ellipse((x - r, y - r, x + r, y + r), fill=fill)
            w, top, foot = 104 * k + more, y + 66 * k - more, y + 176 * k + more
            d.pieslice((x - w, top, x + w, top + 2 * (foot - top)), 180, 360, fill=fill)
        if color == gold:
            d.arc((x - 50, y - 50, x + 50, y + 50), 200, 320, fill=light, width=12)
    im.alpha_composite(big.resize((128, 128), Image.LANCZOS))
    return im.convert("RGBa").resize((64, 64), Image.LANCZOS).convert("RGBA")


def mouse(A):
    """the button for click casting: a gold mouse, its left button pressed"""
    from PIL import ImageDraw
    im = red_ground(A)
    big = Image.new("RGBA", (512, 512), (0, 0, 0, 0))
    d = ImageDraw.Draw(big)
    gold, dark, light = (255, 206, 40, 255), (48, 12, 4, 255), (255, 244, 180, 255)
    d.rounded_rectangle((154, 88, 358, 424), 102, fill=dark)
    d.rounded_rectangle((170, 104, 342, 408), 86, fill=gold)
    # the left button is the lighter one
    left = Image.new("L", big.size, 0)
    ImageDraw.Draw(left).rounded_rectangle((170, 104, 342, 408), 86, fill=255)
    ImageDraw.Draw(left).rectangle((256, 0, 512, 512), fill=0)
    ImageDraw.Draw(left).rectangle((0, 232, 512, 512), fill=0)
    big.paste(Image.new("RGBA", big.size, light), (0, 0), left)
    d.rectangle((170, 226, 342, 244), fill=dark)
    d.rectangle((247, 104, 265, 232), fill=dark)
    d.rounded_rectangle((236, 138, 276, 206), 20, fill=dark)
    d.rounded_rectangle((248, 150, 264, 194), 8, fill=gold)
    im.alpha_composite(big.resize((128, 128), Image.LANCZOS))
    return im.convert("RGBa").resize((64, 64), Image.LANCZOS).convert("RGBA")


def lock(A, shut):
    """the button that holds the bags in their place: a gold padlock on the red ground of the close button"""
    from PIL import ImageDraw
    im = red_ground(A)
    big = Image.new("RGBA", (512, 512), (0, 0, 0, 0))
    d = ImageDraw.Draw(big)
    gold, dark, light = (255, 206, 40, 255), (48, 12, 4, 255), (255, 236, 130, 255)
    at = 256 if shut else 322
    for color, width, wide in ((dark, 60, 14), (gold, 32, 0)):
        top = 112 if shut else 92
        d.arc((at - 72 - wide, top - wide, at + 72 + wide, top + 144 + wide), 180, 360, fill=color, width=width)
        for x, foot in ((at - 72, 270), (at + 72, 270 if shut else 214)):
            left = x - wide if x < at else x - 32 - wide
            d.rectangle((left, top + 70, left + 32 + 2 * wide, foot + (wide if foot < 270 else 0)), fill=color)
    d.rounded_rectangle((136, 230, 376, 408), 26, fill=dark)
    d.rounded_rectangle((150, 244, 362, 394), 16, fill=gold)
    d.rectangle((160, 252, 352, 266), fill=light)
    d.ellipse((234, 284, 278, 328), fill=dark)
    d.rectangle((246, 312, 266, 362), fill=dark)
    im.alpha_composite(big.resize((128, 128), Image.LANCZOS))
    return im.convert("RGBa").resize((64, 64), Image.LANCZOS).convert("RGBA")


def title_buttons(A, dst):
    """these buttons on the ground a theme gives to the close button"""
    done = 0
    for theme in ("wildwood", "crypt"):
        sheet = Image.open(os.path.join(dst, "skin", theme, "redbuttonsc60.tga")).convert("RGBA")
        def themed(name):
            u1, u2, v1, v2 = A.entries[name][1:5]
            w, h = sheet.size
            return sheet.crop((round(u1 * w), round(v1 * h), round(u2 * w), round(v2 * h)))
        for name, im in (("gear", gear(themed)), ("people", people(themed)), ("mouse", mouse(themed)), ("lock", lock(themed, True)), ("unlock", lock(themed, False))):
            art.tga(im, os.path.join(dst, "skin", theme, "bag-%s.tga" % name))
            done += 1
    return done


def bag_ground(A):
    """the brown stone behind the bags"""
    rock = A.file("framegeneral/ui-background-rock").convert("L").crop((0, 0, 512, 512))
    mean = sum(rock.resize((32, 32), Image.BOX).getdata()) / 1024
    bands = [rock.point(lambda v, c=c: max(0, min(255, int(c * (1 + 1.15 * (v - mean) / mean))))) for c in (63, 48, 37)]
    return Image.merge("RGBA", bands + [Image.new("L", rock.size, 255)])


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


def hollow(im):
    """the frame alone: it lies over the bar, under it the client does not draw it"""
    out, px = im.copy(), im.load()
    to = out.load()
    for x in range(im.width):
        for y in range(im.height):
            r, g, b, a = px[x, y]
            deep = min(x, y, im.width - 1 - x, im.height - 1 - y)
            # the light line stays, the ground inside of it goes
            if deep > 4 and max(r, g, b) < 60:
                to[x, y] = (r, g, b, max(0, min(a, (a - 153) * 2)))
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


def pill(border):
    """the free buttons' border around something long and low, with round ends: 64 x 32, the ends 16 wide"""
    # its metal, from the middle of the left side: outer shade, light, inner shade
    row = [border.getpixel((x, border.height // 2)) for x in range(border.width // 2)]
    solid = [c for c in row if c[3] > 200]
    metal = max(solid, key=lambda c: sum(c[:3]))[:3]
    k = 8
    im = Image.new("RGBA", (64 * k, 32 * k), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)

    def ring(inset, color):
        i = inset * k
        d.rounded_rectangle((i, i, 64 * k - 1 - i, 32 * k - 1 - i), 16 * k - i, fill=color)
    ring(0, (16, 13, 10, 255))
    ring(2.2, metal + (255,))
    ring(5.2, (16, 13, 10, 255))
    ring(6.6, (0, 0, 0, 110))
    ring(8.2, (0, 0, 0, 0))
    return im.convert("RGBa").resize((64, 32), Image.LANCZOS).convert("RGBA")


def map_ring(kind):
    """a white ring to be tinted and turned, 256 x 256; nothing of it reaches the corners"""
    import math, random
    k, n = 4, 256
    im = Image.new("L", (n * k, n * k), 0)
    d = ImageDraw.Draw(im)
    c = n * k / 2

    def at(r, a):
        return c + r * k * math.cos(a), c + r * k * math.sin(a)

    def circle(r, w, v):
        d.ellipse((c - r * k, c - r * k, c + r * k, c + r * k), outline=v, width=int(w * k))
    if kind == "line":
        circle(122, 2, 230)
        circle(112, 1, 150)
        for i in range(48):
            a = i * math.pi / 24
            d.line((at(113, a), at(121 if i % 4 else 116, a)), fill=200, width=k)
    elif kind == "runes":
        circle(124, 1.6, 220)
        circle(100, 1.6, 220)
        rnd = random.Random(7)
        for i in range(20):
            a = i * math.pi / 10
            grid = [(103 + 6 * y, a + (x - 1) * 0.055) for y in range(4) for x in range(3)]
            # a stave, and two or three strokes from it
            x = rnd.choice((0, 1, 2))
            strokes = [(x, 9 + x)] + [(x + 3 * rnd.randrange(4), rnd.choice([j for j in range(12) if j % 3 != x])) for _ in range(rnd.choice((2, 3)))]
            for p, q in strokes:
                d.line((at(*grid[p]), at(*grid[q])), fill=255, width=int(1.7 * k))
    elif kind == "rays":
        for i in range(36):
            a = i * math.pi / 18
            top = (126, 112, 118)[i % 3]
            d.polygon([at(88, a - 0.06), at(top, a + 0.03), at(88, a + 0.06)], fill=(230, 150, 190)[i % 3])
    elif kind == "leaves":
        circle(107, 1.8, 200)
        for i in range(28):
            a, side = i * math.pi / 14, 1 if i % 2 else -1
            pts = []
            for s in range(13):
                u = s / 12
                pts.append(at(107 + side * 16 * u, a + 0.10 * u + 0.055 * math.sin(math.pi * u)))
            for s in range(12, -1, -1):
                u = s / 12
                pts.append(at(107 + side * 16 * u, a + 0.10 * u - 0.055 * math.sin(math.pi * u)))
            d.polygon(pts, fill=235)
    sharp = im.resize((n, n), Image.LANCZOS)
    glow = sharp.filter(ImageFilter.GaussianBlur(3.5)).point(lambda v: min(255, int(v * 1.1)))
    alpha = ImageChops.lighter(sharp, glow)
    white = Image.new("L", (n, n), 255)
    return Image.merge("RGBA", (white, white, white, alpha))


def white(im, w, h):
    """a drawing in grey as light with a glow around it"""
    sharp = im.resize((w, h), Image.LANCZOS)
    glow = sharp.filter(ImageFilter.GaussianBlur(3.5)).point(lambda v: min(255, int(v * 1.1)))
    alpha = ImageChops.lighter(sharp, glow)
    full = Image.new("L", (w, h), 255)
    return Image.merge("RGBA", (full, full, full, alpha))


def leaf(d, k, x, y, a, size, v=235):
    """from its stem at x, y towards the angle a"""
    import math
    pts = []
    for way in (1, -1):
        side = []
        for s in range(13):
            u = s / 12
            o = way * 0.27 * math.sin(math.pi * u ** 0.8)
            side.append((x + size * (u * math.cos(a) - o * math.sin(a)), y + size * (u * math.sin(a) + o * math.cos(a))))
        pts += side if way == 1 else side[::-1]
    d.polygon([(px * k, py * k) for px, py in pts], fill=v)


def bar_edge(kind):
    """the edge of a bar, outside at the top: 256 wide and twice that, so that it can travel along the bar"""
    import math, random
    k, n, h = 4, 256, 64
    one = Image.new("L", (n * 3 * k, h * k), 0)
    d = ImageDraw.Draw(one)
    for turn in range(3):
        o = turn * n
        def line(x1, y1, x2, y2, w, v):
            d.line(((o + x1) * k, y1 * k, (o + x2) * k, y2 * k), fill=v, width=int(w * k))
        if kind == "leaves":
            def stem(x):
                return 32 + 3 * math.sin(x * math.pi / 32)
            d.line([((o + x) * k, stem(x) * k) for x in range(n + 1)], fill=210, width=int(2.2 * k))
            for i in range(16):
                x, up = i * 16 + 4, i % 2 == 0
                leaf(d, k, o + x, stem(x), (-1 if up else 1) * (0.85 if i % 4 < 2 else 1.05), 20 if i % 4 < 2 else 16)
        elif kind == "runes":
            line(0, 20, n, 20, 1.8, 220)
            line(0, 44, n, 44, 1.8, 220)
            rnd = random.Random(7)
            for i in range(12):
                x0 = i * n / 12 + 6
                grid = [(x0 + 5 * x, 24 + 5.3 * y) for y in range(4) for x in range(3)]
                x = rnd.choice((0, 1, 2))
                strokes = [(x, 9 + x)] + [(x + 3 * rnd.randrange(4), rnd.choice([j for j in range(12) if j % 3 != x])) for _ in range(rnd.choice((2, 3)))]
                for p, q in strokes:
                    line(*grid[p], *grid[q], 1.9, 255)
        elif kind == "rays":
            line(0, 33, n, 33, 1.6, 170)
            for i in range(32):
                x, top = o + i * 8, (6, 18, 12, 20)[i % 4]
                d.polygon([((x - 3) * k, 33 * k), ((x + 2) * k, top * k), ((x + 3) * k, 33 * k)], fill=(230, 150, 190, 150)[i % 4])
    im = white(one, n * 3, h)
    # from the middle, where the glow of the neighbours is there
    return im.crop((n // 2, 0, n // 2 + 2 * n, h))


def bar_corner(kind):
    """where two edges meet, for the corner at the top left; the corner is the middle of the picture"""
    import math
    k, n = 4, 64
    im = Image.new("L", (n * k, n * k), 0)
    d = ImageDraw.Draw(im)

    def arc(r, w, v):
        d.arc([(52 - r) * k, (52 - r) * k, (52 + r) * k, (52 + r) * k], 180, 270, fill=v, width=int(w * k))
    at = lambda r, a: ((52 + r * math.cos(a)) * k, (52 + r * math.sin(a)) * k)
    if kind == "leaves":
        arc(21, 2.2, 210)
        for a, size, off in ((1.25, 20, 0), (1.13, 15, -0.5), (1.37, 15, 0.5), (1.05, 12, 2.6), (1.45, 12, -2.6)):
            a *= math.pi
            leaf(d, k, 52 + 20 * math.cos(a), 52 + 20 * math.sin(a), a + off, size)
    elif kind == "runes":
        arc(33, 1.8, 220)
        arc(9, 1.8, 220)
        d.polygon([at(13, 1.25 * math.pi), at(21, 1.36 * math.pi), at(29, 1.25 * math.pi), at(21, 1.14 * math.pi)], outline=255, width=2 * k)
    elif kind == "rays":
        arc(20, 1.6, 170)
        for i in range(7):
            a = (1.02 + i * 0.077) * math.pi
            d.polygon([at(19, a - 0.13), at((36, 42, 36, 50, 36, 42, 36)[i], a), at(19, a + 0.13)], fill=(150, 190, 150, 235, 150, 190, 150)[i])
    return white(im, n, n)


def make(A, dst):
    files = {
        "frame": big_frame(A),
        "frame-elite": big_frame(A, ("ui-hud-unitframe-target-portraiton-boss-gold-c60", -46, -50.5)),
        "frame-rare": big_frame(A, ("ui-hud-unitframe-target-portraiton-boss-rare-silver-c60", -46, -50.5)),
        "pet": small_frame(A, (24, 23.5), 116, ((22, 28), (30, 36)), 15.5),
        "tot": small_frame(A, (24, 23), 118.5, ((16, 22), (24, 30)), 17),
        "party": small_frame(A, (25, 24), 116, ((11, 17), (19, 25)), 15.5),
        "bar": bar_file(A, False),
        "bar-cut": bar_cut(bar_file(A, False)),
        "bar-keys": bar_file(A, True),
        "reputation": rep_file(A),
        "maxlevel": max_level(A),
        "button": button_border(A),
        "button-free": free_border(A),
        "slot": slot_ground(A),
        "pill": pill(free_border(A)),
        "gryphon": end_cap(A, "ui-hud-actionbar-gryphon-left-c60-2x"),
        "wyvern": end_cap(A, "ui-hud-actionbar-wyvern-left-c60-2x"),
        "keyring-up": keyring(A, False),
        "keyring-down": keyring(A, True),
        "keyring-hover": keyring_light(A),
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
    files["modern-player"], files["modern-target"] = modern_big(A, True), modern_big(A, False)
    for name, piece in (("elite", "gold"), ("rare", "rare-silver")):
        files["modern-" + name] = modern_big(A, False, "ui-hud-unitframe-target-portraiton-boss-%s-c60" % piece)
    files["modern-status"] = status(files["modern-player"])
    files["modern-name"] = name_strip()
    files["modern-pet"] = modern_small(A, (24, 23.5), 112.5, ((22, 28), (30, 36)), 16)
    files["modern-tot"] = modern_small(A, (24, 23), 118.5, ((16, 22), (24, 30)), 17.5)
    files["modern-party"] = modern_small(A, (25, 24), 114.5, ((11, 17), (19, 25)), 16)
    files["modern-fill"] = gray(A.file("hud/uiunitframe").crop((696, 240, 812, 255))).resize((128, 32), Image.LANCZOS)
    files["plate-back"], files["plate-rim"] = dragonui("plate-back", 256, 32, 8), dragonui("plate-rim", 256, 32, 8)
    files["plate-edge"] = hollow(files["plate-back"])
    files["levelup-shade"], files["levelup-line"] = dragonui("levelup-shade", 256, 128), dragonui("levelup-line", 512, 8)
    files["swing-frame"] = onto(dragonui("swing-frame", 474, 41, 16), 512, 64)
    for hand in ("main", "off", "ranged"):
        files["swing-" + hand] = dragonui("swing-" + hand, 512, 32, 6)
    files["swing-tint"] = bare_stone(files["swing-main"])
    files["swing-pip"] = dragonui("swing-pip", 16, 64)
    files["resource-back"], files["resource-rim"] = (onto(dragonui("resource-" + n, 264, 32), 512, 32) for n in ("back", "rim"))
    files["resource-fill"] = dragonui("resource-fill", 512, 32)
    files["map-pins"] = dragonui("map-pins", 256, 128)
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
                       ("socials", "guildcommunities"), ("world", "globe"), ("mainmenu", "shop"), ("help", "gamemenu"),
                       ("professions", "professions"), ("honor", "legacy"), ("groupfinder", "groupfinder")):
        for state in ("up", "down", "disabled"):
            files["micro-%s-%s" % (name, state)] = micro(A, icon, state)
    files["bag-lock"], files["bag-unlock"] = lock(A, True), lock(A, False)
    files["bag-gear"] = gear(A)
    files["bag-people"] = people(A)
    files["bag-mouse"] = mouse(A)
    files["bag-ground"] = bag_ground(A)
    for ring in ("runes", "line", "rays", "leaves"):
        files["ring-" + ring] = map_ring(ring)
        if ring != "line":
            files["edge-" + ring], files["edge-%s-corner" % ring] = bar_edge(ring), bar_corner(ring)
    files["bubble"], files["bubble-tail"] = bubble(), bubble_tail()
    files["group-tab"], files["group-tab-soft"] = group_tab(), group_tab(True)
    files["micro-rim"] = micro_rim(A)
    files["micro-hover"] = micro(A, None, "up")
    for state in ("up", "down"):
        files["micro-keyring-" + state] = micro(A, "keyring", state)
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
    print(len(make(Atlas(os.path.join(root, "data", "art", "interface", "foreverui"), out), os.path.join(out, "art"))), "files")
