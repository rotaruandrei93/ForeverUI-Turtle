<<<<
	local edge = Tpl.StretchedAtlas(f, "ui-diamonddialogbox-border", "BORDER")
	edge.rect:SetAllPoints(f)
====
	-- (1.12 cannot slice one image: the pieces of the dialog border)
	local edge = Tpl.NineSlice(f, "Dialog")
>>>>
