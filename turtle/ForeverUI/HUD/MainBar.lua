ForeverUI_File(function() setfenv(1, ForeverUI_Env)
-- The main bar on its own: twelve buttons, with the menu and the bags as two panels of their own,
-- each to be moved and resized (WoW Forever's way when its bars are arranged). Off, it is the one
-- long bar. Both show at once, without a reload.
-- ForeverUIDB.more: apart, below, noMenuPanel, noBagPanel; places as those of the bars.

local ForeverUI = ForeverUI or {}
_G.ForeverUI = ForeverUI

local R, B, D, N = ForeverUI.More, ForeverUI.Bars, ForeverUI.PanelTexts, ForeverUI.MoverTexts
local M = ForeverUI.MicroMenu
local C = ShaguTweaks_config
local ART = MainMenuBarArtFrame

local P = {}
ForeverUI.MainBar = P
local Apart = B.Apart

-- ------------------------------------------------------------------- The two panels

-- the four rows of the bar's file, each 256 of its 1024 pixels
local ROWS = { { 0.83203125, 1 }, { 0.58203125, 0.75 }, { 0.33203125, 0.5 }, { 0.08203125, 0.25 } }
local panels = {
	{ frame = M.panel, id = "ForeverUIMenuPanel", from = 512, to = 806, label = N.menuBar, option = "menuPanel", home = { -4, 4 } },
	{ frame = M.bags, id = "ForeverUIBagPanel", from = 806, to = 1024, label = N.bagBar, option = "bagPanel", home = { -4, 4 } },
}

C.ActionBarPositions = C.ActionBarPositions or {}
C.ElementScale = C.ElementScale or {}
local places, sizes = C.ActionBarPositions, C.ElementScale

-- Everything in a panel goes to the panel's layer, each part as far above it as before. The client
-- does not take the parts along reliably when their panel changes hands: back in the long bar they
-- lay behind its ground.
local function offsets(frame, base, list)
	for _, child in ipairs({ frame:GetChildren() }) do
		if child.SetFrameLevel then
			if child.foreverAbove == nil then child.foreverAbove = child:GetFrameLevel() - base end
			list[_len(list) + 1] = child
			offsets(child, base, list)
		end
	end
	return list
end
local function layer(f, strata, level)
	local list = offsets(f, f:GetFrameLevel(), {})
	f:SetFrameStrata(strata)
	f:SetFrameLevel(level)
	-- parents come before their children: what one takes along is put right after it
	for _, child in ipairs(list) do
		if child ~= MainMenuBarPerformanceBarFrame then
			child:SetFrameStrata(strata)
			child:SetFrameLevel(math.max(0, level + child.foreverAbove))
		end
	end
end
-- behind the ground of the bar, whoever put them there
local function buried(p)
	if Apart() then return false end
	local b = p.frame == M.bags and MainMenuBarBackpackButton or CharacterMicroButton
	return b:GetFrameStrata() ~= ART:GetFrameStrata() or b:GetFrameLevel() <= ART:GetFrameLevel()
end

-- how high a panel lies at its own place: the bags on the menu, and in its place when it is not there
local function high(p)
	local menu = panels[1]
	if p == menu or places[menu.id] or R.Get(menu.option) == false then return p.home[2] end
	return (menu.home[2] + 43) * (sizes[menu.id] or 1) / (sizes[p.id] or 1)
end

local place
function place(p)
	local f, id = p.frame, p.id
	-- (the bags follow the menu)
	if p == panels[1] and Apart() and not places[panels[2].id] then place(panels[2]) end
	f:ClearAllPoints()
	if not Apart() then
		f:SetParent(ART)
		f:SetScale(1)
		layer(f, ART:GetFrameStrata(), ART:GetFrameLevel() + 1)
		f:SetPoint("BOTTOMLEFT", ART, "BOTTOMLEFT", p.from, 0)
		f.art:Hide()
		f:EnableMouse(false)
		f:Show()
		return
	end
	f:SetParent(UIParent)
	layer(f, "LOW", 2)
	f:SetScale((sizes[id] or 1) * ForeverUI.Scale.Bars())
	if places[id] then
		f:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", places[id][1], places[id][2])
	else
		f:SetPoint("BOTTOMRIGHT", UIParent, "BOTTOMRIGHT", p.home[1], high(p))
	end
	f.art:Show()
	-- a click between two buttons is not one into the world
	f:EnableMouse(true)
	if R.Get(p.option) == false then f:Hide() else f:Show() end
end

local grounds = {}
function P.Art()
	for _, t in ipairs(grounds) do _M.SetTexture(t, ForeverUI.Skin.Art("bar-cut")) end
end
for _, p in ipairs(panels) do local p = p; local p = p
	local f = p.frame
	-- the ground of its part of the bar
	f.art = CreateFrame("Frame", nil, f)
	f.art:SetAllPoints(f)
	f.art:SetFrameLevel(f:GetFrameLevel())
	for i = 1, 4 do
		local a, b = math.max(p.from, (i - 1) * 256), math.min(p.to, i * 256)
		if a < b then
			local t = _M.CreateTexture(f.art, nil, "BACKGROUND")
			_M.SetTexture(t, ForeverUI.Skin.Art("bar-cut"))
			grounds[_len(grounds) + 1] = t
			t:SetTexCoord(a / 256 - i + 1, b / 256 - i + 1, ROWS[i][1], ROWS[i][2])
			t:SetWidth(b - a)
			t:SetHeight(43)
			t:SetPoint("BOTTOMLEFT", f.art, "BOTTOMLEFT", a - p.from, 0)
		end
	end
	ForeverUI_Movable(p.id, { label = p.label, frame = f, usable = Apart,
		shown = function() return f:IsVisible() end,
		moved = function() return places[p.id] ~= nil end,
		move = function(left, top)
			places[p.id] = { left, top }
			place(p)
		end,
		reset = function()
			places[p.id] = nil
			place(p)
		end,
		scale = { get = function() return sizes[p.id] or 1 end, set = function(v)
			local at = places[p.id]
			if at then at[1], at[2] = at[1] * (sizes[p.id] or 1) / v, at[2] * (sizes[p.id] or 1) / v end
			sizes[p.id] = v ~= 1 and v or nil
			place(p)
		end } })
end

for _, name in ipairs({ "MainMenuBarBackpackButton", "CharacterBag0Slot", "CharacterBag1Slot", "CharacterBag2Slot", "CharacterBag3Slot" }) do
	_G[name]:SetParent(M.bags)
end
MainMenuBarBackpackButton:ClearAllPoints()
MainMenuBarBackpackButton:SetPoint("BOTTOMRIGHT", M.bags, "BOTTOMRIGHT", -6, 2)
-- how they lie before either panel has been anywhere else
for _, p in ipairs(panels) do offsets(p.frame, p.frame:GetFrameLevel(), {}) end

-- ------------------------------------------------------------------- The bar

local BUTTONS = 12 * B.size + 11 * B.gap
local WIDE = { "MainMenuBar", "MainMenuExpBar", "MainMenuBarMaxLevelBar", "ReputationWatchBar", "ReputationWatchStatusBar" }
local PIECES = { "MainMenuBarTexture", "MainMenuMaxLevelBar" }
local was

-- Where the client has what rest() placed: it only counts the height of these anew, so those of the
-- half bar stayed on once the long bar was back
local function home()
	for _, h in ipairs({ { MultiBarBottomLeft, "BOTTOMLEFT", ActionButton1, "TOPLEFT", 0, 17 }, { MultiBarBottomRight, "LEFT", MultiBarBottomLeft, "RIGHT", 10, 0 },
		{ ShapeshiftBarFrame, "BOTTOMLEFT", MainMenuBar, "TOPLEFT", 30, 0 }, { PetActionBarFrame, "TOPLEFT", MainMenuBar, "BOTTOMLEFT", 40, 112 },
		{ MainMenuExpBar, "TOP", MainMenuBar, "TOP", 0, 0 }, { ReputationWatchBar, "BOTTOM", MainMenuBar, "TOP", 0, -3 },
		{ CastingBarFrame, "BOTTOM", UIParent, "BOTTOM", 0, 55 } }) do
		h[1]:ClearAllPoints()
		h[1]:SetPoint(h[2], h[3], h[4], h[5], h[6])
	end
end

local function shape()
	local on = Apart()
	if was == on then return end
	if was and not on then home() end
	was = on
	for _, name in ipairs(WIDE) do
		-- the two bars are as wide as the twelve buttons
		local bar = name ~= "MainMenuBar" and name ~= "MainMenuBarMaxLevelBar"
		_G[name]:SetWidth(on and (bar and BUTTONS or 512) or 1024)
		_G[name].foreverWide = nil
	end
	for _, piece in ipairs(PIECES) do
		for i = 0, 3 do
			local t = _G[piece .. i]
			if t then
				t:ClearAllPoints()
				if piece == "MainMenuBarTexture" then
					t:SetPoint("BOTTOMLEFT", ART, "BOTTOMLEFT", 256 * i, 0)
				else
					t:SetPoint("BOTTOMLEFT", MainMenuBarMaxLevelBar, "BOTTOMLEFT", 256 * i, 0)
				end
				if on and i > 1 then t:Hide() else t:Show() end
			end
		end
	end
	for i = 2, 3 do
		if on then _G["MainMenuXPBarTexture" .. i]:Hide() else _G["MainMenuXPBarTexture" .. i]:Show() end
	end
	-- the same bar with and without its corners
	for _, name in ipairs({ "MainMenuBarTexture0", "MainMenuBarTexture1", "MainMenuBarTexture2", "MainMenuBarTexture3", "BonusActionBarTexture0", "BonusActionBarTexture1" }) do
		local t = _G[name]
		if t and t.foreverPath then _M.SetTexture(t, t.foreverPath) end
	end
	-- where the statues stand
	for name, x in pairs({ MainMenuBarLeftEndCap = -1, MainMenuBarRightEndCap = 1 }) do
		_G[name]:ClearAllPoints()
		_G[name]:SetPoint("BOTTOM", ART, "BOTTOM", x * (on and 288 or 544), 0)
	end
	B.Apply()
end

local function free(name)
	local f = _G[name]
	return f:IsShown() and not ForeverUI_IsMoved(name)
end

-- What rests on the half bar: the client counts with the long one
local function rest()
	if not Apart() then return end
	for i = 2, 3 do
		for _, piece in ipairs({ "ReputationWatchBarTexture", "ReputationXPBarTexture" }) do _G[piece .. i]:Hide() end
	end
	local exp, rep = free("MainMenuExpBar") and MainMenuExpBar, free("ReputationWatchBar") and ReputationWatchBar
	if R.Get("hideXP") then exp = nil end
	local top, over = MainMenuBar, R.Get("barGround") == false and -8 or -3
	if R.Get("below") then
		-- reputation, then experience, under the buttons
		local under = MainMenuBar
		for _, f in ipairs({ rep or false, exp or false }) do
			if f then
				f:ClearAllPoints()
				-- (the buttons are one pixel right of the middle of their bar)
				f:SetPoint("TOP", under, "BOTTOM", under == MainMenuBar and 1 or 0, under == MainMenuBar and -2 or -6)
				under = f
			end
		end
	elseif rep then
		rep:ClearAllPoints()
		if exp then rep:SetPoint("BOTTOM", exp, "TOP", 0, 3) else rep:SetPoint("TOP", MainMenuBar, "TOP", 1, 0) end
		top, over = rep, 3
	elseif exp then
		top, over = exp, 3
	end
	local shown = function(f) return f:IsShown() end
	MultiBarBottomLeft:ClearAllPoints()
	MultiBarBottomLeft:SetPoint("BOTTOM", top, "TOP", -4.5, over)
	MultiBarBottomRight:ClearAllPoints()
	local first = shown(MultiBarBottomLeft) and not ForeverUI_IsMoved("MultiBarBottomLeft") and MultiBarBottomLeft
	if first then MultiBarBottomRight:SetPoint("BOTTOM", first, "TOP", 0, 5) else MultiBarBottomRight:SetPoint("BOTTOM", top, "TOP", -4.5, over) end
	local second = shown(MultiBarBottomRight) and not ForeverUI_IsMoved("MultiBarBottomRight") and MultiBarBottomRight or first
	ShapeshiftBarFrame:ClearAllPoints()
	ShapeshiftBarFrame:SetPoint("BOTTOMLEFT", second or top, "TOPLEFT", 8, second and 4 or over + 3)
	local third = shown(ShapeshiftBarFrame) and not ForeverUI_IsMoved("ShapeshiftBarFrame") and ShapeshiftBarFrame or second
	PetActionBarFrame:ClearAllPoints()
	-- (its first button is 36 from its left end)
	PetActionBarFrame:SetPoint("BOTTOMLEFT", third or top, "TOPLEFT", third == ShapeshiftBarFrame and -37.5 or -29.5, third and 4 or over + 3)
	local lift = 0
	for _, name in ipairs({ "ShapeshiftBarFrame", "PetActionBarFrame" }) do
		if free(name) then lift = lift + B.size + 10 end
	end
	CastingBarFrame:SetPoint("BOTTOM", second or top, "TOP", 0, 14 + lift)
end

-- as high as what is under it, when that is there
local function stand()
	local y = 0
	if Apart() and R.Get("below") then
		y = 3
		for _, name in ipairs({ "MainMenuExpBar", "ReputationWatchBar" }) do
			if free(name) and not (name == "MainMenuExpBar" and R.Get("hideXP")) then y = y + _M.GetHeight(_G[name]) + 5.5 end
		end
	end
	if P.y ~= y then
		P.y = y
		MainMenuBar:ClearAllPoints()
		MainMenuBar:SetPoint("BOTTOM", UIParent, "BOTTOM", 0, y / (sizes.MainMenuBar or 1))
	end
end

local function arrange()
	stand()
	rest()
	ForeverUI.Eagles.Level()
end
hooksecurefunc("UIParent_ManageFramePositions", arrange)
hooksecurefunc("ReputationWatchBar_Update", arrange)

function P.Apply()
	shape()
	for _, p in ipairs(panels) do place(p) end
	M.Place()
	if ReputationWatchBar_Update then ReputationWatchBar_Update() end
	UIParent_ManageFramePositions()
	ForeverUI.Extras.Rested()
	ForeverUI.Eagles.Apply()
	if updateContainerFrameAnchors then updateContainerFrameAnchors() end
end

-- how much of the lower right corner the panels at their own place take
function P.Corner()
	local top = 0
	if not Apart() then return top end
	for _, p in ipairs(panels) do
		if not places[p.id] and p.frame:IsShown() then top = math.max(top, (high(p) + 43) * (sizes[p.id] or 1) * ForeverUI.Scale.Bars()) end
	end
	return top
end

-- Every bar with buttons as large as the main bar's. Those that hang on it grow with it already.
-- only: change nothing, say whether there is something to change
local FOLLOW = { "MultiBarBottomLeft", "MultiBarBottomRight", "MultiBarLeft", "MultiBarRight", "ShapeshiftBarFrame", "PetActionBarFrame",
	"ShaguTweaksExtraActionBar6", "ShaguTweaksExtraActionBar7" }
local function same(only)
	local size, other = sizes.MainMenuBar or 1, false
	for _, id in ipairs(FOLLOW) do
		local element = ForeverUI_Movables.byID[id]
		if element and element.scale then
			local parent = element.frame:GetParent()
			local want = (parent == MainMenuBar or parent == ART) and 1 or size
			if math.abs(element.scale.get() - want) > 0.004 then
				other = true
				if only ~= true then element.scale.set(want) end
			end
		end
	end
	return other
end
-- With "sameSize" they stay so: every change of a size ends in ForeverUI_Settle
local busy, stale
local function keep()
	if busy or not R.Get("sameSize") or not same(true) then return end
	busy = true
	same()
	ForeverUI_Settle()
	busy, stale = nil, true
end
hooksecurefunc("ForeverUI_Settle", keep)
-- whether a bar's size is the main bar's business
function P.Follows(id)
	if not R.Get("sameSize") then return false end
	for _, one in ipairs(FOLLOW) do
		if one == id then return true end
	end
	return false
end

-- ------------------------------------------------------------------- Three ready ones

local RESTS = { "MainMenuBar", "MultiBarBottomLeft", "MultiBarBottomRight", "ShapeshiftBarFrame", "PetActionBarFrame", "MainMenuExpBar",
	"ReputationWatchBar", "ForeverUIMenuPanel", "ForeverUIBagPanel" }
-- "long", "centered", or "short": the long one without the menu and the bags, all else as it is
local function short()
	R.Set("apart", true)
	R.Set("below", false)
	R.Set("barGround", true)
	R.Set("menuPanel", true)
	R.Set("bagPanel", true)
	if ForeverUI.Eagles.Style() == "hidden" then ForeverUI.Eagles.SetStyle("faction") end
	P.y = nil
	P.Apply()
	ForeverUI.MainBarGround("barGround")
	ForeverUI_Settle()
	if ForeverUI.Options and ForeverUI.Options.Refresh then ForeverUI.Options.Refresh() end
end
local function preset(kind)
	if kind == "short" then return short end
	local centered = kind == "centered"
	return function()
		for _, id in ipairs(RESTS) do
			if ForeverUI_IsMoved(id) then ForeverUI_Movables.byID[id].reset() end
		end
		for _, id in ipairs({ "eagleleft", "eagleright" }) do
			if ForeverUI_IsMoved(id) then ForeverUI_Movables.byID[id].reset() end
		end
		-- as wide and high as they come
		for _, key in ipairs({ "repWidth", "repHeight", "expWidth", "expHeight" }) do R.Set(key, R.defaults[key]) end
		R.Set("apart", centered)
		R.Set("below", centered)
		R.Set("barGround", not centered)
		R.Set("menuPanel", true)
		R.Set("bagPanel", true)
		ForeverUI.Eagles.SetStyle(centered and "hidden" or "faction")
		P.y = nil
		P.Apply()
		ForeverUI.MainBarGround("barGround")
		ForeverUI_Settle()
		-- the checks under the two buttons
		if ForeverUI.Options and ForeverUI.Options.Refresh then ForeverUI.Options.Refresh() end
	end
end

P.Preset = preset

-- whether a ready one would change anything: its button is grey when it is what one has
function P.Kind()
	return not R.Get("apart") and "long" or R.Get("barGround") == false and "centered" or "short"
end
local function differs(kind)
	local centered = kind == "centered"
	return function()
		if kind == "short" then return P.Kind() ~= "short" or R.Get("below") or ForeverUI.Eagles.Style() == "hidden" end
		if R.Get("apart") ~= centered or R.Get("below") ~= centered or R.Get("barGround") == centered then return true end
		if (ForeverUI.Eagles.Style() == "hidden") ~= centered then return true end
		for _, id in ipairs(RESTS) do
			if ForeverUI_IsMoved(id) then return true end
		end
		return false
	end
end

R.Add("actionbars/layout", D["Main Bar"], function()
	P.Apply()
	keep()
end, {
	{ "button", preset("centered"), D["Centered, as in WoW Forever"], D["Twelve buttons in the middle without stone ground or statues, experience and reputation under them, the menu and the bags in the corner."], usable = differs("centered") },
	{ "button", preset("long"), D["One Long Bar"], D["Buttons, menu and bags in one bar on its stone ground, with the statues at its ends. Every bar goes back to its place."], usable = differs("long") },
	{ "button", preset("short"), D["Without Menu and Bags"], D["The bar stays as it is, with its stone ground and the statues, but only as long as its buttons. The menu and the bags are panels of their own: move them with Ctrl+Shift+Alt, show or hide each below."], usable = differs("short") },
	{ "check", "sameSize", D["Keep All Bars the Same Size"], D["The bottom, side, stance, pet and extra bars always have buttons as large as those of the main bar. Their own size sliders are then off."], false },
	{ "check", "apart", D["Menu and Bags on Their Own"], D["The main bar is only its twelve buttons, in the middle. The menu and the bags are panels of their own: hold Ctrl+Shift+Alt to move and resize each of them."], false },
	{ "check", "below", D["Experience Under the Buttons"], D["The experience and reputation bars lie under the buttons of the main bar, not over them."], false },
	{ "check", "menuPanel", D["Show the Menu Panel"], D["Only while the menu and the bags are on their own."], true },
	{ "check", "bagPanel", D["Show the Bag Panel"], D["Only while the menu and the bags are on their own."], true },
})

-- moved, shown or given to another frame, a bar comes to lie over the statues
ForeverUI.Extras.Every(0.4, function()
	for _, p in ipairs(panels) do
		if buried(p) then
			layer(p.frame, ART:GetFrameStrata(), ART:GetFrameLevel() + 1)
			M.Place()
		end
	end
	-- their sliders show the new sizes
	if stale then
		stale = nil
		if ForeverUI.Options and ForeverUI.Options.Refresh then ForeverUI.Options.Refresh() end
	end
	ForeverUI.Eagles.Level()
	-- the client slides the pet bar to a place it counts for the long bar
	if Apart() and _M.GetNumPoints(PetActionBarFrame) > 1 and not ForeverUI_IsMoved("PetActionBarFrame") then rest() end
end)
hooksecurefunc("ForeverUI_Settle", ForeverUI.Eagles.Level)
end)
