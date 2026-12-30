<<<<
	e:SetFrameRef("ctrl", S.ctrl)
	e:SetAttribute("_onclick", [==[ self:GetFrameRef("ctrl"):SetAttribute("clear", 1) ]==])
====
	e:SetScript("OnClick", function() S.command("clear", 1) end)
>>>>
<<<<
	box:SetWidth(math.max(1, math.min(boxRight - tabsRight - M.tabsGap, M.boxW) - M.boxCut))
====
	-- in the small window the tabs leave little room: all of it, and a hint that fits on one line
	local room = math.min(boxRight - tabsRight - M.tabsGap, M.boxW)
	local wide = math.max(1, room - M.boxCut < 150 and room or room - M.boxCut)
	box:SetWidth(wide)
	box.instruction:SetText(wide < 200 and SEARCH or TEXT.instruction)
>>>>
