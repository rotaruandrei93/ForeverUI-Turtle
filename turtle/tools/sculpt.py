"""The themes' sculptures (tools/theme_art.py): bodies given by their distance functions, seen straight from
the front. Each gives a sprite: height, color, gloss and own light, which tools/relief.py lights with the rest.
Coordinates: x to the right, y up, z to the eye."""
import math
import numpy as np
from relief import rough, noise, ramp


def vec(*a): return np.array(a, float)
def ball(p, c, r):
    """an ellipsoid"""
    q = p - vec(*c)
    r = vec(*r) if np.ndim(r) else np.full(3, float(r))
    k0 = np.linalg.norm(q / r, axis=-1)
    k1 = np.linalg.norm(q / (r * r), axis=-1)
    return np.where(k0 < 1e-6, -r.min(), k0 * (k0 - 1) / np.maximum(k1, 1e-9))
def limb(p, a, b, ra, rb=None):
    a, b = vec(*a), vec(*b)
    rb = ra if rb is None else rb
    t = np.clip(((p - a) @ (b - a)) / ((b - a) @ (b - a)), 0, 1)
    return np.linalg.norm(p - a - t[..., None] * (b - a), axis=-1) - (ra + (rb - ra) * t)
def box(p, c, h, r):
    q = np.abs(p - vec(*c)) - vec(*h) + r
    return np.linalg.norm(np.maximum(q, 0), axis=-1) + np.minimum(q.max(-1), 0) - r
def join(a, b, k):
    h = np.clip(0.5 + 0.5 * (b - a) / k, 0, 1)
    return b * (1 - h) + a * h - k * h * (1 - h)
def carve(a, b, k): return -join(-a, b, k)
def turn(p, yaw=0, pitch=0, roll=0, at=(0, 0, 0), size=1.0):
    """into the body's own coordinates"""
    q = (p - vec(*at)) / size
    for ang, i, j in ((roll, 0, 1), (pitch, 1, 2), (yaw, 2, 0)):
        if ang:
            c, s = math.cos(math.radians(ang)), math.sin(math.radians(ang))
            a, b = q[..., i] * c + q[..., j] * s, -q[..., i] * s + q[..., j] * c
            q = q.copy(); q[..., i], q[..., j] = a, b
    return q
def grain(p, f, k=0): return rough(p[..., 0] * f + p[..., 2] * f * 0.7, p[..., 1] * f - p[..., 2] * f * 0.6, k)


def march(scene, w, h, wide, middle=(0, 0), steps=90):
    """scene(p) -> list of (distance, paint); w, h points; wide: how much of the world is seen across"""
    k = wide / w
    y, x = np.mgrid[0:h, 0:w]
    X, Y = ((x + 0.5) - w / 2) * k + middle[0], -((y + 0.5) - h / 2) * k + middle[1]
    P = np.stack([X.ravel(), Y.ravel(), np.full(X.size, 2.6)], 1)
    alive, hit = np.arange(X.size), np.zeros(X.size, bool)
    for _ in range(steps):
        d = np.min([a for a, _ in scene(P[alive])], 0)
        P[alive, 2] -= d * 0.82
        done = d < k * 0.35
        hit[alive[done]] = True
        alive = alive[~done & (P[alive, 2] > -2.4)]
        if not len(alive): break
    at = np.where(hit)[0]
    parts = scene(P[at])
    which = np.argmin([a for a, _ in parts], 0)
    out = {"z": np.full(w * h, -9.0), "rgb": np.zeros((w * h, 3)), "gloss": np.zeros(w * h), "light": np.zeros((w * h, 3)), "a": np.zeros(w * h)}
    for i, (_, paint) in enumerate(parts):
        m = at[which == i]
        if not len(m): continue
        rgb, bump, gloss, light = paint(P[m])
        out["rgb"][m], out["gloss"][m], out["light"][m] = rgb, gloss, light
        out["z"][m] = P[m, 2] / wide + bump / wide
    out["a"][at] = 1
    return {n: a.reshape((h, w) + a.shape[1:]) for n, a in out.items()}


# ------------------------------------------------------------------- paints

def paint_bone(old=0.0, crack=True):
    def f(p):
        n = grain(p, 3.2)
        fine = grain(p, 13, 1)
        pits = np.clip((grain(p, 17, 3) - 0.60) * 9, 0, 1) * np.clip((grain(p, 2.6, 4) - 0.42) * 6, 0, 1)
        stain = np.clip((grain(p, 1.9, 2) - 0.46) * 4, 0, 1)
        c = ramp(n * 1.1 + fine * 0.45 - 0.28 - old, (84, 64, 44), (164, 142, 104), (222, 208, 172), (244, 236, 212))
        c = c * (1 - 0.42 * stain[..., None] * vec(0.62, 0.80, 1.0)) * (1 - 0.45 * pits[..., None])
        line = np.zeros(len(p))
        if crack:
            for f_, k_, g_ in ((1.6, 3, 0.50), (2.7, 1, 0.55)):
                line = np.maximum(line, np.clip(1 - np.abs(grain(p, f_, k_) - 0.5) * 42 / f_, 0, 1) * (grain(p, 1.3, k_ - 1) > g_))
            c = c * (1 - 0.72 * line[..., None])
        return c, (n - 0.5) * 0.07 + (fine - 0.5) * 0.040 - line * 0.030 - pits * 0.022, 0.26, 0
    return f
def paint_wax(p):
    n = grain(p, 5)
    return ramp(n, (196, 178, 138), (238, 226, 194)), (n - 0.5) * 0.01, 0.4, 0
def paint_flame(color):
    def f(p):
        y = p[..., 1]
        t = (y - y.min()) / max(1e-6, y.max() - y.min())
        return ramp(t, (255, 255, 255), color), 0 * y, 0, ramp(t, (190, 190, 170), tuple(c * 0.95 for c in color), tuple(c * 0.7 for c in color))
    return f
def paint_glow(color):
    """a pair of lights: white in the middle, at their edge the color"""
    def f(p):
        t = np.zeros(len(p))
        side = p[..., 0] > (p[..., 0].min() + p[..., 0].max()) / 2
        for m in (side, ~side):
            if m.any():
                r = np.hypot(*(p[m, :2] - (p[m, :2].min(0) + p[m, :2].max(0)) / 2).T)
                t[m] = r / max(1e-6, r.max())
        c = ramp(t, (255, 255, 255), color, tuple(v * 0.45 for v in color))
        return c * 0.4, 0, 0, c * 0.75
    return f
def paint_dark(p): return np.tile(vec(16, 12, 10), (len(p), 1)), 0, 0, 0
def paint_bark(p):
    a = np.arctan2(p[..., 0], p[..., 2] + 0.6)
    y = p[..., 1]
    way = a * 13 + noise(y * 3.2, a * 2, 3) * 2.4 + y * 1.5
    n = rough(way, y * 2.1, 0)
    ridge = 1 - np.abs(((n * 5.5) % 1) - 0.5) * 2                    # long scales with sharp furrows
    furrow = np.clip(ridge * 3.4, 0, 1)
    fine = rough(a * 40, y * 9, 1)
    moss = np.clip((grain(p, 2.4, 2) - 0.55) * 6, 0, 1)
    c = furrow * (0.55 + 0.65 * (rough(a * 9, y * 5, 4) - 0.25)) + (fine - 0.5) * 0.5
    rgb = ramp(c * 0.9, (26, 15, 9), (84, 55, 32), (146, 104, 64), (192, 150, 102))
    rgb = rgb * (1 - moss[..., None]) + ramp(c, (34, 50, 14), (98, 124, 40), (150, 172, 70)) * moss[..., None]
    return rgb, (furrow - 0.5) * 0.045 + (fine - 0.5) * 0.045 + (n - 0.5) * 0.06, 0.16, 0
def paint_rings(p):
    r = np.hypot(p[..., 0], p[..., 2])
    n = 0.5 + 0.5 * np.sin(r * 55 + noise(p[..., 0] * 5, p[..., 2] * 5) * 5)
    return ramp(n * 0.6 + grain(p, 7) * 0.4, (112, 78, 44), (206, 164, 106)), (n - 0.5) * 0.008, 0.1, 0
def paint_cap(p):
    n = grain(p, 6)
    spot = np.clip((grain(p, 9, 2) - 0.62) * 14, 0, 1)
    c = ramp(n, (120, 30, 14), (206, 74, 28)) * (1 - spot[..., None]) + vec(244, 226, 190) * spot[..., None]
    return c, spot * 0.015, 0.5, c * 0.10


# ------------------------------------------------------------------- bodies

def skull_body(p, jaw=0.0):
    """looks to the eye, 2 high"""
    x = np.abs(p[..., 0])
    q = np.stack([x, p[..., 1], p[..., 2]], -1)
    d = ball(q, (0, .25, -.20), (.54, .46, .72))
    d = join(d, ball(q, (0, .24, .22), (.43, .34, .36)), .18)
    d = join(d, ball(q, (0, -.12, .20), (.42, .34, .34)), .12)                         # behind the face
    d = join(d, limb(q, (.07, .045, .60), (.25, .125, .56), .070, .075), .06)          # brow
    d = join(d, limb(q, (.25, .125, .56), (.42, .02, .38), .075, .055), .05)
    d = join(d, limb(q, (.42, .02, .38), (.40, -.20, .40), .055, .085), .06)           # around the eye
    d = join(d, ball(q, (.33, -.24, .44), (.13, .085, .13)), .08)                      # cheek
    d = join(d, limb(q, (.40, -.21, .38), (.53, -.13, -.08), .060, .045), .05)
    d = join(d, box(q, (0, -.36, .40), (.20, .17, .20), .11), .10)                     # upper jaw
    d = join(d, limb(q, (0, .05, .60), (0, -.09, .69), .050, .040), .05)               # nose
    d = carve(d, ball(q, (.64, .06, .30), (.17, .26, .26)), .09)                       # temple
    d = carve(d, ball(q, (.40, -.44, .30), (.13, .16, .30)), .07)                      # below the cheek
    d = carve(d, ball(q, (.215, -.055, .66), (.142, .118, .36)), .045)                 # eye
    d = carve(d, ball(q, (.190, -.120, .66), (.105, .085, .34)), .04)
    d = carve(d, ball(q, (0, -.175, .74), (.045, .085, .24)), .02)                     # nose hole
    d = carve(d, ball(q, (.050, -.245, .72), (.050, .055, .24)), .025)
    for i in range(5):                                                                 # teeth
        a = (i + 0.5) * 0.245
        tx, tz = .200 * math.sin(a), .37 + .225 * math.cos(a)
        d = join(d, limb(q, (tx, -.43, tz - .005), (tx, -.50, tz - .012), .012, .020), .030)
        d = np.minimum(d, limb(q, (tx, -.50, tz), (tx * .96, -.585 + .012 * (i % 2), tz - .005), .037, .028))
    c, s = math.cos(jaw), math.sin(jaw)                                                # opened by so much
    y, z = p[..., 1] + .20, p[..., 2] + .05
    j = np.stack([x, y * c + z * s - .20, z * c - y * s - .05], -1)
    e = limb(j, (.49, -.19, -.02), (.42, -.58, .08), .060, .080)
    e = join(e, limb(j, (.45, -.40, .06), (.40, -.42, .20), .060, .040), .08)
    e = join(e, limb(j, (.42, -.60, .08), (.17, -.79, .50), .090, .085), .06)
    e = join(e, limb(j, (.36, -.56, .22), (.17, -.70, .50), .060, .070), .08)
    e = join(e, ball(j, (0, -.80, .56), (.17, .10, .10)), .07)
    for i in range(5):
        a = (i + 0.5) * 0.245
        tx, tz = .185 * math.sin(a), .345 + .215 * math.cos(a)
        e = join(e, limb(j, (tx, -.76, tz), (tx, -.70, tz), .020, .016), .030)
        e = np.minimum(e, limb(j, (tx, -.70, tz), (tx, -.625 - .010 * (i % 2), tz), .034, .026))
    return np.minimum(d, e)


def candle(p, x, y, z, high, r, color, seed=0):
    """standing on y; its wax ran down"""
    d = limb(p, (x, y, z), (x, y + high - r * .4, z), r * 1.02, r * .95)
    top = y + high
    d = np.maximum(d, p[..., 1] - top)
    d = carve(d, ball(p, (x, top + r * .25, z), (r * .72, r * .5, r * .72)), r * .15)
    for i in range(6):
        a = i * 1.05 + seed
        l = high * (0.25 + 0.55 * ((i * 37 + seed * 11) % 10) / 10)
        cx, cz = x + r * math.cos(a), z + r * math.sin(a)
        d = join(d, limb(p, (cx, top - r * .12, cz), (cx, top - l, cz), r * .13, r * .24), r * .10)
    d = join(d, ball(p, (x, y, z), (r * 1.7, r * .5, r * 1.7)), r * .5)
    wick = limb(p, (x, top - r * .3, z), (x + r * .05, top + r * .38, z), r * .07)
    f = p - vec(x, top + r * 1.35, z)
    up = np.clip((f[..., 1] + r * .95) / (r * 2.6), 0, 1)
    wide = r * (.50 * np.sin(np.pi * np.clip(up, 0, 1) ** .62) + .02)
    flame = np.maximum((np.hypot(f[..., 0] - r * .12 * np.sin(up * 4), f[..., 2]) - wide) * .6, np.abs(f[..., 1] - r * .35) - r * 1.30)
    return [(d, paint_wax), (wick, paint_dark), (flame, paint_flame(color))]


def long_bone(p, a, b, r):
    a, b = vec(*a), vec(*b)
    d = limb(p, a, b, r)
    along = (b - a) / np.linalg.norm(b - a)
    side = np.cross(along, vec(0, 0, 1)); side /= np.linalg.norm(side) + 1e-9
    for e, s in ((a, -1), (b, 1)):
        for k in (-1, 1):
            d = join(d, ball(p, e + side * k * r * 1.05 + along * s * r * .5, (r * 1.35,) * 3), r * .9)
    return d


GHOST = (86, 220, 255)
FIRE = (255, 150, 40)


def skull(w=360, yaw=0, pitch=0, eyes=GHOST, jaw=0.0, roll=0):
    """a skull alone"""
    def scene(p):
        q = turn(p, yaw, pitch, roll)
        parts = [(skull_body(q, jaw), paint_bone())]
        x = np.stack([np.abs(q[..., 0]), q[..., 1], q[..., 2]], -1)
        parts.append((ball(x, (.205, -.075, .36), .052), paint_glow(eyes)))
        return parts
    return march(scene, w, round(w * 1.12), 1.92, (0, -.06))


FLOOR = -1.0        # below, the screen ends


def crypt(w=640):
    """the end of a bar: a skull that looks to the bar, on bones, with candles"""
    def scene(p):
        at = (.14, -.10, .10)
        q = turn(p, 32, 2, -4, at, .92)
        parts = [(skull_body(q, .13) * .92, paint_bone())]
        x = np.stack([np.abs(q[..., 0]), q[..., 1], q[..., 2]], -1)
        parts.append((ball(x, (.205, -.075, .36), .056) * .92, paint_glow(GHOST)))
        b = long_bone(p, (-1.20, -.86, .50), (.05, -.93, .82), .060)
        b = np.minimum(b, long_bone(p, (-.62, -.98, .86), (.62, -.80, .70), .056))
        b = np.minimum(b, long_bone(p, (-1.02, -.62, .02), (-.20, -.90, .62), .050))
        for i in range(4):                          # ribs
            c = -1.16 + i * .15
            pts = [(c + .10 * math.sin(k * .5), -1.0 + (.40 - i * .03) * math.sin(k * .48), -.10 + .11 * k) for k in range(8)]
            for m, n in zip(pts, pts[1:]): b = np.minimum(b, limb(p, m, n, .028))
        parts.append((b, paint_bone(.16)))
        g = ball(p, (-.18, -1.12, .0), (1.12, .30, .80)) - .16 * (grain(p, 2.2) - .5)
        parts.append((g * .6, lambda p: (ramp(grain(p, 5), (30, 25, 22), (92, 80, 68)), (grain(p, 9) - .5) * .12, .1, 0)))
        parts += candle(p, -.66, -.90, -.10, 1.02, .130, FIRE, 1)
        parts += candle(p, -.94, -.92, .10, .62, .110, FIRE, 2)
        parts += candle(p, -.45, -.86, .45, .30, .100, FIRE, 4)
        return [(np.maximum(d, FLOOR - p[..., 1]), f) for d, f in parts]
    return march(scene, w, w, 3.1, (-.22, .48), 110)


def curve(p, pts, r1, r2, k):
    """a limb through many points, thinner to its end"""
    pts = np.array(pts, float)
    t = np.linspace(0, len(pts) - 1, (len(pts) - 1) * 3 + 1)
    from scipy.interpolate import CubicSpline
    q = CubicSpline(np.arange(len(pts)), pts)(t)
    d = None
    for i in range(len(q) - 1):
        a, b = i / (len(q) - 1), (i + 1) / (len(q) - 1)
        e = limb(p, q[i], q[i + 1], r1 + (r2 - r1) * a, r1 + (r2 - r1) * b)
        d = e if d is None else join(d, e, k)
    return d


def spirit(w=640):
    """the end of a bar: an old stump with a face, which looks to the bar"""
    def scene(p):
        q = turn(p, 24, 0, 0, (-.02, 0, 0))
        y = q[..., 1]
        a = np.arctan2(q[..., 0], q[..., 2])
        twist = a + y * .35
        folds = .040 * np.sin(twist * 5 + 1) + .030 * np.sin(twist * 9 - y * 1.3 + 1) + .05 * (rough(twist * 6, y * 1.1 + 3, 1) - .5)
        t = np.clip((y + 1) / 1.6, 0, 1)
        r = .43 + .34 * (1 - t) ** 3.2 + .07 * t ** 3 + folds
        round_ = np.hypot(q[..., 0], q[..., 2] * 1.05)
        trunk = (round_ - r) * .55
        rim = .46 + .11 * np.sin(a * 4 + .8) + .08 * np.sin(a * 9) + .16 * (rough(a * 5, 7, 2) - .5)
        trunk = np.maximum(trunk, (y - rim) * .7)
        trunk = np.maximum(trunk, -np.maximum((round_ - (r - .10)) * .55, -(y - .22)))
        for pts, r1 in ((((.22, -.50, .30), (.46, -.80, .56), (.66, -.98, .74), (.80, -1.12, .72)), .17),
                        (((-.26, -.45, .28), (-.60, -.74, .42), (-.92, -.88, .40), (-1.26, -1.06, .26)), .18),
                        (((.0, -.62, .42), (.08, -.88, .70), (.26, -1.02, .92), (.44, -1.14, .98)), .13),
                        (((-.16, -.60, .40), (-.36, -.86, .72), (-.62, -.98, .88), (-.86, -1.12, .90)), .14),
                        (((-.36, -.34, .0), (-.74, -.62, .05), (-1.00, -.72, .10), (-1.36, -1.0, .05)), .13)):
            trunk = join(trunk, curve(p, pts, r1, .05, .05), .11)
        for pts, r1, r2 in ((((-.30, .22, .05), (-.52, .46, .10), (-.62, .74, .12), (-.52, 1.06, .14)), .100, .018),
                            (((-.54, .50, .1), (-.78, .62, .16), (-.94, .80, .2), (-1.16, .90, .2)), .060, .016),
                            (((-.62, .76, .12), (-.74, .92, .12), (-.76, 1.12, .1)), .036, .012),
                            (((.28, .24, .0), (.44, .46, .0), (.44, .70, .05), (.58, .92, .05)), .085, .016)):
            trunk = join(trunk, curve(p, pts, r1, r2, .02), .06)
        # the face
        f = np.stack([np.abs(q[..., 0]), y, q[..., 2]], -1)
        trunk = join(trunk, limb(f, (.06, .105, .50), (.21, .200, .46), .070, .072), .04)           # brows
        trunk = join(trunk, limb(f, (.21, .200, .46), (.38, .165, .30), .072, .035), .04)
        trunk = join(trunk, limb(f, (0, .08, .50), (0, -.17, .60), .050, .085), .05)                # nose
        trunk = join(trunk, ball(f, (.055, -.18, .57), (.055, .05, .06)), .03)
        trunk = join(trunk, limb(f, (.14, -.13, .50), (.29, -.09, .40), .060, .060), .05)           # cheeks
        trunk = join(trunk, limb(f, (.10, -.26, .53), (.26, -.46, .46), .036, .030), .04)
        trunk = carve(trunk, ball(f, (.185, .035, .56), (.100, .058, .17)), .025)
        trunk = carve(trunk, limb(q, (-.17, -.385, .56), (0, -.355, .60), .030, .048), .02)
        trunk = carve(trunk, limb(q, (0, -.355, .60), (.18, -.395, .56), .048, .028), .02)
        for i, x in enumerate((-.24, -.16, -.07, .02, .10, .18, .25)):                              # a beard of roots
            s = .06 * math.sin(i * 2.4)
            trunk = join(trunk, curve(q, ((x * .9, -.45, .50), (x * 1.1 + s, -.62, .64), (x * 1.25 - s, -.80 - .07 * (i % 3), .70)), .046, .012, .01), .025)
        parts = [(trunk, paint_bark), (np.maximum(round_ - .30, np.abs(y - .16) - .09), paint_rings),
                 (ball(f, (.185, .030, .440), (.050, .034, .05)), paint_glow((255, 186, 56)))]
        caps, stems = [], []
        for x, yy, z, s in ((-.62, -.36, .46, .13), (-.80, -.52, .46, .10), (-.50, -.54, .62, .08), (.50, -.62, .60, .08)):
            cap = np.maximum(ball(p, (x, yy, z), (s, s * .78, s)), -(p[..., 1] - yy + s * .10))
            caps.append(cap); stems.append(limb(p, (x, yy, z), (x + .03, yy - s * 1.6, z - .02), s * .22, s * .30))
        parts += [(np.min(caps, 0), paint_cap), (np.min(stems, 0), paint_wax)]
        return [(np.maximum(d, FLOOR - p[..., 1]), g) for d, g in parts]
    return march(scene, w, w, 3.1, (-.22, .48), 120)
