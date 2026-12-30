<<<<
-- Group of a spell name: { flyout, order of the name in the group }. byName is built once;
====
-- 1.12 gives no name for a spell id, so the groups list their spells by their English names, one
-- line per group in the order above. In another language spells simply stay ungrouped.
local GROUP_NAMES = {
	{ "Portal: Stormwind", "Portal: Ironforge", "Portal: Darnassus", "Portal: Theramore", "Portal: Alah'Thalas" },
	{ "Portal: Orgrimmar", "Portal: Thunder Bluff", "Portal: Undercity", "Portal: Stonard" },
	{ "Teleport: Stormwind", "Teleport: Ironforge", "Teleport: Darnassus", "Teleport: Theramore", "Teleport: Alah'Thalas", "Teleport: Moonglade" },
	{ "Teleport: Orgrimmar", "Teleport: Thunder Bluff", "Teleport: Undercity", "Teleport: Stonard", "Teleport: Moonglade" },
	{ "Aspect of the Monkey", "Aspect of the Hawk", "Aspect of the Cheetah", "Aspect of the Beast", "Aspect of the Pack", "Aspect of the Wild", "Aspect of the Wolf" },
	{ "Summon Imp", "Summon Voidwalker", "Summon Succubus", "Summon Felhunter", "Summon Felguard" },
	{ "Firebolt", "Blood Pact", "Fire Shield", "Phase Shift" },
	{ "Bear Form", "Dire Bear Form", "Aquatic Form", "Cat Form", "Travel Form", "Moonkin Form", "Tree of Life Form" },
	{ "Blessing of Kings", "Blessing of Might", "Blessing of Wisdom", "Blessing of Light", "Blessing of Sanctuary", "Blessing of Salvation" },
	{ "Call Pet", "Revive Pet", "Feed Pet", "Dismiss Pet", "Tame Beast", "Beast Lore", "Beast Training" },
	{ "Track Beasts", "Track Demons", "Track Dragonkin", "Track Elementals", "Track Giants", "Track Hidden", "Track Humanoids", "Track Undead" },
	{ "Battle Stance", "Defensive Stance", "Berserker Stance" },
	{ "Devotion Aura", "Retribution Aura", "Concentration Aura", "Sanctity Aura", "Frost Resistance Aura", "Fire Resistance Aura", "Shadow Resistance Aura" },
	{ "Greater Blessing of Kings", "Greater Blessing of Salvation", "Greater Blessing of Might", "Greater Blessing of Wisdom", "Greater Blessing of Light", "Greater Blessing of Sanctuary" },
	{ "Blessing of Protection", "Blessing of Freedom", "Blessing of Sacrifice", "Hand of Protection", "Hand of Freedom", "Hand of Sacrifice" },
	{ "Seal of Righteousness", "Seal of the Crusader", "Seal of Justice", "Seal of Light", "Seal of Wisdom", "Seal of Command" },
	{ "Judgement" },
}

-- Group of a spell name: { flyout, order of the name in the group }. byName is built once;
>>>>
<<<<
		for _, v in ipairs(FLYOUTS) do
			local order, seen = 0, {}
			for _, id in ipairs(v.spells) do
				local n = GetSpellInfo(id)
				if n and not seen[n] then
====
		for g, v in ipairs(FLYOUTS) do
			local order, seen = 0, {}
			for _, n in ipairs(GROUP_NAMES[g]) do
				if n and not seen[n] then
>>>>
<<<<
	-- SpellButton_OnModifiedClick: the spell link. A group opens through the secure snippet
	-- wrapped around OnClick (OPEN).
	b:SetScript("PostClick", function(self, mouse)
		local spell = c.spell
		if spell and not spell.flyout and IsModifiedClick("CHATLINK") then
			local link = GetSpellLink(spell.slot, spell.book)
			if link then ChatEdit_InsertLink(link) end
		end
	end)
	c.button = b
====
	b:SetScript("OnClick", function(self, mouse)
		local spell = c.spell
		if not spell then return end
		if spell.flyout then
			S.toggleFlyout(self, n, spell.fk)
		else
			S.useSpell(spell, mouse)
		end
	end)
	c.button = b
>>>>
<<<<
-- "Name(Rank N)": what SecureActionButton passes to CastSpellByName
====
-- SpellButton_OnClick of 1.12: shift writes the spell in the open macro (or in the chat line),
-- the right button switches a pet spell's autocast, anything else casts
function S.useSpell(spell, mouse)
	if IsShiftKeyDown() then
		if MacroFrame and MacroFrame:IsVisible() and MacroFrame_AddMacroLine then
			MacroFrame_AddMacroLine(SLASH_CAST1 .. " " .. S.spellText(spell))
		elseif ChatFrameEditBox and ChatFrameEditBox:IsVisible() then
			ChatFrameEditBox:Insert(spell.name)
		elseif not spell.passive then
			PickupSpell(spell.slot, spell.book)
		end
	elseif spell.passive then
		return
	elseif spell.pet and mouse == "RightButton" then
		ToggleSpellAutocast(spell.slot, spell.book)
	else
		CastSpell(spell.slot, spell.book)
	end
end

-- "Name(Rank N)": what a macro passes to CastSpellByName
>>>>
<<<<
	b:SetScript("PostClick", function(self)
		if self.spell and IsModifiedClick("CHATLINK") then
			local link = GetSpellLink(self.spell.slot, self.spell.book)
			if link then ChatEdit_InsertLink(link) end
		end
	end)
	return b
====
	b:SetScript("OnClick", function(self, mouse)
		if not self.spell then return end
		S.useSpell(self.spell, mouse)
		if not IsShiftKeyDown() then S.flyout:Hide() end
	end)
	return b
>>>>
<<<<
	size:SetAttribute("_onclick", [==[ self:GetFrameRef("ctrl"):SetAttribute("size", 1) ]==])
====
	size:SetScript("OnClick", function() S.command("size", 1) end)
>>>>
<<<<
		b:SetAttribute("_onclick", ([[ self:GetFrameRef("ctrl"):SetAttribute("rotate", %d) ]]):format(f[3]))
====
		local direction = f[3]
		b:SetScript("OnClick", function() S.command("rotate", direction) end)
>>>>
<<<<
	content:SetAttribute("_onmousewheel", [[ self:GetFrameRef("ctrl"):SetAttribute("rotate", -delta) ]])
====
	content:SetScript("OnMouseWheel", function(self, delta) S.command("rotate", -delta) end)
	content:HookScript("OnHide", function() S.flyout:Hide() end)
>>>>
<<<<
	S.createController(book)

====
	S.createController()

>>>>
<<<<
		l:SetAttribute("_onclick", [==[ self:GetFrameRef("ctrl"):SetAttribute("setting", self:GetID()) ]==])
====
		local bit = r.bit
		l:SetScript("OnClick", function() S.command("setting", bit) end)
>>>>
<<<<
	b:SetFrameRef("list", list)
	b:SetAttribute("_onclick", ([==[
....
	]==]):format(MENU.pending))
====
	b:SetScript("OnClick", function()
		if list:IsShown() then list:Hide() else list:Show() end
	end)
	local away = 0
	list:SetScript("OnUpdate", function(self, elapsed)
		away = (MouseIsOver(self) or MouseIsOver(b)) and 0 or away + elapsed
		if away > MENU.pending then
			away = 0
			self:Hide()
		end
	end)
>>>>
<<<<
	b:SetFrameRef("ctrl", S.ctrl)
	b:SetAttribute("_onclick", [[ self:GetFrameRef("ctrl"):SetAttribute("category", self:GetID()) ]])
	S.ctrl:SetFrameRef("o" .. n, b)
	S.ctrl:Execute(("TABS[%d] = self:GetFrameRef(\"o%d\")"):format(n, n))
====
	b:SetScript("OnClick", function() S.command("category", n) end)
>>>>
<<<<
function S.choose(index)
	if InCombatLockdown() or not S.ctrl then return end
	S.ctrl:SetAttribute("category", index)
end
====
function S.choose(index)
	S.command("category", index)
end
>>>>
<<<<
function S.rotate(direction)
	if InCombatLockdown() or not S.ctrl then return end
	S.ctrl:SetAttribute("rotate", direction)
end

-- The controller. Its restricted environment holds the published data (D: cells of each
....
-- Small flyout buttons: as many as the largest group, created out of combat, each known to
====
function S.rotate(direction)
	S.command("rotate", direction)
end

-- The controller, in plain Lua: 1.12 has no protected frames, so no code needs to be handed to
-- the client before a fight.
local function pageCount(category)
	local mode = settings().reduced and 1 or 2
	local np = S.np and S.np[S.reg] and S.np[S.reg][mode]
	return np and np[category]
end

-- Two pages or one: widths and the right view
local function layout()
	if settings().reduced then
		S.book:SetWidth(G.compactWidth)
		S.pages:SetWidth(G.reducedBookW)
		S.views[2]:Hide()
	else
		S.book:SetWidth(G.width)
		S.pages:SetWidth(G.bookW)
		S.views[2]:Show()
	end
end

-- Places the cells of the current page and shows its contents
local function display()
	local e = S.state
	local mode = settings().reduced and 1 or 2
	S.flyout:Hide()
	local pages = S.pageData[S.reg][mode][e.category]
	local data = pages and pages[e.page]
	for k, c in ipairs(S.cells) do
		local at = data and data.places[k]
		if at then
			c:ClearAllPoints()
			c:SetPoint("TOPLEFT", c:GetParent(), "TOPLEFT", at[1], at[2])
			c:Show()
		else
			c:Hide()
		end
	end
	for i, b in ipairs(S.tabs.buttons) do
		if i == e.category then b:Disable() else b:Enable() end
	end
	for _, l in ipairs(S.settingsList.rows) do
		if e.category == 0 and l.setting.bit ~= 4 then l:Disable() else l:Enable() end
	end
	if e.page > 1 then S.pager.prev:Enable() else S.pager.prev:Disable() end
	if e.page < (pageCount(e.category) or 1) then S.pager.nextPage:Enable() else S.pager.nextPage:Disable() end
	S.updateVisuals(e.category, e.page, mode, S.reg)
end

-- name: "category", "rotate", "size", "clear" or "setting"
function S.command(name, value)
	local e = S.state
	if not S.pageData then return end
	if name == "category" then
		if value >= 0 and pageCount(value) then
			e.category, e.page = value, 1
			display()
		end
	elseif name == "rotate" then
		local p = e.page + value
		if p >= 1 and p <= (pageCount(e.category) or 1) then
			e.page = p
			display()
		end
	elseif name == "size" then
		if settings().reduced then
			settings().reduced = nil
			e.page = math.ceil(e.page / 2)
		else
			settings().reduced = true
			e.page = e.page * 2 - 1
		end
		e.page = math.min(e.page, pageCount(e.category) or 1)
		layout()
		display()
	elseif name == "clear" then
		if e.category == 0 then
			e.category, e.page = 1, 1
			display()
		end
	elseif name == "setting" then
		if value == 1 then
			settings().hidePassives = not settings().hidePassives or nil
		elseif value == 2 then
			settings().noFlyouts = not settings().noFlyouts or nil
		else
			SetCVar("ShowAllSpellRanks", GetCVar("ShowAllSpellRanks") == "1" and "0" or "1")
		end
		S.update()
	end
end

-- SpellFlyoutMixin:Toggle: the same group closes the menu, another moves it
function S.toggleFlyout(button, k, fk)
	local flyout = S.flyout
	local members = S.flyoutData and S.flyoutData[fk]
	if not members then return end
	if S.openFlyout == button and flyout:IsShown() then
		flyout:Hide()
		return
	end
	for i, p in ipairs(flyout.buttons) do
		if i <= #members then p:Show() else p:Hide() end
	end
	flyout:SetWidth(G.flyoutStart + G.flyoutEnd - G.flyoutGap + #members * (G.smallSide + G.flyoutGap))
	flyout:ClearAllPoints()
	flyout:SetPoint("LEFT", button, "RIGHT", G.flyoutOffset, 0)
	flyout:Show()
	S.flyoutOpenedBy(k, fk)
end

function S.createController()
	S.reg = 0
end

-- Small flyout buttons: as many as the largest group, created out of combat, each known to
>>>>
<<<<
	local flyout, ctrl = S.flyout, S.ctrl
	for i = #flyout.buttons + 1, n do
		local p = createSmallButton(flyout, i)
		flyout.buttons[i] = p
		ctrl:SetFrameRef("p" .. i, p)
		ctrl:WrapScript(p, "OnClick", SMALL_PRE, SMALL_POST)
		ctrl:Execute(("SMALL[%d] = self:GetFrameRef(\"p%d\") NUM_SMALL = %d"):format(i, i, i))
	end
end

-- quoted string for a secure snippet
local function q(text)
	return string.format("%q", text or "")
end
====
	local flyout = S.flyout
	for i = #flyout.buttons + 1, n do
		flyout.buttons[i] = createSmallButton(flyout, i)
	end
end
>>>>
<<<<
		local empty = true
		for r = 0, 7 do
			local g = search.groups(cats, { passives = r % 2 == 1, flyouts = true,
				ranks = math.floor(r / 4) % 2 == 1 })
			searchGroups[r] = g
			if #g > 0 then empty = false end
		end
		if empty then
			search.quit()
			searchGroups = {}
		end
	end
	if e.category == 0 and not searchGroups[0] then e.category = 1 end
	layoutTabs(cats)
	local mode = settings().reduced and 1 or 2
	local current = currentOptions()
	local reg = (current.passives and 1 or 0) + (current.flyouts and 2 or 0) + (current.ranks and 4 or 0)
====
		local o = currentOptions()
		local g = search.groups(cats, { passives = o.passives, flyouts = true, ranks = o.ranks })
		if #g > 0 then
			searchGroups[0] = g
		else
			search.quit()
		end
	end
	if e.category == 0 and not searchGroups[0] then e.category = 1 end
	layoutTabs(cats)
	local mode = settings().reduced and 1 or 2
	local current = currentOptions()
	local reg = (current.passives and 1 or 0) + (current.flyouts and 2 or 0) + (current.ranks and 4 or 0)
	S.reg = reg
>>>>
<<<<
	local code = { "wipe(D) wipe(NUM_PAGES) wipe(V)" }
	local largest = 0
	for r = 0, 7 do
		local opts = { passives = r % 2 == 1, flyouts = math.floor(r / 2) % 2 == 1, ranks = math.floor(r / 4) % 2 == 1 }
		S.pageData[r], S.np[r] = { {}, {} }, { {}, {} }
		-- category 0: search results for this settings set
		local g = searchGroups[r]
====
	local largest = 0
	-- the current settings only: another set is laid out when it is chosen
	for r = reg, reg do
		local opts = current
		S.pageData[r], S.np[r] = { {}, {} }, { {}, {} }
		-- category 0: search results
		local g = searchGroups[0]
>>>>
<<<<
			table.insert(code, ('NUM_PAGES["%d:%d:%d"] = %d'):format(r, perPage, ci, nPages))
====
>>>>
<<<<
				local data = { headers = {}, cells = {} }
				S.pageData[r][perPage][ci][page] = data
				local entries = {}
====
				local data = { headers = {}, cells = {}, places = {} }
				S.pageData[r][perPage][ci][page] = data
>>>>
<<<<
								local texts = {}
								for _, m in ipairs(spell.members) do table.insert(texts, q(S.spellText(m))) end
								table.insert(code, ("V[%d] = newtable(%s)"):format(spell.fk, table.concat(texts, ", ")))
								largest = math.max(largest, #spell.members)
							end
							local castable = not (spell.passive or spell.flyout)
....
								spell.fk or 0, bookSlot, q(bookSlot > 0 and spell.book or "")))
						end
					end
				end
				table.insert(code, ('D["%d:%d:%d:%d"] = newtable(%s)'):format(r, perPage, ci, page, table.concat(entries, ", ")))
			end
====
								largest = math.max(largest, #spell.members)
							end
							data.places[k] = { (el.column - 1) * (G.cellW + G.gapX), -el.y }
						end
					end
				end
			end
>>>>
<<<<
	if e.page > S.np[reg][mode][e.category] then e.page = S.np[reg][mode][e.category] end
....
		:format(#cats, e.category, e.page, mode, reg))
end
====
	if e.page > S.np[reg][mode][e.category] then e.page = S.np[reg][mode][e.category] end
	layout()
	display()
end
>>>>
<<<<
	title:SetPoint("TOP", banner, "TOP", 0, -5)
====
	-- the middle of the window, not of the room between the portrait and the close button
	title:SetPoint("TOP", banner, "TOP", -(G.titleX1 + G.titleX2) / 2, -4.5)
>>>>
<<<<
-- Out of combat: lay out each category, publish it to the controller, then show the current
====
-- for the ranks of one spell (SpellRanks.lua)
S.smallButtons = ensureSmallButtons

-- Out of combat: lay out each category, publish it to the controller, then show the current
>>>>
