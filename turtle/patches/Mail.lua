<<<<
function C.AfterSend()
	local P = N.pieces.sending
	local ranks = SendMailFrame.maxRowsShown or 1
	local first = SendMailAttachment1
====
function C.AfterSend()
	local P = N.pieces.sending
	local ranks = 1
	local first = SendMailPackageButton
>>>>
<<<<
	SendStationeryBackgroundLeft:SetTexture(ART.stationery .. "1")
	SendStationeryBackgroundRight:SetTexture(ART.stationery .. "2")
	local cx, cy = 0, ranks - 1
	for i = 1, ATTACHMENTS_MAX_SEND do
		local b = _G["SendMailAttachment" .. i]
....
		local name, _, _, q = GetSendMailItem(i)
		Tpl.QualityOutline(b, name and q or nil)
	end
end
====
	StationeryBackgroundLeft:SetTexture(ART.stationery .. "1")
	StationeryBackgroundRight:SetTexture(ART.stationery .. "2")
	-- 1.12 sends one item
	place(first, "TOPLEFT", SendMailFrame, "BOTTOMLEFT", 14, 78)
	local name, _, _, q = GetSendMailItem()
	Tpl.QualityOutline(first, name and q or nil)
end
>>>>
<<<<
		SendStationeryBackgroundLeft:SetWidth(Pp.left + (hasBar and 0 or Pp.noBar))
====
		StationeryBackgroundLeft:SetWidth(Pp.left + (hasBar and 0 or Pp.noBar))
>>>>
<<<<
	-- Each attachment's background: UI-Slot-Background at (-1, 1)
	for i = 1, ATTACHMENTS_MAX do
....
	end
	hooksecurefunc("SendMailFrame_Update", C.AfterSend)
====
	if SendMailStationeryButton then SendMailStationeryButton:Hide() end
	hooksecurefunc("SendMailFrame_Update", C.AfterSend)
>>>>
<<<<
	local P = N.pieces.reading
	local ranks = o.activeAttachmentRowPositions and #o.activeAttachmentRowPositions or 0
	local first = OpenMailAttachmentButton1
====
	local P = N.pieces.reading
	local shown = {}
	for _, b in ipairs({ OpenMailLetterButton, OpenMailPackageButton, OpenMailMoneyButton }) do
		if b:IsShown() then
			shown[#shown + 1] = b
		end
	end
	local ranks = #shown > 0 and 1 or 0
	local first = OpenMailPackageButton
>>>>
<<<<
	if (o.itemButtonCount or 0) > 0 then
====
	if ranks > 0 then
>>>>
<<<<
	if ranks > 0 and o.activeAttachmentButtons then
....
end

local function reading()
====
	for k, b in ipairs(shown) do
		place(b, "TOPLEFT", o, "BOTTOMLEFT", indentX + stepX * (k - 1), indentY + iconY)
		local _, _, _, q = GetInboxItem(id)
		Tpl.QualityOutline(b, b == OpenMailPackageButton and q or nil)
	end
end

local function reading()
>>>>
<<<<
			MailFrameTab_OnClick(_G["MailFrameTab" .. i], i)
====
			MailFrameTab_OnClick(i)
>>>>
<<<<
		choice = { 20, 12 }, moneyInset = { 4, 4, 170, 27 }, moneyBorder = { 7, 6, 166, 25 },
====
		choice = { -2, 12 }, moneyInset = { 4, 4, 170, 27 }, moneyBorder = { 7, 6, 166, 25 },
>>>>
<<<<
	fs:SetPoint("LEFT", OpenMailSenderLabel, "RIGHT", 5, 0)
....
		fs:SetPoint("RIGHT", o, "RIGHT", Lc.senderEnd[2], 0)
	end
====
	fs:SetPoint("LEFT", OpenMailSenderLabel, "RIGHT", 5, 0)
	fs:SetWidth(200)
>>>>
<<<<
	local scroll = 249 - height
====
	local scroll = 254
>>>>

<<<<
	local g = piece(0.953125, 0.9921875, 0, 0.296875)
====
	-- (the right end mirrored: the left one of the picture is grey)
	local g = piece(0.0546875, 0, 0, 0.296875)
>>>>
