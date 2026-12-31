<<<<
	window = { 338, 496 },
====
	-- (as high as the merchant's window, which takes its place)
	window = { 338, 444 }, page = 352,
>>>>
<<<<
	dialog = { scroll = { 8, -65, 300, 403 }, bar = { 6, -3, 3 } },
====
	dialog = { scroll = { 8, -65, 300, 347 }, bar = { 6, -3, 3 } },
>>>>
<<<<
	quest = { scroll = { 5, -65, 300, 403 }, bar = { 9, -2, 5 }, child = 403, rewardChild = 334,
		material = { 7, -62, top = 300, down = 138, left = 239, right = 64 },
====
	quest = { scroll = { 5, -65, 300, 347 }, bar = { 9, -2, 5 }, child = 347, rewardChild = 334,
		material = { 7, -62, top = 262, down = 120, left = 239, right = 64 },
>>>>
<<<<
	if o.page then background:SetHeight(o.page) end
====
	background:SetHeight(o.page or N.page)
>>>>
