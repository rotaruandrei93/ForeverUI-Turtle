ForeverUI_File(function() setfenv(1, ForeverUI_Env)
-- Other addons and client extensions ForeverUI works with, when the player has them. None is
-- needed. ClassicAPI and SuperWoW are used in Compat.lua (cast bars, auras), BetterCharacterStats
-- also in CharacterFrame.lua. This file must load before the windows.

local ForeverUI = ForeverUI or {}
_G.ForeverUI = ForeverUI

local L = ForeverUI.L
local I = {}
ForeverUI.Integrations = I

-- ------------------------------------------------------------- ShaguTweaks, the base
-- ShaguTweaks is part of this addon (folder ShaguTweaks, src/Start.lua). It works on the client's
-- own bars, unit frames, minimap, cast bars and buffs with all its options, and Skin.lua gives them
-- the Forever art. The files of ForeverUI that would replace them stop at their first line.
-- Which of the two, and the art of each element: page "Forever Look" of the settings.
local LOOK = "foreverLayout"
local ELEMENTS = {
	{ id = "bars", title = "Forever Action Bars", text = "Forever art on the action bars, gryphons, menu buttons, bag slots and experience bar. The Gryphons option still applies." },
	{ id = "units", title = "Forever Unit Frames", text = "Forever art on the player, target, focus, pet and party frames. Health and power colors stay those of your options." },
	{ id = "minimap", title = "Forever Minimap", text = "Forever art around the minimap and its buttons." },
	{ id = "castbar", title = "Forever Cast Bars", text = "Forever art on the cast bars." },
	{ id = "bags", title = "Forever Bags", text = "ForeverUI's bag windows, with search and sorting, in place of the client's." },
}

local function tweaks()
	local st = _G["ShaguTweaks"]
	if type(st) ~= "table" or type(st.mods) ~= "table" or type(st.register) ~= "function" then return nil end
	if st.API and st.API.IsSupportedRuntime and not st.API.IsSupportedRuntime() then return nil end
	return st
end

local function tweakConfig()
	local saved = _G["ShaguTweaks_config"]
	return type(saved) == "table" and saved or nil
end

I.base = tweaks() ~= nil and (tweakConfig() or {})[LOOK] ~= "forever"

-- one of ELEMENTS, wanted or not; on until switched off
function I.Element(id)
	if not I.base then return false end
	for _, e in ipairs(ELEMENTS) do
		if e.id == id then return (tweakConfig() or {})[e.title] ~= 0 end
	end
	return false
end

-- first line of the files listed in tools/patches.py (ASIDE)
function ForeverUI.Aside(part)
	if part == "bags" then return I.base and not I.Element("bags") end
	return I.base
end

local function registerElements()
	local st = tweaks()
	if not st then return end
	local none = function() end
	-- the category is set after: register adds the name of a provider to it, or not
	local function register(mod) st:register(mod).category = "ForeverUI" end
	register({ title = "Bars, Frames and Minimap", section = "Layout",
		description = "Standard: the places you know, in the art chosen below; every option of these pages works on them. "
			.. "WoW Forever: its own bars, frames and minimap, moved with Customize UI; the options that cannot work on them turn gray, but are kept.",
		expansions = { vanilla = true }, enabled = true, key = LOOK, default = "shagu",
		values = { "shagu", "forever" }, labels = { "Standard", "WoW Forever" }, enable = none })
	for _, e in ipairs(ELEMENTS) do
		register({ title = e.title, description = e.text, section = "Look",
			expansions = { vanilla = true }, enabled = true, enable = none,
			unavailable = function(config)
				return config and config[LOOK] == "forever" and "The WoW Forever layout is chosen above." or nil
			end })
	end
end
registerElements()

-- ----------------------------------------------------------- BetterCharacterStats
-- Its categories in the statistics page: camelot's three groups with a menu each.
function I.Stats()
	local bcs = _G["BCS"]
	return type(bcs) == "table" and bcs.UpdatePaperdollStats and bcs.L and bcs.PLAYERSTAT_DROPDOWN_OPTIONS
		and _G["BCSFrame"] and _G["PlayerStatFrameLeft1"] and bcs or nil
end

function I.StatCategories()
	local bcs = I.Stats()
	if not bcs then
		return nil
	end
	local list = {}
	for _, key in ipairs(bcs.PLAYERSTAT_DROPDOWN_OPTIONS) do
		if not (key == "PLAYERSTAT_RANGED_COMBAT" and UnitHasRelicSlot and UnitHasRelicSlot("player")) then
			list[_len(list) + 1] = key
		end
		-- the names the menus read; 1.12 has none of its own
		if not _G[key] then
			_G[key] = bcs.L[key]
		end
	end
	return list
end

-- left or right menu -> its category
function I.StatCategory(side)
	local bcs = I.Stats()
	local saved = _G["BCSConfig"]
	return type(saved) == "table" and saved["Dropdown" .. side]
		or bcs and bcs.PLAYERSTAT_DROPDOWN_OPTIONS[side == "Left" and 1 or 2]
end

-- Its rows and menus move into the client's statistics frame, which the page shows and hides.
-- BCSFrame stays shown, empty: its events and its delayed refresh run on it.
function I.AdoptStats(parent)
	local own = _G["BCSFrame"]
	if own.foreverAdopted then
		return
	end
	own.foreverAdopted = true
	for _, child in ipairs({ parent:GetChildren() }) do
		child:Hide()
	end
	for _, region in ipairs({ _M.GetRegions(parent) }) do
		region:SetAlpha(0)
	end
	for _, region in ipairs({ _M.GetRegions(own) }) do
		region:SetAlpha(0)
	end
	own:EnableMouse(false)
	for _, side in ipairs({ "Left", "Right" }) do
		_G["PlayerStatFrame" .. side .. "DropDown"]:SetParent(parent)
		for i = 1, 6 do
			_G["PlayerStatFrame" .. side .. i]:SetParent(parent)
		end
	end
	parent:Show()
end

-- ------------------------------------------------------------------------- EqMaps
-- Its minimap has its own shape, buttons and place: ours would fight it for the same frames.
function I.OtherMinimap()
	if not IsAddOnLoaded("EqMaps") or not _G["OpenMapOctoFrame"] then
		return false
	end
	local options = _G["OpenMapOctoOptions"]
	return not (type(options) == "table" and options.minimap == false)
end

-- ---------------------------------------------------------------------- Questline
-- true while its quest list is on screen in place of ours
function I.OtherTracker()
	local settings = _G["QuestlineSettings"]
	return _G["QuestlineTracker"] ~= nil and type(settings) == "table" and settings.tracker and true or false
end

local function hookQuestline()
	local tracker, q = _G["QuestlineTracker"], _G["Questline"]
	if not tracker or tracker.foreverHooked then
		return
	end
	tracker.foreverHooked = true
	local place = function()
		-- until the player drags it, where ours was
		local settings = _G["QuestlineSettings"]
		if type(settings) == "table" and not settings.trackerPosition then
			tracker:ClearAllPoints()
			tracker:SetPoint("TOPRIGHT", ForeverUI.ObjectiveTracker.frame, "TOPRIGHT", 0, 0)
		end
	end
	if type(q) == "table" and q.PositionTrackers then
		hooksecurefunc(q, "PositionTrackers", place)
	end
	if type(q) == "table" and q.RefreshTrackers then
		hooksecurefunc(q, "RefreshTrackers", function()
			local other = I.OtherTracker()
			if other ~= tracker.foreverWas then
				tracker.foreverWas = other
				ForeverUI.ObjectiveTracker.Update()
			end
		end)
	end
	place()
	ForeverUI.ObjectiveTracker.Update()
end

-- -------------------------------------------------------------------- ShaguTweaks
-- With ForeverUI's own layout, its modules that move, resize or repaint what ForeverUI has replaced
-- are skipped. The player's settings in ShaguTweaks are not touched.
local TWEAKS = {
	"Floating Actionbar", "Center Vertical Actionbar", "Reduced Action Bar Size", "Show Bags", "Show Micro Buttons",
	"Gryphons", "XP Bar Text",
	"Minimap Square", "Minimap Clean", "Minimap Tweaks", "Minimap Clock", "Minimap Scale", "Minimap Framerate & Latency",
	"Minimap Darker Backdrops", "Minimap Silver Border", "Hide Tracking Icon", "Addon Button Panel", "Farm Mode",
	"World Map Window", "World Map Clean", "World Map Coordinates", "World Map Tweaks",
	"Player Auras", "Target Auras", "Improved Castbar", "Enemy Castbars", "Movable Interface",
	"Efficient Target of Target", "Unit Frame Class Colors", "Unit Frame Portrait Style", "Unit Frame Big Health",
	"Real Health Numbers", "Unit Frame White Numbers", "Unit Frame Energy & Mana Tick",
	"Dark", "Bronze", "UI Border", "Item Rarity Borders", "Item Rarity Glows", "Improved Roll Frames",
}
local function nothing() end

-- one of them, while ForeverUI's own layout is in use
local quiet
function I.Quiet(title)
	if I.base then return false end
	if not quiet then
		quiet = {}
		local st = _G["ShaguTweaks"]
		for _, name in ipairs(TWEAKS) do quiet[st and st.T and st.T[name] or name] = true end
	end
	return quiet[title] or false
end

local function tweak(title)
	local st = _G["ShaguTweaks"]
	return st.mods[st.T and st.T[title] or title]
end

local function quietTweaks()
	local st = _G["ShaguTweaks"]
	if type(st) ~= "table" or type(st.mods) ~= "table" or st.foreverQuiet
			or I.base then
		return
	end
	st.foreverQuiet = true
	for _, title in ipairs(TWEAKS) do
		local mod = tweak(title)
		if mod and mod.enable then
			mod.enable = nothing
		end
	end
	-- the cast bar has its place in /fui
	st.EnableCastBarMover = nil
end

-- Its cooldown numbers are on: ours are not needed
function I.OtherCooldowns()
	local st, saved = _G["ShaguTweaks"], _G["ShaguTweaks_config"]
	if type(st) ~= "table" or type(st.mods) ~= "table" or type(saved) ~= "table" then
		return false
	end
	if st.API and st.API.IsSupportedRuntime and not st.API.IsSupportedRuntime() then
		return false
	end
	return tweak("Cooldown Numbers") ~= nil and saved[st.T["Cooldown Numbers"]] == 1
end

function I.ToggleTweaks()
	if type(_G["ShaguTweaks"]) ~= "table" then
		ForeverUI.Layout.Say(L.TWEAKS_ABSENT)
		return
	end
	local saved = tweakConfig()
	if not saved then return end
	local forever = saved[LOOK] ~= "forever"
	saved[LOOK] = forever and "forever" or "shagu"
	ForeverUI.Layout.Say(forever and L.TWEAKS_SKIPPED or L.TWEAKS_KEPT)
end

-- ----------------------------------------------------------------------- ShaguDPS
-- Its "classic" theme in our colors: header band, dark panel, gold rule.
local METER = { back = { 0.03, 0.03, 0.03 }, border = { 0.62, 0.52, 0.32 }, rule = { 0.75, 0.61, 0.25, 0.8 } }

local function dressMeter()
	local meter = _G["ShaguDPS"]
	local skin = type(meter) == "table" and meter.skin
	if not skin or meter.foreverDressed or not (skin.colors and skin.MeterPalette) then
		return
	end
	meter.foreverDressed = true
	skin.colors.bg, skin.colors.border, skin.colors.rule = METER.back, METER.border, METER.rule
	hooksecurefunc(skin, "MeterPalette", function(window)
		if not window.titleRule or not window.title then
			return
		end
		if window.titleStone then
			window.titleStone:Hide()
		end
		local band = window.foreverBand
		if not band then
			band = _M.CreateTexture(window, nil, "ARTWORK")
			ForeverUI.SetAtlas(band, "ui-questtracker-primary-objective-header", true)
			band:SetAllPoints(window.title)
			window.foreverBand = band
		end
		if meter.config and meter.config.backdrop == 1 then band:Show() else band:Hide() end
	end)
	if meter.window and meter.window.Refresh then
		for i = 1, 10 do
			local window = meter.window[i]
			if window then
				skin.MeterPalette(window)
			end
		end
		meter.window.Refresh(true)
	end
end

quietTweaks()
local watcher = CreateFrame("Frame")
_M.RegisterEvent(watcher, "ADDON_LOADED")
_M.RegisterEvent(watcher, "PLAYER_LOGIN")
_M.RegisterEvent(watcher, "PLAYER_ENTERING_WORLD")
_M.SetScript(watcher, "OnEvent", function(self, event)
	if event == "ADDON_LOADED" then
		quietTweaks()
		return
	end
	hookQuestline()
	if event == "PLAYER_ENTERING_WORLD" then
		dressMeter()
	end
end)
end)
