<<<<
		text:SetPoint("TOPLEFT", dd, "TOPLEFT", S.text[1], textY)
		text:SetPoint("TOPRIGHT", arrow, "LEFT", 0, 0)
====
		-- one height for both ends: 1.12 takes the last of two that differ
		text:SetPoint("LEFT", dd, "LEFT", S.text[1], 0)
		text:SetPoint("RIGHT", dd, "RIGHT", (S.arrow[1] - 27) * k, 0)
>>>>
<<<<
				if col == 1 then
					t:SetPoint("LEFT", r, "LEFT")
....
					t:SetPoint("BOTTOM", r, "BOTTOM", 0, b)
				end
====
				-- by two corners: nothing left for the client to choose between
				local x1 = col == 1 and { "LEFT", 0 } or col == 2 and { "LEFT", g } or { "RIGHT", -dr }
				local x2 = col == 1 and { "LEFT", g } or col == 2 and { "RIGHT", -dr } or { "RIGHT", 0 }
				local y1 = row == 1 and { "TOP", 0 } or row == 2 and { "TOP", -h } or { "BOTTOM", b }
				local y2 = row == 1 and { "TOP", -h } or row == 2 and { "BOTTOM", b } or { "BOTTOM", 0 }
				t:SetPoint("TOPLEFT", r, y1[1] .. x1[1], x1[2], y1[2])
				t:SetPoint("BOTTOMRIGHT", r, y2[1] .. x2[1], x2[2], y2[2])
>>>>
<<<<
	title:SetPoint("TOP", banner, "TOP", 0, T.textY)
====
	-- the middle of the window, not of the room between the portrait and the close button
	title:SetPoint("TOP", banner, "TOP", -(T.x1 + T.x2) / 2, T.textY)
>>>>
<<<<
	title = { x1 = 58, x2 = -24, y = -1, h = 20, textY = -5 },
====
	title = { x1 = 58, x2 = -24, y = -1, h = 20, textY = -4.5 },
>>>>
<<<<
	texture:SetTexture(e[1])
	texture:SetTexCoord(e[2], e[3], e[4], e[5])
	if size then
		texture:SetWidth(e[6])
		texture:SetHeight(e[7])
	end
	return e
====
	texture:SetTexture(e[1])
	texture:SetTexCoord(e[2], e[3], e[4], e[5])
	if size then
		texture:SetWidth(e[6])
		texture:SetHeight(e[7])
	end
	ForeverUI.ThemeWindows.Took(texture, name)
	return e
>>>>
<<<<
	f:SetPoint("TOP", parent, "TOP", 0, 11)
	local g = f:CreateTexture(nil, "ARTWORK")
====
	f:SetPoint("TOP", parent, "TOP", 0, 11)
	-- over the edge a theme lays on the dialog (ThemeWindows.lua)
	-- (each time: the client lifts a window that is shown and puts what is in it right over it,
	-- so the edge, which counts anew as well, lay over the title)
	local function level() f:SetFrameLevel(parent:GetFrameLevel() + 11) end
	level()
	f:SetScript("OnShow", level)
	local g = f:CreateTexture(nil, "ARTWORK")
>>>>
<<<<
	h:SetTexCoord(0, 0.625, 0, 0.6875)
====
	h:SetTexture(PANEL .. "Highlight")        -- (through the function that knows the theme)
	h:SetTexCoord(0, 0.625, 0, 0.6875)
>>>>
<<<<
		t:SetVertexColor(g[1], g[2], g[3])
====
		ForeverUI.ThemeWindows.Outline(t, g[1], g[2], g[3])
>>>>
<<<<
		t:SetVertexColor(c.r, c.g, c.b)
====
		ForeverUI.ThemeWindows.Outline(t, c.r, c.g, c.b)
>>>>
