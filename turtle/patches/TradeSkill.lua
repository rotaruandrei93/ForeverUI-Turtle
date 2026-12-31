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
<<<<
local function onNextFrame(self)
	self:SetScript("OnUpdate", nil)
	M.busy = nil
====
local function onNextFrame(self)
	-- (what comes in frame after frame is taken together, ten times a second)
	if GetTime() - (M.last or 0) < 0.1 then return end
	self:SetScript("OnUpdate", nil)
	M.busy = nil
>>>>
<<<<
	if M.busy then
		M.pending = true
		return
	end
	M.busy = true
	refresher:SetScript("OnUpdate", onNextFrame)
	M.Update()
end
====
	-- (while the client opens the window: once, at the end)
	if M.busy or M.opening == GetTime() then
		M.pending = true
		return
	end
	M.busy = true
	M.last = GetTime()
	refresher:SetScript("OnUpdate", onNextFrame)
	M.Update()
end

-- What made the first look at a profession slow is done beforehand: the client's part is loaded and the
-- rows are made behind the loading screen, the large pictures are read one by one while the book is open.
local warm = CreateFrame("Frame")
warm:RegisterEvent("PLAYER_ENTERING_WORLD")
_M.SetScript(warm, "OnEvent", function(self)
	self:UnregisterEvent("PLAYER_ENTERING_WORLD")
	for _, name in ipairs({ "Blizzard_TradeSkillUI", "Blizzard_CraftUI" }) do
		if not IsAddOnLoaded(name) then pcall(LoadAddOn, name) end
	end
	local h = M.skin
	if not h then return end
	for n = _len(h.recipes) + 1, 24 do
		h.recipes[n] = createRecipe(n)
		h.recipes[n]:Hide()
	end
	for n = _len(h.categories) + 1, 6 do
		h.categories[n] = createCategory(n)
		h.categories[n]:Hide()
	end
end)
function M.Warm(book)
	if M.warmed then return end
	M.warmed = true
	local list, seen = {}, {}
	local function add(name)
		local e = name and ForeverUI.AtlasEntry(name)
		if e and not seen[e[1]] then
			seen[e[1]] = true
			list[_len(list) + 1] = e[1]
		end
	end
	add("profession-background-template2")
	add("professions-background-summarylist")
	for i = 1, GetNumSkillLines() do
		local name, header = GetSkillLineInfo(i)
		local icon = name and not truthy(header) and ForeverUI.SpellIcon(name)
		local key = icon and string.lower(string.match(icon, "([^" .. SEP .. SEP .. "/]+)$") or "")
		if key and PROFESSIONS[key] then add(PROFESSIONS[key].map) end
	end
	-- a dot each, under the ground of the book: only what is drawn is read
	local f = CreateFrame("Frame", nil, book)
	f:SetFrameLevel(book:GetFrameLevel())
	f:SetAllPoints(book)
	local at, wait = 0, 0.2
	_M.SetScript(f, "OnUpdate", function(self, elapsed)
		wait = wait - elapsed
		if wait > 0 then return end
		wait, at = 0.1, at + 1
		if not list[at] then
			_M.SetScript(self, "OnUpdate", nil)
			return
		end
		local t = self:CreateTexture(nil, "BACKGROUND")
		t:SetTexture(list[at])
		t:SetWidth(1)
		t:SetHeight(1)
		t:SetPoint("TOPLEFT", self, "TOPLEFT", 60 + at, -12)
	end)
end
>>>>
<<<<
	hooksecurefunc("TradeSkillFrame_Update", M.Refresh)
====
	local show = _G["TradeSkillFrame_Show"]
	if show then
		_G["TradeSkillFrame_Show"] = function()
			M.opening = GetTime()
			show()
			M.opening, M.pending, M.busy = nil, nil, nil
			M.Refresh()
		end
	end
	hooksecurefunc("TradeSkillFrame_Update", M.Refresh)
>>>>
