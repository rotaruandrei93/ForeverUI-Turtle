<<<<
	infoW = 270, newsW = 316, newsX = -4,
====
	-- 1.12 keeps no guild event log: the information takes the whole width
	infoW = 612, newsW = 316, newsX = -4,
>>>>
<<<<
	textX = 14, textW = 246, motdH = 46, gap = 12,
====
	textX = 14, textW = 580, motdH = 46, gap = 12,
>>>>
<<<<
	I.noNews:SetText(L.GUILD_NO_EVENTS)
====
	I.noNews:SetText(L.GUILD_NO_EVENTS)
	news:Hide()
>>>>
