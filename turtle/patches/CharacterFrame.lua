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

-- BetterCharacterStats' categories: camelot's three groups, each under its menu
local function placeCategories(parent, width, level, y)
	ForeverUI.Integrations.AdoptStats(parent)
	createThirdGroup()
	for _, group in ipairs(STAT_GROUPS) do
		local selector = _G[group.selector]
		skinSelector(selector, width)
		writeCategory(selector, group.third and thirdCategory() or ForeverUI.Integrations.StatCategory(group.side))
		selector.foreverSize = { width, STAT_SELECTOR_HEIGHT }
		selector:SetFrameLevel(level)
		selector:SetWidth(width)
		selector:SetHeight(STAT_SELECTOR_HEIGHT)
		selector:ClearAllPoints()
		selector:SetPoint("TOPLEFT", rightPane, "TOPLEFT", STAT_MARGIN, y - STAT_SELECTOR_TOP)
		y = y - STAT_HEADER
		for index = 1, STAT_PER_GROUP do
			local row = _G[group.prefix .. index]
			row:SetFrameLevel(level)
			_G[group.prefix .. index .. "Stat"]:SetFrameLevel(level + 1)
			row:SetWidth(width)
			row:ClearAllPoints()
			row:SetPoint("TOPLEFT", rightPane, "TOPLEFT", STAT_MARGIN, y)
			applyRowBackground(row)
			y = y - STAT_STEP
		end
		y = y - STAT_GROUP_GAP
	end
	stripeStatistics()
end

local function placeStatistics()
	if not rightPane then
		return
	end

	local width = RIGHT_PANE - 2 * STAT_MARGIN
	local level = rightPane:GetFrameLevel() + 3
	local y = -(STONE_HEIGHT + STAT_TOP)
	local parent = _G["CharacterAttributesFrame"]

	if ForeverUI.Integrations.Stats() then
		placeCategories(parent, width, level, y)
		return
	end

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
	{ group = "HonorFrame", id = "honor", module = "HonorTab" },
	{ group = "ArenaFrame", id = "arena", module = "ArenaTab" },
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
				-- the bar of the way to the next rank: its trough was in the old page's art
				local bar = HonorFrameProgressBar
				if screen.group == "HonorFrame" and bar and not bar.foreverTrough then
					bar:SetHeight(24)
					bar:ClearAllPoints()
					bar:SetPoint("TOPLEFT", frame, "TOPLEFT", 26, -78)
					bar.foreverTrough = bar:CreateTexture(nil, "BACKGROUND")
					bar.foreverTrough:SetAllPoints(bar)
					bar.foreverTrough:SetTexture(0, 0, 0, 0.55)
					local edge = CreateFrame("Frame", nil, frame)
					edge:SetPoint("TOPLEFT", bar, "TOPLEFT", -4, 4)
					edge:SetPoint("BOTTOMRIGHT", bar, "BOTTOMRIGHT", 4, -4)
					edge:SetBackdrop({ edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border", edgeSize = 12 })
					edge:SetBackdropBorderColor(0.55, 0.45, 0.32)
					bar.foreverEdge = edge
					ForeverUI.ThemeWindows.Pages()
				end
				return nil, { frame }
>>>>
<<<<
		prefix = "PlayerStatFrameLeft",
====
		prefix = "PlayerStatFrameLeft", side = "Left",
>>>>
<<<<
		prefix = "PlayerStatFrameRight",
====
		prefix = "PlayerStatFrameRight", side = "Right",
>>>>
<<<<
local STAT_CATEGORIES = PLAYERSTAT_DROPDOWN_OPTIONS or { "PLAYERSTAT_BASE_STATS",
====
local STAT_CATEGORIES = ForeverUI.Integrations.StatCategories() or { "PLAYERSTAT_BASE_STATS",
>>>>
<<<<
	shown[GetCVar and GetCVar("playerStatLeftDropdown") or ""] = true
	shown[GetCVar and GetCVar("playerStatRightDropdown") or ""] = true
====
	shown[ForeverUI.Integrations.StatCategory("Left") or ""] = true
	shown[ForeverUI.Integrations.StatCategory("Right") or ""] = true
>>>>
<<<<
local function createThirdGroup()
====
-- BetterCharacterStats' own update, only with that addon
local UpdatePaperdollStats = ForeverUI.Integrations.Stats() and function(prefix, key)
	ForeverUI.Integrations.Stats():UpdatePaperdollStats(prefix, key)
end

local function createThirdGroup()
>>>>
<<<<
		CreateFrame("Frame", "ForeverUIStatFrameThird" .. i, parent, "StatFrameTemplate")
====
		_G.CreateFrame("Frame", "ForeverUIStatFrameThird" .. i, parent, "BetterStatFrameTemplate")
>>>>
<<<<
if hooksecurefunc and type(_G["UpdatePaperdollStats"]) == "function" then
	hooksecurefunc("UpdatePaperdollStats", trackCategory)
end
====
if ForeverUI.Integrations.Stats() then
	hooksecurefunc(ForeverUI.Integrations.Stats(), "UpdatePaperdollStats", function(_, prefix, key)
		trackCategory(prefix, key)
	end)
end
>>>>
<<<<
				UpdatePaperdollStats("ForeverUIStatFrameThird", button.value)
====
				ForeverUI.Integrations.Stats():UpdatePaperdollStats("ForeverUIStatFrameThird", button.value)
>>>>
<<<<
		text:SetPoint("LEFT", strip, "LEFT")
====
		-- the middle of the window, not of the room between the portrait and the close button
		text:ClearAllPoints()
		text:SetPoint("TOPLEFT", strip, "TOPLEFT", -(TITLE_LEFT + TITLE_RIGHT), TITLE_TEXT)
>>>>
<<<<
	for _, screen in ipairs(SIMPLE_SCREENS) do
		Panes.Register({
			host = "right", group = screen.group, id = screen.id .. ".droit",
====
	-- (Honor and Arena have nothing for it: there the window is as wide as its left pane)
	for _, screen in ipairs(SIMPLE_SCREENS) do
		if screen.module ~= "" then Panes.Register({
			host = "right", group = screen.group, id = screen.id .. ".droit",
>>>>
<<<<
				if module and module.BuildRight then
					return module.BuildRight(host)
				end
				return nil, {}
			end,
		})
	end
====
				if module and module.BuildRight then
					return module.BuildRight(host)
				end
				return nil, {}
			end,
		}) end
	end
>>>>
<<<<
		text:SetPoint("RIGHT", strip, "RIGHT")
====
		text:SetPoint("TOPRIGHT", strip, "TOPRIGHT", 0, TITLE_TEXT)
>>>>
<<<<
local TITLE_CONTAINER, TITLE_TEXT = -1, -5
====
local TITLE_CONTAINER, TITLE_TEXT = -1, -4.5
>>>>
<<<<
local MODEL_Y = 24
====
-- lower than there: the head was behind the arrows, and the feet stood high above the weapons
local MODEL_Y = -6
>>>>
<<<<
			frame:StopMovingOrSizing()
			local point, _, relativePoint, x, y = frame:GetPoint(1)
====
			frame:StopMovingOrSizing()
			-- the place is ours: the client must not save it too
			if frame.SetUserPlaced then frame:SetUserPlaced(false) end
			local point, _, relativePoint, x, y = frame:GetPoint(1)
>>>>
<<<<
local WIDTH, HEIGHT = 631, 484
====
-- (60 more in height: the client fits a figure to the height of its frame, and those of the tall
-- races reached from the arrows into the weapons)
local WIDTH, HEIGHT = 631, 544
>>>>
<<<<
local VERTICAL_GAP = GAP - 2
====
local VERTICAL_GAP = GAP + 5
>>>>
<<<<
	model:SetPoint("BOTTOMRIGHT", leftPane, "BOTTOMRIGHT", 0, MODEL_Y)
====
	-- as large as in a window of camelot's height, in the middle between arrows and weapons
	local lower = ForeverUI.FigureLower("player")
	model:SetPoint("TOPLEFT", leftPane, "TOPLEFT", 0, MODEL_Y - STRIP_HEIGHT - lower)
	model:SetPoint("BOTTOMRIGHT", leftPane, "TOPRIGHT", 0, MODEL_Y - STRIP_HEIGHT - 428 - lower)
>>>>
<<<<
	backgroundLeft:SetPoint("TOPLEFT", leftPane, "TOPLEFT", 0, 0)
====
	backgroundLeft:SetPoint("TOPLEFT", leftPane, "TOPLEFT", 0, 0)
	backgroundLeft:SetPoint("BOTTOMRIGHT", leftPane, "BOTTOMRIGHT", 0, 0)
>>>>
<<<<
		frame:SetWidth(width)
	end
====
		frame:SetWidth(width)
	end
	-- what opens beside it stays clear of its side tabs, also with the right pane folded away
	if frame.foreverRoom ~= width + 62 then
		frame.foreverRoom = width + 62
		if ForeverUI.WindowFit then ForeverUI.WindowFit("CharacterFrame") end
		if frame:IsShown() then UpdateUIPanelPositions() end
	end
>>>>
<<<<
rotateWithMouse(_G["CharacterModelFrame"])
====
-- The client centres a figure by the eye of its race, and leaves a dwarf standing in the air: how
-- much lower that one goes to stand above the weapons like the others.
function ForeverUI.FigureLower(unit)
	local _, race = UnitRace(unit)
	return race == "Dwarf" and UnitSex(unit) == 2 and 50 or 0
end

-- The client fits a figure to its frame once, when it loads it. Loaded again when the size of the
-- window changes, and in the first frame of a window that opened. Loading it later is seen: it stands
-- anew and what glows on it goes out. So a moment later only (strangers) whom one sees for the first
-- time: by then a figure the client did not know yet is there.
function ForeverUI.KeepModelFit(model, unit, after, strangers)
	local seen = {}
	local function again(self)
		local who = unit()
		if not who or not UnitExists(who) then return end
		self:SetUnit(who)
		if after then after() end
	end
	_M.HookScript(model, "OnShow", function(self)
		self.foreverFit, self.foreverLoad = 0, nil
		local who = strangers and unit()
		local name = who and UnitName(who)
		if name and not seen[name] then self.foreverLoad = 1 end
	end)
	_M.HookScript(model, "OnUpdate", function(self, elapsed)
		local k = self:GetEffectiveScale()
		if self.foreverFit and math.abs(self.foreverFit - k) > 0.0001 then again(self) end
		self.foreverFit = k
		if self.foreverLoad then
			self.foreverLoad = self.foreverLoad - (elapsed or 0)
			if self.foreverLoad <= 0 then
				self.foreverLoad = nil
				local who = unit()
				if who and UnitName(who) then seen[UnitName(who)] = true end
				again(self)
			end
		end
	end)
end

rotateWithMouse(_G["CharacterModelFrame"])
>>>>
<<<<
local function placeModel()
====
if CharacterModelFrame then
	ForeverUI.KeepModelFit(CharacterModelFrame, function() return "player" end, function()
		applyModelSetting()
		modelRecheck.rest = MODEL_RECHECK_TIME
		modelRecheck:Show()
	end)
end

local function placeModel()
>>>>

<<<<
	local isOpen = hasContentToShow and not isPaneCollapsed()
====
	-- a tab with nothing at the right (Honor, Arena, the pet) keeps the pane, empty: otherwise the
	-- window and its tabs jump whenever one goes from tab to tab
	hasContentToShow = true
	local isOpen = not isPaneCollapsed()
>>>>
