ForeverUI_File(function() setfenv(1, ForeverUI_Env)
-- What a theme (Skin.lua) grows around the buffs and debuffs, the members of the raid and the swing timer.
-- The color of a debuff tells what it is: there the theme's picture is grey and takes that color.

local ForeverUI = ForeverUI or {}
_G.ForeverUI = ForeverUI

local W, Skin = ForeverUI.ThemeWindows, ForeverUI.Skin

-- ------------------------------------------------------------------- Buffs

local all = {}             -- every rim there is
local function paint(o)
	local t = o.texture
	if not Skin.Has("aura") then
		if t then t:Hide() end
		return
	end
	if not t then
		t = _M.CreateTexture(o.parent, nil, "OVERLAY")
		t.foreverTheme = true
		o.texture = t
		if o.place then
			o.place(t)
		elseif o.icon then
			-- the line of the picture runs a twelfth inside of it: that is just inside the edge of the icon
			o.fit = function()
				local out = (_M.GetWidth(o.icon) or 0) / 14
				if out == o.out then return end
				o.out = out
				t:ClearAllPoints()
				t:SetPoint("TOPLEFT", o.icon, "TOPLEFT", -out, out)
				t:SetPoint("BOTTOMRIGHT", o.icon, "BOTTOMRIGHT", out, -out)
			end
		else
			-- (the time that is left stands close below)
			t:SetPoint("TOPLEFT", o.parent, "TOPLEFT", 0.7, -0.7)
			t:SetPoint("BOTTOMRIGHT", o.parent, "BOTTOMRIGHT", -0.7, 0.7)
		end
	end
	if o.fit then o.fit() end
	local c = o.color
	local file = Skin.Art(o.picture or c and "aura-tint" or "aura")
	if o.file ~= file then
		o.file = file
		_M.SetTexture(t, file)
	end
	if c then t:SetVertexColor(c[1], c[2], c[3]) else t:SetVertexColor(1, 1, 1) end
	t:Show()
end
local function add(o)
	all[_len(all) + 1] = o
	return o
end

-- a rim of our own rows: on b, around its icon. Without a color it has the theme's
function W.Aura(b, icon, r, g, b_)
	local o = b.foreverRim
	if not o then
		o = add({ parent = b, icon = icon })
		b.foreverRim = o
	end
	if r then
		o.color = o.color or {}
		o.color[1], o.color[2], o.color[3] = r, g, b_
	else
		o.color = nil
	end
	paint(o)
end

-- The edges that the palettes of ShaguTweaks lay around the client's buffs. They go on getting their
-- colors, unseen, and have the right one when there is no theme any more
local NAMES = { "^BuffButton%d+$", "^TempEnchant%d+$", "^TargetFrameBuff%d+$", "^TargetFrameDebuff%d+$", "^ShaguTweaksPlayer%a+%d*$", "^VCB_BF_%a+_BUTTON%d+$" }
local function harmful(b, name)
	return string.find(name, "Debuff", 1, true) or b.buffFilter and string.find(b.buffFilter, "HARMFUL", 1, true)
end
local function says(r, g, b) return math.max(r, g, b) - math.min(r, g, b) > 0.15 end
local function border(b, e)
	local name = b.GetName and b:GetName()
	if type(name) ~= "string" or e.foreverRim then return end
	local ours
	for _, pattern in ipairs(NAMES) do
		if string.find(name, pattern) then ours = true end
	end
	if not ours then return end
	local o = add({ parent = e })
	e.foreverRim = o
	local set = e.SetBackdropBorderColor
	local r, g, bl, a = e:GetBackdropBorderColor()
	o.wish = { r or 1, g or 1, bl or 1, a or 1 }
	function o.update()
		local w, on = o.wish, Skin.Has("aura")
		set(e, w[1], w[2], w[3], on and 0 or w[4])
		-- (dark mode and the palettes leave it alone meanwhile)
		e.foreverTheme = on or nil
		o.color = (harmful(b, name) or e.stPreserveRarityColor) and says(w[1], w[2], w[3]) and w or nil
		paint(o)
	end
	e.SetBackdropBorderColor = function(self, r, g, b, a)
		o.wish = { r, g, b, a or 1 }
		o.update()
	end
	o.update()
end

-- one that says nothing with its color: unseen while there is a theme, whose picture lies where `place` puts it
local function plain(e, picture, place)
	if not e or e.foreverRim then return end
	local o = add({ parent = e, picture = picture, place = place })
	e.foreverRim = o
	local set = e.SetBackdropBorderColor
	local r, g, b, a = e:GetBackdropBorderColor()
	o.wish = { r or 1, g or 1, b or 1, a or 1 }
	function o.update()
		local w, on = o.wish, Skin.Has("aura")
		set(e, w[1], w[2], w[3], on and 0 or w[4])
		e.foreverTheme = on or nil
		paint(o)
	end
	e.SetBackdropBorderColor = function(self, r, g, b, a)
		o.wish = { r, g, b, a or 1 }
		o.update()
	end
	o.update()
end

-- the client's own colored edge around the debuffs of the target, the party and the pet
local function edge(b)
	local name = b and b:GetName()
	local t, icon = name and _G[name .. "Border"], name and _G[name .. "Icon"]
	if not t or not icon or t.foreverRim or b.ShaguTweaks_border then return end
	local o = add({ parent = b, icon = icon })
	t.foreverRim = o
	local set = t.SetVertexColor
	local r, g, bl = t:GetVertexColor()
	o.wish = { r or 1, g or 1, bl or 1 }
	function o.update()
		local w = o.wish
		set(t, w[1], w[2], w[3], Skin.Has("aura") and 0 or 1)
		o.color = w
		paint(o)
	end
	t.SetVertexColor = function(self, r, g, b)
		local w = o.wish
		if w[1] ~= r or w[2] ~= g or w[3] ~= b then o.wish = { r, g, b } end
		o.update()
	end
	o.update()
end

local st = _G["ShaguTweaks"]
if st then
	st.OnBorder = border
	st.OnDebuff = edge
	-- a cast bar, or the frame around the icon of its spell
	st.OnCastbar = function(bar, icon)
		if bar then
			Skin.Castbar(bar)
			-- (the thin border, when that is chosen: the bar's own part of the picture)
			plain(bar.rim, "cast", function(t)
				t:SetTexCoord(22 / 256, 234 / 256, 19 / 64, 50 / 64)
				t:SetPoint("TOPLEFT", bar, "TOPLEFT", -8.5, 9)
				t:SetPoint("BOTTOMRIGHT", bar, "BOTTOMRIGHT", 8.5, -9)
			end)
		end
		plain(icon)
	end
end

local function auras()
	for _, o in ipairs({ { "BuffButton", 0, 47 }, { "TempEnchant", 1, 2 }, { "TargetFrameBuff", 1, 32 }, { "ShaguTweaksPlayerBuff", 1, 40 }, { "ShaguTweaksPlayerDebuff", 1, 40 } }) do
		for i = o[2], o[3] do
			local b = _G[o[1] .. i]
			if b and b.ShaguTweaks_border then border(b, b.ShaguTweaks_border) end
		end
	end
	local names = { "TargetFrameDebuff", "PetFrameDebuff", "TargetofTargetFrameDebuff" }
	for i = 1, 4 do names[_len(names) + 1] = "PartyMemberFrame" .. i .. "Debuff" end
	for _, name in ipairs(names) do
		for i = 1, 16 do edge(_G[name .. i]) end
	end
	for _, o in ipairs(all) do
		if o.update then o.update() else paint(o) end
	end
end

-- ------------------------------------------------------------------- The raid

-- on the edge that two members share, so that there is one line between them
function W.Raid(f)
	local rim = f.foreverRaid
	if not Skin.Has("raid-rim") then
		if rim then rim:Hide() end
		return
	end
	if not rim then
		rim = CreateFrame("Frame", nil, f)
		f.foreverRaid = rim
		rim:SetFrameLevel(f:GetFrameLevel() + 1)
		local t = _M.CreateTexture(rim, nil, "OVERLAY")
		t.foreverTheme = true
		rim.texture = t
		t:SetAllPoints(rim)
		local function fit()
			local x, y = _M.GetWidth(f) * 4 / 98, _M.GetHeight(f) * 4 / 44
			rim:ClearAllPoints()
			rim:SetPoint("TOPLEFT", f, "TOPLEFT", -x, y)
			rim:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", x, -y)
		end
		fit()
		_M.HookScript(f, "OnSizeChanged", fit)
		-- it pales with the rest of who is far away
		if f.fadedRegions then f.fadedRegions[_len(f.fadedRegions) + 1] = t end
		t:SetAlpha(f.rangeAlpha or 1)
	end
	_M.SetTexture(rim.texture, Skin.Art("raid-rim"))
	rim:Show()
end

-- ------------------------------------------------------------------- The swing timer

local function swing()
	for _, key in ipairs({ "mainhand", "offhand", "ranged" }) do
		local bar = _G["ShaguTweaksSwingTimer_" .. key]
		local t = bar and bar.art
		if t then
			local on = Skin.Has("swing-frame")
			if (t.foreverTheme or false) ~= on or on then
				t.foreverTheme = on or nil
				local x, y = on and 6 or 3.5, on and 5.5 or 2.8
				_M.SetTexture(t, Skin.Art("swing-frame"))
				t:SetVertexColor(1, 1, 1)
				if on then t:SetTexCoord(0, 1, 0, 1) else t:SetTexCoord(0, 474 / 512, 0, 41 / 64) end
				t:ClearAllPoints()
				t:SetPoint("TOPLEFT", bar, "TOPLEFT", -x, y)
				t:SetPoint("BOTTOMRIGHT", bar, "BOTTOMRIGHT", x, -y)
				if ForeverUI.DarkMode then ForeverUI.DarkMode.Now(t) end
			end
		end
	end
end
if st then st.OnSwingBars = swing end

-- ------------------------------------------------------------------- The global cooldown

function W.Cooldown()
	local gcd = _G["ForeverUIGlobalCooldown"]
	if not gcd then return end
	-- (a setting puts the ground away, the theme's with it)
	local R = ForeverUI.More
	local wanted = not R or R.Get("gcdBack") ~= false
	local on, t = Skin.Has("cast-thin") and wanted, gcd.rim
	if on and not t then
		t = _M.CreateTexture(gcd, nil, "BACKGROUND")
		t.foreverTheme = true
		gcd.rim = t
		t:SetPoint("TOPLEFT", gcd, "TOPLEFT", -5, 5)
		t:SetPoint("BOTTOMRIGHT", gcd, "BOTTOMRIGHT", 5, -5)
	end
	if on then
		_M.SetTexture(t, Skin.Art("cast-thin"))
		t:Show()
	elseif t then
		t:Hide()
	end
	if wanted and not on then gcd.back:Show() else gcd.back:Hide() end
end

-- ------------------------------------------------------------------- Round buttons at the minimap

-- Those that have a rim in their own picture: a ring over it. The middle of theirs from the middle of the
-- button, and how far from there it runs
local COINS = {
	{ "LFTMinimapButton", 0, 0.3, 12.8 },
	{ "MiniMapBattlefieldFrame", -0.5, 0, 12 },
	{ "TWMiniMapBattlefieldFrame", -0.5, 0, 12 },
	{ "MinimapZoomIn", 0, 1.2, 11.4 },
	{ "MinimapZoomOut", 0, 1.2, 11.4 },
	{ "OutfitterMinimapButton", 0.8, -0.8, 11.5 },
	{ "TrinketMenu_IconFrame", 0.25, -0.25, 11 },
	{ "ActionBarProfiles_IconFrame", 0, 0, 12.4 },
	{ "ForeverUIDial", 0, 0, 16 },
}
local rings = {}
function W.Map()
	Skin.MapButtons()
	local on = Skin.Has("coin-ring")
	for _, c in ipairs(COINS) do
		local button = _G[c[1]]
		local f = rings[c[1]]
		if button and on then
			if not f then
				-- (above whatever the button draws, but not in the way of the mouse)
				f = CreateFrame("Frame", nil, button)
				f.foreverTheme = true
				f.texture = _M.CreateTexture(f, nil, "OVERLAY")
				f.texture.foreverTheme = true
				f.texture:SetAllPoints(f)
				rings[c[1]] = f
			end
			f:SetFrameLevel(button:GetFrameLevel() + 1)
			-- the dial grows with the map
			local k = c[1] == "ForeverUIDial" and _M.GetWidth(button) / 42 or 1
			f:SetWidth(c[4] * k * 48 / 14.7)
			f:SetHeight(c[4] * k * 48 / 14.7)
			f:SetPoint("CENTER", button, "CENTER", c[2] * k, c[3] * k)
			_M.SetTexture(f.texture, Skin.Art("coin-ring"))
			f:Show()
		elseif f then
			f:Hide()
		end
		-- the rim that the dark mode of ShaguTweaks lays over some of them
		local rim = button and button.stMinimapRim
		if rim then
			if on then rim:Hide() else rim:Show() end
		end
	end
	-- the panel that collects them
	plain(_G["ShaguTweaksAddonPanelButton"], nil, function(t)
		local b = t:GetParent()
		t:SetPoint("TOPLEFT", b, "TOPLEFT", -1.5, 1.5)
		t:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", 1.5, -1.5)
	end)
	for _, name in ipairs({ "ShaguTweaksAddonButtonDrawer", "ShaguTweaksAddonButtonSettings", "ShaguTweaksAddonButtonOptions" }) do
		local panel = _G[name]
		if panel and not panel.foreverRim then
			-- (the frame of a window here, not one picture: that is given no place)
			plain(panel, nil, function() end)
			W.Thin(panel, -3)
		end
	end
	local dial = _G["ForeverUIDial"]
	if dial and dial.ring then
		if on then dial.ring:Hide() else dial.ring:Show() end
	end
end
-- (addons can make their buttons at any time)
local watch = CreateFrame("Frame")
local children, passes, left = 0, 0, 2
_M.SetScript(watch, "OnUpdate", function(self, elapsed)
	left = left - elapsed
	if left > 0 then return end
	left = 2
	local now = Minimap:GetNumChildren()
	if now == children and passes > 2 then return end
	children, passes = now, passes + 1
	W.Map()
end)

function W.Hud()
	auras()
	W.Map()
	for _, f in ipairs(ForeverUI.RaidFrame and ForeverUI.RaidFrame.buttons or {}) do W.Raid(f) end
	swing()
	W.Cooldown()
	if ForeverUI.Compact then ForeverUI.Compact.Theme() end
	if ForeverUI.Bubbles then ForeverUI.Bubbles.Refresh() end
end
end)
