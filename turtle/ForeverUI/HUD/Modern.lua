ForeverUI_File(function() setfenv(1, ForeverUI_Env)
-- The other look of WoW Forever's unit frames: a taller health bar in a thin rim, the name above it and
-- a portrait with one square corner. The art follows through Skin.lua; here what lies in it takes its
-- place. Also the choice between the looks: "classic", "modern", "plate" (Compact.lua).

local ForeverUI = ForeverUI or {}
_G.ForeverUI = ForeverUI

local O = { styles = { "classic", "modern", "plate" } }
ForeverUI.UnitLook = O

local X, P = ForeverUI.Extras, ForeverUI.Compact
local db = X.DB

O.Usable = P.Usable
function O.On() return db().modern and not db().compact and O.Usable() and true or false end

function O.Style() return db().compact and "plate" or db().modern and "modern" or "classic" end

local sizes = {}
local function size(region, on, w, h)
	if not region then return end
	if not sizes[region] then
		if not on then return end
		sizes[region] = { _M.GetWidth(region), _M.GetHeight(region) }
	end
	region:SetWidth(on and w or sizes[region][1])
	region:SetHeight(on and h or sizes[region][2])
end

-- The target of the target: the client cuts its name short. With more room now, in line with its bars
local function targetsName()
	local name, bar = _G["TargetofTargetName"], _G["TargetofTargetManaBar"]
	if not name or not bar then return end
	name:SetFont(ForeverUI.Kit.FONT, 10)
	name:SetTextColor(1, 0.82, 0)
	-- as long as the bars; a longer name is written smaller, and cut at the end if that is not enough
	local room = 78
	name:SetWidth(0)
	for size = 10, 8, -1 do
		name:SetFont(ForeverUI.Kit.FONT, size)
		if name:GetStringWidth() <= room then break end
	end
	name:SetWidth(room)
	name:SetHeight(11)
	name:SetJustifyH("LEFT")
	name:ClearAllPoints()
	name:SetPoint("TOPLEFT", bar, "BOTTOMLEFT", _G["ForeverUI"].UnitLook.On() and 4.3 or 1, -4)
end

-- The target's name: the client leaves it 100, the ground behind it is wider. A longer one is written
-- smaller, and cut at the end only if that is not enough
local letters
local function targetName()
	local font, size, flags = TargetName:GetFont()
	if not font then return end
	letters = letters or size
	-- (the level is beside it on the plates)
	local room = P.On() and 100 or 110
	TargetName:SetWidth(0)
	for size = letters, letters - 2.5, -0.5 do
		TargetName:SetFont(font, size, flags)
		if TargetName:GetStringWidth() <= room then break end
	end
	TargetName:SetWidth(room)
end
hooksecurefunc(TargetName, "SetText", targetName)

-- Its buffs and debuffs: the client puts them so near under its own frame that they lay on the edge
-- of this one, most of all on that of a theme
local function drop()
	return (O.On() and 4 or 0) + (ForeverUI.Skin.Has("modern-target") and 4 or 0)
end
local function auras()
	local st = _G["ShaguTweaks"]
	if st and st.DropTargetDebuffs then st.DropTargetDebuffs(drop()) end
	if st and st.TargetAuraGroups then return end
	local first = UnitIsFriend("player", "target") and _G["TargetFrameBuff1"] or _G["TargetFrameDebuff1"]
	first:SetPoint("TOPLEFT", TargetFrame, "BOTTOMLEFT", 5, 32 - drop())
end
O.Auras = auras
-- (ShaguTweaks' own rows put an empty function in its place)
if TargetDebuffButton_Update then hooksecurefunc("TargetDebuffButton_Update", auras) end

-- The small frames: the client's bars begin beside its wider ring, which left a black gap at this one, and
-- end past the cut corner. left, lower: where the two begin, under the ring; right: where they end.
local places = {}
local function small(name, frame, on, left, lower, right)
	for i, bar in ipairs({ _G[name .. "HealthBar"], _G[name .. "ManaBar"] }) do
		if not places[bar] then
			local _, _, _, _, y = _M.GetPoint(bar, 1)
			places[bar] = frame:GetTop() and bar:GetTop() and bar:GetTop() - frame:GetTop() or y
		end
		local x = i == 1 and left or lower
		size(bar, on, right - x, sizes[bar] and sizes[bar][2] or _M.GetHeight(bar))
		P.Move(bar, on, "TOPLEFT", frame, "TOPLEFT", x, places[bar])
	end
end

-- The target of the target is longer than the client's in both looks: its bars were too short for a name
local function targetsFrame(on)
	if not TargetofTargetFrame then return end
	size(TargetofTargetFrame, true, 122, 45)
	local art = _G["TargetofTargetTexture"]
	art:ClearAllPoints()
	art:SetPoint("TOPLEFT", TargetofTargetFrame, "TOPLEFT", 0, 0)
	art:SetWidth(126)
	art:SetHeight(45)
	art:SetTexCoord(0.015625, 1, 0, 0.703125)
	size(_G["TargetofTargetBackground"], true, 78, 15)
	if on then
		small("TargetofTarget", TargetofTargetFrame, true, 41.7, 41.7, 119.5)
	else
		small("TargetofTarget", TargetofTargetFrame, true, 42, 42, 118)
	end
	targetsName()
end

-- The number of the player's group in a raid: a tab that stands on the frame, in the metal of the look.
-- (the client's ends in two feet, over the edge of another frame)
local function groupTab()
	local tab = _G["PlayerFrameGroupIndicator"]
	if not tab then return end
	local silver = O.On() or P.On()
	for i, part in ipairs({ "Left", "Middle", "Right" }) do
		local t = _G["PlayerFrameGroupIndicator" .. part]
		if t then
			_M.SetTexture(t, X.SKIN .. (silver and "group-tab-soft" or "group-tab"))
			t:SetTexCoord(i == 1 and 0 or i == 2 and 0.375 or 0.625, i == 1 and 0.375 or i == 2 and 0.625 or 1, 0, 1)
			if silver then t:SetVertexColor(1, 1, 1) else t:SetVertexColor(0.95, 0.68, 0.35) end
			t:SetAlpha(1)
		end
	end
	local text = _G["PlayerFrameGroupIndicatorText"]
	if text then
		text:ClearAllPoints()
		text:SetPoint("CENTER", tab, "CENTER", 0, -1)
	end
	tab:ClearAllPoints()
	tab:SetPoint("BOTTOMRIGHT", PlayerFrame, "TOPLEFT", 226, O.On() and -22.8 or P.On() and -21.6 or -21.5)
end

-- the pet and the party, in both looks from under the ring to the edge
local function groupFrames(on)
	if on then small("PetFrame", PetFrame, true, 40.2, 38.4, 113.5) else small("PetFrame", PetFrame, true, 41, 39.5, 117) end
	for i = 1, 4 do
		local name = "PartyMemberFrame" .. i
		if on then small(name, _G[name], true, 39, 41.2, 115.5) else small(name, _G[name], true, 39.2, 42, 117) end
	end
end

local was = false
local strips = {}
function O.Apply()
	local on = O.On()
	if on == was then return end
	was = on
	ForeverUI.Skin.Modern(on)
	for _, side in ipairs({ { "Player", PlayerFrame, 104 }, { "Target", TargetFrame, 4 } }) do
		local name, frame, x = side[1], side[2], side[3]
		-- more: how far it goes on under the ring, which is narrower above and below its middle
		local function row(region, y, h, more)
			if not region then return end
			more = more or 0
			-- (one more at the outer end, under the metal: the world shone through between them)
			size(region, on, 126 + more, h)
			P.Move(region, on, "TOPLEFT", frame, "TOPLEFT", name == "Player" and x - more or x - 1, -y)
		end
		row(_G[name .. "FrameHealthBar"], 37, 19)
		row(_G[name .. "FrameManaBar"], 58, 9, name == "Target" and 9)
		row(_G[name .. "FrameBackground"], 36.5, 31, name == "Target" and 9)
		local strip = _G[name .. "FrameNameBackground"]
		row(strip, 22.5, 13, 9)
		-- the outer corner is cut as that of the frame
		if strip then
			if on then
				strips[strip] = strips[strip] or strip:GetTexture()
				_M.SetTexture(strip, X.SKIN .. "modern-name")
				if name == "Player" then strip:SetTexCoord(1, 0, 0, 1) else strip:SetTexCoord(0, 1, 0, 1) end
			elseif strips[strip] then
				_M.SetTexture(strip, strips[strip])
				strip:SetTexCoord(0, 1, 0, 1)
			end
		end
		-- the digits of the client's font sit low in their circle
		P.Move(_G[name .. "LevelText"], on, "CENTER", frame, "CENTER", name == "Player" and -63 or 63.5, -13.5)
		-- the client's fills the whole ring of the old frame: this one is narrower
		local face = _G[name .. "Portrait"]
		size(face, on, 57, 57)
		P.Move(face, on, "CENTER", frame, "TOPLEFT", name == "Player" and 75 or 157, -45)
		P.Move(_G[name .. "Name"], on, "CENTER", frame, "TOPLEFT", name == "Player" and 166 or 66, -28.5)
	end
	for _, bar in ipairs({ "Health", "Mana" }) do
		P.Move(_G["PlayerFrame" .. bar .. "BarText"], on, "CENTER", _G["PlayerFrame" .. bar .. "Bar"], "CENTER", 0, 0)
	end
	targetsFrame(on)
	groupFrames(on)
	local light = ForeverUI.Effects.light
	if light and not P.On() then _M.SetTexture(light, X.SKIN .. (on and "modern-status" or "status")) end
end

-- what a look moved goes home before the next one moves it
function O.SetStyle(style)
	db().modern = style == "modern" or nil
	db().compact = style == "plate" or nil
	if style == "modern" then
		P.Apply()
		O.Apply()
	else
		O.Apply()
		P.Apply()
	end
	groupTab()
	targetName()
	auras()
end

X.Late(function()
	targetsFrame(false)
	groupFrames(false)
	O.Apply()
	groupTab()
	targetName()
	auras()
end)
-- the client writes the name when the target chooses another one
if TargetofTarget_Update then
	local last
	hooksecurefunc("TargetofTarget_Update", function()
		local text = _G["TargetofTargetName"] and _G["TargetofTargetName"]:GetText()
		if text ~= last then
			last = text
			targetsName()
		end
	end)
end
end)
