ForeverUI_File(function() setfenv(1, ForeverUI_Env)
-- ForeverUI for 1.12: camelot's quest tracker, in place of QuestWatchFrame. The client's own watch
-- list (shift-click in the quest log, automatic watching) decides which quests are in it.

local ForeverUI = ForeverUI or {}
_G.ForeverUI = ForeverUI

local L = ForeverUI.L
local T = {}
ForeverUI.ObjectiveTracker = T

local G = { width = 260, headerH = 32, textX = 7, blockX = 20, firstY = -10, gapY = -10, rowGap = 4,
	button = 16, check = 16, x = -110, y = -275, minHeight = 140 }
local COLOR = {
	normal = { 0.8, 0.8, 0.8 }, normalHover = { 1, 1, 1 },
	header = { 0.749, 0.612, 0 }, headerHover = { 1, 0.824, 0 },
	finished = { 0.6, 0.6, 0.6 }, title = { 1, 0.824, 0 },
}
local FONT = "Fonts" .. string.char(92) .. "FRIZQT__.TTF"

local fonts = {}
local function font(fs, size)
	-- as many points bigger or smaller as chosen
	fs.foreverSize = size
	fonts[_len(fonts) + 1] = fs
	fs:SetFont(FONT, size + (ForeverUIDB and ForeverUIDB.trackerFont or 0))
	fs:SetShadowOffset(1, -1)
	fs:SetShadowColor(0, 0, 0, 1)
	fs:SetJustifyH("LEFT")
	fs:SetJustifyV("TOP")
end

local function color(fs, c)
	fs:SetTextColor(c[1], c[2], c[3])
end

local function settings()
	ForeverUIDB = ForeverUIDB or {}
	ForeverUIDB.tracking = ForeverUIDB.tracking or {}
	return ForeverUIDB.tracking
end

local frame = CreateFrame("Frame", "ForeverUIObjectiveTracker", UIParent)
frame:SetWidth(G.width)
frame:SetHeight(G.minHeight)
T.frame = frame
ForeverUI.Layout.Register(frame, "tracking", L.OBJECTIVETRACKER_EDIT_LABEL, "TOPRIGHT", "TOPRIGHT", G.x, G.y)

local header = CreateFrame("Frame", nil, frame)
header:SetWidth(G.width)
header:SetHeight(G.headerH)
header:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, 0)
local background = _M.CreateTexture(header, nil, "BACKGROUND")
ForeverUI.SetAtlas(background, "ui-questtracker-primary-objective-header")
background:SetPoint("CENTER", header, "CENTER", 0, 0)
local title = _M.CreateFontString(header, nil, "ARTWORK")
font(title, 14)
color(title, COLOR.title)
title:SetPoint("LEFT", header, "LEFT", G.textX, 0)
title:SetText(L.OBJECTIVETRACKER_ALL_OBJECTIVES)
local shrink = CreateFrame("Button", nil, header)
shrink:SetWidth(18)
shrink:SetHeight(19)
shrink:SetPoint("RIGHT", header, "RIGHT", -1, 0)
shrink.up = _M.CreateTexture(shrink, nil, "ARTWORK")
shrink.up:SetAllPoints(shrink)
local glow = _M.CreateTexture(shrink, nil, "HIGHLIGHT")
ForeverUI.SetAtlas(glow, "ui-questtrackerbutton-red-highlight", true)
glow:SetAllPoints(shrink)
glow:SetBlendMode("ADD")
T.header, T.shrink = header, shrink

function T.Look()
	if ForeverUIDB and ForeverUIDB.noTrackerHeader then background:Hide() else background:Show() end
	for _, fs in ipairs(fonts) do fs:SetFont(FONT, fs.foreverSize + (ForeverUIDB and ForeverUIDB.trackerFont or 0)) end
	if T.Update then T.Update() end
end

local body = CreateFrame("Frame", nil, frame)
body:SetWidth(G.width)
body:SetHeight(1)
body:SetPoint("TOPLEFT", header, "BOTTOMLEFT", 0, 0)

-- opens the quest log on a quest
local function openQuest(index)
	if not QuestLogFrame:IsShown() then ShowUIPanel(QuestLogFrame) end
	QuestLog_SetSelection(index)
	QuestLog_Update()
end

local function untrack(index)
	RemoveQuestWatch(index)
	QuestWatch_Update()
	QuestLog_Update()
end

-- right click: what can be done with a quest
local menu = CreateFrame("Frame", "ForeverUITrackerMenu", UIParent, "UIDropDownMenuTemplate")
menu:Hide()
local function share(channel)
	return function()
		local old = GetQuestLogSelection()
		SelectQuestLogEntry(menu.quest)
		if channel then
			local title, level = GetQuestLogTitle(menu.quest)
			local text = string.format("[%d] %s", level or 0, title or "")
			for i = 1, GetNumQuestLeaderBoards(menu.quest) or 0 do
				local line = GetQuestLogLeaderBoard(i, menu.quest)
				if line and string.len(text) + string.len(line) < 240 then text = text .. (i == 1 and " - " or ", ") .. line end
			end
			SendChatMessage(text, channel)
		else
			QuestLogPushQuest()
		end
		SelectQuestLogEntry(old)
	end
end
local function fillMenu()
	local OT = ForeverUI.OptionsTexts
	local add = _G["UIDropDownMenu_AddButton"]
	local name = GetQuestLogTitle(menu.quest)
	add({ text = name, isTitle = 1, notCheckable = 1 })
	add({ text = OT.trackerOpen, notCheckable = 1, func = function() openQuest(menu.quest) end })
	add({ text = OT.trackerUntrack, notCheckable = 1, func = function() untrack(menu.quest) end })
	local old = GetQuestLogSelection()
	SelectQuestLogEntry(menu.quest)
	local can = GetQuestLogPushable()
	SelectQuestLogEntry(old)
	if can and GetNumPartyMembers() > 0 then add({ text = OT.trackerShare, notCheckable = 1, func = share() }) end
	if GetNumPartyMembers() > 0 then add({ text = OT.trackerParty, notCheckable = 1, func = share("PARTY") }) end
	if GetNumRaidMembers() > 0 then add({ text = OT.trackerRaid, notCheckable = 1, func = share("RAID") }) end
	if IsInGuild() then add({ text = OT.trackerGuild, notCheckable = 1, func = share("GUILD") }) end
end
local function openMenu(index)
	menu.quest = index
	_G["UIDropDownMenu_Initialize"](menu, fillMenu, "MENU")
	_G["ToggleDropDownMenu"](1, nil, menu, "cursor", 0, 0)
end
T.menu, T.fillMenu = menu, fillMenu

local blocks = {}
local function createBlock(n)
	local b = CreateFrame("Button", "ForeverUIObjectiveTrackerBlock" .. n, body)
	b:SetWidth(G.width - G.blockX)
	_M.RegisterForClicks(b, "LeftButtonUp", "RightButtonUp")
	b.title = _M.CreateFontString(b, nil, "ARTWORK")
	font(b.title, 12)
	b.title:SetWidth(G.width - G.blockX - 4)
	b.title:SetPoint("TOPLEFT", b, "TOPLEFT", 0, 0)
	b.lines = {}
	local function paint(self, hover)
		local c = not hover and self.level and not (ForeverUIDB and ForeverUIDB.noQuestColors) and GetDifficultyColor(self.level)
		if c then
			self.title:SetTextColor(c.r, c.g, c.b)
		else
			color(self.title, hover and COLOR.headerHover or COLOR.header)
		end
		for _, l in ipairs(self.lines) do
			color(l.text, l.done and COLOR.finished or (hover and COLOR.normalHover or COLOR.normal))
		end
	end
	b.paint = paint
	_M.SetScript(b, "OnEnter", function(self) paint(self, true) end)
	_M.SetScript(b, "OnLeave", function(self) paint(self, false) end)
	_M.SetScript(b, "OnClick", function(self, button)
		PlaySound("igMainMenuOptionCheckBoxOn")
		if self.recipe then
			T.RecipeClick(self.recipe, button)
		elseif button == "RightButton" then
			openMenu(self.quest)
		elseif IsShiftKeyDown() then
			untrack(self.quest)
		else
			openQuest(self.quest)
		end
	end)
	blocks[n] = b
	return b
end

local function createLine(b, n)
	local l = { text = _M.CreateFontString(b, nil, "ARTWORK"), mark = _M.CreateTexture(b, nil, "ARTWORK") }
	font(l.text, 12)
	l.text:SetWidth(G.width - G.blockX - 18)
	l.dash = _M.CreateFontString(b, nil, "ARTWORK")
	font(l.dash, 12)
	color(l.dash, COLOR.normal)
	l.dash:SetText("-")
	ForeverUI.SetAtlas(l.mark, "ui-questtracker-tracker-check", true)
	l.mark.foreverKeep = true
	l.mark:SetWidth(G.check)
	l.mark:SetHeight(G.check)
	b.lines[n] = l
	return l
end

-- wrapped height of a text: 1.12's GetHeight already counts the lines once a width is set
local function height(fs)
	return math.max(12, _M.GetHeight(fs) or 12)
end

-- the first quest shown, when a chosen height leaves no room for all of them
local first = 1

function T.Update()
	QuestWatchFrame:Hide()
	-- Questline's list is in use
	if ForeverUI.Integrations.OtherTracker() then
		header:Hide()
		body:Hide()
		return
	end
	local shown, seen, cut = 0, 0, false
	local recipes = T.Recipes and T.Recipes() or {}
	local limit = ForeverUIDB and ForeverUIDB.trackerHeight
	if not limit then first = 1 end
	local y = G.firstY
	local collapsed = settings().collapsed
	local quests = GetNumQuestWatches() or 0
	for i = 1, quests + _len(recipes) do
		-- the recipes stand under the quests
		local recipe = recipes[i - quests]
		local index = recipe and recipe.name or not recipe and GetQuestIndexForWatch(i)
		local count = recipe and _len(recipe.lines) or index and GetNumQuestLeaderBoards(index) or 0
		if index and count > 0 then seen = seen + 1 end
		if index and count > 0 and seen >= first and not cut then
			shown = shown + 1
			local b = blocks[shown] or createBlock(shown)
			b.quest, b.recipe = index, recipe and recipe.name or nil
			local name, level
			if recipe then name = recipe.title else name, level = GetQuestLogTitle(index) end
			b.level = level
			b.title:SetText(name or "")
			local h = height(b.title)
			local used, done = 0, 0
			local texts = {}
			for j = 1, count do
				local text, finished, _
				if recipe then text, finished = recipe.lines[j][1], recipe.lines[j][2] else text, _, finished = GetQuestLogLeaderBoard(j, index) end
				texts[j] = { text or "", finished }
				if finished then done = done + 1 end
			end
			if done == count and not recipe then texts = { { L.OBJECTIVETRACKER_READY, false } } end
			for j, t in ipairs(texts) do
				used = j
				local l = b.lines[j] or createLine(b, j)
				l.done = t[2]
				l.text:SetText(t[1])
				l.text:ClearAllPoints()
				l.text:SetPoint("TOPLEFT", b, "TOPLEFT", 12, -h - G.rowGap)
				l.dash:ClearAllPoints()
				l.dash:SetPoint("TOPLEFT", b, "TOPLEFT", 2, -h - G.rowGap)
				l.mark:ClearAllPoints()
				l.mark:SetPoint("TOPLEFT", b, "TOPLEFT", -6, -h - G.rowGap + 2)
				l.text:Show()
				if t[2] then
					l.mark:Show()
					l.dash:Hide()
				else
					l.mark:Hide()
					l.dash:Show()
				end
				h = h + G.rowGap + height(l.text)
			end
			for j = used + 1, _len(b.lines) do
				local l = b.lines[j]
				l.text:Hide()
				l.mark:Hide()
				l.dash:Hide()
			end
			b:SetHeight(h)
			b:ClearAllPoints()
			b:SetPoint("TOPLEFT", body, "TOPLEFT", G.blockX, y)
			b.paint(b, false)
			b:Show()
			y = y - h + G.gapY
			-- the first one always stays, however long
			if limit and shown > 1 and G.headerH - y + G.gapY > limit then
				cut = true
				shown = shown - 1
			end
		end
	end
	for i = shown + 1, _len(blocks) do blocks[i]:Hide() end
	if shown == 0 and first > 1 then
		first = 1
		return T.Update()
	end
	T.cut = cut
	frame:SetHeight(limit or G.minHeight)
	frame:EnableMouseWheel(limit and not collapsed and (cut or first > 1) and true or false)
	if shown == 0 then
		header:Hide()
		body:Hide()
	else
		header:Show()
		if collapsed then body:Hide() else body:Show() end
	end
	shrink.up.foreverKeep = true
	ForeverUI.SetAtlas(shrink.up, collapsed and "ui-questtrackerbutton-expand-all" or "ui-questtrackerbutton-collapse-all", true)
end

_M.SetScript(frame, "OnMouseWheel", function(self, delta)
	local to = delta > 0 and math.max(1, first - 1) or T.cut and first + 1 or first
	if to ~= first then
		first = to
		T.Update()
	end
end)

_M.SetScript(shrink, "OnClick", function()
	PlaySound("igMainMenuOptionCheckBoxOn")
	local s = settings()
	s.collapsed = not s.collapsed or nil
	T.Update()
end)

_M.HookScript(QuestWatchFrame, "OnShow", function(self) self:Hide() end)
hooksecurefunc("QuestWatch_Update", T.Update)

local watcher = CreateFrame("Frame")
_M.RegisterEvent(watcher, "PLAYER_LOGIN")
_M.RegisterEvent(watcher, "QUEST_LOG_UPDATE")
_M.SetScript(watcher, "OnEvent", T.Update)

-- The time left for a quest stood under the minimap, where this list begins: beside it, on the side with room
local timer = _G["QuestTimerFrame"]
if timer then
	local function aside()
		if not frame:IsShown() or not frame:GetLeft() then return end
		local k = _M.GetEffectiveScale(frame) / _M.GetEffectiveScale(timer)
		timer:ClearAllPoints()
		if frame:GetLeft() * k > _M.GetWidth(timer) + 20 then
			timer:SetPoint("TOPRIGHT", frame, "TOPLEFT", -10, 0)
		else
			timer:SetPoint("TOPLEFT", frame, "TOPRIGHT", 10, 0)
		end
	end
	hooksecurefunc("UIParent_ManageFramePositions", aside)
	_M.HookScript(timer, "OnShow", aside)
end
end)
