ForeverUI_File(function() setfenv(1, ForeverUI_Env)
-- The glowing rings of the minimap (MinimapRings.lua) for the action bars: an edge along the outline of
-- the bars, those that touch each other as one. It lies under them and travels along slowly.

local ForeverUI = ForeverUI or {}
_G.ForeverUI = ForeverUI

local R, X, D, B = ForeverUI.More, ForeverUI.Extras, ForeverUI.PanelTexts, ForeverUI.Bars
local Get = R.Get

-- picture, its corner, way along the bar in a second, color
local LOOKS = {
	runes = { { "edge-runes", "edge-runes-corner", 5, { 0.35, 0.65, 1 } } },
	sun = { { "edge-rays", "edge-rays-corner", 6, { 1, 0.55, 0.15 } }, { "edge-rays", "edge-rays-corner", -5, { 1, 0.8, 0.3 } } },
	nature = { { "edge-leaves", "edge-leaves-corner", 4, { 0.45, 0.9, 0.35 } } },
	shadow = { { "edge-runes", "edge-runes-corner", -5, { 0.7, 0.35, 0.95 } }, { "edge-rays", "edge-rays-corner", 5, { 0.45, 0.2, 0.7 } } },
}
-- (at 100 %) from the bar to the edge, height of the pictures, what the first half of an edge is long,
-- what a corner takes from the edges
local PAD, HIGH, LONG, TURN = 6, 32, 128, 10
-- ends of bars that differ by less are one line
local SNAP = 14

local holder
local look, k = nil, 1

-- ------------------------------------------------------------------- Where the bars are

local rects, count = {}, 0
local function add(l, b, r, t)
	count = count + 1
	local q = rects[count] or {}
	rects[count] = q
	q[1], q[2], q[3], q[4] = l, b, r, t
end
local function box(f, scale)
	local l, b, r, t = f:GetLeft(), f:GetBottom(), f:GetRight(), f:GetTop()
	if not (l and b and r and t) then return end
	local s = _M.GetEffectiveScale(f) / scale
	return l * s, b * s, r * s, t * s
end
local function seen(f) return f and f:IsVisible() and f:GetAlpha() > 0.3 end
local function row(prefix, scale, all)
	local l, b, r, t
	for i = 1, 12 do
		local button = _G[prefix .. i]
		if button and (all or button:IsShown()) then
			local l1, b1, r1, t1 = box(button, scale)
			-- (those that a bar has not are put out of the screen)
			if l1 and r1 > 0 then
				l, b = math.min(l or l1, l1), math.min(b or b1, b1)
				r, t = math.max(r or r1, r1), math.max(t or t1, t1)
			end
		end
	end
	if l then add(l, b, r, t) end
end
local function collect()
	local scale = _M.GetEffectiveScale(UIParent)
	count = 0
	-- the main bar is the first: the others can be left out
	if seen(MainMenuBar) and seen(ActionButton1:GetParent()) then
		if Get("barGround") then
			local l, b, r, t = box(MainMenuBarArtFrame, scale)
			-- the stone is 43 high; above it is the room for the experience
			if l then add(l, b, r, b + 43 * _M.GetEffectiveScale(MainMenuBar) / scale) end
		else
			row("ActionButton", scale, true)
		end
	end
	local main = count > 0
	for _, name in ipairs({ "ForeverUIMenuPanel", "ForeverUIBagPanel", "MainMenuExpBar", "ReputationWatchBar" }) do
		local f = _G[name]
		if seen(f) then
			local l, b, r, t = box(f, scale)
			if l then add(l, b, r, t) end
		end
	end
	for _, line in ipairs(B.rows) do
		local first = _G[line[1] .. 1]
		if first and not string.find(line[1], "^%a-ActionButton$") and seen(first:GetParent()) then
			-- (an empty button is not there, unless the client is told to show them)
			row(line[1], scale)
		end
	end
	return main
end

-- ------------------------------------------------------------------- Their outline

local function lines(list)
	table.sort(list)
	local out, group, from = {}, nil, nil
	for _, v in ipairs(list) do
		if from and v - from <= SNAP then
			group.sum, group.n = group.sum + v, group.n + 1
		else
			group, from = { sum = v, n = 1 }, v
			out[_len(out) + 1] = group
		end
		group.last = v
	end
	for i, g in ipairs(out) do g.at = g.sum / g.n end
	return out
end
local function which(list, v)
	for i, g in ipairs(list) do
		if v <= g.last then return i end
	end
	return _len(list)
end

local parts, used, corners, bends = {}, 0, {}, 0
local function part(kind, x, y, long, from)
	used = used + 1
	local p = parts[used]
	if not p then
		p = {}
		for i = 1, 2 do
			p[i] = _M.CreateTexture(holder, nil, "BACKGROUND")
			p[i]:SetBlendMode("ADD")
		end
		parts[used] = p
	end
	p.kind, p.u, p.wide = kind, from / (2 * LONG * k), long / (2 * LONG * k)
	local flat = kind == "top" or kind == "bottom"
	for i = 1, 2 do
		p[i]:ClearAllPoints()
		p[i]:SetPoint("CENTER", UIParent, "BOTTOMLEFT", x, y)
		p[i]:SetWidth(flat and long or HIGH * k)
		p[i]:SetHeight(flat and HIGH * k or long)
	end
end
-- clockwise around the bar: from a to b along the edge that lies at c
local function run(kind, a, b, c)
	local way = b > a and 1 or -1
	local long = math.abs(b - a) - 2 * TURN * k
	local done = 0
	while long - done > 0.5 do
		local piece = math.min(LONG * k, long - done)
		local mid = a + way * (TURN * k + done + piece / 2)
		if kind == "top" or kind == "bottom" then part(kind, mid, c, piece, done) else part(kind, c, mid, piece, done) end
		done = done + piece
	end
end
local function corner(x, y, right, up)
	bends = bends + 1
	local p = corners[bends]
	if not p then
		p = {}
		for i = 1, 2 do
			p[i] = _M.CreateTexture(holder, nil, "BACKGROUND")
			p[i]:SetBlendMode("ADD")
		end
		corners[bends] = p
	end
	for i = 1, 2 do
		p[i]:ClearAllPoints()
		p[i]:SetPoint("CENTER", UIParent, "BOTTOMLEFT", x, y)
		p[i]:SetWidth(HIGH * k)
		p[i]:SetHeight(HIGH * k)
		p[i]:SetTexCoord(right and 0 or 1, right and 1 or 0, up and 1 or 0, up and 0 or 1)
	end
end

local function outline(main)
	local xs, ys = {}, {}
	local pad = PAD * k
	for i = 1, count do
		local q = rects[i]
		xs[_len(xs) + 1], xs[_len(xs) + 2] = q[1] - pad, q[3] + pad
		ys[_len(ys) + 1], ys[_len(ys) + 2] = q[2] - pad, q[4] + pad
	end
	xs, ys = lines(xs), lines(ys)
	local nx, ny = _len(xs) - 1, _len(ys) - 1
	local full, seed = {}, nil
	for i = 0, nx + 1 do full[i] = {} end
	for n = 1, count do
		local q = rects[n]
		local x1, x2, y1, y2 = which(xs, q[1] - pad), which(xs, q[3] + pad), which(ys, q[2] - pad), which(ys, q[4] + pad)
		for i = x1, x2 - 1 do
			for j = y1, y2 - 1 do
				full[i][j] = true
				if n == 1 then seed = seed or { i, j } end
			end
		end
	end
	-- the main bar alone: what hangs together with it
	if Get("barRingOn") == "main" then
		local keep, todo = {}, main and seed and { seed } or {}
		for i = 0, nx + 1 do keep[i] = {} end
		while _len(todo) > 0 do
			local c = table.remove(todo)
			local i, j = c[1], c[2]
			if full[i] and full[i][j] and not keep[i][j] then
				keep[i][j] = true
				todo[_len(todo) + 1] = { i + 1, j }
				todo[_len(todo) + 1] = { i - 1, j }
				todo[_len(todo) + 1] = { i, j + 1 }
				todo[_len(todo) + 1] = { i, j - 1 }
			end
		end
		full = keep
	end
	-- the edges that lie flat, with the corners at their ends
	for j = 1, ny + 1 do
		local kind, from
		for i = 1, nx + 1 do
			local under, over = full[i][j - 1], full[i][j]
			local now = under and not over and "top" or over and not under and "bottom" or nil
			if now ~= kind then
				if kind then
					local a, b, y = xs[from].at, xs[i].at, ys[j].at
					if kind == "top" then run(kind, a, b, y) else run(kind, b, a, y) end
					corner(a, y, true, (full[from - 1][j] and 1) ~= (full[from][j] and 1))
					corner(b, y, false, (full[i - 1][j] and 1) ~= (full[i][j] and 1))
				end
				kind, from = now, i
			end
		end
	end
	for i = 1, nx + 1 do
		local kind, from
		for j = 1, ny + 1 do
			local left, right = full[i - 1][j], full[i][j]
			local now = left and not right and "right" or right and not left and "left" or nil
			if now ~= kind then
				if kind then
					local a, b, x = ys[from].at, ys[j].at, xs[i].at
					if kind == "left" then run(kind, a, b, x) else run(kind, b, a, x) end
				end
				kind, from = now, j
			end
		end
	end
end

-- ------------------------------------------------------------------- Drawing and moving

local gone = 0
local function flow()
	for i, l in ipairs(look) do
		local off = gone * l[3] / (2 * LONG)
		for n = 1, used do
			local p = parts[n]
			local u = p.u - off
			u = u - math.floor(u * 2) / 2
			local v, t, kind = u + p.wide, p[i], p.kind
			if kind == "top" then
				t:SetTexCoord(u, 0, u, 1, v, 0, v, 1)
			elseif kind == "right" then
				t:SetTexCoord(u, 1, v, 1, u, 0, v, 0)
			elseif kind == "bottom" then
				t:SetTexCoord(v, 1, v, 0, u, 1, u, 0)
			else
				t:SetTexCoord(v, 0, u, 0, v, 1, u, 1)
			end
		end
	end
end

local last = ""
local function trace(anew)
	local main = collect()
	-- only when a bar has moved, come or gone
	local mark = main and "m" or "-"
	for i = 1, count do
		local q = rects[i]
		mark = mark .. string.format(" %d %d %d %d", q[1] + 0.5, q[2] + 0.5, q[3] + 0.5, q[4] + 0.5)
	end
	if mark == last and not anew then return end
	last = mark
	used, bends = 0, 0
	if count > 0 then outline(main) end
	local alpha = Get("barRingAlpha") / 100
	for list, n in pairs({ [parts] = used, [corners] = bends }) do
		for j, p in ipairs(list) do
			for i = 1, 2 do
				local l = look[i]
				if l and j <= n then
					_M.SetTexture(p[i], X.SKIN .. (list == parts and l[1] or l[2]))
					p[i]:SetVertexColor(l[4][1], l[4][2], l[4][3], alpha)
					p[i]:Show()
				else
					p[i]:Hide()
				end
			end
		end
	end
	flow()
end

local function rings()
	look = LOOKS[Get("barRing")]
	if not look and not holder then return end
	if not holder then
		holder = CreateFrame("Frame", "ForeverUIBarRings", UIParent)
		holder:SetAllPoints(UIParent)
		holder:SetFrameStrata("BACKGROUND")
		holder:SetFrameLevel(0)
		_M.SetScript(holder, "OnUpdate", function(self, elapsed)
			self.wait, self.look = (self.wait or 0) + elapsed, (self.look or 0) + elapsed
			if self.look > 0.5 then
				self.look = 0
				trace()
			end
			if self.wait < 0.04 then return end
			if Get("barRingFlow") then
				gone = gone + self.wait
				flow()
			end
			self.wait = 0
		end)
	end
	X.Shown(holder, look)
	k = Get("barRingSize") / 100
	if look then trace(true) end
end

local function ringed() return LOOKS[Get("barRing")] ~= nil end
R.Add("actionbars/general", D["Decoration"], rings, {
	{ "choice", "barRing", D["Glowing Edge"], D["Around the action bars, as the rings of the minimap."], "none",
		{ { "none", D["None"] }, { "runes", D["Runes"] }, { "sun", D["Sun"] }, { "nature", D["Nature"] }, { "shadow", D["Shadow"] } } },
	{ "choice", "barRingOn", D["Around"], D["Bars that touch the main bar count as part of it."], "all",
		{ { "all", D["All Bars"] }, { "main", D["Main Bar"] } }, usable = ringed },
	{ "check", "barRingFlow", D["Flowing"], D["The edge travels slowly around the bars."], true, usable = ringed },
	{ "slider", "barRingSize", D["Size"], nil, 100, 60, 160, 5, "%", usable = ringed },
	{ "slider", "barRingAlpha", D["Opacity"], nil, 80, 10, 100, 5, "%", usable = ringed },
})
end)
