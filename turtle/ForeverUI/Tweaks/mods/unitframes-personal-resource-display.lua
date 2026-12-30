if ForeverUI_NoTweaks then return end local T = ShaguTweaks.T
local API = ShaguTweaks.API
local module = ShaguTweaks:register({
  title = T["Personal Resource Display"],
  description = T["Adds independent copies of your health and power bars without changing the player frame. Hold Ctrl+Shift+Alt to drag a bar or its bottom-right resize grip; right-click a bar with those keys held to reset it."],
  expansions = { ["vanilla"] = true }, category = T["Unit Frames"], enabled = nil,
})
local classColorOption = ShaguTweaks:register({
  title = T["Personal Resource Display Class Color"],
  description = T["Colors the Personal Resource Display health bar to match your class."],
  expansions = { ["vanilla"] = true }, category = T["Unit Frames"],
  requires = { module.title },
  enable = function() end, -- The display reads this setting during setup.
})
local DEFAULT_HEALTH_FRAME_HEIGHT = 18
local DEFAULT_HEALTH_COLOR = { r = 0, g = 1, b = 0 }
local ART = "Interface\\AddOns\\ForeverUI\\art\\skin\\"
-- The frame is an image of 264 x 32 in 512 x 32, the bar at 4..252 x 6..24 in it. Its ends keep
-- their shape, the middle stretches. Below the bar the trough, above it the bronze rim.
local LEFT, RIGHT, WIDE = 24, 236, 264
local function Dress(bar, below)
  local pieces = {}
  local function Piece(host, layer, file, from, to)
    local t = host:CreateTexture(nil, layer)
    t:SetTexture(ART .. file)
    t:SetTexCoord(from / 512, to / 512, 0, 1)
    table.insert(pieces, t)
  end
  Piece(below, "BACKGROUND", "resource-back", 0, LEFT)
  Piece(below, "BACKGROUND", "resource-back", RIGHT, WIDE)
  Piece(below, "BACKGROUND", "resource-back", LEFT + .5, RIGHT - .5)
  Piece(bar, "OVERLAY", "resource-rim", 0, LEFT)
  Piece(bar, "OVERLAY", "resource-rim", RIGHT, WIDE)
  Piece(bar, "OVERLAY", "resource-rim", LEFT + .5, RIGHT - .5)
  return function(width, height)
    -- a tall bar gets no thicker ends than a third of it
    local k = height / 18
    local ends = math.min(k, width / 60)
    for i = 1, 6, 3 do
      local left, right, middle = pieces[i], pieces[i + 1], pieces[i + 2]
      left:SetWidth(LEFT * ends); left:SetHeight(32 * k)
      left:SetPoint("TOPLEFT", bar, "TOPLEFT", -4 * ends, 6 * k)
      right:SetWidth((WIDE - RIGHT) * ends); right:SetHeight(32 * k)
      right:SetPoint("TOPRIGHT", bar, "TOPRIGHT", 12 * ends, 6 * k)
      middle:SetPoint("TOPLEFT", left, "TOPRIGHT")
      middle:SetPoint("BOTTOMRIGHT", right, "BOTTOMLEFT")
    end
  end
end
local function Position(state, saved)
  local point = saved or state.default
  state.frame:ClearAllPoints()
  -- the scale is the player frame's, and may have been another when the place was saved
  local k = point.scale and point.scale / state.frame:GetScale() or 1
  if saved then
    state.frame:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", point.x * k, point.y * k)
  else
    -- whatever size the interface gets later, the middle stays the middle
    state.frame:SetPoint("TOP", UIParent, "CENTER", 0, point.y)
  end
  state.frame:SetWidth(point.width or state.default.width)
  state.frame:SetHeight(point.height or state.default.height)
end
-- Moving and resizing (src/Mover.lua). Sizes and places are kept together.
local function Declare(state, label)
  local frame = state.frame
  local function Keep(x, y, width, height)
    state.positions[state.key] = { x = x, y = y, width = width, height = height, scale = frame:GetScale() }
    Position(state, state.positions[state.key])
  end
  ForeverUI_Movable("resource" .. state.key, { label = label, frame = frame,
    moved = function() return state.positions[state.key] ~= nil end,
    move = function(left, top) Keep(left, top, frame:GetWidth(), frame:GetHeight()) end,
    resize = function(width, height)
      Keep(frame:GetLeft(), frame:GetTop(), math.max(64, math.min(600, width)), math.max(18, math.min(160, height)))
    end,
    reset = function()
      state.positions[state.key] = nil
      Position(state)
    end })
end
module.enable = function(self)
  if self.scheduled then return end
  self.scheduled = true
  local function Setup()
    if self.states then return end
    self.states = {}
    ShaguTweaks_config.PersonalResourceDisplay = ShaguTweaks_config.PersonalResourceDisplay or {}
    local positions = ShaguTweaks_config.PersonalResourceDisplay
    local scale = PlayerFrame:GetEffectiveScale() / UIParent:GetEffectiveScale()
    local width = PlayerFrameHealthBar:GetWidth() + 8
    local powerHeight = PlayerFrameManaBar:GetHeight() + 6
    local _, class = UnitClass("player")
    local palette = ShaguTweaks.ModernClassColors or RAID_CLASS_COLORS
    local healthColor = ShaguTweaks_config[classColorOption.title] == 1 and palette and palette[class]
      or DEFAULT_HEALTH_COLOR
    local y = -120
    local function Add(key, source, height, top, attachedTo)
      local frame = CreateFrame("Frame", "ShaguTweaksResource" .. key, UIParent)
      frame:SetScale(scale)
      frame:SetFrameStrata(PlayerFrame:GetFrameStrata())
      frame:SetFrameLevel(PlayerFrame:GetFrameLevel() + 3)
      local state = { frame = frame, key = key, positions = positions,
        default = { y = top, width = width, height = height } }
      if not attachedTo then table.insert(self.states, state) end
      Position(state, positions[key])
      local bar = CreateFrame("StatusBar", nil, frame)
      frame.bar = bar
      bar.unit = "player"
      bar.personalResourceDisplay = true
      bar:SetPoint("TOPLEFT", frame, "TOPLEFT", 4, -3)
      -- Update dimensions explicitly: anchored-child size notifications can
      -- precede resolved geometry while the holder is being resized.
      local Fit = Dress(bar, frame)
      local function ResizeBar()
        bar:SetWidth(math.max(1, frame:GetWidth() - 8))
        bar:SetHeight(math.max(1, frame:GetHeight() - 6))
        Fit(math.max(1, frame:GetWidth() - 8), math.max(1, frame:GetHeight() - 6))
      end
      frame:SetScript("OnSizeChanged", ResizeBar)
      ResizeBar()
      local text = bar:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
      text:SetPoint(key == "Health" and "RIGHT" or "CENTER", bar,
        key == "Health" and "RIGHT" or "CENTER", key == "Health" and -4 or 0, 0)
      local percent
      if key == "Health" then
        percent = bar:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        percent:SetPoint("LEFT", bar, "LEFT", 4, 0)
      end
      local function ColorAppearance()
        local r, g, b = source:GetStatusBarColor()
        if state.r ~= r or state.g ~= g or state.b ~= b then
          state.r, state.g, state.b = r, g, b
          bar:SetStatusBarColor(r, g, b, 1)
        end
      end
      local function TextureAppearance()
        local texture = source:GetStatusBarTexture()
        local path = texture and texture:GetTexture() or "Interface\\TargetingFrame\\UI-StatusBar"
        if state.texturePath == path then return end
        state.texturePath = path
        -- the plain fills of the frames give way to the one made for this frame
        local plain = string.lower(path)
        if string.find(plain, "ui-statusbar", 1, true) or string.find(plain, "skin\\fill", 1, true) then
          path = ART .. "resource-fill"
        end
        bar:SetStatusBarTexture(path)
        -- A new status-bar texture starts white, so tint it after assigning it.
        if key == "Health" then
          bar:SetStatusBarColor(healthColor.r, healthColor.g, healthColor.b, 1)
        else
          state.r = nil
          ColorAppearance()
        end
      end
      local function Values()
        local minimum, maximum = source:GetMinMaxValues()
        local value = source:GetValue() or 0
        maximum = maximum or 0
        minimum = minimum or 0
        local rangeChanged = state.minimum ~= minimum or state.maximum ~= maximum
        if rangeChanged then
          state.minimum = minimum
          bar:SetMinMaxValues(minimum, maximum > 0 and maximum or 1)
        end
        if rangeChanged or state.value ~= value then bar:SetValue(value) end
        if value ~= state.value or maximum ~= state.maximum then
          state.value, state.maximum = value, maximum
          text:SetText(ShaguTweaks.Abbreviate(value))
          if percent then percent:SetText((maximum > 0 and math.floor(value / maximum * 100 + .5) or 0) .. "%") end
        end
      end
      ShaguTweaks.hooksecurefunc(source, "SetValue", Values)
      ShaguTweaks.hooksecurefunc(source, "SetMinMaxValues", Values)
      ShaguTweaks.hooksecurefunc(source, "SetStatusBarTexture", TextureAppearance)
      if key ~= "Health" then
        ShaguTweaks.hooksecurefunc(source, "SetStatusBarColor", ColorAppearance)
      end
      TextureAppearance(); Values()
      if attachedTo then
        frame:SetParent(attachedTo)
        frame:SetScale(1)
        frame:ClearAllPoints()
        -- Overlap the tooltip rims so the secondary bar joins the power bar.
        frame:SetPoint("TOP", attachedTo, "BOTTOM", 0, 5)
        -- Keep both the secondary rim and its fill behind the main rim.
        frame:SetFrameLevel(math.max(0, attachedTo:GetFrameLevel() - 2))
        bar:SetFrameLevel(frame:GetFrameLevel() + 1)
        local function ResizeAttached()
          frame:SetWidth(attachedTo:GetWidth() * .6)
          ResizeBar()
        end
        ShaguTweaks.HookScript(attachedTo, "OnSizeChanged", ResizeAttached)
        ResizeAttached()
        return frame
      end
      Declare(state, key == "Health" and T["Personal Health"] or T["Personal Power"])
      return frame
    end
    local health = Add("Health", PlayerFrameHealthBar, DEFAULT_HEALTH_FRAME_HEIGHT, y)
    local power = Add("Power", PlayerFrameManaBar, powerHeight, y - DEFAULT_HEALTH_FRAME_HEIGHT - 2)
    ShaguTweaks.PersonalResourceDisplay = { health = health, power = power }
    local manaSource = PlayerFrameAlternatePowerBar
    if class == "DRUID" and manaSource then
      local mana = Add("Mana", manaSource, 18, 0, power)
      ShaguTweaks.PersonalResourceDisplay.mana = mana
      if ShaguTweaks.RegisterDruidManaTickBar then ShaguTweaks.RegisterDruidManaTickBar(mana.bar, manaSource) end
      local function ManaVisibility()
        if UnitPowerType("player") ~= 0 and manaSource:IsShown() then mana:Show()
        else mana:Hide() end
      end
      ShaguTweaks.hooksecurefunc(manaSource, "Show", ManaVisibility)
      ShaguTweaks.hooksecurefunc(manaSource, "Hide", ManaVisibility)
      ShaguTweaks.hooksecurefunc(manaSource, "SetValue", ManaVisibility)
      ManaVisibility()
    end
    if ShaguTweaks.RegisterResourceTickBar then ShaguTweaks.RegisterResourceTickBar(power.bar) end
    if ShaguTweaks.RegisterHealingPredictionBar then
      ShaguTweaks.RegisterHealingPredictionBar("player", health.bar)
    end
  end
  API.AfterWorldReady(Setup)
end
