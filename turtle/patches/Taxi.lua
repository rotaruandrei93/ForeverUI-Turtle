<<<<
	window = { 590, 608 },
====
	-- (as high as the window of what an NPC says, which it takes the place of)
	window = { 384, 444 },
>>>>
<<<<
	side = 580,                    -- camelot TAXI_MAP_WIDTH / HEIGHT
====
	side = 416, sideX = 374,       -- the client's image is 316 x 352
>>>>
<<<<
	local C = map and CAMELOT[map]
====
	-- Turtle's flight maps have places camelot's images do not show: the client's image stays
	local C = nil
>>>>
<<<<
				x, y = p.u * N.side, p.v * N.side
====
				x, y = p.u * N.sideX, p.v * N.side
>>>>
<<<<
local CAMELOT = {
....
}

local function place(r, ...)
====
local function place(r, ...)
>>>>
<<<<
	title:SetPoint("TOP", container, "TOP", 0, T[4])
	title:SetPoint("LEFT", container, "LEFT")
	title:SetPoint("RIGHT", container, "RIGHT")
====
	title:SetPoint("TOPLEFT", container, "TOPLEFT", 0, T[4])
	title:SetPoint("TOPRIGHT", container, "TOPRIGHT", 0, T[4])
>>>>
<<<<
	titleFrame = { 0, -1, 20, -5 },  -- TitleContainer without portrait, text at -5
====
	titleFrame = { 0, -1, 20, -4.5 },  -- TitleContainer without portrait, text at -5
>>>>
<<<<
	skin.map = map
====
	skin.map = map
	ForeverUI.ThemeWindows.Chart(map)
>>>>
<<<<
	minGap = 18,                 -- TAXI_BUTTON_MIN_DIST
====
	minGap = 13,                 -- TAXI_BUTTON_MIN_DIST, in the size of the map
>>>>
