ForeverUI_File(function() setfenv(1, ForeverUI_Env)
-- What the Forever interface shows in passing: resting and fighting on the player's frame, combo
-- points around the target's portrait, the level-up banner, nameplates.
-- Layout and timings after DragonUI by NeticSoul and contributors (MIT License,
-- tools/dragonui/LICENSE.txt), written anew for 1.12.

local ForeverUI = ForeverUI or {}
_G.ForeverUI = ForeverUI

local FX = {}
ForeverUI.Effects = FX

local Motion, K, N = ForeverUI.Motion, ForeverUI.Kit, ForeverUI.MoverTexts
local SKIN = "Interface\\AddOns\\ForeverUI\\art\\skin\\"
local GOLD = { 1, 0.82, 0 }

-- One cell of a sheet of frames
local function cell(texture, atlas, columns, rows, index)
	local e = ForeverUI.AtlasEntry(atlas)
	if not e then return end
	local row = math.floor(index / columns)
	local column = index - row * columns
	local w, h = (e[3] - e[2]) / columns, (e[5] - e[4]) / rows
	texture:SetTexCoord(e[2] + column * w, e[2] + (column + 1) * w, e[4] + row * h, e[4] + (row + 1) * h)
end

-- ------------------------------------------------------------------- Resting and fighting
-- The client's light has the outline of its own frame: ours follows it, on the outline of the art

local function playerStates()
	local client = PlayerStatusTexture
	local light = _M.CreateTexture(client:GetParent(), nil, "OVERLAY")
	_M.SetTexture(light, SKIN .. "status")
	light:SetBlendMode("ADD")
	light:SetWidth(232)
	light:SetHeight(100)
	light:SetPoint("TOPLEFT", PlayerFrame, "TOPLEFT", 0, 0)
	light:SetTexCoord(1, 0.09375, 0, 0.78125)
	light:Hide()
	FX.light = light
	client:SetAlpha(0)
	client.SetAlpha = function(self, a) light:SetAlpha(0.15 + 0.6 * a) end
	client.SetVertexColor = function(self, r, g, b) light:SetVertexColor(r, g, b) end

	local rest = CreateFrame("Frame", nil, PlayerFrame)
	rest:SetFrameLevel(PlayerFrame:GetFrameLevel() + 6)
	rest:SetWidth(30)
	rest:SetHeight(30)
	rest:SetPoint("CENTER", PlayerFrame, "TOPLEFT", 102, -15)
	local z = _M.CreateTexture(rest, nil, "OVERLAY")
	z:SetAllPoints(rest)
	ForeverUI.SetAtlas(z, "ui-hud-unitframe-player-rest-flipbook", true)
	cell(z, "ui-hud-unitframe-player-rest-flipbook", 6, 7, 28)
	rest:Hide()
	FX.rest = rest

	PlayerRestIcon:SetAlpha(0)
	for _, name in ipairs({ "PlayerRestGlow", "PlayerAttackGlow", "PlayerAttackBackground" }) do
		if _G[name] then _G[name]:SetAlpha(0) end
	end
	ForeverUI.SetAtlas(PlayerAttackIcon, "ui-hud-unitframe-player-combaticon")
	PlayerAttackIcon:ClearAllPoints()
	PlayerAttackIcon:SetPoint("CENTER", PlayerFrame, "TOPLEFT", 52.5, -65.5)

	local function update()
		if client:IsShown() then light:Show() else light:Hide() end
		PlayerLevelText:SetAlpha(PlayerAttackIcon:IsShown() and 0 or 1)
		if not PlayerRestIcon:IsShown() then
			Motion.Stop(rest, "zzz")
			rest:Hide()
		elseif not rest:IsShown() then
			rest:Show()
			Motion.Loop(rest, "zzz", function(_, t)
				local i = math.floor(t * 28)
				cell(z, "ui-hud-unitframe-player-rest-flipbook", 6, 7, i - math.floor(i / 42) * 42)
			end)
		end
	end
	hooksecurefunc("PlayerFrame_UpdateStatus", update)
	PlayerFrame_UpdateStatus()
end

-- ------------------------------------------------------------------- Combo points
-- Five on an arc around the portrait, the first at the top

local POINTS, SCALE, RADIUS, FIRST, STEP = 5, 0.7, 41, 74, -21

local function comboPoints()
	local f = CreateFrame("Frame", "ForeverUICombo", TargetFrame)
	f:SetWidth(1)
	f:SetHeight(1)
	-- the middle of the ring
	f:SetPoint("CENTER", TargetFrame, "TOPLEFT", 158, -44)
	f:SetFrameLevel(TargetFrame:GetFrameLevel() + 6)
	f:Hide()
	FX.combo = f
	local function layer(p, level, atlas, y)
		local t = _M.CreateTexture(p, nil, level)
		ForeverUI.SetAtlas(t, atlas)
		t:SetWidth(_M.GetWidth(t) * SCALE)
		t:SetHeight(_M.GetHeight(t) * SCALE)
		t:SetPoint("CENTER", p, "CENTER", 0, (y or 0) * SCALE)
		return t
	end
	local points = {}
	for i = 1, POINTS do
		local p = CreateFrame("Frame", nil, f)
		p:SetWidth(20 * SCALE)
		p:SetHeight(20 * SCALE)
		local angle = math.rad(FIRST + STEP * (i - 1))
		p:SetPoint("CENTER", f, "CENTER", RADIUS * math.cos(angle), RADIUS * math.sin(angle))
		layer(p, "BACKGROUND", "uf-roguecp-bg-shadow", -2)
		layer(p, "BORDER", "uf-roguecp-bg-dis")
		p.icon = layer(p, "ARTWORK", "uf-roguecp-icon-red")
		p.icon:SetAlpha(0)
		p.slash = layer(p, "OVERLAY", "uf-roguecp-slash-red")
		p.slash:SetWidth(43 * SCALE)
		p.slash:SetHeight(43 * SCALE)
		p.slash:SetAlpha(0)
		points[i] = p
	end
	-- on the other side of the portrait, for the player's frame
	function FX.ComboSide(left)
		for i, p in ipairs(points) do
			local angle = math.rad(FIRST + STEP * (i - 1))
			p:SetPoint("CENTER", f, "CENTER", RADIUS * math.cos(angle) * (left and -1 or 1), RADIUS * math.sin(angle))
		end
	end
	local function gain(p, v)
		-- the last cell of the sheet is empty
		cell(p.slash, "uf-roguecp-slash-red", 6, 3, math.min(16, math.floor(v * 17)))
		p.slash:SetAlpha(v < 1 and 1 or 0)
		p.icon:SetAlpha(math.min(1, v * 1.8))
	end
	local function spend(p, v) p.icon:SetAlpha(v) end
	local function linear(t) return t end

	-- a change of target shows them as they are
	function FX.Combo(still)
		local count = UnitExists("target") and GetComboPoints() or 0
		for i, p in ipairs(points) do
			local on = i <= count
			if on ~= (p.on or false) then
				p.on = on
				p.slash:SetAlpha(0)
				Motion.Tween(p, "point", on and 0 or 1, on and 1 or 0, still and 0 or on and 0.57 or 0.3, on and gain or spend, nil, linear)
			end
		end
		if count > 0 then
			if not f:IsShown() then
				f:Show()
				Motion.Tween(f, "alpha", 0, 1, 0.3, function(_, v) f:SetAlpha(v) end)
			end
		elseif f:IsShown() and still then
			f:Hide()
		elseif f:IsShown() then
			Motion.Tween(f, "alpha", 1, 0, 0.5, function(_, v) f:SetAlpha(v) end, function()
				if GetComboPoints() == 0 then f:Hide() end
			end)
		end
	end
	for i = 1, POINTS do
		if _G["ComboPoint" .. i] then _G["ComboPoint" .. i]:Hide() end
	end
	f.events = CreateFrame("Frame")
	_M.RegisterEvent(f.events, "PLAYER_COMBO_POINTS")
	_M.RegisterEvent(f.events, "PLAYER_TARGET_CHANGED")
	_M.SetScript(f.events, "OnEvent", function(self, event) FX.Combo(event == "PLAYER_TARGET_CHANGED") end)
end

-- ------------------------------------------------------------------- Level-up banner

local WIDTH, HEIGHT = 418, 98

local function levelUp()
	local f = CreateFrame("Frame", "ForeverUILevelUp", UIParent)
	f:SetFrameStrata("HIGH")
	f:SetWidth(WIDTH)
	f:SetHeight(HEIGHT)
	f:Hide()
	FX.banner = f
	local shade = _M.CreateTexture(f, nil, "BACKGROUND")
	_M.SetTexture(shade, SKIN .. "levelup-shade")
	shade:SetWidth(326)
	shade:SetHeight(HEIGHT + 20)
	shade:SetPoint("BOTTOM", f, "BOTTOM", 0, 3)
	local lines = {}
	for i, edge in ipairs({ "TOP", "BOTTOM" }) do
		lines[i] = _M.CreateTexture(f, nil, "ARTWORK")
		_M.SetTexture(lines[i], SKIN .. "levelup-line")
		lines[i]:SetHeight(7)
		lines[i]:SetPoint(edge, f, edge, 0, 0)
	end
	local texts = CreateFrame("Frame", nil, f)
	texts:SetAllPoints(f)
	local function text(size, color, y)
		local s = K.Text(texts, size, color, "CENTER", "OVERLAY")
		s:SetPoint("TOP", f, "TOP", 0, y)
		s:SetShadowOffset(1, -1)
		s:SetShadowColor(0, 0, 0, 1)
		return s
	end
	local head, level, gains = nil, nil, nil

	local function place()
		local at = ShaguTweaks_config.LevelUpPosition
		f:ClearAllPoints()
		if at then
			f:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", at[1], at[2])
		else
			f:SetPoint("TOP", UIParent, "TOP", 0, -170)
		end
	end
	place()

	local function leave()
		Motion.Tween(f, "alpha", 1, 0, 0.8, function(_, v) f:SetAlpha(v) end, function() f:Hide() end)
	end

	-- gained: { health, mana, talent points, strength, agility, stamina, intellect, spirit }
	function FX.LevelUp(number, gained)
		if not head then
			head, level, gains = text(14, { 1, 1, 1 }, -12), text(28, GOLD, -30), text(11, { 0.4, 1, 0.4 }, -63)
		end
		-- health, mana and talents, then the five statistics
		local first, second = {}, {}
		for _, g in ipairs({ { gained[1], _G["HEALTH"] or "Health" }, { gained[2], _G["MANA"] or "Mana" } }) do
			if g[1] and g[1] > 0 then first[_len(first) + 1] = "+" .. g[1] .. " " .. g[2] end
		end
		if gained[3] and gained[3] > 0 then
			first[_len(first) + 1] = string.format(gained[3] == 1 and N.talentPoint or N.talentPoints, gained[3])
		end
		for i = 1, 5 do
			local n = gained[3 + i]
			if n and n > 0 then second[_len(second) + 1] = "+" .. n .. " " .. (_G["SPELL_STAT" .. (i - 1) .. "_NAME"] or "") end
		end
		head:SetText(N.reached)
		level:SetText(string.format(N.level, number))
		gains:SetText(table.concat(first, "   ") .. "\n" .. table.concat(second, "   "))
		Motion.Stop(f, "alpha")
		f:SetAlpha(1)
		f:Show()
		texts:SetAlpha(0)
		Motion.Tween(f, "lines", 0.02, 1, 0.5, function(_, v)
			for _, l in ipairs(lines) do l:SetWidth(WIDTH * v) end
			shade:SetAlpha(0.75 * v)
		end, function()
			Motion.Tween(texts, "alpha", 0, 1, 0.5, function(_, v) texts:SetAlpha(v) end)
		end)
		-- stays without Motion too, which would jump to the end
		f.left = 6.5
	end
	_M.SetScript(f, "OnUpdate", function(self, elapsed)
		if not f.left or f.arranged then return end
		f.left = f.left - elapsed
		if f.left <= 0 then
			f.left = nil
			leave()
		end
	end)

	ForeverUI_MovableKey("levelup", N.levelup, f, "LevelUpPosition", place, function(on)
		f.arranged = on or nil
		if on then
			if not f:IsShown() then FX.LevelUp(UnitLevel("player"), {}) end
		elseif f:IsShown() then
			f.left = nil
			f:Hide()
		end
	end, function() return not (ForeverUIDB and ForeverUIDB.noLevelUp) end)

	f.events = CreateFrame("Frame")
	_M.RegisterEvent(f.events, "PLAYER_LEVEL_UP")
	_M.SetScript(f.events, "OnEvent", function(self, event, number, health, mana, talents, a, b, c, d, e)
		if ForeverUIDB and ForeverUIDB.noLevelUp then return end
		FX.LevelUp(number or UnitLevel("player"), { health, mana, talents, a, b, c, d, e })
	end)
end

-- ------------------------------------------------------------------- Nameplates
-- Dressed, not replaced: the game goes on placing and coloring them. ShaguTweaks finds them.

local OTHERS = { "ShaguPlates", "pfUI", "Plates", "KuiNameplates", "TidyPlates", "CustomNameplates", "VirtualPlates" }

local function plates()
	local st = _G["ShaguTweaks"]
	local lib = st and st.libnameplate
	if not lib then return end
	for _, name in ipairs(OTHERS) do
		if IsAddOnLoaded(name) then return end
	end
	local all = {}

	local function dress(plate, on)
		local bar, d = plate.healthbar, plate.foreverPlate
		if not d then
			d = {}
			plate.foreverPlate = d
			local function around(level, file, blend)
				-- on the bar itself: what lies on the plate is drawn over the bar's fill
				local t = _M.CreateTexture(bar, nil, level)
				_M.SetTexture(t, SKIN .. file)
				t:SetPoint("TOPLEFT", bar, "TOPLEFT", -4, 4)
				t:SetPoint("BOTTOMRIGHT", bar, "BOTTOMRIGHT", 4, -4)
				if blend then t:SetBlendMode(blend) end
				return t
			end
			-- (what lies under the fill of a nameplate's bar the client does not show: a frame without ground
			-- over it, and a shade over the health that is lost)
			d.back = around("OVERLAY", "plate-edge")
			d.lost = _M.CreateTexture(bar, nil, "OVERLAY")
			_M.SetTexture(d.lost, "Interface\\Buttons\\WHITE8X8")
			d.lost:SetVertexColor(0, 0, 0, 0.6)
			d.lost:SetPoint("TOPRIGHT", bar, "TOPRIGHT", 0, 0)
			d.lost:SetPoint("BOTTOMRIGHT", bar, "BOTTOMRIGHT", 0, 0)
			d.lost:Hide()
			if plate.name.GetPoint then d.place, d.beside = { _M.GetPoint(plate.name) }, { _M.GetPoint(plate.level) } end
			d.rim = around("OVERLAY", "plate-rim", "ADD")
			d.rim:Hide()
			local fill = _M.GetStatusBarTexture(bar)
			d.fill = fill and fill.GetTexture and fill:GetTexture() or "Interface\\TargetingFrame\\UI-TargetingFrame-BarFill"
			d.name = { plate.name:GetFont() }
			d.level = { plate.level:GetFont() }
		end
		d.on, d.state, d.value, d.wait = on, nil, nil, 0
		plate.border:SetAlpha(on and 0 or 1)
		plate.glow:SetAlpha(on and 0 or 1)
		bar:SetStatusBarTexture(on and SKIN .. "fill" or d.fill)
		if on then
			d.back:Show()
			-- (the art of a theme has its colors)
			local Skin = ForeverUI.Skin
			_M.SetTexture(d.back, Skin.Art("plate-edge"))
			_M.SetTexture(d.rim, Skin.Art("plate-rim"))
			if Skin.Has("plate-edge") then d.back:SetVertexColor(1, 1, 1) else d.back:SetVertexColor(1, 0.84, 0.6) end
			if ForeverUI.DarkMode then ForeverUI.DarkMode.Now(d.back) end
			local font = K.FONT
			-- the plates do not grow with the interface (MorePlates.lua)
			local more = ForeverUI.MorePlates
			local k = more and more.S and more.S(1) or 1.2
			plate.name:SetFont(font, 12 * k)
			plate.level:SetFont(font, 11 * k, "OUTLINE")
			-- the client's is in the middle of bar and level together
			if d.place and d.place[1] then
				plate.name:ClearAllPoints()
				plate.name:SetPoint("BOTTOM", bar, "TOP", 0, 5)
				plate.level:ClearAllPoints()
				plate.level:SetPoint("LEFT", bar, "RIGHT", 7, 0)
			end
			for _, s in ipairs({ plate.name, plate.level }) do
				s:SetShadowOffset(1, -1)
				s:SetShadowColor(0, 0, 0, 1)
			end
			-- it has an outline already: both together smear small digits
			plate.level:SetShadowOffset(0, 0)
		else
			d.back:Hide()
			d.rim:Hide()
			d.lost:Hide()
			if d.place and d.place[1] then
				plate.name:ClearAllPoints()
				plate.name:SetPoint(unpack(d.place))
				if d.beside[1] then
					plate.level:ClearAllPoints()
					plate.level:SetPoint(unpack(d.beside))
				end
			end
			if d.name[1] then plate.name:SetFont(d.name[1], d.name[2], d.name[3]) end
			if d.level[1] then plate.level:SetFont(d.level[1], d.level[2], d.level[3]) end
		end
	end

	function FX.Plates(on)
		for _, plate in ipairs(all) do dress(plate, on) end
	end
	FX.plates = all
	function FX.PlatesTheme()
		for _, plate in ipairs(all) do
			if plate.foreverPlate and plate.foreverPlate.on then dress(plate, true) end
		end
	end

	table.insert(lib.OnInit, function(plate)
		if not plate.healthbar or not plate.healthbar.GetStatusBarTexture or not plate.name or not plate.level then return end
		all[_len(all) + 1] = plate
		if not (ForeverUIDB and ForeverUIDB.noPlates) then dress(plate, true) end
	end)
	-- the target's plate is the only one the game leaves opaque; under the mouse it shows its glow
	table.insert(lib.OnUpdate, function(plate)
		-- 1.12 names the frame in `this` alone
		plate = plate or _G["this"]
		local d = plate.foreverPlate
		if not d or not d.on then return end
		-- the health at once, the rest a few times a second
		local bar = plate.healthbar
		local value = bar:GetValue() or 0
		d.wait = (d.wait or 0) - (_G["arg1"] or 0.05)
		if value == d.value and d.wait > 0 then return end
		d.wait = 0.06
		local low, high = bar:GetMinMaxValues()
		local width = _M.GetWidth(bar)
		if value ~= d.value or high ~= d.high or width ~= d.width then
			d.value, d.high, d.width = value, high, width
			local gone = high and high > low and width * (1 - (value - low) / (high - low)) or 0
			if gone >= 0.5 then
				d.lost:SetWidth(gone)
				d.lost:Show()
			else
				d.lost:Hide()
			end
		end
		local more, unit = ForeverUI.More, ForeverUI.MorePlates and ForeverUI.MorePlates.unit[plate]
		local target
		if unit then target = UnitIsUnit(unit, "target") else target = UnitExists("target") and plate:GetAlpha() > 0.99 end
		local state = plate.glow:IsShown() and (not more or more.Get("plateHover") ~= false) and 2
			or target and (not more or more.Get("plateRim") ~= false) and 1 or 0
		if state == d.state then return end
		d.state = state
		if state == 0 then d.rim:Hide() return end
		d.rim:Show()
		if state == 1 then d.rim:SetVertexColor(1, 0.82, 0.2) else d.rim:SetVertexColor(1, 1, 1) end
	end)
	lib:EnableIfNeeded()
end

for _, part in ipairs({ playerStates, comboPoints, levelUp, plates }) do
	-- one that fails must not take the others with it
	local ok, message = pcall(part)
	if not ok then geterrorhandler()(message) end
end
end)
