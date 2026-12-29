ForeverUI_File(function() setfenv(1, ForeverUI_Env)
-- ForeverUI for 1.12: the quest log. The client's two-pane window stays, with its list, details
-- and buttons; the frame, the backgrounds and the buttons become camelot's.

local ForeverUI = ForeverUI or {}
_G.ForeverUI = ForeverUI

local Tpl = ForeverUI.Templates
local Q = {}
ForeverUI.QuestLog = Q

local SEP = string.char(92)
local ART = "Interface\\AddOns\\ForeverUI\\art" .. SEP .. "questframe" .. SEP
local N = { width = 684, height = 456, listX = 12, listY = -66, listW = 302, listH = 354, gap = 30, detailW = 300 }

local function place(r, ...)
	r:ClearAllPoints()
	r:SetPoint(_va(arg))
end

local function clearTextures(f)
	for _, r in ipairs({ _M.GetRegions(f) }) do
		if r:GetObjectType() == "Texture" then r:SetAlpha(0) end
	end
end

function Q.Skin()
	local f = QuestLogFrame
	if not f or f.foreverSkin then return end
	clearTextures(f)
	f:SetWidth(N.width)
	f:SetHeight(N.height)
	f:SetHitRectInsets(0, 0, 0, 0)
	local skin = Tpl.PortraitWindow(f, { portraitSide = 48, portraitX = 1, portraitY = 1.5, title = QUEST_LOG,
		portrait = ART .. "ui-questlog-bookicon" })
	f.foreverSkin = skin
	QuestLogTitleText:SetAlpha(0)
	Tpl.CloseButton(QuestLogFrameCloseButton, f)
	QuestLogFrameCloseButton:SetFrameLevel(f:GetFrameLevel() + 22)

	-- the list, on camelot's quest list background
	local list = CreateFrame("Frame", nil, f)
	list:SetPoint("TOPLEFT", f, "TOPLEFT", N.listX - 6, N.listY + 4)
	list:SetWidth(N.listW + 32)
	list:SetHeight(N.listH + 8)
	list:SetFrameLevel(f:GetFrameLevel())
	local back = _M.CreateTexture(list, nil, "BORDER")
	ForeverUI.SetAtlas(back, "questlog-main-background-2x", true)
	back:SetAllPoints(list)
	Tpl.NineSlice(f, "InsetFrameTemplate", list)
	place(QuestLogListScrollFrame, "TOPLEFT", f, "TOPLEFT", N.listX, N.listY)
	QuestLogListScrollFrame:SetHeight(N.listH)
	place(QuestLogTitle1, "TOPLEFT", f, "TOPLEFT", N.listX, N.listY)
	clearTextures(QuestLogListScrollFrame)
	Tpl.Bar(QuestLogListScrollFrameScrollBar)

	-- the details, on parchment
	local detail = CreateFrame("Frame", nil, f)
	detail:SetPoint("TOPLEFT", list, "TOPRIGHT", 2, 0)
	detail:SetWidth(N.detailW + 34)
	detail:SetHeight(N.listH + 8)
	detail:SetFrameLevel(f:GetFrameLevel())
	local paper = _M.CreateTexture(detail, nil, "BORDER")
	ForeverUI.SetAtlas(paper, "questbg-parchment", true)
	paper:SetAllPoints(detail)
	Tpl.NineSlice(f, "InsetFrameTemplate", detail)
	place(QuestLogDetailScrollFrame, "TOPLEFT", detail, "TOPLEFT", 8, -5)
	QuestLogDetailScrollFrame:SetHeight(N.listH - 2)
	clearTextures(QuestLogDetailScrollFrame)
	Tpl.Bar(QuestLogDetailScrollFrameScrollBar)

	-- the empty log: the text alone
	clearTextures(EmptyQuestLogFrame)
	EmptyQuestLogFrame:EnableMouse(false)
	place(QuestLogNoQuestsText, "CENTER", list, "CENTER", 0, 40)

	-- header: collapse all, tracking, quest count
	clearTextures(QuestLogCollapseAllButton)
	for _, r in ipairs({ QuestLogCollapseAllButton:GetNormalTexture() }) do r:SetAlpha(1) end
	place(QuestLogExpandButtonFrame, "TOPLEFT", f, "TOPLEFT", 66, -32)
	place(QuestLogTrack, "TOPLEFT", f, "TOPLEFT", 140, -36)
	place(QuestLogQuestCount, "TOPRIGHT", f, "TOPRIGHT", -20, -40)

	-- buttons
	for _, b in ipairs({ QuestLogFrameAbandonButton, QuestFramePushQuestButton, QuestFrameExitButton }) do
		Tpl.PanelButton(b)
	end
	place(QuestLogFrameAbandonButton, "BOTTOMLEFT", f, "BOTTOMLEFT", 6, 5)
	place(QuestFramePushQuestButton, "LEFT", QuestLogFrameAbandonButton, "RIGHT", 2, 0)
	place(QuestFrameExitButton, "BOTTOMRIGHT", f, "BOTTOMRIGHT", -8, 5)
end

Q.Skin()
end)
