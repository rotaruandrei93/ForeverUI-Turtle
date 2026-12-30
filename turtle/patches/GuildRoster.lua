<<<<
	absent = "Interface" .. SEP .. "FriendsFrame" .. SEP .. "StatusIcon-Away",
	busy = "Interface" .. SEP .. "FriendsFrame" .. SEP .. "StatusIcon-DnD",
====
	absent = "Interface\\AddOns\\ForeverUI\\art\\status\\Away",
	busy = "Interface\\AddOns\\ForeverUI\\art\\status\\DnD",
>>>>
<<<<
local P = {
====
-- wide enough for the word in the header, which the 40 px of the original cut
local LEVEL_W = ({ enUS = 54, enGB = 54, ruRU = 68 })[GetLocale()] or 60

local P = {
>>>>
<<<<
	columns = { { "LEVEL", 40, "level" }, { "CLASS", 45, "class" }, { "NAME", 100, "name" },
		{ "ZONE", 100, "zone" }, { "RANK", 85, "rank" }, { "LABEL_NOTE", 0, "note" } },
====
	-- (Level and Class: room for their words; Zone 124: 1.12's longest names)
	columns = { { "LEVEL", LEVEL_W, "level" }, { "CLASS", 48, "class" }, { "NAME", 100, "name" },
		{ "ZONE", 124, "zone" }, { "RANK", 85, "rank" }, { "LABEL_NOTE", 0, "note" } },
>>>>
<<<<
	nameW = 95, zoneW = 90, rankW = 80,
====
	nameW = 95, zoneW = 114, rankW = 80,
>>>>
<<<<
	l.className:SetPoint("LEFT", l, "LEFT", 52, 0)
====
	l.className:SetPoint("LEFT", l, "LEFT", LEVEL_W + 13, 0)
>>>>
<<<<
	nf:SetPoint("LEFT", l.className, "RIGHT", 18, 0)
====
	nf:SetPoint("LEFT", l.className, "RIGHT", 20, 0)
>>>>
<<<<
	title:SetPoint("TOP", skin, "TOP", 0, -6)
====
	title:SetPoint("TOP", skin, "TOP", 0, -5.5)
>>>>
<<<<
	Gu.totals:SetJustifyH("RIGHT")
====
	Gu.totals:SetJustifyH("RIGHT")
	Gu.totals:SetWidth(320)
>>>>
