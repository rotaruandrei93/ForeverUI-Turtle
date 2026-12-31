<<<<
	local half = left:GetWidth() / 2 + N.arrows.gap / 2
====
	-- (the client draws the model at twice the scale, and what belongs to it too)
	left:SetScale(1 / DressUpModel:GetScale())
	right:SetScale(1 / DressUpModel:GetScale())
	local half = left:GetWidth() / 2 + N.arrows.gap / 2
>>>>
