if ForeverUI_NoTweaks then return end local _G = ShaguTweaks.GetGlobalEnv()
local T = ShaguTweaks.T
local rgbhex = ShaguTweaks.rgbhex

local module = ShaguTweaks:register({
  title = T["Tooltip Icons"],
  description = T["Shows a faction emblem before the name of PvP-flagged units instead of the PvP line, a race icon instead of the race name of players, and colors the level by difficulty and the class by class color."],
  expansions = { ["vanilla"] = true, ["tbc"] = nil },
  category = T["Tooltip"],
  enabled = nil,
  order = 51,
})

-- Emblems, race icon coordinates and line layout are adapted from pfUI.
-- Written sizes follow the font: 14 is as tall as the text beside the icon.
local ICON_SIZE = 20
local EMBLEM = "|TInterface\\TargetingFrame\\UI-PVP-%s:" .. ICON_SIZE .. ":" .. ICON_SIZE .. ":0:0:64:64:5:37:3:35|t"
local PVP_ICONS = {
  FFA = string.format(EMBLEM, "FFA"),
  Alliance = string.format(EMBLEM, "Alliance"),
  Horde = string.format(EMBLEM, "Horde"),
}

local RACE_ICON = "|TInterface\\Glues\\CharacterCreate\\UI-CharacterCreate-Races:" .. ICON_SIZE .. ":" .. ICON_SIZE
  .. ":0:0:512:256:%d:%d:%d:%d|t"
local RACE_CELLS = {
  HUMAN = { 0, 0 }, DWARF = { 1, 0 }, GNOME = { 2, 0 }, NIGHTELF = { 3, 0 }, GOBLIN = { 4, 0 },
  TAUREN = { 0, 1 }, SCOURGE = { 1, 1 }, TROLL = { 2, 1 }, ORC = { 3, 1 }, BLOODELF = { 4, 1 },
}

local function GetPvPIcon(unit)
  if UnitIsPVPFreeForAll(unit) then return PVP_ICONS.FFA end
  local faction = UnitIsPVP(unit) and UnitFactionGroup(unit)
  return faction and PVP_ICONS[faction]
end

local function GetRaceIcon(race, sex)
  local cell = race and RACE_CELLS[string.upper(race)]
  if not cell then return end
  local left = cell[1] * 64
  local top = (cell[2] + (sex == 3 and 2 or 0)) * 64
  -- Leave out the 5 px frame around each portrait.
  return string.format(RACE_ICON, left + 5, left + 59, top + 5, top + 59)
end

local function GetLine(index)
  return _G["GameTooltipTextLeft" .. index]
end

-- The client's tooltip sizing skips a hidden line, but it never anchors its
-- lines again. The next line moves up here and goes back on the next clear.
local collapsed
local function AnchorLine(index, above)
  local line = GetLine(index)
  if line then line:SetPoint("TOPLEFT", GetLine(above), "BOTTOMLEFT", 0, -2) end
end

local function CollapseLine(index)
  GetLine(index):Hide()
  AnchorLine(index + 1, index - 1)
  collapsed = index
end

local function RestoreLine()
  if not collapsed then return end
  AnchorLine(collapsed + 1, collapsed)
  collapsed = nil
end

local levelPattern
local function DecorateLevel(unit, line, text, level)
  -- ?? is a boss or a hostile unit at least ten levels above the player.
  local difficulty = GetDifficultyColor(tonumber(level) or UnitLevel("player") + 10)
  local levelText = rgbhex(difficulty) .. level .. "|r"
  local race, raceFile = UnitRace(unit)
  local class, classFile = UnitClass(unit)
  if UnitIsPlayer(unit) and race and class and not string.find(text, CORPSE, 1, true) then
    local color = RAID_CLASS_COLORS[classFile]
    if color then class = rgbhex(color) .. class .. "|r" end
    line:SetText(levelText .. " " .. (GetRaceIcon(raceFile, UnitSex(unit)) or race) .. " " .. class)
  else
    line:SetText((string.gsub(text, "[%d?]+", levelText, 1)))
  end
end

-- Running this twice on the same tooltip changes nothing the second time.
local function DecorateUnitTooltip(unit)
  local icon = GetPvPIcon(unit)
  local name = GameTooltipTextLeft1:GetText()
  if icon and name and string.sub(name, 1, string.len(icon)) ~= icon then
    GameTooltipTextLeft1:SetText(icon .. " " .. name)
  end

  local leveled
  for i = 2, GameTooltip:NumLines() do
    local line = GetLine(i)
    local text = line and line:GetText()
    if text then
      local _, _, level = string.find(text, levelPattern)
      if level and not leveled then
        DecorateLevel(unit, line, text, level)
        leveled = true
      elseif icon and not collapsed and text == PVP_ENABLED then
        CollapseLine(i)
      end
    end
  end
end

module.enable = function(self)
  if self.hooked then return end
  self.hooked = true

  -- "Level %s" in any locale, its %s a number or ??
  levelPattern = string.gsub(TOOLTIP_UNIT_LEVEL, "(%W)", "%%%1")
  levelPattern = string.gsub(levelPattern, "%%%%s", "([%%d?]+)")

  -- Tooltip Details rewrites the name line and calls this when it is done, so
  -- the emblem stays whichever of the two hooks runs first.
  ShaguTweaks.DecorateUnitTooltip = DecorateUnitTooltip

  GameTooltip:HookScript("OnTooltipCleared", RestoreLine)
  GameTooltip:HookScript("OnTooltipSetUnit", function()
    local unit = ShaguTweaks.GetTooltipUnit()
    if not unit then return end
    DecorateUnitTooltip(unit)
    GameTooltip:Show()
  end)
end
