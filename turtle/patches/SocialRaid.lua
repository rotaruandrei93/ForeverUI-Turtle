<<<<
	ready = "Interface" .. SEP .. "RaidFrame" .. SEP .. "ReadyCheck-Ready",
	notReady = "Interface" .. SEP .. "RaidFrame" .. SEP .. "ReadyCheck-NotReady",
	pending = "Interface" .. SEP .. "RaidFrame" .. SEP .. "ReadyCheck-Waiting",
====
>>>>
<<<<
			local role, masterLooter = select(10, GetRaidRosterInfo(i))
			local list = {}
====
			local role, masterLooter
			local list = {}
>>>>
<<<<
	for _, file in ipairs(CLASS_SORT_ORDER or {}) do
		local c = CLASS_ICON_TCOORDS and CLASS_ICON_TCOORDS[file]
		l[#l + 1] = { file = file, icon = P.classes, coords = c,
			name = (LOCALIZED_CLASS_NAMES_MALE and LOCALIZED_CLASS_NAMES_MALE[file]) or file }
	end
	l[#l + 1] = { file = "PETS", icon = P.pets, name = txt("PETS") }
	l[#l + 1] = { file = "MAINTANK", icon = P.mt, name = txt("MAINTANK") }
	l[#l + 1] = { file = "MAINASSIST", icon = P.ma, name = txt("MAINASSIST") }
	return l
====
	for _, file in ipairs(CLASS_SORT_ORDER or {}) do
		local c = CLASS_ICON_TCOORDS and CLASS_ICON_TCOORDS[file]
		l[#l + 1] = { file = file, icon = P.classes, coords = c,
			name = string.upper(string.sub(file, 1, 1)) .. string.lower(string.sub(file, 2)) }
	end
	return l
>>>>
<<<<
		local name, _, _, _, _, f, _, _, _, role = GetRaidRosterInfo(i)
====
		local name, _, _, _, className, f = GetRaidRosterInfo(i)
		local role
>>>>
<<<<
		local name, id, reset, _, locked, extended, idHigh, _, _, difficulty = GetSavedInstanceInfo(i)
====
		local name, id, reset = GetSavedInstanceInfo(i)
		local locked, extended, idHigh, difficulty = true, nil, 0, "ID " .. (id or 0)
>>>>
<<<<
	N.extend = S.button(a, txt("EXTEND_RAID_LOCK"), 200)
====
	N.extend = S.button(a, "", 200)
	N.extend:Hide()
>>>>
<<<<
		local _, id, _, _, locked, extended, idHigh = GetSavedInstanceInfo(i)
		if N.selected and string.format("%x%x", idHigh or 0, id or 0) == N.selected then
====
		if nil then
			local extended, locked
>>>>
<<<<
	UnitPopup_ShowMenu(menu, "RAID", R.menu.unit, R.menu.name, R.menu.id)
....
function R.update()
====
	UnitPopup_ShowMenu(menu, "RAID", R.menu.unit, R.menu.name, R.menu.id)
end

function R.update()
>>>>
<<<<
		R.browser:Show()
====
		R.browser:Hide()
>>>>
<<<<
		local ok = GetPartyMember and GetPartyMember(1) and IsPartyLeader() and UnitLevel("player") >= 10
			and not (HasLFGRestrictions and HasLFGRestrictions())
====
		local ok = GetPartyMember(1) and IsPartyLeader()
>>>>
<<<<
	local nav = outside:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
	nav:SetPoint("TOP", desc, "BOTTOM", 0, -30)
	nav:SetWidth(335)
	nav:SetText(txt("RAID_BROWSER_DESCRIPTION"))
	local open = S.button(outside, txt("OPEN_RAID_BROWSER"), 260)
	open:SetPoint("TOP", nav, "BOTTOM", 0, -10)
	open:SetScript("OnClick", openRaidBrowser)
====
>>>>
<<<<
S.registerPage(5, {
====
S.registerPage(4, {
>>>>
<<<<
	local h1 = S.createHeader(e, "ForeverUIRaidInfoColumn1", 173, txt("INSTANCE"))
====
	local h1 = S.createHeader(e, "ForeverUIRaidInfoColumn1", 173, txt("ZONE"))
>>>>
<<<<
	local h2 = S.createHeader(e, "ForeverUIRaidInfoColumn2", 140, txt("LOCK_EXPIRE"))
====
	local h2 = S.createHeader(e, "ForeverUIRaidInfoColumn2", 140, RESETS_IN)
>>>>
<<<<
			GameTooltip:AddLine(string.format(txt("INSTANCE_ID"), self.instanceID or 0), 1, 1, 1)
====
>>>>
