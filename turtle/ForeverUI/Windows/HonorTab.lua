ForeverUI_File(function() setfenv(1, ForeverUI_Env)
-- The PvP tab of the character window. At the left the numbers of the client under headings like those
-- of the reputation, at the right WoW Forever's dial with the crest of the rank and the way to the next.
local ForeverUI = ForeverUI
local H = {}
ForeverUI.HonorTab = H
ForeverUI.ArenaTab = {}

local PANE_W, RIGHT_W = 398, 233
local ROW = 21
local DIAL, SMALLER = 154, 0.86
local ART = "Interface\\AddOns\\ForeverUI\\art\\pvp\\"

local SECTIONS = {
	{ "CurrentSessionTitle", "HONOR_THIS_SESSION", { "CurrentHK", "CurrentDK" }, "Current" },
	{ "YesterdayTitle", "HONOR_YESTERDAY", { "YesterdayHK", "YesterdayContribution" }, "Yesterday" },
	{ "ThisWeekTitle", "HONOR_THISWEEK", { "ThisWeekHK", "ThisWeekContribution" }, "ThisWeek" },
	{ "LastWeekTitle", "HONOR_LASTWEEK", { "LastWeekHK", "LastWeekContribution", "LastWeekStanding" }, "LastWeek" },
	{ "LifeTimeTitle", "HONOR_LIFETIME", { "LifeTimeHK", "LifeTimeDK", "LifeTimeRank" }, "LifeTime" },
}

local function stripe(parent, layer)
	local t = _M.CreateTexture(parent, nil, layer or "BACKGROUND")
	_M.SetTexture(t, 1, 1, 1, 0.045)
	return t
end

-- ------------------------------------------------------------------- The numbers

-- lays the client's rows out under headings; m: left, top, width, height of a heading and of a row, gap
H.pages = {}
local function lay(prefix, m)
	local page, sections, y = _G[prefix], {}, m.top
	-- the rank stands elsewhere (the client goes on writing it here)
	for _, name in ipairs({ "PvPIcon", "HonorIcon", "CurrentPVPTitle", "CurrentPVPRank", "CurrentHonor", "ProgressBar", "RankButton", "CurrentHonorButton", "ProgressButton" }) do
		local r = _G[prefix .. name]
		if r then
			r:Hide()
			hooksecurefunc(r, "Show", function() r:Hide() end)
		end
	end
	for _, r in ipairs({ _M.GetRegions(page) }) do
		if r:GetObjectType() == "Texture" and string.find(string.lower(r:GetTexture() or ""), "ui-character-honor", 1, true) then r:Hide() end
	end
	for _, def in ipairs(SECTIONS) do
		local s = CreateFrame("Frame", nil, page)
		s:SetFrameLevel(page:GetFrameLevel() + 1)
		s:SetWidth(m.width)
		s:SetHeight(m.head + _len(def[3]) * m.row)
		s:SetPoint("TOPLEFT", page, "TOPLEFT", m.left, y)
		local plate = CreateFrame("Frame", nil, s)
		plate:SetFrameLevel(s:GetFrameLevel())
		plate:SetPoint("TOPLEFT", s, "TOPLEFT", 0, 0)
		plate:SetWidth(m.width)
		plate:SetHeight(m.head - 2)
		ForeverUI.CreateNineSlice(plate, "common-button-list-collapseexpand", math.min(12, (m.head - 2) / 2), { 0, 0, 0, 0 }, "BACKGROUND")
		local theirs = _G[prefix .. def[1]]
		if theirs then theirs:Hide() end
		local title = _M.CreateFontString(plate, nil, "OVERLAY", "GameFontNormal")
		title:SetPoint("LEFT", plate, "LEFT", 12, 0)
		title:SetText(_G[def[2]] or theirs and theirs:GetText() or "")
		for i, name in ipairs(def[3]) do
			local row = _G[prefix .. name]
			if row then
				row:ClearAllPoints()
				row:SetPoint("TOPLEFT", s, "TOPLEFT", 4, -m.head - (i - 1) * m.row)
				row:SetWidth(m.width - 8)
				row:SetHeight(m.row)
				row:SetFrameLevel(s:GetFrameLevel() + 2)
				local text, value = _G[prefix .. name .. "Text"], _G[prefix .. name .. "Value"]
				text:ClearAllPoints()
				text:SetPoint("LEFT", row, "LEFT", 14, 0)
				value:ClearAllPoints()
				value:SetPoint("RIGHT", row, "RIGHT", -12, 0)
				if math.mod(i, 2) == 1 then stripe(row):SetAllPoints(row) end
			end
		end
		sections[def[4]] = s
		y = y - m.head - _len(def[3]) * m.row - m.gap
	end
	H.pages[prefix] = sections
	ForeverUI.ThemeWindows.Pages()
end

-- the strip of stone the level stands on at the character's own page: here for the two tabs
local function ledge(page, host, tab, x, y)
	local strip = CreateFrame("Frame", nil, page)
	strip:SetFrameLevel(page:GetFrameLevel())
	strip:SetPoint("TOPLEFT", host, "TOPLEFT", 0, 0)
	strip:SetPoint("TOPRIGHT", host, "TOPRIGHT", 0, 0)
	strip:SetHeight(36)
	local rock = _M.CreateTexture(strip, nil, "BORDER")
	_M.SetTexture(rock, "Interface\\AddOns\\ForeverUI\\art\\framegeneral\\ui-background-rock")
	rock:SetTexCoord(0, PANE_W / 1024, 0, 36 / 1024)
	rock:SetAllPoints(strip)
	local edge = _M.CreateTexture(strip, nil, "ARTWORK")
	ForeverUI.SetAtlas(edge, "_ui-frame-innertoptile", true)
	edge:SetHeight(3)
	edge:SetPoint("BOTTOMLEFT", strip, "BOTTOMLEFT", 0, 0)
	edge:SetPoint("BOTTOMRIGHT", strip, "BOTTOMRIGHT", 0, 0)
	if tab then
		tab:ClearAllPoints()
		tab:SetPoint("TOPLEFT", page, "TOPLEFT", x, y)
	end
end

function ForeverUI.ArenaTab.Build(host)
	local page = _G["ArenaFrame"]
	if not page then return nil, {} end
	page:ClearAllPoints()
	page:SetWidth(384)
	page:SetHeight(512)
	page:SetPoint("TOPLEFT", host, "TOPLEFT", 14, 30)
	ledge(page, host, _G["ArenaFrameTab1"], 71, -42)
	return nil, { page }
end

function H.Build(host)
	local page = _G["HonorFrame"]
	if not page then return nil, {} end
	page:ClearAllPoints()
	page:SetWidth(PANE_W)
	page:SetHeight(512)
	page:SetPoint("TOPLEFT", host, "TOPLEFT", 0, 0)
	ledge(page, host, _G["HonorFrameTab1"], 85, -12)
	lay("HonorFrame", { left = 26, top = -52, width = 346, head = 28, row = ROW, gap = 7 })
	return nil, { page }
end

-- ------------------------------------------------------------------- The dial

-- the four quarters in the order the ring fills, from the bottom on over the left
local QUARTERS = { { 0, 0.5, 0.5, 1 }, { 0, 0.5, 0, 0.5 }, { 0.5, 1, 0, 0.5 }, { 0.5, 1, 0.5, 1 } }

local function ring(dial)
	local quarters = {}
	for i, q in ipairs(QUARTERS) do
		local both = {}
		for n, file in ipairs({ "honorfill", "honorfillhalf" }) do
			local t = _M.CreateTexture(dial, nil, "OVERLAY")
			_M.SetTexture(t, ART .. file)
			t:SetTexCoord(q[1], q[2], q[3], q[4])
			t:SetPoint("TOPLEFT", dial, "TOPLEFT", q[1] * DIAL, -q[3] * DIAL)
			t:SetWidth(DIAL / 2)
			t:SetHeight(DIAL / 2)
			t:Hide()
			both[n] = t
		end
		quarters[i] = both
	end
	return quarters
end

-- The half ring turned under a quarter: what of it lies in the quarter is the part that is reached
local function fill(quarters, part)
	local degrees = math.max(0, math.min(1, part)) * 360
	for i, both in ipairs(quarters) do
		local q, from = QUARTERS[i], (i - 1) * 90
		if degrees >= from + 90 then both[1]:Show() else both[1]:Hide() end
		if degrees > from and degrees < from + 90 then
			local phi = math.rad(degrees - 180)
			local c, s = math.cos(phi), math.sin(phi)
			local function at(u, v)
				local du, dv = u - 0.5, v - 0.5
				return 0.5 + du * c + dv * s, 0.5 - du * s + dv * c
			end
			local a, b = at(q[1], q[3])
			local d, e = at(q[1], q[4])
			local f, g = at(q[2], q[3])
			local h, j = at(q[2], q[4])
			both[2]:SetTexCoord(a, b, d, e, f, g, h, j)
			both[2]:Show()
		else
			both[2]:Hide()
		end
	end
end

local function round(p, scale)
	local dial = CreateFrame("Frame", nil, p)
	dial:SetScale(scale)
	dial:SetWidth(DIAL)
	dial:SetHeight(DIAL)
	dial:SetFrameLevel(p:GetFrameLevel() + 1)
	local function piece(layer, atlas, w, h, y)
		local t = _M.CreateTexture(dial, nil, layer)
		if atlas then ForeverUI.SetAtlas(t, atlas, true) end
		t:SetWidth(w)
		t:SetHeight(h)
		t:SetPoint("CENTER", dial, "CENTER", 0, y or 0)
		return t
	end
	-- (each in a layer of its own: within one the client draws them in any order)
	piece("BACKGROUND", "ui-character-info-honor-bar-bg-glow", 260, 280)
	dial.cloth = piece("BORDER", nil, 115, 115)
	piece("ARTWORK", "ui-character-info-honor-bar-bg", 235, 209, -1)
	dial.quarters = ring(dial)
	dial.crest = piece("OVERLAY", nil, 72, 80)
	return dial
end
-- the crest of a rank, on the cloth of its side, and how far it is to the next one
local function turn(dial, unit, number, part)
	local side = string.lower(UnitFactionGroup(unit) or "Alliance")
	ForeverUI.SetAtlas(dial.cloth, "ui-character-info-honor-bar-bg-" .. side, true)
	ForeverUI.SetAtlas(dial.crest, "ui-character-info-honor-icon-" .. (number > 0 and number or side), true)
	fill(dial.quarters, part)
end

local panels = {}


local function update()
	local D = ForeverUI.PanelTexts
	local index = UnitPVPRank("player") or 0
	local name, number = GetPVPRankInfo(index)
	number = name and number or 0
	local part = GetPVPRankProgress() or 0
	-- (the first rank comes after four that take honor away)
	local following = number < 14 and GetPVPRankInfo(number > 0 and index + 1 or 5)
	for _, p in ipairs(panels) do
		p.name:SetText(name or _G["NONE"])
		p.rank:SetText(number > 0 and RANK .. " " .. number or "")
		turn(p.dial, "player", number, part)
		p.lines[1][2]:SetText(math.floor(part * 100) .. "%")
		p.lines[2][2]:SetText(following or _G["NONE"])
		local points = _G["HonorFrameCurrentHonor"] and HonorFrameCurrentHonor:GetText()
		p.lines[3][2]:SetText(points and points ~= "" and points or "0")
	end
end
H.Update = update

local function panel(host)
	local D = ForeverUI.PanelTexts
	local p = CreateFrame("Frame", nil, host)
	p:SetPoint("TOPLEFT", host, "TOPLEFT", 0, 0)
	p:SetWidth(RIGHT_W)
	p:SetHeight(500)
	p:SetFrameLevel(host:GetFrameLevel() + 2)
	p.name = _M.CreateFontString(p, nil, "ARTWORK", "GameFontNormalLarge")
	p.name:SetPoint("TOP", p, "TOP", 0, -20)
	p.name:SetWidth(RIGHT_W - 20)
	p.rank = _M.CreateFontString(p, nil, "ARTWORK", "GameFontHighlight")
	p.rank:SetPoint("TOP", p.name, "BOTTOM", 0, -5)
	local line = _M.CreateTexture(p, nil, "BORDER")
	ForeverUI.SetAtlas(line, "ui-character-info-honor-levelbg", true)
	line:SetWidth(RIGHT_W - 18)
	line:SetHeight(40)
	line:SetPoint("BOTTOM", p.rank, "BOTTOM", 0, -9)

	local dial = round(p, SMALLER)
	dial:SetPoint("TOP", p, "TOP", 0, -98 / SMALLER)
	p.dial = dial

	p.lines = {}
	for i, l in ipairs({ { D["Progress"], RANK, NEWBIE_TOOLTIP_RANK_POSITION }, { D["Next Rank"], RANK, NEWBIE_TOOLTIP_RANK },
		{ _G["HONOR"], HONOR_CONTRIBUTION_POINTS, NEWBIE_TOOLTIP_HONOR_CONTRIBUTION_POINTS } }) do local l = l; local l = l
		local row = CreateFrame("Frame", nil, p)
		row:SetWidth(RIGHT_W - 28)
		row:SetHeight(ROW + 1)
		row:SetPoint("TOP", p, "TOP", 0, -268 - (i - 1) * (ROW + 1))
		if math.mod(i, 2) == 1 then stripe(row):SetAllPoints(row) end
		local a = _M.CreateFontString(row, nil, "ARTWORK", "GameFontNormalSmall")
		a:SetPoint("LEFT", row, "LEFT", 8, 0)
		a:SetText(l[1])
		local b = _M.CreateFontString(row, nil, "ARTWORK", "GameFontHighlightSmall")
		b:SetPoint("RIGHT", row, "RIGHT", -8, 0)
		row:EnableMouse(true)
		_M.SetScript(row, "OnEnter", function()
			GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
			GameTooltip:SetText(l[2], 1, 1, 1)
			GameTooltip:AddLine(l[3], 1, 0.82, 0, 1)
			GameTooltip:Show()
		end)
		_M.SetScript(row, "OnLeave", function() GameTooltip:Hide() end)
		p.lines[i] = { a, b }
	end
	panels[_len(panels) + 1] = p
	_M.SetScript(p, "OnShow", update)
	update()
	return p, {}
end
H.BuildRight = panel
ForeverUI.ArenaTab.BuildRight = panel

if type(_G["HonorFrame_Update"]) == "function" then hooksecurefunc("HonorFrame_Update", update) end
if _G["HonorFrameCurrentHonor"] then hooksecurefunc(HonorFrameCurrentHonor, "SetText", update) end

-- who is in an arena team: beside the window, whose right side is no longer free
local members = _G["ArenaFrameDetailsFrame"]
if members then
	_M.HookScript(members, "OnShow", function()
		members:ClearAllPoints()
		members:SetPoint("TOPLEFT", CharacterFrame, "TOPRIGHT", 44, -28)
	end)
end

-- ------------------------------------------------------------------- The same of somebody else (Inspect.lua)

local head
local function look()
	local unit = _G["InspectFrame"].unit or "target"
	local name, number = GetPVPRankInfo(UnitPVPRank(unit) or 0)
	number = name and number or 0
	local part = GetInspectPVPRankProgress and GetInspectPVPRankProgress() or 0
	head.name:SetText(name or _G["NONE"])
	head.rank:SetText(number > 0 and RANK .. " " .. number .. "  -  " .. math.floor(part * 100) .. "%" or "")
	turn(head.dial, unit, number, part)
end

function H.Inspect()
	local window, page = _G["InspectFrame"], _G["InspectHonorFrame"]
	local wide = _M.GetWidth(window)
	if page and not head then
		page:ClearAllPoints()
		page:SetPoint("TOPLEFT", window, "TOPLEFT", 0, 0)
		page:SetWidth(wide)
		page:SetHeight(_M.GetHeight(window))
		head = CreateFrame("Frame", nil, page)
		head:SetFrameLevel(page:GetFrameLevel() + 1)
		head:SetPoint("TOPLEFT", page, "TOPLEFT", 18, -62)
		head:SetWidth(wide - 36)
		head:SetHeight(80)
		head.dial = round(head, 0.4)
		head.dial:SetPoint("CENTER", head, "LEFT", 60 / 0.4, 0)
		head.name = _M.CreateFontString(head, nil, "ARTWORK", "GameFontNormalLarge")
		head.name:SetPoint("BOTTOM", head, "CENTER", 42, 1)
		head.rank = _M.CreateFontString(head, nil, "ARTWORK", "GameFontHighlightSmall")
		head.rank:SetPoint("TOP", head.name, "BOTTOM", 0, -4)
		local line = _M.CreateTexture(head, nil, "BORDER")
		ForeverUI.SetAtlas(line, "ui-character-info-honor-levelbg", true)
		line:SetWidth(210)
		line:SetHeight(37)
		line:SetPoint("BOTTOM", head.rank, "BOTTOM", 0, -9)
		lay("InspectHonorFrame", { left = 18, top = -140, width = wide - 36, head = 23, row = 15, gap = 5 })
		hooksecurefunc("InspectHonorFrame_Update", look)
		_M.HookScript(page, "OnShow", look)
	end
	-- three teams in the middle of the window, on its own ground
	for i = 1, 3 do
		local team, ground = _G["InspectArenaFrameTeam" .. i], _G["InspectArenaFrameTeam" .. i .. "Background"]
		if team then
			team:ClearAllPoints()
			team:SetPoint("TOP", window, "TOP", 0, -84 - (i - 1) * 118)
		end
		if ground then ground:SetAlpha(0.5) end
	end
	-- the talents down to the edge of the window
	local tree, scroll = _G["TWTalentFrame"], _G["TWTalentFrameScrollFrame"]
	if tree and scroll then
		local HIGH, WIDE = 411, 314
		tree:ClearAllPoints()
		tree:SetPoint("TOPLEFT", _G["InspectTalentsFrame"], "TOPLEFT", 5, -37)
		scroll:SetHeight(HIGH)
		for _, r in ipairs({ _M.GetRegions(scroll) }) do
			if r:GetObjectType() == "Texture" and _M.GetHeight(r) > 200 then r:SetHeight(HIGH - 99) end
		end
		-- (of the pictures 300 x 331 are painted, the rest is empty)
		local x, y = WIDE / 300, HIGH / 331
		for _, c in ipairs({ { "TopLeft", 256, 256, 1, 1 }, { "TopRight", 44, 256, 44 / 64, 1 }, { "BottomLeft", 256, 75, 1, 75 / 128 }, { "BottomRight", 44, 75, 44 / 64, 75 / 128 } }) do
			local t = _G["TWTalentFrameBackground" .. c[1]]
			if t then
				t:SetWidth(c[2] * x)
				t:SetHeight(c[3] * y)
				t:SetTexCoord(0, c[4], 0, c[5])
			end
		end
		local first = _G["TWTalentFrameBackgroundTopLeft"]
		if first then
			first:ClearAllPoints()
			first:SetPoint("TOPLEFT", window, "TOPLEFT", 6, -63)
		end
	end
end
end)
