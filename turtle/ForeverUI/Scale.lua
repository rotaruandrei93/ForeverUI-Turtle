ForeverUI_File(function() setfenv(1, ForeverUI_Env)
-- Size of the whole interface, in percent of the size that suits the screen. 1.12 draws every screen
-- at the same share of its height, so on a big one all is huge; and its own option "Use UI Scale"
-- only goes from 0.64 to 1. Here 100 % is 1.035 screen pixels per unit, whatever the screen.

local ForeverUI = ForeverUI or {}
_G.ForeverUI = ForeverUI

local Z = { min = 50, max = 200, step = 5, standard = 100 }
ForeverUI.Scale = Z

local LOWEST, HIGHEST = 0.64, 1   -- what the client's own setting takes

local function lines()
	local height = tonumber(string.match(GetCVar("gxResolution") or "", "%d+x(%d+)"))
	if not height and GetScreenResolutions then
		local all = { GetScreenResolutions() }
		height = tonumber(string.match(all[GetCurrentResolution() or 0] or "", "%d+x(%d+)"))
	end
	return height and height > 0 and height or 1080
end

-- the client's scale that is 100 %; never more than 1, small screens have no room for it
function Z.Base() return math.min(1, 1.035 * 768 / lines()) end

-- Up to 3.4 100 % was a ninth larger: what was chosen then keeps its size
local function adopt()
	local db = ForeverUIDB
	if not db or db.sizeBase then return end
	db.sizeBase = 2
	if db.size then db.size = math.max(Z.min, math.min(Z.max, math.floor(db.size / 0.9 / Z.step + 0.5) * Z.step)) end
end

function Z.Get()
	return ForeverUIDB and ForeverUIDB.size or Z.standard
end

-- The screen in units of the interface: from the scale itself, since right after a change the client
-- still gives the size of before
function Z.Size()
	local height = 768 / _M.GetEffectiveScale(UIParent)
	local right, top = UIParent:GetRight(), UIParent:GetTop()
	return right and top and top > 0 and height * right / top or _M.GetWidth(UIParent), height
end

local function set(name, value)
	if tonumber(GetCVar(name) or "") ~= tonumber(value) then SetCVar(name, value) end
end

function Z.Apply()
	adopt()
	local scale = Z.Base() * Z.Get() / 100
	-- the screen as it was at the login: what places of earlier versions belong to
	Z.before = Z.before or { Z.Size() }
	if math.abs(UIParent:GetScale() - scale) < 0.002 then return end
	set("useUiScale", "1")
	set("uiscale", string.format("%.4f", math.max(LOWEST, math.min(HIGHEST, scale))))
	-- after the setting, which the client answers with a scale of its own
	UIParent:SetScale(scale)
	if UIParent_ManageFramePositions then UIParent_ManageFramePositions() end
	if ForeverUI.Refit then ForeverUI.Refit() end
	if ForeverUI.Options and ForeverUI.Options.Fit then ForeverUI.Options.Fit() end
end

function Z.Set(percent)
	ForeverUIDB = ForeverUIDB or {}
	adopt()
	ForeverUIDB.size = math.max(Z.min, math.min(Z.max, math.floor(percent + 0.5)))
	Z.Apply()
	return ForeverUIDB.size
end

-- The client goes back to its own setting after its video options and a change of resolution
local watcher = CreateFrame("Frame")
_M.RegisterEvent(watcher, "VARIABLES_LOADED")
_M.RegisterEvent(watcher, "PLAYER_ENTERING_WORLD")
_M.SetScript(watcher, "OnEvent", function(self)
	self.ready = true
	Z.Apply()
end)
_M.SetScript(watcher, "OnUpdate", function(self, elapsed)
	self.wait = (self.wait or 0) + elapsed
	if self.wait < 0.5 or not self.ready then return end
	self.wait = 0
	Z.Apply()
end)
end)
