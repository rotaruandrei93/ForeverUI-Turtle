ForeverUI_File(function() setfenv(1, ForeverUI_Env)
-- What has just come into the bags glows in the color of its quality until it is pointed at or its
-- bag is closed. Look after DragonUI by NeticSoul (MIT License, tools/dragonui/LICENSE.txt).
-- An item is new when there is more of it than before in the bags and on the character together:
-- moving, splitting, swapping and taking off do not count, nor what is taken out of the bank.

local ForeverUI = ForeverUI or {}
_G.ForeverUI = ForeverUI

local NI = {}
ForeverUI.NewItems = NI

local Motion = ForeverUI.Motion
local SKIN = "Interface\\AddOns\\ForeverUI\\art\\skin\\"
local BAGS = { -2, 0, 1, 2, 3, 4 }
local QUIET, ARRIVE = 0.15, 3

local marks = {}               -- bag -> slot -> quality
for _, bag in ipairs(BAGS) do marks[bag] = {} end
local slots, totals            -- as of the last look
local glows = {}
local bank = false

local function idOf(link)
	if not link then return nil end
	local _, _, id = string.find(link, "item:(%d+)")
	return id
end

-- What is where now, and how much of each there is
local function look()
	local at, sum = {}, {}
	for _, bag in ipairs(BAGS) do
		at[bag] = {}
		local size = bag == -2 and (_G["GetKeyRingSize"] and GetKeyRingSize() or 0) or GetContainerNumSlots(bag) or 0
		for slot = 1, size do
			local link = GetContainerItemLink(bag, slot)
			local id = idOf(link)
			if id then
				local _, count, _, quality = GetContainerItemInfo(bag, slot)
				count = math.max(1, math.abs(count or 1))
				if not quality or quality < 0 then
					local _, _, q = GetItemInfo("item:" .. id)
					quality = q
				end
				at[bag][slot] = { id = id, count = count, quality = quality or 1 }
				sum[id] = (sum[id] or 0) + count
			end
		end
	end
	for slot = 1, 23 do
		local id = idOf(GetInventoryItemLink("player", slot))
		if id then sum[id] = (sum[id] or 0) + 1 end
	end
	return at, sum
end

-- ------------------------------------------------------------------- The glow

local function build(button)
	local g = CreateFrame("Frame", nil, button)
	g:SetFrameLevel(button:GetFrameLevel() + 2)
	g:SetPoint("TOPLEFT", button, "TOPLEFT", -1, 1)
	g:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", 1, -1)
	g.ring = _M.CreateTexture(g, nil, "OVERLAY")
	_M.SetTexture(g.ring, SKIN .. "newitem-glow")
	g.ring:SetBlendMode("ADD")
	g.ring:SetAllPoints(g)
	g.flash = _M.CreateTexture(g, nil, "OVERLAY")
	_M.SetTexture(g.flash, SKIN .. "newitem-flash")
	g.flash:SetBlendMode("ADD")
	g.flash:SetWidth(90)
	g.flash:SetHeight(90)
	g.flash:SetPoint("CENTER", g, "CENTER", 0, 0)
	g.flash:SetAlpha(0)
	g:Hide()
	glows[button] = g
	return g
end

local function darken(button)
	local g = glows[button]
	if not g or not g.on then return end
	g.on = nil
	Motion.Stop(g, "pulse")
	Motion.Stop(g, "flash")
	g:Hide()
end

local function light(button, quality)
	local g = glows[button] or build(button)
	local cell = quality >= 2 and quality <= 7 and quality - 1 or 0
	g.ring:SetTexCoord(cell * 48 / 512, (cell * 48 + 39) / 512, 0, 39 / 64)
	if g.on then return end
	g.on = true
	g.ring:SetAlpha(1)
	g:Show()
	Motion.Loop(g, "pulse", function(_, t)
		g.ring:SetAlpha(0.6 + 0.4 * math.cos(t * 2 * math.pi))
	end)
	Motion.Tween(g, "flash", 1, 0, 0.6, function(_, v) g.flash:SetAlpha(v) end)
end

function NI.Paint(frame)
	local name = frame and frame:GetName()
	local mine = name and marks[frame:GetID()]
	for i = 1, frame and frame.size or 0 do
		local button = _G[name .. "Item" .. i]
		if button then
			local quality = mine and not (ForeverUIDB and ForeverUIDB.noNewItems) and mine[button:GetID()]
			if quality then light(button, quality) else darken(button) end
		end
	end
end

local function paintAll()
	for i = 1, NUM_CONTAINER_FRAMES or 12 do
		local frame = _G["ContainerFrame" .. i]
		if frame and frame:IsShown() then NI.Paint(frame) end
	end
end
NI.Apply = paintAll

-- ------------------------------------------------------------------- Comparing

local function compare()
	local at, sum = look()
	if not slots then
		slots, totals = at, sum
		return
	end
	-- how much came, and how many marked ones left their place, of each
	local came, moved = {}, {}
	for id, n in pairs(sum) do
		local more = n - (totals[id] or 0)
		if more > 0 and not bank then came[id] = more end
	end
	for _, bag in ipairs(BAGS) do
		for slot in pairs(marks[bag]) do
			local was, is = slots[bag][slot], at[bag][slot]
			if not is or not was or is.id ~= was.id then
				if was then moved[was.id] = (moved[was.id] or 0) + 1 end
				marks[bag][slot] = nil
			end
		end
	end
	for _, bag in ipairs(BAGS) do
		for slot, is in pairs(at[bag]) do
			local was = slots[bag][slot]
			local more = (was and was.id == is.id) and is.count - was.count or is.count
			if more > 0 then
				if (came[is.id] or 0) > 0 then
					came[is.id] = came[is.id] - more
					marks[bag][slot] = is.quality
				elseif (moved[is.id] or 0) > 0 then
					moved[is.id] = moved[is.id] - 1
					marks[bag][slot] = is.quality
				end
			end
		end
	end
	slots, totals = at, sum
	paintAll()
end
NI.Compare = compare

-- ------------------------------------------------------------------- Events

local watcher = CreateFrame("Frame")
local wait
watcher:Hide()
_M.SetScript(watcher, "OnUpdate", function(self, elapsed)
	wait = wait - elapsed
	if wait > 0 then return end
	self:Hide()
	compare()
end)
local function soon(seconds)
	-- while the character arrives, everything waits for the end of it
	wait = math.max(watcher:IsShown() and wait or 0, seconds)
	watcher:Show()
end
for _, event in ipairs({ "PLAYER_ENTERING_WORLD", "PLAYER_LEAVING_WORLD", "BAG_UPDATE", "UNIT_INVENTORY_CHANGED",
	"BANKFRAME_OPENED", "BANKFRAME_CLOSED" }) do
	_M.RegisterEvent(watcher, event)
end
_M.SetScript(watcher, "OnEvent", function(self, event, arg1)
	if event == "PLAYER_LEAVING_WORLD" then
		self:Hide()
	elseif event == "PLAYER_ENTERING_WORLD" then
		soon(ARRIVE)
	elseif event == "BANKFRAME_OPENED" or event == "BANKFRAME_CLOSED" then
		if slots then compare() end
		bank = event == "BANKFRAME_OPENED"
	elseif event == "BAG_UPDATE" or arg1 == "player" then
		soon(QUIET)
	end
end)
soon(ARRIVE)

hooksecurefunc("ContainerFrame_Update", function(frame) NI.Paint(frame) end)
hooksecurefunc("ContainerFrameItemButton_OnEnter", function(button)
	button = button or _G["this"]
	local g = button and glows[button]
	if not g or not g.on then return end
	local mine = marks[button:GetParent():GetID()]
	if mine then mine[button:GetID()] = nil end
	darken(button)
end)
hooksecurefunc("ContainerFrame_OnHide", function()
	local frame = _G["this"]
	local bag = frame and frame.GetID and frame:GetID()
	if not bag or not marks[bag] then return end
	marks[bag] = {}
	NI.Paint(frame)
end)
end)
