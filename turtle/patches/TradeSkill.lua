<<<<
	local icon = name and GetSpellTexture(name)
====
	local icon = name and ForeverUI.SpellIcon(name)
>>>>
<<<<
	["trade_mining"] = { map = "profession-background-card-mining", rank = "mining" },
====
	["trade_mining"] = { map = "profession-background-card-mining", rank = "mining" },
	["spell_fire_flameblades"] = { map = "profession-background-card-mining", rank = "mining" },
	["inv_jewelry_necklace_11"] = { rank = "jewelcrafting" },
>>>>
<<<<
			elseif not (M.skillUpsOnly and kind == "trivial") then
====
			elseif not (M.skillUpsOnly and kind == "trivial") and not (M.makeableOnly and (numCraftable or 0) == 0)
				and (not M.query or string.find(string.lower(name), M.query, 1, true)) then
>>>>
<<<<
	if M.skillUpsOnly then
		local keep = {}
====
	if M.skillUpsOnly or M.makeableOnly or M.query then
		local keep = {}
>>>>
<<<<
		info.checked = truthy(TradeSkillFrameAvailableFilterCheckButton:GetChecked())
		info.keepShownOnClick = 1
		info.func = function()
....
		end
====
		info.checked = M.makeableOnly
		info.keepShownOnClick = 1
		info.func = function()
			M.makeableOnly = not M.makeableOnly
			M.UpdateList()
		end
>>>>
<<<<
	TradeSkillFrameDummyString:SetAlpha(0)
====
>>>>
<<<<
	for _, c in ipairs({ TradeSkillLinkButton, TradeSkillFrameAvailableFilterCheckButton, TradeSkillRankFrame,
		TradeSkillFrameEditBox, TradeSkillExpandButtonFrame, TradeSkillInvSlotDropDown, TradeSkillSubClassDropDown,
====
	for _, c in ipairs({ TradeSkillRankFrame, TradeSkillSearchBox or TradeSkillRankFrame,
		TradeSkillMatsCheckButton or TradeSkillRankFrame, TradeSkillSkillCheckButton or TradeSkillRankFrame,
		TradeSkillExpandButtonFrame, TradeSkillInvSlotDropDown, TradeSkillSubClassDropDown,
>>>>
<<<<
	local search = truthy(linked) or (rank or 0) >= 75
====
	local search = true
>>>>
<<<<
		SetTradeSkillItemNameFilter(t)
====
		-- 1.12 filters no recipe by name: the list does it here
		M.query = t ~= "" and string.lower(t) or nil
		skin.offset = 0
		M.UpdateList()
>>>>
<<<<
		if c then ForeverUI.Suppress(c) end
====
		if c then
			ForeverUI.Suppress(c)
			-- the client shows some of them again: out of the screen for good
			c:ClearAllPoints()
			c:SetPoint("TOPRIGHT", UIParent, "TOPLEFT", -3000, 3000)
		end
>>>>
