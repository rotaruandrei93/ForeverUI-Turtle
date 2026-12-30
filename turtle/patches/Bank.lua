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
	local stepX, stepY = N.cell + N.gapX, N.cell + N.gapY
	local columns = ForeverUI.More and ForeverUI.More.Get("bankColumns") or N.columns
	-- as high as the screen allows, then wider
	local most = math.max(4, math.floor((_M.GetHeight(UIParent) / f:GetScale() - 40 + N.first[2] - N.bottom) / stepY))
	while math.ceil(displayedCount / columns) > most do columns = columns + 1 end
	local ranks = math.ceil(displayedCount / columns)
	-- (the row of the bags below needs its room too)
	local width = math.max(400, 2 * N.first[1] + columns * stepX - N.gapX)
	local left = (width - columns * stepX + N.gapX) / 2
	f:SetWidth(width)
	f:SetHeight(-N.first[2] + ranks * stepY - N.gapY + N.bottom)
	local info = UIPanelWindows["BankFrame"]
	if info then info.width = width * f:GetScale() + 16 end
>>>>
<<<<
	local stepX, stepY = N.cell + N.gapX, N.cell + N.gapY
	for k = start + 1, start + displayedCount do
====
	for k = start + 1, start + displayedCount do
>>>>
<<<<
		place(b, "TOPLEFT", f, "TOPLEFT", N.first[1] + (n % N.columns) * stepX,
			N.first[2] - math.floor(n / N.columns) * stepY)
====
		place(b, "TOPLEFT", f, "TOPLEFT", left + (n % columns) * stepX,
			N.first[2] - math.floor(n / columns) * stepY)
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
