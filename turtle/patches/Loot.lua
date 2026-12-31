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
	title:ClearAllPoints()
	title:SetPoint("TOPLEFT", container, "TOPLEFT", -(T[1] + T[3]), T[5])
>>>>
<<<<
	title:SetPoint("RIGHT", container, "RIGHT")
====
	title:SetPoint("TOPRIGHT", container, "TOPRIGHT", 0, T[5])
>>>>
<<<<
	title = { 30, -1, -24, 20, -5 },               -- TitleContainer, its text at TOP (0, -5)
====
	title = { 30, -1, -24, 20, -4.5 },               -- TitleContainer, its text at TOP (0, -5)
>>>>
<<<<
close:SetScript("OnClick", function() HideUIPanel(LootFrame) end)
====
-- (Loot and loot council addons hide the client's frame behind its back, without its OnHide: then
-- there is nothing to hide any more, and this window and the loot stayed open)
close:SetScript("OnClick", function() P.Leave() end)
>>>>
<<<<
panel:SetScript("OnHide", function()
====
-- all of it: the client's frame, the loot itself, the master looter's menu and this window
function P.Leave()
	local list = _G["DropDownList1"]
	if list and list:IsShown() and UIDROPDOWNMENU_OPEN_MENU == GroupLootDropDown then CloseDropDownMenus() end
	StaticPopup_Hide("CONFIRM_LOOT_DISTRIBUTION")
	HideUIPanel(LootFrame)
	if LootFrame:IsShown() then LootFrame:Hide() end
	if P.open then
		P.open = nil
		CloseLoot()
	end
	P.Close()
end
-- Esc closes it as well when the client's frame is gone
table.insert(UISpecialFrames, "ForeverUILootFrame")

panel:SetScript("OnHide", function()
	if P.open and not LootFrame:IsShown() then
		P.open = nil
		CloseLoot()
	end
>>>>
<<<<
	panel:SetAlpha(0)
	panel:Show()
====
	panel:SetAlpha(0)
	P.open = true
	panel:Show()
>>>>
<<<<
events:RegisterEvent("LOOT_SLOT_CLEARED")
====
events:RegisterEvent("LOOT_CLOSED")
events:RegisterEvent("LOOT_SLOT_CLEARED")
>>>>
<<<<
	if event == "UPDATE_MASTER_LOOT_LIST" then
====
	if event == "LOOT_CLOSED" then
		P.open = nil
		P.Close()
		return
	end
	if event == "UPDATE_MASTER_LOOT_LIST" then
>>>>
<<<<
	card.nameFrame, card.highlight, card.pushed = nameFrame, highlight, pushed
====
	card.nameFrame, card.highlight, card.pushed, card.border = nameFrame, highlight, pushed, border
>>>>
<<<<
	local count = _G[card.item:GetName() .. "Count"]
====
	-- (a theme's frame around it, ThemeHud.lua)
	card.color, card.coin = c, isCoin
	if ForeverUI.ThemeWindows then ForeverUI.ThemeWindows.Card(card) end
	local count = _G[card.item:GetName() .. "Count"]
>>>>
