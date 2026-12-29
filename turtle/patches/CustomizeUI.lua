<<<<
	ForeverUI.Settings.Cursor(slider)
====
	-- camelot's slider (upstream: Settings.lua)
	local Tpl = ForeverUI.Templates
	local g = slider:CreateTexture(nil, "ARTWORK")
	Tpl.Place(g, "minimal_sliderbar_left", true)
	g:SetPoint("LEFT", slider, "LEFT")
	local d = slider:CreateTexture(nil, "ARTWORK")
	Tpl.Place(d, "minimal_sliderbar_right", true)
	d:SetPoint("RIGHT", slider, "RIGHT")
	local m = slider:CreateTexture(nil, "ARTWORK")
	Tpl.Place(m, "_minimal_sliderbar_middle", true)
	m:SetPoint("TOPLEFT", g, "TOPRIGHT")
	m:SetPoint("TOPRIGHT", d, "TOPLEFT")
	slider:SetThumbTexture(Tpl.Art("minimal_sliderbar_button")[1])
	local handle = slider:GetThumbTexture()
	if handle then
		Tpl.Place(handle, "minimal_sliderbar_button")
		handle:SetWidth(20)
		handle:SetHeight(19)
	end
>>>>
