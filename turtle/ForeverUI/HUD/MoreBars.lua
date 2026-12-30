ForeverUI_File(function() setfenv(1, ForeverUI_Env)
-- Bars, their texts, the menu, the experience bar and the player's cast bar: what DragonUI lets one
-- choose about them.

local ForeverUI = ForeverUI or {}
_G.ForeverUI = ForeverUI

local R, B, X, D = ForeverUI.More, ForeverUI.Bars, ForeverUI.Extras, ForeverUI.PanelTexts
local Get = R.Get

-- ------------------------------------------------------------------- Texts on the buttons

local function font(fs, size, standard)
	if not fs then return end
	local file, now, flags = fs:GetFont()
	if not file then return end
	fs.foreverFont = fs.foreverFont or now
	if size == standard then size = fs.foreverFont end
	if math.abs((now or 0) - size) > 0.1 then fs:SetFont(file, size, flags) end
end

local function keyColor(fs)
	if fs.foreverColor then return end
	fs.foreverColor = fs.SetVertexColor
	-- the client paints it gray, or red out of range, again and again
	fs.SetVertexColor = function(self, r, g, b)
		if math.abs(r - 0.6) < 0.01 and math.abs(g - 0.6) < 0.01 then
			local c = Get("keyColor")
			r, g, b = c[1], c[2], c[3]
		end
		self.foreverColor(self, r, g, b)
	end
end

local function hideCount(fs, away)
	if fs then fs:SetAlpha(away and 0 or 1) end
end

local ground = { "BonusActionBarTexture0", "BonusActionBarTexture1", "MainMenuBarTexture0", "MainMenuBarTexture1", "MainMenuBarTexture2", "MainMenuBarTexture3" }

local function buttons()
	local keys, names = R.Any("keySize"), R.Any("nameSize", "nameColor")
	B.Each(function(button, i, row)
		local name = button:GetName()
		local key, title, count = _G[name .. "HotKey"], _G[name .. "Name"], _G[name .. "Count"]
		if key then
			if keys or key.foreverFont then font(key, Get("keySize"), 12) end
			if R.Any("keyColor") or key.foreverColor then
				keyColor(key)
				key:SetVertexColor(0.6, 0.6, 0.6)
			end
			if R.Any("keyShadow") or key.foreverShadow then
				local c = Get("keyShadow")
				key.foreverShadow = true
				key:SetShadowColor(c[1], c[2], c[3], 1)
				key:SetShadowOffset(1, -1)
			end
		end
		if title and (names or title.foreverFont) then
			font(title, Get("nameSize"), 10)
			local c = Get("nameColor")
			title:SetTextColor(c[1], c[2], c[3])
		end
		hideCount(count, not Get("counts"))
		local free = B.Free(button)
		if not free and not Get("barGround") then B.Ground(button) end
		if button.foreverGround then
			X.Shown(button.foreverGround, free and Get("freeGround") or not free and not Get("barGround"))
		end
	end)
	for _, name in ipairs(ground) do R.Hide(_G[name], not Get("barGround")) end
	for i = 0, 3 do R.Hide(_G["MainMenuMaxLevelBar" .. i], not Get("barGround")) end
	-- without the ground its buttons are those of the other bars
	ForeverUI.Skin.MainButtons(not Get("barGround"))
	local pages = Get("pageNumbers")
	for _, f in ipairs({ ActionBarUpButton, ActionBarDownButton }) do
		f:SetAlpha(pages and 1 or 0)
		f:EnableMouse(pages and true or false)
	end
	MainMenuBarPageNumber:SetAlpha(pages and 1 or 0)
end

ForeverUI.MainBarGround = buttons
R.Add("actionbars/general", D["Buttons"], buttons, {
	{ "check", "counts", D["Show Count Text"], nil, true },
	{ "check", "pageNumbers", D["Show Page Numbers"], nil, true },
	{ "check", "barGround", D["Main Bar Background"], D["The stone ground and the frames behind the main bar."], true },
	{ "check", "freeGround", D["Slots of the Other Bars"], D["The thin frame of the empty buttons of all other bars."], true },
	{ "slider", "keySize", D["Hotkey Font Size"], nil, 12, 8, 24, 1 },
	{ "color", "keyColor", D["Hotkey Text Color"], nil, { 0.6, 0.6, 0.6 } },
	{ "color", "keyShadow", D["Hotkey Shadow Color"], nil, { 0, 0, 0 } },
	{ "slider", "nameSize", D["Macro Font Size"], nil, 10, 8, 18, 1 },
	{ "color", "nameColor", D["Macro Text Color"], nil, { 1, 1, 1 } },
})

R.Add("actionbars/general", D["Button Tooltips"], nil, {
	{ "choice", "buttonTips", D["Button Tooltips"], nil, "always",
		{ { "always", D["Always"] }, { "peace", D["Out of Combat"] }, { "shift", D["While Shift Is Held"] }, { "never", D["Never"] } } },
})
hooksecurefunc("ActionButton_SetTooltip", function()
	local rule = Get("buttonTips")
	if rule == "never" or rule == "peace" and UnitAffectingCombat("player") or rule == "shift" and not IsShiftKeyDown() then GameTooltip:Hide() end
end)

R.Add("actionbars/general", D["Eagles and Vultures"], function(key)
	if key or R.Any("statuesX", "statuesY") then ForeverUI.Eagles.Apply() end
end, {
	{ "slider", "statuesX", D["Offset Outward"], D["Moves both statues away from the bar, or into it."], 0, -200, 200, 1 },
	{ "slider", "statuesY", D["Offset Upward"], nil, 0, -100, 200, 1 },
})

-- (the texts on the cooldowns ask for these themselves)
R.Add("actionbars/general", D["Cooldown Text"], nil, {
	{ "slider", "cooldownFrom", D["Min Duration"], D["Shorter cooldowns, in seconds, show no text."], 2, 2, 10, 1 },
	{ "slider", "cooldownSize", D["Font Size"], nil, 14, 8, 24, 1 },
	{ "color", "cooldownColor", D["Text Color"], D["Of cooldowns with more than ten seconds left."], { 1, 1, 1 } },
})

-- how both bars over the main bar are split up
local function columns(count)
	return function()
		for _, row in ipairs(B.rows) do
			if string.find(row[1], "^MultiBarBottom") then
				B.SetLook(row, "columns", count)
				B.SetLook(row, "count", 12)
			end
		end
	end
end
R.Add("actionbars/layout", D["Quick Presets"], nil, {
	{ "button", columns(12), D["Both 1x12"] }, { "button", columns(6), D["Both 2x6"] },
	{ "button", columns(4), D["Both 3x4"] }, { "button", columns(3), D["Both 4x3"] },
})

-- ------------------------------------------------------------------- The menu and the bags fade like bars

local function proxy(name, list, panel)
	local f = CreateFrame("Frame", name, panel)
	local shown = {}
	for _, n in ipairs(list) do
		if _G[n] then shown[_len(shown) + 1] = _G[n] end
	end
	f:SetPoint("TOPLEFT", shown[1], "TOPLEFT", 0, 0)
	f:SetPoint("BOTTOMRIGHT", shown[_len(shown)], "BOTTOMRIGHT", 0, 0)
	f.SetAlpha = function(self, a)
		for _, b in ipairs(shown) do b:SetAlpha(a) end
		if panel.art then panel.art:SetAlpha(a) end
	end
	return f
end
proxy("ForeverUIMenuFade", { "CharacterMicroButton", "ForeverUIProfessionsMicroButton", "SpellbookMicroButton", "TalentMicroButton",
	"ForeverUIHonorMicroButton", "QuestLogMicroButton", "SocialsMicroButton", "ForeverUIGroupFinderMicroButton", "WorldMapMicroButton",
	"MainMenuMicroButton", "MainMenuBarPerformanceBarFrame", "HelpMicroButton", "KeyRingButton" }, ForeverUI.MicroMenu.panel)
proxy("ForeverUIBagFade", { "CharacterBag3Slot", "CharacterBag2Slot", "CharacterBag1Slot", "CharacterBag0Slot", "MainMenuBarBackpackButton" }, ForeverUI.MicroMenu.bags)
table.insert(ForeverUI.Fading.bars, { "ForeverUIMenuFade", "menu", D["Micro Menu"] })
table.insert(ForeverUI.Fading.bars, { "ForeverUIBagFade", "bags", D["Bags"] })

-- ------------------------------------------------------------------- The menu

local M = ForeverUI.MicroMenu
do
	local list = {
		{ "check", "menuInvert", D["Invert Button Order"], nil, false },
		{ "slider", "menuStep", D["Icon Spacing"], nil, 28, 20, 28, 1 },
	}
	for _, b in ipairs(M.buttons) do
		list[_len(list) + 1] = { "check", "menu" .. b[1], b[2], nil, true }
	end
	R.Add("micromenu", D["Micro Menu Buttons"], function(key)
		if key or R.Any("menuInvert", "menuStep") or M.Reduced() then M.Place() end
	end, list)
end

-- ------------------------------------------------------------------- Experience and reputation

-- The rested part is measured on the bar's width. Without a rest state, as at the highest level, the
-- client's function stops with an error: what comes after it here must not stop with it.
function X.Rested()
	local old = _G["event"]
	_G["event"] = "PLAYER_XP_UPDATE"
	if _G["ExhaustionTick_Update"] then pcall(_G["ExhaustionTick_Update"]) end
	_G["event"] = old
end

-- Hidden, the client is told that no reputation is watched: it then arranges the rest by itself
do
	local update = _G["ReputationWatchBar_Update"]
	if update then
		_G["ReputationWatchBar_Update"] = function(level)
			if not Get("hideRep") then return update(level) end
			local watched = _G["GetWatchedFactionInfo"]
			_G["GetWatchedFactionInfo"] = function() end
			local fine, why = pcall(update, level)
			_G["GetWatchedFactionInfo"] = watched
			if not fine then error(why, 0) end
		end
	end
end

local function progress()
	if ReputationWatchBar_Update then ReputationWatchBar_Update() end
	X.Rested()
	local hide = Get("hideXP")
	MainMenuExpBar:SetAlpha(hide and 0 or 1)
	MainMenuExpBar:EnableMouse(not hide and true or false)
	if _G["ExhaustionTick"] then
		_G["ExhaustionTick"]:SetAlpha(Get("restTick") and not hide and 1 or 0)
	end
	R.Hide(_G["ExhaustionLevelFillBar"], not Get("restBar"))
	if _G["ForeverUI_XPText"] then _G["ForeverUI_XPText"]() end
	if Get("barText") then _G["ReputationWatchStatusBarText"]:Show() elseif not MouseIsOver(ReputationWatchBar) then _G["ReputationWatchStatusBarText"]:Hide() end
end
R.Add("additionalbars", D["Experience Bar"], progress, {
	{ "check", "barText", D["Always Show Text"], D["Always display XP/Rep text instead of only on hover."], false },
	{ "check", "barPercent", D["Show XP Percentage"], nil, true },
	{ "check", "restBar", D["Show Rested XP Background"], nil, true },
	{ "check", "restTick", D["Show Exhaustion Tick"], nil, true },
	{ "check", "hideXP", D["Hide Experience Bar"], nil, false },
	{ "slider", "expWidth", D["Width"], nil, 100, 25, 100, 5, "%" },
	{ "slider", "expHeight", D["Height"], nil, 10, 6, 24, 1 },
})
R.Add("additionalbars", D["Reputation Bar"], progress, {
	{ "check", "hideRep", D["Hide Reputation Bar"], nil, false },
	{ "slider", "repWidth", D["Width"], nil, 100, 25, 100, 5, "%" },
	{ "slider", "repHeight", D["Height"], nil, 10, 6, 24, 1 },
})
hooksecurefunc("HideWatchedReputationBarText", function()
	if Get("barText") then _G["ReputationWatchStatusBarText"]:Show() end
end)

-- ------------------------------------------------------------------- The player's cast bar

local G = ForeverUI.Casting
local bar = CastingBarFrame
local EVENTS = { "SPELLCAST_START", "SPELLCAST_STOP", "SPELLCAST_FAILED", "SPELLCAST_INTERRUPTED", "SPELLCAST_DELAYED", "SPELLCAST_CHANNEL_START",
	"SPELLCAST_CHANNEL_UPDATE", "SPELLCAST_CHANNEL_STOP" }
local st = _G["ShaguTweaks"]
local function improved() return st and (_G["ShaguTweaks_config"] or {})[st.T["Improved Castbar"]] == 1 end

local icon = CreateFrame("Frame", nil, bar)
G.icon = icon
icon.edge = _M.CreateTexture(icon, nil, "BACKGROUND")
_M.SetTexture(icon.edge, "Interface\\Buttons\\WHITE8X8")
icon.edge:SetVertexColor(0.35, 0.24, 0.12)
icon.edge:SetPoint("TOPLEFT", icon, "TOPLEFT", -1, 1)
icon.edge:SetPoint("BOTTOMRIGHT", icon, "BOTTOMRIGHT", 1, -1)
icon.art = _M.CreateTexture(icon, nil, "ARTWORK")
icon.art:SetAllPoints(icon)
icon.art:SetTexCoord(0.08, 0.92, 0.08, 0.92)
icon:Hide()
-- over the border of the bar
local over = CreateFrame("Frame", nil, bar)
over:SetAllPoints(bar)
over:SetFrameLevel(bar:GetFrameLevel() + 3)
local clock = _M.CreateFontString(over, nil, "OVERLAY", "GameFontHighlightSmall")
G.clock = clock

-- icon of a spell of the player's book, by its name
local icons
local function find(name)
	if not icons then
		icons = {}
		for i = 1, 1000 do
			local spell = GetSpellName(i, BOOKTYPE_SPELL)
			if not spell then break end
			icons[spell] = GetSpellTexture(i, BOOKTYPE_SPELL)
		end
	end
	return name and icons[name]
end
local forget = CreateFrame("Frame")
_M.RegisterEvent(forget, "SPELLS_CHANGED")
_M.SetScript(forget, "OnEvent", function() icons = nil end)

local function castbar()
	local w, h = Get("castWidth"), Get("castHeight")
	local changed = w ~= 195 or h ~= 13
	if changed or bar.foreverSized then
		bar.foreverSized = true
		bar:SetWidth(w)
		bar:SetHeight(h)
		for _, t in ipairs({ CastingBarBorder, CastingBarFlash }) do
			t:SetWidth(256 * w / 195)
			t:SetHeight(64 * h / 13)
			t:ClearAllPoints()
			t:SetPoint("TOP", bar, "TOP", 0, 28 * h / 13)
		end
		CastingBarSpark:SetHeight(32 * h / 13)
	end
	local detailed = not improved() and Get("castText") == "detailed"
	CastingBarText:ClearAllPoints()
	CastingBarText:SetWidth(detailed and w - 74 or w - 10)
	CastingBarText:SetJustifyH(detailed and "LEFT" or "CENTER")
	if detailed then CastingBarText:SetPoint("LEFT", bar, "LEFT", 6, 0.5) else CastingBarText:SetPoint("CENTER", bar, "CENTER", 0, 0.5) end
	clock:ClearAllPoints()
	clock:SetPoint("RIGHT", bar, "RIGHT", -6, 0.5)
	CastingBarText:SetAlpha(Get("castText") == "none" and 0 or 1)
	X.Shown(clock, detailed)
	local size = Get("castIconSize")
	icon:SetWidth(size)
	icon:SetHeight(size)
	icon:ClearAllPoints()
	icon:SetPoint("RIGHT", bar, "LEFT", -8, 0)
	if not Get("castIcon") then icon:Hide() end
	local c = Get("lateColor")
	G.late:SetVertexColor(c[1], c[2], c[3], Get("lateAlpha") / 100)
	if Get("castHide") then
		for _, e in ipairs(EVENTS) do _M.UnregisterEvent(bar, e) end
		bar.foreverGone = true
		bar:Hide()
	elseif bar.foreverGone then
		bar.foreverGone = nil
		for _, e in ipairs(EVENTS) do _M.RegisterEvent(bar, e) end
	end
end

local function detailed() return not improved() and Get("castText") == "detailed" end
R.Add("castbars/player", D["Player"], castbar, {
	{ "slider", "castWidth", D["Width"], nil, 195, 100, 400, 5 },
	{ "slider", "castHeight", D["Height"], nil, 13, 8, 30, 1 },
	{ "choice", "castText", D["Text Mode"], nil, "simple", { { "simple", D["Name in the Middle"] }, { "detailed", D["Name and Time"] }, { "none", D["None"] } },
		usable = function() return not improved() end },
	{ "slider", "castDigits", D["Time Precision"], D["Decimal places for remaining time."], 1, 0, 3, 1, usable = detailed },
	{ "slider", "castMaxDigits", D["Max Time Precision"], D["Decimal places for total time."], 1, 0, 3, 1, usable = detailed },
	{ "slider", "castHold", D["Hold Time (Success)"], D["How long the bar stays after a successful cast."], 0, 0, 2, 0.1, "s" },
	{ "slider", "castFail", D["Hold Time (Interrupt)"], D["How long the bar stays after being interrupted."], 1, 0, 2, 0.1, "s" },
	{ "check", "castIcon", D["Show Icon"], nil, false, usable = function() return not improved() end },
	{ "slider", "castIconSize", D["Icon Size"], nil, 24, 10, 64, 1, usable = function() return not improved() and Get("castIcon") end },
	{ "check", "castTotal", D["Show Total Time"], nil, true, usable = detailed },
	{ "check", "castShake", D["Shake on Interrupt"], D["Shake the cast bar briefly when it gets interrupted."], false },
	{ "check", "castHide", D["Hide Cast Bar"], nil, false },
})
R.Add("castbars/player", D["Latency Indicator"], castbar, {
	{ "color", "lateColor", D["Latency Color"], nil, { 1, 0.1, 0.05 } },
	{ "slider", "lateAlpha", D["Latency Alpha"], nil, 45, 10, 100, 5, "%" },
}, function() return X.DB().castLate and not X.DB().noCastArt end)

local function shake()
	local point, relative, side, x, y = _M.GetPoint(bar)
	if not point or bar.foreverShaking then return end
	bar.foreverShaking = true
	ForeverUI.Motion.Tween(bar, "shake", 0, 1, 0.35, function(_, v)
		bar:SetPoint(point, relative, side, x + math.sin(v * 25) * 5 * (1 - v), y)
	end, function()
		bar.foreverShaking = nil
		bar:SetPoint(point, relative, side, x, y)
	end, function(t) return t end)
end

hooksecurefunc("CastingBarFrame_OnEvent", function()
	local event, name = _G["event"], _G["arg1"]
	if event == "SPELLCAST_START" or event == "SPELLCAST_CHANNEL_START" then
		if event == "SPELLCAST_CHANNEL_START" then name = _G["arg2"] end
		local art = Get("castIcon") and not improved() and find(name)
		if art then _M.SetTexture(icon.art, art) end
		X.Shown(icon, art)
	elseif event == "SPELLCAST_STOP" or event == "SPELLCAST_CHANNEL_STOP" then
		clock:SetText("")
		if Get("castHold") > 0 then bar.holdTime = GetTime() + Get("castHold") end
	elseif event == "SPELLCAST_FAILED" or event == "SPELLCAST_INTERRUPTED" then
		clock:SetText("")
		if bar:IsShown() and not bar.casting and not bar.channeling then
			if R.Any("castFail") then bar.holdTime = GetTime() + Get("castFail") end
			if Get("castShake") then shake() end
		end
	end
end)
hooksecurefunc("CastingBarFrame_OnUpdate", function()
	if not (bar.casting or bar.channeling) then return end
	local low, high = bar:GetMinMaxValues()
	local w, value, length = _M.GetWidth(bar), bar:GetValue(), high - low
	if length <= 0 then return end
	if bar.foreverSized then CastingBarSpark:SetPoint("CENTER", bar, "LEFT", (value - low) / length * w, 2) end
	if clock:IsShown() then
		local left = bar.casting and high - value or value - low
		local text = string.format("%." .. Get("castDigits") .. "f", math.max(0, left))
		if Get("castTotal") then text = text .. " / " .. string.format("%." .. Get("castMaxDigits") .. "f", length) end
		clock:SetText(text)
	end
end)

-- ------------------------------------------------------------------- The bar of the global cooldown

local gcd = G.gcd
local track = CreateFrame("Frame", nil, UIParent)
track:SetAllPoints(gcd)
track.art = _M.CreateTexture(track, nil, "BACKGROUND")
_M.SetTexture(track.art, "Interface\\Buttons\\WHITE8X8")
track.art:SetVertexColor(0, 0, 0, 0.5)
track.art:SetAllPoints(track)
R.Add("castbars/player", D["Global Cooldown"], function()
	gcd:SetWidth(Get("gcdWidth"))
	gcd:SetHeight(Get("gcdHeight"))
	local c = Get("gcdColor")
	gcd:SetStatusBarColor(c[1], c[2], c[3])
	gcd.spark:SetHeight(Get("gcdHeight") + 13)
	X.Shown(gcd.back, Get("gcdBack"))
	X.Shown(gcd.spark, Get("gcdSpark"))
	X.Shown(track, X.DB().gcd and Get("gcdTrack"))
end, {
	{ "slider", "gcdWidth", D["GCD Width"], nil, 195, 40, 400, 5 },
	{ "slider", "gcdHeight", D["GCD Height"], nil, 5, 1, 12, 1 },
	{ "color", "gcdColor", D["GCD Color"], nil, { 1, 1, 1 } },
	{ "check", "gcdTrack", D["Always Show GCD Track"], nil, false },
	{ "check", "gcdBack", D["GCD Background"], nil, true },
	{ "check", "gcdSpark", D["Show GCD Spark"], nil, true },
}, function() return X.DB().gcd and true or false end)
end)
