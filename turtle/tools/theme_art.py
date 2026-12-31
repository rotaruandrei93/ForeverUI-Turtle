"""The themes: ForeverUI's own bars, frames and buttons, overgrown. "wildwood": roots, leaves and amber, an
old tree at each end of the bar. "crypt": bones, linen and candles. Everything is drawn here, on the shapes
that tools/skin.py made before (all sizes are pixels of the client's file, as there).

    python3 tools/theme_art.py <art/skin folder> [theme ...]
"""
import math, os, random, re, sys
from multiprocessing import Pool
import numpy as np
from PIL import Image, ImageChops, ImageDraw, ImageFilter
import art, sculpt
from relief import Relief, bark, bone, linen, ramp, rough

Z = 2
RING = (181, 45)
SMALL = {"pet": ((24, 23.5), 112.5, 20, 38), "tot": ((24, 23), 118.5, 14, 32), "party": ((25, 24), 114.5, 9, 27)}
BIG = ("frame", "frame-elite", "frame-rare", "frame-big", "frame-big-elite", "frame-big-rare",
       "modern-player", "modern-target", "modern-elite", "modern-rare")
PLAIN = ("reputation", "maxlevel", "pill", "level")          # only in the theme's tone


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


# =================================================================== wildwood

class Wildwood:
    tone = ((12, 8, 5), (66, 43, 25), (136, 98, 60), (216, 176, 116))

    def __init__(self, R, seed=1):
        self.R, self.r = R, random.Random(seed)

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
            a = angle + (i - (n - 1) / 2) * spread / max(1, n - 1) + self.r.uniform(-.16, .16)
            self.R.leaf(x + self.r.uniform(-.5, .5), y + self.r.uniform(-.5, .5), a, size * self.r.uniform(.72, 1.08),
                        z=z + self.r.random() * 1.6, tone=self.r.random())

    def crest(self, x, y, size, side=-1):
        """where a frame begins: amber among leaves"""
        self.leaves(x, y, -2.3 if side < 0 else -0.8, 6, size * .62, 3.9)
        self.leaves(x, y + size * .1, 2.0, 2, size * .5, 1.4)
        for a, l, w, dx in ((-1.75, .62, .20, 0), (-1.18, .46, .155, .16), (-2.45, .42, .145, -.13)):
            self.R.gem(x + dx * size, y + size * .16, a, size * l, size * w, z=3.4 + size * .1, color=(255, 160, 44), seed=self.r.randrange(50))

    def corner(self, x, y, angle, size): self.leaves(x, y, angle, 4, size, 3.2)
    def sprig(self, x, y, angle, size): self.leaves(x, y, angle, 2, size, 1.3)

    def ring(self, x, y, r, a1, a2, size):
        self.strand(arc(x, y, r, a1, a2), size, 3, (.45, .45))
        for a in np.arange(a1 + 24, a2 - 10, 47 if r < 40 else 31):
            a += self.r.uniform(-9, 9)
            c, s = math.cos(math.radians(a)), math.sin(math.radians(a))
            self.sprig(x + (r + size * .8) * c, y + (r + size * .8) * s, math.atan2(s, c) + self.r.choice((-.7, .7)), size * 3.4)

    def rail(self, points, size, ends=(1, .2)):
        self.strand(points, size, 2, ends)
        p, long = line(points)
        for d in np.arange(16, long - 6, 21):
            d += self.r.uniform(-4, 4)
            i = min(len(p) - 2, int(d / long * len(p)))
            a = math.atan2(p[i + 1, 1] - p[i, 1], p[i + 1, 0] - p[i, 0])
            self.sprig(p[i, 0], p[i, 1], a + self.r.choice((-.75, -.75, .6)), size * 4.0 * (1 - .35 * d / long))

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

    face = ((7, 11, 4), (30, 47, 15), (66, 98, 30), (138, 176, 74))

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
        mx, my = sum(p[0] for p in way) / len(way), sum(p[1] for p in way) / len(way)
        for i, (x, y) in enumerate(turns):
            if i % 2 == 0: self.leaves(x, y, math.atan2(y - my, (x - mx) * .7), 3, r * 4.6, 2.3)

    def button(self, x, y, half, k=1.0):
        self.strand(rounded(x, y, half, half, 4 * k), 1.22 * k, 3, closed=True, turns=9)
        for cx, cy, a, n, s in ((-1, -1, -2.36, 4, 5.6), (1, 1, .78, 3, 5.0), (1, -1, -.78, 2, 3.8), (-1, 1, 2.36, 1, 3.6)):
            self.leaves(x + cx * (half - 1.0 * k), y + cy * (half - 1.0 * k), a, n, s * k, 3.0 if n > 2 else 1.3)

    def statue(self):
        self.R.stamp(sculpt.spirit(620), 51.5, 64, 128)
        at = lambda X, Y: ((X + 1.77) / 3.1 * 128 - 12.5, (2.03 - Y) / 3.1 * 128)
        for X, Y, a, n, s in ((-.55, 1.06, -1.6, 4, 7), (-.80, 1.08, -2.2, 3, 6), (-1.16, .90, 3.0, 4, 7), (.56, .92, -1.0, 4, 7), (-.70, .70, -2.8, 2, 5.5),
                              (-.94, .80, -1.4, 2, 5), (.44, .62, .2, 2, 5), (-.36, .50, -1.9, 3, 6), (.10, .52, -1.4, 3, 5), (-.05, .50, -2.2, 2, 5)):
            self.leaves(*at(X, Y), a, n, s, 3.0, z=36)
        # ivy up the trunk
        p = [at(X, Y) for X, Y in ((-.52, -.70), (-.40, -.42), (-.44, -.16), (-.30, .08), (-.36, .30))]
        for (x, y), (x2, y2) in zip(p, p[1:]):
            for t in (0.1, .45, .8):
                self.leaves(x + (x2 - x) * t, y + (y2 - y) * t, self.r.choice((-.4, 3.4)) - .4, 1, 4.6, z=36)
        # a hollow in the wood
        (x, y), (w, h) = PAGE, (7.4, 11.6)
        hole(self.R, x, y, lambda X, Y: 1 - np.hypot((X - x) / w, (Y - y) / h), (20, 12, 7), 50)
        way = [(x + w * math.cos(a), y + h * math.sin(a)) for a in np.linspace(0, 2 * math.pi, 50)]
        p, _ = line(way)
        for k, r, o in ((0, 1.9, .4), (2.4, 1.3, 1.5)):
            t = np.linspace(0, 2 * math.pi, len(p))
            f = 1 + (o + .5 * np.sin(t * 5 + k)) / 11
            self.R.tube(np.stack([x + (p[:, 0] - x) * f, y + (p[:, 1] - y) * f, 51 - .5 * k + 0 * t, r * (1 + .15 * np.sin(t * 4 + k))], 1), bark, 11 + int(k))
        self.leaves(x - 5.5, y - 9.5, -2.4, 3, 5.4, 2.6, z=53)
        self.leaves(x + 6, y + 9, .5, 2, 4.4, 1.6, z=53)


# =================================================================== crypt

class Crypt:
    tone = ((11, 10, 10), (62, 56, 48), (138, 126, 102), (222, 210, 178))
    small = None

    def __init__(self, R, seed=1):
        self.R, self.r = R, random.Random(seed)

    def head(self):
        if Crypt.small is None: Crypt.small = sculpt.skull(260, 0, 4, jaw=.0)
        return Crypt.small

    def bone(self, a, b, r, z=0.6, bent=.3):
        """from knuckle to knuckle"""
        p, long = line((a, b))
        t = np.linspace(0, 1, len(p))
        rad = r * (0.74 + 0.30 * np.abs(2 * t - 1) ** 3)
        bend = np.sin(t * math.pi) * r * self.r.uniform(-bent, bent)
        dx, dy = (b[0] - a[0]) / long, (b[1] - a[1]) / long
        s = self.r.randrange(90)
        self.R.tube(np.stack([p[:, 0] - dy * bend, p[:, 1] + dx * bend, z + 0 * t, rad], 1), bone, s)
        for (x, y), e in ((a, -1), (b, 1)):
            for side in (-1, 1):
                x1, y1 = x - dy * side * r * .62, y + dx * side * r * .62
                self.R.tube([(x1 - dx * e * r * .5, y1 - dy * e * r * .5, z + .1, r * .86), (x1 + dx * e * r * .3, y1 + dy * e * r * .3, z + .1, r * .92)], bone, s + side)

    def wrap(self, x, y, angle, r, n=4):
        """linen around a bone"""
        c, s = math.cos(angle), math.sin(angle)
        for i in range(n):
            d = (i - (n - 1) / 2) * r * .62
            lean = self.r.uniform(-.25, .25)
            cx, cy = x + c * d, y + s * d
            pts = [(cx - s * k * r * 1.25 + c * lean * k * r, cy + c * k * r * 1.25 + s * lean * k * r, .7 + r * 1.05 * math.sqrt(max(0, 1 - k * k)), r * .42) for k in np.linspace(-1, 1, 9)]
            self.R.tube(pts, linen, self.r.randrange(90))

    def crest(self, x, y, size, side=-1):
        for a in (math.radians(28), math.radians(152)):
            c, s = math.cos(a) * size * .62, math.sin(a) * size * .62
            self.bone((x - c, y - s + size * .08), (x + c, y + s + size * .08), size * .085, z=.8)
        self.R.stamp(self.head(), x, y, size * .84, z=1.6)

    def corner(self, x, y, angle, size): self.wrap(x, y, angle, size * .26, 5)
    def sprig(self, x, y, angle, size): self.wrap(x, y, angle, size * .3, 3)

    def ring(self, x, y, r, a1, a2, size):
        """a spine"""
        step = math.degrees(size * 2.75 / r)
        n = int(abs(a2 - a1) / step)
        for i in range(n + 1):
            t = i / max(1, n)
            a = math.radians(a1 + (a2 - a1) * t)
            k = size * (0.72 + 0.28 * math.sin(math.pi * min(1, max(0, t))) ** .5)
            c, s = math.cos(a), math.sin(a)
            px, py = x + r * c, y + r * s
            seed = self.r.randrange(90)
            # the thorn outwards, bent back
            self.R.tube([(px + c * k * .5, py + s * k * .5, .8, k * .56), (px + c * k * 1.6 - s * k * .5, py + s * k * 1.6 + c * k * .5, .7, k * .40),
                         (px + c * k * 2.45 - s * k * 1.25, py + s * k * 2.45 + c * k * 1.25, .5, k * .12)], bone, seed)
            for side in (-1, 1):
                self.R.tube([(px - s * side * k * .15 - c * k * .9, py + c * side * k * .15 - s * k * .9, .4, k * .5),
                             (px - s * side * k * .55 + c * k * .75, py + c * side * k * .55 + s * k * .75, .55, k * .55)], bone, seed + 1)
            self.R.tube([(px - s * k * .8, py + c * k * .8, .9, k * .80), (px, py, 1.05, k * .68), (px + s * k * .8, py - c * k * .8, .9, k * .80)], bone, seed + 2)

    def rail(self, points, size, ends=(1, 1)):
        """bones, one behind the other, bound together"""
        for a, b in zip(points, points[1:]):
            a, b = np.array(a, float), np.array(b, float)
            long = np.hypot(*(b - a))
            n = max(1, round(long / (30 * size)))
            for i in range(n):
                p, q = a + (b - a) * (i + .03) / n, a + (b - a) * (i + .97) / n
                self.bone(tuple(p), tuple(q), size * 1.02)
                if i: self.wrap(*(a + (b - a) * i / n), math.atan2(*(b - a)[::-1]), size * 1.05, 4)

    def band(self, way, i):
        """along a piece of a window's edge: the next one goes on in the middle of a bone"""
        r = 1.75
        ends = [np.array(p, float) for p in way]
        if len(way) == 2:
            u = (ends[1] - ends[0]) / np.hypot(*(ends[1] - ends[0]))
            mid = (ends[0] + ends[1]) / 2
            a = math.atan2(u[1], u[0])
            for s in (-1, 1):
                self.r.seed(3)
                self.bone(tuple(mid + u * s * CELL / 2 - u * (CELL / 2 - 1)), tuple(mid + u * s * CELL / 2 + u * (CELL / 2 - 1)), r, bent=0)
            self.wrap(*mid, a, r * 1.08, 6)
            return
        c = ends[1]
        for e, z in ((ends[0], .4), (ends[2], .9)):
            u = (e - c) / np.hypot(*(e - c))
            self.r.seed(3)
            near = 1.2
            self.bone(tuple(c + u * near), tuple(c + u * (2 * (CELL - RAIL) - near)), r, z, 0)
        x, y = c
        right, low = i in (5, 7), i in (6, 7)
        sx, sy = (-1 if right else 1), (-1 if low else 1)
        if i in (4, 7):
            self.wrap(x + sx * 13, y, 0, r * 1.08, 5)
            self.wrap(x, y + sy * 13, math.pi / 2, r * 1.08, 5)
            self.crest(x + sx * .5, y + sy * .5, 19 if i == 4 else 16)
        else:
            self.wrap(x + sx * 7, y, 0, r * 1.08, 5)
            self.wrap(x, y + sy * 7, math.pi / 2, r * 1.08, 5)
            # a claw over the corner
            d = np.array([-sx, -sy]) / 1.414
            n = np.array([-d[1], d[0]])
            for k, long in ((-1, 6.5), (0, 8.5), (1, 6.5)):
                b = c - d * 1.5 + n * k * 2.0
                self.R.tube([(*(b), 2.0, 1.25), (*(b + d * long * .5 + n * k * 1.6), 2.4, .95), (*(b + d * long + n * k * 1.4), 1.2, .15)], bone, 40 + k)

    def box(self, x, y, w, h):
        r = .85
        for a, b, z in (((x - w, y - h + 1), (x - w, y + h - 1), .4), ((x + w, y - h + 1), (x + w, y + h - 1), .4),
                        ((x - w + 1, y - h), (x + w - 1, y - h), .9), ((x - w + 1, y + h), (x + w - 1, y + h), .9)):
            self.bone(a, b, r, z)
        self.wrap(x - w, y - h + 6, math.pi / 2, r, 3)
        self.wrap(x + w, y + h - 6, math.pi / 2, r, 3)

    face = ((5, 9, 12), (18, 37, 45), (36, 73, 86), (104, 156, 168))

    def trim(self, way, closed, r):
        n = len(way)
        for i in range(n if closed else n - 1):
            a, b = np.array(way[i], float), np.array(way[(i + 1) % n], float)
            u = (b - a) / np.hypot(*(b - a))
            self.bone(tuple(a + u * (r if closed or i else 0)), tuple(b - u * (r if closed or i < n - 2 else 0)), r, .4 + .5 * (i % 2), .1)
        for i in range(0, n if closed else n - 1, 2):
            j = i if closed else i + 1
            if not closed and j > n - 2: break
            a, b = np.array(way[j], float), np.array(way[(j + 1) % n], float)
            u = (b - a) / np.hypot(*(b - a))
            self.wrap(*(a + u * r * 4.2), math.atan2(u[1], u[0]), r * 1.04, 4)

    def button(self, x, y, half, k=1.0):
        h, r = half, 1.30 * k
        o = 1.3 * k
        self.bone((x - h - .3, y - h + o), (x - h, y + h - o), r, .5)
        self.bone((x + h, y - h + o), (x + h + .3, y + h - o), r, .5)
        self.bone((x - h + o, y - h), (x + h - o, y - h - .3), r, 1.1)
        self.bone((x - h + o, y + h + .3), (x + h - o, y + h), r, 1.1)
        for cx, cy in ((-1, -1), (1, 1)):
            self.wrap(x + cx * (h - 4.6 * k), y + cy * h, .0, r * 1.02, 4)
        self.wrap(x + h, y - h + 6.5 * k, math.pi / 2, r * 1.02, 3)

    def statue(self):
        self.R.stamp(sculpt.crypt(620), 49, 64, 128)
        # a gravestone
        (x, y), w = PAGE, 8.4
        def inside(X, Y):
            top = w - np.hypot(X - x, Y - (y - 4.5))
            return np.where(Y < y - 4.5, top, w - np.abs(X - x)) / 2.4
        hole(self.R, x, y, inside, (58, 60, 62), 46, stone=True)


THEMES = {"wildwood": Wildwood, "crypt": Crypt}


# ------------------------------------------------------------------- around windows

CELL, RAIL = 48, 12        # a piece of the edge, and how far from its outer side the frame's metal is
M = 10                     # drawn beyond each side, and cut off


def cell(T, draw):
    """one piece, as it is on the screen; draw(theme, how a place in the piece is on the canvas)"""
    R = Relief(CELL + 2 * M, CELL + 2 * M, 8)
    draw(T(R, 21), lambda x, y: (x + M, y + M))
    return R.shade(8).crop((M * 8, M * 8, (M + CELL) * 8, (M + CELL) * 8)).resize((128, 128), Image.LANCZOS)


def window(T, name, src):
    """the client's order: left, right, top, bottom, the four corners; top and bottom lie on their left side"""
    a, b, e = RAIL, CELL - RAIL, CELL
    sides = [((a, -M), (a, e + M)), ((b, -M), (b, e + M)), ((-M, a), (e + M, a)), ((-M, b), (e + M, b))]
    turns = [((a, e + M), (a, a), (e + M, a)), ((b, e + M), (b, a), (-M, a)), ((a, -M), (a, b), (e + M, b)), ((b, -M), (b, b), (-M, b))]
    out = Image.new("RGBA", (1024, 128))
    for i, way in enumerate(sides + turns):
        if i == 4 and name.endswith("-ring"): continue           # the portrait is there
        def draw(t, at):
            t.band([at(*p) for p in way], i)
        im = cell(T, draw)
        out.paste(im.transpose(Image.ROTATE_90) if i in (2, 3) else im, (i * 128, 0))
    return out


def portrait(T, name, src):
    """72 pixels, for a ring of 27.2"""
    R = Relief(72, 72, 8)
    t = T(R, 12)
    t.ring(36, 36, 27.2, 0, 360, 1.55)
    t.crest(36 + 27 * math.cos(math.radians(222)), 36 + 27 * math.sin(math.radians(222)), 13)
    return R.shade(8).resize((256, 256), Image.LANCZOS)


def micro(T, name, src):
    """a small button of the menu: its box is 27 by 36 in the client's 32 by 64"""
    R = Relief(32, 64, 8)
    T(R, 7).box(14.5, 42, 12.4, 16.9)
    return R.shade(4)


# ------------------------------------------------------------------- on ForeverUI's shapes

def toned(im, tone):
    a = np.asarray(im.convert("RGBA")).astype(float)
    l = a[..., :3].max(2) / 255
    c = ramp(np.clip(l * 1.04, 0, 1), *tone)
    c = np.where((l < 0.03)[..., None], a[..., :3], c)
    return Image.fromarray(np.dstack([c, a[..., 3]]).clip(0, 255).astype(np.uint8))


# what a dragon is made of here: that of the elite in warm wood or old bone, of the rare in birch or frost
HIDES = {"wildwood": (((20, 11, 6), (92, 53, 26), (176, 112, 54), (246, 200, 128)), ((16, 18, 17), (82, 86, 80), (168, 172, 160), (244, 246, 236))),
         "crypt": (((20, 13, 7), (108, 78, 42), (200, 164, 102), (252, 236, 190)), ((12, 17, 24), (66, 84, 104), (146, 172, 194), (232, 244, 252)))}
EYES = {"wildwood": ((255, 196, 60), (120, 235, 255)), "crypt": ((255, 96, 40), (90, 200, 255))}


def beast(T, im, rare, eye, thorns, bands):
    """eye, thorns (where they grow out of the back) and bands (x, y, the way the body goes there) in units: two pixels"""
    kind = "wildwood" if T is Wildwood else "crypt"
    a = np.asarray(im).astype(float)
    l = a[..., :3].max(2) / 255
    top = np.percentile(l[a[..., 3] > 200], 97)
    out = Image.fromarray(np.dstack([ramp(np.clip(l / top, 0, 1) ** 1.12, *HIDES[kind][rare]), a[..., 3]]).clip(0, 255).astype(np.uint8))
    w, h = im.width // 2, im.height // 2
    R = Relief(w, h)
    t = T(R, 8 + rare)
    for x, y, angle in bands:
        if kind == "crypt":
            # linen all the way round: cut off below where the body ends
            c, s = math.cos(angle), math.sin(angle)
            for i in range(4):
                d, lean = (i - 1.5) * 1.15, t.r.uniform(-.7, .7)
                R.tube([(x + c * (d + lean * k * .5) - s * k * 9, y + s * (d + lean * k * .5) + c * k * 9, 1 + .8 * math.sqrt(1 - k * k), .72) for k in np.linspace(-1, 1, 11)], linen, t.r.randrange(90))
            continue
        # a vine that comes over the body from below and goes under it again
        c, s = math.cos(angle), math.sin(angle)
        t.strand([(x + c * u - s * v, y + s * u + c * v) for u, v in ((-3.4, -4.6), (-1.6, -1.6), (1.2, 1.4), (3.2, 4.6))], .7, 2, (.5, .5))
        t.leaves(x + c * 1.2 - s * 1.4, y + s * 1.2 + c * 1.4, angle + .8, 2, 3.4, 1.8)
    if kind == "wildwood":
        for i, (x, y) in enumerate(thorns): t.leaves(x, y, -1.2 + .45 * i, 3, 4.4, 2.2)
    over = R.shade(Z)
    if kind == "crypt":
        body = Image.fromarray(((a[..., 3] > 215) * 255).astype(np.uint8)).filter(ImageFilter.MinFilter(3)).filter(ImageFilter.GaussianBlur(.6))
        over.putalpha(ImageChops.multiply(over.getchannel("A"), body))
    if rare and kind == "wildwood":
        # leaves with rime on them
        p = np.asarray(over).astype(float)
        green = (p[..., 1] > p[..., 0] * 1.12)[..., None]
        v = p[..., :3].max(2, keepdims=True) / 255
        p[..., :3] = np.where(green, np.clip(v * 1.25, 0, 1) * np.array([176., 222, 214]), p[..., :3])
        over = Image.fromarray(p.clip(0, 255).astype(np.uint8))
    out.alpha_composite(over)
    y, x = np.mgrid[0:out.height, 0:out.width] / 2
    d = np.hypot((x - eye[0]) / 1.25, y - eye[1])
    glow = np.clip(1 - d / 2.6, 0, 1) ** 1.6
    core = np.clip(1.15 - d, 0, 1)
    c = np.array(EYES[kind][rare], float)
    out.alpha_composite(Image.fromarray(np.dstack([c + (255 - c) * core[..., None] * .7, np.maximum(glow * 200, core * 255)]).clip(0, 255).astype(np.uint8)))
    return out


def compact_dragon(T, name, src):
    return beast(T, src(name), "silver" in name, (13.4, 9.6) if "silver" in name else (11.6, 8.6), DRAGONS[name][0], DRAGONS[name][1])


DRAGONS = {"compact-gold": (((36, 7), (53, 5), (60, 18), (60, 29), (60, 40), (60, 50)), ((30, 11, .1), (55, 25, 1.57), (55, 43, 1.57), (33, 66, .4))),
           "compact-goldwinged": (((36, 7), (55, 6), (62, 40), (62, 50)), ((32, 11, .1), (57, 34, 1.57), (57, 50, 1.57), (34, 68, .4))),
           "compact-silverwinged": (((36, 7), (55, 6), (62, 40), (62, 50)), ((32, 11, .1), (57, 34, 1.57), (57, 50, 1.57), (34, 68, .4)))}


def big(T, name, src):
    # (the player's has a square corner, which the ring here would stand in front of)
    base, modern = src(name.replace("player", "target")), name.startswith("modern")
    dragon = name.split("-")[-1] in ("elite", "rare")
    plain = src({"modern": "modern-target", "frame": "frame-big" if "big" in name else "frame"}[name.split("-")[0]]) if dragon else base
    R = Relief(256, 128)
    t = T(R, 4)
    top, left, low = (21.2, 25.6, 69.3) if modern else (21.4, 28.3, 66.2)
    t.rail([(left, low + 1), (left, top)], 1.15, (.35, 1))
    t.rail([(left, top), (114, top)], 1.12, (1, .15))
    t.rail([(150, low), (106, low)], .95, (1, .15))
    t.ring(*RING, 29.4, 86, 364, 1.35)
    t.corner(left + .6, top + .4, -2.36, 7.6)
    t.corner(left, low, 2.36, 5)
    if not dragon: t.crest(155, 27.5, 15.5)
    out = toned(plain, T.tone)
    # the circle of the level lies on the ring
    over = R.shade(Z)
    hole = Image.new("L", over.size, 255)
    ImageDraw.Draw(hole).ellipse([(203.5 - 13.5) * Z, (65.5 - 13.5) * Z, (203.5 + 13.5) * Z, (65.5 + 13.5) * Z], fill=0)
    over.putalpha(ImageChops.multiply(over.getchannel("A"), hole.filter(ImageFilter.GaussianBlur(.6))))
    out.alpha_composite(over)
    if dragon:
        a, b = np.asarray(base).astype(int), np.asarray(plain).astype(int)
        other = np.abs(a[..., :3] * a[..., 3:] // 255 - b[..., :3] * b[..., 3:] // 255).max(2) + np.abs(a[..., 3] - b[..., 3])
        m = Image.fromarray(((other > 14) * 255).astype(np.uint8)).filter(ImageFilter.MaxFilter(3)).filter(ImageFilter.MinFilter(3)).filter(ImageFilter.GaussianBlur(.5))
        piece = base.copy()
        piece.putalpha(ImageChops.multiply(base.getchannel("A"), m))
        d = 0 if modern else .4
        piece = beast(T, piece, "rare" in name, (149.2, 15.8 + d), ((172, 7.5), (202, 8), (213, 18), (220, 31), (221.5, 47)),
            ((181, 10.5, .1), (197, 10.5, .6), (209, 22, 1.15), (215.5, 38, 1.5), (183, 73.5, .35)))
        out.alpha_composite(piece)
    return out


def small(T, name, src):
    kind = name.replace("modern-", "")
    (cx, cy), right, top, low = SMALL[kind]
    R = Relief(128, 64)
    t = T(R, len(kind) + 3)
    r = {"pet": 18.0, "tot": 19.2, "party": 18.0}[kind]
    t.rail([(cx + r + 1, top), (right + 2.2, top)], .82, (1, .7))
    t.rail([(right + 2.2, top), (right + 2.2, low)], .82, (.7, .9))
    t.rail([(right + 2.2, low), (right - 34, low)], .72, (1, .2))
    t.ring(cx, cy, r, 20, 330, 1.05)
    t.corner(right + 2, low, .78, 4.6)
    t.crest(cx + r * .82, cy + r * .48, 8.6, 1)
    out = toned(src(name), T.tone)
    out.alpha_composite(R.shade(Z))
    return out


def button(T, name, src):
    R = Relief(64, 64, 8)
    T(R, 7).button(32, 32, 18.7, .97)
    return R.shade(4)


def bar(T, name, src):
    """as tools/skin.py lays it out: strips of 256 from the last to the first, each under its piece of the experience bar"""
    out = toned(src(name), T.tone)
    n = 2 if name == "bar-keys" else 4
    for i in range(n):
        strip = 3 - i
        x0 = strip * 256
        R = Relief(256 + 16, 43)                       # a little more at both sides, so that nothing ends at a seam
        for b in range(12):
            x = 8 + 42 * b + 18 - x0 + 8
            if -24 < x < 296: T(R, 7).button(x, 21, 19.3)
        for a, b in ((514.2, 803.8), (808.2, 1021.8)):
            for y in (2.4, 40.8):
                t = T(R, int(a + y))
                pts = [(a - x0 + 8, y), (b - x0 + 8, y)]
                # only what can be seen of it
                if pts[1][0] > -4 and pts[0][0] < 276: t.rail(pts, .92, (1, 1))
            for x in (a, b):
                X = x - x0 + 8
                if -8 < X < 280:
                    t = T(R, int(x))
                    t.rail([(X, 2.4), (X, 40.8)], .92, (1, 1))
                    side = 1 if x == a else -1
                    t.corner(X, 2.6, -2.36 if side > 0 else -.78, 5.4)
                    t.corner(X, 40.4, 2.36 if side > 0 else .78, 4.6)
        im = R.shade(Z).crop((8 * Z, 0, 264 * Z, 43 * Z))
        out.alpha_composite(im, (0, (i * 64 + 21) * Z))
    return out


def minimap(T, name, src):
    R = Relief(256, 256, 4)
    t = T(R, 9)
    t.ring(168, 105.5, 67.2, -78, 262, 1.7)
    for x, a in ((86, -2.36), (237, -.78)): t.corner(x, 4.5, a, 7)
    for x, a in ((86, 2.36), (237, .78)): t.corner(x, 22, a, 5.5)
    t.crest(168, 37.5, 19)
    out = toned(src(name), T.tone)
    out.alpha_composite(R.shade(Z))
    return out


def tracking(T, name, src):
    """the rings of the round buttons: the client's has its middle at 19 of 64; that of ours lies over what has a rim already"""
    if name in PLAIN: return toned(src(name), T.tone)
    size, at, r = (64, 19, 14.7) if name == "tracking" else (48, 24, 14.7)
    f = 4
    R = Relief(size, size, 12)
    t = T(R, 6)
    t.ring(at, at, r, -60, 300 - (0 if T is Wildwood else 9), 1.12)
    y, x = np.mgrid[0:size * f, 0:size * f] / f + .5 / f
    d = np.abs(np.hypot(x - at, y - at) - r)
    # dark metal below, so that nothing shines through between the strands
    base = Image.fromarray(np.dstack([np.zeros(d.shape + (3,)) + np.array(T.tone[1], float) * .55, np.clip(2.0 - d, 0, 1) * 255]).astype(np.uint8))
    base.alpha_composite(R.shade(12).resize((size * f, size * f), Image.LANCZOS))
    return base


def cast(T, name, src):
    """the bar lies between 30.5 and 225.5, 28 and 41"""
    return rim(T, 256, 64, [(28, 25.6), (228, 25.6), (228, 43.4), (28, 43.4)], True, 1.3, 5, 4)


def thin(T, name, src):
    """around the bar of the global cooldown: 195 by 5 and five of room"""
    out = groove(205, 15, 3.4, 3.4, 201.6, 11.6, 1.5, 5, (12, 11, 10), 215)
    out.alpha_composite(rim(T, 205, 15, [(3.4, 3.4), (201.6, 3.4), (201.6, 11.6), (3.4, 11.6)], True, .85, 5, 5))
    return out.convert("RGBa").resize((1024, 64), Image.LANCZOS).convert("RGBA")


def compact(T, name, src):
    """the two wells of the frames without a portrait"""
    x1, x2, y1, y2, y3 = 3.4, 123.6, 22.2, 35, 47.4
    im = rim(T, 128, 64, [(x1 + 1, y2), (x2 - 1, y2)], False, .72, 9, 8)
    im.alpha_composite(rim(T, 128, 64, [(x1, y1), (x2, y1), (x2, y3), (x1, y3)], True, 1.08, 5, 8))
    return im.convert("RGBa").resize((512, 256), Image.LANCZOS).convert("RGBA")


def tail(T, name, src):
    """of a speech bubble, over the line of its box"""
    k, f = 4, 8
    im = Image.new("RGBA", (16 * f * k, 16 * f * k))
    way = [(2.6, .9), (6.4, 8), (12.6, 12.2), (10.6, 5), (11.4, .9)]
    ImageDraw.Draw(im).polygon([(x * f * k, y * f * k) for x, y in [(2.6, 0)] + way[1:4] + [(11.4, 0)]], fill=(20, 19, 17, 255))
    im = im.resize((16 * f, 16 * f), Image.LANCZOS)
    im.alpha_composite(rim(T, 16, 16, way, False, .72, 5, f))
    return im


def gryphon(T, name, src):
    R = Relief(128, 128, 8)
    T(R, 5).statue()
    return R.shade(4)


# ------------------------------------------------------------------- small art of the client's sheets
# Copies of whole files, so that every state stays where the atlas looks for it (AtlasUtil.lua, Templates.lua).

def even(im, a, b, soft, down=False):
    """the client stretches what lies between a and b: the same all along there, and fading into that before and after"""
    if down: return even(im.transpose(Image.TRANSPOSE), a, b, soft).transpose(Image.TRANSPOSE)
    p = np.asarray(im.convert("RGBa")).astype(float)
    a, b, soft = int(a), int(math.ceil(b)), int(soft)
    mean = p[:, a:b].mean(1, keepdims=True)
    x = np.arange(p.shape[1])
    w = np.clip(1 - np.maximum(a - x, x - b + 1) / max(1, soft), 0, 1)[None, :, None]
    return Image.fromarray((p * (1 - w) + mean * w).clip(0, 255).astype(np.uint8), "RGBa").convert("RGBA")


def faces(im, T):
    """what is red in the theme's color, bronze in its tone; the yellow signs stay"""
    p = np.asarray(im.convert("RGBA")).astype(float)
    c, l = p[..., :3], p[..., :3].max(2)
    sat = (l - c.min(2)) / np.maximum(l, 1)
    red = np.clip((sat - .62) * 6, 0, 1) * np.clip((.5 - c[..., 1] / np.maximum(c[..., 0], 1)) * 6, 0, 1)
    sign = (sat > .7) & (c[..., 1] > .55 * c[..., 0])
    out = np.where(sign[..., None], c, ramp(np.clip(l / 255, 0, 1), *T.tone))
    out = out * (1 - red[..., None]) + ramp(np.clip(l / 255 * 1.05, 0, 1), *T.face) * red[..., None]
    out = np.where((l < 8)[..., None], c, out)
    return Image.fromarray(np.dstack([out, p[..., 3]]).clip(0, 255).astype(np.uint8))


def lit(im, k, warm=0):
    p = np.asarray(im).astype(float)
    p[..., :3] = p[..., :3] * k * np.array((1 + warm, 1 + warm * .5, 1 - warm))
    return Image.fromarray(p.clip(0, 255).astype(np.uint8))


def rim(T, w, h, way, closed, r, seed, out):
    """a trim on w by h units, out points for each"""
    # with room around it: a shadow that leaves the picture comes in again on the other side
    m = 8
    R = Relief(w + 2 * m, h + 2 * m, 12)
    T(R, seed).trim([(x + m, y + m) for x, y in way], closed, r)
    im = R.shade(8)
    k = im.width / (w + 2 * m)
    return im.resize((round(w * out), round(h * out)), Image.LANCZOS, (m * k, m * k, (m + w) * k, (m + h) * k))


ATLAS = None
def sheets():
    global ATLAS
    if ATLAS is None:
        import skin
        root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
        ATLAS = skin.Atlas(os.path.join(os.path.dirname(root), "data", "art", "interface", "foreverui"), os.path.join(root, "ForeverUI"))
    return ATLAS


def red(T, name, src):
    """one of the three pieces of the wide button: all three are cut from one drawing"""
    piece, state = re.match(r"_?128-redbutton-(left|center|right)-?(\w*)-c60", name).groups()
    im = faces(sheets().file("buttons/" + name), T)
    k = 128 / 25                                                  # as high as it is on the screen
    w = 470 / k
    x1, y1, x2, y2 = 15.5 / k, 13.2 / k, 455 / k, 110.5 / k
    over = rim(T, w, 25, [(x1, y1), (x2, y1), (x2, y2), (x1, y2)], True, .92, 5, k).resize((470, 128), Image.LANCZOS)
    over = even(over, 112, 182, 26)
    if state == "disabled": over = lit(over, .5)
    a, b = {"left": (0, 114), "center": (114, 178), "right": (178, 470)}[piece]
    layer = Image.new("RGBA", im.size)
    # one more at the seams, for what the client mixes in there
    cut = over.crop((max(0, a - 2), 0, min(470, b + 2), 128))
    layer.paste(cut, (2 if a == 0 else 0, 0))
    im.alpha_composite(layer)
    return im


def glow(T, name, src):
    """the light over that button: in its color"""
    p = np.asarray(sheets().file("buttons/" + name).convert("RGBA")).astype(float)
    l = p[..., :3].max(2, keepdims=True)
    c = np.array(T.face[2], float)
    return Image.fromarray(np.dstack([l * c / c.max(), p[..., 3]]).clip(0, 255).astype(np.uint8))


def panel(T, name, src):
    """the client's own small button (UI-Panel-Button-*): its box is 80 by 22 in a file of 128 by 32; the client cuts it at 12 and 68"""
    f, (kind, state) = 4, name.split("-")
    if kind == "popup": return popup(T, state)
    out = Image.new("RGBA", (128 * f, 32 * f))
    if state == "highlight":
        y, x = np.mgrid[0:88, 0:320]
        l = np.clip(np.minimum(np.minimum(x, 319 - x) / 60, np.minimum(y, 87 - y) / 34), 0, 1) ** 1.4 * .55
        a = np.zeros((128, 512, 4)); a[..., 3] = 255
        a[:88, :320, :3] = l[..., None] * np.array(T.face[2], float) * (150 / max(T.face[2]))
        return Image.fromarray(a.clip(0, 255).astype(np.uint8))
    s = {"up": "", "down": "-pressed", "disabled": "-disabled"}[state]
    part = lambda n: faces(sheets().file("buttons/%s128-redbutton-%s%s-c60" % ("_" if n == "center" else "", n, s)), T)
    wide = Image.new("RGBA", (470, 128))
    for n, x, w in (("left", 0, 114), ("center", 114, 64), ("right", 178, 292)): wide.paste(part(n).crop((2, 0, 2 + w, 128)), (x, 0))
    k = 86 / (118 - 5)
    box = wide.crop((8, 5, 464, 118)).convert("RGBa").resize((round(456 * k), 86), Image.LANCZOS).convert("RGBA")
    # both ends of it, and what is between them out of its middle
    face = Image.new("RGBA", (320, 88))
    face.paste(box.crop((0, 0, 160, 86)), (0, 1))
    face.paste(box.crop((box.width - 160, 0, box.width, 86)), (160, 1))
    face = even(face, 52, 268, 6)
    over = rim(T, 80, 22, [(1.7, 1.8), (78.3, 1.8), (78.3, 20.2), (1.7, 20.2)], True, .82, 5, f)
    over = even(over, 50, 270, 8)
    if state == "disabled": over = lit(over, .5)
    face.alpha_composite(over.crop((0, 0, 320, 88)))
    out.paste(face, (0, 0))
    return out


def popup(T, state):
    """that of the client's questions (UI-DialogBox-Button-*): 128 by 23 in a file of 128 by 32"""
    im = panel(T, "panel-" + state, None)
    out = Image.new("RGBA", (512, 128), (0, 0, 0, 255 if state == "highlight" else 0))
    box = im.crop((0, 0, 320, 88)).resize((320, 92), Image.LANCZOS)
    out.paste(box.crop((0, 0, 100, 92)), (0, 0))
    out.paste(box.crop((100, 0, 220, 92)).resize((312, 92)), (100, 0))
    out.paste(box.crop((220, 0, 320, 92)), (412, 0))
    return out


# file -> its folder, how much finer it is made, which pieces, how thick; the open side, if one is; what of it is stretched
SHEETS = {
    "redbuttonsc60": ("buttons", 3, r"^redbutton-(?!highlight)", .95, None, 0),
    "uiframetabsc60": ("framegeneral", 3, r"^_?uiframe-tab", .85, "top", 3),
    "uiframetabs": ("framegeneral", 3, r"^_?uiframe-(active)?tab", .85, "top", 3),
    "commondropdownc60": ("common", 2, r"^common-dropdown-([abc]-button|textholder)", .72, None, 1),
    "commondropdown": ("common", 2, r"^common-dropdown-([abc]-button|textholder)", .72, None, 1),
    "commonsidetabc60": ("common", 3, r"^common-sidetab$", 1.05, "left", 0),
    "questtrackerc60": ("questframe", 2, r"^ui-questtrackerbutton-(?!red)", .85, None, 0),
    "spellbooktabsc60": ("spellbook", 3, r"^spellbook-tab-frame(-c60)?$", .9, "bottom", 0),
}


def solid(im):
    """the box without its shadow, in points"""
    a = np.asarray(im.getchannel("A")).astype(float)
    m = a > .86 * a.max()
    ys, xs = np.where(m.mean(1) > .3)[0], np.where(m.mean(0) > .3)[0]
    return (xs[0], ys[0], xs[-1] + 1, ys[-1] + 1) if len(xs) and len(ys) else None


def sheet(T, name, src):
    folder, fine, which, r, side, wide = SHEETS[name]
    A = sheets()
    im = A.file(folder + "/" + name).convert("RGBA")
    W, H = im.size
    im = im.convert("RGBa").resize((W * fine, H * fine), Image.LANCZOS).convert("RGBA")
    if name.startswith("red"): im = faces(im, T)
    done = {}
    for n, e in sorted(A.entries.items()):
        if e[0].lower().replace("\\", "/") != folder + "/" + name or not re.search(which, n) or "arrow" in n: continue
        box = tuple(round(v) for v in (e[1] * W, e[3] * H, e[2] * W, e[4] * H))
        if box in done: continue
        done[box] = n
        w, h = box[2] - box[0], box[3] - box[1]
        piece = im.crop([v * fine for v in box])
        part = "center" if n.startswith("_") else "left" if "-left" in n else "right" if "-right" in n else None
        if wide == 3:
            # three pieces: the middle is one point wide, the sides end where it begins
            far = 60
            b = solid(piece)
            if not b: continue
            low = np.where(np.asarray(piece.getchannel("A")).astype(float)[:, piece.width // 2] > 200)[0][-1] / fine - .6
            left = {"left": b[0] / fine + .6, "right": -far, "center": -far}[part]
            right = {"left": w + far, "right": b[2] / fine - .6, "center": w + far}[part]
            x0 = -far - 4
            over = rim(T, w + 2 * far + 8, h, [(left - x0, -3), (left - x0, low), (right - x0, low), (right - x0, -3)], False, r, 5, fine)
            if part == "center": over = even(over, (far - 20) * fine, (far + 20) * fine, 0)
            else:
                at = ((w if part == "left" else 0) - x0) * fine
                # the same stretch of the way as the middle piece shows
                over = even(over, at - 3 if part == "left" else at, at if part == "left" else at + 3, 12 * fine)
            over = over.crop((round(-x0 * fine), 0, round((w - x0) * fine), h * fine))
        else:
            b = solid(piece)
            if not b: continue
            x1, y1, x2, y2 = (v / fine for v in b)
            x1, y1, x2, y2 = x1 + .7, y1 + .7, x2 - .7, y2 - .7
            if side == "left": way = [(-3, y1), (x2 - 5, y1), (x2, y1 + 5), (x2, y2 - 5), (x2 - 5, y2), (-3, y2)]
            elif side == "bottom": way = [(x1, h + 3), (x1, y1), (x2, y1), (x2, h + 3)]
            else: way = [(x1, y1), (x2, y1), (x2, y2), (x1, y2)]
            over = rim(T, w, h, way, side is None, r, 5, fine)
            if wide and w > h * 1.25: over = even(over, w * .42 * fine, w * .58 * fine, w * .12 * fine)
        if "disabled" in n: over = lit(over, .5)
        elif "hover" in n or "open" in n or "active" in n: over = lit(over, 1.3, .16)
        elif "pressed" in n: over = lit(over, .8)
        over = over.crop((0, 0, w * fine, h * fine))
        if name.startswith("quest"): im.paste(faces(piece, T), (box[0] * fine, box[1] * fine))
        if part == "center" and wide == 3: over = over.resize((W * fine, h * fine))        # (the file goes on beside it)
        im.alpha_composite(over, (box[0] * fine, box[1] * fine))
    if name.startswith("quest"): im.paste(header(T, fine), (1 * fine, 123 * fine))
    size = [2 ** math.ceil(math.log2(v)) for v in im.size]
    return im if tuple(size) == im.size else im.convert("RGBa").resize(size, Image.LANCZOS).convert("RGBA")


# ------------------------------------------------------------------- what is set: boxes to check, sliders, scroll bars
# All in the units of the client's file, with the pieces where that has them.

def groove(w, h, x1, y1, x2, y2, r, out, deep=(9, 8, 8), alpha=225):
    """a dark hollow with round ends, a shadow under its upper edge"""
    k = 4
    y, x = np.mgrid[0:round(h * out * k), 0:round(w * out * k)] / (out * k)
    dx = np.maximum(np.maximum(x1 + r - x, x - x2 + r), 0)
    dy = np.maximum(np.maximum(y1 + r - y, y - y2 + r), 0)
    a = np.clip((r - np.hypot(dx, dy)) * 4, 0, 1) * (x > x1) * (x < x2) * (y > y1) * (y < y2)
    light = .55 + .9 * np.clip((y - y1) / (y2 - y1), 0, 1)
    p = np.dstack([light * c for c in deep] + [a * alpha])
    im = Image.fromarray(p.clip(0, 255).astype(np.uint8))
    return im.convert("RGBa").resize((round(w * out), round(h * out)), Image.LANCZOS).convert("RGBA")


def check(T, name, src):
    f = 8
    out = groove(32, 32, 5.2, 5, 27, 26.2, 2, f, (17, 16, 15), 240)
    out.alpha_composite(rim(T, 32, 32, [(5.7, 5.5), (26.6, 5.5), (26.6, 25.7), (5.7, 25.7)], True, 1.12, 5, f))
    return out


def slider(T, name, src):
    f = 4
    out = Image.new("RGBA", (32 * f, 128 * f))
    # the way it goes: made long, its middle the same all along
    w, end = 120, [(1.6, 8.5), (4.8, 4.4), (115.2, 4.4), (118.4, 8.5), (115.2, 12.6), (4.8, 12.6)]
    way = groove(w, 17, 2.4, 4.6, 117.6, 12.4, 3.9, f)
    way.alpha_composite(rim(T, w, 17, end, True, .62, 5, f))
    way = even(way, 11 * f, 109 * f, 4 * f)
    out.paste(way.crop((40 * f, 0, 72 * f, 17 * f)), (0, 1 * f))
    out.paste(way.crop((0, 0, 11 * f, 17 * f)), (14 * f, 41 * f))
    out.paste(way.crop((109 * f, 0, 120 * f, 17 * f)), (1 * f, 62 * f))
    src = sheets().file("buttons/minimalsliderbarc60-hd").convert("RGBA").resize(out.size, Image.LANCZOS)
    cut = lambda x1, y1, x2, y2: src.crop([v * f for v in (x1, y1, x2, y2)])
    # the stone that is moved
    p = np.asarray(cut(1, 20, 21, 39)).astype(float)
    l = p[..., :3].max(2)
    stone = Image.fromarray(np.dstack([ramp(np.clip(l / 215, 0, 1), *T.face), p[..., 3]]).clip(0, 255).astype(np.uint8))
    stone.alpha_composite(rim(T, 20, 19, [(10, 1.9), (17.6, 9.5), (10, 17.1), (2.4, 9.5)], True, .85, 5, f))
    out.paste(stone, (1 * f, 20 * f))
    for box in ((1, 41, 12, 60), (1, 81, 10, 99)): out.paste(faces(cut(*box), T), (box[0] * f, box[1] * f))
    return out


def scroller(T, end):
    """the part that is moved, or the upper end of what it moves in: 8 wide, long enough for its middle"""
    f = 4
    if end == "track":
        return even(groove(8, 60, .8, .6, 7.2, 70, 3, f, (9, 8, 8), 205), 24 * f, 60 * f, 8, True)
    p = np.asarray(groove(8, 60, .9, .9, 7.1, 70, 1.6, f, (255, 255, 255), 255)).astype(float)
    x = (np.arange(8 * f) + .5) / f
    l = np.broadcast_to((.80 - .42 * np.abs(x - 3.2) / 4)[None], p.shape[:2])
    im = Image.fromarray(np.dstack([ramp(l, *T.face), p[..., 3]]).clip(0, 255).astype(np.uint8))
    im.alpha_composite(rim(T, 8, 90, [(1.25, 1.3), (6.75, 1.3), (6.75, 88), (1.25, 88)], True, .62, 5, f).crop((0, 0, 8 * f, 60 * f)))
    return even(im, 24 * f, 60 * f, 17 * f, True)


def scroll(T, name, src):
    f = 4
    if "vertical" in name:
        # (every row the same: the client stretches it)
        out = Image.new("RGBA", (64 * f, 16))
        for x, end in ((1, "track"), (11, "thumb")):
            out.paste(scroller(T, end).crop((0, 40 * f, 8 * f, 40 * f + 16)), (x * f, 0))
        return out
    im = sheets().file("buttons/" + name).convert("RGBA")
    im = faces(im.convert("RGBa").resize((128 * f, 64 * f), Image.LANCZOS).convert("RGBA"), T)
    for x1, y1, x2, y2 in ((69, 1, 86, 12), (107, 1, 124, 12)):
        box = [v * f for v in (x1, y1, x2, y2)]
        im.paste(lit(im.crop(box), 1.3, .1), box[:2])
    for x, y, end, turned in ((1, 39, "thumb", 0), (21, 39, "track", 0), (11, 49, "track", 1)):
        piece = scroller(T, end).crop((0, 0, 8 * f, 8 * f))
        im.paste(piece.transpose(Image.FLIP_TOP_BOTTOM) if turned else piece, (x * f, y * f))
    return im


def plate(T, name, src):
    """around a nameplate's bar: four of room on each side; the light of the chosen one is that line, shining"""
    w, h, f = 130, 19, 8
    im = rim(T, w, h, [(2.9, 2.9), (w - 2.9, 2.9), (w - 2.9, h - 2.9), (2.9, h - 2.9)], True, .98, 5, f)
    if name == "plate-rim":
        a = im.getchannel("A").point(lambda v: 255 if v > 150 else 0)
        soft = np.maximum(np.asarray(a.filter(ImageFilter.GaussianBlur(5))).astype(float) * .9, np.asarray(a).astype(float) * .4)
        im = Image.fromarray(np.dstack([np.full(soft.shape + (3,), 255.), soft]).clip(0, 255).astype(np.uint8))
    return im.convert("RGBa").resize((512, 64), Image.LANCZOS).convert("RGBA")


def chat(T, name, src):
    """over the round buttons beside the chat, and its tabs (64 by 32, cut at 16 and 48)"""
    if name == "chat-button":
        return rim(T, 32, 32, [(4.6, 5), (26.6, 5), (26.6, 27), (4.6, 27)], True, 1.15, 5, 4)
    f = 4
    out = groove(64, 32, 3, 10, 61, 60, 2, f, (19, 18, 17), 215)
    out.alpha_composite(rim(T, 64, 32, [(3.6, 36), (3.6, 10.8), (60.4, 10.8), (60.4, 36)], False, .95, 5, f))
    return even(out, 17 * f, 47 * f, 3 * f)


def tab(T, name, src):
    """the client's tabs over a page (HelpFrameTab-*: 64 by 32, cut at 16 and 48); the one in front is higher and darker"""
    f, on = 4, name == "tab-on"
    y = 5 if on else 10.5
    out = groove(64, 32, 3, y, 61, 60, 2, f, (12, 11, 10) if on else (24, 22, 19), 245)
    out.alpha_composite(rim(T, 64, 32, [(3.6, 36), (3.6, y + .8), (60.4, y + .8), (60.4, 36)], False, .95 if on else .8, 5, f))
    out = even(out, 17 * f, 47 * f, 3 * f)
    return out if on else lit(out, .85)


def silver(T, name, src):
    """a key one binds (UI-Silver-Button-*): 80 by 26 in a file of 128 by 32, cut at 12 and 68 across, at 6 and 20 down"""
    f, state = 4, name.split("-")[1]
    if state == "highlight":
        y, x = np.mgrid[0:128, 0:512]
        l = np.clip(np.minimum(np.minimum(x, 511 - x) / 60, np.minimum(np.abs(y - 4), np.abs(92 - y)) / 34), 0, 1) ** 1.4 * .5 * (y > 4) * (y < 92)
        p = np.zeros((128, 512, 4)); p[..., 3] = 255
        p[..., :3] = l[..., None] * np.array(T.face[2], float) * (150 / max(T.face[2]))
        return Image.fromarray(p.clip(0, 255).astype(np.uint8))
    out = groove(128, 32, 1.5, 1.5, 78.5, 24.5, 2, f, (32, 30, 26) if state == "up" else (14, 13, 11), 240)
    out.alpha_composite(rim(T, 128, 32, [(1.9, 2), (78.1, 2), (78.1, 24), (1.9, 24)], True, .62, 5, f))
    return keep(out, 320)


def keep(im, w):
    """what is stretched is the same all along; the rest of the file stays empty"""
    out = Image.new("RGBA", im.size)
    out.paste(even(im.crop((0, 0, w, im.height)), 50, w - 50, 8), (0, 0))
    return out


def route(T, name, src):
    """the way of a flight: as wide as the client's black line, a dark rim on both sides of it, the same all along"""
    old = sheets().file("taxiframe/" + name).convert("RGBA")
    x1, _, x2, _ = old.getchannel("A").getbbox()
    f, r = 4, 2.6
    d = np.abs((np.arange(32 * f) + .5) / f - 16)
    core = np.array((150, 205, 70) if T is Wildwood else (232, 222, 196), float)
    p = np.zeros((32 * f, 32 * f, 4))
    p[..., :3] = (np.clip((1.7 - d) * 2, 0, 1) * (1 - .3 * d / 1.7).clip(0, 1))[:, None, None] * core
    p[..., 3] = (np.clip((r - d) * 1.2, 0, 1) * 245)[:, None]
    p[:, :x1 * f, 3] = 0
    p[:, x2 * f:, 3] = 0
    return Image.fromarray(p.clip(0, 255).astype(np.uint8))


def aura(T, name, src):
    """around the icon of a buff, three of room for one of 30; the other in greys, for the colors of the debuffs"""
    f = 128 / 36
    im = rim(T, 36, 36, [(3, 3), (33, 3), (33, 33), (3, 33)], True, 1.45, 5, f)
    if name == "aura": return im
    a = np.asarray(im).astype(float)
    v = a[..., :3] @ [.3, .5, .2]
    top = np.percentile(v[a[..., 3] > 200], 80)
    a[..., :3] = (np.clip(v / top, 0, 1.15) ** .75 * 235)[..., None]
    return Image.fromarray(a.clip(0, 255).astype(np.uint8))


def raid(T, name, src):
    """around one member of the raid, the line on the edge that two of them share: 98 by 44 and four of room"""
    im = rim(T, 106, 52, [(4, 4), (102, 4), (102, 48), (4, 48)], True, 1.2, 5, 5)
    return im.convert("RGBa").resize((512, 256), Image.LANCZOS).convert("RGBA")


def swing(T, name, src):
    """the swing timer's: a bar of 230 by 15 with six and five and a half around it"""
    out = groove(242, 26, 4.4, 3.9, 237.6, 22.1, 2, 5, (12, 11, 10), 225)
    out.alpha_composite(rim(T, 242, 26, [(4.4, 3.9), (237.6, 3.9), (237.6, 22.1), (4.4, 22.1)], True, 1.2, 5, 5))
    return out.convert("RGBa").resize((1024, 128), Image.LANCZOS).convert("RGBA")


def header(T, f):
    """the quest tracker's: two rails with a shade between them, 300 by 40"""
    y, x = np.mgrid[0:40 * f, 0:300 * f] / f
    a = np.clip((x - 14) / 34, 0, 1) * np.clip((282 - x) / 34, 0, 1) * np.clip((y - 6.5) * 2, 0, 1) * np.clip((35 - y) * 2, 0, 1)
    c = np.array(T.tone[0], float) * .7 + np.clip((y - 8) / 27, 0, 1)[..., None] * np.array(T.tone[1], float) * .45
    im = Image.fromarray(np.dstack([c, a ** .8 * 205]).clip(0, 255).astype(np.uint8))
    for at, seed in ((7.2, 5), (34.3, 9)):
        way = [(13.5 + 67 * i, at) for i in range(5)]
        im.alpha_composite(rim(T, 300, 40, way, False, 1.12, seed, f))
    return im


MICRO = ["micro-" + n + s for n in ("character", "professions", "spellbook", "talents", "honor", "quest", "socials", "groupfinder", "world", "mainmenu", "help")
         for s in ("-up", "-down", "-disabled")] + ["micro-keyring-up", "micro-keyring-down"]


def micro_face(T, name, src):
    """a button of the menu: its ground in the color of the theme's buttons, and its picture nearly as if made there"""
    state = name.rsplit("-", 1)[1]
    im, bare = src(name).convert("RGBA"), src("micro-character-" + state).convert("RGBA")
    k = im.width / 32
    p, q = np.asarray(im).astype(float), np.asarray(bare).astype(float)
    # the picture is what the empty button does not have (with the holes in it closed)
    m = Image.fromarray(np.clip((np.abs(p[..., :3] - q[..., :3]).max(2) - 9) * 9, 0, 255).astype(np.uint8))
    n = 5
    shut = m.filter(ImageFilter.MaxFilter(n)).filter(ImageFilter.MinFilter(n))
    m = np.asarray(ImageChops.lighter(m, shut).filter(ImageFilter.GaussianBlur(.5))).astype(float)[..., None] / 255
    # lighter in the middle and above
    y, x = np.mgrid[0:im.height, 0:im.width] / k
    lit_ = {"up": 1, "down": .62, "disabled": .55}[state]
    v = (.60 - .30 * np.clip((y - 24) / 36, 0, 1)) * (1 - .55 * np.clip(np.hypot((x - 14.5) / 12.5, (y - 41) / 17), 0, 1) ** 2) * lit_
    ground = Image.new("L", (im.width * 4, im.height * 4), 0)
    ImageDraw.Draw(ground).rounded_rectangle([3.2 * k * 4, 26.2 * k * 4, 25.8 * k * 4, 57.8 * k * 4], 3 * k * 4, fill=255)
    g = np.asarray(ground.resize(im.size, Image.LANCZOS)).astype(float)[..., None] / 255
    l = q[..., :3].max(2) / 255
    c = ramp(np.clip(l * 1.04, 0, 1), *T.tone) * (1 - g) + ramp(np.clip(v, 0, 1), *T.face) * g
    kind = "wildwood" if T is Wildwood else "crypt"
    light = p[..., :3].max(2) / 255
    made = ramp(np.clip(light * 1.02, 0, 1), *HIDES[kind][0])
    c = c * (1 - m) + (p[..., :3] * .52 + made * .48) * m
    return Image.fromarray(np.dstack([c, p[..., 3]]).clip(0, 255).astype(np.uint8))


def card(T, name, src):
    """around an item in the loot window: 202 by 46 from 27, 9"""
    return rim(T, 256, 64, [(28.6, 10.6), (227.4, 10.6), (227.4, 53.4), (28.6, 53.4)], True, .82, 5, 4)


def nav(T, name, src):
    """the bar with the places in the map's window: its first button like the red ones, the others in the theme's tone"""
    im = sheets().file("helpframe/" + name).convert("RGBA")
    im = im.convert("RGBa").resize((im.width * 2, im.height * 2), Image.LANCZOS).convert("RGBA")
    p = np.asarray(im).astype(float)
    # what is blue there is no part of the bar
    blue = p[..., 2] > p[..., 0] * 1.35 + 8
    # grey stone: a little lighter, or the tone makes it black
    grey = (p[..., :3].max(2) - p[..., :3].min(2)) < 26
    w = p.copy()
    w[..., :3] = np.where(grey[..., None], np.clip(p[..., :3] * 1.5, 0, 255), p[..., :3])
    out = np.asarray(faces(Image.fromarray(w.astype(np.uint8)), T)).astype(float)
    out = np.where(blue[..., None], p, out)
    return Image.fromarray(out.clip(0, 255).astype(np.uint8))


# ------------------------------------------------------------------- inside the windows: character, spells, talents
# file -> its folder, how much finer it is made, and what is done with its pieces:
#   tone   only the theme's colors                      rim     a trim around it, r thick
#   slot   the same, and what stood out over the corners goes
#   sign   a trim in the piece's own color (it says something)
#   box    a trim whose middle can be stretched both ways, e from each side
#   up     a line down the middle, e from both ends stretched        ground  a line on its lower edge, the light in the theme's
INSIDE = {
    "paperdollinfopart1c60": ("paperdollinfoframe", 1, {
        r"-gearslot$": ("slot", 2.2), r"-gearslotsmall$": ("slot", 1.8), r"-title$": ("box", 1.7, 60, 0), r"-stattab$": ("rim", 1.7),
        r"-button-pull": ("tone",), r"-(line-bounce|scrollline)": ("tone",)}),
    "commonframedividerc60": ("common", 4, {r"-framedivider$": ("up", 1.25, 9)}),
    "commonbuttonlistc60": ("common", 2, {r"-list-large(-hover)?-c60$": ("tone",), r"-collapseexpand-c60$": ("box", 1.05, 12, 12)}),
    "commonstatbarc60": ("common", 2, {r"-stat-bar-bg-c60$": ("box", 1.15, 10, 10)}),
    "spellbookelements": ("spellbook", 1, {r"-divider$": ("tone",)}),
    "spellbookelementsc60": ("spellbook", 2, {r"-iconframe-c60$": ("leafy", 4.2)}),
    "talents": ("talentframe", 2, {r"-node-square-(gray|green|locked|red|yellow)$": ("sign", 1.7), r"-node-circle-gray$": ("tone",)}),
    "talentsc60": ("talentframe", 1, {r"-divider-(left|right)-c60$": ("ground", 2.1), r"-divider-vertical-c60$": ("tone",), r"-inner-frame-c60$": ("box", 2.6, 25, 25),
        r"-main-ring-c60$": ("ring", 21.5), r"-main-ring-box-c60$": ("rim", 1.3), r"-small-divider-c60$": ("tone",)}),
    "commonsearch": ("common", 2, {}),
    # professions
    "professionsbookc60": ("professions", 2, {r"^profession-square-frame-c60$": ("box", 2.1, 15, 15), r"^profession-progressbar-frame-c60$": ("box", 1.4, 28, 0)}),
    "professions-slot-frame": ("professions", 2, {"^all": ("rim", 1.7)}, {"all": (0, 0, 40, 40)}),
    **{"professions-slot-frame-" + c: ("professions", 2, {"^all": ("sign", 1.7)}, {"all": (0, 0, 40, 40)}) for c in ("green", "blue", "epic", "legendary")},
    "professions-skillbar-frame": ("professions", 2, {"^all": ("box", 1.6, 40, 0)}, {"all": (0, 0, 451, 29)}),
    "professions_recipe_active": ("professions", 1, {"^all": ("light",)}, {"all": (0, 0, 267, 19)}),
    "commoninsideframec60": ("common", 2, {r"common-insideframe": ("box", 2.2, 50, 50)}),
    # the thin lines around lists and pages, and between them
    "uiframe": ("framegeneral", 1, {r"^ui-frame-inner": ("tone",)}),
    "uiframehorizontal": ("framegeneral", 1, {r"^_ui-frame-inner": ("tone",)}),
    "uiframevertical": ("framegeneral", 1, {r"^!ui-frame-inner": ("tone",)}),
    # the column of the guild: its pieces are cut out by the window itself
    "bluemenu-main": ("common", 1, {r"^(ground|leaf)": ("dusk",), r"^corner": ("tone",), r"^entry": ("dusk",), r"^chosen": ("light",)}, {
        "ground": (1, 190, 211, 604), "leaf1": (1, 133, 186, 188), "leaf2": (67, 67, 252, 122), "corner1": (1, 1, 65, 65), "corner2": (67, 1, 131, 65),
        "corner3": (133, 1, 197, 65), "entry": (1, 769, 225, 850), "chosen": (1, 606, 225, 687)}),
    "bluemenu-vert": ("common", 1, {"^all": ("tone",)}, {"all": (0, 0, 128, 128)}),
    # the bank and the auction house
    "bankframepanelc60": ("bankframe", 2, {r"-slotframe$": ("rim", 1.9), r"^(bank-divider|bankslot-icon-lock)$": ("tone",)}),
    "bankframebackgroundc60": ("bankframe", 1, {"^all": ("dusk",)}, {"all": (0, 0, 256, 256)}),
    "auctionhouse-background-categories": ("auctionframe", 1, {"^all": ("dusk",)}, {"all": (0, 0, 138, 433)}),
    "auctionhouse": ("auctionframe", 1, {r"-itemheaderframe$": ("box", 5.4, 60, 50), r"-itemicon-empty$": ("rim", 5.4), r"-itemicon-small-border$": ("rim", 1.7),
        r"-nav-button$|-nav-button-secondary$": ("box", 3.6, 40, 0), r"-nav-button.*-(highlight|select)$|-ui-row-(highlight|select)$": ("light",)}),
    # the trainer, the merchant and the mail
    "trainertextures": ("classtrainerframe", 2, {"^ground": ("earth",), "^row": ("box", 1.6, 40, 0), "^(chosen|under)": ("light",)}, {
        "ground": (0, 0, 301, 336), "row": (1, 337, 294, 384), "under": (1, 386, 294, 433), "chosen": (1, 435, 294, 482)}),
    "ui-mailframebg": ("mailframe", 1, {"^all": ("paper",)}, {"all": (0, 0, 320, 356)}),
    "merchant": ("merchantframe", 1, {r"-merchant-botframe$": ("tone",)}),
    "bluemenu-goldborder-horiz": ("common", 1, {"^all": ("tone",)}, {"all": (0, 0, 64, 128)}),
}


def dusk(im, T):
    """dark ground: as dark as it was, in the shade of the theme"""
    p = np.asarray(im).astype(float)
    v = p[..., :3] @ [.3, .4, .3]
    p[..., :3] = v[..., None] * ((.88, 1.12, .55) if T is Wildwood else (.82, 1.02, 1.12))
    return Image.fromarray(p.clip(0, 255).astype(np.uint8))


def earth(im, T):
    """the ground behind a trainer's lessons, no longer red"""
    p = np.asarray(im).astype(float)
    p[..., :3] = (p[..., :3] @ [.3, .4, .3])[..., None] * ((.62, .80, .36) if T is Wildwood else (.58, .72, .80))
    return Image.fromarray(p.clip(0, 255).astype(np.uint8))


def paper(im, T):
    """a page in the tone the others have (ThemePopups.lua); its red rim brown"""
    p = np.asarray(im).astype(float)
    c = p[..., :3]
    red = np.clip((c[..., 0] / np.maximum(c[..., 1], 1) - 1.6) * 2, 0, 1)[..., None]
    v = (c @ [.3, .5, .2])[..., None] * (1.0, .84, .62)
    p[..., :3] = (c * (1 - red) + v * red) * ((.88, .97, .80) if T is Wildwood else (.80, .88, 1))
    return Image.fromarray(p.clip(0, 255).astype(np.uint8))


# boxes in pieces: the size of the file, then each piece: where it lies, and the box as seen from there (left, upper,
# right, lower line). A line beyond the piece is not in it
FAR = 60
BOXES = {
    "moneyframe": (128, 64, [((0, 0, 7, 19), (-FAR, 2.7, 5.4, 17.2)), ((122, 0, 128, 19), (2, 2.7, FAR, 17.2)), ((0, 20, 128, 39), (-FAR, 2.7, 128 + FAR, 17.2))]),
    "commoncoinbox": (32, 128, [((0, 1, 32, 35), (-FAR, 1.8, 32 + FAR, 30.2)), ((1, 37, 17, 71), (2.4, 1.8, FAR, 30.2)), ((1, 73, 17, 107), (-FAR, 1.8, 11.2, 30.2))]),
    "ui-moneyframe-border": (128, 32, [((0, 0, 128, 21), (2.8, 3, 125, 17.4))]),
    "professions-recipe-header-left": (16, 32, [((0, 0, 16, 26), (1.8, 2.2, FAR, 23.6))]),
    "professions-recipe-header-middle": (1, 32, [((0, 0, 1, 26), (-FAR, 2.2, 1 + FAR, 23.6))]),
    "professions-recipe-header-right": (16, 32, [((0, 0, 16, 26), (-FAR, 2.2, 12.2, 23.6))]),
    "label-slot": (128, 64, [((0, 0, 128, 64), (1.8, 1.8, 106.2, 38.6))]),
    "name-slot": (128, 64, [((0, 0, 128, 64), (11.8, 11.8, 116.2, 51.2))]),
    "mail-row": (256, 64, [((0, 0, 256, 64), (1.9, 1.9, 40.6, 41))]),
}


def slot(T, name, src):
    """over the whole of an item in a bag; the other in greys, for the color of its quality"""
    f = 128 / 32
    im = rim(T, 32, 32, [(1.7, 1.7), (30.3, 1.7), (30.3, 30.3), (1.7, 30.3)], True, 1.45, 5, f)
    return im if name == "slot-rim" else greys(im, 240)


def boxes(T, name, src):
    f = 4
    W, H, pieces = BOXES[name]
    im = Image.new("RGBA", (W * f, H * f))
    slim = .75 if name in ("label-slot", "name-slot") else 1.35 if name in ("commoncoinbox", "mail-row") or "header" in name else 1.05
    for (x1, y1, x2, y2), (a, b, c, d) in pieces:
        w, h = x2 - x1, y2 - y1
        # drawn whole, with room for the ends that are cut off
        m = FAR + 8
        one = groove(w + 2 * m, h, a + m, b, c + m, d, 2, f, (30, 28, 25) if "header" in name else (12, 11, 10), 235 if name not in ("label-slot", "name-slot") else 190)
        line = rim(T, w + 2 * m, h, [(a + m, b), (c + m, b), (c + m, d), (a + m, d)], True, slim, 5, f)
        if c - a > 60:
            # even from where the pieces meet, so that any length of the middle goes with both ends
            lo, hi = (a if a > -20 else -FAR) + 9, (c if c < w + 20 else w + FAR) - 9
            line = even(line, (lo + m) * f, (hi + m) * f, 2 * f)
        if name in ("label-slot", "name-slot"): line = lit(line, 1.2)        # (the client lays grey over it)
        one.alpha_composite(line)
        im.paste(one.crop((m * f, 0, (m + w) * f, h * f)), (x1 * f, y1 * f))
    if name == "mail-row":
        d = ImageDraw.Draw(im)
        for y in (2, 41): d.line([(43 * f, y * f), (252 * f, y * f)], fill=tuple(int(v) for v in T.tone[1]) + (70,), width=3)
    return im if min(im.size) > 4 else im


def fold(T, name, src):
    """the small button that opens and shuts a group of a list"""
    f = 4
    im = groove(16, 16, 1.6, 1.6, 14.4, 14.4, 1.5, f, (26, 24, 21) if "down" not in name else (14, 13, 12), 250)
    im.alpha_composite(rim(T, 16, 16, [(2, 2), (14, 2), (14, 14), (2, 14)], True, .85, 5, f))
    d = ImageDraw.Draw(im)
    for c, o in (((0, 0, 0, 255), 3), ((255, 209, 0, 255), 0)):
        d.rectangle([18 - o // 2, 29 - o // 2, 45 + o // 2, 34 + o // 2], fill=c)
        if "plus" in name: d.rectangle([29 - o // 2, 18 - o // 2, 34 + o // 2, 45 + o // 2], fill=c)
    if "plus" in name: d.rectangle([18, 29, 45, 34], fill=(255, 209, 0, 255))
    return im


def column(T, name, src):
    """over a column of a list (64 by 32, cut at 5, 58 and 62; 24 of it are seen)"""
    f = 4
    im = groove(64, 32, 1.2, 1.2, 60.8, 60, 2, f, (34, 31, 27), 235)
    im.alpha_composite(even(rim(T, 64, 32, [(1.6, 36), (1.6, 2), (60.4, 2), (60.4, 36)], False, 1, 5, f), 8 * f, 55 * f, 2 * f))
    return im


def glowing(im, T):
    """light and lines in the theme's colors, as clear as they were"""
    p = np.asarray(im).astype(float)
    return Image.fromarray(np.dstack([ramp(np.clip(p[..., :3].max(2) / 255 * 1.1, 0, 1), *T.face), p[..., 3]]).clip(0, 255).astype(np.uint8))


def greys(im, color):
    a = np.asarray(im).astype(float)
    v = a[..., :3] @ [.3, .5, .2]
    top = np.percentile(v[a[..., 3] > 200], 80)
    a[..., :3] = (np.clip(v / top, 0, 1.15) ** .75)[..., None] * color
    return Image.fromarray(a.clip(0, 255).astype(np.uint8))


def leafy(im, T, f, r):
    """the frame of a spell: its box of wood or bone, what grows at it green or bone, and a trim over the box"""
    kind = "wildwood" if T is Wildwood else "crypt"
    p = np.asarray(im).astype(float)
    l = np.clip(p[..., :3].max(2) / 225, 0, 1)
    y, x = np.mgrid[0:im.height, 0:im.width] / f
    x1, y1, x2, y2 = 27, 3, 132, 106
    plant = np.clip(np.maximum(np.maximum(x1 - x, x - x2), np.maximum(y1 - y, y - y2)) / 3, 0, 1)[..., None]
    a, b = ramp(l, *HIDES[kind][0]), ramp(l, *(T.face if kind == "wildwood" else HIDES[kind][0]))
    out = Image.fromarray(np.dstack([a * (1 - plant) + b * plant, p[..., 3]]).clip(0, 255).astype(np.uint8))
    out.alpha_composite(rim(T, im.width // f, im.height // f, [(x1 + 6, y1 + 6), (x2 - 6, y1 + 6), (x2 - 6, y2 - 6), (x1 + 6, y2 - 6)], True, r, 5, f))
    return out


def inside(T, name, src):
    folder, f, ways = INSIDE[name][:3]
    A = sheets()
    im = A.file(folder + "/" + name).convert("RGBA")
    W, H = im.size
    if f > 1: im = im.convert("RGBa").resize((W * f, H * f), Image.LANCZOS).convert("RGBA")
    if name.startswith("commonframediv"): im = Image.new("RGBA", im.size)
    done = set()
    places = {n: (folder + "/" + name, b[0] / W, b[2] / W, b[1] / H, b[3] / H) for n, b in INSIDE[name][3].items()} if len(INSIDE[name]) > 3 else A.entries
    for n, e in sorted(places.items()):
        if e[0].lower().replace("\\", "/") != folder + "/" + name: continue
        do = next((v for k, v in ways.items() if re.search(k, n)), None)
        box = tuple(round(v) for v in (e[1] * W, e[3] * H, e[2] * W, e[4] * H))
        if not do or box in done: continue
        done.add(box)
        w, h = box[2] - box[0], box[3] - box[1]
        piece = im.crop([v * f for v in box])
        kind = do[0]
        if kind == "leafy": out = leafy(piece, T, f, do[1])
        elif kind == "light": out = glowing(piece, T)
        elif kind in ("dusk", "earth", "paper"): out = {"dusk": dusk, "earth": earth, "paper": paper}[kind](piece, T)
        elif kind == "ground":
            # (the light only: its own line and flourish go, and it leaves the frame above free)
            p = np.asarray(glowing(piece, T)).astype(float)
            y = np.arange(h * f)[:, None] / f
            p[..., 3] *= np.clip((y - 8) / 4, 0, 1)
            p[int((h - 12) * f):, :, :] = p[int((h - 13) * f)][None]
            p[int((h - 5) * f):, :, 3] = 0
            out = Image.fromarray(p.clip(0, 255).astype(np.uint8))
            line = rim(T, w, h, [(2, h - 6), (w - 2, h - 6)], False, do[1], 5, f)
            out.alpha_composite(line)
        elif kind == "up":
            out = Image.new("RGBA", piece.size)
            R = Relief(w + 16, h + 16, 12)
            t = T(R, 5)
            t.trim([(8 + w / 2, 10), (8 + w / 2, h + 6)], False, do[1])
            line = R.shade(8)
            k = line.width / (w + 16)
            out = even(line.resize((w * f, h * f), Image.LANCZOS, (8 * k, 8 * k, (8 + w) * k, (8 + h) * k)), do[2] * f, (h - do[2]) * f, 4 * f, True)
        elif kind == "sign":
            b = [v / f for v in solid(piece) or (0, 0, w * f, h * f)]
            p = np.asarray(piece).astype(float)
            m = p[..., 3] > 150
            c = p[..., :3][m]
            c = c[c.max(1) >= np.percentile(c.max(1), 90)].mean(0)
            c = c / c.max() * (205 if c.max() - c.min() < 25 else 245) * (.5 if "locked" in n else 1)
            i = 1.6
            out = piece if "list" in n else lit(piece, .35)
            line = greys(rim(T, w, h, [(b[0] + i, b[1] + i), (b[2] - i, b[1] + i), (b[2] - i, b[3] - i), (b[0] + i, b[3] - i)], True, do[1], 5, f), c)
            if "list" in n: line = even(even(line, 20 * f, (w - 20) * f, 4 * f), 20 * f, (h - 20) * f, 4 * f, True)
            out.alpha_composite(line)
        elif kind == "ring":
            out = faces(piece, T)
            R = Relief(w, h, 12)
            T(R, 5).ring(w / 2, h / 2, do[1], 0, 360, 2.1)
            out.alpha_composite(R.shade(8).resize(out.size, Image.LANCZOS))
        else:
            out = glowing(piece, T) if re.search("small-divider|spellbook-divider", n) else faces(piece, T)
            if kind != "tone":
                b = [v / f for v in solid(piece)]
                if kind == "slot":
                    keep = Image.new("L", out.size, 0)
                    ImageDraw.Draw(keep).rectangle([b[0] * f + 1, b[1] * f + 1, b[2] * f - 2, b[3] * f - 2], fill=255)
                    out.putalpha(ImageChops.multiply(out.getchannel("A"), keep))
                i = 2.1 if kind == "slot" else 2.4 if n.endswith("-title") else 1.4
                line = rim(T, w, h, [(b[0] + i, b[1] + i), (b[2] - i, b[1] + i), (b[2] - i, b[3] - i), (b[0] + i, b[3] - i)], True, do[1], 5, f)
                if kind == "box":
                    if do[2]: line = even(line, do[2] * f, (w - do[2]) * f, 3 * f)
                    if do[3]: line = even(line, do[3] * f, (h - do[3]) * f, 3 * f, True)
                    if "hover" in n: line = lit(line, 1.3, .16)
                out.alpha_composite(line)
        im.paste(out, (box[0] * f, box[1] * f))
    if name == "commonsearch":
        # left end, middle and right end out of one drawing
        wide = Image.new("RGBA", (256 * f, 40 * f))
        e = {k: [round(v) for v in (e[1] * W, e[3] * H, e[2] * W, e[4] * H)] for k, e in A.entries.items() if k.startswith("common-search-border-")}
        at = 0
        for k in ("left", "middle", "right"):
            q = e["common-search-border-" + k]
            wide.paste(im.crop([v * f for v in q]), (at, 0)); at += (q[2] - q[0]) * f
        b = [v / f for v in solid(wide)]
        wide = faces(wide, T)
        line = rim(T, 256, 40, [(b[0] + 1.5, b[1] + 1.5), (b[2] - 1.5, b[1] + 1.5), (b[2] - 1.5, b[3] - 1.5), (b[0] + 1.5, b[3] - 1.5)], True, 1.5, 5, f)
        wide.alpha_composite(even(line, 17 * f, 239 * f, 3 * f))
        at = 0
        for k in ("left", "middle", "right"):
            q = e["common-search-border-" + k]
            im.paste(wide.crop((at, 0, at + (q[2] - q[0]) * f, 40 * f)), (q[0] * f, q[1] * f)); at += (q[2] - q[0]) * f
    return im


def plate_title(T, name, src):
    """the plate with the title of a dialog: two ends and a middle that is stretched, all three cut from one drawing"""
    old = sheets().file("framegeneral/" + name).convert("RGBA")
    f, w, h = 4, 96, 39
    x1, y1, x2, y2 = 6, 6.4, 90, 32.8
    y, x = np.mgrid[0:h * f, 0:w * f] / f
    a = (x > x1) * (x < x2) * (y > y1) * (y < y2)
    up = np.clip((y2 - y) / (y2 - y1), 0, 1)[..., None]
    grain = np.random.default_rng(7).normal(0, 1, (h * f, w * f))
    grain = np.asarray(Image.fromarray((grain * 40 + 128).clip(0, 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(1.2))).astype(float) - 128
    c = np.array(T.face[1], float) * (.45 + .75 * up ** 1.4) + np.array(T.face[2], float) * .28 * up ** 3 + grain[..., None] * .35
    # a shade along the edge
    c *= .45 + .55 * np.clip(np.minimum(np.minimum(x - x1, x2 - x), np.minimum(y - y1, y2 - y)) / 5, 0, 1)[..., None]
    im = Image.fromarray(np.dstack([c, a * 245]).clip(0, 255).astype(np.uint8))
    im.alpha_composite(rim(T, w, h, [(x1, y1), (x2, y1), (x2, y2), (x1, y2)], True, 1.12, 5, f))
    im = even(im, 32 * f - 3, 64 * f + 3, 24)
    out = Image.new("RGBA", old.size)
    for n, (x, wide) in {"ui-frame-diamondmetal-header-cornerleft": (0, 32), "_ui-frame-diamondmetal-header-tile": (32, 32), "ui-frame-diamondmetal-header-cornerright": (64, 32)}.items():
        at = {"ui-frame-diamondmetal-header-cornerleft": (1, 159), "_ui-frame-diamondmetal-header-tile": (0, 1), "ui-frame-diamondmetal-header-cornerright": (1, 317)}[n]
        out.paste(im.crop((x * f, 0, (x + wide) * f, h * f)), at)
    return out


def breath(T, name, src):
    """the heads at the settings button of the game menu: six cells of 96 by 72, the flames below stay"""
    im = src(name)
    for i in range(6):
        x, y = i % 4 * 96, i // 4 * 72
        cell = im.crop((x, y, x + 96, y + 72))
        im.paste(beast(T, cell, False, (14.6 if i < 4 else 14, 15.2), ((29, 8), (36, 6)), ((39.5, 10.5, -.35),)), (x, y))
    return im


def splitter(T, name, src):
    """how many of a stack: the box 154 by 78 from 10.5, 6 in a file of 256 by 128, a hollow for the number in it"""
    f = 4
    im = Image.new("RGBA", (256 * f, 128 * f))
    x1, y1, x2, y2 = 12.5, 8, 162, 82
    dark = Image.new("L", im.size, 0)
    ImageDraw.Draw(dark).rectangle([x1 * f, (y1 + 3) * f, x2 * f, (y2 + 3) * f], fill=150)
    im.putalpha(dark.filter(ImageFilter.GaussianBlur(3 * f)))
    y, x = np.mgrid[0:128 * f, 0:256 * f] / f
    a = (x > x1) * (x < x2) * (y > y1) * (y < y2)
    c = np.array(T.tone[0], float) * .8 + np.clip((y2 - y) / (y2 - y1), 0, 1)[..., None] * np.array(T.tone[1], float) * .5
    im.alpha_composite(Image.fromarray(np.dstack([c, a * 250]).clip(0, 255).astype(np.uint8)))
    im.alpha_composite(groove(256, 128, 32, 18.5, 143, 41, 3, f))
    im.alpha_composite(rim(T, 256, 128, [(31, 17.5), (144, 17.5), (144, 42), (31, 42)], True, .85, 9, f))
    im.alpha_composite(rim(T, 256, 128, [(x1, y1), (x2, y1), (x2, y2), (x1, y2)], True, 1.25, 5, f))
    return im


SETS = {**{n: inside for n in INSIDE}, "slot-rim": slot, "silver-up": silver, "silver-down": silver, "silver-highlight": silver, "tab-on": tab, "tab-off": tab, "ui-taxi-line": route, "slot-tint": slot, **{n: boxes for n in BOXES}, **{"fold-" + n: fold for n in ("minus", "plus", "minus-down", "plus-down")}, "column-tabs": column, "uiframediamondmetalheader2xc60": plate_title, "dragonbreath": breath, "split": splitter, **{n: micro_face for n in MICRO}, "loot-card": card, "cs_helptextures": nav, "cs_helptextures_tile": nav, **{n: compact_dragon for n in DRAGONS}, "coin-ring": tracking, "cast-thin": thin, "compact-rim": compact, "bubble-tail": tail, "aura": aura, "aura-tint": aura, "raid-rim": raid, "swing-frame": swing, "plate-edge": plate, "plate-rim": plate, "chat-button": chat, "chat-tab": chat, "minimalcheckboxc60": check, "minimalsliderbarc60": slider, "minimalscrollbarproportionalc60": scroll, "minimalscrollbarverticalc60": scroll}

REDS = [("_" if p == "center" else "") + "128-redbutton-" + p + s + "-c60" for p in ("left", "center", "right") for s in ("", "-pressed", "-disabled")]

PANELS = [k + "-" + s for k in ("panel", "popup") for s in ("up", "down", "disabled", "highlight")]
JOBS = {**{n: big for n in BIG}, **{n: small for k in SMALL for n in (k, "modern-" + k)}, "button": button, "button-free": button,
        "bar": bar, "bar-keys": bar, "minimap": minimap, "tracking": tracking, "cast": cast, "gryphon": gryphon, **{n: tracking for n in PLAIN},
        "window": window, "window-ring": window, "portrait": portrait, "micro-frame": micro,
        **{n: red for n in REDS}, **{n: panel for n in PANELS}, "128-redbutton-highlight": glow, **{n: sheet for n in SHEETS}, **SETS}


def one(job):
    folder, theme, name = job
    src = lambda n: Image.open(os.path.join(folder, n + ".tga")).convert("RGBA")
    if name in PLAIN and not os.path.exists(os.path.join(folder, name + ".tga")): return None
    im = JOBS[name](THEMES[theme], name, src)
    os.makedirs(os.path.join(folder, theme), exist_ok=True)
    path = os.path.join(folder, theme, name + ".tga")
    art.tga(im, path)
    return path


def make(folder, themes=None, names=None):
    jobs = [(folder, t, n) for n in (names or JOBS) for t in (themes or THEMES)]
    with Pool(min(4, os.cpu_count() or 1)) as p:
        return [n for n in p.map(one, jobs, 1) if n]


if __name__ == "__main__":
    a = sys.argv[2:]
    print(len(make(sys.argv[1], [x for x in a if x in THEMES] or None, [x for x in a if x in JOBS] or None)), "pictures")
