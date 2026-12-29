<<<<
	LootSlot(card.slot)
end
====
	-- the client loots by itself on a click of a LootButton
end
>>>>
<<<<
	local item = CreateFrame("Button", "ForeverUILootItem" .. i, card, "ItemButtonTemplate")
====
	local item = CreateFrame("LootButton", "ForeverUILootItem" .. i, card, "ItemButtonTemplate")
>>>>
<<<<
	local isCoin, isItem = LootSlotIsCoin(slot), LootSlotIsItem(slot)
====
	card.item:SetID(slot)
	card.item:SetSlot(slot)
	local isCoin, isItem = LootSlotIsCoin(slot), LootSlotIsItem(slot)
>>>>
<<<<
	if GetCVar("lootUnderMouse") == "1" then
====
	if LOOT_WINDOW_AT_CURSOR == "1" then
>>>>
<<<<
	hooksecurefunc("LootFrame_Show", P.Open)
====
	LootFrame:HookScript("OnShow", P.Open)
>>>>
<<<<
	title:SetPoint("LEFT", container, "LEFT")
====
	-- the middle of the window, not of the room between the portrait and the close button
	title:SetPoint("LEFT", container, "LEFT", -(T[1] + T[3]), 0)
>>>>
