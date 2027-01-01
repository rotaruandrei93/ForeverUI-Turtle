<p align="center"><img src="docs/showcase/banner.jpg" alt="ForeverUI: the modern interface for Turtle WoW" width="100%"></p>

<h3 align="center">Your favourite vanilla world. A brand-new interface.</h3>

<p align="center">
<b>One addon. The whole interface. Three looks.</b><br>
Made for <b>Turtle WoW 1.18.1</b> (the 1.12 client). Free and open source.
</p>

<p align="center">
<a href="#install"><b>⬇ Install</b></a> &nbsp;•&nbsp;
<a href="#wildwood">🌿 Wildwood</a> &nbsp;•&nbsp;
<a href="#crypt">💀 Crypt</a> &nbsp;•&nbsp;
<a href="#what-you-get">✨ Features</a> &nbsp;•&nbsp;
<a href="turtle/README.md">📖 Manual</a>
</p>

---

ForeverUI replaces the 2004 interface with the modern look of **WoW Forever**: action bars, unit frames, minimap, bags, talents, quest log, professions, auction house, map and more, all in one style.

Then choose a **theme**, and everything on screen changes with it.

![The main bar in all three looks](docs/showcase/looks-bars.jpg)

![Unit frames and minimap in all three looks](docs/showcase/looks-frames.jpg)

## Wildwood

**The forest takes your interface back.** Twisted roots curl up at both ends of the bar, vines climb around the buttons, and leaves and blossoms grow on the windows. Growth is scattered by each window's size, so they don't all look the same.

*For druids, hunters, and anyone who would rather live in Ashenvale.*

![Wildwood](docs/showcase/wildwood.jpg)

![Wildwood: talents and bags](docs/showcase/wildwood-talents.jpg)

## Crypt

**Dark. Worn. Built for war.** Scratched iron, leather straps, chains and spikes, with a skull and a fan of notched blades guarding each end of the bar.

*For warriors, warlocks, and everyone who feels at home in the Scholomance.*

![Crypt](docs/showcase/crypt.jpg)

![Crypt: quest log and bags](docs/showcase/crypt-quests.jpg)

## Forever

**Prefer it classic-modern?** Leave the themes off and get the clean WoW Forever look, with eagles or vultures at the bar, by faction. Add **Dark Mode** in grey or any color you like.

![Forever](docs/showcase/forever.jpg)

Or mix them: 18 checkmarks decide which parts of the interface wear the theme.

## What you get

| | |
|---|---|
| 🎨 **One style everywhere** | From the action bars down to the mailbox, the flight map and the guild bank. |
| 🖱️ **Move anything** | Hold **Ctrl + Shift + Alt** and drag. Mouse wheel to resize, right-click to put it back. |
| 🎒 **All bags in one window** | With search, sorting, tabs or headings, and a filter by quality. |
| 👥 **All your characters** | Their gold, gear, bags and bank in one window, with a search over all of them. |
| ⚔️ **Made for fighting** | Swing timer, nameplates with cast bars, combo points, cooldown numbers, raid frames, click casting for healers. |
| 🌳 **Modern talents** | All three trees side by side. Plan, save and share your builds. |
| 🗺️ **A better map** | Pins for flight points, inns, dungeons, raids and graveyards of the old zones. |
| ⚙️ **More than 200 options** | In one searchable window that starts with what you want to do. Most apply at once, without a reload. |
| 💾 **Layouts and profiles** | Use one setup on all your characters, or give it to a friend as text. |
| 🧩 **Plays well with others** | AtlasLoot, Outfitter, TurtleMail, Postal, TrinketMenu, LazyPig and others get the same look. |
| 🔧 **ShaguTweaks inside** | Its features are built in, so the separate addon is no longer needed. |
| 🌍 **Five languages** | English, German, French, Spanish and Russian. |

Some features need the free [ClassicAPI](turtle/README.md#with-other-addons) DLL, for example those from ShaguTweaks. The addon also runs without it.

![Settings](docs/showcase/settings.jpg)

## Install

**With an addon manager (easiest)**

In Wuddle or GitAddonsManager, add this address:

```
https://github.com/rotaruandrei93/ForeverUI-Turtle
```

**By hand**

1. Close the game.
2. [Download the ZIP](https://github.com/rotaruandrei93/ForeverUI-Turtle/archive/refs/heads/main.zip) and unpack it. It is large, because it also holds the sources.
3. Copy the folder `turtle/ForeverUI` into `Interface\AddOns\`, so that `Interface\AddOns\ForeverUI\ForeverUI.toc` exists.
4. Start the game and tick **ForeverUI** in the AddOns list.

Turn off addons that do the same job first (pfUI, Bartender, other bag or unit frame addons).

**First steps in the game**

| | |
|---|---|
| Choose a theme | `/fui` → *General*, at the bottom |
| Quick setup | `/fui setup` |
| Move things | hold **Ctrl + Shift + Alt** |
| Bind keys | `/kb` |

**Updating:** close the game completely first. It finds new pictures only after a restart.

Everything else is in the [manual](turtle/README.md).

## In the real game

Wildwood on a player's screen in Ironforge:

![Wildwood in the game](docs/showcase/in-game.jpg)

The other pictures on this page are **previews**: the interface in them is drawn from the addon's real files and art by a simulator, while the scenery, the portraits and the maps are computer-generated illustrations. Small details can look different in the game.

## Found a bug? Have an idea?

[Open an issue](https://github.com/rotaruandrei93/ForeverUI-Turtle/issues), best with a screenshot and the text of the error. **If you like the addon, give it a ⭐ so that other players find it.**

## Credits

ForeverUI for Turtle WoW is a port of [mod-forever-ui](https://github.com/Adrestie/mod-forever-ui) by Adrestie, under the same licence ([GPL version 2](LICENSE)). It includes a modified [ShaguTweaks](https://github.com/shagu/ShaguTweaks) by Shagu (ClassicAPI edition by Dusk) and art and ideas from [DragonUI](https://github.com/NeticSoul/DragonUI) by NeticSoul and contributors and from [EvilTactician's edition](https://github.com/EvilTactician/wow-addon-DragonUI) (all MIT). The full list is in the [manual](turtle/README.md#credits).

Everything outside of `turtle/` and `docs/showcase/` belongs to the original project: [its description](docs/mod-forever-ui.md).

*A fan project, not affiliated with Blizzard Entertainment or Turtle WoW. World of Warcraft and its artwork are (c) Blizzard Entertainment.*
