if ForeverUI_NoTweaks then return end local _G = ShaguTweaks.GetGlobalEnv()
local T = ShaguTweaks.T
local API = ShaguTweaks.API

local module = ShaguTweaks:register({
  title = T["Reagent Counter"],
  description = T["Shows a reagent counter on action buttons."],
  expansions = { ["vanilla"] = true, ["tbc"] = false },
  maintainer = "@shagu (GitHub)",
  category = T["Action Bar"],
  enabled = nil,
})

local function GetFirstReagent(spellID)
  local reagents = API.GetSpellReagents(spellID)
  local reagent = reagents and reagents[1]
  return reagent and reagent.itemID
end

local bars = { "Action", "BonusAction", "MultiBarBottomLeft", "MultiBarBottomRight", "MultiBarLeft", "MultiBarRight" }

local macroEvents = { "MODIFIER_STATE_CHANGED", "PLAYER_TARGET_CHANGED",
  "UPDATE_MOUSEOVER_UNIT", "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED",
  "UPDATE_SHAPESHIFT_FORM", "UPDATE_SHAPESHIFT_FORMS", "SPELL_UPDATE_COOLDOWN",
  "UNIT_AURA", "UNIT_DISPLAYPOWER" }

local function CreateCounter()
  local reagentcounter = CreateFrame("Frame", "ShaguTweaksReagentCount", UIParent)
  reagentcounter:RegisterEvent("PLAYER_ENTERING_WORLD")
  reagentcounter:RegisterEvent("ACTIONBAR_SLOT_CHANGED")
  reagentcounter:RegisterEvent("ACTIONBAR_PAGE_CHANGED")
  reagentcounter:RegisterEvent("UPDATE_BONUS_ACTIONBAR")
  reagentcounter:RegisterEvent("UPDATE_MACROS")
  reagentcounter:RegisterEvent("SPELLS_CHANGED")
  reagentcounter:RegisterEvent("BAG_UPDATE")

  -- Listen to macro condition events only while a macro is on the bars.
  local macroEventSet = {}
  local watchingMacros = false
  local function WatchMacros(needed)
    if needed == watchingMacros then return end
    watchingMacros = needed
    for _, name in ipairs(macroEvents) do
      if needed and _G.C_EventUtils.IsEventValid(name) then
        macroEventSet[name] = true
        if name == "UNIT_AURA" or name == "UNIT_DISPLAYPOWER" then
          API.RegisterUnitEvent(reagentcounter, name, "player")
        else reagentcounter:RegisterEvent(name) end
      elseif macroEventSet[name] then
        reagentcounter:UnregisterEvent(name)
        macroEventSet[name] = nil
      end
    end
  end

  -- Hidden frames still receive events, but do not execute OnUpdate.
  -- Wake for one frame only when work is pending.
  reagentcounter:Hide()
  return reagentcounter, macroEventSet, WatchMacros
end

local function RefreshExtraButtons()
  if not ShaguTweaks.ForEachExtraActionButton then return end
  ShaguTweaks.ForEachExtraActionButton(function(button)
    if button.actionKind ~= "spell" then return end
    local count = ShaguTweaks.GetExtraActionReagentCount(button, button.actionID)
    if count then
      button.displayCount = count
      button.count:SetText(count)
    end
  end)
end

-- ClassicAPI counts the casts left itself, also for macros, so nothing has to
-- be scanned or remembered per action slot.
local function EnableNativeCounts(self)
  local macroButtons = {}
  local reagentcounter, macroEventSet, WatchMacros = CreateCounter()
  self.counter = reagentcounter

  local function UpdateButton(button)
    local text = _G[button:GetName() .. "Count"]
    local slot = ActionButton_GetPagedID(button)
    if not text or not slot or IsConsumableAction(slot) then return end
    text:SetText(API.GetActionUseCount(slot))
  end

  reagentcounter:SetScript("OnEvent", function()
    if (event == "UNIT_AURA" or event == "UNIT_DISPLAYPOWER") and arg1 ~= "player" then return end
    if not macroEventSet[event] then this.full = true end
    this.pending = true
    this:Show()
  end)

  reagentcounter:SetScript("OnUpdate", function()
    if this.full then
      for button in pairs(macroButtons) do macroButtons[button] = nil end
      for _, prefix in ipairs(bars) do
        for i = 1, NUM_ACTIONBAR_BUTTONS do
          local button = _G[prefix .. "Button" .. i]
          if button then
            UpdateButton(button)
            if API.GetActionInfo(ActionButton_GetPagedID(button)) == "macro" then
              macroButtons[button] = true
            end
          end
        end
      end
      WatchMacros(next(macroButtons) ~= nil)
    elseif this.pending then
      for button in pairs(macroButtons) do UpdateButton(button) end
    end
    this.full = nil
    this.pending = nil
    this:Hide()
  end)

  function ShaguTweaks.GetExtraActionReagentCount(button, spellID)
    if button.reagentSpellID ~= spellID then
      button.reagentSpellID = spellID
      button.reagentItemID = GetFirstReagent(spellID)
    end
    if button.reagentItemID then return _G.C_Spell.GetSpellCastCount(spellID) end
  end
  RefreshExtraButtons()

  -- The stock UI clears the count of non-consumable actions on every update.
  ShaguTweaks.hooksecurefunc("ActionButton_UpdateCount", function()
    if this and this.GetName and this:GetName() then UpdateButton(this) end
  end)
end

module.enable = function(self)
  if self.counter then return end
  if API.actionusecount then
    EnableNativeCounts(self)
    return
  end

  local reagent_slots = { }
  local reagent_counts = { }
  local macro_slots = { }
  local dirtySlots = {}

  local reagentcounter, macroEventSet, WatchMacros = CreateCounter()
  self.counter = reagentcounter

  reagentcounter:SetScript("OnEvent", function()
    if (event == "UNIT_AURA" or event == "UNIT_DISPLAYPOWER") and arg1 ~= "player" then return end
    this.pending = true
    if macroEventSet[event] then
      this.macros = true
    elseif event == "ACTIONBAR_SLOT_CHANGED" then
      local slot = tonumber(arg1)
      if slot and slot >= 1 and slot <= 120 and slot == math.floor(slot) then
        dirtySlots[slot] = true
      else
        this.rescan = true
      end
    elseif event == "ACTIONBAR_PAGE_CHANGED" or event == "UPDATE_BONUS_ACTIONBAR" then
      -- Paging changes which slots are shown, and can change macro conditions.
      this.macros = true
    elseif event ~= "BAG_UPDATE" then
      this.rescan = true
    end
    this:Show()
  end)

  reagentcounter:SetScript("OnUpdate", function()
    if not this.pending then
      this:Hide()
      return
    end

    -- Rebuild the action-slot -> reagent mapping only when the action layout
    -- changes. ClassicAPI resolves the spell/macro directly, so no tooltip
    -- scan or localized reagent-name parsing is required.
    if this.rescan then
      for slot = 1, 120 do
        reagentcounter.ScanSlot(slot)
      end
    else
      for slot in pairs(dirtySlots) do reagentcounter.ScanSlot(slot) end
      if this.macros then
        for slot in pairs(macro_slots) do
          if not dirtySlots[slot] then reagentcounter.ScanSlot(slot) end
        end
      end
    end
    for slot in pairs(dirtySlots) do dirtySlots[slot] = nil end
    WatchMacros(next(macro_slots) ~= nil)

    -- Count only reagents referenced by active actions. ClassicAPI reads the
    -- inventory directly, avoiding a Lua bag scan for every reagent.
    for itemID in pairs(reagent_counts) do reagent_counts[itemID] = nil end
    for _, itemID in pairs(reagent_slots) do
      if reagent_counts[itemID] == nil then
        reagent_counts[itemID] = API.GetItemCount(itemID, false, false) or 0
      end
    end

    -- update all actionbar buttons
    for _, prefix in ipairs(bars) do
      for i = 1, NUM_ACTIONBAR_BUTTONS do
        local button = _G[prefix .. "Button" .. i]
        if button then
          local text = _G[button:GetName().."Count"]
          local slot = ActionButton_GetPagedID(button)

          if text then
            local itemID = reagent_slots[slot]
            if itemID then
              text:SetText(reagent_counts[itemID] or 0)
            elseif not IsConsumableAction(slot) then
              text:SetText()
            end
          end
        end
      end
    end

    this.pending = nil
    this.rescan = nil
    this.macros = nil
    this:Hide()
  end)

  reagentcounter.ScanSlot = function(slot)
    reagent_slots[slot] = nil
    macro_slots[slot] = nil
    if not HasAction(slot) then return end

    local actionType, actionID = API.GetActionInfo(slot)
    local spellID

    if actionType == "spell" then
      spellID = actionID
    elseif actionType == "macro" and actionID then
      macro_slots[slot] = actionID
      local _, _, macroSpellID = API.GetMacroSpell(actionID)
      spellID = macroSpellID
    end

    if not spellID then return end

    -- The action button only has one count field. Preserve the historical
    -- behavior by showing the first reagent's owned stack count.
    reagent_slots[slot] = GetFirstReagent(spellID)
  end

  function ShaguTweaks.GetExtraActionReagentCount(button, spellID, counts)
    if button.reagentSpellID ~= spellID then
      button.reagentSpellID = spellID
      button.reagentItemID = GetFirstReagent(spellID)
    end
    local itemID = button.reagentItemID
    if not itemID then return end
    if counts and counts[itemID] ~= nil then return counts[itemID] end
    local count = API.GetItemCount(itemID, false, false) or 0
    if counts then counts[itemID] = count end
    return count
  end

  RefreshExtraButtons()

  -- The stock UI clears the Count fontstring on non-consumable actions whenever
  -- ActionButton_UpdateCount() runs. Re-apply our reagent value afterwards so
  -- login/reload refreshes cannot erase it a moment later.
  ShaguTweaks.hooksecurefunc("ActionButton_UpdateCount", function()
    local button = this
    if not button or not button.GetName then return end

    local slot = ActionButton_GetPagedID(button)
    local itemID = slot and reagent_slots[slot]
    if not itemID then return end

    local text = _G[button:GetName().."Count"]
    if text then
      text:SetText(reagent_counts[itemID] or 0)
    end
  end)
end
