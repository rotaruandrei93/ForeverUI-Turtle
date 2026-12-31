<<<<
		InspectSwitchTabs(self:GetID())
	end)
====
		ToggleInspect(I.PAGES[self:GetID()])
		I.UpdateTabs()
	end)
>>>>
<<<<
-- ------------------------------------------------------------ Character page
====
-- Turtle's pages, in the order of its four bottom tabs
I.PAGES = { "InspectPaperDollFrame", "InspectHonorFrame", "InspectArenaFrame", "InspectTalentsFrame" }
I.LABELS = { CHARACTER, HONOR, ARENA or "Arena", TALENTS }
I.ICONS = { nil, nil, TABS .. "achievement_general_stayclassy", TABS .. "ability_marksmanship" }

-- A Turtle page is drawn for the client's 384 x 512 window: its parchment goes, and the whole
-- page moves so that its content lands inside camelot's smaller frame
local function movePage(name)
	local p = _G[name]
	if not p then return end
	for _, r in ipairs({ p:GetRegions() }) do
		if r:GetObjectType() == "Texture" and string.find(string.lower(r:GetTexture() or ""), "character-general", 1, true) then
			r:SetAlpha(0)
		end
	end
	p:ClearAllPoints()
	p:SetPoint("TOPLEFT", InspectFrame, "TOPLEFT", -7, 14)
	p:SetWidth(384)
	p:SetHeight(512)
	p:EnableMouse(false)
end

-- ------------------------------------------------------------ Character page
>>>>
<<<<
	-- talents button, enabled from level 10 (InspectFrame_UpdateTalentTab)
....
	I.talents = b
====
	-- (no talents button: the side tab opens the same page)
>>>>
<<<<
	local level = UnitLevel(unit) or 0
	I.talents:Activate(not (level > 0 and level < N.talents.minLevel))
====
>>>>
<<<<
	level = { y = -27, l = 220 },
====
	level = { y = -35, l = 220 },
>>>>
<<<<
	f:SetHeight(N.window[2])
====
	f:SetHeight(N.window[2])
	-- as high as the character sheet beside it
	f:SetScale(544 / 476)
	-- and what opens beside it stays clear of its tabs
	f.foreverRoom = N.window[1] + 62
	I.Panel()
	-- small from the start: the client fits the figure to the window as large as it is then, and
	-- one that shrank afterwards was left with a figure a fifth too small
	if ForeverUI.WindowFit then ForeverUI.WindowFit("InspectFrame") end
	ForeverUI.KeepModelFit(InspectModelFrame, function() return f.unit end, nil, true)
	_M.HookScript(f, "OnUpdate", I.Panel)
	_M.HookScript(f, "OnHide", I.Panel)
>>>>
<<<<
	local p = positions()[KEY]
	if not f or not p then return end
	f:ClearAllPoints()
	f:SetPoint("TOP", UIParent, "TOP", p.x, p.y)
====
	local p = positions()[KEY]
	if not f then return end
	local k = f:GetScale()
	if p then
		f:ClearAllPoints()
		f:SetPoint("TOP", UIParent, "TOP", p.x / k, p.y / k)
		return
	end
	-- (else WindowStack.lua puts it beside the others)
>>>>
<<<<
	return cx - ux, top - uiTop
====
	local k = frame:GetScale()
	return cx * k - ux, top * k - uiTop
>>>>
<<<<
		f:SetPoint("TOP", UIParent, "TOP", x, y)
		-- we keep the position: stop the client from saving it too
====
		f:SetPoint("TOP", UIParent, "TOP", x / f:GetScale(), y / f:GetScale())
		-- we keep the position: stop the client from saving it too
>>>>
<<<<
	local left, right = InspectModelRotateLeftButton, InspectModelRotateRightButton
====
	local left, right = InspectModelFrameRotateLeftButton, InspectModelFrameRotateRightButton
>>>>
<<<<
	o[2].icon:SetTexture(TABS .. "Inv_SideTab_Honor_" .. faction .. "_c60")
====
	o[2].icon:SetTexture(TABS .. "Inv_SideTab_Honor_" .. faction .. "_c60")
	for i = 3, 4 do o[i].icon:SetTexture(I.ICONS[i]) end
>>>>
<<<<
	for i = 1, 3 do
		local t = _G["InspectFrameTab" .. i]
		t:SetAlpha(0)
		t:EnableMouse(false)
		t:Hide()
	end
====
	for i = 1, 4 do
		local t = _G["InspectFrameTab" .. i]
		if t then ForeverUI.Suppress(t) end
	end
>>>>
<<<<
	I.tabs = { createTab(bar, 1, CHARACTER_INFO), createTab(bar, 2, PLAYER_V_PLAYER) }
	I.tabs[1]:SetPoint("TOPLEFT", bar, "TOPLEFT", 0, 0)
	I.tabs[2]:SetPoint("TOPLEFT", I.tabs[1], "BOTTOMLEFT", 0, O.gap)
	skinCharacter(inset)
	buildPvP(f, inset)
====
	I.tabs = {}
	for i = 1, 4 do
		I.tabs[i] = createTab(bar, i, I.LABELS[i])
		if i == 1 then
			I.tabs[i]:SetPoint("TOPLEFT", bar, "TOPLEFT", 0, 0)
		else
			I.tabs[i]:SetPoint("TOPLEFT", I.tabs[i - 1], "BOTTOMLEFT", 0, O.gap)
			movePage(I.PAGES[i])
		end
	end
	ForeverUI.HonorTab.Inspect()
	skinCharacter(inset)
>>>>
<<<<
	hooksecurefunc("InspectSwitchTabs", I.UpdateTabs)
	hooksecurefunc("InspectFrame_UnitChanged", I.Update)
====
	hooksecurefunc("ToggleInspect", I.UpdateTabs)
>>>>
<<<<
	model = { x = 52, y = -66, l = 231, h = 320, arrowsY = -2, arrowsGap = 4 },
====
	-- The client fits the figure to the height of its frame, half of which stays empty: ours goes
	-- from under the title bar to below the weapons, so that it is as large as on the character sheet
	-- (it starts below the strip with the level: a weapon on the back reached over that)
	model = { x = 4, y = -63, l = 345, h = 402, top = 3, arrowsY = -68, arrowsGap = 4 },
>>>>
<<<<
	place(left, "TOP", model, "TOP", -half, M.arrowsY)
	place(right, "TOP", model, "TOP", half, M.arrowsY)
====
	place(left, "TOP", p, "TOP", -half, M.arrowsY)
	place(right, "TOP", p, "TOP", half, M.arrowsY)
	-- the title bar above stays free for the mouse
	model:SetHitRectInsets(0, 0, M.top, 0)
>>>>
<<<<
	-- race background under the model (page regions), then the black veil
	local F = N.background
....
	I.background, I.veil = background, veil
====
	-- the scenery of the race over the whole page, as on the character sheet (CharacterFrame.lua):
	-- four pieces under the model, and the shade over them
	local background = {}
	for i, c in ipairs({ { 0.171875, 1, 0.0392156862745098, 1 }, { 0, 0.296875, 0.0392156862745098, 1 },
		{ 0.171875, 1, 0, 0.62 }, { 0, 0.296875, 0, 0.62 } }) do
		local t = p:CreateTexture(nil, "BORDER")
		t:SetTexCoord(c[1], c[2], c[3], c[4])
		background[i] = t
	end
	local EDGE, FOOT = -80, 116
	background[1]:SetPoint("TOPLEFT", inset, "TOPLEFT", 2, -2)
	background[1]:SetPoint("BOTTOMRIGHT", inset, "BOTTOMRIGHT", EDGE, FOOT)
	background[2]:SetPoint("TOPLEFT", inset, "TOPRIGHT", EDGE, -2)
	background[2]:SetPoint("BOTTOMRIGHT", inset, "BOTTOMRIGHT", -2, FOOT)
	background[3]:SetPoint("TOPLEFT", inset, "BOTTOMLEFT", 2, FOOT)
	background[3]:SetPoint("BOTTOMRIGHT", inset, "BOTTOMRIGHT", EDGE, 2)
	background[4]:SetPoint("TOPLEFT", inset, "BOTTOMRIGHT", EDGE, FOOT)
	background[4]:SetPoint("BOTTOMRIGHT", inset, "BOTTOMRIGHT", -2, 2)
	local veil = p:CreateTexture(nil, "ARTWORK")
	ForeverUI.SetAtlas(veil, "ui-character-info-racebg-overlay", true)
	veil:SetPoint("TOPLEFT", inset, "TOPLEFT", 2, -2)
	veil:SetPoint("BOTTOMRIGHT", inset, "BOTTOMRIGHT", -2, 2)
	I.background, I.veil = background, veil
>>>>
<<<<
	I.frame = c
====
	I.frame = c
	-- no frame inside the scenery: the sheet has none
	for _, t in pairs(c) do t:Hide() end
>>>>
<<<<
	for i, t in ipairs(I.background) do t:SetTexture(file .. i) end
====
	for i, t in ipairs(I.background) do
		t:SetTexture(file .. i)
		-- a race without scenery of its own
		if not t:GetTexture() then
			t:SetTexture("Interface\\DressUpFrame\\DressUpBackground-" .. (faction == "Horde" and "Orc" or "Human") .. i)
		end
	end
	local _, race = UnitRace(unit)
	I.veil:SetAlpha(({ HUMAN = 1, DWARF = 0.93, GNOME = 0.93, NIGHTELF = 0.5, TROLL = 0.85, ORC = 0.75, SCOURGE = 0.2 })[string.upper(race or "")] or 0.85)
>>>>
<<<<
	window = { 338, 424 },
====
	-- (taller than camelot's 424, as is the character sheet: the figures of the tall races fit
	-- between the arrows and the weapons)
	-- (and as wide as the left half of the sheet)
	window = { 355, 481 },
>>>>
<<<<
	slot = 37, gap = 4, left = { 4, -2 }, right = { -4, -2 },
====
	slot = 37, gap = 9, left = { 4, -10 }, right = { -4, -10 },
>>>>
<<<<
	I.UpdateTabs()
end

function I.Skin()
====
	local lower = ForeverUI.FigureLower(unit) * 0.8
	place(InspectModelFrame, "TOPLEFT", InspectPaperDollFrame, "TOPLEFT", N.model.x, N.model.y - lower)
	InspectModelFrame:SetHitRectInsets(0, 0, math.max(0, N.model.top - lower), lower)
	I.UpdateTabs()
end

-- Its place among the windows of the client, whose own code writes that anew at times
function I.Panel()
	if not I.panel then
		I.panel = { area = "left", pushable = 2, width = (UIPanelWindows["InspectFrame"] or {}).width }
	end
	if UIPanelWindows["InspectFrame"] ~= I.panel then UIPanelWindows["InspectFrame"] = I.panel end
	I.panel.pushable = 2
end

function I.Skin()
>>>>
<<<<
	weapons = { 116, 16 }, weaponsGap = 5,
====
	weapons = { 124, 16 }, weaponsGap = 5,
>>>>
