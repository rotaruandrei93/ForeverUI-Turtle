<<<<
	columns = 8, first = { 47, -63 }, gapX = 13, gapY = 10, cell = 37, perPage = 88,
====
	columns = 14, first = { 14, -63 }, gapX = 4, gapY = 4, cell = 37, bottom = 112,
>>>>
<<<<
-- camelot GenerateItemSlotsForSelectedTab: page, window height (460, plus 47 per row beyond
-- six) and cell positions.
function B.Layout()
====
-- All slots on one page: the client cannot have more banks. The window is as large as they need.
function B.Layout()
>>>>
<<<<
	local pages = math.max(1, math.ceil(#cells / N.perPage))
	B.pages = pages
	if B.page > pages then B.page = pages end
	if B.page < 1 then B.page = 1 end
	local start = (B.page - 1) * N.perPage
	local displayedCount = math.min(N.perPage, #cells - start)
	local ranks = math.ceil(displayedCount / N.columns)
	f:SetHeight(N.baseHeight + math.max(0, ranks - N.baseRows) * N.rowLine)
====
	local start, displayedCount = 0, #cells
	-- as chosen: the size of a slot is a scale, so that its edges and numbers grow with it
	local Get = ForeverUI.More.Get
	local cell, gap, rows = Get("bankSlot"), Get("bankGap"), Get("bankRows")
	local stepX, stepY, k = cell + gap, cell + gap, cell / N.cell
	local columns = Get("bankColumns")
	if rows > 0 then
		columns = math.max(1, math.ceil(displayedCount / rows))
	else
		-- as high as the screen allows, then wider
		local most = math.max(4, math.floor((UIParent:GetHeight() / ForeverUI.WindowWanted("BankFrame") - 40 + N.first[2] - N.bottom) / stepY))
		if not Get("bankSections") then
			while math.ceil(displayedCount / columns) > most do columns = columns + 1 end
		end
	end
	local ranks = math.ceil(displayedCount / columns)
	-- under headings, or as they come
	local S, groups, packed, high = ForeverUI.BagSections, nil, nil, ranks * stepY
	if Get("bankSections") then
		local unknown
		for _, c in ipairs(cells) do c.slot = c.i end
		groups, unknown = S.Group(cells, Get("bankAllFree"))
		S.Unknown("bankFolded", unknown, function()
			if BankFrame:IsShown() then B.Layout() end
		end)
		local room = UIParent:GetHeight() / ForeverUI.WindowWanted("BankFrame") - 110 + N.first[2] - N.bottom
		columns, packed = S.Fit(groups, "bankFolded", columns, stepY, room, rows > 0)
		high = math.max(stepY, S.High(groups, "bankFolded", columns, stepY, packed))
	end
	-- (the row of the bags below needs its room too)
	local width = math.max(400, 2 * N.first[1] + columns * stepX - gap)
	local left = (width - columns * stepX + gap) / 2
	f:SetWidth(width)
	f:SetHeight(-N.first[2] + high - gap + N.bottom)
	-- smaller when it is still too large for the screen
	ForeverUI.WindowFit("BankFrame")
	-- a row that is not full is the last one, or the first, at its right end
	local before = Get("bankShortLast") and 0 or ranks * columns - displayedCount
	local info = UIPanelWindows["BankFrame"]
	if info then info.width = width * f:GetScale() + 16 end
	if ForeverUI.Options then ForeverUI.Alts.Button("bank", f, ForeverUI.Options.Gear("bank", f, BankCloseButton)) end
>>>>
<<<<
	local stepX, stepY = N.cell + N.gapX, N.cell + N.gapY
	for k = start + 1, start + displayedCount do
====
	for at = start + 1, start + displayedCount do
>>>>
<<<<
	for i = 1, NUM_BANKGENERIC_SLOTS do _G["BankFrameItem" .. i]:Hide() end
	for _, p in pairs(B.carriers) do
		for _, b in pairs(p.cells) do b:Hide() end
	end
====
	-- (not those that stay: the one under the mouse would lose its tip)
	if groups then
		S.Place(groups, { key = "bankFolded", frame = f, holder = B.heads(), columns = columns, packed = packed, step = stepX, x = left, y = -N.first[2], again = B.Layout,
			put = function(c, x, y)
				local b = cellOf(c.bag, c.i)
				b:SetScale(k)
				place(b, "TOPLEFT", f, "TOPLEFT", x / k, y / k)
				b:Show()
			end })
	else
		S.Clear("bankFolded")
	end
	local stays = {}
	for _, c in ipairs(cells) do
		if not c.away then stays[cellOf(c.bag, c.i)] = true end
	end
	for i = 1, NUM_BANKGENERIC_SLOTS do
		if not stays[_G["BankFrameItem" .. i]] then _G["BankFrameItem" .. i]:Hide() end
	end
	for _, p in pairs(B.carriers) do
		for _, b in pairs(p.cells) do
			if not stays[b] then b:Hide() end
		end
	end
>>>>
<<<<
		local c = cells[k]
====
		local c = cells[at]
>>>>
<<<<
		local n = k - start - 1
====
		local n = at - start - 1 + before
>>>>
<<<<
		place(b, "TOPLEFT", f, "TOPLEFT", N.first[1] + (n % N.columns) * stepX,
			N.first[2] - math.floor(n / N.columns) * stepY)
====
		if not groups then
			b:SetScale(k)
			place(b, "TOPLEFT", f, "TOPLEFT", (left + (n % columns) * stepX) / k,
				(N.first[2] - math.floor(n / columns) * stepY) / k)
		end
>>>>
<<<<
	B.UpdateTabs()
end

-- After BankFrameItemButton_Update: quality and frame of a bank cell (bag cells use
====
end

-- After BankFrameItemButton_Update: quality and frame of a bank cell (bag cells use
>>>>
<<<<
	bags = { text = { 43, 80 }, first = { 20, 5 }, step = 50, scale = 0.75 },
====
	bags = { text = { 16, 68 }, first = { 12, 5 }, step = 46, scale = 0.75 },
>>>>
<<<<
	cost = { 101, 45, 8, 0 }, purchase = { 8, 4, 124, 21 },
	rule = { scale = 0.48, y = 220 },
====
	cost = { 16, 40, 8, 0 }, purchase = { 8, 4, 124, 21 },
	rule = { scale = 0.48, y = 200 },
>>>>
<<<<
	tabs(f)
====
>>>>
<<<<
	elseif event == "ITEM_LOCK_CHANGED" and bag and bag > NUM_BAG_SLOTS then
		local p = B.carriers[bag]
		local b = p and p.cells[slot]
		if b and b:IsShown() then updateCell(b, bag, slot) end
====
	elseif event == "ITEM_LOCK_CHANGED" then
		-- 1.12 does not say which item (what is in arg1 is left from another event): all of them,
		-- once for the many that come together
		self:SetScript("OnUpdate", function(self)
			self:SetScript("OnUpdate", nil)
			if not BankFrame:IsShown() then return end
			for bag, p in pairs(B.carriers) do
				for i, b in pairs(p.cells) do
					if b:IsShown() then updateCell(b, bag, i) end
				end
			end
		end)
>>>>
<<<<
watcher:SetScript("OnEvent", function(_, event, bag, slot)
====
watcher:SetScript("OnEvent", function(self, event, bag)
>>>>
<<<<
		b:Show()
		if c.bag ~= BANK_CONTAINER then
====
		if not c.away then b:Show() end
		if c.bag ~= BANK_CONTAINER then
>>>>
<<<<
-- After BankFrameItemButton_Update: quality and frame of a bank cell (bag cells use
-- updateCell).
====
-- The headings lie as high as the slots
function B.heads()
	if not B.holder then
		B.holder = CreateFrame("Frame", nil, BankFrame)
		B.holder:SetAllPoints(BankFrame)
	end
	B.holder:SetFrameLevel(BankFrame:GetFrameLevel() + 4)
	return B.holder
end
-- Under headings what comes or goes changes the place of the others: once for all that comes together
local anew = CreateFrame("Frame")
anew:Hide()
anew:SetScript("OnUpdate", function(self)
	self:Hide()
	if BankFrame:IsShown() then B.Layout() end
end)
function B.Soon()
	if ForeverUI.More.Get("bankSections") then anew:Show() end
end

-- After BankFrameItemButton_Update: quality and frame of a bank cell (bag cells use
-- updateCell).
>>>>
<<<<
	if event == "BAG_UPDATE" and bag and bag > NUM_BAG_SLOTS then
====
	if event == "PLAYERBANKSLOTS_CHANGED" then
		B.Soon()
	elseif event == "BAG_UPDATE" and bag and bag > NUM_BAG_SLOTS then
		B.Soon()
>>>>
<<<<
for _, e in ipairs({ "BAG_UPDATE", "ITEM_LOCK_CHANGED", "PLAYERBANKBAGSLOTS_CHANGED", "BAG_UPDATE_COOLDOWN" }) do
====
for _, e in ipairs({ "BAG_UPDATE", "PLAYERBANKSLOTS_CHANGED", "ITEM_LOCK_CHANGED", "PLAYERBANKBAGSLOTS_CHANGED", "BAG_UPDATE_COOLDOWN" }) do
>>>>
<<<<
	field:SetWidth(R[3])
	field:SetHeight(R[4])
====
	field:SetHeight(18)
>>>>
<<<<
	field:SetPoint("TOPRIGHT", f, "TOPRIGHT", R[1], R[2])
====
	-- over the whole width, as in the bags
	field:SetPoint("TOPLEFT", f, "TOPLEFT", 62, -34)
	field:SetPoint("TOPRIGHT", f, "TOPRIGHT", -46, -34)
>>>>
<<<<
	sort:SetPoint("LEFT", field, "RIGHT", T[1], T[2])
====
	sort:SetPoint("TOPRIGHT", f, "TOPRIGHT", -9, -31)
>>>>

<<<<
	money = { box = { -3, 3, 180, 25 }, edge = { 178, 19 } },
====
	-- clear of the edge of the window, in the middle of its strip
	money = { box = { -7, 5, 180, 25 }, edge = { 178, 19 } },
>>>>

<<<<
	local g = piece(0.953125, 0.9921875, 0, 0.296875)
====
	-- (the right end mirrored: the left one of the picture is grey)
	local g = piece(0.0546875, 0, 0, 0.296875)
>>>>
