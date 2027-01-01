<<<<
	cardH = 69, corner = 9, textH = 13, textX = 10, textY = -6, rowGap = 6, wordGap = 10,
====
	-- two lines a player instead of three: twice as many in view
	cardH = 34, corner = 9, textH = 13, textX = 10, textY = -3, rowGap = 2, wordGap = 6,
	guildW = 170, sideW = 145,
>>>>
<<<<
	-- centres of rows 2 and 3, to bound class and guild to the right edge
	local y2 = P.textY - P.textH - P.rowGap
	local y3 = y2 - P.textH - P.rowGap
	l.name = text()
	l.name:SetPoint("TOPLEFT", l, "TOPLEFT", P.textX, P.textY)
	l.name:SetPoint("TOPRIGHT", l, "TOPRIGHT", 0, P.textY)
	l.level = text(white)
	l.level:SetPoint("TOPLEFT", l.name, "BOTTOMLEFT", 0, -P.rowGap)
	l.race = text(white)
	l.race:SetPoint("LEFT", l.level, "RIGHT", P.wordGap, 0)
	l.className = text(white)
	l.className:SetPoint("LEFT", l.race, "RIGHT", P.wordGap, 0)
	l.className:SetPoint("RIGHT", l, "TOPRIGHT", 0, y2 - P.textH / 2)
	l.variable = text(gray)
	l.variable:SetPoint("TOPLEFT", l.level, "BOTTOMLEFT", 0, -P.rowGap)
	l.guild = text(gray)
	l.guild:SetPoint("LEFT", l.variable, "RIGHT", P.wordGap, 0)
	l.guild:SetPoint("RIGHT", l, "TOPRIGHT", 0, y3 - P.textH / 2)
====
	-- line 1: name, guild on the right; line 2: level, race, class, zone on the right
	local y2 = P.textY - P.textH - P.rowGap
	l.guild = text(gray)
	l.guild:SetWidth(P.guildW)
	l.guild:SetJustifyH("RIGHT")
	l.guild:SetPoint("TOPRIGHT", l, "TOPRIGHT", -P.textX, P.textY)
	l.variable = text(gray)
	l.variable:SetWidth(P.sideW)
	l.variable:SetJustifyH("RIGHT")
	l.variable:SetPoint("TOPRIGHT", l, "TOPRIGHT", -P.textX, y2)
	l.name = text()
	l.name:SetPoint("TOPLEFT", l, "TOPLEFT", P.textX, P.textY)
	l.name:SetPoint("RIGHT", l.guild, "LEFT", -P.wordGap, 0)
	l.level = text(white)
	l.level:SetPoint("TOPLEFT", l, "TOPLEFT", P.textX, y2)
	l.race = text(white)
	l.race:SetPoint("LEFT", l.level, "RIGHT", P.wordGap, 0)
	l.className = text(white)
	l.className:SetPoint("LEFT", l.race, "RIGHT", P.wordGap, 0)
	l.className:SetPoint("RIGHT", l.variable, "LEFT", -P.wordGap, 0)
>>>>
<<<<
	if isTruncated(l.variable) or isTruncated(l.level) or isTruncated(l.name) then
		l.tooltipFrame = { name, levelText(level), zone }
====
	if isTruncated(l.variable) or isTruncated(l.guild) or isTruncated(l.name)
		or isTruncated(l.className) then
		l.tooltipFrame = { name .. (guild and guild ~= "" and " <" .. guild .. ">" or ""),
			levelText(level) .. " " .. (race or "") .. " " .. (className or ""), zone }
>>>>
<<<<
	buttonBottom = 4, buttonRight = -6, refreshW = 85, buttonW = 120,
====
	-- (as wide together as the field above them)
	buttonBottom = 4, buttonRight = -12, refreshW = 97, buttonW = 134,
>>>>
