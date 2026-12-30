ForeverUI_File(function() setfenv(1, ForeverUI_Env)
-- The one way to arrange the interface: hold Ctrl+Shift+Alt. Every movable element (ForeverUI_Movables,
-- Start.lua) gets an outline with its name; dragging moves it, a right-click puts it back, the mouse
-- wheel resizes those that can be. Nothing reacts without the three keys, so that no click or key of
-- the game is taken away.
-- ForeverUIDB: noSnap, noGrid

local ForeverUI = ForeverUI or {}
_G.ForeverUI = ForeverUI

local Motion = ForeverUI.Motion
local N = ForeverUI.MoverTexts
local list = ForeverUI_Movables

local V = {}
ForeverUI.Mover = V

local GAP = ForeverUI_GAP      -- between two bars side by side
local REACH = 7                -- how near an edge takes hold
local GRID = 32
local WHITE = "Interface\\Buttons\\WHITE8X8"

local veils, stage, guides, banner = {}, nil, {}, nil
local drag

local function screen() return _M.GetWidth(UIParent), _M.GetHeight(UIParent) end
local function cursor()
	local x, y = GetCursorPosition()
	local k = _M.GetEffectiveScale(UIParent)
	return x / k, y / k
end
local function unit(frame) return _M.GetEffectiveScale(frame) / _M.GetEffectiveScale(UIParent) end

local frameOf = ForeverUI_FrameOf

local function present(element)
	if element.usable and not element.usable() then return false end
	local frame = frameOf(element)
	if not frame then return false end
	if element.shown then return element.shown() and true or false end
	return frame:IsVisible() and true or false
end

-- What is seen of an element: left, bottom, right, top in units of the screen
local function bounds(element)
	local parts = element.parts and element.parts() or { frameOf(element) }
	local l, b, r, t
	for i = 1, 40 do
		local f = parts[i]
		if f and f:GetLeft() and f:GetBottom() then
			local k = unit(f)
			local x, y = f:GetLeft() * k, f:GetBottom() * k
			local x2, y2 = x + _M.GetWidth(f) * k, y + _M.GetHeight(f) * k
			l, b, r, t = math.min(l or x, x), math.min(b or y, y), math.max(r or x2, x2), math.max(t or y2, y2)
		end
	end
	return l, b, r, t
end

-- ------------------------------------------------------------------- Snapping

-- Best of the places offered: { value, line } by its distance to v
local function nearest(v, offers)
	local best, line, far
	for _, o in ipairs(offers) do
		local d = math.abs(o[1] - v)
		if d <= REACH and (not far or d < far) then best, line, far = o[1], o[2], d end
	end
	return best or v, line
end

-- left and bottom of a box of w x h, taken by the edges and middles of what is around it
local function snap(element, l, b, w, h)
	if ForeverUIDB.noSnap then return l, b end
	local W, H = screen()
	local xs, ys = { { 0, 0 }, { W - w, W }, { (W - w) / 2, W / 2 } }, { { 0, 0 }, { H - h, H }, { (H - h) / 2, H / 2 } }
	for id, veil in pairs(veils) do
		if veil.element ~= element and veil:IsShown() and veil.box then
			local o = veil.box
			-- only what is near: a far bar must not pull
			if l < o[3] + 60 and l + w > o[1] - 60 and b < o[4] + 60 and b + h > o[2] - 60 then
				xs[_len(xs) + 1] = { o[1], o[1] }
				xs[_len(xs) + 1] = { o[3] - w, o[3] }
				xs[_len(xs) + 1] = { (o[1] + o[3] - w) / 2, (o[1] + o[3]) / 2 }
				ys[_len(ys) + 1] = { o[2], o[2] }
				ys[_len(ys) + 1] = { o[4] - h, o[4] }
				ys[_len(ys) + 1] = { (o[2] + o[4] - h) / 2, (o[2] + o[4]) / 2 }
				if b < o[4] and b + h > o[2] then
					xs[_len(xs) + 1] = { o[3] + GAP, o[3] + GAP }
					xs[_len(xs) + 1] = { o[1] - GAP - w, o[1] - GAP }
				end
				if l < o[3] and l + w > o[1] then
					ys[_len(ys) + 1] = { o[4] + GAP, o[4] + GAP }
					ys[_len(ys) + 1] = { o[2] - GAP - h, o[2] - GAP }
				end
			end
		end
	end
	local x, vertical = nearest(l, xs)
	local y, horizontal = nearest(b, ys)
	return x, y, vertical, horizontal
end

local function line(i, at, upright)
	local t = guides[i]
	if not at then
		t:Hide()
		return
	end
	t:ClearAllPoints()
	if upright then
		t:SetPoint("TOP", stage, "TOPLEFT", at, 0)
		t:SetPoint("BOTTOM", stage, "BOTTOMLEFT", at, 0)
	else
		t:SetPoint("LEFT", stage, "BOTTOMLEFT", 0, at)
		t:SetPoint("RIGHT", stage, "BOTTOMRIGHT", 0, at)
	end
	t:Show()
end

-- ------------------------------------------------------------------- Outlines

-- WoW Forever's: light blue, brighter under the mouse, yellow what is being moved
local LINE = 8                 -- its line runs in the middle of the 16 pixels of each piece
local function dressed(veil, look)
	local set = CreateFrame("Frame", nil, veil)
	set:SetAllPoints(veil)
	set:SetFrameLevel(veil:GetFrameLevel())
	local name = "editmode-actionbar-" .. look .. "-nineslice-"
	local function piece(atlas, layer)
		local t = _M.CreateTexture(set, nil, layer)
		ForeverUI.SetAtlas(t, atlas)
		return t
	end
	set.corners, set.edges = {}, {}
	set.ground = piece(name .. "center", "BACKGROUND")
	set.ground:SetPoint("TOPLEFT", set, "TOPLEFT", 1, -1)
	set.ground:SetPoint("BOTTOMRIGHT", set, "BOTTOMRIGHT", -1, 1)
	for i, point in ipairs({ "TOPLEFT", "TOPRIGHT", "BOTTOMLEFT", "BOTTOMRIGHT" }) do
		local t = piece(name .. "corner", "BORDER")
		local a, b, c, d = 0.03125, 0.53125, look == "selected" and 0.355469 or 0.285156, look == "selected" and 0.417969 or 0.347656
		if i == 2 or i == 4 then a, b = b, a end
		if i > 2 then c, d = d, c end
		t:SetTexCoord(a, b, c, d)
		t:SetPoint(point, set, point, (i == 2 or i == 4) and LINE or -LINE, i > 2 and -LINE or LINE)
		set.corners[i] = t
	end
	local tl, tr, bl, br = set.corners[1], set.corners[2], set.corners[3], set.corners[4]
	for i, e in ipairs({ { "_", "edgetop", tl, tr }, { "_", "edgebottom", bl, br }, { "!", "edgeleft", tl, bl }, { "!", "edgeright", tr, br } }) do
		local t = piece(e[1] .. name .. e[2], "BORDER")
		if i < 3 then
			t:SetPoint("TOPLEFT", e[3], "TOPRIGHT", 0, 0)
			t:SetPoint("BOTTOMRIGHT", e[4], "BOTTOMLEFT", 0, 0)
		else
			t:SetPoint("TOPLEFT", e[3], "BOTTOMLEFT", 0, 0)
			t:SetPoint("BOTTOMRIGHT", e[4], "TOPRIGHT", 0, 0)
		end
		set.edges[i] = t
	end
	return set
end
-- the corners of something low meet in its middle
local function fitted(set, w, h)
	local size = math.min(16, w, h)
	if set.size == size then return end
	set.size = size
	for _, t in ipairs(set.corners) do
		t:SetWidth(size)
		t:SetHeight(size)
	end
end

local function paint(veil)
	local active = drag and drag.veil == veil
	local on = active or veil.over
	if active and not veil.chosen then
		veil.chosen = dressed(veil, "selected")
	end
	if veil.chosen then
		fitted(veil.chosen, _M.GetWidth(veil), _M.GetHeight(veil))
		if active then veil.chosen:Show() else veil.chosen:Hide() end
	end
	if active then veil.look:Hide() else veil.look:Show() end
	fitted(veil.look, _M.GetWidth(veil), _M.GetHeight(veil))
	Motion.Go(veil, "tone", on and 1 or 0, 0.12, function(v, p) v.look.ground:SetAlpha(0.75 + 0.6 * p > 1 and 1 or 0.75 + 0.6 * p) end)
	local element = veil.element
	local text = element.label
	if element.scale and on and element.scale.get() ~= 1 then text = text .. "  " .. math.floor(element.scale.get() * 100 + 0.5) .. "%" end
	veil.text:SetText(text)
	-- the name only shows under the mouse; one wider than its element goes on several lines
	local wide = _M.GetWidth(veil)
	local tall = ForeverUI.Kit.Measure(text, 12) >= wide + 8 and _M.GetHeight(veil) > 60
	veil.text:SetWidth(tall and wide or 0)
	veil.text:SetAlpha(on and 1 or 0)
end

local function follow(veil)
	local l, b, r, t = bounds(veil.element)
	if not l then
		veil:Hide()
		return
	end
	veil.box = { l, b, r, t }
	veil:ClearAllPoints()
	veil:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", l - 2, b - 2)
	veil:SetWidth(math.max(12, r - l + 4))
	veil:SetHeight(math.max(12, t - b + 4))
end

local function stopDrag()
	if not drag then return end
	local old = drag
	drag = nil
	line(1)
	line(2)
	if old.element.done then old.element.done() end
	ForeverUI_Settle()
	paint(old.veil)
end

local function startDrag(veil, sizing)
	stopDrag()
	local element = veil.element
	if element.start then element.start() end
	local frame = frameOf(element)
	local left, top, bottom = frame:GetLeft(), frame:GetTop(), frame:GetBottom()
	if not (left and top and bottom) then return end
	follow(veil)
	local x, y = cursor()
	drag = { veil = veil, element = element, frame = frame, sizing = sizing, x = x, y = y, left = left, top = top, bottom = bottom,
		width = _M.GetWidth(frame), height = _M.GetHeight(frame), box = veil.box }
	paint(veil)
end

local function dragged()
	local x, y = cursor()
	local dx, dy = x - drag.x, y - drag.y
	local k, box = unit(drag.frame), drag.box
	if drag.sizing then
		drag.element.resize(drag.width + dx / k, drag.height - dy / k)
	else
		-- a click is not a move
		if not drag.going and math.abs(dx) + math.abs(dy) < 3 then return end
		drag.going = true
		local W, H = screen()
		local w, h = box[3] - box[1], box[4] - box[2]
		local l = math.max(0, math.min(math.max(0, W - w), box[1] + dx))
		local b = math.max(0, math.min(math.max(0, H - h), box[2] + dy))
		local vertical, horizontal
		l, b, vertical, horizontal = snap(drag.element, l, b, w, h)
		line(1, vertical, true)
		line(2, horizontal, false)
		dx, dy = (l - box[1]) / k, (b - box[2]) / k
		drag.element.move(drag.left + dx, drag.top + dy, drag.bottom + dy)
	end
	follow(drag.veil)
end

local function veilFor(element)
	local veil = veils[element.id]
	if veil then
		veil.element = element
		return veil
	end
	veil = CreateFrame("Button", nil, stage)
	veils[element.id] = veil
	veil.element = element
	veil:SetFrameLevel(stage:GetFrameLevel() + 5)
	veil.look = dressed(veil, "highlight")
	local over = CreateFrame("Frame", nil, veil)
	over:SetAllPoints(veil)
	over:SetFrameLevel(veil:GetFrameLevel() + 2)
	veil.text = _M.CreateFontString(over, nil, "OVERLAY", "GameFontNormal")
	veil.text:SetFont(ForeverUI.Kit.FONT, 12, "OUTLINE")
	veil.text:SetPoint("CENTER", veil, "CENTER", 0, 0)
	_M.RegisterForClicks(veil, "LeftButtonUp", "RightButtonUp")
	_M.SetScript(veil, "OnMouseDown", function(self, button)
		if button == "LeftButton" then startDrag(self) end
	end)
	_M.SetScript(veil, "OnMouseUp", function(self, button)
		if button == "LeftButton" then
			stopDrag()
		elseif button == "RightButton" and not drag then
			self.element.reset()
			follow(self)
			paint(self)
		end
	end)
	_M.SetScript(veil, "OnEnter", function(self)
		self.over = true
		-- above its neighbours while under the mouse
		self:SetFrameLevel(stage:GetFrameLevel() + 8)
		paint(self)
	end)
	_M.SetScript(veil, "OnLeave", function(self)
		self.over = nil
		self:SetFrameLevel(stage:GetFrameLevel() + 5)
		paint(self)
	end)
	_M.SetScript(veil, "OnMouseWheel", function(self, delta)
		local scale = self.element.scale
		if not scale then return end
		scale.set(math.max(0.5, math.min(2, math.floor((scale.get() + 0.05 * delta) * 20 + 0.5) / 20)))
		follow(self)
		paint(self)
	end)
	if element.resize then
		local grip = CreateFrame("Button", nil, veil)
		veil.grip = grip
		grip:SetWidth(14)
		grip:SetHeight(14)
		grip:SetPoint("BOTTOMRIGHT", veil, "BOTTOMRIGHT", 0, 0)
		local t = _M.CreateTexture(grip, nil, "OVERLAY")
		_M.SetTexture(t, "Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up")
		t:SetAllPoints(grip)
		_M.SetScript(grip, "OnMouseDown", function() startDrag(veil, true) end)
		_M.SetScript(grip, "OnMouseUp", stopDrag)
	end
	return veil
end

-- ------------------------------------------------------------------- The stage

local function build()
	stage = CreateFrame("Frame", "ForeverUIMover", UIParent)
	stage:SetAllPoints(UIParent)
	stage:SetFrameStrata("FULLSCREEN_DIALOG")
	stage:Hide()
	stage.grid = CreateFrame("Frame", nil, stage)
	stage.grid:SetAllPoints(stage)
	stage.grid:SetFrameLevel(stage:GetFrameLevel() + 1)
	local W, H = screen()
	local function rule(upright, at, middle)
		local t = _M.CreateTexture(stage.grid, nil, middle and "BORDER" or "BACKGROUND")
		_M.SetTexture(t, WHITE)
		if middle then t:SetVertexColor(1, 0.82, 0, 0.45) else t:SetVertexColor(1, 1, 1, 0.07) end
		if upright then
			t:SetWidth(1)
			t:SetPoint("TOP", stage, "TOP", at, 0)
			t:SetPoint("BOTTOM", stage, "BOTTOM", at, 0)
		else
			t:SetHeight(1)
			t:SetPoint("LEFT", stage, "LEFT", 0, at)
			t:SetPoint("RIGHT", stage, "RIGHT", 0, at)
		end
	end
	-- from the middle of the screen outwards, enough for the smallest size of the interface too
	local more = ForeverUI.Scale.Get() / ForeverUI.Scale.min
	W, H = W * more, H * more
	for i = -math.floor(W / 2 / GRID), math.floor(W / 2 / GRID) do rule(true, i * GRID, i == 0) end
	for i = -math.floor(H / 2 / GRID), math.floor(H / 2 / GRID) do rule(false, i * GRID, i == 0) end
	for i = 1, 2 do
		local t = _M.CreateTexture(stage, nil, "ARTWORK")
		_M.SetTexture(t, WHITE)
		t:SetVertexColor(0.35, 0.85, 1, 0.9)
		if i == 1 then t:SetWidth(1) else t:SetHeight(1) end
		t:Hide()
		guides[i] = t
	end
	banner = CreateFrame("Frame", nil, stage)
	banner:SetHeight(88)
	banner:SetPoint("TOP", stage, "TOP", 0, -56)
	banner:SetFrameLevel(stage:GetFrameLevel() + 40)
	banner:EnableMouse(true)
	-- the frame of the other windows
	local look = ForeverUI.Templates.Window(banner, N.title)
	_M.SetTexture(look.background, 0.1216, 0.1176, 0.1294, 0.96)
	local help = _M.CreateFontString(banner, nil, "OVERLAY", "GameFontHighlightSmall")
	help:SetPoint("TOP", banner, "TOP", 0, -34)
	help:SetText(N.help)
	banner:SetWidth(math.max(400, help:GetStringWidth() + 48))
	stage.done = CreateFrame("Button", "ForeverUIMoverDone", stage, "UIPanelButtonTemplate")
	stage.done:SetFrameLevel(stage:GetFrameLevel() + 60)
	stage.done:SetWidth(130)
	stage.done:SetHeight(24)
	stage.done:SetPoint("BOTTOM", banner, "BOTTOM", 0, 11)
	stage.done:SetText(_G["DONE"] or "Done")
	_M.SetScript(stage.done, "OnClick", function() V.Hold(false) end)
	stage.done:Hide()
	-- the Esc key puts it away as it does with windows, and that ends it
	_M.SetScript(stage.done, "OnHide", function() if V.held then V.Hold(false) end end)
	table.insert(UISpecialFrames, "ForeverUIMoverDone")
	local fight = CreateFrame("Frame", nil, stage)
	_M.RegisterEvent(fight, "PLAYER_REGEN_DISABLED")
	_M.SetScript(fight, "OnEvent", function() if V.held then V.Hold(false) end end)
end

local function catch(veil, on)
	if veil.catches == on then return end
	veil.catches = on
	veil:EnableMouse(on)
	veil:EnableMouseWheel(on)
	if veil.grip then veil.grip:EnableMouse(on) end
end

local function refresh()
	for _, id in ipairs(list.order) do
		local element = list.byID[id]
		local there = present(element)
		if there then
			local veil = veilFor(element)
			veil:Show()
			catch(veil, true)
			follow(veil)
			paint(veil)
		elseif veils[id] and not (drag and drag.element == element) then
			catch(veils[id], false)
			veils[id]:Hide()
		end
	end
end

local function preview(on)
	for _, id in ipairs(list.order) do
		local element = list.byID[id]
		if element.preview and (not on or not element.usable or element.usable()) then element.preview(on) end
	end
end

V.active = false
local function start()
	V.active = true
	if not stage then build() end
	preview(true)
	if ForeverUIDB.noGrid then stage.grid:Hide() else stage.grid:Show() end
	stage:SetAlpha(0)
	stage:Show()
	refresh()
	Motion.Fade(stage, 1, 0.15)
end

local function stop()
	stopDrag()
	V.active = false
	-- out of the way of the mouse at once, seen a moment longer
	for _, veil in pairs(veils) do
		veil.over = nil
		catch(veil, false)
	end
	Motion.Fade(stage, 0, 0.12, function()
		if V.active then return end
		stage:Hide()
		-- 1.12 lets a hidden frame that is told to take the mouse take it: they stay deaf, and out of
		-- the picture, until they are shown again
		for _, veil in pairs(veils) do
			veil:Hide()
			veil:ClearAllPoints()
			veil:SetPoint("BOTTOMRIGHT", UIParent, "TOPLEFT", -100, 100)
		end
	end)
	preview(false)
end

-- On until it is told to end: from the settings, for whoever does not want to hold three keys
function V.Hold(on)
	if on and UnitAffectingCombat("player") then
		UIErrorsFrame:AddMessage(ERR_NOT_IN_COMBAT, 1, 0.1, 0.1, 1)
		return
	end
	V.held = on or nil
	if on and not V.active then start() elseif not on and V.active then stop() end
	if not stage then return end
	if on then stage.done:Show() else stage.done:Hide() end
end

-- Everything back to its own place and size
function V.Reset()
	for _, id in ipairs(list.order) do
		local element = list.byID[id]
		if element.moved() then element.reset() end
		if element.scale and element.scale.get() ~= 1 then element.scale.set(1) end
	end
	-- Turtle's dungeon button can be dragged off the minimap with Ctrl alone
	local eye = _G["LFTMinimapButton"]
	-- (in the addon panel it already has its place)
	if eye and (eye:GetParent() == UIParent or eye:GetParent() == Minimap) then
		if eye:IsMovable() then eye:SetUserPlaced(false) end
		eye:SetParent(Minimap)
		eye:ClearAllPoints()
		eye:SetPoint("LEFT", Minimap, "LEFT", -22, -14)
	end
	if V.active then refresh() end
end

-- how many are away from their own place
function V.Moved()
	local count = 0
	for _, id in ipairs(list.order) do
		if list.byID[id].moved() then count = count + 1 end
	end
	return count
end

-- ------------------------------------------------------------------- The three keys
-- ClassicAPI knows them before the client's own functions do
local shift = _G["IsLeftShiftKeyDown"] and function() return _G["IsLeftShiftKeyDown"]() or _G["IsRightShiftKeyDown"]() end or IsShiftKeyDown
local control = _G["IsLeftControlKeyDown"] and function() return _G["IsLeftControlKeyDown"]() or _G["IsRightControlKeyDown"]() end or IsControlKeyDown
local alt = _G["IsLeftAltKeyDown"] and function() return _G["IsLeftAltKeyDown"]() or _G["IsRightAltKeyDown"]() end or IsAltKeyDown
function V.KeysDown()
	return V.held or shift() and control() and alt() and true or false
end

local driver = CreateFrame("Frame")
local wait, slow = 0, 0
_M.SetScript(driver, "OnUpdate", function(self, elapsed)
	if drag then
		if V.KeysDown() then dragged() else stop() end
		return
	end
	wait = wait - elapsed
	if wait > 0 then return end
	wait = 0.05
	local down = V.KeysDown()
	if down ~= V.active then
		if down then start() else stop() end
	elseif down then
		slow = slow + 1
		if slow >= 5 then
			slow = 0
			refresh()
		end
	end
end)
end)
