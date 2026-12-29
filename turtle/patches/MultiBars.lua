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
			lastLift = 45 + ROW_SPACING
====
			lastLift = bottomTop + ROW_SPACING - STACK_Y
>>>>
<<<<
local lastLift = 0
====
-- Bars 2 and 3 in their default place, as on camelot: apart by GROUP_GAP and a little inside
-- both ends of the row under them (main bar, menu, bags), above the experience and reputation
-- bars. The row is shorter here (fewer menu buttons), so the bars are made a little smaller.
local GROUP_GAP = 22
local ROW_INSET = 24
local STACK_Y = 84                -- where the stance and pet bars stand without them
local bottomTop = STACK_Y         -- top of bars 2 and 3
local function fitBottom()
	local row = ForeverUI.BottomRow
	if not row then return end
	local base = row.top
	for id, f in pairs({ experiencebar = ForeverUI.ExperienceBar, reputationbar = ForeverUI.ReputationBar }) do
		if f:IsShown() and ForeverUI.Layout.IsDefault(id) then base = base + f:GetHeight() end
	end
	local scale = math.min(1, (row.right - row.left - 2 * ROW_INSET) / (2 * LENGTH + GROUP_GAP))
	local middle = (row.left + row.right) / 2
	local y = base + 8
	bottomTop = y + 45 * scale
	for k = 1, 2 do
		local bar = M.bars[k]
		local fixed = ForeverUI.Layout.IsDefault(bar.id)
		bar.x = k == 1 and middle - (GROUP_GAP / 2 + LENGTH) * scale or middle + GROUP_GAP / 2 * scale
		ForeverUI.Layout.SetDefaults(bar.id, bar.point, bar.relativePoint, bar.x / scale, y / scale)
		ForeverUI.Layout.SetBaseScale(bar.id, fixed and scale or 1)
	end
end

local lastLift = 0
>>>>
<<<<
	local low = 0
	if gryphon and gryphon:IsShown() and top(gryphon) then
====
	-- and under the coordinates
	local coords = ForeverUI.Minimap and ForeverUI.Minimap.coords
	if coords and coords:IsVisible() and ForeverUI.Layout.IsDefault("minimap") and coords:GetBottom() then
		high = math.min(high, coords:GetBottom() * coords:GetEffectiveScale() / UIParent:GetEffectiveScale() - 2)
	end
	local low = 0
	if gryphon and gryphon:IsShown() and top(gryphon) then
>>>>
<<<<
	if ForeverUI.StanceBar and ForeverUI.StanceBar.PlaceDefault then ForeverUI.StanceBar.PlaceDefault() end
====
	fitBottom()
	if ForeverUI.StanceBar and ForeverUI.StanceBar.PlaceDefault then ForeverUI.StanceBar.PlaceDefault() end
>>>>
<<<<
local laidOut = false
local function setup()
	if laidOut or InCombatLockdown() then return end
	laidOut = true
====
-- Left edge of the right bars in UIParent units, nil without one at the right edge (bags)
function M.RightEdge()
	local edge
	for k = 3, 4 do
		local f = M.bars[k].frame
		if f:IsVisible() and f:GetLeft() then
			local k2 = f:GetEffectiveScale() / UIParent:GetEffectiveScale()
			local left = f:GetLeft() * k2
			if left > UIParent:GetRight() * 0.75 and (not edge or left < edge) then edge = left end
		end
	end
	return edge
end

local laidOut = false
local function setup()
	if laidOut or InCombatLockdown() then return end
	laidOut = true
	for _, f in ipairs({ ForeverUI.ExperienceBar, ForeverUI.ReputationBar }) do
		f:HookScript("OnShow", M.Restack)
		f:HookScript("OnHide", M.Restack)
	end
>>>>
<<<<
			if button.foreverSlot then button.foreverSlot:Hide() end
====
			if button.foreverSlot then button.foreverSlot:Hide() end
			-- nothing behind the slot hides the square corners of the icon: it stays inside the
			-- cut corners of the frame
			local icon = _G[bar.prefix .. i .. "Icon"]
			if icon then
				icon:ClearAllPoints()
				icon:SetPoint("TOPLEFT", button, "TOPLEFT", 2, -2)
				icon:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", -3, 3)
			end
>>>>
