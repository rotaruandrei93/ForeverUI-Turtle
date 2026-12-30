ForeverUI_File(function() setfenv(1, ForeverUI_Env)
-- TurtleMail and Postal in our mail window: their third tab, their pages and attachments were placed
-- for the client's window, 384 x 512 with an empty edge around it; ours ends where it is seen.

local ForeverUI = ForeverUI or {}
_G.ForeverUI = ForeverUI

local C, Sk, S, X, Tpl = ForeverUI.Mail, ForeverUI.Skins, ForeverUI.Social, ForeverUI.Extras, ForeverUI.Templates
-- where the client's window begins, seen from ours
local LEFT, TOP = -14, 12

local function place(r, ...)
	if not r then return end
	r:ClearAllPoints()
	r:SetPoint(unpack(arg))
end

-- a tab of ours for the third one, there when theirs is
local function thirdTab()
	local f, theirs = MailFrame, _G["MailFrameTab3"]
	if not theirs or not C.tabs or C.tabs[3] then return end
	local o = S.createTab(f, "ForeverUIMailTab3", false)
	o:SetText(theirs:GetText() or "")
	o:SetPoint("TOPLEFT", C.tabs[2], "TOPRIGHT", 3, 0)
	_M.SetScript(o, "OnClick", function()
		PlaySound("igCharacterInfoTab")
		_G["MailFrameTab_OnClick"](3)
		C.AfterTab()
	end)
	C.tabs[3] = o
	-- theirs is asked whether it is shown, and stays out of sight
	theirs:SetAlpha(0)
	theirs:EnableMouse(false)
	local was
	X.Every(0.1, function()
		if not f:IsVisible() then return end
		if theirs:IsShown() then o:Show() else o:Hide() end
		if o:GetText() ~= theirs:GetText() then
			o:SetText(theirs:GetText() or "")
			was = nil
		end
		if was ~= f.selectedTab then
			was = f.selectedTab
			C.AfterTab()
		end
	end)
	-- the window's name on their page
	local after = C.AfterTab
	C.AfterTab = function()
		after()
		if f.selectedTab == 3 and f.foreverSkin then f.foreverSkin.title:SetText(o:GetText() or "") end
	end
	C.AfterTab()
end

local function page(frame)
	frame:SetFrameLevel(MailFrame:GetFrameLevel() + 2)
	place(frame, "TOPLEFT", MailFrame, "TOPLEFT", LEFT, TOP)
end

local function postal()
	page(_G["PostalFrame"])
	thirdTab()
	_G["PostalTitleText"]:SetAlpha(0)
	place(_G["PostalMailButton"], "RIGHT", _G["PostalCancelButton"], "LEFT", 0, 0)
	_G["PostalHelpText"]:SetWidth(300)
	Sk.Box(_G["PostalNameEditBox"])
	Sk.Box(_G["PostalSubjectEditBox"])
	local own = C.openAll
	-- it opens all as well
	if own and _G["PostalInboxOpenButton"] then own:Hide() own.Show = own.Hide end
	place(_G["MailItem1"], "TOPLEFT", InboxFrame, "TOPLEFT", 13, -76)
	place(_G["PostalInboxReturnButton"], "TOPRIGHT", InboxFrame, "TOP", -5, -32)
	place(_G["PostalInboxOpenButton"], "TOPLEFT", InboxFrame, "TOP", 5, -32)
	for i = 1, 7 do
		local item, expire = _G["MailItem" .. i], _G["MailItem" .. i .. "ExpireTime"]
		item:SetWidth(312)
		place(expire, "TOPRIGHT", item, "TOPRIGHT", -4, -5)
	end
	for i = 1, 21 do
		local b = _G["PostalButton" .. i]
		if b then Tpl.Outline(b) end
	end
	if _G["PostalAcceptSendFrame"] then Sk.Dialog(_G["PostalAcceptSendFrame"]) end
end

-- TurtleMail counts from the width of the client's frame: its rows again, for ours
local function attachments()
	local shown = 0
	for i = 1, 21 do
		if _G["MailAttachment" .. i]:IsShown() then shown = i end
	end
	local rows = math.max(1, math.ceil(shown / 7))
	local height = 12 + 39 * rows + 5 * (rows - 1)
	for i = 1, shown do
		local b = _G["MailAttachment" .. i]
		local row = math.floor((i - 1) / 7)
		place(b, "TOPLEFT", SendMailFrame, "BOTTOMLEFT", 16 + math.mod(i - 1, 7) * 44, 82 + height - 6 - row * 44)
		local q
		if b.item then
			local _, _, id = string.find(GetContainerItemLink(b.item[1], b.item[2]) or "", "item:(%d+)")
			if id then q = select(3, GetItemInfo(tonumber(id))) end
		end
		Tpl.QualityOutline(b, q)
	end
	place(SendMailMoneyText, "TOPLEFT", SendMailFrame, "BOTTOMLEFT", 16, 78)
	-- the letter takes the rest, down to the bar above the attachments
	local scroll = 424 - 83 - (82 + height) - 14
	SendMailScrollFrame:SetHeight(scroll)
	SendMailScrollChildFrame:SetHeight(scroll)
	place(_G["MailHorizontalBarLeft"], "TOPLEFT", SendMailFrame, "BOTTOMLEFT", 2, 82 + height + 13)
	for _, t in ipairs({ StationeryBackgroundLeft, StationeryBackgroundRight }) do
		t:SetHeight(scroll)
		t:SetTexCoord(0, 1, 0, math.min(1, scroll / 256))
	end
end

local function turtleMail()
	page(_G["TurtleMailLogFrame"])
	thirdTab()
	if _G["TurtleMailLogTitleText"] then _G["TurtleMailLogTitleText"]:SetAlpha(0) end
	Sk.Inside(_G["TurtleMailLogFrame"])
	place(_G["TurtleMailLogReceivedButton"], "RIGHT", _G["TurtleMailLogSentButton"], "LEFT", 0, 0)
	-- the bars of one letter have no place among the rows
	for _, bar in ipairs({ _G["SendMailHorizontalBarLeft2"], _G["SendMailHorizontalBarLeft"] }) do Sk.Hide(bar) end
	Sk.Strip(SendMailFrame, "ui-classtrainer-horizontalbar")
	for _, bar in ipairs({ _G["MailHorizontalBarLeft"], _G["MailHorizontalBarRight"] }) do
		bar:Show()
		bar:SetAlpha(1)
	end
	Sk.Strip(_G["SendMailPackageButton"])
	for _, child in ipairs({ _G["SendMailPackageButton"]:GetChildren() }) do
		if not child:GetName() then child:Hide() end
	end
	_G["SendMailPackageButton"]:EnableMouse(false)
	Sk.Check(_G["SendMailCODAllButton"])
	local own, theirs = C.openAll, _G["TurtleMailOpenMailButton"]
	if own and theirs then
		own:Hide()
		own.Show = own.Hide
		place(theirs, "CENTER", InboxFrame, "BOTTOM", 0, 26)
	end
	if _G["MoneyReceived"] then place(_G["MoneyReceived"], "TOP", InboxFrame, "TOP", 10, -36) end
	hooksecurefunc("SendMailFrame_Update", attachments)
	if SendMailFrame:IsVisible() then attachments() end
end

X.Late(function()
	if not C or not MailFrame.foreverSkin then return end
	if _G["PostalFrame"] and Sk.Looks("Postal") then postal() end
	if _G["TurtleMailLogFrame"] and Sk.Looks("TurtleMail") then turtleMail() end
end)
end)
