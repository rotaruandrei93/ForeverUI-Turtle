<<<<
	local half = left:GetWidth() / 2 + N.arrows.gap / 2
====
	-- (the client draws the model at twice the scale, and what belongs to it too)
	left:SetScale(1 / DressUpModel:GetScale())
	right:SetScale(1 / DressUpModel:GetScale())
	local half = left:GetWidth() / 2 + N.arrows.gap / 2
>>>>
<<<<
	window = { 450, 545 },
====
	-- (as big as the merchant's window; what lies behind the model is as much smaller)
	window = { 338, 444 },
>>>>
<<<<
	background = { right = 85, top = 348, down = 175 },
====
	background = { right = 66, top = 271, down = 136 },
>>>>
