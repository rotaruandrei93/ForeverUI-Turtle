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
