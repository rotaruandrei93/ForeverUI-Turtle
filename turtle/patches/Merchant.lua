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
	-- (as wide as the window of what an NPC says, which it takes the place of)
	window = { 338, 444 },
>>>>
<<<<
	bottomFrame = { l = 334, h = 61, x = 1, y = 26 },
	first = { 11, -69 },
====
	bottomFrame = { l = 336, h = 61, x = 1, y = 26 },
	first = { 12, -69 },
>>>>
<<<<
	previous = { 25, 96 }, following = { 310, 96 },
====
	previous = { 25, 96 }, following = { 312, 96 },
>>>>
