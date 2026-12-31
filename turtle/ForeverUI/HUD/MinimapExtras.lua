ForeverUI_File(function() setfenv(1, ForeverUI_Env)
-- Around the minimap: the dial that shows day or night, the round corners of the square map, the name
-- of who pings, and how fast one moves. Look and spots after DragonUI's Forever minimap.

local ForeverUI = ForeverUI or {}
_G.ForeverUI = ForeverUI

local M = {}
ForeverUI.MinimapExtras = M

local X, T = ForeverUI.Extras, ForeverUI.OptionsTexts
local SKIN, db = X.SKIN, X.DB

-- Forever's numbers belong to a map 198 wide
local MAP = 198
-- (lower on the ring than Forever's, clear of the strip with the name of the zone above the map)
local ROUND, SQUARE, ROUNDED = { 70.5, 75.6 }, { 103.37, 68.37 }, { 103.37, 66.31 }
local RING, ICON = 42, 33

-- the frame of the module "Minimap Square", while the map is square
local function square()
	local border = Minimap.border
	return border and border.art and border:IsShown() and border or nil
end

-- ------------------------------------------------------------------- Day and night

local dial = CreateFrame("Frame", "ForeverUIDial", Minimap)
M.dial = dial
dial:SetFrameLevel(Minimap:GetFrameLevel() + 6)
dial:EnableMouse(true)
dial.icon = _M.CreateTexture(dial, nil, "ARTWORK")
dial.icon:SetPoint("CENTER", dial, "CENTER", 0, 0)
dial.icon.foreverKeep = true
dial.ring = _M.CreateTexture(dial, nil, "OVERLAY")
X.Cell(dial.ring, "dial", 256, 128, 1, 85, 1, 85)
dial.ring:SetAllPoints(dial)

local function tell()
	local hour, minute = GetGameTime()
	hour, minute = hour or 0, minute or 0
	local now = hour * 60 + minute
	local day = now >= (_G["GAMETIME_DAWN"] or 330) and now < (_G["GAMETIME_DUSK"] or 1260)
	if day ~= dial.day then
		dial.day = day
		local left = day and 87 or 155
		X.Cell(dial.icon, "dial", 256, 128, left, left + 66, 1, 67)
	end
	return hour, minute
end

_M.SetScript(dial, "OnEnter", function(self)
	local hour, minute = tell()
	GameTooltip:SetOwner(self, "ANCHOR_BOTTOMLEFT")
	GameTooltip:SetText(string.format("%d:%02d", hour, minute))
	GameTooltip:AddLine(self.day and T.day or T.night, 1, 0.82, 0)
	GameTooltip:Show()
end)
_M.SetScript(dial, "OnLeave", function() GameTooltip:Hide() end)

-- the client has a dial too: one of the two is enough
local theirs = _G["GameTimeFrame"]
function M.Client()
	if not theirs then return end
	if not db().noDial then
		if theirs:IsShown() then
			M.hid = true
			theirs:Hide()
		end
	elseif M.hid then
		M.hid = nil
		theirs:Show()
	end
end
if theirs then hooksecurefunc(theirs, "Show", function() M.Client() end) end

function M.Place()
	local k = (_M.GetWidth(Minimap) or 140) / MAP
	local border = square()
	local at = border and (db().roundMinimap and ROUNDED or SQUARE) or ROUND
	dial:SetWidth(RING * k)
	dial:SetHeight(RING * k)
	dial.icon:SetWidth(ICON * k)
	dial.icon:SetHeight(ICON * k)
	dial:ClearAllPoints()
	dial:SetPoint("CENTER", Minimap, "CENTER", at[1] * k, at[2] * k)
	X.Shown(dial, not db().noDial)
	if ForeverUI.ThemeWindows and ForeverUI.ThemeWindows.Map then ForeverUI.ThemeWindows.Map() end
	M.Client()
	tell()
end

-- ------------------------------------------------------------------- Round corners

local setMask = Minimap.SetMaskTexture
-- the farm mode and the module put the square mask back on their own
Minimap.SetMaskTexture = function(self, file)
	if db().roundMinimap and square() and type(file) == "string" and string.find(string.lower(file), "white8x8", 1, true) then
		file = SKIN .. "minimap-mask"
	end
	return setMask(self, file)
end

function M.Corners()
	local border = square()
	if border then
		local round = db().roundMinimap
		local out = _M.GetWidth(Minimap) * (round and 0.0455 or 0.0685)
		_M.SetTexture(border.art, SKIN .. (round and "minimap-rounded" or "minimap-square"))
		border.art:ClearAllPoints()
		border.art:SetPoint("TOPLEFT", Minimap, "TOPLEFT", -out, out)
		border.art:SetPoint("BOTTOMRIGHT", Minimap, "BOTTOMRIGHT", out, -out)
		Minimap:SetMaskTexture("Interface\\BUTTONS\\WHITE8X8")
	end
	M.Place()
end

-- ------------------------------------------------------------------- Who pings

local caller = CreateFrame("Frame", nil, Minimap)
caller:SetFrameLevel(Minimap:GetFrameLevel() + 5)
caller:SetWidth(10)
caller:SetHeight(10)
caller:SetPoint("CENTER", MiniMapPing, "CENTER", 0, 0)
caller.text = _M.CreateFontString(caller, nil, "OVERLAY", "GameFontNormalSmall")
caller.text:SetPoint("TOP", caller, "CENTER", 0, -10)
caller:Hide()
M.caller = caller
_M.SetScript(caller, "OnUpdate", function(self)
	if not MiniMapPing:IsShown() then
		self:Hide()
	else
		self:SetAlpha(MiniMapPing:GetAlpha())
	end
end)
_M.RegisterEvent(caller, "MINIMAP_PING")
_M.SetScript(caller, "OnEvent", function(self, event, unit)
	if db().noPingName or not unit or UnitIsUnit(unit, "player") or not UnitName(unit) then
		self:Hide()
		return
	end
	local _, class = UnitClass(unit)
	self.text:SetText(UnitName(unit))
	self.text:SetTextColor(X.ClassColor(class))
	self:Show()
end)

-- ------------------------------------------------------------------- Speed
-- 1.12 itself does not say: ClassicAPI may, SuperWoW gives the place in yards

local RUN = 7                  -- yards a second on foot
local lastX, lastY, lastTime
local function speed()
	if _G["GetUnitSpeed"] then
		local v = _G["GetUnitSpeed"]("player")
		if type(v) == "number" then return v end
	end
	local position = _G["UnitPosition"]
	if not position then return nil end
	local x, y = position("player")
	if type(x) ~= "number" or type(y) ~= "number" then return nil end
	local now, v = GetTime(), 0
	if lastX and now > lastTime then
		v = math.sqrt((x - lastX) * (x - lastX) + (y - lastY) * (y - lastY)) / (now - lastTime)
		-- a teleport
		if v > 100 then v = 0 end
	end
	lastX, lastY, lastTime = x, y, now
	return v
end
function M.KnowsSpeed() return (_G["GetUnitSpeed"] or _G["UnitPosition"]) and true or false end

local meter = CreateFrame("Frame", "ForeverUISpeed", UIParent)
M.meter = meter
meter:SetWidth(90)
meter:SetHeight(16)
meter:SetPoint("TOP", Minimap, "BOTTOM", 0, -24)
meter.text = _M.CreateFontString(meter, nil, "OVERLAY", "GameFontNormalSmall")
meter.text:SetPoint("CENTER", meter, "CENTER", 0, 0)
meter:Hide()
local clock = X.Every(0.25, function()
	local v = speed()
	if not v then return end
	meter.text:SetText(string.format(T.speedText, math.floor(v / RUN * 100 + 0.5)))
	if v > 0 then meter.text:SetTextColor(1, 0.82, 0) else meter.text:SetTextColor(0.55, 0.55, 0.55) end
end)
clock:Hide()
function M.Speed()
	local on = db().speed and M.KnowsSpeed()
	X.Shown(meter, on)
	X.Shown(clock, on)
end

local hours = X.Every(5, tell)
hours:Show()

X.Late(function()
	ForeverUI.Hold(meter, "MoveUnitframes", "ForeverUISpeed", T.speed, { sizes = true, usable = function() return db().speed and true or false end })
	M.Corners()
	M.Speed()
	_M.HookScript(Minimap, "OnSizeChanged", M.Place)
end)
end)
