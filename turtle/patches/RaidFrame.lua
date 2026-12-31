<<<<
		h:Show()
		h:SetAttribute("startingIndex", -(P.perGroup - 1))
		h:SetAttribute("startingIndex", 1)
====
		h:Show()
		ForeverUI.StartRaidHeader(h)
>>>>
<<<<
		menu.which = "RAID_PLAYER"
====
		-- 1.12 has no menu of its own for a raid member's frame
		menu.which = UnitPopupMenus["RAID_PLAYER"] and "RAID_PLAYER" or UnitInParty(f.unit) and "PARTY" or "PLAYER"
>>>>
<<<<
		if c then f.health:SetVertexColor(c.r, c.g, c.b) else f.health:SetVertexColor(0, 1, 0) end
	end
====
		if c then f.health:SetVertexColor(c.r, c.g, c.b) else f.health:SetVertexColor(0, 1, 0) end
	end
	if R.Healing then R.Healing(f, connected) end
>>>>
<<<<
	local status = UnitThreatSituation(f.display)
====
	-- 1.12 tells no threat: who is the target of what the group fights (RaidExtras.lua)
	local status = R.Aggro and R.Aggro(f.display) and 3 or nil
>>>>
<<<<
		if type and P.borders[type] and not types[type] then
====
		if type and P.borders[type] and not types[type] and not R.noDispels then
>>>>
<<<<
		local name, _, icon, stack, _, duration, finish = UnitBuff(u, k, "PLAYER")
		if name then applyAura(a, icon, stack, duration, finish) else a:Hide() end
====
		local name, _, icon, stack, _, duration, finish = UnitBuff(u, k, "PLAYER")
		if name and not R.noBuffs then applyAura(a, icon, stack, duration, finish) else a:Hide() end
>>>>
<<<<
		local name, _, icon, stack, type, duration, finish = UnitDebuff(u, k)
		if name then
====
		local name, _, icon, stack, type, duration, finish = UnitDebuff(u, k)
		if name and not R.noDebuffs then
>>>>
<<<<
		if group then inUse[group] = true end
	end
====
		if group then inUse[group] = true end
	end
	if ForeverUI.PartyAsRaid and (GetNumRaidMembers() or 0) == 0 then inUse[1] = true end
>>>>
<<<<
		if inUse[g] then R.titles[g]:Show() else R.titles[g]:Hide() end
====
		if inUse[g] and not R.noTitles then R.titles[g]:Show() else R.titles[g]:Hide() end
>>>>
<<<<
R.timer = timer
====
R.timer = timer
-- for RaidExtras.lua
R.P, R.updateThreat, R.updateHealth = P, updateThreat, updateHealth
>>>>
<<<<
		applyTint(f.overlay.edge, c.r, c.g, c.b)
====
		applyTint(f.overlay.edge, c.r, c.g, c.b)
		-- 1.12 keeps one alpha per texture, and a color makes it whole again
		f.overlay.background:SetAlpha(0.2)
>>>>
<<<<
		if not self.display then return end
		GameTooltip_SetDefaultAnchor(GameTooltip, self)
====
		if not self.display then return end
		-- [@mouseover] of macros
		local macros = _G["CleveRoids"]
		if macros and macros.SetMouseoverFrom then macros.SetMouseoverFrom("foreverui", self.display)
		elseif _G["SetMouseoverUnit"] then _G["SetMouseoverUnit"](self.display) end
		GameTooltip_SetDefaultAnchor(GameTooltip, self)
>>>>
<<<<
	f:SetScript("OnLeave", function() GameTooltip:FadeOut() end)
====
	f:SetScript("OnLeave", function()
		local macros = _G["CleveRoids"]
		if macros and macros.ClearMouseoverFrom then macros.ClearMouseoverFrom("foreverui")
		elseif _G["SetMouseoverUnit"] then _G["SetMouseoverUnit"]("") end
		GameTooltip:FadeOut()
	end)
>>>>
<<<<
	buildButton(f)
	f:HookScript("OnAttributeChanged", function(self, name, value)
====
	buildButton(f)
	ForeverUI.ThemeWindows.Raid(f)
	f:HookScript("OnAttributeChanged", function(self, name, value)
>>>>
