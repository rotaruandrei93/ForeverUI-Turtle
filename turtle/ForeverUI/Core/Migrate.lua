ForeverUI_File(function() setfenv(1, ForeverUI_Env)
-- Settings of earlier versions, brought to this one before anything reads them. Each step leaves
-- alone what is already as it should be.

local ForeverUI = ForeverUI or {}
_G.ForeverUI = ForeverUI

ForeverUIDB = ForeverUIDB or {}
ShaguTweaks_config = ShaguTweaks_config or {}
local C, D = ShaguTweaks_config, ForeverUIDB
-- nothing saved, not even by another character: the first login ever (Welcome.lua)
if not next(D) and not next(C) then D.welcome = "due" end
if ForeverUI_OtherTweaks then return end

local T = _G["ShaguTweaks"] and ShaguTweaks.T
if not T then
	T = setmetatable({}, { __index = function(_, k) return k end })
end

-- One look: the bronze of the Forever art. The other palettes and border colors were for the client's.
C[T["Bronze"]], C[T["Dark"]] = 1, 0
C.uiBorder = "disabled"

-- ForeverUI's second set of bars and frames was in use: chosen, or without the modules the only one
local first = not C.foreverUnified
local former = first and (C.foreverLayout == "forever" or not _G["ShaguTweaks"])

-- Eagles and vultures: once three options of ShaguTweaks and one of ForeverUI
C.EndCaps = C.EndCaps or {}
if not C.EndCaps.style then
	if C.gryphonStyle == "hidden" or C[T["Hide Gryphons"]] == 1 or (former and D.hideGryphons) then
		C.EndCaps.style = "hidden"
	end
end
C.gryphonStyle, C[T["Hide Gryphons"]], C[T["Dragonflight Gryphons"]] = nil, nil, nil

if first then
	C.foreverUnified = 1
	-- ForeverUI's second set of bars and frames: its places go to the ones that are left
	-- (Movables.lua), and the options of its own to the modules that do the same
	if former then
		C.foreverAdopt = 1
		if D.hideMacroNames then C[T["Hide Macro Text"]] = 1 end
		if D.rangeColor then C.rangeColorMode = "red" end
		if D.classHealth then C.unitFrameClassColors = "health" end
	end
	-- under any of the names the options had
	local movable, units, loot = C[T["Movable Interface"]], C[T["Movable Unit Frames"]], C[T["Movable Loot Frames"]]
	if movable == nil and units == 0 and loot ~= 1 then movable = 0 end
	local reduced = C[T["Reduced Action Bar Size"]] or C[T["Reduced Actionbar Size"]]
	-- Places that were saved but not in use stay out of use, and are not thrown away
	if movable == 0 and C.MoveUnitframes and next(C.MoveUnitframes) then
		C.MoveUnitframesUnused, C.MoveUnitframes = C.MoveUnitframes, nil
	end
	if reduced ~= 1 and C.ActionBarPositions and next(C.ActionBarPositions) then
		C.ActionBarPositionsUnused, C.ActionBarPositions = C.ActionBarPositions, nil
	end
	-- the Extras addon of old kept its own table
	if C.MoveUnitframesExtended and movable ~= 0 then
		C.MoveUnitframes = C.MoveUnitframes or {}
		for key, place in pairs(C.MoveUnitframesExtended) do
			if C.MoveUnitframes[key] == nil then C.MoveUnitframes[key] = place end
		end
	end
end
C.foreverLayout, C[T["Movable Interface"]] = nil, nil
-- the reduced bar of ShaguTweaks is a layout of ours now (MainBar.lua)
for _, title in ipairs({ "Reduced Action Bar Size", "Reduced Actionbar Size" }) do
	if C[T[title]] == 1 then
		ForeverUIDB = ForeverUIDB or {}
		local more = ForeverUIDB.more or {}
		ForeverUIDB.more = more
		more.apart = true
		more.menuPanel = C[T["Show Micro Buttons"]] == 1 and nil or false
		more.bagPanel = C[T["Show Bags"]] == 1 and nil or false
	end
	C[T[title]] = nil
end
-- the floating bar of ShaguTweaks took the stone ground away for good and put the reputation bar back
-- over the buttons, whatever the layout: "Main Bar Background" does it, both ways
C[T["Floating Actionbar"]] = nil
for _, title in ipairs({ "Show Micro Buttons", "Show Bags" }) do C[T[title]] = nil end
for _, title in ipairs({ "Movable Unit Frames", "Movable Loot Frames", "Moveable Loot Frames" }) do C[T[title]] = nil end
for _, title in ipairs({ "Forever Action Bars", "Forever Unit Frames", "Forever Minimap", "Forever Cast Bars", "Forever Bags" }) do
	C[title] = nil
end
end)
