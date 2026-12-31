<<<<
	updateArrow()
end

-- After the client: buyback tab
====
	updateArrow()
	M.PlaceRepair()
end

-- After the client: buyback tab
>>>>
<<<<
	hooksecurefunc("MerchantFrame_UpdateRepairButtons", M.PlaceRepair)
====
>>>>

<<<<
	local g = piece(0.953125, 0.9921875, 0, 0.296875)
====
	-- (the right end mirrored: the left one of the picture is grey)
	local g = piece(0.0546875, 0, 0, 0.296875)
>>>>

<<<<
	window = { 336, 444 },
====
	-- (as large as the window of what an NPC says, which it takes the place of: 52 higher than
	-- camelot's, shared out between the rows)
	window = { 338, 496 }, rows = 19, rowsBack = 25,
>>>>
<<<<
	bottomFrame = { l = 334, h = 61, x = 1, y = 26 },
	first = { 11, -69 },
====
	bottomFrame = { l = 336, h = 61, x = 1, y = 26 },
	first = { 12, -71 },
>>>>
<<<<
	previous = { 25, 96 }, following = { 310, 96 },
====
	previous = { 25, 96 }, following = { 312, 96 },
>>>>
<<<<
	buyback = { l = 115, h = 37, x = 30, y = -53, nameFrame = { 90, 64 }, name = { 70, 35, -5, 2 },
====
	buyback = { l = 115, h = 37, x = 207, y = 70, nameFrame = { 90, 64 }, name = { 70, 35, -5, 2 },
>>>>
<<<<
	place(it, "TOPLEFT", MerchantItem10, "BOTTOMLEFT", R.x, R.y)
====
	place(it, "TOPLEFT", MerchantFrame, "BOTTOMLEFT", R.x, R.y)
>>>>
<<<<
-- After the client: merchant tab
function M.AfterMerchant()
	local h = MerchantFrame.foreverSkin
	if not h then return end
====
local function rows(gap)
	for i = 3, 11, 2 do
		local it = _G["MerchantItem" .. i]
		if it then place(it, "TOPLEFT", _G["MerchantItem" .. (i - 2)], "BOTTOMLEFT", 0, -gap) end
	end
end

-- After the client: merchant tab
function M.AfterMerchant()
	local h = MerchantFrame.foreverSkin
	if not h then return end
	rows(N.rows)
>>>>
<<<<
	h.portrait:SetTexture(ART.buyback)
	M.buybackBackground:Show()
====
	h.portrait:SetTexture(ART.buyback)
	M.buybackBackground:Show()
	rows(N.rowsBack)
>>>>
