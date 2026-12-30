ForeverUI_File(function() setfenv(1, ForeverUI_Env)
-- The arrow at the beginning of your buffs, beside the minimap: a click puts them away, another brings
-- them back. Debuffs always stay.
local X, R, D = ForeverUI.Extras, ForeverUI.More, ForeverUI.PanelTexts

local ENTRY = ForeverUI.AtlasEntry("bag-arrow")

-- the module Player Auras has icons of its own
local function own()
	local m = _G["ShaguTweaks"] and _G["ShaguTweaks"].PlayerAuras
	return m and m.active and m.helpful and m.helpful[1].frame and m or nil
end
local function away() return R.Get("buffArrow") and R.Get("buffsAway") or false end

local b = CreateFrame("Button", "ForeverUIBuffArrow", UIParent)
b:SetFrameStrata("LOW")
b:SetWidth(18)
b:SetHeight(28)
b:Hide()
local art, light = _M.CreateTexture(b, nil, "ARTWORK"), _M.CreateTexture(b, nil, "HIGHLIGHT")
for _, t in ipairs({ art, light }) do
	_M.SetTexture(t, ENTRY[1])
	t.foreverKeep = true
	t:SetWidth(11)
	t:SetHeight(17)
	t:SetPoint("CENTER", b, "CENTER", 0, 0)
end
light:SetBlendMode("ADD")
light:SetAlpha(0.5)

local function any(m)
	if m then return m.helpful[1].count > 0 or m.helpful[2].count > 0 or (m.helpful[3].count or 0) > 0 end
	local main, _, _, off = GetWeaponEnchantInfo()
	return (GetPlayerBuff(0, "HELPFUL") or -1) >= 0 or main or off
end

-- Beside the first icon, whether it shows or not: the arrow does not wander when it is clicked
local function place()
	local m = own()
	if not R.Get("buffArrow") or not any(m) or not m and not BuffFrame:IsShown() then
		b:Hide()
		return
	end
	local at, toRight = BuffButton0, false
	if m then
		at, toRight = m.helpful[1].frame, m.settings.growRight and true or false
	else
		local main, _, _, off = GetWeaponEnchantInfo()
		if (main or off) and TempEnchant1 and not ForeverUI_IsMoved("TempEnchant1") and not ForeverUI_IsMoved("BuffButton0") then at = TempEnchant1 end
	end
	if b.at ~= at or b.toRight ~= toRight then
		b.at, b.toRight = at, toRight
		b:ClearAllPoints()
		if toRight then b:SetPoint("RIGHT", at, "LEFT", -3, 0) else b:SetPoint("LEFT", at, "RIGHT", 3, 0) end
	end
	-- it points where the icons go
	local left = away() ~= toRight
	if b.left ~= left then
		b.left = left
		for _, t in ipairs({ art, light }) do
			t:SetTexCoord(left and ENTRY[2] or ENTRY[3], left and ENTRY[3] or ENTRY[2], ENTRY[4], ENTRY[5])
		end
	end
	b:Show()
end

-- Weapon enchants stay in their place unseen: the client hangs the rows under them
local bare = false
local function strip()
	local gone = away() and not own()
	if not gone and not bare then return end
	bare = gone
	for i = 1, 2 do
		local f = _G["TempEnchant" .. i]
		if f then
			f:SetAlpha(gone and 0 or 1)
			f:EnableMouse(not gone)
		end
	end
end
hooksecurefunc("BuffFrame_Enchant_OnUpdate", strip)
hooksecurefunc("BuffButton_Update", function()
	local f = _G["this"]
	if away() and f and f.buffFilter and string.find(f.buffFilter, "HELPFUL") then f:Hide() end
end)

local function apply()
	local m = own()
	if m then
		for _, group in ipairs(m.helpful) do
			if group.frame then
				if away() then group.frame:Hide() else group.frame:Show() end
			end
		end
	else
		-- the client's icons look for themselves whether there is a buff for them
		local before = _G["this"]
		for i = 0, 31 do
			local f = _G["BuffButton" .. i]
			if f and f.buffFilter and string.find(f.buffFilter, "HELPFUL") then
				_G["this"] = f
				BuffButton_Update()
			end
		end
		_G["this"] = before
		strip()
	end
	place()
end

_M.SetScript(b, "OnClick", function()
	R.Set("buffsAway", not R.Get("buffsAway"))
	PlaySound("igMainMenuOptionCheckBoxOn")
	apply()
	if GameTooltip:IsOwned(b) then _M.GetScript(b, "OnEnter")(b) end
end)
_M.SetScript(b, "OnEnter", function(self)
	GameTooltip:SetOwner(self, "ANCHOR_BOTTOMLEFT")
	GameTooltip:SetText(away() and D["Show Buffs"] or D["Hide Buffs"])
	GameTooltip:Show()
end)
_M.SetScript(b, "OnLeave", function() GameTooltip:Hide() end)

R.defaults.buffsAway = false
R.Add("auras/player", D["Player"], apply, {
	{ "check", "buffArrow", D["Arrow to Hide Buffs"], D["At the beginning of your buffs: a click puts them away, another brings them back. Debuffs always stay."], true },
})
X.Every(0.2, place)
end)
