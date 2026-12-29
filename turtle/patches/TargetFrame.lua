<<<<
ForeverUI.Layout.Register(frame, "targetframe", L.TARGETFRAME_EDIT_LABEL, "TOPLEFT", "TOPLEFT", 250, -10)
====
ForeverUI.Layout.Register(frame, "targetframe", L.TARGETFRAME_EDIT_LABEL, "BOTTOMLEFT", "BOTTOM", ForeverUI.UnitFrameX(1), 250)
>>>>
<<<<
	ForeverUI.SetAtlasFill(healthFill, HEALTH_FILL, fraction, layout.health[3])
====
	ForeverUI.SetAtlasFill(healthFill, HEALTH_FILL, fraction, layout.health[3])
	if ForeverUI.Options then ForeverUI.Options.ClassHealth(healthFill, "target", "target", layout.health[3] or 126) end
>>>>
