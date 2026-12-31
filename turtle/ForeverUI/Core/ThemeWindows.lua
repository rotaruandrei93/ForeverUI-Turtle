ForeverUI_File(function() setfenv(1, ForeverUI_Env)
-- What a theme (Skin.lua) grows over the windows, bags and small buttons. Every window's metal is made of the
-- same corner pictures: here is noted which frame got them, and with a theme it gets an edge over that
-- metal (an edge file, so that it follows every size). Without a theme nothing of this is made.

local ForeverUI = ForeverUI or {}
_G.ForeverUI = ForeverUI

local W = {}
ForeverUI.ThemeWindows = W
local Skin = ForeverUI.Skin

-- The corner pictures. Of the upper left: where the middle of the metal is, from its left and upper side;
-- the ring of a portrait there: its middle, and its size against that of the theme's picture.
-- Of the lower right: the same from its right and lower side. Last: how wide the edge is.
local LEFT = {
	["ui-frame-metal-cornertopleft"] = { 15, 15.5 },
	["ui-frame-portraitmetal-cornertopleft"] = { 15, 15.5, 38, 37.5, 1 },
	["ui-frame-portraitmetal-cornertopleftsmall"] = { 15, 15.5, 26.5, 32.8, 0.67 },
	["ui-frame-diamondmetal-cornertopleft"] = { 8, 8 },
}
local RIGHT = {
	["ui-frame-metal-cornerbottomright"] = { 5.6, 10.7, 48 },
	["ui-frame-diamondmetal-cornerbottomright"] = { 8.5, 8.5, 32 },
}
local RING = 72       -- the picture of the ring

local windows = {}      -- frame -> its two corners and what is laid over them

-- the edge is a quarter outside the middle of the metal; a small window has a narrower one
local function fit(w)
	local a, b, o = LEFT[w.left], RIGHT[w.right], w.over
	local wide, high = _M.GetWidth(o), _M.GetHeight(o)
	local edge = b[3]
	if wide and high and wide > 0 and high > 0 then edge = math.min(edge, math.floor(math.min(wide, high) / 2)) end
	local file = Skin.Art(a[3] and "window-ring" or "window")
	if w.edge == edge and w.file == file then return w.grow() end
	w.edge, w.file = edge, file
	local out = edge / 4
	o:ClearAllPoints()
	o:SetPoint("TOPLEFT", w.topLeft, "TOPLEFT", a[1] - out, out - a[2])
	o:SetPoint("BOTTOMRIGHT", w.bottomRight, "BOTTOMRIGHT", out - b[1], b[2] - out)
	o:SetBackdrop({ edgeFile = file, edgeSize = edge })
	o:SetBackdropBorderColor(1, 1, 1, 1)
	w.grow()
end
-- What a theme grows at places of its own on every window, by the window's size: pieces of its picture
-- "growth", four for each side, over the edge. No two windows have it alike.
local function grow(o, edge, start)
	local wide, high = _M.GetWidth(o) or 0, _M.GetHeight(o) or 0
	local file = Skin.Art("growth")
	local key = file .. math.floor(wide) .. " " .. math.floor(high) .. " " .. edge
	if o.grown == key then return end
	o.grown = key
	o.growth = o.growth or {}
	local k, n = edge / 48, 0
	-- (always the same for the same window)
	local seed = math.floor(wide) * 7 + math.floor(high) * 13 + 5
	local function chance()
		seed = seed * 1103 + 12345
		seed = seed - math.floor(seed / 65536) * 65536
		return math.floor(seed / 16) / 4096
	end
	for i = 1, 5 do chance() end
	if wide > 110 * k and high > 90 * k then
		for side = 0, 3 do
			local down = side < 2
			local long = down and high or wide
			-- not at the corners, which have their own, nor at the button that closes
			local at = ((side == 0 or side == 2) and (start or 34) or side == 1 and 46 or 34) * k + chance() * 40 * k
			local last = long - (side == 2 and 52 or 38) * k
			while at < last do
				n = n + 1
				local t = o.growth[n]
				if not t then
					t = _M.CreateTexture(o, nil, "OVERLAY")
					t.foreverTheme = true
					o.growth[n] = t
				end
				local kind, size = math.min(3, math.floor(chance() * 4)), 32 * k * (0.8 + 0.4 * chance())
				_M.SetTexture(t, file)
				t:SetTexCoord(kind / 4, (kind + 1) / 4, side / 4, (side + 1) / 4)
				t:SetWidth(size)
				t:SetHeight(size)
				t:ClearAllPoints()
				if side == 0 then t:SetPoint("CENTER", o, "TOPLEFT", edge / 4, -at)
				elseif side == 1 then t:SetPoint("CENTER", o, "TOPRIGHT", -edge / 4, -at)
				elseif side == 2 then t:SetPoint("CENTER", o, "TOPLEFT", at, -edge / 4)
				else t:SetPoint("CENTER", o, "BOTTOMLEFT", at, edge / 4) end
				t:Show()
				local step = chance()
				at = at + (26 + 120 * step * step) * k
			end
		end
	end
	for i = n + 1, _len(o.growth) do o.growth[i]:Hide() end
end
W.Grow = grow

local function dress(frame, w)
	if not Skin.Has("window") then
		if w.over then w.over:Hide() end
		return
	end
	local o = w.over
	if not o then
		o = CreateFrame("Frame", nil, frame)
		w.over = o
		function w.grow() grow(o, w.edge, LEFT[w.left][3] and 78 or nil) end
		o.foreverTheme = true        -- (dark mode leaves it alone)
		o.ring = _M.CreateTexture(o, nil, "OVERLAY")
		local function level() o:SetFrameLevel(frame:GetFrameLevel() + 9) end
		level()
		_M.SetScript(o, "OnShow", function()
			level()
			fit(w)
		end)
		_M.SetScript(o, "OnSizeChanged", function() fit(w) end)
	end
	fit(w)
	local a = LEFT[w.left]
	if a[3] then
		_M.SetTexture(o.ring, Skin.Art("portrait"))
		o.ring:SetWidth(RING * a[5])
		o.ring:SetHeight(RING * a[5])
		o.ring:ClearAllPoints()
		o.ring:SetPoint("CENTER", w.topLeft, "TOPLEFT", a[3], -a[4])
		o.ring:Show()
	else
		o.ring:Hide()
	end
	o:Show()
end
-- a picture got this piece of the atlas (AtlasUtil.lua, Templates.lua)
function W.Took(texture, name)
	if W.Inner then W.Inner(texture, name) end
	local left, right = LEFT[name], RIGHT[name]
	if not left and not right then return end
	local frame = texture:GetParent()
	local w = windows[frame] or {}
	windows[frame] = w
	if left then w.topLeft, w.left = texture, name else w.bottomRight, w.right = texture, name end
	if w.topLeft and w.bottomRight then dress(frame, w) end
end
local set = ForeverUI.SetAtlas
function ForeverUI.SetAtlas(texture, name, keep)
	local done = set(texture, name, keep)
	if done then
		W.Took(texture, name)
		if (string.find(name, "^ui%-questtrackerbutton%-") or string.find(name, "^ui%-questtracker%-primary")) and not string.find(name, "red", 1, true) then Skin.TrackerButton(texture) end
	end
	return done
end

-- Tooltips and the lists of dropdowns: the same edge, finer. out: how far outside the frame's own line, which
-- on a tooltip tells the quality of the item and stays to be seen
local thin = {}
local function thinly(frame, w)
	local o = w.over
	if w.off or not Skin.Has("tips") then
		if o then o:Hide() end
		return
	end
	if not o then
		o = CreateFrame("Frame", nil, frame)
		o.foreverTheme = true
		w.over = o
		_M.HookScript(frame, "OnShow", function() thinly(frame, w) end)
		_M.HookScript(frame, "OnSizeChanged", function() thinly(frame, w) end)
	end
	local wide, high = _M.GetWidth(frame) or 0, _M.GetHeight(frame) or 0
	local edge = 24
	if wide > 0 and high > 0 then edge = math.max(8, math.min(edge, math.floor(math.min(wide, high) / 2))) end
	local file = Skin.Art("window")
	if w.edge ~= edge or w.file ~= file then
		w.edge, w.file = edge, file
		local out = edge / 4 + w.out
		o:ClearAllPoints()
		o:SetPoint("TOPLEFT", frame, "TOPLEFT", -out, out)
		o:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", out, -out)
		o:SetBackdrop({ edgeFile = file, edgeSize = edge })
		o:SetBackdropBorderColor(1, 1, 1, 1)
	end
	o:Show()
end
function W.Thin(frame, out)
	local w = { out = out }
	thin[frame] = w
	-- another addon's backdrop in the place of ours
	hooksecurefunc(frame, "SetBackdrop", function(_, other)
		w.off = other and true or nil
		thinly(frame, w)
	end)
	thinly(frame, w)
end

-- the line of a tooltip that says nothing by its color: in the color of the theme's buttons
local LINES = { wildwood = { 0.50, 0.62, 0.27 }, crypt = { 0.52, 0.42, 0.38 } }
function W.TipLine(r, g, b)
	local c = LINES[Skin.Which("tips") or ""]
	if c and (math.max(r, g, b) - math.min(r, g, b) < 0.15 or ForeverUI.DarkMode and ForeverUI.DarkMode.Bronze(r, g, b)) then return c[1], c[2], c[3] end
	return r, g, b
end

-- the buttons of the menu, and those of the bags at the bar
local BAGS = { "MainMenuBarBackpackButton", "CharacterBag0Slot", "CharacterBag1Slot", "CharacterBag2Slot", "CharacterBag3Slot" }
local function over(b, name)
	if not b then return end
	local t = b.foreverTheme
	if not Skin.Has(name) then
		if t then t:Hide() end
		return
	end
	if not t then
		-- (what is made later lies above: the theme's goes over the metal of dark mode)
		if name == "micro-frame" then ForeverUI.MicroMenu.Rim(b) end
		t = _M.CreateTexture(b, nil, "OVERLAY")
		b.foreverTheme = t
		t.foreverTheme = true
		if name == "button" then
			-- the client draws this picture 66 wide on a button of 36
			local k = _M.GetWidth(b) * 66 / 36
			t:SetWidth(k)
			t:SetHeight(k)
			t:SetPoint("CENTER", b, "CENTER", 0, 0)
		else
			t:SetAllPoints(b)
		end
	end
	_M.SetTexture(t, Skin.Art(name, b))
	t:Show()
end

-- ------------------------------------------------------------------- The chat

-- an edge whose line runs `inset` inside of what it is laid around
local function line(o, first, last, edge, inset)
	local out = edge / 4 - inset
	o:ClearAllPoints()
	o:SetPoint("TOPLEFT", first, "TOPLEFT", -out, out)
	o:SetPoint("BOTTOMRIGHT", last, "BOTTOMRIGHT", out, -out)
	o:SetBackdrop({ edgeFile = Skin.Art("window"), edgeSize = edge })
	o:SetBackdropBorderColor(1, 1, 1, 1)
	o:Show()
end
local function edged(parent)
	local o = CreateFrame("Frame", nil, parent)
	o.foreverTheme = true
	return o
end

W.Line, W.Edged, W.Over = line, edged, over

-- around the window: as clear as its ground, which the client fades in under the mouse
local chats = {}
local function chatWindow(i, on)
	local f, ground = _G["ChatFrame" .. i], _G["ChatFrame" .. i .. "Background"]
	if not (f and ground) then return end
	local o = chats[f]
	if not on then
		if o then o:Hide() end
		return
	end
	if not o then
		o = edged(f)
		chats[f] = o
		_M.SetScript(o, "OnUpdate", function(self)
			local a = math.min(1, (ground:GetAlpha() or 0) / (_G["DEFAULT_CHATFRAME_ALPHA"] or 0.25))
			if a ~= self.a then
				self.a = a
				self:SetAlpha(a)
			end
			local wide, high = _M.GetWidth(self), _M.GetHeight(self)
			if wide ~= self.wide or high ~= self.high then
				self.wide, self.high = wide, high
				grow(self, 24)
			end
		end)
	end
	line(o, ground, ground, 24, -1)
	grow(o, 24)
end

-- its tab: three pieces over the client's three, which are hidden meanwhile
local function chatTab(i, on)
	local name = "ChatFrame" .. i .. "Tab"
	local tab = _G[name]
	if not (tab and _G[name .. "Left"] and _G[name .. "Middle"] and _G[name .. "Right"]) then return end
	if not on and not tab.foreverPieces then return end
	tab.foreverPieces = tab.foreverPieces or {}
	for k, v in ipairs({ { "Left", 0, 0.25 }, { "Middle", 0.25, 0.75 }, { "Right", 0.75, 1 } }) do
		local old, t = _G[name .. v[1]], tab.foreverPieces[k]
		if on then
			if not t then
				t = _M.CreateTexture(tab, nil, "BACKGROUND")
				t.foreverTheme = true
				t:SetAllPoints(old)
				tab.foreverPieces[k] = t
			end
			_M.SetTexture(t, Skin.Art("chat-tab"))
			t:SetTexCoord(v[2], v[3], 0, 1)
			t:Show()
			old:Hide()
		else
			t:Hide()
			old:Show()
		end
	end
end

-- where one types
local typing
local function chatInput(on)
	local box = _G["ChatFrameEditBox"]
	local left, right = _G["ChatFrameEditBoxLeft"], _G["ChatFrameEditBoxRight"]
	if not (box and left and right) then return end
	if not typing then
		if not on then return end
		typing = { edge = edged(box), ground = _M.CreateTexture(box, nil, "BACKGROUND"), old = {} }
		for _, r in ipairs({ _M.GetRegions(box) }) do
			if r:GetObjectType() == "Texture" and string.find(string.lower(r:GetTexture() or ""), "chatinputborder", 1, true) then
				typing.old[_len(typing.old) + 1] = r
			end
		end
		typing.ground.foreverTheme = true
		_M.SetTexture(typing.ground, 0.04, 0.04, 0.035, 0.85)
		typing.ground:SetPoint("TOPLEFT", left, "TOPLEFT", 4, -4)
		typing.ground:SetPoint("BOTTOMRIGHT", right, "BOTTOMRIGHT", -4, 4)
	end
	for _, r in ipairs(typing.old) do
		if on then r:Hide() else r:Show() end
	end
	if on then
		line(typing.edge, left, right, 15, 3.5)
		typing.ground:Show()
	else
		typing.edge:Hide()
		typing.ground:Hide()
	end
end

local function chat()
	local on = Skin.Has("chat-tab")
	for i = 1, NUM_CHAT_WINDOWS or 7 do
		chatWindow(i, on)
		chatTab(i, on)
		for _, part in ipairs({ "UpButton", "DownButton", "BottomButton" }) do over(_G["ChatFrame" .. i .. part], "chat-button") end
	end
	over(_G["ChatFrameMenuButton"], "chat-button")
	over(_G["ChatFrameCopyButton"], "chat-button")
	chatInput(on)
end

function W.Apply()
	Skin.Popups()
	for frame, w in pairs(windows) do
		if w.topLeft and w.bottomRight then dress(frame, w) end
	end
	for frame, w in pairs(thin) do thinly(frame, w) end
	ForeverUI.MicroMenu.Theme()
	for _, b in ipairs(ForeverUI.MicroMenu.All()) do over(b, "micro-frame") end
	for _, name in ipairs(BAGS) do over(_G[name], "button") end
	chat()
	W.Hud()
	W.Popups()
	for frame in pairs(thin) do
		local c = frame.foreverSaid
		if c then ForeverUI.Tooltips.Tint(frame, false, c[1], c[2], c[3], c[4]) end
	end
	if ForeverUI.Effects and ForeverUI.Effects.PlatesTheme then ForeverUI.Effects.PlatesTheme() end
end
end)
