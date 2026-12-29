ForeverUI_File(function() setfenv(1, ForeverUI_Env)
-- The settings window (camelot SettingsPanel: categories on the left, the options of one on the
-- right, a control at the end of each line, everything applied at once). ForeverUI's own options,
-- those of the game's Interface Options that matter with it, and the addons it works with.
-- Opened from the Esc menu or with /fui settings.

local ForeverUI = ForeverUI or {}
_G.ForeverUI = ForeverUI

local Tpl = ForeverUI.Templates
local Layout = ForeverUI.Layout
local T = ForeverUI.OptionsTexts

local O = {}
ForeverUI.Options = O

-- ShaguTweaks has the bars, frames and minimap: its window has the options for them
local BASE = ForeverUI.Integrations.base

local N = {
	width = 860, height = 620,
	list = { x = 20, y = -44, width = 175, row = 24 },
	page = { x = 214, y = -40, right = -22, bottom = 22 },
	head = 44,                        -- title, Defaults, rule
	foot = 34,                        -- Apply, under the page
	section = 40,
	row = 32, label = 14, control = 300, slider = 180, menu = 180, button = { 170, 24 },
	addon = 56,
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
	elseif not _G[option.identifier .. "Dropdown_Init"] then
		return nil
	end
	return o
end

-- ------------------------------------------------------------------- Texts on the buttons, gryphons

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
	if BASE then return end
	ForeverUI.ActionBarEndCaps.update()
	if ForeverUI.MultiBars.Restack then ForeverUI.MultiBars.Restack() end
end

-- Transparency of the bars. Left alone until the slider is used: other addons fade bars too.
function O.ApplyOpacity()
	local alpha = db().barOpacity
	if BASE or not alpha then return end
	for _, id in ipairs({ "actionbar", "stances", "pet" }) do
		if Layout.systems[id] then Layout.systems[id].frame:SetAlpha(alpha) end
	end
	for _, bar in ipairs(ForeverUI.MultiBars.bars) do bar.frame:SetAlpha(alpha) end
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

-- Health of a player in the color of the class (PlayerFrame.lua and TargetFrame.lua call it with
-- each health change, once the green bar is in place). side: which light gray bar takes the color;
-- full: width of the bar at 100 %.
function O.ClassHealth(texture, unit, side, full)
	local _, class = UnitClass(unit)
	local color = db().classHealth and UnitIsPlayer(unit) and class and RAID_CLASS_COLORS[class]
	if color then
		_M.SetTexture(texture, "Interface\\AddOns\\ForeverUI\\art\\hud\\classhealth-" .. side)
		texture:SetTexCoord(0, math.min(1, _M.GetWidth(texture) / full), 0, 1)
		texture:SetVertexColor(color.r, color.g, color.b)
		texture.foreverClass = true
	elseif texture.foreverClass then
		texture.foreverClass = nil
		texture:SetVertexColor(1, 1, 1)
	end
end

local function refreshUnits()
	for _, unit in ipairs({ "player", "target", "pet", "party1", "party2", "party3", "party4" }) do
		if UnitExists(unit) then O.Tell("UNIT_HEALTH", unit) end
	end
end

function O.ApplyTargetOfTarget()
	local f = _G["ForeverUITargetOfTarget"]
	if not f then return end
	f:SetAlpha(db().hideTargetOfTarget and 0 or 1)
	f:EnableMouse(not db().hideTargetOfTarget)
end

function O.ApplyMinimap()
	local M = ForeverUI.Minimap
	if not M then return end
	if M.coords then M.coords:SetAlpha(db().hideCoords and 0 or 1) end
	if M.clock then M.clock:SetAlpha(db().hideClock and 0 or 1) end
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

-- One of ours that is off until chosen
local function chosen(key, after)
	return function() return truthy(db()[key]) end, function(on)
		db()[key] = on or nil
		if after then after() end
	end
end

local function check(list, name, get, set, default)
	add(list, { kind = "check", label = T[name], tip = T[name .. "Tip"], get = get, set = set, default = default })
end

local PAGES = {
	{ id = "general", build = function(list)
		add(list, { kind = "slider", label = T.scale, tip = T.scaleTip, min = ForeverUI.Scale.min, max = ForeverUI.Scale.max,
			step = ForeverUI.Scale.step, format = percentText, onRelease = true,
			get = ForeverUI.Scale.Get, set = ForeverUI.Scale.Set, default = ForeverUI.Scale.Suited })
		add(list, { kind = "button", label = T.edit, tip = T.editTip, text = T.editButton, click = function()
			O.window:Hide()
			ForeverUI.CustomizeUI.Open()
		end })
		add(list, { kind = "button", label = T.reset, tip = T.resetTip, text = T.resetButton, click = function()
			StaticPopup_Show("FOREVERUI_OPTIONS_RESET")
		end })
		add(list, _G["OptionsFrame"] and { kind = "button", label = T.game, tip = T.gameTip, text = _G["OPTIONS"], click = function()
			O.window:Hide()
			ShowUIPanel(_G["OptionsFrame"])
		end } or nil)
		clients(list, { "LOOT_AT_WINDOW_CURSOR_TEXT", "AUTO_QUEST_WATCH_TEXT", "USE_UBERTOOLTIPS", "SHOW_GUILD_NAMES_ON_TOOLTIPS",
			"HIDE_OUTDOOR_WORLD_STATE_TEXT", "SHOW_CLOAK", "SHOW_HELM", "SHOW_TUTORIALS", "SHOW_NEWBIE_TIPS_TEXT" })
	end },
	{ id = "look" },
	{ id = "bars", build = function(list)
		clients(list, { "SHOW_MULTIBAR1_TEXT", "SHOW_MULTIBAR2_TEXT", "SHOW_MULTIBAR3_TEXT", "SHOW_MULTIBAR4_TEXT",
			"ALWAYS_SHOW_MULTIBARS_TEXT", "LOCK_ACTIONBAR_TEXT" })
		if BASE then return end
		check(list, "cooldowns", hiddenGet("hideCooldowns"), hiddenSet("hideCooldowns"), true)
		check(list, "keys", hiddenGet("hideHotkeys"), hiddenSet("hideHotkeys", O.ApplyBars), true)
		check(list, "macros", hiddenGet("hideMacroNames"), hiddenSet("hideMacroNames", O.ApplyBars), true)
		check(list, "gryphons", hiddenGet("hideGryphons"), hiddenSet("hideGryphons", O.ApplyBars), true)
		local get, set = chosen("rangeColor", O.ApplyRange)
		check(list, "range", get, set, false)
		add(list, { kind = "slider", label = T.opacity, tip = T.opacityTip, min = 20, max = 100, step = 5, format = percentText,
			get = function() return (db().barOpacity or 1) * 100 end,
			set = function(v)
				db().barOpacity = v / 100
				O.ApplyOpacity()
				if v == 100 then db().barOpacity = nil end
			end, default = 100 })
	end },
	{ id = "sizes", build = function(list)
		add(list, { kind = "note", text = T.sizesNote, height = 26 })
		for _, id in ipairs(Layout.order) do local id = id; local id = id
			local system = Layout.systems[id]
			if system.label then
				add(list, { kind = "slider", label = system.label, min = 50, max = 200, step = 5, format = percentText,
					get = function() return Layout.Scale(id) * 100 end,
					set = function(v) Layout.SetScale(id, v / 100) end, default = 100 })
			end
		end
	end },
	{ id = "units", build = function(list)
		clients(list, { "STATUS_BAR_TEXT" })
		check(list, "percent", function() return truthy(GetCVar("statusTextPercentage")) end, function(on)
			SetCVar("statusTextPercentage", on and "1" or "0")
			refreshUnits()
		end, false)
		if BASE then return end
		local get, set = chosen("classHealth", refreshUnits)
		check(list, "class", get, set, false)
		check(list, "tot", hiddenGet("hideTargetOfTarget"), hiddenSet("hideTargetOfTarget", O.ApplyTargetOfTarget), true)
		clients(list, { "SHOW_BUFF_DURATION_TEXT" })
	end },
	{ id = "minimap", build = function(list)
		if not BASE then check(list, "coords", hiddenGet("hideCoords"), hiddenSet("hideCoords", O.ApplyMinimap), true)
		check(list, "clock", hiddenGet("hideClock"), hiddenSet("hideClock", O.ApplyMinimap), true) end
		if _G["WorldMapFrame_Minimize"] and _G["WorldMapFrame_Maximize"] then
			check(list, "mapWindow", function() return truthy(_G["WORLDMAP_WINDOWED"]) end, function(on)
				if on ~= truthy(_G["WORLDMAP_WINDOWED"]) then
					_G[on and "WorldMapFrame_Minimize" or "WorldMapFrame_Maximize"]()
				end
			end, true)
		end
	end },
	{ id = "playerAuras" },
	{ id = "targetAuras" },
	{ id = "names", build = function(list)
		clients(list, { "SHOW_PLAYER_NAMES", "SHOW_GUILD_NAMES", "SHOW_PLAYER_TITLES", "SHOW_PLAYER_CHALLENGES_TEXT",
			"SHOW_NPC_NAMES", "SHOW_OWN_NAME" })
	end },
	{ id = "chat", build = function(list)
		clients(list, { "CHAT_LOCKED_TEXT", "SIMPLE_CHAT_TEXT", "REMOVE_CHAT_DELAY_TEXT", "GUILDMEMBER_ALERT", "CHAT_BUBBLES_TEXT",
			"PARTY_CHAT_BUBBLES_TEXT", "SHOW_LOOT_SPAM", "AUTO_JOIN_GUILD_CHANNEL", "PROFANITY_FILTER" })
	end },
	{ id = "combat", build = function(list)
		clients(list, { "SHOW_DAMAGE_TEXT", "LOG_PERIODIC_EFFECTS", "SHOW_PET_MELEE_DAMAGE", "SHOW_COMBAT_TEXT_TEXT",
			"COMBAT_TEXT_FLOAT_MODE_LABEL",
			"COMBAT_TEXT_SHOW_LOW_HEALTH_MANA_TEXT", "COMBAT_TEXT_SHOW_AURAS_TEXT", "COMBAT_TEXT_SHOW_AURA_FADE_TEXT",
			"COMBAT_TEXT_SHOW_COMBAT_STATE_TEXT", "COMBAT_TEXT_SHOW_DODGE_PARRY_MISS_TEXT", "COMBAT_TEXT_SHOW_RESISTANCES_TEXT",
			"COMBAT_TEXT_SHOW_REPUTATION_TEXT", "COMBAT_TEXT_SHOW_REACTIVES_TEXT", "COMBAT_TEXT_SHOW_FRIENDLY_NAMES_TEXT",
			"COMBAT_TEXT_SHOW_COMBO_POINTS_TEXT", "COMBAT_TEXT_SHOW_MANA_TEXT", "COMBAT_TEXT_SHOW_HONOR_GAINED_TEXT" })
	end },
	{ id = "tooltip" },
	{ id = "loot" },
	{ id = "merchant" },
	{ id = "macro" },
	{ id = "mods" },
	{ id = "controls", build = function(list)
		clients(list, { "MOUSE_SENSITIVITY", "MOUSE_LOOK_SPEED", "INVERT_MOUSE", "MAX_FOLLOW_DIST", "CAMERA_FOLLOWING_STYLE",
			"AUTO_FOLLOW_SPEED", "FOLLOW_TERRAIN", "HEAD_BOB", "WATER_COLLISION", "SMART_PIVOT", "CLICK_TO_MOVE",
			"CLICK_CAMERA_STYLE", "GAMEFIELD_DESELECT_TEXT", "ASSIST_ATTACK", "AUTO_SELF_CAST_TEXT", "CLEAR_AFK", "BLOCK_TRADES" })
	end },
	{ id = "addons", build = function(list)
		add(list, { kind = "note", text = T.addonsNote, height = 52 })
		for _, a in ipairs(ADDONS) do
			add(list, { kind = "addon", addon = a, height = N.addon })
		end
		add(list, { kind = "button", label = T.reloadNote, text = T.reload, click = function() ReloadUI() end })
	end },
}

-- Sends an event to the frames of ForeverUI alone, as the client would. Their handlers are the
-- original's (self, event, unit).
function O.Tell(name, unit)
	for _, id in ipairs({ "ForeverUIPlayerFrame", "ForeverUITargetFrame", "ForeverUIPetFrame", "ForeverUIPartyFrame" }) do
		local f = _G[id]
		local handler = f and _M.GetScript(f, "OnEvent")
		if handler then handler(f, name, unit) end
	end
end

-- ------------------------------------------------------------------- Controls

local function tooltip(f, option)
	_M.SetScript(f, "OnEnter", function(self)
		option.row.glow:Show()
		if option.tip or option.why then
			GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
			GameTooltip:SetText(option.label, 1, 1, 1)
			if option.tip then GameTooltip:AddLine(option.tip, 1, 0.82, 0, 1) end
			local why = option.why and option.why()
			if why then GameTooltip:AddLine(why, 1, 0.3, 0.3, 1) end
			if option.note then GameTooltip:AddLine(option.note, 1, 0.3, 0.3, 1) end
			GameTooltip:Show()
		end
	end)
	_M.SetScript(f, "OnLeave", function()
		option.row.glow:Hide()
		GameTooltip:Hide()
	end)
end

-- The box and its check are ours: the client does not always give back a button's own state
-- textures, and nothing can be placed on what it does not give.
local function checkbox(parent, side)
	local b = CreateFrame("CheckButton", nil, parent)
	b:SetWidth(side)
	b:SetHeight(side)
	local box = _M.CreateTexture(b, nil, "BORDER")
	ForeverUI.SetAtlas(box, "checkbox-minimal", true)
	box:SetAllPoints(b)
	b.mark = _M.CreateTexture(b, nil, "OVERLAY")
	ForeverUI.SetAtlas(b.mark, "checkmark-minimal", true)
	b.mark:SetAllPoints(b)
	b.mark:Hide()
	return b
end

local function tick(b, on)
	b:SetChecked(on and 1 or nil)
	Tpl.SetShown(b.mark, on and true or false)
end

local BUILD = {}

function BUILD.check(row, option)
	local b = checkbox(row, 26)
	b:SetPoint("LEFT", row, "LEFT", N.control, 0)
	_M.SetScript(b, "OnClick", function(self)
		local on = Tpl.Truthy(self:GetChecked()) and true or false
		PlaySound(on and "igMainMenuOptionCheckBoxOn" or "igMainMenuOptionCheckBoxOff")
		option.set(on)
		O.Refresh()
	end)
	tooltip(b, option)
	option.show = function() tick(b, option.get()) end
	option.enable = function(on) if on then b:Enable() else b:Disable() end end
	option.control = b
end

function BUILD.slider(row, option)
	local s = CreateFrame("Slider", nil, row)
	s:SetOrientation("HORIZONTAL")
	s:SetWidth(N.slider)
	s:SetHeight(17)
	s:SetPoint("LEFT", row, "LEFT", N.control + 20, 0)
	s:EnableMouse(true)
	local left = _M.CreateTexture(s, nil, "BACKGROUND")
	ForeverUI.SetAtlas(left, "minimal_sliderbar_left")
	left:SetPoint("LEFT", s, "LEFT", 0, 0)
	local right = _M.CreateTexture(s, nil, "BACKGROUND")
	ForeverUI.SetAtlas(right, "minimal_sliderbar_right")
	right:SetPoint("RIGHT", s, "RIGHT", 0, 0)
	local middle = _M.CreateTexture(s, nil, "BACKGROUND")
	ForeverUI.SetAtlas(middle, "_minimal_sliderbar_middle", true)
	middle:SetPoint("TOPLEFT", left, "TOPRIGHT", 0, 0)
	middle:SetPoint("BOTTOMRIGHT", right, "BOTTOMLEFT", 0, 0)
	s:SetThumbTexture(ForeverUI.AtlasEntry("minimal_sliderbar_button")[1])
	local thumb = s:GetThumbTexture()
	if not thumb then
		thumb = _M.CreateTexture(s, nil, "OVERLAY")
		s:SetThumbTexture(thumb)
	end
	ForeverUI.SetAtlas(thumb, "minimal_sliderbar_button", true)
	thumb:SetWidth(20)
	thumb:SetHeight(19)
	local value = _M.CreateFontString(row, nil, "ARTWORK", "GameFontNormal")
	value:SetPoint("LEFT", s, "RIGHT", 24, 0)

	local function rounded(v)
		v = option.min + math.floor((v - option.min) / option.step + 0.5) * option.step
		return math.max(option.min, math.min(option.max, v))
	end
	local function label(v)
		if option.format then
			value:SetText(option.format(v))
		elseif option.step < 1 then
			value:SetText(string.format("%.2f", v))
		else
			value:SetText(tostring(math.floor(v + 0.5)))
		end
	end
	local busy, held, current = true, false, nil
	local function apply(v)
		if v ~= current then
			current = v
			option.set(v)
		end
	end
	_M.SetScript(s, "OnValueChanged", function(self, v)
		if busy or not v then return end
		v = rounded(v)
		label(v)
		if not (option.onRelease and held) then apply(v) end
	end)
	_M.SetScript(s, "OnMouseDown", function() held = true end)
	_M.SetScript(s, "OnMouseUp", function(self)
		held = false
		apply(rounded(self:GetValue()))
	end)
	s:SetMinMaxValues(option.min, option.max)
	s:SetValueStep(option.step)

	local function stepper(atlas, point, other, x, delta)
		local b = CreateFrame("Button", nil, row)
		local t = _M.CreateTexture(b, nil, "ARTWORK")
		ForeverUI.SetAtlas(t, atlas)
		b:SetWidth(_M.GetWidth(t))
		b:SetHeight(_M.GetHeight(t))
		t:SetAllPoints(b)
		b:SetPoint(point, s, other, x, 0)
		_M.SetScript(b, "OnClick", function() s:SetValue(rounded(s:GetValue() + delta)) end)
		tooltip(b, option)
	end
	stepper("minimal_sliderbar_button_left", "RIGHT", "LEFT", -4, -option.step)
	stepper("minimal_sliderbar_button_right", "LEFT", "RIGHT", 4, option.step)
	tooltip(s, option)
	option.show = function()
		busy = true
		local v = option.get()
		current = rounded(v)
		s:SetValue(current)
		label(v)
		busy = false
	end
	option.control = s
	option.enable = function(on) s:EnableMouse(on) end
end

-- The client fills and answers its own menus: they look for the option in the menu's parent
local menus = 0
function BUILD.menu(row, option)
	menus = menus + 1
	row.option = option.client
	local dd = CreateFrame("Frame", "ForeverUIOptionsMenu" .. menus, row, "UIDropDownMenuTemplate")
	Tpl.MenuStyle1(dd, N.menu, 25)
	dd:ClearAllPoints()
	dd:SetPoint("LEFT", row, "LEFT", N.control + 4, 0)
	option.show = function()
		_G["UIDropDownMenu_Initialize"](dd, _G[option.client.identifier .. "Dropdown_Init"])
	end
	option.control = dd
	option.enable = function(on)
		local b = _G[dd:GetName() .. "Button"]
		if on then b:Enable() else b:Disable() end
	end
end

-- A choice among values of our own
function BUILD.choice(row, option)
	menus = menus + 1
	local dd = CreateFrame("Frame", "ForeverUIOptionsMenu" .. menus, row, "UIDropDownMenuTemplate")
	Tpl.MenuStyle1(dd, N.menu, 25)
	dd:ClearAllPoints()
	dd:SetPoint("LEFT", row, "LEFT", N.control + 4, 0)
	local function fill()
		for i, label in ipairs(option.labels) do local i = i; local i = i
			_G["UIDropDownMenu_AddButton"]({ text = label, value = i, checked = option.values[i] == option.get() and 1 or nil,
				func = function()
					option.set(option.values[i])
					O.Refresh()
				end })
		end
	end
	option.show = function()
		_G["UIDropDownMenu_Initialize"](dd, fill)
		for i, v in ipairs(option.values) do
			if v == option.get() then
				_G["UIDropDownMenu_SetSelectedValue"](dd, i)
				_G["UIDropDownMenu_SetText"](option.labels[i], dd)
			end
		end
	end
	option.control = dd
	option.enable = function(on)
		local b = _G[dd:GetName() .. "Button"]
		if on then b:Enable() else b:Disable() end
	end
	tooltip(_G[dd:GetName() .. "Button"], option)
end

function BUILD.section(row, option)
	_M.SetFontObject(row.name, GameFontNormalLarge)
	row.name:SetWidth(0)
	row.name:ClearAllPoints()
	row.name:SetPoint("BOTTOMLEFT", row, "BOTTOMLEFT", N.label, 6)
	row.name:SetText(option.text)
end

function BUILD.button(row, option)
	local changing = type(option.text) == "function"
	local b = ForeverUI.CreatePanelButton(row, changing and option.text() or option.text, N.button[1], N.button[2], nil, "GameFontNormal")
	b:SetPoint("LEFT", row, "LEFT", N.control, 0)
	_M.SetScript(b, "OnClick", function()
		PlaySound("igMainMenuOptionCheckBoxOn")
		option.click()
		if changing then O.Refresh() end
	end)
	if changing then option.show = function() b:SetText(option.text()) end end
	option.enable = function(on) if on then b:Enable() else b:Disable() end end
	option.control = b
end

function BUILD.note(row, option)
	row.name:ClearAllPoints()
	row.name:SetPoint("TOPLEFT", row, "TOPLEFT", N.label, -4)
	row.name:SetWidth(N.width - N.page.x + N.page.right - 60)
	_M.SetFontObject(row.name, GameFontHighlightSmall)
	row.name:SetText(option.text)
end

function BUILD.addon(row, option)
	local a = option.addon
	local box = checkbox(row, 26)
	box:SetPoint("LEFT", row, "LEFT", N.label - 4, 0)
	row.name:ClearAllPoints()
	row.name:SetPoint("TOPLEFT", row, "TOPLEFT", N.label + 30, -8)
	_M.SetFontObject(row.name, GameFontNormal)
	row.name:SetText(a.name)
	local state = _M.CreateFontString(row, nil, "ARTWORK", "GameFontHighlightSmall")
	state:SetPoint("LEFT", row.name, "RIGHT", 10, 0)
	local what = _M.CreateFontString(row, nil, "ARTWORK", "GameFontHighlightSmall")
	what:SetPoint("TOPLEFT", row, "TOPLEFT", N.label + 30, -26)
	what:SetWidth(330)
	what:SetJustifyH("LEFT")
	what:SetText(T[a.text])
	local open
	if a.open then
		open = ForeverUI.CreatePanelButton(row, T.settings, 100, 22, nil, "GameFontNormalSmall")
		open:SetPoint("RIGHT", row, "RIGHT", -14, 0)
		_M.SetScript(open, "OnClick", function()
			PlaySound("igMainMenuOption")
			O.window:Hide()
			a.open()
		end)
	end
	_M.SetScript(box, "OnClick", function(self)
		if Tpl.Truthy(self:GetChecked()) then EnableAddOn(a.name) else DisableAddOn(a.name) end
		option.show()
	end)
	option.show = function()
		local text, color
		if a.dll then
			box:Hide()
			local there = a.dll()
			text, color = there and T.dll or T.dllMissing, there and "|cff40c040" or "|cff909090"
		else
			local installed, enabled, reason = addonState(a.name)
			Tpl.SetShown(box, installed)
			tick(box, enabled)
			local loaded = truthy(IsAddOnLoaded(a.name))
			if not installed then
				text, color = T.missing, "|cff909090"
			elseif loaded == enabled then
				text, color = loaded and T.loaded or T.off, loaded and "|cff40c040" or "|cffff4040"
			elseif enabled and reason and reason ~= "DISABLED" then
				-- ShaguTweaks without ClassicAPI: the client says what is missing
				text, color = _G["ADDON_" .. reason] or reason, "|cffff4040"
			else
				text, color = (enabled and T.loaded or T.off) .. " - " .. T.afterReload, "|cffffd100"
			end
			if open then Tpl.SetShown(open, loaded) end
		end
		state:SetText(color .. text .. "|r")
	end
end

-- ------------------------------------------------------------------- Window

local window, scroll, content
local rows = {}

local function buildRow(option, parent)
	local row = CreateFrame("Frame", nil, parent)
	option.row = row
	if option.kind == "section" then option.height = N.section end
	row:SetHeight(option.height or N.row)
	row.glow = _M.CreateTexture(row, nil, "BACKGROUND")
	_M.SetTexture(row.glow, 1, 1, 1, 0.07)
	row.glow:SetAllPoints(row)
	row.glow:Hide()
	row.name = _M.CreateFontString(row, nil, "ARTWORK", "GameFontHighlight")
	row.name:SetPoint("LEFT", row, "LEFT", N.label, 0)
	row.name:SetWidth(N.control - N.label - 20)
	row.name:SetJustifyH("LEFT")
	row.name:SetText(option.label or "")
	if option.kind == "addon" then row.name:SetWidth(0) end
	if option.kind ~= "note" and option.kind ~= "addon" and option.kind ~= "section" then
		row:EnableMouse(true)
		tooltip(row, option)
	end
	BUILD[option.kind](row, option)
end

local function buildPage(page)
	page.frame = CreateFrame("Frame", nil, content)
	page.frame:SetPoint("TOPLEFT", content, "TOPLEFT", 0, 0)
	page.frame:SetWidth(_M.GetWidth(content))
	page.options = {}
	if page.build then page.build(page.options) end
	ForeverUI.Tweaks.Fill(page.id, page.options)
	for _, option in ipairs(page.options) do buildRow(option, page.frame) end
end

-- Puts a page's lines one under another: the search moves them to its own page and back
local function arrange(page)
	local y = 0
	for _, option in ipairs(page.options) do
		local row = option.row
		if row:GetParent() ~= page.frame then row:SetParent(page.frame) end
		row:ClearAllPoints()
		row:SetPoint("TOPLEFT", page.frame, "TOPLEFT", 0, -y)
		row:SetPoint("TOPRIGHT", page.frame, "TOPRIGHT", 0, -y)
		row:Show()
		y = y + (option.height or N.row)
	end
	page.height = math.max(1, y)
	page.frame:SetHeight(page.height)
end

function O.Refresh()
	local page = O.page
	if not (page and page.options) then return end
	for _, option in ipairs(page.options) do
		if option.show then option.show() end
		if option.usable then
			local on = option.usable()
			option.row:SetAlpha(on and 1 or 0.45)
			option.enable(on)
		end
	end
	O.paintApply()
end

local FOUND = { id = "found" }

local function open(page)
	if O.page and O.page ~= page then O.page.frame:Hide() end
	if not page.frame then buildPage(page) end
	arrange(page)
	O.page = page
	page.frame:Show()
	content:SetHeight(page.height)
	window.heading:SetText(page == FOUND and _G["SEARCH"] or T[page.id])
	local resets
	for _, option in ipairs(page.options) do
		if option.default ~= nil then resets = true end
	end
	Tpl.SetShown(window.defaults, resets and page ~= FOUND or false)
	for _, b in ipairs(rows) do b.paint() end
	scroll:UpdateScrollChildRect()
	scroll:SetVerticalScroll(0)
	local bar = _G["ForeverUIOptionsScrollScrollBar"]
	local range = math.max(0, page.height - _M.GetHeight(scroll))
	bar:SetMinMaxValues(0, range)
	bar:SetValue(0)
	Tpl.SetShown(bar, range > 0)
	O.Refresh()
end

function O.Select(id)
	for _, page in ipairs(PAGES) do
		if page.id == id then open(page) end
	end
end

-- The lines whose name or explanation holds the text
function O.Search(text)
	text = string.lower(string.gsub(text or "", "^%s*(.-)%s*$", "%1"))
	if string.len(text) < 2 then
		if O.page == FOUND then open(O.before or PAGES[1]) end
		return
	end
	if O.page ~= FOUND then O.before = O.page end
	if not FOUND.frame then buildPage(FOUND) end
	for _, option in ipairs(FOUND.options) do option.row:Hide() end
	FOUND.options = {}
	for _, page in ipairs(PAGES) do
		if not page.frame then
			buildPage(page)
			page.frame:Hide()
		end
		for _, option in ipairs(page.options) do
			local words = string.lower((option.label or "") .. " " .. (option.tip or "") .. " " .. (option.addon and option.addon.name or ""))
			if option.kind ~= "note" and option.kind ~= "section" and string.find(words, text, 1, true) then
				FOUND.options[_len(FOUND.options) + 1] = option
			end
		end
	end
	open(FOUND)
end

local function useDefaults()
	for _, option in ipairs(O.page.options) do
		local v = option.default
		if v ~= nil then
			if type(v) == "function" then v = v() end
			if v ~= nil then option.set(v) end
		end
	end
	O.Refresh()
end

local function category(f, i, page)
	local P = N.list
	local b = CreateFrame("Button", nil, f)
	b:SetWidth(P.width)
	b:SetHeight(P.row - 2)
	b:SetPoint("TOPLEFT", f, "TOPLEFT", P.x, P.y - (i - 1) * P.row)
	local function art(atlas)
		local t = _M.CreateTexture(b, nil, "BACKGROUND")
		ForeverUI.SetAtlas(t, atlas, true)
		t:SetHeight(21)
		t:SetPoint("LEFT", b, "LEFT", -6, 0)
		t:SetPoint("RIGHT", b, "RIGHT", 6, 0)
		t:Hide()
		return t
	end
	local active, hover = art("options_list_active"), art("options_list_hover")
	local text = _M.CreateFontString(b, nil, "ARTWORK", "GameFontNormal")
	text:SetPoint("LEFT", b, "LEFT", 10, 0)
	text:SetText(T[page.id])
	local over = false
	b.paint = function()
		local selected = O.page == page
		Tpl.SetShown(active, selected)
		Tpl.SetShown(hover, over and not selected)
		_M.SetFontObject(text, selected and GameFontHighlight or GameFontNormal)
	end
	_M.SetScript(b, "OnEnter", function() over = true b.paint() end)
	_M.SetScript(b, "OnLeave", function() over = false b.paint() end)
	_M.SetScript(b, "OnClick", function()
		PlaySound("igMainMenuOptionCheckBoxOn")
		window.search:SetText("")
		window.search:ClearFocus()
		O.Select(page.id)
	end)
	rows[_len(rows) + 1] = b
end

local function build()
	local f = CreateFrame("Frame", "ForeverUIOptions", UIParent)
	window = f
	O.window = f
	f:SetWidth(N.width)
	f:SetHeight(N.height)
	f:SetPoint("CENTER", UIParent, "CENTER", 0, 20)
	f:SetFrameStrata("DIALOG")
	f:SetToplevel(true)
	f:EnableMouse(true)
	f:SetMovable(true)
	_M.SetClampedToScreen(f, true)
	f:RegisterForDrag("LeftButton")
	_M.SetScript(f, "OnDragStart", f.StartMoving)
	_M.SetScript(f, "OnDragStop", f.StopMovingOrSizing)
	f:Hide()
	Tpl.Window(f, T.title)
	local close = CreateFrame("Button", nil, f, "UIPanelCloseButton")
	Tpl.CloseButton(close, f)
	close:SetFrameLevel(f:GetFrameLevel() + 12)
	_M.SetScript(close, "OnClick", function() f:Hide() end)
	-- without ShaguTweaks its pages have nothing to show
	local S = ForeverUI.Tweaks
	local shown = {}
	for _, page in ipairs(PAGES) do
		local own = page.build ~= nil
		if own or (page.id == "mods" and S.HasMods()) or (page.id ~= "mods" and S.There()) then shown[_len(shown) + 1] = page end
	end
	PAGES = shown
	for i, page in ipairs(PAGES) do category(f, i, page) end

	local search = CreateFrame("EditBox", "ForeverUIOptionsSearch", f)
	f.search = search
	search:SetWidth(N.list.width - 8)
	search:SetHeight(22)
	search:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", N.list.x, 24)
	_M.SetFontObject(search, GameFontHighlightSmall)
	search:SetAutoFocus(false)
	search:SetMaxLetters(30)
	search:SetTextInsets(8, 8, 0, 0)
	search:SetBackdrop({ bgFile = "Interface\\Tooltips\\UI-Tooltip-Background", edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
		edgeSize = 10, insets = { left = 2, right = 2, top = 2, bottom = 2 } })
	search:SetBackdropColor(0, 0, 0, 0.7)
	search:SetBackdropBorderColor(0.6, 0.5, 0.35)
	local hint = _M.CreateFontString(search, nil, "ARTWORK", "GameFontDisableSmall")
	hint:SetPoint("LEFT", search, "LEFT", 8, 0)
	hint:SetText(_G["SEARCH"])
	local writing = false
	local function paintHint() Tpl.SetShown(hint, not writing and search:GetText() == "") end
	_M.SetScript(search, "OnEditFocusGained", function() writing = true paintHint() end)
	_M.SetScript(search, "OnEditFocusLost", function() writing = false paintHint() end)
	_M.SetScript(search, "OnTextChanged", function(self)
		paintHint()
		if O.page then O.Search(self:GetText()) end
	end)
	_M.SetScript(search, "OnEnterPressed", function(self) self:ClearFocus() end)
	_M.SetScript(search, "OnEscapePressed", function(self)
		self:SetText("")
		self:ClearFocus()
	end)

	local P = N.page
	local pane = CreateFrame("Frame", nil, f)
	pane:SetPoint("TOPLEFT", f, "TOPLEFT", P.x, P.y)
	pane:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", P.right, P.bottom + (S.There() and N.foot or 0))
	local back = _M.CreateTexture(pane, nil, "BACKGROUND")
	_M.SetTexture(back, 0, 0, 0, 0.6)
	back:SetAllPoints(pane)
	Tpl.Inset(pane)
	f.heading = _M.CreateFontString(pane, nil, "ARTWORK", "GameFontHighlightLarge")
	f.heading:SetPoint("LEFT", pane, "TOPLEFT", N.label, -N.head / 2)
	f.defaults = ForeverUI.CreatePanelButton(pane, T.defaults, 110, 22, nil, "GameFontNormalSmall")
	f.defaults:SetPoint("RIGHT", pane, "TOPRIGHT", -14, -N.head / 2)
	_M.SetScript(f.defaults, "OnClick", useDefaults)
	local rule = _M.CreateTexture(pane, nil, "ARTWORK")
	ForeverUI.SetAtlas(rule, "options_horizontaldivider", true)
	rule:SetHeight(1)
	rule:SetPoint("TOPLEFT", pane, "TOPLEFT", 8, -N.head)
	rule:SetPoint("TOPRIGHT", pane, "TOPRIGHT", -8, -N.head)

	scroll = CreateFrame("ScrollFrame", "ForeverUIOptionsScroll", pane, "UIPanelScrollFrameTemplate")
	scroll:SetPoint("TOPLEFT", pane, "TOPLEFT", 2, -N.head - 4)
	scroll:SetPoint("BOTTOMRIGHT", pane, "BOTTOMRIGHT", -24, 6)
	content = CreateFrame("Frame", "ForeverUIOptionsScrollContent", scroll)
	content:SetWidth(N.width - P.x + P.right - 26)
	content:SetHeight(10)
	scroll:SetScrollChild(content)
	Tpl.BarAt(_G["ForeverUIOptionsScrollScrollBar"], scroll, 8, 0, 0)

	local apply = ForeverUI.CreatePanelButton(f, T.apply, 170, 24, nil, "GameFontNormal")
	apply:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", P.right, P.bottom - 2)
	_M.SetScript(apply, "OnClick", S.Apply)
	local note = _M.CreateFontString(f, nil, "ARTWORK", "GameFontHighlightSmall")
	note:SetPoint("RIGHT", apply, "LEFT", -12, 0)
	note:SetText(T.applyNote)
	O.paintApply = function()
		local pending = S.There() and S.Pending()
		Tpl.SetShown(apply, S.There() and true or false)
		if pending then apply:Enable() else apply:Disable() end
		Tpl.SetShown(note, pending or false)
	end
	S.changed = O.paintApply

	table.insert(UISpecialFrames, "ForeverUIOptions")
	_M.SetScript(f, "OnShow", function()
		PlaySound("igMainMenuOpen")
		O.Refresh()
	end)
	_M.SetScript(f, "OnHide", function()
		PlaySound("igMainMenuClose")
		CloseDropDownMenus()
		if S.Pending() then StaticPopup_Show("FOREVERUI_OPTIONS_APPLY") elseif S.staged then S.Discard() end
	end)
	O.Select("general")
end

O.paintApply = function() end

-- closed with changes that were not applied
StaticPopupDialogs["FOREVERUI_OPTIONS_APPLY"] = {
	text = T.applyAsk, button1 = YES, button2 = NO, timeout = 0, whileDead = 1, hideOnEscape = 1,
	OnAccept = function() ForeverUI.Tweaks.Apply() end,
	OnCancel = function() ForeverUI.Tweaks.Discard() end,
}

StaticPopupDialogs["FOREVERUI_OPTIONS_RESET"] = {
	text = T.resetConfirm, button1 = YES, button2 = NO, timeout = 0, whileDead = 1, hideOnEscape = 1,
	OnAccept = function()
		Layout.Reset()
		O.Refresh()
	end,
}

function O.Open(id)
	if not window then build() end
	if id then O.Select(id) end
	window:Show()
end

function O.Toggle(id)
	if window and window:IsShown() then window:Hide() else O.Open(id) end
end

-- the Esc menu, above Customize UI (GameMenu.lua places it)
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
ForeverUI.Tweaks.Adopt()

-- what was chosen before, once the saved settings are there
local watcher = CreateFrame("Frame")
_M.RegisterEvent(watcher, "PLAYER_ENTERING_WORLD")
_M.SetScript(watcher, "OnEvent", function()
	if db().hideMacroNames or db().hideHotkeys or db().hideGryphons then O.ApplyBars() end
	if db().rangeColor then O.ApplyRange() end
	if db().hideTargetOfTarget then O.ApplyTargetOfTarget() end
	O.ApplyOpacity()
	O.ApplyMinimap()
end)
end)
