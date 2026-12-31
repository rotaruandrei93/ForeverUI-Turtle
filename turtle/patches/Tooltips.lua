<<<<
	local f = EnumerateFrames()
	while f do
		if not f.foreverNineSlice and f:GetObjectType() == "GameTooltip"
			and not EXCLUDED[f:GetName() or ""] and hasClientBackground(f) then
			T.Skin(f)
		end
		f = EnumerateFrames(f)
	end
====
	for _, name in ipairs({ "GameTooltip", "ItemRefTooltip", "ShoppingTooltip1", "ShoppingTooltip2", "WorldMapTooltip",
		"ItemRefShoppingTooltip1", "ItemRefShoppingTooltip2", "AtlasLootTooltip" }) do
		local f = _G[name]
		if f and not f.foreverNineSlice and f:GetObjectType() == "GameTooltip" and hasClientBackground(f) then
			T.Skin(f)
		end
	end
>>>>
<<<<
local CLOSE_BUTTON = { side = 24, x = 2, y = 2 }
====
-- (here inside the edge, in the room the client keeps free at the right: over the corner it cut the metal)
local CLOSE_BUTTON = { side = 20, x = -4, y = -4 }
>>>>
<<<<
hooksecurefunc("GameTooltip_ShowCompareItem", T.Compare)
====
hooksecurefunc("GameTooltip_ShowCompareItem", T.Compare)
-- the client sets a price in from the lines above it
if type(SetTooltipMoney) == "function" then
	hooksecurefunc("SetTooltipMoney", function(tip)
		local money = tip and tip.GetName and tip:GetName() and _G[tip:GetName() .. "MoneyFrame"]
		if not money or not money:IsShown() then return end
		local point, line, at, x, y = money:GetPoint(1)
		if point == "LEFT" and at == "LEFT" and x and x > 0 then
			money:ClearAllPoints()
			money:SetPoint("LEFT", line, "LEFT", 0, y or 0)
		end
	end)
end
>>>>
<<<<
	tooltipFrame.foreverNineSlice = p

====
	tooltipFrame.foreverNineSlice = p
	ForeverUI.ThemeWindows.Thin(tooltipFrame, 0.8)

>>>>
<<<<
	if not p or not r then return end
====
	if not p or not r then return end
	if not center then
		tooltipFrame.foreverSaid = { r, g, b, a }
		r, g, b = ForeverUI.ThemeWindows.TipLine(r, g, b)
	end
>>>>
<<<<
function T.Skin(tooltipFrame)
====
T.Tint = applyTint
function T.Skin(tooltipFrame)
>>>>
<<<<
			t:SetVertexColor(r, g, b, a or 1)
		end
====
			-- the line in an item's quality keeps its color in dark mode and in every theme
			local dark = not center and ForeverUI.DarkMode
			if dark then dark.Says(t, r, g, b) end
			t:SetVertexColor(r, g, b, a or 1)
			if dark and not t.foreverKeep then dark.Now(t) end
		end
>>>>
