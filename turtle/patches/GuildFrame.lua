<<<<
	host:SetFrameLevel(S.frame:GetFrameLevel() + 19)
====
	host:SetFrameLevel(S.frame:GetFrameLevel() + 19)
	-- while the guild's tabard is not known the window keeps its own portrait
	host:Hide()
	G.portraitHost = host
>>>>
<<<<
		resize(true)
		S.frame.portrait:Hide()
====
		resize(true)
>>>>
<<<<
	local p = G.portrait
	if background then
====
	local p = G.portrait
	if not p then return end
	if background then G.portraitHost:Show() else G.portraitHost:Hide() end
	if S.frame.portrait then
		if background and G.portraitHost:IsVisible() then S.frame.portrait:Hide() else S.frame.portrait:Show() end
	end
	if background then
>>>>
<<<<
	banner:SetPoint("TOPLEFT", e, "TOPLEFT", 6, -11)
====
	banner:SetPoint("TOPLEFT", e, "TOPLEFT", 8, -11)
>>>>
<<<<
	emblem:SetPoint("CENTER", e, "TOPLEFT", 32, -31)
====
	emblem:SetPoint("CENTER", e, "TOPLEFT", 34, -31)
>>>>
<<<<
	bannerBorder:SetPoint("TOPLEFT", e, "TOPLEFT", 6, -11)
====
	bannerBorder:SetPoint("TOPLEFT", e, "TOPLEFT", 8, -11)
>>>>
<<<<
	entry = { h = 68, y = -4 },
====
	-- (below the round picture in the corner of the window)
	entry = { h = 68, y = -34 },
>>>>
