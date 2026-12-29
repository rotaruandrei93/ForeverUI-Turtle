# ForeverUI for WoW 1.12 (Turtle WoW 1.18.1)

A port of the [mod-forever-ui](https://github.com/Adrestie/mod-forever-ui) addon, written for 3.3.5a, to the 1.12 client.
Same licence as the original: GPL version 2.

Each version is tested in a simulator (Turtle's own interface files running in Lua 5.0 against an imitation of the game); the real client is covered by players' reports only.

## Install

1. Close the game.
2. Copy the `ForeverUI` folder into `Interface\AddOns\` of the game folder, so that `Interface\AddOns\ForeverUI\ForeverUI.toc` exists.
3. Start the game, tick **ForeverUI** in the AddOns list.

Turn off other addons that replace the same things (pfUI, Bartender, bag or unit frame addons).

`/fui` opens the layout editor (also in the game menu, *Customize UI*): move and resize the elements.
The first time, the size of the whole interface is lowered to suit a large screen (it sets the client's own *UI Scale* option).
Change it with `/fui scale 64` to `/fui scale 100`, or in the layout editor.
Cooldowns show the time left; `/fui cooldowns` turns that off and on.
To uninstall, delete the folder. Settings are in `WTF\Account\<account>\SavedVariables\ForeverUI.lua`.

## Ported

Player, target, party, pet and raid frames, cast bars, action bars, experience bar, minimap, buffs, tooltips, quest tracker,
bags, bank, character sheet, pet, reputation, skills, honor, spellbook, talents, quest log, world map, friends, who, guild, raid,
professions, auction house, mail, merchant, trainer, trade, loot, inspect, flight map, stable, dressing room, tabard,
gossip and quest dialogs, battleground score, macros, key bindings, game menu, menus and confirmation boxes.

## Not ported

- Login, character selection and creation screens: these are not addon code.
- Things 1.12 does not have: achievements, statistics, dungeon finder, vehicles, runes, glyphs, barber, sockets,
  mount and currency tabs, equipment sets, titles, focus.
- Left with the client's look: chat windows (only moved above the bars), options, enchanting window, guild bank, Turtle's own windows.
- Texts new to this interface exist in English, French, German, Spanish and Russian.
- The professions overview and the grouping of spells into menus go by English spell names
  (the professions follow the client's language if SuperWoW is installed).
- Raid frames have no ready check marks, and fade beyond about 28 yards, the distance 1.12 can measure.

## ShaguTweaks inside

The addon contains ShaguTweaks (ClassicAPI edition 3.13.3, in the folder `ShaguTweaks` with its licenses and credits). It
runs the bars, unit frames, minimap, cast bars and buffs, with all its options; ForeverUI gives them the art of WoW Forever
and adds its windows. It needs ClassicAPI 1.25.3 or later: without it, ForeverUI's own bars and frames are used.

- Every option is in *Esc > ForeverUI Settings* (`/st` opens it too). *Apply and Reload* starts the changes.
- Page *Forever Look*: the art of each element, on or off, and the layout: *Standard*, or *WoW Forever* for ForeverUI's own
  bars, frames and minimap (also `/fui shagutweaks`).
- The separate ShaguTweaks addon is not needed any more. To keep its settings, leave it enabled for the first login with each
  character: ForeverUI takes them over and offers to turn it off.
- Two textures of ShaguTweaks that belong to another addon (all rights reserved) are left out; one is redrawn.

## Settings

*Esc > ForeverUI Settings*, or `/fui settings`: interface size, action bars, size of each element, unit frames, minimap,
names, chat, combat text, camera and mouse, addons. The game's own options are the ones of its Options window (same
values); video and sound stay there. The search box finds an option by name. Everything applies at once.

## With other addons

All optional; nothing of theirs is included here. Each goes in its own folder in `Interface\AddOns`.
*Settings > AddOns* shows which ones are on, turns them on or off and opens their settings.

- **ClassicAPI** (a DLL): time left on the target's and party's buffs and debuffs, cast bars of other units.
- **SuperWoW** (a DLL): the target's cast bar when ClassicAPI is absent.
- **BetterCharacterStats**: its statistics and menus fill the character sheet, three groups at once.
- **Questline**: its quest tracker takes the place of this one.
- **EqMaps**: keeps its own minimap if its minimap option is on.
- **ShaguDPS**: its window takes these colors.

If Turtle's *Compact Group Frame* option is on, turn it off, or two sets of raid frames show.

## Rebuild

`python3 tools/build.py` writes `ForeverUI/` from `../data/addon/ForeverUI`, the changes in `patches/`, the files in `src/` and
ShaguTweaks in `shagutweaks/`;
add `--art` to convert the images too.
