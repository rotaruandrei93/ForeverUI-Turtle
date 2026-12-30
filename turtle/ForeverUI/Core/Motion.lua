ForeverUI_File(function() setfenv(1, ForeverUI_Env)
-- Motion: 1.12 has no animations, so one frame moves numbers (and colors) from one value to another.
-- That frame is hidden, and costs nothing, while nothing moves.
--   Motion.Tween(object, key, from, to, seconds, apply, done, ease)
--       apply(object, value) each frame; a new one with the same object and key takes over
--   Motion.Go(object, key, to, seconds, apply)   the same, from wherever it is now
--   Motion.Loop(object, key, step)   step(object, time) each frame until Motion.Stop
-- Switched off in the settings, or while the game runs slowly, everything jumps to its end.

local ForeverUI = ForeverUI or {}
_G.ForeverUI = ForeverUI

local M = {}
ForeverUI.Motion = M

local SLOW = 15                -- frames per second
local running, loops = {}, {}  -- object -> key -> state
local now = {}                 -- object -> key -> value in place
setmetatable(now, { __mode = "k" })

function M.Enabled()
	if ForeverUIDB and ForeverUIDB.noMotion then return false end
	return not GetFramerate or GetFramerate() == 0 or GetFramerate() >= SLOW
end

local function out(t)
	t = 1 - t
	return 1 - t * t * t
end
local function inOut(t)
	if t < 0.5 then return 4 * t * t * t end
	t = 2 - 2 * t
	return 1 - t * t * t / 2
end
M.out, M.inOut = out, inOut

local function between(a, b, p)
	if type(a) == "table" then
		local v = {}
		for i = 1, _len(a) do v[i] = a[i] + (b[i] - a[i]) * p end
		return v
	end
	return a + (b - a) * p
end
M.Between = between

local driver = CreateFrame("Frame")
driver:Hide()

local function remember(object, key, value)
	now[object] = now[object] or {}
	now[object][key] = value
end

-- an error in one of them ends it, not the others
local function guarded(fn, a, b)
	local ok, message = pcall(fn, a, b)
	if not ok then geterrorhandler()(message) end
	return ok
end

local function drop(list, object, key)
	local mine = list[object]
	if mine then
		mine[key] = nil
		if next(mine) == nil then list[object] = nil end
	end
end

local function finish(object, key, t)
	drop(running, object, key)
	remember(object, key, t.to)
	guarded(t.apply, object, t.to)
	if t.done then guarded(t.done, object) end
end

function M.Tween(object, key, from, to, seconds, apply, done, ease)
	drop(running, object, key)
	local t = { from = from, to = to, seconds = seconds, time = 0, apply = apply, done = done, ease = ease or out }
	if not M.Enabled() or seconds <= 0 then
		finish(object, key, t)
		return
	end
	running[object] = running[object] or {}
	running[object][key] = t
	remember(object, key, from)
	guarded(apply, object, from)
	driver:Show()
end

function M.Go(object, key, to, seconds, apply, done)
	local from = now[object] and now[object][key]
	if from == nil then seconds, from = 0, to end
	if seconds > 0 and running[object] and running[object][key] and running[object][key].to == to then return end
	M.Tween(object, key, from, to, seconds, apply, done)
end

function M.Loop(object, key, step)
	if not M.Enabled() then return end
	loops[object] = loops[object] or {}
	loops[object][key] = { step = step, time = 0 }
	driver:Show()
end

function M.Stop(object, key)
	drop(running, object, key)
	drop(loops, object, key)
end

local function each(list, fn)
	-- copied first: one may start or stop others
	local all = {}
	for object, mine in pairs(list) do
		for key, t in pairs(mine) do all[_len(all) + 1] = { object, key, t } end
	end
	for _, e in ipairs(all) do
		if list[e[1]] and list[e[1]][e[2]] == e[3] then fn(e[1], e[2], e[3]) end
	end
	return _len(all)
end

_M.SetScript(driver, "OnUpdate", function(self, elapsed)
	-- a long frame (a window built, the map loaded) must not swallow the whole motion
	elapsed = math.min(elapsed or 0, 0.05)
	local still = M.Enabled()
	local count = each(running, function(object, key, t)
		t.time = t.time + elapsed
		if not still or t.time >= t.seconds then
			finish(object, key, t)
			return
		end
		local value = between(t.from, t.to, t.ease(t.time / t.seconds))
		remember(object, key, value)
		if not guarded(t.apply, object, value) then drop(running, object, key) end
	end)
	count = count + each(loops, function(object, key, t)
		t.time = t.time + elapsed
		if not guarded(function() t.step(object, t.time) end) then drop(loops, object, key) end
	end)
	if count == 0 then self:Hide() end
end)

-- ------------------------------------------------------------------- Common ones
local function alpha(f, v) f:SetAlpha(v) end

function M.Fade(frame, to, seconds, done)
	remember(frame, "alpha", now[frame] and now[frame].alpha or frame:GetAlpha())
	M.Go(frame, "alpha", to, seconds or 0.15, alpha, done)
end

-- A frame of one anchor comes in from a little below, and goes the same way
function M.Open(frame, rise)
	local point, relative, relativePoint, x, y = _M.GetPoint(frame, 1)
	frame:Show()
	M.Tween(frame, "alpha", 0, 1, 0.18, alpha)
	if point then
		M.Tween(frame, "rise", -(rise or 14), 0, 0.22, function(f, v)
			f:ClearAllPoints()
			f:SetPoint(point, relative, relativePoint, x, y + v)
		end)
	end
end

function M.Close(frame, done)
	M.Stop(frame, "rise")
	M.Tween(frame, "alpha", frame:GetAlpha(), 0, 0.12, alpha, function(f)
		f:Hide()
		f:SetAlpha(1)
		if done then done(f) end
	end)
end
end)
