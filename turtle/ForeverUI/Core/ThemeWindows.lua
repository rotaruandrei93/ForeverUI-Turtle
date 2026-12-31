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
	if w.edge == edge and w.file == file then return end
	w.edge, w.file = edge, file
	local out = edge / 4
	o:ClearAllPoints()
	o:SetPoint("TOPLEFT", w.topLeft, "TOPLEFT", a[1] - out, out - a[2])
	o:SetPoint("BOTTOMRIGHT", w.bottomRight, "BOTTOMRIGHT", out - b[1], b[2] - out)
	o:SetBackdrop({ edgeFile = file, edgeSize = edge })
	o:SetBackdropBorderColor(1, 1, 1, 1)
end
local function dress(frame, w)
	if not Skin.Has("window") then
		if w.over then w.over:Hide() end
		return
	end
	local o = w.over
	if not o then
		o = CreateFrame("Frame", nil, frame)
		w.over = o
		o.foreverTheme = true        -- (dark mode leaves it alone)
		o.ring = _M.CreateTexture(o, nil, "OVERLAY")
		local function level() o:SetFrameLevel(frame:GetFrameLevel() + 9) end
		level()
		_M.SetScript(o, "OnShow", level)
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
	if done then W.Took(texture, name) end
	return done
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
		t = _M.CreateTexture(b, nil, "OVERLAY")
		b.foreverTheme = t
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
	_M.SetTexture(t, Skin.Art(name))
	t:Show()
end

function W.Apply()
	for frame, w in pairs(windows) do
		if w.topLeft and w.bottomRight then dress(frame, w) end
	end
	for _, b in ipairs(ForeverUI.MicroMenu.All()) do over(b, "micro-frame") end
	for _, name in ipairs(BAGS) do over(_G[name], "button") end
end
end)
