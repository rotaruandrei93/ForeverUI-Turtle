"""Nine more themes, forged like the Crypt (theme_kinds.py) of other things: each has its materials, what sits on its
bars, what stands where a frame begins and at the ends of the main bar."""
import math
import numpy as np
from relief import WIDE, noise, ramp, rough
from theme_kinds import PAGE, Crypt, line, smooth, spiral


# ------------------------------------------------------------------- materials (as in relief.py)

def even(v): return v * max(1, WIDE[0] / 1.8)


def plain(dark, mid, light, coarse=.4, bumps=.22, gloss=.3, long=1.3):
    """one that is only grained"""
    def f(u, v, seed):
        v = even(v)
        n = rough(u * coarse + seed * 7, v * long + seed * 3, 0)
        fine = rough(u * coarse * 5 + seed, v * long * 2.6 + 5, 1)
        return ramp(n * .85 + fine * .5 - .2, dark, mid, light), (n - .5) * bumps + (fine - .5) * bumps * .8, gloss
    return f
def polished(dark, mid, light, lines=.5):
    """a metal that is cared for: bright along its middle, a fine line on both sides"""
    def f(u, v, seed):
        w = even(v)
        n, fine = rough(u * .3 + seed * 7, w * .8 + seed * 3, 0), rough(u * 1.9 + seed, w * 2.6 + 5, 1)
        cut = np.clip(1 - np.abs(np.abs(v) - .52) * 9, 0, 1) * lines
        # it has been out in the weather
        old = np.clip((rough(u * .45 + seed * 5, w * .7 + 2, 2) - .44) * 4, 0, 1) * (.4 + .9 * fine)
        dent = np.clip((rough(u * 1.0 + seed, w * 1.4, 3) - .64) * 8, 0, 1)
        return ramp(.10 + .62 * n + .22 * (1 - np.abs(v)) + .18 * (fine - .5), dark, mid, light) * (1 - .5 * cut - .42 * old - .15 * dent)[..., None], (n - .5) * .14 + (fine - .5) * .16 - cut * .22 - dent * .2, .6
    return f


def veins(u, v, seed, f=.55, w=9):
    """1 in the middle of a crack, 0 beside"""
    a = rough(u * f + seed * 7, v * f * 2.2 + seed * 3, 0)
    b = rough(u * f * 1.7 + seed * 5, v * f * 3 + seed, 2)
    return np.maximum(np.clip(1 - np.abs(a - .5) * w * 3, 0, 1), np.clip(1 - np.abs(b - .52) * w * 4, 0, 1) * .8)
def cracked(stone, hot, f=.55, much=1.0):
    """dark stone or metal with a light in its cracks"""
    def g(u, v, seed):
        v = even(v) * (.62 if WIDE[0] > 3 else 1)
        n = rough(u * .5 + seed * 7, v * 1.4 + seed * 3, 0)
        fine = rough(u * 2.6 + seed, v * 3.6 + 5, 1)
        few = .36 if WIDE[0] > 3 else .47
        c = veins(u, v, seed, f) * np.clip((rough(u * .22 + seed, v * .5, 3) - few) * 6, 0, 1) * much
        glow = ramp(c, (0, 0, 0), hot[0], hot[1], hot[2]) * np.clip(c * 3, 0, 1)[..., None]
        return ramp(n * .9 + fine * .5 - .22, *stone) * (1 - .8 * c)[..., None] + glow * .3, (n - .5) * .4 + (fine - .5) * .32 - c * .35, .25, glow * .85
    return g
def flame(*colors):
    """all light: white-hot along its middle"""
    def f(u, v, seed):
        n = rough(u * .35 + seed * 7, v * 1.2 + seed, 0)
        c = ramp(np.clip((1 - np.abs(v)) * .85 + (n - .5) * .7, 0, 1), *colors)
        return c * .15, (n - .5) * .1, 0, c * .92
    return f


def frosted(u, v, seed):
    """cold steel, rime on its upper side"""
    v = even(v)
    n = rough(u * .4 + seed * 7, v * 1.3 + seed * 3, 0)
    fine = rough(u * 2.8 + seed, v * 3.6 + 5, 1)
    rime = np.clip((rough(u * .6 + seed * 3, v * 1.1 + 4, 2) - .47) * 7, 0, 1) * (.45 + .55 * fine)
    c = ramp(n * .9 + fine * .5 - .22, (24, 33, 44), (56, 74, 92), (112, 136, 156))
    return c * (1 - rime[..., None]) + np.array((208, 228, 240)) * rime[..., None], (n - .5) * .3 + (fine - .5) * .28 + rime * .22, .45
def ice(u, v, seed):
    n = rough(u * .5 + seed * 7, v * 1.2 + seed * 3, 0)
    c = ramp(.2 + .6 * n + .35 * (1 - np.abs(v)), (26, 74, 116), (92, 158, 204), (190, 228, 246))
    return c * .75, (n - .5) * .3, 1.0, c * .16
def snow(u, v, seed):
    n = rough(u * 1.6 + seed * 7, v * 1.4 + seed * 3, 1)
    return ramp(n * .9 + .1, (170, 196, 218), (222, 236, 246), (250, 253, 255)), (n - .5) * .4, .15


def marble(u, v, seed):
    v = even(v)
    vein = veins(u, v, seed, .3, 7)
    n = rough(u * .4 + seed * 3, v * .9 + seed, 1)
    return ramp(n, (168, 156, 136), (216, 208, 192), (246, 242, 232)) * (1 - .22 * vein)[..., None], (n - .5) * .08 - vein * .05, .5


def hewn(u, v, seed):
    """sandstone cut by dwarves, worn, a groove along both sides"""
    cut = np.clip(1 - np.abs(np.abs(v) - .55) * 8, 0, 1) * (WIDE[0] < 3)
    v = even(v) * 1.15
    n = rough(u * .30 + seed * 7, v * .34 + seed * 3, 0)
    fine = rough(u * 2.1 + seed, v * 2.2 + 5, 1)
    chip = np.clip((rough(u * .8 + seed * 5, v * .9 + 1, 2) - .60) * 8, 0, 1)
    crack = np.clip(1 - np.abs(rough(u * .16 + seed * 3, v * .17 + 7, 4) - .5) * 60, 0, 1) * (WIDE[0] > 3)
    chip = np.maximum(chip, crack * 1.6)
    return ramp(n * .7 + fine * .55 - .14, (46, 47, 50), (98, 98, 97), (156, 153, 144)) * (1 - .45 * cut - .25 * chip)[..., None], (n - .5) * .25 + (fine - .5) * .3 - cut * .3 - chip * .3, .1


def rope(u, v, seed):
    """fibres laid slantwise"""
    lay = np.abs(((u * .9 + v * .75 + seed) % 1) - .5) * 2
    fine = rough(u * 2 + v * 3 + seed, v * 6 - u * 2, 1)
    wet = np.clip((rough(u * .3 + seed * 3, v * .4, 2) - .5) * 5, 0, 1)[..., None]
    c = ramp(.75 * lay + .5 * fine - .2, (50, 38, 24), (120, 96, 62), (182, 156, 110))
    return c * (1 - .45 * wet) + np.array((34, 78, 72)) * .3 * wet, lay * .5 + (fine - .5) * .2, .25
def coral(u, v, seed):
    n = rough(u * 2.4 + seed * 7, v * 2.6 + seed, 1)
    return ramp(n, (78, 20, 26), (154, 50, 46), (214, 122, 102)), (n - .5) * .55, .3
def shell(u, v, seed):
    band = np.clip(np.sin(u * .55 + np.abs(v) * 1.6 + seed + 1.6 * noise(u * .2, seed, 1)) * 2.2 + .2, 0, 1)
    fine = np.abs(((u * 1.1) % 1) - .5)
    return ramp(band, (196, 176, 148), (152, 96, 68), (88, 44, 36)), (fine - .25) * .35, .5
def pearl(u, v, seed):
    n = noise(u * .8 + seed, v, 1)
    return ramp(n, (140, 138, 150), (206, 202, 208), (166, 188, 190)), 0 * u, .9
def drowned(u, v, seed):
    """iron that lay in the sea"""
    v = even(v)
    n = rough(u * .4 + seed * 7, v * 1.4 + seed * 3, 0)
    fine = rough(u * 2.4 + seed, v * 3.6 + 5, 1)
    green = np.clip((rough(u * .35 + seed * 3, v * .9 + 4, 2) - .46) * 6, 0, 1)[..., None]
    c = ramp(n * .9 + fine * .5 - .22, (30, 38, 40), (66, 78, 78), (124, 136, 130))
    return c * (1 - .7 * green) + ramp(fine, (26, 88, 80), (92, 166, 142)) * .7 * green, (n - .5) * .34 + (fine - .5) * .4, .3


def timber(u, v, seed):
    n = rough(u * .12 + seed * 7, v * 2.4 + seed * 3 + noise(u * .1, seed, 3) * 1.6, 0)
    fine = rough(u * .5 + seed, v * 8 + 5, 1)
    split = np.clip((rough(u * .10 + seed, v * 5 + 2, 3) - .62) * 9, 0, 1)
    return ramp(n * .8 + fine * .45 - .15, (28, 17, 12), (70, 43, 28), (124, 84, 54)) * (1 - .6 * split)[..., None], (n - .5) * .4 + (fine - .5) * .25 - split * .3, .1
def tusk(u, v, seed):
    n = rough(u * .16 + seed * 7, v * 2.2 + seed * 3, 0)
    fine = rough(u * .8 + seed, v * 7 + 5, 1)
    dirt = np.clip((rough(u * .35 + seed * 3, v * 1.2, 2) - .5) * 5, 0, 1)[..., None]
    return ramp(n * .8 + fine * .4 - .05, (92, 74, 50), (182, 162, 124), (232, 220, 190)) * (1 - .4 * dirt), (n - .5) * .2 + (fine - .5) * .14, .4
def horn(u, v, seed):
    """black, in rings"""
    w = even(v)
    ring = np.abs(((u * (.20 if WIDE[0] < 3 else .13) + .9 * noise(u * .09, seed, 1) + .16 * noise(u * .3, w * .5, 2) + .07 * v * v) % 1) - .5) * 2
    n, fine = rough(u * .22 + seed * 7, w * .8 + seed * 3, 0), rough(u * .9 + seed, w * 2.4, 1)
    split = np.clip((rough(u * .07 + seed, w * 1.5 + 3, 3) - .60) * 8, 0, 1)
    return ramp(.12 * ring + .75 * n + .35 * fine - .16, (12, 12, 11), (40, 41, 36), (112, 110, 94)) * (1 - .5 * split)[..., None], np.minimum(ring, .7) * .9 + (n - .5) * .4 + (fine - .5) * .3 - split * .4, .3


GOLD = polished((52, 31, 11), (152, 104, 42), (238, 198, 112))
BRONZE = plain((44, 28, 14), (122, 82, 42), (198, 148, 84), .35, .2, .5)
LAVA = ((120, 18, 2), (246, 92, 12), (255, 214, 96))
VILE = ((8, 62, 4), (76, 206, 20), (212, 255, 120))
RUNE = ((14, 70, 110), (70, 184, 235), (220, 250, 255))


def cloth(R, x, y, w, h, z, color, tail, seed=3, folds=2.6, hem=None, paint=None):
    """hangs from y, w to each side. tail(u): how much of its length there is, u from -1 to 1"""
    at, X, Y = R.window(x - w - 1, y - 1, x + w + 1, y + h + 1)
    v = np.clip((Y - y) / h, 0, 1)
    u = (X - x - 1.4 * np.sin(v * 4.2 + seed) * v) / w
    long = tail(np.clip(u, -1, 1))
    fine = noise(X * 3.1, Y * .5, 1) * .5 + noise(X * .5, Y * 3.1, 2) * .5
    n = rough(X * .12 + seed, Y * .08, 3)
    on = (np.abs(u) < 1) & (Y >= y) & (v < long)
    fold = np.sin(u * folds * math.pi + v * 1.6 + seed + 1.5 * n)
    c = ramp(.30 + .35 * n + .20 * fold + .22 * (fine - .5) + .1, *color) * (1 - .25 * v)[..., None]
    if hem is not None:
        edge = (np.abs(u) > .84) | (v > long - .055)
        c = np.where(edge[..., None], ramp(.35 + .3 * fold + .3 * fine, *hem), c)
    if paint is not None:
        # (worn off at places)
        much, tint = paint((X - x - 1.4 * np.sin(v * 4.2 + seed) * v), Y - y)
        much = np.clip(much, 0, 1) * np.clip(1.9 - 1.7 * rough(X * .5, Y * .5, 2), .25, 1)
        c = c * (1 - much[..., None]) + ramp(.35 + .3 * fold + .4 * (fine - .5) + .15, *tint) * much[..., None]
    R.lay(at, z + fold * (.6 + 1.3 * v) + (fine - .5) * .25, on, c, .08)


class More(Crypt):
    """what they share"""
    grit = .6
    shine = 1.0
    jewel = (120, 190, 235)

    def orb(self, x, y, r, z, paint, flat=.8):
        """a big ball. paint(x and y in its radii, how far from its middle) as a material"""
        at, X, Y = self.R.window(x - r, y - r, x + r, y + r)
        u, v = (X - x) / r, (Y - y) / r
        d = np.hypot(u, v)
        # as seen on something round
        k = 1 + .35 * np.clip(d, 0, 1) ** 2
        rgb, bump, gloss, *light = paint(u * k, v * k, d)
        self.R.lay(at, z + flat * r * np.sqrt(np.maximum(0, 1 - d * d)) + bump, d < 1, rgb, gloss, *light)
    def lamp(self, x, y, r, z, *colors):
        """a light with depth: clouds in it, white in the middle"""
        def paint(u, v, d):
            n = rough(u * 2.2 + 3, v * 2.2, 1)
            c = ramp(np.clip(1.12 - d * .92 + (n - .5) * .75, 0, 1), *colors)
            return c * .1, (n - .5) * .2, .3, c * .92
        self.orb(x, y, r, z, paint)
    def dot(self, x, y, r, z, mat): self.R.tube([(x - .02, y, z, r), (x + .02, y, z, r)], mat, self.r.randrange(90))
    def curl(self, x, y, angle, size, thick, z=1.4, mat=None, way=None, turns=1.0):
        """a scroll: goes off that way and rolls up"""
        way = way or self.r.choice((-1, 1))
        pts, a = [(x, y)], angle
        for i in range(18):
            a += way * (.04 + i * .040 * turns)
            step = size * .15 * (1 - i * .042)
            pts.append((pts[-1][0] + math.cos(a) * step, pts[-1][1] + math.sin(a) * step))
        p, t = smooth(pts, 90), np.linspace(0, 1, 90)
        self.R.tube(np.stack([p[:, 0], p[:, 1], z + .8 * t, thick * (1 - .55 * t)], 1), mat or self.mat(self.metal), self.r.randrange(90))
        self.dot(*pts[-1], thick * .85, z + .9, mat or self.mat(self.metal))
    def tongue(self, x, y, angle, long, r, z, mat):
        """a flame"""
        t = np.linspace(0, 1, 40)
        a, b = self.r.uniform(2, 4), self.r.uniform(0, 6)
        off = np.sin(t * a + b) * long * .16 * t - math.sin(b) * 0
        c, s = math.cos(angle), math.sin(angle)
        self.R.tube(np.stack([x + c * long * t - s * off, y + s * long * t + c * off, z + 0 * t, r * np.interp(t, (0, .25, 1), (.55, 1, .04))], 1), mat, self.r.randrange(90))
    def fan(self, x, y, parts, z=1.6):
        """gems out of one place: angle, length, width"""
        for a, l, w in parts:
            self.R.gem(x + math.cos(a) * l * .3, y + math.sin(a) * l * .3, a, l, w, z=z + self.r.uniform(0, .6), color=[min(255, c * self.r.uniform(.85, 1.12)) for c in self.jewel], seed=self.r.randrange(50), shine=self.shine)
    def corner(self, x, y, angle, size):
        for d, k in ((0, 1), (-.75, .62), (.75, .62)): self.spike(x, y, angle + d, size * .62 * k, size * .15, 1.3, .1)
        self.rivet(x, y, size * .17, 1.8)


# =================================================================== frost

class Frost(More):
    """cold steel under rime, icicles and clear ice; at the bar's ends a blade that froze where it was put"""
    tone = ((7, 10, 14), (34, 47, 60), (86, 110, 130), (178, 206, 224))
    face = ((4, 9, 16), (12, 36, 58), (32, 80, 118), (136, 194, 224))
    hides = (((8, 14, 22), (38, 66, 92), (102, 146, 176), (222, 240, 250)), ((14, 13, 24), (62, 60, 98), (132, 132, 178), (228, 230, 250)))
    eyes = ((120, 220, 255), (190, 150, 255))
    core, dusk, earth, paper = (150, 208, 240), (.86, 1.0, 1.14), (.52, .66, .78), (.84, .93, 1)
    grit = .75
    metal, bind, ridge = frosted, ice, .62
    jewel = (118, 186, 232)

    def rivet(self, x, y, r, z=1.4): self.R.gem(x, y, self.r.uniform(-2.2, -.9), r * 1.5, r * .9, z=z, color=self.jewel, seed=self.r.randrange(50), shine=.6)
    def spike(self, x, y, angle, long, r, z=.9, bent=.25):
        self.R.gem(x + math.cos(angle) * long * .15, y + math.sin(angle) * long * .15, angle, long, r * 1.15, z=z, color=[c * self.r.uniform(.8, 1.1) for c in self.jewel], seed=self.r.randrange(50), shine=.7)
    def drip(self, x, y, long, r, z=1.2):
        """an icicle"""
        t = np.linspace(0, 1, 24)
        self.R.tube(np.stack([x + self.r.uniform(-.3, .3) * t, y + long * t, z + 0 * t, r * (1 - t) ** .7 * (1 + .14 * np.sin(t * 19)) + .06], 1), ice, self.r.randrange(90))
    def strap(self, x, y, angle, r, n=4):
        """snow that stayed, and what drips from it"""
        c, s = math.cos(angle), math.sin(angle)
        flat = abs(c) > .7
        self.drift((x - c * n * r * .5, y - s * n * r * .5), (x + c * n * r * .5, y + s * n * r * .5), r * .72, 1.0 + r * .3, -r * .5 if flat else 0)
        if flat:
            for _ in range(n // 2 + 1):
                self.drip(x + c * self.r.uniform(-.5, .5) * n * r * .8, y + r * .5, r * self.r.uniform(1.5, 3.4), r * .40)
    def drift(self, a, b, r, z, up=0):
        """snow along there, thin at both ends"""
        p, long = line((a, b))
        t, k = np.linspace(0, 1, len(p)), self.r.uniform(0, 50)
        w = r * np.sin(np.pi * np.clip(t, .02, .98)) ** .45 * (.62 + .75 * rough(t * long * .45 / max(.6, r) + k, 0 * t, 1))
        self.R.tube(np.stack([p[:, 0], p[:, 1] + up - w * .25, z + 0 * t, w], 1), snow, self.r.randrange(90), flat=.8)
    def collar(self, x, y, angle, r):
        for k in (-1, 1):
            a = angle + k * math.pi / 2
            for d in (-.5, .3): self.spike(x + math.cos(angle) * d * r, y + math.sin(angle) * d * r, a + self.r.uniform(-.5, .5), r * self.r.uniform(1.4, 2.6), r * .5, .9)
    def patch(self, x, y, out, kind):
        c, s = math.cos(out), math.sin(out)
        at = lambda d: (x - s * d, y + c * d)
        way = out + math.pi / 2
        if kind == 0:
            for d in (-4.5, -2, .5, 3.4): self.spike(*at(d), out + self.r.uniform(-.5, .5), self.r.uniform(4, 8), 1.3, 1.0)
        elif kind == 1: self.strap(x, y, way, 2.0, 8)
        elif kind == 2:
            for d in np.linspace(-7, 7, 8): self.drip(at(d)[0], at(d)[1], self.r.uniform(3.5, 9) * (1 - abs(d) / 11), .85)
            self.strap(x, y, way, 1.7, 9)
        else:
            self.fan(x, y, [(out + d, l, w) for d, l, w in ((0, 8.5, 1.7), (.7, 6, 1.3), (-.75, 5.4, 1.2), (1.35, 3.6, 1.0), (-1.4, 3.4, 1.0))])
            self.strap(x, y, way, 1.6, 4)
    def crest(self, x, y, size, side=-1):
        self.fan(x, y + size * .1, [(-1.57 + d, size * l, size * w) for d, l, w in ((-1.35, .40, .09), (1.3, .38, .09), (-.85, .58, .12), (.8, .54, .12), (-.35, .66, .13), (.38, .62, .12), (0, .82, .17))])
        self.drift((x - size * .44, y + size * .26), (x + size * .44, y + size * .24), size * .17, 3.0)

    def statue(self):
        r, R = self.r, self.R
        # crystals behind
        for x, y, a, l, w, z in ((46, 104, -2.72, 40, 6.4, 1), (48, 100, -2.25, 58, 7.6, 3), (54, 104, -1.98, 40, 6, 5), (74, 104, -.98, 40, 5.6, 2), (68, 100, -1.28, 58, 7, 1), (34, 114, -2.95, 28, 5, 4), (84, 104, -.62, 26, 4.4, 3)):
            R.gem(x, y, a, l, w, z=z, color=[c * k for k in (r.uniform(.6, .9),) for c in (96, 160, 212)], seed=r.randrange(50), shine=.30, flaws=1)
        # the blade
        top, low = np.array((50., 34.)), np.array((63., 122.))
        t = np.linspace(0, 1, 120)
        p = top + (low - top) * t[:, None]
        w = 6.6 * np.interp(t, (0, .06, .12, 1), (.7, 1.15, 1, .72))
        for k in (.33, .61): w = w * (1 - .16 * np.exp(-((t - k) / .012) ** 2))
        R.tube(np.stack([p[:, 0], p[:, 1], 13 + 0 * t, w], 1), frosted, 14, flat=.8, edge=.5)
        u = (low - top) / np.hypot(*(low - top)); n = np.array((-u[1], u[0]))
        shine = flame((30, 90, 150), (110, 200, 250), (235, 252, 255))
        for i, k in enumerate((.17, .28, .39, .50, .61)):
            q = top + (low - top) * k
            for a, b in (((-1.8, -2.6), (1.4, -.4)), ((1.4, -.4), (-1.2, 2.4)))[:1 + i % 2] + (((0, -3.2), (0, 3.2)),):
                e = [tuple(q + n * a_ + u * b_) for a_, b_ in (a, b)]
                R.tube([(*e[0], 17.6, .42), (*e[1], 17.6, .42)], shine, i)
        # guard, grip and pommel
        for side in (-1, 1):
            q = smooth([top + n * side * d + u * e for d, e in ((0, 1), (8, 1.5), (16, -1.5), (23, -8))], 60)
            f = np.linspace(0, 1, 60)
            R.tube(np.stack([q[:, 0], q[:, 1], 17 + 0 * f, 3.6 * (1 - .72 * f) + .1], 1), frosted, 30 + side, flat=.9, edge=.6)
            q = top + n * side * 10 + u * .6
            self.drip(q[0], q[1] + 2, 9, 1.0, 17)
        for i in range(8):
            q = top - u * (4 + i * 2.1)
            R.tube([(*(q - n * 2.2), 15.5, 1.1), (*(q + n * 2.2 - u * .8), 15.5, 1.1)], plain((12, 16, 26), (32, 44, 66), (70, 92, 122)), i)
        q = top - u * 23
        self.dot(*q, 4.4, 15, frosted)
        R.gem(q[0], q[1], -1.7, 3.6, 2.4, z=19, color=(110, 200, 255), seed=3)
        R.gem(top[0] + u[0], top[1] + u[1], -1.7, 4.2, 2.9, z=20, color=(110, 200, 255), seed=5)
        # what it stands in
        for x, y, a, l, w, z in ((44, 116, -2.1, 24, 5, 21), (56, 122, -1.72, 22, 4.6, 24), (68, 120, -1.35, 28, 5, 22), (28, 120, -2.5, 20, 4.4, 20), (77, 122, -1.0, 16, 3.6, 23)):
            R.gem(x, y, a, l, w, z=z, color=[c * k for k in (r.uniform(.8, 1.0),) for c in self.jewel], seed=r.randrange(50), shine=.35, flaws=1)
        at, X, Y = R.window(0, 100, 106, 129)
        top = 121 - 7 * np.sin(np.clip(X / 104, 0, 1) * math.pi) ** .8 - 5 * (rough(X * .10, 0 * X + 3, 1) - .5) * 2 - 1.6 * (rough(X * .4, 0 * X, 2) - .5)
        d = Y - top
        n = rough(X * .22, Y * .30, 1)
        R.lay(at, 24 + 3.4 * np.sqrt(np.clip(d, 0, 6)) + (n - .5) * 5 + (rough(X * 2, Y * 2, 2) - .5) * .5, (d > 0) & (X < 105) & (X > 1.5), ramp(n + .1 - .035 * np.clip(d, 0, 9), (112, 146, 178), (184, 208, 226), (244, 250, 255)), .15)
        self.plaque((30, 44, 58))
        self.drift((81.5, 95), (89.6, 88.6), 2.0, 27); self.drift((89.6, 88.6), (97.6, 95), 1.8, 27)


# =================================================================== molten

BASALT = cracked(((14, 12, 12), (40, 35, 34), (84, 76, 72)), LAVA)
class Molten(More):
    """black rock with fire in its cracks; claws of it hold a molten heart at the bar's ends"""
    tone = ((10, 7, 6), (44, 33, 28), (100, 76, 62), (196, 150, 112))
    face = ((14, 4, 2), (58, 15, 4), (124, 40, 8), (244, 150, 54))
    hides = (((14, 6, 4), (74, 26, 12), (176, 68, 20), (255, 196, 90)), ((10, 10, 12), (42, 40, 44), (98, 92, 94), (200, 184, 172)))
    eyes = ((255, 220, 90), (255, 110, 30))
    core, dusk, earth, paper = (255, 150, 50), (1.08, .90, .80), (.76, .58, .50), (.97, .85, .76)
    grit = .9
    metal, point, bind, ridge = BASALT, plain((12, 11, 14), (34, 32, 38), (96, 92, 100), .5, .2, .8), cracked(((16, 12, 10), (50, 40, 36), (96, 82, 74)), LAVA, .9, 1.2), .6
    jewel = (255, 120, 24)

    def rivet(self, x, y, r, z=1.4): self.dot(x, y, r * .9, z, flame((150, 24, 2), (255, 120, 16), (255, 232, 140)))
    def collar(self, x, y, angle, r):
        """a lump of slag"""
        for d in (-.9, .1, .9): self.dot(x + math.cos(angle) * d * r + self.r.uniform(-.2, .2), y + math.sin(angle) * d * r + self.r.uniform(-.2, .2), r * self.r.uniform(1.0, 1.35), .5, self.mat(self.bind))
    def drop(self, x, y, long, r, z=1.4):
        """runs down and hangs"""
        t = np.linspace(0, 1, 30)
        self.R.tube(np.stack([x + .3 * np.sin(t * 5), y + long * t, z + 0 * t, r * np.interp(t, (0, .3, .72, .92, 1), (1, .5, .55, .95, .5))], 1), flame((150, 24, 2), (252, 104, 12), (255, 214, 110)), self.r.randrange(90))
    def patch(self, x, y, out, kind):
        c, s = math.cos(out), math.sin(out)
        at = lambda d: (x - s * d, y + c * d)
        if kind == 0:
            for d in (-5, -2, 1.2, 4.4): self.spike(*at(d), out + self.r.uniform(-.4, .4), self.r.uniform(3.6, 7.4), 1.5, .9)
            for d in (-5, -2.5, 0, 2.5, 5): self.dot(*at(d), self.r.uniform(1.4, 2.1), .8, BASALT)
        elif kind == 1:
            for d in (-3.6, 0, 3.4): self.tongue(*at(d), -math.pi / 2 + self.r.uniform(-.3, .3), self.r.uniform(6, 9), 1.5, 1.4, flame((130, 16, 0), (250, 96, 8), (255, 220, 110)))
            for d in (-5, -2, 1, 4): self.dot(*at(d), 1.9, 1.4, BASALT)
        elif kind == 2:
            for d in (-4, .5, 3.6): self.drop(*at(d), self.r.uniform(4.5, 9), 1.15)
            for d in (-5.4, -2.2, 1.4, 5): self.dot(*at(d), 1.8, 1.2, BASALT)
        else:
            for d in (-4.5, -1.4, 1.8, 4.8): self.dot(*at(d), self.r.uniform(1.8, 2.7), .7, BASALT)
            self.rivet(*at(.2), 1.8, 2.8)
    def crest(self, x, y, size, side=-1):
        for a in (-2.6, -2.05, -1.57, -1.1, -.55): self.tongue(x, y, a, size * self.r.uniform(.55, .85), size * .13, .8, flame((120, 14, 0), (246, 88, 8), (255, 220, 110)))
        for a in np.linspace(.2, 2.94, 6): self.dot(x + math.cos(a) * size * .30, y + math.sin(a) * size * .26, size * .16, 1.8, BASALT)
        for k in (-1, 1): self.spike(x + k * size * .30, y + size * .08, -1.57 + k * .75, size * .5, size * .11, 1.8, .1)
        self.dot(x, y, size * .25, 2.4, cracked(((60, 12, 2), (150, 40, 6), (210, 84, 16)), LAVA, .5, 1.4))

    def statue(self):
        r, R = self.r, self.R
        fire = ((70, 8, 0), (188, 40, 2), (250, 118, 14), (255, 206, 86), (255, 246, 190))
        R.fire(50, 80, 22, 78, fire, 3, .02, .9); R.fire(49, 78, 19, 62, fire, 8, -.03, 1.0)
        def heart(u, v, d):
            """plates of crust that swim on it, darker and closer towards its edge"""
            n, fine = rough(u * 1.3 + 5, v * 1.3 + 2, 0), rough(u * 6 + 1, v * 6, 1)
            seam = np.maximum(1 - np.abs(n - .5) * 9, 1 - np.abs(rough(u * 1.7 + 11, v * 1.7 + 4, 2) - .5) * 11)
            heat = np.clip(.84 - .55 * d + .30 * np.clip(seam, -1, 1) + .25 * (fine - .5), 0, 1)
            c = ramp(heat, (22, 4, 2), (120, 18, 0), (226, 66, 2), (255, 138, 14), (255, 214, 84), (255, 246, 190))
            return ramp(fine, (16, 9, 8), (52, 28, 20)), (1 - heat) * 1.6 + (fine - .5) * .5, .2, c * .95 * np.clip(heat * 1.6, 0, 1)[..., None]
        self.orb(50, 68, 19, 4, heart)
        back = cracked(((12, 10, 11), (36, 32, 32), (80, 72, 70)), LAVA, .13)
        for pts, w, z in ((((70, 122), (92, 92), (88, 58), (68, 42)), 8, 5), (((60, 124), (28, 112), (9, 82), (18, 48), (40, 33)), 10.5, 16), (((62, 124), (40, 110), (28, 90), (32, 70), (45, 61)), 7.4, 25), (((72, 122), (74, 102), (70, 84), (58, 72)), 6.6, 26), (((44, 124), (20, 118), (4, 104), (2, 88)), 5.6, 24)):
            p, t = smooth(pts), np.linspace(0, 1, 160)
            q = w * np.interp(t, (0, .2, .55, 1), (.9, 1, .74, .03)) * (1 + .10 * np.sin(t * 26) + .06 * np.sin(t * 57))
            R.tube(np.stack([p[:, 0], p[:, 1], z + 0 * t, q], 1), back, r.randrange(90), flat=.8)
        for i in range(17):
            x, w = 7 + i * 5.6, r.uniform(4, 7.6)
            y = 126 - 6 * math.sin(i / 16 * math.pi) + r.uniform(-2, 2)
            a = r.uniform(-.7, .7)
            R.tube([(x - math.cos(a) * w * .6, y - math.sin(a) * w * .6, 28, w * .7), (x + math.cos(a) * w * .6, y + math.sin(a) * w * .6, 28 + r.uniform(0, 2), w * .9)], back, i, edge=.6)
        for x, y in ((30, 113), (56, 116), (76, 114)): self.drop(x, y, 12, 1.7, 37)
        self.plaque((34, 26, 23))


# =================================================================== moonlight

SILVER = polished((34, 37, 52), (104, 111, 134), (214, 220, 236))
class Moonlight(More):
    """night elf silver, violet glass and the moon"""
    tone = ((8, 8, 14), (42, 44, 62), (104, 110, 138), (204, 212, 236))
    face = ((8, 5, 18), (32, 21, 64), (72, 50, 124), (178, 158, 230))
    hides = (((12, 12, 24), (64, 66, 100), (146, 152, 190), (240, 244, 255)), ((16, 6, 28), (66, 36, 104), (138, 92, 184), (226, 200, 250)))
    eyes = ((190, 160, 255), (150, 240, 255))
    core, dusk, earth, paper = (186, 172, 246), (.94, .92, 1.16), (.62, .60, .80), (.90, .89, 1)
    grit = .55
    metal, point, bind, ridge = SILVER, SILVER, polished((30, 16, 58), (84, 54, 146), (176, 146, 234)), .8
    jewel = (150, 96, 240)

    def rivet(self, x, y, r, z=1.4): self.dot(x, y, r, z, pearl)
    def collar(self, x, y, angle, r):
        c, s = math.cos(angle), math.sin(angle)
        for d in (-1, 1): self.R.tube([(x + c * d * r * .9 - s * k * r * 1.3, y + s * d * r * .9 + c * k * r * 1.3, 1.0 + r * .5 * (1 - k * k), r * .32) for k in np.linspace(-1, 1, 7)], SILVER, self.r.randrange(90))
        self.R.gem(x - c * r * .3, y - s * r * .3, angle, r * 1.0, r * .8, z=1.6 + r * .4, color=self.jewel, seed=self.r.randrange(50), shine=.8)
    def mark(self, x, y, angle, r):
        if self.r.random() < .5: self.collar(x, y, angle, r)
        else:
            for k in (-1, 1): self.curl(x, y, angle + k * .5 + (0 if self.r.random() < .5 else math.pi), r * 4.4, r * .42, 1.2, way=k)
            self.rivet(x, y, r * .6, 1.8)
    def moon(self, x, y, r, z, open_=0.0, mat=SILVER, fat=.30):
        """a crescent, open to that side"""
        a = np.linspace(open_ + .75, open_ + 2 * math.pi - .75, 90)
        t = np.linspace(-1, 1, 90)
        w = r * fat * np.sqrt(np.maximum(0, 1 - np.abs(t) ** 1.7)) + .08
        k = r * .78 + (r * .22 - w * .0)
        self.R.tube(np.stack([x + (k - w) * np.cos(a), y + (k - w) * np.sin(a), z + 0 * a, w], 1), mat, self.r.randrange(90), flat=.8, edge=.62)
    def patch(self, x, y, out, kind):
        c, s = math.cos(out), math.sin(out)
        at = lambda d: (x - s * d, y + c * d)
        way = out + math.pi / 2
        if kind == 0:
            for k in (-1, 1): self.curl(x, y, out + k * 1.0, 11, .85, 1.2, way=k)
            self.R.gem(x, y, out, 3.4, 1.7, z=2.2, color=self.jewel, seed=4)
        elif kind == 1:
            self.moon(x + c * 2.4, y + s * 2.4, 5.2, 1.6, out)
            self.rivet(x + c * 3.2, y + s * 3.2, 1.2, 2.2)
        elif kind == 2:
            # a drop of glass on a thread
            self.collar(x, y, way, 1.7)
            self.R.tube([(x, y, 1.4, .28), (x, y + 6, 1.4, .28)], SILVER, 3)
            self.R.gem(x, y + 7, math.pi / 2, 4.2, 1.7, z=1.6, color=self.jewel, seed=7)
        else:
            for d, k in ((-3.5, -1), (3.5, 1)): self.curl(*at(d), way + (0 if k > 0 else math.pi), 8, .7, 1.2, way=-k)
            for d in (-2.6, 0, 2.6): self.rivet(*at(d), 1.0 + .5 * (d == 0), 1.9)
    def crest(self, x, y, size, side=-1):
        for k in (-1, 1): self.curl(x + k * size * .2, y + size * .28, -1.57 + k * 1.25, size * .62, size * .055, 1.0, way=k)
        self.moon(x, y - size * .10, size * .50, 1.8, -1.57)
        self.R.gem(x, y - size * .06, -1.57, size * .30, size * .15, z=3.0, color=self.jewel, seed=4)
        self.rivet(x, y + size * .42, size * .09, 2.6)
    def corner(self, x, y, angle, size):
        for k in (-1, 1): self.curl(x, y, angle + k * .7, size * .95, size * .10, 1.2, way=k)
        self.R.gem(x, y, angle, size * .34, size * .18, z=2.0, color=self.jewel, seed=4)

    def star(self, x, y, r, z):
        for i in range(4): self.spike(x, y, i * math.pi / 2 - .1, r * (1 if i % 2 else .62), r * .16, z, 0)
        self.rivet(x, y, r * .20, z + .6)
    def statue(self):
        R = self.R
        glass = plain((18, 10, 40), (62, 38, 118), (138, 108, 206), .12, .1, 1.0)
        # vines of silver from the foot
        for pts, w, z in ((((84, 126), (60, 120), (34, 124), (14, 116), (6, 100), (14, 90), (22, 96), (18, 103)), 2.6, 6), (((70, 124), (50, 114), (34, 112), (24, 118), (30, 124)), 2.0, 9),
                          (((88, 88), (96, 74), (98, 60), (90, 52), (84, 58), (88, 64)), 1.9, 6), (((90, 120), (74, 114), (66, 106), (70, 98), (76, 102)), 1.8, 14)):
            p, t = smooth(pts), np.linspace(0, 1, 160)
            R.tube(np.stack([p[:, 0], p[:, 1], z + 0 * t, w * (1 - .6 * t)], 1), SILVER, 7)
            self.dot(*pts[-1], w * .8, z + .6, pearl)
        # the moon, a rim of silver on violet glass
        self.moon(48, 60, 47, 8, -.12, SILVER, .23)
        a = np.linspace(-.12 + 1.0, -.12 + 2 * math.pi - 1.0, 120); t = np.linspace(-1, 1, 120)
        w = 47 * .11 * np.sqrt(np.maximum(0, 1 - np.abs(t) ** 1.7)) + .05
        R.tube(np.stack([48 + (47 - 10.6) * np.cos(a), 60 + (47 - 10.6) * np.sin(a), 15.5 + 0 * a, w], 1), glass, 5, flat=.6)
        for k in np.linspace(1.35, 2 * math.pi - 1.35, 9):
            q = k - .12
            self.dot(48 + 36.4 * math.cos(q), 60 + 36.4 * math.sin(q), 1.7, 19, pearl)
        # within it
        R.tube([(56, 22, 9, .55), (56, 48, 9, .55)], SILVER, 3)
        for y in (28, 35, 42): self.dot(56, y, 1.2, 10, pearl)
        R.gem(56, 60, math.pi / 2, 17, 7.0, z=10, color=(140, 84, 236), seed=7, flaws=.6)
        R.gem(56, 53, -math.pi / 2, 6, 5.4, z=9.4, color=(120, 70, 210), seed=8)
        self.star(74, 40, 7, 6); self.star(68, 80, 5, 6)
        self.curl(56, 46, -2.4, 9, .8, 9, way=-1); self.curl(56, 46, -.74, 9, .8, 9, way=1)
        self.plaque((34, 30, 52))


# =================================================================== titan

class Titan(More):
    """hewn stone, bronze, and runes that still have power"""
    tone = ((12, 10, 9), (56, 48, 40), (118, 102, 82), (208, 186, 148))
    face = ((10, 7, 4), (44, 29, 14), (94, 63, 30), (206, 162, 96))
    hides = (((18, 12, 7), (88, 60, 32), (166, 122, 70), (242, 208, 148)), ((14, 15, 16), (70, 72, 74), (142, 144, 140), (230, 232, 224)))
    eyes = ((110, 210, 255), (255, 196, 90))
    core, dusk, earth, paper = (110, 200, 240), (1.04, .98, .86), (.72, .66, .56), (.96, .91, .82)
    grit = 1
    metal, point, bind, ridge = hewn, BRONZE, BRONZE, .42
    jewel = (90, 196, 244)
    glow = staticmethod(flame(*RUNE))

    def rune(self, x, y, angle, r, z):
        """a few straight strokes that shine"""
        c, s = math.cos(angle), math.sin(angle)
        put = lambda u, v: (x + c * u * r - s * v * r, y + s * u * r + c * v * r)
        for a, b in self.r.choice((((-.5, .8, -.5, -.8), (-.5, -.8, .5, -.2), (.5, -.2, -.5, .3)), ((0, .9, 0, -.9), (0, -.1, .6, -.8), (0, .1, -.6, .8)), ((-.6, .8, 0, -.8), (0, -.8, .6, .8)), ((-.5, -.8, .5, 0), (.5, 0, -.5, .8), (.5, -.8, .5, .8)))) and [((q[0], q[1]), (q[2], q[3])) for q in self.r.choice((((-.5, .8, -.5, -.8), (-.5, -.8, .5, -.2), (.5, -.2, -.5, .3)), ((0, .9, 0, -.9), (0, -.1, .6, -.8), (0, .1, -.6, .8)), ((-.6, .8, 0, -.8), (0, -.8, .6, .8)), ((-.5, -.8, .5, 0), (.5, 0, -.5, .8), (.5, -.8, .5, .8))))]:
            self.R.tube([(*put(*a), z, r * .19), (*put(*b), z, r * .19)], self.glow, 1)
    def rivet(self, x, y, r, z=1.4): self.dot(x, y, r, z, BRONZE)
    def spike(self, x, y, angle, long, r, z=.9, bent=0):
        """a wedge"""
        c, s = math.cos(angle), math.sin(angle)
        t = np.linspace(0, 1, 16)
        self.R.tube(np.stack([x + c * long * .8 * t, y + s * long * .8 * t, z + 0 * t, r * 1.2 * (1 - .8 * t)], 1), BRONZE, self.r.randrange(90), edge=.6)
    def strap(self, x, y, angle, r, n=4):
        """a bronze plate with a rune in it"""
        c, s = math.cos(angle), math.sin(angle)
        w = n * r * .42
        for d in (-w, w): self.R.tube([(x + c * d - s * k * r * 1.25, y + s * d + c * k * r * 1.25, 1.0, r * .36) for k in (-1, 1)], BRONZE, 3, edge=.7)
        self.R.tube([(x - c * w, y - s * w, .6, r * 1.12), (x + c * w, y + s * w, .6, r * 1.12)], plain((24, 20, 16), (52, 44, 36), (84, 72, 58)), 5, edge=.5)
        for d in ((0,) if n < 5 else (-.45, .45)): self.rune(x + c * d * w, y + s * d * w, angle, r * .85, 1.3 + r * .56)
    def patch(self, x, y, out, kind):
        c, s = math.cos(out), math.sin(out)
        at = lambda d: (x - s * d, y + c * d)
        way = out + math.pi / 2
        if kind == 0: self.strap(x, y, way, 2.6, 6)
        elif kind == 1:
            self.bar(at(-6), at(6), 2.6, 1.0)
            for d in (-4.4, 0, 4.4): self.rivet(*at(d), 1.2, 2.2)
        elif kind == 2:
            self.disc(x, y, 5.4, 1.2)
        else:
            for d, l in ((-4, 3.6), (0, 5.4), (4, 3.6)): self.spike(*at(d), out, l + 1.4, 1.9, 1.0)
            self.bar(at(-6.4), at(6.4), 2.2, 1.4)
            self.rune(x, y, way, 1.7, 2.6)
    def disc(self, x, y, r, z):
        a = np.linspace(0, 2 * math.pi, 60)
        for f, w, m in ((.80, .20, hewn), (.48, .13, BRONZE)): self.R.tube(np.stack([x + r * f * np.cos(a), y + r * f * np.sin(a), z + 0 * a, r * w + 0 * a], 1), m, 5, edge=.55)
        self.dot(x, y, r * .40, z - .6, plain((16, 20, 24), (34, 42, 50), (60, 72, 82)))
        self.dot(x, y, r * .24, z + .5, self.glow)
        for k in range(4): self.dot(x + r * .8 * math.cos(k * math.pi / 2 + .78), y + r * .8 * math.sin(k * math.pi / 2 + .78), r * .10, z + r * .12, BRONZE)
    def crest(self, x, y, size, side=-1):
        for a in (-2.7, -2.13, -1.57, -1.01, -.44): self.spike(x + math.cos(a) * size * .3, y + math.sin(a) * size * .3, a, size * .36, size * .10, .8)
        self.disc(x, y, size * .46, 1.8)
    def corner(self, x, y, angle, size):
        self.spike(x, y, angle, size * .62, size * .2, 1.0)
        self.dot(x, y, size * .24, 1.0, hewn); self.rivet(x, y, size * .13, 2.2)

    def statue(self):
        R = self.R
        for a, b, r, z in (((8, 122), (104, 122), 7.5, 4), ((18, 110), (92, 110), 6.5, 6), ((26, 100), (26, 116), 6, 5), ((74, 100), (74, 116), 6, 5)): self.bar(a, b, r, z)
        x, y = 50, 58
        a = np.linspace(0, 2 * math.pi, 220)
        ring = lambda r, w, z, m, e: R.tube(np.stack([x + r * np.cos(a), y + r * np.sin(a), z + 0 * a, w + 0 * a], 1), m, 9, edge=e)
        for k in range(8):
            q = k * math.pi / 4 + math.pi / 8
            c, s = math.cos(q), math.sin(q)
            for o in (-3.4, 0, 3.4): R.tube([(x + 34 * c - s * o, y + 34 * s + c * o, 8, 3.6), (x + 45.5 * c - s * o, y + 45.5 * s + c * o, 8, 3.2)], hewn, k * 5, edge=.8)
            self.R.tube([(x + 45 * c - s * o, y + 45 * s + c * o, 11, 1.5) for o in (-5, 5)], BRONZE, k, edge=.7)
        at, X, Y = R.window(0, 8, 100, 108)
        d = np.hypot(X - x, Y - y)
        R.lay(at, np.full(X.shape, 9.), d < 38, ramp(rough(X * .3, Y * .3, 1), (18, 20, 24), (40, 44, 50), (64, 68, 74)), .2)
        ring(38, 6.4, 10, hewn, .45); ring(29.5, 2.4, 11, BRONZE, .7); ring(21, 5.4, 11, hewn, .45); ring(13, 2.2, 13, BRONZE, .7)
        for k in range(12): self.rune(x + 38 * math.cos(k * math.pi / 6), y + 38 * math.sin(k * math.pi / 6), k * math.pi / 6 + math.pi / 2, 3.1, 13.2)
        for k in range(6): self.rivet(x + 21 * math.cos(k * math.pi / 3 + .5), y + 21 * math.sin(k * math.pi / 3 + .5), 2.0, 13)
        for k in range(4):
            q = k * math.pi / 2 + .78
            R.tube([(x + 14 * math.cos(q), y + 14 * math.sin(q), 14, 1.6), (x + 30 * math.cos(q), y + 30 * math.sin(q), 14, 1.6)], BRONZE, k, edge=.7)
        self.lamp(x, y, 10.6, 6, (6, 34, 62), (24, 110, 176), (110, 208, 250), (244, 254, 255))
        for q in (22, 38, 58, 74): self.rune(q, 110, 0, 3.0, 9.4)
        self.plaque((44, 40, 35))


# =================================================================== fel

FEL = cracked(((10, 11, 10), (32, 35, 31), (74, 80, 70)), VILE, .6, .95)
class Fel(More):
    """black metal bent by demons, green fire"""
    tone = ((7, 8, 6), (34, 38, 30), (82, 90, 70), (160, 176, 128))
    face = ((3, 9, 2), (14, 40, 8), (38, 96, 14), (166, 238, 80))
    hides = (((8, 12, 6), (34, 52, 24), (84, 124, 48), (190, 236, 116)), ((12, 7, 14), (52, 32, 58), (116, 80, 124), (214, 180, 216)))
    eyes = ((190, 255, 70), (255, 90, 60))
    core, dusk, earth, paper = (150, 246, 60), (.90, 1.08, .78), (.60, .72, .48), (.90, .95, .80)
    grit = .9
    metal, point, bind, ridge = FEL, horn, plain((18, 14, 20), (48, 38, 52), (92, 78, 96), .7, .3, .3), .7
    jewel = (130, 250, 40)
    fire = staticmethod(flame((10, 60, 0), (70, 200, 10), (170, 250, 60), (240, 255, 190)))

    def rivet(self, x, y, r, z=1.4): self.dot(x, y, r * .85, z, self.fire)
    def spike(self, x, y, angle, long, r, z=.9, bent=.8):
        """a hook"""
        b = self.r.choice((-1, 1)) * self.r.uniform(.35, .75) * min(1, max(.25, bent * 1.4))
        t = np.linspace(0, 1, 30)
        a = angle + b * t * 1.8 - b * .5
        step = long * 1.15 / 29
        X, Y = x + np.cumsum(np.cos(a)) * step, y + np.cumsum(np.sin(a)) * step
        self.R.tube(np.stack([X, Y, z + 0 * t, r * 1.1 * (1 - t) ** .75 + .05], 1), horn, self.r.randrange(90))
    def collar(self, x, y, angle, r):
        for k in (-1, 1): self.spike(x, y, angle + k * math.pi / 2, r * 2.6, r * .6, 1.0)
        self.rivet(x, y, r * .8, 1.2 + r * .5)
    def patch(self, x, y, out, kind):
        c, s = math.cos(out), math.sin(out)
        at = lambda d: (x - s * d, y + c * d)
        way = out + math.pi / 2
        if kind == 0:
            for d in (-5, -1.6, 2, 5.2): self.spike(*at(d), out, self.r.uniform(4.5, 8), 1.4, 1.0)
        elif kind == 1:
            for d in (-4, -.6, 2.8): self.tongue(*at(d), -math.pi / 2 + self.r.uniform(-.3, .3), self.r.uniform(6, 10), 1.6, 1.2, self.fire)
            self.bar(at(-6), at(6), 2.0, 1.4)
        elif kind == 2:
            self.collar(*at(-3), way, 1.6); self.collar(*at(3), way, 1.6)
            self.chain(x, y, 4)
        else:
            for k in (-1, 1): self.spike(*at(k * 2.4), out + k * .5, 8.4, 1.7, 1.2)
            self.R.gem(x - c * 1.2, y - s * 1.2, out, 3.4, 1.8, z=2.0, color=self.jewel, seed=4)
    def crest(self, x, y, size, side=-1):
        for k in (-1, 1):
            for pts, w in ((((0, .10), (.34, -.02), (.52, -.34), (.40, -.72)), .115), (((.05, .22), (.42, .24), (.62, .02), (.66, -.22)), .075)):
                p, t = smooth([(x + k * a * size, y + b * size) for a, b in pts], 70), np.linspace(0, 1, 70)
                self.R.tube(np.stack([p[:, 0], p[:, 1], 1.4 + 0 * t, size * w * (1 - t) ** .7 + .06], 1), horn, 5)
        for a in (-1.9, -1.57, -1.2): self.tongue(x, y, a, size * self.r.uniform(.6, .8), size * .10, .8, self.fire)
        self.R.tube([(x, y - size * .20, 1.8, size * .17), (x, y + size * .30, 1.8, size * .10)], FEL, 6, edge=.7)
        self.R.gem(x, y + size * .06, -1.57, size * .22, size * .115, z=3.2, color=self.jewel, seed=4)

    def statue(self):
        r, R = self.r, self.R
        green = ((4, 40, 0), (26, 120, 4), (92, 220, 20), (190, 255, 90), (244, 255, 206))
        R.fire(55, 116, 33, 114, green, 5, .02, .95); R.fire(54, 112, 24, 88, green, 11, -.03, 1.05)
        black = cracked(((9, 10, 9), (28, 31, 27), (70, 76, 66)), VILE, .14, .9)
        for pts, w, z in ((((58, 110), (26, 108), (6, 80), (12, 42), (36, 12)), 11, 12), (((66, 108), (84, 92), (88, 62), (74, 34)), 8, 11), (((56, 118), (30, 122), (8, 114), (2, 98)), 6.4, 16), (((52, 104), (34, 92), (28, 72), (36, 54)), 5.6, 21)):
            p, t = smooth(pts), np.linspace(0, 1, 160)
            R.tube(np.stack([p[:, 0], p[:, 1], z + 0 * t, w * np.interp(t, (0, .2, .6, 1), (.9, 1, .66, .02))], 1), horn, r.randrange(90))
        # the brow they grow from
        for pts, w, z in ((((36, 100), (52, 108), (62, 118)), 6, 24), (((86, 98), (72, 108), (62, 118)), 6, 24), (((62, 90), (61, 108), (62, 126)), 7, 25), (((44, 118), (54, 122), (62, 127)), 5, 23), (((80, 118), (72, 122), (62, 127)), 5, 23)):
            p, t = smooth(pts, 60), np.linspace(0, 1, 60)
            R.tube(np.stack([p[:, 0], p[:, 1], z + 0 * t, w * np.interp(t, (0, .5, 1), (.3, 1, .8))], 1), black, r.randrange(90), edge=.7)
        for k in (-1, 1):
            R.tube([(62 + k * 14, 107, 31, .3), (62 + k * 9, 110.5, 31.5, 2.0), (62 + k * 5, 114, 31, .4)], self.fire, 3)
        R.gem(62, 98, -1.57, 7, 4.0, z=32, color=self.jewel, seed=4)
        self.plaque((26, 30, 22))


# =================================================================== tide

class Tide(More):
    """wet rope, coral, shells and pearls; an anchor at the bar's ends"""
    tone = ((7, 11, 12), (38, 52, 52), (92, 112, 104), (186, 200, 178))
    face = ((2, 10, 12), (8, 42, 48), (20, 86, 92), (124, 200, 188))
    hides = (((6, 16, 18), (24, 74, 78), (70, 146, 138), (190, 236, 212)), ((22, 8, 10), (100, 40, 42), (184, 92, 84), (248, 190, 168)))
    eyes = ((255, 214, 110), (120, 250, 255))
    core, dusk, earth, paper = (110, 214, 204), (.84, 1.02, 1.04), (.52, .70, .70), (.86, .95, .93)
    grit = .75
    metal, point, bind, ridge = drowned, coral, rope, .7
    jewel = (90, 220, 210)

    def bar(self, a, b, r, z=.6, ends=(1, 1)):
        """a rope of three"""
        p, long = line((a, b))
        self.twine(p, long, r, z, ends)
    def twine(self, p, long, r, z, ends=(1, 1), closed=False):
        n = len(p)
        t = np.linspace(0, 1, n)
        dx, dy = np.gradient(p[:, 0]), np.gradient(p[:, 1])
        l = np.hypot(dx, dy) + 1e-9
        turns = max(1, round(long / (5.2 * r))) if closed else long / (5.2 * r)
        f = np.interp(t, (0, .5, 1), (ends[0], 1, ends[1]))
        for i in range(3):
            w = t * turns * 2 * math.pi + i * 2 * math.pi / 3
            off = np.sin(w) * r * .52 * f
            self.R.tube(np.stack([p[:, 0] - dy / l * off, p[:, 1] + dx / l * off, z + np.cos(w) * r * .5, r * .60 * f], 1), rope, i * 7)
    def ring(self, x, y, r, a1, a2, size):
        q = np.radians(np.linspace(a1, a2, int(abs(a2 - a1) * r / 25)))
        p = np.stack([x + r * np.cos(q), y + r * np.sin(q)], 1)
        self.twine(p, r * math.radians(a2 - a1), size * 1.08, .6, closed=a2 - a1 >= 359)
        a = a1 + self.r.uniform(6, 30)
        while a < a2 - 6:
            c, s = math.cos(math.radians(a)), math.sin(math.radians(a))
            self.mark(x + r * c, y + r * s, math.radians(a) + math.pi / 2, size)
            a += math.degrees(size * self.r.uniform(11, 22) / r)
    def rivet(self, x, y, r, z=1.4): self.dot(x, y, r, z + .3, pearl)
    def spike(self, x, y, angle, long, r, z=.9, bent=.25, deep=0):
        """a branch of coral"""
        t = np.linspace(0, 1, 20)
        b = self.r.uniform(-.3, .3) * long
        c, s = math.cos(angle), math.sin(angle)
        X, Y = x + c * long * t - s * b * t * t, y + s * long * t + c * b * t * t
        self.R.tube(np.stack([X, Y, z + 0 * t, r * (.85 - .35 * t) * (1 + .1 * np.sin(t * 17))], 1), coral, self.r.randrange(90))
        if deep < 2 and long > 2.6:
            for k in (-1, 1):
                i = self.r.randrange(7, 15)
                self.spike(X[i], Y[i], angle + k * self.r.uniform(.5, .95), long * self.r.uniform(.42, .62), r * .72, z + .1, bent, deep + 1)
    def shell(self, x, y, angle, size, z=1.6):
        """a scallop: ribs out of one place"""
        for i, d in enumerate(np.linspace(-1.0, 1.0, 7)):
            l = size * (1 - .22 * abs(d))
            c, s = math.cos(angle + d), math.sin(angle + d)
            t = np.linspace(0, 1, 16)
            self.R.tube(np.stack([x + c * l * t, y + s * l * t, z + size * .20 * np.sin(t * 2.6), size * (.06 + .14 * t)], 1), plain((150, 92, 76), (226, 178, 148), (250, 228, 204), .9, .1, .6), 4)
        self.R.tube([(x - math.sin(angle) * k * size * .2, y + math.cos(angle) * k * size * .2, z + .4, size * .13) for k in (-1, 0, 1)], plain((150, 92, 76), (226, 178, 148), (250, 228, 204)), 2)
    def collar(self, x, y, angle, r):
        if self.r.random() < .5: self.strap(x, y, angle, r, 4)
        else:
            self.shell(x - math.cos(angle) * r * .3, y - math.sin(angle) * r * .3, angle + self.r.choice((-1, 1)) * 1.57, r * 2.0, 1.4)
    def patch(self, x, y, out, kind):
        c, s = math.cos(out), math.sin(out)
        at = lambda d: (x - s * d, y + c * d)
        way = out + math.pi / 2
        if kind == 0:
            for d, l in ((-3, 6.5), (.6, 9), (4, 5.6)): self.spike(*at(d), out + d * .10, l, 1.15, 1.0)
        elif kind == 1:
            self.shell(x - c * 1.4, y - s * 1.4, out, 7, 1.6); self.rivet(*at(4.6), 1.2, 1.8)
        elif kind == 2:
            # a loose end
            self.strap(x, y, way, 1.8, 6)
            p, _ = line(smooth([(x + 1, y), (x + 2.4, y + 4), (x + .4, y + 8), (x + 1.6, y + 11)], 30))
            self.twine(p, 11, 1.1, 1.8, (1, .6))
        else:
            for d in (-4.4, -1.8, 1, 3.4): self.rivet(*at(d), self.r.uniform(1.0, 1.9), 1.6)
            self.spike(*at(5), out + .5, 5.4, .95, 1.0)
    def crest(self, x, y, size, side=-1):
        for a in (-2.75, -2.2, -.95, -.4): self.spike(x, y, a, size * .62, size * .085, .9)
        self.shell(x, y + size * .34, -1.57, size * .80, 1.8)
        self.rivet(x, y + size * .24, size * .16, 3.6)
    def corner(self, x, y, angle, size):
        for k in (-.5, .5): self.spike(x, y, angle + k, size * .55, size * .11, 1.0)
        self.rivet(x, y, size * .2, 1.8)

    def statue(self):
        r, R = self.r, self.R
        for x, y, a, l, w in ((20, 126, -2.0, 40, 3.4), (30, 126, -1.5, 34, 3.0), (10, 124, -2.4, 24, 2.6), (76, 120, -1.0, 34, 2.8)): self.spike(x, y, a, l, w, 2)
        t = np.linspace(0, 1, 120)
        tube = lambda pts, w, z, m=drowned, e=.75: R.tube(np.stack([*smooth(pts, 120).T, z + 0 * t, np.interp(t, np.linspace(0, 1, len(w)), w)], 1), m, r.randrange(90), edge=e)
        tube(((50, 26), (50, 70), (50, 118)), (3.6, 4.4, 5.6), 10)
        tube(((22, 36), (50, 34), (78, 36)), (2.2, 3.6, 2.2), 12)
        for x in (21, 79): self.dot(x, 36, 3.8, 12, drowned)
        tube(((50, 118), (30, 113), (15, 98), (9, 78)), (6, 5.6, 4.6, 2.6), 11); tube(((50, 118), (70, 113), (83, 99), (90, 80)), (6, 5.6, 4.6, 2.6), 11)
        for x, k in ((9, 1), (90, -1)):
            tube(((x - k * 5, 90), (x, 80), (x + k * 1, 66)), (.8, 5.6, .1), 13); tube(((x + k * 11, 88), (x + k * 4, 80), (x + k * 1, 66)), (.8, 4.4, .1), 12.6)
        a = np.linspace(0, 2 * math.pi, 90)
        R.tube(np.stack([50 + 9 * np.cos(a), 16 + 9 * np.sin(a), 9 + 0 * a, 2.3 + 0 * a], 1), drowned, 5, edge=.75)
        # the rope: through the ring, around the shank
        for pts, z in ((((58, 8), (74, 14), (84, 30), (72, 46), (52, 52)), 14), (((40, 52), (28, 62), (30, 78), (46, 82)), 8), (((42, 58), (50, 54), (60, 50)), 18), (((41, 88), (50, 83), (59, 79)), 18), (((58, 80), (70, 84), (72, 98), (62, 106), (40, 108)), 18)):
            p, long = line(smooth(pts, 60)); self.twine(p, long, 2.5, z)
        # a nautilus, a shell, pearls
        n = 260
        f = np.linspace(0, 1, n)
        ang, rad = np.radians(200 + 960 * f), 1.4 * np.exp(f * 2.25)
        R.tube(np.stack([31 + rad * np.cos(ang), 108 + rad * np.sin(ang), 20 + 6 * f, .8 * np.exp(f * 2.15)], 1), shell, 2)
        self.shell(64, 125, -1.4, 13, 24)
        for x, y, q in ((50, 122, 3.0), (54, 125, 2.2), (77, 124, 2.4), (47, 126, 2.0)): self.dot(x, y, q, 28, pearl)
        self.plaque((26, 40, 42))


# =================================================================== the two armies

class Horde(More):
    """dark timber, hide and tusks under a red banner"""
    tone = ((11, 8, 7), (52, 40, 33), (108, 84, 66), (196, 160, 122))
    face = ((12, 3, 2), (58, 10, 6), (116, 24, 12), (212, 100, 62))
    hides = (((16, 7, 5), (84, 32, 20), (160, 76, 44), (240, 178, 120)), ((14, 12, 9), (76, 66, 50), (156, 138, 106), (238, 224, 188)))
    eyes = ((255, 190, 60), (255, 70, 40))
    core, dusk, earth, paper = (236, 96, 60), (1.08, .92, .82), (.76, .62, .54), (.97, .88, .78)
    grit = .9
    metal, point, bind, ridge = timber, tusk, plain((34, 14, 10), (92, 40, 26), (150, 78, 50), .9, .25, .12), .85
    jewel = (220, 50, 30)
    iron_ = staticmethod(plain((26, 26, 28), (62, 62, 64), (124, 120, 116), .5, .3, .4))

    def rivet(self, x, y, r, z=1.4): self.dot(x, y, r, z, self.iron_)
    def collar(self, x, y, angle, r):
        c, s = math.cos(angle), math.sin(angle)
        self.R.tube([(x - s * k * r * 1.35, y + c * k * r * 1.35, 1.0 + r * .5 * (1 - k * k), r * .72) for k in np.linspace(-1, 1, 7)], self.iron_, self.r.randrange(90), edge=.55)
        self.rivet(x, y, r * .5, 1.7 + r * .5)
    def patch(self, x, y, out, kind):
        c, s = math.cos(out), math.sin(out)
        at = lambda d: (x - s * d, y + c * d)
        way = out + math.pi / 2
        if kind == 0:
            for d in (-4.4, 0, 4.4): self.spike(*at(d), out, self.r.uniform(5, 8), 1.6, 1.0, .5)
            self.strap(x, y, way, 1.7, 11)
        elif kind == 1:
            # a rag
            self.strap(x, y, way, 1.9, 7)
            cloth(self.R, x, y + 1, 3.6, 10, 1.0, ((44, 6, 4), (120, 18, 12), (186, 48, 32)), lambda u: .72 + .28 * noise(u * 2.6 + 3, 1, 1), 2, 1.6)
        elif kind == 2:
            self.collar(*at(-3), way, 1.8); self.collar(*at(3), way, 1.8); self.strap(x, y, way, 1.6, 3)
            for d in (-1.4, 1.2): self.spike(at(d)[0], at(d)[1] + 1, 1.57 + d * .12, 6, 1.1, 1.4, .2)
        else:
            for k in (-1, 1): self.spike(*at(k * 2), out + k * .75, 8.5, 1.9, 1.2, .5)
            self.strap(x, y, way, 1.9, 6)
    def crest(self, x, y, size, side=-1):
        for k in (-1, 1):
            for pts, w in ((((0, .16), (.42, .12), (.62, -.22), (.52, -.62)), .125), (((0, .26), (.36, .34), (.58, .22), (.68, .02)), .08)):
                p, t = smooth([(x + k * a * size, y + b * size) for a, b in pts], 70), np.linspace(0, 1, 70)
                self.R.tube(np.stack([p[:, 0], p[:, 1], 1.2 + 0 * t, size * w * (1 - t) ** .6 + .06], 1), tusk, 5)
        self.shield(x, y, size * .36, 1.6)
    def shield(self, x, y, r, z):
        """round, of boards, painted"""
        at, X, Y = self.R.window(x - r, y - r, x + r, y + r)
        d = np.hypot(X - x, Y - y) / r
        board = np.abs(((X - x) / r * 2.5 + 10.5) % 1 - .5) * 2
        n, fine = rough(X * 4 / r, Y * 1.2 / r, 1), rough(X * 16 / r, Y * 5 / r, 2)
        paint = np.clip((fine * .5 + n * .6 - .30) * 5, 0, 1)[..., None]
        c = (ramp(n, (64, 10, 7), (124, 30, 20)) * paint + ramp(fine, (52, 32, 20), (104, 70, 44)) * (1 - paint)) * np.clip(1.6 - board ** 6 * 1.2, .35, 1)[..., None]
        self.R.lay(at, z + r * .22 * np.sqrt(np.maximum(0, 1 - d * d)) - (board > .93) * .06 * r + (fine - .5) * .04 * r, d < .96, c, .15)
        a = np.linspace(0, 2 * math.pi, 70)
        self.R.tube(np.stack([x + r * .92 * np.cos(a), y + r * .92 * np.sin(a), z + .1 * r + 0 * a, r * .11 + 0 * a], 1), self.iron_, 5, edge=.7)
        for k in range(6): self.rivet(x + r * .92 * math.cos(k * math.pi / 3 + .5), y + r * .92 * math.sin(k * math.pi / 3 + .5), r * .075, z + .2 * r)
        self.dot(x, y, r * .26, z + r * .2, self.iron_); self.dot(x, y, r * .11, z + r * .42, self.iron_)

    def statue(self):
        r, R = self.r, self.R
        self.bar((48, 14), (48, 127), 3.2, 4); self.bar((16, 25), (80, 23), 3.0, 8)
        self.blade(((48, 18), (48, 10), (48, 1)), 3.6, 6, 0)
        def claws(X, Y):
            """three cuts, put on with a wide brush"""
            much = np.zeros(X.shape)
            for k in (-1, 0, 1):
                t = np.clip((Y - 13 - 3 * abs(k)) / (44 - 6 * abs(k)), 0, 1)
                mid = 11 + k * 9.5 - 19 * t - 3 * np.sin(t * 3)
                w = 3.5 * np.sin(np.pi * np.clip(t, .001, .999) ** .7) ** .8 + 1.6 * (rough(X * .5, Y * .5, 1) - .5) + .9 * (rough(X * 1.6 + Y * .4, Y * .3, 2) - .5)
                much = np.maximum(much, np.clip((w - np.abs(X - mid)) * 2, 0, 1) * (t > 0) * (t < 1))
            return much * .95, ((6, 5, 5), (18, 14, 13), (40, 32, 28))
        cloth(R, 48, 26, 25, 82, 9, ((26, 5, 4), (92, 13, 10), (160, 38, 28)), lambda u: .82 + .40 * (rough(u * 4.2 + 8, 2, 1) - .5) - .16 * np.abs(u) + .07 * np.sin(u * 13) + .10 * (rough(u * 14, 1, 2) - .5), 1, 2.4, ((14, 11, 10), (38, 30, 26), (66, 54, 46)), claws)
        for x in (24, 48, 72): self.strap(x, 24.5, 0, 3.2, 5)
        for x in (16, 80): self.spike(x, 24, 3.14 if x < 40 else 0, 9, 3.0, 9, .3)
        for pts, w, z in ((((44, 122), (20, 122), (4, 104), (5, 78)), 7.2, 16), (((40, 126), (22, 128), (10, 122), (2, 112)), 5, 18), (((62, 122), (76, 106), (80, 86), (74, 68)), 5.6, 15)):
            p, t = smooth(pts), np.linspace(0, 1, 160)
            R.tube(np.stack([p[:, 0], p[:, 1], z + 0 * t, w * np.interp(t, (0, .2, .6, 1), (.95, 1, .7, .03))], 1), tusk, r.randrange(90))
        self.strap(30, 121, .1, 7.6, 3)
        self.shield(54, 109, 18, 22)
        self.plaque((44, 34, 28))


class Alliance(More):
    """bright steel, gold and blue"""
    tone = ((9, 10, 14), (46, 52, 64), (110, 120, 138), (212, 218, 228))
    face = ((3, 6, 17), (11, 26, 70), (27, 58, 130), (138, 172, 228))
    hides = (((22, 14, 5), (108, 72, 24), (196, 146, 60), (255, 230, 150)), ((12, 14, 20), (62, 72, 92), (138, 150, 172), (234, 240, 250)))
    eyes = ((120, 190, 255), (255, 214, 110))
    core, dusk, earth, paper = (110, 160, 240), (.94, .98, 1.12), (.60, .64, .78), (.92, .93, 1)
    grit = .6
    metal, point, ridge = polished((32, 36, 46), (96, 104, 120), (208, 214, 224)), GOLD, .7
    bind = plain((10, 20, 58), (30, 58, 130), (84, 122, 200), .9, .2, .15)
    jewel = (70, 130, 246)

    def rivet(self, x, y, r, z=1.4): self.dot(x, y, r, z, GOLD)
    def collar(self, x, y, angle, r):
        c, s = math.cos(angle), math.sin(angle)
        for d in (-.75, .75): self.R.tube([(x + c * d * r - s * k * r * 1.35, y + s * d * r + c * k * r * 1.35, 1.0 + r * .5 * (1 - k * k), r * .42) for k in np.linspace(-1, 1, 7)], GOLD, self.r.randrange(90))
        self.rivet(x, y, r * .55, 1.5 + r * .5)
    def lily(self, x, y, size, z, angle=-math.pi / 2, flat=1.0):
        """a golden fleur-de-lis"""
        c, s = math.cos(angle), math.sin(angle)
        put = lambda u, v: (x + c * u * size - s * v * size, y + s * u * size + c * v * size)
        t = np.linspace(0, 1, 60)
        p = smooth([put(-.30, 0), put(.2, 0), put(.72, 0)], 60)
        self.R.tube(np.stack([p[:, 0], p[:, 1], z + 0 * t, size * np.interp(t, (0, .3, .62, 1), (.05, .08, .17, .01))], 1), GOLD, 4, flat=flat)
        for k in (-1, 1):
            p = smooth([put(-.02, .05 * k), put(.26, .20 * k), put(.40, .42 * k), put(.18, .52 * k), put(.08, .40 * k)], 60)
            self.R.tube(np.stack([p[:, 0], p[:, 1], z + 0 * t, size * np.interp(t, (0, .45, .8, 1), (.05, .12, .08, .05))], 1), GOLD, 5, flat=flat)
            p = smooth([put(-.10, .03 * k), put(-.24, .12 * k), put(-.36, .26 * k)], 60)
            self.R.tube(np.stack([p[:, 0], p[:, 1], z + 0 * t, size * np.interp(t, (0, 1), (.08, .02))], 1), GOLD, 6, flat=flat)
        self.R.tube([(*put(-.02, k * .19), z + size * .06, size * .055) for k in (-1, 0, 1)], GOLD, 7, flat=flat)
    def patch(self, x, y, out, kind):
        c, s = math.cos(out), math.sin(out)
        at = lambda d: (x - s * d, y + c * d)
        way = out + math.pi / 2
        if kind == 0: self.lily(x + c * 1.6, y + s * 1.6, 9, 1.8, out)
        elif kind == 1:
            cloth(self.R, x, y + .6, 3.8, 10.5, .8, ((8, 16, 50), (26, 54, 128), (76, 116, 200)), lambda u: .70 + .30 * np.abs(u), 2, 1.6, ((92, 58, 18), (196, 140, 54), (250, 214, 130)))
            self.collar(x, y, way, 1.8)
            for d in (-3.8, 3.8): self.rivet(*at(d), 1.2, 1.8)
        elif kind == 2:
            for d in (-3.4, 3.4): self.collar(*at(d), way, 1.7)
            self.strap(x, y, way, 1.7, 5)
        else:
            for d in (-4, 4): self.spike(*at(d), out, 4.6, 1.1, 1.0, .05)
            self.R.gem(x - c, y - s, out, 3.6, 2.0, z=2.0, color=self.jewel, seed=4); self.bar(at(-5), at(5), 1.7, 1.0)
    def crest(self, x, y, size, side=-1):
        for k in (-1, 1):
            for i, a in enumerate((.30, .75, 1.15)):         # wings of gold
                self.R.leaf(x, y + size * .12, -1.57 + k * (1.57 - a * .75), size * (.86 - .10 * i), z=1.0 + i * .3, tone=.5, wide=.17, colors=((92, 56, 16), (178, 122, 42), (238, 190, 94), (255, 238, 170)))
        self.crestshield(x, y + size * .06, size * .34, 2.0)
    def crestshield(self, x, y, r, z, cross=True):
        """pointed below, blue and white in quarters, a rim of gold"""
        at, X, Y = self.R.window(x - r * 1.1, y - r * 1.3, x + r * 1.1, y + r * 1.6)
        u, v = (X - x) / r, (Y - y) / r
        half = np.where(v < 0, 1.0, np.sqrt(np.maximum(0, 1 - (np.maximum(v, 0) / 1.45) ** 1.7)))
        d = np.minimum((half - np.abs(u)), np.minimum(v + 1.1, 9))
        blue = (u < 0) == (v < .12)
        n = rough(X * 2.4 / r, Y * 2.4 / r, 1)
        c = np.where(blue[..., None], ramp(n, (12, 24, 62), (32, 62, 128)), ramp(n, (104, 110, 122), (188, 194, 204)))
        self.R.lay(at, z + r * (.30 - .16 * np.abs(u)) + (n - .5) * .03 * r, d > .04, c, .5)
        way = [(-1, -1.05), (0, -1.05), (1, -1.05), (1, -.5), (1, 0), (.90, .55), (.58, 1.08), (0, 1.45), (-.58, 1.08), (-.90, .55), (-1, 0), (-1, -.5), (-1, -1.05)]
        p, _ = line([(x + a * r, y + b * r) for a, b in way])
        self.R.tube(np.stack([p[:, 0], p[:, 1], z + .24 * r + 0 * p[:, 0], .13 * r + 0 * p[:, 0]], 1), GOLD, 5)
        if cross: self.lily(x, y + r * .18, r * 1.25, z + .5 * r)

    def sword(self, a, b, w, z):
        a, b = np.array(a, float), np.array(b, float)
        u = (b - a) / np.hypot(*(b - a)); n = np.array((-u[1], u[0]))
        t = np.linspace(0, 1, 100)
        p = a + (b - a) * t[:, None]
        self.R.tube(np.stack([p[:, 0], p[:, 1], z + 0 * t, w * np.interp(t, (0, .88, 1), (1, .8, .02))], 1), self.mat(self.metal), 9, flat=.9, edge=.55)
        self.R.tube([(*(a - n * w * 3), z + 1, w * .5), (*a, z + 1.4, w * .8), (*(a + n * w * 3), z + 1, w * .5)], GOLD, 5)
        for i in range(5): self.R.tube([(*(a - u * (w * .9 + i * w * .62) - n * w * .4), z + 1, w * .36), (*(a - u * (w * .9 + i * w * .62) + n * w * .4), z + 1, w * .36)], self.mat(self.bind), i)
        self.dot(*(a - u * w * 4.4), w * .8, z + 1.2, GOLD)
    def statue(self):
        R = self.R
        self.bar((48, 12), (48, 127), 2.9, 4); self.bar((18, 22), (78, 22), 2.6, 8)
        for x in (17, 79): self.dot(x, 22, 3.6, 8, GOLD)
        self.lily(48, 9.5, 14, 6)
        cloth(R, 48, 24, 25, 82, 9, ((7, 12, 34), (20, 40, 92), (58, 92, 160)), lambda u: .74 + .22 * np.abs(u) + .06 * (rough(u * 9, 1, 1) - .5), 1, 2.4, ((92, 58, 18), (196, 140, 54), (250, 214, 130)))
        self.lily(48, 55, 34, 11.4, flat=.4)
        for x in (25, 48, 71): self.collar(x, 22, 0, 3.0)
        self.sword((16, 122), (78, 62), 3.2, 15); self.sword((86, 126), (18, 66), 3.2, 14)
        self.crestshield(50, 104, 17, 20)
        self.plaque((34, 40, 54))


# =================================================================== holy

class Holy(More):
    """gold and marble, white feathers and a light"""
    tone = ((14, 10, 6), (76, 58, 34), (152, 122, 74), (244, 222, 168))
    face = ((14, 9, 4), (54, 37, 15), (104, 76, 32), (236, 206, 130))
    hides = (((26, 16, 6), (122, 84, 30), (208, 160, 74), (255, 240, 180)), ((26, 24, 22), (112, 106, 98), (188, 182, 170), (255, 253, 246)))
    eyes = ((255, 244, 170), (150, 220, 255))
    core, dusk, earth, paper = (255, 224, 130), (1.10, 1.0, .84), (.82, .74, .58), (1, .96, .86)
    grit = .55
    metal, point, bind, ridge = GOLD, GOLD, marble, .8
    jewel = (255, 226, 130)
    sun = staticmethod(flame((160, 96, 16), (250, 190, 70), (255, 240, 180), (255, 255, 246)))
    WHITE = ((78, 66, 52), (158, 144, 122), (222, 212, 194), (255, 251, 240))

    def rivet(self, x, y, r, z=1.4): self.dot(x, y, r * .9, z, self.sun)
    def collar(self, x, y, angle, r):
        c, s = math.cos(angle), math.sin(angle)
        for d in (-.95, .95): self.R.tube([(x + c * d * r - s * k * r * 1.35, y + s * d * r + c * k * r * 1.35, 1.0 + r * .5 * (1 - k * k), r * .32) for k in np.linspace(-1, 1, 7)], GOLD, self.r.randrange(90))
        self.R.tube([(x - s * k * r * 1.1, y + c * k * r * 1.1, 1.0 + r * .4 * (1 - k * k), r * .62) for k in np.linspace(-1, 1, 7)], marble, self.r.randrange(90))
        self.rivet(x, y, r * .5, 1.7 + r * .5)
    def feather(self, x, y, angle, size, z=1.4, wide=.17):
        """a shaft and its barbs, split here and there, a round end"""
        at = self.R.window(x - size * 1.1, y - size * 1.1, x + size * 1.1, y + size * 1.1)
        if not at: return
        at, X, Y = at
        c, s, k = math.cos(angle), math.sin(angle), self.r.uniform(0, 60)
        u, v = ((X - x) * c + (Y - y) * s) / size, (-(X - x) * s + (Y - y) * c) / size
        v = v - .07 * np.sin(np.clip(u, 0, 1) * 2.6) * self.r.choice((-1, 1))
        t = np.clip(u, 0, 1)
        side = v > 0
        half = wide * np.minimum(1, (t / .16) ** .6) * np.sqrt(np.maximum(0, 1 - np.maximum(0, (t - .72) / .28) ** 2.2)) * np.where(side, .78, 1)
        lay = t * 1 - np.abs(v) * .9                       # along a barb
        gap = np.clip((noise(lay * 11 + k, side * 7 + k, 1) - .70) * 9, 0, 1) * np.clip(np.abs(v) / np.maximum(half, 1e-6) - .45, 0, 1) * 1.6
        q = np.abs(v) / np.maximum(half, 1e-6)
        on = (u > 0) & (u < 1) & (q < 1 - gap)
        barb = rough(lay * size * 2.4 + k, np.abs(v) * size * .25, 2)
        shaft = np.clip(1 - np.abs(v) * size * 1.7, 0, 1)
        h = z + size * .05 * (1 - q ** 2) + (barb - .5) * .30 + shaft * .35
        tone = .26 + .40 * t + .30 * (barb - .5) * 2 - .10 * side + .20 * (noise(t * 3 + k, 1, 1) - .5)
        self.R.lay(at, h, on, ramp(tone + shaft * .2, *self.WHITE), .12)
    def plume(self, x, y, angle, size, z=1.2, n=3, spread=.42):
        for i in range(n): self.feather(x, y, angle + (i - (n - 1) / 2) * spread + self.r.uniform(-.06, .06), size * (1 - .16 * abs(i - (n - 1) / 2)), z + .3 * i, .2)
    def mark(self, x, y, angle, r):
        if self.r.random() < .55: self.collar(x, y, angle, r)
        else:
            k = self.r.choice((-1, 1))
            self.plume(x, y, angle + k * .7, r * 4.2, 1.2, 2); self.rivet(x, y, r * .6, 1.9)
    def rays(self, x, y, r, z, n=12, turn=0, long=.8):
        for i in range(n):
            a = turn + i * 2 * math.pi / n
            t = np.linspace(0, 1, 12)
            l = r * long * (1 if i % 2 == 0 else .55)
            self.R.tube(np.stack([x + math.cos(a) * (r * .9 + l * t), y + math.sin(a) * (r * .9 + l * t), z + 0 * t, r * .17 * (1 - t) + .05], 1), GOLD, i, edge=.7)
    def patch(self, x, y, out, kind):
        c, s = math.cos(out), math.sin(out)
        at = lambda d: (x - s * d, y + c * d)
        way = out + math.pi / 2
        if kind == 0:
            for k in (-1, 1): self.plume(*at(k * 1.2), out + k * .95, 9, 1.2, 3, .36)
            self.rivet(x, y, 1.6, 2.8)
        elif kind == 1: self.strap(x, y, way, 1.8, 5); self.collar(*at(-4.4), way, 1.5); self.collar(*at(4.4), way, 1.5)
        elif kind == 2:
            self.rays(x, y, 3.0, 1.2, 10, .3); self.dot(x, y, 2.7, 1.8, self.sun)
        else:
            for k in (-1, 1): self.curl(x, y, way + (0 if k > 0 else math.pi) - k * .5, 10, .75, 1.2, way=-k)
            self.R.gem(x - c * .6, y - s * .6, out, 3.6, 1.8, z=2.2, color=self.jewel, seed=4)
    def crest(self, x, y, size, side=-1):
        for k in (-1, 1):
            for i, a in enumerate((.25, .62, 1.0, 1.35)): self.feather(x + k * size * .10, y + size * .10, -1.57 + k * (1.72 - a * .78), size * (.92 - .10 * i), 1.0 + i * .3, .16)
        self.rays(x, y, size * .21, 2.4, 12, .26, .75)
        self.dot(x, y, size * .22, 2.8, self.sun)
    def corner(self, x, y, angle, size):
        self.plume(x, y, angle, size * .95, 1.2, 3, .6); self.rivet(x, y, size * .17, 2.8)

    def statue(self):
        r, R = self.r, self.R
        # a wing: long feathers below, shorter ones over them, the arm of gold
        arm = smooth(((82, 106), (80, 84), (80, 60), (74, 36), (60, 20)), 200)
        way = lambda t, a, b: a + (b - a) * t ** .85
        for n, l1, l2, z, wide, a1, a2 in ((13, 60, 40, 2, .105, -2.30, -4.0), (13, 42, 30, 9, .13, -2.25, -4.05), (13, 25, 19, 15, .17, -2.15, -4.1)):
            for i in range(n):
                t = i / (n - 1)
                p = arm[int((1 - t * .92) * 199)]
                self.feather(p[0], p[1], way(t, a1, a2) + r.uniform(-.03, .03), (l1 + (l2 - l1) * t) * r.uniform(.95, 1.05), z + i * .38, wide)
        t = np.linspace(0, 1, 200)
        R.tube(np.stack([arm[:, 0], arm[:, 1], 22 + 0 * t, 4.6 * np.interp(t, (0, .4, 1), (1, .8, .35))], 1), GOLD, 5)
        for k in (.16, .36, .56, .76): self.dot(*arm[int(k * 199)], 2.0, 26, self.sun)
        self.curl(60, 20, -2.6, 15, 1.7, 22, way=-1)
        # the light at its foot
        x, y = 66, 109
        self.rays(x, y, 11, 26, 16, .1, .75)
        a = np.linspace(0, 2 * math.pi, 90)
        R.tube(np.stack([x + 11 * np.cos(a), y + 11 * np.sin(a), 28 + 0 * a, 2.0 + 0 * a], 1), GOLD, 5)
        self.lamp(x, y, 10, 22, (120, 70, 10), (232, 164, 50), (255, 232, 150), (255, 255, 246))
        self.plaque((62, 50, 32))


MORE = {"frost": Frost, "molten": Molten, "moonlight": Moonlight, "titan": Titan, "fel": Fel, "tide": Tide, "horde": Horde, "alliance": Alliance, "holy": Holy}
