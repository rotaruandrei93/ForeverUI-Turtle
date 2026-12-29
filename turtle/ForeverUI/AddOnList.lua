ForeverUI_File(function() setfenv(1, ForeverUI_Env)
-- The list of addons inside the game, from the Esc menu or with /addons: switch them on and off
-- without going back to the characters. After DragonUI's addonmanager.lua.

local ForeverUI = ForeverUI or {}
_G.ForeverUI = ForeverUI

local A = {}
ForeverUI.AddOnList = A

local X, K, Motion, T = ForeverUI.Extras, ForeverUI.Kit, ForeverUI.Motion, ForeverUI.OptionsTexts
local C = K.color
local WIDTH, HEIGHT, ROW = 560, 520, 40

local window, search
local rows, start = {}, {}
A.rows = rows

local function plain(text)
	text = string.gsub(text or "", "|c%x%x%x%x%x%x%x%x", "")
	return (string.gsub(text, "|r", ""))
end

local function info(i)
	local name, title, notes, enabled, loadable, reason = GetAddOnInfo(i)
	enabled = enabled and enabled ~= 0 and true or false
	return name, plain(title or name), plain(notes), enabled, loadable, reason
end

local function changes()
	local n = 0
	for i = 1, GetNumAddOns() do
		local name, _, _, enabled = info(i)
		if start[name] ~= nil and start[name] ~= enabled then n = n + 1 end
	end
	return n
end

local function paint()
	local n = changes()
	window.count:SetText(n == 0 and "" or n == 1 and T.pendingOne or string.format(T.pendingMany, n))
	for _, row in ipairs(rows) do
		if row.index then
			local name, _, _, enabled, _, reason = info(row.index)
			row.switch.Set(enabled)
			local text, color = "", C.dim
			if IsAddOnLoaded(row.index) then
				text, color = T.loaded, enabled and C.gold or C.gray
			elseif enabled and reason then
				text, color = _G["ADDON_" .. reason] or reason, C.red
			elseif enabled and IsAddOnLoadOnDemand(row.index) then
				text = T.onDemand
			end
			row.state:SetText(text)
			row.state:SetTextColor(color[1], color[2], color[3])
			row.title:SetTextColor(K.Mix(enabled and C.white or C.gray, C.white, 0))
			row.name = name
		end
	end
end
A.Paint = paint

local function make(n)
	local row = CreateFrame("Frame", nil, window.scroll.child)
	K.Size(row, WIDTH - 50, ROW)
	row:SetPoint("TOPLEFT", window.scroll.child, "TOPLEFT", 0, -(n - 1) * ROW)
	row:EnableMouse(true)
	local line = K.Texture(row, "BACKGROUND", nil, C.line, 0.5)
	line:SetHeight(1)
	line:SetPoint("BOTTOMLEFT", row, "BOTTOMLEFT", 12, 0)
	line:SetPoint("BOTTOMRIGHT", row, "BOTTOMRIGHT", -12, 0)
	row.title = K.Text(row, 12, C.white)
	row.title:SetPoint("TOPLEFT", row, "TOPLEFT", 14, -7)
	row.notes = K.Text(row, 10, C.gray)
	row.notes:SetPoint("TOPLEFT", row.title, "BOTTOMLEFT", 0, -3)
	row.notes:SetWidth(WIDTH - 220)
	row.notes:SetHeight(11)
	row.state = K.Text(row, 10, C.dim, "RIGHT")
	row.state:SetPoint("RIGHT", row, "RIGHT", -70, 0)
	row.switch = K.Switch(row, function(on)
		if on then EnableAddOn(row.index) else DisableAddOn(row.index) end
		paint()
	end)
	row.switch:SetPoint("RIGHT", row, "RIGHT", -16, 0)
	_M.SetScript(row, "OnEnter", function(self)
		local name, title, notes = info(self.index)
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		GameTooltip:SetText(title, 1, 0.82, 0)
		if notes ~= "" then GameTooltip:AddLine(notes, 1, 1, 1, 1) end
		local version = GetAddOnMetadata(self.index, "Version")
		if version then GameTooltip:AddLine(string.format(T.version, version), 0.6, 0.6, 0.6) end
		local needs = { GetAddOnDependencies(self.index) }
		if _len(needs) > 0 then GameTooltip:AddLine(string.format(T.needs, table.concat(needs, ", ")), 0.6, 0.6, 0.6, 1) end
		GameTooltip:Show()
	end)
	_M.SetScript(row, "OnLeave", function() GameTooltip:Hide() end)
	rows[n] = row
	return row
end

function A.Fill()
	local want = string.lower(search:GetText() or "")
	local n = 0
	for i = 1, GetNumAddOns() do
		local name, title, notes = info(i)
		if want == "" or string.find(string.lower(name .. " " .. title .. " " .. notes), want, 1, true) then
			n = n + 1
			local row = rows[n] or make(n)
			row.index = i
			row.title:SetText(title)
			row.notes:SetText(notes ~= "" and notes or name)
			row:Show()
		end
	end
	for i = n + 1, _len(rows) do
		rows[i].index = nil
		rows[i]:Hide()
	end
	window.scroll.Fit(n * ROW)
	paint()
end

local function all(on)
	return function()
		for _, row in ipairs(rows) do
			-- ForeverUI stays: with it this window would be gone
			if row.index and (on or info(row.index) ~= "ForeverUI") then
				if on then EnableAddOn(row.index) else DisableAddOn(row.index) end
			end
		end
		paint()
	end
end

local function build()
	window = CreateFrame("Frame", "ForeverUIAddOns", UIParent)
	A.window = window
	K.Size(window, WIDTH, HEIGHT)
	window:SetPoint("CENTER", UIParent, "CENTER", 0, 10)
	window:SetFrameStrata("DIALOG")
	window:SetToplevel(true)
	window:EnableMouse(true)
	window:SetMovable(true)
	_M.SetClampedToScreen(window, true)
	window:RegisterForDrag("LeftButton")
	_M.SetScript(window, "OnDragStart", window.StartMoving)
	_M.SetScript(window, "OnDragStop", window.StopMovingOrSizing)
	window:Hide()
	K.Panel(window, C.window, C.bronze)
	local title = K.Text(window, 18, C.gold)
	title:SetPoint("TOPLEFT", window, "TOPLEFT", 16, -15)
	title:SetText(T.addons)
	local close = K.Icon(window, "close", 18, function() window:Hide() end, C.red)
	close:SetPoint("TOPRIGHT", window, "TOPRIGHT", -12, -12)

	local field = CreateFrame("Frame", nil, window)
	K.Size(field, 200, K.height)
	field:SetPoint("TOPRIGHT", window, "TOPRIGHT", -48, -13)
	K.Panel(field, C.field)
	search = CreateFrame("EditBox", nil, field)
	search:SetPoint("TOPLEFT", field, "TOPLEFT", 8, 0)
	search:SetPoint("BOTTOMRIGHT", field, "BOTTOMRIGHT", -8, 0)
	search:SetFont(K.FONT, 12)
	search:SetTextColor(1, 1, 1)
	search:SetAutoFocus(false)
	local hint = K.Text(field, 12, C.dim)
	hint:SetPoint("LEFT", field, "LEFT", 8, 0)
	hint:SetText(_G["SEARCH"] or T.search)
	_M.SetScript(search, "OnTextChanged", function(self)
		X.Shown(hint, self:GetText() == "")
		A.Fill()
	end)
	_M.SetScript(search, "OnEscapePressed", function(self)
		self:SetText("")
		self:ClearFocus()
	end)
	_M.SetScript(search, "OnEnterPressed", function(self) self:ClearFocus() end)

	local pane = CreateFrame("Frame", nil, window)
	pane:SetPoint("TOPLEFT", window, "TOPLEFT", 16, -50)
	pane:SetPoint("BOTTOMRIGHT", window, "BOTTOMRIGHT", -16, 50)
	K.Panel(pane)
	window.scroll = K.Scroll(pane, "ForeverUIAddOnsScroll")
	window.scroll:SetWidth(WIDTH - 50)
	window.scroll:SetHeight(HEIGHT - 108)
	window.scroll:SetPoint("TOPLEFT", pane, "TOPLEFT", 0, -4)
	window.scroll.child:SetWidth(WIDTH - 50)

	local on = K.Button(window, T.enableAll, nil, "quiet", all(true))
	on:SetPoint("BOTTOMLEFT", window, "BOTTOMLEFT", 16, 14)
	local off = K.Button(window, T.disableAll, nil, "quiet", all(false))
	off:SetPoint("LEFT", on, "RIGHT", 8, 0)
	local reload = K.Button(window, T.reload, nil, "primary", function() ReloadUI() end)
	reload:SetPoint("BOTTOMRIGHT", window, "BOTTOMRIGHT", -16, 14)
	window.count = K.Text(window, 11, C.gold, "RIGHT")
	window.count:SetPoint("BOTTOMRIGHT", window, "TOPRIGHT", -18, -HEIGHT + 40)
	table.insert(UISpecialFrames, "ForeverUIAddOns")
end

function A.Open()
	if not window then build() end
	if window:IsShown() then return end
	if not next(start) then
		for i = 1, GetNumAddOns() do
			local name, _, _, enabled = info(i)
			start[name] = enabled
		end
	end
	Motion.Open(window)
	A.Fill()
	PlaySound("igMainMenuOpen")
end
function A.Toggle() if window and window:IsShown() then window:Hide() else A.Open() end end

_G["SLASH_FOREVERUIADDONS1"] = "/addons"
SlashCmdList["FOREVERUIADDONS"] = A.Toggle

-- in the Esc menu, unless something already put such a list there (GameMenu.lua places it)
X.Late(function()
	if _G["GameMenuButtonAddOns"] or not GameMenuFrame then return end
	local b = CreateFrame("Button", "ForeverUIGameMenuButtonAddOns", GameMenuFrame, "GameMenuButtonTemplate")
	b:SetText(T.addons)
	_M.SetScript(b, "OnClick", function()
		PlaySound("igMainMenuOption")
		HideUIPanel(GameMenuFrame)
		A.Open()
	end)
	ForeverUI.GameMenu.Layout()
end)
end)
