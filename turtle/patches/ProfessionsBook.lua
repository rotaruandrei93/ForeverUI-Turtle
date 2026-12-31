<<<<
local SECONDARY_PROFESSIONS = { "cooking", "fishing", "firstaid" }
====
local SECONDARY_PROFESSIONS = { "cooking", "fishing", "firstaid" }

-- 1.12 gives no spell its number, so everything goes by name: English, or the client's own
-- language where SuperWoW can read a spell by its number
local function spellName(id, english)
	return SpellInfo and id > 0 and SpellInfo(id) or english
end
PROFESSIONS.inscription = nil
for key, m in pairs({
	alchemy = { 2259, "Alchemy" },
	blacksmithing = { 2018, "Blacksmithing" },
	engineering = { 4036, "Engineering" },
	leatherworking = { 2108, "Leatherworking" },
	skinning = { 8613, "Skinning" },
	tailoring = { 3908, "Tailoring" },
	fishing = { 7620, "Fishing" },
	firstaid = { 3273, "First Aid" },
	enchanting = { 7411, "Enchanting" },
	herbalism = { 9134, "Herbalism" },
	jewelcrafting = { 0, "Jewelcrafting" },
	mining = { 2575, "Mining" },
	cooking = { 2550, "Cooking" },
}) do
	PROFESSIONS[key].name = spellName(m[1], m[2])
end
>>>>
<<<<
local SPELLS = {
....
	firstaid = { { 3273, 3274, 7924, 10846, 27028, 45542 } },
}
====
local SPELLS = {
	alchemy = { { spellName(2259, "Alchemy") } },
	blacksmithing = { { spellName(2018, "Blacksmithing") } },
	engineering = { { spellName(4036, "Engineering") } },
	leatherworking = { { spellName(2108, "Leatherworking") } },
	skinning = { { spellName(8613, "Skinning") } },
	tailoring = { { spellName(3908, "Tailoring") } },
	fishing = { { spellName(7620, "Fishing") } },
	firstaid = { { spellName(3273, "First Aid") } },
	enchanting = { { spellName(7411, "Enchanting") }, { spellName(13262, "Disenchant") } },
	herbalism = { { spellName(2383, "Find Herbs") } },
	jewelcrafting = { { spellName(0, "Jewelcrafting") } },
	mining = { { spellName(2656, "Smelting") }, { spellName(2580, "Find Minerals") } },
	cooking = { { spellName(2550, "Cooking") }, { spellName(818, "Basic Campfire") } },
}
>>>>
<<<<
		local name = GetSpellInfo(m.name)
====
		local name = m.name
>>>>
<<<<
			local link = GetSpellLink(slot, BOOKTYPE_SPELL)
			local id = link and tonumber(string.match(link, "spell:(%d+)"))
			if id and not cells[id] then cells[id] = slot end
====
			-- ranks come in rising order: the last one stays
			local name = GetSpellName(slot, BOOKTYPE_SPELL)
			if name then cells[name] = slot end
>>>>
<<<<
	c.absentTitle:SetText(GetSpellInfo(PROFESSIONS[key].name) or "")
====
	c.absentTitle:SetText(PROFESSIONS[key].name)
>>>>
<<<<
	PB.book = f
	return f
====
	-- 1.12 reads a panel's place in this table only; without it the window stays at the very edge
	UIPanelWindows["ForeverUIProfessionsBook"] = PANEL
	PB.book = f
	-- as large as the window of a profession, which takes its place
	ForeverUI.WindowFit("ForeverUIProfessionsBook")
	return f
>>>>
<<<<
	c.backgroundAtlas = name
====
	c.backgroundAtlas = name
	ForeverUI.ThemeWindows.Panel(c)
>>>>
<<<<
	local top, uiTop = frame:GetTop(), UIParent:GetTop()
	if not cx or not ux or not top or not uiTop then return end
	return cx - ux, top - uiTop
end
====
	local top, uiTop = frame:GetTop(), UIParent:GetTop()
	if not cx or not ux or not top or not uiTop then return end
	-- (a window has a size of its own: its numbers are not the screen's)
	local k = frame:GetEffectiveScale() / UIParent:GetEffectiveScale()
	return cx * k - ux, top * k - uiTop
end
-- x, y in the screen's units
local function dropAt(frame, x, y)
	local k = frame:GetEffectiveScale() / UIParent:GetEffectiveScale()
	frame:ClearAllPoints()
	frame:SetPoint("TOP", UIParent, "TOP", x / k, y / k)
end
>>>>
<<<<
	f:ClearAllPoints()
	f:SetPoint("TOP", UIParent, "TOP", p.x, p.y)
====
	dropAt(f, p.x, p.y)
>>>>
<<<<
			f:ClearAllPoints()
			f:SetPoint("TOP", UIParent, "TOP", x, y)
====
			dropAt(f, x, y)
>>>>
<<<<
		PB.Update()
		PlaySound("igSpellBookOpen")
====
		PB.Update()
		if ForeverUI.Professions and ForeverUI.Professions.Warm then ForeverUI.Professions.Warm(self) end
		PlaySound("igSpellBookOpen")
>>>>
