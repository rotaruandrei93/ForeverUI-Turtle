<<<<
-- The button arrow goes back to rest when the list closes
====
-- 1.12 only checks the bottom and the right of the screen, so a long list (the zones of a
-- continent) opened upward runs off the top. Every list is moved back inside, and one taller
-- than the screen is made smaller.
hooksecurefunc("ToggleDropDownMenu", function(level)
	local list = _G["DropDownList" .. (level or 1)]
	if not list or not list:IsShown() then
		return
	end
	local screen = UIParent:GetEffectiveScale()
	local screenW, screenH = UIParent:GetWidth() * screen, UIParent:GetHeight() * screen
	local height = list:GetHeight() * list:GetEffectiveScale()
	if height > screenH then
		list:SetScale(list:GetScale() * screenH / height)
	end
	local scale = list:GetEffectiveScale()
	local left, top = list:GetLeft(), list:GetTop()
	if not left or not top then
		return
	end
	local w, h = screenW / scale, screenH / scale
	local x = math.max(0, math.min(left, w - list:GetWidth()))
	local y = math.min(h, math.max(top, list:GetHeight()))
	if math.abs(x - left) > 0.5 or math.abs(y - top) > 0.5 then
		list:ClearAllPoints()
		list:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", x, y)
	end
end)

-- The button arrow goes back to rest when the list closes
>>>>
<<<<
	list.foreverSlices = slices

====
	list.foreverSlices = slices
	ForeverUI.ThemeWindows.Thin(list, 0)

>>>>
<<<<
	if opener.foreverFloor and list.foreverContent then
====
	-- (and one that is opened by an arrow alone, without a box, has nothing to be as wide as: Outfitter)
	if (opener.foreverFloor or wantedValue < 80) and list.foreverContent then
>>>>
