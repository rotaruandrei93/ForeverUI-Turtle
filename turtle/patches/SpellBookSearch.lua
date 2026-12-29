<<<<
	e:SetFrameRef("ctrl", S.ctrl)
	e:SetAttribute("_onclick", [==[ self:GetFrameRef("ctrl"):SetAttribute("clear", 1) ]==])
====
	e:SetScript("OnClick", function() S.command("clear", 1) end)
>>>>
