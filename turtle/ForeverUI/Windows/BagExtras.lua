ForeverUI_File(function() setfenv(1, ForeverUI_Env)
-- More from the bags: what the character cannot use is red, full bags point out what is worth least,
-- and tooltips tell which of one's characters have an item, the purse how much gold each has.
-- After DragonUI's bags_usability.lua, bags_triage.lua, itemownership.lua and altmoney.lua.

local ForeverUI = ForeverUI or {}
_G.ForeverUI = ForeverUI

local G = {}
ForeverUI.BagExtras = G

local X, T = ForeverUI.Extras, ForeverUI.OptionsTexts
local SKIN, db = X.SKIN, X.DB
local BANK = { -1, 5, 6, 7, 8, 9, 10 }

-- fn(button, bag, slot) for each slot of the open bags
local function each(fn)
	for i = 1, NUM_CONTAINER_FRAMES or 12 do
		local frame = _G["ContainerFrame" .. i]
		if frame and frame:IsShown() then
			for j = 1, frame.size or 0 do
				local button = _G["ContainerFrame" .. i .. "Item" .. j]
				if button then fn(button, frame:GetID(), button:GetID()) end
			end
		end
	end
end

-- ------------------------------------------------------------------- Not for this character
-- The client writes in red what is missing: class, level, skill

local scan = CreateFrame("GameTooltip", "ForeverUIScanTooltip", nil, "GameTooltipTemplate")
scan:SetOwner(WorldFrame, "ANCHOR_NONE")
local known = {}               -- id -> true when it cannot be used

local function red(fs)
	if not fs or not fs:IsShown() or not fs:GetText() then return false end
	local r, g, b = fs:GetTextColor()
	return r and r > 0.9 and g < 0.2 and b < 0.2
end

function G.Useless(id)
	if known[id] ~= nil then return known[id] end
	-- not yet known to the client: asked again next time
	if not GetItemInfo(id) then return false end
	scan:SetOwner(WorldFrame, "ANCHOR_NONE")
	scan:ClearLines()
	scan:SetHyperlink("item:" .. id .. ":0:0:0")
	local bad = false
	for i = 2, scan:NumLines() do
		if red(_G["ForeverUIScanTooltipTextLeft" .. i]) or red(_G["ForeverUIScanTooltipTextRight" .. i]) then bad = true end
	end
	known[id] = bad
	return bad
end

local function tint(button, bag, slot)
	local icon = _G[button:GetName() .. "IconTexture"]
	if not icon then return end
	local id = not db().noUnusable and X.ItemID(GetContainerItemLink(bag, slot))
	if id and G.Useless(id) then
		icon:SetVertexColor(1, 0.25, 0.22)
		button.foreverRed = true
	elseif button.foreverRed then
		button.foreverRed = nil
		icon:SetVertexColor(1, 1, 1)
	end
end

-- ------------------------------------------------------------------- What to throw away first

local NEARLY, SHOWN = 4, 3
local HEARTHSTONE = 6948
-- cheap at a merchant, but needed every day
local TOOLS = {}
for _, id in ipairs({ 2901, 5956, 7005, 4471, 5060, 6218, 6339, 11130, 11145, 16207, 6219, 10498, 9149, 6256, 6365, 6367, 12225, 19022, 19970 }) do
	TOOLS[id] = true
end
local KEEP = { consumable = true, projectile = true, goods = true, reagent = true, recipe = true, container = true, quiver = true }

local cheap = {}               -- "bag:slot" -> place in the list
G.cheap = cheap
local least

function G.Worth(id)
	if not id or id == HEARTHSTONE or TOOLS[id] then return nil end
	-- (the kind comes sixth: Compat.lua answers like later clients)
	local name, _, quality, _, _, kind = GetItemInfo(id)
	if not name or (quality or 0) > 1 or KEEP[X.Kind(kind) or ""] then return nil end
	local price = X.Price(id)
	return price and price > 0 and price or nil
end

function G.Triage()
	for key in pairs(cheap) do cheap[key] = nil end
	least = nil
	if not db().triage then return end
	local free, list = 0, {}
	for bag = 0, 4 do
		for slot = 1, GetContainerNumSlots(bag) or 0 do
			local id = X.ItemID(GetContainerItemLink(bag, slot))
			if not id then
				free = free + 1
			else
				local worth = G.Worth(id)
				local _, count = GetContainerItemInfo(bag, slot)
				if worth then list[_len(list) + 1] = { value = worth * math.max(1, count or 1), key = bag .. ":" .. slot } end
			end
		end
	end
	if free > NEARLY then return end
	table.sort(list, function(a, b)
		if a.value ~= b.value then return a.value < b.value end
		return a.key < b.key
	end)
	for i = 1, math.min(SHOWN, _len(list)) do cheap[list[i].key] = i end
	least = free == 0 and list[1] and list[1].value or nil
end

local function coin(button, text)
	local m = button.foreverCoin
	if not text then
		if m then m:Hide() end
		return
	end
	if not m then
		m = CreateFrame("Frame", nil, button)
		m:SetFrameLevel(button:GetFrameLevel() + 4)
		m:SetWidth(15)
		m:SetHeight(15)
		m:SetPoint("TOPLEFT", button, "TOPLEFT", 1, -1)
		local t = _M.CreateTexture(m, nil, "ARTWORK")
		_M.SetTexture(t, "Interface\\MoneyFrame\\UI-GoldIcon")
		t:SetAllPoints(m)
		m.text = _M.CreateFontString(m, nil, "OVERLAY", "NumberFontNormalSmall")
		m.text:SetPoint("CENTER", m, "CENTER", 0, 0)
		button.foreverCoin = m
	end
	m.text:SetText(text)
	m:Show()
end

-- loot worth more than the cheapest in full bags
local function lootMarks()
	for i = 1, LOOTFRAME_NUMBUTTONS or 4 do
		local button = _G["LootButton" .. i]
		if button then
			local id = least and button:IsShown() and button.slot and X.ItemID(GetLootSlotLink(button.slot))
			local price = id and X.Price(id)
			local _, _, count = nil, nil, nil
			if price then _, _, count = GetLootSlotInfo(button.slot) end
			coin(button, price and price * math.max(1, count or 1) > least and "+" or nil)
		end
	end
end

local function paint(button, bag, slot)
	tint(button, bag, slot)
	local place = cheap[bag .. ":" .. slot]
	coin(button, place and tostring(place) or nil)
	if ForeverUI.SortLocks then ForeverUI.SortLocks.Mark(button, bag, slot) end
end
function G.Paint()
	G.Triage()
	each(paint)
	lootMarks()
end

-- ------------------------------------------------------------------- Who has what

local function mine()
	local all = db()
	all.characters = all.characters or {}
	local realm = GetRealmName() or ""
	all.characters[realm] = all.characters[realm] or {}
	local name = UnitName("player")
	if not name then return nil, all.characters[realm] end
	local me = all.characters[realm][name]
	if not me then
		me = { bags = {}, bank = {}, worn = {} }
		all.characters[realm][name] = me
	end
	return me, all.characters[realm], name
end
G.Mine = mine

local function count(bags, into)
	for _, bag in ipairs(bags) do
		for slot = 1, GetContainerNumSlots(bag) or 0 do
			local id = X.ItemID(GetContainerItemLink(bag, slot))
			if id then
				local _, n = GetContainerItemInfo(bag, slot)
				into[id] = (into[id] or 0) + math.max(1, math.abs(n or 1))
			end
		end
	end
	return into
end

local atBank = false
function G.Note()
	local me = mine()
	if not me then return end
	local _, class = UnitClass("player")
	me.class, me.money = class, GetMoney()
	me.bags = count({ 0, 1, 2, 3, 4 }, {})
	me.worn = {}
	for slot = 1, 19 do
		local id = X.ItemID(GetInventoryItemLink("player", slot))
		if id then me.worn[id] = (me.worn[id] or 0) + 1 end
	end
	if atBank then me.bank = count(BANK, {}) end
end

local function hex(class)
	local r, g, b = X.ClassColor(class)
	return string.format("|cff%02x%02x%02x", r * 255, g * 255, b * 255)
end

-- lines of { name, text } for an item; nothing when only the bags in front of one hold it
function G.Owners(id)
	local _, realm, own = mine()
	local lines, elsewhere = {}, false
	for name, c in pairs(realm) do
		local bags, bank, worn = (c.bags or {})[id], (c.bank or {})[id], (c.worn or {})[id]
		if bags or bank or worn then
			local parts = {}
			if bags then parts[_len(parts) + 1] = string.format(T.inBags, bags) end
			if bank then parts[_len(parts) + 1] = string.format(T.inBank, bank) end
			if worn then parts[_len(parts) + 1] = string.format(T.isWorn, worn) end
			if name ~= own or bank then elsewhere = true end
			lines[_len(lines) + 1] = { name = name, class = c.class, text = table.concat(parts, ", ") }
		end
	end
	table.sort(lines, function(a, b) return a.name < b.name end)
	return elsewhere and lines or {}
end

local function tell(tooltip, link)
	if db().noOwners then return end
	local id = X.ItemID(link)
	if not id or id == HEARTHSTONE then return end
	local lines = G.Owners(id)
	for _, l in ipairs(lines) do tooltip:AddDoubleLine(hex(l.class) .. l.name .. "|r", l.text, 1, 1, 1, 0.8, 0.8, 0.8) end
	if _len(lines) > 0 then tooltip:Show() end
end

-- how the client fills a tooltip with an item -> its link
local LINKS = {
	SetBagItem = function(bag, slot) return GetContainerItemLink(bag, slot) end,
	SetInventoryItem = function(unit, slot) return GetInventoryItemLink(unit, slot) end,
	SetLootItem = function(slot) return GetLootSlotLink(slot) end,
	SetMerchantItem = function(i) return GetMerchantItemLink(i) end,
	SetAuctionItem = function(kind, i) return GetAuctionItemLink(kind, i) end,
	SetQuestItem = function(kind, i) return GetQuestItemLink(kind, i) end,
	SetQuestLogItem = function(kind, i) return GetQuestLogItemLink(kind, i) end,
	SetTradeSkillItem = function(skill, reagent)
		if reagent then return GetTradeSkillReagentItemLink(skill, reagent) end
		return GetTradeSkillItemLink(skill)
	end,
	SetCraftItem = function(skill, reagent) return reagent and GetCraftReagentItemLink(skill, reagent) end,
	SetHyperlink = function(link) return link end,
}
for method, link in pairs(LINKS) do local link = link; local link = link
	for _, tooltip in ipairs({ GameTooltip, method == "SetHyperlink" and ItemRefTooltip or nil }) do
		if tooltip[method] then
			hooksecurefunc(tooltip, method, function(self, a, b)
				local ok, found = pcall(link, a, b)
				if ok and found then tell(self, found) end
			end)
		end
	end
end

-- the purse of the backpack
local function purse()
	local frame = _G["ContainerFrame1MoneyFrame"]
	if not frame then return end
	local over = CreateFrame("Frame", nil, frame)
	over:SetAllPoints(frame)
	over:SetFrameLevel(frame:GetFrameLevel())
	local function show()
		if db().noOwners then return end
		G.Note()
		local _, realm = mine()
		local list, sum = {}, 0
		for name, c in pairs(realm) do
			if c.money then
				list[_len(list) + 1] = { name, c }
				sum = sum + c.money
			end
		end
		if _len(list) < 2 then return end
		table.sort(list, function(a, b) return a[2].money > b[2].money end)
		GameTooltip:SetOwner(frame, "ANCHOR_TOPRIGHT")
		GameTooltip:SetText(T.gold, 1, 0.82, 0)
		for _, e in ipairs(list) do GameTooltip:AddDoubleLine(hex(e[2].class) .. e[1] .. "|r", X.Money(e[2].money), 1, 1, 1, 1, 1, 1) end
		GameTooltip:AddDoubleLine(T.total, X.Money(sum), 1, 0.82, 0, 1, 1, 1)
		GameTooltip:Show()
	end
	local function hide() GameTooltip:Hide() end
	over:EnableMouse(true)
	_M.SetScript(over, "OnEnter", show)
	_M.SetScript(over, "OnLeave", hide)
	-- the coins are buttons (to pick money up) and lie on top
	for _, kind in ipairs({ "Gold", "Silver", "Copper" }) do
		local button = _G["ContainerFrame1MoneyFrame" .. kind .. "Button"]
		if button then
			_M.HookScript(button, "OnEnter", show)
			_M.HookScript(button, "OnLeave", hide)
		end
	end
end
purse()

-- ------------------------------------------------------------------- When

local later = CreateFrame("Frame")
later:Hide()
_M.SetScript(later, "OnUpdate", function(self, elapsed)
	self.wait = self.wait - elapsed
	if self.wait > 0 then return end
	self:Hide()
	G.Note()
	G.Paint()
end)
local function soon(seconds)
	later.wait = seconds
	later:Show()
end

local watcher = CreateFrame("Frame")
for _, event in ipairs({ "PLAYER_ENTERING_WORLD", "BAG_UPDATE", "UNIT_INVENTORY_CHANGED", "PLAYER_MONEY", "BANKFRAME_OPENED",
	"BANKFRAME_CLOSED", "PLAYERBANKSLOTS_CHANGED", "PLAYER_LEVEL_UP", "SKILL_LINES_CHANGED", "LOOT_OPENED", "LOOT_SLOT_CLEARED" }) do
	_M.RegisterEvent(watcher, event)
end
_M.SetScript(watcher, "OnEvent", function(self, event, unit)
	if event == "UNIT_INVENTORY_CHANGED" and unit ~= "player" then return end
	if event == "PLAYER_LEVEL_UP" or event == "SKILL_LINES_CHANGED" then known = {} end
	if event == "BANKFRAME_OPENED" then atBank = true end
	if event == "BANKFRAME_CLOSED" then
		atBank = false
		return
	end
	if string.find(event, "^LOOT") then
		G.Triage()
		lootMarks()
		return
	end
	soon(event == "PLAYER_ENTERING_WORLD" and 2 or 0.3)
end)
hooksecurefunc("ContainerFrame_Update", function(frame)
	local name = frame and frame:GetName()
	for i = 1, name and frame.size or 0 do
		local button = _G[name .. "Item" .. i]
		if button then paint(button, frame:GetID(), button:GetID()) end
	end
end)
hooksecurefunc("LootFrame_Update", lootMarks)
end)
