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
I.ICONS = { nil, "Interface" .. SEP .. "Icons" .. SEP .. "INV_BannerPVP_02",
	"Interface" .. SEP .. "Icons" .. SEP .. "Ability_DualWield",
	"Interface" .. SEP .. "Icons" .. SEP .. "Ability_Marksmanship" }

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
	local b = ForeverUI.CreatePanelButton(p, TALENTS, TB.l, TB.h, "ForeverUIInspectTalentsButton", "GameFontNormal")
	b:SetPoint("TOP", p, "TOP", 0, TB.y)
	b:SetMotionScriptsWhileDisabled(true)
	b:SetScript("OnClick", function()
		PlaySound("igCharacterInfoTab")
		if ForeverUI.Talents and InspectFrame.unit then ForeverUI.Talents.inspect(InspectFrame.unit) end
	end)
====
	local b = ForeverUI.CreatePanelButton(p, TALENTS, TB.l, TB.h, "ForeverUIInspectTalentsButton", "GameFontNormal")
	b:SetPoint("TOP", p, "TOP", 0, TB.y)
	b:SetScript("OnClick", function()
		PlaySound("igCharacterInfoTab")
		ToggleInspect("InspectTalentsFrame")
		I.UpdateTabs()
	end)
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
