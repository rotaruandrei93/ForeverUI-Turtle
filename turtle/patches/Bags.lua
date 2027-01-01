<<<<
	local width = 0
	for _, barName in ipairs({ "MultiBarRight", "MultiBarLeft" }) do
====
	-- the bars as they stand on the screen, with their strip
	local edge = ForeverUI.MultiBars and ForeverUI.MultiBars.RightEdge()
	if ForeverUI.MultiBars then
		return edge and GetScreenWidth() - edge or 0
	end
	local width = 0
	for _, barName in ipairs({ "MultiBarRight", "MultiBarLeft" }) do
>>>>
<<<<
	title:SetPoint("LEFT", titleStrip, "LEFT")
====
	-- the middle of the window, not of the room between the portrait and the close button
	title:ClearAllPoints()
	title:SetPoint("TOPLEFT", titleStrip, "TOPLEFT", -(R.titleLeft + R.titleRight), R.titleText)
>>>>
<<<<
local classRank

....
	return false                    -- everything in place
end
====
local classRank, general
-- armor by its place on the body
local BODY = {}
for i, slot in ipairs({ "HEAD", "NECK", "SHOULDER", "CLOAK", "CHEST", "ROBE", "BODY", "TABARD", "WRIST", "HAND", "WAIST",
	"LEGS", "FEET", "FINGER", "TRINKET", "SHIELD", "HOLDABLE", "RELIC" }) do BODY["INVTYPE_" .. slot] = i end
local HEARTHSTONE = "6948"

-- classRank: item class name -> its rank in GetAuctionItemClasses; general: the kind of a bag for anything
local function buildRanks()
	if classRank then return end
	classRank = {}
	for index, name in ipairs({ GetAuctionItemClasses() }) do classRank[name] = index end
	general = GetAuctionItemSubClasses(3)
end

-- a quiver, a soul bag or a profession bag refuses most items and keeps what it has
local function special(bag)
	if Sort.refused[bag] then return true end
	if bag < 1 or not general then return false end
	local link = GetInventoryItemLink("player", ContainerIDToInventoryID(bag))
	local _, _, _, _, _, _, kind = GetItemInfo(link)
	return kind ~= nil and kind ~= general
end

-- Item in a bag slot with its sort keys; nil when the slot is empty.
local function readCell(bag, slot)
	local link = GetContainerItemLink(bag, slot)
	if not link then return nil end
	local _, count = GetContainerItemInfo(bag, slot)
	local name, _, quality, _, _, type_, subType, maxStack, equip = GetItemInfo(link)
	local _, _, id, exact = string.find(link, "item:(%d+)([-%d:]*)")
	local class = classRank[type_ or ""] or 90
	if quality == 0 then class = 99 end
	if id == HEARTHSTONE then class = 0 end
	return { id = id, item = (id or link) .. (exact or ""), count = count or 1, name = name or link, quality = quality or 0,
		className = class, subType = subType or "", body = BODY[equip or ""] or 50, maxStack = maxStack or 1 }
end

-- Hearthstone first, then the game's classes, junk last; the last keys leave no two items without an order
local KEYS = { "className", "body", "subType", "quality", "name", "item", "count" }
local DOWN = { quality = true, count = true }
local function before(a, b)
	for _, key in ipairs(KEYS) do
		if a[key] ~= b[key] then
			if DOWN[key] then return a[key] > b[key] end
			return a[key] < b[key]
		end
	end
	return false
end

local function collect()
	local cells = {}
	for _, bag in ipairs(Sort.bags or BAGS) do
		if not special(bag) then
			for slot = 1, (GetContainerNumSlots(bag) or 0) do
				local _, _, isLocked = GetContainerItemInfo(bag, slot)
				if not (ForeverUI.SortLocks and ForeverUI.SortLocks.Held(bag, slot)) then table.insert(cells, { bag = bag, slot = slot, object = readCell(bag, slot), busy = isLocked and true or false }) end
			end
		end
	end
	if ForeverUI.SortLocks and ForeverUI.SortLocks.Reversed() then
		local n = _len(cells)
		for i = 1, math.floor(n / 2) do cells[i], cells[n + 1 - i] = cells[n + 1 - i], cells[i] end
	end
	return cells
end

-- What comes back again and again is refused: its bag takes only its own kind and is left alone then
local function move(from, to)
	from.busy, to.busy = true, true
	local key = to.bag .. ":" .. to.slot .. ":" .. from.object.item .. ":" .. from.object.count
	Sort.tries[key] = (Sort.tries[key] or 0) + 1
	if Sort.tries[key] > 4 then
		if to.bag ~= from.bag and to.bag > 0 then Sort.refused[to.bag] = true end
		return false
	end
	Sort.touched[from.bag .. ":" .. from.slot] = from
	Sort.touched[to.bag .. ":" .. to.slot] = to
	ClearCursor()
	PickupContainerItem(from.bag, from.slot)
	PickupContainerItem(to.bag, to.slot)
	return true
end

-- An answer of the server that never came: the client keeps the item gray and locked until one leaves the game.
-- Only ClassicAPI can free it. Not what lies in a trade, a letter or an auction, unless the sort had it itself.
local function release()
	local free = _G["C_Item"] and _G["C_Item"].UnlockItem
	if not free or CursorHasItem() then return 0 end
	local all, n = Sort.touched, 0
	local open = false
	for _, name in ipairs({ "TradeFrame", "MailFrame", "AuctionFrame" }) do
		if _G[name] and _G[name]:IsShown() then open = true end
	end
	if not open then
		all = {}
		for key, cell in pairs(Sort.touched) do all[key] = cell end
		for _, bag in ipairs(Sort.bags or BAGS) do
			for slot = 1, (GetContainerNumSlots(bag) or 0) do all[bag .. ":" .. slot] = { bag = bag, slot = slot } end
		end
	end
	for _, cell in pairs(all) do
		local _, _, isLocked = GetContainerItemInfo(cell.bag, cell.slot)
		if isLocked and pcall(free, { bagID = cell.bag, slotIndex = cell.slot }) then n = n + 1 end
	end
	return n
end

local LONGEST = 400
-- how many moves at once: none after the bank is closed (the server does not even refuse those), or when it
-- takes too long; what is still under way is waited for then
local function most()
	if Sort.steps > LONGEST then return 0 end
	if Sort.bags and not (BankFrame and BankFrame:IsShown()) then return 0 end
	return 6
end

-- Makes the moves that do not touch each other; returns true while work remains, and how many it made.
-- A slot stays locked until the server has confirmed its move.
local function doStep()
	if CursorHasItem() then ClearCursor() end
	local cells = collect()
	local moved, busy, AT_ONCE = 0, false, most()
	for _, cell in ipairs(cells) do busy = busy or cell.busy end

	-- 1. merge partial stacks of the same item
	local partial, merging = {}, false
	for _, cell in ipairs(cells) do
		local a = cell.object
		if a and a.count < a.maxStack then
			local target = partial[a.item]
			if target then
				merging = true
				if moved < AT_ONCE and not cell.busy and not target.busy and move(cell, target) then moved = moved + 1 end
				partial[a.item] = nil
			else
				partial[a.item] = cell
			end
		end
	end
	-- the counts are only right once all is confirmed
	if merging or busy and Sort.merging then
		Sort.merging = true
		return true, moved
	end
	Sort.merging = false

	-- 2. order: cell i must hold the i-th sorted item
	local objects = {}
	for _, cell in ipairs(cells) do
		if cell.object then table.insert(objects, cell.object) end
	end
	table.sort(objects, before)
	local function holds(cell, wanted)
		local o = cell.object
		return o and wanted and o.item == wanted.item and o.count == wanted.count or false
	end
	local remains = false
	for i, wanted in ipairs(objects) do
		if not holds(cells[i], wanted) then
			remains = true
			if moved < AT_ONCE and not cells[i].busy then
				for j = i + 1, #cells do
					if holds(cells[j], wanted) and not holds(cells[j], objects[j]) then
						-- a locked one may be on its way here: the client shows an empty slot as empty until then
						if not cells[j].busy and move(cells[j], cells[i]) then moved = moved + 1 end
						break
					end
				end
			end
		end
	end
	return remains or busy, moved
end
>>>>
<<<<
	timeSinceStep = 0

	Sort.steps = (Sort.steps or 0) + 1
	if Sort.steps > MAX_STEPS or not doStep() then
====
	timeSinceStep = 0

	Sort.steps = (Sort.steps or 0) + 1
	local more, moved = doStep()
	-- three seconds without a move: something is in the way, or was never answered
	Sort.idle = moved > 0 and 0 or Sort.idle + 1
	if Sort.idle > 30 and release() > 0 and Sort.freed < 3 then
		Sort.freed, Sort.idle = Sort.freed + 1, 0
	end
	if Sort.idle > 30 or not more then
>>>>
<<<<
	Sort.steps = 0
	timeSinceStep = 0
====
	Sort.steps, Sort.idle, Sort.refused, Sort.tries, Sort.merging, Sort.touched, Sort.freed = 0, 0, {}, {}, false, {}, 0
	timeSinceStep = 0
>>>>
<<<<
		title:SetText(bagName)
	end
====
		title:SetText(bagName)
		-- in the middle of the window, unless its name would run under the portrait: then between it and
		-- the button, and smaller if that is not enough
		local room = frame:GetWidth() - 42 - 26
		_M.SetFontObject(title, GameFontNormal)
		local wide = title:GetStringWidth()
		if wide > room then _M.SetFontObject(title, GameFontNormalSmall) end
		local left = frame:GetWidth() / 2 - wide / 2 < 42 and 42 - R.titleLeft or -(R.titleLeft + R.titleRight)
		title:SetPoint("TOPLEFT", frame.foreverTitleStrip, "TOPLEFT", left, wide > room and R.titleText - 1 or R.titleText)
	end
>>>>
<<<<
	title:SetPoint("RIGHT", titleStrip, "RIGHT")
====
	title:SetPoint("TOPRIGHT", titleStrip, "TOPRIGHT", 0, R.titleText)
>>>>
<<<<
	titleText = -5,        -- TitleText: TOP (0, -5) in the container
====
	titleText = -4.5,        -- TitleText: TOP (0, -4.5) in the container
>>>>
<<<<
local function layoutGrid(frame)
	updateHeader(frame)
====
local function layoutGrid(frame)
	updateHeader(frame)
	-- all bags in one window (MoreBags.lua)
	if ForeverUI.OneBag and ForeverUI.OneBag.Holds(frame) then
		if frame:GetID() == 0 and _G[frame:GetName() .. "MoneyFrame"] then skinPurse(_G[frame:GetName() .. "MoneyFrame"]) end
		ForeverUI.OneBag.Ask()
		return
	end
>>>>
<<<<
	for index, frame in ipairs(bags) do
		frame:SetScale(scale)
====
	-- those that were dragged stay where they are
	if ForeverUI.OneBag then bags = ForeverUI.OneBag.Placed(bags, scale) end
	if ForeverUI.OneBag then
		ForeverUI.OneBag.Pile(bags, scale, offsetX, offsetY, screenHeight - R.topMargin / scale, R.bagGap)
		return
	end
	for index, frame in ipairs(bags) do
		frame:SetScale(scale)
>>>>
<<<<
				table.insert(list, frame)
			end
		end
	end
	return list
end
====
				table.insert(list, frame)
			end
		end
	end
	-- the bags that lie in the window of the backpack take no room of their own
	return ForeverUI.OneBag and ForeverUI.OneBag.Stacked(list) or list
end
>>>>
<<<<
			local m = measure(frame)
			if math.abs(frame:GetHeight() - m.height) > 0.5
====
			local m = measure(frame)
			if ForeverUI.OneBag and ForeverUI.OneBag.Holds(frame) then
				ForeverUI.OneBag.Ask()
			elseif math.abs(frame:GetHeight() - m.height) > 0.5
>>>>
<<<<
			texture = GetInventoryItemTexture("player", ContainerIDToInventoryID(id))
====
			-- the client refuses the slots of some bags with an error: its own picture of the bag then
			local fine, icon = pcall(function() return GetInventoryItemTexture("player", ContainerIDToInventoryID(id)) end)
			if fine then
				texture = icon
			elseif _G["SetBagPortaitTexture"] and pcall(_G["SetBagPortaitTexture"], portrait, id) then
				portrait:SetTexCoord(0, 1, 0, 1)
				return
			else
				texture = BACKPACK_PORTRAIT
			end
>>>>
<<<<
	local link = GetInventoryItemLink("player", ContainerIDToInventoryID(bag))
====
	local fine, link = pcall(function() return GetInventoryItemLink("player", ContainerIDToInventoryID(bag)) end)
	if not fine or not link then return false end
>>>>

<<<<
		veil:SetAllPoints(b)
		veil:Hide()
		b.foreverVeil = veil
====
		-- (on the main bar it is a button of the menu, whose upper part is empty)
		local menu = ForeverUI.MicroMenu
		veil:SetPoint("TOPLEFT", b, "TOPLEFT", menu and 2 or 0, menu and -20 or 0)
		veil:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", menu and -4 or 0, menu and 4 or 0)
		veil:Hide()
		b.foreverVeil = veil
>>>>
<<<<
	ForeverUI.SetPanelArt(frame)
====
	ForeverUI.SetPanelArt(frame)
	-- WoW Forever's brown stone instead of the plain dark ground
	do
		local parts = frame.foreverPanel and frame.foreverPanel.background
		if parts then
			for i = 1, 2 do parts[i]:SetVertexColor(0.24, 0.185, 0.14, 1) end
			-- (between the corners at the bottom the same stone goes on)
			local stone, strip = parts[4], parts[3]
			_M.SetTexture(strip, "Interface\\AddOns\\ForeverUI\\art\\skin\\bag-ground")
			strip:SetVertexColor(1, 1, 1, 1)
			_M.SetTexture(stone, "Interface\\AddOns\\ForeverUI\\art\\skin\\bag-ground")
			-- as large as the window, not stretched
			-- (asking for the size can set off the next change of it)
			local busy
			frame:SetScript("OnSizeChanged", function()
				if busy then return end
				busy = true
				stone:SetTexCoord(0, math.min(1, _M.GetWidth(frame) / 512), 0, math.min(1, _M.GetHeight(frame) / 512))
				strip:SetTexCoord(16 / 512, math.min(1, _M.GetWidth(frame) / 512), 0, 16 / 512)
				busy = nil
			end)
		end
	end
>>>>
<<<<
	field:SetWidth(R.fieldWidth)
	field:SetHeight(R.fieldHeight)
	field:SetPoint("TOPLEFT", host, "TOPLEFT", R.fieldX, R.fieldY)
	field:Show()
====
	-- over the whole width of the one window, as in WoW Forever
	local one = ForeverUI.OneBag and ForeverUI.OneBag.Holds(host)
	field:SetWidth(one and _M.GetWidth(host) - 62 - 46 or R.fieldWidth)
	field:SetHeight(R.fieldHeight)
	field:SetPoint("TOPLEFT", host, "TOPLEFT", one and 62 or R.fieldX, R.fieldY)
	field:Show()
>>>>
<<<<
local function layoutBags()
	local bags = openBags()
====
local function layoutBags()
	-- over the panels of the menu and the bags, when those are in the corner
	local corner = ForeverUI.MainBar and ForeverUI.MainBar.Corner() or 0
	R.bottomEdge = math.max(corner > 0 and corner + 8 or 85, 60)
	local bags = openBags()
>>>>
<<<<
ForeverUI.BagsStack = layoutBags
====
ForeverUI.BagsStack = layoutBags
function ForeverUI.BagsScale(scale)
	if R.scale == scale then return end
	R.scale = scale
	layoutBags()
end
>>>>
<<<<
					outline:SetVertexColor(color.r, color.g, color.b)
				else
					outline:SetVertexColor(FRAME_GRAY, FRAME_GRAY, FRAME_GRAY)
====
					ForeverUI.ThemeWindows.Outline(outline, color.r, color.g, color.b)
				else
					ForeverUI.ThemeWindows.Outline(outline, FRAME_GRAY, FRAME_GRAY, FRAME_GRAY)
>>>>
<<<<
	hooksecurefunc("updateContainerFrameAnchors", function()
		for _, frame in ipairs(frames) do
			if frame:GetScale() ~= R.scale then
				frame:SetScale(R.scale)
			end
			if frame:IsShown() then
====
	-- 1.12's pins the lower right corner of every open bag without letting go of the rest, at any change
	-- of the bars or the reputation. A bag being dragged then hung on two corners: it was stretched
	-- instead of moved, and bags pinned to each other in a circle froze the game. Ours places them all.
	_G["updateContainerFrameAnchors"] = function() end
	hooksecurefunc("updateContainerFrameAnchors", function()
		for _, frame in ipairs(frames) do
			if not frame.foreverMoving and frame:GetScale() ~= R.scale then
				frame:SetScale(R.scale)
			end
			if frame:IsShown() and not frame.foreverMoving then
>>>>
<<<<
	while s > R.minScale do
====
	-- (the one window of all bags can be made larger than any bag, and has to fit as well)
	local least = ForeverUI.OneBag and ForeverUI.OneBag.On() and 0.3 or R.minScale
	while s > least do
>>>>
<<<<
			if height > available then
====
			if height > available or ForeverUI.OneBag and ForeverUI.OneBag.Wide(frame, k, GetScreenWidth() - rightBarsWidth() - R.rightEdge - 20) then
>>>>
<<<<
	return math.max(s, R.minScale) * R.scale
====
	return math.max(s, least) * R.scale
>>>>
<<<<
			button:SetWidth(R.slot)
====
			-- (in one window the slots have a size of their own)
			button:SetScale(1)
			button:SetWidth(R.slot)
>>>>
<<<<
	sortButton:SetPoint("TOPRIGHT", host, "TOPRIGHT", R.sortX, R.sortY)
	sortButton:Show()
====
	sortButton:SetPoint("TOPRIGHT", host, "TOPRIGHT", R.sortX, R.sortY)
	sortButton:Show()
	-- their settings, beside the padlock or the cross
	if ForeverUI.Options then
		local gear = ForeverUI.Options.Gear("bags", host, one and _G["ForeverUIBagLock"] or _G[host:GetName() .. "CloseButton"])
		-- (a single bag has no room for one more)
		ForeverUI.Alts.Button("bags", one and host or nil, gear)
	end
>>>>
<<<<
		field:Hide()
		sortButton:Hide()
====
		field:Hide()
		sortButton:Hide()
		if ForeverUI.Options then
			ForeverUI.Options.Gear("bags")
			ForeverUI.Alts.Button("bags")
		end
>>>>
