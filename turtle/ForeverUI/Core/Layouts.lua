ForeverUI_File(function() setfenv(1, ForeverUI_Env)
-- Layouts: the places and sizes of everything that can be moved, kept under a name for all
-- characters, and as a text to give to others. After DragonUI's layout presets.

local ForeverUI = ForeverUI or {}
_G.ForeverUI = ForeverUI

local L = {}
ForeverUI.Layouts = L

local X, K, T = ForeverUI.Extras, ForeverUI.Kit, ForeverUI.OptionsTexts
local db = X.DB
local HEAD = "FUI1"

-- ------------------------------------------------------------------- What belongs to one

local OURS = { "positions" }
local function config() return _G["ShaguTweaks_config"] or {} end
local function belongs(key)
	return type(key) == "string" and (key == "ElementScale" or key == "EndCaps" or key == "MoveUnitframes" or string.find(key, "Position") ~= nil)
end

local function copy(v)
	if type(v) ~= "table" then return v end
	local t = {}
	for k, x in pairs(v) do t[k] = copy(x) end
	return t
end

function L.Take()
	local all = { tweaks = {}, ours = {} }
	for key, v in pairs(config()) do
		if belongs(key) and (type(v) == "table") then all.tweaks[key] = copy(v) end
	end
	for _, key in ipairs(OURS) do all.ours[key] = copy(db()[key]) end
	return all
end

-- Takes effect with the reload that follows
function L.Put(all)
	if type(all) ~= "table" then return false end
	local c = config()
	local old = {}
	for key, v in pairs(c) do if belongs(key) and type(v) == "table" then old[_len(old) + 1] = key end end
	for _, key in ipairs(old) do c[key] = nil end
	for key, v in pairs(type(all.tweaks) == "table" and all.tweaks or {}) do
		if belongs(key) and type(v) == "table" then c[key] = copy(v) end
	end
	for _, key in ipairs(OURS) do
		if type(all.ours) == "table" then db()[key] = copy(all.ours[key]) end
	end
	return true
end

-- ------------------------------------------------------------------- As a text
-- n<number>;  s<length>:<text>  y  o  t<key><value>...e

local function write(v, out)
	local kind = type(v)
	if kind == "number" then
		out[_len(out) + 1] = "n" .. string.format("%.2f", v) .. ";"
	elseif kind == "string" then
		out[_len(out) + 1] = "s" .. string.len(v) .. ":" .. v
	elseif kind == "boolean" then
		out[_len(out) + 1] = v and "y" or "o"
	elseif kind == "table" then
		out[_len(out) + 1] = "t"
		local keys = {}
		for k in pairs(v) do keys[_len(keys) + 1] = k end
		table.sort(keys, function(a, b) return tostring(a) < tostring(b) end)
		for _, k in ipairs(keys) do
			write(k, out)
			write(v[k], out)
		end
		out[_len(out) + 1] = "e"
	end
end

local function read(text, at, depth)
	local kind = string.sub(text, at, at)
	if kind == "n" then
		local _, stop, n = string.find(text, "^([%-%d%.]+);", at + 1)
		if not stop or not tonumber(n) then error("number") end
		return tonumber(n), stop + 1
	elseif kind == "s" then
		local _, stop, n = string.find(text, "^(%d+):", at + 1)
		n = tonumber(n)
		if not n or n > 200 or stop + n > string.len(text) then error("text") end
		return string.sub(text, stop + 1, stop + n), stop + n + 1
	elseif kind == "y" or kind == "o" then
		return kind == "y", at + 1
	elseif kind == "t" and depth < 8 then
		local t = {}
		at = at + 1
		while string.sub(text, at, at) ~= "e" do
			local k, v
			k, at = read(text, at, depth + 1)
			v, at = read(text, at, depth + 1)
			t[k] = v
		end
		return t, at + 1
	end
	error("kind")
end

local function sum(text)
	local n = 7
	for i = 1, string.len(text) do
		n = n * 31 + string.byte(text, i)
		n = n - math.floor(n / 1000003) * 1000003
	end
	return n
end

function L.Export(all)
	local out = {}
	write(all or L.Take(), out)
	local body = table.concat(out)
	return HEAD .. ":" .. sum(body) .. ":" .. body
end

-- nil for what is not a whole layout
function L.Import(text)
	-- chat and mail break lines
	text = string.gsub(string.gsub(text or "", "[\r\n]", ""), "^%s+", "")
	text = string.gsub(text, "%s+$", "")
	local _, stop, check = string.find(text, "^" .. HEAD .. ":(%d+):")
	if not stop then return nil end
	local body = string.sub(text, stop + 1)
	if tonumber(check) ~= sum(body) then return nil end
	local ok, all = pcall(function() return (read(body, 1, 0)) end)
	return ok and type(all) == "table" and all or nil
end

-- ------------------------------------------------------------------- By name

local function kept()
	db().layouts = db().layouts or {}
	return db().layouts
end
function L.Names()
	local names = {}
	for name in pairs(kept()) do names[_len(names) + 1] = name end
	table.sort(names)
	return names
end
function L.Save(name)
	name = string.gsub(string.gsub(name or "", "^%s+", ""), "%s+$", "")
	if name == "" then return end
	kept()[name] = L.Take()
	L.chosen = name
	return name
end
function L.Load(name)
	if kept()[name] and L.Put(kept()[name]) then ReloadUI() end
end
function L.Delete(name)
	kept()[name] = nil
	if L.chosen == name then L.chosen = nil end
end
function L.Chosen()
	if L.chosen and kept()[L.chosen] then return L.chosen end
	return L.Names()[1]
end

local function refresh() if ForeverUI.Options.window then ForeverUI.Options.Refresh() end end
local function typed() return _G[_G["this"]:GetParent():GetName() .. "EditBox"]:GetText() end
StaticPopupDialogs["FOREVERUI_LAYOUT_SAVE"] = {
	text = T.layoutName, button1 = ACCEPT, button2 = CANCEL, hasEditBox = 1, maxLetters = 30, timeout = 0, whileDead = 1, hideOnEscape = 1,
	OnShow = function()
		local box = _G[_G["this"]:GetName() .. "EditBox"]
		box:SetText(L.Chosen() or "")
		box:SetFocus()
	end,
	OnAccept = function()
		L.Save(typed())
		refresh()
	end,
	EditBoxOnEnterPressed = function()
		L.Save(_G["this"]:GetText())
		_G["this"]:GetParent():Hide()
		refresh()
	end,
	EditBoxOnEscapePressed = function() _G["this"]:GetParent():Hide() end,
}
StaticPopupDialogs["FOREVERUI_LAYOUT_LOAD"] = {
	text = T.layoutLoadAsk, button1 = YES, button2 = NO, timeout = 0, whileDead = 1, hideOnEscape = 1,
	OnAccept = function() L.Load(L.Chosen()) end,
}
StaticPopupDialogs["FOREVERUI_LAYOUT_DELETE"] = {
	text = T.layoutDeleteAsk, button1 = YES, button2 = NO, timeout = 0, whileDead = 1, hideOnEscape = 1,
	OnAccept = function()
		L.Delete(L.Chosen())
		refresh()
	end,
}

-- ------------------------------------------------------------------- The window with the text

local window
local function build()
	window = CreateFrame("Frame", "ForeverUILayoutText", UIParent)
	L.window = window
	K.Size(window, 480, 260)
	window:SetPoint("CENTER", UIParent, "CENTER", 0, 40)
	window:SetFrameStrata("FULLSCREEN_DIALOG")
	window:EnableMouse(true)
	window:Hide()
	K.Panel(window, K.color.window, K.color.bronze)
	window.title = K.Text(window, 16, K.color.gold)
	window.title:SetPoint("TOPLEFT", window, "TOPLEFT", 16, -14)
	window.help = K.Text(window, 11, K.color.gray)
	window.help:SetPoint("TOPLEFT", window.title, "BOTTOMLEFT", 0, -6)
	window.help:SetWidth(446)
	local close = K.Icon(window, "close", 18, function() window:Hide() end, K.color.red)
	close:SetPoint("TOPRIGHT", window, "TOPRIGHT", -10, -10)
	local pane = CreateFrame("Frame", nil, window)
	pane:SetPoint("TOPLEFT", window, "TOPLEFT", 16, -64)
	pane:SetPoint("BOTTOMRIGHT", window, "BOTTOMRIGHT", -28, 48)
	K.Panel(pane, K.color.field)
	local area = K.Scroll(pane, "ForeverUILayoutTextScroll")
	area:SetWidth(430)
	area:SetHeight(140)
	area:SetPoint("TOPLEFT", pane, "TOPLEFT", 4, -4)
	local box = CreateFrame("EditBox", nil, area)
	area:SetScrollChild(box)
	window.box = box
	box:SetMultiLine(true)
	box:SetMaxLetters(0)
	box:SetAutoFocus(false)
	box:SetFont(K.FONT, 10)
	box:SetTextColor(1, 1, 1)
	box:SetWidth(424)
	box:SetHeight(140)
	_M.SetScript(box, "OnEscapePressed", function() window:Hide() end)
	_M.SetScript(box, "OnTextChanged", function(self)
		-- the text to give away stays whole
		if window.text and self:GetText() ~= window.text then
			self:SetText(window.text)
			self:HighlightText()
		end
		area.Fit(_M.GetHeight(self) or 0)
	end)
	pane:EnableMouse(true)
	_M.SetScript(pane, "OnMouseDown", function() box:SetFocus() end)
	window.go = K.Button(window, T.layoutImport, nil, "primary", function()
		local all = L.Import(box:GetText())
		if not all then
			window.help:SetText("|cffff6b5c" .. T.layoutBad .. "|r")
			return
		end
		if L.Put(all) then ReloadUI() end
	end)
	window.go:SetPoint("BOTTOMRIGHT", window, "BOTTOMRIGHT", -16, 12)
	table.insert(UISpecialFrames, "ForeverUILayoutText")
end

function L.Show(export)
	if not window then build() end
	window.text = nil
	window:Show()
	window.title:SetText(export and T.layoutExport or T.layoutImport)
	window.help:SetText(export and T.layoutExportHelp or T.layoutImportHelp)
	X.Shown(window.go, not export)
	local text = export and L.Export() or ""
	window.box:SetText(text)
	window.text = export and text or nil
	window.box:SetFocus()
	if export then window.box:HighlightText() end
end
end)
