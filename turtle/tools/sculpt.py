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


GHOST = (86, 220, 255)
FIRE = (255, 150, 40)


def paint_old(p):
    """bone that lay on a battlefield"""
    c, bump, gloss, _ = paint_bone(.38)(p)
    soot = np.clip((grain(p, 2.2, 1) - .36) * 3, 0, 1)[..., None]
    grey = c.mean(-1, keepdims=True)
    return (c * .45 + grey * .55) * vec(.86, .82, .77) * (1 - .62 * soot), bump * 1.6, .12, 0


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
EMBER = (255, 92, 24)


def fallen(w=360, yaw=26, pitch=11, roll=-4, jaw=.05):
    """a skull off a battlefield, something still burning in it"""
    def scene(p):
        q = turn(p, yaw, pitch, roll)
        x = np.stack([np.abs(q[..., 0]), q[..., 1], q[..., 2]], -1)
        return [(skull_body(q, jaw), paint_old), (ball(x, (.205, -.085, .36), .036), paint_glow(EMBER))]
    return march(scene, w, round(w * 1.12), 1.92, (0, -.06))


