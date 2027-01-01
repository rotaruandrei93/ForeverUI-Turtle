"""What the 1.12 build takes from the 3.3.5 addon, and the text edits it needs."""

TOC = """## Interface: 11200
## Title: ForeverUI
## Notes: One modern interface with all of ShaguTweaks' options, for 1.12 (Turtle WoW). /fui: settings, Ctrl+Shift+Alt: move
## Version: 3.9-turtle.102
## OptionalDeps: !!!ClassicAPI, BetterCharacterStats, Questline, ShaguDPS, ShaguTweaks
## SavedVariables: ForeverUIDB, ShaguTweaks_player_cache, ShaguTweaks_social_cache
## SavedVariablesPerCharacter: ShaguTweaks_config, ShaguTweaks_cache

"""

# hand-written for 1.12: not run through the converter
RAW = {"Start.lua", "Compat.lua"}

ORDER = """Start.lua Compat.lua
UIAtlas.lua UIAtlas_01_character_select.lua UIAtlas_02_character_create.lua UIAtlas_03_action_bar.lua UIAtlas_04_unit_frames.lua
UIAtlas_05_character_sheet.lua UIAtlas_06_extras.lua UIAtlas_07_cutouts.lua
Texts.lua Texts_enUS.lua Texts_frFR.lua Texts_deDE.lua Texts_esES.lua Texts_ruRU.lua
Migrate.lua AtlasUtil.lua Panes.lua ScrollBar.lua Motion.lua MoverTexts.lua Layout.lua Scale.lua Integrations.lua Bars.lua Skin.lua ThemeWindows.lua ThemeHud.lua ThemePopups.lua Eagles.lua
Movables.lua Mover.lua Cooldowns.lua WindowStack.lua DropDown.lua
RaidFrame.lua TabMacros.lua TabardColors.lua
SpellBook.lua SpellBookSearch.lua Bags.lua
CharacterFrame.lua ReputationTab.lua SkillsTab.lua PvPTab.lua HonorTab.lua PetTab.lua
Social.lua SocialWho.lua SocialRaid.lua TabardFrame.lua Chat.lua Tooltips.lua Templates.lua WorldMap.lua QuestLog.lua ObjectiveTracker.lua Talents.lua
GuildTabard.lua GuildFrame.lua GuildRoster.lua GuildInfo.lua GameMenu.lua Bindings.lua Macros.lua ColorPicker.lua 
DressUp.lua Inspect.lua Merchant.lua Trade.lua Mail.lua Bank.lua AuctionHouse.lua NpcDialog.lua Trainer.lua Taxi.lua Stable.lua
PvPScoreboard.lua Dialogs.lua TradeSkill.lua ProfessionsBook.lua Loot.lua OptionsTexts.lua ExtrasTexts.lua Tweaks.lua Kit.lua Effects.lua
Extras.lua MinimapExtras.lua UnitExtras.lua Compact.lua Modern.lua Casting.lua KeyBind.lua AddOnList.lua BagExtras.lua Services.lua Fading.lua Layouts.lua MicroMenu.lua
PanelTexts.lua Panel.lua More.lua MoreBars.lua MainBar.lua MorePlates.lua MoreFrames.lua RaidExtras.lua SwingExtras.lua Bubbles.lua ChatNames.lua MapPinsData.lua MapPins.lua BagSections.lua MoreBags.lua Homes.lua Skins.lua GameOptions.lua MailAddons.lua Profiles.lua SpellRanks.lua ClickCast.lua Alts.lua TalentBuilds.lua Rolls.lua Unlocks.lua Poisons.lua Mounts.lua AuraRows.lua BuffArrow.lua SortLocks.lua MinimapRings.lua BarRings.lua DarkMode.lua VaultTemplates.lua TipExtras.lua Themes.lua Welcome.lua MapBar.lua Recipes.lua OptionsPlan.lua Options.lua NewItems.lua Dragons.lua""".split()

# where each file goes in the addon; only the .toc and Bindings.xml have to be in its first folder
FOLDERS = {
    "Core": "Start Compat Migrate AtlasUtil Panes ScrollBar Motion Scale Integrations DropDown Templates Kit Extras Services Skin ThemeWindows ThemeHud ThemePopups Skins Effects"
            " WindowStack Homes Layout Layouts Movables Mover Profiles",
    "Atlas": "UIAtlas UIAtlas_01_character_select UIAtlas_02_character_create UIAtlas_03_action_bar UIAtlas_04_unit_frames"
             " UIAtlas_05_character_sheet UIAtlas_06_extras UIAtlas_07_cutouts",
    "Texts": "Texts Texts_enUS Texts_frFR Texts_deDE Texts_esES Texts_ruRU MoverTexts OptionsTexts ExtrasTexts PanelTexts",
    "Settings": "GameOptions Panel More OptionsPlan Options AddOnList KeyBind Tweaks Welcome",
    "HUD": "Bars Eagles Dragons Cooldowns MicroMenu Fading MoreBars MainBar TipExtras UnitExtras Modern MoreFrames MorePlates Compact Casting MinimapExtras Bubbles ChatNames BuffArrow MinimapRings BarRings DarkMode Themes"
           " ObjectiveTracker Tooltips Chat NewItems RaidFrame RaidExtras ClickCast SwingExtras Rolls Unlocks Poisons AuraRows",
    "Windows": "Bags Alts BagExtras MoreBags Bank CharacterFrame ReputationTab SkillsTab PvPTab HonorTab PetTab Inspect DressUp SpellBook SpellBookSearch"
               " Talents Social SocialWho SocialRaid GuildFrame GuildRoster GuildInfo TabardFrame TabardColors GuildTabard GameMenu Bindings Macros"
               " TabMacros ColorPicker Merchant Trade Mail MailAddons AuctionHouse NpcDialog Trainer Taxi Stable PvPScoreboard Dialogs TradeSkill"
               " ProfessionsBook Loot WorldMap MapPins MapPinsData QuestLog SpellRanks TalentBuilds Mounts MapBar Recipes SortLocks VaultTemplates BagSections",
}
FOLDER = {n + ".lua": d for d, names in FOLDERS.items() for n in names.split()}

# too many upvalues for Lua 5.0
INLINE = {"PvPTab.lua"}

import os, re
_DIR = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "patches")
# patches/<file>: blocks "<<<<", old lines, "====", new lines, ">>>>"; the old text must occur exactly once
PATCHES = {n: re.findall(r"^<<<<\n(.*?)^====\n(.*?)^>>>>$", open(os.path.join(_DIR, n), encoding="utf-8").read(), re.S | re.M)
           for n in os.listdir(_DIR)}
