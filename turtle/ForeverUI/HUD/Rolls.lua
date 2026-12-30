ForeverUI_File(function() setfenv(1, ForeverUI_Env)
-- Who chose what when the group rolls for loot, listed until the winner is known. The game reports
-- the others only as lines in the chat, so these are read by the client's own formats, in any
-- language. After DragonUI's lootroll_votes.lua.

local ForeverUI = ForeverUI or {}
_G.ForeverUI = ForeverUI

local R, X, K, D = ForeverUI.More, ForeverUI.Extras, ForeverUI.Kit, ForeverUI.PanelTexts
local V = { rolls = {} }
ForeverUI.Rolls = V

local WIDTH, ROW, MOST = 250, 44, 6
local STAY, FORGET = 15, 180           -- seconds a decided roll stays, and one that never was
local KINDS = { "need", "greed", "pass" }
local NAME = { need = _G["NEED"] or "Need", greed = _G["GREED"] or "Greed", pass = _G["PASS"] or "Pass" }
local ICON = { need = "Interface\\Buttons\\UI-GroupLoot-Dice-Up", greed = "Interface\\Buttons\\UI-GroupLoot-Coin-Up", pass = "Interface\\Buttons\\UI-GroupLoot-Pass-Up" }

-- ------------------------------------------------------------------- The lines

-- a format of the client as a pattern, and which of its arguments each capture is
local function reader(name)
	local text = _G[name]
	if type(text) ~= "string" then return end
	local order = {}
	text = string.gsub(text, "%%(%d*)%$?([sd])", function(i, kind)
		order[_len(order) + 1] = tonumber(i) or _len(order) + 1
		return kind == "d" and "\001" or "\002"
	end)
	text = string.gsub(text, "([%^%$%(%)%%%.%[%]%*%+%-%?])", "%%%1")
	text = string.gsub(string.gsub(text, "\001", "(%%-?%%d+)"), "\002", "(.-)")
	return { pattern = "^" .. text .. "$", order = order }
end

-- { format, what, argument with the name, with the item's id, with the number rolled }
-- one's own lines before the others', which could match them too
local LINES = {
	{ "LOOT_ROLL_YOU_WON_NO_SPAM_NEED", "won", nil, 3, 1 }, { "LOOT_ROLL_YOU_WON_NO_SPAM_GREED", "won", nil, 3, 1 },
	{ "LOOT_ROLL_WON_NO_SPAM_NEED", "won", 1, 4, 2 }, { "LOOT_ROLL_WON_NO_SPAM_GREED", "won", 1, 4, 2 },
	{ "LOOT_ROLL_ALL_PASSED", "none", nil, 2 },
	{ "LOOT_ROLL_NEED_SELF", "need", nil, 2 }, { "LOOT_ROLL_GREED_SELF", "greed", nil, 2 }, { "LOOT_ROLL_PASSED_SELF", "pass", nil, 2 },
	{ "LOOT_ROLL_ROLLED_NEED_SELF", "number", nil, 3, 1 }, { "LOOT_ROLL_ROLLED_GREED_SELF", "number", nil, 3, 1 },
	{ "LOOT_ROLL_NEED", "need", 1, 3 }, { "LOOT_ROLL_GREED", "greed", 1, 3 }, { "LOOT_ROLL_PASSED", "pass", 1, 3 },
	{ "LOOT_ROLL_ROLLED_NEED", "number", 9, 3, 1 }, { "LOOT_ROLL_ROLLED_GREED", "number", 9, 3, 1 },
	{ "LOOT_ROLL_YOU_WON", "won", nil, 2 }, { "LOOT_ROLL_WON", "won", 1, 3 },
}
for _, l in ipairs(LINES) do l.reader = reader(l[1]) end

-- what, name, id of the item, number
function V.Read(text)
	for _, l in ipairs(LINES) do
		if l.reader then
			local found = { string.find(text, l.reader.pattern) }
			if found[1] then
				local args = {}
				for i, which in ipairs(l.reader.order) do args[which] = found[i + 2] end
				return l[2], l[3] and args[l[3]] or UnitName("player"), tonumber(args[l[4]]), l[5] and tonumber(args[l[5]])
			end
		end
	end
end

-- ------------------------------------------------------------------- The rolls

local function start(id, link)
	local roll = { id = id, link = link, votes = {}, numbers = {}, born = GetTime() }
	table.insert(V.rolls, roll)
	return roll
end

-- The same item may be rolled for twice at once: the first of them this player has not chosen for
local function rollOf(what, who, id)
	for _, r in ipairs(V.rolls) do
		if r.id == id and not r.over and not ((what == "need" or what == "greed" or what == "pass") and r.votes[who]) then return r end
	end
	-- chosen already, but another choice: the client repeats passes of those who may not have it
	for _, r in ipairs(V.rolls) do
		if r.id == id and not r.over then return r end
	end
end

function V.Line(text)
	local what, who, id, number = V.Read(text)
	if not what or not id then return end
	local roll = rollOf(what, who, id)
	if not roll then
		if what == "won" or what == "none" then return end
		roll = start(id)
	end
	if what == "won" then
		roll.winner, roll.over = who, GetTime()
		if number then roll.numbers[who] = number end
	elseif what == "none" then
		roll.over = GetTime()
	elseif what == "number" then
		roll.numbers[who] = number
	else
		roll.votes[who] = what
	end
	V.Paint()
end

-- ------------------------------------------------------------------- On the screen

local frame = CreateFrame("Frame", "ForeverUIRolls", UIParent)
frame:SetWidth(WIDTH)
frame:SetHeight(ROW)
frame:SetFrameStrata("MEDIUM")
frame:Hide()
V.frame = frame
local rows = {}

local function place()
	local at = ShaguTweaks_config.LootVotesPosition
	frame:ClearAllPoints()
	if at then
		frame:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", at[1], at[2])
	else
		frame:SetPoint("LEFT", UIParent, "LEFT", 24, -40)
	end
end

local function classOf(name)
	if name == UnitName("player") then
		local _, c = UnitClass("player")
		return c
	end
	for i = 1, GetNumRaidMembers() do
		if UnitName("raid" .. i) == name then
			local _, c = UnitClass("raid" .. i)
			return c
		end
	end
	for i = 1, GetNumPartyMembers() do
		if UnitName("party" .. i) == name then
			local _, c = UnitClass("party" .. i)
			return c
		end
	end
end
local function painted(name)
	local c = classOf(name)
	local color = c and RAID_CLASS_COLORS[c]
	if not color then return name end
	return R.Hex({ color.r, color.g, color.b }) .. name .. "|r"
end

local function names(roll, kind)
	local list = {}
	for name, vote in pairs(roll.votes) do
		if vote == kind then list[_len(list) + 1] = name end
	end
	table.sort(list, function(a, b)
		local x, y = roll.numbers[a] or 0, roll.numbers[b] or 0
		if x ~= y then return x > y end
		return a < b
	end)
	return list
end

local function createRow(i)
	local r = CreateFrame("Button", nil, frame)
	K.Size(r, WIDTH, ROW - 4)
	r:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, -(i - 1) * ROW)
	K.Panel(r, { 0.03, 0.03, 0.04, 0.8 }, K.color.bronze)
	r.icon = _M.CreateTexture(r, nil, "ARTWORK")
	K.Size(r.icon, 32)
	r.icon:SetPoint("LEFT", r, "LEFT", 4, 0)
	r.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
	r.name = K.Text(r, 12, K.color.white)
	r.name:SetPoint("TOPLEFT", r, "TOPLEFT", 42, -5)
	r.name:SetWidth(WIDTH - 48)
	r.name:SetHeight(13)
	r.counts = {}
	for j, kind in ipairs(KINDS) do
		local t = _M.CreateTexture(r, nil, "ARTWORK")
		K.Size(t, 16)
		_M.SetTexture(t, ICON[kind])
		t:SetPoint("BOTTOMLEFT", r, "BOTTOMLEFT", 42 + (j - 1) * 36, 3)
		local n = K.Text(r, 12, K.color.white)
		n:SetPoint("LEFT", t, "RIGHT", 2, 0)
		r.counts[kind] = n
	end
	r.winner = K.Text(r, 12, K.color.gold, "RIGHT")
	r.winner:SetPoint("BOTTOMRIGHT", r, "BOTTOMRIGHT", -6, 5)
	_M.SetScript(r, "OnEnter", function(self)
		local roll = self.roll
		if not roll then return end
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		GameTooltip:SetText(self.name:GetText() or "", self.name:GetTextColor())
		for _, kind in ipairs(KINDS) do
			for _, name in ipairs(names(roll, kind)) do
				GameTooltip:AddDoubleLine(painted(name), NAME[kind] .. (roll.numbers[name] and "  " .. roll.numbers[name] or ""), 1, 1, 1, 0.8, 0.8, 0.8)
			end
		end
		if roll.winner then GameTooltip:AddLine(string.format(D["Won by %s"], painted(roll.winner)), 1, 0.82, 0) end
		GameTooltip:Show()
	end)
	_M.SetScript(r, "OnLeave", function() GameTooltip:Hide() end)
	_M.SetScript(r, "OnClick", function(self)
		if self.roll and IsShiftKeyDown() and self.roll.link and ChatFrameEditBox:IsVisible() then ChatFrameEditBox:Insert(self.roll.link) end
	end)
	rows[i] = r
	return r
end

local arranged
function V.Paint()
	local now, n = GetTime(), 0
	for i = _len(V.rolls), 1, -1 do
		local r = V.rolls[i]
		if r.over and now - r.over > STAY or now - r.born > FORGET then table.remove(V.rolls, i) end
	end
	local list = V.rolls
	if not R.Get("rollVotes") then list = {} end
	if arranged and _len(list) == 0 then
		local me = UnitName("player") or ""
		list = { { id = 0, name = D["Loot Roll"], votes = { [me] = "need" }, numbers = { [me] = 87 }, born = now, winner = me } }
	end
	-- the newest ones when there are too many
	for i = math.max(1, _len(list) - MOST + 1), _len(list) do
		local roll = list[i]
		n = n + 1
		local r = rows[n] or createRow(n)
		r.roll = roll
		local name, _, quality, _, _, _, _, _, _, texture = GetItemInfo(roll.id)
		_M.SetTexture(r.icon, roll.icon or texture or "Interface\\Icons\\INV_Misc_QuestionMark")
		r.name:SetText(roll.name or name or "?")
		local c = ITEM_QUALITY_COLORS[roll.quality or quality or 1]
		r.name:SetTextColor(c.r, c.g, c.b)
		for _, kind in ipairs(KINDS) do r.counts[kind]:SetText(_len(names(roll, kind))) end
		local w = roll.winner
		r.winner:SetText(w and painted(w) .. (roll.numbers[w] and " " .. roll.numbers[w] or "") or roll.over and D["All passed"] or "")
		r:Show()
	end
	for i = n + 1, _len(rows) do rows[i]:Hide() end
	frame:SetHeight(math.max(1, n) * ROW)
	X.Shown(frame, n > 0)
end

local events = CreateFrame("Frame")
_M.RegisterEvent(events, "START_LOOT_ROLL")
_M.RegisterEvent(events, "CHAT_MSG_LOOT")
_M.SetScript(events, "OnEvent", function(self, event, a)
	if not R.Get("rollVotes") then return end
	if event == "START_LOOT_ROLL" then
		local texture, name, _, quality = GetLootRollItemInfo(a)
		local link = GetLootRollItemLink(a)
		local id = X.ItemID(link)
		if not id then return end
		local roll = start(id, link)
		roll.icon, roll.name, roll.quality = texture, name, quality
		V.Paint()
	elseif a then
		V.Line(a)
	end
end)
local passed = 0
_M.SetScript(frame, "OnUpdate", function(self, elapsed)
	passed = passed + elapsed
	if passed > 1 then
		passed = 0
		V.Paint()
	end
end)

place()
ForeverUI_MovableKey("rollvotes", D["Loot Roll Choices"], frame, "LootVotesPosition", place, function(on)
	arranged = on or nil
	V.Paint()
end, function() return R.Get("rollVotes") end)

R.Add("panels/loot", D["Loot Roll"], function(key) if key then V.Paint() end end, {
	{ "check", "rollVotes", D["Show Who Chose What"], D["Lists need, greed and pass of the group for each item until the winner is known. Point at one for the names."], true },
})
end)
