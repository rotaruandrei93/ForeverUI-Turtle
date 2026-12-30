if ForeverUI_NoTweaks then return end -- ClassicAPI supplies cast timing, not incoming heal amounts. Learn them from
-- the heals of the player and group members, and receive HealComm announcements.
local _G = ShaguTweaks.GetGlobalEnv()
local API = ShaguTweaks.API
local UnitGUID = API.UnitGUID
local P = { pending = {}, enabled = false }
ShaguTweaks.libpredict = P
local learned, driver, player, sentGUID, sentTarget, sentSpell, activeGUID, activeEnd
local watcher, wakeAt, rosterPending
local equipment, equipmentReady = {}, false
local sharedHooks = {}
local hotAmounts, hotUnits = {}, {}
local trackedUnits = {"player", "target"}
local castSpells = {}
local HEALERS = { PRIEST = true, DRUID = true, SHAMAN = true, PALADIN = true }
local watched = {}
local membersByUnit, membersByName, membersByGUID = {}, {}, {}
local PRAYER_OF_HEALING = 596
local PRAYER_RADIUS_SQUARED = 30 * 30
-- Messages and casts of one spell arrive this close together.
local SAME_CAST = .5

-- Own amounts are saved per character. A stale one, from other gear, talents or
-- an earlier session, still predicts until the next heal of that spell.
local function LoadLearned()
  ShaguTweaks_cache = ShaguTweaks_cache or {}
  local saved = ShaguTweaks_cache.heals or {}
  ShaguTweaks_cache.heals = saved
  saved.direct, saved.ticks = saved.direct or {}, saved.ticks or {}
  learned = saved.direct
  local guid = UnitGUID("player")
  if guid then hotAmounts[guid] = saved.ticks end
end
local function MarkStale()
  for _, entry in pairs(learned) do entry.stale = true end
end
-- A crit heals for half as much again, so it gives an estimate, which only
-- replaces a missing or stale amount and gives way to the next normal heal.
local function Learn(amounts, spell, amount, critical)
  local entry = amounts[spell]
  if critical then
    if entry and not entry.stale then return end
    amount = math.floor(amount * 2 / 3)
    if amount < 1 then return end
  end
  if not entry then entry = {}; amounts[spell] = entry end
  entry.amount, entry.stale = amount, critical or nil
end
-- Flash of Light lands as a separate spell without a rank (19993). It belongs
-- to the rank that was cast last.
local function LandedSpell(casts, spell)
  local spells = _G.C_Spell
  local rank = spells.GetSpellSubtext(spell)
  if rank and rank ~= "" then return spell end
  local name = spells.GetSpellName(spell)
  return name and casts[name] or spell
end
local function RememberCast(casts, spell)
  local name = spell and _G.C_Spell.GetSpellName(spell)
  if name then casts[name] = spell end
end

-- Group members keep what was learned from their heals while they stay.
local function AddMember(old, unit, subgroup)
  local guid, name = UnitGUID(unit), UnitName(unit)
  if not guid or not name then return end
  local member = old[guid] or { direct = {}, casts = {} }
  member.unit, member.name, member.subgroup = unit, name, subgroup
  membersByGUID[guid], membersByName[name] = member, member
  local _, class = UnitClass(unit)
  if HEALERS[class] and not UnitIsUnit(unit, "player") then
    membersByUnit[unit] = member
    table.insert(watched, unit)
  end
end
local function RefreshRoster()
  local old, raid = membersByGUID, GetNumRaidMembers()
  membersByUnit, membersByName, membersByGUID, watched = {}, {}, {}, {}
  if raid > 0 then
    for i = 1, raid do
      local _, _, subgroup = GetRaidRosterInfo(i)
      AddMember(old, "raid" .. i, subgroup)
    end
  else
    AddMember(old, "player", 1)
    for i = 1, GetNumPartyMembers() do AddMember(old, "party" .. i, 1) end
  end
  -- ClassicAPI filters by unit, so other casters never reach this code.
  watcher:UnregisterAllEvents()
  if watched[1] then
    watcher:RegisterUnitEvent("UNIT_SPELLCAST_START", unpack(watched))
    watcher:RegisterUnitEvent("UNIT_SPELLCAST_STOP", unpack(watched))
  end
end
local function QueueRoster()
  if rosterPending then return end
  rosterPending = true
  API.Defer(function()
    rosterPending = nil
    if P.enabled and not P.external then RefreshRoster() end
  end)
end

-- Prayer of Healing heals the subgroup of the player it is cast at, within 30
-- yards of that player. Without such a target it centers on the caster.
local function HealTargets(spell, target, caster)
  local spells = _G.C_Spell
  local center = membersByName[target] or membersByName[caster]
  local x, y, z
  if center and spells.GetSpellName(spell) == spells.GetSpellName(PRAYER_OF_HEALING) then
    x, y, z = _G.UnitPosition(center.unit)
  end
  if not x then return { target } end
  local targets = {}
  for name, member in pairs(membersByName) do
    if member.subgroup == center.subgroup and not UnitIsDeadOrGhost(member.unit) then
      local mx, my, mz = _G.UnitPosition(member.unit)
      if mx and (mx - x) ^ 2 + (my - y) ^ 2 + (mz - z) ^ 2 <= PRAYER_RADIUS_SQUARED then
        table.insert(targets, name)
      end
    end
  end
  return targets
end
local function HotTotal(unit)
  local state = hotUnits[unit]
  if not state or state.guid ~= UnitGUID(unit) then return 0 end
  local total, now = 0, GetTime()
  for _, hot in ipairs(state.entries) do if hot.expires > now then total = total + hot.amount end end
  return total
end
local function EquipmentChanged()
  if not _G.GetInventoryItemLink then return false end
  local changed = false
  for slot = 1, 19 do
    local link = GetInventoryItemLink("player", slot)
    if equipment[slot] ~= link then changed = true end
    equipment[slot] = link
  end
  local ready = equipmentReady
  equipmentReady = true
  return ready and changed
end
local function Notify(target) if P.changed then P.changed(target) end end
local function Drop(senders, sender, target)
  senders[sender] = nil
  if not next(senders) then P.pending[target] = nil end
end
local Expire
-- One timer runs for the earliest expiry. A timer that was overtaken by an
-- earlier one finds nothing due and returns.
local function WakeAt(expires)
  if wakeAt and wakeAt <= expires then return end
  wakeAt = expires
  _G.C_Timer.After(math.max(0, expires - GetTime()), Expire)
end
Expire = function()
  local now, earliest = GetTime(), nil
  if not wakeAt or now < wakeAt - .01 then return end
  wakeAt = nil
  now = now + .01
  for target, senders in pairs(P.pending) do
    local changed = false
    for sender, heal in pairs(senders) do
      if heal.expires <= now then senders[sender] = nil; changed = true
      elseif not earliest or heal.expires < earliest then earliest = heal.expires end
    end
    if not next(senders) then P.pending[target] = nil end
    if changed then Notify(target) end
  end
  for _, state in pairs(hotUnits) do
    for i = table.getn(state.entries), 1, -1 do
      local expires = state.entries[i].expires
      if expires <= now then
        table.remove(state.entries, i)
        Notify(state.name)
      elseif not earliest or expires < earliest then earliest = expires end
    end
  end
  if earliest then WakeAt(earliest) end
end
function P:HealStop(sender)
  if not sender then return end
  for target, senders in pairs(self.pending) do
    if senders[sender] then
      Drop(senders, sender, target)
      Notify(target)
    end
  end
end
-- One heal counts per sender and target, however it was noticed. The amount a
-- healer announces wins over the one observed from their casts.
function P:Heal(sender, target, amount, milliseconds, observed)
  amount, milliseconds = tonumber(amount), tonumber(milliseconds)
  if not self.enabled or self.external or not sender or not target or target == "" or not amount or not milliseconds
    or amount <= 0 or amount > 10000000 or milliseconds <= 0 or milliseconds > 600000 then return end
  local now = GetTime()
  local expires = now + milliseconds / 1000
  for name, senders in pairs(self.pending) do
    local heal = senders[sender]
    if heal and now - heal.began > SAME_CAST then
      Drop(senders, sender, name)
      if name ~= target then Notify(name) end
    end
  end
  local senders = self.pending[target]
  if not senders then senders = {}; self.pending[target] = senders end
  if observed and senders[sender] and not senders[sender].observed then return end
  senders[sender] = { amount = amount, expires = expires, began = now, observed = observed }
  Notify(target)
  WakeAt(expires)
end
function P:HealDelay(sender, milliseconds)
  for name, senders in pairs(self.pending) do
    local heal = senders[sender]
    if heal then heal.expires = heal.expires + milliseconds / 1000; Notify(name) end
  end
end
function P:UnitGetIncomingHeals(unit)
  if not self.enabled or not UnitExists(unit) or UnitIsDeadOrGhost(unit) then return 0 end
  if self.external then
    local guid = UnitGUID(unit)
    local amount = guid and self.external.GetIncomingHealing(guid)
    return type(amount) == "number" and amount > 0 and amount or 0
  end
  local senders = self.pending[UnitName(unit)]
  local sum, now = HotTotal(unit), GetTime()
  if senders then
    for _, heal in pairs(senders) do if heal.expires > now then sum = sum + heal.amount end end
  end
  return sum
end
local function RefreshHots(unit)
  if unit ~= "player" and unit ~= "target" then return end
  local state = hotUnits[unit]
  if not state then state = {entries={}}; hotUnits[unit] = state end
  state.guid, state.name = UnitGUID(unit), UnitName(unit)
  local auras, count, now = _G.C_UnitAuras, 0, GetTime()
  if auras and UnitExists(unit) and not UnitIsDeadOrGhost(unit) and UnitCanAssist("player", unit) then
    for index = 1, 48 do
      local name, duration, expires, source, spell, guid
      if type(auras.UnitBuff) == "function" then
        local n, _, _, _, d, e, s, _, _, id = auras.UnitBuff(unit, index)
        name, duration, expires, source, spell = n, d, e, s, id
        guid = source and UnitGUID(source)
      end
      if (not name or not guid) and type(auras.GetAuraDataByIndex) == "function" then
        local aura = auras.GetAuraDataByIndex(unit, index, "HELPFUL")
        if aura then
          name, duration, expires, spell = aura.name, aura.duration, aura.expirationTime, aura.spellId
          guid = aura.sourceGUID or (aura.sourceUnit and UnitGUID(aura.sourceUnit))
        end
      end
      if not name then break end
      local byCaster = guid and hotAmounts[guid]
      local amount = byCaster and byCaster[spell]
      if amount and expires and expires > now then
        count = count + 1
        local hot = state.entries[count] or {}
        state.entries[count] = hot
        hot.amount, hot.expires = amount, expires
        WakeAt(expires)
      end
    end
  end
  for index = table.getn(state.entries), count+1, -1 do state.entries[index] = nil end
  -- Lua 5.0 caches the length used by table.remove; direct slot reuse must
  -- update it explicitly, or an expired/refreshed HoT can leave stale entries.
  table.setn(state.entries, count)
  Notify(state.name)
end
local function StopListening()
  if not driver then return end
  driver:UnregisterAllEvents()
  watcher:UnregisterAllEvents()
end
local function TryShared()
  local shared = _G.PTHealPredict
  if type(shared) ~= "table" or type(shared.GetIncomingHealing) ~= "function"
    or type(shared.HookUpdates) ~= "function" then return false end
  -- Puppeteer uses SuperWoW GUIDs; never hand it incompatible identifiers.
  local _, guid = UnitExists("player")
  if not guid or guid ~= UnitGUID("player") then return false end
  P.external, P.source = shared, "Puppeteer"
  learned, activeGUID, sentGUID, sentTarget, sentSpell = nil, nil, nil, nil, nil
  StopListening()
  for name in pairs(P.pending) do P.pending[name] = nil end
  hotUnits, hotAmounts = {}, {}
  if not sharedHooks[shared] then
    shared.HookUpdates(function(changedGUID)
      if not P.enabled or P.external ~= shared then return end
      for _, unit in ipairs(trackedUnits) do
        if UnitGUID(unit) == changedGUID then Notify(UnitName(unit)) end
      end
    end)
    sharedHooks[shared] = true
  end
  Notify(UnitName("player")); Notify(UnitName("target"))
  return true
end
local function Broadcast(message)
  if _G.AceLibrary and AceLibrary.HasInstance and AceLibrary:HasInstance("HealComm-1.0") then return end
  local channel = GetNumRaidMembers() > 0 and "RAID" or GetNumPartyMembers() > 0 and "PARTY"
  if channel then SendAddonMessage("HealComm", message, channel) end
end
local function StopOwn(guid)
  if guid and activeGUID and guid ~= activeGUID then return end
  P:HealStop(player)
  if activeGUID then Broadcast("Healstop") end
  activeGUID = nil
end
local function CastTime(unit)
  local name, _, _, startTime, endTime = API.UnitCastingInfo(unit)
  if not name or not startTime or not endTime then return end
  local remaining = endTime - GetTime() * 1000
  if remaining > 0 then return remaining, endTime end
end
local function StartOwn()
  local entry = sentSpell and learned[sentSpell]
  local remaining, endTime = CastTime("player")
  if not entry or not remaining then return end
  activeGUID, activeEnd = sentGUID, endTime
  P:HealStop(player)
  for _, target in ipairs(HealTargets(sentSpell, sentTarget or player, player)) do
    P:Heal(player, target, entry.amount, remaining)
    Broadcast("Heal/" .. target .. "/" .. entry.amount .. "/" .. math.floor(remaining) .. "/")
  end
end
local function DelayOwn()
  local _, endTime = CastTime("player")
  if not endTime or endTime <= activeEnd then return end
  local step = math.floor(endTime - activeEnd)
  activeEnd = endTime
  P:HealDelay(player, step)
  Broadcast("Healdelay/" .. step .. "/")
end
-- Healers without a healing addon announce nothing, so their casts are read
-- directly once one of their heals has shown the amount.
local function OnMemberCast()
  local member, guid, spell = membersByUnit[arg1], arg2, arg3
  if not member then return end
  if event == "UNIT_SPELLCAST_START" then
    member.cast = guid
    RememberCast(member.casts, spell)
    local entry, remaining = member.direct[spell], CastTime(member.unit)
    if not entry or not remaining then return end
    local target = _G.UnitSpellTargetName(member.unit) or member.name
    for _, name in ipairs(HealTargets(spell, target, member.name)) do
      P:Heal(member.name, name, entry.amount, remaining, true)
    end
  elseif member.cast and guid == member.cast then
    member.cast = nil
    P:HealStop(member.name)
  end
end
function P:ParseComm(sender, message)
  -- Own messages come back too, and by then may belong to an earlier cast.
  if type(sender) ~= "string" or type(message) ~= "string" or sender == player then return end
  if message == "Healstop" or message == "HealStop" or message == "GrpHealstop" or message == "001F" then
    self:HealStop(sender)
    return
  end
  local _, _, target, amount, duration = string.find(message, "^Heal/([^/]+)/(%d+)/(%d+)/$")
  if target then self:Heal(sender, target, amount, duration); return end
  local _, _, total, length, names = string.find(message, "^GrpHeal/(%d+)/(%d+)/(.+)$")
  if total then
    for name in string.gfind(names, "[^/]+") do self:Heal(sender, name, total, length) end
    return
  end
  local _, _, delay = string.find(message, "^Healdelay/(%d+)/$")
  if not delay then _, _, delay = string.find(message, "^GrpHealdelay/(%d+)/$") end
  delay = tonumber(delay)
  if delay and delay <= 60000 then self:HealDelay(sender, delay) end
end
local function Reset()
  for target in pairs(P.pending) do P.pending[target] = nil; Notify(target) end
  for unit, state in pairs(hotUnits) do hotUnits[unit] = nil; Notify(state.name) end
  activeGUID, sentGUID, sentTarget, sentSpell = nil, nil, nil, nil
end
local function OnCombatHeal()
  local source, target, spell, amount = arg4, arg8, arg12, tonumber(arg15)
  local critical = arg18 == true or arg18 == 1
  if not source or not spell or not amount or amount <= 0 then return end
  local guid = UnitGUID("player")
  if arg2 == "SPELL_HEAL" then
    local member = membersByGUID[source]
    if source == guid then Learn(learned, LandedSpell(castSpells, spell), amount, critical)
    elseif member then Learn(member.direct, LandedSpell(member.casts, spell), amount, critical) end
    return
  end
  -- Learn only ticks landing on one of the two displayed units. Keep direct
  -- and periodic amounts separate (Regrowth uses both).
  local onPlayer, onTarget = target == guid, target == UnitGUID("target")
  if critical or not target or not onPlayer and not onTarget then return end
  local amounts = hotAmounts[source] or {}
  hotAmounts[source] = amounts
  amounts[spell] = amount
  if onPlayer then RefreshHots("player") end
  if onTarget then RefreshHots("target") end
end
local function OnEvent()
  if event == "COMBAT_LOG_EVENT_UNFILTERED" then
    if arg2 == "SPELL_HEAL" or arg2 == "SPELL_PERIODIC_HEAL" then OnCombatHeal() end
  elseif event == "ADDON_LOADED" then
    TryShared()
  elseif event == "UNIT_AURA" then
    RefreshHots(arg1)
  elseif event == "PLAYER_TARGET_CHANGED" then
    RefreshHots("target")
  elseif event == "CHAT_MSG_ADDON" then
    if arg1 == "HealComm" and (arg3 == "PARTY" or arg3 == "RAID" or arg3 == "BATTLEGROUND") then P:ParseComm(arg4, arg2) end
  elseif event == "PARTY_MEMBERS_CHANGED" or event == "RAID_ROSTER_UPDATE" then
    QueueRoster()
  elseif event == "PLAYER_ENTERING_WORLD" then
    if TryShared() then return end
    player = UnitName("player"); Reset()
    LoadLearned()
    RefreshRoster()
    if EquipmentChanged() then MarkStale() end
    RefreshHots("player"); RefreshHots("target")
  elseif event == "UNIT_INVENTORY_CHANGED" or event == "PLAYER_LEVEL_UP" or event == "CHARACTER_POINTS_CHANGED" then
    if event ~= "UNIT_INVENTORY_CHANGED" or (arg1 == "player" and EquipmentChanged()) then
      MarkStale()
    end
  elseif arg1 == "player" then
    if event == "UNIT_SPELLCAST_SENT" then
      sentTarget = arg2 and arg2 ~= "" and (UnitExists(arg2) and UnitName(arg2) or arg2) or player
      sentGUID, sentSpell = arg3, arg4
    elseif event == "UNIT_SPELLCAST_START" then
      RememberCast(castSpells, arg3)
      if arg2 == sentGUID then StartOwn() end
    elseif event == "UNIT_SPELLCAST_DELAYED" then
      if activeGUID and arg2 == activeGUID then DelayOwn() end
    elseif event == "UNIT_SPELLCAST_STOP" or event == "UNIT_SPELLCAST_FAILED"
      or event == "UNIT_SPELLCAST_INTERRUPTED" or event == "UNIT_SPELLCAST_SUCCEEDED" then StopOwn(arg2) end
  end
end
function P:Enable()
  if self.enabled then return end
  self.enabled = true
  if TryShared() then return end
  self.source = "ClassicAPI + HealComm"
  player = UnitName("player")
  LoadLearned()
  MarkStale()
  EquipmentChanged()
  driver = driver or CreateFrame("Frame")
  driver:SetScript("OnEvent", OnEvent)
  watcher = watcher or CreateFrame("Frame")
  watcher:SetScript("OnEvent", OnMemberCast)
  RefreshRoster()
  driver:RegisterEvent("PLAYER_ENTERING_WORLD")
  driver:RegisterEvent("PARTY_MEMBERS_CHANGED")
  driver:RegisterEvent("RAID_ROSTER_UPDATE")
  driver:RegisterEvent("ADDON_LOADED")
  driver:RegisterEvent("PLAYER_TARGET_CHANGED")
  API.RegisterUnitEvent(driver,"UNIT_AURA","player","target")
  driver:RegisterEvent("CHAT_MSG_ADDON")
  driver:RegisterEvent("UNIT_INVENTORY_CHANGED")
  -- Form changes can produce SPELLS_CHANGED without changing any heal amount.
  -- New spell ranks have separate spell IDs and learn independently.
  driver:RegisterEvent("PLAYER_LEVEL_UP")
  driver:RegisterEvent("CHARACTER_POINTS_CHANGED")
  local native = {"UNIT_SPELLCAST_SENT", "UNIT_SPELLCAST_START", "UNIT_SPELLCAST_DELAYED",
    "UNIT_SPELLCAST_STOP", "UNIT_SPELLCAST_SUCCEEDED", "UNIT_SPELLCAST_FAILED", "UNIT_SPELLCAST_INTERRUPTED"}
  for _, name in ipairs(native) do API.RegisterUnitEvent(driver, name, "player") end
  driver:RegisterEvent("COMBAT_LOG_EVENT_UNFILTERED")
  RefreshHots("player"); RefreshHots("target")
end
function P:Disable()
  self.enabled = false
  self.external = nil
  StopListening()
  Reset()
end
