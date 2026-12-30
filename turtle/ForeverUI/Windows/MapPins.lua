ForeverUI_File(function() setfenv(1, ForeverUI_Env)
-- On the maps of the zones: flight points, inns, dungeons and raids, graveyards. And the small map
-- grows pale while the character walks. After DragonUI's worldmap/mappins.lua and fade.lua.

local ForeverUI = ForeverUI or {}
_G.ForeverUI = ForeverUI

local R, X, D = ForeverUI.More, ForeverUI.Extras, ForeverUI.PanelTexts
local Get = R.Get
local P = ForeverUI.MapPins
local function small() return _G["WORLDMAP_WINDOWED"] == 1 end

-- on the sheet map-pins (256 x 128), and the size on the map
local ART = {
	dungeon = { 0, 50, 0, 50, 28, 28 }, raid = { 64, 114, 0, 50, 28, 28 }, grave = { 128, 140, 32, 48, 12, 16 }, inn = { 160, 192, 32, 64, 18, 18 },
	taxiN = { 128, 160, 0, 32, 18, 18 }, taxiA = { 160, 192, 0, 32, 18, 18 }, taxiH = { 192, 224, 0, 32, 18, 18 },
}
local WISH = { dungeon = "pinDungeons", raid = "pinDungeons", grave = "pinGraves", inn = "pinInns", taxi = "pinTaxis" }
local pins, layer = {}, nil
local names = P.names[GetLocale()] or {}

local function side(p)
	local mine = UnitFactionGroup("player")
	if p[4] == "N" or mine ~= "Alliance" and mine ~= "Horde" then return true end
	return (p[4] == "A") == (mine == "Alliance")
end

local function line(p)
	local kind, name = p[1], p[5] and (names[p[5]] or p[5])
	if kind == "taxi" then
		-- "place, zone"
		GameTooltip:AddLine(string.gsub(name, ",.*$", ""), 1, 0.82, 0)
		GameTooltip:AddLine(D["Flight Point"], 1, 1, 1)
	elseif kind == "inn" then
		GameTooltip:AddLine(D["Inn"], 1, 0.82, 0)
	elseif kind == "grave" then
		GameTooltip:AddLine(D["Graveyard"], 1, 0.82, 0)
	else
		GameTooltip:AddLine(name, 1, 0.82, 0)
		local levels = p[6] and (p[6] == p[7] and tostring(p[6]) or p[6] .. " - " .. p[7])
		GameTooltip:AddLine((kind == "raid" and D["Raid"] or D["Dungeon"]) .. (levels and "  (" .. levels .. ")" or ""), 1, 1, 1)
	end
	if p[4] ~= "N" and Get("pinOthers") then
		GameTooltip:AddLine(p[4] == "A" and (_G["FACTION_ALLIANCE"] or "Alliance") or (_G["FACTION_HORDE"] or "Horde"), 0.6, 0.6, 0.6)
	end
end

local function pin(i)
	local b = pins[i]
	if b then return b end
	b = CreateFrame("Button", nil, layer)
	b.art = _M.CreateTexture(b, nil, "ARTWORK")
	b.art:SetAllPoints(b)
	_M.RegisterForClicks(b, "LeftButtonUp", "RightButtonUp")
	_M.SetScript(b, "OnEnter", function(self)
		-- the client's own label, and the tooltip of the map, which the full map does not cover
		WorldMapFrameAreaLabel:SetText("")
		GameTooltip:SetParent(WorldMapFrame)
		GameTooltip:SetFrameStrata("TOOLTIP")
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		GameTooltip:ClearLines()
		-- those that lie on each other are told together
		for _, other in ipairs(pins) do
			if other:IsShown() and math.abs(other.x - self.x) < 12 and math.abs(other.y - self.y) < 12 then line(other.pin) end
		end
		GameTooltip:Show()
	end)
	_M.SetScript(b, "OnLeave", function()
		GameTooltip:Hide()
		GameTooltip:SetParent(UIParent)
		GameTooltip:SetFrameStrata("TOOLTIP")
	end)
	-- the map under it goes on working: a right click leaves the zone, a left one enters it
	_M.SetScript(b, "OnClick", function(self, button)
		WorldMapButton_OnClick(button or _G["arg1"], WorldMapButton)
	end)
	pins[i] = b
	return b
end

function P.Update()
	if not WorldMapFrame:IsVisible() then return end
	if not layer then
		layer = CreateFrame("Frame", "ForeverUIMapPins", WorldMapButton)
		layer:SetAllPoints(WorldMapButton)
		layer:SetFrameLevel(WorldMapButton:GetFrameLevel() + 2)
	end
	local n = 0
	local w, h, k = _M.GetWidth(WorldMapButton), _M.GetHeight(WorldMapButton), Get("pinSize") / 100
	for _, p in ipairs(P.zones[GetMapInfo() or ""] or {}) do
		if Get(WISH[p[1]]) and (side(p) or Get("pinOthers")) then
			n = n + 1
			local b, a = pin(n), ART[p[1]] or ART[p[1] .. p[4]]
			b.pin, b.x, b.y = p, p[2] * w, p[3] * h
			_M.SetTexture(b.art, X.SKIN .. "map-pins")
			b.art:SetTexCoord(a[1] / 256, a[2] / 256, a[3] / 128, a[4] / 128)
			b:SetWidth(a[5] * k)
			b:SetHeight(a[6] * k)
			b:ClearAllPoints()
			b:SetPoint("CENTER", layer, "TOPLEFT", b.x, -b.y)
			b:Show()
		end
	end
	for i = n + 1, _len(pins) do pins[i]:Hide() end
end
hooksecurefunc("WorldMapFrame_Update", function() P.Update() end)

-- ------------------------------------------------------------------- Pale while walking

local last, still, alpha = nil, 0, 1
local walker = CreateFrame("Frame", nil, WorldMapFrame)
walker.wait = 0
_M.SetScript(walker, "OnUpdate", function(self, elapsed)
	self.wait = self.wait + (elapsed or 0)
	if self.wait < 0.1 then return end
	local passed = self.wait
	self.wait = 0
	local want = 1
	if Get("mapFade") and small() then
		local x, y = GetPlayerMapPosition("player")
		local at = x .. ":" .. y
		if last and at ~= last then still = 0 else still = still + passed end
		last = at
		if still < 0.5 and x + y > 0 and not MouseIsOver(WorldMapFrame) then want = Get("mapFadeAlpha") / 100 end
	end
	if alpha == want then return end
	alpha = want > alpha and math.min(want, alpha + 0.15) or math.max(want, alpha - 0.1)
	WorldMapFrame:SetAlpha(alpha)
end)
_M.SetScript(walker, "OnShow", function() last, still = nil, 1 end)

-- ------------------------------------------------------------------- Options

R.Add("panels/worldmap", D["Map Pins"], P.Update, {
	{ "check", "pinTaxis", D["Flight Points"], nil, true },
	{ "check", "pinDungeons", D["Dungeons & Raids"], D["With the levels they are made for."], true },
	{ "check", "pinInns", D["Inns"], nil, true },
	{ "check", "pinGraves", D["Graveyards"], nil, false },
	{ "check", "pinOthers", D["Of the Other Faction Too"], nil, false },
	{ "slider", "pinSize", D["Pin Size"], nil, 100, 60, 180, 10, "%" },
})
R.Add("panels/worldmap", D["Fade While Moving"], nil, {
	{ "check", "mapFade", D["Fade While Moving"], D["The small map grows pale while you walk, unless the mouse is on it."], false, usable = function() return small() end },
	{ "slider", "mapFadeAlpha", D["Opacity When Faded"], nil, 40, 10, 90, 5, "%", usable = function() return Get("mapFade") end },
})
end)
