<<<<
	host:SetFrameLevel(S.frame:GetFrameLevel() + 19)
====
	host:SetFrameLevel(S.frame:GetFrameLevel() + 19)
	-- (the tabard is on the banner beside the guild's name; the window keeps its own portrait, not the same twice)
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
<<<<
	local emblem = e:CreateTexture(nil, "ARTWORK")
====
	-- (a layer above the cloth: in one layer the client is free to lay the cloth over it)
	local emblem = e:CreateTexture(nil, "OVERLAY")
>>>>
