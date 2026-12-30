#!/usr/bin/env python3
"""Art for the bars, statues, minimap and frames out of a texture pack for the client's own interface
(the files of Interface/, as .blp). The pack is not part of this repository; what is made here is an
addon of its own, ForeverUI_Themes, which ForeverUI uses when it is there.

    python3 -I tools/theme.py <folder for the addon> name=folder-of-the-pack ...
"""
import os, sys
from PIL import Image, ImageChops, ImageDraw, ImageFilter

FRAMES = {"frame": "UI-TargetingFrame", "frame-elite": "UI-TargetingFrame-Elite", "frame-rare": "UI-TargetingFrame-Rare",
          "pet": "UI-SmallTargetingFrame", "tot": "UI-TargetofTargetFrame", "party": "UI-PartyFrame", "cast": "UI-CastingBar-Border",
          "minimap": "UI-Minimap-Border", "tracking": "MiniMap-TrackingBorder"}
# of each pack: a stretch of plain rail in the second strip of the bar, the slot (strip from the top,
# number) that is the frame of a single button, how dark its ground is
PACKS = {"elfwood": {"rail": (70, 198), "slot": (2, 0), "dark": 34, "end": "scroll"},
         "undead": {"rail": (70, 198), "slot": (3, 1), "dark": 52, "end": "post"}}


class Pack:
    def __init__(self, root):
        self.files = {}
        for d, _, names in os.walk(root):
            for n in names:
                if n.lower().endswith(".blp"):
                    self.files[n[:-4].lower()] = os.path.join(d, n)

    def __call__(self, name):
        return Image.open(self.files[name.lower()]).convert("RGBA")


def keyed(im, dark):
    """the ground out, what is painted on it stays"""
    light = im.convert("RGB").split()
    top = ImageChops.lighter(ImageChops.lighter(light[0], light[1]), light[2])
    key = top.point(lambda v: 0 if v < dark - 12 else 255 if v > dark + 12 else int((v - dark + 12) * 255 / 24))
    out = im.copy()
    out.putalpha(ImageChops.multiply(im.getchannel("A"), key.filter(ImageFilter.GaussianBlur(0.4))))
    return out


def endless(im, seam=20):
    """as wide as it is less the seam, and its ends meet"""
    w, h = im.size
    out = im.crop((0, 0, w - seam, h))
    mask = Image.new("L", (seam, h))
    for x in range(seam):
        mask.paste(255 - int(255 * (x + 0.5) / seam), (x, 0, x + 1, h))
    out.paste(Image.composite(im.crop((w - seam, 0, w, h)), im.crop((0, 0, seam, h)), mask), (0, 0))
    return out


def bar(pack, how):
    im = pack("UI-MainMenuBar-Dwarf")
    whole = Image.new("RGBA", (1024, 54))
    for i in range(4):
        whole.paste(im.crop((0, i * 64 + 10, 256, i * 64 + 64)), ((3 - i) * 256, 0))
    # under the menu one ground from the last button to the bags, without the places of the client's
    # page number and lag meter
    x1, x2, strip = 511, 807, im.crop((0, 64 + 21, 256, 128))
    plain = endless(strip.crop((how["rail"][0], 0, how["rail"][1] + 20, 43)))
    ground = Image.new("RGBA", (x2 - x1, 43))
    for x in range(0, x2 - x1, plain.width):
        ground.paste(plain, (x, 0))
    if how["end"] == "scroll":
        end = strip.crop((216, 0, 256, 43))
        ground.paste(end, (x2 - x1 - 40, 0))
        ground.paste(end.transpose(Image.FLIP_LEFT_RIGHT), (0, 0))
    else:
        post = im.crop((40, 192 + 21, 51, 256))
        ground.paste(post, (0, 0))
        ground.paste(post.transpose(Image.FLIP_LEFT_RIGHT), (x2 - x1 - 11, 0))
    whole.paste(ground, (x1, 11))
    return whole


def strips(whole, order, high, row, top):
    im = Image.new("RGBA", (256, high))
    for i, strip in enumerate(order):
        im.paste(whole.crop((strip * 256, 0, strip * 256 + 256, whole.height)), (0, i * row + top))
    return im


def button_free(pack, how):
    """the frame of one button, over its icon: on the main bar as well, whose buttons hide the bar's own"""
    strip, n = how["slot"]
    im = pack("UI-MainMenuBar-Dwarf")
    # the first button of the bar is 8 from its left end, one is 42 from the next
    x = 8 + 42 * ({3: 0, 2: 6}[strip] + n) - (0 if strip == 3 else 256)
    y = strip * 64 + 21 + 3
    cut = keyed(im.crop((x - 7, y - 5, x + 43, min(256, y + 41))), how["dark"])
    out = Image.new("RGBA", (64, 64))
    out.paste(cut, (32 - 18 - 7, 32 - 18 - 5))
    # nothing over the middle of the icon
    clear = Image.new("L", (64, 64), 255)
    ImageDraw.Draw(clear).rectangle((22, 22, 42, 42), fill=0)
    out.putalpha(ImageChops.multiply(out.getchannel("A"), clear.filter(ImageFilter.GaussianBlur(2.5))))
    return out


def make(name, root, out):
    pack, how = Pack(root), PACKS[name]
    whole = bar(pack, how)
    rail = whole.crop((0, 0, 1024, 11))
    files = {"bar": strips(whole, (3, 2, 1, 0), 256, 64, 10), "bar-keys": strips(whole, (3, 2), 128, 64, 10),
             "reputation": strips(rail, (0, 1, 2, 3), 64, 11, 0), "maxlevel": strips(whole.crop((0, 8, 1024, 15)), (0, 1, 2, 3), 32, 8, 0),
             "button": button_free(pack, how), "button-free": button_free(pack, how), "gryphon": pack("UI-MainMenuBar-EndCap-Dwarf")}
    for ours, theirs in FRAMES.items():
        files[ours] = pack(theirs)
    os.makedirs(os.path.join(out, name), exist_ok=True)
    for n, im in files.items():
        im.save(os.path.join(out, name, n + ".tga"))
    return sorted(files)


if __name__ == "__main__":
    out = sys.argv[1]
    lines = ["-- made by tools/theme.py of ForeverUI", "ForeverUI_Themes = {"]
    for arg in sys.argv[2:]:
        name, root = arg.split("=", 1)
        files = make(name, root, out)
        lines.append('\t%s = { name = "%s", files = { %s } },' % (name, name.capitalize(), ", ".join('["%s"] = true' % f for f in files)))
    lines.append("}")
    with open(os.path.join(out, "Themes.lua"), "w") as f:
        f.write("\n".join(lines) + "\n")
    with open(os.path.join(out, "ForeverUI_Themes.toc"), "w") as f:
        f.write("## Interface: 11200\n## Title: ForeverUI Themes\n## Notes: Art for ForeverUI: settings, General, Theme\n## Version: 1\nThemes.lua\n")
