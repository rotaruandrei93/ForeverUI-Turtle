<<<<
        place(frame, "Pet")
====
        place("pet", "Pet")
>>>>
<<<<
    -- Only the agility part of crit: 3.3.5 has no pet crit API.
....
        value = string.format("%.2f%%", critChance),
    }

    return rows
end
====
    rows[#rows + 1] = {
        name = (string.gsub(DEFENSE_COLON, ":%s*$", "")),
        value = readFromClient("PetDefenseFrame", PaperDollFrame_SetDefense) or "",
    }
    return rows
end

-- What 1.12 shows of a hunter's pet: loyalty, experience, training points
local function readTraining()
    local rows = {}
    local _, canGainXP = HasPetUI()
    if not canGainXP then
        return rows
    end
    local loyalty = GetPetLoyalty()
    if loyalty then
        rows[#rows + 1] = { name = LOYALTY or "Loyalty", value = loyalty }
    end
    local xp, nextXP = GetPetExperience()
    if xp and nextXP and nextXP > 0 then
        rows[#rows + 1] = { name = XP, value = xp .. " / " .. nextXP }
    end
    local total, spent = GetPetTrainingPoints()
    rows[#rows + 1] = { name = (string.gsub(TRAINING_POINTS, ":%s*$", "")),
        value = tostring((total or 0) - (spent or 0)) }
    return rows
end

local function readAttributes()
    local rows = {}
    for i = 1, NUM_PET_STATS or 5 do
        local _, value = UnitStat("pet", i)
        rows[#rows + 1] = { name = _G["SPELL_STAT" .. (i - 1) .. "_NAME"], value = tostring(value or 0) }
    end
    return rows
end
>>>>
<<<<
        { name = GENERAL, rows = readGeneral() },
        { name = L.PETTAB_RESISTANCES, icons = true },
    }
====
        { name = GENERAL, rows = readGeneral() },
        { name = STATS or "Attributes", rows = readAttributes() },
        { name = L.PETTAB_RESISTANCES, icons = true },
    }
    local training = readTraining()
    if #training > 0 then
        table.insert(blocks, 1, { name = PET, rows = training })
    end
>>>>
<<<<
local LEFT_PANE_W, LEFT_PANE_H = 398, 464
====
local LEFT_PANE_W, LEFT_PANE_H = 398, 524
>>>>
