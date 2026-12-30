#!/usr/bin/env python3
"""Builds the 1.12 / Turtle WoW addon from the 3.3.5 sources.

  python3 turtle/tools/build.py            Lua only
  python3 turtle/tools/build.py --art      Lua and art (needs Pillow)

data/addon/ForeverUI/*.lua  -> patches.py (text edits) -> lua51to50.py -> turtle/ForeverUI/
turtle/src/*.lua            -> copied; a file of the same name replaces the 3.3.5 one
turtle/shagutweaks          -> tweaks.py -> turtle/ForeverUI/Tweaks/
The folder of each file is in patches.py (FOLDERS).
"""
import os, re, shutil, sys
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.dont_write_bytecode = True
from lua51to50 import convert
import patches
import tweaks

ROOT = os.path.dirname(os.path.dirname(HERE))
UP = os.path.join(ROOT, "data", "addon", "ForeverUI")
SRC = os.path.join(ROOT, "turtle", "src")
OUT = os.path.join(ROOT, "turtle", "ForeverUI")
ART = "Interface\\\\AddOns\\\\ForeverUI\\\\art\\\\"


def paths(text):
    """Interface\\ForeverUI\\x -> the addon's own folder: 1.12 loads art from there without an MPQ"""
    text = re.sub(r'(?i)Interface\\\\ForeverUI\\\\', lambda m: ART, text)
    bs = r'(?:string\.char\(92\)|SEP)'
    text = re.sub(r'(?i)"interface"\s*\.\.\s*%s\s*\.\.\s*"ForeverUI"' % bs, r'"Interface\\\\AddOns\\\\ForeverUI\\\\art"', text)
    return text


def inline(text):
    """Writes the numeric constants of a file in place of their names: Lua 5.0 allows a function
    32 outer locals, not 60"""
    text = re.sub(r"--\[\[.*?\]\]|--[^\n]*", lambda m: "\n" * m.group().count("\n"), text, flags=re.S)
    values = {}
    for m in re.finditer(r"(?m)^local ([A-Z][A-Z0-9_]*(?:, *[A-Z][A-Z0-9_]*)*) *= *(-?[\d.]+(?:, *-?[\d.]+)*)[ \t]*$", text):
        names, numbers = m.group(1).split(","), m.group(2).split(",")
        if len(names) == len(numbers):
            values.update(zip((n.strip() for n in names), (n.strip() for n in numbers)))
            text = text.replace(m.group(), " " * 0 + "-- " + m.group(), 1)
    for n in list(values):
        if re.search(r"(?m)^\s*(?:[\w.]+ *, *)*%s *(?:, *[\w.]+ *)*= *[^=\n]*[^=\n,}]$" % n, re.sub(r"--[^\n]*", "", text)):
            del values[n]
    lines = []
    for line in text.split("\n"):
        if not line.startswith("--"):
            line = re.sub(r"(?<![\w.])([A-Z][A-Z0-9_]*)\b(?! *=[^=])", lambda m: (f"({values[m.group(1)]})" if values[m.group(1)][0] == "-" else values[m.group(1)]) if m.group(1) in values else m.group(1), line)
        lines.append(line)
    return "\n".join(lines)


def main():
    os.makedirs(OUT, exist_ok=True)
    for f in os.listdir(OUT):
        if f.endswith((".lua", ".toc")):
            os.remove(os.path.join(OUT, f))
    for d in patches.FOLDERS:
        shutil.rmtree(os.path.join(OUT, d), ignore_errors=True)
        os.makedirs(os.path.join(OUT, d))
    place = lambda name: patches.FOLDER[name] + "\\" + name
    own = {f for f in os.listdir(SRC) if f.endswith(".lua")}
    files, bad = tweaks.make(os.path.join(ROOT, "turtle", "shagutweaks"), OUT)
    files.insert(0, place("Start.lua"))
    for name in patches.ORDER:
        if name in own:
            text = open(os.path.join(SRC, name), encoding="utf-8").read()
        else:
            text = open(os.path.join(UP, name), encoding="utf-8").read().replace("\r\n", "\n")
            for old, new in patches.PATCHES.get(name, []):
                # a line "...." in the old text stands for any lines
                rx = ".*?".join(re.escape(p) for p in old.split("....\n"))
                found = re.findall("(?ms)^" + rx, text)
                if len(found) != 1:
                    print(f"{name}: patch found {len(found)} times: {old[:70]!r}")
                    bad += 1
                else:
                    text = text.replace(found[0], new, 1)
        text = paths(text)
        if name in patches.INLINE:
            text = inline(text)
        if name not in patches.RAW:
            # 1.12 keeps the name of the open menu, 3.3.5 the menu itself
            text = re.sub(r"\bUIDROPDOWNMENU_(OPEN|INIT)_MENU\b", lambda m: f'_menu("{m.group()}")', text)
            text, warnings = convert(text, name)
            for w in warnings:
                print("warning:", w)
            if not text.startswith("setfenv"):
                text = "setfenv(1, ForeverUI_Env)\n" + text
        if name not in patches.RAW:
            # run once the saved settings are there (src/Start.lua)
            text = "ForeverUI_File(function() " + text.rstrip() + "\nend)\n"
        open(os.path.join(OUT, patches.FOLDER[name], name), "w", encoding="utf-8", newline="\n").write(text)
        if place(name) not in files:
            files.append(place(name))
    open(os.path.join(OUT, "ForeverUI.toc"), "w", newline="\r\n").write(patches.TOC + "\n".join(files) + "\n")
    print(f"{len(files)} files, {bad} patches failed")
    import trim
    if "--art" in sys.argv:
        import art
        art.main(ROOT, OUT)
    else:
        print("atlas: %d entries, %d in use" % trim.trim(OUT))
    return bad


if __name__ == "__main__":
    sys.exit(1 if main() else 0)
