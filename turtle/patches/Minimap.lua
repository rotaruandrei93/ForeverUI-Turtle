<<<<
	{ name = "MiniMapWorldMapButton", angle = 180 },
	{ name = "MiniMapLFGFrame", angle = 215 },
	{ name = "MiniMapBattlefieldFrame", angle = 250 },
	{ name = "MiniMapRecordingButton", angle = 285 },
====
	{ name = "LFTMinimapButton", angle = 178 },
	{ name = "TWMiniMapBattlefieldFrame", angle = 200 },
	{ name = "EBC_Minimap", angle = 222 },
	{ name = "MinimapShopFrame", angle = 244 },
	{ name = "MiniMapBattlefieldFrame", angle = 288 },
	{ name = "MiniMapMeetingStoneFrame", angle = 156 },
>>>>
<<<<
	OWN = { "^MiniMap", "^Minimap", "^ForeverUI", "^TimeManagerClockButton$", "^GameTimeFrame$" },
====
	OWN = { "^MiniMap", "^Minimap", "^ForeverUI", "^GameTimeFrame$", "^LFT", "^TWMiniMap", "^EBC" },
>>>>
<<<<
	local texture = button["Get" .. state .. "Texture"](button)
====
	if not button["Get" .. state .. "Texture"] then
		-- a plain frame in 1.12 (the clock's, the tracking's)
		if state ~= "Normal" then
			return nil
		end
		if not button.foreverImage then
			button.foreverImage = button:CreateTexture(nil, "ARTWORK")
			button.foreverImage:SetAllPoints(button)
		end
		ForeverUI.SetAtlas(button.foreverImage, name, true)
		return button.foreverImage
	end
	local texture = button["Get" .. state .. "Texture"](button)
>>>>
<<<<
	applyButtonState(button, "Normal", CALENDAR.ATLAS)
====
	suppress(_G["GameTimeTexture"])
	applyButtonState(button, "Normal", CALENDAR.ATLAS)
>>>>
<<<<
function M.skinClock()
	local clock = _G["TimeManagerClockButton"]
	local bar = M.bar
====
function M.skinClock()
	local bar = M.bar
	-- 1.12 has no clock of its own: this one shows what the client's time button tells
	if bar and not M.clock then
		M.clock = CreateFrame("Button", "ForeverUIMinimapClock", M.cluster)
		M.clock.text = M.clock:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
		M.clock.wait = 0
		M.clock:SetScript("OnUpdate", function(self, elapsed)
			self.wait = self.wait - elapsed
			if self.wait > 0 then
				return
			end
			self.wait = 1
			local hour, minute = GetGameTime()
			self.text:SetText(string.format("%d:%02d", hour, minute))
		end)
		M.clock:SetScript("OnEnter", function(self)
			GameTooltip:SetOwner(self, "ANCHOR_BOTTOMLEFT")
			GameTimeFrame_UpdateTooltip(GetGameTime())
		end)
		M.clock:SetScript("OnLeave", function() GameTooltip:Hide() end)
	end
	local clock = M.clock
>>>>
<<<<
	local text = _G["TimeManagerClockTicker"]
	local alarm = _G["TimeManagerAlarmFiredTexture"]
	for _, region in ipairs({ clock:GetRegions() }) do
		if region ~= text and region ~= alarm then
			suppress(region)
		end
	end
====
	local text = clock.text
>>>>
<<<<
	suppress(_G["MinimapBorderTop"])
====
	suppress(_G["MinimapBorderTop"])
	suppress(_G["MinimapToggleButton"])
>>>>
<<<<
	local tracking = _G["MiniMapTracking"]
	if tracking then
====
	local tracking = _G["MiniMapTrackingFrame"]
	if tracking then
>>>>
<<<<
		suppress(_G["MiniMapTrackingBackground"])
		suppress(_G["MiniMapTrackingIcon"])
		suppress(_G["MiniMapTrackingIconOverlay"])
====
		-- 1.12 has no tracking menu: the frame shows the running tracking spell, and only then
		suppress(_G["MiniMapTrackingBorder"])
		local icon = _G["MiniMapTrackingIcon"]
		icon:ClearAllPoints()
		icon:SetWidth(15)
		icon:SetHeight(15)
		icon:SetPoint("CENTER", tracking, "CENTER", 0, 0)
		icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
>>>>
<<<<
local function build()
====
local function build()
	-- EqMaps has a minimap of its own
	if ForeverUI.Integrations.OtherMinimap() then
		return false
	end
>>>>
<<<<
local ZOOM_PLUS_W, ZOOM_PLUS_H = 17, 17
local ZOOM_PLUS_X, ZOOM_PLUS_Y = 88, -68
local ZOOM_MINUS_W, ZOOM_MINUS_H = 17, 9
local ZOOM_MINUS_X, ZOOM_MINUS_Y = 72, -84
====
-- on the ring, as round buttons like the ones on its left side
local ZOOM_SIDE = 26
local ZOOM_PLUS_W, ZOOM_PLUS_H = 12, 12
local ZOOM_PLUS_X, ZOOM_PLUS_Y = 88, -47
local ZOOM_MINUS_W, ZOOM_MINUS_H = 12, 6
local ZOOM_MINUS_X, ZOOM_MINUS_Y = 68, -73
>>>>
<<<<
		button:Hide()
	end

	skinZoom(plus, ZOOM_PLUS_W, ZOOM_PLUS_H, ZOOM_PLUS_X, ZOOM_PLUS_Y,
====
		button:SetWidth(ZOOM_SIDE)
		button:SetHeight(ZOOM_SIDE)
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
			local disc = button:CreateTexture(nil, "BACKGROUND")
			ForeverUI.SetAtlas(disc, ATLAS_NIGHT, true)
			disc:SetVertexColor(0.1, 0.08, 0.06)
			disc:SetWidth(ZOOM_SIDE - 6)
			disc:SetHeight(ZOOM_SIDE - 6)
			disc:SetPoint("CENTER", button, "CENTER", 0, 0)
			local rim = button:CreateTexture(nil, "BORDER")
			ForeverUI.SetAtlas(rim, ATLAS_CYCLE, true)
			rim:SetAllPoints(button)
			button.foreverDisc = disc
		end
		button:Hide()
	end

	skinZoom(plus, ZOOM_PLUS_W, ZOOM_PLUS_H, ZOOM_PLUS_X, ZOOM_PLUS_Y,
>>>>
<<<<
local TEXT_X, TEXT_Y = 8, -1
====
local TEXT_X, TEXT_Y = 8, 0
>>>>
<<<<
	L = 40, H = 16, X = -3, Y = -1,
====
	L = 40, H = 16, X = -7, Y = 0,
>>>>
