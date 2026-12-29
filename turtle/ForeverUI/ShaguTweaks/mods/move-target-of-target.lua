if ForeverUI_NoTweaks then return end local T = ShaguTweaks.T
local API = ShaguTweaks.API
local events

local outlineBackdrop = {
  bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
  edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
  edgeSize = 12,
  insets = { left = 3, right = 3, top = 3, bottom = 3 },
}

ShaguTweaks.EnableTargetOfTargetMover = function()
  local frame = TargetofTargetFrame
  if events or not frame then return end

  local mover, dragging
  local defaultPoints = {}
  for i = 1, frame:GetNumPoints() do
    local point, relativeTo, relativePoint, x, y = frame:GetPoint(i)
    defaultPoints[i] = { point, relativeTo or TargetFrame, relativePoint, x, y }
  end

  local function Scale()
    return frame:GetEffectiveScale() / UIParent:GetEffectiveScale()
  end

  local function Place(region)
    local saved = ShaguTweaks_config.TargetOfTargetPosition
    region:ClearAllPoints()
    if saved then
      local scale = Scale()
      region:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", saved.x / scale, saved.y / scale)
      return
    end
    for _, point in ipairs(defaultPoints) do
      region:SetPoint(point[1], point[2], point[3], point[4], point[5])
    end
  end

  local originalDebuffUpdate = TargetDebuffButton_Update
  local function NotShown() end
  TargetDebuffButton_Update = function()
    if not ShaguTweaks.TargetOfTargetMoved then return originalDebuffUpdate() end
    frame.IsShown = NotShown
    originalDebuffUpdate()
    frame.IsShown = nil
  end

  local function UpdateLayout()
    ShaguTweaks.TargetOfTargetMoved = ShaguTweaks_config.TargetOfTargetPosition ~= nil
    if UnitExists("target") then TargetDebuffButton_Update() end
    if ShaguTweaks.OnTargetAurasChanged then ShaguTweaks.OnTargetAurasChanged() end
  end

  local function ApplyPosition()
    Place(frame)
    Place(mover)
    UpdateLayout()
  end

  local function FinishDrag()
    if not dragging then return end
    dragging = nil
    mover:StopMovingOrSizing()
    mover:SetUserPlaced(false)
    local x, y = mover:GetLeft(), mover:GetBottom()
    if x and y then
      local scale = Scale()
      ShaguTweaks_config.TargetOfTargetPosition = { x = x * scale, y = y * scale }
    end
    ApplyPosition()
  end

  local function StartDrag()
    if not API.AreMoveModifiersDown() then return end
    dragging = true
    mover:StartMoving()
    frame:ClearAllPoints()
    frame:SetPoint("BOTTOMLEFT", mover, "BOTTOMLEFT", 0, 0)
  end

  local function ResetPosition()
    ShaguTweaks_config.TargetOfTargetPosition = nil
    ApplyPosition()
  end

  local function CreateMover()
    mover = CreateFrame("Button", nil, UIParent)
    mover:SetFrameStrata("FULLSCREEN_DIALOG")
    mover:SetMovable(true)
    mover:SetClampedToScreen(true)
    mover:SetBackdrop(outlineBackdrop)
    mover:SetBackdropColor(0, 0, 0, .22)
    mover:RegisterForDrag("LeftButton")
    mover:RegisterForClicks("RightButtonUp")
    mover:SetScript("OnDragStart", StartDrag)
    mover:SetScript("OnDragStop", FinishDrag)
    mover:SetScript("OnClick", ResetPosition)
    mover:SetScript("OnHide", FinishDrag)
    local label = mover:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    label:SetPoint("CENTER", mover, "CENTER", 0, 0)
    label:SetWidth(85)
    label:SetText(T["Target of Target"])
    mover:Hide()
  end

  local function UpdateMover()
    if not API.AreMoveModifiersDown() then
      if mover then FinishDrag(); mover:Hide() end
      return
    end
    if not mover then CreateMover() end
    if mover:IsShown() then return end
    mover:SetScale(Scale())
    mover:SetWidth(frame:GetWidth())
    mover:SetHeight(frame:GetHeight())
    Place(mover)
    local border = ShaguTweaks.UIBorder
    mover:SetBackdropBorderColor(border and border.r or 1, border and border.g or 1, border and border.b or 1, 1)
    mover:Show()
  end

  events = CreateFrame("Frame")
  events:RegisterEvent("PLAYER_ENTERING_WORLD")
  events:RegisterEvent("MODIFIER_STATE_CHANGED")
  events:SetScript("OnEvent", function()
    if event == "PLAYER_ENTERING_WORLD" and ShaguTweaks_config.TargetOfTargetPosition and not dragging then
      Place(frame)
    end
    UpdateMover()
  end)

  if ShaguTweaks_config.TargetOfTargetPosition then Place(frame) end
  UpdateLayout()
end
