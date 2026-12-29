setfenv(1, ForeverUI_Env)



local ForeverUI = ForeverUI or {}
_G.ForeverUI = ForeverUI
local L = ForeverUI.L

-- local SEASON_X, SEASON_Y = -46, -18






-- local BLOCK_Y = 0
-- local RANK_TOP = -12
-- local HONOR_BELOW_LINE = -2           
-- local HONOR_W = 366
-- local HONOR_COLUMN = 173             
-- local HONOR_ROW_H, HONOR_GAP = 14, 3
-- local HONOR_SEPARATOR_Y = -4
-- local DIAL_BELOW_SEPARATOR = 0        
-- local BLOCK_Y2 = -195
-- local SEASON_TITLE_Y = -20




-- local PROGRESS_BELOW_DIAL = -1
-- local PROGRESS_H = 12
-- local LINE_Y = -10

-- local DIAL_SIZE = 154
-- local GLOW_W, GLOW_H = 275, 295
-- local BACKGROUND_W, BACKGROUND_H = 115, 115
-- local RING_W, RING_H = 235, 209
-- local RING_Y = -1
-- local BADGE_W, BADGE_H = 72, 84
-- local REWARD_Y = -1

local LINE_ATLAS = "ui-character-info-honor-levelbg"
local GLOW_ATLAS = "ui-character-info-honor-bar-bg-glow"
local RING_ATLAS = "ui-character-info-honor-bar-bg"
local ATLAS_BACKGROUND = "ui-character-info-honor-bar-bg-%s"
local FACTION_BADGE_ATLAS = "ui-character-info-honor-icon-%s"
local RANK_BADGE_ATLAS = "ui-character-info-honor-icon-%d"

local BROKEN_CREST = "Interface\\AddOns\\ForeverUI\\art\\pvpframe\\honor-dishonored-%s"
local REWARD_RING_ATLAS = "ui-character-info-honor-rewardring"
local LONG_SEPARATOR_ATLAS = "ui-character-info-scrollline-long"




local GAUGE_FULL = "Interface\\AddOns\\ForeverUI\\art\\PvP\\honorfill"
local GAUGE_HALF = "Interface\\AddOns\\ForeverUI\\art\\PvP\\honorfillhalf"
-- local GAUGE_ORIGIN = 180        
-- local GAUGE_DIRECTION = 1            


-- local PANE_W = 398

local block, detail



local leftHost
local clampToPane



local function faction()
	return (UnitFactionGroup and UnitFactionGroup("player")) or "Alliance"
end






local UNRANKED_NAME = L.PVPTAB_CIVILIAN

local function rankName(index)
	if not index or index <= 0 then
		return nil
	end
	local faction01 = (faction() == "Alliance") and 1 or 0
	return _G["PVP_RANK_" .. tostring(index) .. "_" .. tostring(faction01)]
end





local FIRST_TITLE = { Alliance = 1, Horde = 15 }
-- local RANK_COUNT = 14



local function isTitleKnown(identifier)
	if not IsTitleKnown then
		return false
	end
	local known = IsTitleKnown(identifier)
	return known ~= nil and known ~= false and known ~= 0
end

local function rankByTitles()
	local first = FIRST_TITLE[faction()] or FIRST_TITLE.Alliance
	for number = 14, 1, -1 do
		if isTitleKnown(first + number - 1) then
			return number
		end
	end
	return 0
end






local THRESHOLDS = nil




local DISHONOR = { finish = nil }


DISHONOR.name = function() return rankName(4) or "" end
ForeverUI.Dishonor = DISHONOR

local function updateDebuffs()
	if ForeverUI.Buffs and ForeverUI.Buffs.update then
		ForeverUI.Buffs.update()
	end
end


local function progressByWins(number, wins)
	if not THRESHOLDS then
		return 0          
	end
	local following = THRESHOLDS[number + 1]
	if not following then
		return 1          
	end
	local earned = (number > 0) and THRESHOLDS[number] or 0
	if following <= earned then
		return 0
	end
	local part = ((wins or 0) - earned) / (following - earned)
	if part < 0 then
		return 0
	elseif part > 1 then
		return 1
	end
	return part
end




ForeverUI.PvPRanks = {
	byWins = function(wins)
		if not THRESHOLDS then
			return nil
		end
		local number = 0
		for i, threshold in ipairs(THRESHOLDS) do
			if (wins or 0) >= threshold then number = i end
		end
		return number
	end,
	name = function(number, fac)
		if not number or number <= 0 then return UNRANKED_NAME end
		local faction01 = (fac == "Alliance") and 1 or 0
		return _G["PVP_RANK_" .. tostring(number + 4) .. "_" .. tostring(faction01)]
	end,
	badgeRank = RANK_BADGE_ATLAS,
	badgeFaction = FACTION_BADGE_ATLAS,
}


local function readRank()
	local index = UnitPVPRank and UnitPVPRank("player") or 0
	local name, number
	if index and index > 0 and GetPVPRankInfo then
		name, number = GetPVPRankInfo(index, "player")
	end

	if not number or number <= 0 then
		number = (index > 4) and (index - 4) or 0
	end

	
	if number <= 0 then
		number = rankByTitles()
	end

	
	
	
	
	if not name then
		if number > 0 then
			name = rankName(number + 4)
		elseif index and index >= 1 and index <= 4 then
			name = rankName(index)
		else
			name = UNRANKED_NAME
		end
	end

	local wins = 0
	if GetPVPLifetimeStats then
		wins = GetPVPLifetimeStats() or 0
	end

	local progress = 0
	if GetPVPRankProgress then
		progress = GetPVPRankProgress() or 0
	end
	if not progress or progress <= 0 then
		progress = progressByWins(number, wins)
	end

	
	local rest = DISHONOR.finish and (DISHONOR.finish - GetTime())
	if rest and rest > 0 then
		return {
			index = 4,
			name = rankName(4),
			number = 0,
			progress = 0,
			wins = wins,
			dishonored = rest,
		}
	end

	return {
		index = index,
		name = name,
		number = number,
		progress = progress,
		wins = wins,
		threshold = THRESHOLDS and THRESHOLDS[number + 1],
	}
end


local function readHonor()
	local lifetime, dishonor, highestRank = 0, 0, 0
	if GetPVPLifetimeStats then
		lifetime, dishonor, highestRank = GetPVPLifetimeStats()
	end
	local day, todayPoints = 0, 0
	if GetPVPSessionStats then
		day, todayPoints = GetPVPSessionStats()
	end
	local yesterday, yesterdayPoints = 0, 0
	if GetPVPYesterdayStats then
		yesterday, yesterdayPoints = GetPVPYesterdayStats()
	end
	local current = GetHonorCurrency and GetHonorCurrency() or 0

	return {
		lifetime = lifetime or 0,
		dishonor = dishonor or 0,
		highestRank = highestRank or 0,
		day = day or 0,
		todayPoints = todayPoints or 0,
		yesterday = yesterday or 0,
		yesterdayPoints = yesterdayPoints or 0,
		current = current or 0,
	}
end





local QUADRANTS = {
	{ 0.5, 1.0, 0.0, 0.5 },   
	{ 0.5, 1.0, 0.5, 1.0 },   
	{ 0.0, 0.5, 0.5, 1.0 },   
	{ 0.0, 0.5, 0.0, 0.5 },   
}





local function rotate(u, v, cosine, sine)
	local du, dv = u - 0.5, v - 0.5
	return 0.5 + du * cosine + dv * sine, 0.5 - du * sine + dv * cosine
end


local function placeQuarter(tex, dial, u1, u2, v1, v2)
	if 1 < 0 then
		u1, u2 = 1 - u2, 1 - u1
	end
	tex:ClearAllPoints()
	tex:SetPoint("TOPLEFT", dial, "TOPLEFT", u1 * 154, -v1 * 154)
	tex:SetPoint("BOTTOMRIGHT", dial, "TOPLEFT", u2 * 154, -v2 * 154)
end


local function buildGauge(dial)
	local quarters = {}
	for i = 1, 4 do
		local quarter = QUADRANTS[i]
		local u1, u2, v1, v2 = quarter[1], quarter[2], quarter[3], quarter[4]
		local q = { u1 = u1, u2 = u2, v1 = v1, v2 = v2 }

		
		q.origin = _mod((90 * (i - 1) - 180), 360)

		
		q.full = _M.CreateTexture(dial, nil, "ARTWORK")
		_M.SetTexture(q.full, GAUGE_FULL)
		q.full:SetTexCoord(u1, u2, v1, v2)
		placeQuarter(q.full, dial, u1, u2, v1, v2)
		q.full:Hide()

		
		q.arc = _M.CreateTexture(dial, nil, "ARTWORK")
		_M.SetTexture(q.arc, GAUGE_HALF)
		placeQuarter(q.arc, dial, u1, u2, v1, v2)
		q.arc:Hide()

		quarters[i] = q
	end
	return quarters
end


local function updateQuarters(quarters, fraction)
	fraction = fraction or 0
	if fraction < 0 then
		fraction = 0
	elseif fraction > 1 then
		fraction = 1
	end
	local traveled = fraction * 360

	for i = 1, 4 do
		local q = quarters[i]
		if traveled >= q.origin + 90 then
			q.arc:Hide()
			q.full:Show()
		elseif traveled <= q.origin then
			q.arc:Hide()
			q.full:Hide()
		else
			q.full:Hide()

			
			
			local phi = math.rad(180 + traveled - 360)
			local cosine, sine = math.cos(phi), math.sin(phi)
			local tlu, tlv = rotate(q.u1, q.v1, cosine, sine)
			local blu, blv = rotate(q.u1, q.v2, cosine, sine)
			local tru, trv = rotate(q.u2, q.v1, cosine, sine)
			local bru, brv = rotate(q.u2, q.v2, cosine, sine)
			q.arc:SetTexCoord(tlu, tlv, blu, blv, tru, trv, bru, brv)
			q.arc:Show()
		end
	end
end

local function updateGauge(fraction)
	if not block or not block.gauge then
		return
	end
	updateQuarters(block.gauge, fraction)
end
ForeverUI.PvPGauge = updateGauge



local function placeBadge(rank)
	if not block then
		return
	end

	
	
	if rank.dishonored then
		_M.SetTexture(block.badge, string.format(BROKEN_CREST, string.lower(faction())))
		block.badge:SetTexCoord(0, 1, 0, 1)
		block.badge:SetWidth(72)
		block.badge:SetHeight(84)
		return
	end

	
	local installed = false
	if rank.number and rank.number > 0 then
		installed = ForeverUI.SetAtlas(block.badge,
			string.format(RANK_BADGE_ATLAS, rank.number), true)
	end
	if not installed then
		ForeverUI.SetAtlas(block.badge,
			string.format(FACTION_BADGE_ATLAS, string.lower(faction())), true)
	end
	block.badge:SetWidth(72)
	block.badge:SetHeight(84)
end

local function updateBlock()
	if not block then
		return
	end

	clampToPane()

	local rank = readRank()

	
	block.season:SetText("")
	block.season:Hide()

	
	
	block.rank:SetText(rank.name or "")

	
	
	
	local honor = readHonor()
	local cells = {
		{ HONOR_POINTS, honor.current },
		{ HONORABLE_KILLS, honor.lifetime },
		{ HONOR_TODAY,
		  tostring(honor.day) .. " (" .. tostring(honor.todayPoints) .. ")" },
		{ HONOR_YESTERDAY,
		  tostring(honor.yesterday) .. " (" .. tostring(honor.yesterdayPoints) .. ")" },
	}
	for n, c in ipairs(cells) do
		block.honor.cells[n].label:SetText(c[1])
		block.honor.cells[n].value:SetText(tostring(c[2]))
	end

	placeBadge(rank)

	updateGauge(rank.progress)

	
	
	
	if rank.dishonored then
		block.progress:SetText(string.format(L.PVPTAB_DISHONORED_LEFT,
			SecondsToTime(rank.dishonored)))
	elseif rank.threshold then
		block.progress:SetText(string.format("%d / %d", rank.wins or 0,
			rank.threshold))
	else
		block.progress:SetText(tostring(rank.wins or 0))
	end

	
	
	if rank.number and rank.number > 0 then
		block.number:SetText(tostring(rank.number))
		block.reward:Show()
		block.number:Show()
	else
		block.number:SetText("")
		block.reward:Hide()
		block.number:Hide()
	end

	
	if ForeverUI.PvPArena then
		ForeverUI.PvPArena.update()
	end
end
ForeverUI.PvPUpdate = updateBlock





local function suppressClientScreen()
	local frame = _G["PVPParentFrame"]
	if not frame then
		return
	end

	if frame.SetBackdrop then
		frame:SetBackdrop(nil)
	end
	for _, region in ipairs({ _M.GetRegions(frame) }) do
		if region.Hide then
			region:Hide()
		end
	end
	if frame.GetChildren then
		for _, childFrame in ipairs({ frame:GetChildren() }) do
			if childFrame ~= block and childFrame.Hide then
				childFrame:Hide()
			end
		end
	end
end





local function detachFromPanelSystem(frame)
	
	
	if HideUIPanel and frame.IsShown and frame:IsShown() then
		HideUIPanel(frame)
	end
	if UIPanelWindows then
		UIPanelWindows["PVPParentFrame"] = nil
	end
	
	
	
	_M.SetAttribute(frame, "UIPanelLayout-defined", nil)
	_M.SetAttribute(frame, "UIPanelLayout-enabled", nil)
end


clampToPane = function()
	local frame = _G["PVPParentFrame"]
	local host = leftHost
	if not frame or not host then
		return
	end
	if frame:GetParent() ~= host then
		frame:SetParent(host)
	end
	if frame.SetToplevel then
		frame:SetToplevel(false)
	end
	frame:ClearAllPoints()
	frame:SetPoint("TOPLEFT", host, "TOPLEFT", 0, 0)
	frame:SetPoint("BOTTOMRIGHT", host, "BOTTOMRIGHT", 0, 0)
end

local function build(host)
	local frame = _G["PVPParentFrame"]
	if not frame or not host then
		return nil, {}
	end

	leftHost = host
	detachFromPanelSystem(frame)
	clampToPane()

	if block then
		suppressClientScreen()
		updateBlock()
		return nil, { frame }
	end

	local width = host:GetWidth() or 0
	if width < 100 then
		width = 398
	end

	
	block = CreateFrame("Frame", "ForeverUIPvPMain", frame)
	block:SetPoint("TOPLEFT", host, "TOPLEFT", 0, 0)
	block:SetPoint("BOTTOMRIGHT", host, "TOPRIGHT", 0, (-195))

	
	block.timer = _M.CreateFontString(frame, nil, "ARTWORK", "GameFontNormal")
	block.timer:SetJustifyH("RIGHT")
	block.timer:SetPoint("TOPRIGHT", host, "TOPRIGHT", (-46), (-18))

	
	block.season = _M.CreateFontString(block, nil, "ARTWORK", "GameFontNormalLarge")
	block.season:SetJustifyH("CENTER")
	block.season:SetPoint("TOP", block, "TOP", 0, (-20))

	block.rank = _M.CreateFontString(block, nil, "ARTWORK", "GameFontHighlightLarge")
	block.rank:SetJustifyH("CENTER")
	block.rank:SetPoint("TOP", block, "TOP", 0, (-12))

	block.row = _M.CreateTexture(block, nil, "ARTWORK")
	ForeverUI.SetAtlas(block.row, LINE_ATLAS)
	block.row:SetPoint("BOTTOM", block.rank, "BOTTOM", 0, (-10))

	block.progress = _M.CreateFontString(block, nil, "ARTWORK", "GameFontNormal")
	block.progress:SetJustifyH("CENTER")
	block.progress:SetHeight(12)

	
	local dial = CreateFrame("Frame", "ForeverUIPvPDial", block)
	dial:SetWidth(154)
	dial:SetHeight(154)
	dial:SetFrameLevel(block:GetFrameLevel() + 1)
	block.dial = dial

	
	
	local honor = CreateFrame("Frame", "ForeverUIPvPHonor", block)
	honor:SetWidth(366)
	honor:SetHeight(2 * 14 + 3)
	honor:SetPoint("TOP", block.row, "BOTTOM", 0, (-2))
	honor:SetFrameLevel(block:GetFrameLevel() + 2)
	block.honor = honor
	honor.cells = {}
	for n = 1, 4 do
		local column, rowLine = _mod((n - 1), 2), math.floor((n - 1) / 2)
		local x = column * (366 - 173)
		local y = -rowLine * (14 + 3)
		local label = _M.CreateFontString(honor, nil, "ARTWORK", "GameFontNormalSmall")
		label:SetJustifyH("LEFT")
		label:SetPoint("TOPLEFT", honor, "TOPLEFT", x, y)
		local value = _M.CreateFontString(honor, nil, "ARTWORK", "GameFontHighlightSmall")
		value:SetJustifyH("RIGHT")
		value:SetPoint("TOPRIGHT", honor, "TOPLEFT", x + 173, y)
		honor.cells[n] = { label = label, value = value }
	end

	local separator = _M.CreateTexture(honor, nil, "ARTWORK")
	ForeverUI.SetAtlas(separator, LONG_SEPARATOR_ATLAS)
	separator:SetPoint("TOP", honor, "BOTTOM", 0, (-4))
	block.honorSeparator = separator

	dial:SetPoint("TOP", separator, "BOTTOM", 0, 0)
	block.progress:SetPoint("TOP", dial, "BOTTOM", 0, (-1))

	local glow = _M.CreateTexture(dial, nil, "BACKGROUND")
	ForeverUI.SetAtlas(glow, GLOW_ATLAS, true)
	glow:SetWidth(275)
	glow:SetHeight(295)
	glow:SetPoint("CENTER", dial, "CENTER", 0, 0)

	local background = _M.CreateTexture(dial, nil, "BACKGROUND")
	ForeverUI.SetAtlas(background, string.format(ATLAS_BACKGROUND, string.lower(faction())), true)
	background:SetWidth(115)
	background:SetHeight(115)
	background:SetPoint("CENTER", dial, "CENTER", 0, 0)
	block.background = background

	local ring = _M.CreateTexture(dial, nil, "BORDER")
	ForeverUI.SetAtlas(ring, RING_ATLAS, true)
	ring:SetWidth(235)
	ring:SetHeight(209)
	ring:SetPoint("CENTER", dial, "CENTER", 0, (-1))

	
	block.gauge = buildGauge(dial)

	block.badge = _M.CreateTexture(dial, nil, "ARTWORK")
	block.badge:SetPoint("CENTER", dial, "CENTER", 0, 0)

	
	local reward = _M.CreateTexture(dial, nil, "OVERLAY")
	ForeverUI.SetAtlas(reward, REWARD_RING_ATLAS)
	reward:SetPoint("BOTTOM", dial, "BOTTOM", 0, (-1))
	block.reward = reward

	block.number = _M.CreateFontString(dial, nil, "OVERLAY", "GameFontNormalLarge")
	block.number:SetPoint("CENTER", reward, "CENTER", 0, 0)
	block.number:SetJustifyH("CENTER")

	
	if ForeverUI.PvPArena then
		ForeverUI.PvPArena.build(block, host)
	end

	suppressClientScreen()
	updateBlock()
	return nil, { frame }
end


local function buildDetail(host)
	if detail then
		return detail, {}
	end
	detail = CreateFrame("Frame", "ForeverUIPvPDetail", host)
	detail:SetAllPoints(host)
	if ForeverUI.PvPBattlegrounds then
		ForeverUI.PvPBattlegrounds.build(detail)
	end
	return detail, {}
end

ForeverUI.PvPTab = { Build = build, BuildRight = buildDetail }


if hooksecurefunc and type(_G["PVPFrame_Update"]) == "function" then
	hooksecurefunc("PVPFrame_Update", function()
		suppressClientScreen()
		updateBlock()
	end)
end



local listener = CreateFrame("Frame")
_M.RegisterEvent(listener, "KNOWN_TITLES_UPDATE")
_M.RegisterEvent(listener, "PLAYER_PVP_KILLS_CHANGED")
_M.RegisterEvent(listener, "PLAYER_PVP_RANK_CHANGED")
_M.RegisterEvent(listener, "HONOR_CURRENCY_UPDATE")
_M.SetScript(listener, "OnEvent", function()
	if block then
		updateBlock()
	end
end)






local SERVER_PREFIX = "PVPTITLES"







local CIVILIANS = {} 




local function creatureEntry(unit)
	local x = unit and string.match(UnitGUID(unit) or "", "^0x[Ff]1[35]0(%x%x%x%x%x%x)")
	return x and tonumber(x, 16)
end

local function markCivilian(tooltipFrame)
	tooltipFrame:AddLine(L.PVPTAB_TOOLTIP_CIVILIAN, HIGHLIGHT_FONT_COLOR.r, HIGHLIGHT_FONT_COLOR.g, HIGHLIGHT_FONT_COLOR.b)
	tooltipFrame:Show()
end

_M.HookScript(GameTooltip, "OnTooltipSetUnit", function(self)
	local _, unit = _M.GetUnit(self)
	local entry = creatureEntry(unit)
	if not entry then
		return
	end
	if CIVILIANS[entry] == true then
		markCivilian(self)
	elseif CIVILIANS[entry] == nil and THRESHOLDS then
		CIVILIANS[entry] = "pending"
		SendAddonMessage(SERVER_PREFIX, "CIV:" .. entry, "WHISPER", UnitName("player"))
	end
end)


local function onCivilianReply(entry, civilian)
	CIVILIANS[entry] = civilian
	if civilian and GameTooltip:IsShown() then
		local _, unit = _M.GetUnit(GameTooltip)
		if creatureEntry(unit) == entry then
			markCivilian(GameTooltip)
		end
	end
end

local channel = CreateFrame("Frame")
_M.RegisterEvent(channel, "PLAYER_ENTERING_WORLD")
_M.RegisterEvent(channel, "CHAT_MSG_ADDON")
_M.SetScript(channel, "OnEvent", function(_, event, prefix, message, distribution, sender)
	if event == "PLAYER_ENTERING_WORLD" then
		SendAddonMessage(SERVER_PREFIX, "REQ", "WHISPER", UnitName("player"))
		return
	end
	if prefix ~= SERVER_PREFIX or distribution ~= "WHISPER" or sender ~= UnitName("player") then
		return
	end
	local entry, civilian = string.match(message or "", "^CIV:(%d+):([01])$")
	if entry then
		onCivilianReply(tonumber(entry), civilian == "1")
		return
	end
	local ranks = string.match(message or "", "^RANKS:(.+)$")
	if ranks then
		local parsed = {}
		for n in string.gmatch(ranks, "%d+") do
			parsed[_len(parsed) + 1] = tonumber(n)
		end
		if _len(parsed) == 14 then
			THRESHOLDS = parsed
		end
	end
	local rest = tonumber(string.match(message or "", "^DISHONOR:(%d+)") or "")
	if rest then
		DISHONOR.finish = (rest > 0) and (GetTime() + rest) or nil
		updateDebuffs()
	end
	if block then
		updateBlock()
	end
	if ForeverUI.Inspection and ForeverUI.Inspection.UpdatePvP then
		ForeverUI.Inspection.UpdatePvP()
	end
end)



local elapsed = 0
_M.SetScript(channel, "OnUpdate", function(_, e)
	if not DISHONOR.finish then
		return
	end
	elapsed = elapsed + e
	if elapsed < 1 then
		return
	end
	elapsed = 0
	local rest = DISHONOR.finish - GetTime()
	if rest <= 0 then
		DISHONOR.finish = nil
		updateDebuffs()
		if block then
			updateBlock()
		end
	elseif block and block:IsVisible() then
		block.progress:SetText(string.format(L.PVPTAB_DISHONORED_LEFT, SecondsToTime(rest)))
	end
end)
