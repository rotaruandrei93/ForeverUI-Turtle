if ForeverUI_NoTweaks then return end local _G = ShaguTweaks.GetGlobalEnv()
local T = ShaguTweaks.T
local API = ShaguTweaks.API

local module = ShaguTweaks:register({
  title = T["Pet Out of Mana Color"],
  description = T["Tints pet bar spells blue while your pet doesn't have enough mana, focus or energy for them."],
  expansions = { ["vanilla"] = true, ["tbc"] = nil },
  category = T["Action Bar"],
  enabled = nil,
})

module.enable = function(self)
  if self.events then return end
  local tinted = {}

  local function Update()
    if not PetActionBarFrame:IsVisible() then return end
    -- A pet that can't act makes every action unusable. The stock bar already
    -- shows that by graying out the icons.
    local canAct = GetPetActionsUsable()
    for i = 1, NUM_PET_ACTION_SLOTS do
      local tint = canAct and not _G.GetPetActionSlotUsable(i) or false
      if tinted[i] ~= tint then
        tinted[i] = tint
        local color = tint and .5 or 1
        _G["PetActionButton" .. i .. "Icon"]:SetVertexColor(color, color, 1)
      end
    end
  end

  self.events = CreateFrame("Frame", "ShaguTweaksPetMana", PetActionBarFrame)
  API.RegisterUnitEvent(self.events, "UNIT_POWER_UPDATE", "pet")
  self.events:SetScript("OnEvent", Update)
  self.events:SetScript("OnShow", Update)
  ShaguTweaks.hooksecurefunc("PetActionBar_Update", Update)
  Update()
end
