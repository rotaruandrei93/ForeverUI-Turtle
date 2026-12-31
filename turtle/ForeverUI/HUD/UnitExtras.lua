ForeverUI_File(function() setfenv(1, ForeverUI_Env)
-- More of Forever on the unit frames: the PvP badge, what a hit takes away shown for a moment, the
-- flash of a full rage or energy bar, party members' buffs, the mark and cast bar on the target's
-- nameplate, and the warning at low health. After DragonUI's modules of the same purpose.

local ForeverUI = ForeverUI or {}
_G.ForeverUI = ForeverUI

local U = {}
ForeverUI.UnitExtras = U

local X, Motion, K = ForeverUI.Extras, ForeverUI.Motion, ForeverUI.Kit
local SKIN, db = X.SKIN, X.DB

-- ------------------------------------------------------------------- The PvP badge

-- left, right, top, bottom on the sheet; width, height
local EMBLEM = {
	Alliance = { 80, 128, 0, 54, 24, 27 }, Horde = { 130, 178, 0, 54, 24, 27 }, FFA = { 180, 236, 0, 88, 28, 44 },
}
local badges = {}
U.badges = badges

local function badge(icon, unit, point, x, y, scale, relative)
	if not icon then return end
	local f = CreateFrame("Frame", nil, icon:GetParent())
	f:SetFrameLevel(icon:GetParent():GetFrameLevel() + 3)
	f:SetWidth(39 * scale)
	f:SetHeight(39 * scale)
	f.home = { "CENTER", relative, point, x, y }
	f:SetPoint("CENTER", relative, point, x, y)
	f.circle = _M.CreateTexture(f, nil, "ARTWORK")
	X.Cell(f.circle, "pvp", 256, 128, 0, 78, 0, 78)
	f.circle:SetAllPoints(f)
	f.emblem = _M.CreateTexture(f, nil, "OVERLAY")
	f.emblem:SetPoint("CENTER", f, "CENTER", 0, 0)
	f:Hide()
	f.icon, f.unit, f.scale = icon, unit, scale
	badges[_len(badges) + 1] = f
	badges[unit] = f
	return f
end

local function paintBadge(f)
	if not f then return end
	local unit, kind = f.unit, nil
	if not db().noPvpBadge then
		if UnitIsPVPFreeForAll(unit) then
			kind = "FFA"
		elseif UnitIsPVP(unit) then
			kind = UnitFactionGroup(unit)
		end
	end
	local e = kind and EMBLEM[kind]
	f.icon:SetAlpha(db().noPvpBadge and 1 or 0)
	if not e then
		f:Hide()
		return
	end
	X.Cell(f.emblem, "pvp", 256, 128, e[1], e[2], e[3], e[4])
	f.emblem:SetWidth(e[5] * f.scale)
	f.emblem:SetHeight(e[6] * f.scale)
	f:Show()
end
function U.Badges()
	for _, f in ipairs(badges) do paintBadge(f) end
end

local function pvp()
	badge(PlayerPVPIcon, "player", "TOPLEFT", 40, -42, 0.8, PlayerFrame)
	badge(TargetPVPIcon, "target", "TOPLEFT", 192, -42, 0.8, TargetFrame)
	for i = 1, 4 do
		local icon = _G["PartyMemberFrame" .. i .. "PVPIcon"]
		badge(icon, "party" .. i, "TOPLEFT", 8, -10, 0.52, icon)
	end
	if PlayerPVPIconHitArea then
		PlayerPVPIconHitArea:ClearAllPoints()
		PlayerPVPIconHitArea:SetAllPoints(badges.player)
	end
	hooksecurefunc("PlayerFrame_UpdatePvPStatus", function() paintBadge(badges.player) end)
	hooksecurefunc("TargetFrame_CheckFaction", function() paintBadge(badges.target) end)
	hooksecurefunc("PartyMemberFrame_UpdatePvPStatus", function()
		local frame = _G["this"]
		paintBadge(frame and frame.GetID and badges["party" .. frame:GetID()])
	end)
	U.Badges()
end

-- ------------------------------------------------------------------- What was lost
-- A lighter piece stays where the bar ended, then runs after it

local HOLD, RUN = 0.12, 0.3
local bars = {}
U.bars = bars

local function span(bar, texture, from, to)
	local w, h = _M.GetWidth(bar), _M.GetHeight(bar)
	texture:ClearAllPoints()
	texture:SetPoint("LEFT", bar, "LEFT", w * from, 0)
	texture:SetHeight(h)
	texture:SetWidth(math.max(0.1, w * (to - from)))
	texture:SetTexCoord(from, to, 0, 1)
end

local function lose(d, from, to)
	local bar = d.bar
	-- one more hit while the last still shows: from where that one is
	if d.piece:IsShown() and d.top and d.top > from then from = d.top end
	d.top = from
	d.piece:Show()
	span(bar, d.piece, to, from)
	d.piece:SetAlpha(1)
	Motion.Stop(d, "run")
	Motion.Tween(d, "run", 0, HOLD + RUN, HOLD + RUN, function(_, t)
		local p = math.max(0, t - HOLD) / RUN
		d.top = from - (from - to) * p
		if d.top <= to then d.piece:Hide() else span(bar, d.piece, to, d.top) end
	end, function() d.piece:Hide() end, function(t) return t end)
end

-- the flash of a bar that has become full: the sheet's spike at its end and a light over all of it
local function full(d)
	if not d.light then
		local over = CreateFrame("Frame", nil, d.bar)
		over:SetAllPoints(d.bar)
		over:SetFrameLevel(d.bar:GetFrameLevel() + 4)
		d.light = _M.CreateTexture(over, nil, "OVERLAY")
		X.Cell(d.light, "power-fx", 128, 64, 1, 120, 35, 64)
		d.light:SetBlendMode("ADD")
		d.light:SetPoint("TOPLEFT", d.bar, "TOPLEFT", 0, 6)
		d.light:SetPoint("BOTTOMRIGHT", d.bar, "BOTTOMRIGHT", 0, -6)
		d.spike = _M.CreateTexture(over, nil, "OVERLAY")
		X.Cell(d.spike, "power-fx", 128, 64, 1, 28, 1, 35)
		d.spike:SetPoint("CENTER", d.bar, "RIGHT", 2, 0)
	end
	Motion.Tween(d, "light", 1, 0, 0.6, function(_, v)
		d.light:SetAlpha(v)
		d.spike:SetAlpha(v)
		d.spike:SetWidth(27 * (1.5 - 0.5 * v))
		d.spike:SetHeight(34 * (1.5 - 0.5 * v))
	end)
end

local function follow(bar, unit, power)
	if not bar or bars[bar] then return end
	local d = { bar = bar, unit = unit }
	bars[bar] = d
	d.piece = _M.CreateTexture(bar, nil, "OVERLAY")
	_M.SetTexture(d.piece, SKIN .. "fill")
	if power then d.piece:SetVertexColor(1, 1, 1, 0.55) else d.piece:SetVertexColor(1, 0.25, 0.15) end
	d.piece:Hide()
	local _, now = bar:GetMinMaxValues()
	d.value, d.most, d.name, d.kind = bar:GetValue(), now, UnitName(unit), power and UnitPowerType(unit)
	_M.HookScript(bar, "OnValueChanged", function(self, value)
		local _, most = bar:GetMinMaxValues()
		value = value or bar:GetValue()
		local old, was, name = d.value, d.most, d.name
		d.value, d.most, d.name = value, most, UnitName(unit)
		-- another unit, a new maximum or another kind of power: nothing was lost
		local kind = power and UnitPowerType(unit)
		local same = old and most and most > 0 and was == most and name == d.name and kind == d.kind and d.skip ~= GetTime()
		d.kind = kind
		if not same or db().noBarMotion then
			Motion.Stop(d, "run")
			d.piece:Hide()
			return
		end
		if value < old then
			-- energy and rage are spent all the time in small steps: only what can be seen
			if (old - value) / most > 0.02 then lose(d, old / most, value / most) end
		else
			if d.piece:IsShown() then
				Motion.Stop(d, "run")
				d.piece:Hide()
			end
			if power and value == most and old < most and (kind == 1 or kind == 3) and UnitAffectingCombat("player") then full(d) end
		end
	end)
end

local function losses()
	follow(PlayerFrameHealthBar, "player")
	follow(PlayerFrameManaBar, "player", true)
	follow(TargetFrameHealthBar, "target")
	follow(PetFrameHealthBar, "pet")
	for i = 1, 4 do follow(_G["PartyMemberFrame" .. i .. "HealthBar"], "party" .. i) end
	local watcher = CreateFrame("Frame")
	_M.RegisterEvent(watcher, "PLAYER_TARGET_CHANGED")
	_M.RegisterEvent(watcher, "PARTY_MEMBERS_CHANGED")
	_M.RegisterEvent(watcher, "PLAYER_ENTERING_WORLD")
	_M.SetScript(watcher, "OnEvent", function(self, event)
		local now = GetTime()
		for _, d in pairs(bars) do
			if d.unit ~= "player" or event == "PLAYER_ENTERING_WORLD" then
				d.skip, d.value = now, nil
				Motion.Stop(d, "run")
				d.piece:Hide()
			end
		end
	end)
end

-- ------------------------------------------------------------------- The skull

local function skull()
	if not TargetHighLevelTexture then return end
	X.Cell(TargetHighLevelTexture, "level", 128, 128, 80, 116, 0, 48)
	TargetHighLevelTexture:SetWidth(15)
	TargetHighLevelTexture:SetHeight(20)
end

-- ------------------------------------------------------------------- Buffs of the party

local BUFFS, SIZE = 8, 13
local rows = {}
U.rows = rows
function U.PartyBuffs()
	for i = 1, 4 do
		local frame, unit = _G["PartyMemberFrame" .. i], "party" .. i
		local row = rows[i]
		if db().partyBuffs and not row then
			row = {}
			rows[i] = row
			for j = 1, BUFFS do local j = j
				local b = CreateFrame("Button", nil, frame)
				b:SetWidth(SIZE)
				b:SetHeight(SIZE)
				b:SetPoint("TOPLEFT", _G["PartyMemberFrame" .. i .. "Debuff1"], "BOTTOMLEFT", (j - 1) * (SIZE + 2), -2)
				b.icon = _M.CreateTexture(b, nil, "ARTWORK")
				b.icon:SetAllPoints(b)
				b.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
				_M.SetScript(b, "OnEnter", function(self)
					GameTooltip:SetOwner(self, "ANCHOR_BOTTOMRIGHT")
					_M.SetUnitBuff(GameTooltip, unit, self.index)
				end)
				_M.SetScript(b, "OnLeave", function() GameTooltip:Hide() end)
				row[j] = b
			end
		end
		if row then
			for j = 1, BUFFS do
				local texture, _, third
				if db().partyBuffs and UnitExists(unit) then texture, _, third = UnitBuff(unit, j) end
				-- an extension may answer like later clients: the name first
				if texture and not string.find(texture, "\\", 1, true) then texture = third end
				if texture then
					row[j].index = j
					_M.SetTexture(row[j].icon, texture)
				end
				X.Shown(row[j], texture)
			end
		end
	end
end
local party = CreateFrame("Frame")
for _, event in ipairs({ "UNIT_AURA", "PARTY_MEMBERS_CHANGED", "PLAYER_ENTERING_WORLD" }) do _M.RegisterEvent(party, event) end
_M.SetScript(party, "OnEvent", function(self, event, unit)
	if event == "UNIT_AURA" and not string.find(unit or "", "^party%d$") then return end
	if db().partyBuffs then U.PartyBuffs() end
end)

-- ------------------------------------------------------------------- The target's nameplate

-- the art of a theme around the cast bar
local function castRim(bar)
	local Skin = ForeverUI.Skin
	local which = Skin.Has("plate-edge") and Skin.Which() or ""
	if bar.which == which then return end
	bar.which = which
	if which == "" then
		if bar.rim then bar.rim:Hide() end
		return
	end
	if not bar.rim then
		bar.rim = _M.CreateTexture(bar, nil, "OVERLAY")
		bar.rim.foreverTheme = true
		bar.rim:SetPoint("TOPLEFT", bar, "TOPLEFT", -3.5, 3)
		bar.rim:SetPoint("BOTTOMRIGHT", bar, "BOTTOMRIGHT", 3.5, -3)
	end
	_M.SetTexture(bar.rim, Skin.Art("plate-edge"))
	bar.rim:Show()
end
local function dressPlate(plate)
	local d = {}
	plate.foreverTarget = d
	d.mark = _M.CreateTexture(plate, nil, "OVERLAY")
	_M.SetTexture(d.mark, SKIN .. "marker")
	d.mark:SetWidth(30)
	d.mark:SetHeight(15)
	d.mark:SetPoint("BOTTOM", plate.name, "TOP", 0, 3)
	d.mark:Hide()
	local bar = CreateFrame("StatusBar", nil, plate)
	d.bar = bar
	bar:SetStatusBarTexture(SKIN .. "cast-standard")
	bar:SetHeight(8)
	bar:SetPoint("TOPLEFT", plate.healthbar, "BOTTOMLEFT", 0, -5)
	bar:SetPoint("TOPRIGHT", plate.healthbar, "BOTTOMRIGHT", 0, -5)
	bar.back = _M.CreateTexture(bar, nil, "BACKGROUND")
	_M.SetTexture(bar.back, "Interface\\Buttons\\WHITE8X8")
	bar.back:SetVertexColor(0, 0, 0, 0.65)
	bar.back:SetPoint("TOPLEFT", bar, "TOPLEFT", -1, 1)
	bar.back:SetPoint("BOTTOMRIGHT", bar, "BOTTOMRIGHT", 1, -1)
	bar.icon = _M.CreateTexture(bar, nil, "ARTWORK")
	bar.icon:SetWidth(12)
	bar.icon:SetHeight(12)
	bar.icon:SetPoint("RIGHT", bar, "LEFT", -3, 0)
	bar.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	bar.text = _M.CreateFontString(bar, nil, "OVERLAY", "GameFontHighlightSmall")
	bar.text:SetFont(K.FONT, 8)
	bar.text:SetPoint("CENTER", bar, "CENTER", 0, 0)
	bar:Hide()
	return d
end

local function plates()
	local st = _G["ShaguTweaks"]
	local lib = st and st.libnameplate
	if not lib or not ForeverUI.Effects.Plates then return end
	local API = st.API or {}
	table.insert(lib.OnUpdate, function(plate)
		plate = plate or _G["this"]
		if not plate.healthbar or not plate.name then return end
		local d = plate.foreverTarget
		-- one without a bar of ours is only looked at now and then
		if not d or not d.on then
			plate.foreverWait = (plate.foreverWait or 0) - (_G["arg1"] or 0.1)
			if plate.foreverWait > 0 then return end
			plate.foreverWait = 0.1
		end
		local more, unit = ForeverUI.More, ForeverUI.MorePlates and ForeverUI.MorePlates.unit[plate]
		local target
		if unit then
			target = UnitIsUnit(unit, "target")
		else
			target = UnitExists("target") and plate:GetAlpha() > 0.99 and plate.name:GetText() == UnitName("target")
			unit = "target"
		end
		local all = unit ~= "target" and more.Get("plateCastAll") and not db().noPlateCast
		if not target and not (all and API.GetCastInfo and (API.GetCastInfo(unit) or API.GetChannelInfo and API.GetChannelInfo(unit))) then
			if d and d.on then
				d.on = nil
				d.mark:Hide()
				d.bar:Hide()
			end
			return
		end
		d = d or dressPlate(plate)
		d.on = true
		castRim(d.bar)
		if db().noPlateMark or not target then
			d.mark:Hide()
		else
			if UnitCanAttack("player", "target") then
				if (UnitReaction("target", "player") or 1) >= 4 then d.mark:SetVertexColor(1, 0.85, 0.1) else d.mark:SetVertexColor(1, 0.2, 0.15) end
			else
				d.mark:SetVertexColor(0.25, 0.9, 0.2)
			end
			d.mark:Show()
		end
		local name, texture, from, to, channel, _
		if not db().noPlateCast and API.GetCastInfo then
			name, _, _, texture, from, to = API.GetCastInfo(unit)
			if not name and API.GetChannelInfo then
				name, _, _, texture, from, to = API.GetChannelInfo(unit)
				channel = name
			end
		end
		if not name or not from or not to or to <= from then
			d.bar:Hide()
			return
		end
		local now = GetTime() * 1000
		d.bar:SetStatusBarTexture(SKIN .. (channel and "cast-channel" or "cast-standard"))
		d.bar:SetMinMaxValues(0, to - from)
		d.bar:SetValue(math.max(0, math.min(to - from, channel and to - now or now - from)))
		if unit ~= "target" then
			local S = ForeverUI.MorePlates and ForeverUI.MorePlates.S or function(v) return v * 1.2 end
			d.bar:SetHeight(S(more.Get("plateCastHeight")))
			d.bar.icon:SetWidth(S(more.Get("plateCastHeight") + 4))
			d.bar.icon:SetHeight(S(more.Get("plateCastHeight") + 4))
			d.bar.text:SetFont(K.FONT, S(more.Get("plateCastFont")))
			if not more.Get("plateCastName") then name = "" end
			local below = plate.foreverMore and plate.foreverMore.below or 0
			if d.below ~= below then
				d.below = below
				d.bar:SetPoint("TOPLEFT", plate.healthbar, "BOTTOMLEFT", 0, -5 - below)
				d.bar:SetPoint("TOPRIGHT", plate.healthbar, "BOTTOMRIGHT", 0, -5 - below)
			end
		end
		d.bar.text:SetText(name)
		_M.SetTexture(d.bar.icon, texture)
		d.bar:Show()
	end)
	lib:EnableIfNeeded()
	U.plates = true
end

-- ------------------------------------------------------------------- Low health

local alarm = CreateFrame("Frame", "ForeverUILowHealth", UIParent)
U.alarm = alarm
alarm:SetAllPoints(UIParent)
alarm:SetFrameStrata("BACKGROUND")
alarm.red = _M.CreateTexture(alarm, nil, "BACKGROUND")
_M.SetTexture(alarm.red, "Interface\\FullScreenTextures\\LowHealth")
alarm.red:SetBlendMode("ADD")
alarm.red:SetAllPoints(alarm)
alarm:Hide()
alarm.wait = 0
_M.SetScript(alarm, "OnUpdate", function(self, elapsed)
	self.time = (self.time or 0) + elapsed
	self:SetAlpha(0.45 + 0.4 * math.sin(self.time * 5))
	self.wait = self.wait - elapsed
	if self.wait <= 0 then
		self.wait = 3
		if not db().lowHealthQuiet then PlaySound("RaidWarning") end
	end
	if self.test then
		self.test = self.test - elapsed
		if self.test <= 0 then
			self.test = nil
			U.LowHealth()
		end
	end
end)
function U.Threshold() return db().lowHealthAt or 35 end
function U.LowHealth()
	local most = UnitHealthMax("player") or 0
	local low = db().lowHealth and most > 0 and not UnitIsDeadOrGhost("player")
		and UnitHealth("player") / most * 100 <= U.Threshold()
	if low or alarm.test then
		if not alarm:IsShown() then
			alarm.time, alarm.wait = 0, 0
			alarm:Show()
		end
	else
		alarm:Hide()
	end
end
function U.TestLowHealth()
	alarm.test = 3
	U.LowHealth()
end
local health = CreateFrame("Frame")
for _, event in ipairs({ "UNIT_HEALTH", "UNIT_MAXHEALTH", "PLAYER_ENTERING_WORLD", "PLAYER_DEAD", "PLAYER_ALIVE", "PLAYER_UNGHOST" }) do
	_M.RegisterEvent(health, event)
end
_M.SetScript(health, "OnEvent", function(self, event, unit)
	if string.find(event, "^UNIT") and unit ~= "player" then return end
	U.LowHealth()
end)

for _, part in ipairs({ pvp, losses, skull, plates }) do
	local ok, message = pcall(part)
	if not ok then geterrorhandler()(message) end
end
X.Late(function()
	U.Badges()
	if db().partyBuffs then U.PartyBuffs() end
end)
end)
