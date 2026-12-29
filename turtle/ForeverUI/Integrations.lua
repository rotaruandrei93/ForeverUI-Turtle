setfenv(1, ForeverUI_Env)
-- Other addons and client extensions ForeverUI works with, when the player has them. None is
-- needed. ClassicAPI and SuperWoW are used in Compat.lua (cast bars, auras), BetterCharacterStats
-- also in CharacterFrame.lua. This file must load before the windows.

local ForeverUI = ForeverUI or {}
_G.ForeverUI = ForeverUI

local L = ForeverUI.L
local I = {}
ForeverUI.Integrations = I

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
-- Its modules that move, resize or repaint what ForeverUI has replaced. They are skipped, the
-- player's settings in ShaguTweaks are not touched; /fui shagutweaks runs them again.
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

local function tweak(title)
	local st = _G["ShaguTweaks"]
	return st.mods[st.T and st.T[title] or title]
end

local function quietTweaks()
	local st = _G["ShaguTweaks"]
	if type(st) ~= "table" or type(st.mods) ~= "table" or st.foreverQuiet
			or (ForeverUIDB and ForeverUIDB.keepShaguTweaks) then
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
	ForeverUIDB = ForeverUIDB or {}
	ForeverUIDB.keepShaguTweaks = not ForeverUIDB.keepShaguTweaks or nil
	ForeverUI.Layout.Say(ForeverUIDB.keepShaguTweaks and L.TWEAKS_KEPT or L.TWEAKS_SKIPPED)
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
