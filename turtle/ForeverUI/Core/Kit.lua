ForeverUI_File(function() setfenv(1, ForeverUI_Env)
-- The controls of the settings window: one look, one set of sizes and colors. Every control has
-- Show(value) (quietly, what is in place) and calls back when the player changes it; how it gets
-- there is a movement (Motion.lua).

local ForeverUI = ForeverUI or {}
_G.ForeverUI = ForeverUI

local Motion = ForeverUI.Motion
local K = {}
ForeverUI.Kit = K

local ART = "Interface\\AddOns\\ForeverUI\\art\\ui\\"
local WHITE = "Interface\\Buttons\\WHITE8X8"
K.ART = ART

K.color = {
	window = { 0.028, 0.028, 0.036, 0.97 }, card = { 0.05, 0.05, 0.06, 1 }, field = { 0.09, 0.09, 0.105, 1 },
	line = { 0.21, 0.20, 0.18, 1 }, bronze = { 0.46, 0.36, 0.14, 1 }, tint = { 0.16, 0.135, 0.06, 1 },
	gold = { 1, 0.82, 0 }, white = { 0.95, 0.95, 0.93 }, gray = { 0.58, 0.58, 0.56 }, dim = { 0.40, 0.40, 0.39 }, red = { 1, 0.42, 0.36 },
	off = { 0.24, 0.24, 0.26 },
}
local C = K.color
-- the same for all: height of a control, width of its column
K.height, K.column = 24, 190

local FONT = _G["STANDARD_TEXT_FONT"] or "Fonts\\FRIZQT__.TTF"
K.FONT = FONT

local function mix(a, b, p)
	return a[1] + (b[1] - a[1]) * p, a[2] + (b[2] - a[2]) * p, a[3] + (b[3] - a[3]) * p
end
K.Mix = mix

function K.Text(parent, size, color, justify, layer)
	local fs = _M.CreateFontString(parent, nil, layer or "ARTWORK", "GameFontNormal")
	fs:SetFont(FONT, size)
	fs:SetTextColor(color[1], color[2], color[3])
	fs:SetJustifyH(justify or "LEFT")
	return fs
end

function K.Texture(parent, layer, file, color, alpha)
	local t = _M.CreateTexture(parent, nil, layer or "ARTWORK")
	_M.SetTexture(t, file and (string.find(file, "\\", 1, true) and file or ART .. file) or WHITE)
	if color then t:SetVertexColor(color[1], color[2], color[3], alpha or color[4] or 1) end
	return t
end

function K.Size(region, w, h)
	region:SetWidth(w)
	region:SetHeight(h or w)
end

function K.Panel(f, back, border)
	f:SetBackdrop({ bgFile = WHITE, edgeFile = WHITE, edgeSize = 1, insets = { left = 0, right = 0, top = 0, bottom = 0 } })
	back, border = back or C.card, border or C.line
	f:SetBackdropColor(back[1], back[2], back[3], back[4] or 1)
	f:SetBackdropBorderColor(border[1], border[2], border[3], border[4] or 1)
	return f
end

local meter
-- width of a text on one line
function K.Measure(text, size)
	if not meter then
		meter = K.Text(UIParent, 12, C.white)
		meter:Hide()
	end
	meter:SetFont(FONT, size)
	meter:SetText(text or "")
	return meter:GetStringWidth()
end

-- Text in at most so many lines of this width: the text (cut if need be), lines it takes, whether cut
function K.Wrap(text, size, width, most)
	local lines = math.ceil(K.Measure(text, size) * 1.07 / width)
	if lines <= most then return text, math.max(1, lines), false end
	local keep = math.floor(string.len(text) * most / lines * 0.95)
	local short = string.gsub(string.sub(text, 1, keep), "%s+%S*$", "")
	return short .. "...", most, true
end

-- Capitals, with the accented and Cyrillic letters the client's own function leaves small
function K.Upper(text)
	text = string.gsub(text, "\195([\160-\182\184-\190])", function(c) return "\195" .. string.char(string.byte(c) - 32) end)
	text = string.gsub(text, "\208([\176-\191])", function(c) return "\208" .. string.char(string.byte(c) - 32) end)
	text = string.gsub(text, "\209([\128-\143])", function(c) return "\208" .. string.char(string.byte(c) + 32) end)
	return (string.gsub(text, "[a-z]+", string.upper))
end

-- paint(button, p): p from 0 to 1 as the mouse comes over it
function K.Hover(button, paint, enter, leave)
	_M.SetScript(button, "OnEnter", function(self)
		self.over = true
		Motion.Go(self, "hover", 1, 0.12, paint)
		if enter then enter(self) end
	end)
	_M.SetScript(button, "OnLeave", function(self)
		self.over = nil
		Motion.Go(self, "hover", 0, 0.18, paint)
		if leave then leave(self) end
	end)
	Motion.Go(button, "hover", 0, 0, paint)
end

-- ------------------------------------------------------------------- Buttons
-- kind: nil, "primary" (the one thing to do here) or "quiet"
function K.Button(parent, text, width, kind, click)
	local b = CreateFrame("Button", nil, parent)
	b.label = K.Text(b, 12, C.gold, "CENTER")
	b.label:SetPoint("CENTER", b, "CENTER", 0, 0)
	b.label:SetText(text)
	K.Size(b, width or math.max(80, b.label:GetStringWidth() + 28), K.height)
	K.Panel(b)
	local back, over, border, ink = C.tint, { 0.30, 0.25, 0.10 }, C.bronze, C.gold
	if kind == "primary" then
		back, over, border, ink = { 0.80, 0.62, 0.10 }, { 1, 0.80, 0.22 }, { 1, 0.86, 0.36 }, { 0.10, 0.07, 0 }
		b.label:SetShadowColor(0, 0, 0, 0)
	elseif kind == "quiet" then
		back, over, border, ink = C.field, { 0.17, 0.17, 0.19 }, C.line, C.white
	end
	b.label:SetTextColor(ink[1], ink[2], ink[3])
	K.Hover(b, function(f, p)
		f:SetBackdropColor(mix(back, over, p))
		f:SetBackdropBorderColor(mix(border, C.gold, kind == "quiet" and p * 0.4 or p * 0.7))
	end)
	_M.SetScript(b, "OnMouseDown", function(self) self.label:SetPoint("CENTER", self, "CENTER", 0, -1) end)
	_M.SetScript(b, "OnMouseUp", function(self) self.label:SetPoint("CENTER", self, "CENTER", 0, 0) end)
	_M.SetScript(b, "OnClick", function()
		PlaySound("igMainMenuOptionCheckBoxOn")
		click()
	end)
	b.SetLabel = function(t) b.label:SetText(t) end
	return b
end

-- An icon that lights up
function K.Icon(parent, file, size, click, color)
	local b = CreateFrame("Button", nil, parent)
	K.Size(b, size + 8)
	b.icon = K.Texture(b, "ARTWORK", file, C.gray)
	K.Size(b.icon, size)
	b.icon:SetPoint("CENTER", b, "CENTER", 0, 0)
	K.Hover(b, function(f, p) f.icon:SetVertexColor(mix(C.gray, color or C.gold, p)) end)
	_M.SetScript(b, "OnClick", click)
	return b
end

-- ------------------------------------------------------------------- Switch
function K.Switch(parent, change)
	local b = CreateFrame("Button", nil, parent)
	K.Size(b, 40, 20)
	b:SetHitRectInsets(-8, -8, -8, -8)
	local glow = K.Texture(b, "BACKGROUND", "glow", C.gold, 0)
	K.Size(glow, 78, 44)
	glow:SetPoint("CENTER", b, "CENTER", 0, 0)
	local track = K.Texture(b, "BORDER", "pill", C.off)
	track:SetAllPoints(b)
	local knob = K.Texture(b, "OVERLAY", "knob")
	K.Size(knob, 16)
	local on = false
	local function paint(_, p)
		track:SetVertexColor(mix(C.off, { 0.90, 0.68, 0.08 }, p))
		knob:SetVertexColor(mix({ 0.66, 0.66, 0.68 }, { 1, 1, 1 }, p))
		knob:ClearAllPoints()
		knob:SetPoint("CENTER", b, "LEFT", 10 + 20 * p, 0)
	end
	K.Hover(b, function(_, p) glow:SetVertexColor(1, 0.82, 0, 0.22 * p) end)
	_M.SetScript(b, "OnClick", function()
		on = not on
		PlaySound(on and "igMainMenuOptionCheckBoxOn" or "igMainMenuOptionCheckBoxOff")
		Motion.Go(b, "on", on and 1 or 0, 0.16, paint)
		change(on)
	end)
	function b.Set(value)
		on = value and true or false
		Motion.Go(b, "on", on and 1 or 0, b:IsVisible() and 0.16 or 0, paint)
	end
	return b
end

-- ------------------------------------------------------------------- Slider
-- o: min, max, step, format(value), change(value), release: only once let go
function K.Slider(parent, o)
	local f = CreateFrame("Frame", nil, parent)
	K.Size(f, K.column, K.height)
	local box = CreateFrame("EditBox", nil, f)
	K.Size(box, 48, 20)
	box:SetPoint("RIGHT", f, "RIGHT", 0, 0)
	K.Panel(box, C.field)
	box:SetFont(FONT, 11)
	box:SetTextColor(C.white[1], C.white[2], C.white[3])
	box:SetJustifyH("CENTER")
	box:SetAutoFocus(false)
	box:SetMaxLetters(6)
	local s = CreateFrame("Slider", nil, f)
	s:SetOrientation("HORIZONTAL")
	K.Size(s, K.column - 58, 20)
	s:SetPoint("LEFT", f, "LEFT", 0, 0)
	s:EnableMouse(true)
	-- the client's thumb, unseen, takes the mouse; ours is drawn where the value is
	s:SetThumbTexture(WHITE)
	local own = s:GetThumbTexture()
	if own and own.SetAlpha then
		K.Size(own, 16)
		own:SetAlpha(0)
	end
	local track = K.Texture(s, "BACKGROUND", nil, C.off)
	track:SetHeight(4)
	track:SetPoint("LEFT", s, "LEFT", 4, 0)
	track:SetPoint("RIGHT", s, "RIGHT", -4, 0)
	local fill = K.Texture(s, "BORDER", nil, { 0.90, 0.68, 0.08 })
	fill:SetHeight(4)
	fill:SetPoint("LEFT", s, "LEFT", 4, 0)
	local halo = K.Texture(s, "ARTWORK", "glow", C.gold, 0)
	K.Size(halo, 40)
	local knob = K.Texture(s, "OVERLAY", "knob")
	halo:SetPoint("CENTER", knob, "CENTER", 0, 0)

	local quiet, held, value = true, false, o.min
	local span = K.column - 58 - 16
	local function place(_, p)
		local x = 8 + span * p
		knob:ClearAllPoints()
		knob:SetPoint("CENTER", s, "LEFT", x, 0)
		fill:SetWidth(math.max(1, x - 4))
	end
	local function round(v)
		v = o.min + math.floor((v - o.min) / o.step + 0.5) * o.step
		return math.max(o.min, math.min(o.max, v))
	end
	local function text(v)
		if o.format then return o.format(v) end
		return o.step < 1 and string.format("%.2f", v) or tostring(math.floor(v + 0.5))
	end
	local function share(v) return o.max > o.min and (v - o.min) / (o.max - o.min) or 0 end
	local function lit() return s.over or held end
	local function light()
		Motion.Go(s, "lit", lit() and 1 or 0, 0.14, function(_, p)
			K.Size(knob, 15 + 2 * p)
			halo:SetVertexColor(1, 0.82, 0, 0.30 * p)
			box:SetBackdropBorderColor(mix(C.line, C.bronze, p))
		end)
	end
	light()
	local function take(v)
		if v == value then return end
		value = v
		o.change(v)
	end
	s:SetMinMaxValues(o.min, o.max)
	s:SetValueStep(o.step)
	_M.SetScript(s, "OnValueChanged", function(self, v)
		if quiet or not v then return end
		v = round(v)
		Motion.Stop(s, "at")
		Motion.Tween(s, "at", share(v), share(v), 0, place)
		box:SetText(text(v))
		if not (o.release and held) then take(v) end
	end)
	_M.SetScript(s, "OnMouseDown", function() held = true light() end)
	_M.SetScript(s, "OnMouseUp", function(self)
		held = false
		light()
		take(round(self:GetValue()))
	end)
	_M.SetScript(s, "OnEnter", function() s.over = true light() end)
	_M.SetScript(s, "OnLeave", function() s.over = nil light() end)

	function f.Set(v)
		quiet = true
		v = round(v)
		value = v
		s:SetValue(v)
		Motion.Go(s, "at", share(v), f:IsVisible() and 0.2 or 0, place)
		box:SetText(text(v))
		quiet = false
	end
	-- a number typed in the box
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
			local new = v ~= value
			f.Set(v)
			if new then o.change(v) end
		end
		self:ClearFocus()
	end)
	_M.SetScript(box, "OnEscapePressed", function(self) self:ClearFocus() end)
	function f.Enable(on)
		s:EnableMouse(on)
		box:EnableMouse(on)
	end
	return f
end

-- ------------------------------------------------------------------- A few choices, side by side
function K.Segments(parent, labels, pick)
	local f = CreateFrame("Frame", nil, parent)
	K.Panel(f, C.field)
	local mark = CreateFrame("Frame", nil, f)
	mark:SetHeight(K.height - 4)
	K.Panel(mark, { 0.30, 0.24, 0.08 }, C.bronze)
	local parts, x = {}, 2
	for i, label in ipairs(labels) do local i = i; local i = i
		local b = CreateFrame("Button", nil, f)
		b.text = K.Text(b, 11, C.gray, "CENTER")
		b.text:SetPoint("CENTER", b, "CENTER", 0, 0)
		b.text:SetText(label)
		K.Size(b, b.text:GetStringWidth() + 20, K.height - 4)
		b:SetPoint("LEFT", f, "LEFT", x, 0)
		b:SetFrameLevel(mark:GetFrameLevel() + 2)
		b.x = x
		x = x + _M.GetWidth(b)
		b.paint = function() b.text:SetTextColor(mix(f.now == i and C.gold or b.over and C.white or C.gray, C.white, 0)) end
		_M.SetScript(b, "OnEnter", function() b.over = true b.paint() end)
		_M.SetScript(b, "OnLeave", function() b.over = nil b.paint() end)
		_M.SetScript(b, "OnClick", function()
			if f.now == i then return end
			PlaySound("igMainMenuOptionCheckBoxOn")
			f.Set(i)
			pick(i)
		end)
		parts[i] = b
	end
	K.Size(f, x + 2, K.height)
	function f.Set(i)
		f.now = i
		local b = parts[i]
		for _, p in ipairs(parts) do p.paint() end
		if not b then
			mark:Hide()
			return
		end
		mark:Show()
		Motion.Go(mark, "at", { b.x, _M.GetWidth(b) }, f:IsVisible() and 0.18 or 0, function(m, v)
			m:ClearAllPoints()
			m:SetPoint("LEFT", f, "LEFT", v[1], 0)
			m:SetWidth(v[2])
		end)
	end
	function f.Enable(on)
		for _, b in ipairs(parts) do b:EnableMouse(on) end
	end
	return f
end

-- Width Segments would take, to choose between them and a drop-down
function K.SegmentsWidth(labels)
	local w = 4
	for _, label in ipairs(labels) do w = w + K.Measure(label, 11) + 20 end
	return w
end

-- ------------------------------------------------------------------- Drop-down
-- One list for all of them
local list, catcher
local function shut()
	if list and list:IsShown() then Motion.Close(list) end
	if catcher then catcher:Hide() end
	if list and list.owner then
		Motion.Go(list.owner, "turn", 0, 0.15, list.owner.turn)
		list.owner = nil
	end
end
K.CloseList = shut

local function buildList(owner)
	catcher = CreateFrame("Button", nil, UIParent)
	catcher:SetAllPoints(UIParent)
	catcher:SetFrameStrata("FULLSCREEN_DIALOG")
	_M.RegisterForClicks(catcher, "LeftButtonDown", "RightButtonDown")
	_M.SetScript(catcher, "OnClick", shut)
	catcher:Hide()
	list = CreateFrame("Frame", nil, UIParent)
	list:SetFrameStrata("FULLSCREEN_DIALOG")
	list:SetFrameLevel(catcher:GetFrameLevel() + 5)
	list:EnableMouse(true)
	K.Panel(list, { 0.07, 0.07, 0.08, 0.98 }, C.bronze)
	ForeverUI.ThemeWindows.Thin(list, 0)
	list:Hide()
	list.items = {}
end

local function item(i)
	local b = list.items[i]
	if b then return b end
	b = CreateFrame("Button", nil, list)
	b:SetHeight(22)
	b:SetPoint("TOPLEFT", list, "TOPLEFT", 2, -3 - (i - 1) * 22)
	b:SetPoint("TOPRIGHT", list, "TOPRIGHT", -2, -3 - (i - 1) * 22)
	b.back = K.Texture(b, "BACKGROUND", nil, C.gold, 0)
	b.back:SetAllPoints(b)
	b.mark = K.Texture(b, "ARTWORK", "check", C.gold)
	K.Size(b.mark, 14)
	b.mark:SetPoint("LEFT", b, "LEFT", 6, 0)
	b.text = K.Text(b, 12, C.white)
	b.text:SetPoint("LEFT", b, "LEFT", 26, 0)
	K.Hover(b, function(f, p) f.back:SetVertexColor(1, 0.82, 0, 0.14 * p) end)
	list.items[i] = b
	return b
end

-- fill(): list of { text =, value = } and the value in place; pick(value)
function K.Drop(parent, fill, pick)
	local b = CreateFrame("Button", nil, parent)
	K.Size(b, K.column, K.height)
	K.Panel(b, C.tint, C.bronze)
	b.text = K.Text(b, 12, C.white)
	b.text:SetPoint("LEFT", b, "LEFT", 10, 0)
	b.text:SetPoint("RIGHT", b, "RIGHT", -28, 0)
	b.text:SetHeight(14)
	local arrow = K.Texture(b, "ARTWORK", "chevron", C.gold)
	K.Size(arrow, 16)
	arrow:SetPoint("RIGHT", b, "RIGHT", -8, 0)
	b.turn = function(_, p)
		-- pointing up while open
		arrow:SetTexCoord(0, 1, p, 1 - p)
	end
	b.turn(b, 0)
	K.Hover(b, function(f, p)
		f:SetBackdropColor(mix(C.tint, { 0.26, 0.22, 0.09 }, p))
		f:SetBackdropBorderColor(mix(C.bronze, C.gold, p * 0.7))
	end)
	function b.Set()
		local options, now = fill()
		b.text:SetText("")
		for _, o in ipairs(options) do
			if o.value == now then b.text:SetText(o.text) end
		end
	end
	_M.SetScript(b, "OnClick", function()
		if list and list.owner == b then
			shut()
			return
		end
		if not list then buildList() end
		PlaySound("igMainMenuOptionCheckBoxOn")
		shut()
		local options, now = fill()
		local width = K.column
		for i, o in ipairs(options) do local o = o; local o = o
			local row = item(i)
			row.text:SetText(o.text)
			row.text:SetTextColor(mix(o.value == now and C.gold or C.white, C.white, 0))
			if o.value == now then row.mark:Show() else row.mark:Hide() end
			_M.SetScript(row, "OnClick", function()
				PlaySound("igMainMenuOptionCheckBoxOn")
				shut()
				if o.value ~= now then
					pick(o.value)
					b.Set()
				end
			end)
			row:Show()
			width = math.max(width, row.text:GetStringWidth() + 40)
		end
		for i = _len(options) + 1, _len(list.items) do list.items[i]:Hide() end
		list.owner = b
		K.Size(list, width, _len(options) * 22 + 6)
		list:SetScale(_M.GetEffectiveScale(b) / _M.GetEffectiveScale(UIParent))
		list:ClearAllPoints()
		-- under the button, over it near the bottom of the screen
		if (b:GetBottom() or 0) > _len(options) * 22 + 20 then
			list:SetPoint("TOPRIGHT", b, "BOTTOMRIGHT", 0, -2)
		else
			list:SetPoint("BOTTOMRIGHT", b, "TOPRIGHT", 0, 2)
		end
		catcher:Show()
		Motion.Stop(list, "alpha")
		Motion.Open(list, -8)
		Motion.Go(b, "turn", 0, 0, b.turn)
		Motion.Go(b, "turn", 1, 0.15, b.turn)
	end)
	_M.SetScript(b, "OnHide", function() if list and list.owner == b then shut() end end)
	return b
end

-- ------------------------------------------------------------------- Scrolling
-- A window on something higher: the wheel glides, a thin bar shows where. area.child is the
-- content; area.Fit(height) once it is known.
function K.Scroll(parent, name)
	local s = CreateFrame("ScrollFrame", name, parent)
	s.child = CreateFrame("Frame", nil, s)
	K.Size(s.child, 10)
	s:SetScrollChild(s.child)
	s:EnableMouseWheel(true)
	local bar = CreateFrame("Button", nil, parent)
	bar:SetWidth(10)
	bar:SetPoint("TOPLEFT", s, "TOPRIGHT", 1, 0)
	bar:SetPoint("BOTTOMLEFT", s, "BOTTOMRIGHT", 1, 0)
	local rail = K.Texture(bar, "BACKGROUND", nil, { 1, 1, 1 }, 0.05)
	rail:SetWidth(4)
	rail:SetPoint("TOP", bar, "TOP", 0, 0)
	rail:SetPoint("BOTTOM", bar, "BOTTOM", 0, 0)
	local thumb = K.Texture(bar, "ARTWORK", nil, C.bronze)
	thumb:SetWidth(4)
	local range, at, target = 0, 0, 0
	local function draw()
		local h = _M.GetHeight(s)
		local size = math.max(24, h * h / (h + range))
		thumb:SetHeight(size)
		thumb:ClearAllPoints()
		thumb:SetPoint("TOP", bar, "TOP", 0, -(h - size) * (range > 0 and at / range or 0))
	end
	local function put(_, v)
		at = v
		s:SetVerticalScroll(v)
		draw()
	end
	function s.To(v, seconds)
		target = math.max(0, math.min(range, v))
		Motion.Tween(s, "at", at, target, seconds or 0, put)
	end
	function s.Fit(height)
		range = math.max(0, height - _M.GetHeight(s))
		s:UpdateScrollChildRect()
		if range > 0 then bar:Show() else bar:Hide() end
		s.To(target, 0)
	end
	_M.SetScript(s, "OnMouseWheel", function(self, delta)
		shut()
		s.To(target - delta * 70, 0.18)
	end)
	-- drag the bar
	_M.SetScript(bar, "OnMouseDown", function(self)
		_M.SetScript(self, "OnUpdate", function()
			local _, y = GetCursorPosition()
			y = y / _M.GetEffectiveScale(self)
			local h = _M.GetHeight(s)
			local size = math.max(24, h * h / (h + range))
			s.To((self:GetTop() - y - size / 2) / math.max(1, h - size) * range, 0)
		end)
	end)
	_M.SetScript(bar, "OnMouseUp", function(self) _M.SetScript(self, "OnUpdate", nil) end)
	_M.SetScript(bar, "OnHide", function(self) _M.SetScript(self, "OnUpdate", nil) end)
	return s
end
end)
