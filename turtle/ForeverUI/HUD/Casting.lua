ForeverUI_File(function() setfenv(1, ForeverUI_Env)
-- The cast bar in Forever's colors: gold while casting, green while channeling, red when broken off,
-- on request with the part at its end that the way to the server takes; and a thin bar for the global cooldown.
-- After DragonUI's castbar.lua and gcd.lua.

local ForeverUI = ForeverUI or {}
_G.ForeverUI = ForeverUI

local G = {}
ForeverUI.Casting = G

local X, T = ForeverUI.Extras, ForeverUI.OptionsTexts
local SKIN, db = X.SKIN, X.DB
local bar = CastingBarFrame

-- ------------------------------------------------------------------- Colors and latency

local late = _M.CreateTexture(bar, nil, "ARTWORK")
G.late = late
_M.SetTexture(late, "Interface\\Buttons\\WHITE8X8")
late:SetVertexColor(1, 0.1, 0.05, 0.45)
late:SetPoint("TOPRIGHT", bar, "TOPRIGHT", 0, 0)
late:SetPoint("BOTTOMRIGHT", bar, "BOTTOMRIGHT", 0, 0)
late:Hide()

-- the name in the middle of the bar's height
CastingBarText:ClearAllPoints()
CastingBarText:SetPoint("CENTER", bar, "CENTER", 0, 0.5)

local function look(state)
	bar:SetStatusBarTexture(SKIN .. "cast-" .. state)
	bar:SetStatusBarColor(1, 1, 1)
	G.state = state
end

local function paint(event)
	event = event or _G["event"]
	if db().noCastArt then
		late:Hide()
		return
	end
	if event == "SPELLCAST_START" then
		look("standard")
		local _, _, ping = GetNetStats()
		local seconds = (bar.maxValue or 0) - (bar.startTime or 0)
		local share = seconds > 0 and math.min(0.3, (ping or 0) / 1000 / seconds) or 0
		if db().castLate and share > 0.005 then
			late:SetWidth(_M.GetWidth(bar) * share)
			late:Show()
		else
			late:Hide()
		end
	elseif event == "SPELLCAST_CHANNEL_START" then
		look("channel")
		late:Hide()
	elseif event == "SPELLCAST_FAILED" or event == "SPELLCAST_INTERRUPTED" then
		late:Hide()
		if bar:IsShown() and not bar.channeling then look("interrupted") end
	elseif event == "SPELLCAST_STOP" or event == "SPELLCAST_CHANNEL_STOP" then
		late:Hide()
		if bar:IsShown() and G.state then bar:SetStatusBarColor(1, 1, 1) end
	end
end
hooksecurefunc("CastingBarFrame_OnEvent", function() paint() end)
function G.Apply()
	if db().noCastArt and G.state then
		G.state = nil
		late:Hide()
		bar:SetStatusBarTexture(SKIN .. "fill-cast")
	end
end

-- ------------------------------------------------------------------- Global cooldown
-- 1.12 has no spell that stands for it: it is the short cooldown the buttons share

local LONGEST, SHORTEST = 1.5, 0.75
local gcd = CreateFrame("StatusBar", "ForeverUIGlobalCooldown", UIParent)
G.gcd = gcd
gcd:SetWidth(195)
gcd:SetHeight(5)
gcd:SetPoint("BOTTOM", bar, "TOP", 0, 12)
gcd:SetStatusBarTexture(SKIN .. "cast-standard")
gcd:SetMinMaxValues(0, 1)
gcd.back = _M.CreateTexture(gcd, nil, "BACKGROUND")
_M.SetTexture(gcd.back, "Interface\\Buttons\\WHITE8X8")
gcd.back:SetVertexColor(0, 0, 0, 0.6)
gcd.back:SetPoint("TOPLEFT", gcd, "TOPLEFT", -1, 1)
gcd.back:SetPoint("BOTTOMRIGHT", gcd, "BOTTOMRIGHT", 1, -1)
gcd.spark = _M.CreateTexture(gcd, nil, "OVERLAY")
_M.SetTexture(gcd.spark, "Interface\\CastingBar\\UI-CastingBar-Spark")
gcd.spark:SetBlendMode("ADD")
gcd.spark:SetWidth(16)
gcd.spark:SetHeight(18)
gcd:Hide()
_M.SetScript(gcd, "OnUpdate", function(self)
	local p = (GetTime() - self.start) / self.length
	if p >= 1 then
		self:Hide()
		return
	end
	self:SetValue(p)
	self.spark:SetPoint("CENTER", self, "LEFT", _M.GetWidth(self) * p, 0)
end)

function G.Read()
	if not db().gcd then return end
	local now, start, length = GetTime(), nil, nil
	for slot = 1, 120 do
		if HasAction(slot) then
			local s, d = GetActionCooldown(slot)
			if s and d and s > 0 and d >= SHORTEST and d <= LONGEST and s + d > now and (not start or s > start) then start, length = s, d end
		end
	end
	if start then
		gcd.start, gcd.length = start, length
		gcd:Show()
	end
end
function G.ApplyGCD()
	if db().gcd then
		_M.RegisterEvent(gcd, "SPELL_UPDATE_COOLDOWN")
		_M.RegisterEvent(gcd, "ACTIONBAR_UPDATE_COOLDOWN")
	else
		_M.UnregisterAllEvents(gcd)
		gcd:Hide()
	end
end
_M.SetScript(gcd, "OnEvent", G.Read)

X.Late(function()
	ForeverUI.Hold(gcd, "MoveUnitframes", "ForeverUIGCD", T.gcd, { sizes = true, usable = function() return db().gcd and true or false end })
	G.ApplyGCD()
end)
end)
