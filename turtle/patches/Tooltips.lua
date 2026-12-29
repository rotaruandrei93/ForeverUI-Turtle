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
