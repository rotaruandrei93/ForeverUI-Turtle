ForeverUI_File(function() setfenv(1, ForeverUI_Env)
-- Rows of buffs and debuffs: at the party's frames, the focus and the target of the target. How many,
-- how large, and only those of use to you. After DragonUI's party, focus and target of target modules.

local ForeverUI = ForeverUI or {}
_G.ForeverUI = ForeverUI

local R, X, K, D = ForeverUI.More, ForeverUI.Extras, ForeverUI.Kit, ForeverUI.PanelTexts
local A = { rows = {} }
ForeverUI.AuraRows = A

-- the client's own: texture, count, kind. An extension may answer like later clients, the name first.
local function read(unit, i, harmful, mine)
	local a, b, c, d, e = _G[harmful and "UnitDebuff" or "UnitBuff"](unit, i, mine and 1 or nil)
	if a and not string.find(a, "\\", 1, true) then return c, d, e end
	return a, b, c
end

local function icon(row, n)
	local b = CreateFrame("Button", nil, row)
	b.icon = _M.CreateTexture(b, nil, "ARTWORK")
	b.icon:SetAllPoints(b)
	b.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	b.rim = _M.CreateTexture(b, nil, "BACKGROUND")
	_M.SetTexture(b.rim, "Interface\\Buttons\\WHITE8X8")
	b.rim:SetPoint("TOPLEFT", b, "TOPLEFT", -1, 1)
	b.rim:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", 1, -1)
	b.count = _M.CreateFontString(b, nil, "OVERLAY")
	b.count:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", 2, -2)
	_M.SetScript(b, "OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_BOTTOMRIGHT")
		-- the index counts within what the filter leaves
		local tip = _G["GameTooltip"]
		tip[row.harmful and "SetUnitDebuff" or "SetUnitBuff"](tip, row.unit, self.index, row.mine and 1 or nil)
	end)
	_M.SetScript(b, "OnLeave", function() GameTooltip:Hide() end)
	row[n] = b
	return b
end

-- o: shown, most, size, across (in one line), harmful, mine
function A.Fill(row, o)
	row.harmful, row.mine = o.harmful, o.mine
	local seen = 0
	if o.shown and UnitExists(row.unit) then
		for i = 1, o.most do
			local texture, count, kind = read(row.unit, i, o.harmful, o.mine)
			if not texture then break end
			seen = i
			local b = row[i] or icon(row, i)
			b.index = i
			_M.SetTexture(b.icon, texture)
			if b.size ~= o.size then
				b.size = o.size
				b:SetWidth(o.size)
				b:SetHeight(o.size)
				b.count:SetFont(K.FONT, math.max(7, math.floor(o.size * 0.6)), "OUTLINE")
			end
			local line = math.floor((i - 1) / o.across)
			b:ClearAllPoints()
			b:SetPoint("TOPLEFT", row, "TOPLEFT", (i - 1 - line * o.across) * (o.size + 3), -line * (o.size + 3))
			b.count:SetText((count or 0) > 1 and count or "")
			local c = o.harmful and DebuffTypeColor and (DebuffTypeColor[kind or "none"] or DebuffTypeColor["none"])
			if c then b.rim:SetVertexColor(c.r, c.g, c.b) else b.rim:SetVertexColor(0, 0, 0) end
			ForeverUI.ThemeWindows.Aura(b, b.icon, c and c.r, c and c.g, c and c.b)
			b:Show()
		end
	end
	for i = seen + 1, _len(row) do row[i]:Hide() end
	row.lines = seen > 0 and math.floor((seen - 1) / o.across) + 1 or 0
	row.high = row.lines * (o.size + 3)
	return row
end

local function make(key, frame, unit)
	local row = A.rows[key]
	if not row then
		row = CreateFrame("Frame", nil, frame)
		row:SetWidth(1)
		row:SetHeight(1)
		row.unit = unit
		A.rows[key] = row
	end
	return row
end

-- ------------------------------------------------------------------- Party

local function party()
	local on = X.DB().partyBuffs
	for i = 1, 4 do
		if on or A.rows["party" .. i] then
			local row = make("party" .. i, _G["PartyMemberFrame" .. i], "party" .. i)
			row:ClearAllPoints()
			-- in the place of the debuffs while there are none
			local debuff = _G["PartyMemberFrame" .. i .. "Debuff1"]
			row:SetPoint("TOPLEFT", debuff, debuff:IsShown() and "BOTTOMLEFT" or "TOPLEFT", 0, debuff:IsShown() and -2 or 0)
			A.Fill(row, { shown = on, most = R.Get("partyBuffCount"), size = R.Get("partyBuffSize"), across = 10, mine = R.Get("partyBuffMine") })
		end
	end
end
ForeverUI.UnitExtras.PartyBuffs = party

-- ------------------------------------------------------------------- Focus

local function focus()
	local f = _G["ShaguTweaksFocusFrame"]
	if not f then return end
	local buffs, debuffs = make("focusBuffs", f, "focus"), make("focusDebuffs", f, "focus")
	local size = R.Get("focusAuraSize")
	buffs:ClearAllPoints()
	buffs:SetPoint("TOPLEFT", f, "TOPLEFT", 8, -70)
	A.Fill(buffs, { shown = R.Get("focusBuffs"), most = 16, size = size, across = math.max(1, math.floor(122 / (size + 3))) })
	debuffs:ClearAllPoints()
	debuffs:SetPoint("TOPLEFT", buffs, "TOPLEFT", 0, -(buffs.high + (buffs.high > 0 and 2 or 0)))
	A.Fill(debuffs, { shown = R.Get("focusDebuffs"), most = 16, size = size, across = math.max(1, math.floor(122 / (size + 3))), harmful = true,
		mine = R.Get("focusDebuffMine") })
end

-- ------------------------------------------------------------------- The target's target
-- (the client itself has four debuffs at its side)

local function tot()
	local f = _G["TargetofTargetFrame"]
	if not f or not f:IsShown() or not R.Get("totBuffs") and not A.rows.tot then return end
	local row = make("tot", f, "targettarget")
	row:ClearAllPoints()
	row:SetPoint("TOPLEFT", f, "BOTTOMLEFT", 6, 0)
	A.Fill(row, { shown = R.Get("totBuffs"), most = R.Get("totBuffCount"), size = R.Get("totBuffSize"), across = 8 })
end

function A.Update()
	party()
	focus()
	tot()
end

local watcher = CreateFrame("Frame")
for _, event in ipairs({ "UNIT_AURA", "PARTY_MEMBERS_CHANGED", "PLAYER_ENTERING_WORLD", "PLAYER_FOCUS_CHANGED", "PLAYER_TARGET_CHANGED" }) do
	pcall(watcher.RegisterEvent, watcher, event)
end
_M.SetScript(watcher, "OnEvent", function(self, event, unit)
	if event == "UNIT_AURA" then
		if string.find(unit or "", "^party%d$") then party() end
		return
	end
	A.Update()
end)
-- neither the focus nor the target's target has events of its own here
X.Every(0.5, function()
	local f = _G["ShaguTweaksFocusFrame"]
	if f and f:IsVisible() then focus() end
	if X.DB().partyBuffs and GetNumPartyMembers() > 0 then party() end
	tot()
end)

local on = function() return X.DB().partyBuffs and true or false end
R.Add("unitframes/party", D["Auras"], party, {
	{ "slider", "partyBuffCount", D["Number of Buffs"], nil, 8, 1, 16, 1, usable = on },
	{ "slider", "partyBuffSize", D["Icon Size"], nil, 13, 8, 24, 1, usable = on },
	{ "check", "partyBuffMine", D["Only Buffs I Can Cast"], nil, false, usable = on },
})
local has = function() return _G["ShaguTweaksFocusFrame"] and true or false end
R.Add("unitframes/focus", D["Auras"], focus, {
	{ "check", "focusBuffs", D["Show Buffs"], nil, true, usable = has },
	{ "check", "focusDebuffs", D["Show Debuffs"], nil, true, usable = has },
	{ "check", "focusDebuffMine", D["Only Debuffs I Can Remove"], nil, false, usable = has },
	{ "slider", "focusAuraSize", D["Icon Size"], nil, 17, 10, 28, 1, usable = has },
})
R.Add("unitframes/tot", D["Auras"], tot, {
	{ "check", "totBuffs", D["Show Buffs"], nil, false },
	{ "slider", "totBuffCount", D["Number of Buffs"], nil, 5, 1, 16, 1, usable = function() return R.Get("totBuffs") end },
	{ "slider", "totBuffSize", D["Icon Size"], nil, 13, 8, 24, 1, usable = function() return R.Get("totBuffs") end },
})
end)
