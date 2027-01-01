ForeverUI_File(function() setfenv(1, ForeverUI_Env)
-- All of one's characters in one window: their gold, and what they wear and have in their bags and bank,
-- as it was when each was last played. The client knows only the character one plays, so each
-- notes its own things (BagExtras.lua says when).

local ForeverUI = ForeverUI or {}
_G.ForeverUI = ForeverUI

local A = {}
ForeverUI.Alts = A

local X, K, P, D, T = ForeverUI.Extras, ForeverUI.Kit, ForeverUI.Panel, ForeverUI.PanelTexts, ForeverUI.OptionsTexts
local R, Tpl = ForeverUI.More, ForeverUI.Templates
local ICONS = "Interface\\Icons\\"

-- ------------------------------------------------------------------- What is noted

-- one item as a text: its link, how many, quality, picture, name
local function pack(link, count, picture)
	local _, _, item = string.find(link, "(item:[%-%d:]+)")
	if not item then return nil end
	local _, _, name = string.find(link, "%[(.-)%]|h")
	local _, _, quality = GetItemInfo(item)
	if not quality then
		-- by the color of the link, when the client does not know it
		local _, _, color = string.find(link, "|cff(%x%x%x%x%x%x)")
		for q = 0, 6 do
			local _, _, _, hex = GetItemQualityColor(q)
			if color and hex and string.find(string.lower(hex), string.lower(color), 1, true) then quality = q end
		end
	end
	picture = string.gsub(picture or "", "^[Ii]nterface\\[Ii]cons\\", "")
	return table.concat({ item, math.max(1, math.abs(count or 1)), quality or 1, picture, name or "" }, "|")
end
local function unpacked(text)
	local _, _, item, count, quality, picture, name = string.find(text, "^([^|]*)|(%d+)|(%d+)|([^|]*)|(.*)$")
	if not item then return nil end
	if picture ~= "" and not string.find(picture, "\\", 1, true) then picture = ICONS .. picture end
	return { item = item, count = tonumber(count), quality = tonumber(quality), picture = picture, name = name }
end

-- the items of some bags, and how many slots these have
local function within(bags)
	local list, slots = {}, 0
	for _, bag in ipairs(bags) do
		local n = GetContainerNumSlots(bag) or 0
		slots = slots + n
		for slot = 1, n do
			local link = GetContainerItemLink(bag, slot)
			if link then
				local picture, count = GetContainerItemInfo(bag, slot)
				list[_len(list) + 1] = pack(link, count, picture)
			end
		end
	end
	return list, slots
end

-- me: what BagExtras keeps of this character; bank: the bags of the bank while it is open
function A.Note(me, bank)
	me.level, me.seen = UnitLevel("player"), time()
	local hold = me.hold or {}
	me.hold = hold
	hold.bags, hold.bagSlots = within({ 0, 1, 2, 3, 4 })
	hold.worn = {}
	for slot = 1, 19 do
		local link = GetInventoryItemLink("player", slot)
		if link then hold.worn[_len(hold.worn) + 1] = pack(link, 1, GetInventoryItemTexture("player", slot)) end
	end
	if bank then
		hold.bank, hold.bankSlots = within(bank)
		hold.bankSeen = time()
	end
	A.Paint()
end

-- { name, realm, c = what is kept, own = true for the one that is played }: this realm first, the richest first
local function everyone()
	local _, _, own = ForeverUI.BagExtras.Mine()
	local here = GetRealmName() or ""
	local list = {}
	for realm, names in pairs(X.DB().characters or {}) do
		for name, c in pairs(names) do
			if c.money then list[_len(list) + 1] = { name = name, realm = realm, c = c, own = name == own and realm == here } end
		end
	end
	table.sort(list, function(a, b)
		if a.realm ~= b.realm then
			if a.realm == here then return true end
			if b.realm == here then return false end
			return a.realm < b.realm
		end
		if a.c.money ~= b.c.money then return a.c.money > b.c.money end
		return a.name < b.name
	end)
	return list, here
end

local function colored(e)
	local r, g, b = X.ClassColor(e.c.class)
	return string.format("|cff%02x%02x%02x%s|r", r * 255, g * 255, b * 255, e.name)
end

-- ------------------------------------------------------------------- The gold in a tooltip

function A.Gold(frame)
	ForeverUI.BagExtras.Note()
	local list, here = everyone()
	local sum, n = 0, 0
	GameTooltip:SetOwner(frame, "ANCHOR_TOPRIGHT")
	GameTooltip:SetText(T.gold, 1, 0.82, 0)
	local realm = here
	for _, e in ipairs(list) do
		if e.realm ~= realm then
			realm = e.realm
			GameTooltip:AddLine(realm, 0.6, 0.6, 0.6)
		end
		GameTooltip:AddDoubleLine(colored(e), X.Money(e.c.money), 1, 1, 1, 1, 1, 1)
		sum, n = sum + e.c.money, n + 1
	end
	if n > 1 then
		GameTooltip:AddDoubleLine(T.total, X.Money(sum), 1, 0.82, 0, 1, 1, 1)
	else
		GameTooltip:AddLine(D["Your other characters are listed once you have played them with this addon."], 0.7, 0.7, 0.7, 1)
	end
	GameTooltip:AddLine(D["Click beside the coins to see what your characters have."], 0.5, 0.8, 0.5, 1)
	GameTooltip:Show()
end

-- ------------------------------------------------------------------- The window

local WIDTH, HEIGHT, LIST = 690, 470, 186
local CELL, GAP, ROW, HEAD = 34, 5, 36, 24
local window, chosen
local rows, realms, cells, heads = {}, {}, {}, {}

local function ago(at)
	if not at then return nil end
	local s = math.max(0, time() - at)
	if s < 3600 then return D["just now"] end
	if s < 86400 then return string.format(D["%d h ago"], math.floor(s / 3600)) end
	return string.format(D["%d days ago"], math.floor(s / 86400))
end

local function key(e) return e.realm .. "\n" .. e.name end

StaticPopupDialogs["FOREVERUI_ALT_FORGET"] = {
	text = D["Remove %s from this list? The character itself stays. It comes back when you play it."], button1 = YES, button2 = NO,
	timeout = 0, whileDead = 1, hideOnEscape = 1,
	OnAccept = function()
		local e = A.leaving
		local names = e and (X.DB().characters or {})[e.realm]
		if names then names[e.name] = nil end
		chosen = nil
		A.Paint()
	end,
}

local function row(i)
	local w = rows[i]
	if w then return w end
	w = CreateFrame("Button", nil, window.list.child)
	rows[i] = w
	w:SetHeight(ROW)
	w.light = P.Art(w, "options_list_active", "BACKGROUND", true)
	w.light:SetAllPoints(w)
	w.name = K.Text(w, 12, K.color.white)
	w.name:SetPoint("TOPLEFT", w, "TOPLEFT", 8, -5)
	w.level = K.Text(w, 11, { 0.6, 0.6, 0.6 }, "RIGHT")
	w.level:SetPoint("TOPRIGHT", w, "TOPRIGHT", -8, -5)
	w.money = K.Text(w, 11, K.color.white)
	w.money:SetPoint("BOTTOMLEFT", w, "BOTTOMLEFT", 8, 5)
	local x = CreateFrame("Button", nil, w)
	K.Size(x, 16, 16)
	x:SetPoint("BOTTOMRIGHT", w, "BOTTOMRIGHT", -4, 2)
	x:SetFrameLevel(w:GetFrameLevel() + 2)
	local cross = K.Text(x, 13, { 0.7, 0.35, 0.3 }, "CENTER")
	cross:SetPoint("CENTER", x, "CENTER", 0, 0)
	cross:SetText("x")
	w.forget = x
	local function over(on)
		w.over = on
		A.Lit(w)
	end
	_M.SetScript(x, "OnEnter", function(self)
		over(true)
		cross:SetTextColor(1, 0.5, 0.4)
		P.Tip(self, D["Remove"], {})
	end)
	_M.SetScript(x, "OnLeave", function()
		over(nil)
		cross:SetTextColor(0.7, 0.35, 0.3)
		GameTooltip:Hide()
	end)
	_M.SetScript(x, "OnClick", function()
		A.leaving = w.e
		local ask = StaticPopup_Show("FOREVERUI_ALT_FORGET", w.e.name)
		if ask then _M.Raise(ask) end
	end)
	_M.SetScript(w, "OnEnter", function() over(true) end)
	_M.SetScript(w, "OnLeave", function() over(nil) end)
	_M.SetScript(w, "OnClick", function()
		PlaySound("igMainMenuOptionCheckBoxOn")
		chosen = key(w.e)
		window.search:SetText("")
		window.search:ClearFocus()
		A.Paint()
		window.view.To(0)
	end)
	return w
end

function A.Lit(w)
	local on = window.search:GetText() == "" and key(w.e) == chosen
	if on or w.over then
		ForeverUI.SetAtlas(w.light, on and "options_list_active" or "options_list_hover", true)
		w.light:Show()
	else
		w.light:Hide()
	end
	X.Shown(w.forget, w.over and not w.e.own)
end

local function cell(i)
	local b = cells[i]
	if b then return b end
	b = CreateFrame("Button", "ForeverUIAltItem" .. i, window.view.child, "ItemButtonTemplate")
	cells[i] = b
	local ground = _M.CreateTexture(b, nil, "BACKGROUND")
	ForeverUI.SetAtlas(ground, "bags-item-bankslot64")
	ground:SetAllPoints(b)
	local edge = ForeverUI.AtlasEntry("bank-frame-bag-slotframe")
	b:SetNormalTexture(edge[1])
	ForeverUI.SetAtlas(b:GetNormalTexture(), "bank-frame-bag-slotframe")
	b:GetNormalTexture():ClearAllPoints()
	b:GetNormalTexture():SetAllPoints(b)
	b:SetScale(CELL / 37)
	_M.RegisterForClicks(b, "LeftButtonUp", "RightButtonUp")
	_M.SetScript(b, "OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		if GetItemInfo(self.o.item) then GameTooltip:SetHyperlink(self.o.item) else GameTooltip:SetText(self.o.name, 1, 1, 1) end
		GameTooltip:Show()
	end)
	_M.SetScript(b, "OnLeave", function() GameTooltip:Hide() end)
	_M.SetScript(b, "OnClick", function(self)
		local _, _, _, hex = GetItemQualityColor(self.o.quality)
		hex = string.gsub(hex or "|cffffffff", "^|c", "")
		local link = "|c" .. hex .. "|H" .. self.o.item .. "|h[" .. self.o.name .. "]|h|r"
		if IsControlKeyDown() then
			DressUpItemLink(link)
		elseif IsShiftKeyDown() and ChatFrameEditBox and ChatFrameEditBox:IsVisible() then
			ChatFrameEditBox:Insert(link)
		end
	end)
	return b
end

local function heading(i)
	local h = heads[i]
	if h then return h end
	h = K.Text(window.view.child, 12, K.color.gold)
	h.sub = K.Text(window.view.child, 11, { 0.6, 0.6, 0.6 })
	h.sub:SetPoint("LEFT", h, "RIGHT", 8, 0)
	heads[i] = h
	return h
end

local PARTS = { { "worn", D["Worn"] }, { "bags", D["Bags"], "bagSlots" }, { "bank", D["Bank"], "bankSlots" } }

local function paintList(all)
	local y, realm, used = 0, nil, 0
	local many = _len(all) > 0 and all[1].realm ~= all[_len(all)].realm
	for i, e in ipairs(all) do
		if many and e.realm ~= realm then
			used = used + 1
			realms[used] = realms[used] or K.Text(window.list.child, 11, { 0.6, 0.6, 0.6 })
			realms[used]:ClearAllPoints()
			realms[used]:SetPoint("TOPLEFT", window.list.child, "TOPLEFT", 8, -y - 5)
			realms[used]:SetText(e.realm)
			realms[used]:Show()
			y = y + 20
		end
		realm = e.realm
		local w = row(i)
		w.e = e
		w:ClearAllPoints()
		w:SetPoint("TOPLEFT", window.list.child, "TOPLEFT", 0, -y)
		w:SetPoint("RIGHT", window.list.child, "RIGHT", 0, 0)
		w.name:SetText(colored(e))
		w.level:SetText(e.c.level or "")
		w.money:SetText(X.Money(e.c.money))
		w:Show()
		A.Lit(w)
		y = y + ROW
	end
	for i = _len(all) + 1, _len(rows) do rows[i]:Hide() end
	for i = used + 1, _len(realms) do realms[i]:Hide() end
	window.list.Fit(math.max(10, y))
end

function A.Paint()
	if not window or not window:IsVisible() then return end
	local all = everyone()
	local sum, one = 0, nil
	for _, e in ipairs(all) do
		sum = sum + e.c.money
		if key(e) == chosen then one = e end
	end
	if not one then
		for _, e in ipairs(all) do if e.own then one = e end end
		one = one or all[1]
		chosen = one and key(one)
	end
	paintList(all)
	window.total:SetText(T.total .. ":  " .. X.Money(sum))

	-- what was typed is looked for with every character
	local word = string.lower(window.search:GetText())
	local y, n, m = 0, 0, 0
	local columns = math.floor((_M.GetWidth(window.view.child) + GAP) / (CELL + GAP))
	local missing
	for _, e in ipairs(word == "" and { one } or all) do
		local hold = e.c.hold
		for _, part in ipairs(PARTS) do
			local list = {}
			for _, text in ipairs(hold and hold[part[1]] or {}) do
				local o = unpacked(text)
				if o and (word == "" or string.find(string.lower(o.name), word, 1, true)) then list[_len(list) + 1] = o end
			end
			local known = hold and hold[part[1]]
			if _len(list) > 0 or word == "" then
				m = m + 1
				local h = heading(m)
				h:ClearAllPoints()
				h:SetPoint("TOPLEFT", window.view.child, "TOPLEFT", 2, -y - 5)
				local sub = ""
				if word ~= "" then
					h:SetText(colored(e) .. "  " .. part[2])
				else
					h:SetText(part[2])
					local slots = hold and part[3] and hold[part[3]]
					if slots and known then sub = _len(list) .. "/" .. slots end
					if part[1] == "bank" and known and ago(hold.bankSeen) then sub = sub .. "   " .. ago(hold.bankSeen) end
					if not known then
						sub = part[1] == "bank" and hold and D["Not seen yet: open the bank once with this character."] or D["Not seen yet: play this character once."]
					end
				end
				h.sub:SetText(sub)
				h:Show()
				h.sub:Show()
				y = y + HEAD
				for i, o in ipairs(list) do
					n = n + 1
					local b = cell(n)
					b.o = o
					local line = math.floor((i - 1) / columns)
					local k = b:GetScale()
					b:ClearAllPoints()
					b:SetPoint("TOPLEFT", window.view.child, "TOPLEFT", (2 + (i - 1 - line * columns) * (CELL + GAP)) / k, (-y - line * (CELL + GAP)) / k)
					local picture = o.picture
					if picture == "" then
						local _, _, _, _, _, _, _, _, _, found = GetItemInfo(o.item)
						picture = found
					end
					SetItemButtonTexture(b, picture or ICONS .. "INV_Misc_QuestionMark")
					SetItemButtonCount(b, o.count)
					Tpl.QualityOutline(b, o.quality)
					b:Show()
				end
				y = y + math.ceil(_len(list) / columns) * (CELL + GAP) + 8
			end
		end
	end
	for i = n + 1, _len(cells) do cells[i]:Hide() end
	for i = m + 1, _len(heads) do
		heads[i]:Hide()
		heads[i].sub:Hide()
	end
	X.Shown(window.none, m == 0)
	if word ~= "" then
		window.who:SetText(D["With all characters"])
		window.when:SetText("")
	elseif one then
		window.who:SetText(colored(one) .. (one.c.level and "  |cffa0a0a0" .. one.c.level .. "|r" or ""))
		window.when:SetText(one.own and "" or ago(one.c.seen) and string.format(D["Last played: %s"], ago(one.c.seen)) or "")
	end
	window.view.Fit(math.max(10, y))
end

local function build()
	window = P.Window("ForeverUIAlts", D["Your Characters"], true)
	A.window = window
	K.Size(window, WIDTH, HEIGHT)
	window:SetPoint("CENTER", UIParent, "CENTER", 0, 40)
	local left = window.inset
	left:ClearAllPoints()
	left:SetPoint("TOPLEFT", window, "TOPLEFT", 14, -32)
	left:SetPoint("BOTTOMLEFT", window, "BOTTOMLEFT", 14, 42)
	left:SetWidth(LIST)
	local right = CreateFrame("Frame", nil, window)
	right:SetPoint("TOPLEFT", left, "TOPRIGHT", 6, -28)
	right:SetPoint("BOTTOMRIGHT", window, "BOTTOMRIGHT", -14, 42)
	right:SetBackdrop(left:GetBackdrop())
	right:SetBackdropColor(0.05, 0.045, 0.04, 0.75)
	right:SetBackdropBorderColor(0.62, 0.52, 0.32)
	window.page = right

	local s = P.Scroll(left, "ForeverUIAltsList")
	window.list = s
	s:SetPoint("TOPLEFT", left, "TOPLEFT", 5, -6)
	s:SetPoint("BOTTOMRIGHT", left, "BOTTOMRIGHT", -24, 6)
	s.child:SetWidth(LIST - 29)
	local v = P.Scroll(right, "ForeverUIAltsItems")
	window.view = v
	v:SetPoint("TOPLEFT", right, "TOPLEFT", 8, -6)
	v:SetPoint("BOTTOMRIGHT", right, "BOTTOMRIGHT", -26, 6)
	v.child:SetWidth(WIDTH - 28 - 6 - LIST - 34)

	window.who = K.Text(window, 14, K.color.white)
	window.who:SetPoint("BOTTOMLEFT", right, "TOPLEFT", 4, 7)
	window.when = K.Text(window, 11, { 0.6, 0.6, 0.6 })
	window.when:SetPoint("LEFT", window.who, "RIGHT", 12, 0)
	window.search = P.Search("ForeverUIAltsSearch", window, 180, D["Search all characters"], function()
		A.Paint()
		if window.view then window.view.To(0) end
	end)
	window.search:SetPoint("BOTTOMRIGHT", right, "TOPRIGHT", -2, 3)
	window.none = K.Text(right, 12, { 0.6, 0.6, 0.6 }, "CENTER")
	window.none:SetPoint("CENTER", right, "CENTER", 0, 0)
	window.none:SetText(D["None of your characters has this."])
	window.total = K.Text(window, 12, K.color.gold)
	window.total:SetPoint("BOTTOMLEFT", window, "BOTTOMLEFT", 20, 17)
	local done = P.Button(window, D["Done"], function() window:Hide() end, 110)
	done:SetPoint("BOTTOMRIGHT", window, "BOTTOMRIGHT", -14, 11)
	_M.SetScript(window, "OnShow", function()
		chosen = nil
		window.search:SetText("")
		ForeverUI.BagExtras.Note()
		A.Paint()
	end)
	table.insert(UISpecialFrames, "ForeverUIAlts")
end

function A.Toggle()
	if not window then build() end
	if window:IsShown() then return window:Hide() end
	if ForeverUI.Options and ForeverUI.Options.Close then ForeverUI.Options.Close() end
	window:Show()
end

-- ------------------------------------------------------------------- The ways to it

-- the red button beside the gear of the bags and the bank
local buttons = {}
function A.Button(id, host, beside)
	local b = buttons[id]
	if not host then
		if b then
			b.foreverPlaced = nil
			b:Hide()
		end
		return
	end
	if not b then
		b = CreateFrame("Button", "ForeverUIAltsButton_" .. id, UIParent)
		buttons[id] = b
		K.Size(b, 24, 24)
		b:SetNormalTexture(X.SKIN .. "bag-people")
		local shine = ForeverUI.AtlasEntry("redbutton-highlight")
		b:SetHighlightTexture(shine[1], "ADD")
		if b:GetHighlightTexture() then ForeverUI.SetAtlas(b:GetHighlightTexture(), "redbutton-highlight", true) end
		_M.SetScript(b, "OnClick", function()
			GameTooltip:Hide()
			PlaySound("igMainMenuOption")
			A.Toggle()
		end)
		_M.SetScript(b, "OnEnter", function(self) P.Tip(self, D["Your Characters"], { { D["Their gold, and what they wear and have in their bags and bank."] } }, "ANCHOR_TOP") end)
		_M.SetScript(b, "OnLeave", function() GameTooltip:Hide() end)
	end
	b:SetParent(host)
	b:SetFrameLevel(host:GetFrameLevel() + 22)
	b:ClearAllPoints()
	b:SetPoint("TOPRIGHT", beside, "TOPLEFT", 1, 0)
	b.foreverPlaced = true
	X.Shown(b, R.Get("altsButton"))
end

-- a line of money: the gold of all in its tooltip, a click beside the coins opens the window
function A.Purse(frame, name)
	if not frame then return end
	local over = CreateFrame("Button", nil, frame)
	over:SetAllPoints(frame)
	over:SetFrameLevel(frame:GetFrameLevel())
	local function show() if not X.DB().noOwners then A.Gold(frame) end end
	local function hide() GameTooltip:Hide() end
	_M.SetScript(over, "OnEnter", show)
	_M.SetScript(over, "OnLeave", hide)
	_M.SetScript(over, "OnClick", function()
		hide()
		A.Toggle()
	end)
	-- the coins are buttons (to pick money up) and lie on top
	for _, kind in ipairs({ "Gold", "Silver", "Copper" }) do
		local button = _G[name .. kind .. "Button"]
		if button then
			_M.HookScript(button, "OnEnter", show)
			_M.HookScript(button, "OnLeave", hide)
		end
	end
	return over
end

A.over = A.Purse(_G["ContainerFrame1MoneyFrame"], "ContainerFrame1MoneyFrame")
A.Purse(_G["BankFrameMoneyFrame"], "BankFrameMoneyFrame")

_G["SLASH_FOREVERUIALTS1"] = "/alts"
_G["SLASH_FOREVERUIALTS2"] = "/characters"
SlashCmdList["FOREVERUIALTS"] = function() A.Toggle() end

R.Add("bags", D["Your Characters"], function()
	for id, b in pairs(buttons) do X.Shown(b, R.Get("altsButton") and b.foreverPlaced) end
end, {
	{ "button", function() A.Toggle() end, D["Show Your Characters"] },
	{ "check", "altsButton", D["Button on Bags and Bank"], D["Opens the gold, bags and bank of all your characters. Also: /alts"], true },
})
end)
