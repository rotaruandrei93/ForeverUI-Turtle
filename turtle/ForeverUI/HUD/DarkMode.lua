ForeverUI_File(function() setfenv(1, ForeverUI_Env)
-- Dark mode: the metal and the grounds of the windows, bars and frames in a dark grey, or in any color.
-- Icons, texts, portraits and the bars themselves keep theirs. It applies at once and goes back at once.
-- An idea of DragonUI's darkmode.lua.

local ForeverUI = ForeverUI or {}
_G.ForeverUI = ForeverUI

local R, X, D = ForeverUI.More, ForeverUI.Extras, ForeverUI.PanelTexts
local K = {}
ForeverUI.DarkMode = K

-- ------------------------------------------------------------------- What is frame and not picture

local SKIN = {}
for name in string.gmatch([[bar bar-cut bar-keys button button-free slot frame frame-elite frame-rare frame-big frame-big-elite frame-big-rare gryphon wyvern
	level maxlevel minimap minimap-rounded minimap-square modern-player modern-target modern-elite modern-rare modern-party modern-pet modern-tot modern-name
	party pet tot pill plate-edge plate-rim reputation compact-rim compact-gold compact-goldwinged compact-silverwinged micro-rim group-tab group-tab-soft pageup-up pageup-down pageup-disabled
	pagedown-up pagedown-down pagedown-disabled tracking cast swing-frame resource-rim bag-ground dial]], "%S+") do SKIN[name] = true end
-- whole folders, or files that begin so
local ART = { "framegeneral\\", "dialogframe\\uiframe", "tooltips\\", "optionsframe\\", "characterframe\\char-paperdoll", "containerframe\\bagsitem", "containerframe\\bags",
	"questframe\\questlogframe", "questframe\\questtracker", "bankframe\\", "common\\commoninsideframe", "common\\commonframedivider", "common\\commondropdown",
	"common\\commonsidetab", "common\\commonbuttonlist", "common\\ui-goldborder", "common\\bluemenu-goldborder", "common\\commongraybutton", "common\\commonsearch",
	"common\\common-button-square-gray", "common\\commoncoinbox", "common\\commoncurrencybox", "hud\\uiactionbar", "hud\\uiminimap", "hud\\uiexperiencebar",
	"hud\\uipartyframe", "paperdollinfoframe\\paperdollinfopart", "unknown\\" }
-- the bronze that the module of ShaguTweaks gives to the client's own art
local BRONZE = { { 0.95, 0.68, 0.35 }, { 1, 0.71, 0.34 }, { 0.8, 0.63, 0.62 },
	-- and that of our own thin edges, around the windows of other addons too (Skins.lua, Panel.lua, Kit.lua)
	{ 0.62, 0.52, 0.32 }, { 0.42, 0.33, 0.22 }, { 0.46, 0.36, 0.14 }, { 0.35, 0.3, 0.22 } }

local known = {}
local function frameArt(path)
	if known[path] ~= nil then return known[path] end
	local low = string.lower(path)
	local yes = false
	local _, from = string.find(low, "addons\\foreverui\\art\\", 1, true)
	if from then
		local rest = string.gsub(string.sub(low, from + 1), "%.%a+$", "")
		if string.sub(rest, 1, 5) == "skin\\" then
			yes = SKIN[string.sub(rest, 6)] or false
		else
			for _, start in ipairs(ART) do
				if string.sub(rest, 1, string.len(start)) == start then yes = true end
			end
		end
	end
	known[path] = yes
	return yes
end
local function near(r, g, b, c) return math.abs(r - c[1]) + math.abs(g - c[2]) + math.abs(b - c[3]) < 0.03 end
local function bronze(r, g, b)
	for _, c in ipairs(BRONZE) do
		if near(r, g, b, c) then return true end
	end
	return false
end

-- ------------------------------------------------------------------- One texture, one edge

local on = false
local tone = { 1, 1, 1 }
-- textures that were looked at and are none of ours -> the picture they had then
local other = setmetatable({}, { __mode = "k" })
local metal                  -- the tone is that of a theme, which some parts can be without
local function left(path) return metal and path and ForeverUI.Skin.Left(path) end
local mine, edges = {}, {}      -- texture -> what it was; frame -> the color of its edge

local function mix(c)
	-- what was only tinted bronze is grey metal below
	if bronze(c[1], c[2], c[3]) then
		local k = c[1]
		return tone[1] * k, tone[2] * k, tone[3] * k
	end
	return c[1] * tone[1], c[2] * tone[2], c[3] * tone[3]
end
local function put(t, rec, r, g, b)
	rec.busy = true
	t:SetVertexColor(r, g, b, t:GetAlpha())
	rec.busy = nil
	rec.set = { r, g, b }
end
-- still as it was painted here? Others may have given it a color since then, and that one is right
local function untouched(t, set)
	local r, g, b = t:GetVertexColor()
	return r and near(r, g, b, set)
end
-- (some the client itself has in greys now and then: those stay as it wants them)
local function grey(t, dark)
	if not t.SetDesaturated then return end
	if t.foreverGrey then dark = t.foreverGrey() end
	_M.SetDesaturated(t, dark)
end
local function release(t, rec)
	if rec.own then t.SetVertexColor = nil end
	if untouched(t, rec.set) then t:SetVertexColor(rec.base[1], rec.base[2], rec.base[3], t:GetAlpha()) end
	grey(t)
	mine[t] = nil
end
-- Some textures get their color anew all the time: those are told once what to make of it
local function guard(t, rec)
	if rec.own or rawget(t, "SetVertexColor") then return end
	rec.own = true
	local set = t.SetVertexColor
	t.SetVertexColor = function(self, r, g, b, a)
		if not rec.busy and mine[self] == rec then
			rec.base = { r, g, b }
			r, g, b = mix(rec.base)
			rec.set = { r, g, b }
		end
		set(self, r, g, b, a or 1)
	end
end

local function texture(t)
	if t.foreverKeep then return end
	local rec, path = mine[t], t:GetTexture()
	if not rec and (not path or other[t] == path) then return end
	local r, g, b = t:GetVertexColor()
	if not r then return end
	local kept = rec and near(r, g, b, rec.set)
	if rec and kept and rec.path == path then return end
	local wanted = path and frameArt(path) and not left(path) and not (t.GetBlendMode and t:GetBlendMode() == "ADD")
	if rec and kept and not wanted then return release(t, rec) end
	if not kept then
		if not wanted and not (path and bronze(r, g, b) and not left(path) and not string.find(string.lower(path), "portrait", 1, true)) then
			-- it has become something else, and has its own color already
			if rec then
				if rec.own then t.SetVertexColor = nil end
				grey(t)
				mine[t] = nil
			end
			other[t] = path
			return
		end
		if rec then guard(t, rec) end
		rec = rec or {}
		rec.base = { r, g, b }
	end
	rec.path = path
	mine[t] = rec
	grey(t, 1)
	put(t, rec, mix(rec.base))
end
-- one that has just been given its art and that art's own colors (Skin.lua)
K.Bronze = bronze
-- its color without the dark
function K.Below(t)
	local rec = mine[t]
	if rec and untouched(t, rec.set) then return rec.base[1], rec.base[2], rec.base[3] end
	return t:GetVertexColor()
end
function K.Now(t)
	if not on then return end
	if mine[t] then mine[t].path = nil end
	other[t] = nil
	texture(t)
end
-- a color that says something (quality, class) stays as it is; without one it is metal again
function K.Says(t, r, g, b)
	local yes = math.max(r, g, b) - math.min(r, g, b) > 0.15 and not bronze(r, g, b)
	if yes and mine[t] then release(t, mine[t]) end
	t.foreverKeep = yes or nil
end
local function edge(f)
	if f.foreverTheme == true or not f.GetBackdropBorderColor or not f:GetBackdrop() then return end
	local r, g, b, a = f:GetBackdropBorderColor()
	if not r or edges[f] and near(r, g, b, edges[f].set) or not bronze(r, g, b) or left("") then return end
	local base = { r, g, b, a }
	r, g, b = mix(base)
	edges[f] = { base = base, set = { r, g, b } }
	f:SetBackdropBorderColor(r, g, b, a or 1)
end

-- ------------------------------------------------------------------- All of them, a few each time

-- (a stack with its height beside it: # counts all of it anew each time)
local queue, height = {}, 0
local function push(f)
	height = height + 1
	queue[height] = f
end
local function pop()
	local f = queue[height]
	queue[height] = nil
	height = height - 1
	return f
end
local function look(f, all)
	if not all and not f:IsVisible() then return end
	edge(f)
	local fill = f.GetStatusBarTexture and _M.GetStatusBarTexture(f)
	for _, r in ipairs({ _M.GetRegions(f) }) do
		if r ~= fill and r:GetObjectType() == "Texture" then texture(r) end
	end
	for _, get in ipairs({ "GetNormalTexture", "GetPushedTexture" }) do
		local r = f[get] and f[get](f)
		if type(r) == "table" and r.GetTexture then texture(r) end
	end
	for _, c in ipairs({ f:GetChildren() }) do push(c) end
end
local function roots()
	for _, f in ipairs({ UIParent, WorldFrame, WorldMapFrame }) do push(f) end
	-- windows of addons that hang on nothing
	for _, f in ipairs(ForeverUI.Skins.loose or {}) do push(f) end
end
-- one window with all that is in it, before the others; without one, the whole interface
local function whole(f, seen)
	local later, high = queue, height
	queue, height = {}, 0
	if f then push(f) else roots() end
	while height > 0 do look(pop(), not seen) end
	queue, height = later, high
end
-- windows that have just opened: with the next picture, when they are complete
local soon
function K.Soon(f)
	if not on or not f then return end
	soon = soon or {}
	soon[f] = true
end

-- After login or a reload all is dark before the first picture. What still changes in the next moments
-- (settings and other addons that come a little later) is looked for in these pictures and seconds.
local PICTURES, MOMENTS = 5, { 0.15, 0.3, 0.5, 0.8, 1.2, 2, 3 }
local picture, moment, since, rest = 0, 1, 0, 0
local function begin()
	picture, moment, since, rest, queue, height = 0, 1, 0, 0, {}, 0
	whole()
end
local walker = CreateFrame("Frame")
walker:Hide()
_M.SetScript(walker, "OnUpdate", function(self, elapsed)
	if soon then
		local list = soon
		soon = nil
		for f in pairs(list) do whole(f) end
	end
	if moment then
		picture, since = picture + 1, since + elapsed
		local due = since >= MOMENTS[moment]
		if picture <= PICTURES or due then whole(nil, true) end
		while moment and since >= MOMENTS[moment] do
			moment = moment + 1
			if not MOMENTS[moment] then moment = nil end
		end
		return
	end
	-- from then on there is little to do: a few each time
	self.wait = (self.wait or 0) - elapsed
	if self.wait > 0 then return end
	self.wait = 0.05
	if height == 0 then
		rest = rest - 0.05
		if rest > 0 then return end
		rest = 0.5
		roots()
	end
	for i = 1, 24 do
		if height == 0 then return end
		look(pop())
	end
end)
-- a window that opens is dark from its first picture on
hooksecurefunc("ShowUIPanel", function(f)
	if on and f then whole(f) end
end)
local function bags()
	if not on then return end
	for i = 1, NUM_CONTAINER_FRAMES or 12 do
		local f = _G["ContainerFrame" .. i]
		if f and f:IsVisible() then K.Soon(f) end
	end
end
for _, name in ipairs({ "OpenAllBags", "OpenBackpack", "ToggleBackpack", "OpenBag", "ToggleBag", "ToggleKeyRing" }) do
	if type(_G[name]) == "function" then hooksecurefunc(name, bags) end
end

-- theme -> what its metal is, instead of bronze
local METAL = { crypt = { 0.62, 0.61, 0.62 } }
local function apply(key)
	local want = R.Get("dark") and true or false
	local v, c = 1 - R.Get("darkStrength") / 100 * 0.85, R.Get("darkColor")
	-- a theme can have a metal of its own, which dark mode goes before
	local own = not want and METAL[ForeverUI.Skin.Which() or ""]
	metal = own and true or nil
	if own then want, v, c = true, 1, own end
	if not want and not on then return end
	tone = { v * c[1], v * c[2], v * c[3] }
	ForeverUI.MicroMenu.Rims(want and not left("skin\\micro-rim"))
	if want then
		local out = {}
		for t, rec in pairs(mine) do
			if left(t:GetTexture()) then out[t] = rec elseif untouched(t, rec.set) then put(t, rec, mix(rec.base)) end
		end
		for t, rec in pairs(out) do release(t, rec) end
		for f, e in pairs(edges) do
			local r, g, b = f:GetBackdropBorderColor()
			if r and left("") then
				if near(r, g, b, e.set) then f:SetBackdropBorderColor(e.base[1], e.base[2], e.base[3], e.base[4] or 1) end
				edges[f] = nil
			elseif r and near(r, g, b, e.set) then
				r, g, b = mix(e.base)
				e.set = { r, g, b }
				f:SetBackdropBorderColor(r, g, b, e.base[4] or 1)
			else
				edges[f] = nil
			end
		end
		for t in pairs(other) do other[t] = nil end
		-- (a slider that is drawn changes only what is dark already)
		local all = not on or not key
		on = true
		if all then begin() end
		walker:Show()
	else
		on = false
		walker:Hide()
		queue, height = {}, 0
		local list = {}
		for t, rec in pairs(mine) do list[_len(list) + 1] = { t, rec } end
		for _, l in ipairs(list) do release(l[1], l[2]) end
		for f, e in pairs(edges) do
			local r, g, b = f:GetBackdropBorderColor()
			if r and near(r, g, b, e.set) then f:SetBackdropBorderColor(e.base[1], e.base[2], e.base[3], e.base[4] or 1) end
		end
		edges = {}
	end
end
K.Apply = apply
-- behind the loading screen; the settings call it once more when they are all in place
local early = CreateFrame("Frame")
_M.RegisterEvent(early, "PLAYER_ENTERING_WORLD")
_M.SetScript(early, "OnEvent", function(self)
	_M.UnregisterEvent(self, "PLAYER_ENTERING_WORLD")
	apply()
end)
function K.Count()
	local n = 0
	for _ in pairs(mine) do n = n + 1 end
	return n
end

local function dark() return R.Get("dark") end
R.Add("general", D["Dark Mode"], apply, {
	{ "check", "dark", D["Dark Mode"], D["Windows, bars and frames in dark grey instead of bronze. Icons and texts keep their colors."], false },
	{ "slider", "darkStrength", D["Darkness"], nil, 55, 0, 100, 5, "%", usable = dark },
	{ "color", "darkColor", D["Tint Color"], D["White is plain grey."], { 1, 1, 1 }, usable = dark },
})
end)
