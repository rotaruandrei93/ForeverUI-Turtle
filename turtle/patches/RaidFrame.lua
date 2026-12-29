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
