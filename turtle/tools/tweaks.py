"""Puts ShaguTweaks (turtle/shagutweaks: the ClassicAPI edition, MIT) into the addon, in its folder
ShaguTweaks. Edited there: its own ways of moving frames, its gryphons and its settings window are
gone, for src/Mover.lua, src/Eagles.lua and src/Options.lua do that for the whole interface.

Changed on the way: the paths of its images, and a first statement in each file that leaves it out
when it cannot or must not run (src/Start.lua)."""
import os, re, shutil

GUARD = "if ForeverUI_NoTweaks then return end "
EDITS = {
    # finds its own folder by the name of the addon
    "mods/unitframes-classportrait.lua": [('string.format("ShaguTweaks%s", name)', 'string.format("ForeverUI%s", name)'),
                                          ('"Interface\\\\AddOns\\\\" .. current', '"Interface\\\\AddOns\\\\" .. current .. "\\\\ShaguTweaks"')],
    "mods/dark-ui-elements.lua": [('"^interface\\\\addons\\\\shagutweaks[%w%-]*\\\\img\\\\', '"^interface\\\\addons\\\\foreverui\\\\shagutweaks\\\\img\\\\')],
}


def bar(path):
    """the smooth status bar (its own is another addon's, all rights reserved): a soft light from above"""
    w, h = 256, 32
    rows = bytearray()
    for y in range(h):
        t = y / (h - 1)
        v = 236 - 58 * t + (14 * max(0, 1 - abs(t - 0.22) / 0.2)) - (26 if y in (0, h - 1) else 0)
        rows += bytes([int(v)] * 3) * w
    open(path, "wb").write(bytes([0, 0, 2, 0, 0, 0, 0, 0, 0, 0, 0, 0, w % 256, w // 256, h, 0, 24, 0x20]) + bytes(rows))


def make(src, out):
    """copies and adapts the files; gives their names for the .toc"""
    dst = os.path.join(out, "ShaguTweaks")
    shutil.rmtree(dst, ignore_errors=True)
    names, bad = [], 0
    for line in open(os.path.join(src, "ShaguTweaks.toc"), encoding="utf-8"):
        line = line.strip().replace("\\", "/")
        if not line or line.startswith("#"):
            continue
        text = open(os.path.join(src, line), encoding="utf-8").read().replace("\r\n", "\n").lstrip("\ufeff")
        for old, new in EDITS.get(line, []):
            if text.count(old) != 1:
                print(f"ShaguTweaks/{line}: edit found {text.count(old)} times: {old!r}")
                bad += 1
            text = text.replace(old, new)
        text = text.replace("AddOns\\\\ShaguTweaks", "AddOns\\\\ForeverUI\\\\ShaguTweaks").replace("img\\\\BlizzardRetailBar", "img\\\\SmoothBar")
        path = os.path.join(dst, line)
        os.makedirs(os.path.dirname(path), exist_ok=True)
        open(path, "w", encoding="utf-8", newline="\n").write(GUARD + text)
        names.append("ShaguTweaks\\" + line.replace("/", "\\"))
    shutil.copytree(os.path.join(src, "img"), os.path.join(dst, "img"))
    bar(os.path.join(dst, "img", "SmoothBar.tga"))
    shutil.copytree(os.path.join(src, "LICENSES"), os.path.join(dst, "LICENSES"))
    for f in ("LICENSE", "THIRD_PARTY_NOTICES.md"):
        shutil.copy(os.path.join(src, f), dst)
    # the client reads key bindings from the addon's own folder only
    shutil.copy(os.path.join(src, "Bindings.xml"), out)
    return names, bad
