ForeverUI_File(function() setfenv(1, ForeverUI_Env)
-- Keys, right on the buttons: point at a button and press the key it shall have. And, when wanted,
-- abilities that go off as the key goes down instead of when it is let go.
-- After DragonUI's keybinding.lua and keypress.lua.

local ForeverUI = ForeverUI or {}
_G.ForeverUI = ForeverUI

local B = {}
ForeverUI.KeyBind = B

local X, K, T = ForeverUI.Extras, ForeverUI.Kit, ForeverUI.OptionsTexts
local db = X.DB

-- names of the buttons -> names of their commands
local COMMANDS = {
	{ "ActionButton", "ACTIONBUTTON", 12 }, { "BonusActionButton", "ACTIONBUTTON", 12 },
	{ "MultiBarBottomLeftButton", "MULTIACTIONBAR1BUTTON", 12 }, { "MultiBarBottomRightButton", "MULTIACTIONBAR2BUTTON", 12 },
	{ "MultiBarRightButton", "MULTIACTIONBAR3BUTTON", 12 }, { "MultiBarLeftButton", "MULTIACTIONBAR4BUTTON", 12 },
	{ "PetActionButton", "BONUSACTIONBUTTON", 10 }, { "ShapeshiftButton", "SHAPESHIFTBUTTON", 10 },
	{ "ShaguTweaksExtraActionBar6Button", "STBAR6BUTTON", 12 }, { "ShaguTweaksExtraActionBar7Button", "STBAR7BUTTON", 12 },
}

local pane, over
local veils = {}
B.veils = veils

local function keyText(command)
	local one, two = GetBindingKey(command)
	local text = one and GetBindingText(one, "KEY_") or ""
	if two then text = text .. "\n" .. GetBindingText(two, "KEY_") end
	return text
end

local function paint()
	for _, v in ipairs(veils) do v.text:SetText(keyText(v.command)) end
	if over then
		pane.line:SetText(string.format("|cffffd100%s|r   %s", GetBindingText(over.command, "BINDING_NAME_"),
			string.gsub(keyText(over.command), "\n", ", ")))
	else
		pane.line:SetText(pane.note or "")
	end
end

-- the key with what is held down, as the client writes it
local function whole(key)
	if IsShiftKeyDown() then key = "SHIFT-" .. key end
	if IsControlKeyDown() then key = "CTRL-" .. key end
	if IsAltKeyDown() then key = "ALT-" .. key end
	return key
end

function B.Press(key)
	if key == "ESCAPE" then
		if not over then return B.Stop(false) end
		local one, two = GetBindingKey(over.command)
		if one then SetBinding(one) end
		if two then SetBinding(two) end
		paint()
		return
	end
	if not over or not key or key == "UNKNOWN" or key == "SHIFT" or key == "CTRL" or key == "ALT" then return end
	key = whole(key)
	local before = GetBindingAction(key)
	pane.note = nil
	if before and before ~= "" and before ~= over.command then
		pane.note = string.format(T.bindTaken, GetBindingText(before, "BINDING_NAME_"))
	end
	local one, two = GetBindingKey(over.command)
	if key == one or key == two then return end
	-- the two newest are kept
	if one and two then SetBinding(two) end
	SetBinding(key, over.command)
	PlaySound("igMainMenuOptionCheckBoxOn")
	paint()
	if pane.note then pane.line:SetText(pane.line:GetText() .. "   |cffff6b5c" .. pane.note .. "|r") end
	pane.note = nil
end

local MOUSE = { MiddleButton = "BUTTON3", Button4 = "BUTTON4", Button5 = "BUTTON5" }

local function veil(button, command)
	local v = CreateFrame("Button", nil, pane.all)
	v:SetFrameLevel(pane.all:GetFrameLevel() + 2)
	v:SetAllPoints(button)
	_M.RegisterForClicks(v, "AnyUp")
	v:EnableMouseWheel(true)
	K.Panel(v, { 0.05, 0.05, 0.02, 0.72 }, K.color.bronze)
	v.text = K.Text(v, 10, K.color.gold, "CENTER")
	v.text:SetPoint("CENTER", v, "CENTER", 0, 0)
	_M.SetScript(v, "OnEnter", function(self)
		over = self
		self:SetBackdropBorderColor(1, 0.82, 0, 1)
		paint()
	end)
	_M.SetScript(v, "OnLeave", function(self)
		if over == self then over = nil end
		self:SetBackdropBorderColor(0.46, 0.36, 0.14, 1)
		paint()
	end)
	_M.SetScript(v, "OnClick", function(self, which) if MOUSE[which] then B.Press(MOUSE[which]) end end)
	_M.SetScript(v, "OnMouseWheel", function(self, delta) B.Press(delta > 0 and "MOUSEWHEELUP" or "MOUSEWHEELDOWN") end)
	v.button, v.command = button, command
	veils[_len(veils) + 1] = v
	return v
end

local function build()
	pane = CreateFrame("Frame", "ForeverUIKeyBind", UIParent)
	B.pane = pane
	pane:SetFrameStrata("FULLSCREEN_DIALOG")
	pane:SetPoint("TOP", UIParent, "TOP", 0, -90)
	K.Size(pane, 520, 118)
	-- the frame and the buttons of the other windows
	local look = ForeverUI.Templates.Window(pane, T.bind)
	_M.SetTexture(look.background, 0.1216, 0.1176, 0.1294, 0.96)
	pane:EnableMouse(true)
	pane:Hide()
	local help = K.Text(pane, 11, K.color.white, "CENTER")
	help:SetPoint("TOP", pane, "TOP", 0, -32)
	help:SetWidth(490)
	help:SetText(T.bindHelp)
	pane.line = K.Text(pane, 12, K.color.white, "CENTER")
	pane.line:SetPoint("BOTTOM", pane, "BOTTOM", 0, 40)
	local save = ForeverUI.Panel.Button(pane, T.bindSave, function() B.Stop(true) end, 130)
	save:SetPoint("BOTTOMRIGHT", pane, "BOTTOM", -4, 11)
	local drop = ForeverUI.Panel.Button(pane, _G["CANCEL"], function() B.Stop(false) end, 130)
	drop:SetPoint("BOTTOMLEFT", pane, "BOTTOM", 4, 11)
	-- takes the keyboard, and holds the veils: on top of every bar, whatever hides it
	pane.all = CreateFrame("Frame", nil, pane)
	pane.all:SetFrameStrata("FULLSCREEN")
	pane.all:EnableKeyboard(true)
	_M.SetScript(pane.all, "OnKeyDown", function(self, key) B.Press(key) end)
	_M.SetScript(pane, "OnHide", function() if B.active then B.Stop(false) end end)
end

function B.Start()
	if B.active then return end
	if UnitAffectingCombat("player") then
		UIErrorsFrame:AddMessage(ERR_NOT_IN_COMBAT, 1, 0.1, 0.1, 1)
		return
	end
	if ForeverUI.Options and ForeverUI.Options.Close then ForeverUI.Options.Close() end
	if not pane then build() end
	B.active, over, pane.note = true, nil, nil
	pane:Show()
	for _, row in ipairs(COMMANDS) do
		for i = 1, row[3] do
			local button = _G[row[1] .. i]
			if button then
				local v
				for _, other in ipairs(veils) do if other.button == button then v = other end end
				v = v or veil(button, row[2] .. i)
				-- an empty button is hidden, its bar is not
				local parent = button:GetParent()
				local shown = parent and parent:IsVisible() and button:GetLeft()
				if row[1] == "ActionButton" and BonusActionBarFrame:IsShown() then shown = nil end
				if row[1] == "ShapeshiftButton" and i > (GetNumShapeshiftForms() or 0) then shown = nil end
				X.Shown(v, shown)
			end
		end
	end
	paint()
end

function B.Stop(keep)
	if not B.active then return end
	B.active = nil
	local set = GetCurrentBindingSet()
	if keep then SaveBindings(set) else LoadBindings(set) end
	over = nil
	pane:Hide()
	PlaySound("igMainMenuClose")
end

_G["SLASH_FOREVERUIBIND1"] = "/kb"
_G["SLASH_FOREVERUIBIND2"] = "/keybind"
SlashCmdList["FOREVERUIBIND"] = function() if B.active then B.Stop(false) else B.Start() end end

-- ------------------------------------------------------------------- As the key goes down
-- The client's own functions: pressed and let go in one, the button stays down a moment to be seen.
-- ClassicAPI brings the same as a setting of the game: then that one is used.

local FLASH = 0.12
local CVAR = "ActionButtonUseKeyDown"
local function native()
	local ok, value = pcall(GetCVar, CVAR)
	return ok and value ~= nil
end
local down = {}
local flash = CreateFrame("Frame")
flash:Hide()
_M.SetScript(flash, "OnUpdate", function(self)
	local any
	for button, at in pairs(down) do
		if GetTime() >= at then
			down[button] = nil
			if button:GetButtonState() == "PUSHED" then button:SetButtonState("NORMAL") end
		else
			any = true
		end
	end
	if not any then self:Hide() end
end)

-- name of the client's function without Down or Up; button(arguments); own(arguments): not now
local function quick(name, find, own)
	local press, release = _G[name .. "Down"], _G[name .. "Up"]
	if not press or not release then return end
	local done = {}
	_G[name .. "Down"] = function(a, b)
		press(a, b)
		local button = find(a, b)
		if not button or not db().pressCast or native() or (own and own(a, b)) then return end
		release(a, b)
		done[button] = true
		button:SetButtonState("PUSHED")
		down[button] = GetTime() + FLASH
		flash:Show()
	end
	_G[name .. "Up"] = function(a, b, c)
		local button = find(a, b)
		if button and done[button] then
			done[button] = nil
			return
		end
		release(a, b, c)
	end
end

quick("ActionButton", function(id) return _G[(BonusActionBarFrame:IsShown() and "BonusActionButton" or "ActionButton") .. id] end,
	-- the keys that cast on oneself say so only when they are let go
	function(id) return GetBindingKey("SELFACTIONBUTTON" .. id) ~= nil end)
quick("MultiActionButton", function(bar, id) return _G[bar .. "Button" .. id] end)
quick("PetActionButton", function(id) return _G["PetActionButton" .. id] end)

function B.PressCast()
	if native() then SetCVar(CVAR, db().pressCast and "1" or "0") end
end
X.Late(function() if db().pressCast then B.PressCast() end end)

-- ------------------------------------------------------------------- The search of the key bindings window
-- Turtle's looks for the names of the commands; here also for the keys on them: "shift-f", "f5", "mouse"

local function searchKeys()
	local old = _G["KeyBindingFrame_Search"]
	if not old or B.searches then return end
	B.searches = true
	_G["KeyBindingFrame_Search"] = function()
		local update, text, find, length = _G["KeyBindingFrame_Update"], _G["GetBindingText"], _G["strfind"], _G["strlen"]
		_G["KeyBindingFrame_Update"] = function() end
		_G["GetBindingText"] = function(command, prefix)
			local one, two = GetBindingKey(command)
			local all = text(command, prefix) or command
			for _, key in ipairs({ one or false, two or false }) do
				if key then all = all .. "\n" .. key .. "\n" .. (text(key, "KEY_") or "") end
			end
			return all
		end
		-- the dash is a dash, not a pattern
		_G["strfind"] = function(a, b) return string.find(a, b, 1, true) end
		-- the names of keys are short
		_G["strlen"] = function(s)
			local n = string.len(s)
			return n == 2 and 3 or n
		end
		local ok, message = pcall(old)
		_G["KeyBindingFrame_Update"], _G["GetBindingText"], _G["strfind"], _G["strlen"] = update, text, find, length
		update()
		if not ok then geterrorhandler()(message) end
	end
end
searchKeys()
local loaded = CreateFrame("Frame")
_M.RegisterEvent(loaded, "ADDON_LOADED")
_M.SetScript(loaded, "OnEvent", searchKeys)
end)
