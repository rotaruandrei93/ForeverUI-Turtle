ForeverUI_File(function() setfenv(1, ForeverUI_Env)
-- Size of the whole interface, in percent of the size that suits the screen. 1.12 draws every screen
-- at the same share of its height, so on a big one all is huge; and its own option "Use UI Scale"
-- only goes from 0.64 to 1. Here 100 % is 1.242 screen pixels per unit, whatever the screen.
-- It is the one size everything follows: the client's own slider sets the same number (GameOptions.lua),
-- and a scale set by other means is taken over. Action bars (100 % is 1.035 pixels), windows, bags and
-- nameplates have sizes of their own on top of it. ForeverUIDB: size, bars

local ForeverUI = ForeverUI or {}
_G.ForeverUI = ForeverUI

local Z = { min = 50, max = 200, step = 5, standard = 100 }
ForeverUI.Scale = Z

Z.LONGEST = 1240
local LOWEST, HIGHEST = 0.64, 1   -- what the client's own setting takes
local raw = _G["GetCVar"]

local known, count
local function lines()
	-- asked many times a second: the text is only taken apart when it is another
	local now = raw("gxResolution") or ""
	if now == known then return count end
	local height = tonumber(string.match(now, "%d+x(%d+)"))
	if not height and GetScreenResolutions then
		local all = { GetScreenResolutions() }
		height = tonumber(string.match(all[GetCurrentResolution() or 0] or "", "%d+x(%d+)"))
	end
	known, count = now, height and height > 0 and height or 1080
	return count
end

-- the client's scale that is 100 %; never more than 1, small screens have no room for it
function Z.Base() return math.min(1, 1.242 * 768 / lines()) end

-- the scale of the action bars in the interface
function Z.Bars()
	local db = ForeverUIDB
	local k = math.min(1, 1.035 * 768 / lines()) / Z.Base() * (db and db.bars or Z.standard) / 100
	-- the main bar with its menu, bags and eagles is about this wide: never more than the screen
	return math.min(k, Z.Size() / Z.LONGEST)
end

-- nameplates hang on the world, not on the interface: what makes them follow it. 1 is 100 % at 1080 lines
function Z.Plates() return Z.Base() * Z.Get() / 100 / (1.242 * 768 / 1080) end

-- places kept in units of the interface stay where they are on the screen when it changes size
local function moved(db, k)
	for _, p in pairs(db.positions or {}) do
		-- (those with a point hang on an edge of the screen, or on its middle, and stay there)
		if type(p) == "table" and not p.point and tonumber(p.x) and tonumber(p.y) then p.x, p.y = p.x * k, p.y * k end
	end
	for _, p in pairs(db.bagPlaces or {}) do
		if type(p) == "table" and tonumber(p[1]) and tonumber(p[2]) then p[1], p[2] = p[1] * k, p[2] * k end
	end
end

-- Up to 3.4 100 % was a ninth larger: what was chosen then keeps its size
local function adopt()
	local db = ForeverUIDB
	if not db or db.sizeBase == 5 then return end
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
	if db.size and not old then db.size = math.max(Z.min, math.min(Z.max, math.floor(db.size / 0.9 / Z.step + 0.5) * Z.step)) end
	-- up to 3.9-turtle.22 bars and nameplates did not follow the size: they keep the one they have
	db.sizeBase = 5
	local function kept(percent, k) return math.max(Z.min, math.min(Z.max, math.floor(percent / k + 0.5))) end
	if db.size and db.size ~= Z.standard then
		db.bars = kept(db.bars or Z.standard, db.size / 100)
		if db.bars == Z.standard then db.bars = nil end
	end
	if old and math.abs(Z.Plates() - 1) > 0.02 then
		db.more = db.more or {}
		db.more.plateScale = kept(db.more.plateScale or 100, Z.Plates())
	end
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
	if tonumber(raw(name) or "") ~= tonumber(value) then SetCVar(name, value) end
end

-- What the client's setting was when we last wrote or saw it. Another value since then was chosen by
-- someone, in the client's options or in the chat: it becomes the size.
local seen
local function look() seen = { tonumber(raw("useUiScale") or "") or 0, tonumber(raw("uiscale") or "") or 1 } end
local function chosen()
	if not seen then return end
	local use, scale = tonumber(raw("useUiScale") or "") or 0, tonumber(raw("uiscale") or "") or 1
	if use == seen[1] and math.abs(scale - seen[2]) < 0.0005 then return end
	look()
	-- without a scale of one's own: the size that suits the screen
	return use == 0 and Z.standard or scale / Z.Base() * 100
end

-- Client and addons ask for the setting to size what does not hang on the interface: menus, combat
-- text. It ends at 0.64 and 1, the interface does not: they are told what is in force.
_G["GetCVar"] = function(name)
	if seen and type(name) == "string" and string.lower(name) == "uiscale" then return string.format("%.4f", UIParent:GetScale()) end
	return raw(name)
end

function Z.Apply()
	adopt()
	local scale = Z.Base() * Z.Get() / 100
	-- the screen as it was at the login: what places of earlier versions belong to
	Z.before = Z.before or { Z.Size() }
	if math.abs(UIParent:GetScale() - scale) < 0.002 then
		if not seen then look() end
		if ForeverUI.BarScale then ForeverUI.BarScale() end
		return
	end
	set("useUiScale", "1")
	set("uiscale", string.format("%.4f", math.max(LOWEST, math.min(HIGHEST, scale))))
	-- after the setting, which the client answers with a scale of its own
	UIParent:SetScale(scale)
	look()
	if ForeverUI.BarScale then ForeverUI.BarScale() end
	if UIParent_ManageFramePositions then UIParent_ManageFramePositions() end
	if ForeverUI.Refit then ForeverUI.Refit() end
	if ForeverUI.WindowSize then ForeverUI.WindowSize() end
	if ForeverUI.PlateSize then ForeverUI.PlateSize() end
	if ForeverUI.Options and ForeverUI.Options.Fit then ForeverUI.Options.Fit() end
end

function Z.Set(percent)
	ForeverUIDB = ForeverUIDB or {}
	adopt()
	local before = Z.Get()
	ForeverUIDB.size = math.max(Z.min, math.min(Z.max, math.floor(percent + 0.5)))
	if ForeverUIDB.size ~= before then moved(ForeverUIDB, before / ForeverUIDB.size) end
	Z.Apply()
	return ForeverUIDB.size
end

-- everything that has a part in it, for /fui scale: what to look at when a size is not as expected
function Z.Report()
	local function n(v) return string.format("%.3f", tonumber(v) or 0) end
	local W, H = Z.Size()
	return "lines " .. lines() .. " (" .. tostring(raw("gxResolution")) .. "), screen " .. math.floor(W + 0.5) .. "x" .. math.floor(H + 0.5)
		.. ", interface " .. n(UIParent:GetScale()) .. " of " .. n(Z.Base() * Z.Get() / 100) .. ", setting " .. tostring(raw("useUiScale")) .. "/"
		.. tostring(raw("uiscale")) .. ", bars " .. Z.GetBars() .. "% " .. n(Z.Bars()) .. ", windows " .. tostring(ForeverUI.More and ForeverUI.More.Get("windowSize")) .. "%"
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
	local percent = chosen()
	if percent then Z.Set(percent) end
	Z.Apply()
end)
end)
