ForeverUI_File(function() setfenv(1, ForeverUI_Env)
-- What the raid frames of ShaguTweaks Extras can do, on those of ForeverUI: used for a party too,
-- smaller, with who is attacked, the heals on their way and the numbers of the fight.

local ForeverUI = ForeverUI or {}
_G.ForeverUI = ForeverUI

local F, R, X, D, K = ForeverUI.RaidFrame, ForeverUI.More, ForeverUI.Extras, ForeverUI.PanelTexts, ForeverUI.Kit
if not F or not F.P then return end
local P, Get = F.P, R.Get
local WIDTH, HEIGHT, POWER = P.width, P.height, P.resourceH

local function shown()
	return F.container and F.container:IsShown()
end

-- ------------------------------------------------------------------- Party frames

local function party()
	local raid = GetNumRaidMembers() > 0
	local away = raid and Get("raidHideParty") or not raid and shown() and ForeverUI.PartyAsRaid
	for i = 1, 4 do
		local f = _G["PartyMemberFrame" .. i]
		if away then
			if f:IsShown() then
				f.foreverAway = true
				f:Hide()
			end
		elseif f.foreverAway then
			f.foreverAway = nil
			if GetPartyMember(i) and not (GetNumRaidMembers() > 0 and _G["HIDE_PARTY_INTERFACE"] == "1") then f:Show() end
		end
	end
end
if type(PartyMemberFrame_UpdateMember) == "function" then hooksecurefunc("PartyMemberFrame_UpdateMember", party) end

-- ------------------------------------------------------------------- Attacked

local hit = {}
function F.Aggro(unit)
	return Get("raidAggro") and hit[UnitName(unit) or ""] ~= nil
end
local function look(unit)
	local target = unit .. "target"
	if UnitExists(target) and UnitCanAttack("player", target) and UnitExists(target .. "target") then
		hit[UnitName(target .. "target") or ""] = true
	end
end
X.Every(0.3, function()
	if not shown() or not Get("raidAggro") then return end
	for name in pairs(hit) do hit[name] = nil end
	if GetNumRaidMembers() > 0 then
		for i = 1, GetNumRaidMembers() do look("raid" .. i) end
	else
		look("player")
		for i = 1, GetNumPartyMembers() do look("party" .. i) end
	end
	for _, f in ipairs(F.buttons) do
		local now = f.display and f:IsShown() and F.Aggro(f.display) or false
		if f.foreverHit ~= now then
			f.foreverHit = now
			if f.display then F.updateThreat(f) end
		end
	end
end)

-- ------------------------------------------------------------------- Heals on their way

function F.Healing(f, connected)
	local lib = _G["ShaguTweaks"] and ShaguTweaks.libpredict
	local coming = 0
	if lib and connected and f.display and Get("raidHeals") and not UnitIsDeadOrGhost(f.display) then
		coming = lib:UnitGetIncomingHeals(f.display) or 0
	end
	local t = f.foreverHeal
	if coming <= 0 then
		if t then t:Hide() end
		return
	end
	if not t then
		t = _M.CreateTexture(f, nil, "ARTWORK")
		_M.SetTexture(t, "Interface\\Buttons\\WHITE8X8")
		t:SetVertexColor(0.3, 1, 0.45, 0.55)
		f.foreverHeal = t
	end
	local most, full = math.max(1, UnitHealthMax(f.display) or 1), P.width - 2
	local from = full * math.min(1, (UnitHealth(f.display) or 0) / most)
	local wide = math.min(full - from, full * coming / most)
	if wide < 1 then
		t:Hide()
		return
	end
	t:ClearAllPoints()
	t:SetPoint("TOPLEFT", f, "TOPLEFT", 1 + from, -1)
	t:SetWidth(wide)
	t:SetHeight(_M.GetHeight(f.health))
	t:Show()
end
X.Every(0.2, function()
	if not shown() or not Get("raidHeals") then return end
	for _, f in ipairs(F.buttons) do
		if f.display and f:IsShown() then F.Healing(f, UnitIsConnected(f.display)) end
	end
end)

-- ------------------------------------------------------------------- Numbers of the fight

local running = {}
local fader = CreateFrame("Frame")
fader:Hide()
_M.SetScript(fader, "OnUpdate", function(self, elapsed)
	local any
	for fs, left in pairs(running) do
		left = left - elapsed
		if left <= 0 then
			running[fs] = nil
			fs:Hide()
		else
			any = true
			running[fs] = left
			fs:SetAlpha(math.min(1, left * 2))
		end
	end
	if not any then self:Hide() end
end)
local COLORS = { HEAL = { 0.2, 1, 0.2 }, WOUND = { 1, 0.25, 0.2 }, ENERGIZE = { 0.4, 0.7, 1 } }
local fight = CreateFrame("Frame")
_M.RegisterEvent(fight, "UNIT_COMBAT")
_M.SetScript(fight, "OnEvent", function()
	if not Get("raidNumbers") or not shown() then return end
	local unit, action, amount = _G["arg1"], _G["arg2"], _G["arg4"]
	for _, f in ipairs(F.buttons) do
		if f.unit == unit and f:IsShown() then
			local fs = f.foreverNumber
			if not fs then
				fs = _M.CreateFontString(f.hovered, nil, "OVERLAY", "GameFontHighlight")
				fs:SetFont(K.FONT, 14, "OUTLINE")
				fs:SetPoint("CENTER", f, "CENTER", 0, 0)
				f.foreverNumber = fs
			end
			local c = COLORS[action] or { 0.9, 0.9, 0.9 }
			amount = tonumber(amount) or 0
			fs:SetText(amount > 0 and (action == "HEAL" and "+" or "") .. amount or _G["CombatFeedbackText"] and _G["CombatFeedbackText"][action] or "")
			fs:SetTextColor(c[1], c[2], c[3])
			fs:SetAlpha(1)
			fs:Show()
			running[fs] = 1.2
			fader:Show()
		end
	end
end)

-- ------------------------------------------------------------------- Shape

local function apply()
	ForeverUI.NoRaidFrames = Get("raidOff") or nil
	ForeverUI.PartyAsRaid = not Get("raidOff") and Get("raidParty") or nil
	F.noTitles, F.noDispels = not Get("raidTitles"), not Get("raidDispels")
	F.noBuffs, F.noDebuffs = not Get("raidBuffs"), not Get("raidDebuffs")
	P.width, P.height = WIDTH * Get("raidWidth") / 100, HEIGHT * Get("raidHeight") / 100
	-- (nothing may be of no height at all)
	P.resourceH = Get("raidPower") and POWER or 0.01
	for _, h in ipairs(F.headers) do
		h:SetWidth(P.width)
		h:SetHeight(P.perGroup * P.height)
	end
	for _, t in ipairs(F.titles) do t:SetWidth(P.width) end
	for _, f in ipairs(F.buttons) do
		f:SetWidth(P.width)
		f:SetHeight(P.height)
		f.auraOffset, f.foreverHit = nil, nil
		if f.foreverHeal then f.foreverHeal:Hide() end
		f.rangeAlpha = nil
	end
	F.container:SetHeight(P.titleH + P.perGroup * P.height)
	ForeverUI.FollowGroup()
	F.layout()
	for _, f in ipairs(F.buttons) do
		if f:IsShown() then F.updateButton(f) end
	end
	party()
	ForeverUI_Settle()
end
local function compact()
	for key, v in pairs({ raidWidth = 80, raidHeight = 55, raidBuffs = false, raidDebuffs = false, raidPower = false }) do R.Set(key, v) end
	apply()
end
local function whole()
	for key, v in pairs({ raidWidth = 100, raidHeight = 100, raidBuffs = true, raidDebuffs = true, raidPower = true }) do R.Set(key, v) end
	apply()
end

local function on() return not Get("raidOff") end
R.Add("unitframes/raid", D["Raid Frames"], apply, {
	{ "check", "raidOff", D["Hide Raid Frames"], D["No raid frames at all, also in a raid. Your party keeps its own frames."], false },
	{ "check", "raidParty", D["Use for a Party Too"], D["You and your party in the raid frames, in place of the party frames."], false, usable = on },
	{ "check", "raidHideParty", D["Hide Party Frames in a Raid"], nil, false },
	{ "check", "raidTitles", D["Show Group Headers"], nil, true, usable = on },
	{ "button", compact, D["Compact Layout"], usable = on }, { "button", whole, D["Full Layout"], usable = on },
	{ "slider", "raidWidth", D["Width"], nil, 100, 50, 160, 5, "%", usable = on },
	{ "slider", "raidHeight", D["Height"], nil, 100, 45, 160, 5, "%", usable = on },
	{ "check", "raidPower", D["Show Power Bar"], nil, true, usable = on },
	{ "check", "raidBuffs", D["Show Buffs"], nil, true, usable = on },
	{ "check", "raidDebuffs", D["Show Debuffs"], nil, true, usable = on },
	{ "check", "raidDispels", D["Show Dispel Indicators"], D["Colors the frame of who has a magic, curse, poison or disease effect."], true, usable = on },
	{ "check", "raidAggro", D["Show Aggro Indicators"], D["Marks who is being attacked by what the group is fighting."], true, usable = on },
	{ "check", "raidHeals", D["Show Healing Predictions"], D["Heals that are being cast, as far as others announce them."], true, usable = on },
	{ "check", "raidNumbers", D["Show Combat Numbers"], D["Damage and healing taken, on the frame of each member."], false, usable = on },
})

local watcher = CreateFrame("Frame")
for _, e in ipairs({ "PARTY_MEMBERS_CHANGED", "RAID_ROSTER_UPDATE" }) do _M.RegisterEvent(watcher, e) end
_M.SetScript(watcher, "OnEvent", function(self)
	_M.SetScript(self, "OnUpdate", function()
		_M.SetScript(self, "OnUpdate", nil)
		if shown() then F.layout() end
		party()
	end)
end)
X.Late(apply)
end)
