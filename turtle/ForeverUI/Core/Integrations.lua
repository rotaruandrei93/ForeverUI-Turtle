ForeverUI_File(function() setfenv(1, ForeverUI_Env)
-- Other addons and client extensions ForeverUI works with, when the player has them. None is
-- needed. ClassicAPI and SuperWoW are used in Compat.lua (cast bars, auras), BetterCharacterStats
-- also in CharacterFrame.lua. This file must load before the windows.

local ForeverUI = ForeverUI or {}
_G.ForeverUI = ForeverUI

local I = {}
ForeverUI.Integrations = I

-- -------------------------------------------------------------------- ShaguTweaks
-- The modules in the folder ShaguTweaks (Start.lua), or the addon of that name when it is still
-- installed. nil when neither can run: it needs ClassicAPI.
function I.Tweaks()
	local st = _G["ShaguTweaks"]
	if type(st) ~= "table" or type(st.mods) ~= "table" or type(_G["ShaguTweaks_config"]) ~= "table" then return nil end
	if st.API and st.API.IsSupportedRuntime and not st.API.IsSupportedRuntime() then return nil end
	return st
end

-- Its cooldown numbers are on: ours are not needed
function I.OtherCooldowns()
	local st = I.Tweaks()
	if not st then return false end
	local title = st.T["Cooldown Numbers"]
	return st.mods[title] ~= nil and _G["ShaguTweaks_config"][title] == 1
end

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
		local menu = _G["PlayerStatFrame" .. side .. "DropDown"]
		menu:SetParent(parent)
		-- its own mouse area would lie over the button that opens it
		menu:EnableMouse(false)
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

-- ----------------------------------------------------------------------- ShaguDPS
-- Its "classic" theme in our colors: header band, dark panel, gold rule.
local METER = { back = { 0.03, 0.03, 0.03 }, border = { 0.62, 0.52, 0.32 }, rule = { 0.75, 0.61, 0.25, 0.8 } }

-- Its windows and buttons lie on the layer of the client's windows, with levels above theirs: one
-- layer down, a window opened over them covers them.
local function lower(frame)
	if frame.GetFrameStrata and frame:GetFrameStrata() == "MEDIUM" then frame:SetFrameStrata("LOW") end
	for _, child in ipairs({ frame:GetChildren() }) do lower(child) end
end

local function lowerMeter()
	local meter = _G["ShaguDPS"]
	if type(meter) ~= "table" or type(meter.window) ~= "table" then return end
	for i = 1, 10 do
		local window = meter.window[i]
		if type(window) == "table" and window.GetChildren then lower(window) end
	end
end

local function dressMeter()
	local meter = _G["ShaguDPS"]
	local skin = type(meter) == "table" and meter.skin
	if not skin or meter.foreverDressed or not (skin.colors and skin.MeterPalette) then
		return
	end
	meter.foreverDressed = true
	skin.colors.bg, skin.colors.border, skin.colors.rule = METER.back, METER.border, METER.rule
	hooksecurefunc(skin, "MeterPalette", function(window)
		lower(window)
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
_M.RegisterEvent(watcher, "PLAYER_LOGIN")
_M.RegisterEvent(watcher, "PLAYER_ENTERING_WORLD")
_M.SetScript(watcher, "OnEvent", function(self, event)
	hookQuestline()
	if event == "PLAYER_ENTERING_WORLD" then
		dressMeter()
		lowerMeter()
	end
end)
end)
