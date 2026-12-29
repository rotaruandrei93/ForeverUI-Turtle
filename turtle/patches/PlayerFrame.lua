<<<<
ForeverUI.Layout.Register(frame, "playerframe", L.PLAYERFRAME_EDIT_LABEL, "TOPLEFT", "TOPLEFT", 10, -10)
====
-- as on camelot: under the character, 300 left of the middle; the target's faces it
-- (TargetFrame.lua). On a narrow screen they come closer, to stay clear of the chat.
local CHAT_EDGE = 480
function ForeverUI.UnitFrameX(side)
	return side * math.max(135, math.min(300, UIParent:GetWidth() / 2 - CHAT_EDGE - FRAME_WIDTH))
end
local screenWatcher = CreateFrame("Frame")
for _, event in ipairs({ "PLAYER_LOGIN", "DISPLAY_SIZE_CHANGED", "UI_SCALE_CHANGED" }) do
	screenWatcher:RegisterEvent(event)
end
screenWatcher:SetScript("OnEvent", function(self) self:Show() end)
-- a frame later: the interface has its new size by then
screenWatcher:SetScript("OnUpdate", function(self)
	self:Hide()
	ForeverUI.Layout.SetDefaults("playerframe", "BOTTOMRIGHT", "BOTTOM", ForeverUI.UnitFrameX(-1), 250)
	ForeverUI.Layout.SetDefaults("targetframe", "BOTTOMLEFT", "BOTTOM", ForeverUI.UnitFrameX(1), 250)
end)
ForeverUI.Layout.Register(frame, "playerframe", L.PLAYERFRAME_EDIT_LABEL, "BOTTOMRIGHT", "BOTTOM", ForeverUI.UnitFrameX(-1), 250)
>>>>
<<<<
	ForeverUI.SetAtlasFill(healthFill, HEALTH_FILL, fraction,
		frame.inVehicle and VEHICLE_HEALTH_WIDTH or nil)
====
	ForeverUI.SetAtlasFill(healthFill, HEALTH_FILL, fraction,
		frame.inVehicle and VEHICLE_HEALTH_WIDTH or nil)
	if ForeverUI.Options then ForeverUI.Options.ClassHealth(healthFill, unit, "player", 124) end
>>>>
