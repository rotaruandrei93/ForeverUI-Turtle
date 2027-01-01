ForeverUI_File(function() setfenv(1, ForeverUI_Env)
-- The parts of the settings window, after DragonUI's settings panel (MIT, (c) 2026 NeticSoul: its
-- measures and the way it is put together), drawn with ForeverUI's own art. Options.lua uses them.

local ForeverUI = ForeverUI or {}
_G.ForeverUI = ForeverUI

local Motion, K, Tpl = ForeverUI.Motion, ForeverUI.Kit, ForeverUI.Templates
local P = {}
ForeverUI.Panel = P

local GOLD, WHITE, GRAY, OFF = { 1, 0.82, 0 }, { 1, 1, 1 }, { 0.72, 0.72, 0.72 }, { 0.5, 0.5, 0.5 }
P.gold, P.white, P.gray, P.off = GOLD, WHITE, GRAY, OFF
P.cell = 205                       -- sliders and drop-downs: three beside each other
local PLAIN = "Interface\\Buttons\\WHITE8X8"

local function sound(name) PlaySound(name or "igMainMenuOptionCheckBoxOn") end

function P.Art(parent, name, layer, keep)
	local t = _M.CreateTexture(parent, nil, layer or "ARTWORK")
	ForeverUI.SetAtlas(t, name, keep)
	return t
end

-- Any piece in nine, its margins as they are and the middle stretched; over: how far it goes beyond
-- the frame on each side (left, right, top, bottom)
-- owner: the frame that draws them, when it is not the one they are cut for
function P.Slices(frame, name, margins, layer, over, owner)
	local e = ForeverUI.AtlasEntry(name)
	local l, r, t, b = margins[1], margins[2], margins[3], margins[4]
	over = over or { 0, 0, 0, 0 }
	local us = { e[2], e[2] + (e[3] - e[2]) * l / e[6], e[3] - (e[3] - e[2]) * r / e[6], e[3] }
	local vs = { e[4], e[4] + (e[5] - e[4]) * t / e[7], e[5] - (e[5] - e[4]) * b / e[7], e[5] }
	local all = {}
	for row = 1, 3 do
		for column = 1, 3 do
			local s = _M.CreateTexture((owner or frame), nil, layer or "BACKGROUND")
			_M.SetTexture(s, e[1])
			s:SetTexCoord(us[column], us[column + 1], vs[row], vs[row + 1])
			-- each hangs between two corners of the frame
			local x1 = column == 1 and -over[1] or column == 2 and l - over[1] or -(r - over[2])
			local x2 = column == 1 and l - over[1] or column == 2 and -(r - over[2]) or over[2]
			local y1 = row == 1 and over[3] or row == 2 and -(t - over[3]) or b - over[4]
			local y2 = row == 1 and -(t - over[3]) or row == 2 and b - over[4] or -over[4]
			s:SetPoint("TOPLEFT", frame, (row == 3 and "BOTTOM" or "TOP") .. (column == 3 and "RIGHT" or "LEFT"), x1, y1)
			s:SetPoint("BOTTOMRIGHT", frame, (row == 1 and "TOP" or "BOTTOM") .. (column == 1 and "LEFT" or "RIGHT"), x2, y2)
			all[_len(all) + 1] = s
		end
	end
	return all
end

-- One row of three pieces, or one piece cut in three (cut: width of its ends)
local function three(frame, layer)
	local s = { _M.CreateTexture(frame, nil, layer), _M.CreateTexture(frame, nil, layer), _M.CreateTexture(frame, nil, layer) }
	return s
end
local function cut(s, frame, name, width)
	local e = ForeverUI.AtlasEntry(name)
	local step = (e[3] - e[2]) * width / e[6]
	local us = { e[2], e[2] + step, e[3] - step, e[3] }
	for i, t in ipairs(s) do
		_M.SetTexture(t, e[1])
		t:SetTexCoord(us[i], us[i + 1], e[4], e[5])
	end
	if s.placed then return end
	s.placed = true
	s[1]:SetWidth(width)
	s[1]:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, 0)
	s[1]:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 0, 0)
	s[3]:SetWidth(width)
	s[3]:SetPoint("TOPRIGHT", frame, "TOPRIGHT", 0, 0)
	s[3]:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", 0, 0)
	s[2]:SetPoint("TOPLEFT", s[1], "TOPRIGHT", 0, 0)
	s[2]:SetPoint("BOTTOMRIGHT", s[3], "BOTTOMLEFT", 0, 0)
end

-- the name and what there is to say, beside a control
function P.Tip(frame, title, lines, anchor)
	GameTooltip:SetOwner(frame, anchor or "ANCHOR_TOPRIGHT")
	GameTooltip:SetText(title, 1, 1, 1)
	for _, line in ipairs(lines) do
		if line[1] and line[1] ~= "" then GameTooltip:AddLine(line[1], line[2] or 1, line[3] or 0.82, line[4] or 0, 1) end
	end
	GameTooltip:Show()
end

-- ------------------------------------------------------------------- Window

local MARGIN = { side = 17, top = 64, bottom = 42 }
P.margin = MARGIN

-- plain: the inner box without the line between list and page
function P.Window(name, title, plain)
	local f = CreateFrame("Frame", name, UIParent)
	f:SetFrameStrata("DIALOG")
	f:SetToplevel(true)
	f:EnableMouse(true)
	f:EnableMouseWheel(true)
	_M.SetScript(f, "OnMouseWheel", function() end)
	f:SetMovable(true)
	f:SetResizable(true)
	_M.SetClampedToScreen(f, true)
	f:RegisterForDrag("LeftButton")
	_M.SetScript(f, "OnDragStart", f.StartMoving)
	_M.SetScript(f, "OnDragStop", f.StopMovingOrSizing)
	f:Hide()
	f.metal = Tpl.Window(f, title)
	f.metal.background:SetVertexColor(1, 1, 1)
	_M.SetTexture(f.metal.background, 0.1216, 0.1176, 0.1294, 0.96)
	local x = CreateFrame("Button", nil, f)
	x:SetFrameLevel(f:GetFrameLevel() + 12)
	Tpl.CloseButton(x, f)
	_M.SetScript(x, "OnClick", function() f:Hide() end)
	f.close = x
	local inset = CreateFrame("Frame", nil, f)
	inset:SetPoint("TOPLEFT", f, "TOPLEFT", MARGIN.side, -MARGIN.top)
	inset:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -MARGIN.side, MARGIN.bottom)
	if plain then
		inset:SetBackdrop({ bgFile = PLAIN, edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border", edgeSize = 14, insets = { left = 3, right = 3, top = 3, bottom = 3 } })
		inset:SetBackdropColor(0.05, 0.045, 0.04, 0.75)
		inset:SetBackdropBorderColor(0.62, 0.52, 0.32)
	else
		P.Slices(inset, "options_innerframe", { 212, 40, 88, 168 })
	end
	f.inset = inset
	return f
end

-- the corner that makes the window bigger or smaller; done() when let go
function P.Grip(f, done)
	local g = CreateFrame("Button", nil, f)
	g:SetWidth(16)
	g:SetHeight(16)
	g:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -3, 3)
	g:SetFrameLevel(f:GetFrameLevel() + 14)
	for i = 1, 3 do
		for n = 0, i - 1 do
			local t = _M.CreateTexture(g, nil, "ARTWORK")
			_M.SetTexture(t, PLAIN)
			t:SetVertexColor(0.75, 0.68, 0.5, 0.8)
			t:SetWidth(2)
			t:SetHeight(2)
			t:SetPoint("BOTTOMRIGHT", g, "BOTTOMRIGHT", -2 - 4 * n, 2 + 4 * (i - 1 - n))
		end
	end
	_M.SetScript(g, "OnMouseDown", function() f:StartSizing("BOTTOMRIGHT") end)
	_M.SetScript(g, "OnMouseUp", function()
		f:StopMovingOrSizing()
		done()
	end)
	return g
end

-- ------------------------------------------------------------------- The list at the left

-- a banner over some rows; index: 1 to 3, the shape of its art
function P.Banner(parent, index, text)
	local f = CreateFrame("Frame", nil, parent)
	f:SetWidth(197)
	f:SetHeight(30)
	local art = P.Art(f, "options_categoryheader_" .. index, "BACKGROUND", true)
	local e = ForeverUI.AtlasEntry("options_categoryheader_" .. index)
	-- only its head is drawn
	art:SetTexCoord(e[2], e[3], e[4], e[4] + (e[5] - e[4]) * 32 / 144)
	art:SetWidth(199)
	art:SetHeight(32)
	art:SetPoint("TOPLEFT", f, "TOPLEFT", -1, 1)
	f.text = K.Text(f, 14, GOLD)
	f.text:SetPoint("LEFT", f, "LEFT", 20, 0)
	f.text:SetText(text)
	return f
end

function P.Row(parent, text, click)
	local b = CreateFrame("Button", nil, parent)
	b:SetWidth(183)
	b:SetHeight(20)
	local back = P.Art(b, "options_list_active", "BACKGROUND", true)
	back:SetAllPoints(b)
	back:Hide()
	b.text = K.Text(b, 12, GOLD)
	b.text:SetPoint("LEFT", b, "LEFT", 13, 0)
	b.text:SetText(text)
	local over, chosen
	local function paint()
		if chosen or over then
			ForeverUI.SetAtlas(back, chosen and "options_list_active" or "options_list_hover", true)
			back:Show()
		else
			back:Hide()
		end
		local c = chosen and WHITE or GOLD
		b.text:SetTextColor(c[1], c[2], c[3])
	end
	function b.Select(on)
		chosen = on
		paint()
	end
	_M.SetScript(b, "OnEnter", function() over = true paint() end)
	_M.SetScript(b, "OnLeave", function() over = nil paint() end)
	_M.SetScript(b, "OnClick", function()
		sound()
		click()
	end)
	return b
end

-- the picture of a tab along the lower edge of a button; paint(chosen)
function P.TabArt(b)
	local art = three(b, "BACKGROUND")
	art[1]:SetWidth(7)
	art[1]:SetPoint("BOTTOMLEFT", b, "BOTTOMLEFT", 0, 0)
	art[3]:SetWidth(7)
	art[3]:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", 0, 0)
	art[2]:SetPoint("TOPLEFT", art[1], "TOPRIGHT", 0, 0)
	art[2]:SetPoint("BOTTOMRIGHT", art[3], "BOTTOMLEFT", 0, 0)
	return function(chosen)
		for i, side in ipairs({ "left", "middle", "right" }) do
			ForeverUI.SetAtlas(art[i], "options_tab_" .. (chosen and "active_" or "") .. side, true)
		end
		art[1]:SetHeight(chosen and 26 or 23)
		art[3]:SetHeight(chosen and 26 or 23)
	end, art
end

-- a tab over a page
function P.Tab(parent, text, click)
	local b = CreateFrame("Button", nil, parent)
	b:SetHeight(26)
	b.text = K.Text(b, 12, GOLD, "CENTER")
	b.text:SetText(text)
	b:SetWidth(math.max(60, math.floor(K.Measure(text, 12) + 40)))
	local draw = P.TabArt(b)
	local over, chosen
	local function paint()
		draw(chosen)
		b.text:ClearAllPoints()
		b.text:SetPoint("BOTTOM", b, "BOTTOM", 0, chosen and 7 or 5)
		local c = (chosen or over) and WHITE or GOLD
		b.text:SetTextColor(c[1], c[2], c[3])
	end
	function b.Select(on)
		chosen = on
		paint()
	end
	_M.SetScript(b, "OnEnter", function() over = true paint() end)
	_M.SetScript(b, "OnLeave", function() over = nil paint() end)
	_M.SetScript(b, "OnClick", function()
		sound()
		click()
	end)
	paint()
	return b
end

function P.Divider(parent)
	local t = P.Art(parent, "options_horizontaldivider", "ARTWORK", true)
	t:SetHeight(1)
	return t
end

-- ------------------------------------------------------------------- The box of a section
function P.Box(parent, title)
	local f = CreateFrame("Frame", nil, parent)
	local fill = _M.CreateTexture(f, nil, "BACKGROUND")
	_M.SetTexture(fill, PLAIN)
	fill:SetVertexColor(0.05, 0.04, 0.03, 0.55)
	fill:SetPoint("TOPLEFT", f, "TOPLEFT", 1, -21)
	fill:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -1, 1)
	local function rail(a, x1, y1, b, x2, y2, thick)
		local t = _M.CreateTexture(f, nil, "BORDER")
		_M.SetTexture(t, PLAIN)
		t:SetVertexColor(0.42, 0.33, 0.22, 0.85)
		t:SetPoint(a, f, a, x1, y1)
		t:SetPoint(b, f, b, x2, y2)
		if thick then t:SetHeight(1) else t:SetWidth(1) end
	end
	-- open at the corners: they look round
	rail("TOPLEFT", 2, -20, "TOPRIGHT", -2, -20, true)
	rail("BOTTOMLEFT", 2, 0, "BOTTOMRIGHT", -2, 0, true)
	rail("TOPLEFT", 0, -22, "BOTTOMLEFT", 0, 2)
	rail("TOPRIGHT", 0, -22, "BOTTOMRIGHT", 0, 2)
	f.title = K.Text(f, 14, GOLD)
	f.title:SetPoint("TOPLEFT", f, "TOPLEFT", 12, -2)
	f.title:SetText(title or "")
	return f
end

-- ------------------------------------------------------------------- Controls
-- Each: Set(value) shows it, Enable(on); Fit(width) of the wide ones gives their height

function P.Check(parent, label, desc, change)
	local b = CreateFrame("Button", nil, parent)
	local box = P.Art(b, "checkbox-minimal", "BACKGROUND", true)
	box:SetWidth(30)
	box:SetHeight(29)
	box:SetPoint("TOPLEFT", b, "TOPLEFT", -3, 1)
	local mark = P.Art(b, "checkmark-minimal", "ARTWORK", true)
	mark:SetAllPoints(box)
	b.label = K.Text(b, 12, WHITE)
	b.label:SetPoint("TOPLEFT", b, "TOPLEFT", 30, -8)
	b.label:SetText(label)
	if desc and desc ~= "" then
		b.desc = K.Text(b, 11, GRAY)
		b.desc:SetPoint("TOPLEFT", b, "TOPLEFT", 30, -23)
		b.desc:SetJustifyV("TOP")
		b.desc:SetText(desc)
	end
	local on, enabled, late, over = false, true, false, false
	local function paint()
		if on then mark:Show() else mark:Hide() end
		ForeverUI.SetAtlas(mark, enabled and "checkmark-minimal" or "checkmark-minimal-disabled", true)
		box:SetAlpha(enabled and 1 or 0.5)
		local c = not enabled and OFF or late and { 1, 0.6, 0.1 } or over and GOLD or WHITE
		b.label:SetTextColor(c[1], c[2], c[3])
		c = enabled and GRAY or { 0.4, 0.4, 0.4 }
		if b.desc then b.desc:SetTextColor(c[1], c[2], c[3]) end
	end
	function b.Set(v) on = v and true or false paint() end
	-- waits for the reload
	function b.Late(v) late = v and true or false paint() end
	function b.Enable(v) enabled = v and true or false paint() end
	function b.Over(v) over = v paint() end
	function b.Fit(width)
		b:SetWidth(width)
		if not b.desc then return 28 end
		local room = width - 36
		b.desc:SetWidth(room)
		local text, lines = K.Wrap(desc, 11, room, 6)
		b.desc:SetText(text)
		return 27 + lines * 12
	end
	_M.SetScript(b, "OnClick", function()
		if not enabled then return end
		sound(on and "igMainMenuOptionCheckBoxOff" or "igMainMenuOptionCheckBoxOn")
		b.Set(not on)
		change(on)
	end)
	return b
end

-- o: label, min, max, step, format(v), release (tells only when let go), change(v)
function P.Slider(parent, o)
	local f = CreateFrame("Frame", nil, parent)
	f:SetWidth(P.cell)
	f:SetHeight(58)
	f.label = K.Text(f, 12, GOLD, "CENTER")
	f.label:SetPoint("TOP", f, "TOP", 0, -2)
	f.label:SetText(o.label)
	local s = CreateFrame("Slider", nil, f)
	s:SetOrientation("HORIZONTAL")
	s:SetWidth(P.cell - 36)
	s:SetHeight(19)
	s:SetPoint("TOP", f, "TOP", 0, -17)
	s:EnableMouse(true)
	local left, right, middle = P.Art(s, "minimal_sliderbar_left", "BACKGROUND"), P.Art(s, "minimal_sliderbar_right", "BACKGROUND"),
		P.Art(s, "_minimal_sliderbar_middle", "BACKGROUND", true)
	left:SetPoint("LEFT", s, "LEFT", 0, 0)
	right:SetPoint("RIGHT", s, "RIGHT", 0, 0)
	middle:SetPoint("TOPLEFT", left, "TOPRIGHT", 0, 0)
	middle:SetPoint("BOTTOMRIGHT", right, "BOTTOMLEFT", 0, 0)
	local e = ForeverUI.AtlasEntry("minimal_sliderbar_button")
	s:SetThumbTexture(e[1])
	local thumb = s:GetThumbTexture()
	_M.SetTexture(thumb, e[1])                    -- (through the function that knows the theme)
	thumb:SetTexCoord(e[2], e[3], e[4], e[5])
	thumb:SetWidth(20)
	thumb:SetHeight(19)

	local box = CreateFrame("EditBox", nil, f)
	box:SetWidth(60)
	box:SetHeight(16)
	box:SetPoint("TOP", s, "BOTTOM", 0, -2)
	box:SetFont(K.FONT, 12)
	box:SetTextColor(1, 1, 1)
	box:SetJustifyH("CENTER")
	box:SetAutoFocus(false)
	box:SetMaxLetters(6)

	local quiet, held, value, enabled = true, false, o.min, true
	local function round(v)
		v = o.min + math.floor((v - o.min) / o.step + 0.5) * o.step
		return math.max(o.min, math.min(o.max, v))
	end
	local function text(v)
		if o.format then return o.format(v) end
		return o.step < 1 and string.format("%.2f", v) or tostring(math.floor(v + 0.5))
	end
	local function take(v)
		if v == value then return end
		value = v
		o.change(v)
	end
	local steppers = {}
	local function limits()
		for way, b in pairs(steppers) do
			local on = enabled and (way < 0 and value > o.min + 0.0001 or way > 0 and value < o.max - 0.0001)
			b:SetAlpha(on and 1 or 0.4)
			b:EnableMouse(on and true or false)
		end
	end
	for _, way in ipairs({ -1, 1 }) do local way = way; local way = way
		local b = CreateFrame("Button", nil, f)
		b:SetWidth(11)
		b:SetHeight(19)
		b:SetHitRectInsets(-4, -4, -3, -3)
		local art = P.Art(b, way < 0 and "minimal_sliderbar_button_left" or "minimal_sliderbar_button_right")
		art:SetPoint("CENTER", b, "CENTER", 0, 0)
		b:SetPoint(way < 0 and "RIGHT" or "LEFT", s, way < 0 and "LEFT" or "RIGHT", way * 4, 0)
		_M.SetScript(b, "OnClick", function()
			sound()
			local v = round(value + way * o.step)
			f.Set(v, true)
			take(v)
			limits()
		end)
		steppers[way] = b
	end

	s:SetMinMaxValues(o.min, o.max)
	s:SetValueStep(o.step)
	_M.SetScript(s, "OnValueChanged", function(self, v)
		if quiet or not v then return end
		v = round(v)
		box:SetText(text(v))
		if not (o.release and held) then take(v) end
		limits()
	end)
	_M.SetScript(s, "OnMouseDown", function() held, P.held = true, true sound() end)
	_M.SetScript(s, "OnMouseUp", function(self)
		held, P.held = false, nil
		take(round(self:GetValue()))
		limits()
	end)
	function f.Set(v, only)
		quiet = true
		v = round(v)
		if not only then value = v end
		s:SetValue(v)
		box:SetText(text(v))
		quiet = false
		limits()
	end
	-- a number typed under it
	_M.SetScript(box, "OnEditFocusGained", function(self)
		self:SetText(o.step < 1 and string.format("%.2f", value) or tostring(math.floor(value + 0.5)))
		self:HighlightText()
	end)
	_M.SetScript(box, "OnEditFocusLost", function(self)
		self:HighlightText(0, 0)
		self:SetText(text(value))
	end)
	_M.SetScript(box, "OnEnterPressed", function(self)
		local v = tonumber((string.gsub(string.gsub(self:GetText(), ",", "."), "[^%d%.%-]", "")))
		if v then
			v = round(v)
			f.Set(v, true)
			take(v)
		end
		self:ClearFocus()
	end)
	_M.SetScript(box, "OnEscapePressed", function(self) self:ClearFocus() end)
	function f.Late(v)
		if v then f.label:SetTextColor(1, 0.6, 0.1) else f.label:SetTextColor(1, 0.82, 0) end
	end
	function f.Enable(on)
		enabled = on and true or false
		f:SetAlpha(enabled and 1 or 0.5)
		s:EnableMouse(enabled)
		box:EnableMouse(enabled)
		limits()
	end
	f.slider, f.hover = s, { s, box }
	return f
end

-- ------------------------------------------------------------------- Drop-down
-- One menu for all of them
local menu, catcher
function P.Shut()
	if menu then
		menu:Hide()
		catcher:Hide()
		if menu.owner then
			menu.owner = nil
		end
	end
end

local function buildMenu()
	catcher = CreateFrame("Button", nil, UIParent)
	catcher:SetAllPoints(UIParent)
	catcher:SetFrameStrata("FULLSCREEN_DIALOG")
	_M.RegisterForClicks(catcher, "LeftButtonDown", "RightButtonDown")
	_M.SetScript(catcher, "OnClick", P.Shut)
	catcher:Hide()
	menu = CreateFrame("Frame", nil, UIParent)
	menu:SetFrameStrata("FULLSCREEN_DIALOG")
	menu:SetFrameLevel(catcher:GetFrameLevel() + 5)
	menu:EnableMouse(true)
	menu:Hide()
	P.Slices(menu, "common-dropdown-c-bg-c60", { 23, 23, 18, 28 }, "BACKGROUND", { 17, 17, 12, 22 })
	ForeverUI.ThemeWindows.Thin(menu, 0)
	menu.items = {}
end

local function item(i)
	local b = menu.items[i]
	if b then return b end
	b = CreateFrame("Button", nil, menu)
	b:SetHeight(20)
	b:SetPoint("TOPLEFT", menu, "TOPLEFT", 2, -4 - (i - 1) * 20)
	b:SetPoint("TOPRIGHT", menu, "TOPRIGHT", -2, -4 - (i - 1) * 20)
	local glow = P.Art(b, "options_list_hover", "BACKGROUND", true)
	glow:SetAllPoints(b)
	glow:Hide()
	b.mark = P.Art(b, "common-dropdown-icon-checkmark-yellow", "ARTWORK")
	b.mark:SetPoint("LEFT", b, "LEFT", 5, 0)
	b.text = K.Text(b, 12, WHITE)
	b.text:SetPoint("LEFT", b, "LEFT", 25, 0)
	_M.SetScript(b, "OnEnter", function() glow:Show() end)
	_M.SetScript(b, "OnLeave", function() glow:Hide() end)
	_M.SetScript(b, "OnHide", function() glow:Hide() end)
	menu.items[i] = b
	return b
end

-- fill() gives the lines { text =, value = } and the value in place; pick(value)
function P.Drop(parent, label, fill, pick)
	local f = CreateFrame("Frame", nil, parent)
	f:SetWidth(P.cell)
	f:SetHeight(46)
	f.label = K.Text(f, 12, GOLD)
	f.label:SetPoint("TOPLEFT", f, "TOPLEFT", 4, -2)
	f.label:SetText(label)
	local b = CreateFrame("Button", nil, f)
	b:SetWidth(P.cell)
	b:SetHeight(26)
	b:SetPoint("TOPLEFT", f, "TOPLEFT", 0, -17)
	local art = three(b, "BACKGROUND")
	local arrow = P.Art(b, "common-dropdown-c-button-hover-arrow-c60", "ARTWORK")
	arrow:SetPoint("RIGHT", b, "RIGHT", -10, 0)
	b.text = K.Text(b, 12, GOLD, "CENTER")
	b.text:SetPoint("LEFT", b, "LEFT", 10, 0)
	b.text:SetPoint("RIGHT", b, "RIGHT", -24, 0)
	b.text:SetHeight(14)
	local enabled, over, down = true, false, false
	local function paint()
		cut(art, b, "common-dropdown-c-button" .. (not enabled and "-disabled" or down and "-pressed-1" or over and "-hover-1" or "") .. "-c60", 12)
	end
	paint()
	function f.Set()
		local lines, now = fill()
		b.text:SetText("")
		for _, line in ipairs(lines) do
			if line.value == now then b.text:SetText(line.text) end
		end
	end
	function f.Late(v)
		if v then f.label:SetTextColor(1, 0.6, 0.1) else f.label:SetTextColor(1, 0.82, 0) end
	end
	function f.Enable(on)
		enabled = on and true or false
		b:EnableMouse(enabled)
		f:SetAlpha(enabled and 1 or 0.5)
		paint()
	end
	_M.SetScript(b, "OnEnter", function() over = true paint() end)
	_M.SetScript(b, "OnLeave", function() over = false paint() end)
	_M.SetScript(b, "OnMouseDown", function() down = true paint() end)
	_M.SetScript(b, "OnMouseUp", function() down = false paint() end)
	_M.SetScript(b, "OnClick", function()
		if menu and menu.owner == f then
			P.Shut()
			return
		end
		if not menu then buildMenu() end
		sound()
		P.Shut()
		local lines, now = fill()
		local width = P.cell - 8
		for i, line in ipairs(lines) do local line = line; local line = line
			local row = item(i)
			row.text:SetText(line.text)
			local c = line.value == now and GOLD or WHITE
			row.text:SetTextColor(c[1], c[2], c[3])
			if line.value == now then row.mark:Show() else row.mark:Hide() end
			_M.SetScript(row, "OnClick", function()
				sound()
				P.Shut()
				if line.value ~= now then
					pick(line.value)
					f.Set()
				end
			end)
			row:Show()
			width = math.max(width, K.Measure(line.text or "", 12) + 44)
		end
		for i = _len(lines) + 1, _len(menu.items) do menu.items[i]:Hide() end
		menu.owner = f
		menu:SetWidth(width)
		menu:SetHeight(_len(lines) * 20 + 8)
		menu:SetScale(_M.GetEffectiveScale(b) / _M.GetEffectiveScale(UIParent))
		menu:ClearAllPoints()
		-- under the button, over it near the bottom of the screen
		if (b:GetBottom() or 0) > _len(lines) * 20 + 34 then
			menu:SetPoint("TOP", b, "BOTTOM", 0, -4)
		else
			menu:SetPoint("BOTTOM", b, "TOP", 0, 12)
		end
		catcher:Show()
		menu:Show()
	end)
	_M.SetScript(b, "OnHide", function() if menu and menu.owner == f then P.Shut() end end)
	f.button, f.hover = b, { b }
	return f
end

-- ------------------------------------------------------------------- Color
-- A field that opens the client's color picker. get() gives { r, g, b }; change({ r, g, b })
function P.Color(parent, label, get, change)
	local f = CreateFrame("Button", nil, parent)
	f:SetWidth(P.cell)
	f:SetHeight(26)
	local edge = _M.CreateTexture(f, nil, "BACKGROUND")
	_M.SetTexture(edge, PLAIN)
	edge:SetVertexColor(0.42, 0.33, 0.22)
	edge:SetWidth(34)
	edge:SetHeight(18)
	edge:SetPoint("LEFT", f, "LEFT", 4, 0)
	local field = _M.CreateTexture(f, nil, "ARTWORK")
	_M.SetTexture(field, PLAIN)
	field:SetPoint("TOPLEFT", edge, "TOPLEFT", 1, -1)
	field:SetPoint("BOTTOMRIGHT", edge, "BOTTOMRIGHT", -1, 1)
	f.label = K.Text(f, 12, WHITE)
	f.label:SetPoint("LEFT", edge, "RIGHT", 8, 0)
	f.label:SetText(label)
	function f.Set()
		local c = get()
		field:SetVertexColor(c[1], c[2], c[3])
	end
	function f.Late(v) if v then f.label:SetTextColor(1, 0.6, 0.1) else f.label:SetTextColor(1, 1, 1) end end
	function f.Enable(on)
		f:EnableMouse(on and true or false)
		f:SetAlpha(on and 1 or 0.5)
	end
	_M.SetScript(f, "OnClick", function()
		sound()
		P.Shut()
		local picker, old = ColorPickerFrame, get()
		old = { old[1], old[2], old[3] }
		picker:Hide()
		picker.func, picker.opacityFunc, picker.cancelFunc = nil, nil, nil
		picker.hasOpacity = false
		picker:SetColorRGB(old[1], old[2], old[3])
		picker.func = function()
			local r, g, b = picker:GetColorRGB()
			change({ r, g, b })
			f.Set()
		end
		picker.cancelFunc = function()
			change(old)
			f.Set()
		end
		picker:SetFrameStrata("FULLSCREEN_DIALOG")
		ShowUIPanel(picker)
	end)
	f.hover = { f }
	return f
end

-- ------------------------------------------------------------------- Buttons, search, scrolling

function P.Button(parent, text, click, width)
	local b = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
	b:SetHeight(22)
	b:SetText(text)
	Tpl.PanelButton(b)
	function b.SetLabel(s)
		b:SetText(s)
		b:SetWidth(math.max(width or 110, math.floor(K.Measure(s, 12) * 1.05 + 30)))
	end
	b.SetLabel(text)
	_M.SetScript(b, "OnClick", function()
		sound("igMainMenuOption")
		GameTooltip:Hide()
		click()
	end)
	-- (Enable of the client's button takes no argument)
	function b.Able(on)
		if on then b:Enable() else b:Disable() end
	end
	b.hover = { b }
	return b
end

function P.Search(name, parent, width, hint, change)
	local e = CreateFrame("EditBox", name, parent)
	e:SetWidth(width)
	e:SetHeight(22)
	e:SetFont(K.FONT, 12)
	e:SetTextColor(1, 1, 1)
	e:SetAutoFocus(false)
	e:SetMaxLetters(40)
	e:SetTextInsets(24, 22, 0, 0)
	local l, r, m = P.Art(e, "common-search-border-left", "BACKGROUND", true), P.Art(e, "common-search-border-right", "BACKGROUND", true),
		P.Art(e, "common-search-border-middle", "BACKGROUND", true)
	for _, t in ipairs({ l, r }) do
		t:SetWidth(9)
		t:SetHeight(23)
	end
	l:SetPoint("LEFT", e, "LEFT", 0, 0)
	r:SetPoint("RIGHT", e, "RIGHT", 0, 0)
	m:SetPoint("TOPLEFT", l, "TOPRIGHT", 0, 0)
	m:SetPoint("BOTTOMRIGHT", r, "BOTTOMLEFT", 0, 0)
	local lens = P.Art(e, "common-search-magnifyingglass", "ARTWORK", true)
	lens:SetWidth(13)
	lens:SetHeight(13)
	lens:SetPoint("LEFT", e, "LEFT", 7, -1)
	lens:SetVertexColor(0.6, 0.6, 0.6)
	local text = K.Text(e, 12, { 0.45, 0.45, 0.45 })
	text:SetPoint("LEFT", e, "LEFT", 24, 0)
	text:SetText(hint)
	local x = CreateFrame("Button", nil, e)
	x:SetWidth(16)
	x:SetHeight(16)
	x:SetPoint("RIGHT", e, "RIGHT", -4, 0)
	P.Art(x, "common-search-clearbutton", "ARTWORK", true):SetAllPoints(x)
	_M.SetScript(x, "OnClick", function()
		sound()
		e:SetText("")
		e:ClearFocus()
	end)
	x:Hide()
	local writing
	local function paint()
		local empty = e:GetText() == ""
		if empty and not writing then text:Show() else text:Hide() end
		if empty then x:Hide() else x:Show() end
	end
	_M.SetScript(e, "OnEditFocusGained", function() writing = true paint() end)
	_M.SetScript(e, "OnEditFocusLost", function() writing = false paint() end)
	_M.SetScript(e, "OnTextChanged", function(self)
		paint()
		change(self:GetText())
	end)
	_M.SetScript(e, "OnEnterPressed", function(self) self:ClearFocus() end)
	_M.SetScript(e, "OnEscapePressed", function(self)
		self:SetText("")
		self:ClearFocus()
	end)
	return e
end

-- a page longer than the window, with Forever's thin scroll bar
function P.Scroll(parent, name)
	local s = CreateFrame("ScrollFrame", name, parent)
	s.child = CreateFrame("Frame", nil, s)
	s.child:SetWidth(10)
	s.child:SetHeight(10)
	s:SetScrollChild(s.child)
	s:EnableMouseWheel(true)
	local bar = CreateFrame("Slider", name .. "Bar", parent)
	bar:SetOrientation("VERTICAL")
	bar:SetWidth(16)
	bar:SetPoint("TOPLEFT", s, "TOPRIGHT", 3, -12)
	bar:SetPoint("BOTTOMLEFT", s, "BOTTOMRIGHT", 3, 12)
	bar:SetThumbTexture(PLAIN)
	bar:GetThumbTexture():SetWidth(16)
	bar:GetThumbTexture():SetHeight(60)
	bar:EnableMouse(true)
	bar:SetMinMaxValues(0, 1)
	bar:SetValueStep(1)
	Tpl.Bar(bar)
	local range, at = 0, 0
	for _, way in ipairs({ -1, 1 }) do local way = way; local way = way
		local b = CreateFrame("Button", nil, bar)
		b:SetWidth(17)
		b:SetHeight(11)
		local art = P.Art(b, way < 0 and "minimal-scrollbar-arrow-top-c60" or "minimal-scrollbar-arrow-bottom-c60")
		art:SetAllPoints(b)
		b:SetPoint(way < 0 and "BOTTOM" or "TOP", bar, way < 0 and "TOP" or "BOTTOM", 0, way < 0 and 1 or -1)
		_M.SetScript(b, "OnClick", function()
			sound()
			s.To(at + way * 60)
		end)
	end
	local function put(v)
		at = math.max(0, math.min(range, v))
		s:SetVerticalScroll(at)
	end
	_M.SetScript(bar, "OnValueChanged", function(self, v)
		P.Shut()
		put(v or 0)
	end)
	function s.To(v)
		put(v)
		bar:SetValue(at)
	end
	function s.At() return at end
	-- in a box: what lies in it goes up to the right edge while there is no scroll bar
	-- (width: of the content beside the bar; bar, edge: how far from the box's edge it ends with and without)
	function s.Spread(box, width, withBar, without, bottom)
		s.spread = function(barred)
			s:SetPoint("BOTTOMRIGHT", box, "BOTTOMRIGHT", -(barred and withBar or without), bottom)
			s.child:SetWidth(barred and width or width + withBar - without)
		end
		s.spread(true)
	end
	function s.Fit(height)
		s.child:SetHeight(height)
		range = math.max(0, height - _M.GetHeight(s))
		bar:SetMinMaxValues(0, math.max(1, range))
		local h = _M.GetHeight(s) - 24
		bar:GetThumbTexture():SetHeight(math.max(30, h * _M.GetHeight(s) / math.max(1, height)))
		s:UpdateScrollChildRect()
		if range > 0 then bar:Show() else bar:Hide() end
		if s.spread then s.spread(range > 0) end
		s.To(at)
	end
	_M.SetScript(s, "OnMouseWheel", function(self, delta)
		P.Shut()
		s.To(at - delta * 60)
	end)
	s.bar = bar
	return s
end
end)
