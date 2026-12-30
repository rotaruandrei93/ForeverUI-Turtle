"""Which entries of the atlas tables the addon can ask for, and so which pictures it needs.

A name counts as used when a file outside Atlas\\ has it as a text, or has the beginning of it before a
".." (or before a %s), or puts it together from a text and an ending that follows a "..". When in
doubt it stays."""
import glob, os, re

ENTRY = re.compile(r'^(?:\s*|UIAtlas\.data)\["([^"]+)"\] = \{')


def texts(out):
    """(whole texts, beginnings, endings), lower case"""
    whole, starts, ends = set(), set(), set()
    for d, _, files in os.walk(out):
        if os.path.basename(d) in ("Atlas", "Texts"):
            continue
        for f in files:
            if not f.endswith(".lua"):
                continue
            t = open(os.path.join(d, f), encoding="utf-8", errors="replace").read()
            for m in re.finditer(r'"((?:[^"\\\n]|\\.)*)"', t):
                s = m.group(1).lower()
                if not re.match(r"^[\w!%-][\w!%. -]*$", s):
                    continue
                whole.add(s)
                if "%" in s:
                    starts.add(s.split("%")[0])
                # (a folder before a backslash is none of them)
                if re.match(r"\s*\.\.(?!\s*SEP\b|\s*string\.char|\s*\"\\\\)", t[m.end():m.end() + 30]) and "\\" not in s:
                    starts.add(s)
                if re.search(r"\.\.\s*$", t[max(0, m.start() - 20):m.start()]):
                    ends.add(s)
    return whole, {s for s in starts if len(s) > 3}, {s for s in ends if len(s) > 1}


def used(names, out):
    whole, starts, ends = texts(out)
    keep = set()
    for n in names:
        # ("_" and "!" before a name, of pieces that repeat, are often put there apart from it)
        for low in {n.lower(), n.lower().lstrip("_!")}:
            if low in whole or any(low.startswith(s) for s in starts) or any(low.endswith(e) and low[:-len(e)] in whole for e in ends):
                keep.add(n)
    return keep


def tables(out):
    return sorted(glob.glob(os.path.join(out, "Atlas", "UIAtlas_0*.lua")))


def names(out):
    return {m.group(1) for f in tables(out) for line in open(f, encoding="utf-8") if (m := ENTRY.match(line))}


def trim(out):
    """takes the entries nothing asks for, and the sheets only they named, out of the tables"""
    all_names = names(out)
    keep = used(all_names, out)
    for f in tables(out):
        lines = [l for l in open(f, encoding="utf-8").read().split("\n") if not ((m := ENTRY.match(l)) and m.group(1) not in keep)]
        text = "\n".join(lines)
        sheets = {int(n) for n in re.findall(r'(?m)^\s*\["[^"]+"\] = \{ ?S?\[?(\d+)', text)}
        text = "\n".join(l for l in text.split("\n") if not ((m := re.match(r'\s*\[(\d+)\] = "', l)) and int(m.group(1)) not in sheets))
        open(f, "w", encoding="utf-8", newline="\n").write(text)
    return len(all_names), len(keep)
