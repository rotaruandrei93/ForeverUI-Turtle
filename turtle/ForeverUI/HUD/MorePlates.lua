ForeverUI_File(function() setfenv(1, ForeverUI_Env)
-- What DragonUI's nameplates can do beside their look: colors, texts, names alone for friends, own
-- debuffs, totems, quests. The plates stay those of the game. Which unit a plate belongs to is known
-- through ClassicAPI (nameplate1, nameplate2, ...); without it only the game's own part is there.

local ForeverUI = ForeverUI or {}
_G.ForeverUI = ForeverUI

local R, X, D, K, FX = ForeverUI.More, ForeverUI.Extras, ForeverUI.PanelTexts, ForeverUI.Kit, ForeverUI.Effects
local Get = R.Get
local API = _G["C_NamePlate"]
local G = { unit = {} }        -- plate -> its unit
ForeverUI.MorePlates = G

-- ------------------------------------------------------------------- The game's own settings
-- those of ClassicAPI; each is only offered where the client knows it

local function plain(kind, cvar, label, tip, default, min, max, step, unit, times)
	return { kind, cvar, label, tip, default, min, max, step, unit, cvar = cvar, times = times }
end
R.Add("nameplates", D["Behavior"], nil, {
	plain("slider", "nameplateNotSelectedAlpha", D["Background Plates Opacity"], D["Opacity of all other nameplates while you have a target."], 50, 0, 100, 5, "%", 100),
	plain("slider", "nameplateOccludedAlphaMult", D["Opacity Behind Walls"], D["Of nameplates whose unit you cannot see."], 100, 0, 100, 5, "%", 100),
	plain("slider", "nameplateMaxDistance", D["Distance"], D["How far away nameplates are shown, in yards."], 41, 10, 80, 1),
	plain("check", "nameplateShowFriendlyPlayers", D["Friendly Players"], nil, true),
	plain("check", "nameplateShowFriendlyNpcs", D["Friendly NPCs"], nil, true),
	plain("check", "nameplateShowEnemyPets", D["Enemy Pets"], nil, true),
	plain("check", "nameplateShowEnemyTotems", D["Enemy Totems"], nil, true),
	plain("check", "nameplateStackingTypes", D["Stack Overlapping Plates"], D["Nameplates of enemies move up instead of lying on each other."], false),
	plain("slider", "nameplateOverlapV", D["Stacking Distance"], nil, 110, 50, 200, 5, "%", 100),
})

if not FX.Plates or not (API and API.GetNamePlateForUnit) then return end

-- ------------------------------------------------------------------- Size
-- The game draws every plate, and takes its clicks, in one size. It keeps it until it is closed, so what
-- it was before has to be remembered.

-- The plates belong to the world, not to the interface: they are told its size. All of their parts
-- grow together here.
local function S(v) return v * 1.2 * ForeverUI.Scale.Plates() * Get("plateScale") / 100 end
G.S = S

local function near(a, b) return a and b and math.abs(a - b) < 0.6 end
local function sizes()
	if not API.SetNamePlateSize or not API.GetNamePlateSize then return end
	local db = X.DB()
	local w, h = API.GetNamePlateSize()
	if not w or w <= 0 then return end
	local mine = db.plateSet
	if not (mine and near(w, mine[1]) and near(h, mine[2]) and db.plateBase) then db.plateBase = { w, h } end
	local W, H = S(db.plateBase[1]) * Get("plateWidth") / 100, S(db.plateBase[2]) * Get("plateHeight") / 100
	if near(W, w) and near(H, h) then return end
	API.SetNamePlateSize(W, H)
	W, H = API.GetNamePlateSize()
	db.plateSet = { W, H }
end
local everything
local function whole()
	sizes()
	if everything then everything() end
	if ForeverUIDB and not ForeverUIDB.noPlates then FX.Plates(true) end
end
-- called when the size of the interface changes (Scale.lua)
ForeverUI.PlateSize = whole
R.Add("nameplates", D["Layout"], whole, {
	{ "slider", "plateScale", D["Nameplate Size"], D["Of the bar, its texts and icons together."], 100, 50, 200, 5, "%" },
	{ "slider", "plateWidth", D["Bar Width"], nil, 100, 60, 200, 5, "%" },
	{ "slider", "plateHeight", D["Bar Height"], nil, 100, 60, 200, 5, "%" },
})

-- ------------------------------------------------------------------- What is known about a unit

local tokens = {}
for i = 1, 60 do tokens[i] = "nameplate" .. i end

-- The line under the name of an NPC, its trade, is only in its tooltip
local reader, titles
local function title(unit, name)
	titles = titles or {}
	if titles[name] ~= nil then return titles[name] end
	if not reader then
		reader = CreateFrame("GameTooltip", "ForeverUIPlateReader", nil, "GameTooltipTemplate")
		reader:SetOwner(WorldFrame, "ANCHOR_NONE")
	end
	reader:SetOwner(WorldFrame, "ANCHOR_NONE")
	reader:ClearLines()
	reader:SetUnit(unit)
	local line = _G["ForeverUIPlateReaderTextLeft2"]
	local text = reader:NumLines() >= 3 and line and line:GetText() or nil
	-- the line of the level comes second where there is none
	if text and (string.find(text, "%d") or string.find(text, "??", 1, true)) then text = nil end
	titles[name] = text or false
	return titles[name]
end

-- spells whose names and icons are those of the totems
local TOTEMS = { 3599, 8071, 2484, 8075, 5730, 1535, 8190, 8227, 8181, 8184, 10595, 5394, 5675, 16190, 8166, 8170, 8143, 8512, 8177, 15107, 8835, 25908, 6495 }
local totems
local function totem(name)
	if not totems then
		totems = {}
		local S = _G["C_Spell"] or {}
		for _, id in ipairs(TOTEMS) do
			local spell = S.GetSpellName and S.GetSpellName(id)
			if spell then totems[spell] = S.GetSpellTexture and S.GetSpellTexture(id) end
		end
	end
	for spell, icon in pairs(totems) do
		if string.find(name, spell, 1, true) == 1 then return icon end
	end
end

-- names the unfinished objectives of the log speak of
local wanted = {}
local function objectives()
	wanted = {}
	for q = 1, GetNumQuestLogEntries() do
		local _, _, _, header = GetQuestLogTitle(q)
		if not header then
			for i = 1, GetNumQuestLeaderBoards(q) or 0 do
				local text, kind, finished = GetQuestLogLeaderBoard(i, q)
				if text and kind == "monster" and not finished then wanted[_len(wanted) + 1] = text end
			end
		end
	end
end
local log = CreateFrame("Frame")
_M.RegisterEvent(log, "QUEST_LOG_UPDATE")
_M.RegisterEvent(log, "PLAYER_ENTERING_WORLD")
_M.SetScript(log, "OnEvent", objectives)
local function sought(name)
	for _, text in ipairs(wanted) do
		if string.find(text, name, 1, true) == 1 then return true end
	end
end

-- ------------------------------------------------------------------- What is added to a plate

local WHITE8 = "Interface\\Buttons\\WHITE8X8"
local MARKS = { { 1, 0.92, 0 }, { 0.98, 0.57, 0 }, { 0.83, 0.22, 0.9 }, { 0.04, 0.95, 0 }, { 0.7, 0.82, 0.875 }, { 0, 0.71, 1 }, { 1, 0.24, 0.168 }, { 0.98, 0.98, 0.98 } }

local function text(parent, size)
	local fs = _M.CreateFontString(parent, nil, "OVERLAY", "GameFontHighlightSmall")
	fs:SetFont(K.FONT, size, "OUTLINE")
	fs:SetShadowOffset(0, 0)
	return fs
end

-- in the tone of a theme's wood or bone
local TONE = { wildwood = { 0.40, 0.27, 0.15 }, crypt = { 0.34, 0.33, 0.33 } }
local function lines(d)
	local which = ForeverUI.Skin.Which("plate-edge") or ""
	if d.toned == which then return end
	d.toned = which
	local c = TONE[which] or { 0.42, 0.33, 0.22 }
	for _, t in ipairs(d.lines) do
		t:SetVertexColor(c[1], c[2], c[3])
		if ForeverUI.DarkMode then ForeverUI.DarkMode.Now(t) end
	end
end

local function build(plate)
	local d = { icons = {} }
	plate.foreverMore = d
	-- over the bar and its frame
	local over = CreateFrame("Frame", nil, plate)
	d.over = over
	over:SetAllPoints(plate.healthbar)
	over:SetFrameLevel(plate.healthbar:GetFrameLevel() + 2)
	d.health = text(over, 9)
	d.health:SetPoint("CENTER", plate.healthbar, "CENTER", 0, 0)
	d.second = text(over, 9)
	d.second:SetPoint("TOP", plate.name, "BOTTOM", 0, -1)
	d.left, d.right = _M.CreateTexture(over, nil, "OVERLAY"), _M.CreateTexture(over, nil, "OVERLAY")
	ForeverUI.SetAtlas(d.left, "common-icon-forwardarrow", true)
	ForeverUI.SetAtlas(d.right, "common-icon-backarrow", true)
	d.left:SetPoint("RIGHT", plate.healthbar, "LEFT", -5, 0)
	d.right:SetPoint("LEFT", plate.healthbar, "RIGHT", 22, 0)
	d.icon = _M.CreateTexture(over, nil, "OVERLAY")
	d.icon:SetPoint("BOTTOM", plate.name, "TOP", 0, 3)
	d.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	d.quest = _M.CreateTexture(over, nil, "OVERLAY")
	_M.SetTexture(d.quest, "Interface\\GossipFrame\\AvailableQuestIcon")
	d.quest:SetPoint("RIGHT", plate.name, "LEFT", -2, 0)
	d.power = CreateFrame("StatusBar", nil, plate)
	d.power:SetStatusBarTexture(X.SKIN .. "fill")
	d.power:SetPoint("TOPLEFT", plate.healthbar, "BOTTOMLEFT", 0, -6)
	d.power:SetPoint("TOPRIGHT", plate.healthbar, "BOTTOMRIGHT", 0, -6)
	-- the bronze line of the plate around it, the corners cut (its picture is too coarse for so low a bar)
	d.lines = {}
	local function strip(layer, x1, y1, x2, y2, r, g, b)
		local t = _M.CreateTexture(d.power, nil, layer)
		_M.SetTexture(t, WHITE8)
		t:SetVertexColor(r, g, b)
		if layer == "BACKGROUND" then d.lines[_len(d.lines) + 1] = t end
		t:SetPoint("TOPLEFT", d.power, "TOPLEFT", x1, y1)
		t:SetPoint("BOTTOMRIGHT", d.power, "BOTTOMRIGHT", x2, y2)
	end
	strip("BACKGROUND", -2, 1, 2, -1, 0.42, 0.33, 0.22)
	strip("BACKGROUND", -1, 2, 1, -2, 0.42, 0.33, 0.22)
	strip("BORDER", -1, 1, 1, -1, 0.07, 0.055, 0.04)
	for _, part in ipairs({ d.left, d.right, d.icon, d.quest, d.power, d.health, d.second }) do part:Hide() end
	d.raid = { plate.raidicon and _M.GetWidth(plate.raidicon) or 0 }
	return d
end

local function aura(d, i)
	local b = d.icons[i]
	if b then return b end
	b = CreateFrame("Frame", nil, d.over)
	b.edge = _M.CreateTexture(b, nil, "BACKGROUND")
	_M.SetTexture(b.edge, WHITE8)
	b.edge:SetAllPoints(b)
	b.art = _M.CreateTexture(b, nil, "ARTWORK")
	b.art:SetPoint("TOPLEFT", b, "TOPLEFT", 1, -1)
	b.art:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -1, 1)
	b.art:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	b.time = text(b, 9)
	b.time:SetPoint("CENTER", b, "CENTER", 0, 0)
	b.count = text(b, 8)
	b.count:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", 2, -2)
	d.icons[i] = b
	return b
end

-- names the player wrote down, by commas -> name -> true
local lists = {}
local function listed(key)
	local text = Get(key) or ""
	local l = lists[key]
	if not l or l.text ~= text then
		l = { text = text, names = {} }
		for name in string.gmatch(text, "[^,;]+") do
			name = string.lower(string.gsub(string.gsub(name, "^%s+", ""), "%s+$", ""))
			if name ~= "" then l.names[name] = true end
		end
		lists[key] = l
	end
	return l.names
end

local function auras(d, plate, unit, enemy, target)
	local shown = 0
	if Get("plateAuras") and enemy and (target or not Get("plateAurasTarget")) then
		local size, most, now = S(Get("plateAuraSize")), Get("plateAuraCount"), GetTime()
		local filter = Get("plateAurasMine") and "HARMFUL|PLAYER" or "HARMFUL"
		local mode, names, strong = Get("plateAuraMode"), listed("plateAuraList"), listed("plateAuraStrong")
		-- the highlighted ones first
		local found, rest = {}, {}
		for i = 1, 16 do
			local a = _G["C_UnitAuras"].GetAuraDataByIndex(unit, i, filter)
			if not a then break end
			local name = string.lower(a.name or "")
			if strong[name] then
				found[_len(found) + 1] = { a, true }
			elseif mode == "all" or mode == "only" and names[name] or mode == "without" and not names[name] then
				rest[_len(rest) + 1] = { a }
			end
		end
		for _, r in ipairs(rest) do found[_len(found) + 1] = r end
		local wide = 0
		for _, entry in ipairs(found) do
			if shown >= most then break end
			local a, own = entry[1], entry[2] and size * Get("plateAuraStrongSize") / 100 or size
			shown = shown + 1
			local b = aura(d, shown)
			b:SetWidth(own)
			b:SetHeight(own)
			b.at = wide + own / 2
			wide = wide + own + 2
			_M.SetTexture(b.art, a.icon)
			local color = _G["DebuffTypeColor"][a.dispelName or "none"] or _G["DebuffTypeColor"]["none"]
			if Get("plateAuraColors") then b.edge:SetVertexColor(color.r, color.g, color.b) else b.edge:SetVertexColor(0, 0, 0) end
			if Get("plateAuraColors") then ForeverUI.ThemeWindows.Aura(b, b.art, color.r, color.g, color.b) else ForeverUI.ThemeWindows.Aura(b, b.art) end
			local left = (a.expirationTime or 0) - now
			local timed = Get("plateAuraTime") and left > 0
			b.time:SetText(timed and (left >= 60 and math.ceil(left / 60) .. "m" or math.ceil(left)) or "")
			b.time:SetTextColor(1, left < 4 and 0.3 or 1, left < 4 and 0.3 or 1)
			b.count:SetText((a.applications or 0) > 1 and a.applications or "")
			b:Show()
		end
		for i = 1, shown do
			local b = d.icons[i]
			b:ClearAllPoints()
			b:SetPoint("BOTTOM", plate.name, "TOP", b.at - (wide - 2) / 2, target and not X.DB().noPlateMark and 20 or 3)
		end
	end
	for i = shown + 1, _len(d.icons) do d.icons[i]:Hide() end
	return shown > 0
end

-- a part of the plate itself put away; the game shows and colors some of them again by itself
local function away(region, off)
	if region then region:SetAlpha(off and 0 or 1) end
end

local function number(v)
	if v >= 1000000 then return string.format("%.1fm", v / 1000000) elseif v >= 10000 then return string.format("%.1fk", v / 1000) end
	return tostring(v)
end

-- ------------------------------------------------------------------- Threat
-- Whom an enemy attacks is known of every plate. How near one is to it is only known where something
-- counts it: the client extension, or a threat meter for the target alone.

local meter
local function share(unit, target)
	local detailed = _G["UnitDetailedThreatSituation"]
	if detailed then
		local _, _, percent = detailed("player", unit)
		if percent then return percent end
	end
	if not target then return nil end
	if meter == nil then
		local dps = _G["ShaguDPS"]
		local source = dps and dps.threat and dps.threat.Register and dps.threat
		meter = source and {} or false
		if source then source:Register(function(percent) meter.now = percent end) end
	end
	if meter and meter.now then return meter.now end
	local twt = _G["TWT"]
	local mine = twt and type(twt.threats) == "table" and twt.threats[UnitName("player")]
	return type(mine) == "table" and tonumber(mine.perc) or nil
end
local THREAT = { mine = { 1, 0.1, 0.1 }, near = { 1, 0.5, 0 }, held = { 0.15, 0.75, 0.55 }, lost = { 1, 0.5, 0 } }
local function threat(unit, target)
	local way, numbers = Get("plateThreat"), Get("plateThreatText")
	if way == "none" and not numbers or not UnitAffectingCombat("player") or not UnitAffectingCombat(unit) then return nil end
	local whom = unit .. "target"
	if not UnitExists(whom) then return nil end
	local me, percent = UnitIsUnit(whom, "player") and true or false, share(unit, target)
	local color
	if way == "tank" then
		color = me and THREAT.held or THREAT.lost
	elseif way == "damage" then
		color = me and THREAT.mine or percent and percent >= 80 and THREAT.near or nil
	end
	return color, numbers and percent, me
end

-- five dots on the lower edge of the target's bar
local function combo(d, bar, on)
	local count = on and GetComboPoints() or 0
	if count > 0 and not d.combo then
		d.combo = {}
		for i = 1, 5 do
			local back, dot = _M.CreateTexture(d.over, nil, "ARTWORK"), _M.CreateTexture(d.over, nil, "OVERLAY")
			ForeverUI.SetAtlas(back, "uf-roguecp-bg-dis", true)
			ForeverUI.SetAtlas(dot, "uf-roguecp-icon-red", true)
			dot:SetPoint("CENTER", back, "CENTER", 0, 0)
			d.combo[i] = { back, dot }
		end
	end
	if not d.combo then return end
	local size = S(Get("plateComboSize"))
	for i, p in ipairs(d.combo) do
		if count > 0 and d.comboSize ~= size then
			p[1]:SetWidth(size)
			p[1]:SetHeight(size)
			p[2]:SetWidth(size * 0.8)
			p[2]:SetHeight(size * 0.8)
			p[1]:ClearAllPoints()
			p[1]:SetPoint("CENTER", bar, "BOTTOM", (i - 3) * size * 1.15, 0)
		end
		X.Shown(p[1], count > 0)
		X.Shown(p[2], i <= count)
	end
	if count > 0 then d.comboSize = size end
end

local function refresh(plate, unit)
	local d = plate.foreverMore or build(plate)
	local bar, name = plate.healthbar, UnitName(unit) or plate.name:GetText() or ""
	local enemy, player, target = UnitCanAttack("player", unit), UnitIsPlayer(unit), UnitIsUnit(unit, "target")
	local _, class = UnitClass(unit)
	local dressed = plate.foreverPlate and plate.foreverPlate.on

	-- names alone
	local headline = not enemy and (player and Get("headPlayers") or not player and Get("headNPCs")) and not (target and Get("headTarget"))
	local totemIcon = Get("plateTotems") and not player and totem(name)
	local only = Get("plateOnly") and UnitExists("target") and not target and enemy
	local bare = headline or only or totemIcon and Get("plateTotemsOnly")
	if bare or d.bare then
		d.bare = bare
		away(bar, bare)
		if not dressed then away(plate.border, bare) end
	end
	local hidden = only or totemIcon and Get("plateTotemsOnly")
	if hidden or d.hidden then
		d.hidden = hidden
		away(plate.name, hidden)
	end
	local nolevel = bare or not Get("plateLevel")
	if nolevel or d.nolevel then
		d.nolevel = nolevel
		away(plate.level, nolevel)
	end

	-- the bar's color: what the game gave it is kept, to go back to it
	local r, g, b = bar:GetStatusBarColor()
	local m = d.color
	if not (m and math.abs(r - m[1]) + math.abs(g - m[2]) + math.abs(b - m[3]) < 0.02) then d.game, d.color = { r, g, b }, nil end
	local color
	local danger, percent, aimed
	if enemy and not player and not bare then danger, percent, aimed = threat(unit, target) end
	local raid = GetRaidTargetIndex and GetRaidTargetIndex(unit)
	if raid and Get("plateRaidColor") then
		color = MARKS[raid]
	elseif danger then
		color = danger
	elseif player and enemy and Get("plateEnemyClass") or player and not enemy and Get("plateFriendClass") then
		if class then color = { X.ClassColor(class) } end
	elseif not enemy and R.Any(player and "platePlayerColor" or "plateNPCColor") then
		color = Get(player and "platePlayerColor" or "plateNPCColor")
	end
	if color then
		if not d.color or d.color ~= color then bar:SetStatusBarColor(color[1], color[2], color[3]) end
		d.color = color
	elseif d.color then
		bar:SetStatusBarColor(d.game[1], d.game[2], d.game[3])
		d.color = nil
	end

	-- the name
	local mode = Get("plateNameColor")
	local tint
	if headline and class and player and Get("headClass") then
		tint = { X.ClassColor(class) }
	elseif headline and not player then
		tint = Get("headColor")
	elseif mode == "reaction" then
		tint = d.color or d.game
	elseif mode == "class" and player and class then
		tint = { X.ClassColor(class) }
	end
	if tint then
		d.tinted = true
		plate.name:SetTextColor(tint[1], tint[2], tint[3])
	elseif d.tinted then
		d.tinted = nil
		plate.name:SetTextColor(1, 1, 1)
	end
	local size = S(Get("plateNameSize"))
	if d.sized ~= size then
		d.sized = size
		plate.name:SetFont(K.FONT, size)
	end
	if d.grown ~= S(1) then
		d.grown = S(1)
		for _, fs in ipairs({ d.health, d.second }) do fs:SetFont(K.FONT, S(9), "OUTLINE") end
	end

	-- elite and rare, by the level
	local rank = Get("plateElite") and not bare and UnitClassification(unit)
	local sign = rank and (rank == "elite" or rank == "worldboss") and "+" or rank and string.find(rank, "rare") and "r" or nil
	if sign then
		local level = UnitLevel(unit) or 0
		if level > 0 then plate.level:SetText(level .. sign) end
	end

	-- a second line under a name alone
	local second
	if headline then
		if player then
			local guild = Get("headGuild") and GetGuildInfo(unit)
			second = guild and "<" .. guild .. ">"
		elseif Get("headTitle") then
			local job = title(unit, name)
			second = job and "<" .. job .. ">"
		end
	end
	if second then d.second:SetText(second) end
	X.Shown(d.second, second)

	-- health
	local style, now, most = Get("plateHealth"), UnitHealth(unit) or 0, UnitHealthMax(unit) or 0
	local show = style ~= "none" and most > 0 and not bare
	if show then
		local percent = math.ceil(now / most * 100) .. "%"
		-- of strangers the game only tells the share
		local real = most ~= 100
		d.health:SetText(style == "percent" and percent or not real and percent or style == "both" and number(now) .. "  " .. percent or number(now))
	end
	X.Shown(d.health, show)

	if percent then
		if not d.threat then
			d.threat = text(d.over, S(9))
		end
		d.threat:ClearAllPoints()
		d.threat:SetPoint("RIGHT", bar, "LEFT", target and Get("plateArrows") and -S(18) - 8 or -5, 0)
		d.threat:SetText(math.floor(percent + 0.5) .. "%")
		local c = aimed and THREAT.mine or percent >= 80 and THREAT.near or nil
		d.threat:SetTextColor(c and c[1] or 1, c and c[2] or 0.85, c and c[3] or 0.1)
	end
	if d.threat then X.Shown(d.threat, percent) end
	combo(d, bar, target and enemy and not bare and Get("plateCombo"))

	-- mana, rage, energy
	local power = Get("platePower") and not bare and (player or not Get("platePowerPlayers")) and (UnitManaMax(unit) or 0) > 0
	if power then
		local c = _G["ManaBarColor"][UnitPowerType(unit) or 0] or _G["ManaBarColor"][0]
		d.power:SetHeight(S(Get("platePowerHeight")))
		lines(d)
		d.power:SetMinMaxValues(0, UnitManaMax(unit))
		d.power:SetValue(UnitMana(unit) or 0)
		d.power:SetStatusBarColor(c.r, c.g, c.b)
	end
	X.Shown(d.power, power)
	d.below = power and S(Get("platePowerHeight")) + 6 or 0

	-- the target
	local arrows = target and Get("plateArrows") and not bare
	for _, t in ipairs({ d.left, d.right }) do
		t:SetWidth(S(18))
		t:SetHeight(S(18))
		X.Shown(t, arrows)
	end
	-- outside of the level where there is one
	if arrows and d.beside ~= nolevel then
		d.beside = nolevel
		d.right:ClearAllPoints()
		if nolevel then d.right:SetPoint("LEFT", bar, "RIGHT", 5, 0) else d.right:SetPoint("LEFT", plate.level, "RIGHT", 6, 0) end
	end
	local dim = Get("plateDim") and UnitExists("target") and not target and not bare
	if dim and not d.dim then
		d.dim = _M.CreateTexture(d.over, nil, "OVERLAY")
		_M.SetTexture(d.dim, WHITE8)
		d.dim:SetVertexColor(0, 0, 0, 0.45)
		d.dim:SetAllPoints(bar)
	end
	if d.dim then X.Shown(d.dim, dim) end

	-- icons
	if totemIcon then
		_M.SetTexture(d.icon, totemIcon)
		d.icon:SetWidth(S(Get("plateTotemSize")))
		d.icon:SetHeight(S(Get("plateTotemSize")))
	end
	X.Shown(d.icon, totemIcon)
	local quest = Get("plateQuest") and not player and not bare and sought(name)
	if quest then
		d.quest:SetWidth(S(Get("plateQuestSize")))
		d.quest:SetHeight(S(Get("plateQuestSize")))
	end
	X.Shown(d.quest, quest)
	if plate.raidicon then
		plate.raidicon:SetWidth(S(Get("plateRaidSize")))
		plate.raidicon:SetHeight(S(Get("plateRaidSize")))
	end
	auras(d, plate, unit, enemy and not bare, target)
end

-- some: the target and new ones, and of the others every second one, in turns
local seen, turn = {}, 0
everything = function(some)
	for plate in pairs(seen) do seen[plate] = nil end
	turn = 1 - turn
	local n = 0
	for i = 1, 60 do
		local unit = tokens[i]
		if UnitExists(unit) then
			local plate = API.GetNamePlateForUnit(unit)
			if plate and plate.healthbar and plate.name and plate.level then
				local new = G.unit[plate] ~= unit
				seen[plate] = unit
				G.unit[plate] = unit
				n = n + 1
				if some ~= true or new or _mod(n, 2) == turn or UnitIsUnit(unit, "target") then refresh(plate, unit) end
			end
		end
	end
	for plate in pairs(G.unit) do
		if not seen[plate] then G.unit[plate] = nil end
	end
end
G.Refresh = everything

X.Late(function()
	local failed
	X.Every(0.1, function()
		if failed then return end
		-- one error, not ten a second
		local ok, message = pcall(everything, true)
		if not ok then
			failed = true
			geterrorhandler()("ForeverUI, nameplates: " .. tostring(message))
		end
	end)
end)

-- ------------------------------------------------------------------- Options

R.Add("nameplates", D["Name & Health"], everything, {
	{ "slider", "plateNameSize", D["Font Size"], nil, 12, 8, 20, 1 },
	{ "choice", "plateNameColor", D["Name Text Color"], nil, "game", { { "game", D["White"] }, { "reaction", D["Like the Bar"] }, { "class", D["Class Colors"] } } },
	{ "choice", "plateHealth", D["Health Text"], nil, "none", { { "none", D["None"] }, { "percent", D["Percent"] }, { "current", D["Number"] }, { "both", D["Number and Percent"] } } },
	{ "check", "plateLevel", D["Show Level Always"], nil, true },
	{ "check", "plateElite", D["Show Elite Icon"], D["A + after the level of elites, an r after that of rare ones."], true },
	{ "check", "plateEnemyClass", D["Enemy Player Class Colors"], D["Use class colors for enemy player nameplates."], false },
	{ "check", "plateFriendClass", D["Friendly Class Colors"], nil, false },
	{ "color", "platePlayerColor", D["Friendly Player Color"], nil, { 0, 0, 1 } },
	{ "color", "plateNPCColor", D["Friendly NPC Color"], nil, { 0, 1, 0 } },
})
local function headed() return Get("headPlayers") or Get("headNPCs") end
R.Add("nameplates", D["Headline Mode"], everything, {
	{ "check", "headPlayers", D["All Friendly Players"], D["Only the name, without a health bar."], false },
	{ "check", "headNPCs", D["Headline Mode for NPCs"], D["Apply headline mode to friendly NPCs."], false },
	{ "check", "headClass", D["Show Class Colors"], D["Show friendly player names in their class color."], true, usable = headed },
	{ "check", "headGuild", D["Show Guild Name"], D["Show the player's guild name below their name."], true, usable = headed },
	{ "check", "headTitle", D["Show NPC Title"], nil, true, usable = headed },
	{ "check", "headTarget", D["Show Full Plate on Target"], nil, true, usable = headed },
	{ "color", "headColor", D["Name Text Color"], nil, { 0.4, 1, 0.4 }, usable = headed },
})
R.Add("nameplates", D["Target & Threat"], everything, {
	{ "check", "plateArrows", D["Show Target Arrows"], D["Left/right arrows on the targeted nameplate."], false },
	{ "check", "plateDim", D["Dim Non-Target Plates"], nil, false },
	{ "check", "plateRim", D["Target Selection Border"], nil, true },
	{ "check", "plateHover", D["Mouseover Highlight"], nil, true },
	{ "check", "plateOnly", D["Only Show Target Nameplate"], D["While you have a target, the plates of other enemies are hidden."], false },
	{ "choice", "plateThreat", D["Color by Threat"], D["In combat. Damage or healer: red when an enemy attacks you. Tank: green while it attacks you, orange when it turns to another."], "none",
		{ { "none", D["Off"] }, { "damage", D["Damage or Healer"] }, { "tank", D["Tank"] } } },
	{ "check", "plateThreatText", D["Show Threat Percentage"], D["Beside the bar of your target. Needs TWThreat or ShaguDPS, in a group."], false },
	{ "check", "plateCombo", D["Show Combo Points"], D["On the bar of your target."], true },
	{ "slider", "plateComboSize", D["Combo Point Size"], nil, 11, 6, 20, 1, usable = function() return Get("plateCombo") end },
})
R.Add("nameplates", D["Bars"], everything, {
	{ "check", "platePower", D["Show Power Bar"], nil, false },
	{ "check", "platePowerPlayers", D["Players Only"], nil, true, usable = function() return Get("platePower") end },
	{ "slider", "platePowerHeight", D["Power Bar Height"], nil, 4, 2, 12, 1, usable = function() return Get("platePower") end },
	{ "check", "plateCastAll", D["Cast Bars on All Plates"], D["Not only on that of your target."], true, usable = function() return not X.DB().noPlateCast end },
	{ "slider", "plateCastHeight", D["Cast Bar Height"], nil, 8, 3, 20, 1, usable = function() return not X.DB().noPlateCast end },
	{ "check", "plateCastName", D["Show Spell Name"], D["Show the spell name text on the cast bar."], true, usable = function() return not X.DB().noPlateCast end },
	{ "slider", "plateCastFont", D["Spell Name Font Size"], nil, 8, 6, 16, 1, usable = function() return not X.DB().noPlateCast end },
})
local function wantsAuras() return Get("plateAuras") end

-- names, by commas, in a box
local asked
local function store(text)
	R.Set(asked, text)
	everything()
end
StaticPopupDialogs["FOREVERUI_PLATE_NAMES"] = {
	text = "%s\n" .. D["Names of debuffs, separated by commas."], button1 = ACCEPT, button2 = CANCEL, hasEditBox = 1, hasWideEditBox = 1, maxLetters = 255,
	timeout = 0, whileDead = 1, hideOnEscape = 1,
	OnShow = function()
		local box = _G[_G["this"]:GetName() .. "WideEditBox"]
		box:SetText(Get(asked) or "")
		box:SetFocus()
	end,
	OnAccept = function() store(_G[_G["this"]:GetParent():GetName() .. "WideEditBox"]:GetText()) end,
	EditBoxOnEnterPressed = function()
		store(_G["this"]:GetText())
		_G["this"]:GetParent():Hide()
	end,
	EditBoxOnEscapePressed = function() _G["this"]:GetParent():Hide() end,
}
local function ask(key, title)
	return function()
		asked = key
		StaticPopup_Hide("FOREVERUI_PLATE_NAMES")
		StaticPopup_Show("FOREVERUI_PLATE_NAMES", title)
	end
end
R.defaults.plateAuraList, R.defaults.plateAuraStrong = "", ""
R.Add("nameplates", D["Auras"], everything, {
	{ "check", "plateAuras", D["Show Debuffs"], D["A row of them over the nameplates of enemies."], false },
	{ "check", "plateAurasMine", D["Only My Debuffs"], D["Only show debuffs you applied yourself."], true, usable = wantsAuras },
	{ "check", "plateAurasTarget", D["Only on the Target"], nil, false, usable = wantsAuras },
	{ "check", "plateAuraTime", D["Show Cooldown Text"], D["Time left on each icon."], true, usable = wantsAuras },
	{ "check", "plateAuraColors", D["Colored Aura Borders"], nil, true, usable = wantsAuras },
	{ "slider", "plateAuraSize", D["Aura Icon Size"], nil, 20, 10, 42, 1, usable = wantsAuras },
	{ "slider", "plateAuraCount", D["Max Aura Icons"], nil, 5, 1, 9, 1, usable = wantsAuras },
	{ "slider", "plateAuraStrongSize", D["Highlight Size"], D["Of the highlighted debuffs."], 140, 100, 200, 10, "%", usable = wantsAuras },
	{ "choice", "plateAuraMode", D["Which Debuffs"], nil, "all", { { "all", D["All"] }, { "only", D["Only Those on the List"] }, { "without", D["All but Those on the List"] } }, usable = wantsAuras },
	{ "button", ask("plateAuraList", D["Debuff List"]), D["Debuff List"], nil, usable = wantsAuras },
	{ "button", ask("plateAuraStrong", D["Highlighted Debuffs"]), D["Highlighted Debuffs"], D["Larger than the others, and always shown."], usable = wantsAuras },
}, function() return _G["C_UnitAuras"] and _G["C_UnitAuras"].GetAuraDataByIndex and true or false end)
R.Add("nameplates", D["Icons"], everything, {
	{ "slider", "plateRaidSize", D["Marker Size"], D["Of the raid markers."], 32, 12, 48, 2 },
	{ "check", "plateRaidColor", D["Color Health Bar by Raid Marker"], nil, false },
	{ "check", "plateQuest", D["Show Quest Icons"], D["On what your quests ask you to kill."], true },
	{ "slider", "plateQuestSize", D["Icon Size"], nil, 14, 8, 32, 1, usable = function() return Get("plateQuest") end },
	{ "check", "plateTotems", D["Show Totem Icons"], nil, false },
	{ "check", "plateTotemsOnly", D["Totem Icon Only"], D["Hide the totem's nameplate entirely and show only its icon."], false, usable = function() return Get("plateTotems") end },
	{ "slider", "plateTotemSize", D["Icon Size"], nil, 24, 12, 60, 2, usable = function() return Get("plateTotems") end },
})
end)
