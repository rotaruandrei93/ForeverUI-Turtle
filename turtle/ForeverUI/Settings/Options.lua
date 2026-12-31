ForeverUI_File(function() setfenv(1, ForeverUI_Env)
-- The settings window: DragonUI's panel (its categories, tabs, sections and controls: Panel.lua), arranged by
-- OptionsPlan.lua, with
-- what ForeverUI has to choose: its own options, those of its modules (Tweaks.lua), those of the game
-- that matter with it, and the addons it works with. What can take effect at once does; what needs a
-- reload is orange and waits in the footer.
-- Opened from the Esc menu, with /fui or /st.

local ForeverUI = ForeverUI or {}
_G.ForeverUI = ForeverUI

local Motion, K, S, P = ForeverUI.Motion, ForeverUI.Kit, ForeverUI.Tweaks, ForeverUI.Panel
local T, D = ForeverUI.OptionsTexts, ForeverUI.PanelTexts

local O = {}
ForeverUI.Options = O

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
	-- (one of them has a line break of its own)
	local o = { kind = kind, label = _G[name], tip = option.desc and (string.gsub(option.desc, "%s*\n%s*", " ")), note = option.requirement, client = option, id = name,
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

function O.ApplyKeys() placeText("HotKey", db().hideHotkeys, "TOPRIGHT", -5, -5) end

function O.ApplyBars()
	placeText("Name", db().hideMacroNames, "BOTTOM", 0, 2)
	O.ApplyKeys()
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
}
-- those whose windows Skins.lua, MailAddons.lua, MoreBars.lua and SwingExtras.lua look after. One that
-- comes under several folder names has them all.
local DRESSED = {
	{ name = "AtlasLoot", tip = D["Its loot window."], open = say("ATLASLOOT") },
	{ name = "Outfitter", tip = D["Its window beside the character sheet."], open = function()
		if not CharacterFrame:IsShown() then ToggleCharacter("PaperDollFrame") end
		if _G["OutfitterFrame"] then _G["OutfitterFrame"]:Show() end
	end },
	{ name = "TurtleMail", tip = D["Its pages and attachments in the mail window."] },
	{ name = "Postal", folders = { "Postal", "Postal-Returned", "Postal Returned" }, tip = D["Its pages and attachments in the mail window."] },
	{ name = "TrinketMenu", tip = D["Its buttons and its settings window."], open = function() if _G["TrinketMenu_OptFrame"] then _G["TrinketMenu_OptFrame"]:Show() end end },
	{ name = "LazyPig", folders = { "_LazyPig", "LazyPig" }, tip = D["Its settings window."], open = say("LAZYPIG") },
	{ name = "SuperCleveRoidMacros", folders = { "SuperCleveRoidMacros", "CleveRoidMacros", "SuperCleveRoidMacros-master", "SuperCleveRoidMacros-main" }, plain = true,
		tip = D["Its macros show icon, count, cooldown and range on every action button."] },
	{ name = "SP_SwingTimer", plain = true, tip = D["Not needed: /st and its macros work with ForeverUI's own swing bars. Switch it off to use those."] },
	{ name = "TWThreat", tip = D["Threat meter."] },
	{ name = "KLHThreatMeter", tip = D["Threat meter."] },
	{ name = "SW_Stats", tip = D["Damage meter."] },
	{ name = "SuperMacro", tip = D["Its macro window."], open = function() if _G["SuperMacroFrame"] then _G["SuperMacroFrame"]:Show() end end },
	{ name = "WIM", tip = D["Its conversations, history and settings."], open = function() if _G["WIM_Options"] then _G["WIM_Options"]:Show() end end },
	{ name = "DPSMate", tip = D["Damage meter."], open = function() if _G["DPSMate_ConfigMenu"] then _G["DPSMate_ConfigMenu"]:Show() end end },
	{ name = "crafty", tip = D["Its search bar under the profession window. What is typed there is searched in ForeverUI's list too."] },
	{ name = "MyRolePlay", tip = D["Its window beside the character sheet."] },
	{ name = "TurtleRP", tip = D["Its profile and directory windows."] },
	{ name = "NoteIt", tip = D["Its note window."] },
	{ name = "FlightMap", tip = D["Its flight time bar and settings window."] },
}

-- installed, enabled, why it cannot load
local function addonState(name)
	local found, _, _, enabled, loadable, reason = GetAddOnInfo(name)
	return found ~= nil and reason ~= "MISSING", truthy(enabled), not loadable and reason or nil
end

-- ------------------------------------------------------------------- Pages
-- A page is built from a list of options. Kinds: check, slider, menu, choice, button, addon, note;
-- "section" opens the box in which the following ones stand.

local function add(list, option)
	if option then list[_len(list) + 1] = option end
end

local function clients(list, keys)
	for _, key in ipairs(keys) do add(list, client(key)) end
end

local function takes(list, titles)
	for _, title in ipairs(titles) do S.Take(list, title) end
end

local function percentText(v) return math.floor(v + 0.5) .. "%" end
local function secondsText(v) return string.format("%.2f s", v) end

local function section(list, text) add(list, { kind = "section", text = text }) end

local function check(list, name, get, set, default, usable)
	add(list, { kind = "check", id = name, label = T[name], tip = T[name .. "Tip"], get = get, set = set, default = default, usable = usable })
end

-- one that is on only when chosen
local function wish(list, name, key, after, usable)
	check(list, name, function() return truthy(db()[key]) end, function(on)
		db()[key] = on or nil
		if after then after() end
	end, false, usable)
end

local function button(list, label, tip, click, usable, id)
	add(list, { kind = "button", id = id, label = label, tip = tip, click = click, usable = usable })
end

-- the size of something that can be moved
local function size(list, id, label)
	local element = ForeverUI_Movables.byID[id]
	if not element or not element.scale then return end
	add(list, { kind = "slider", id = id, label = label or element.label, min = 50, max = 200, step = 5, format = percentText,
		get = function() return element.scale.get() * 100 end,
		set = function(v) element.scale.set(v / 100) end, default = 100,
		usable = function() return not (ForeverUI.MainBar and ForeverUI.MainBar.Follows(id)) end })
end

local function edit()
	O.Close()
	ForeverUI.Mover.Hold(true)
end
local function bind() ForeverUI.KeyBind.Start() end

-- a question over this window, which has the same strata and may have been clicked to the front
local function ask(name, argument)
	local f = StaticPopup_Show(name, argument)
	if type(f) ~= "table" then return end
	if not f.foreverOver then
		f.foreverOver = true
		local hide = _M.GetScript(f, "OnHide")
		_M.SetScript(f, "OnHide", function(...)
			if hide then hide(_va(arg)) end
			f:SetFrameStrata("DIALOG")
		end)
	end
	f:SetFrameStrata("FULLSCREEN_DIALOG")
end

local function general(list)
	section(list, D["About"])
	add(list, { kind = "note", text = "|cffffd100ForeverUI|r |cffffffff" .. (GetAddOnMetadata("ForeverUI", "Version") or "") .. "|r" })
	add(list, { kind = "note", text = D["ForeverUI brings the interface of WoW Forever to Turtle WoW. It gives the whole game one look: action bars, unit frames, nameplates, minimap, bags, chat, quest tracker and every window."] })
	add(list, { kind = "note", text = D["Everything can be moved and resized, and each part can be set up or switched off here. Other addons are dressed in the same look."] })
	add(list, { kind = "note", text = string.format("|cffffd100/fui|r  %s      |cffffd100/fui move|r  %s      |cffffd100/kb|r  %s",
		D["open these settings"], D["move the interface"], D["bind keys"]) })
	section(list, D["UI Scale"])
	add(list, { kind = "slider", id = "scale", label = T.scale, tip = T.scaleTip, min = ForeverUI.Scale.min, max = ForeverUI.Scale.max,
		step = ForeverUI.Scale.step, format = percentText, release = true,
		get = ForeverUI.Scale.Get, set = ForeverUI.Scale.Set, default = ForeverUI.Scale.standard })
	if not _G["ForeverUI_OtherTweaks"] then
		add(list, { kind = "slider", id = "barScale", label = D["Action Bar Size"], tip = D["Of all action bars, the menu and the bag bar, on top of Interface Size."],
			min = ForeverUI.Scale.min, max = ForeverUI.Scale.max, step = ForeverUI.Scale.step, format = percentText, release = true,
			get = ForeverUI.Scale.GetBars, set = ForeverUI.Scale.SetBars, default = ForeverUI.Scale.standard })
	end
	add(list, { kind = "slider", id = "panelScale", label = D["Settings Window"], min = 60, max = 150, step = 5, format = percentText, release = true,
		get = function() return db().optionsScale or 100 end, set = function(v)
			db().optionsScale = v ~= 100 and v or nil
			O.Fit()
		end, default = 100 })
	section(list, D["Quick Actions"])
	if not _G["ForeverUI_OtherTweaks"] then button(list, D["Editor Mode"], T.moveNote, edit, nil, "editor") end
	button(list, D["Setup Window"], D["Bars, colors, frames, bags and size on one page, as at the first login."], function()
		O.Close()
		ForeverUI.Welcome.Open()
	end, nil, "setup")
	button(list, T.addonList, T.addonListTip, function()
		O.Close()
		ForeverUI.AddOnList.Open()
	end, nil, "addonList")
	if _G["OptionsFrame"] then
		button(list, T.game, T.gameTip, function()
			O.Close()
			ShowUIPanel(_G["OptionsFrame"])
		end, nil, "game")
	end
	button(list, T.reload, T.reloadNote, function() ReloadUI() end, nil, "reload")

	local L = ForeverUI.Layouts
	local some = function() return L.Chosen() ~= nil end
	section(list, D["Layout Presets"])
	add(list, { kind = "menu", label = T.layoutSaved, tip = T.layoutSavedTip, usable = some, fill = function()
		local lines = {}
		for _, name in ipairs(L.Names()) do lines[_len(lines) + 1] = { text = name, value = name } end
		return lines, L.Chosen()
	end, pick = function(name) L.chosen = name end })
	button(list, T.layoutSave, T.layoutSaveTip, function() ask("FOREVERUI_LAYOUT_SAVE") end)
	button(list, T.layoutLoad, T.layoutLoadTip, function() if some() then ask("FOREVERUI_LAYOUT_LOAD", L.Chosen()) end end, some)
	button(list, T.layoutDelete, T.layoutDeleteTip, function() if some() then ask("FOREVERUI_LAYOUT_DELETE", L.Chosen()) end end, some)
	button(list, T.layoutExport, T.layoutExportTip, function() L.Show(true) end)
	button(list, T.layoutImport, T.layoutImportTip, function() L.Show(false) end)

	section(list, D["Moving"])
	check(list, "snap", hiddenGet("noSnap"), hiddenSet("noSnap"), true)
	check(list, "grid", hiddenGet("noGrid"), hiddenSet("noGrid"), true)
	section(list, D["Everyday"])
	check(list, "motion", hiddenGet("noMotion"), hiddenSet("noMotion"), true)
	check(list, "dragons", hiddenGet("noDragons"), hiddenSet("noDragons", function() ForeverUI.Dragons.Apply() end), true)
	clients(list, { "HIDE_OUTDOOR_WORLD_STATE_TEXT", "SHOW_TUTORIALS" })
end

local function modules(list)
	section(list, D["Modules"])
	takes(list, { "Action Bar 6", "Action Bar 7", "Player Auras", "Target Auras", "Focus Frame", "World Map Window",
		"Addon Button Panel", "Improved Castbar", "Loss of Control Alert", "Turtle WoW Compatibility", "Skip Gossip Text" })
	S.Others(list)
end

local function enhancements(list)
	section(list, D["Range Indicator"])
	takes(list, { "Range Color", "Proc & Reactive Spell Highlights" })
	if not S.There() then
		check(list, "range", function() return truthy(db().rangeColor) end, function(on)
			db().rangeColor = on or nil
			O.ApplyRange()
		end, false)
	end
	section(list, D["Item Quality"])
	takes(list, { "Item Rarity Borders", "Item Rarity Glows" })
	section(list, D["Low HP Alert"])
	local U = ForeverUI.UnitExtras
	local on = function() return truthy(db().lowHealth) end
	wish(list, "lowHealth", "lowHealth", U.LowHealth)
	check(list, "lowHealthSound", hiddenGet("lowHealthQuiet"), hiddenSet("lowHealthQuiet"), true, on)
	add(list, { kind = "slider", id = "lowHealthAt", label = T.lowHealthAt, tip = T.lowHealthAtTip, min = 5, max = 90, step = 5, format = percentText,
		get = U.Threshold, set = function(v)
			db().lowHealthAt = v
			U.LowHealth()
		end, default = 35, usable = on })
	button(list, T.lowHealthTest, T.lowHealthTestTip, U.TestLowHealth)
	section(list, D["Personal Resource Display"])
	takes(list, { "Personal Resource Display", "Personal Resource Display Class Color" })
	for _, key in ipairs({ "Health", "Power" }) do local key = key;
		for _, way in ipairs({ "Width", "Height" }) do local way = way; local key, way = key, way
			local function frame() return _G["ShaguTweaksResource" .. key] end
			add(list, { kind = "slider", label = (key == "Health" and D["Health Bar"] or D["Power Bar"]) .. ": " .. D[way],
				min = way == "Width" and 64 or 18, max = way == "Width" and 600 or 80, step = 1,
				usable = function() return frame() ~= nil end,
				get = function() return frame() and math.floor(frame()["Get" .. way](frame()) + 0.5) or (way == "Width" and 127 or 18) end,
				set = function(v)
					local f = frame()
					if not f then return end
					local w, h = _M.GetWidth(f), _M.GetHeight(f)
					if way == "Width" then
						-- it grows to both sides
						local left, top = f:GetLeft() - (v - w) / 2, f:GetTop()
						ForeverUI_Movables.byID["resource" .. key].move(left, top)
						w = v
					else
						-- the power bar right under it makes room
						local under = _G["ShaguTweaksResourcePower"]
						if key == "Health" and under and math.abs(f:GetBottom() - under:GetTop()) < 8 then
							ForeverUI_Movables.byID.resourcePower.move(under:GetLeft(), under:GetTop() - (v - h))
						end
						h = v
					end
					ForeverUI_Movables.byID["resource" .. key].resize(w, h)
				end })
		end
	end
	takes(list, { "Totem Timers" })
	section(list, D["Level-Up"])
	local FX = ForeverUI.Effects
	check(list, "levelUp", hiddenGet("noLevelUp"), hiddenSet("noLevelUp", function()
		if ForeverUIDB.noLevelUp then FX.banner:Hide() end
	end), true)
	button(list, D["Try the Banner"], nil, function() FX.LevelUp(UnitLevel("player"), { 24, 18, 1 }) end)
	section(list, D["Tooltips"])
	clients(list, { "USE_UBERTOOLTIPS", "SHOW_GUILD_NAMES_ON_TOOLTIPS", "SHOW_NEWBIE_TIPS_TEXT" })
	S.Rest(list, "Tooltip", nil, true)
	section(list, D["Class Colors"])
	takes(list, { "Modern Class Colors", "Blue Shaman Class Colors" })
	section(list, D["Merchants"])
	wish(list, "autoRepair", "autoRepair")
	S.Rest(list, "Merchant", nil, true)
	section(list, D["Auto-Accept"])
	wish(list, "acceptFriends", "acceptFriends", ForeverUI.Services.Ask)
	wish(list, "acceptGuild", "acceptGuild", ForeverUI.Services.Ask)
	section(list, D["Macros"])
	S.Rest(list, "Macro", nil, true)
	-- what no other page has
	section(list, D["More"])
	list[_len(list) + 1] = { kind = "rest", category = "Interface" }
	list[_len(list) + 1] = { kind = "rest", category = "General" }
end

local function profiles(list)
	local P = ForeverUI.Profiles
	local some = function() return P.Chosen() ~= nil end
	section(list, D["Switch or Create Profile"])
	add(list, { kind = "menu", label = D["Select Profile"], tip = D["All settings and places under a name, for all your characters."], usable = some, fill = function()
		local lines = {}
		for _, name in ipairs(P.Names()) do lines[_len(lines) + 1] = { text = name, value = name } end
		return lines, P.Chosen()
	end, pick = function(name) P.chosen = name end })
	button(list, D["Save as Profile"], D["Keeps the settings you have now under a name."], function() ask("FOREVERUI_PROFILE_SAVE") end)
	button(list, D["Use the Chosen Profile"], D["The interface reloads."], function() if some() then ask("FOREVERUI_PROFILE_LOAD", P.Chosen()) end end, some)
	button(list, D["Delete Profile"], nil, function() if some() then ask("FOREVERUI_PROFILE_DELETE", P.Chosen()) end end, some)
	section(list, D["Reset"])
	button(list, D["Reset Positions"], T.resetTip, function() ask("FOREVERUI_OPTIONS_RESET") end)
	button(list, D["Reset All Settings"], nil, function() ask("FOREVERUI_OPTIONS_WIPE") end)
end

local FRAMES = {
	{ id = "general", name = D["Style"], build = function(list)
		local L, U = ForeverUI.UnitLook, ForeverUI.UnitExtras
		section(list, D["Style"])
		add(list, { kind = "choice", id = "look", label = T.look, tip = T.lookTip, values = L.styles,
			labels = { T.lookClassic, T.lookModern, T.compact }, default = "classic", get = L.Style, set = L.SetStyle, usable = L.Usable })
		takes(list, { "Unit Frame Portrait Style", "Unit Frame Big Health", "Unit Frame Class Colors" })
		check(list, "pvpBadge", hiddenGet("noPvpBadge"), hiddenSet("noPvpBadge", U.Badges), true)
		section(list, D["Health and Power"])
		clients(list, { "STATUS_BAR_TEXT" })
		check(list, "percent", function() return truthy(GetCVar("statusTextPercentage")) end, function(on)
			SetCVar("statusTextPercentage", on and "1" or "0")
			for _, name in ipairs({ "PlayerFrame", "PetFrame" }) do
				for _, bar in ipairs({ "HealthBar", "ManaBar" }) do
					if _G[name .. bar] then _G["TextStatusBar_UpdateTextString"](_G[name .. bar]) end
				end
			end
		end, false)
		check(list, "barMotion", hiddenGet("noBarMotion"), hiddenSet("noBarMotion"), true)
		takes(list, { "Unit Frame White Numbers", "Unit Frame Abbreviated Names", "Real Health Numbers", "Unit Frame Energy & Mana Tick",
			"Healing Predictions" })
	end },
	{ id = "player", name = D["Player"], build = function(list)
		section(list, D["Player"])
		size(list, "PlayerFrame", D["Scale"])
		takes(list, { "Hide Player Name", "Hide Player Frame Resources" })
	end },
	{ id = "target", name = D["Target"], build = function(list)
		section(list, D["Target"])
		size(list, "TargetFrame", D["Scale"])
		takes(list, { "Target Threat Percent" })
		section(list, D["More"])
		list[_len(list) + 1] = { kind = "rest", category = "Unit Frames" }
	end },
	{ id = "focus", name = D["Focus"], build = function(list)
		section(list, D["Focus"])
		size(list, "ShaguTweaksFocusFrame", D["Scale"])
		takes(list, { "Focus Frame" })
	end },
	{ id = "pet", name = D["Pet"], build = function(list)
		section(list, D["Pet"])
		size(list, "PetFrame", D["Scale"])
		takes(list, { "Hide Pet Unit Frame", "Pets Use Owner Class Color" })
	end },
	{ id = "tot", name = D["Target of Target"], build = function(list)
		section(list, D["Target of Target"])
		clients(list, { "SHOW_TARGET_OF_TARGET_TEXT", "TARGET_OF_TARGET_STATE_TEXT" })
		takes(list, { "Efficient Target of Target" })
	end },
	{ id = "party", name = D["Party"], build = function(list)
		section(list, D["Party"])
		wish(list, "partyBuffs", "partyBuffs", ForeverUI.UnitExtras.PartyBuffs)
		for i = 1, 4 do size(list, "PartyMemberFrame" .. i) end
	end },
	{ id = "raid", name = D["Raid"], build = function(list)
		section(list, D["Raid Frames"])
		size(list, "raidframe", D["Scale"])
	end },
}

local function nameplates(list)
	if ForeverUI.Effects.Plates then
		section(list, D["Nameplates"])
		check(list, "plates", hiddenGet("noPlates"), hiddenSet("noPlates", function() ForeverUI.Effects.Plates(not ForeverUIDB.noPlates) end), true)
		check(list, "plateMark", hiddenGet("noPlateMark"), hiddenSet("noPlateMark"), true)
		check(list, "plateCast", hiddenGet("noPlateCast"), hiddenSet("noPlateCast"), true)
	end
	section(list, D["Names"])
	clients(list, { "SHOW_PLAYER_NAMES", "SHOW_GUILD_NAMES", "SHOW_PLAYER_TITLES", "SHOW_PLAYER_CHALLENGES_TEXT", "SHOW_NPC_NAMES", "SHOW_OWN_NAME" })
end

local AURAS = {
	{ id = "player", name = D["Player"], build = function(list)
		section(list, D["Player"])
		clients(list, { "SHOW_BUFF_DURATION_TEXT" })
		list[_len(list) + 1] = { kind = "rest", category = "Player Auras" }
	end },
	{ id = "target", name = D["Target"], build = function(list)
		section(list, D["Target"])
		list[_len(list) + 1] = { kind = "rest", category = "Target Auras" }
	end },
}

local B = ForeverUI.Bars
local BARNAMES = { MultiBarBottomLeft = "bottomLeft", MultiBarBottomRight = "bottomRight", MultiBarRight = "right", MultiBarLeft = "right2",
	ShaguTweaksExtraActionBar6 = "bar6", ShaguTweaksExtraActionBar7 = "bar7" }

local ACTIONBARS = {
	{ id = "general", name = D["General"], build = function(list)
		local E = ForeverUI.Eagles
		section(list, D["Eagles and Vultures"])
		add(list, { kind = "choice", id = "statues", label = T.statues, tip = T.statuesTip, values = E.styles,
			labels = { T.faction, T.eagle, T.vulture, T.hidden }, default = "faction", get = E.Style, set = E.SetStyle })
		add(list, { kind = "slider", id = "statuesSize", label = T.statuesSize, tip = T.statuesSizeTip, min = 50, max = 150, step = 5, format = percentText,
			get = function() return E.Scale() * 100 end, set = function(v) E.SetScale(v / 100) end, default = 100,
			usable = function() return E.Style() ~= "hidden" end })
		section(list, D["Buttons"])
		clients(list, { "SHOW_MULTIBAR1_TEXT", "SHOW_MULTIBAR2_TEXT", "SHOW_MULTIBAR3_TEXT", "SHOW_MULTIBAR4_TEXT",
			"ALWAYS_SHOW_MULTIBARS_TEXT", "LOCK_ACTIONBAR_TEXT" })
		wish(list, "pressCast", "pressCast", ForeverUI.KeyBind.PressCast)
		if not S.There() then
			check(list, "cooldowns", hiddenGet("hideCooldowns"), hiddenSet("hideCooldowns"), true)
			check(list, "macros", hiddenGet("hideMacroNames"), hiddenSet("hideMacroNames", O.ApplyBars), true)
		end
		check(list, "keys", hiddenGet("hideHotkeys"), hiddenSet("hideHotkeys", O.ApplyKeys), true)
		button(list, D["KeyBind Mode"], T.bindTip, bind, nil, "keybind")
		list[_len(list) + 1] = { kind = "rest", category = "Action Bar", plain = true }
	end },
	{ id = "layout", name = D["Layout"], build = function(list)
		section(list, D["Main Bar"])
		for _, id in ipairs({ "MainMenuBar", "ForeverUIMenuPanel", "ForeverUIBagPanel" }) do size(list, id) end
		for _, row in ipairs(B.rows) do local row = row; local row = row
			local frame = B.frames[row[1]]
			if frame and _G[frame] then
				section(list, ForeverUI.MoverTexts[BARNAMES[frame]])
				size(list, frame, D["Scale"])
				for n, field in ipairs({ "count", "columns" }) do local n, field = n, field; local n, field = n, field
					add(list, { kind = "slider", label = n == 1 and D["Buttons Shown"] or D["Columns"], min = 1, max = 12, step = 1,
						get = function()
							local count, columns = B.Look(row)
							return n == 1 and count or columns
						end, set = function(v) B.SetLook(row, field, v) end, default = (n == 1 or not row[2]) and 12 or 1 })
				end
				local standard = string.find(row[1], "^MultiBarBottom") and 5 or B.gap
				add(list, { kind = "slider", label = D["Button Spacing"], min = 0, max = 20, step = 1, default = standard, get = function()
					local _, _, gap = B.Look(row)
					return gap or standard
				end, set = function(v) B.SetLook(row, "gap", v ~= standard and v or nil) end })
			end
		end
	end },
	{ id = "visibility", name = D["Visibility"], build = function(list)
		local Fading, N = ForeverUI.Fading, ForeverUI.MoverTexts
		section(list, T.fading)
		add(list, { kind = "note", text = T.fadingTip })
		for _, bar in ipairs(Fading.bars) do local bar = bar; local bar = bar
			if _G[bar[1]] then
				add(list, { kind = "menu", label = bar[3] or N[bar[2]], default = "always", get = function() return Fading.Get(bar[1]) end,
					set = function(rule) Fading.Set(bar[1], rule) end, fill = function()
						local lines = {}
						for _, rule in ipairs(Fading.rules) do lines[_len(lines) + 1] = { text = T["fade_" .. rule], value = rule } end
						return lines, Fading.Get(bar[1])
					end, pick = function(rule) Fading.Set(bar[1], rule) end })
			end
		end
		section(list, D["Fading"])
		for _, o in ipairs({ { "shown", "Visible Alpha" }, { "hidden", "Hidden Alpha" }, { "into", "Fade In Duration", true },
			{ "out", "Fade Out Duration", true }, { "wait", "Fade Out Delay", true } }) do local o = o; local o = o
			add(list, { kind = "slider", label = D[o[2]], min = 0, max = o[3] and 2 or 100, step = o[3] and 0.05 or 5,
				format = o[3] and secondsText or percentText, default = Fading.standard[o[1]] * (o[3] and 1 or 100),
				get = function() return Fading.Value(o[1]) * (o[3] and 1 or 100) end,
				set = function(v) Fading.SetValue(o[1], v / (o[3] and 1 or 100)) end })
		end
		takes(list, { "Mouseover Right", "Mouseover Right 2" })
	end },
}

local function additionalbars(list)
	section(list, D["Stance Bar"])
	size(list, "ShapeshiftBarFrame", D["Scale"])
	takes(list, { "Auto Stance" })
	section(list, D["Pet Bar"])
	size(list, "PetActionBarFrame", D["Scale"])
	takes(list, { "Pet Out of Mana Color" })
	section(list, D["Experience Bar"])
	takes(list, { "XP Bar Text" })
end

local CASTBARS = {
	{ id = "player", name = D["Player"], build = function(list)
		section(list, D["Player"])
		size(list, "castbar", D["Scale"])
		check(list, "castArt", hiddenGet("noCastArt"), hiddenSet("noCastArt", ForeverUI.Casting.Apply), true)
		add(list, { kind = "check", id = "castLate", label = D["Latency on the Cast Bar"], tip = D["A red end as long as your delay: a new spell can be started there."],
			get = function() return truthy(db().castLate) end, set = function(on) db().castLate = on or nil end, default = false,
			usable = function() return not db().noCastArt end })
		wish(list, "gcd", "gcd", ForeverUI.Casting.ApplyGCD)
		size(list, "ForeverUIGCD")
		takes(list, { "Cast Progress" })
	end },
	{ id = "target", name = D["Target"], build = function(list)
		section(list, D["Target"])
		takes(list, { "Enemy Castbars", "Enemy Castbars Scale" })
	end },
	{ id = "swing", name = D["Swing Timer"], build = function(list)
		section(list, D["Swing Timer"])
		takes(list, { "Swing Timer", "Wand Timer", "Castbar/Swing Timer Style" })
	end },
}

local function minimap(list)
	local M = ForeverUI.MinimapExtras
	section(list, D["Style"])
	takes(list, { "Minimap Scale", "Minimap Square" })
	wish(list, "roundMinimap", "roundMinimap", M.Corners, function()
		local st = S.There()
		return st and S.Config()[st.T["Minimap Square"]] == 1
	end)
	takes(list, { "Minimap Silver Border", "Minimap Darker Backdrops", "Minimap Clean" })
	section(list, D["Minimap"])
	check(list, "dial", hiddenGet("noDial"), hiddenSet("noDial", M.Place), true)
	check(list, "pingName", hiddenGet("noPingName"), hiddenSet("noPingName"), true)
	wish(list, "speed", "speed", M.Speed, M.KnowsSpeed)
	size(list, "ForeverUISpeed")
	takes(list, { "Farm Mode" })
	list[_len(list) + 1] = { kind = "rest", category = "Minimap & World Map", part = "Minimap", plain = true }
end

local function questtracker(list)
	local tracker = ForeverUI.ObjectiveTracker
	section(list, D["Quest Tracker"])
	size(list, "tracking", D["Scale"])
	add(list, { kind = "slider", id = "trackerFont", label = D["Font Size"], min = 9, max = 18, step = 1, get = function() return 12 + (db().trackerFont or 0) end,
		set = function(v)
			db().trackerFont = v ~= 12 and v - 12 or nil
			tracker.Look()
		end, default = 12 })
	add(list, { kind = "slider", id = "trackerHeight", label = D["Custom Height"], tip = D["Quests that do not fit are reached with the mouse wheel. 0: as high as needed."], min = 0, max = 700, step = 20,
		get = function() return db().trackerHeight or 0 end,
		set = function(v)
			db().trackerHeight = v > 0 and math.max(100, v) or nil
			tracker.Update()
		end, default = 0 })
	add(list, { kind = "check", id = "trackerHeader", label = D["Show Header Background"], get = hiddenGet("noTrackerHeader"), set = hiddenSet("noTrackerHeader", tracker.Look),
		default = true })
	check(list, "questColors", hiddenGet("noQuestColors"), hiddenSet("noQuestColors", function() tracker.Update() end), true)
	clients(list, { "AUTO_QUEST_WATCH_TEXT" })
end

local function chat(list)
	section(list, D["Chat"])
	clients(list, { "CHAT_LOCKED_TEXT", "SIMPLE_CHAT_TEXT", "REMOVE_CHAT_DELAY_TEXT", "GUILDMEMBER_ALERT", "CHAT_BUBBLES_TEXT",
		"PARTY_CHAT_BUBBLES_TEXT", "SHOW_LOOT_SPAM", "AUTO_JOIN_GUILD_CHANNEL", "PROFANITY_FILTER" })
	section(list, D["More"])
	list[_len(list) + 1] = { kind = "rest", category = "Chat & Social" }
end

local function micromenu(list)
	local M = ForeverUI.MicroMenu
	section(list, D["Micro Menu"])
	do
		add(list, { kind = "check", id = "grayMenu", label = D["Grayscale Icons"], get = function() return truthy(db().grayMenu) end, set = function(on)
			db().grayMenu = on or nil
			M.Look()
		end, default = false })
		add(list, { kind = "check", id = "latencyLine", label = D["Latency Line"], tip = D["The line under the last button: green, yellow or red."],
			get = hiddenGet("noLatency"), set = hiddenSet("noLatency", M.Look), default = true })
	end
end

local function bags(list)
	local G = ForeverUI.BagExtras
	section(list, D["Bags"])
	check(list, "newItems", hiddenGet("noNewItems"), hiddenSet("noNewItems", function() ForeverUI.NewItems.Apply() end), true)
	check(list, "unusable", hiddenGet("noUnusable"), hiddenSet("noUnusable", G.Paint), true)
	wish(list, "triage", "triage", G.Paint, function() return S.There() and true or false end)
	check(list, "owners", hiddenGet("noOwners"), hiddenSet("noOwners"), true)
	takes(list, { "Free Slot Count" })
end

local PANELS = {
	{ id = "character", name = D["Character"], build = function(list)
		section(list, D["Character"])
		clients(list, { "SHOW_CLOAK", "SHOW_HELM" })
		size(list, "durability")
	end },
	{ id = "worldmap", name = D["World Map"], build = function(list)
		section(list, D["World Map"])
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
		list[_len(list) + 1] = { kind = "rest", category = "Minimap & World Map", plain = true }
	end },
	{ id = "loot", name = D["Loot Window"], build = function(list)
		section(list, D["Loot"])
		clients(list, { "LOOT_AT_WINDOW_CURSOR_TEXT" })
		list[_len(list) + 1] = { kind = "rest", category = "Loot & Items", plain = true }
	end },
	{ id = "spellbook", name = D["Spellbook"], build = function(list) section(list, D["Spellbook"]) end },
	{ id = "mounts", name = D["Pets & Mounts"], build = function(list) section(list, D["Pets & Mounts"]) end },
}

local function controls(list)
	section(list, T.controls)
	clients(list, { "MOUSE_SENSITIVITY", "MOUSE_LOOK_SPEED", "MAX_FOLLOW_DIST", "AUTO_FOLLOW_SPEED", "CAMERA_FOLLOWING_STYLE", "CLICK_CAMERA_STYLE",
		"INVERT_MOUSE", "FOLLOW_TERRAIN", "HEAD_BOB", "WATER_COLLISION", "SMART_PIVOT", "CLICK_TO_MOVE",
		"GAMEFIELD_DESELECT_TEXT", "ASSIST_ATTACK", "AUTO_SELF_CAST_TEXT", "CLEAR_AFK", "BLOCK_TRADES" })
end

local function combat(list)
	section(list, T.combat)
	clients(list, { "SHOW_DAMAGE_TEXT", "LOG_PERIODIC_EFFECTS", "SHOW_PET_MELEE_DAMAGE", "SHOW_COMBAT_TEXT_TEXT", "COMBAT_TEXT_FLOAT_MODE_LABEL",
		"COMBAT_TEXT_SHOW_LOW_HEALTH_MANA_TEXT", "COMBAT_TEXT_SHOW_AURAS_TEXT", "COMBAT_TEXT_SHOW_AURA_FADE_TEXT",
		"COMBAT_TEXT_SHOW_COMBAT_STATE_TEXT", "COMBAT_TEXT_SHOW_DODGE_PARRY_MISS_TEXT", "COMBAT_TEXT_SHOW_RESISTANCES_TEXT",
		"COMBAT_TEXT_SHOW_REPUTATION_TEXT", "COMBAT_TEXT_SHOW_REACTIVES_TEXT", "COMBAT_TEXT_SHOW_FRIENDLY_NAMES_TEXT",
		"COMBAT_TEXT_SHOW_COMBO_POINTS_TEXT", "COMBAT_TEXT_SHOW_MANA_TEXT", "COMBAT_TEXT_SHOW_HONOR_GAINED_TEXT" })
end

local function addons(list)
	section(list, T.addons)
	add(list, { kind = "note", text = D["The check switches the addon itself on or off. Forever Look only changes how its windows look: each addon has its own switch."] })
	-- one list: what comes with the game, then what is installed, then the rest, each by name
	local rows = {}
	for _, a in ipairs(ADDONS) do
		if a.dll then add(list, { kind = "addon", addon = a, label = a.name, tip = T[a.text] }) else rows[_len(rows) + 1] = { a = a, tip = T[a.text], folder = a.name, there = addonState(a.name) } end
	end
	for _, a in ipairs(DRESSED) do
		local folder
		for _, name in ipairs(a.folders or { a.name }) do
			if not folder and addonState(name) then folder = name end
		end
		rows[_len(rows) + 1] = { a = a, tip = a.tip, folder = folder or a.name, there = folder ~= nil, look = not a.plain and a.name or nil }
	end
	table.sort(rows, function(x, y)
		if x.there ~= y.there then return x.there end
		return string.lower(x.a.name) < string.lower(y.a.name)
	end)
	for _, r in ipairs(rows) do
		add(list, { kind = "addon", addon = { name = r.folder, open = r.a.open, look = r.look }, label = r.a.name, tip = r.tip })
	end
	add(list, { kind = "check", label = D["Forever Look for All Other AddOns"], tip = D["Windows of addons not named here, when they use the game's standard frame. Takes effect after /reload."],
		get = function() return ForeverUI.More.Get("skinAddons") end, set = function(on) ForeverUI.More.Set("skinAddons", on and true or false) end, default = true })
end
do
	local names = {}
	for _, a in ipairs(DRESSED) do names[_len(names) + 1] = a.name end
	ForeverUI.Extras.Late(function() ForeverUI.Skins.Started(names) end)
end

-- What there is, by where it is declared: the files after More.lua add to these pages by their ids. Where
-- it all stands in the window is said by OptionsPlan.lua.
local SOURCES = {
	{ D["Core"], { { id = "general", name = D["General"], build = general }, { id = "modules", name = D["Modules"], build = modules },
		{ id = "enhancements", name = D["Enhancements"], build = enhancements }, { id = "profiles", name = D["Profiles"], build = profiles } } },
	{ D["Frames"], { { id = "unitframes", name = D["Unit Frames"], tabs = FRAMES }, { id = "nameplates", name = D["Nameplates"], build = nameplates },
		{ id = "auras", name = D["Auras"], tabs = AURAS } } },
	{ D["Bars"], { { id = "actionbars", name = D["Action Bars"], tabs = ACTIONBARS },
		{ id = "additionalbars", name = D["Additional Bars"], build = additionalbars }, { id = "castbars", name = D["Cast Bars"], tabs = CASTBARS } } },
	{ D["Interface"], { { id = "minimap", name = D["Minimap"], build = minimap }, { id = "questtracker", name = D["Quest Tracker"], build = questtracker },
		{ id = "chat", name = D["Chat"], build = chat }, { id = "micromenu", name = D["Micro Menu"], build = micromenu },
		{ id = "bags", name = D["Bags"], build = bags }, { id = "panels", name = D["Panels"], tabs = PANELS } } },
	{ D["Game"], { { id = "controls", name = T.controls, build = controls }, { id = "combat", name = T.combat, build = combat },
		{ id = "addons", name = T.addons, build = addons } } },
}

-- A view is what shows at once: a page, or one tab of it. Their options are listed at the first
-- opening, all of them: the search needs them, and the last page takes what no other has.
local Plan = ForeverUI.OptionsPlan
local GROUPS, PAGES, VIEWS = {}, {}, {}
function O.Views() return VIEWS end

-- What the files after More.lua declare for a page: under the heading they name, or under a new one
-- (only: no more than those with these headings)
local function extend(list, id, only)
	for _, group in ipairs(ForeverUI.More.pages[id] or {}) do local group = group; local group = group
	if not only or only[group.section] then
		local R, at = ForeverUI.More, nil
		for i, option in ipairs(list) do
			if option.kind == "section" then
				if at then break end
				if option.text == group.section then at = i end
			elseif at and option.kind == "rest" then
				-- what the modules bring can have headings of its own
				break
			end
			if at then at = i end
		end
		if not at then
			section(list, group.section)
			at = _len(list)
		end
		for _, o in ipairs(group.list) do local o = o; local o = o
			local kind, key, usable = o[1], o[2], o.usable
			local option = { kind = kind, id = kind ~= "button" and key or nil, label = o[3], tip = o[4], usable = group.usable and usable and function() return group.usable() and usable() end
				or usable or group.usable }
			if kind == "button" then
				option.click = key
			elseif o.cvar then
				-- one of the game: absent where the client does not know it
				if R.CVar(o.cvar) == nil then option = nil else
					option.get = function()
						local v = R.CVar(o.cvar)
						if kind == "check" then return truthy(v) end
						return (tonumber(v) or o[6]) * (o.times or 1)
					end
					option.set = function(v)
						if kind == "check" then v = v and "1" or "0" else v = tostring(v / (o.times or 1)) end
						pcall(_G["SetCVar"], o.cvar, v)
						if group.after then group.after(key, v) end
					end
					option.default = o[5]
				end
			else
				option.get = function() return R.Get(key) end
				option.set = function(v)
					R.Set(key, v)
					if group.after then group.after(key, v) end
				end
				option.default = o[5]
			end
			if option and kind == "slider" then
				option.min, option.max, option.step = o[6], o[7], o[8]
				local unit = o[9]
				if unit == "%" then option.format = percentText elseif unit then
					option.format = function(v) return string.format(o[8] < 1 and "%.1f %s" or "%d %s", v, unit) end
				end
			elseif option and kind == "choice" then
				option.values, option.labels = {}, {}
				for i, line in ipairs(o[6]) do option.values[i], option.labels[i] = line[1], line[2] end
			end
			if option then
				at = at + 1
				table.insert(list, at, option)
			end
		end
	end
	end
end

-- everything there is, by the page it is declared for: { path, name, options }
local function declared()
	local sources = {}
	S.Begin()
	for _, group in ipairs(SOURCES) do
		for _, page in ipairs(group[2]) do
			for _, view in ipairs(page.tabs or { page }) do
				local source = { path = page.tabs and page.id .. "/" .. view.id or page.id, page = page.id,
					name = page.name .. (page.tabs and " " .. view.name or ""), options = {} }
				view.build(source.options)
				extend(source.options, source.path)
				sources[_len(sources) + 1] = source
			end
		end
	end
	for _, source in ipairs(sources) do
		local list, heading = {}, nil
		for _, option in ipairs(source.options) do
			if option.kind == "rest" then
				S.Rest(list, option.category, option.part, option.plain)
			else
				list[_len(list) + 1] = option
			end
		end
		source.options = {}
		for _, option in ipairs(list) do
			if option.kind == "section" then
				heading = option.text
			else
				option.source, option.from = source, heading
				source.options[_len(source.options) + 1] = option
			end
		end
	end
	return sources
end

-- Every option at the place that OptionsPlan.lua gives it. What that does not know, as a module of
-- another addon, stays under its own heading, on the page nearest to it.
local function gather()
	local sources = declared()
	local st = S.There()
	local byID, byButton, byModule, placed = {}, {}, {}, {}
	for _, source in ipairs(sources) do
		for _, option in ipairs(source.options) do
			if option.id then byID[option.id] = option end
			if option.kind == "button" then byButton[option.label] = option end
			if option.module then byModule[option.module] = option end
		end
	end
	local function find(id) return st and byModule[st.T[id]] or byID[id] or byButton[D[id]] end
	-- what is named on its own is not for those that take the rest of a page
	local function claim(items)
		for _, item in ipairs(items) do
			local own = type(item) == "table" and item or nil
			local id = own and own[1] or item
			local option = string.sub(id, 1, 1) ~= "@" and not (own and own.twin) and find(id)
			if option then
				placed[option] = true
				if own then
					option.before = option.label
					option.label, option.tip = D[own[2]], own[3] and D[own[3]] or option.tip
					if option.module then S.names[option.module] = option.label end
				end
			end
		end
	end
	for _, group in ipairs(Plan.groups) do
		for p = 2, _len(group) do
			for _, view in ipairs(group[p].tabs or { group[p] }) do
				for i = 4, _len(view) do
					local section = view[i]
					if type(section) == "table" then
						local items = {}
						for n = 2, _len(section) do items[_len(items) + 1] = section[n] end
						claim(items)
						claim(section.more or {})
					end
				end
			end
		end
	end

	-- the options that an item stands for
	local function items(list, item, view)
		local id = type(item) == "table" and item[1] or item
		if string.sub(id, 1, 1) == "@" then
			local _, _, path, heading = string.find(id, "^@([^#]+)#?(.*)$")
			for _, source in ipairs(sources) do
				if source.path == path then
					for _, option in ipairs(source.options) do
						if not placed[option] and (heading == "" or option.from == D[heading] or option.from == T[heading]) then
							placed[option] = true
							list[_len(list) + 1] = option
						end
					end
				end
			end
			return
		end
		local option = find(id)
		if not option then return end
		if type(item) == "table" and item.twin then
			local copy = {}
			for k, v in pairs(option) do copy[k] = v end
			copy.twin, option = true, copy
			if item[2] then copy.label = D[item[2]] end
		end
		list[_len(list) + 1] = option
	end
	local function put(view, option, heading, words)
		option.view, option.heading = view, heading
		option.words = (words or "") .. " " .. (option.source and option.source.name or "")
		view.options[_len(view.options) + 1] = option
	end
	local function box(view, title, list, more, words)
		if _len(list) + _len(more) == 0 then return end
		-- one alone needs no fold
		if _len(more) == 1 then
			list[_len(list) + 1] = more[1]
			more = {}
		end
		view.options[_len(view.options) + 1] = { kind = "section", text = title }
		for _, option in ipairs(list) do put(view, option, title, words) end
		if _len(more) > 0 then
			local fold = { kind = "more", count = _len(more), alone = _len(list) == 0, key = view.page.id .. "/" .. view.id .. "/" .. title }
			view.options[_len(view.options) + 1] = fold
			for _, option in ipairs(more) do
				option.fold = fold
				put(view, option, title, words)
			end
		end
	end
	-- under the headings they come with
	local function rest(view, list)
		local at, title = {}, nil
		for i = 1, _len(list) + 1 do
			local option = list[i]
			if i > 1 and (not option or (option.from or D["More"]) ~= title) then
				box(view, title, at, {})
				at = {}
			end
			if option then
				title = option.from or D["More"]
				at[_len(at) + 1] = option
			end
		end
	end

	local byPath, links = {}, nil
	for g, group in ipairs(Plan.groups) do
		GROUPS[g] = { D[group[1]], {} }
		for p = 2, _len(group) do
			local plan = group[p]
			local page = { id = plan[1], name = D[plan[2]], about = plan[3] and D[plan[3]] }
			local views = {}
			for _, tab in ipairs(plan.tabs or { plan }) do
				local view = { id = tab[1], name = D[tab[2]], about = tab[3] and D[tab[3]], page = page, options = {}, plan = tab }
				byPath[plan.tabs and page.id .. "/" .. view.id or page.id] = view
				views[_len(views) + 1] = view
			end
			page.views = views
			table.insert(GROUPS[g][2], page)
			PAGES[_len(PAGES) + 1] = page
		end
	end
	for _, page in ipairs(PAGES) do
		for _, view in ipairs(page.views) do
			for i = 4, _len(view.plan) do
				local section = view.plan[i]
				local list, more = {}, {}
				if type(section) == "string" then
					items(list, section)
					rest(view, list)
				elseif section.links then
					links = { kind = "section", text = D[section[1]] }
					view.options[_len(view.options) + 1] = links
				else
					for n = 2, _len(section) do items(list, section[n]) end
					for _, item in ipairs(section.more or {}) do items(more, item) end
					local first = section.needs and find(section.needs)
					if first then
						for _, all in ipairs({ list, more }) do
							for _, option in ipairs(all) do
								local usable, why = option.usable, option.why
								option.usable = function() return first.get() and (not usable or usable()) end
								option.why = function() return not first.get() and string.format(T.needs, first.label) or why and why() end
							end
						end
					end
					box(view, D[section[1]], list, more, section.words)
				end
			end
		end
	end
	-- not in the plan
	for _, source in ipairs(sources) do
		local list = {}
		for _, option in ipairs(source.options) do
			if not placed[option] then list[_len(list) + 1] = option end
		end
		rest(byPath[Plan.rest[source.page] or Plan.last], list)
	end
	-- what the start page leads to
	for _, page in ipairs(PAGES) do
		for _, view in ipairs(page.views) do
			for i, option in ipairs(view.options) do
				if option == links then
					local at = i
					for _, link in ipairs(Plan.links) do
						local to = find(link[2])
						if to and to.view then
							at = at + 1
							table.insert(view.options, at, { kind = "link", label = D[link[1]], to = to })
						end
					end
					links = nil
				end
			end
		end
	end
	-- a tab with nothing in it, as without the modules, is none
	for _, page in ipairs(PAGES) do
		local shown = {}
		for _, view in ipairs(page.views) do
			if _len(view.options) > 0 then
				shown[_len(shown) + 1] = view
				VIEWS[_len(VIEWS) + 1] = view
			end
		end
		page.view = shown[1] or page.views[1]
		page.tabs = _len(shown) > 1 and shown or nil
	end
end

-- what is folded away stays so until it is asked for
function O.Unfolded(fold)
	local open = db().optionsOpen
	return open and open[fold.key] or false
end
function O.Fold(fold, away)
	local d = db()
	d.optionsOpen = d.optionsOpen or {}
	d.optionsOpen[fold.key] = not away or nil
end

-- ------------------------------------------------------------------- Controls
-- BUILD[kind](cell, option) gives the control and sets
--   option.show()        reads the value again
--   option.enable(on), option.mark(on): waiting for the reload
--   option.wide          a line of its own; option.fit(width) then gives its height

local BUILD = {}
local window, scroll, content

local function changed() O.Refresh() end

function BUILD.check(cell, option)
	local b = P.Check(cell, option.label, option.tip, function(on)
		option.set(on)
		changed()
	end)
	b:SetPoint("TOPLEFT", cell, "TOPLEFT", 0, 0)
	option.show = function() b.Set(option.get()) end
	option.enable, option.mark, option.wide, option.fit = b.Enable, b.Late, true, b.Fit
	_M.SetScript(b, "OnEnter", function()
		b.Over(true)
		local why = option.why and option.why()
		if why or option.note then P.Tip(b, option.label, { { why, 1, 0.3, 0.3 }, { option.note, 1, 0.3, 0.3 } }, "ANCHOR_CURSOR") end
	end)
	_M.SetScript(b, "OnLeave", function()
		b.Over(false)
		GameTooltip:Hide()
	end)
	return b
end

-- the explanation of what is not a check box comes with the mouse, as in DragonUI
local function explain(control, option)
	for _, frame in ipairs(control.hover) do local frame = frame
		local enter, leave = _M.GetScript(frame, "OnEnter"), _M.GetScript(frame, "OnLeave")
		_M.SetScript(frame, "OnEnter", function(...)
			if enter then enter(_va(arg)) end
			local why = option.why and option.why()
			if option.tip or why or option.note or option.label ~= option.shownLabel then
				P.Tip(control, option.label, { { option.tip }, { why, 1, 0.3, 0.3 }, { option.note, 1, 0.3, 0.3 } })
			end
		end)
		_M.SetScript(frame, "OnLeave", function(...)
			if leave then leave(_va(arg)) end
			GameTooltip:Hide()
		end)
	end
end

-- a label too long for its place
local function short(option, width)
	local text = K.Wrap(option.label, 12, width, 1)
	option.shownLabel = text
	return text
end

function BUILD.slider(cell, option)
	local s = P.Slider(cell, { label = short(option, P.cell), min = option.min, max = option.max, step = option.step, format = option.format,
		release = option.release, change = function(v)
			option.set(v)
			changed()
		end })
	s:SetPoint("TOPLEFT", cell, "TOPLEFT", 0, 0)
	option.show = function() s.Set(option.get()) end
	option.enable, option.mark = s.Enable, s.Late
	explain(s, option)
	return s
end

local function drop(cell, option, fill, pick)
	local d = P.Drop(cell, short(option, P.cell - 6), fill, function(v)
		pick(v)
		changed()
	end)
	d:SetPoint("TOPLEFT", cell, "TOPLEFT", 0, 0)
	option.show, option.enable, option.mark = d.Set, d.Enable, d.Late
	explain(d, option)
	return d
end

function BUILD.menu(cell, option) return drop(cell, option, option.fill, option.pick) end

function BUILD.choice(cell, option)
	local lines = {}
	for i, v in ipairs(option.values) do lines[i] = { text = option.labels[i], value = v } end
	return drop(cell, option, function() return lines, option.get() end, option.set)
end

function BUILD.color(cell, option)
	local c = P.Color(cell, short(option, P.cell - 48), option.get, function(v)
		option.set(v)
		changed()
	end)
	c:SetPoint("TOPLEFT", cell, "TOPLEFT", 0, -6)
	option.show, option.enable, option.mark = c.Set, c.Enable, c.Late
	explain(c, option)
	return c
end

function BUILD.button(cell, option)
	local changing = type(option.text) == "function"
	local function text() return changing and option.text() or option.label end
	local b = P.Button(cell, text(), function()
		option.click()
		if changing then changed() end
	end, 130)
	b:SetPoint("TOPLEFT", cell, "TOPLEFT", 0, -6)
	if changing then option.show = function() b.SetLabel(text()) end end
	option.enable = b.Able
	option.shownLabel = not changing and option.label or nil
	explain(b, option)
	return b
end

-- leads to an option of another page
function BUILD.link(cell, option)
	local b = CreateFrame("Button", nil, cell)
	b:SetPoint("TOPLEFT", cell, "TOPLEFT", 0, 0)
	b:SetPoint("BOTTOMRIGHT", cell, "BOTTOMRIGHT", 0, 2)
	local back = P.Art(b, "options_list_hover", "BACKGROUND", true)
	back:SetAllPoints(b)
	back:Hide()
	local name, path = K.Text(b, 12, P.gold), K.Text(b, 11, P.gray)
	name:SetPoint("TOPLEFT", b, "TOPLEFT", 8, -5)
	path:SetPoint("TOPLEFT", b, "TOPLEFT", 8, -19)
	option.half = function(width)
		name:SetText((K.Wrap(option.label, 12, width - 14, 1)))
		path:SetText((K.Wrap(O.Path(option.to), 11, width - 14, 1)))
	end
	_M.SetScript(b, "OnEnter", function()
		back:Show()
		name:SetTextColor(P.white[1], P.white[2], P.white[3])
	end)
	local function leave()
		back:Hide()
		name:SetTextColor(P.gold[1], P.gold[2], P.gold[3])
	end
	_M.SetScript(b, "OnLeave", leave)
	_M.SetScript(b, "OnHide", leave)
	_M.SetScript(b, "OnClick", function()
		PlaySound("igMainMenuOptionCheckBoxOn")
		O.Go(option.to.view, option.to)
	end)
	return b
end

-- "6 more settings": what only some need, under the others
function BUILD.more(cell, option)
	local b = CreateFrame("Button", nil, cell)
	b:SetPoint("TOPLEFT", cell, "TOPLEFT", 0, 0)
	local arrow = _M.CreateTexture(b, nil, "ARTWORK")
	arrow:SetWidth(16)
	arrow:SetHeight(16)
	arrow:SetPoint("LEFT", b, "LEFT", 5, 0)
	local text = K.Text(b, 12, P.gray)
	text:SetPoint("LEFT", b, "LEFT", 30, 0)
	option.wide = true
	option.fit = function()
		local open = O.Unfolded(option)
		_M.SetTexture(arrow, "Interface\\Buttons\\UI-" .. (open and "Minus" or "Plus") .. "Button-Up")
		text:SetText(open and D["Fewer settings"] or string.format(option.alone and D["Show %d settings"] or D["%d more settings"], option.count))
		b:SetWidth(30 + math.ceil(K.Measure(text:GetText(), 12)) + 10)
		return 26
	end
	_M.SetScript(b, "OnEnter", function() text:SetTextColor(P.white[1], P.white[2], P.white[3]) end)
	_M.SetScript(b, "OnLeave", function() text:SetTextColor(P.gray[1], P.gray[2], P.gray[3]) end)
	_M.SetScript(b, "OnClick", function()
		PlaySound("igMainMenuOptionCheckBoxOn")
		O.Fold(option, O.Unfolded(option))
		O.Show(O.view, scroll.At())
	end)
	return b
end

function BUILD.note(cell, option)
	local text = K.Text(cell, 11, P.gray)
	text:SetPoint("TOPLEFT", cell, "TOPLEFT", 0, -4)
	text:SetJustifyV("TOP")
	option.wide = true
	option.fit = function(width)
		local s, lines = K.Wrap(option.text, 11, width, 9)
		text:SetWidth(width)
		text:SetText(s)
		return lines * 12 + 10
	end
	return cell
end

local GREEN, RED = { 0.35, 0.80, 0.35 }, { 1, 0.3, 0.3 }

function BUILD.addon(cell, option)
	local a = option.addon
	local b
	if a.dll then
		b = CreateFrame("Frame", nil, cell)
		local name = K.Text(b, 12, P.white)
		name:SetPoint("TOPLEFT", b, "TOPLEFT", 30, -8)
		name:SetText(option.label)
		local desc = K.Text(b, 11, P.gray)
		desc:SetPoint("TOPLEFT", b, "TOPLEFT", 30, -23)
		desc:SetJustifyV("TOP")
		option.fit = function(width)
			b:SetWidth(width)
			local text, lines = K.Wrap(option.tip, 11, width - 200, 3)
			desc:SetWidth(width - 200)
			desc:SetText(text)
			return 29 + lines * 12
		end
	else
		b = P.Check(cell, option.label, option.tip, function(on)
			if on then EnableAddOn(a.name) else DisableAddOn(a.name) end
			option.show()
		end)
		-- its text ends before the buttons
		option.fit = function(width) return b.Fit(width - 260) end
	end
	b:SetPoint("TOPLEFT", cell, "TOPLEFT", 0, 0)
	b:SetHeight(28)
	option.wide = true
	local open = a.open and P.Button(b, T.settings, function()
		O.Close()
		a.open()
	end, 90)
	if open then open:SetPoint("TOPRIGHT", cell, "TOPRIGHT", -4, -4) end
	local Sk = ForeverUI.Skins
	local look = a.look and P.Button(b, D["Forever Look"], function()
		Sk.SetLooks(a.look, not Sk.Looks(a.look))
		option.show()
	end, 136)
	if look then look:SetPoint("TOPRIGHT", cell, "TOPRIGHT", -100, -4) end
	local state = K.Text(b, 11, P.gray, "RIGHT")
	option.show = function()
		local text, color
		local x = -6
		if a.dll then
			local there = a.dll()
			text, color = there and T.dll or T.dllMissing, there and GREEN or P.gray
		else
			local installed, enabled, reason = addonState(a.name)
			b.Set(enabled and installed)
			b.Enable(installed)
			b:EnableMouse(installed)
			local loaded = truthy(IsAddOnLoaded(a.name))
			if not installed then
				text, color = T.missing, P.gray
			elseif loaded == enabled then
				text, color = loaded and T.loaded or T.off, loaded and GREEN or RED
			elseif enabled and reason and reason ~= "DISABLED" then
				-- without what it needs: the client says what is missing
				text, color = _G["ADDON_" .. reason] or reason, RED
			else
				text, color = (enabled and T.loaded or T.off) .. " - " .. T.afterReload, P.gold
			end
			if open then
				if loaded then open:Show() else open:Hide() end
			end
			x = -246
			if look then
				if installed then look:Show() else look:Hide() end
				look.SetLabel(D["Forever Look"] .. ": " .. (Sk.Looks(a.look) and T.loaded or T.off))
				if loaded and enabled and Sk.Waiting(a.look) then text, color = T.loaded .. " - " .. T.afterReload, P.gold end
			end
			if not installed then x = -6 end
		end
		state:ClearAllPoints()
		state:SetPoint("TOPRIGHT", cell, "TOPRIGHT", x, -9)
		state:SetText(text)
		state:SetTextColor(color[1], color[2], color[3])
	end
	return b
end

-- ------------------------------------------------------------------- One view: boxes with their controls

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
	if type(v) == "table" then return math.abs(now[1] - v[1]) + math.abs(now[2] - v[2]) + math.abs(now[3] - v[3]) > 0.01 end
	return now ~= v
end

local function useDefault(option)
	if not differs(option) or option.usable and not option.usable() then return false end
	option.set(default(option))
	return true
end

local function buildView(view, parent)
	view.frame = CreateFrame("Frame", nil, parent or content)
	local box
	for _, option in ipairs(view.options) do
		if option.kind == "section" then
			box = P.Box(view.frame, option.text)
			option.box = box
		else
			local cell = CreateFrame("Frame", nil, box or view.frame)
			option.row = cell
			option.control = BUILD[option.kind](cell, option)
			-- found by the search
			local glow = P.Art(cell, "options_list_hover", "BACKGROUND", true)
			glow:SetPoint("TOPLEFT", cell, "TOPLEFT", -6, 0)
			glow:SetPoint("BOTTOMRIGHT", cell, "BOTTOMRIGHT", 6, 0)
			glow:Hide()
			option.glow = glow
		end
	end
end

-- Puts the controls in their boxes, as many beside each other as fit, and the boxes under each other
local INSIDE = 12
local function arrange(view, width)
	local y, box, x, top, line = 0, nil, 0, 0, 0
	local room = width - INSIDE * 2
	local function close()
		if box then
			local h = top + line + 10
			box:SetHeight(h)
			y = y + h + 12
		end
	end
	for _, option in ipairs(view.options) do
		if option.kind == "section" then
			close()
			box, x, top, line = option.box, 0, 28, 0
			box:ClearAllPoints()
			box:SetPoint("TOPLEFT", view.frame, "TOPLEFT", 0, -y)
			box:SetWidth(width)
		else
			local cell, w, h = option.row, nil, nil
			local away = option.fold and not O.Unfolded(option.fold)
			if away then
				cell:Hide()
			else
			cell:Show()
			if option.half then
				-- two beside each other
				w, h = math.floor((room - 8) / 2), 36
				option.half(w)
			elseif option.wide then
				w, h = room, option.fit(room)
			else
				w, h = _M.GetWidth(option.control), option.kind == "button" and 32 or _M.GetHeight(option.control) + 4
			end
			if x > 0 and (option.wide or x + w > room) then
				x, top, line = 0, top + line, 0
			end
			cell:SetWidth(w)
			cell:SetHeight(h)
			if option.wide then option.control:SetHeight(h) end
			cell:ClearAllPoints()
			cell:SetPoint("TOPLEFT", box, "TOPLEFT", INSIDE + x, -top)
			option.top = y + top
			line = math.max(line, h)
			x = option.wide and room + 1 or x + w + (option.kind == "button" and 10 or option.half and 8 or 2)
			end
		end
	end
	close()
	view.height = math.max(1, y)
	view.frame:SetWidth(width)
	view.frame:SetHeight(view.height)
end

-- ------------------------------------------------------------------- Footer and refresh

local function footer()
	local count = S.There() and S.Pending() or 0
	local f = window.footer
	if count > 0 then
		f.text:SetText(count == 1 and T.pendingOne or string.format(T.pendingMany, count))
		f:Show()
		window.hint:Hide()
	else
		f:Hide()
		window.hint:Show()
	end
end

local function readAgain(view)
	for _, option in ipairs(view.options) do
		if option.show then option.show() end
		if option.usable and option.enable then option.enable(option.usable() and true or false) end
		if option.late and option.mark then option.mark(option.late() and true or false) end
	end
end
-- the small windows of single pages, by page
local SMALL = {}
function O.Refresh()
	for _, small in pairs(SMALL) do
		if small:IsShown() then readAgain(small.view) end
	end
	local view = O.view
	if not (view and view.frame and window:IsShown()) then return end
	readAgain(view)
	footer()
end

-- ------------------------------------------------------------------- Going from page to page

local FOUND = { id = "found", count = 0, rows = {}, heads = {} }
local tabs = {}

local function contentWidth()
	return _M.GetWidth(window) - 2 * P.margin.side - 198 - 44
end

local SIZE = { 920, 700, 760, 1400, 1000 }        -- width, height, least width, most
local TABPAD = 14
local function tabWidth(view) return math.ceil(K.Measure(view.name, 12)) end
-- the narrowest window with all tabs of every page in it
local function leastWidth()
	local most = SIZE[3]
	for _, page in ipairs(PAGES) do
		if page.tabs then
			local w = 2 * P.margin.side + 198 + 36
			for _, view in ipairs(page.tabs) do w = w + tabWidth(view) + TABPAD + 2 end
			most = math.max(most, w)
		end
	end
	return math.min(most, SIZE[4])
end

-- the tabs over a page that has some; where the page itself begins under the title
local function showTabs(page)
	for _, b in ipairs(tabs) do b:Hide() end
	local x = 0
	-- closer together where the window is narrow
	local pad, words = 40, 0
	for _, view in ipairs(page.tabs or {}) do words = words + tabWidth(view) end
	if page.tabs then pad = math.max(TABPAD, math.min(40, math.floor((_M.GetWidth(window) - 2 * P.margin.side - 198 - 36 - words) / _len(page.tabs)) - 2)) end
	for i, view in ipairs(page.tabs or {}) do local view = view; local view = view
		if not view.button then
			view.button = P.Tab(window.body, view.name, function() O.Show(view) end)
			tabs[_len(tabs) + 1] = view.button
		end
		view.button:ClearAllPoints()
		view.button:SetPoint("TOPLEFT", window.body, "TOPLEFT", 8 + x, -58)
		view.button:SetFrameLevel(window.body:GetFrameLevel() + 3)
		view.button:SetWidth(tabWidth(view) + pad)
		view.button.Select(page.view == view)
		view.button:Show()
		x = x + _M.GetWidth(view.button) + 2
	end
	if page.tabs then window.line:Show() else window.line:Hide() end
	scroll:ClearAllPoints()
	scroll:SetPoint("TOPLEFT", window.body, "TOPLEFT", 6, page.tabs and -92 or -58)
	scroll:SetPoint("BOTTOMRIGHT", window.body, "BOTTOMRIGHT", -24, 8)
end

-- the height of the window inside, by its anchors: 1.12 knows the size of a scroll frame a frame later
local function fitScroll(view, tabbed)
	scroll:SetHeight(_M.GetHeight(window) - P.margin.top - P.margin.bottom - (tabbed and 92 or 58) - 8)
	scroll.Fit(view.height)
end

function O.Show(view, at)
	P.Shut()
	local page = view.page
	if O.view and O.view.frame and O.view ~= view then O.view.frame:Hide() end
	if not view.frame then buildView(view) end
	O.page, O.view, page.view = page, view, view
	showTabs(page)
	local width = contentWidth()
	content:SetWidth(width)
	arrange(view, width)
	view.frame:ClearAllPoints()
	view.frame:SetPoint("TOPLEFT", content, "TOPLEFT", 0, 0)
	view.frame:Show()
	window.heading:SetText(page.name)
	window.about:SetText((K.Wrap(view.about or page.about or "", 11, width - 100, 1)))
	local resets
	for _, option in ipairs(view.options) do
		if option.default ~= nil then resets = true end
	end
	if resets then window.defaults:Show() else window.defaults:Hide() end
	for _, group in ipairs(GROUPS) do
		for _, p in ipairs(group[2]) do p.row.Select(p == page) end
	end
	fitScroll(view, page.tabs)
	scroll.To(at or 0)
	O.Refresh()
end

-- id of a page, "page/tab", or one of the windows before this one
function O.Select(id)
	id = Plan.former[id] or id
	for _, view in ipairs(VIEWS) do
		local page = view.page
		if page.id == id and page ~= O.page or page.id .. "/" .. view.id == id and view ~= O.view then
			O.Show(page.id == id and page.view or view)
			return
		end
	end
end

-- ------------------------------------------------------------------- Search
-- A list of what holds the text; a click goes there

local function result(i)
	local b = FOUND.rows[i]
	if b then return b end
	b = CreateFrame("Button", nil, FOUND.frame)
	b:SetHeight(36)
	local back = P.Art(b, "options_list_hover", "BACKGROUND", true)
	back:SetAllPoints(b)
	back:Hide()
	b.label = K.Text(b, 12, P.gold)
	b.label:SetPoint("TOPLEFT", b, "TOPLEFT", 10, -5)
	b.path = K.Text(b, 11, P.off, "RIGHT")
	b.path:SetPoint("TOPRIGHT", b, "TOPRIGHT", -10, -6)
	b.desc = K.Text(b, 11, P.gray)
	b.desc:SetPoint("TOPLEFT", b, "TOPLEFT", 10, -20)
	_M.SetScript(b, "OnEnter", function() back:Show() end)
	_M.SetScript(b, "OnLeave", function() back:Hide() end)
	_M.SetScript(b, "OnHide", function() back:Hide() end)
	_M.SetScript(b, "OnClick", function()
		PlaySound("igMainMenuOptionCheckBoxOn")
		O.Go(b.view, b.option)
	end)
	FOUND.rows[i] = b
	return b
end

-- where an option stands, to read
function O.Path(option)
	local view = option.view
	return view.page.name .. (view.page.tabs and " / " .. view.name or "") .. (option.heading and option.heading ~= view.name and option.heading ~= view.page.name and " / " .. option.heading or "")
end

function O.Go(view, option)
	O.quiet = true
	window.search:SetText("")
	window.search:ClearFocus()
	O.quiet = nil
	if option.fold then O.Fold(option.fold, false) end
	O.Show(view)
	scroll.To(math.max(0, option.top - 40))
	option.glow:Show()
	Motion.Tween(option.glow, "alpha", 1, 0, 2.2, function(t, v) t:SetAlpha(v) end, function(t) t:Hide() end)
end

local function lower(text) return string.lower(text or "") end

-- How well an option answers what is looked for: 0 best, nil not at all. Every word has to be found,
-- in any order, or the word the texts use for it.
local function rank(option, text, words)
	if option.id and Plan.first[text] == option.id then return 0 end
	local label = lower(option.label)
	local first = string.find(label, text, 1, true)
	-- the beginning of a word before its middle: "move" is not first of all "remove"
	if first == 1 then return 1 end
	if first and not string.find(string.sub(label, first - 1, first - 1), "%w") then return 2 end
	local view = option.view
	local place = lower((option.heading or "") .. " " .. view.page.name .. " " .. (view.name or "") .. " " .. (option.words or "") .. " " .. (option.before or ""))
	local tip = lower(option.tip)
	local best = 3
	for _, word in ipairs(words) do local word = word;
		local other = Plan.words[word]
		local function there(where) return string.find(where, word, 1, true) or other and string.find(where, other, 1, true) end
		if there(label) then
		elseif there(place) then best = math.max(best, 4)
		elseif there(tip) then best = 5
		else return nil end
	end
	return best
end

function O.Search(text)
	if O.quiet then return end
	text = lower(string.gsub(text or "", "^%s*(.-)%s*$", "%1"))
	if string.len(text) < 2 then
		if O.page == FOUND then O.Show(O.before or VIEWS[1]) end
		return
	end
	if O.page ~= FOUND then O.before = O.view end
	P.Shut()
	if not FOUND.frame then FOUND.frame, FOUND.view, FOUND.page, FOUND.options = CreateFrame("Frame", nil, content), FOUND, FOUND, {} end
	local width, y, n = contentWidth(), 0, 0
	local words, hits = {}, {}
	string.gsub(text, "%S+", function(word) words[_len(words) + 1] = word end)
	for _, view in ipairs(VIEWS) do
		for _, option in ipairs(view.options) do
			-- each once: at the place that is its own
			local how = option.label and option.view and not option.twin and rank(option, text, words)
			if how then hits[_len(hits) + 1] = { option = option, at = how * 10000 + _len(hits) } end
		end
	end
	table.sort(hits, function(a, b) return a.at < b.at end)
	for _, hit in ipairs(hits) do
		local option = hit.option
		n = n + 1
		local b = result(n)
		b.view, b.option = option.view, option
		b.label:SetText(option.label)
		b.path:SetText(O.Path(option))
		local tip = option.tip and option.tip ~= "" and K.Wrap(option.tip, 11, width - 20, 1) or ""
		b.desc:SetText(tip)
		b:SetWidth(width)
		b:SetHeight(tip ~= "" and 36 or 24)
		b:ClearAllPoints()
		b:SetPoint("TOPLEFT", FOUND.frame, "TOPLEFT", 0, -y)
		b:Show()
		y = y + _M.GetHeight(b) + 2
	end
	for i = n + 1, _len(FOUND.rows) do FOUND.rows[i]:Hide() end
	FOUND.count, FOUND.height = n, math.max(1, y)
	if O.view and O.view ~= FOUND and O.view.frame then O.view.frame:Hide() end
	O.page, O.view = FOUND, FOUND
	showTabs(FOUND)
	content:SetWidth(width)
	FOUND.frame:SetWidth(width)
	FOUND.frame:SetHeight(FOUND.height)
	FOUND.frame:SetPoint("TOPLEFT", content, "TOPLEFT", 0, 0)
	FOUND.frame:Show()
	window.heading:SetText(n > 0 and string.format(T.found, n) or T.foundNone)
	window.about:SetText(n > 0 and D["Click one to go there."] or D["Try another or a shorter word."])
	window.defaults:Hide()
	for _, page in ipairs(PAGES) do page.row.Select(false) end
	fitScroll(FOUND)
	scroll.To(0)
end

StaticPopupDialogs["FOREVERUI_OPTIONS_PAGE"] = {
	text = D["Set everything on this page back to its default? Other pages stay as they are."], button1 = YES, button2 = NO, timeout = 0, whileDead = 1, hideOnEscape = 1,
	OnAccept = function() O.PageDefaults() end,
}

function O.PageDefaults()
	for _, option in ipairs(O.view.options) do useDefault(option) end
	O.Refresh()
end

-- ------------------------------------------------------------------- The window

local function resized()
	db().optionsSize = { math.floor(_M.GetWidth(window) + 0.5), math.floor(_M.GetHeight(window) + 0.5) }
	local at = scroll.At()
	if O.page == FOUND then O.Search(window.search:GetText()) elseif O.view then O.Show(O.view, at) end
	O.Fit()
end

local function build()
	gather()
	local f = P.Window("ForeverUIOptions", "ForeverUI " .. (GetAddOnMetadata("ForeverUI", "Version") or ""))
	window = f
	O.window = f
	f:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
	_M.SetScript(f.close, "OnClick", function() O.Close() end)

	-- the list
	local list = CreateFrame("Frame", nil, f.inset)
	list:SetWidth(197)
	list:SetPoint("TOPLEFT", f.inset, "TOPLEFT", 1, -2)
	list:SetPoint("BOTTOMLEFT", f.inset, "BOTTOMLEFT", 1, 2)
	local y = 0
	for i, group in ipairs(GROUPS) do
		local banner = P.Banner(list, i - math.floor((i - 1) / 3) * 3, group[1])
		banner:SetPoint("TOPLEFT", list, "TOPLEFT", 0, -y)
		y = y + 32
		for _, page in ipairs(group[2]) do local page = page; local page = page
			page.row = P.Row(list, page.name, function()
				O.quiet = true
				f.search:SetText("")
				f.search:ClearFocus()
				O.quiet = nil
				if O.page ~= page then O.Show(page.view) end
			end)
			page.row:SetPoint("TOPLEFT", list, "TOPLEFT", 7, -y)
			page.row:SetHeight(19)
			y = y + 19
		end
		y = y + 5
	end
	-- the list has no scroll bar of its own
	local least = y + 6 + P.margin.top + P.margin.bottom
	local narrow = leastWidth()
	f:SetMinResize(narrow, least)
	f:SetMaxResize(SIZE[4], SIZE[5])
	local saved = db().optionsSize or SIZE
	f:SetWidth(math.max(narrow, math.min(SIZE[4], saved[1])))
	f:SetHeight(math.max(least, math.min(SIZE[5], saved[2])))

	-- the page
	local body = CreateFrame("Frame", nil, f.inset)
	f.body = body
	body:SetPoint("TOPLEFT", list, "TOPRIGHT", 6, 0)
	body:SetPoint("BOTTOMRIGHT", f.inset, "BOTTOMRIGHT", -4, 2)
	f.heading = K.Text(body, 20, P.white)
	f.heading:SetPoint("TOPLEFT", body, "TOPLEFT", 9, -9)
	f.about = K.Text(body, 11, P.gray)
	f.about:SetPoint("TOPLEFT", body, "TOPLEFT", 9, -33)
	local rule = P.Divider(body)
	rule:SetPoint("TOPLEFT", body, "TOPLEFT", 0, -50)
	rule:SetPoint("TOPRIGHT", body, "TOPRIGHT", 0, -50)
	f.line = P.Divider(body)
	f.line:SetPoint("TOPLEFT", body, "TOPLEFT", 6, -84)
	f.line:SetPoint("TOPRIGHT", body, "TOPRIGHT", -24, -84)
	f.defaults = P.Button(body, D["Reset This Page"], function() ask("FOREVERUI_OPTIONS_PAGE") end, 96)
	f.defaults:SetPoint("TOPRIGHT", body, "TOPRIGHT", -8, -16)
	scroll = P.Scroll(body, "ForeverUIOptionsScroll")
	content = scroll.child
	f.scroll = scroll

	f.search = P.Search("ForeverUIOptionsSearch", f, 350, D["Search settings..."], function(text)
		if O.page then O.Search(text) end
	end)
	f.search:SetPoint("BOTTOMRIGHT", f.inset, "TOPRIGHT", 0, 9)
	f.search:SetFrameLevel(f:GetFrameLevel() + 5)

	-- the footer
	local shut = P.Button(f, _G["CLOSE"], function() O.Close() end, 96)
	shut:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -20, 14)
	local left
	if not _G["ForeverUI_OtherTweaks"] then
		left = P.Button(f, D["Move the Interface"], edit, 110)
		left:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 20, 14)
	end
	local keys = P.Button(f, D["Set Key Bindings"], bind, 110)
	if left then keys:SetPoint("LEFT", left, "RIGHT", 6, 0) else keys:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 20, 14) end
	f.hint = K.Text(f, 10, P.off)
	f.hint:SetPoint("LEFT", keys, "RIGHT", 14, 0)
	f.hint:SetText(_G["ForeverUI_OtherTweaks"] and "" or T.moveHint)
	local wait = CreateFrame("Frame", nil, f)
	f.footer = wait
	wait:SetPoint("LEFT", keys, "RIGHT", 14, 0)
	wait:SetPoint("RIGHT", shut, "LEFT", -14, 0)
	wait:SetHeight(22)
	local apply = P.Button(wait, T.apply, S.Apply, 120)
	apply:SetPoint("RIGHT", wait, "RIGHT", 0, 0)
	local discard = P.Button(wait, T.discard, function()
		S.Discard()
		O.Refresh()
	end, 90)
	discard:SetPoint("RIGHT", apply, "LEFT", -6, 0)
	wait.text = K.Text(wait, 11, { 1, 0.6, 0.1 })
	wait.text:SetPoint("LEFT", wait, "LEFT", 0, 0)
	wait.text:SetPoint("RIGHT", discard, "LEFT", -8, 0)
	wait.text:SetHeight(24)
	wait:Hide()
	P.Grip(f, resized)

	table.insert(UISpecialFrames, "ForeverUIOptions")
	_M.SetScript(f, "OnShow", function()
		PlaySound("igMainMenuOpen")
		O.Refresh()
	end)
	_M.SetScript(f, "OnHide", function()
		PlaySound("igMainMenuClose")
		P.Shut()
		f:StopMovingOrSizing()
		if S.There() and S.Pending() > 0 then StaticPopup_Show("FOREVERUI_OPTIONS_APPLY") elseif S.staged then S.Discard() end
	end)
	O.Show(VIEWS[1])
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

-- Everything as after the first installation, but for the saved layouts and what is only known
-- about the player's characters
local KEEP = ForeverUI.Profiles.KEEP
function O.Wipe()
	local config = _G["ShaguTweaks_config"] or {}
	for key in pairs(config) do config[key] = nil end
	for key, value in pairs(ForeverUIDB) do
		if not KEEP[key] then ForeverUIDB[key] = nil end
	end
	S.staged = nil
	ReloadUI()
end

StaticPopupDialogs["FOREVERUI_OPTIONS_WIPE"] = {
	text = D["Set all options of ForeverUI back to their defaults? Saved layouts are kept. The interface reloads."],
	button1 = YES, button2 = NO, timeout = 0, whileDead = 1, hideOnEscape = 1, OnAccept = function() O.Wipe() end,
}

-- on a very big interface the window itself stays smaller: the way back must be on screen
function O.Fit()
	if not window then return end
	window:SetScale(math.min((db().optionsScale or 100) / 100, _M.GetHeight(UIParent) / (_M.GetHeight(window) + 16),
		_M.GetWidth(UIParent) / (_M.GetWidth(window) + 16)))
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

-- ------------------------------------------------------------------- Beside the window they are for
-- The settings of a bag or of the bank in a small window of their own, to see at once what they do.
-- { page of the declarations, headings, title, where the others are }
local PARTS = {
	bags = { "bags", { D["One Window"], D["Bag Sort"], D["Position"] }, D["Bags"] },
	bank = { "bags", { D["Bank"] }, D["Bank"], "bags/bank" },
}
local function buildSmall(id)
	local part = PARTS[id]
	local f = P.Window("ForeverUISettings_" .. id, part[3], true)
	SMALL[id] = f
	f.inset:SetBackdrop(nil)
	f.inset:ClearAllPoints()
	f.inset:SetPoint("TOPLEFT", f, "TOPLEFT", 12, -30)
	f.inset:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -30, 44)
	local s = P.Scroll(f.inset, "ForeverUISettings_" .. id .. "Scroll")
	s:SetPoint("TOPLEFT", f.inset, "TOPLEFT", 0, 0)
	local only, view = {}, { options = {} }
	for _, heading in ipairs(part[2]) do only[heading] = true end
	extend(view.options, part[1], only)
	f.view = view
	-- two controls beside each other
	local width = 2 * (P.cell + 2) + INSIDE * 2
	buildView(view, s.child)
	view.frame:SetPoint("TOPLEFT", s.child, "TOPLEFT", 0, 0)
	arrange(view, width)
	f:SetWidth(width + 42)
	f:SetHeight(math.min(view.height, 500) + 74)
	s.child:SetWidth(width)
	-- (in numbers: the client knows the size of what only hangs between others a moment later)
	s:SetWidth(width)
	s:SetHeight(math.min(view.height, 500))
	s.Fit(view.height)
	local all = P.Button(f, D["All Settings"], function()
		f:Hide()
		O.Open(part[4] or "bags/bags")
	end, 130)
	all:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -16, 14)
	local back = P.Button(f, D["Defaults"], function()
		for _, option in ipairs(view.options) do useDefault(option) end
		O.Refresh()
	end, 110)
	back:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 16, 14)
	_M.SetScript(f.close, "OnClick", function() f:Hide() end)
	table.insert(UISpecialFrames, f:GetName())
	_M.SetScript(f, "OnShow", function()
		PlaySound("igMainMenuOpen")
		O.Refresh()
		s.Fit(view.height)
	end)
	_M.SetScript(f, "OnHide", function()
		P.held = nil
		PlaySound("igMainMenuClose")
		P.Shut()
		f:StopMovingOrSizing()
	end)
	_M.SetScript(f, "OnDragStart", function()
		f.stays = true
		f:StartMoving()
	end)
	_M.SetScript(f, "OnUpdate", function()
		-- it goes with the window it is for
		if not (f.gear and f.gear:IsVisible()) then f:Hide() return end
		-- which can grow under it: then, when the slider is let go, once to the far end of the screen
		if f.stays or P.held then return end
		local q, k = _M.GetEffectiveScale(f.gear:GetParent()), _M.GetEffectiveScale(f)
		local host = f.gear:GetParent()
		local a, b, l, r = host:GetLeft(), host:GetRight(), f:GetLeft(), f:GetRight()
		if a and l and a * q < r * k - 1 and b * q > l * k + 1 then
			f.stays = true
			local W, w = _M.GetWidth(UIParent), _M.GetWidth(f) * f:GetScale()
			local right = (a + b) * q / 2 < W * _M.GetEffectiveScale(UIParent) / 2
			local y = f:GetTop()
			f:ClearAllPoints()
			f:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", (right and W - w - 4 or 4) / f:GetScale(), y)
		end
	end)
	return f
end

-- opens or closes it beside the window that the button belongs to, on the side with room
function O.Small(id, gear)
	local f = SMALL[id] or buildSmall(id)
	if f:IsShown() then f:Hide() return end
	for _, other in pairs(SMALL) do other:Hide() end
	f.gear, f.stays = gear, nil
	local W, H = _M.GetWidth(UIParent), _M.GetHeight(UIParent)
	local k = math.min((db().optionsScale or 100) / 100, H / (_M.GetHeight(f) + 16), W / (_M.GetWidth(f) + 16))
	f:SetScale(k)
	local host = gear:GetParent()
	local q = _M.GetEffectiveScale(host) / _M.GetEffectiveScale(UIParent)
	local left, right, top = host:GetLeft() * q, host:GetRight() * q, host:GetTop() * q
	local w, h = _M.GetWidth(f) * k, _M.GetHeight(f) * k
	local x = right + 8
	if x + w > W then x = left - 8 - w end
	if x < 0 then x = left > W - right and 0 or W - w end
	f:ClearAllPoints()
	f:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", x / k, math.max(h + 4, math.min(H - 4, top)) / k)
	f:Show()
end

-- the red button with the gear, as large as the cross; beside: the button at its right
local gears = {}
function O.Gear(id, host, beside)
	local b = gears[id]
	if not b then
		b = CreateFrame("Button", "ForeverUIGear_" .. id, UIParent)
		gears[id] = b
		b:SetWidth(24)
		b:SetHeight(24)
		b:SetNormalTexture("Interface\\AddOns\\ForeverUI\\art\\skin\\bag-gear")
		local shine = ForeverUI.AtlasEntry("redbutton-highlight")
		b:SetHighlightTexture(shine[1], "ADD")
		if b:GetHighlightTexture() then ForeverUI.SetAtlas(b:GetHighlightTexture(), "redbutton-highlight", true) end
		_M.SetScript(b, "OnClick", function(self)
			GameTooltip:Hide()
			O.Small(id, self)
		end)
		_M.SetScript(b, "OnEnter", function(self)
			GameTooltip:SetOwner(self, "ANCHOR_TOP")
			GameTooltip:SetText(T.settings, 1, 1, 1)
			GameTooltip:Show()
		end)
		_M.SetScript(b, "OnLeave", function() GameTooltip:Hide() end)
	end
	if not host then b:Hide() return end
	b:SetParent(host)
	b:SetFrameLevel(host:GetFrameLevel() + 22)
	b:ClearAllPoints()
	b:SetPoint("TOPRIGHT", beside, "TOPLEFT", 1, 0)
	b:Show()
	return b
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

-- what was chosen before, once the client has made its frames
local watcher = CreateFrame("Frame")
_M.RegisterEvent(watcher, "PLAYER_ENTERING_WORLD")
_M.SetScript(watcher, "OnEvent", function()
	if db().hideHotkeys then O.ApplyKeys() end
	if S.There() then return end
	if db().hideMacroNames then O.ApplyBars() end
	if db().rangeColor then O.ApplyRange() end
end)
end)
