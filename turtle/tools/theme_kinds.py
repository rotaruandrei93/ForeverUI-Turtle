"""What the themes are made of: how each draws a bar, a ring, a corner, the end of the main bar and so on. Where all
that goes is in theme_art.py; all sizes are pixels of the client's file."""
import math, random
import numpy as np
from scipy.interpolate import CubicSpline
import sculpt
from relief import Relief, bark, iron, leather, ramp, rough, root, steel

SHIFT = 0                  # another way to draw the same
CELL, RAIL = 48, 12        # a piece of the edge, and how far from its outer side the frame's metal is
M = 10                     # drawn beyond each side, and cut off


def line(points):
    """many points along straight pieces, and their length"""
    p = np.array(points, float)
    d = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(p[:, :2], axis=0).T))])
    t = np.linspace(0, d[-1], max(8, int(d[-1] * 2.2)))
    return np.stack([np.interp(t, d, p[:, 0]), np.interp(t, d, p[:, 1])], 1), d[-1]


def rounded(cx, cy, w, h, r):
    """the way around a box, from its upper left"""
    out = []
    for x, y, a in ((cx - w + r, cy - h + r, 180), (cx + w - r, cy - h + r, 270), (cx + w - r, cy + h - r, 0), (cx - w + r, cy + h - r, 90)):
        out += [(x + r * math.cos(math.radians(a + b)), y + r * math.sin(math.radians(a + b))) for b in range(0, 91, 15)]
    return out + out[:1]


def arc(cx, cy, r, a1, a2):
    return [(cx + r * math.cos(math.radians(a)), cy + r * math.sin(math.radians(a))) for a in np.linspace(a1, a2, int(abs(a2 - a1) / 3) + 2)]


PAGE = (89.6, 103)          # on a statue: where the bar's page number and its arrows are


def hole(R, x, y, inside, color, z, stone=False):
    """a dark ground for the page number. inside: more than 0 within, 1 where its edge ends"""
    at, X, Y = R.window(x - 12, y - 16, x + 12, 125)
    d = inside(X, Y)
    n = rough(X * .35, Y * .35, 1)
    fine = rough(X * 1.3, Y * 1.3, 2)
    if stone:
        crack = np.clip(1 - np.abs(rough(X * .11 + 3, Y * .11, 3) - .5) * 70, 0, 1)
        c = np.array(color, float) * (.62 + .75 * n + .25 * fine)[..., None] * (1 - .5 * crack)[..., None]
        moss = np.clip((rough(X * .2, Y * .2 + 5, 4) + (Y - y) * .012 - .62) * 7, 0, 1)[..., None]
        c = c * (1 - moss) + np.array((62, 74, 38)) * moss
        # an edge that catches the light, the middle a little deeper
        h = z + np.minimum(d, 1) * 2.0 - np.clip(d - 1.15, 0, .25) * 3.2 + (n - .5) * .8 + (fine - .5) * .35 - crack * .4
        c = c * np.where(d > 1.3, .62, 1)[..., None]
    else:
        c = np.array(color, float) * (.6 + .8 * n)[..., None]
        h = z - np.clip(d, 0, .4) * 4
    R.lay(at, h, d > 0, c, .12)


def smooth(points, n=160):
    p = np.array(points, float)
    return CubicSpline(np.arange(len(p)), p)(np.linspace(0, len(p) - 1, n))


def spiral(cx, cy, r1, r2, a1, a2, n, before=(), k=.7):
    f = np.linspace(0, 1, n)
    a, r = np.radians(a1 + (a2 - a1) * f), r1 + (r2 - r1) * f ** k
    return list(before) + list(zip(cx + r * np.cos(a), cy + r * np.sin(a)))


# =================================================================== wildwood

class Wildwood:
    tone = ((12, 8, 5), (66, 43, 25), (136, 98, 60), (216, 176, 116))
    # dragons: that of the elite in warm wood, of the rare in birch; and their eyes
    hides = (((20, 11, 6), (92, 53, 26), (176, 112, 54), (246, 200, 128)), ((16, 18, 17), (82, 86, 80), (168, 172, 160), (244, 246, 236)))
    eyes = ((255, 196, 60), (120, 235, 255))
    core, dusk, earth, paper = (150, 205, 70), (.88, 1.12, .55), (.62, .80, .36), (.88, .97, .80)       # the way of a flight; what grounds are multiplied with
    gap = 0

    def __init__(self, R, seed=1):
        self.R, self.r = R, random.Random(seed + SHIFT * 100)

    def strand(self, points, size=1.0, strands=2, taper=(1, 1), closed=False, turns=None):
        """roots twisted around each other. taper: how thick the ends are"""
        p, long = line(points)
        n = len(p)
        t = np.linspace(0, 1, n)
        dx, dy = np.gradient(p[:, 0]), np.gradient(p[:, 1])
        l = np.hypot(dx, dy) + 1e-9
        turns = turns or max(1, round(long / (15 * size)))
        for s in range(strands):
            phase = s * 2 * math.pi / strands + self.r.random() * 0.7
            w = t * turns * 2 * math.pi + phase
            amp = 0.62 * size
            wob = 0 if closed else 0.35 * size * np.sin(t * long / 6.5 + phase * 3)
            off = amp * np.sin(w) + wob
            rad = size * (0.95, 0.72, 0.5)[s] * (1 + 0.10 * np.sin(t * long / 3 + phase))
            if not closed:
                rad = rad * np.interp(t, (0, 0.5, 1), (taper[0], 1, taper[1]))
            self.R.tube(np.stack([p[:, 0] - dy / l * off, p[:, 1] + dx / l * off, 0.6 + amp * np.cos(w), np.maximum(rad, 0.18)], 1),
                        bark, self.r.randrange(90))

    def leaves(self, x, y, angle, n, size, spread=2.2, z=1.8):
        for i in range(n):
            a = angle + (i - (n - 1) / 2) * spread / max(1, n - 1) + self.r.uniform(-.26, .26)
            kind = self.r.random()
            wide, long = (.30, 1.18) if kind < .22 else (.52, .84) if kind > .74 else (.42, 1)
            self.R.leaf(x + self.r.uniform(-.7, .7), y + self.r.uniform(-.7, .7), a, size * long * self.r.uniform(.62, 1.14),
                        z=z + self.r.random() * 1.6, tone=self.r.random(), wide=wide)

    def tendril(self, x, y, angle, size, z=1.6):
        """a thin shoot that curls at its end"""
        way = self.r.choice((-1, 1))
        pts, a = [(x, y)], angle
        for i in range(15):
            a += way * (.05 + i * .055)
            step = size * .17 * (1 - i * .045)
            pts.append((pts[-1][0] + math.cos(a) * step, pts[-1][1] + math.sin(a) * step))
        p = smooth(pts, 60)
        t = np.linspace(0, 1, 60)
        self.R.tube(np.stack([p[:, 0], p[:, 1], z + 0 * t, size * .055 * (1.1 - .7 * t) + .16], 1), self.shoot, self.r.randrange(90))

    @staticmethod
    def shoot(u, v, seed):
        n = rough(u * .6 + seed, v * 2, 1)
        return ramp(n, (52, 66, 20), (112, 132, 46)), (n - .5) * .1, .2

    def blossom(self, x, y, size, z=4.0):
        """small and pale"""
        first = self.r.uniform(0, 1.2)
        for i in range(5):
            self.R.leaf(x, y, first + i * 2 * math.pi / 5, size, z=z, tone=.75, wide=.46, colors=((120, 112, 92), (190, 184, 160), (232, 228, 206), (250, 248, 234)))
        self.R.tube([(x - .01, y, z + size * .25, size * .22), (x + .01, y, z + size * .25, size * .22)], lambda u, v, s: (np.zeros(u.shape + (3,)) + np.array((206., 156, 44)), 0 * u, .2))

    def growth(self, x, y, angle, size, z=1.8):
        """what grows at a place: never the same twice"""
        n = self.r.choice((1, 1, 2, 2, 3, 3, 4, 5))
        if self.r.random() < .30: self.tendril(x, y, angle + self.r.choice((-.9, .9)), size * 1.5, z)
        self.leaves(x, y, angle, n, size * self.r.uniform(.7, 1.2), .5 + n * .55, z)
        if size > 5 and self.r.random() < .13: self.blossom(x + math.cos(angle) * size * .4, y + math.sin(angle) * size * .4, size * .34, z + 2.6)

    def crest(self, x, y, size, side=-1):
        """where a frame begins: amber among leaves"""
        self.leaves(x, y, -2.3 if side < 0 else -0.8, 6, size * .62, 3.9)
        self.leaves(x, y + size * .1, 2.0, 2, size * .5, 1.4)
        for a, l, w, dx in ((-1.75, .62, .20, 0), (-1.18, .46, .155, .16), (-2.45, .42, .145, -.13)):
            self.R.gem(x + dx * size, y + size * .16, a, size * l, size * w, z=3.4 + size * .1, color=(255, 160, 44), seed=self.r.randrange(50))

    def corner(self, x, y, angle, size): self.leaves(x, y, angle, 4, size, 3.2)
    def sprig(self, x, y, angle, size): self.growth(x, y, angle, size)

    def patch(self, x, y, out, kind):
        """for growth(): a place on an edge whose outer side is that way"""
        c, s, r = math.cos(out), math.sin(out), self.r
        for i in range((3, 4, 5, 3)[kind]):
            d = r.uniform(-7.5, 7.5)
            side = r.choice((1, 1, 1, -1))
            self.leaves(x - s * d, y + c * d, out + (0 if side > 0 else math.pi) + r.uniform(-.9, .9), r.choice((1, 2, 3, 3)), r.uniform(4.5, 8.2), r.uniform(1.2, 2.6))
        if kind != 1: self.leaves(x - s * 4, y + c * 4, out + r.uniform(-.6, .6), 2, 6, 1.6, 2.4)
        if kind in (0, 2): self.tendril(x - s * 4, y + c * 4, out + r.uniform(-.8, .8), 9)
        if kind == 1: self.blossom(x + c * 2, y + s * 2, 2.6)
        if kind == 3: self.tendril(x, y, 1.4, 10); self.tendril(x - s * 4, y + c * 4, out - .7, 8)

    def ring(self, x, y, r, a1, a2, size):
        self.strand(arc(x, y, r, a1, a2), size, 3, (.45, .45))
        a = a1 + self.r.uniform(8, 24)
        while a < a2 - 8:
            here = a
            a += (34 if r < 40 else 21) * self.r.uniform(.45, 1.6)
            c, s = math.cos(math.radians(here)), math.sin(math.radians(here))
            self.sprig(x + (r + size * .8) * c, y + (r + size * .8) * s, math.atan2(s, c) + self.r.uniform(-.9, .9), size * self.r.uniform(2.8, 4.6))

    def rail(self, points, size, ends=(1, .2)):
        self.strand(points, size, 2, ends)
        p, long = line(points)
        d = self.r.uniform(6, 14)
        while d < long - 5:
            i = min(len(p) - 2, int(d / long * len(p)))
            a = math.atan2(p[i + 1, 1] - p[i, 1], p[i + 1, 0] - p[i, 0])
            self.sprig(p[i, 0], p[i, 1], a + self.r.choice((-.75, -.75, .6)) + self.r.uniform(-.3, .3), size * self.r.uniform(3.2, 5.2) * (1 - .35 * d / long))
            d += 15 * self.r.uniform(.4, 1.8)

    def band(self, way, i):
        """along a piece of a window's edge: what leaves it is where the next one goes on"""
        p, long = line(way)
        n = len(p)
        d = np.linspace(0, long, n) - M
        dx, dy = np.gradient(p[:, 0]), np.gradient(p[:, 1])
        l = np.hypot(dx, dy) + 1e-9
        for turns, phase, rad, amp in ((2, 0, 1.25, .85), (2, math.pi, 1.0, .85), (3, 0, .6, 1.25)):
            w = d / CELL * turns * 2 * math.pi + phase
            off = amp * np.sin(w)
            self.R.tube(np.stack([p[:, 0] - dy / l * off, p[:, 1] + dx / l * off, .8 + amp * np.cos(w), rad * (1 + .12 * np.sin(d / CELL * 4 * math.pi))], 1),
                        bark, 3 + turns + int(phase))
        if len(way) == 2:
            a = math.atan2(way[1][1] - way[0][1], way[1][0] - way[0][0])
            out = {0: math.pi, 1: 0, 2: -math.pi / 2, 3: math.pi / 2}[i]
            for t, turn, size in ((.30, .8, 6.2), (.72, 2.3, 5.0)):
                x, y = way[0][0] + (way[1][0] - way[0][0]) * t, way[0][1] + (way[1][1] - way[0][1]) * t
                self.sprig(x, y, out + (turn - math.pi / 2) * (1 if i in (1, 2) else -1), size)
            return
        x, y = way[1]
        right, low = i in (5, 7), i in (6, 7)
        a = math.atan2(1 if low else -1, 1 if right else -1)
        if i == 4:
            self.leaves(x, y, a, 7, 10.5, 4.6)
            self.leaves(x + 10, y - .5, -.7, 3, 7, 1.8)
            self.leaves(x - .5, y + 10, 2.3, 3, 7, 1.8)
            self.crest(x + .5, y + .5, 13)
        elif i == 5:                                             # (inside is the button that closes)
            self.leaves(x, y, a, 4, 8, 2.4)
        elif i == 6:
            self.leaves(x, y, a, 5, 9, 3.6)
            self.leaves(x + 9, y, .8, 2, 6, 1.2)
        else:
            self.leaves(x, y, a, 7, 10.5, 4.8)
            self.leaves(x - 11, y, 2.4, 3, 7, 1.8)
            self.leaves(x, y - 11, -.8, 3, 7, 1.8)

    def box(self, x, y, w, h):
        self.strand(rounded(x, y, w, h, 2.6), .78, 2, closed=True, turns=8)
        self.leaves(x - w + .6, y - h + .6, -2.36, 3, 4.0, 2.4)
        self.leaves(x + w - .6, y + h - .6, .78, 3, 4.0, 2.4)

    face = plant = ((7, 11, 4), (30, 47, 15), (66, 98, 30), (138, 176, 74))

    def wind(self, x, y, angle):
        """a vine that comes over a body from below and goes under it again"""
        c, s = math.cos(angle), math.sin(angle)
        self.strand([(x + c * u - s * v, y + s * u + c * v) for u, v in ((-3.4, -4.6), (-1.6, -1.6), (1.2, 1.4), (3.2, 4.6))], .7, 2, (.5, .5))
        self.leaves(x + c * 1.2 - s * 1.4, y + s * 1.2 + c * 1.4, angle + .8, 2, 3.4, 1.8)
    def thorn(self, x, y, i): self.leaves(x, y, -1.2 + .45 * i, 3, 4.4, 2.2)

    def trim(self, way, closed, r):
        """around a small thing: buttons, tabs, boxes"""
        pts = []
        for a, b, c in zip(way[-1:] + way[:-1] if closed else [None] + way[:-1], way, way[1:] + way[:1] if closed else way[1:] + [None]):
            if a is None or c is None: pts.append(b); continue
            b_, u, v = np.array(b, float), np.array(a, float) - b, np.array(c, float) - b
            u, v = b_ + u / np.hypot(*u) * r * 2.6, b_ + v / np.hypot(*v) * r * 2.6
            pts += [tuple(u * (1 - t) ** 2 + b_ * 2 * t * (1 - t) + v * t * t) for t in np.linspace(0, 1, 6)]
        self.strand(pts + pts[:1] if closed else pts, r, 2, closed=True)
        turns = way if closed else way[1:-1]
        much = [3, 0, 3, 1] if self.r.random() < .5 else [2, 1, 4, 0]
        if self.r.random() < .5: much = much[1:] + much[:1]
        mx, my = sum(p[0] for p in way) / len(way), sum(p[1] for p in way) / len(way)
        for i, (x, y) in enumerate(turns):
            n = much[i % 4]
            if n: self.leaves(x, y, math.atan2(y - my, (x - mx) * .7), n, r * self.r.uniform(3.9, 5.0), .8 * n)
        w, h = (max(p[k] for p in way) - min(p[k] for p in way) for k in (0, 1))
        if closed and max(w, h) < 1.5 * min(w, h):
            # (long ones are stretched by the client: nothing in their middle)
            for i, (a, b) in enumerate(zip(way, way[1:] + way[:1])):
                if self.r.random() < .5:
                    t = self.r.uniform(.25, .75)
                    self.growth(a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t, math.atan2(b[1] - a[1], b[0] - a[0]) + self.r.choice((-.8, .8)), r * 2.6)

    def button(self, x, y, half, k=1.0):
        self.strand(rounded(x, y, half, half, 4 * k), 1.22 * k, 3, closed=True, turns=9)
        much = [(4, 6.0), (3, 5.2), (2, 4.2), (1, 3.6)]
        self.r.shuffle(much)
        for side in range(4):
            if self.r.random() < .55:
                t, a = self.r.uniform(-.6, .6) * half, side * math.pi / 2
                self.growth(x + math.cos(a) * half - math.sin(a) * t, y + math.sin(a) * half + math.cos(a) * t, a + self.r.choice((-1.1, 1.1)), 3.6 * k)
        for (cx, cy, a), (n, s) in zip(((-1, -1, -2.36), (1, 1, .78), (1, -1, -.78), (-1, 1, 2.36)), much):
            self.leaves(x + cx * (half - 1.0 * k), y + cy * (half - 1.0 * k), a, n, s * k, 3.0 if n > 2 else 1.3)

    def rope(self, points, wide, z, strands, turns, ends=(1, .1), apart=.62, thick=.40):
        """a thick stem of many roots"""
        p = smooth(points, 300)
        t = np.linspace(0, 1, len(p))
        dx, dy = np.gradient(p[:, 0]), np.gradient(p[:, 1])
        l = np.hypot(dx, dy) + 1e-9
        w = wide * np.interp(t, (0, .25, .6, 1), (ends[0], 1, .72, ends[1]))
        for i in range(strands):
            a = t * turns * 2 * math.pi * self.r.uniform(.90, 1.10) + i * 2 * math.pi / strands + self.r.uniform(-.3, .3)
            off = np.sin(a) * w * apart
            q = w * thick * self.r.uniform(.72, 1.25) * (1 + .12 * np.sin(t * 23 + i * 2) + .07 * np.sin(t * 51 + i))
            self.R.tube(np.stack([p[:, 0] - dy / l * off, p[:, 1] + dx / l * off, z + np.cos(a) * w * .5, np.maximum(q, .25)], 1), root if wide > 3 else bark, self.r.randrange(90))
        return p

    def statue(self):
        """the end of the bar: a root that curls up into itself, and young ones beside it"""
        r = self.r
        stem = self.rope(spiral(47, 60, 43, 4.5, 62, 850, 26, ((101, 136), (86, 119)), .62), 9.0, 10, 8, 3.4)
        low = self.rope(spiral(20, 106, 14.5, 2.2, 60, 610, 16, ((92, 132), (62, 126), (40, 125))), 4.6, 17, 5, 5)
        high = self.rope(spiral(90, 62, 12.5, 1.8, 120, -400, 16, ((86, 122), (88, 102), (80, 84))), 3.9, 8, 5, 5)
        for way in (((98, 122), (74, 110), (54, 112), (32, 103), (13, 84), (7, 58), (15, 30)), ((94, 116), (74, 104), (64, 86), (72, 66), (77, 44), (64, 26), (50, 13))):
            self.rope(way, 1.5, 21, 2, 9, (1, .3), .42, .72)
        for p, n, size, end in ((stem, 22, 8, .74), (low, 7, 5.6, .8), (high, 7, 5.6, .8)):
            for _ in range(n):
                k = min(len(p) - 2, int(r.uniform(.12, end) * len(p)))
                a = math.atan2(p[k + 1, 1] - p[k, 1], p[k + 1, 0] - p[k, 0])
                self.growth(p[k, 0] + r.uniform(-4, 4), p[k, 1] + r.uniform(-4, 4), a + r.choice((-1, 1)) * r.uniform(.5, 1.6), size * r.uniform(.6, 1.3), 24)
        for x, y, a, n, size in ((47, 13, -1.6, 6, 11), (12, 36, -2.4, 5, 10), (92, 49, -1.0, 4, 8), (5, 96, 2.8, 4, 8), (68, 112, -1.2, 3, 7)):
            self.leaves(x, y, a, n, size, 3.4, z=25)
        self.tendril(66, 24, -.9, 12, 24); self.tendril(6, 66, -2.6, 11, 24)
        self.blossom(18, 34, 3.6, 34); self.blossom(56, 11, 3.0, 34); self.blossom(76, 92, 3.0, 34)
        # a hollow in the wood
        (x, y), (w, h) = PAGE, (7.4, 11.6)
        hole(self.R, x, y, lambda X, Y: 1 - np.hypot((X - x) / w, (Y - y) / h), (20, 12, 7), 50)
        way = [(x + w * math.cos(a), y + h * math.sin(a)) for a in np.linspace(0, 2 * math.pi, 50)]
        p, _ = line(way)
        for k, thick, o in ((0, 1.9, .4), (2.4, 1.3, 1.5)):
            t = np.linspace(0, 2 * math.pi, len(p))
            f = 1 + (o + .5 * np.sin(t * 5 + k)) / 11
            self.R.tube(np.stack([x + (p[:, 0] - x) * f, y + (p[:, 1] - y) * f, 51 - .5 * k + 0 * t, thick * (1 + .15 * np.sin(t * 4 + k))], 1), bark, 11 + int(k))
        self.leaves(x - 5.5, y - 9.5, -2.4, 3, 5.4, 2.6, z=53)
        self.leaves(x + 6, y + 9, .5, 2, 4.4, 1.6, z=53)


# =================================================================== crypt

class Crypt:
    """what is left of warriors: blackened iron, notched blades, leather, and here and there a skull"""
    tone = ((7, 7, 8), (36, 36, 39), (84, 82, 82), (164, 158, 150))
    small = None
    hides = (((10, 9, 9), (46, 42, 42), (104, 94, 90), (190, 176, 164)), ((8, 11, 15), (48, 60, 74), (112, 130, 146), (206, 220, 230)))
    eyes = ((255, 96, 40), (90, 200, 255))
    core, dusk, earth, paper = (214, 192, 174), (1.0, .92, .88), (.68, .61, .58), (.93, .86, .82)
    gap, plant = 9, None
    grit, metal, point, bind = 1, iron, steel, leather       # how worn; what bars, points and bindings are made of
    ridge = .66

    def __init__(self, R, seed=1):
        self.R, self.r = R, random.Random(seed + SHIFT * 100)
        R.grit = self.grit

    @staticmethod
    def mat(m): return m.__func__ if hasattr(m, "__func__") else m

    def wind(self, x, y, angle):
        """a binding all the way round a body"""
        c, s = math.cos(angle), math.sin(angle)
        for i in range(4):
            d, lean = (i - 1.5) * 1.15, self.r.uniform(-.7, .7)
            self.R.tube([(x + c * (d + lean * k * .5) - s * k * 9, y + s * (d + lean * k * .5) + c * k * 9, 1 + .8 * math.sqrt(1 - k * k), .72) for k in np.linspace(-1, 1, 11)], self.mat(self.bind), self.r.randrange(90))
    def thorn(self, x, y, i): pass

    def head(self):
        if Crypt.small is None: Crypt.small = sculpt.fallen(260, 0, 6, 0, 0)
        return Crypt.small

    def bar(self, a, b, r, z=0.6, ends=(1, 1)):
        """forged: a flat ridge, uneven, with notches"""
        p, long = line((a, b))
        d = np.linspace(0, long, len(p))
        s = self.r.randrange(90)
        w = r * (1 + .26 * (rough(d * .55 + s, d * 0 + 2, 1) - .5)) * np.interp(d / max(long, .1), (0, .5, 1), (ends[0], 1, ends[1]))
        for _ in range(int(long / 13 + self.r.random())):
            w = w * (1 - self.r.uniform(.12, .34) * np.exp(-((d - self.r.uniform(1, max(1.1, long - 1))) / self.r.uniform(.25, .6)) ** 2))
        self.R.tube(np.stack([p[:, 0], p[:, 1], z + 0 * d, w], 1), self.mat(self.metal), s, flat=.9, edge=self.ridge)

    def strap(self, x, y, angle, r, n=4):
        """leather around the iron"""
        c, s = math.cos(angle), math.sin(angle)
        for i in range(n):
            d, lean = (i - (n - 1) / 2) * r * .66, self.r.uniform(-.3, .3)
            pts = [(x + c * d - s * k * r * 1.2 + c * lean * k * r, y + s * d + c * k * r * 1.2 + s * lean * k * r, .8 + r * .95 * math.sqrt(max(0, 1 - k * k)), r * .42) for k in np.linspace(-1, 1, 9)]
            self.R.tube(pts, self.mat(self.bind), self.r.randrange(90))

    def collar(self, x, y, angle, r):
        """an iron clamp, held by a rivet"""
        c, s = math.cos(angle), math.sin(angle)
        for d in (-.8, .8):
            self.R.tube([(x + c * d * r - s * k * r * 1.45, y + s * d * r + c * k * r * 1.45, 1.0 + r * .5 * (1 - k * k), r * .50) for k in np.linspace(-1, 1, 7)], self.mat(self.metal), self.r.randrange(90), edge=.7)
        self.rivet(x, y, r * .62, 1.2 + r * .5)

    def rivet(self, x, y, r, z=1.4):
        self.R.tube([(x - .02, y, z, r), (x + .02, y, z, r)], self.mat(self.point), self.r.randrange(90))

    def spike(self, x, y, angle, long, r, z=.9, bent=.25):
        c, s, b = math.cos(angle), math.sin(angle), self.r.uniform(-bent, bent) * long
        t = np.linspace(0, 1, 24)
        self.R.tube(np.stack([x + c * long * t - s * b * t * t, y + s * long * t + c * b * t * t, z + 0 * t, r * (1 - t) ** .8 + .05], 1), self.mat(self.point), self.r.randrange(90), edge=.75)

    def mark(self, x, y, angle, r):
        """what there is at a place along a bar"""
        kind = self.r.random()
        if kind < .42: self.strap(x, y, angle, r, self.r.choice((3, 4, 5, 6)))
        elif kind < .72: self.collar(x, y, angle, r)
        else:
            for k in range(self.r.choice((1, 1, 2))): self.spike(x + math.cos(angle) * k * r * 2, y + math.sin(angle) * k * r * 2, angle + self.r.choice((-1, 1)) * self.r.uniform(1.1, 1.9), r * self.r.uniform(2.0, 3.6), r * .75)

    def chain(self, x, y, n):
        """hangs from the edge; its last link is broken"""
        for i in range(n):
            k = y + 1.6 + i * 2.5
            wide = .95 if i % 2 == 0 else .28
            pts = [(x + wide * math.cos(b) + .25 * i, k + 1.6 * math.sin(b), 1.6 + .3 * math.sin(b * 2 + i), .42) for b in np.linspace(-1.6, 4.7 if i < n - 1 else 2.6, 22)]
            self.R.tube(pts, self.mat(self.metal), self.r.randrange(90))

    def patch(self, x, y, out, kind):
        """for growth(): a place on an edge whose outer side is that way"""
        c, s, r = math.cos(out), math.sin(out), 1.8
        at = lambda d: (x - s * d, y + c * d)
        way = out + math.pi / 2
        if kind == 0:
            for d in (-4.6, -1.2, 2.4, 5.4): self.spike(*at(d), out + self.r.uniform(-.35, .35), self.r.uniform(3.6, 7.0), 1.35, 1.0)
            self.bar(at(-7), at(7), r * .9, 1.3)
            for d in (-6, 0.6, 6): self.rivet(*at(d), 1.0, 2.6)
        elif kind == 1:
            self.strap(x, y, way, r * 1.1, 9)
            # the end of the strap, loose
            self.R.tube([(x + .5, y + 1, 2.4, .8), (x + 1.4, y + 4, 2.2, .8), (x + .6, y + 7, 1.8, .7), (x + 1.3, y + 9, 1.5, .35)], self.mat(self.bind), 7)
        elif kind == 2:
            self.collar(*at(-3), way, r); self.collar(*at(3), way, r)
            self.chain(x, y, 4)
        else:
            self.bar(at(-6), at(6.5), r * 1.35, 1.0, (.7, .8))
            for d in (-4, 4.4): self.rivet(*at(d), 1.1, 2.4)
            self.spike(*at(0), out + .25, 8, 1.5, .9); self.spike(*at(-1.6), out - .5, 5, 1.2, .8)

    def crest(self, x, y, size, side=-1):
        for a in (-2.75, -2.1, -1.45, -.85, -.3):
            self.spike(x + math.cos(a) * size * .2, y + math.sin(a) * size * .2, a + self.r.uniform(-.12, .12), size * self.r.uniform(.44, .62), size * .10, 1.0, .12)
        self.R.stamp(self.head(), x, y + size * .06, size * .72, z=2.0)

    def corner(self, x, y, angle, size):
        for d, k in ((0, 1), (-.75, .62), (.75, .62)): self.spike(x, y, angle + d, size * .62 * k, size * .15, 1.3, .1)
        self.rivet(x, y, size * .15, 1.6)
    def sprig(self, x, y, angle, size): self.mark(x, y, angle, size * .28)

    def ring(self, x, y, r, a1, a2, size):
        """plates hammered around a ring, with thorns"""
        a = a1
        while a < a2 - 2:
            step = min(a2 - a, math.degrees(size * self.r.uniform(6, 13) / r))
            if a2 - a - step < 8: step = a2 - a
            t = np.linspace(a + .4, a + step - .4, 40)
            q = np.radians(t)
            w = size * (.96 + .24 * (rough(t * .35 + a, t * 0 + 1, 2) - .5) * 2) * np.minimum(1, .72 + .28 * np.minimum(t - t[0], t[-1] - t) / 2)
            self.R.tube(np.stack([x + r * np.cos(q), y + r * np.sin(q), .5 + .5 * self.r.random() + 0 * t, w], 1), self.mat(self.metal), self.r.randrange(90), flat=.9, edge=self.ridge)
            c, s = math.cos(math.radians(a)), math.sin(math.radians(a))
            if a > a1 + 2:
                self.rivet(x + r * c, y + r * s, size * .42, 1.5)
                if self.r.random() < .75:
                    m = math.radians(a + self.r.uniform(.2, .8) * step)
                    self.spike(x + (r + size * .5) * math.cos(m), y + (r + size * .5) * math.sin(m), m + self.r.uniform(-.7, .7), size * self.r.uniform(1.8, 3.6), size * .62, .4)
            a += step

    def rail(self, points, size, ends=(1, 1)):
        """iron bars, one behind the other"""
        for a, b in zip(points, points[1:]):
            a, b = np.array(a, float), np.array(b, float)
            long, way = np.hypot(*(b - a)), math.atan2(*(b - a)[::-1])
            at = 0
            while at < long - .5:
                step = long - at if long - at < 38 * size else self.r.uniform(20, 36) * size
                p, q = a + (b - a) * at / long, a + (b - a) * (at + step) / long
                self.bar(tuple(p), tuple(q), size * 1.05, .4 + .4 * self.r.random())
                if at: self.mark(*p, way, size * 1.02)
                at += step

    def band(self, way, i):
        """along a piece of a window's edge: the next one goes on in the middle of a bar"""
        r = 1.7
        ends = [np.array(p, float) for p in way]
        if len(way) == 2:
            u = (ends[1] - ends[0]) / np.hypot(*(ends[1] - ends[0]))
            mid = (ends[0] + ends[1]) / 2
            a = math.atan2(u[1], u[0])
            for s in (-1, 1):
                self.r.seed(3)
                self.bar(tuple(mid + u * s * CELL / 2 - u * (CELL / 2 - .4)), tuple(mid + u * s * CELL / 2 + u * (CELL / 2 - .4)), r)
            self.collar(*mid, a, r)
            return
        c = ends[1]
        for e, z in ((ends[0], .4), (ends[2], .9)):
            u = (e - c) / np.hypot(*(e - c))
            self.r.seed(3)
            self.bar(tuple(c), tuple(c + u * (2 * (CELL - RAIL) - .4)), r, z)
        self.r.seed(i * 7 + 2)
        x, y = c
        right, low = i in (5, 7), i in (6, 7)
        sx, sy = (-1 if right else 1), (-1 if low else 1)
        out = math.atan2(-sy, -sx)
        if i == 4:
            self.strap(x + sx * 14, y, 0, r * 1.08, 6)
            self.strap(x, y + sy * 14, math.pi / 2, r * 1.08, 4)
            self.crest(x + sx * .5, y + sy * .5, 18)
            return
        self.strap(x + sx * 8.5, y, 0, r * 1.08, 4 if i == 5 else 6)
        self.collar(x, y + sy * 8.5, math.pi / 2, r)
        # spikes over the corner
        for d, long in ((0, 8.5 if i != 7 else 10.5), (-.62, 6), (.62, 6.6), (-1.15, 4), (1.15, 4.6))[:3 if i == 5 else 5]:
            self.spike(x + sx * .6, y + sy * .6, out + d, long, 1.35, 1.7, .12)
        self.rivet(x, y, 1.7, 2.2)

    def box(self, x, y, w, h):
        r = .85
        for a, b, z in (((x - w, y - h), (x - w, y + h), .4), ((x + w, y - h), (x + w, y + h), .4),
                        ((x - w, y - h), (x + w, y - h), .8), ((x - w, y + h), (x + w, y + h), .8)):
            self.bar(a, b, r, z)
        for sx in (-1, 1):
            for sy in (-1, 1): self.rivet(x + sx * w, y + sy * h, .95, 1.2)
        self.strap(x - w, y - h + 7, math.pi / 2, r, 4)
        self.spike(x + w, y - h, -.78, 3.2, .8); self.spike(x - w, y + h, 2.36, 3.0, .8)

    face = ((9, 3, 3), (40, 10, 8), (82, 24, 17), (150, 84, 62))

    def trim(self, way, closed, r):
        n = len(way)
        for i in range(n if closed else n - 1):
            self.bar(way[i], way[(i + 1) % n], r * .98, .4 + .4 * (i % 2))
        for i in range(n if closed else n - 1):
            if closed or i: self.rivet(*way[i], r * 1.02, .9 + r * .4)
        for i in range(self.r.choice((0, 1)) if closed else 0, n if closed else n - 1, self.r.choice((2, 2, 3))):
            j = i if closed else i + 1
            if not closed and j > n - 2: break
            a, b = np.array(way[j], float), np.array(way[(j + 1) % n], float)
            u = (b - a) / np.hypot(*(b - a))
            self.strap(*(a + u * r * self.r.uniform(3.6, 7)), math.atan2(u[1], u[0]), r * 1.04, self.r.choice((3, 4, 5)))

    def button(self, x, y, half, k=1.0):
        h, r = half, 1.32 * k
        for i, (a, b) in enumerate((((-1, -1), (-1, 1)), ((1, -1), (1, 1)), ((-1, -1), (1, -1)), ((-1, 1), (1, 1)))):
            self.bar((x + a[0] * h, y + a[1] * h), (x + b[0] * h, y + b[1] * h), r, .5 + .4 * (i > 1))
        sides = [0, 1, 2, 3]
        self.r.shuffle(sides)
        for side in sides[:self.r.choice((1, 2, 2, 3))]:
            a = side * math.pi / 2
            t = self.r.uniform(-.55, .55) * h
            X, Y = x + math.cos(a) * h - math.sin(a) * t, y + math.sin(a) * h + math.cos(a) * t
            if self.r.random() < .6: self.strap(X, Y, a + math.pi / 2, r * 1.02, self.r.choice((3, 4, 6)))
            else: self.collar(X, Y, a + math.pi / 2, r * .9)
        for cx, cy in ((-1, -1), (1, 1), (1, -1), (-1, 1)):
            X, Y = x + cx * h, y + cy * h
            if self.r.random() < .55: self.spike(X, Y, math.atan2(cy, cx) + self.r.uniform(-.3, .3), 4.2 * k, 1.1 * k, .9)
            self.rivet(X, Y, r * .95, 1.3)

    def blade(self, points, wide, z, barbs=2):
        """curved, notched, with hooks at its back"""
        r = self.r
        p = smooth(points)
        t = np.linspace(0, 1, len(p))
        w = wide * np.interp(t, (0, .18, .45, .8, 1), (.55, .8, 1, .62, .02))
        for _ in range(4): w = w * (1 - r.uniform(.06, .20) * np.exp(-((t - r.uniform(.2, .85)) / r.uniform(.005, .012)) ** 2))
        s = r.randrange(90)
        dx, dy = np.gradient(p[:, 0]), np.gradient(p[:, 1])
        l = np.hypot(dx, dy) + 1e-9
        self.R.tube(np.stack([p[:, 0], p[:, 1], z + 0 * t, w], 1), self.mat(self.point), s, flat=.75, edge=.62)
        for i in range(barbs):
            k, side = int((.30 + .5 * i / max(1, barbs) + r.uniform(-.05, .05)) * len(p)), r.choice((1, 1, -1))
            ux, uy, a = dx[k] / l[k], dy[k] / l[k], w[k]
            nx, ny = -uy * side, ux * side
            self.R.tube([(p[k, 0] + nx * a * n + ux * a * u, p[k, 1] + ny * a * n + uy * a * u, z - .3, a * q) for n, u, q in ((.3, 0, .62), (1.2, .7, .36), (1.75, 2.0, .04))], self.mat(self.point), s + i, flat=.75, edge=.7)

    def statue(self):
        """the end of the bar: a wing of blades, and one who fell under them"""
        H = (72, 104)
        for points, wide, z, barbs in ((((H), (50, 119), (26, 121), (3, 111)), 6.6, 2, 2), ((H, (46, 106), (22, 99), (4, 79)), 7.2, 6, 3), ((H, (47, 90), (23, 74), (13, 44)), 7.6, 10, 3),
                                       ((H, (55, 76), (39, 50), (39, 13)), 7.4, 7, 3), ((H, (68, 68), (62, 44), (72, 18)), 6.0, 4, 2), ((H, (82, 76), (87, 57), (100, 41)), 4.4, 3, 2)):
            self.blade(points, wide, z, barbs)
        self.bar((62, 116), (96, 110), 4.6, 12)
        self.bar((66, 100), (92, 90), 3.4, 11)
        self.plaque((40, 39, 41))
        self.R.stamp(sculpt.fallen(400), 64, 96, 41, z=26)

    def plaque(self, color):
        """what holds the page number"""
        (x, y), w, h = PAGE, 8.8, 14.5
        way = [(x - w, y - h * .55), (x, y - h), (x + w, y - h * .55), (x + w * .9, y + h * .6), (x, y + h * 1.25), (x - w * .9, y + h * .6)]
        A, B = np.array(way, float), np.roll(np.array(way, float), -1, 0)
        def inside(X, Y):
            d = np.full(X.shape, 1e3)
            for a, b in zip(A, B):
                u = (b - a) / np.hypot(*(b - a))
                d = np.minimum(d, (X - a[0]) * -u[1] + (Y - a[1]) * u[0])
            return d / 2.4
        hole(self.R, x, y, inside, (40, 39, 41), 22, stone=True)
        for a, b in zip(A, B): self.bar(tuple(a), tuple(b), 1.7, 24)
        for a in A: self.rivet(*a, 1.7, 25.5)
