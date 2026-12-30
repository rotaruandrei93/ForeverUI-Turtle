ForeverUI_File(function() setfenv(1, ForeverUI_Env)
-- Options beyond those of the first settings window, most of them DragonUI's. The files after this one
-- each declare what they can do, with its options and where these stand; the settings window
-- (Options.lua) shows them. Values are kept in ForeverUIDB.more, only where they are not the default.
--
-- R.Add(page, section, after, { { kind, key, label, tip, default, ... } ... }, usable)
--   page     id of a page, or page/tab
--   after    called with (key, value) once at the start and after a change
--   kinds    check | slider: min, max, step, format | choice: { { value, text } ... } | color
--            button: fn instead of the key, no default
--   cvar     as a field of a check or slider: the value is this one of the game

local ForeverUI = ForeverUI or {}
_G.ForeverUI = ForeverUI

local R = { pages = {}, defaults = {} }
ForeverUI.More = R

local X = ForeverUI.Extras
local defaults = R.defaults

function R.Get(key)
	local db = ForeverUIDB
	local more = db and db.more
	local v
	if more then v = more[key] end
	if v == nil then return defaults[key] end
	return v
end

function R.Set(key, v)
	local db = X.DB()
	db.more = db.more or {}
	if v == R.defaults[key] then v = nil end
	db.more[key] = v
end

-- a value changed elsewhere than on its own page: with all that follows from it
function R.Change(key, v)
	if R.Get(key) == v then return end
	R.Set(key, v)
	for _, groups in pairs(R.pages) do
		for _, group in ipairs(groups) do
			for _, o in ipairs(group.list) do
				if o[1] ~= "button" and o[2] == key and group.after then group.after(key, v) end
			end
		end
	end
	if ForeverUI.Options and ForeverUI.Options.Refresh then ForeverUI.Options.Refresh() end
end

-- was anything of these chosen
function R.Any(...)
	local more = X.DB().more
	for i = 1, _len(arg) do
		if more and more[arg[i]] ~= nil then return true end
	end
	return false
end

function R.Add(page, section, after, list, usable)
	R.pages[page] = R.pages[page] or {}
	table.insert(R.pages[page], { section = section, after = after, list = list, usable = usable })
	for _, o in ipairs(list) do
		if o[1] ~= "button" and not o.cvar then R.defaults[o[2]] = o[5] end
	end
	if after then X.Late(function() after() end) end
end

-- a value of the game's own, nil where it does not know it
function R.CVar(name)
	local ok, v = pcall(GetCVar, name)
	return ok and v or nil
end

-- A texture put away and brought back, whoever else colors it
function R.Hide(texture, away)
	if not texture then return end
	if not texture.foreverHide then
		if not away then return end
		local color, alpha = texture.SetVertexColor, texture.SetAlpha
		texture.foreverHide = alpha
		texture.SetAlpha = function(self, a) alpha(self, self.foreverAway and 0 or a) end
		if color then
			texture.SetVertexColor = function(self, r, g, b, a)
				if self.foreverAway then color(self, r, g, b, 0) elseif a then color(self, r, g, b, a) else color(self, r, g, b) end
			end
		end
	end
	texture.foreverAway = away or nil
	texture.foreverHide(texture, away and 0 or 1)
end

function R.Hex(c)
	return string.format("|cff%02x%02x%02x", math.floor(c[1] * 255 + 0.5), math.floor(c[2] * 255 + 0.5), math.floor(c[3] * 255 + 0.5))
end

-- for the modules, which have an environment of their own
_G["ForeverUI_More"] = R.Get
end)
