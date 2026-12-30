ForeverUI_File(function() setfenv(1, ForeverUI_Env)
-- Turning rings around the round minimap, and the size of the player's arrow. The idea is that of
-- DragonUI's minimap_decorations.lua; the pictures are drawn by tools/skin.py.

local ForeverUI = ForeverUI or {}
_G.ForeverUI = ForeverUI

local R, X, D = ForeverUI.More, ForeverUI.Extras, ForeverUI.PanelTexts
local Get = R.Get

-- picture, size against the map, turns in a minute, color
local LOOKS = {
	runes = { { "ring-runes", 1.62, 0.5, { 0.35, 0.65, 1 } }, { "ring-line", 1.42, -0.8, { 0.35, 0.65, 1 } } },
	sun = { { "ring-rays", 1.75, 0.6, { 1, 0.55, 0.15 } }, { "ring-rays", 1.6, -0.9, { 1, 0.8, 0.3 } } },
	nature = { { "ring-leaves", 1.6, 0.4, { 0.45, 0.9, 0.35 } }, { "ring-line", 1.42, -0.6, { 0.5, 0.85, 0.4 } } },
	shadow = { { "ring-runes", 1.62, -0.7, { 0.7, 0.35, 0.95 } }, { "ring-rays", 1.65, 0.5, { 0.45, 0.2, 0.7 } } },
}

local holder
local function square()
	local border = Minimap.border
	return border and border.art and border:IsShown() or false
end
local function turn(t, angle)
	local c, s = math.cos(angle) * 0.5, math.sin(angle) * 0.5
	t:SetTexCoord(0.5 - c - s, 0.5 + s - c, 0.5 - c + s, 0.5 + s + c, 0.5 + c - s, 0.5 - s - c, 0.5 + c + s, 0.5 - s + c)
end
local function rings()
	local look = LOOKS[Get("mapRing")]
	if not look and not holder then return end
	if not holder then
		holder = CreateFrame("Frame", "ForeverUIMapRings", Minimap)
		holder:SetAllPoints(Minimap)
		-- under the border and the buttons
		holder:SetFrameLevel(math.max(0, Minimap:GetFrameLevel() - 1))
		holder.list = {}
		for i = 1, 2 do
			local t = _M.CreateTexture(holder, nil, "BACKGROUND")
			t:SetBlendMode("ADD")
			t:SetPoint("CENTER", Minimap, "CENTER", 0, 0)
			holder.list[i] = t
		end
		holder.angle = 0
		_M.SetScript(holder, "OnUpdate", function(self, elapsed)
			self.wait = (self.wait or 0) + elapsed
			if self.wait < 0.04 then return end
			local passed = self.wait
			self.wait = 0
			local away = square()
			if away ~= self.away then
				self.away = away
				for _, t in ipairs(self.list) do X.Shown(t, not away) end
			end
			if away or not Get("mapRingTurn") then return end
			self.angle = self.angle + passed / 60 * 2 * math.pi
			for i, t in ipairs(self.list) do turn(t, self.angle * self.look[i][3]) end
		end)
	end
	X.Shown(holder, look)
	if not look then return end
	holder.look = look
	local size = _M.GetWidth(Minimap)
	for i, t in ipairs(holder.list) do
		local l = look[i]
		_M.SetTexture(t, X.SKIN .. l[1])
		t:SetWidth(size * l[2] * Get("mapRingSize") / 100)
		t:SetHeight(size * l[2] * Get("mapRingSize") / 100)
		t:SetVertexColor(l[4][1], l[4][2], l[4][3], Get("mapRingAlpha") / 100)
		turn(t, 0)
	end
end

-- the arrow is a model the client hangs into the map without a name
local arrow
local function find()
	if arrow then return arrow end
	for _, child in ipairs({ Minimap:GetChildren() }) do
		if child:GetObjectType() == "Model" and not child:GetName() and child.GetModel then
			local model = child:GetModel()
			if type(model) == "string" and string.find(string.lower(model), "minimaparrow", 1, true) then arrow = child end
		end
	end
	return arrow
end
local function arrowSize(key)
	if not key and not R.Any("mapArrow") then return end
	local model = find()
	if model and model.SetModelScale then model:SetModelScale(Get("mapArrow") / 100) end
end

local function ringed() return LOOKS[Get("mapRing")] ~= nil end
R.Add("minimap", D["Decoration"], function(key)
	rings()
	if not key or key == "mapArrow" then arrowSize(key) end
end, {
	{ "choice", "mapRing", D["Rings"], D["Glowing rings around the round minimap."], "none",
		{ { "none", D["None"] }, { "runes", D["Runes"] }, { "sun", D["Sun"] }, { "nature", D["Nature"] }, { "shadow", D["Shadow"] } } },
	{ "check", "mapRingTurn", D["Turning"], nil, true, usable = ringed },
	{ "slider", "mapRingSize", D["Size"], nil, 100, 80, 130, 5, "%", usable = ringed },
	{ "slider", "mapRingAlpha", D["Opacity"], nil, 80, 10, 100, 5, "%", usable = ringed },
	{ "slider", "mapArrow", D["Player Arrow Size"], nil, 100, 60, 250, 10, "%" },
})
end)
