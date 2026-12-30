ForeverUI_File(function() setfenv(1, ForeverUI_Env)
-- The settings window: categories on the left, the options of one in the middle, a live picture of
-- them on the right (Preview.lua); the controls are in Kit.lua. ForeverUI's own options, those of its
-- modules (Tweaks.lua), those of the game that matter with it, and the addons it works with.
-- What can take effect at once does; what needs a reload waits in the footer.
-- Opened from the Esc menu, with /fui or /st.

local ForeverUI = ForeverUI or {}
_G.ForeverUI = ForeverUI

local Layout, Motion, K, S = ForeverUI.Layout, ForeverUI.Motion, ForeverUI.Kit, ForeverUI.Tweaks
local T = ForeverUI.OptionsTexts
local C = K.color

local O = {}
ForeverUI.Options = O

local N = {
	width = 1010, height = 640, edge = 16,
	top = 52, bottom = 40,            -- title and search; hint and footer
	list = 196, item = 25, group = 26,
	head = 58,                        -- icon, title and description of a page
	label = 16, name = 13, text = 11, line = 13, lines = 3,
}

local function db()
	ForeverUIDB = ForeverUIDB or {}
	return ForeverUIDB
end

-- ------------------------------------------------------------------- What an option does

-- One of ours, kept in ForeverUIDB as "hidden" so that nothing saved means shown
local function hiddenGet(key)
	return function() return not db()[key] end
end
local function hiddenSet(key, after)
	return function(on)
		db()[key] = not on or nil
		if after then after() end
	end
end

local function truthy(v)
	return v ~= nil and v ~= false and v ~= 0 and v ~= "0" and v ~= ""
end

-- The options of the client's own window: Turtle's GameOptions (FrameXML/Options/Options.lua)
-- describes each one: its variable or functions, limits, default, and what it depends on.
local byName
local function gameOption(name)
	if not byName then
		byName = {}
		for _, category in ipairs(_G["GameOptions"] or {}) do
			for _, option in ipairs(category.options or {}) do byName[option.name] = option end
		end
	end
	return byName[name]
end

local function read(option)
	if option.cvar then
		return GetCVar(option.cvar)
	elseif option.uvar then
		return _G[option.uvar]
	end
	return _G[option.getter]()
end

local function write(option, value)
	if option.cvar then
		-- the third argument tells the client's frames which option changed
		pcall(_G["SetCVar"], option.cvar, value, option.name)
	elseif option.uvar then
		_G[option.uvar] = value
	else
		_G[option.setter](tonumber(value))
	end
	if option.func and _G[option.func] then _G[option.func](value) end
	-- its own window reads the values again
	for _, category in ipairs(_G["GameOptions"]) do category.initialized = false end
end

-- { variable or "function()", value, value... }: usable while it has one of these values
local function usable(option)
	local need = option.dependency
	if not need then return true end
	local name, value = need[1], nil
	if string.find(name, "%(%)$") then
		value = _G[string.sub(name, 1, -3)]()
	else
		value = _G[name]
		if value == nil then value = GetCVar(name) end
	end
	for i = 2, 5 do
		if need[i] ~= nil and tostring(need[i]) == tostring(value) then return true end
	end
	return false
end

-- The client's own menus fill and answer themselves through its drop-downs: played on one that is
-- never seen, to know their lines and to choose one. Gives the lines and the value in place.
local stand
local INIT, OPEN = "UIDROPDOWNMENU_" .. "INIT_MENU", "UIDROPDOWNMENU_" .. "OPEN_MENU"
local function clientMenu(option, value)
	if not stand then
		stand = CreateFrame("Frame", "ForeverUIOptionsMenu", CreateFrame("Frame", nil, UIParent), "UIDropDownMenuTemplate")
		stand:GetParent():Hide()
	end
	stand:GetParent().option = option
	local add, select = _G["UIDropDownMenu_AddButton"], _G["UIDropDownMenu_SetSelectedValue"]
	local init, open, this = _G[INIT], _G[OPEN], _G["this"]
	local lines, now = {}, nil
	_G["UIDropDownMenu_AddButton"] = function(info)
		lines[_len(lines) + 1] = { text = info.text, value = info.value, func = info.func }
	end
	_G["UIDropDownMenu_SetSelectedValue"] = function(_, v) now = v end
	_G[INIT], _G[OPEN] = "ForeverUIOptionsMenu", "ForeverUIOptionsMenu"
	local ok, message = pcall(function()
		_G[option.identifier .. "Dropdown_Init"]()
		if value == nil then return end
		for _, line in ipairs(lines) do
			if line.value == value then
				_G["this"] = line
				line.func()
			end
		end
	end)
	_G["UIDropDownMenu_AddButton"], _G["UIDropDownMenu_SetSelectedValue"] = add, select
	_G[INIT], _G[OPEN], _G["this"] = init, open, this
	if not ok then geterrorhandler()(message) end
	return lines, now
end

local KINDS = { checkbutton = "check", slider = "slider", dropdown = "menu" }

local function client(name)
	local option = gameOption(name)
	local kind = option and KINDS[option.type]
	if not kind or not _G[name] then return nil end
	if not (option.cvar or option.uvar or (_G[option.getter or ""] and _G[option.setter or ""])) then return nil end
	local function default()
		if option.cvar then
			local ok, value = pcall(_G["GetCVarDefault"], option.cvar)
			return ok and value or nil
		end
		return option.defaultValue
	end
	local o = { kind = kind, label = _G[name], tip = option.desc, note = option.requirement, client = option,
		usable = function() return usable(option) end }
	if kind == "check" then
		o.get = function() return truthy(read(option)) ~= (option.inverted or false) end
		o.set = function(on)
			if option.inverted then on = not on end
			write(option, on and "1" or "0")
		end
		o.default = function()
			local v = default()
			if v == nil then return nil end
			return truthy(v) ~= (option.inverted or false)
		end
	elseif kind == "slider" then
		o.min, o.max, o.step = option.minval, option.maxval, option.step
		o.get = function() return tonumber(read(option)) or option.minval end
		o.set = function(v) write(option, v) end
		o.default = function() return tonumber(default()) end
	else
		if not _G[option.identifier .. "Dropdown_Init"] then return nil end
		o.fill = function() return clientMenu(option) end
		o.pick = function(v) clientMenu(option, v) end
	end
	return o
end

O.Client = client

-- ------------------------------------------------------------------- Without the modules
-- What those do for the bars, in small, for a client without ClassicAPI

local BARS = { "ActionButton", "BonusActionButton", "MultiBarBottomLeftButton", "MultiBarBottomRightButton",
	"MultiBarRightButton", "MultiBarLeftButton" }

-- Out of the screen rather than hidden: the client shows and colors them again all the time
local function placeText(suffix, off, point, x, y)
	for _, prefix in ipairs(BARS) do
		for i = 1, 12 do
			local button = _G[prefix .. i]
			local text = button and _G[prefix .. i .. suffix]
			if text then
				text:ClearAllPoints()
				if off then
					text:SetPoint("TOPRIGHT", UIParent, "TOPLEFT", -500, 0)
				else
					text:SetPoint(point, button, point, x, y)
				end
			end
		end
	end
end

function O.ApplyBars()
	placeText("Name", db().hideMacroNames, "BOTTOM", 0, 2)
	placeText("HotKey", db().hideHotkeys, "TOPRIGHT", -5, -5)
end

-- Icons in red while the target is too far for them
local ranger = CreateFrame("Frame")
ranger:Hide()
local function paintRange(on)
	for _, prefix in ipairs(BARS) do
		for i = 1, 12 do
			local button = _G[prefix .. i]
			if button and button:IsVisible() then
				local far = on and HasAction(ActionButton_GetPagedID(button)) and IsActionInRange(ActionButton_GetPagedID(button)) == 0
				if far then
					_G[prefix .. i .. "Icon"]:SetVertexColor(0.9, 0.15, 0.15)
					button.foreverFar = true
				elseif button.foreverFar then
					button.foreverFar = nil
					local old = _G["this"]
					_G["this"] = button
					ActionButton_UpdateUsable()
					_G["this"] = old
				end
			end
		end
	end
end
local wait = 0
_M.SetScript(ranger, "OnUpdate", function(self, elapsed)
	wait = wait - elapsed
	if wait > 0 then return end
	wait = 0.15
	paintRange(true)
end)
function O.ApplyRange()
	if db().rangeColor then
		ranger:Show()
	else
		ranger:Hide()
		paintRange(false)
	end
end

-- ------------------------------------------------------------------- Addons

local function say(command, argument)
	return function()
		local f = SlashCmdList[command]
		if f then f(argument or "") end
	end
end

-- name: folder; dll: how to see that a client extension is there
local ADDONS = {
	{ name = "ClassicAPI", text = "classicapi", dll = function()
		return IsAddOnLoaded("!!!ClassicAPI") or _G["ClassicAPI"] ~= nil or _G["C_Spell"] ~= nil end },
	{ name = "SuperWoW", text = "superwow", dll = function() return _G["SUPERWOW_VERSION"] ~= nil end },
	{ name = "ShaguDPS", text = "dps", open = say("SHAGUMETER", "config") },
	{ name = "BetterCharacterStats", text = "bcs" },
	{ name = "Questline", text = "questline", open = say("QUESTLINE") },
	{ name = "EqMaps", text = "eqmaps", open = say("OPENMAPOCTO") },
}

-- installed, enabled, why it cannot load
local function addonState(name)
	local found, _, _, enabled, loadable, reason = GetAddOnInfo(name)
	return found ~= nil and reason ~= "MISSING", truthy(enabled), not loadable and reason or nil
end

-- ------------------------------------------------------------------- Pages

local function add(list, option)
	if option then list[_len(list) + 1] = option end
end

local function clients(list, keys)
	for _, key in ipairs(keys) do add(list, client(key)) end
end

local function percentText(v) return math.floor(v + 0.5) .. "%" end

local function check(list, name, get, set, default)
	add(list, { kind = "check", label = T[name], tip = T[name .. "Tip"], get = get, set = set, default = default })
end

local function section(list, text) add(list, { kind = "section", text = text }) end

-- one that is on only when chosen
local function wish(list, name, key, after, usable)
	add(list, { kind = "check", label = T[name], tip = T[name .. "Tip"], get = function() return truthy(db()[key]) end, set = function(on)
		db()[key] = on or nil
		if after then after() end
	end, default = false, usable = usable })
end

local ICON = "Interface\\Icons\\"

-- A category with a build of its own is always there; the others come with the modules (Tweaks.lua)
local PAGES = {
	{ group = "groupInterface", id = "general", icon = "INV_Misc_Gear_01", build = function(list)
		add(list, { kind = "slider", label = T.scale, tip = T.scaleTip, min = ForeverUI.Scale.min, max = ForeverUI.Scale.max,
			step = ForeverUI.Scale.step, format = percentText, release = true,
			get = ForeverUI.Scale.Get, set = ForeverUI.Scale.Set, default = ForeverUI.Scale.standard })
		check(list, "motion", hiddenGet("noMotion"), hiddenSet("noMotion"), true)
		check(list, "levelUp", hiddenGet("noLevelUp"), hiddenSet("noLevelUp", function()
			local FX = ForeverUI.Effects
			if ForeverUIDB.noLevelUp then FX.banner:Hide() else FX.LevelUp(UnitLevel("player"), { 24, 18, 1 }) end
		end), true)
		check(list, "dragons", hiddenGet("noDragons"), hiddenSet("noDragons", function() ForeverUI.Dragons.Apply() end), true)
		check(list, "questColors", hiddenGet("noQuestColors"), hiddenSet("noQuestColors", function() ForeverUI.ObjectiveTracker.Update() end), true)
		wish(list, "acceptFriends", "acceptFriends", ForeverUI.Services.Ask)
		wish(list, "acceptGuild", "acceptGuild", ForeverUI.Services.Ask)
		add(list, _G["OptionsFrame"] and { kind = "button", label = T.game, tip = T.gameTip, text = _G["OPTIONS"], click = function()
			O.Close()
			ShowUIPanel(_G["OptionsFrame"])
		end } or nil)
		clients(list, { "LOOT_AT_WINDOW_CURSOR_TEXT", "AUTO_QUEST_WATCH_TEXT", "USE_UBERTOOLTIPS", "SHOW_GUILD_NAMES_ON_TOOLTIPS",
			"HIDE_OUTDOOR_WORLD_STATE_TEXT", "SHOW_CLOAK", "SHOW_HELM", "SHOW_TUTORIALS", "SHOW_NEWBIE_TIPS_TEXT" })
	end },
	{ id = "layout", icon = "INV_Misc_Map_01", build = function(list)
		-- a separate ShaguTweaks moves its own way
		if not _G["ForeverUI_OtherTweaks"] then add(list, { kind = "note", text = T.moveNote }) end
		section(list, T.moveSection)
		check(list, "snap", hiddenGet("noSnap"), hiddenSet("noSnap"), true)
		check(list, "grid", hiddenGet("noGrid"), hiddenSet("noGrid"), true)
		add(list, { kind = "button", label = T.reset, tip = T.resetTip, text = T.resetButton, click = function()
			StaticPopup_Show("FOREVERUI_OPTIONS_RESET")
		end })
		local L = ForeverUI.Layouts
		section(list, T.layouts)
		local some = function() return L.Chosen() ~= nil end
		add(list, { kind = "menu", label = T.layoutSaved, tip = T.layoutSavedTip, usable = some, fill = function()
			local lines = {}
			for _, name in ipairs(L.Names()) do lines[_len(lines) + 1] = { text = name, value = name } end
			return lines, L.Chosen()
		end, pick = function(name) L.chosen = name end })
		local function button(name, click, usable)
			add(list, { kind = "button", label = T[name], tip = T[name .. "Tip"], text = T[name .. "Button"], click = click, usable = usable })
		end
		button("layoutSave", function() StaticPopup_Show("FOREVERUI_LAYOUT_SAVE") end)
		button("layoutLoad", function() StaticPopup_Show("FOREVERUI_LAYOUT_LOAD", L.Chosen()) end, some)
		button("layoutDelete", function() StaticPopup_Show("FOREVERUI_LAYOUT_DELETE", L.Chosen()) end, some)
		button("layoutExport", function() L.Show(true) end)
		button("layoutImport", function() L.Show(false) end)
		section(list, T.sizeSection)
		local all = ForeverUI_Movables
		for _, id in ipairs(all.order) do
			local element = all.byID[id]
			if element.scale and not string.find(id, "^eagle") then
				add(list, { kind = "slider", label = element.label, min = 50, max = 200, step = 5, format = percentText,
					get = function() return element.scale.get() * 100 end,
					set = function(v) element.scale.set(v / 100) end, default = 100 })
			end
		end
	end },
	{ group = "groupHud", id = "bars", icon = "Ability_Warrior_Charge", build = function(list)
		local E = ForeverUI.Eagles
		add(list, { kind = "choice", label = T.statues, tip = T.statuesTip, values = E.styles, wide = true,
			labels = { T.faction, T.eagle, T.vulture, T.hidden }, default = "faction", get = E.Style, set = E.SetStyle })
		add(list, { kind = "slider", label = T.statuesSize, tip = T.statuesSizeTip, min = 50, max = 150, step = 5, format = percentText,
			get = function() return E.Scale() * 100 end, set = function(v) E.SetScale(v / 100) end, default = 100,
			usable = function() return E.Style() ~= "hidden" end })
		section(list, T.keepKeys)
		clients(list, { "SHOW_MULTIBAR1_TEXT", "SHOW_MULTIBAR2_TEXT", "SHOW_MULTIBAR3_TEXT", "SHOW_MULTIBAR4_TEXT",
			"ALWAYS_SHOW_MULTIBARS_TEXT", "LOCK_ACTIONBAR_TEXT" })
		add(list, { kind = "button", label = T.bind, tip = T.bindTip, text = T.bindButton, click = function() ForeverUI.KeyBind.Start() end })
		wish(list, "pressCast", "pressCast", ForeverUI.KeyBind.PressCast)
		section(list, T.fading)
		local Fading, N = ForeverUI.Fading, ForeverUI.MoverTexts
		for i, bar in ipairs(Fading.bars) do local bar = bar; local bar = bar
			if _G[bar[1]] then
				add(list, { kind = "menu", label = N[bar[2]], tip = i == 1 and T.fadingTip or nil, default = "always", fill = function()
					local lines = {}
					for _, rule in ipairs(Fading.rules) do lines[_len(lines) + 1] = { text = T["fade_" .. rule], value = rule } end
					return lines, Fading.Get(bar[1])
				end, pick = function(rule) Fading.Set(bar[1], rule) end })
			end
		end
		if S.There() then return end
		check(list, "cooldowns", hiddenGet("hideCooldowns"), hiddenSet("hideCooldowns"), true)
		check(list, "keys", hiddenGet("hideHotkeys"), hiddenSet("hideHotkeys", O.ApplyBars), true)
		check(list, "macros", hiddenGet("hideMacroNames"), hiddenSet("hideMacroNames", O.ApplyBars), true)
		check(list, "range", function() return truthy(db().rangeColor) end, function(on)
			db().rangeColor = on or nil
			O.ApplyRange()
		end, false)
	end },
	{ id = "units", icon = "INV_Misc_Head_Human_01", build = function(list)
		clients(list, { "STATUS_BAR_TEXT" })
		check(list, "percent", function() return truthy(GetCVar("statusTextPercentage")) end, function(on)
			SetCVar("statusTextPercentage", on and "1" or "0")
			for _, name in ipairs({ "PlayerFrame", "PetFrame" }) do
				for _, bar in ipairs({ "HealthBar", "ManaBar" }) do
					if _G[name .. bar] then _G["TextStatusBar_UpdateTextString"](_G[name .. bar]) end
				end
			end
		end, false)
		clients(list, { "SHOW_TARGET_OF_TARGET_TEXT", "TARGET_OF_TARGET_STATE_TEXT", "SHOW_BUFF_DURATION_TEXT" })
		local U = ForeverUI.UnitExtras
		local L = ForeverUI.UnitLook
		add(list, { kind = "choice", label = T.look, tip = T.lookTip, values = L.styles, wide = true,
			labels = { T.lookClassic, T.lookModern, T.compact }, default = "classic", get = L.Style, set = L.SetStyle, usable = L.Usable })
		check(list, "pvpBadge", hiddenGet("noPvpBadge"), hiddenSet("noPvpBadge", U.Badges), true)
		check(list, "barMotion", hiddenGet("noBarMotion"), hiddenSet("noBarMotion"), true)
		wish(list, "partyBuffs", "partyBuffs", U.PartyBuffs)
		check(list, "castArt", hiddenGet("noCastArt"), hiddenSet("noCastArt", ForeverUI.Casting.Apply), true)
		wish(list, "gcd", "gcd", ForeverUI.Casting.ApplyGCD)
	end },
	{ id = "playerAuras", icon = "Spell_Holy_WordFortitude" },
	{ id = "targetAuras", icon = "Spell_Shadow_ShadowWordPain" },
	{ id = "minimap", icon = "INV_Misc_Spyglass_03", build = function(list)
		if _G["WorldMapFrame_Minimize"] and _G["WorldMapFrame_Maximize"] then
			check(list, "mapWindow", function() return truthy(_G["WORLDMAP_WINDOWED"]) end, function(on)
				if on == truthy(_G["WORLDMAP_WINDOWED"]) then return end
				-- the client closes the open map first and opens it again: not while it is closed, or
				-- the full one takes the interface away
				local toggle = _G["ToggleWorldMap"]
				if not WorldMapFrame:IsVisible() then _G["ToggleWorldMap"] = function() end end
				local ok, message = pcall(_G[on and "WorldMapFrame_Minimize" or "WorldMapFrame_Maximize"])
				_G["ToggleWorldMap"] = toggle
				if not ok then geterrorhandler()(message) end
			end, true)
		end
		local M = ForeverUI.MinimapExtras
		check(list, "dial", hiddenGet("noDial"), hiddenSet("noDial", M.Place), true)
		wish(list, "roundMinimap", "roundMinimap", M.Corners, function()
			local st = S.There()
			return st and S.Config()[st.T["Minimap Square"]] == 1
		end)
		check(list, "pingName", hiddenGet("noPingName"), hiddenSet("noPingName"), true)
		wish(list, "speed", "speed", M.Speed, M.KnowsSpeed)
	end },
	{ id = "names", icon = "INV_Misc_Note_01", build = function(list)
		if ForeverUI.Effects.Plates then
			check(list, "plates", hiddenGet("noPlates"), hiddenSet("noPlates", function()
				ForeverUI.Effects.Plates(not ForeverUIDB.noPlates)
			end), true)
			check(list, "plateMark", hiddenGet("noPlateMark"), hiddenSet("noPlateMark"), true)
			check(list, "plateCast", hiddenGet("noPlateCast"), hiddenSet("noPlateCast"), true)
		end
		clients(list, { "SHOW_PLAYER_NAMES", "SHOW_GUILD_NAMES", "SHOW_PLAYER_TITLES", "SHOW_PLAYER_CHALLENGES_TEXT",
			"SHOW_NPC_NAMES", "SHOW_OWN_NAME" })
	end },
	{ group = "groupPlay", id = "chat", icon = "INV_Letter_15", build = function(list)
		clients(list, { "CHAT_LOCKED_TEXT", "SIMPLE_CHAT_TEXT", "REMOVE_CHAT_DELAY_TEXT", "GUILDMEMBER_ALERT", "CHAT_BUBBLES_TEXT",
			"PARTY_CHAT_BUBBLES_TEXT", "SHOW_LOOT_SPAM", "AUTO_JOIN_GUILD_CHANNEL", "PROFANITY_FILTER" })
	end },
	{ id = "combat", icon = "INV_Sword_04", build = function(list)
		local U = ForeverUI.UnitExtras
		wish(list, "lowHealth", "lowHealth", U.LowHealth)
		local on = function() return truthy(db().lowHealth) end
		add(list, { kind = "slider", label = T.lowHealthAt, tip = T.lowHealthAtTip, min = 5, max = 90, step = 5, format = percentText,
			get = U.Threshold, set = function(v)
				db().lowHealthAt = v
				U.LowHealth()
			end, default = 35, usable = on })
		add(list, { kind = "check", label = T.lowHealthSound, tip = T.lowHealthSoundTip, get = hiddenGet("lowHealthQuiet"),
			set = hiddenSet("lowHealthQuiet"), default = true, usable = on })
		add(list, { kind = "button", label = T.lowHealthTest, tip = T.lowHealthTestTip, text = T.startTest, click = U.TestLowHealth })
		clients(list, { "SHOW_DAMAGE_TEXT", "LOG_PERIODIC_EFFECTS", "SHOW_PET_MELEE_DAMAGE", "SHOW_COMBAT_TEXT_TEXT",
			"COMBAT_TEXT_FLOAT_MODE_LABEL",
			"COMBAT_TEXT_SHOW_LOW_HEALTH_MANA_TEXT", "COMBAT_TEXT_SHOW_AURAS_TEXT", "COMBAT_TEXT_SHOW_AURA_FADE_TEXT",
			"COMBAT_TEXT_SHOW_COMBAT_STATE_TEXT", "COMBAT_TEXT_SHOW_DODGE_PARRY_MISS_TEXT", "COMBAT_TEXT_SHOW_RESISTANCES_TEXT",
			"COMBAT_TEXT_SHOW_REPUTATION_TEXT", "COMBAT_TEXT_SHOW_REACTIVES_TEXT", "COMBAT_TEXT_SHOW_FRIENDLY_NAMES_TEXT",
			"COMBAT_TEXT_SHOW_COMBO_POINTS_TEXT", "COMBAT_TEXT_SHOW_MANA_TEXT", "COMBAT_TEXT_SHOW_HONOR_GAINED_TEXT" })
	end },
	{ id = "tooltip", icon = "INV_Misc_Book_09" },
	{ id = "loot", icon = "INV_Misc_Bag_08", build = function(list)
		check(list, "newItems", hiddenGet("noNewItems"), hiddenSet("noNewItems", function() ForeverUI.NewItems.Apply() end), true)
		local G = ForeverUI.BagExtras
		check(list, "unusable", hiddenGet("noUnusable"), hiddenSet("noUnusable", G.Paint), true)
		wish(list, "triage", "triage", G.Paint, function() return S.There() and true or false end)
		check(list, "owners", hiddenGet("noOwners"), hiddenSet("noOwners"), true)
	end },
	{ id = "merchant", icon = "INV_Misc_Coin_02", build = function(list)
		wish(list, "autoRepair", "autoRepair")
	end },
	{ group = "groupSystem", id = "macro", icon = "INV_Scroll_03" },
	{ id = "controls", icon = "Ability_Rogue_Sprint", build = function(list)
		clients(list, { "MOUSE_SENSITIVITY", "MOUSE_LOOK_SPEED", "INVERT_MOUSE", "MAX_FOLLOW_DIST", "CAMERA_FOLLOWING_STYLE",
			"AUTO_FOLLOW_SPEED", "FOLLOW_TERRAIN", "HEAD_BOB", "WATER_COLLISION", "SMART_PIVOT", "CLICK_TO_MOVE",
			"CLICK_CAMERA_STYLE", "GAMEFIELD_DESELECT_TEXT", "ASSIST_ATTACK", "AUTO_SELF_CAST_TEXT", "CLEAR_AFK", "BLOCK_TRADES" })
	end },
	{ id = "mods", icon = "INV_Misc_Wrench_01" },
	{ id = "addons", icon = "INV_Gizmo_02", build = function(list)
		add(list, { kind = "note", text = T.addonsNote })
		add(list, { kind = "button", label = T.addonList, tip = T.addonListTip, text = T.addonListButton, click = function()
			O.Close()
			ForeverUI.AddOnList.Open()
		end })
		for _, a in ipairs(ADDONS) do add(list, { kind = "addon", addon = a, label = a.name, tip = T[a.text] }) end
		add(list, { kind = "button", label = T.reload, tip = T.reloadNote, text = T.reload, click = function() ReloadUI() end })
	end },
}

-- ------------------------------------------------------------------- The control of each kind
-- BUILD[kind](row, option) gives the control, placed by buildRow, and sets
--   option.show()        reads the value again
--   option.enable(on)

local BUILD = {}

-- the player chose something
local function changed(option)
	local row = option.row
	Motion.Tween(row, "flash", 1, 0, 0.7, function(r, p) r.flash:SetAlpha(0.22 * p) end)
	O.Refresh()
end

local function useMouse(control)
	return function(on) control:EnableMouse(on) end
end

function BUILD.check(row, option)
	local b = K.Switch(row, function(on)
		option.set(on)
		changed(option)
	end)
	option.show = function() b.Set(option.get()) end
	option.enable = useMouse(b)
	return b
end

function BUILD.slider(row, option)
	local s = K.Slider(row, { min = option.min, max = option.max, step = option.step, format = option.format, release = option.release,
		change = function(v)
			option.set(v)
			changed(option)
		end })
	option.show = function() s.Set(option.get()) end
	option.enable = s.Enable
	return s
end

function BUILD.menu(row, option)
	local d = K.Drop(row, option.fill, function(v)
		option.pick(v)
		changed(option)
	end)
	option.show = d.Set
	option.enable = useMouse(d)
	return d
end

function BUILD.choice(row, option)
	local function set(v)
		option.set(v)
		changed(option)
	end
	-- a few short ones are all in sight
	if K.SegmentsWidth(option.labels) <= (option.wide and 260 or 215) then
		local s = K.Segments(row, option.labels, function(i) set(option.values[i]) end)
		option.show = function()
			for i, v in ipairs(option.values) do
				if v == option.get() then s.Set(i) end
			end
		end
		option.enable = s.Enable
		return s
	end
	local lines = {}
	for i, v in ipairs(option.values) do lines[i] = { text = option.labels[i], value = v } end
	local d = K.Drop(row, function() return lines, option.get() end, set)
	option.show = d.Set
	option.enable = useMouse(d)
	return d
end

function BUILD.button(row, option)
	local changing = type(option.text) == "function"
	local b = K.Button(row, changing and option.text() or option.text, 150, nil, function()
		option.click()
		if changing then O.Refresh() end
	end)
	if changing then option.show = function() b.SetLabel(option.text()) end end
	option.enable = useMouse(b)
	return b
end

function BUILD.addon(row, option)
	local a = option.addon
	local holder = CreateFrame("Frame", nil, row)
	K.Size(holder, K.column + 40, K.height)
	local state = K.Text(holder, 11, C.gray, "RIGHT")
	local open = a.open and K.Button(holder, T.settings, 90, "quiet", function()
		O.Close()
		a.open()
	end)
	local switch = not a.dll and K.Switch(holder, function(on)
		if on then EnableAddOn(a.name) else DisableAddOn(a.name) end
		option.show()
	end)
	if switch then switch:SetPoint("RIGHT", holder, "RIGHT", 0, 0) end
	if open then open:SetPoint("RIGHT", holder, "RIGHT", -52, 0) end
	option.show = function()
		local text, color
		if a.dll then
			local there = a.dll()
			text, color = there and T.dll or T.dllMissing, there and { 0.35, 0.80, 0.35 } or C.gray
		else
			local installed, enabled, reason = addonState(a.name)
			if installed then switch:Show() else switch:Hide() end
			switch.Set(enabled)
			local loaded = truthy(IsAddOnLoaded(a.name))
			if not installed then
				text, color = T.missing, C.gray
			elseif loaded == enabled then
				text, color = loaded and T.loaded or T.off, loaded and { 0.35, 0.80, 0.35 } or C.red
			elseif enabled and reason and reason ~= "DISABLED" then
				-- without what it needs: the client says what is missing
				text, color = _G["ADDON_" .. reason] or reason, C.red
			else
				text, color = (enabled and T.loaded or T.off) .. " - " .. T.afterReload, C.gold
			end
			if open then if loaded then open:Show() else open:Hide() end end
			state:ClearAllPoints()
			state:SetPoint("RIGHT", holder, "RIGHT", installed and (open and loaded and -152 or -52) or 0, 0)
		end
		if a.dll then state:SetPoint("RIGHT", holder, "RIGHT", 0, 0) end
		state:SetText(text)
		state:SetTextColor(color[1], color[2], color[3])
	end
	return holder
end

-- ------------------------------------------------------------------- Rows

local window, scroll, content
local items = {}

local function default(option)
	local v = option.default
	if type(v) == "function" then v = v() end
	return v
end

-- false when it is, or when there is nothing to go back to
local function differs(option)
	if not option.get then return false end
	local v = default(option)
	if v == nil then return false end
	local now = option.get()
	if type(v) == "number" then return math.abs(now - v) > 0.001 end
	return now ~= v
end

local function useDefault(option)
	if not differs(option) or option.usable and not option.usable() then return false end
	option.set(default(option))
	return true
end

local function explain(row, option)
	_M.SetScript(row, "OnEnter", function(self)
		self.over = true
		Motion.Go(self, "hover", 1, 0.12, self.light)
		local why = option.why and option.why()
		if not (row.cut or why or option.note) then return end
		GameTooltip:SetOwner(self, "ANCHOR_TOPLEFT")
		GameTooltip:SetText(option.label, 1, 1, 1)
		if option.tip then GameTooltip:AddLine(option.tip, 1, 0.82, 0, 1) end
		if why then GameTooltip:AddLine(why, 1, 0.3, 0.3, 1) end
		if option.note then GameTooltip:AddLine(option.note, 1, 0.3, 0.3, 1) end
		GameTooltip:Show()
	end)
	_M.SetScript(row, "OnLeave", function(self)
		self.over = nil
		Motion.Go(self, "hover", 0, 0.2, self.light)
		GameTooltip:Hide()
	end)
end

-- width: of the column of rows
local function buildRow(option, parent, width)
	local row = CreateFrame("Frame", nil, parent)
	option.row = row
	if option.kind == "section" then
		option.height = 38
		row:SetHeight(option.height)
		local text = K.Text(row, 11, C.gold)
		text:SetPoint("BOTTOMLEFT", row, "BOTTOMLEFT", N.label, 9)
		text:SetText(K.Upper(option.text))
		local rule = K.Texture(row, "ARTWORK", nil, C.line)
		rule:SetHeight(1)
		rule:SetPoint("LEFT", text, "RIGHT", 10, 0)
		rule:SetPoint("RIGHT", row, "RIGHT", -N.label, 0)
		return
	end
	if option.kind == "note" then
		local text, lines = K.Wrap(option.text, 12, width - 56, 8)
		option.height = lines * 15 + 26
		row:SetHeight(option.height)
		local card = K.Panel(CreateFrame("Frame", nil, row), { 0.11, 0.095, 0.05 }, C.bronze)
		card:SetPoint("TOPLEFT", row, "TOPLEFT", 10, -4)
		card:SetPoint("BOTTOMRIGHT", row, "BOTTOMRIGHT", -10, 2)
		local label = K.Text(card, 12, C.white)
		label:SetPoint("TOPLEFT", card, "TOPLEFT", 14, -9)
		label:SetWidth(width - 56)
		label:SetJustifyV("TOP")
		label:SetText(text)
		return
	end

	row:EnableMouse(true)
	local control = BUILD[option.kind](row, option)
	-- room for the arrow that puts the default back
	local room = width - N.label * 2 - _M.GetWidth(control) - (option.get and 30 or 14)
	local tip, lines, cut = "", 0, false
	if option.tip and option.tip ~= "" then tip, lines, cut = K.Wrap(option.tip, N.text, room, N.lines) end
	row.cut = cut
	local name, nameLines = K.Wrap(option.label or "", N.name, room, 2)
	option.height = 20 + nameLines * 15 + (lines > 0 and lines * N.line + 3 or 0)
	row:SetHeight(option.height)
	row.back = K.Texture(row, "BACKGROUND", nil, C.white, 0)
	row.back:SetPoint("TOPLEFT", row, "TOPLEFT", 1, 0)
	row.back:SetPoint("BOTTOMRIGHT", row, "BOTTOMRIGHT", -1, 0)
	row.light = function(r, p) r.back:SetVertexColor(1, 1, 1, 0.035 * p) end
	row.flash = K.Texture(row, "BORDER", nil, C.gold, 1)
	row.flash:SetAllPoints(row.back)
	row.flash:SetAlpha(0)
	local rule = K.Texture(row, "BORDER", nil, { 1, 1, 1 }, 0.05)
	rule:SetHeight(1)
	rule:SetPoint("BOTTOMLEFT", row, "BOTTOMLEFT", N.label, 0)
	rule:SetPoint("BOTTOMRIGHT", row, "BOTTOMRIGHT", -N.label, 0)
	-- waits for the reload
	row.late = K.Texture(row, "ARTWORK", nil, C.gold)
	row.late:SetWidth(3)
	row.late:SetPoint("TOPLEFT", row, "TOPLEFT", 1, -3)
	row.late:SetPoint("BOTTOMLEFT", row, "BOTTOMLEFT", 1, 3)
	row.late:Hide()
	row.name = K.Text(row, N.name, C.white)
	row.name:SetPoint("TOPLEFT", row, "TOPLEFT", N.label, -10)
	row.name:SetWidth(room)
	row.name:SetJustifyV("TOP")
	row.name:SetText(name)
	if lines > 0 then
		local text = K.Text(row, N.text, C.gray)
		text:SetPoint("TOPLEFT", row, "TOPLEFT", N.label, -11 - nameLines * 15 - 1)
		text:SetWidth(room)
		text:SetJustifyV("TOP")
		text:SetText(tip)
	end
	control:SetPoint("RIGHT", row, "RIGHT", -N.label, 0)
	explain(row, option)
	if option.get and option.default ~= nil then
		local b = K.Icon(row, "reset", 14, function()
			PlaySound("igMainMenuOptionCheckBoxOff")
			if useDefault(option) then changed(option) end
		end)
		b:SetPoint("RIGHT", control, "LEFT", -4, 0)
		b:SetAlpha(0)
		option.back = b
	end
end

local function pageWidth(page)
	return N.width - N.list - N.edge * 3 - (ForeverUI.Preview.Has(page.id) and ForeverUI.Preview.width + 18 + 12 or 0) - 12
end

local function buildPage(page)
	page.frame = CreateFrame("Frame", nil, content)
	page.options = {}
	if page.build then page.build(page.options) end
	S.Fill(page.id, page.options)
	-- a heading with nothing under it
	for i = _len(page.options), 1, -1 do
		local next = page.options[i + 1]
		if page.options[i].kind == "section" and (not next or next.kind == "section") then table.remove(page.options, i) end
	end
	for _, option in ipairs(page.options) do buildRow(option, page.frame, pageWidth(page)) end
end

-- Puts a page's rows one under another: the search moves them to its own page and back
local function arrange(page)
	local y = 0
	for _, option in ipairs(page.options) do
		local row = option.row
		if row:GetParent() ~= page.frame then row:SetParent(page.frame) end
		row:ClearAllPoints()
		row:SetPoint("TOPLEFT", page.frame, "TOPLEFT", 0, -y)
		row:SetPoint("TOPRIGHT", page.frame, "TOPRIGHT", 0, -y)
		row:Show()
		y = y + option.height
	end
	page.height = math.max(1, y + 8)
	page.frame:SetHeight(page.height)
end

-- The bar at the bottom comes up while something waits for a reload
local function footer()
	local count = S.There() and S.Pending() or 0
	local f = window.footer
	if count > 0 then f.text:SetText(count == 1 and T.pendingOne or string.format(T.pendingMany, count)) end
	if (count > 0) == (f.up or false) then return end
	f.up = count > 0
	if f.up then f:Show() end
	Motion.Go(f, "up", f.up and 1 or 0, 0.22, function(x, p)
		x:SetAlpha(p)
		x:ClearAllPoints()
		x:SetPoint("BOTTOMRIGHT", window, "BOTTOMRIGHT", -N.edge, 8 - 26 * (1 - p))
	end, function(x) if not x.up then x:Hide() end end)
end

function O.Refresh()
	local page = O.page
	if not (page and page.options and window:IsShown()) then return end
	for _, option in ipairs(page.options) do
		if option.show then option.show() end
		local on = not option.usable or option.usable()
		if option.usable and option.enable then
			Motion.Fade(option.row, on and 1 or 0.4, 0.15)
			option.enable(on)
		end
		if option.back then
			local away = on and differs(option)
			Motion.Fade(option.back, away and 1 or 0, 0.15)
			option.back:EnableMouse(away and true or false)
		end
		if option.late then
			if option.late() then option.row.late:Show() else option.row.late:Hide() end
		end
	end
	footer()
	ForeverUI.Preview.Refresh()
end

-- ------------------------------------------------------------------- Going from page to page

local FOUND = { id = "found", icon = "INV_Misc_Spyglass_03", heads = {} }

local function paintList()
	for _, b in ipairs(items) do
		local here = O.page == b.page
		Motion.Go(b, "here", here and 1 or 0, 0.18, b.paint)
		if here then
			window.mark:Show()
			-- glides to its new place
			Motion.Go(window.mark, "at", b.y, window:IsShown() and 0.22 or 0, function(m, y)
				m:SetPoint("TOPLEFT", window, "TOPLEFT", N.edge, y)
			end)
		end
	end
	if O.page == FOUND then window.mark:Hide() end
end

local function open(page)
	K.CloseList()
	local from = O.page
	if from and from ~= page and from.frame then from.frame:Hide() end
	if not page.frame then buildPage(page) end
	arrange(page)
	O.page = page
	local width = pageWidth(page)
	window.pane:SetWidth(width + 12)
	scroll:SetWidth(width)
	content:SetWidth(width)
	page.frame:SetWidth(width)
	page.frame:Show()
	content:SetHeight(page.height)
	_M.SetTexture(window.icon, ICON .. page.icon)
	if page == FOUND then
		window.heading:SetText(_G["SEARCH"])
		window.about:SetText(page.count > 0 and string.format(T.found, page.count) or T.foundNone)
	else
		window.heading:SetText(T[page.id])
		window.about:SetText(T.about[page.id] or "")
	end
	local resets
	for _, option in ipairs(page.options) do
		if option.default ~= nil then resets = true end
	end
	if resets and page ~= FOUND then window.defaults:Show() else window.defaults:Hide() end
	paintList()
	scroll.To(0)
	scroll.Fit(page.height)
	ForeverUI.Preview.Show(page.id)
	O.Refresh()
	if from ~= page then
		-- comes in from the side the list moved to
		local way = from and (from.place or 0) > (page.place or 99) and -12 or 12
		Motion.Tween(page.frame, "alpha", 0, 1, 0.18, function(f, v) f:SetAlpha(v) end)
		Motion.Tween(page.frame, "slide", way, 0, 0.22, function(f, v)
			f:ClearAllPoints()
			f:SetPoint("TOPLEFT", content, "TOPLEFT", 0, v)
		end)
		Motion.Tween(window.heading, "alpha", 0, 1, 0.25, function(f, v)
			f:SetAlpha(v)
			window.about:SetAlpha(v)
			window.icon:SetAlpha(v)
		end)
	end
end

function O.Select(id)
	for _, page in ipairs(PAGES) do
		if page.id == id and page ~= O.page then open(page) end
	end
end

-- The rows whose name or explanation holds the text, under the names of their pages
function O.Search(text)
	text = string.lower(string.gsub(text or "", "^%s*(.-)%s*$", "%1"))
	if string.len(text) < 2 then
		if O.page == FOUND then open(O.before or PAGES[1]) end
		return
	end
	if O.page ~= FOUND then O.before = O.page end
	if not FOUND.frame then buildPage(FOUND) end
	for _, option in ipairs(FOUND.options) do option.row:Hide() end
	FOUND.options, FOUND.count = {}, 0
	for _, page in ipairs(PAGES) do
		if not page.frame then
			buildPage(page)
			page.frame:Hide()
		end
		local first = true
		for _, option in ipairs(page.options) do
			local words = string.lower((option.label or "") .. " " .. (option.tip or ""))
			if option.kind ~= "note" and option.kind ~= "section" and string.find(words, text, 1, true) then
				if first then
					first = false
					local head = FOUND.heads[page.id]
					if not head then
						head = { kind = "section", text = T[page.id] }
						buildRow(head, FOUND.frame, 100)
						FOUND.heads[page.id] = head
					end
					FOUND.options[_len(FOUND.options) + 1] = head
				end
				FOUND.options[_len(FOUND.options) + 1] = option
				FOUND.count = FOUND.count + 1
			end
		end
	end
	open(FOUND)
end

local function useDefaults()
	for _, option in ipairs(O.page.options) do useDefault(option) end
	O.Refresh()
end

-- ------------------------------------------------------------------- The window

local function category(page, y)
	local b = CreateFrame("Button", nil, window)
	K.Size(b, N.list, N.item - 2)
	b:SetPoint("TOPLEFT", window, "TOPLEFT", N.edge, y)
	b:SetFrameLevel(window:GetFrameLevel() + 6)
	b.page, b.y = page, y
	local back = K.Texture(b, "BACKGROUND", "right", C.gold, 0)
	back:SetTexCoord(1, 0, 0, 1)
	back:SetAllPoints(b)
	local icon = K.Texture(b, "ARTWORK", ICON .. page.icon)
	K.Size(icon, 18)
	icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	icon:SetPoint("LEFT", b, "LEFT", 10, 0)
	local text = K.Text(b, 12, C.white)
	text:SetPoint("LEFT", b, "LEFT", 36, 0)
	text:SetText(T[page.id])
	local over = 0
	local here = 0
	local function draw()
		back:SetVertexColor(1, 0.82, 0, 0.10 * over * (1 - here))
		text:SetTextColor(K.Mix({ 0.70, 0.70, 0.68 }, here > 0 and C.gold or C.white, math.max(here, over)))
		icon:SetAlpha(0.65 + 0.35 * math.max(here, over))
	end
	b.paint = function(_, p) here = p draw() end
	K.Hover(b, function(_, p) over = p draw() end)
	_M.SetScript(b, "OnClick", function()
		PlaySound("igMainMenuOptionCheckBoxOn")
		window.search:SetText("")
		window.search:ClearFocus()
		O.Select(page.id)
	end)
	items[_len(items) + 1] = b
end

local function buildSearch(f)
	local search = CreateFrame("EditBox", "ForeverUIOptionsSearch", f)
	f.search = search
	K.Size(search, 220, K.height)
	search:SetPoint("TOPRIGHT", f, "TOPRIGHT", -N.edge - 38, -14)
	search:SetFont(_G["STANDARD_TEXT_FONT"] or "Fonts\\FRIZQT__.TTF", 12)
	search:SetTextColor(C.white[1], C.white[2], C.white[3])
	search:SetAutoFocus(false)
	search:SetMaxLetters(30)
	search:SetTextInsets(28, 8, 0, 0)
	K.Panel(search, C.field)
	local lens = K.Texture(search, "ARTWORK", "search", C.gray)
	K.Size(lens, 16)
	lens:SetPoint("LEFT", search, "LEFT", 7, 0)
	local hint = K.Text(search, 12, C.dim)
	hint:SetPoint("LEFT", search, "LEFT", 28, 0)
	hint:SetText(_G["SEARCH"])
	local writing = false
	local function paint()
		if not writing and search:GetText() == "" then hint:Show() else hint:Hide() end
		Motion.Go(search, "lit", writing and 1 or 0, 0.15, function(s, p)
			s:SetBackdropBorderColor(K.Mix(C.line, C.gold, p * 0.7))
			lens:SetVertexColor(K.Mix(C.gray, C.gold, p))
		end)
	end
	_M.SetScript(search, "OnEditFocusGained", function() writing = true paint() end)
	_M.SetScript(search, "OnEditFocusLost", function() writing = false paint() end)
	_M.SetScript(search, "OnTextChanged", function(self)
		paint()
		if O.page then O.Search(self:GetText()) end
	end)
	_M.SetScript(search, "OnEnterPressed", function(self) self:ClearFocus() end)
	_M.SetScript(search, "OnEscapePressed", function(self)
		self:SetText("")
		self:ClearFocus()
	end)
end

local function buildFooter(f)
	local bar = CreateFrame("Frame", nil, f)
	f.footer = bar
	bar:SetFrameLevel(f:GetFrameLevel() + 20)
	K.Size(bar, N.width - N.list - N.edge * 3, 38)
	K.Panel(bar, { 0.13, 0.11, 0.05, 1 }, C.bronze)
	bar.text = K.Text(bar, 12, C.gold)
	bar.text:SetPoint("LEFT", bar, "LEFT", 14, 0)
	local apply = K.Button(bar, T.apply, nil, "primary", S.Apply)
	apply:SetPoint("RIGHT", bar, "RIGHT", -8, 0)
	local discard = K.Button(bar, T.discard, nil, "quiet", function()
		S.Discard()
		O.Refresh()
	end)
	discard:SetPoint("RIGHT", apply, "LEFT", -8, 0)
	bar:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -N.edge, 8)
	bar:SetAlpha(0)
	bar:Hide()
	Motion.Go(bar, "up", 0, 0, function() end)
end

-- the page: header, rows, picture
local function buildPane(f)
	local x = N.edge * 2 + N.list
	local tile = CreateFrame("Frame", nil, f)
	K.Size(tile, 42)
	tile:SetPoint("TOPLEFT", f, "TOPLEFT", x, -N.top - 8)
	K.Panel(tile, C.field, C.bronze)
	f.icon = _M.CreateTexture(tile, nil, "ARTWORK")
	f.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	f.icon:SetPoint("TOPLEFT", tile, "TOPLEFT", 3, -3)
	f.icon:SetPoint("BOTTOMRIGHT", tile, "BOTTOMRIGHT", -3, 3)
	f.heading = K.Text(f, 18, C.gold)
	f.heading:SetPoint("TOPLEFT", tile, "TOPRIGHT", 12, -2)
	f.about = K.Text(f, 12, C.gray)
	f.about:SetPoint("BOTTOMLEFT", tile, "BOTTOMRIGHT", 12, 3)
	f.defaults = K.Button(f, T.defaults, nil, "quiet", useDefaults)
	f.defaults:SetPoint("TOPRIGHT", f, "TOPRIGHT", -N.edge, -N.top - 17)

	local pane = CreateFrame("Frame", nil, f)
	f.pane = pane
	pane:SetPoint("TOPLEFT", f, "TOPLEFT", x, -N.top - N.head)
	pane:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", x, N.bottom + 10)
	K.Panel(pane)
	scroll = K.Scroll(pane, "ForeverUIOptionsScroll")
	scroll:SetPoint("TOPLEFT", pane, "TOPLEFT", 0, -4)
	scroll:SetPoint("BOTTOMLEFT", pane, "BOTTOMLEFT", 0, 4)
	content = scroll.child
	local preview = ForeverUI.Preview.Build(f)
	preview:SetPoint("TOPRIGHT", f, "TOPRIGHT", -N.edge, -N.top - N.head)
end

local function build()
	local f = CreateFrame("Frame", "ForeverUIOptions", UIParent)
	window = f
	O.window = f
	K.Size(f, N.width, N.height)
	f:SetPoint("CENTER", UIParent, "CENTER", 0, 10)
	f:SetFrameStrata("DIALOG")
	f:SetToplevel(true)
	f:EnableMouse(true)
	f:EnableMouseWheel(true)
	_M.SetScript(f, "OnMouseWheel", function() end)
	f:SetMovable(true)
	_M.SetClampedToScreen(f, true)
	f:RegisterForDrag("LeftButton")
	_M.SetScript(f, "OnDragStart", f.StartMoving)
	_M.SetScript(f, "OnDragStop", f.StopMovingOrSizing)
	f:Hide()
	K.Panel(f, C.window, C.bronze)

	-- the top: what this is, the search, close
	local band = K.Texture(f, "BORDER", "up", C.gold, 0.07)
	band:SetTexCoord(0, 1, 1, 0)
	band:SetHeight(N.top - 1)
	band:SetPoint("TOPLEFT", f, "TOPLEFT", 1, -1)
	band:SetPoint("TOPRIGHT", f, "TOPRIGHT", -1, -1)
	local rule = K.Texture(f, "ARTWORK", nil, C.bronze)
	rule:SetHeight(1)
	rule:SetPoint("TOPLEFT", f, "TOPLEFT", 1, -N.top)
	rule:SetPoint("TOPRIGHT", f, "TOPRIGHT", -1, -N.top)
	local title = K.Text(f, 20, C.gold)
	title:SetPoint("LEFT", f, "TOPLEFT", N.edge, -N.top / 2)
	title:SetText("Forever|cfff2f2eeUI|r")
	local version = K.Text(f, 11, C.dim)
	version:SetPoint("BOTTOMLEFT", title, "BOTTOMRIGHT", 10, 2)
	version:SetText(GetAddOnMetadata("ForeverUI", "Version") or "")
	local close = K.Icon(f, "close", 18, function() O.Close() end, C.red)
	close:SetPoint("TOPRIGHT", f, "TOPRIGHT", -N.edge + 4, -13)
	buildSearch(f)

	local hint = K.Text(f, 11, C.dim)
	hint:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", N.edge * 2 + N.list, 18)
	hint:SetText(_G["ForeverUI_OtherTweaks"] and "" or T.moveHint)

	-- the list
	f.mark = CreateFrame("Frame", nil, f)
	K.Size(f.mark, N.list, N.item - 2)
	f.mark:SetPoint("TOPLEFT", f, "TOPLEFT", N.edge, -N.top - 30)
	K.Panel(f.mark, C.tint, C.bronze)
	local bar = K.Texture(f.mark, "ARTWORK", nil, C.gold)
	bar:SetWidth(3)
	bar:SetPoint("TOPLEFT", f.mark, "TOPLEFT", 1, -1)
	bar:SetPoint("BOTTOMLEFT", f.mark, "BOTTOMLEFT", 1, 1)
	local shown, y, group = {}, -N.top - 6, nil
	for _, page in ipairs(PAGES) do
		if page.group then group = page.group end
		if page.build or (page.id == "mods" and S.HasMods()) or (page.id ~= "mods" and S.There()) then
			if group then
				local head = K.Text(f, 10, C.dim)
				head:SetPoint("BOTTOMLEFT", f, "TOPLEFT", N.edge + 4, y - N.group + 6)
				head:SetText(K.Upper(T[group]))
				y = y - N.group
				group = nil
			end
			category(page, y)
			y = y - N.item
			shown[_len(shown) + 1] = page
			page.place = _len(shown)
		end
	end
	PAGES = shown

	buildPane(f)
	buildFooter(f)
	S.changed = nil

	table.insert(UISpecialFrames, "ForeverUIOptions")
	_M.SetScript(f, "OnShow", function()
		PlaySound("igMainMenuOpen")
		if O.page then ForeverUI.Preview.Show(O.page.id) end
		O.Refresh()
	end)
	_M.SetScript(f, "OnHide", function()
		PlaySound("igMainMenuClose")
		K.CloseList()
		ForeverUI.Preview.Stop()
		if S.There() and S.Pending() > 0 then StaticPopup_Show("FOREVERUI_OPTIONS_APPLY") elseif S.staged then S.Discard() end
	end)
	open(PAGES[1])
end

-- closed with changes that were not applied
StaticPopupDialogs["FOREVERUI_OPTIONS_APPLY"] = {
	text = T.applyAsk, button1 = YES, button2 = NO, timeout = 0, whileDead = 1, hideOnEscape = 1,
	OnAccept = function() S.Apply() end,
	OnCancel = function() S.Discard() end,
}

StaticPopupDialogs["FOREVERUI_OPTIONS_RESET"] = {
	text = T.resetConfirm, button1 = YES, button2 = NO, timeout = 0, whileDead = 1, hideOnEscape = 1,
	OnAccept = function()
		ForeverUI.Mover.Reset()
		if window then O.Refresh() end
	end,
}

-- on a very big interface the window itself stays smaller: the way back must be on screen
function O.Fit()
	if not window then return end
	window:SetScale(math.min(1, _M.GetHeight(UIParent) / (_M.GetHeight(window) + 24), _M.GetWidth(UIParent) / (_M.GetWidth(window) + 24)))
end

function O.Open(id)
	if not window then build() end
	O.Fit()
	if id then O.Select(id) end
	if window:IsShown() and not O.closing then return end
	O.closing = nil
	Motion.Stop(window, "alpha")
	if window:IsShown() then window:SetAlpha(1) else Motion.Open(window) end
end

function O.Close()
	if not (window and window:IsShown()) then return end
	O.closing = true
	Motion.Close(window, function() O.closing = nil end)
end

function O.Toggle(id)
	if window and window:IsShown() and not O.closing then O.Close() else O.Open(id) end
end

-- the Esc menu (GameMenu.lua places it)
if GameMenuFrame then
	local b = CreateFrame("Button", "ForeverUIGameMenuButtonSettings", GameMenuFrame, "GameMenuButtonTemplate")
	b:SetText(T.menu)
	_M.SetScript(b, "OnClick", function()
		PlaySound("igMainMenuOption")
		HideUIPanel(GameMenuFrame)
		O.Open()
	end)
	ForeverUI.GameMenu.Layout()
end
S.Adopt()

-- what was chosen before, once the saved settings are there
local watcher = CreateFrame("Frame")
_M.RegisterEvent(watcher, "PLAYER_ENTERING_WORLD")
_M.SetScript(watcher, "OnEvent", function()
	if S.There() then return end
	if db().hideMacroNames or db().hideHotkeys then O.ApplyBars() end
	if db().rangeColor then O.ApplyRange() end
end)
end)
