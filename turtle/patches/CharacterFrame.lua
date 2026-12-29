<<<<
local TAB_ORDER = { 1, 2, "mounts", "pets", 3, 4, "pvp", 5, "stats" }
====
local TAB_ORDER = { 1, 2, 3, 4, 5 }
>>>>
<<<<
	[5] = "TokenFrame",
}
====
	[5] = "HonorFrame",
}
do
	local faction = UnitFactionGroup("player")
	TAB_ICONS[5] = TAB_ICONS.pvp[faction or ""] or TAB_ICONS.pvp.Alliance
end
>>>>
<<<<
	"ReputationFrame", "HonorFrame", "TokenFrame", "PaperDollItemsFrame",
====
	"ReputationFrame", "HonorFrame", "ArenaFrame", "PaperDollItemsFrame",
>>>>
<<<<
		sweepTextures(_G[name])
	end
end
====
		sweepTextures(_G[name])
	end
	-- content of the honor page, not decoration
	for _, name in ipairs({ "HonorFramePvPIcon", "HonorFrameHonorIcon" }) do
		if _G[name] then
			_G[name]:SetAlpha(1)
		end
	end
end
>>>>
<<<<
local function placeStatistics()
	if not rightPane then
		return
	end
....
	stripeStatistics()
end
====
local STAT_SECTIONS = {
	{ title = STATS or "Attributes", rows = { "CharacterStatFrame1", "CharacterStatFrame2",
		"CharacterStatFrame3", "CharacterStatFrame4", "CharacterStatFrame5", "CharacterArmorFrame" } },
	{ title = MELEE_ATTACK, rows = { "CharacterAttackFrame", "CharacterAttackPowerFrame",
		"CharacterDamageFrame" } },
	{ title = RANGED_ATTACK, rows = { "CharacterRangedAttackFrame", "CharacterRangedAttackPowerFrame",
		"CharacterRangedDamageFrame" } },
}

local function placeStatistics()
	if not rightPane then
		return
	end

	local width = RIGHT_PANE - 2 * STAT_MARGIN
	local level = rightPane:GetFrameLevel() + 3
	local y = -(STONE_HEIGHT + STAT_TOP)
	local parent = _G["CharacterAttributesFrame"]

	-- The rating rows are named after their section by the client
	CharacterAttackFrameLabel:SetText(ATTACK .. ":")
	CharacterRangedAttackFrameLabel:SetText(ATTACK .. ":")

	for _, section in ipairs(STAT_SECTIONS) do
		if not section.head then
			local head = CreateFrame("Frame", nil, parent)
			local band = head:CreateTexture(nil, "BACKGROUND")
			ForeverUI.SetAtlas(band, "ui-character-info-title", true)
			band:SetAllPoints(head)
			local text = head:CreateFontString(nil, "ARTWORK", "GameFontNormal")
			text:SetPoint("CENTER", head, "CENTER", 0, 0)
			text:SetText(section.title)
			section.head = head
		end
		local head = section.head
		head:SetFrameLevel(level)
		head:SetWidth(width + 10)
		head:SetHeight(STAT_HEADER)
		head:ClearAllPoints()
		head:SetPoint("TOPLEFT", rightPane, "TOPLEFT", STAT_MARGIN - 5, y)
		y = y - STAT_HEADER

		for index, name in ipairs(section.rows) do
			local row = _G[name]
			row:SetFrameLevel(level)
			_G[name .. "Stat"]:SetFrameLevel(level + 1)
			row:SetWidth(width)
			row:SetHeight(STAT_STEP + 3)
			row:ClearAllPoints()
			row:SetPoint("TOPLEFT", rightPane, "TOPLEFT", STAT_MARGIN, y)
			ForeverUI.SetAtlas(applyRowBackground(row),
				(math.mod(index, 2) == 1) and ATLAS_STAT_DARK or ATLAS_STAT_LIGHT, true)
			y = y - STAT_STEP - 3
		end
		y = y - STAT_GROUP_GAP
	end
end
>>>>
<<<<
		rightPane.equipmentTab = createPaneTab(
....
			TITLES_ICON_COORD[3], TITLES_ICON_COORD[4])
====
>>>>
<<<<
		rightPane.equipmentTab:SetPoint("TOP", rightPane, "TOP",
....
			"RIGHT", 0, 0)
====
		rightPane.statsTab:SetPoint("TOP", rightPane, "TOP", 0, PANE_TAB_Y)
>>>>
<<<<
	{ group = "TokenFrame", id = "currency", module = "TokensTab" },
====
	{ group = "HonorFrame", id = "honor", module = "" },
	{ group = "ArenaFrame", id = "arena", module = "" },
>>>>
<<<<
	-- PvP: 3.3.5 has a separate toplevel window (PVPParentFrame, 384 x 512) where camelot has a
....
	-- Right pane furniture of the character group: shown whatever the page, hidden on other tabs
====
	-- Right pane furniture of the character group: shown whatever the page, hidden on other tabs
>>>>
<<<<
	Panes.Register({
		host = "right", group = CHARACTER_SCREEN, id = "equipment",
....
	-- Open the group of the screen the client currently shows
====
	-- Open the group of the screen the client currently shows
>>>>
<<<<
	hooksecurefunc("CharacterFrame_ShowSubFrame", trackScreen)
end
====
	hooksecurefunc("CharacterFrame_ShowSubFrame", trackScreen)
	-- Turtle's Honor and Arena buttons swap the two pages without the client's function
	for _, name in ipairs({ "HonorFrame", "ArenaFrame" }) do
		local screen = name
		if _G[screen] then
			_G[screen]:HookScript("OnShow", function() trackScreen(screen) end)
		end
	end
end
>>>>
<<<<
			local ownScreen = TAB_SCREEN[key] or TAB_CREATED_SCREENS[key]
			if ownScreen and ownScreen == isOpen then
====
			local ownScreen = TAB_SCREEN[key] or TAB_CREATED_SCREENS[key]
			if ownScreen and (ownScreen == isOpen or (key == 5 and isOpen == "ArenaFrame")) then
>>>>
<<<<
	local faction = (UnitFactionGroup and UnitFactionGroup("player")) or "Alliance"
	createSideTab("pvp", "ForeverUICharacterTabPvP",
....
		TAB_ICONS.pets, COMPANIONS, PETS_SCREEN)
	updateMountsTab()
====
	local faction = (UnitFactionGroup and UnitFactionGroup("player")) or "Alliance"
	if tabs[5] and tabs[5].foreverIcon then
		tabs[5].foreverIcon:SetTexture(TAB_ICONS.pvp[faction] or TAB_ICONS.pvp.Alliance)
	end
>>>>
<<<<
	[1] = "CHARACTER", [2] = "PET", [3] = "REPUTATION", [4] = "SKILLS", [5] = "CURRENCY",
	pvp = "PVP", stats = "STATISTICS", mounts = "MOUNTS", pets = "COMPANIONS",
}
====
	[1] = "CHARACTER", [2] = "PET", [3] = "REPUTATION", [4] = "SKILLS", [5] = "HONOR",
}
>>>>
<<<<
				frame:ClearAllPoints()
				frame:SetPoint("TOPLEFT", host, "TOPLEFT", 0, 0)
				return nil, { frame }
====
				frame:ClearAllPoints()
				frame:SetWidth(384)
				frame:SetHeight(512)
				frame:SetPoint("TOPLEFT", host, "TOPLEFT", 14, 30)
				return nil, { frame }
>>>>
