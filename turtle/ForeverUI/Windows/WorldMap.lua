ForeverUI_File(function() setfenv(1, ForeverUI_Env)
-- ForeverUI for 1.12: the world map. Turtle's map has its own small window and full screen modes
-- (WorldMapFrame_Minimize / _Maximize) with the client's scaling; the window gets camelot's metal
-- frame, a header with the continent and zone menus, and a line of coordinates.

local ForeverUI = ForeverUI or {}
_G.ForeverUI = ForeverUI

local Tpl = ForeverUI.Templates
local W = {}
ForeverUI.WorldMap = W

local N = { width = 724, height = 572, mapX = 11, mapY = -66, scale = 0.7, mapW = 1002, mapH = 668, footer = 38 }

local SEP = string.char(92)

local function place(r, ...)
	r:ClearAllPoints()
	r:SetPoint(_va(arg))
end

local function side(button, length)
	button:SetWidth(length)
	button:SetHeight(length)
end

-- the client's button in camelot's art, like the one of the spellbook
local function red(button, name)
	for state, file in pairs({ Normal = name, Pushed = name .. "-pressed", Highlight = "redbutton-highlight" }) do
		local t = button["Get" .. state .. "Texture"](button)
		if t then
			ForeverUI.SetAtlas(t, file, true)
			t:ClearAllPoints()
			t:SetAllPoints(button)
		end
	end
end

-- ShaguTweaks' coordinates stand at the same place
local function otherCoordinates()
	local st = _G["ShaguTweaks"]
	return st and st.T and (_G["ShaguTweaks_config"] or {})[st.T["World Map Coordinates"]] == 1 and WorldMapButton.coords ~= nil
end

local function windowed()
	return WORLDMAP_WINDOWED == 1
end

local function coordinates(x, y)
	return string.format("%.1f, %.1f", x * 100, y * 100)
end

-- The client writes the menus' text from the last list it filled, whichever that was: written here
-- from the map shown
function W.UpdateMenus()
	W.title:SetText(WorldMapFrameTitle:GetText() or WORLD_MAP or "")
	local continent, zone = GetCurrentMapContinent(), GetCurrentMapZone()
	local continents = { GetMapContinents() }
	local zones = continents[continent] and { GetMapZones(continent) } or {}
	WorldMapContinentDropDownText:SetText(continents[continent] or "")
	WorldMapZoneDropDownText:SetText(zones[zone] or "")
end

-- 1.12 has no text for it
local MOUSE_TEXT = MOUSE_LABEL or ({ deDE = "Maus", frFR = "Souris", esES = "Ratón", ruRU = "Мышь" })[GetLocale()] or "Mouse"

function W.UpdateCoordinates()
	if otherCoordinates() then
		W.player:SetText("")
		W.cursor:SetText("")
		return
	end
	local x, y = GetPlayerMapPosition("player")
	if x and y and (x > 0 or y > 0) then
		W.player:SetText(PLAYER .. ": |cffffffff" .. coordinates(x, y) .. "|r")
	else
		W.player:SetText("")
	end
	local scale = _M.GetEffectiveScale(WorldMapDetailFrame)
	local cx, cy = GetCursorPosition()
	local left, top = WorldMapDetailFrame:GetLeft(), WorldMapDetailFrame:GetTop()
	if not left or not top then return end
	cx = (cx / scale - left) / _M.GetWidth(WorldMapDetailFrame)
	cy = (top - cy / scale) / _M.GetHeight(WorldMapDetailFrame)
	if cx >= 0 and cx <= 1 and cy >= 0 and cy <= 1 then
		W.cursor:SetText(MOUSE_TEXT .. ": |cffffffff" .. coordinates(cx, cy) .. "|r")
	else
		W.cursor:SetText("")
	end
end

-- as small as the other large windows (Homes.lua), and never larger than the screen
function W.Scale()
	local width, height = ForeverUI.Scale.Size()
	return math.min(0.8 * (ForeverUI.More.Get("windowSize") or 100) / 100, (width - 20) / N.width, (height - 20) / N.height)
end

-- Lays the window out after the client has switched to its small mode
function W.Minimized()
	local f = WorldMapFrame
	f:SetScale(W.Scale())
	f:SetWidth(N.width)
	f:SetHeight(N.height)
	for i = 1, 8 do
		local t = _G["WorldMapFrameMinimizedTexture" .. i]
		if t then t:Hide() end
	end
	W.window:ClearAllPoints()
	W.window:SetAllPoints(f)
	-- offsets of a scaled frame are counted in its own scale
	WorldMapDetailFrame:SetScale(N.scale)
	WorldMapButton:SetScale(N.scale)
	place(WorldMapDetailFrame, "TOPLEFT", f, "TOPLEFT", N.mapX / N.scale, N.mapY / N.scale)
	-- the client and others move the client's title about: the window's own shows its text
	WorldMapFrameTitle:SetAlpha(0)
	for _, d in ipairs({ WorldMapContinentDropDown, WorldMapZoneDropDown }) do
		d:SetAlpha(1)
		_G[d:GetName() .. "Button"]:EnableMouse(true)
	end
	place(WorldMapContinentDropDown, "TOPLEFT", f, "TOPLEFT", 150, -30)
	place(WorldMapZoneDropDown, "LEFT", WorldMapContinentDropDown, "RIGHT", 70, 0)
	WorldMapZoomOutButton:Show()
	place(WorldMapZoomOutButton, "LEFT", WorldMapZoneDropDown, "RIGHT", 18, 0)
	place(WorldMapFrameCloseButton, "TOPRIGHT", f, "TOPRIGHT", 1, 1)
	side(WorldMapFrameCloseButton, 24)
	side(WorldMapFrameMaximizeButton, 24)
	place(WorldMapFrameMaximizeButton, "RIGHT", WorldMapFrameCloseButton, "LEFT", 1, 0)
end

function W.Maximized()
	WorldMapFrame:SetScale(1)
	-- the same frame around the large map, in place of the client's pictures (1024 x 768 around the
	-- guide, the map 10 from the left and 69 from the top)
	for i = 1, 12 do
		local t = _G["WorldMapFrameTexture" .. i]
		if t then t:Hide() end
	end
	place(W.window, "TOPLEFT", WorldMapPositioningGuide, "TOP", -511, -3)
	W.window:SetPoint("BOTTOMRIGHT", WorldMapPositioningGuide, "TOP", 511, -768)
	WorldMapFrameTitle:SetAlpha(0)
	place(WorldMapContinentDropDown, "TOP", WorldMapPositioningGuide, "TOP", -150, -38)
	place(WorldMapZoneDropDown, "LEFT", WorldMapContinentDropDown, "RIGHT", 40, 0)
	place(WorldMapZoomOutButton, "LEFT", WorldMapZoneDropDown, "RIGHT", 18, 0)
	place(WorldMapFrameCloseButton, "TOPRIGHT", W.window, "TOPRIGHT", 1, 1)
	side(WorldMapFrameCloseButton, 24)
	side(WorldMapFrameMinimizeButton, 24)
	place(WorldMapFrameMinimizeButton, "RIGHT", WorldMapFrameCloseButton, "LEFT", 1, 0)
end

function W.Skin()
	local f = WorldMapFrame
	if not f or f.foreverSkin or not WorldMapFrame_Minimize then return end
	-- the metal frame, on a carrier that fits both modes
	local window = CreateFrame("Frame", "ForeverUIWorldMapWindow", f)
	window:SetAllPoints(f)
	window:SetFrameLevel(f:GetFrameLevel())
	W.window = window
	local skin = Tpl.PortraitWindow(window, { portraitSide = 48, portraitX = 1, portraitY = 1.5 })
	f.foreverSkin = skin
	-- (over the black behind the large map, which lies on the same level)
	skin.rock:SetDrawLayer("BORDER")
	skin.stripes:SetDrawLayer("ARTWORK")
	SetPortraitToTexture(skin.portrait, "Interface" .. SEP .. "Icons" .. SEP .. "INV_Misc_Map_01")
	W.title = skin.title
	W.player = _M.CreateFontString(skin.banner, nil, "OVERLAY", "GameFontNormalSmall")
	W.player:SetPoint("BOTTOMLEFT", window, "BOTTOMLEFT", 16, 14)
	W.cursor = _M.CreateFontString(skin.banner, nil, "OVERLAY", "GameFontNormalSmall")
	W.cursor:SetPoint("BOTTOMRIGHT", window, "BOTTOMRIGHT", -16, 14)
	local wait = 0
	_M.SetScript(window, "OnUpdate", function(self, elapsed)
		wait = wait - elapsed
		if wait > 0 then return end
		wait = 0.1
		W.UpdateCoordinates()
		W.UpdateMenus()
	end)
	for _, b in ipairs({ WorldMapFrameMinimizeButton, WorldMapFrameMaximizeButton, WorldMapFrameCloseButton }) do
		b:SetFrameLevel(f:GetFrameLevel() + 26)
	end
	Tpl.CloseButton(WorldMapFrameCloseButton, f)
	red(WorldMapFrameMinimizeButton, "redbutton-condense")
	red(WorldMapFrameMaximizeButton, "redbutton-expand")
	Tpl.MenuStyle1(WorldMapContinentDropDown, 150, 26)
	Tpl.MenuStyle1(WorldMapZoneDropDown, 170, 26)
	Tpl.PanelButton(WorldMapZoomOutButton)
	-- their captions have no room in the header
	for _, d in ipairs({ WorldMapContinentDropDown, WorldMapZoneDropDown }) do
		local text = _G[d:GetName() .. "Text"]
		for _, r in ipairs({ _M.GetRegions(d) }) do
			if r:GetObjectType() == "FontString" and r ~= text then r:SetAlpha(0) end
		end
	end
	-- the client names the zone under the mouse even when the mouse is outside the map, which
	-- in a window happens all the time
	hooksecurefunc("WorldMapButton_OnUpdate", function()
		if MouseIsOver(WorldMapButton) then return end
		WorldMapFrame.areaName = nil
		if not WorldMapFrame.poiHighlight then WorldMapFrameAreaLabel:SetText("") end
		WorldMapHighlight:Hide()
	end)
	hooksecurefunc("WorldMapFrame_Minimize", W.Minimized)
	hooksecurefunc("WorldMapFrame_Maximize", W.Maximized)
	if windowed() then W.Minimized() else W.Maximized() end
end

W.Skin()

-- Whoever gives the map another layer gives it to the tooltip on it as well (1.12 passes it on to
-- the children): areas and marks were drawn over what it says
do
	local shown = _M.GetScript(WorldMapTooltip, "OnShow")
	_M.SetScript(WorldMapTooltip, "OnShow", function(self, ...)
		if self:GetFrameStrata() ~= "TOOLTIP" then self:SetFrameStrata("TOOLTIP") end
		_M.Raise(self)
		if shown then shown(self, _va(arg)) end
	end)
end

-- The first time only: open as a window, camelot's way. The client then remembers the choice.
local watcher = CreateFrame("Frame")
_M.RegisterEvent(watcher, "PLAYER_LOGIN")
_M.SetScript(watcher, "OnEvent", function()
	ForeverUIDB = ForeverUIDB or {}
	if not ForeverUIDB.mapWindowChosen and WorldMapFrame_Minimize then
		ForeverUIDB.mapWindowChosen = true
		if not windowed() then
			-- its "minimize" button path closes and opens the map around the change
			WORLDMAP_WINDOWED = 1
			WorldMapFrame_Minimize()
		end
	end
end)
end)
