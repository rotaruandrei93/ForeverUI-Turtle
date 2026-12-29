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
	title:SetPoint("LEFT", titleStrip, "LEFT", -(R.titleLeft + R.titleRight), 0)
>>>>
