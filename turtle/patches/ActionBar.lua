<<<<
	-- Behind every element of the playing screen (levels 1 and up of the same strata): a cap
	-- never covers anything.
	cap:SetFrameStrata(holder:GetFrameStrata())
	cap:SetFrameLevel(0)
====
	-- In front of the ends of the row, as on camelot: the beak passes over the experience bar
	cap:SetFrameStrata(holder:GetFrameStrata())
	cap:SetFrameLevel(holder:GetFrameLevel() + 24)
>>>>
<<<<
page:SetFrameLevel(holder:GetFrameLevel() + 11)
====
page:SetFrameLevel(holder:GetFrameLevel() + 25)
>>>>
<<<<
		MainMenuBarPageNumber:SetAlpha(1)
====
		-- with its arrows on the page block, which stands in front of the gryphon
		MainMenuBarPageNumber:SetParent(page)
		MainMenuBarPageNumber:SetAlpha(1)
>>>>
<<<<
			button:SetWidth(17)
			button:SetHeight(14)
			-- 3.3.5 insets the 32 x 32 arrows by 6 and 7 px: kept on 17 x 14, they leave no
====
			button:SetParent(page)
			button:SetFrameLevel(page:GetFrameLevel() + 1)
			button:SetWidth(17)
			button:SetHeight(14)
			-- 3.3.5 insets the 32 x 32 arrows by 6 and 7 px: kept on 17 x 14, they leave no
>>>>
<<<<
local function capFits(cap, id, left)
====
local function capFits(cap, id, left)
	-- a setting (Options.lua)
	if ForeverUIDB and ForeverUIDB.hideGryphons then
		return false
	end
>>>>
