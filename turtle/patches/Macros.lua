<<<<
	local grid = MacroButtonScrollFrame
	place(grid, "TOPLEFT", f, "TOPLEFT", G.x, G.y)
....
		place(MacroButton1, "TOPLEFT", MacroButtonContainer, "TOPLEFT", G.margin + (hasBar and 0 or centerOffset), -G.margin)
	end)
====
	-- 1.12 has 18 macros a tab, without scrolling: the grid is centered in the inset
	local gridWidth = G.perRow * N.macroButton + (G.perRow - 1) * G.gap
	local gridX = (N.frameBox[1] + N.window[1] + N.frameBox[3] - gridWidth) / 2
	for i = 1, 18 do
		local b = _G["MacroButton" .. i]
		if b then
			b:ClearAllPoints()
			if i == 1 then
				b:SetPoint("TOPLEFT", f, "TOPLEFT", gridX, G.y - G.margin)
			elseif math.fmod(i - 1, G.perRow) == 0 then
				b:SetPoint("TOP", _G["MacroButton" .. (i - G.perRow)], "BOTTOM", 0, -G.gap)
			else
				b:SetPoint("LEFT", _G["MacroButton" .. (i - 1)], "RIGHT", G.gap, 0)
			end
		end
	end
>>>>
<<<<
	M.SkinChoice()
end
====
	-- the icon picker stays the client's (Turtle added a search to it), beside the window
	if MacroPopupFrame then
		place(MacroPopupFrame, "TOPLEFT", f, "TOPRIGHT", 0, 0)
	end
end
>>>>
<<<<
		FauxScrollFrame_OnVerticalScroll(scroll, rowLine * MACRO_ICON_ROW_HEIGHT, MACRO_ICON_ROW_HEIGHT, nil)
====
		_G[scroll:GetName() .. "ScrollBar"]:SetValue(rowLine * MACRO_ICON_ROW_HEIGHT)
>>>>
<<<<
	ForeverUI.Tooltips.Skin(MacroFrameTextBackground)
====
	-- Turtle's text box is taller (118) and ran over the buttons: 3.3.5's height, which leaves
	-- the letter count its line below
	MacroFrameTextBackground:SetHeight(95)
	MacroFrameScrollFrame:SetHeight(85)
	MacroFrameText:SetHeight(80)
	ForeverUI.Tooltips.Skin(MacroFrameTextBackground)
>>>>
