# ForeverUI for WoW 1.12 (Turtle WoW 1.18.1)

A port of the [mod-forever-ui](https://github.com/Adrestie/mod-forever-ui) addon, written for 3.3.5a, to the 1.12 client.
Same licence as the original: GPL version 2.

Each version is tested in a simulator (Turtle's own interface files running in Lua 5.0 against an imitation of the game); the real client is covered by players' reports only.

## Install

1. Close the game.
2. Delete an older `ForeverUI` folder first (pictures that are no longer used would stay). Copy the `ForeverUI` folder into `Interface\AddOns\` of the game folder, so that `Interface\AddOns\ForeverUI\ForeverUI.toc` exists.
3. Start the game, tick **ForeverUI** in the AddOns list.

Turn off other addons that replace the same things (pfUI, Bartender, bag or unit frame addons).
After an update, close the game completely before starting it again: it finds new image files only then.

*Esc > ForeverUI Settings*, `/fui` or `/st` opens the settings. **Hold Ctrl + Shift + Alt to move anything on screen.**
*Interface Size* 100 % suits every screen, whatever the client's own *UI Scale* says; 50 to 200 % can be chosen, and what was moved keeps its place.
Change it in the settings, or with `/fui scale 50` to `/fui scale 200`.
With an addon manager (Wuddle, GitAddonsManager): add `https://github.com/rotaruandrei93/ForeverUI-Turtle`. It finds one addon, `ForeverUI`.

To uninstall, delete the folder. Settings are in `WTF\Account\<account>\SavedVariables\ForeverUI.lua` and, for each character,
in its own `SavedVariables\ForeverUI.lua`.

## Moving things

Hold Ctrl + Shift + Alt: every element shows its outline and name.

- Drag: move. Elements catch on their neighbours and on the middle of the screen (can be turned off).
- Mouse wheel: size, for the elements that have one. Drag the corner of those that show a grip.
- Right-click: back to its own place.
- `/fui list` names the elements, `/fui reset <element>` puts one back, `/fui reset` all of them.
- `/fui tooltip`, typed with the mouse on an item, names the addon frames whose texts lie on its tooltip.

Places saved with the layout editor of older versions or with ShaguTweaks are kept.

## Ported

Player, target, party, pet and raid frames, cast bars, action bars, experience bar, minimap, buffs, tooltips, quest tracker,
bags, bank, character sheet, pet, reputation, skills, honor, spellbook, talents, quest log, world map, friends, who, guild, raid,
professions, auction house, mail, merchant, trainer, trade, loot, inspect, flight map, stable, dressing room, tabard,
gossip and quest dialogs, battleground score, macros, key bindings, game menu, menus and confirmation boxes.

## Not ported

- Login, character selection and creation screens: these are not addon code.
- Things 1.12 does not have: achievements, statistics, dungeon finder, vehicles, runes, glyphs, barber, sockets,
  mount and currency tabs, equipment sets, titles.
- Texts new to this interface exist in English, French, German, Spanish and Russian.
- The professions overview and the grouping of spells into menus go by English spell names
  (the professions follow the client's language if SuperWoW is installed).
- Raid frames have no ready check marks, and fade beyond about 28 yards, the distance 1.12 can measure.

## Settings

One window. *Start* leads straight to what most players change. The other pages are sorted by what you see on screen, rarely used options are folded under
*more settings*, and the search box also finds everyday words such as "hp" or "gryphon".
Most options apply at once; those that need a reload turn orange and wait for *Apply and Reload*. *Reset This Page* puts a page back.
*Move the Interface* shows the outlines without holding keys; *Done*, Esc or a fight ends it.
Sound and video stay in the game's own options.

- All action buttons, on every bar, are 36 pixels wide and 6 apart.
- *Action Bars > Eagles and Vultures*: the statues at both ends of the main bar, by faction, always the same, or hidden.
- The player's frame glows while resting or fighting; combo points sit around the target's portrait.
- *Names > Forever Nameplates*, *General > Level-Up Banner*, *General > Dragons in the Game Menu* and *Loot & Items > New Item
  Glow* can be turned off.
- *Layout > Layouts*: keep the places and sizes of everything under a name for all characters, or give them away as a text.
- `/kb` puts keys on the buttons under the mouse, `/addons` opens the addon manager (also in the Esc menu), `/tt` whispers to the target.
- On from the start: day and night dial, PvP badge, animated bars, cast bar colors with latency, target mark and cast bar on
  nameplates, red for unusable items, who of your characters has an item, quest titles by difficulty.
- Off until chosen: frames without portrait, party buffs, global cooldown bar, low health warning, rounded square minimap, speed,
  cast on key press, bars that fade, cheapest items in full bags, automatic repair, joining friends or guild mates.
- *Nameplates*: size, texts, names only for friends, own debuffs, power bars, totem and quest icons (most of it needs ClassicAPI).
- *Windows*: every window is dragged by its title and returns to its place once closed; turned off, it stays where it was dragged.
- *Look & Theme > Dark Mode*: windows, bars and frames in dark grey or any color, at once and without a reload. Micro buttons and the windows of the addons with our look follow.
- *General > Setup Window* or `/fui setup`: bars, colors, frames, bags and size on one page. It opens by itself at the very first login.
- *Nameplates*: colors by threat for damage or tank, threat in percent on the target (needs TWThreat or ShaguDPS), combo points,
  lists of debuffs to show, hide or highlight.
- *Bags*: headings that fold up instead of tabs, a filter by quality (both in one window), slots the sorting leaves alone (Ctrl + Alt +
  click), sorting to the other end. The search in the key bindings window also finds keys ("shift-f").
- *Minimap > Decoration*: turning rings, size of the player's arrow. *Panels > Character*: average item level and repair cost.
- *Auras > Player*: buffs that end soonest first, a most of rows, more room between rows.
- *Bags > One Window*: all bags in one window, with tabs. Bags are moved by dragging their frame. *Panels > World Map > Map Pins*: flight points, inns, dungeons, raids and
  graveyards of the old zones (Turtle's own zones have none). *Profiles*: all settings under a name, for all characters.
- The swing bars understand [SP_SwingTimer](https://github.com/MarcelineVQ/SP_SwingTimer) macros without that addon: `st_timer`, `st_timerMax`, `st_timerOff`, `st_timerRange`, `SP_ST_InRange()` and `/st`.
- Your characters: `/alts`, the button on the bags and the bank, or a click on their money line shows the gold, worn items, bags and bank of every character, with a search over all. Each is listed once you have played it; its bank once you have opened it.
- Click casting: `/clicks`, or the mouse button in the spellbook's title bar, gives each mouse button a spell, macro or action on party, raid, player and target frames. With SuperWoW your target never changes; without it, it changes for a moment.
- With [SuperCleveRoidMacros](https://github.com/brues-code/SuperCleveRoidMacros), extra bars run and show its macros, and raid frames count as `[@mouseover]`.
- AtlasLoot, Outfitter, TurtleMail, Postal, TrinketMenu, LazyPig and other addons with the client's dialog frame get the Forever look (AddOns & System).
- *Swing Timer*, *Wand Timer*, *Personal Resource Display* and *Square Minimap* are off until you turn them on.

**Themes**: General, at the bottom. *Wildwood* (twisted roots, leaves, blossoms, a root that
curls up at each end of the bar) and *Crypt* (worn iron, leather straps, spikes, chains, notched blades and a skull) grow over the action bars, unit frames, minimap, cast bars, windows, bags,
buttons, tabs, dropdowns, checkboxes, sliders, scroll bars, tooltips, nameplates, the
chat, the quest tracker, the raid frames, the buffs, the swing timer, the cast bars,
the speech bubbles and the compact frames. Elite and rare targets have a dragon of the theme, the buttons at the
minimap a ring of it. The world map, the loot and roll windows and the faces of the menu's buttons follow it too, and so do the game menu with its dragons, questions, the stack splitter,
the group finder's popups and the small side windows. Inside the character window, the spellbook and the talents the slots, headings, bars, spells and
talents have the theme's frames, and so do the quest log, the professions, the friends and the guild, the merchant, the trainer, the mail,
the bags, the bank, the trade window, the auction house, honor, the inspected player, the flight map,
the stable, the tabards, the dressing room, macros, key bindings, the group finder,
the guild bank, help, the game's options, the arena and battleground windows, the transmogrifier,
enchanting, Turtle's shop and barber, the token merchants and the small windows of the client.
*Where the Theme Is Shown*, below it, has a checkmark for each of 18 parts of the interface; a part without it keeps the look of
WoW Forever. The art is made for this addon, by `tools/theme_art.py`.

## ShaguTweaks inside

The addon contains ShaguTweaks (ClassicAPI edition 3.13.3, in the folder `ShaguTweaks` with its licenses and credits),
**modified**: its settings window, its ways of moving frames and its gryphons are gone, ForeverUI does all three. It needs
ClassicAPI 1.25.3 or later; without it, its options are not there and the client's bars and frames only take the Forever art.

- The separate ShaguTweaks addon is not needed any more. To keep its settings, leave it enabled for the first login with each
  character: ForeverUI takes them over and offers to turn it off.
- Two textures of ShaguTweaks that belong to another addon (all rights reserved) are left out; one is redrawn.

## Credits

- [mod-forever-ui](https://github.com/Adrestie/mod-forever-ui), the original (GPL 2).
- [ShaguTweaks](https://github.com/shagu/ShaguTweaks) by Shagu and its ClassicAPI edition by Dusk (MIT).
- [DragonUI](https://github.com/NeticSoul/DragonUI) by NeticSoul and contributors, and
  [EvilTactician's edition](https://github.com/EvilTactician/wow-addon-DragonUI) (MIT): art pieces for the nameplates, the
  level-up banner, the swing timers, the personal resource bars, the square minimap, new items, the game menu's dragons and the
  battleground and dungeon buttons, the day and night dial, the PvP badges, the cast bars, the frames without portrait and the
  target mark; layout, timings and ideas of these, of the combo points and of what came with 3.2. Licence in `LICENSE-DragonUI.txt`.
- Interface artwork is (c) Blizzard Entertainment.

## With other addons

All optional; nothing of theirs is included here. Each goes in its own folder in `Interface\AddOns`.
*Settings > AddOns & System* shows which ones are on, turns them on or off and opens their settings.

- **ClassicAPI** (a DLL): time left on the target's and party's buffs and debuffs, cast bars of other units.
- **SuperWoW** (a DLL): the target's cast bar when ClassicAPI is absent.
- **BetterCharacterStats**: its statistics and menus fill the character sheet, three groups at once.
- **Questline**: its quest tracker takes the place of this one.
- **BoW-EPGP** and other addons with the Tablet library: their tooltips have the frame of the others.
- **ShaguDPS**: its window takes these colors, its settings have the frame, boxes and sliders of ours.

If Turtle's *Compact Group Frame* option is on, turn it off, or two sets of raid frames show.

## Rebuild

`python3 tools/build.py` writes `ForeverUI/` from `../data/addon/ForeverUI`, the changes in `patches/`, the files in `src/` and
ShaguTweaks in `shagutweaks/` (in the addon: the folder `Tweaks`). `FOLDERS` in `tools/patches.py` says which folder each file goes to;
add `--art` to convert the images too.
