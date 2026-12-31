ForeverUI_File(function() setfenv(1, ForeverUI_Env)
-- What DragonUI's settings have for the frames, the minimap, tooltips and small helpers beside their look

local ForeverUI = ForeverUI or {}
_G.ForeverUI = ForeverUI

local R, X, D, K, U, FX = ForeverUI.More, ForeverUI.Extras, ForeverUI.PanelTexts, ForeverUI.Kit, ForeverUI.UnitExtras, ForeverUI.Effects
local Get = R.Get
local F = {}
ForeverUI.MoreFrames = F

-- ------------------------------------------------------------------- Player

local function status()
	if not PlayerStatusTexture then return end
	local rest, fight = IsResting(), PlayerFrame.inCombat
	local away = rest and not Get("restGlow") or not rest and fight and not Get("combatFlash")
	for _, t in ipairs({ PlayerStatusTexture, PlayerRestGlow, PlayerAttackGlow, FX.light }) do R.Hide(t, away) end
end
hooksecurefunc("PlayerFrame_UpdateStatus", status)

local DRAGONS = { elite = "Interface\\TargetingFrame\\UI-TargetingFrame-Elite", rare = "Interface\\TargetingFrame\\UI-TargetingFrame-Rare",
	none = "Interface\\TargetingFrame\\UI-TargetingFrame" }
local dressed
local function dragon()
	local kind = Get("playerDragon")
	if kind == "none" and not dressed then return end
	dressed = kind ~= "none"
	_M.SetTexture(PlayerFrameTexture, DRAGONS[kind])
end

-- a druid's mana while in the shape of an animal
local mana
local function druid()
	local _, class = UnitClass("player")
	local power = _G["UnitPower"]
	if class ~= "DRUID" or not power then return end
	if not Get("druidMana") then
		if mana then mana:Hide() end
		return
	end
	if not mana then
		mana = CreateFrame("StatusBar", "ForeverUIDruidMana", PlayerFrame)
		mana:SetWidth(100)
		mana:SetHeight(9)
		mana:SetPoint("TOPLEFT", PlayerFrameManaBar, "BOTTOMLEFT", 8, -5)
		mana:SetStatusBarTexture(X.SKIN .. "fill")
		local back = _M.CreateTexture(mana, nil, "BACKGROUND")
		_M.SetTexture(back, "Interface\\Buttons\\WHITE8X8")
		back:SetVertexColor(0, 0, 0, 0.65)
		back:SetPoint("TOPLEFT", mana, "TOPLEFT", -1, 1)
		back:SetPoint("BOTTOMRIGHT", mana, "BOTTOMRIGHT", 1, -1)
		mana.text = _M.CreateFontString(mana, nil, "OVERLAY", "GameFontHighlightSmall")
		mana.text:SetFont(K.FONT, 9, "OUTLINE")
		mana.text:SetPoint("CENTER", mana, "CENTER", 0, 0)
	end
	local most = _G["UnitPowerMax"]("player", 0) or 0
	local on = UnitPowerType("player") ~= 0 and most > 0
	if on then
		local now, c = power("player", 0) or 0, _G["ManaBarColor"][0]
		mana:SetMinMaxValues(0, most)
		mana:SetValue(now)
		mana:SetStatusBarColor(c.r, c.g, c.b)
		mana.text:SetText(Get("druidManaText") and now .. " / " .. most or "")
	end
	X.Shown(mana, on)
end
X.Late(function()
	local _, class = UnitClass("player")
	if class == "DRUID" and _G["UnitPower"] then X.Every(0.3, druid) end
end)
R.Add("unitframes/player", D["More"], function(key)
	PlayerFrame_UpdateStatus()
	dragon()
	druid()
end, {
	{ "check", "restGlow", D["Show Rest Glow"], D["The golden glow around the frame in inns and cities."], true },
	{ "check", "combatFlash", D["Show Combat Flash"], D["The red glow around the frame in combat."], true },
	{ "choice", "playerDragon", D["Dragon Decoration"], nil, "none", { { "none", D["None"] }, { "elite", D["Elite"] }, { "rare", D["Rare"] } },
		usable = function() return ForeverUI.UnitLook.Style() ~= "plate" end },
})
R.Add("unitframes/player", D["Druid"], druid, {
	{ "check", "druidMana", D["Mana in Animal Forms"], D["A second bar with your mana while the first one shows rage or energy."], true },
	{ "check", "druidManaText", D["Always Show Mana Text"], nil, true, usable = function() return Get("druidMana") end },
}, function()
	local _, class = UnitClass("player")
	return class == "DRUID" and _G["UnitPower"] ~= nil
end)

-- ------------------------------------------------------------------- Target

local function classified()
	if Get("eliteDragons") or not UnitExists("target") then return end
	_M.SetTexture(TargetFrameTexture, DRAGONS.none)
end
hooksecurefunc("TargetFrame_CheckClassification", classified)
R.Add("unitframes/target", D["Target"], function()
	R.Hide(TargetFrameNameBackground, not Get("targetNameBack"))
	if UnitExists("target") then TargetFrame_CheckClassification() end
end, {
	{ "check", "targetNameBack", D["Show Name Background"], D["The colored ground behind the name."], true },
	{ "check", "eliteDragons", D["Elite Dragons"], D["Dragons around the portrait of elite and rare targets."], true },
})
R.Add("unitframes/target", D["Combo Points"], function()
	if not FX.combo then return end
	local under = Get("comboPlace") == "player"
	FX.combo:SetParent(under and PlayerFrame or TargetFrame)
	FX.combo:SetFrameLevel((under and PlayerFrame or TargetFrame):GetFrameLevel() + 6)
	FX.combo:ClearAllPoints()
	-- the middle of the portrait's ring; the arc looks away from the bars the two
	FX.combo:SetPoint("CENTER", under and PlayerFrame or TargetFrame, "TOPLEFT", (under and 74 or 158) * 100 / Get("comboScale"), -44 * 100 / Get("comboScale"))
	FX.combo:SetScale(Get("comboScale") / 100)
	FX.ComboSide(under)
end, {
	{ "choice", "comboPlace", D["Location"], nil, "target", { { "target", D["Target"] }, { "player", D["Player"] } } },
	{ "slider", "comboScale", D["Scale"], nil, 100, 60, 180, 5, "%" },
}, function() return FX.combo ~= nil end)

-- ------------------------------------------------------------------- The texts on the bars

local BARS = { "PlayerFrameHealthBar", "PlayerFrameManaBar", "TargetFrameHealthBar", "TargetFrameManaBar", "PetFrameHealthBar", "PetFrameManaBar" }
local texts = {}
for _, name in ipairs(BARS) do
	if _G[name] then texts[_G[name]] = name end
end
local function short(n)
	n = tonumber(n)
	return n >= 1000000 and string.format("%.1fm", n / 1000000) or n >= 10000 and string.format("%.1fk", n / 1000) or tostring(n)
end
local function plainText(bar)
	bar = bar or _G["this"]
	local fs = bar and texts[bar] and bar.TextString
	local text = fs and fs:GetText()
	if not text or text == "" then return end
	local old = text
	-- "Health 812 / 1003": the word goes
	if not Get("barWords") and bar.prefix and string.find(text, bar.prefix .. " ", 1, true) == 1 then text = string.sub(text, string.len(bar.prefix) + 2) end
	if Get("barShort") then text = string.gsub(text, "%d%d%d%d%d+", short) end
	if text ~= old then fs:SetText(text) end
end
hooksecurefunc("TextStatusBar_UpdateTextString", plainText)
local function barTexts()
	-- the client of Turtle has two of its own on the target's bar
	for _, name in ipairs({ "TargetHPText", "TargetHPPercText" }) do
		if _G[name] then _G[name]:SetFont(K.FONT, Get("barTextSize"), "OUTLINE") end
	end
	for bar, name in pairs(texts) do
		if bar.TextString then
			local size = Get("barTextSize") - (string.find(name, "Mana") and 1 or 0) - (string.find(name, "Pet") and 1 or 0)
			bar.TextString:SetFont(K.FONT, size, "OUTLINE")
			_G["TextStatusBar_UpdateTextString"](bar)
		end
	end
end
R.Add("unitframes/general", D["Health and Power"], barTexts, {
	{ "slider", "barTextSize", D["Text Size"], D["Of the numbers on the bars."], 11, 7, 18, 1 },
	{ "check", "barWords", D["Words Before the Numbers"], D["Health and Mana, Rage or Energy, as the client writes them."], false },
	{ "check", "barShort", D["Format Large Numbers"], D["12.4k instead of 12400."], false },
})

-- ------------------------------------------------------------------- All of them

local POWERS = { [0] = "powerMana", [1] = "powerRage", [2] = "powerFocus", [3] = "powerEnergy" }
local stock = {}
local function powers()
	for i, key in pairs(POWERS) do
		local c = _G["ManaBarColor"][i]
		if c then
			stock[i] = stock[i] or { c.r, c.g, c.b }
			local mine = R.Any(key) and Get(key) or stock[i]
			c.r, c.g, c.b = mine[1], mine[2], mine[3]
		end
	end
	for _, name in ipairs({ "PlayerFrame", "TargetFrame", "PetFrame", "PartyMemberFrame1", "PartyMemberFrame2", "PartyMemberFrame3", "PartyMemberFrame4" }) do
		local f = _G[name]
		if f and f.unit and f.manabar and UnitExists(f.unit) then UnitFrame_UpdateManaType(f) end
	end
end
local function pvpIcons()
	local away = not Get("pvpIcons")
	for _, icon in ipairs({ PlayerPVPIcon, TargetPVPIcon }) do R.Hide(icon, away) end
	for i = 1, 4 do R.Hide(_G["PartyMemberFrame" .. i .. "PVPIcon"], away) end
	for _, f in ipairs(U.badges) do f:SetAlpha(away and 0 or 1) end
end
R.Add("unitframes/general", D["Style"], pvpIcons, { { "check", "pvpIcons", D["Show PvP Icon"], nil, true } })
R.Add("unitframes/general", D["Power Colors"], function(key) if key or R.Any("powerMana", "powerRage", "powerFocus", "powerEnergy") then powers() end end, {
	{ "color", "powerMana", D["Mana"], nil, { 0, 0, 1 } },
	{ "color", "powerRage", D["Rage"], nil, { 1, 0, 0 } },
	{ "color", "powerFocus", D["Focus"], D["Of a hunter's pet."], { 1, 0.5, 0.25 } },
	{ "color", "powerEnergy", D["Energy"], nil, { 1, 1, 0 } },
})

-- ------------------------------------------------------------------- Party
-- Members without a place of their own follow the one before them

local places = {}
local function party(key)
	if not key and not R.Any("partyAcross", "partyGap", "partySpread") then return end
	local saved = (_G["ShaguTweaks_config"] or {}).MoveUnitframes or {}
	for i = 2, 4 do
		local f, last = _G["PartyMemberFrame" .. i], _G["PartyMemberFrame" .. (i - 1)]
		if not places[i] then places[i] = { _M.GetPoint(f, 1) } end
		if not saved["PartyMemberFrame" .. i] then
			f:ClearAllPoints()
			if Get("partyAcross") then
				f:SetPoint("TOPLEFT", last, "TOPLEFT", 128 + Get("partySpread"), 0)
			elseif R.Any("partyGap") then
				f:SetPoint("TOPLEFT", last, "BOTTOMLEFT", 0, -Get("partyGap"))
			else
				f:SetPoint(unpack(places[i]))
			end
		end
	end
end
R.Add("unitframes/party", D["Party"], party, {
	{ "check", "partyAcross", D["Side by Side"], D["Members in a row instead of a column. One you have moved stays where it is."], false },
	{ "slider", "partySpread", D["Horizontal Padding"], D["Space between party frames in horizontal mode."], 10, 0, 150, 1, usable = function() return Get("partyAcross") end },
	{ "slider", "partyGap", D["Vertical Padding"], D["Space between party frames in vertical mode."], 34, 0, 150, 1, usable = function() return not Get("partyAcross") end },
})

-- ------------------------------------------------------------------- Minimap

local alpha = 1
local function inside(f)
	return f:IsVisible() and MouseIsOver(f)
end
local fader
local function minimapFade()
	local on = Get("mapHover") or Get("mapCombat")
	if not on then
		if fader then
			fader:Hide()
			alpha = 1
			MinimapCluster:SetAlpha(1)
		end
		return
	end
	fader = fader or X.Every(0.05, function()
		local want = 1
		if Get("mapCombat") and UnitAffectingCombat("player") or Get("mapHover") and not inside(MinimapCluster) then want = Get("mapFadeTo") / 100 end
		if math.abs(alpha - want) < 0.01 then return end
		alpha = want > alpha and math.min(want, alpha + 0.15) or math.max(want, alpha - 0.08)
		MinimapCluster:SetAlpha(alpha)
	end)
	fader:Show()
end
local function fades() return Get("mapHover") or Get("mapCombat") end
R.Add("minimap", D["Visibility"], minimapFade, {
	{ "check", "mapHover", D["Show on Hover Only"], D["Fade the minimap until you hover over it."], false },
	{ "check", "mapCombat", D["Fade Out in Combat"], nil, false },
	{ "slider", "mapFadeTo", D["Opacity When Faded"], D["The map picture itself stays; its frame, buttons and texts fade."], 0, 0, 90, 5, "%", usable = fades },
})
local zone
R.Add("minimap", D["Minimap"], function(key)
	local size = Get("zoneSize")
	if MinimapZoneText and (key == "zoneSize" or R.Any("zoneSize")) then
		zone = zone or { MinimapZoneText:GetFont() }
		MinimapZoneText:SetFont(zone[1], size, zone[3])
	end
	R.Hide(MinimapZoneText, not Get("zoneText"))
end, {
	{ "check", "zoneText", D["Show Zone Name"], nil, true },
	{ "slider", "zoneSize", D["Zone Text Font Size"], nil, 12, 8, 18, 1, usable = function() return Get("zoneText") end },
})

-- ------------------------------------------------------------------- Tooltips

local border
local function look(unit)
	local r, g, b
	if Get("tipBorder") and unit and UnitIsPlayer(unit) then
		local _, class = UnitClass(unit)
		if class then r, g, b = X.ClassColor(class) end
	end
	if r then
		border = true
		GameTooltip:SetBackdropBorderColor(r, g, b, 1)
	elseif border then
		border = nil
		local c = _G["TOOLTIP_DEFAULT_COLOR"] or { r = 1, g = 1, b = 1 }
		GameTooltip:SetBackdropBorderColor(c.r, c.g, c.b, 1)
	end
	if r and Get("tipName") then
		local line = _G["GameTooltipTextLeft1"]
		if line then line:SetTextColor(r, g, b) end
	end
	R.Hide(_G["GameTooltipStatusBar"] and _M.GetStatusBarTexture(GameTooltipStatusBar), not Get("tipHealth"))
end
F.Look = look
local watcher = CreateFrame("Frame", nil, GameTooltip)
_M.SetScript(watcher, "OnUpdate", function(self, elapsed)
	self.left = (self.left or 0) - (elapsed or 0)
	if self.left > 0 then return end
	self.left = 0.1
	-- the client writes the name again when it renews the text
	if Get("tipBorder") or border then look(UnitExists("mouseover") and GameTooltipTextLeft1:GetText() and string.find(GameTooltipTextLeft1:GetText(), UnitName("mouseover") or "\1", 1, true) and "mouseover" or nil) end
end)
_M.SetScript(watcher, "OnShow", function(self) self.left = 0 end)
R.Add("enhancements", D["Tooltips"], function(key)
	GameTooltip:SetScale(Get("tipScale") / 100)
	if GameTooltipStatusBar then GameTooltipStatusBar:SetAlpha(Get("tipHealth") and 1 or 0) end
end, {
	{ "slider", "tipScale", D["Tooltip Scale"], nil, 100, 60, 160, 5, "%" },
	{ "check", "tipBorder", D["Class-Colored Border"], D["Color the tooltip border by class (players)."], true },
	{ "check", "tipName", D["Class-Colored Name"], D["Color the unit name text in the tooltip by class color (players only)."], true, usable = function() return Get("tipBorder") end },
	{ "check", "tipHealth", D["Health Bar"], D["The bar under the tooltip of a unit."], true },
})

-- ------------------------------------------------------------------- Low health, level-up, loot

R.Add("enhancements", D["Low HP Alert"], function()
	local c = Get("lowColor")
	U.alarm.red:SetVertexColor(c[1], c[2], c[3], Get("lowPower") / 100)
end, {
	{ "color", "lowColor", D["Flash Color"], nil, { 1, 1, 1 }, usable = function() return X.DB().lowHealth end },
	{ "slider", "lowPower", D["Flash Strength"], nil, 100, 20, 100, 5, "%", usable = function() return X.DB().lowHealth end },
})
R.Add("enhancements", D["Level-Up"], function() if FX.banner then FX.banner:SetScale(Get("bannerScale") / 100) end end, {
	{ "slider", "bannerScale", D["Banner Scale"], nil, 100, 60, 160, 5, "%", usable = function() return not X.DB().noLevelUp end },
})

local rolls = CreateFrame("Frame")
_M.RegisterEvent(rolls, "START_LOOT_ROLL")
_M.SetScript(rolls, "OnEvent", function(self, event, id)
	local way = Get("autoGreen")
	if way == "ask" or not id then return end
	local _, name, _, quality, bound = GetLootRollItemInfo(id)
	if name and quality == 2 and not bound then RollOnLoot(id, way == "greed" and 2 or 0) end
end)
R.Add("panels/loot", D["Loot Roll"], nil, {
	{ "choice", "autoGreen", D["Green Items"], D["What to do when the group rolls for one that does not bind when picked up."], "ask",
		{ { "ask", D["Ask Me"] }, { "greed", _G["GREED"] or "Greed" }, { "pass", _G["PASS"] or "Pass" } } },
})

-- ------------------------------------------------------------------- Character: levels and wear of what is worn

local SLOTS = { "Head", "Neck", "Shoulder", "Shirt", "Chest", "Waist", "Legs", "Feet", "Wrist", "Hands", "Finger0", "Finger1", "Trinket0", "Trinket1", "Back", "MainHand", "SecondaryHand", "Ranged", "Tabard" }
local levels, wear = _G["C_Item"] and _G["C_Item"].GetDetailedItemLevelInfo, _G["GetInventoryItemDurability"]
local marks = {}
local function worn()
	if not CharacterFrame:IsVisible() then return end
	for _, slot in ipairs(SLOTS) do
		local button = _G["Character" .. slot .. "Slot"]
		if button and (marks[button] or Get("slotLevel") or Get("slotWear")) then
			local m = marks[button]
			if not m then
				m = { level = _M.CreateFontString(button, nil, "OVERLAY", "GameFontHighlightSmall"), wear = _M.CreateFontString(button, nil, "OVERLAY", "GameFontHighlightSmall") }
				m.level:SetFont(K.FONT, 10, "OUTLINE")
				m.wear:SetFont(K.FONT, 9, "OUTLINE")
				m.level:SetPoint("TOP", button, "TOP", 0, -2)
				m.wear:SetPoint("BOTTOM", button, "BOTTOM", 0, 2)
				marks[button] = m
			end
			local link = GetInventoryItemLink("player", button:GetID())
			local text, now, most = "", nil, nil
			if link and levels and Get("slotLevel") and slot ~= "Shirt" and slot ~= "Tabard" then
				local level = levels(link)
				text = level and level > 0 and level or ""
			end
			m.level:SetText(text)
			if link and wear and Get("slotWear") then now, most = wear(button:GetID()) end
			if now and most and most > 0 and now < most then
				local part = now / most
				m.wear:SetText(math.floor(part * 100) .. "%")
				m.wear:SetTextColor(part > 0.5 and 2 - part * 2 or 1, part > 0.5 and 1 or part * 2, 0)
			else
				m.wear:SetText("")
			end
		end
	end
end
X.Late(function()
	local f = CreateFrame("Frame", nil, CharacterFrame)
	_M.SetScript(f, "OnShow", worn)
	_M.SetScript(f, "OnEvent", worn)
	_M.RegisterEvent(f, "UNIT_INVENTORY_CHANGED")
	_M.RegisterEvent(f, "UPDATE_INVENTORY_ALERTS")
end)
R.Add("panels/character", D["Character"], worn, {
	{ "check", "slotLevel", D["Item Level on Slots"], nil, false, usable = function() return levels ~= nil end },
	{ "check", "slotWear", D["Durability on Slots"], D["In percent, on what is damaged."], true, usable = function() return wear ~= nil end },
})

-- Under the statistics: the middle of the item levels, and what the smith would ask

local foot, asker
local function repairs()
	asker = asker or CreateFrame("GameTooltip", "ForeverUIRepairReader", nil, "GameTooltipTemplate")
	local sum = 0
	for _, slot in ipairs(SLOTS) do
		local button = _G["Character" .. slot .. "Slot"]
		if button then
			asker:SetOwner(WorldFrame, "ANCHOR_NONE")
			asker:ClearLines()
			local _, _, cost = _G["ForeverUIRepairReader"]:SetInventoryItem("player", button:GetID())
			sum = sum + (tonumber(cost) or 0)
		end
	end
	return sum
end
-- a weapon for both hands counts twice, as in later clients
local function average()
	local sum, count = 0, 0
	for _, slot in ipairs(SLOTS) do
		local button = _G["Character" .. slot .. "Slot"]
		if button and slot ~= "Shirt" and slot ~= "Tabard" and slot ~= "Ranged" then
			local link = GetInventoryItemLink("player", button:GetID())
			local level = link and levels(link) or 0
			if slot == "SecondaryHand" and not link then
				local main = GetInventoryItemLink("player", 16)
				local _, _, _, _, _, _, _, _, place = GetItemInfo(main or "")
				if main and place == "INVTYPE_2HWEAPON" then level = levels(main) or 0 end
			end
			sum, count = sum + level, count + 1
		end
	end
	return count > 0 and sum / count or 0
end
local function under()
	local pane, stats = _G["ForeverUICharacterRightPane"], _G["CharacterAttributesFrame"]
	if not pane or not stats then return end
	if not foot then
		foot = CreateFrame("Frame", "ForeverUICharacterFoot", stats)
		foot:SetFrameLevel(pane:GetFrameLevel() + 4)
		foot:SetHeight(48)
		foot:SetPoint("BOTTOMLEFT", pane, "BOTTOMLEFT", 14, 9)
		foot:SetPoint("BOTTOMRIGHT", pane, "BOTTOMRIGHT", -14, 9)
		foot.lines = {}
		for i = 1, 2 do
			-- a plate like those of the headings, with a picture
			local plate = CreateFrame("Frame", nil, foot)
			plate:SetHeight(23)
			plate:SetPoint("BOTTOMLEFT", foot, "BOTTOMLEFT", 0, (2 - i) * 25)
			plate:SetPoint("BOTTOMRIGHT", foot, "BOTTOMRIGHT", 0, (2 - i) * 25)
			ForeverUI.CreateNineSlice(plate, "common-button-list-collapseexpand", 11, { 0, 0, 0, 0 }, "BACKGROUND")
			local icon = _M.CreateTexture(plate, nil, "ARTWORK")
			icon:SetWidth(15)
			icon:SetHeight(15)
			icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
			icon:SetPoint("LEFT", plate, "LEFT", 7, 0)
			local l = { _M.CreateFontString(plate, nil, "OVERLAY", "GameFontNormalSmall"), _M.CreateFontString(plate, nil, "OVERLAY", "GameFontHighlightSmall"), plate, icon }
			l[1]:SetPoint("LEFT", icon, "RIGHT", 6, 0)
			l[2]:SetPoint("RIGHT", plate, "RIGHT", -9, 0)
			foot.lines[i] = l
		end
		_M.SetScript(foot, "OnShow", under)
	end
	local list = {}
	local middle = Get("averageLevel") and levels and average() or 0
	if middle > 0 then list[_len(list) + 1] = { D["Item Level"], string.format("%.1f", middle), "INV_Chest_Plate06" } end
	if Get("repairCost") then
		local cost = repairs()
		list[_len(list) + 1] = { D["Repair Cost"], cost > 0 and X.Money(cost) or "0", "Trade_BlackSmithing" }
	end
	for i = 1, 2 do
		-- one alone stands on the lower line
		local l, now = foot.lines[i], list[i - (2 - _len(list))]
		X.Shown(l[3], now)
		if now then _M.SetTexture(l[4], "Interface\\Icons\\" .. now[3]) end
		l[1]:SetText(now and now[1] or "")
		l[2]:SetText(now and now[2] or "")
	end
end
X.Late(function()
	local f = CreateFrame("Frame", nil, CharacterFrame)
	local function now()
		if CharacterFrame:IsVisible() then under() end
	end
	_M.SetScript(f, "OnShow", now)
	_M.SetScript(f, "OnEvent", now)
	_M.RegisterEvent(f, "UNIT_INVENTORY_CHANGED")
	_M.RegisterEvent(f, "UPDATE_INVENTORY_ALERTS")
	_M.RegisterEvent(f, "PLAYER_MONEY")
end)
R.Add("panels/character", D["Character"], function(key) if key then under() end end, {
	{ "check", "averageLevel", D["Average Item Level"], D["Under the statistics."], true, usable = function() return levels ~= nil end },
	{ "check", "repairCost", D["Repair Cost"], D["Under the statistics: what a merchant asks for all you wear."], true },
})
end)
