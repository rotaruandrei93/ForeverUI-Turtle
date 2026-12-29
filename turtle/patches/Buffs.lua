<<<<
	if collapseEnabled() and hideableCount > 0 then f.collapse:Show() else f.collapse:Hide() end
====
	-- (an arrow beside a single buff has nothing to tell)
	if collapseEnabled() and (hideableCount > 1 or hideableCount > 0 and not isOpen) then
		f.collapse:Show()
	else
		f.collapse:Hide()
	end
>>>>
