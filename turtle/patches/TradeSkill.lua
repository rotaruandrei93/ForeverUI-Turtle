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
<<<<
	SetPortraitToTexture(F.icon, GetTradeSkillIcon(id))
	local outline = RESULT_OUTLINE[q]
	if outline then
		atlas(F.outline, "auctionhouse-itemicon-border-" .. outline)
====
	-- a square icon in the reagents' square frame: 1.12 does not round every icon, and the
	-- round border of the original then lies across it
	F.icon:SetTexture(GetTradeSkillIcon(id))
	local outline = REAGENT_OUTLINE[q] or REAGENT_OUTLINE[1]
	if outline then
		atlas(F.outline, outline, true)
>>>>
<<<<
	F.outline:SetWidth(Rs.outline) F.outline:SetHeight(Rs.outline)
	F.outline:SetPoint("CENTER", result, "CENTER", 0, 0)
====
	F.outline:SetPoint("TOPLEFT", F.icon, "TOPLEFT", -7, 6)
	F.outline:SetPoint("BOTTOMRIGHT", F.icon, "BOTTOMRIGHT", 6, -7)
>>>>
<<<<
	atlas(glow, "auctionhouse-itemicon-border-white", true)
	glow:SetWidth(Rs.glow) glow:SetHeight(Rs.glow)
====
	glow:SetTexture("Interface\\Buttons\\ButtonHilight-Square")
	glow:SetWidth(Rs.icon) glow:SetHeight(Rs.icon)
>>>>
<<<<
	atlas(linkIcon, "common-icon-chatlink", true)
	linkIcon:SetWidth(Ln.icon) linkIcon:SetHeight(Ln.icon)
====
	-- a plain bubble, without the arrow of camelot's icon; its art has a black ground: added
	atlas(linkIcon, "communities-icon-chat", true)
	linkIcon:SetBlendMode("ADD")
	linkIcon:SetWidth(20) linkIcon:SetHeight(20)
>>>>
<<<<
	result = { 28, -28, 47, icon = 53, outline = 68, glow = 66, count = { -4, 1 } },
	name = { 14, 17 },
====
	-- as large as a reagent's
	result = { 21, -28, 37, icon = 37, outline = 47, glow = 37, count = { -4, 1 } },
	name = { 10, 11 },
>>>>
<<<<
-- After TradeSkillFrame_Update: title, portrait, rank, list. Below 75 skill (unless linked),
====
-- ClassicAPI puts a link button and the name of a linked profession's owner beside the client's
-- title, which lies unseen under ours; the window has both of its own. They are made when the
-- client's window is loaded, before or after us, and placed anew with every title
local function doubles()
	for _, name in ipairs({ "TradeSkillFrameLinkButton", "TradeSkillFrameLinkNameButton" }) do
		local b = _G[name]
		if b and not b.foreverSuppressed then
			ForeverUI.Suppress(b)
			b:EnableMouse(false)
			b:SetAlpha(0)
		end
	end
end

-- After TradeSkillFrame_Update: title, portrait, rank, list. Below 75 skill (unless linked),
>>>>
<<<<
	local linked, player = IsTradeSkillLinked()
====
	doubles()
	local linked, player = IsTradeSkillLinked()
>>>>
