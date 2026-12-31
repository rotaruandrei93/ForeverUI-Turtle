"""A small sculptor for the themes' art (tools/theme_art.py): things are laid on a picture as heights with a
material each, and lit at the end from the upper left. All sizes are pixels of the client's file."""
import math
import numpy as np
from PIL import Image
from scipy import ndimage as nd

S = 6            # points per pixel of the client's file while working


def grid(seed, n=64):
    g = nd.gaussian_filter(np.random.default_rng(seed).random((n, n)), 0.9, mode="wrap")
    return (g - g.min()) / (g.max() - g.min())


GRIDS = [grid(i) for i in range(6)]


def noise(u, v, k=0):
    """0 to 1, smooth, endless"""
    u, v = np.broadcast_arrays(np.asarray(u, float), np.asarray(v, float))
    return nd.map_coordinates(GRIDS[k % 6], [v % 64, u % 64], order=1, mode="grid-wrap")


def rough(u, v, k=0):
    return (noise(u, v, k) * 4 + noise(u * 2.1, v * 2.1, k + 1) * 2 + noise(u * 4.3, v * 4.3, k + 2)) / 7


def ramp(t, *colors):
    t = np.clip(t, 0, 1) * (len(colors) - 1)
    i = np.clip(t.astype(int), 0, len(colors) - 2)
    c = np.array(colors, float)
    f = (t - i)[..., None]
    return c[i] * (1 - f) + c[i + 1] * f


# ------------------------------------------------------------------- materials: color, bumps, gloss from u, v

def bark(u, v, seed):
    lines = rough(u * 0.55 + seed * 7, v * 3.2 + seed * 3 + noise(u * 0.4, seed, 3) * 2.5, 0)
    crack = np.clip((lines - 0.5) * 3.4 + 0.5, 0, 1)
    moss = np.clip((rough(u * 0.5 + seed * 5, v * 1.2 + 9, 2) - 0.56) * 6 - v * 0.8, 0, 1)
    c = ramp(crack, (46, 29, 17), (104, 70, 41), (158, 114, 70), (190, 146, 96))
    return c * (1 - moss[..., None]) + ramp(crack, (44, 62, 18), (104, 128, 44)) * moss[..., None], (crack - 0.5) * 0.42, 0.12


def root(u, v, seed):
    """of a thick strand: long fibres"""
    n = rough(u * 0.16 + seed * 7, v * 2.6 + seed * 3 + noise(u * 0.12, seed, 3) * 2, 0)
    fine = rough(u * 0.5 + seed, v * 8 + 5, 1)
    furrow = np.clip(np.abs(((n * 6) % 1) - 0.5) * 7, 0, 1)
    t = 0.55 * n + 0.35 * fine + 0.30 * furrow - 0.12
    moss = np.clip((rough(u * 0.16 + seed * 5, v * 1.1 + 9, 2) - 0.55) * 6 - v * 0.8, 0, 1)[..., None]
    c = ramp(t, (30, 18, 11), (82, 54, 32), (134, 96, 60), (176, 136, 92))
    return c * (1 - moss) + ramp(t, (34, 48, 14), (84, 106, 36), (132, 150, 62)) * moss, (furrow - 0.6) * 0.32 + (fine - 0.5) * 0.3, 0.10


def iron(u, v, seed):
    """forged, blackened, and scratched since"""
    n = rough(u * 0.45 + seed * 7, v * 1.3 + seed * 3, 0)
    fine = rough(u * 2.6 + seed, v * 3.5 + 5, 1)
    rust = np.clip((rough(u * 0.5 + seed * 3, v * 0.9 + 4, 2) - 0.55) * 6, 0, 1)[..., None]
    scratch = np.clip((rough(u * 0.9 + seed, v * 14 + u * 2, 3) - 0.66) * 9, 0, 1)
    c = ramp(n * 0.9 + fine * 0.5 - 0.25, (34, 34, 37), (66, 66, 70), (106, 104, 104))
    c = c * (1 - 0.65 * rust) + ramp(fine, (52, 26, 15), (104, 52, 28)) * 0.65 * rust
    return c + scratch[..., None] * 34, (n - 0.5) * 0.34 + (fine - 0.5) * 0.30 - scratch * 0.12, 0.34


def steel(u, v, seed):
    """a blade: dark, its edges ground bright, what ran down it dried"""
    n = rough(u * 0.22 + seed * 7, v * 2.2 + seed * 3, 0)
    fine = rough(u * 1.2 + seed, v * 9 + 5, 1)
    pit = np.clip((rough(u * 1.1 + seed, v * 7 + 2, 3) - 0.60) * 7, 0, 1)
    ground = np.clip((np.abs(v) - 0.70 - 0.16 * noise(u * 1.3, seed, 2)) * 9, 0, 1)
    blood = np.clip((rough(u * 0.22 + seed * 5, v * 1.3 + 1, 2) - 0.56) * 7, 0, 1)[..., None] * (1 - 0.7 * ground[..., None])
    c = ramp(n * 0.8 + fine * 0.5 - 0.2, (22, 22, 26), (50, 50, 56), (92, 92, 98))
    c = c * (1 - 0.45 * pit[..., None]) + ground[..., None] * np.array((74, 74, 80))
    c = c * (1 - 0.7 * blood) + np.array((58, 13, 9)) * 0.7 * blood
    return c, (n - 0.5) * 0.25 + (fine - 0.5) * 0.2 - pit * 0.22, 0.5


def leather(u, v, seed):
    n = rough(u * 0.9 + seed * 7, v * 1.4 + seed, 0)
    crack = np.clip((rough(u * 2.4, v * 3 + seed, 1) - 0.58) * 6, 0, 1)
    return ramp(n * 1.1 - 0.05, (18, 10, 9), (45, 22, 17), (74, 38, 29)) * (1 - 0.5 * crack)[..., None], (n - 0.5) * 0.2 - crack * 0.12, 0.10


class Relief:
    grit = 0                                 # how worn everything is
    def __init__(self, w, h, scale=S):
        self.w, self.h, self.k = w, h, scale
        n = (round(h * scale), round(w * scale))
        self.z = np.full(n, -1e3)
        self.rgb = np.zeros(n + (3,))
        self.gloss = np.zeros(n)
        self.light = np.zeros(n + (3,))      # what shines by itself
        self.a = np.zeros(n)

    def window(self, x1, y1, x2, y2):
        k = self.k
        a, b = max(0, int(y1 * k)), min(self.z.shape[0], int(y2 * k) + 2)
        c, d = max(0, int(x1 * k)), min(self.z.shape[1], int(x2 * k) + 2)
        if b <= a or d <= c: return None
        y, x = np.mgrid[a:b, c:d]
        return (slice(a, b), slice(c, d)), (x + 0.5) / k, (y + 0.5) / k

    def lay(self, at, z, mask, rgb, gloss=0.1, light=None, alpha=None):
        """alpha: soft edge, 0 to 1"""
        on = mask & (z > self.z[at])
        self.z[at] = np.where(on, z, self.z[at])
        self.rgb[at] = np.where(on[..., None], rgb, self.rgb[at])
        self.gloss[at] = np.where(on, gloss, self.gloss[at])
        self.light[at] = np.where(on[..., None], 0 if light is None else light, self.light[at])
        self.a[at] = np.where(on, 1 if alpha is None else np.maximum(alpha, self.a[at]), self.a[at])

    def tube(self, path, material, seed=0, flat=1.0, edge=None):
        """path: points (x, y, z, radius), near to each other. edge: forged to a ridge instead of round, no higher than this part of the radius"""
        p = np.array(path, float)
        step = np.hypot(np.diff(p[:, 0]), np.diff(p[:, 1]))
        long = np.concatenate([[0], np.cumsum(step)])
        n = max(2, int(long[-1] * self.k / 0.8))
        t = np.linspace(0, long[-1], n)
        q = np.stack([np.interp(t, long, p[:, i]) for i in range(4)], 1)
        dx, dy = np.gradient(q[:, 0]), np.gradient(q[:, 1])
        l = np.hypot(dx, dy) + 1e-9
        dx, dy = dx / l, dy / l
        r = q[:, 3].max() + 0.6
        w = self.window(q[:, 0].min() - r, q[:, 1].min() - r, q[:, 0].max() + r, q[:, 1].max() + r)
        if not w: return
        at, X, Y = w
        z, U, V, R = np.full(X.shape, -1e3), np.zeros(X.shape), np.zeros(X.shape), np.ones(X.shape)
        oy, ox = at[0].start, at[1].start
        for i in range(n):
            x0, y0, z0, r0 = q[i]
            if r0 <= 0.05: continue
            a, b = max(0, int((y0 - r0) * self.k) - oy), int((y0 + r0) * self.k) + 2 - oy
            c, d = max(0, int((x0 - r0) * self.k) - ox), int((x0 + r0) * self.k) + 2 - ox
            if b <= 0 or d <= 0: continue
            sub = (slice(a, b), slice(c, d))
            ex, ey = X[sub] - x0, Y[sub] - y0
            m = r0 * r0 - ex * ex - ey * ey
            h = z0 + flat * (np.sqrt(np.maximum(m, 0)) if edge is None else np.minimum(r0 - np.sqrt(ex * ex + ey * ey), r0 * edge))
            on = (m > 0) & (h > z[sub])
            z[sub] = np.where(on, h, z[sub])
            U[sub] = np.where(on, t[i] + ex * dx[i] + ey * dy[i], U[sub])
            V[sub] = np.where(on, (ex * -dy[i] + ey * dx[i]) / r0, V[sub])
            R[sub] = np.where(on, r0, R[sub])
        rgb, bump, gloss = material(U, V, seed)
        self.lay(at, z + bump * np.minimum(R, 1.6), z > -900, rgb, gloss)

    def leaf(self, x, y, angle, size, z=2.0, tone=0.5, wide=0.42, colors=None):
        """from its stem at x, y"""
        w = self.window(x - size * 1.1, y - size * 1.1, x + size * 1.1, y + size * 1.1)
        if not w: return
        at, X, Y = w
        ca, sa = math.cos(angle), math.sin(angle)
        u, v = ((X - x) * ca + (Y - y) * sa) / size, (-(X - x) * sa + (Y - y) * ca) / size
        v = v - 0.10 * np.sin(np.clip(u, 0, 1) * 3)                 # a little bent
        t = np.clip(u, 0, 1)
        half = wide * np.sin(np.pi * t ** 0.72) ** 0.85 * (1 - 0.28 * t)
        half = half * (1 + 0.10 * np.abs(((t * 6.5) % 1) - 0.5) * 2 * (t > 0.12))      # teeth
        s = np.abs(v) / np.maximum(half, 1e-6)
        inside = (u > 0) & (u < 1) & (s < 1)
        veins = np.abs(((u * 6 - np.abs(v) * 7) % 1) - 0.5) * 2
        vein = np.clip(1 - veins * 5, 0, 1) * np.clip(1.1 - s, 0, 1)
        rib = np.clip(1 - np.abs(v) * size * 2.6, 0, 1)
        h = z + size * (0.26 * np.sin(np.pi * t * 0.9) - 0.42 * np.abs(v) * (1 - 0.5 * s)) - rib * 0.16 - vein * 0.09
        colors = colors or ((26, 52, 14), (58, 104, 26), (118, 160, 48), (188, 204, 88))
        c = ramp(tone * 0.62 + 0.30 * t + 0.13 * noise(u * 5 + x, v * 5 + y, 1) - 0.12 * (v > 0), *colors)
        old = np.clip((noise(u * 3 + y, v * 3 + x, 2) - .60) * 6, 0, 1) * np.clip(tone * 2 - 1.1, 0, 1)      # yellow at places
        c = c * (1 - .45 * old[..., None]) + np.array((176, 150, 44)) * .45 * old[..., None]
        c = c + (vein * 14 + rib * 34)[..., None] * np.array([1.0, 1.05, 0.5])
        self.lay(at, h, inside, c, 0.22)

    def gem(self, x, y, angle, long, wide, z=2.0, color=(255, 170, 50), seed=0):
        """a crystal: a prism with a point"""
        r = long + wide
        w = self.window(x - r, y - r, x + r, y + r)
        if not w: return
        at, X, Y = w
        ca, sa = math.cos(angle), math.sin(angle)
        u, v = (X - x) * ca + (Y - y) * sa, -(X - x) * sa + (Y - y) * ca
        planes = np.stack([wide * 0.92 + v * 1.5, wide * 0.55 + 0 * v + 0.35 * v, wide * 1.05 - v * 1.35,
                           (long - u) * 0.75 + v * 0.35, (long - u) * 0.62 - v * 0.55, (u + long * 0.35) * 1.3])
        h = planes.min(0)
        facet = planes.argmin(0)
        edge = np.sort(planes, 0)
        line = np.clip(1 - (edge[1] - edge[0]) * 5, 0, 1)
        c = np.array(color, float)
        tone = np.array([0.55, 1.0, 0.40, 1.15, 0.65, 0.35])[facet] + 0.3 * rough(u * 1.5 + seed, v * 2, 1)
        rgb = c * tone[..., None] * 0.62 + line[..., None] * 70
        self.lay(at, z + h * 0.8, h > 0, rgb, 0.9, light=c * (0.28 + 0.2 * line[..., None]) * tone[..., None])

    def stamp(self, sprite, x, y, size, z=0.0, flip=False, angle=0):
        """a sculpture of tools/sculpt.py, with its middle at x, y and as wide as size"""
        k = size * self.k / sprite["z"].shape[1]
        def scaled(a, order=1):
            if flip: a = a[:, ::-1]
            if angle: a = nd.rotate(a, angle, reshape=False, order=order, cval=-9 if a is not sprite["a"] else 0)
            im = [Image.fromarray(c.astype(np.float32)) for c in ([a] if a.ndim == 2 else np.moveaxis(a, 2, 0))]
            n = (max(1, round(a.shape[1] * k)), max(1, round(a.shape[0] * k)))
            out = [np.asarray(i.resize(n, Image.BOX if k < 1 else Image.BILINEAR)) for i in im]
            return out[0] if a.ndim == 2 else np.stack(out, 2)
        a = scaled(sprite["a"])
        h, w = a.shape
        top, left = round(y * self.k - h / 2), round(x * self.k - w / 2)
        t, l = max(0, -top), max(0, -left)
        b, r = min(h, self.z.shape[0] - top), min(w, self.z.shape[1] - left)
        cut = (slice(t, b), slice(l, r))
        at = (slice(top + t, top + b), slice(left + l, left + r))
        aa = np.maximum(a, 1e-4)
        self.lay(at, z + (scaled(sprite["z"] * sprite["a"]) / aa)[cut] * size, a[cut] > 0.5,
                 (scaled(sprite["rgb"] * sprite["a"][..., None]) / aa[..., None])[cut], (scaled(sprite["gloss"]))[cut],
                 (scaled(sprite["light"] * sprite["a"][..., None]) / aa[..., None])[cut])

    def shade(self, out=2, shadow=0.55):
        """lit, with a soft shadow below, out points per pixel"""
        k, on = self.k, self.a > 0
        z = np.where(on, self.z, np.nan)
        floor = np.nanmin(z) if on.any() else 0
        full = np.where(on, self.z, floor - 0.5)
        smooth = nd.gaussian_filter(full, 0.09 * k)
        gy, gx = np.gradient(smooth * k)
        gx, gy = np.clip(gx, -3, 3), np.clip(gy, -3, 3)
        l = np.sqrt(gx * gx + gy * gy + 1)
        nx, ny, nz = -gx / l, -gy / l, 1 / l
        L = np.array([-0.46, -0.68, 0.57])
        L /= np.linalg.norm(L)
        key = np.clip(nx * L[0] + ny * L[1] + nz * L[2], 0, 1)
        half = L + np.array([0, 0, 1.0]); half /= np.linalg.norm(half)
        spec = np.clip(nx * half[0] + ny * half[1] + nz * half[2], 0, 1) ** 26
        back = np.clip(nx * 0.62 + ny * 0.55 - 0.18, 0, 1)
        # what lies deep between other things is dark
        deep = sum(np.clip(nd.gaussian_filter(full, s * k) - full, 0, 2.2) * w for s, w in ((0.35, 0.55), (0.9, 0.42), (2.0, 0.2)))
        ao = np.exp(-0.9 * deep)
        # shadows on each other, towards the lower right
        cast = np.zeros_like(full)
        for d in (0.4, 0.9, 1.5, 2.2):
            i = round(d * k * 0.7)
            m = np.full_like(full, floor - 0.5)
            m[i:, i:] = full[:-i, :-i]
            cast = np.maximum(cast, np.clip((m - full - d * 0.8) * 1.6, 0, 1))
        cast = nd.gaussian_filter(cast, 0.12 * k)
        warm, cool = np.array([1.16, 1.04, 0.86]), np.array([0.62, 0.72, 0.92])
        lit = (key * (1 - 0.72 * cast))[..., None] * warm * 1.18 + (0.30 * ao)[..., None] * cool + back[..., None] * 0.16 * cool
        c = self.rgb * lit * (0.45 + 0.55 * ao)[..., None] + (spec * self.gloss * (1 - cast))[..., None] * 235
        if self.grit:
            # edges rubbed bright, dirt where nothing rubs, and grain over all of it
            y, x = np.mgrid[0:c.shape[0], 0:c.shape[1]] / k
            worn = rough(x * .9, y * .9, 2)
            high = np.clip((full - nd.gaussian_filter(full, 0.42 * k)) * 3.2 - .12, 0, 1) * np.clip((worn - .34) * 4, 0, 1)
            c = c * (1 + self.grit * (.55 * (rough(x * 3.1, y * 3.1, 4) - .5) + .75 * (worn - .5)))[..., None]
            c = c + (high * key * (1 - cast) * 105 * self.grit * (self.light.max(2) < 1))[..., None] * np.array([1.0, .96, .90])
        c = c + self.light
        c = np.where(c > 215, 215 + (c - 215) * 0.45, c)
        # a dark line around, as painted
        inner = nd.distance_transform_edt(on) / k
        c = c * np.clip(0.38 + inner * 1.5, 0, 1)[..., None]
        glow = np.stack([nd.gaussian_filter(self.light[..., i] * on, 1.1 * k) for i in range(3)], 2)
        rgb = Image.fromarray(np.clip(np.where(on[..., None], c, 0), 0, 255).astype(np.uint8))
        a = Image.fromarray((on * 255).astype(np.uint8))
        im = Image.merge("RGBA", (*rgb.split(), a)).convert("RGBa").resize((round(self.w * out), round(self.h * out)), Image.BOX if k % out == 0 else Image.LANCZOS).convert("RGBA")
        under = np.roll(on.astype(float), (round(0.8 * k), round(0.5 * k)), (0, 1))
        under[:round(0.8 * k)] = 0
        under[:, :round(0.5 * k)] = 0
        under = nd.gaussian_filter(under, 0.9 * k) * shadow
        sh = Image.fromarray((np.clip(under, 0, 1) * 255).astype(np.uint8)).resize(im.size, Image.BOX)
        low = Image.merge("RGBA", (*[Image.new("L", im.size, 0)] * 3, sh))
        low.alpha_composite(im)
        g = np.clip(glow, 0, 255).max(2)
        if g.max() > 3:
            tone = glow / np.maximum(g, 1)[..., None] * 255
            gi = Image.merge("RGBA", (*Image.fromarray(np.clip(tone, 0, 255).astype(np.uint8)).split(), Image.fromarray(np.clip(g * 0.55, 0, 150).astype(np.uint8)))).resize(im.size, Image.BOX)
            low.alpha_composite(gi)
        return low
