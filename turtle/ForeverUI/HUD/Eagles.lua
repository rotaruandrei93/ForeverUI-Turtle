ForeverUI_File(function() setfenv(1, ForeverUI_Env)
-- Forever Eagles and Vultures: the statues at both ends of the main bar. One pair for every layout
-- of the bar: they sit where the client's gryphons would (which stay, unseen, to say where),
-- grow with the bar, can be resized, hidden and moved like everything else. A choice shows at once.
-- Kept in ShaguTweaks_config.EndCaps = { style, scale, left = { x, y }, right = { x, y } }.

local ForeverUI = ForeverUI or {}
_G.ForeverUI = ForeverUI

local E = { styles = { "faction", "eagle", "vulture", "hidden" } }
ForeverUI.Eagles = E

local N = ForeverUI.MoverTexts
local ART = "Interface\\AddOns\\ForeverUI\\art\\skin\\"
local FILES = { eagle = ART .. "gryphon", vulture = ART .. "wyvern" }
local SIZE = 136

ShaguTweaks_config = ShaguTweaks_config or {}
local C = ShaguTweaks_config
C.EndCaps = C.EndCaps or {}
local saved = C.EndCaps

function E.Style() return saved.style or "faction" end
function E.Scale() return saved.scale or 1 end

-- file of a style, nil for hidden
function E.File(style)
	if style == "faction" then style = UnitFactionGroup("player") == "Horde" and "vulture" or "eagle" end
	-- a theme has one pair for both
	if FILES[style] and ForeverUI.Skin and ForeverUI.Skin.Has and ForeverUI.Skin.Has("gryphon") then return ForeverUI.Skin.Art("gryphon") end
	return FILES[style]
end

-- above the buttons of the three bars it touches, and what lies on them
local function above()
	local level = MainMenuBarArtFrame:GetFrameLevel()
	for _, name in ipairs({ "ActionButton1", "BonusActionButton1", "MultiBarBottomLeftButton1", "MultiBarBottomRightButton12" }) do
		if _G[name] then level = math.max(level, _G[name]:GetFrameLevel()) end
	end
	return level + 6
end

local sides = {}
for _, side in ipairs({ "Left", "Right" }) do local side = side; local side = side
	local client = _G["MainMenuBar" .. side .. "EndCap"]
	local f = CreateFrame("Frame", "ForeverUI" .. side .. "Eagle", MainMenuBarArtFrame)
	f.art = _M.CreateTexture(f, nil, "OVERLAY")
	f.art:SetAllPoints(f)
	if side == "Right" then f.art:SetTexCoord(1, 0, 0, 1) end
	ForeverUI.Unseen(client)
	local key = string.lower(side)
	f.place = function()
		f:ClearAllPoints()
		if saved[key] then
			f:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", saved[key][1], saved[key][2])
		else
			-- the beak just reaches the corner of the row above
			local more = ForeverUI.More
			local x = 7 + (more and more.Get("statuesX") or 0)
			f:SetPoint("BOTTOM", client, "BOTTOM", side == "Left" and -x or x, more and more.Get("statuesY") or 0)
		end
	end
	sides[_len(sides) + 1] = f
	ForeverUI_Movable("eagle" .. key, { label = N["eagle" .. side], frame = f,
		shown = function() return f:IsVisible() end,
		moved = function() return saved[key] ~= nil end,
		move = function(left, top)
			saved[key] = { left, top }
			f.place()
		end,
		reset = function()
			saved[key] = nil
			f.place()
		end,
		scale = { get = E.Scale, set = function(v) E.SetScale(v) end } })
end

-- The client gives a bar another level when it is moved, shown or changes its parent: the statues
-- come over it again, and the page arrows over them.
local BARS = { "MainMenuBar", "MultiBarBottomLeft", "MultiBarBottomRight", "MultiBarLeft", "MultiBarRight", "BonusActionBarFrame",
	"ShapeshiftBarFrame", "PetActionBarFrame", "ForeverUIMenuPanel", "ForeverUIBagPanel" }
local BUTTONS = { ActionButton = 12, MultiBarBottomLeftButton = 12, MultiBarBottomRightButton = 12, MultiBarLeftButton = 12, MultiBarRightButton = 12,
	BonusActionButton = 12, ShapeshiftButton = 10, PetActionButton = 10 }
local function low(name)
	local f = _G[name]
	if f and f:GetFrameStrata() ~= "LOW" then f:SetFrameStrata("LOW") end
end
-- given to another frame, a bar takes that one's layer and then lay over the bags and windows
local function under()
	for _, name in ipairs(BARS) do low(name) end
	for name, count in pairs(BUTTONS) do
		for i = 1, count do low(name .. i) end
	end
	low("MainMenuBarOverlayFrame")
	-- the bar of a stance or form lies on the main bar, buttons, cooldowns and all
	local level = ActionButton1:GetFrameLevel()
	if BonusActionBarFrame:GetFrameLevel() < level + 4 then BonusActionBarFrame:SetFrameLevel(level + 4) end
	for i = 1, 12 do
		local b = _G["BonusActionButton" .. i]
		if b:GetFrameLevel() < level + 6 then b:SetFrameLevel(level + 6) end
	end
	for name, count in pairs(BUTTONS) do
		for i = 1, count do
			local cooldown = _G[name .. i .. "Cooldown"]
			if cooldown and ForeverUI.Cooldowns then ForeverUI.Cooldowns.Over(cooldown) end
		end
	end
	-- the numbers of the experience bar
	local words = MainMenuBarOverlayFrame
	if words and words:GetFrameLevel() < level + 9 then words:SetFrameLevel(level + 9) end
end

function E.Level()
	under()
	local strata, level = MultiBarBottomLeftButton1:GetFrameStrata(), above()
	for _, f in ipairs(sides) do
		if f:GetFrameStrata() ~= strata then f:SetFrameStrata(strata) end
		if f:GetFrameLevel() ~= level then f:SetFrameLevel(level) end
	end
	for _, f in ipairs({ ActionBarUpButton, ActionBarDownButton }) do
		if f:GetFrameStrata() ~= strata then f:SetFrameStrata(strata) end
		if f:GetFrameLevel() ~= level + 4 then f:SetFrameLevel(level + 4) end
	end
end

function E.Apply()
	local file = E.File(E.Style())
	for _, f in ipairs(sides) do
		-- over the end of the bar and the first button above it, as in WoW Forever; the page arrows
		-- lie on the statue (Bars.lua)
		f:SetWidth(SIZE * E.Scale())
		f:SetHeight(SIZE * E.Scale())
		f.place()
		if file then
			_M.SetTexture(f.art, file)
			f:Show()
		else
			f:Hide()
		end
	end
	E.Level()
end

function E.SetStyle(style)
	saved.style = style
	E.Apply()
end

function E.SetScale(scale)
	saved.scale = scale ~= 1 and scale or nil
	E.Apply()
end

E.Apply()
local watcher = CreateFrame("Frame")
_M.RegisterEvent(watcher, "PLAYER_ENTERING_WORLD")
_M.SetScript(watcher, "OnEvent", function()
	-- once: places chosen while the client's own pair showed too, or at another size, are off
	if not saved.placed then
		saved.placed, saved.left, saved.right = 1, nil, nil
	end
	E.Apply()
end)
end)
