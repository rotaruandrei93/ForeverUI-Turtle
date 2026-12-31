ForeverUI_File(function() setfenv(1, ForeverUI_Env)
-- ForeverUI: the mail windows (MailFrame inbox and send, OpenMailFrame) with Camelot's layout.
-- The client's frames and logic stay; the layouts it redoes on every update (attachments, bars,
-- text height) are redone after it with Camelot's numbers. Auction invoices keep the 3.3.5
-- layout; the 3.3.5 stationery picker (StationeryPopupFrame) is not used.

local ForeverUI = ForeverUI or {}
_G.ForeverUI = ForeverUI

local Tpl = ForeverUI.Templates
local L = ForeverUI.L

local C = {}
ForeverUI.Mail = C

local SEP = string.char(92)

local N = {
	window = { 338, 424 },
	portrait = { side = 48, x = 1, y = 1.5 },
	inset = { inbox = { 4, -58, -6, 4 }, sending = { 4, -80, -6, 26 } },
	tab = { x = 14, y = -30, gap = 3 },
	inbox = { background = { 512, 7, -62 }, first = { 13, -70 }, page = { 0, 8, 192 },
		previous = { 14, 10 }, following = { -14, 10 }, tooMuchMail = { 0, -25 },
		openAll = { 120, 24, 0, 26 }, readGray = 0.5 },
	sending = { bar1 = { 2, -337 }, scroll = { 8, -83 }, bar = { 10, -4, 3 },
		name = { 90, -30, 109, 25, edge = -2 }, cost = { -4, -34 }, moneyButton = { 15, 37 },
		choice = { -2, 12 }, moneyInset = { 4, 4, 170, 27 }, moneyBorder = { 7, 6, 166, 25 },
		purse = { 175, 8 }, cancel = { -7, 4 }, attachmentBackground = { -1, 1 } },
	pieces = { sending = { left = 14, right = 0, top = 82, stepX = -2, barX = 2, barY = 96 },
		reading = { left = 14, right = 47, top = 28, stepX = 6, barX = 2, barY = 39 } },
	reading = { position = { 46, 0 }, inset = { 4, -80, -6, 26 }, sender = { 105, -33 },
		subject = { 105, -55 }, spam = { -12, -32 }, senderEnd = { -5, -12 },
		scroll = { 8, -84 }, bar = { 10, -3, 5 }, close = { -6, 4 } },
	openDelay = 0.15,
	-- Letter page: Stationery*1 is 252 wide and Stationery*2's torn edge is opaque up to its
	-- column 49, so the page ends at 302 in the scroll frame, 310 in the window. Without a bar,
	-- its left part stretches by 18 to end 4 from the inset's right edge (332), as on the left;
	-- the scroll frame and its child reach the page end (320), and the text keeps the same margin
	-- on both sides: send (20 from the page) 280, letter (10) 300.
	stationery = { left = 252, noBar = 18, scroll = 320, sending = 280, reading = 300 },
}

local ART = {
	icon = "Interface" .. SEP .. "MailFrame" .. SEP .. "Mail-Icon",
	inboxBackground = "Interface\\AddOns\\ForeverUI\\art" .. SEP .. "mailframe" .. SEP .. "ui-mailframebg",
	marble = "Interface\\AddOns\\ForeverUI\\art" .. SEP .. "framegeneral" .. SEP .. "ui-background-marble",
	money = "Interface\\AddOns\\ForeverUI\\art" .. SEP .. "common" .. SEP .. "moneyframe",
	stationery = "Interface" .. SEP .. "Stationery" .. SEP .. "StationeryTest",
}

local function place(r, ...)
	r:ClearAllPoints()
	r:SetPoint(_va(arg))
end

-- InsetFrameTemplate: marble and trim as regions of f, anchored to a helper frame
-- that callers re-anchor
local function inset(f)
	local rect = CreateFrame("Frame", nil, f)
	rect:EnableMouse(false)
	local marble = _M.CreateTexture(f, nil, "BACKGROUND")
	_M.SetTexture(marble, ART.marble, true)
	if marble.SetHorizTile then _M.SetHorizTile(marble, true) _M.SetVertTile(marble, true) end
	marble:SetAllPoints(rect)
	rect.marble = marble
	rect.trim = Tpl.NineSlice(f, "InsetFrameTemplate", rect)
	return rect
end

local function placeInset(rect, f, e)
	rect:ClearAllPoints()
	rect:SetPoint("TOPLEFT", f, "TOPLEFT", e[1], e[2])
	rect:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", e[3], e[4])
end

-- ThinGoldEdgeTemplate
local function goldBorder(f, rect)
	local function piece(u1, u2, v1, v2)
		local t = _M.CreateTexture(f, nil, "ARTWORK")
		_M.SetTexture(t, ART.money)
		t:SetTexCoord(u1, u2, v1, v2)
		return t
	end
	-- (the right end mirrored: the left one of the picture is grey)
	local g = piece(0.0546875, 0, 0, 0.296875)
	g:SetWidth(7)
	g:SetPoint("TOPLEFT", rect, "TOPLEFT")
	g:SetPoint("BOTTOMLEFT", rect, "BOTTOMLEFT")
	local d = piece(0, 0.0546875, 0, 0.296875)
	d:SetWidth(7)
	d:SetPoint("TOPRIGHT", rect, "TOPRIGHT")
	d:SetPoint("BOTTOMRIGHT", rect, "BOTTOMRIGHT")
	local m = piece(0, 0.9921875, 0.3125, 0.609375)
	m:SetPoint("TOPLEFT", g, "TOPRIGHT")
	m:SetPoint("BOTTOMRIGHT", d, "BOTTOMLEFT")
	return { g, m, d }
end

-- Hides the UI-Character-ScrollBar background of a scroll frame (two textures, one unnamed)
local function blankBarBackground(sf)
	for _, r in ipairs({ _M.GetRegions(sf) }) do
		if r:GetObjectType() == "Texture" then
			local t = r:GetTexture()
			if type(t) == "string" and string.find(string.lower(t), "ui-character-scrollbar", 1, true) then
				r:SetAlpha(0)
			end
		end
	end
end

-- ------------------------------------------------------------ tabs

-- After MailFrameTab_OnClick: title, inset, tabs
function C.AfterTab()
	local f = MailFrame
	local h = f.foreverSkin
	if not h then return end
	local sending = f.selectedTab == 2
	h.title:SetText(sending and SENDMAIL or INBOX)
	placeInset(h.inset, f, sending and N.inset.sending or N.inset.inbox)
	local S = ForeverUI.Social
	for i, o in ipairs(C.tabs or {}) do
		S.selectTab(o, f.selectedTab == i, true)
		o:SetWidth(S.tabWidth(o))
	end
end

-- ------------------------------------------------------------ inbox

-- After InboxFrame_Update: quality outline of each letter's first attachment, grayed once read
function C.AfterInbox()
	local page = InboxFrame.pageNum or 1
	for i = 1, INBOXITEMS_TO_DISPLAY do
		local index = (page - 1) * INBOXITEMS_TO_DISPLAY + i
		local b = _G["MailItem" .. i .. "Button"]
		local isRead, piece
		if index <= GetInboxNumItems() then
			local _, _, _, _, _, _, _, hasItem, wasRead = GetInboxHeaderInfo(index)
			isRead = wasRead
			if hasItem then
				for p = 1, ATTACHMENTS_MAX_RECEIVE do
					local name, _, _, q = GetInboxItem(index, p)
					if name then piece = q break end
				end
			end
		end
		Tpl.QualityOutline(b, piece)
		if isRead and piece then
			local g = N.inbox.readGray
			b.foreverOutline:SetVertexColor(g, g, g)
		end
	end
end

-- Open All (camelot OpenAllMailMixin) on 3.3.5 functions: TakeInboxMoney, TakeInboxItem, 0.15 s
-- apart. 3.3.5 does not say which item failed (MAIL_FAILED has no argument), so Camelot's
-- failure tracking is missing.
local open = { mail = 1, piece = ATTACHMENTS_MAX, pending = nil }

-- Free slots of general bags only (as MainMenuBarBackpackButton_UpdateFreeSlots): a quiver,
-- soul bag or profession bag cannot take most attachments
local function freeSlots()
	local n = 0
	for bag = 0, NUM_BAG_SLOTS do
		local free, bagType = GetContainerNumFreeSlots(bag)
		if (bagType or 0) == 0 then
			n = n + (free or 0)
		end
	end
	return n
end

local function stop()
	local b = C.openAll
	open.mail, open.piece, open.pending, open.running = 1, ATTACHMENTS_MAX, nil, nil
	b:Enable()
	b:SetText(L.MAIL_OPEN_ALL)
	_M.UnregisterEvent(b, "MAIL_INBOX_UPDATE")
	_M.UnregisterEvent(b, "UI_ERROR_MESSAGE")
end

-- GM letters and COD letters are opened by hand
local function skipLetter(i)
	local _, _, _, _, _, cod, _, _, _, _, _, _, isGM = GetInboxHeaderInfo(i)
	return isGM or (cod and cod > 0)
end

-- Skips empty slot p of letter i, unless the letter carries money
local function skipAttachment(i, p)
	local _, _, _, _, money = GetInboxHeaderInfo(i)
	if money and money > 0 then return false end
	return GetInboxItem(i, p) == nil
end

local function nextLetter()
	open.mail = open.mail + 1
	open.piece = ATTACHMENTS_MAX
	return open.mail <= GetInboxNumItems()
end

-- Moves to the next letter and slot to take; false when none is left
local function nextAttachment()
	while true do
		if open.mail > GetInboxNumItems() then return false end
		if skipLetter(open.mail) then
			if not nextLetter() then return false end
		else
			while open.piece > 0 and skipAttachment(open.mail, open.piece) do
				open.piece = open.piece - 1
			end
			if open.piece > 0 then return true end
			if not nextLetter() then return false end
		end
	end
end

-- Takes the next money or item, then waits openDelay before the next one
local function process()
	if freeSlots() == 0 or not nextAttachment() then
		stop()
		return
	end
	local _, _, _, _, money, _, _, count = GetInboxHeaderInfo(open.mail)
	if money and money > 0 then
		TakeInboxMoney(open.mail)
		open.pending = N.openDelay
	elseif count and count > 0 then
		TakeInboxItem(open.mail, open.piece)
		open.pending = N.openDelay
	else
		process()
	end
end

function C.OpenAll()
	local b = C.openAll
	open.mail, open.piece, open.pending = 1, ATTACHMENTS_MAX, nil
	open.count = GetInboxNumItems()
	-- Emptied letters leave the list and the later ones move up, but an open letter keeps its
	-- index (InboxFrame.openMailID): it would then show, delete or pay for another letter. It is
	-- closed with its dialogs, and opening one stops Open All (buildOpenAllButton)
	for _, which in ipairs({ "COD_CONFIRMATION", "COD_CONFIRMATION_AUTO_LOOT", "DELETE_MAIL", "DELETE_MONEY" }) do
		StaticPopup_Hide(which)
	end
	if OpenMailFrame:IsShown() then
		HideUIPanel(OpenMailFrame)
	end
	open.running = true
	b:Disable()
	b:SetText(L.MAIL_OPEN_ALL_OPENING)
	_M.RegisterEvent(b, "MAIL_INBOX_UPDATE")
	_M.RegisterEvent(b, "UI_ERROR_MESSAGE")
	process()
end

local function buildOpenAllButton()
	local T = N.inbox.openAll
	local b = CreateFrame("Button", "ForeverUIOpenAllMail", InboxFrame, "UIPanelButtonTemplate")
	b:SetWidth(T[1])
	b:SetHeight(T[2])
	b:SetPoint("CENTER", InboxFrame, "BOTTOM", T[3], T[4])
	b:SetText(L.MAIL_OPEN_ALL)
	Tpl.PanelButton(b)
	_M.SetScript(b, "OnClick", C.OpenAll)
	_M.SetScript(b, "OnHide", stop)
	_M.SetScript(b, "OnEvent", function(_, event, message)
		-- A take failed (bags full, an item the player cannot carry more of): stop, rather than
		-- ask for the same attachment every openDelay until the mailbox closes
		if event == "UI_ERROR_MESSAGE" then
			if message == ERR_INV_FULL or message == ERR_ITEM_MAX_COUNT then
				stop()
			end
			return
		end
		-- A letter is gone: restart from the first
		if open.count ~= GetInboxNumItems() then
			open.mail, open.piece = 1, ATTACHMENTS_MAX
			open.count = GetInboxNumItems()
		end
	end)
	_M.SetScript(b, "OnUpdate", function(_, e)
		if open.pending then
			open.pending = open.pending - e
			if open.pending <= 0 then
				open.pending = nil
				process()
			end
		end
	end)
	C.openAll = b
	-- (see C.OpenAll) a letter opened by the player while opening stops Open All
	_M.HookScript(OpenMailFrame, "OnShow", function()
		if open.running then
			stop()
		end
	end)
end

local function inbox()
	local R = N.inbox
	local background = _M.CreateTexture(InboxFrame, nil, "BACKGROUND")
	_M.SetTexture(background, ART.inboxBackground)
	background:SetWidth(R.background[1])
	background:SetHeight(R.background[1])
	background:SetPoint("TOPLEFT", InboxFrame, "TOPLEFT", R.background[2], R.background[3])
	C.inboxBackground = background
	InboxTitleText:SetAlpha(0)
	place(MailItem1, "TOPLEFT", InboxFrame, "TOPLEFT", R.first[1], R.first[2])
	InboxCurrentPage:SetWidth(R.page[3])
	place(InboxCurrentPage, "BOTTOM", InboxFrame, "BOTTOM", R.page[1], R.page[2])
	place(InboxPrevPageButton, "BOTTOMLEFT", InboxFrame, "BOTTOMLEFT", R.previous[1], R.previous[2])
	place(InboxNextPageButton, "BOTTOMRIGHT", InboxFrame, "BOTTOMRIGHT", R.following[1], R.following[2])
	place(InboxTooMuchMail, "TOP", InboxFrame, "TOP", R.tooMuchMail[1], R.tooMuchMail[2])
	buildOpenAllButton()
	hooksecurefunc("InboxFrame_Update", C.AfterInbox)
end

-- ------------------------------------------------------------ send

-- After SendMailFrame_Update: attachments, bar and text height with Camelot's numbers;
-- the attachments' quality outline
function C.AfterSend()
	local P = N.pieces.sending
	local ranks = 1
	local first = SendMailPackageButton
	local width = _M.GetWidth(SendMailFrame) - P.left - P.right
	local iconX, iconY = _M.GetWidth(first) + 2, _M.GetHeight(first) + 2
	local gapX1 = math.floor((width - iconX * ATTACHMENTS_PER_ROW_SEND) / (ATTACHMENTS_PER_ROW_SEND - 1))
	local gapX2 = math.floor((width - iconX * ATTACHMENTS_PER_ROW_SEND - gapX1 * (ATTACHMENTS_PER_ROW_SEND - 1)) / 2)
	local gapY1, gapY2 = 5, 6
	local height = gapY2 * 2 + gapY1 * (ranks - 1) + iconY * ranks
	local indentX = P.left + gapX2
	local indentY = P.top + gapY2 + iconY
	local stepX = iconX + gapX1 + P.stepX
	local stepY = iconY + gapY1
	local scroll = 254
	SendMailScrollFrame:SetHeight(scroll)
	SendMailScrollChildFrame:SetHeight(scroll)
	place(SendMailHorizontalBarLeft2, "TOPLEFT", SendMailFrame, "BOTTOMLEFT", P.barX, P.barY + height)
	-- Camelot's stationery, always the same
	_M.SetTexture(StationeryBackgroundLeft, ART.stationery .. "1")
	_M.SetTexture(StationeryBackgroundRight, ART.stationery .. "2")
	-- 1.12 sends one item
	place(first, "TOPLEFT", SendMailFrame, "BOTTOMLEFT", 14, 78)
	local name, _, _, q = GetSendMailItem()
	Tpl.QualityOutline(first, name and q or nil)
end

local function sending(f)
	local E = N.sending
	local s = SendMailFrame
	SendMailTitleText:SetAlpha(0)
	place(SendMailHorizontalBarLeft, "TOPLEFT", s, "TOPLEFT", E.bar1[1], E.bar1[2])
	place(SendMailScrollFrame, "TOPLEFT", s, "TOPLEFT", E.scroll[1], E.scroll[2])
	blankBarBackground(SendMailScrollFrame)
	Tpl.BarAt(SendMailScrollFrameScrollBar, SendMailScrollFrame, E.bar[1], E.bar[2], E.bar[3])
	-- The bar shows only when needed; the text and the page take its room
	-- (296 / 300 / 270 from the 3.3.5 template)
	local Pp = N.stationery
	Tpl.BarByContent(SendMailScrollFrame, function(hasBar)
		SendMailScrollFrame:SetWidth(hasBar and 296 or Pp.scroll)
		SendMailScrollChildFrame:SetWidth(hasBar and 300 or Pp.scroll)
		SendMailBodyEditBox:SetWidth(hasBar and 270 or Pp.sending)
		StationeryBackgroundLeft:SetWidth(Pp.left + (hasBar and 0 or Pp.noBar))
	end)
	local name = SendMailNameEditBox
	name:SetWidth(E.name[3])
	name:SetHeight(E.name[4])
	place(name, "TOPLEFT", s, "TOPLEFT", E.name[1], E.name[2])
	place(SendMailNameEditBoxLeft, "TOPLEFT", name, "TOPLEFT", -8, E.name.edge)
	place(SendMailSubjectEditBox, "TOPLEFT", name, "BOTTOMLEFT", 0, 0)
	place(SendMailCostMoneyFrame, "TOPRIGHT", s, "TOPRIGHT", E.cost[1], E.cost[2])
	place(SendMailMoneyButton, "BOTTOMLEFT", s, "BOTTOMLEFT", E.moneyButton[1], E.moneyButton[2])
	place(SendMailSendMoneyButton, "TOPLEFT", SendMailMoney, "TOPRIGHT", E.choice[1], E.choice[2])
	-- Money: inset and gold border, as regions of the send frame
	local ea = inset(s)
	ea:SetPoint("BOTTOMLEFT", s, "BOTTOMLEFT", E.moneyInset[1], E.moneyInset[2])
	ea:SetPoint("TOPRIGHT", s, "BOTTOMLEFT", E.moneyInset[3], E.moneyInset[4])
	C.moneyInset = ea
	local edge = CreateFrame("Frame", nil, s)
	edge:EnableMouse(false)
	edge:SetPoint("BOTTOMLEFT", s, "BOTTOMLEFT", E.moneyBorder[1], E.moneyBorder[2])
	edge:SetPoint("TOPRIGHT", s, "BOTTOMLEFT", E.moneyBorder[3], E.moneyBorder[4])
	C.moneyBorder = edge
	C.goldBorder = goldBorder(s, edge)
	place(SendMailMoneyFrame, "BOTTOMRIGHT", s, "BOTTOMLEFT", E.purse[1], E.purse[2])
	place(SendMailCancelButton, "BOTTOMRIGHT", s, "BOTTOMRIGHT", E.cancel[1], E.cancel[2])
	if SendMailStationeryButton then SendMailStationeryButton:Hide() end
	hooksecurefunc("SendMailFrame_Update", C.AfterSend)
end

-- ------------------------------------------------------------ open letter

-- After OpenMail_Update: portrait, sender, attachments and bar with Camelot's numbers,
-- quality outline
function C.AfterRead()
	local o = OpenMailFrame
	local h = o.foreverSkin
	local id = InboxFrame.openMailID
	if not h or not id or id == 0 then return end
	local _, stationery = GetInboxHeaderInfo(id)
	_M.SetTexture(h.portrait, stationery or ART.icon)
	local Lc = N.reading
	local fs = OpenMailSender
	fs:ClearAllPoints()
	fs:SetPoint("LEFT", OpenMailSenderLabel, "RIGHT", 5, 0)
	fs:SetWidth(200)

	local P = N.pieces.reading
	local shown = {}
	for _, b in ipairs({ OpenMailLetterButton, OpenMailPackageButton, OpenMailMoneyButton }) do
		if b:IsShown() then
			shown[_len(shown) + 1] = b
		end
	end
	local ranks = _len(shown) > 0 and 1 or 0
	local first = OpenMailPackageButton
	local width = _M.GetWidth(o) - P.left - P.right
	local iconX, iconY = _M.GetWidth(first) + 2, _M.GetHeight(first) + 2
	local gapX1 = math.floor((width - iconX * ATTACHMENTS_PER_ROW_RECEIVE) / (ATTACHMENTS_PER_ROW_RECEIVE - 1))
	local gapX2 = math.floor((width - iconX * ATTACHMENTS_PER_ROW_RECEIVE - gapX1 * (ATTACHMENTS_PER_ROW_RECEIVE - 1)) / 2)
	local gapY1, gapY2 = 3, 3
	local text = OpenMailAttachmentText
	local height = gapY2 + _M.GetHeight(text) + gapY2 + iconY * ranks + gapY1 * (ranks - 1) + gapY2
	local indentX = P.left + gapX2
	local indentY = P.top + gapY2
	local stepX = iconX + gapX1 + P.stepX
	local stepY = iconY + gapY1
	local scroll = 305 - height
	if scroll > 256 then
		scroll = 256
		height = 305 - scroll
	end
	OpenMailScrollFrame:SetHeight(scroll)
	OpenMailScrollChildFrame:SetHeight(scroll)
	place(OpenMailHorizontalBarLeft, "TOPLEFT", o, "BOTTOMLEFT", P.barX, P.barY + height)
	if ranks > 0 then
		place(text, "TOPLEFT", o, "BOTTOMLEFT", indentX,
			indentY + iconY * ranks + gapY1 * (ranks - 1) + gapY2 + _M.GetHeight(text))
	else
		place(text, "TOPLEFT", o, "BOTTOMLEFT", P.left + (width - _M.GetWidth(text)) / 2,
			indentY + (height - _M.GetHeight(text)) / 2 + _M.GetHeight(text))
	end
	for k, b in ipairs(shown) do
		place(b, "TOPLEFT", o, "BOTTOMLEFT", indentX + stepX * (k - 1), indentY + iconY)
		local _, _, _, q = GetInboxItem(id)
		Tpl.QualityOutline(b, b == OpenMailPackageButton and q or nil)
	end
end

local function reading()
	local o = OpenMailFrame
	local Lc = N.reading
	for _, r in ipairs({ OpenMailFrameIcon, OpenMailFrameTopLeft, OpenMailFrameTopRight, OpenMailFrameBotLeft,
		OpenMailFrameBotRight, OpenMailTitleText }) do
		r:SetAlpha(0)
	end
	o:SetWidth(N.window[1])
	o:SetHeight(N.window[2])
	o:SetHitRectInsets(0, 0, 0, 0)
	place(o, "TOPLEFT", MailFrame, "TOPRIGHT", Lc.position[1], Lc.position[2])
	local skin = Tpl.PortraitWindow(o, {
		portrait = ART.icon, portraitSide = N.portrait.side, portraitX = N.portrait.x, portraitY = N.portrait.y,
		title = OPENMAIL,
	})
	o.foreverSkin = skin
	skin.inset = inset(o)
	placeInset(skin.inset, o, Lc.inset)
	place(OpenMailSenderLabel, "TOPRIGHT", o, "TOPLEFT", Lc.sender[1], Lc.sender[2])
	place(OpenMailSubjectLabel, "TOPRIGHT", o, "TOPLEFT", Lc.subject[1], Lc.subject[2])
	OpenMailSender:SetJustifyH("LEFT")
	place(OpenMailReportSpamButton, "TOPRIGHT", o, "TOPRIGHT", Lc.spam[1], Lc.spam[2])
	place(OpenMailScrollFrame, "TOPLEFT", o, "TOPLEFT", Lc.scroll[1], Lc.scroll[2])
	blankBarBackground(OpenMailScrollFrame)
	Tpl.BarAt(OpenMailScrollFrameScrollBar, OpenMailScrollFrame, Lc.bar[1], Lc.bar[2], Lc.bar[3])
	-- The bar shows only when needed; the text and the page take its room (296 / 276)
	local Pp = N.stationery
	Tpl.BarByContent(OpenMailScrollFrame, function(hasBar)
		OpenMailScrollFrame:SetWidth(hasBar and 296 or Pp.scroll)
		OpenMailScrollChildFrame:SetWidth(hasBar and 296 or Pp.scroll)
		OpenMailBodyText:SetWidth(hasBar and 276 or Pp.reading)
		OpenStationeryBackgroundLeft:SetWidth(Pp.left + (hasBar and 0 or Pp.noBar))
	end)
	place(OpenMailCancelButton, "BOTTOMRIGHT", o, "BOTTOMRIGHT", Lc.close[1], Lc.close[2])
	Tpl.CloseButton(OpenMailCloseButton, o)
	OpenMailCloseButton:SetFrameLevel(o:GetFrameLevel() + 22)
	hooksecurefunc("OpenMail_Update", C.AfterRead)
end

-- ------------------------------------------------------------ window

local function tabs(f)
	local S = ForeverUI.Social
	local O = N.tab
	C.tabs = {}
	for i, text in ipairs({ INBOX, SENDMAIL }) do local i = i;
		local o = S.createTab(f, "ForeverUIMailTab" .. i, false)
		o:SetText(text)
		if i == 1 then
			o:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", O.x, O.y)
		else
			o:SetPoint("TOPLEFT", C.tabs[i - 1], "TOPRIGHT", O.gap, 0)
		end
		-- Does what the client's tab does
		_M.SetScript(o, "OnClick", function()
			MailFrameTab_OnClick(i)
		end)
		C.tabs[i] = o
		ForeverUI.Suppress(_G["MailFrameTab" .. i])
	end
end

function C.Skin()
	local f = MailFrame
	if not f or f.foreverSkin then return end
	-- 3.3.5 art: the unnamed icon and the four corner pieces
	for _, r in ipairs({ _M.GetRegions(f) }) do
		if r:GetObjectType() == "Texture" then
			r:SetAlpha(0)
		end
	end
	f:SetWidth(N.window[1])
	f:SetHeight(N.window[2])
	f:SetHitRectInsets(0, 0, 0, 0)
	local skin = Tpl.PortraitWindow(f, {
		portrait = ART.icon, portraitSide = N.portrait.side, portraitX = N.portrait.x, portraitY = N.portrait.y,
		title = INBOX,
	})
	f.foreverSkin = skin
	skin.inset = inset(f)
	-- Inbox and send frames fill the window (TOPLEFT / BOTTOMRIGHT)
	for _, c in ipairs({ InboxFrame, SendMailFrame }) do
		c:ClearAllPoints()
		c:SetPoint("TOPLEFT", f, "TOPLEFT", 0, 0)
		c:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", 0, 0)
		-- (the size follows the anchors; also set for code that reads it right away)
		c:SetWidth(N.window[1])
		c:SetHeight(N.window[2])
	end
	Tpl.CloseButton(InboxCloseButton, f)
	InboxCloseButton:SetFrameLevel(f:GetFrameLevel() + 22)
	inbox()
	sending(f)
	reading()
	tabs(f)
	hooksecurefunc("MailFrameTab_OnClick", C.AfterTab)
	C.AfterTab()
end

C.Skin()
end)
