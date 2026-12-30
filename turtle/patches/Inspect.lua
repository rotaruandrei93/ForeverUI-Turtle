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
	p:SetPoint("TOPLEFT", InspectFrame, "TOPLEFT", -16, 14)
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
	f:SetScale(484 / N.window[2])
	-- and what opens beside it stays clear of its tabs
	local panel = UIPanelWindows["InspectFrame"]
	if panel then panel.width = N.window[1] * f:GetScale() + 62 end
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
	-- the client puts it there in units of the screen, the window counts in its own
	local point, to, other, x, y = f:GetPoint(1)
	if not point or f.foreverX == x and f.foreverY == y then return end
	f.foreverX, f.foreverY = x / k, y / k
	f:ClearAllPoints()
	f:SetPoint(point, to or UIParent, other, f.foreverX, f.foreverY)
	local _
	_, _, _, f.foreverX, f.foreverY = f:GetPoint(1)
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
	skinCharacter(inset)
>>>>
<<<<
	hooksecurefunc("InspectSwitchTabs", I.UpdateTabs)
	hooksecurefunc("InspectFrame_UnitChanged", I.Update)
====
	hooksecurefunc("ToggleInspect", I.UpdateTabs)
>>>>
