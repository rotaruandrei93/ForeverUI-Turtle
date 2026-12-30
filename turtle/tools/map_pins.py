"""src/MapPinsData.lua out of DragonUI's tables (python3 tools/map_pins.py .../DragonUI/modules/worldmap).
Their coordinates are those of 3.3.5: what is newer than 1.12 is left out, Stormwind's map was another."""
import re, sys
W = sys.argv[1] + "/"
LATER = """AzuremystIsle BladesEdgeMountains BloodmystIsle BoreanTundra CrystalsongForest Dragonblight EversongWoods Ghostlands GrizzlyHills
Hellfire HowlingFjord IcecrownGlacier LakeWintergrasp Nagrand Netherstorm ShadowmoonValley ShattrathCity SholazarBasin SilvermoonCity Sunwell
TerokkarForest TheExodar TheStormPeaks Zangarmarsh ZulDrak HrothgarsLanding Dalaran1 Dalaran2 Dalaran Stormwind""".split()
NOT_YET = ["Forest Song", "Mudsprocket", " Tower,", "Acherus", "Emerald Sanctuary", "Fishing Village", "Rebel Camp", "The Bulwark", "Thondoril",
           "Nighthaven", "Dark Portal", "Mount Hyjal", "Culling", "Durnholde"]
LEVELS = {"Ragefire Chasm": (13, 18), "Wailing Caverns": (17, 24), "Deadmines": (17, 26), "Shadowfang Keep": (22, 30), "Blackfathom Deeps": (24, 32),
          "Stormwind Stockade": (24, 32), "Gnomeregan": (29, 38), "Razorfen Kraul": (29, 38), "Scarlet Monastery": (34, 45), "Razorfen Downs": (37, 46),
          "Uldaman": (41, 51), "Zul'Farrak": (44, 54), "Maraudon": (46, 55), "Sunken Temple": (50, 60), "Blackrock Depths": (52, 60),
          "Blackrock Spire": (55, 60), "Dire Maul": (55, 60), "Stratholme": (58, 60), "Scholomance": (58, 60)}
LANGS = ("deDE", "frFR", "esES", "ruRU")
def table(file, name):
    s = open(W + file, encoding="utf-8").read()
    s = s[s.index("WorldMap." + name + " = {"):]
    return s[:s.index("\n}")]
zones = {}
def add(zone, kind, x, y, side, name):
    if zone not in LATER: zones.setdefault(zone, []).append((kind, float(x), float(y), side, name))
def rows(file, name):
    zone = None
    for line in table(file, name).split("\n")[1:]:
        m = re.match(r'\s*\[?"?(\w+)"?\]?\s*=\s*\{', line)
        if m: zone = m.group(1)
        yield zone, line
for zone, line in rows("flightpointdata.lua", "FlightPoints"):
    m = re.search(r'x = ([\d.]+), y = ([\d.]+), name = "([^"]+)"(?:, faction = "(\w)\w+")?', line)
    if m and not any(n in m.group(3) for n in NOT_YET):
        side = m.group(4) or "N"
        if zone == "Stranglethorn" and "Booty" in m.group(3) and side == "N": side = "H"
        add(zone, "taxi", m.group(1), m.group(2), side, m.group(3))
names = {}
for zone, line in rows("entrancedata.lua", "Entrances"):
    m = re.search(r'x = ([\d.]+), y = ([\d.]+), lfg = (\d+), raid = (\w+), name = "([^"]+)"', line)
    if zone == "Tanaris" and m and "Dark Portal" in m.group(5):
        add(zone, "dungeon", m.group(1), m.group(2), "N", "The Black Morass")
    elif m and not any(n in m.group(5) for n in NOT_YET):
        add(zone, "raid" if m.group(4) == "true" else "dungeon", m.group(1), m.group(2), "N", m.group(5))
for zone, line in rows("graveyarddata.lua", "Graveyards"):
    for x, y in re.findall(r"\{ ([\d.]+), ([\d.]+) \}", line):
        if (zone, x) not in (("Dustwallow", "0.4104"), ("Dustwallow", "0.4999"), ("EasternPlaguelands", "0.8369"), ("EasternPlaguelands", "0.8650")):
            add(zone, "grave", x, y, "N", None)
for zone, line in rows("inndata.lua", "Inns"):
    for x, y, side, npc in re.findall(r'\{([\d.]+),([\d.]+),"(\w)",(\d+)', line):
        if npc != "23995": add(zone, "inn", x, y, side, None)
LATER.remove("Stormwind")
add("Stormwind", "taxi", .663, .621, "A", "Stormwind, Elwynn")
add("Stormwind", "dungeon", .42, .59, "N", "Stormwind Stockade")
add("Stormwind", "inn", .526, .657, "A", None)
add("EasternPlaguelands", "raid", .399, .259, "N", "Naxxramas")
s = open(W + "flightpointdata.lua", encoding="utf-8").read()
said = {z[4] for l in zones.values() for z in l if z[0] == "taxi"}
quote = lambda t: '"' + t.replace('"', '\\"') + '"'
out = ["-- Made by tools/map_pins.py out of DragonUI's tables (MIT License, tools/dragonui/LICENSE.txt). Do not edit.",
       "-- zone's file -> { kind, x, y, side, name, first level, last level }", "", "local ForeverUI = ForeverUI or {}", "_G.ForeverUI = ForeverUI", "",
       "ForeverUI.MapPins = { zones = {"]
for zone in sorted(zones):
    cells = []
    for kind, x, y, side, name in zones[zone]:
        c = [quote(kind), "%g" % round(x, 4), "%g" % round(y, 4), quote(side)]
        if name:
            c.append(quote(name))
            c += [str(n) for n in LEVELS.get(name, (60, 60) if kind == "raid" or name == "The Black Morass" else ())]
        cells.append("{ " + ", ".join(c) + " }")
    out.append("\t%s = { %s }," % (zone, ", ".join(cells)))
out.append("}, names = {")
for lang in LANGS:
    m = re.search(r'\n  \["%s"\] = \{(.*?)\n  \}' % lang, s, re.S)
    pairs = dict(re.findall(r'\["([^"]+)"\] = "([^"]+)"', m.group(1))) if m else {}
    out.append("\t%s = { %s }," % (lang, ", ".join("[%s] = %s" % (quote(n), quote(pairs[n])) for n in sorted(said) if n in pairs and pairs[n] != n)))
out.append("} }")
open("src/MapPinsData.lua", "w", encoding="utf-8").write("\n".join(out) + "\n")
print(len(zones), "zones,", sum(map(len, zones.values())), "pins")
