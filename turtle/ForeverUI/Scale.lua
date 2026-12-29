ForeverUI_File(function() setfenv(1, ForeverUI_Env)
-- Size of the whole interface: the client's own UI scale (options: "Use UI Scale", 0.64 to 1).
-- 1.12 draws every screen at the same share of its height, so on a big one all is huge: the first
-- time, the scale is lowered to suit the screen. After that only the player changes it.

local ForeverUI = ForeverUI or {}
_G.ForeverUI = ForeverUI

local L = ForeverUI.L
local Z = { min = 64, max = 100, step = 2 }
ForeverUI.Scale = Z

-- percent
function Z.Get()
	return math.floor(UIParent:GetScale() * 100 + 0.5)
end

function Z.Set(percent)
	percent = math.max(Z.min, math.min(Z.max, math.floor(percent + 0.5)))
	SetCVar("useUiScale", "1")
	SetCVar("uiscale", tostring(percent / 100))
	UIParent:SetScale(percent / 100)
	ForeverUIDB = ForeverUIDB or {}
	ForeverUIDB.scaleChosen = true
	if UIParent_ManageFramePositions then UIParent_ManageFramePositions() end
	return percent
end

-- 1.15 screen pixels per unit, as far as the client goes: 82% at 1080 lines, 64% from 1440
function Z.Suited()
	local height = tonumber(string.match(GetCVar("gxResolution") or "", "%d+x(%d+)"))
	if not height or height <= 0 then return Z.max end
	return math.max(Z.min, math.min(Z.max, math.floor(115 * 768 / height + 0.5)))
end

local watcher = CreateFrame("Frame")
_M.RegisterEvent(watcher, "PLAYER_ENTERING_WORLD")
_M.SetScript(watcher, "OnEvent", function(self)
	_M.UnregisterEvent(self, "PLAYER_ENTERING_WORLD")
	ForeverUIDB = ForeverUIDB or {}
	if ForeverUIDB.scaleChosen then return end
	local suited = Z.Suited()
	if suited < Z.Get() then
		Z.Set(suited)
		ForeverUI.Layout.Say(string.format(L.SCALE_FIRST, suited))
	end
	ForeverUIDB.scaleChosen = true
end)
end)
