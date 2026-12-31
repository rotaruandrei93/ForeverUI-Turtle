"""Art for the 1.12 client.

1.12 reads palettized, DXT1/3/5 BLP2 (Turtle ships 1024 px DXT5 files) and TGA, not the raw BGRA
BLP2 most of the 3.3.5 files use, and nothing above 1024 px. So:
  DXT up to 1024 px        copied
  raw, up to 512 px        32-bit TGA, lossless
  raw, 1024 px and more    DXT5 BLP2, brought down to 1024 px (texture coordinates are fractions,
                           so the atlas tables still hold)
Only the files the built Lua names are written.
"""
import io, os, re, struct
import trim
from multiprocessing import Pool
from PIL import Image

MAX = 1024


def header(b):
    kind, comp, abits, atype, mips, w, h = struct.unpack("<IBBBBII", b[4:20])
    return comp, abits, atype, w, h, struct.unpack("<16I", b[20:84]), struct.unpack("<16I", b[84:148])


def load(path):
    b = open(path, "rb").read()
    comp, abits, atype, w, h, off, size = header(b)
    if comp == 3:
        raw = b[off[0]:off[0] + w * h * 4]
        return Image.frombuffer("RGBA", (w, h), raw, "raw", "BGRA", 0, 1).copy()
    return Image.open(path).convert("RGBA")


def tga(im, path):
    w, h = im.size
    head = struct.pack("<BBBHHBHHHHBB", 0, 0, 2, 0, 0, 0, 0, 0, w, h, 32, 8)      # rows from the bottom
    data = im.transpose(Image.FLIP_TOP_BOTTOM).tobytes("raw", "BGRA")
    open(path, "wb").write(head + data)


def dxt5(im, path):
    buf = io.BytesIO()
    im.save(buf, "DDS", pixel_format="DXT5")
    data = buf.getvalue()[128:]
    w, h = im.size
    size = max(1, (w + 3) // 4) * max(1, (h + 3) // 4) * 16
    data = data[:size]
    offs = [148 + 1024] + [0] * 15
    head = b"BLP2" + struct.pack("<IBBBBII", 1, 2, 8, 7, 0, w, h) + struct.pack("<16I", *offs) + struct.pack("<16I", size, *[0] * 15)
    open(path, "wb").write(head + b"\0" * 1024 + data)


def pot(n):
    p = 1
    while p < n:
        p *= 2
    return p


def referenced(out):
    """(paths, prefixes) named by the Lua files, lower case, below art\\"""
    text = "\n".join(open(os.path.join(d, f), encoding="utf-8").read() for d, _, names in sorted(os.walk(out)) for f in sorted(names)
                     if f.endswith(".lua") and "Tweaks" not in d)
    text = re.sub(r'"[ \t]*\.\.[ \t]*(?:SEP|string\.char\(92\))[ \t]*(?:\.\.[ \t]*")?', "\\\\\\\\", text)
    names = set(re.findall(r'(?i)Interface\\\\AddOns\\\\ForeverUI\\\\art\\\\([^"\n]*)', text))
    return {n.replace("\\\\", "/").lower() for n in names}


def write(job):
    path, base = job
    b = open(path, "rb").read(148)
    comp, _, _, w, h, _, _ = header(b)
    os.makedirs(os.path.dirname(base), exist_ok=True)
    if comp == 2 and max(w, h) <= MAX and pot(w) == w and pot(h) == h:
        target, kind = base + ".blp", "copied"
        open(target, "wb").write(open(path, "rb").read())
    else:
        im = load(path)
        size = (min(MAX, pot(w)), min(MAX, pot(h)))
        if im.size != size:
            im = im.resize(size, Image.LANCZOS)
        if max(size) > 512:
            target, kind = base + ".blp", "dxt5"
            dxt5(im, target)
        else:
            target, kind = base + ".tga", "tga"
            tga(im, target)
    return target, kind, os.path.getsize(target)


def status_icons(dst):
    """The friends list's dots, which the 1.12 client does not have"""
    from PIL import ImageDraw
    made = set()
    for name, colour in (("Online", (70, 210, 60)), ("Away", (240, 190, 40)), ("DnD", (215, 50, 40)), ("Offline", (110, 110, 110))):
        im = Image.new("RGBA", (128, 128), colour + (0,))
        d = ImageDraw.Draw(im)
        d.ellipse((22, 22, 106, 106), fill=(20, 16, 10, 255))
        d.ellipse((32, 32, 96, 96), fill=colour + (255,))
        d.ellipse((44, 40, 68, 58), fill=tuple(min(255, c + 70) for c in colour) + (255,))
        path = os.path.join(dst, "status", name + ".tga")
        os.makedirs(os.path.dirname(path), exist_ok=True)
        tga(im.resize((32, 32), Image.LANCZOS), path)
        made.add(os.path.normpath(path))
    return made


def health_fills(src, dst):
    """The health bars in light gray, to be tinted with a class color: the green ones are dark, and a
    color on them comes out as mud"""
    sheet = load(os.path.join(src, "hud", "uiunitframec60.blp"))
    made = set()
    for name, u1, u2, v1, v2 in (("player", 0.406250, 0.527344, 0.312500, 0.351562), ("target", 0.281250, 0.404297, 0.312500, 0.351562)):
        w, h = sheet.size
        im = sheet.crop((round(u1 * w), round(v1 * h), round(u2 * w), round(v2 * h)))
        px = [(max(p[:3]), p[3]) for p in im.getdata()]
        top = sorted(v for v, a in px if a > 200)
        top = top[len(top) * 9 // 10]
        im.putdata([(g, g, g, a) for g, a in ((int(min(255, 100 + 155 * v / top)), a) for v, a in px)])
        path = os.path.join(dst, "hud", "classhealth-%s.tga" % name)
        tga(im.resize((128, 32), Image.LANCZOS), path)
        made.add(os.path.normpath(path))
    return made


def main(root, out):
    src = os.path.join(root, "data", "art", "interface", "foreverui")
    dst = os.path.join(out, "art")
    import skin
    # (skin.py draws from entries the addon itself does not ask for)
    atlas = skin.Atlas(src, out)
    print("atlas: %d entries, %d in use" % trim.trim(out))
    names = referenced(out)
    total, kinds, have, jobs = 0, {}, set(), []
    for d, _, files in os.walk(src):
        for f in files:
            rel = os.path.relpath(os.path.join(d, f), src)
            key = rel.lower()[:-4]
            if not any(key == n or (n.endswith(("/", "_", "-")) or n == os.path.dirname(key)) and key.startswith(n) for n in names):
                continue
            jobs.append((os.path.join(d, f), os.path.join(dst, rel[:-4])))
    with Pool() as pool:
        for target, kind, size in pool.imap_unordered(write, jobs, 8):
            have.add(os.path.normpath(target))
            total += size
            kinds[kind] = kinds.get(kind, 0) + 1
    have |= status_icons(dst)
    have |= health_fills(src, dst)
    have |= skin.make(atlas, dst)
    import theme_art
    have |= {os.path.normpath(p) for p in theme_art.make(os.path.join(dst, "skin"))}
    import kit
    have |= kit.make(os.path.join(dst, "ui"))
    for d, _, files in os.walk(dst):
        for f in files:
            if os.path.normpath(os.path.join(d, f)) not in have:
                os.remove(os.path.join(d, f))
    print("art:", kinds, f"{total / 1e6:.0f} MB")
