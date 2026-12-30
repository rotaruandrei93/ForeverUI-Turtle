ForeverUI_File(function() setfenv(1, ForeverUI_Env)
-- The picture beside the options of a page: a small scene drawn from the settings in place, the ones
-- waiting for a reload included, that keeps moving. Scenes[page](area) builds it once and gives
--   refresh()   after a change
--   update(t)   each frame, t in seconds (once, for a still picture, with animations off)

local ForeverUI = ForeverUI or {}
_G.ForeverUI = ForeverUI

local Motion, K, S = ForeverUI.Motion, ForeverUI.Kit, ForeverUI.Tweaks
local T = ForeverUI.OptionsTexts
local C = K.color
local P = { width = 236, height = 212 }
ForeverUI.Preview = P

local SKIN = "Interface\\AddOns\\ForeverUI\\art\\skin\\"
local ICONS = "Interface\\Icons\\"

-- ------------------------------------------------------------------- Values in place

local function mod(title)
	local st = S.There()
	return st and st.mods[st.T[title]], st
end
-- a module is on
local function on(title)
	local m = mod(title)
	return m and S.Config()[m.title] == 1 or false
end
-- the value of a choice
local function picked(title)
	local m = mod(title)
	if not m then return nil end
	return S.Config()[m.key] or m.default
end
-- the number of a slider
local function number(title, other)
	local m = mod(title)
	if not (m and m.slider) then return other end
	return tonumber(S.Config().overwrites[m.slider.key]) or m.slider.default or other
end
-- one of the game's own options, by name
local function game(name)
	local o = ForeverUI.Options.Client(name)
	return o and o.get and o.get()
end

-- ------------------------------------------------------------------- Parts

local function box(parent, w, h)
	local f = CreateFrame("Frame", nil, parent)
	K.Size(f, w, h)
	return f
end

-- An action button as they are on the bars
local function slot(parent, icon, size)
	local f = box(parent, size or 36, size or 36)
	f.icon = K.Texture(f, "BACKGROUND", ICONS .. icon)
	f.icon:SetAllPoints(f)
	f.dark = K.Texture(f, "BORDER", nil, { 0, 0, 0 }, 0)
	f.dark:SetAllPoints(f)
	f.edge = K.Texture(f, "ARTWORK", SKIN .. "button")
	f.edge:SetPoint("CENTER", f, "CENTER", 0, 0)
	K.Size(f.edge, (size or 36) * 66 / 36)
	f.text = K.Text(f, 14, C.gold, "CENTER", "OVERLAY")
	f.text:SetPoint("CENTER", f, "CENTER", 0, 0)
	return f
end

local function fade(t, from, to) return math.max(0, math.min(1, (t - from) / (to - from))) end
local function cycle(t, period) return t - math.floor(t / period) * period end

local Scenes = {}

-- ------------------------------------------------------------------- Interface size
-- A screen with the elements on it, as big as they will be
function Scenes.general(area)
	local screen = box(area, 204, 128)
	screen:SetPoint("CENTER", area, "CENTER", 0, 8)
	K.Panel(screen, { 0.09, 0.12, 0.16 }, C.bronze)
	local sky = K.Texture(screen, "BORDER", "up", { 0.32, 0.42, 0.55 }, 0.35)
	sky:SetPoint("TOPLEFT", screen, "TOPLEFT", 1, -1)
	sky:SetPoint("BOTTOMRIGHT", screen, "BOTTOMRIGHT", -1, 1)
	local parts = {}
	-- corner, x, y, width, height at 100 %
	for i, p in ipairs({ { "TOPLEFT", 4, -4, 46, 17 }, { "TOPLEFT", 54, -4, 46, 17 }, { "TOPRIGHT", -4, -4, 34, 34 },
			{ "BOTTOM", 0, 2, 142, 12 }, { "BOTTOM", 0, 17, 70, 8 }, { "BOTTOMLEFT", 4, 20, 46, 26 }, { "RIGHT", -3, -8, 8, 56 } }) do
		local b = box(screen, 1, 1)
		K.Panel(b, { 0.20, 0.17, 0.08, 0.95 }, C.bronze)
		b.p = p
		parts[i] = b
	end
	local text = K.Text(area, 13, C.gold, "CENTER")
	text:SetPoint("TOP", screen, "BOTTOM", 0, -10)
	return { refresh = function()
		local percent = ForeverUI.Scale.Get()
		text:SetText(percent .. "%")
		-- 200 % still fits the little screen
		Motion.Go(screen, "size", percent / 100 * 0.7, 0.3, function(_, k)
			for _, b in ipairs(parts) do
				local p = b.p
				K.Size(b, p[4] * k, p[5] * k)
				b:ClearAllPoints()
				b:SetPoint(p[1], screen, p[1], p[2] * k, p[3] * k)
			end
		end)
	end }
end

-- ------------------------------------------------------------------- Moving
-- The three keys go down, a bar is taken to its place under another one, the keys come up
function Scenes.layout(area)
	local f = box(area, P.width, P.height)
	f:SetPoint("CENTER", area, "CENTER", 0, 0)
	local grid = box(f, P.width, P.height)
	grid:SetAllPoints(f)
	for i = -5, 5 do
		for _, upright in ipairs({ true, false }) do
			local t = K.Texture(grid, "BACKGROUND", nil, i == 0 and C.gold or C.white, i == 0 and 0.35 or 0.07)
			if upright then
				K.Size(t, 1, 150)
				t:SetPoint("TOP", f, "TOP", i * 22, 0)
			else
				K.Size(t, P.width, 1)
				t:SetPoint("TOP", f, "TOP", 0, -75 + i * 14)
			end
		end
	end
	local function bar(y)
		local b = box(f, 118, 20)
		b.veil = box(b, 122, 24)
		b.veil:SetPoint("CENTER", b, "CENTER", 0, 0)
		b.veil:SetFrameLevel(b:GetFrameLevel() + 4)
		K.Panel(b.veil, { 0.18, 0.14, 0.06, 0.55 }, C.gold)
		for i = 1, 5 do
			local s = slot(b, ({ "INV_Sword_04", "Ability_Warrior_Charge", "INV_Shield_06", "Spell_Nature_Regeneration", "INV_Potion_54" })[i], 20)
			s:SetPoint("LEFT", b, "LEFT", (i - 1) * 24.5, 0)
		end
		b.At = function(x, down)
			b:ClearAllPoints()
			b:SetPoint("TOP", f, "TOP", x, -down)
		end
		return b
	end
	local fixed, moving = bar(), bar()
	fixed.At(0, 38)
	local line = K.Texture(f, "OVERLAY", nil, { 0.35, 0.85, 1 }, 0.9)
	K.Size(line, 1, 150)
	line:SetPoint("TOP", f, "TOP", 0, 0)
	local hand = box(f, 18, 18)
	hand:SetFrameLevel(f:GetFrameLevel() + 12)
	K.Texture(hand, "OVERLAY", "pointer", { 1, 1, 1 }):SetAllPoints(hand)
	local keys = {}
	local x = -70
	for i, name in ipairs({ "Ctrl", "Shift", "Alt" }) do
		local w = ({ 46, 52, 40 })[i]
		local key = K.Panel(box(f, w, 26))
		key.x = x + w / 2 - 4
		x = x + w + 6
		key.text = K.Text(key, 12, C.white, "CENTER")
		key.text:SetPoint("CENTER", key, "CENTER", 0, 0)
		key.text:SetText(name)
		keys[i] = key
	end
	return { update = function(t)
		t = cycle(t, 6)
		local snap = not ForeverUIDB.noSnap
		for i, key in ipairs(keys) do
			local p = fade(t, 0.5 + i * 0.12, 0.62 + i * 0.12) * (1 - fade(t, 4.9, 5.05))
			key:ClearAllPoints()
			key:SetPoint("BOTTOM", f, "BOTTOM", key.x, 14 - 3 * p)
			key:SetBackdropColor(K.Mix({ 0.12, 0.12, 0.14 }, { 0.34, 0.27, 0.08 }, p))
			key:SetBackdropBorderColor(K.Mix(C.line, C.gold, p))
			key.text:SetTextColor(K.Mix(C.white, C.gold, p))
		end
		local shown = fade(t, 1, 1.15) * (1 - fade(t, 5, 5.15))
		fixed.veil:SetAlpha(shown * 0.55)
		moving.veil:SetAlpha(shown)
		grid:SetAlpha(ForeverUIDB.noGrid and 0 or shown)
		local p = Motion.inOut(fade(t, 1.7, 3.4)) * (1 - Motion.inOut(fade(t, 5.4, 5.9)))
		local mx, my = -48 + 48 * p, 100 - 40 * p
		-- the last bit by itself
		if t < 5 and t > 2.9 and snap then mx, my = 0, 38 + 20 + 3.4 elseif t < 5 and not snap then mx, my = mx + 7 * p, my + 5 * p end
		moving.At(mx, my)
		line:SetAlpha(snap and t > 2.9 and t < 3.9 and 1 or 0)
		hand:ClearAllPoints()
		local come = Motion.inOut(fade(t, 0.9, 1.6))
		hand:SetPoint("TOP", f, "TOP", mx + 12 + (1 - come) * 60, -my - 8 - (1 - come) * 24)
		hand:SetAlpha(fade(t, 0.9, 1.1) * (1 - fade(t, 4.2, 4.5)))
	end, still = 3.2 }
end

-- ------------------------------------------------------------------- Bars
function Scenes.bars(area)
	local f = box(area, 340, 180)
	f:SetScale(0.68)
	f:SetPoint("CENTER", area, "CENTER", 0, 14)
	local base = box(f, 176, 48)
	base:SetPoint("BOTTOM", f, "BOTTOM", 0, 0)
	K.Panel(base, { 0.10, 0.09, 0.08 }, C.bronze)
	local icons = { "INV_Sword_39", "Ability_Warrior_Charge", "Spell_Fire_FlameBolt", "Spell_Frost_FrostBolt02",
		"Spell_Holy_WordFortitude", "Ability_Rogue_Sprint", "INV_Potion_54", "Spell_Nature_Regeneration" }
	local slots = {}
	for i, icon in ipairs(icons) do
		-- the player's own abilities where there are some
		local own = GetActionTexture(i)
		local s = slot(base, icon)
		if own then _M.SetTexture(s.icon, own) end
		local column, row = i - math.floor((i - 1) / 4) * 4, math.floor((i - 1) / 4)
		s:SetPoint("BOTTOMLEFT", base, "BOTTOMLEFT", 7 + (column - 1) * (ForeverUI_BUTTON + ForeverUI_GAP), 6 + row * (ForeverUI_BUTTON + ForeverUI_GAP + 4))
		s.key = K.Text(s, 11, { 0.75, 0.75, 0.75 }, "RIGHT", "OVERLAY")
		s.key:SetPoint("TOPRIGHT", s, "TOPRIGHT", -2, -3)
		s.key:SetText(row == 0 and column or "s" .. column)
		s.name = K.Text(s, 10, C.white, "CENTER", "OVERLAY")
		s.name:SetPoint("BOTTOM", s, "BOTTOM", 0, 3)
		slots[i] = s
	end
	slots[7].name:SetText("Heal")
	slots[8].name:SetText("Buff")
	local ends = {}
	for i, side in ipairs({ "RIGHT", "LEFT" }) do
		local e = box(f, 128, 128)
		e:SetFrameLevel(base:GetFrameLevel() + 6)
		e.art = K.Texture(e, "OVERLAY", SKIN .. "gryphon")
		e.art:SetAllPoints(e)
		if side == "LEFT" then e.art:SetTexCoord(1, 0, 0, 1) end
		e:SetPoint("BOTTOM" .. side, base, "BOTTOM" .. (side == "RIGHT" and "LEFT" or "RIGHT"), side == "RIGHT" and 40 or -40, 0)
		ends[i] = e
	end
	local numbers, range, far
	return { refresh = function()
		local E = ForeverUI.Eagles
		local file = E and E.File(E.Style())
		for _, e in ipairs(ends) do
			if file then _M.SetTexture(e.art, file) end
			Motion.Fade(e, file and 1 or 0, 0.2)
			Motion.Go(e, "size", E and E.Scale() or 1, 0.2, function(x, v) K.Size(x, 128 * v) end)
		end
		local db = ForeverUIDB
		local tweaks = S.There()
		local names = not (tweaks and on("Hide Macro Text") or not tweaks and db.hideMacroNames)
		slots[7].name:SetAlpha(names and 1 or 0)
		slots[8].name:SetAlpha(names and 1 or 0)
		for _, s in ipairs(slots) do s.key:SetAlpha(not tweaks and db.hideHotkeys and 0 or 1) end
		if tweaks then
			numbers, range = on("Cooldown Numbers"), picked("Range Color")
		else
			numbers, range = not db.hideCooldowns, db.rangeColor and "red" or "disabled"
		end
	end, update = function(t)
		local left = 6 - cycle(t, 7)
		for i, late in pairs({ [2] = 0, [3] = 2, [6] = 4 }) do
			local mine = 6 - cycle(t + late, 7)
			slots[i].dark:SetVertexColor(0, 0, 0, mine > 0 and 0.6 or 0)
			slots[i].text:SetText(numbers and mine > 0 and math.ceil(mine) or "")
		end
		-- a target that steps out of range and back
		local out = cycle(t, 5) > 3.4
		local color = { 1, 1, 1 }
		if out and range == "red" then color = { 1, 0.2, 0.2 } elseif out and range == "dark-red" then color = { 0.55, 0.1, 0.1 }
		elseif out and range == "faded" then color = { 0.4, 0.4, 0.4 } end
		for _, i in ipairs({ 4, 8 }) do slots[i].icon:SetVertexColor(color[1], color[2], color[3]) end
	end, still = 1.4 }
end

-- ------------------------------------------------------------------- Unit frames
local function unitFrame(parent, mirrored)
	local f = box(parent, 232, 100)
	local side = mirrored and -1 or 1
	local a, b = mirrored and "TOPRIGHT" or "TOPLEFT", mirrored and "TOPRIGHT" or "TOPLEFT"
	f.portrait = _M.CreateTexture(f, nil, "BACKGROUND")
	K.Size(f.portrait, 64)
	f.portrait:SetPoint(a, f, b, 42 * side, -12)
	f.back = K.Texture(f, "BACKGROUND", nil, { 0, 0, 0 }, 0.55)
	K.Size(f.back, 119, 41)
	f.back:SetPoint(a, f, b, 106 * side, -22)
	local function bar(color)
		local t = K.Texture(f, "BORDER", SKIN .. "fill", color)
		t.full = 119
		return t
	end
	f.health, f.mana = bar({ 0.36, 0.78, 0.16 }), bar({ 0.10, 0.32, 0.95 })
	local art = CreateFrame("Frame", nil, f)
	art:SetAllPoints(f)
	f.art = K.Texture(art, "ARTWORK", SKIN .. "frame")
	f.art:SetAllPoints(art)
	if mirrored then f.art:SetTexCoord(0.09375, 1, 0, 0.78125) else f.art:SetTexCoord(1, 0.09375, 0, 0.78125) end
	f.name = K.Text(art, 11, C.gold, "CENTER", "OVERLAY")
	f.name:SetPoint("CENTER", f, b, 165 * side, -31)
	f.healthText = K.Text(art, 10, C.white, "CENTER", "OVERLAY")
	f.manaText = K.Text(art, 10, C.white, "CENTER", "OVERLAY")
	f.Shape = function(big, modern)
		modern = modern and not big
		_M.SetTexture(f.art, SKIN .. (modern and (mirrored and "modern-target" or "modern-player") or big and "frame-big" or "frame"))
		f.top, f.tall = modern and 37 or big and 22 or 41, modern and 19 or big and 30 or 12
		f.left, f.wide, f.low = modern and 104 or 106, modern and 125 or 119, modern and 58 or 52
		_M.SetTexture(f.health, SKIN .. (modern and "modern-fill" or "fill"))
		f.health:SetHeight(f.tall)
		f.mana:SetHeight(modern and 9 or 11)
		f.back:SetWidth(f.wide)
		f.back:SetHeight(modern and 31 or 41)
		f.back:SetPoint(a, f, b, f.left * side, modern and -36.5 or -22)
		f.name:SetPoint("CENTER", f, b, 165 * side, modern and -28.5 or -31)
		f.healthText:ClearAllPoints()
		f.healthText:SetPoint("CENTER", f, b, 165 * side, -f.top - f.tall / 2 - (big and 7 or 0))
		f.manaText:ClearAllPoints()
		f.manaText:SetPoint("CENTER", f, b, 165 * side, modern and -62.5 or -57)
	end
	-- shares of health and mana
	f.Fill = function(h, m)
		for _, x in ipairs({ { f.health, h, f.top }, { f.mana, m, f.low } }) do
			local t = x[1]
			t:SetWidth(math.max(1, f.wide * x[2]))
			t:ClearAllPoints()
			t:SetPoint("TOPLEFT", f, "TOPLEFT", mirrored and 232 - f.left - f.wide or f.left, -x[3])
			t:SetTexCoord(0, x[2], 0, 1)
		end
	end
	return f
end

local CLASS = { "WARRIOR", "MAGE", "HUNTER", "PRIEST", "ROGUE", "DRUID", "WARLOCK", "PALADIN", "SHAMAN" }
local function classColor(class)
	local c = _G["RAID_CLASS_COLORS"] and _G["RAID_CLASS_COLORS"][class]
	return c and { c.r, c.g, c.b } or C.white
end
local function portrait(texture, class)
	local coords = _G["CLASS_ICON_TCOORDS"] or _G["CLASS_BUTTONS"]
	local c = coords and coords[class]
	if class and c then
		_M.SetTexture(texture, "Interface\\TargetingFrame\\UI-Classes-Circles")
		texture:SetTexCoord(c[1], c[2], c[3], c[4])
	else
		texture:SetTexCoord(0, 1, 0, 1)
		SetPortraitTexture(texture, "player")
	end
end

function Scenes.units(area)
	local you, foe = unitFrame(area), unitFrame(area, true)
	you:SetPoint("TOP", area, "TOP", -6, -4)
	foe:SetPoint("TOP", area, "TOP", 6, -106)
	local numbers
	return { refresh = function()
		local _, class = UnitClass("player")
		local big, colors = picked("Unit Frame Big Health"), picked("Unit Frame Class Colors")
		local modern = ForeverUI.UnitLook.Style() == "modern"
		you.Shape(big == "player" or big == "both", modern)
		foe.Shape(big == "target" or big == "both", modern)
		local style = picked("Unit Frame Portrait Style")
		portrait(you.portrait, style == "class" and class)
		portrait(foe.portrait, style == "class" and "MAGE")
		you.name:SetText(on("Hide Player Name") and "" or UnitName("player"))
		foe.name:SetText(T.preview)
		for f, c in pairs({ [you] = classColor(class), [foe] = classColor("MAGE") }) do
			local h, n = colors == "health" and c or modern and { 0.48, 0.92, 0.18 } or { 0.36, 0.78, 0.16 }, colors == "name" and c or C.gold
			f.health:SetVertexColor(h[1], h[2], h[3])
			f.name:SetTextColor(n[1], n[2], n[3])
		end
		numbers = S.There() and on("Real Health Numbers") or game("STATUS_BAR_TEXT")
		if not S.There() then numbers = game("STATUS_BAR_TEXT") end
	end, update = function(t)
		local wave = 0.72 + 0.26 * math.sin(t * 0.9)
		local foes = 1 - cycle(t, 9) / 9
		you.Fill(wave, 0.85)
		foe.Fill(foes, 0.6)
		you.healthText:SetText(numbers and math.floor(3820 * wave) or "")
		foe.healthText:SetText(numbers and math.floor(2940 * foes) or "")
		you.manaText:SetText(numbers and "85" or "")
		foe.manaText:SetText("")
	end, still = 1 }
end

-- ------------------------------------------------------------------- Minimap
function Scenes.minimap(area)
	local f = box(area, 192, 192)
	f:SetScale(0.95)
	f:SetPoint("CENTER", area, "CENTER", 0, 8)
	local land = K.Texture(f, "BACKGROUND", "disc", { 0.16, 0.24, 0.12 })
	K.Size(land, 142)
	land:SetPoint("CENTER", f, "CENTER", 0, 0)
	local water = K.Texture(f, "BORDER", "glow", { 0.16, 0.34, 0.48 }, 0.9)
	K.Size(water, 86, 64)
	local wood = K.Texture(f, "BORDER", "glow", { 0.10, 0.36, 0.10 }, 0.9)
	K.Size(wood, 60, 80)
	local rim = K.Texture(f, "ARTWORK", SKIN .. "minimap-square")
	K.Size(rim, 142 * 1.137)
	rim:SetPoint("CENTER", f, "CENTER", 0, 0)
	local art = K.Texture(f, "ARTWORK", SKIN .. "minimap")
	art:SetTexCoord(0.25, 1, 0.125, 0.875)
	K.Size(art, 192)
	-- the ring of the client's file is not in its middle
	art:SetPoint("CENTER", f, "CENTER", -9, -22 + 0)
	local you = K.Texture(f, "OVERLAY", "chevron", C.gold)
	you:SetTexCoord(0, 1, 1, 0)
	K.Size(you, 20)
	you:SetPoint("CENTER", f, "CENTER", 0, 0)
	local dots = {}
	for i = 1, 3 do
		dots[i] = K.Texture(f, "OVERLAY", "disc", i == 1 and { 1, 0.85, 0.1 } or { 0.9, 0.25, 0.2 })
		K.Size(dots[i], 6)
	end
	local clock = K.Text(f, 12, C.white, "CENTER", "OVERLAY")
	clock:SetPoint("BOTTOM", f, "BOTTOM", 0, 12)
	return { refresh = function()
		local square = on("Minimap Square")
		_M.SetTexture(land, square and "Interface\\Buttons\\WHITE8X8" or K.ART .. "disc")
		land:SetVertexColor(0.16, 0.24, 0.12)
		if square then art:Hide() rim:Show() else art:Show() rim:Hide() end
		Motion.Fade(clock, on("Minimap Clock") and 1 or 0, 0.2)
		local hour, minute = GetGameTime()
		clock:SetText(string.format("%02d:%02d", hour or 12, minute or 0))
	end, update = function(t)
		local x, y = 14 * math.sin(t * 0.35), 12 * math.cos(t * 0.35)
		water:SetPoint("CENTER", f, "CENTER", -24 + x, 22 + y)
		wood:SetPoint("CENTER", f, "CENTER", 30 + x, -18 + y)
		for i, d in ipairs(dots) do
			d:SetPoint("CENTER", f, "CENTER", x + ({ 38, -40, 16 })[i], y + ({ 24, -14, -44 })[i])
		end
	end, still = 0 }
end

-- ------------------------------------------------------------------- Auras
local function auraScene(names, good, bad)
	return function(area)
		local all = {}
		local text = {}
		for g, icons in ipairs({ good, bad }) do
			for i, icon in ipairs(icons) do
				local s = box(area, 24, 24)
				s.icon = K.Texture(s, "ARTWORK", ICONS .. icon)
				s.icon:SetAllPoints(s)
				if g == 2 then
					local e = K.Texture(s, "OVERLAY", "Interface\\Buttons\\UI-Debuff-Overlays", { 0.8, 0.1, 0.1 })
					e:SetTexCoord(0.296875, 0.5703125, 0, 0.515625)
					e:SetPoint("TOPLEFT", s, "TOPLEFT", -1, 1)
					e:SetPoint("BOTTOMRIGHT", s, "BOTTOMRIGHT", 1, -1)
				end
				s.group, s.i, s.time = g, i, 14 + i * 11 + g * 5
				s.text = K.Text(s, 10, C.gold, "CENTER", "OVERLAY")
				all[_len(all) + 1] = s
			end
		end
		local timers, inside
		return { refresh = function()
			timers, inside = on(names.timers), on(names.inside)
			local gap = number(names.spacing, 5)
			local font = number(names.size, 10)
			local y = 18
			for g = 1, 2 do
				local size, row = number(g == 1 and names.buffSize or names.debuffSize, 30), number(g == 1 and names.buffsPerRow or names.debuffsPerRow, 8)
				if row < 1 then row = 6 end
				-- as many as fit in the picture
				row = math.max(1, math.min(row, math.floor((P.width - 16) / (size + gap))))
				local step = size + gap + (timers and not inside and font + 2 or 0)
				local last = 0
				for _, s in ipairs(all) do
					if s.group == g then
						local line = math.floor((s.i - 1) / row)
						K.Size(s, size)
						s:ClearAllPoints()
						s:SetPoint("TOPLEFT", area, "TOPLEFT", 12 + (s.i - 1 - line * row) * (size + gap), -y - line * step)
						s.text:SetFont(_G["STANDARD_TEXT_FONT"] or "Fonts\\FRIZQT__.TTF", font)
						s.text:ClearAllPoints()
						if inside then s.text:SetPoint("CENTER", s, "CENTER", 0, 0) else s.text:SetPoint("TOP", s, "BOTTOM", 0, -1) end
						last = line
						if y + (line + 1) * step > P.height + 4 then s:Hide() else s:Show() end
					end
				end
				y = y + (last + 1) * step + 14
			end
		end, update = function(t)
			for _, s in ipairs(all) do
				local left = s.time - cycle(t, s.time)
				s.text:SetText(timers and math.ceil(left) .. "s" or "")
				s.text:SetTextColor(1, left < 6 and 0.3 or 0.82, left < 6 and 0.2 or 0)
				s.icon:SetAlpha(left < 6 and 0.6 + 0.4 * math.cos(t * 5) or 1)
			end
		end, still = 2 }
	end
end
Scenes.playerAuras = auraScene({ timers = "Player Auras Countdown Text", inside = "Player Auras Countdown Inside", spacing = "Player Auras Icon Spacing",
	size = "Player Auras Countdown Size", buffSize = "Player Buffs Size", debuffSize = "Player Debuffs Size", buffsPerRow = "Player Buffs per Row",
	debuffsPerRow = "Player Debuffs per Row" },
	{ "Spell_Holy_WordFortitude", "Spell_Holy_MagicalSentry", "Spell_Nature_Regeneration", "Ability_Warrior_BattleShout", "Spell_Holy_PowerWordShield", "INV_Misc_Orb_01", "INV_Misc_Book_09" },
	{ "Spell_Shadow_ShadowWordPain", "Spell_Shadow_CurseOfTounges", "Spell_Frost_FrostBolt02" })
Scenes.targetAuras = auraScene({ timers = "Target Auras Countdown Text", inside = "Target Auras Countdown Text", spacing = "Target Auras Icon Spacing",
	size = "Target Auras Countdown Size", buffSize = "Target Buffs Size", debuffSize = "Target Debuffs Size", buffsPerRow = "Target Buffs per Row",
	debuffsPerRow = "Target Debuffs per Row" },
	{ "Spell_Holy_PowerWordShield", "Ability_Warrior_DefensiveStance", "Spell_Holy_MagicalSentry" },
	{ "Spell_Shadow_ShadowWordPain", "Spell_Shadow_CurseOfTounges", "Spell_Frost_FrostBolt02", "Spell_Fire_FlameBolt", "Ability_Warrior_Charge" })

-- ------------------------------------------------------------------- Names
function Scenes.names(area)
	local model = _M.CreateTexture(area, nil, "ARTWORK")
	K.Size(model, 68)
	model:SetPoint("CENTER", area, "CENTER", 0, -38)
	-- a nameplate, the way the game or the interface draws it
	local plate = box(area, 112, 17)
	plate:SetPoint("TOP", area, "TOP", 0, -30)
	local back = K.Texture(plate, "BACKGROUND", SKIN .. "plate-back")
	back:SetAllPoints(plate)
	local life = K.Texture(plate, "BORDER", SKIN .. "fill", { 0.85, 0.12, 0.08 })
	life:SetPoint("LEFT", plate, "LEFT", 4, 0)
	life:SetHeight(9)
	local rim = K.Texture(plate, "ARTWORK", SKIN .. "plate-rim", { 1, 0.82, 0.2 })
	rim:SetBlendMode("ADD")
	rim:SetAllPoints(plate)
	local who = K.Text(plate, 11, { 1, 0.3, 0.2 }, "CENTER", "OVERLAY")
	who:SetPoint("BOTTOM", plate, "TOP", 0, 2)
	who:SetText(T.preview)
	local lines = {}
	for i = 1, 3 do lines[i] = K.Text(area, i == 1 and 15 or 12, { 0.45, 0.65, 1 }, "CENTER", "OVERLAY") end
	return { refresh = function()
		portrait(model)
		local dressed = ForeverUI.Effects.Plates and not ForeverUIDB.noPlates
		Motion.Fade(plate, dressed and 1 or 0, 0.2)
		local shown = game("SHOW_PLAYER_NAMES") ~= false
		local name = UnitName("player")
		if game("SHOW_PLAYER_TITLES") then name = (_G["PVP_RANK_6_1"] or "Knight") .. " " .. name end
		lines[1]:SetText(shown and name or "")
		lines[2]:SetText(shown and game("SHOW_GUILD_NAMES") and "<" .. (GetGuildInfo("player") or _G["GUILD"] or "Guild") .. ">" or "")
	end, update = function(t)
		life:SetWidth(math.max(1, 104 * (1 - cycle(t, 8) / 8)))
		rim:SetAlpha(cycle(t, 4) > 2 and 1 or 0)
		lines[1]:SetPoint("BOTTOM", model, "TOP", 0, 26 + 2 * math.sin(t * 2))
		lines[2]:SetPoint("BOTTOM", model, "TOP", 0, 10 + 2 * math.sin(t * 2))
	end, still = 0 }
end

-- ------------------------------------------------------------------- Chat
function Scenes.chat(area)
	local lines = {}
	local talk = { { "MAGE", "[2] ", "LFM Scarlet Monastery" }, { "PRIEST", "[2] ", "heal here!" }, { "WARRIOR", "", "Water?" }, { "MAGE", "", "On my way." }, { "HUNTER", "", "Great pull." } }
	for i = 1, _len(talk) do
		lines[i] = K.Text(area, 12, C.white)
		lines[i]:SetPoint("BOTTOMLEFT", area, "BOTTOMLEFT", 10, 16)
	end
	return { update = function(t)
		t = cycle(t, _len(talk) * 1.6 + 2)
		local stamps, levels = on("Chat Timestamps"), on("Chat Levels")
		for i, line in ipairs(lines) do
			local w = talk[i]
			local c = classColor(w[1])
			local color = string.format("|cff%02x%02x%02x", c[1] * 255, c[2] * 255, c[3] * 255)
			line:SetText((stamps and "|cff80808012:0" .. i .. "|r " or "") .. "|cffffc0c0" .. w[2] .. "|r" .. (levels and "|cffffff00" .. (30 + i * 5) .. "|r:" or "")
				.. color .. ({ "Lyra", "Anduin", "Brakk", "Lyra", "Rexx" })[i] .. "|r: " .. w[3])
			local start = (i - 1) * 1.6
			line:SetAlpha(fade(t, start, start + 0.25))
			local up = 0
			for j = i + 1, _len(lines) do up = up + fade(t, (j - 1) * 1.6, (j - 1) * 1.6 + 0.25) end
			line:SetPoint("BOTTOMLEFT", area, "BOTTOMLEFT", 10, 40 + up * 22)
		end
	end, still = 8.5 }
end

-- ------------------------------------------------------------------- Fighting
function Scenes.combat(area)
	local model = _M.CreateTexture(area, nil, "ARTWORK")
	K.Size(model, 72)
	model:SetPoint("BOTTOM", area, "BOTTOM", 0, 26)
	local texts = {}
	for i, w in ipairs({ { "148", C.white, -34 }, { "412", { 1, 0.9, 0.1 }, 22 }, { "+260", { 0.2, 1, 0.2 }, -8 }, { "87", C.white, 38 }, { _G["DODGE"] or "Dodge", { 0.3, 0.6, 1 }, -26 } }) do
		local x = K.Text(area, i == 2 and 24 or 16, w[2], "CENTER", "OVERLAY")
		x:SetText(w[1])
		x.x = w[3]
		texts[i] = x
	end
	local shown
	return { refresh = function()
		portrait(model)
		shown = game("SHOW_DAMAGE_TEXT") ~= false or game("SHOW_COMBAT_TEXT_TEXT")
	end, update = function(t)
		for i, x in ipairs(texts) do
			local p = cycle(t + i * 0.7, 3.5) / 2.2
			x:SetPoint("CENTER", model, "TOP", x.x, 84 * p - 10)
			x:SetAlpha(shown and p < 1 and math.min(1, 3 * (1 - p)) or 0)
		end
	end, still = 0.6 }
end

-- ------------------------------------------------------------------- Tooltip
function Scenes.tooltip(area)
	local tip = box(area, 178, 118)
	tip:SetPoint("CENTER", area, "CENTER", 0, 0)
	tip:SetBackdrop({ bgFile = "Interface\\Tooltips\\UI-Tooltip-Background", edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
		tile = true, tileSize = 16, edgeSize = 16, insets = { left = 4, right = 4, top = 4, bottom = 4 } })
	tip:SetBackdropColor(0.09, 0.09, 0.19, 0.95)
	tip:SetBackdropBorderColor(0.75, 0.62, 0.3)
	local lines = {}
	for i, w in ipairs({ { C.gold, 13 }, { C.white, 12 }, { C.white, 12 }, { { 0.1, 1, 0.1 }, 12 }, { C.white, 12 } }) do
		lines[i] = K.Text(tip, w[2], w[1])
		lines[i]:SetPoint("TOPLEFT", tip, "TOPLEFT", 11, -10 - (i - 1) * 20)
	end
	local icon = K.Texture(area, "ARTWORK", ICONS .. "INV_Sword_39")
	K.Size(icon, 34)
	icon:SetPoint("TOPRIGHT", tip, "TOPLEFT", 6, 0)
	return { refresh = function()
		lines[1]:SetText(UnitName("player"))
		lines[2]:SetText((_G["LEVEL"] or "Level") .. " " .. (UnitLevel("player") or 60) .. " " .. (UnitClass("player") or ""))
		lines[3]:SetText("<" .. (GetGuildInfo("player") or _G["GUILD"] or "Guild") .. ">")
		lines[4]:SetText(on("Metric Range") and "23 m" or "25 yd")
		lines[5]:SetText(on("Vendor Values") and "2|cffffd100g|r 41|cffc0c0c0s|r 7|cffc07040c|r" or "")
		if on("Tooltip Icons") then icon:Show() else icon:Hide() end
	end, update = function(t)
		tip:SetAlpha(0.35 + 0.65 * fade(cycle(t, 5), 0, 0.4))
	end, still = 1 }
end

-- ------------------------------------------------------------------- Loot
function Scenes.loot(area)
	local quality = { { 0.12, 1, 0 }, { 0, 0.44, 0.87 }, { 0.64, 0.21, 0.93 }, { 1, 0.5, 0 } }
	local items = {}
	for i, icon in ipairs({ "INV_Chest_Plate16", "INV_Staff_13", "INV_Sword_39", "INV_Misc_Orb_01" }) do
		local s = slot(area, icon, 38)
		s:SetPoint("TOPLEFT", area, "TOPLEFT", 20 + (i - 1) * 52, -28)
		local q = quality[i]
		s.glow = K.Texture(s, "OVERLAY", "Interface\\Buttons\\UI-ActionButton-Border", q, 0)
		s.glow:SetBlendMode("ADD")
		K.Size(s.glow, 70)
		s.glow:SetPoint("CENTER", s, "CENTER", 0, 0)
		s.rim = box(s, 40, 40)
		s.rim:SetPoint("CENTER", s, "CENTER", 0, 0)
		items[i] = s
	end
	local roll = box(area, 204, 58)
	roll:SetPoint("BOTTOM", area, "BOTTOM", 0, 34)
	K.Panel(roll, { 0.07, 0.07, 0.08 }, { 0.40, 0.14, 0.58 })
	local icon = K.Texture(roll, "ARTWORK", ICONS .. "INV_Sword_39")
	K.Size(icon, 40)
	icon:SetPoint("LEFT", roll, "LEFT", 9, 0)
	local name = K.Text(roll, 12, quality[3])
	name:SetPoint("TOPLEFT", roll, "TOPLEFT", 58, -12)
	name:SetText(T.loot)
	local bar = K.Texture(roll, "ARTWORK", SKIN .. "fill", quality[3])
	bar:SetHeight(10)
	bar:SetPoint("BOTTOMLEFT", roll, "BOTTOMLEFT", 58, 11)
	local borders, glows
	return { refresh = function()
		borders, glows = on("Item Rarity Borders"), on("Item Rarity Glows")
		for i, s in ipairs(items) do
			local q = quality[i]
			K.Panel(s.rim, { 0, 0, 0, 0 }, borders and { q[1], q[2], q[3], 1 } or { 0, 0, 0, 0 })
		end
	end, update = function(t)
		for i, s in ipairs(items) do s.glow:SetAlpha(glows and 0.55 + 0.35 * math.sin(t * 2 + i) or 0) end
		bar:SetWidth(math.max(1, 136 * (1 - cycle(t, 8) / 8)))
	end, still = 2 }
end

-- ------------------------------------------------------------------- The panel

local panel, current
local built = {}

function P.Has(page) return Scenes[page] ~= nil end

function P.Build(parent)
	panel = CreateFrame("Frame", nil, parent)
	K.Size(panel, P.width + 18, P.height + 84)
	K.Panel(panel)
	local title = K.Text(panel, 13, C.gold)
	title:SetPoint("TOPLEFT", panel, "TOPLEFT", 12, -12)
	title:SetText(T.preview)
	panel.area = CreateFrame("Frame", nil, panel)
	K.Size(panel.area, P.width, P.height)
	panel.area:SetPoint("TOP", panel, "TOP", 0, -34)
	K.Panel(panel.area, { 0.015, 0.015, 0.02 }, { 0.12, 0.12, 0.12 })
	local light = K.Texture(panel.area, "BORDER", "up", { 0.30, 0.34, 0.42 }, 0.20)
	light:SetPoint("TOPLEFT", panel.area, "TOPLEFT", 1, -1)
	light:SetPoint("BOTTOMRIGHT", panel.area, "BOTTOMRIGHT", -1, 1)
	local note = K.Text(panel, 11, C.gray)
	note:SetPoint("BOTTOMLEFT", panel, "BOTTOMLEFT", 12, 10)
	note:SetPoint("BOTTOMRIGHT", panel, "BOTTOMRIGHT", -12, 10)
	note:SetText(T.previewNote)
	return panel
end

local function step(scene, t)
	scene.time = t
	scene.update(t)
end

function P.Refresh()
	if not current then return end
	if current.refresh then current.refresh() end
	if not Motion.Enabled() and current.update then current.update(current.still or 0) end
end

function P.Stop()
	if not current then return end
	Motion.Stop(current, "play")
	current.frame:Hide()
	current = nil
end

-- the scene of a page; false when it has none
function P.Show(page)
	if current and current.page == page and current.frame:IsVisible() then
		P.Refresh()
		return true
	end
	P.Stop()
	if not Scenes[page] then
		panel:Hide()
		return false
	end
	panel:Show()
	if not built[page] then
		local f = CreateFrame("Frame", nil, panel.area)
		f:SetAllPoints(panel.area)
		built[page] = Scenes[page](f)
		built[page].frame, built[page].page = f, page
	end
	current = built[page]
	current.frame:Show()
	if current.refresh then current.refresh() end
	Motion.Tween(current.frame, "alpha", 0, 1, 0.25, function(f, v) f:SetAlpha(v) end)
	if current.update then
		current.update(current.still or 0)
		Motion.Loop(current, "play", step)
	end
	return true
end
end)
