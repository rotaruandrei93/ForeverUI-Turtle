ForeverUI_File(function() setfenv(1, ForeverUI_Env)
-- Size of the whole interface, in percent of the size that suits the screen. 1.12 draws every screen
-- at the same share of its height, so on a big one all is huge; and its own option "Use UI Scale"
-- only goes from 0.64 to 1. Here 100 % is 1.242 screen pixels per unit, whatever the screen.
-- The action bars have a size of their own (100 % is 1.035 pixels): they stay as they are when the
-- rest grows. ForeverUIDB: size, bars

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
function Z.Base() return math.min(1, 1.242 * 768 / lines()) end

-- the scale of the action bars in the interface
function Z.Bars()
	local db = ForeverUIDB
	return math.min(1, 1.035 * 768 / lines()) * (db and db.bars or Z.standard) / (Z.Base() * Z.Get())
end

-- places kept in units of the interface stay where they are on the screen when it changes size
local function moved(db, k)
	for _, p in pairs(db.positions or {}) do
		if type(p) == "table" and tonumber(p.x) and tonumber(p.y) then p.x, p.y = p.x * k, p.y * k end
	end
	for _, p in pairs(db.bagPlaces or {}) do
		if type(p) == "table" and tonumber(p[1]) and tonumber(p[2]) then p[1], p[2] = p[1] * k, p[2] * k end
	end
end

-- Up to 3.4 100 % was a ninth larger: what was chosen then keeps its size
local function adopt()
	local db = ForeverUIDB
	if not db then return end
	-- up to 3.9-turtle.8 one size was for all
	-- In 3.9-turtle.9 and .10 the whole interface had to be made smaller to get smaller windows. These
	-- are now a fifth smaller by themselves (Homes.lua): 80 % then is 100 % now
	if db.sizeBase == 3 then
		if db.size and db.size < Z.standard then
			local old = db.size
			db.size = math.floor(old / 0.8 / Z.step + 0.5) * Z.step
			moved(db, old / db.size)
			if db.size == Z.standard then db.size = nil end
		elseif db.more and (db.more.windowSize or 100) < 100 then
			db.more.windowSize = math.min(160, math.floor(db.more.windowSize / 0.8 / Z.step + 0.5) * Z.step)
		end
		db.sizeBase = 4
	end
	if (db.sizeBase or 0) < 3 and not db.bars then db.bars = db.size and (db.sizeBase and db.size or db.size / 0.9) or nil end
	local old = db.sizeBase
	db.sizeBase = 4
	if db.size and not old then db.size = math.max(Z.min, math.min(Z.max, math.floor(db.size / 0.9 / Z.step + 0.5) * Z.step)) end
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
	if ForeverUI.BarScale then ForeverUI.BarScale() end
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

function Z.GetBars() return ForeverUIDB and ForeverUIDB.bars or Z.standard end
function Z.SetBars(percent)
	ForeverUIDB = ForeverUIDB or {}
	adopt()
	percent = math.max(Z.min, math.min(Z.max, math.floor(percent + 0.5)))
	ForeverUIDB.bars = percent ~= Z.standard and percent or nil
	Z.Apply()
	if ForeverUI.Refit then ForeverUI.Refit() end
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
