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
<<<<
	OnShow = function(self)
		C.popupStrata = self:GetFrameStrata()
====
	-- (1.12 gives the dialog as "this", and its data as the argument)
	OnShow = function()
		local self = this
		C.popupStrata = self:GetFrameStrata()
>>>>
<<<<
	OnHide = function(self)
		self:SetFrameStrata(C.popupStrata or "DIALOG")
====
	OnHide = function()
		this:SetFrameStrata(C.popupStrata or "DIALOG")
>>>>
<<<<
	f:SetHeight(N.height)
	f:SetPoint("TOP", UIParent, "TOP", 0, N.top)
====
	f:SetHeight(N.height + 40)
	f:SetPoint("TOP", UIParent, "TOP", 0, N.top)
>>>>
<<<<
	buildButtons(f)

====
	-- the whole interface: two steppers rather than a slider, which would shrink under the cursor
	local scaleY = N.checkTop - N.check - 20
	local wide = rowLabel(f, L.SCALE_LABEL, scaleY)
	local shown = f:CreateFontString(nil, "ARTWORK", "GameFontNormal")
	local function change(delta)
		local Z = ForeverUI.Scale
		shown:SetText(Z.Set(Z.Get() + delta) .. L.CUSTOMIZEUI_PERCENT)
		C.DrawGrid()
		if C.selected then C.PlaceSizeWindow() end
	end
	local function scaleStepper(atlas, delta)
		local b = CreateFrame("Button", delta > 0 and "ForeverUICustomizeLarger" or "ForeverUICustomizeSmaller", f)
		local t = b:CreateTexture(nil, "ARTWORK")
		ForeverUI.SetAtlas(t, atlas)
		b:SetWidth(t:GetWidth())
		b:SetHeight(t:GetHeight())
		t:SetAllPoints(b)
		b:SetScript("OnClick", function() change(delta) end)
		return b
	end
	local smaller = scaleStepper("minimal_sliderbar_button_left", -ForeverUI.Scale.step)
	smaller:SetPoint("LEFT", f, "TOPLEFT", math.max(column, N.labelX + wide + N.columnGap), scaleY)
	shown:SetPoint("LEFT", smaller, "RIGHT", 10, 0)
	shown:SetWidth(44)
	shown:SetJustifyH("CENTER")
	local larger = scaleStepper("minimal_sliderbar_button_right", ForeverUI.Scale.step)
	larger:SetPoint("LEFT", shown, "RIGHT", 10, 0)
	controls.scale = shown
	buildButtons(f)

>>>>
<<<<
	controls.sticky:SetChecked(s.sticky)
end
====
	controls.sticky:SetChecked(s.sticky)
	controls.scale:SetText(ForeverUI.Scale.Get() .. L.CUSTOMIZEUI_PERCENT)
end
>>>>
<<<<
			local t = r[get](r)
			ForeverUI.SetAtlas(t, atlas, true)
====
			local t = r[get](r)
			if not t then return end
			ForeverUI.SetAtlas(t, atlas, true)
>>>>
