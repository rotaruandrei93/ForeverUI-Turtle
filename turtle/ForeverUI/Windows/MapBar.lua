ForeverUI_File(function() setfenv(1, ForeverUI_Env)
-- The navigation bar of the map's window: World > continent > zone, each with the list of the places
-- beside it (upstream's WorldMap.lua, camelot's navigationbar.xml). It takes the place of the two
-- menus of the client, whose lists it opens.

local ForeverUI = ForeverUI or {}
_G.ForeverUI = ForeverUI

local R, X, D, W = ForeverUI.More, ForeverUI.Extras, ForeverUI.PanelTexts, ForeverUI.WorldMap
if not W.window then return end

local NAV = {
	sheet = "Interface\\AddOns\\ForeverUI\\art\\helpframe\\cs_helptextures",
	tile = "Interface\\AddOns\\ForeverUI\\art\\helpframe\\cs_helptextures_tile",
	shadow = "Interface\\AddOns\\ForeverUI\\art\\common\\shadowoverlay-left",
	arrows = "Interface\\AddOns\\ForeverUI\\art\\buttons\\squarebuttontextures",
	squareUp = "Interface\\AddOns\\ForeverUI\\art\\buttons\\ui-squarebutton-up",
	squareDown = "Interface\\AddOns\\ForeverUI\\art\\buttons\\ui-squarebutton-down",
	ground = { 0, 1, 0.1875, 0.25390625 }, veil = { 0, 1, 0.2578125, 0.32421875 },
	up = { 0, 1, 0.0625, 0.12109375 }, down = { 0, 1, 0.125, 0.18359375 },
	hover = { 0.00195313, 0.25195313, 0.65625, 0.92187500 }, selected = { 0.00195313, 0.25195313, 0.375, 0.640625 },
	arrowUp = { 0.88867188, 0.92968750, 0.29687500, 0.53125000 }, arrowDown = { 0.63281250, 0.67382813, 0.75781250, 0.99218750 },
	menu = { 0.45312500, 0.64062500, 0.20312500, 0.01562500 },
	homeUp = { 0.0078125, 0.2421875 }, homeDown = { 0.2578125, 0.4921875 }, homeHover = { 0.5078125, 0.7421875 }, homeRight = 0.703125,
}

local bar = CreateFrame("Frame", "ForeverUIWorldMapNavBar", W.window)
W.bar = bar
bar:SetPoint("TOPLEFT", W.window, "TOPLEFT", 64, -28)
bar:SetPoint("BOTTOMRIGHT", W.window, "TOPRIGHT", -128, -60)

local function cell(t, file, c)
	_M.SetTexture(t, file)
	t:SetTexCoord(c[1], c[2], c[3], c[4])
end
local function over(b, file, c, d)
	for _, state in ipairs({ "Normal", "Pushed", "Disabled" }) do
		b["Set" .. state .. "Texture"](b, file)
		cell(b["Get" .. state .. "Texture"](b), file, state == "Pushed" and d or c)
	end
end
local function light(b, c)
	b:SetHighlightTexture(NAV.sheet)
	cell(b:GetHighlightTexture(), NAV.sheet, c)
	b:GetHighlightTexture():SetBlendMode("ADD")
end

local ground = _M.CreateTexture(bar, nil, "BACKGROUND")
ground:SetAllPoints(bar)
cell(ground, NAV.tile, NAV.ground)

local function label(b, x)
	local text = _M.CreateFontString(b, nil, "OVERLAY", "GameFontNormal")
	text:SetPoint("LEFT", b, "LEFT", x, 0)
	b.text = text
end

local function open(menu, anchor)
	_G["ToggleDropDownMenu"](1, nil, menu, anchor:GetName(), 0, 0)
	PlaySound("igMainMenuOptionCheckBoxOn")
end

-- World
local home = CreateFrame("Button", "ForeverUIWorldMapNavHome", bar)
home:SetHeight(30)
home:SetPoint("LEFT", bar, "LEFT", 0, 0)
label(home, 12)
home.text:SetText(D["World"])
local wide = math.min(128, home.text:GetStringWidth() + 46)
home:SetWidth(wide)
do
	local right = NAV.homeRight
	local left = right - wide / 128 * 0.25
	over(home, NAV.sheet, { left, right, NAV.homeUp[1], NAV.homeUp[2] }, { left, right, NAV.homeDown[1], NAV.homeDown[2] })
	light(home, { left, right + 0.01, NAV.homeHover[1], NAV.homeHover[2] })
	local shadow = _M.CreateTexture(home, nil, "OVERLAY")
	_M.SetTexture(shadow, NAV.shadow)
	shadow:SetWidth(30)
	shadow:SetHeight(30)
	shadow:SetPoint("LEFT", home, "LEFT", 0, 0)
end
_M.SetScript(home, "OnClick", function()
	PlaySound("igMainMenuOptionCheckBoxOn")
	SetMapZoom(0)
end)

local function button(n, menu)
	local b = CreateFrame("Button", "ForeverUIWorldMapNav" .. n, bar)
	b:SetHeight(30)
	over(b, NAV.tile, NAV.up, NAV.down)
	light(b, NAV.hover)
	label(b, 20)
	b.selected = _M.CreateTexture(b, nil, "ARTWORK")
	b.selected:SetAllPoints(b)
	cell(b.selected, NAV.sheet, NAV.selected)
	b.tip = _M.CreateTexture(b, nil, "OVERLAY")
	b.tip:SetWidth(21)
	b.tip:SetHeight(30)
	b.tip:SetPoint("LEFT", b, "RIGHT", 0, 0)
	cell(b.tip, NAV.sheet, NAV.arrowUp)
	_M.SetScript(b, "OnMouseDown", function(self) if not self.here then cell(self.tip, NAV.sheet, NAV.arrowDown) end end)
	_M.SetScript(b, "OnMouseUp", function(self) cell(self.tip, NAV.sheet, NAV.arrowUp) end)
	_M.RegisterForClicks(b, "LeftButtonUp", "RightButtonUp")
	-- the place shown has only its list left to give
	_M.SetScript(b, "OnClick", function(self, mouse)
		if self.here or mouse == "RightButton" then return open(menu, self) end
		PlaySound("igMainMenuOptionCheckBoxOn")
		SetMapZoom(GetCurrentMapContinent())
	end)
	local m = CreateFrame("Button", "ForeverUIWorldMapNavMenu" .. n, b)
	m:SetWidth(27)
	m:SetHeight(30)
	m:SetPoint("RIGHT", b, "RIGHT", -2, 0)
	m.art = _M.CreateTexture(m, nil, "OVERLAY")
	m.art:SetWidth(12)
	m.art:SetHeight(12)
	m.art:SetPoint("CENTER", m, "CENTER", 0, -1)
	cell(m.art, NAV.arrows, NAV.menu)
	m.back = _M.CreateTexture(m, nil, "ARTWORK")
	_M.SetTexture(m.back, NAV.squareUp)
	m.back:SetWidth(32)
	m.back:SetHeight(32)
	m.back:SetPoint("CENTER", m, "CENTER", 0, 0)
	m.back:Hide()
	_M.SetScript(m, "OnEnter", function(self) self.back:Show() end)
	_M.SetScript(m, "OnLeave", function(self)
		self.back:Hide()
		_M.SetTexture(self.back, NAV.squareUp)
	end)
	_M.SetScript(m, "OnMouseDown", function(self) _M.SetTexture(self.back, NAV.squareDown) end)
	_M.SetScript(m, "OnMouseUp", function(self) _M.SetTexture(self.back, NAV.squareUp) end)
	_M.SetScript(m, "OnClick", function(self) open(menu, b) end)
	return b
end
local continent, zone = button("Continent", WorldMapContinentDropDown), button("Zone", WorldMapZoneDropDown)
bar.home, bar.continent, bar.zone = home, continent, zone

local veil = CreateFrame("Frame", nil, bar)
veil:SetAllPoints(bar)
local shade = _M.CreateTexture(veil, nil, "OVERLAY")
shade:SetAllPoints(veil)
cell(shade, NAV.tile, NAV.veil)

local function set(b, name, last, here, level)
	X.Shown(b, name)
	if not name then return last end
	b.text:SetText(name)
	b:SetWidth(b.text:GetStringWidth() + 53)
	b:ClearAllPoints()
	b:SetPoint("LEFT", last, "RIGHT", last == home and -15 or 0, 0)
	b.here = here
	X.Shown(b.selected, here)
	-- a button's tip lies over the next one
	b:SetFrameLevel(level)
	return b
end

function W.UpdateBar()
	if not bar:IsShown() then return end
	local c, z = GetCurrentMapContinent(), GetCurrentMapZone()
	local names = { GetMapContinents() }
	local first = c and c > 0 and names[c] or nil
	local second = first and z and z > 0 and ({ GetMapZones(c) })[z] or nil
	local text = (first or "") .. "/" .. (second or "")
	if bar.text == text then return end
	bar.text = text
	local level = bar:GetFrameLevel()
	home:SetFrameLevel(level + 3)
	set(zone, second, set(continent, first, home, not second, level + 2), true, level + 1)
	veil:SetFrameLevel(level + 5)
end

local function apply()
	local small = _G["WORLDMAP_WINDOWED"] == 1
	local on = R.Get("mapBar")
	-- (the large map has the box for the unexplored places to the left of it)
	bar:SetPoint("TOPLEFT", W.window, "TOPLEFT", small and 64 or 150, -28)
	X.Shown(bar, on)
	for _, d in ipairs({ WorldMapContinentDropDown, WorldMapZoneDropDown }) do
		d:SetAlpha(on and 0 or 1)
		_G[d:GetName() .. "Button"]:EnableMouse(not on and true or false)
	end
	WorldMapZoomOutButton:ClearAllPoints()
	if on then
		WorldMapZoomOutButton:SetPoint("RIGHT", W.window, "TOPRIGHT", -12, -44)
	else
		WorldMapZoomOutButton:SetPoint("LEFT", WorldMapZoneDropDown, "RIGHT", 18, 0)
	end
	bar.text = nil
	W.UpdateBar()
end
hooksecurefunc(W, "UpdateMenus", W.UpdateBar)
hooksecurefunc("WorldMapFrame_Minimize", apply)
hooksecurefunc("WorldMapFrame_Maximize", apply)

R.Add("panels/worldmap", D["World Map"], apply, {
	{ "check", "mapBar", D["Navigation Bar"], D["World, continent and zone in one bar in the map's window. Click a name to go there, its arrow for the places beside it."], true },
})
end)
