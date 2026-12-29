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
		end
	end
end
====
		end
	end
	strip(bar)
end
>>>>
<<<<
local function layout(bar)
====
-- The strip of the main bar behind the buttons: it hides the square corners of the icons, and
-- all the bars look the same. A line between two buttons, as there.
local STRIP = 6                   -- the strip goes 6 past the buttons (4 on the right, 5 under)
local function strip(bar)
	local f = bar.frame
	if f.foreverStrip then return end
	local art = CreateFrame("Frame", nil, f)
	art:SetPoint("TOPLEFT", f, "TOPLEFT", -6, 6)
	art:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", 4, -5)
	art:SetFrameLevel(1)
	ForeverUI.SetBarFrameArt(art)
	f.foreverStrip = art
	for i = 1, BUTTON_COUNT do
		local button = _G[bar.prefix .. i]
		button:SetFrameLevel(4)
		if i > 1 then
			local divider
			if bar.vertical then
				-- the same three pieces, lying down
				divider = CreateFrame("Frame", nil, f)
				divider:SetFrameLevel(2)
				divider:SetHeight(12)
				divider:SetPoint("LEFT", button, "LEFT", 0, 0)
				divider:SetPoint("RIGHT", button, "RIGHT", 0, 0)
				divider:SetPoint("BOTTOM", button, "TOP", 0, -5)
				local left = divider:CreateTexture(nil, "ARTWORK")
				ForeverUI.SetAtlas(left, "ui-hud-actionbar-frame-divider-threeslice-edgeleft", true)
				left:SetWidth(14)
				left:SetPoint("TOPLEFT", divider, "TOPLEFT")
				left:SetPoint("BOTTOMLEFT", divider, "BOTTOMLEFT")
				local right = divider:CreateTexture(nil, "ARTWORK")
				ForeverUI.SetAtlas(right, "ui-hud-actionbar-frame-divider-threeslice-edgeright", true)
				right:SetWidth(14)
				right:SetPoint("TOPRIGHT", divider, "TOPRIGHT")
				right:SetPoint("BOTTOMRIGHT", divider, "BOTTOMRIGHT")
				local center = divider:CreateTexture(nil, "ARTWORK")
				ForeverUI.SetAtlas(center, "_ui-hud-actionbar-frame-divider-threeslice-center", true)
				center:SetPoint("TOPLEFT", left, "TOPRIGHT")
				center:SetPoint("BOTTOMRIGHT", right, "BOTTOMLEFT")
			else
				divider = ForeverUI.CreateDivider(f, 2)
				divider:SetPoint("TOP", button, "TOP", 0, 0)
				divider:SetPoint("BOTTOM", button, "BOTTOM", 0, 0)
				divider:SetPoint("RIGHT", button, "LEFT", 5, 0)
			end
		end
	end
end

local function layout(bar)
>>>>
<<<<
			lastLift = 45 + ROW_SPACING
====
			lastLift = bottomTop + ROW_SPACING - STACK_Y
>>>>
<<<<
local lastLift = 0
====
-- Bars 2 and 3 in their default place: together exactly as wide as the row under them (main
-- bar, menu, bags), right above the experience and reputation bars.
local STACK_Y = 84                -- where the stance and pet bars stand without them
local bottomTop = STACK_Y         -- top of the strip of bars 2 and 3
local function fitBottom()
	local row = ForeverUI.BottomRow
	if not row then return end
	local base = row.top
	for id, f in pairs({ experiencebar = ForeverUI.ExperienceBar, reputationbar = ForeverUI.ReputationBar }) do
		if f:IsShown() and ForeverUI.Layout.IsDefault(id) then base = base + f:GetHeight() end
	end
	-- 3: the images of the two strips touch
	local scale = (row.right - row.left) / (2 * LENGTH + 3)
	local y = base + 1 + 5 * scale
	bottomTop = y + (45 + STRIP) * scale
	for k = 1, 2 do
		local bar = M.bars[k]
		local fixed = ForeverUI.Layout.IsDefault(bar.id)
		bar.x = k == 1 and row.left or row.right - LENGTH * scale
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
	high = high - STRIP
	local low = 0
	if gryphon and gryphon:IsShown() and top(gryphon) then
>>>>
<<<<
local RIGHT_GAP = 5               -- between the two right bars
====
local RIGHT_GAP = 3               -- between the two right bars: their strips touch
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
			local left = (f:GetLeft() - STRIP) * k2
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
