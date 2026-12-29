ForeverUI_File(function() setfenv(1, ForeverUI_Env)
if ForeverUI.Aside("hud") then return end









ForeverUI = ForeverUI or {}



-- local CLUSTER_W, CLUSTER_H = 256, 256
local MOUSE_MARGINS = { 30, 10, 0, 30 }   

local ATLAS_FRAME = "ui-hud-minimap-frame-c60"
-- local FRAME_W, FRAME_H = 253, 253
local MASK_PATH = "Interface\\AddOns\\ForeverUI\\art\\hud\\uiminimapmaskgeneralc60"

-- local CONTAINER_X, CONTAINER_Y = 10, -30
-- local MAP_SIDE = 198




-- local CLIENT_MAP = 140
local MAP_SCALE = 198 / 140



local ARROWS = {
	path = "Interface\\AddOns\\ForeverUI\\art\\minimap\\",
	{ method = "SetStaticPOIArrowTexture", file = "rotating-minimaparrow" },
	{ method = "SetPOIArrowTexture", file = "rotating-minimapguidearrow" },
	{ method = "SetCorpsePOIArrowTexture", file = "rotating-minimapcorpsearrow" },
}





local BAR_ATLAS = "ui-hud-minimap-header-button"
-- local BAR_W, BAR_H = 152, 23
-- local BAR_X, BAR_Y = 10, 0
-- local TEXT_W, TEXT_H = 110, 12
-- local TEXT_X, TEXT_Y = 8, 0
-- local HOVER_ALPHA, PRESS_ALPHA = 0.1, 0.2




-- local TRACKING_SIDE = 17
-- local TRACKING_X = 0
-- local TRACKING_BUTTON = 23
-- local MAIL_W, MAIL_H = 32, 24


-- local ZOOM_ZONE = 40
-- local ZOOM_ZONE_X, ZOOM_ZONE_Y = 77, -77

-- local ZOOM_SIDE = 26
-- local ZOOM_PLUS_W, ZOOM_PLUS_H = 12, 12
-- local ZOOM_PLUS_X, ZOOM_PLUS_Y = 88, -47
-- local ZOOM_MINUS_W, ZOOM_MINUS_H = 12, 6
-- local ZOOM_MINUS_X, ZOOM_MINUS_Y = 68, -73



local ATLAS_CYCLE = "ui-hud-minimap-frame-cycle-c60"
local ATLAS_DAY = "ui-hud-minimap-daycycle-c60"
local ATLAS_NIGHT = "ui-hud-minimap-nightcycle-c60"
-- local CYCLE_SIDE = 42
-- local ORB_SIDE = 33
-- local CYCLE_X, CYCLE_Y = 55, 86
-- local CYCLE_LEVEL = 5
-- local DAWN, DUSK = 6, 18
-- local CYCLE_PERIOD = 60          



-- local DIFFICULTY_X, DIFFICULTY_Y = 0, 2






local CALENDAR = { L = 23, H = 23, X = -4, ATLAS = "ui-hud-minimap-calendar-button" }




local CLOCK = {
	L = 40, H = 16, X = -7, Y = 0,
	MARGINS = { 8, 5, 3, 3 },
	TEXT_X = 3, TEXT_Y = 0,


	FONT = "Fonts\\FRIZQT__.TTF", SIZE = 10,
}



local COORD = {
	L = 90, H = 10, Y = -18,
	INTERVAL = 0.1,
	INTEGER = "%d, %d",          
	TENTHS = "%.1f, %.1f",    
}




-- local RING_RADIUS = 100
local RING_ITEMS = {
	{ name = "LFTMinimapButton", angle = 178 },
	{ name = "TWMiniMapBattlefieldFrame", angle = 200 },
	{ name = "EBC_Minimap", angle = 222 },
	{ name = "MinimapShopFrame", angle = 244 },
	{ name = "MiniMapBattlefieldFrame", angle = 288 },
	{ name = "MiniMapMeetingStoneFrame", angle = 156 },
}










local FOREIGN = {
	LEVEL = 6,            
	
	
	EDGE = 74,
	SCAN = 1,             
	
	OWN = { "^MiniMap", "^Minimap", "^ForeverUI", "^GameTimeFrame$", "^LFT", "^TWMiniMap", "^EBC" },
}

local PREFIX = "|cff66ccffForeverUI|r "
local L = ForeverUI.L

local function say(message)
	DEFAULT_CHAT_FRAME:AddMessage(PREFIX .. message)
end




local function suppress(region)
	if not region then
		return
	end
	if region.SetTexture then
		_M.SetTexture(region, nil)
	end
	if region.SetAlpha then
		region:SetAlpha(0)
	end
	if region.Hide then
		region:Hide()
	end
end





local function applyButtonState(button, state, name)
	local e = ForeverUI.AtlasEntry(name)
	if not e then
		return nil
	end
	if not button["Get" .. state .. "Texture"] then
		
		if state ~= "Normal" then
			return nil
		end
		if not button.foreverImage then
			button.foreverImage = _M.CreateTexture(button, nil, "ARTWORK")
			button.foreverImage:SetAllPoints(button)
		end
		ForeverUI.SetAtlas(button.foreverImage, name, true)
		return button.foreverImage
	end
	local texture = button["Get" .. state .. "Texture"](button)
	if not texture then
		button["Set" .. state .. "Texture"](button, e[1])
		texture = button["Get" .. state .. "Texture"](button)
	end
	if texture then
		ForeverUI.SetAtlas(texture, name, true)
	end
	return texture
end


local function placeOnRing(frame, map, angle)
	local radians = angle * math.pi / 180
	frame:ClearAllPoints()
	frame:SetPoint("CENTER", map, "CENTER",
		100 * math.cos(radians), 100 * math.sin(radians))
end

local M = {}
ForeverUI.Minimap = M



local function reparent(frame, parent)
	if frame:GetParent() ~= parent then
		frame:SetParent(parent)
	end
end




local function addGlow(target, host, atlas)
	if target.foreverGlow then
		return target.foreverGlow
	end
	local glow = _M.CreateTexture(host, nil, "OVERLAY")
	ForeverUI.SetAtlas(glow, atlas, true)
	glow:SetAllPoints(host)
	glow:SetBlendMode("ADD")
	glow:Hide()
	target.foreverGlow = glow
	local function paint()
		if target.foreverPressed then
			glow:SetAlpha(0.2)
			glow:Show()
		elseif target.foreverHovered then
			glow:SetAlpha(0.1)
			glow:Show()
		else
			glow:Hide()
		end
	end
	_M.HookScript(target, "OnEnter", function(self) self.foreverHovered = true paint() end)
	_M.HookScript(target, "OnLeave", function(self) self.foreverHovered, self.foreverPressed = nil, nil paint() end)
	_M.HookScript(target, "OnMouseDown", function(self) self.foreverPressed = true paint() end)
	_M.HookScript(target, "OnMouseUp", function(self) self.foreverPressed = nil paint() end)
	return glow
end



function M.updateCalendar()
	local button = _G["GameTimeFrame"]
	if not button then
		return
	end
	suppress(_G["GameTimeTexture"])
	applyButtonState(button, "Normal", CALENDAR.ATLAS)
	applyButtonState(button, "Pushed", CALENDAR.ATLAS)
	
	local highlight = button.GetHighlightTexture and button:GetHighlightTexture()
	if highlight then
		highlight:SetAlpha(0)
	end
	local text = button.GetFontString and button:GetFontString()
	if text then
		text:SetAlpha(0)
	end
end



function M.skinClock()
	local bar = M.bar
	
	if bar and not M.clock then
		M.clock = CreateFrame("Button", "ForeverUIMinimapClock", M.cluster)
		M.clock.text = _M.CreateFontString(M.clock, nil, "OVERLAY", "GameFontHighlightSmall")
		M.clock.wait = 0
		_M.SetScript(M.clock, "OnUpdate", function(self, elapsed)
			self.wait = self.wait - elapsed
			if self.wait > 0 then
				return
			end
			self.wait = 1
			local hour, minute = GetGameTime()
			self.text:SetText(string.format("%d:%02d", hour, minute))
		end)
		_M.SetScript(M.clock, "OnEnter", function(self)
			GameTooltip:SetOwner(self, "ANCHOR_BOTTOMLEFT")
			GameTimeFrame_UpdateTooltip(GetGameTime())
		end)
		_M.SetScript(M.clock, "OnLeave", function() GameTooltip:Hide() end)
	end
	local clock = M.clock
	if not clock or not bar then
		return
	end
	local text = clock.text
	reparent(clock, M.cluster)
	clock:SetWidth(CLOCK.L)
	clock:SetHeight(CLOCK.H)
	clock:ClearAllPoints()
	clock:SetPoint("RIGHT", bar, "RIGHT", CLOCK.X, CLOCK.Y)
	
	clock:SetFrameLevel(bar:GetFrameLevel() + 2)
	clock:SetHitRectInsets(CLOCK.MARGINS[1], CLOCK.MARGINS[2],
		CLOCK.MARGINS[3], CLOCK.MARGINS[4])
	if text then
		text:SetFont(CLOCK.FONT, CLOCK.SIZE)
		text:SetShadowOffset(1, -1)
		text:SetShadowColor(0, 0, 0, 1)
		text:SetTextColor(1, 1, 1)
		text:ClearAllPoints()
		text:SetPoint("CENTER", clock, "CENTER", CLOCK.TEXT_X, CLOCK.TEXT_Y)
	end
	
	if not M.alarmHooked and hooksecurefunc and TimeManager_FireAlarm and TimeManager_TurnOffAlarm then
		hooksecurefunc("TimeManager_FireAlarm", function()
			local glow, ticker = _G["TimeManagerAlarmFiredTexture"], _G["TimeManagerClockTicker"]
			if glow then
				if UIFrameFlashStop then UIFrameFlashStop(glow) end
				glow:SetAlpha(1)
				glow:Hide()
			end
			if ticker and UIFrameFlash then
				UIFrameFlash(ticker, 0.5, 0.5, -1)
			end
		end)
		hooksecurefunc("TimeManager_TurnOffAlarm", function()
			local ticker = _G["TimeManagerClockTicker"]
			if ticker then
				if UIFrameFlashStop then UIFrameFlashStop(ticker) end
				ticker:SetAlpha(1)
				ticker:Show()
			end
		end)
		M.alarmHooked = true
	end
	M.clockSkinned = true
end




function M.recenterWorldMap()
	if SetMapToCurrentZone and not (WorldMapFrame and WorldMapFrame:IsShown()) then
		SetMapToCurrentZone()
	end
end

function M.updateCoordinates()
	local coords = M.coords
	if not coords then
		return
	end
	local x, y = 0, 0
	if GetPlayerMapPosition then
		x, y = GetPlayerMapPosition("player")
	end
	if not x or not y or (x == 0 and y == 0) then
		coords.text:SetText("")
		return
	end
	if GetCVar and GetCVar("coordsByTenths") == "1" then
		coords.text:SetText(string.format(COORD.TENTHS, x * 100, y * 100))
	else
		coords.text:SetText(string.format(COORD.INTEGER,
			math.floor(x * 100 + 0.5), math.floor(y * 100 + 0.5)))
	end
end




local function applyScale(k)
	local map = M.map
	if not map then
		return
	end
	M.scale = k
	map:SetScale(k)
	map:SetWidth(198 / k)
	map:SetHeight(198 / k)
	for _, childFrame in ipairs({ _G["MinimapBackdrop"], M.zoomZone }) do
		if childFrame then
			childFrame:SetScale(1 / k)
		end
	end
	if M.adoptForeign then
		M.adoptForeign()
	end
end




local atan2 = math.atan2 or function(y, x) return math.atan(y, x) end
local adopted = {}
local placing = false

local function isForeign(frame)
	if adopted[frame] then
		return true
	end
	local kind = frame.GetObjectType and frame:GetObjectType()
	if kind ~= "Button" and kind ~= "CheckButton" then
		return false
	end
	
	local name = frame:GetName()
	if not name then
		return false
	end
	for _, pattern in ipairs(FOREIGN.OWN) do
		if _str.find(name, pattern) then
			return false
		end
	end
	return true
end

local function savedAngles()
	ForeverUIDB = ForeverUIDB or {}
	ForeverUIDB.minimapButtons = ForeverUIDB.minimapButtons or {}
	return ForeverUIDB.minimapButtons
end


local function cursorAngle()
	local map = M.map
	local mx, my = map:GetCenter()
	local x, y = GetCursorPosition()
	local s = _M.GetEffectiveScale(map)
	if not mx or not x or not s or s == 0 then
		return nil
	end
	return math.deg(atan2(y / s - my, x / s - mx))
end


local POINT_X = { LEFT = 0, RIGHT = 1 }
local POINT_Y = { TOP = 1, BOTTOM = 0 }
local function pointFraction(point)
	point = point or "CENTER"
	local fx, fy = 0.5, 0.5
	for word, v in pairs(POINT_X) do
		if _str.find(point, word) then fx = v end
	end
	for word, v in pairs(POINT_Y) do
		if _str.find(point, word) then fy = v end
	end
	return fx, fy
end



local function askedAngle(button, point, relative, relativePoint, x, y)
	if relative ~= M.map and relative ~= "Minimap" then
		return nil
	end
	local side = _M.GetWidth(M.map)
	local px, py = pointFraction(point)
	local rx, ry = pointFraction(relativePoint or point)
	local cx = (rx - 0.5) * side + (x or 0) - (px - 0.5) * (_M.GetWidth(button) or 0)
	local cy = (ry - 0.5) * side + (y or 0) - (py - 0.5) * (_M.GetHeight(button) or 0)
	if cx == 0 and cy == 0 then
		return nil
	end
	return math.deg(atan2(cy, cx)), math.sqrt(cx * cx + cy * cy)
end



local function fitForeign(button)
	local cluster, parent = M.cluster, button:GetParent()
	local ps = parent and _M.GetEffectiveScale(parent)
	if ps and ps > 0 then
		button:SetScale(_M.GetEffectiveScale(cluster) / ps)
	end
	if button:GetFrameStrata() ~= cluster:GetFrameStrata() then
		button:SetFrameStrata(cluster:GetFrameStrata())
	end
	local backdrop = _G["MinimapBackdrop"]
	button:SetFrameLevel((backdrop and backdrop:GetFrameLevel() or button:GetFrameLevel())
		+ FOREIGN.LEVEL)
end


local function finishDrag(button)
	button.foreverDragging = nil
	local name = button:GetName()
	if name and button.foreverAngle then
		savedAngles()[name] = button.foreverAngle
	end
end


local function placeForeign(button, point, relative, relativePoint, x, y)
	if placing or not M.map or not M.cluster then
		return
	end
	if InCombatLockdown() and button.IsProtected and _M.IsProtected(button) then
		return
	end
	if not point then
		point, relative, relativePoint, x, y = _M.GetPoint(button, 1)
	end
	local angle, distance = askedAngle(button, point, relative, relativePoint, x, y)
	if not angle or distance < FOREIGN.EDGE then
		
		
		return
	end
	
	
	local down = IsMouseButtonDown and IsMouseButtonDown("LeftButton")
	if button.foreverDragging and not down then
		finishDrag(button)
	end
	if button.foreverDragging or (down and _M.IsMouseOver(button)) then
		button.foreverDragging = true
		angle = cursorAngle() or angle
	else
		local name = button:GetName()
		angle = (name and savedAngles()[name]) or angle
	end
	button.foreverAngle = angle
	fitForeign(button)
	placing = true
	placeOnRing(button, M.map, angle)
	placing = false
end

local function adopt(button)
	if not adopted[button] then
		adopted[button] = true
		hooksecurefunc(button, "SetPoint", placeForeign)
		_M.HookScript(button, "OnDragStart", function(self) self.foreverDragging = true end)
		local function drop(self)
			if self.foreverDragging then
				finishDrag(self)
			end
		end
		_M.HookScript(button, "OnDragStop", drop)
		_M.HookScript(button, "OnMouseUp", drop)
		_M.HookScript(button, "OnHide", drop)
	end
	placeForeign(button)
end


local function adoptForeign()
	if not M.map or not M.cluster then
		return
	end
	for _, host in ipairs({ M.map, _G["MinimapBackdrop"] }) do
		if host then
			for _, child in ipairs({ host:GetChildren() }) do
				if isForeign(child) then
					adopt(child)
				end
			end
		end
	end
end

M.adoptForeign = adoptForeign
M.foreignButtons = adopted



local function childCount()
	local backdrop = _G["MinimapBackdrop"]
	return (M.map and M.map:GetNumChildren() or 0) + (backdrop and backdrop:GetNumChildren() or 0)
end

local scanner = CreateFrame("Frame")
M.scanner = scanner
scanner.wait, scanner.count = 0, -1
_M.SetScript(scanner, "OnUpdate", function(self, elapsed)
	self.wait = self.wait - (elapsed or 0)
	if self.wait > 0 then
		return
	end
	self.wait = FOREIGN.SCAN
	local count = childCount()
	if count ~= self.count then
		self.count = count
		adoptForeign()
	end
end)

M.applyScale = applyScale


local function build()
	
	if ForeverUI.Integrations.OtherMinimap() then
		return false
	end
	local cluster = _G["MinimapCluster"]
	local map = _G["Minimap"]
	local background = _G["MinimapBackdrop"]

	if not cluster or not map or not background then
		say(L.MINIMAP_DEBUG_NO_CLIENT_FRAMES)
		return false
	end

	if not ForeverUI.SetAtlas then
		say(L.MINIMAP_DEBUG_NO_ATLASUTIL)
		return false
	end

	M.cluster = cluster
	M.map = map

	
	cluster:SetWidth(256)
	cluster:SetHeight(256)
	
	
	if cluster:GetFrameStrata() ~= "LOW" then
		cluster:SetFrameStrata("LOW")
	end
	cluster:SetHitRectInsets(MOUSE_MARGINS[1], MOUSE_MARGINS[2],
		MOUSE_MARGINS[3], MOUSE_MARGINS[4])
	
	
	
	cluster:EnableMouse(false)

	suppress(_G["MinimapBorderTop"])
	suppress(_G["MinimapToggleButton"])

	
	local container = M.container
	if not container then
		container = CreateFrame("Frame", "ForeverUIMinimapContainer", cluster)
		M.container = container
	end
	container:SetWidth(253)
	container:SetHeight(253)
	container:ClearAllPoints()
	container:SetPoint("TOP", cluster, "TOP", 10, (-30))

	reparent(map, container)
	map:ClearAllPoints()
	map:SetPoint("CENTER", container, "CENTER", 0, 0)
	map:SetMaskTexture(MASK_PATH)
	for _, arrow in ipairs(ARROWS) do
		if map[arrow.method] then
			map[arrow.method](map, ARROWS.path .. arrow.file)
		end
	end

	
	
	
	background:SetWidth(253)
	background:SetHeight(253)
	background:ClearAllPoints()
	background:SetPoint("CENTER", map, "CENTER", 0, 0)

	suppress(_G["MinimapBorder"])
	suppress(_G["MinimapNorthTag"])
	suppress(_G["MinimapCompassTexture"])

	local ring = M.ring
	if not ring then
		ring = _M.CreateTexture(background, nil, "ARTWORK")
		M.ring = ring
	end
	ForeverUI.SetAtlas(ring, ATLAS_FRAME, true)
	ring:SetWidth(253)
	ring:SetHeight(253)
	ring:ClearAllPoints()
	ring:SetPoint("CENTER", background, "CENTER", 0, 0)

	
	local bar = M.bar
	if not bar then
		bar = CreateFrame("Frame", "ForeverUIMinimapBorderTop", cluster)
		M.bar = bar
		bar.background = _M.CreateTexture(bar, nil, "BACKGROUND")
		ForeverUI.SetAtlas(bar.background, BAR_ATLAS, true)
		bar.background:SetAllPoints(bar)
	end
	bar:SetWidth(152)
	bar:SetHeight(23)
	bar:ClearAllPoints()
	bar:SetPoint("TOP", cluster, "TOP", 10, 0)

	local zoneButton = _G["MinimapZoneTextButton"]
	if zoneButton then
		reparent(zoneButton, cluster)
		
		zoneButton:ClearAllPoints()
		zoneButton:SetAllPoints(bar)
		zoneButton:SetFrameLevel(bar:GetFrameLevel() + 1)
		addGlow(zoneButton, bar, BAR_ATLAS)
	end

	local zoneText = _G["MinimapZoneText"]
	if zoneText then
		
		local r, g, b = zoneText:GetTextColor()
		_M.SetFontObject(zoneText, GameFontHighlightSmall)
		if r then
			zoneText:SetTextColor(r, g, b)
		end
		zoneText:SetWidth(110)
		zoneText:SetHeight(12)
		zoneText:ClearAllPoints()
		zoneText:SetPoint("LEFT", zoneButton or bar, "LEFT", 8, 0)
		zoneText:SetDrawLayer("OVERLAY")
		zoneText:SetJustifyH("LEFT")
		zoneText:SetJustifyV("MIDDLE")
	end

	
	local tracking = _G["MiniMapTrackingFrame"]
	if tracking then
		reparent(tracking, cluster)
		tracking:SetWidth(17)
		tracking:SetHeight(17)
		tracking:ClearAllPoints()
		tracking:SetPoint("RIGHT", bar, "LEFT", 0, 0)
		tracking:SetFrameLevel(bar:GetFrameLevel() + 1)

		
		suppress(_G["MiniMapTrackingBorder"])
		local icon = _G["MiniMapTrackingIcon"]
		icon:ClearAllPoints()
		icon:SetWidth(15)
		icon:SetHeight(15)
		icon:SetPoint("CENTER", tracking, "CENTER", 0, 0)
		icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)

		local button = _G["MiniMapTrackingButton"]
		if button then
			button:SetWidth(23)
			button:SetHeight(23)
			button:ClearAllPoints()
			button:SetPoint("CENTER", tracking, "CENTER", 0, 0)
			button:SetHitRectInsets(0, 0, 0, 0)

			suppress(_G["MiniMapTrackingButtonBorder"])
			suppress(_G["MiniMapTrackingButtonShine"])

			applyButtonState(button, "Normal", "ui-hud-minimap-tracking-button")
			applyButtonState(button, "Pushed", "ui-hud-minimap-tracking-button")
			local highlight = button.GetHighlightTexture and button:GetHighlightTexture()
			if highlight then
				highlight:SetAlpha(0)
			end
			addGlow(button, button, "ui-hud-minimap-tracking-button")
		end
	end

	
	local rowLine = M.rowLine
	if not rowLine then
		rowLine = CreateFrame("Frame", "ForeverUIMinimapIndicators", cluster)
		M.rowLine = rowLine
	end
	rowLine:SetWidth(32)
	rowLine:SetHeight(24)
	rowLine:ClearAllPoints()
	rowLine:SetPoint("TOPLEFT", bar, "BOTTOMLEFT", 0, 0)

	local mail = _G["MiniMapMailFrame"]
	if mail then
		reparent(mail, rowLine)
		mail:SetWidth(32)
		mail:SetHeight(24)
		mail:ClearAllPoints()
		mail:SetPoint("TOPLEFT", rowLine, "TOPLEFT", 0, 0)

		suppress(_G["MiniMapMailIcon"])
		suppress(_G["MiniMapMailBorder"])

		if not M.mailIcon then
			M.mailIcon = _M.CreateTexture(mail, nil, "ARTWORK")
		end
		ForeverUI.SetAtlas(M.mailIcon, "ui-hud-minimap-mail-icon")
		M.mailIcon:ClearAllPoints()
		M.mailIcon:SetPoint("TOPLEFT", mail, "TOPLEFT", 0, 0)
	end

	
	
	local zoomZone = M.zoomZone
	if not zoomZone then
		zoomZone = CreateFrame("Frame", "ForeverUIMinimapZoomHitArea", map)
		zoomZone:EnableMouse(true)
		zoomZone:SetFrameStrata("BACKGROUND")
		M.zoomZone = zoomZone
	end
	zoomZone:SetWidth(40)
	zoomZone:SetHeight(40)
	zoomZone:ClearAllPoints()
	zoomZone:SetPoint("CENTER", map, "CENTER", 77, (-77))

	local plus = _G["MinimapZoomIn"]
	local minus = _G["MinimapZoomOut"]

	local function skinZoom(button, width, height, x, y, name)
		if not button then
			return
		end
		button:SetWidth(width)
		button:SetHeight(height)
		button:ClearAllPoints()
		button:SetPoint("CENTER", map, "CENTER", x, y)
		
		button:SetHitRectInsets(0, 0, 0, 0)
		applyButtonState(button, "Normal", name)
		applyButtonState(button, "Pushed", name .. "-down")

		
		
		local disabled = applyButtonState(button, "Disabled", name)
		if disabled and not (disabled.SetDesaturated and _M.SetDesaturated(disabled, true)) then
			disabled:SetVertexColor(0.45, 0.45, 0.45)
		end

		
		local hover = applyButtonState(button, "Highlight", name .. "-mouseover")
		if hover then
			hover:SetBlendMode("BLEND")
		end
		button:SetWidth(26)
		button:SetHeight(26)
		for _, state in ipairs({ "Normal", "Pushed", "Disabled", "Highlight" }) do
			local texture = button["Get" .. state .. "Texture"](button)
			if texture then
				texture:ClearAllPoints()
				texture:SetWidth(width)
				texture:SetHeight(height)
				texture:SetPoint("CENTER", button, "CENTER", 0, 0)
			end
		end
		if not button.foreverDisc then
			local disc = _M.CreateTexture(button, nil, "BACKGROUND")
			ForeverUI.SetAtlas(disc, ATLAS_NIGHT, true)
			disc:SetVertexColor(0.1, 0.08, 0.06)
			disc:SetWidth(26 - 6)
			disc:SetHeight(26 - 6)
			disc:SetPoint("CENTER", button, "CENTER", 0, 0)
			local rim = _M.CreateTexture(button, nil, "BORDER")
			ForeverUI.SetAtlas(rim, ATLAS_CYCLE, true)
			rim:SetAllPoints(button)
			button.foreverDisc = disc
		end
		button:Hide()
	end

	skinZoom(plus, 12, 12, 88, (-47),
		"ui-hud-minimap-zoom-in")
	skinZoom(minus, 12, 6, 68, (-73),
		"ui-hud-minimap-zoom-out")

	
	local function showRegion()
		if plus then plus:Show() end
		if minus then minus:Show() end
	end

	local function hideIfPossible()
		if plus and _M.IsMouseOver(plus) then return end
		if minus and _M.IsMouseOver(minus) then return end
		if _M.IsMouseOver(zoomZone) then return end
		if _M.IsMouseOver(map) then return end
		if plus then plus:Hide() end
		if minus then minus:Hide() end
	end


	if not M.zoomHooked then
		_M.HookScript(map, "OnEnter", showRegion)
		_M.HookScript(map, "OnLeave", hideIfPossible)
		_M.SetScript(zoomZone, "OnEnter", showRegion)
		_M.SetScript(zoomZone, "OnLeave", hideIfPossible)
		if plus then
			_M.HookScript(plus, "OnEnter", showRegion)
			_M.HookScript(plus, "OnLeave", hideIfPossible)
		end
		if minus then
			_M.HookScript(minus, "OnEnter", showRegion)
			_M.HookScript(minus, "OnLeave", hideIfPossible)
		end
		
		
		
		local function click(button)
			local state = button and _M.IsEnabled(button)
			if state and state ~= 0 then button:Click() end
		end
		map:EnableMouseWheel(true)
		_M.SetScript(map, "OnMouseWheel", function(_, direction)
			if direction > 0 then
				click(plus)
			elseif direction < 0 then
				click(minus)
			end
		end)
		M.zoomHooked = true
	end

	
	local cycle = M.cycle
	if not cycle then
		cycle = CreateFrame("Frame", "ForeverUIMinimapDiel", container)
		cycle:SetFrameLevel(5)
		M.cycle = cycle
		M.orb = _M.CreateTexture(cycle, nil, "BACKGROUND")
		M.orb:SetPoint("CENTER", cycle, "CENTER", 0, 0)
		M.cycleEdge = _M.CreateTexture(cycle, nil, "OVERLAY")
		M.cycleEdge:SetAllPoints(cycle)
	end
	cycle:SetWidth(42)
	cycle:SetHeight(42)
	cycle:ClearAllPoints()
	cycle:SetPoint("CENTER", container, "CENTER", 55, 86)
	ForeverUI.SetAtlas(M.cycleEdge, ATLAS_CYCLE, true)
	M.orb:SetWidth(33)
	M.orb:SetHeight(33)

	
	local difficulty = _G["MiniMapInstanceDifficulty"]
	if difficulty then
		reparent(difficulty, cluster)
		difficulty:ClearAllPoints()
		difficulty:SetPoint("TOPRIGHT", bar, "BOTTOMRIGHT", 0, 2)
	end

	
	local calendar = _G["GameTimeFrame"]
	if calendar then
		reparent(calendar, cluster)
		calendar:SetWidth(CALENDAR.L)
		calendar:SetHeight(CALENDAR.H)
		calendar:ClearAllPoints()
		calendar:SetPoint("TOPLEFT", bar, "TOPRIGHT", CALENDAR.X, 0)
		calendar:SetFrameLevel(bar:GetFrameLevel() + 1)
		
		calendar:SetHitRectInsets(0, 0, 0, 0)
		M.updateCalendar()
		addGlow(calendar, calendar, CALENDAR.ATLAS)
	end

	
	M.skinClock()

	
	
	local coords = M.coords
	if not coords then
		coords = CreateFrame("Frame", "ForeverUIMinimapPlayerCoords", container)
		coords.text = _M.CreateFontString(coords, nil, "OVERLAY", "GameFontHighlightSmall")
		coords.text:SetAllPoints(coords)
		coords.text:SetJustifyH("CENTER")
		coords.pending = 0
		_M.SetScript(coords, "OnUpdate", function(self, elapsed)
			self.pending = self.pending - (elapsed or 0)
			if self.pending > 0 then
				return
			end
			self.pending = COORD.INTERVAL
			M.updateCoordinates()
		end)
		M.coords = coords
	end
	coords:SetWidth(COORD.L)
	coords:SetHeight(COORD.H)
	coords:ClearAllPoints()
	coords:SetPoint("BOTTOM", map, "BOTTOM", 0, COORD.Y)

	
	applyScale(M.scale or MAP_SCALE)

	
	for _, item in ipairs(RING_ITEMS) do
		local button = _G[item.name]
		if button then
			reparent(button, background)
			placeOnRing(button, map, item.angle)
		end
	end

	return true
end


local function updateCycle()
	if not M.orb then
		return
	end
	local hour = GetGameTime and GetGameTime() or 12
	local day = hour >= 6 and hour < 18
	M.day = day
	ForeverUI.SetAtlas(M.orb, day and ATLAS_DAY or ATLAS_NIGHT, true)
end

M.Refresh = function()
	if M.cluster then
		updateCycle()
	end
end

local listener = CreateFrame("Frame")
listener.elapsed = 0
_M.RegisterEvent(listener, "PLAYER_ENTERING_WORLD")
_M.RegisterEvent(listener, "MINIMAP_UPDATE_ZOOM")
_M.RegisterEvent(listener, "ADDON_LOADED")
_M.RegisterEvent(listener, "ZONE_CHANGED_NEW_AREA")
_M.SetScript(listener, "OnEvent", function(_self, event, arg1)
	if event == "PLAYER_ENTERING_WORLD" then
		build()
		updateCycle()
		M.recenterWorldMap()
	elseif event == "ADDON_LOADED" then
		if arg1 == "Blizzard_TimeManager" then
			M.skinClock()
		end
	elseif event == "ZONE_CHANGED_NEW_AREA" then
		M.recenterWorldMap()
	elseif event == "MINIMAP_UPDATE_ZOOM" then
		
		local plus, minus = _G["MinimapZoomIn"], _G["MinimapZoomOut"]
		local map = M.map
		if plus and minus and map and map.GetZoom and map.GetZoomLevels then
			local level = map:GetZoom()
			if level == map:GetZoomLevels() - 1 then plus:Disable() else plus:Enable() end
			if level == 0 then minus:Disable() else minus:Enable() end
		end
	end
end)

_M.SetScript(listener, "OnUpdate", function(self, elapsed)
	self.elapsed = self.elapsed + (elapsed or 0)
	if self.elapsed < 60 then
		return
	end
	self.elapsed = 0
	updateCycle()
end)


if hooksecurefunc and GameTimeFrame_SetDate then
	hooksecurefunc("GameTimeFrame_SetDate", function() M.updateCalendar() end)
end
if WorldMapFrame and WorldMapFrame.HookScript then
	_M.HookScript(WorldMapFrame, "OnHide", function() M.recenterWorldMap() end)
end

if build() then
	updateCycle()
	
	if ForeverUI.Layout and ForeverUI.Layout.Register then
		ForeverUI.Layout.Register(_G["MinimapCluster"], "minimap", MINIMAP_LABEL,
			"TOPRIGHT", "TOPRIGHT", 0, 0)
	end
end
end)
