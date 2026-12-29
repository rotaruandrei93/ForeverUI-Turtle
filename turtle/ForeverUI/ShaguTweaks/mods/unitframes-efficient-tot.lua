if ForeverUI_NoTweaks then return end local _G = ShaguTweaks.GetGlobalEnv()
local T = ShaguTweaks.T
local API = ShaguTweaks.API

local SAFETY_INTERVAL = .5

local module = ShaguTweaks:register({
  title = T["Efficient Target of Target"],
  description = T["Updates the target of target frame only when something changes, instead of on every frame. Saves a little CPU and looks the same. Disabled while FastTOT is loaded."],
  expansions = { ["vanilla"] = true },
  category = T["Unit Frames"],
  enabled = nil,
  conflicts = "FastTOT",
})

module.enable = function(self)
  local frame = TargetofTargetFrame
  if self.events or not frame or type(TargetofTarget_OnUpdate) ~= "function" then return end

  local function Refresh()
    local previous = this
    this = frame
    TargetofTarget_OnUpdate(0)
    this = previous
  end

  local queue = CreateFrame("Frame")
  queue:Hide()
  queue:SetScript("OnUpdate", function()
    this:Hide()
    if frame:IsVisible() then Refresh() end
  end)
  local function Queue()
    if frame:IsVisible() then queue:Show() end
  end

  local ticker
  local function StopTicker()
    if ticker then ticker:Cancel(); ticker = nil end
  end
  local function Start()
    if not ticker then ticker = _G.C_Timer.NewTicker(SAFETY_INTERVAL, Queue) end
    Refresh()
  end

  frame:SetScript("OnUpdate", nil)
  ShaguTweaks.HookScript(frame, "OnShow", Start)
  ShaguTweaks.HookScript(frame, "OnHide", StopTicker)

  local events = CreateFrame("Frame")
  self.events = events
  events:SetScript("OnEvent", Queue)
  events:RegisterEvent("PLAYER_ENTERING_WORLD")
  events:RegisterEvent("PLAYER_TARGET_CHANGED")
  events:RegisterEvent("PARTY_MEMBERS_CHANGED")
  events:RegisterEvent("RAID_ROSTER_UPDATE")
  API.RegisterUnitEvent(events, "UNIT_TARGET", "target")
  API.RegisterUnitEvent(events, "UNIT_HEALTH", "target", "targettarget")
  for _, name in ipairs({ "UNIT_MAXHEALTH", "UNIT_POWER_UPDATE", "UNIT_MAXPOWER",
    "UNIT_DISPLAYPOWER", "UNIT_AURA", "UNIT_NAME_UPDATE" }) do
    API.RegisterUnitEvent(events, name, "targettarget")
  end

  if frame:IsVisible() then Start() end
end
