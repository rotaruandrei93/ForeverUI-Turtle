ForeverUI_File(function() setfenv(1, ForeverUI_Env)
-- The menu on the main bar as WoW Forever has it: eleven buttons close together on one ground, the
-- connection as a thin line under the last one. Professions, honor and the group finder have none in
-- the 1.12 client.

local ForeverUI = ForeverUI or {}
_G.ForeverUI = ForeverUI

local M = {}
ForeverUI.MicroMenu = M
local face = MicroButtonPortrait

-- The menu's part of the bar and that of the bags. They lie on the bar, or are panels of their own
-- (MainBar.lua).
local function panel(name, from, width)
	local f = CreateFrame("Frame", name, MainMenuBarArtFrame)
	f:SetWidth(width)
	f:SetHeight(43)
	f:SetPoint("BOTTOMLEFT", MainMenuBarArtFrame, "BOTTOMLEFT", from, 0)
	return f
end
M.panel, M.bags = panel("ForeverUIMenuPanel", 512, 294), panel("ForeverUIBagPanel", 806, 218)

local SKIN, L = "Interface\\AddOns\\ForeverUI\\art\\skin\\micro-", ForeverUI.L
-- the art is in the lower half; from the end of the action buttons to the bags
local WIDTH, HEIGHT, LEFT, ROOM, BOTTOM = 27, 52, 6, 284, 3.2

local function create(name, art, text, binding, click, open)
	local b = CreateFrame("Button", "ForeverUI" .. name .. "MicroButton", M.panel)
	b.art = art
	b:SetNormalTexture(ForeverUI.Skin.Art("micro-" .. art .. "-up"))
	b:SetPushedTexture(ForeverUI.Skin.Art("micro-" .. art .. "-down"))
	-- light under the mouse
	local glow = _M.CreateTexture(b, nil, "OVERLAY")
	_M.SetTexture(glow, SKIN .. "hover")
	glow:SetBlendMode("ADD")
	glow:SetAllPoints(b)
	glow:Hide()
	b.glow = glow
	_M.SetScript(b, "OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		GameTooltip:SetText(binding and _G["MicroButtonTooltipText"] and _G["MicroButtonTooltipText"](text, binding) or text, 1, 1, 1)
		GameTooltip:Show()
		glow:Show()
	end)
	_M.SetScript(b, "OnLeave", function()
		GameTooltip:Hide()
		glow:Hide()
	end)
	_M.SetScript(b, "OnHide", function() glow:Hide() end)
	_M.SetScript(b, "OnClick", function()
		click()
		M.States()
	end)
	b.open = open
	return b
end

local function shown(name)
	local f = _G[name]
	return f and f:IsVisible() and true or false
end

local Book = ForeverUI.ProfessionsBook
local professions = Book and create("Professions", "professions", _G["TRADE_SKILLS"] or "Professions", nil,
	function() Book.Toggle() end, function() return Book.IsOpen() end)
local honor = create("Honor", "honor", _G["HONOR"] or "Honor", "TOGGLECHARACTER4", function() ToggleCharacter("HonorFrame") end,
	function() return shown("HonorFrame") or shown("ForeverUIPvPFrame") end)
local finder = _G["LFT_Toggle"] and create("GroupFinder", "groupfinder", _G["LFT_MINIMAP_TOOLTIP_LINE_1"] or "Group Finder", nil,
	function() _G["LFT_Toggle"]() end, function() return shown("LFTFrame") end)
local own = { professions or false, honor, finder or false }

local ORDER = { CharacterMicroButton, professions or false, SpellbookMicroButton, TalentMicroButton, honor, QuestLogMicroButton,
	SocialsMicroButton, finder or false, WorldMapMicroButton, MainMenuMicroButton, HelpMicroButton }

for _, b in ipairs(ORDER) do
	if b and not b.glow then b:SetParent(M.panel) end
end
for _, f in ipairs({ KeyRingButton or false, MainMenuBarPerformanceBarFrame or false }) do
	if f then f:SetParent(M.panel) end
end

-- the client's own light is made for other frames, two pixels lower
for _, b in ipairs(ORDER) do
	local light = b and not b.glow and b:GetHighlightTexture()
	if light then
		_M.SetTexture(light, SKIN .. "hover")
		light:SetBlendMode("ADD")
	end
end

-- the key ring is one more of them, at the end; the client shows a part of its pictures only
if KeyRingButton then
	KeyRingButton:SetNormalTexture(ForeverUI.Skin.Art("micro-keyring-up"))
	KeyRingButton:SetPushedTexture(ForeverUI.Skin.Art("micro-keyring-down"))
	local light = KeyRingButton:GetHighlightTexture()
	if light then
		_M.SetTexture(light, SKIN .. "hover")
		light:SetBlendMode("ADD")
	end
	for _, get in ipairs({ "GetNormalTexture", "GetPushedTexture", "GetHighlightTexture" }) do
		local t = KeyRingButton[get](KeyRingButton)
		if t then t:SetTexCoord(0, 1, 0, 1) end
	end
end

-- the metal alone, laid over that of the picture: dark mode colors it (DarkMode.lua)
function M.All()
	local list = {}
	if KeyRingButton then list[1] = KeyRingButton end
	for _, b in ipairs(ORDER) do
		if b then list[_len(list) + 1] = b end
	end
	return list
end
-- another theme (the client's own buttons follow it by themselves, Skin.lua)
function M.Theme()
	local list = { { KeyRingButton, "keyring" } }
	for _, b in ipairs(own) do
		if b then list[_len(list) + 1] = { b, b.art } end
	end
	for _, l in ipairs(list) do
		if l[1] then
			for state, get in pairs({ up = "GetNormalTexture", down = "GetPushedTexture" }) do
				local t = l[1][get](l[1])
				if t then _M.SetTexture(t, ForeverUI.Skin.Art("micro-" .. l[2] .. "-" .. state)) end
			end
		end
	end
	M.Look()
end
function M.Rim(b)
	if b.foreverRim then return end
	b.foreverRim = _M.CreateTexture(b, nil, "OVERLAY")
	_M.SetTexture(b.foreverRim, SKIN .. "rim")
	b.foreverRim:SetAllPoints(b)
	b.foreverRim:Hide()
end
function M.Rims(on)
	for _, b in ipairs(M.All()) do
		if b then
			if on then M.Rim(b) end
			if b.foreverRim then
				if on then b.foreverRim:Show() else b.foreverRim:Hide() end
			end
		end
	end
end

-- key of the option, name
M.buttons = {}
for i, key in ipairs({ "Character", "Professions", "Spellbook", "Talents", "Honor", "Quests", "Socials", "Finder", "Map", "Main", "Help" }) do
	local names = { _G["CHARACTER_BUTTON"], _G["TRADE_SKILLS"], _G["SPELLBOOK_ABILITIES_BUTTON"], _G["TALENTS_BUTTON"], _G["HONOR"], _G["QUESTLOG_BUTTON"],
		_G["SOCIAL_BUTTON"], _G["LFT_MINIMAP_TOOLTIP_LINE_1"], _G["WORLDMAP_BUTTON"], _G["MAINMENU_BUTTON"], _G["HELP_BUTTON"] }
	if ORDER[i] then
		ORDER[i].foreverKey = "menu" .. key
		M.buttons[_len(M.buttons) + 1] = { key, names[i] or key }
	end
end
local function wanted(b)
	local more = ForeverUI.More
	return not more or more.Get(b.foreverKey) ~= false
end
-- one of them put away
function M.Reduced()
	for _, b in ipairs(ORDER) do
		if b and not wanted(b) then return true end
	end
end

function M.States()
	for _, b in ipairs(own) do
		if b then b:SetButtonState(b.open() and "PUSHED" or "NORMAL", b.open() and 1 or nil) end
	end
end
if ForeverUI.UpdateProfessionsMicro == nil then ForeverUI.UpdateProfessionsMicro = function() M.States() end end

-- the line under the last button, in the color of the delay
local line, meter = MainMenuBarPerformanceBar, MainMenuBarPerformanceBarFrame
local function connection()
	if not meter then return end
	meter:ClearAllPoints()
	meter:SetWidth(WIDTH)
	meter:SetHeight(7)
	meter:SetPoint("BOTTOM", M.last or HelpMicroButton, "BOTTOM", -1, -2.4)
	meter:SetFrameStrata("MEDIUM")
	meter:SetFrameLevel(HelpMicroButton:GetFrameLevel() + 2)
	_M.SetTexture(line, "Interface\\Buttons\\WHITE8X8")
	line:SetWidth(13)
	line:SetHeight(2)
	line:ClearAllPoints()
	line:SetPoint("CENTER", meter, "CENTER", 0, 0)
end

function M.Place()
	local there = {}
	for _, b in ipairs(ORDER) do
		if b and not wanted(b) then
			b.foreverAway = true
			b:Hide()
		elseif b and b.foreverAway then
			b.foreverAway = nil
			-- the client says when there are talents
			if b ~= TalentMicroButton or UnitLevel("player") >= 10 then b:Show() end
		end
		if b and b:IsShown() then there[_len(there) + 1] = b end
	end
	local more = ForeverUI.More
	if more and more.Get("menuInvert") then
		for i = 1, math.floor(_len(there) / 2) do there[i], there[_len(there) + 1 - i] = there[_len(there) + 1 - i], there[i] end
	end
	M.last = there[_len(there)] or HelpMicroButton
	-- always beside the bags; the line of the connection stays under the menu's own last one
	if KeyRingButton and KeyRingButton:IsShown() then there[_len(there) + 1] = KeyRingButton end
	-- a button the client hides (talents before level 10) leaves no hole
	local step = math.min(more and more.Get("menuStep") or 28, (ROOM - WIDTH) / math.max(1, _len(there) - 1))
	local x = LEFT + (ROOM - WIDTH - step * (_len(there) - 1)) / 2
	for i, b in ipairs(there) do
		b:SetWidth(WIDTH)
		b:SetHeight(HEIGHT)
		b:SetHitRectInsets(1, 2, 19, 0)
		b:ClearAllPoints()
		b:SetPoint("BOTTOMLEFT", M.panel, "BOTTOMLEFT", x + step * (i - 1), BOTTOM)
	end
	if face then
		face:SetWidth(16)
		face:SetHeight(22)
		face:ClearAllPoints()
		face:SetPoint("CENTER", CharacterMicroButton, "TOP", -1, -34.2)
	end
	connection()
	M.Look()
end

-- without colors; without the line
function M.Look()
	local db = ForeverUIDB or {}
	for i = 1, _len(ORDER) + 1 do
		local b = ORDER[i] or i > _len(ORDER) and KeyRingButton
		for _, get in ipairs({ "GetNormalTexture", "GetPushedTexture" }) do
			local t = b and b[get] and b[get](b)
			if t and t.SetDesaturated then _M.SetDesaturated(t, db.grayMenu and 1 or nil) end
		end
	end
	if face and face.SetDesaturated then _M.SetDesaturated(face, db.grayMenu and 1 or nil) end
	if line then
		if db.noLatency then line:Hide() else line:Show() end
	end
end
M.Place()

for _, name in ipairs({ "MainMenuBar_UpdateKeyRing", "UpdateTalentButton" }) do
	if _G[name] then hooksecurefunc(name, function() M.Place() end) end
end
hooksecurefunc("UpdateMicroButtons", function()
	M.States()
	if ForeverUIDB and ForeverUIDB.grayMenu then M.Look() end
end)
local watcher = CreateFrame("Frame")
_M.RegisterEvent(watcher, "PLAYER_ENTERING_WORLD")
_M.SetScript(watcher, "OnEvent", function() M.Place() end)
end)
