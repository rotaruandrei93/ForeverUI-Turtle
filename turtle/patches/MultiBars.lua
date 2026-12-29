<<<<
local LEFT_EDGE = -587.5          -- left edge of the main bar, from the screen center
local ROW_Y = 84                  -- above the reputation bar
====
local LEFT_EDGE = -590            -- so that bars 2 and 3 are centered, like the row under them
local ROW_Y = 81                  -- above the reputation bar
>>>>
<<<<
if type(_G["MainMenuBar_UnlockAB"]) == "function" then
====
-- 1.12's own layout pass moves these two whenever a bar, the pet or the reputation changes
hooksecurefunc("UIParent_ManageFramePositions", function()
	if laidOut then
		ForeverUI.Layout.Apply("multibarbottomleft")
		ForeverUI.Layout.Apply("multibarright")
	end
end)
if type(_G["MainMenuBar_UnlockAB"]) == "function" then
>>>>
<<<<
		label = SHOW_MULTIBAR2_TEXT, point = "BOTTOMLEFT", relativePoint = "BOTTOM", x = LEFT_EDGE + 606, y = ROW_Y },
====
		label = SHOW_MULTIBAR2_TEXT, point = "BOTTOMLEFT", relativePoint = "BOTTOM", x = LEFT_EDGE + 596, y = ROW_Y },
>>>>
<<<<
			if button.foreverBackground then button.foreverBackground:Hide() end
			if button.foreverSlot then button.foreverSlot:Hide() end
====
			-- These bars have no strip behind them to hide the square corners of the icons: the
			-- icon stays inside the button's frame, and an empty slot is dark like the main bar's
			local icon = _G[bar.prefix .. i .. "Icon"]
			for _, t in ipairs({ button.foreverBackground or false, button.foreverSlot or false, icon or false }) do
				if t then
					t:ClearAllPoints()
					t:SetPoint("TOPLEFT", button, "TOPLEFT", 3, -3)
					t:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", -3, 3)
				end
			end
			if icon then icon:SetTexCoord(0.06, 0.94, 0.06, 0.94) end
			local cooldown = _G[bar.prefix .. i .. "Cooldown"]
			if cooldown and icon then
				cooldown:ClearAllPoints()
				cooldown:SetAllPoints(icon)
			end
>>>>
