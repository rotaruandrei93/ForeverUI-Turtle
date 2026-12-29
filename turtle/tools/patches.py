"""What the 1.12 build takes from the 3.3.5 addon, and the text edits it needs."""

TOC = """## Interface: 11200
## Title: ForeverUI
## Notes: ShaguTweaks and the modern interface in one, for 1.12 (Turtle WoW). /fui settings
## Version: 2.0-turtle.1
## OptionalDeps: !!!ClassicAPI, BetterCharacterStats, EqMaps, Questline, ShaguDPS, ShaguTweaks
## SavedVariables: ForeverUIDB, ShaguTweaks_player_cache, ShaguTweaks_social_cache
## SavedVariablesPerCharacter: ShaguTweaks_config, ShaguTweaks_cache

"""

# with ShaguTweaks as the base (src/Integrations.lua) these stop at their first line: the client's own
# frames stay, ShaguTweaks works on them and Skin.lua gives them the art
ASIDE = {"hud": """PlayerFrame.lua PetFrame.lua TargetFrame.lua TargetFrameAuras.lua TargetCastBar.lua PartyFrame.lua CastBar.lua
ActionBar.lua MultiBars.lua StanceBar.lua PetBar.lua BottomBar.lua StatusBars.lua Minimap.lua Buffs.lua""".split(),
         "bags": ["Bags.lua"]}

# hand-written for 1.12: not run through the converter
RAW = {"Start.lua", "Compat.lua"}

ORDER = """Start.lua Compat.lua
UIAtlas.lua UIAtlas_01_character_select.lua UIAtlas_02_character_create.lua UIAtlas_03_action_bar.lua UIAtlas_04_unit_frames.lua
UIAtlas_05_character_sheet.lua UIAtlas_06_extras.lua UIAtlas_07_cutouts.lua
Texts.lua Texts_enUS.lua Texts_frFR.lua Texts_deDE.lua Texts_esES.lua Texts_ruRU.lua
AtlasUtil.lua Panes.lua ScrollBar.lua Layout.lua Scale.lua Integrations.lua Skin.lua Cooldowns.lua WindowStack.lua DropDown.lua
PlayerFrame.lua PetFrame.lua TargetFrame.lua TargetFrameAuras.lua TargetCastBar.lua PartyFrame.lua RaidFrame.lua CastBar.lua
ActionBar.lua MultiBars.lua TabMacros.lua StanceBar.lua PetBar.lua TabardColors.lua BottomBar.lua StatusBars.lua
Minimap.lua
SpellBook.lua SpellBookSearch.lua Bags.lua
CharacterFrame.lua ReputationTab.lua SkillsTab.lua PvPTab.lua PetTab.lua
Social.lua SocialWho.lua SocialRaid.lua TabardFrame.lua Chat.lua Buffs.lua Tooltips.lua Templates.lua WorldMap.lua QuestLog.lua ObjectiveTracker.lua Talents.lua
GuildFrame.lua GuildRoster.lua GuildInfo.lua GameMenu.lua CustomizeUI.lua Bindings.lua Macros.lua ColorPicker.lua 
DressUp.lua Inspect.lua Merchant.lua Trade.lua Mail.lua Bank.lua AuctionHouse.lua NpcDialog.lua Trainer.lua Taxi.lua Stable.lua
PvPScoreboard.lua Dialogs.lua TradeSkill.lua ProfessionsBook.lua Loot.lua OptionsTexts.lua Tweaks.lua Options.lua""".split()

# too many upvalues for Lua 5.0
INLINE = {"Minimap.lua", "PvPTab.lua"}

import os, re
_DIR = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "patches")
# patches/<file>: blocks "<<<<", old lines, "====", new lines, ">>>>"; the old text must occur exactly once
PATCHES = {n: re.findall(r"^<<<<\n(.*?)^====\n(.*?)^>>>>$", open(os.path.join(_DIR, n), encoding="utf-8").read(), re.S | re.M)
           for n in os.listdir(_DIR)}
