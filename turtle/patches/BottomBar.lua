<<<<
local MICRO_W, MICRO_H = 32, 40
====
-- (1.12: 36 wide, so that the art keeps its proportions at MICRO_ART_H)
local MICRO_W, MICRO_H = 36, 40
>>>>
<<<<
-- Camelot's 41 px art is stretched to fill it.
====
-- Camelot's art is 32 x 41: at this height it is 36 wide.
>>>>
<<<<
local MICRO_X, MICRO_Y = 116.5, 6
====
-- (MICRO_X is only a start: centerRow puts the middle of the row in the middle of the screen)
local MICRO_X, MICRO_Y = 116.5, 6
>>>>
<<<<
	{ name = "AchievementMicroButton", atlasSet = "achievements" },
====
>>>>
<<<<
	{ name = "LFDMicroButton", atlasSet = "groupfinder" },
====
>>>>
<<<<
			MicroButtonPortrait:SetHeight(MICRO_H - 14)
====
			MicroButtonPortrait:SetHeight(MICRO_ART_H - 14)
>>>>
<<<<
local function applyDefaultPositions()
====
local function centerRow()
	local bar = ForeverUI.ActionBarHolder
	if bar then
		MICRO_X = (bar:GetWidth() - BAR_OFFSET_X - bags:GetWidth() - BAGS_OFFSET_X) / 2
	end
end

local function applyDefaultPositions()
	centerRow()
	ForeverUI.Layout.SetDefaults("micromenu", "BOTTOM", "BOTTOM", MICRO_X, MICRO_Y)
>>>>
<<<<
		top = math.max(barTop, microTop, bagsTop),
====
		-- 3 lower: the images leave some air above and below the bars
		top = math.max(barTop, microTop, bagsTop) - 3,
>>>>
