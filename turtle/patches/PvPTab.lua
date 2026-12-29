<<<<
local SERVER_PREFIX = "PVPTITLES"
....
channel:SetScript("OnUpdate", function(_, e)
....
	elseif block and block:IsVisible() then
		block.progress:SetText(string.format(L.PVPTAB_DISHONORED_LEFT, SecondsToTime(rest)))
	end
end)
====
-- (1.12: the module belongs to 3.3.5 servers, and addon messages cannot be whispered: nothing
-- is asked, no civilian mark nor Dishonored state)
>>>>
