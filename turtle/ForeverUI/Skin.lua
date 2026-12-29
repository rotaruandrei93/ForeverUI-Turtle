ForeverUI_File(function() setfenv(1, ForeverUI_Env)
-- The Forever art on the client's own bars, unit frames, minimap and cast bars, for when ShaguTweaks
-- works on them (Integrations.lua). Only the files change: each one here has the size and the
-- openings of the client's file it takes the place of (tools/skin.py), so everything ShaguTweaks
-- moves, resizes, crops or hides goes on working.

local ForeverUI = ForeverUI or {}
_G.ForeverUI = ForeverUI

local I = ForeverUI.Integrations
if not I.base then return end

local ART = "Interface\\AddOns\\ForeverUI\\art\\skin\\"

-- ------------------------------------------------------------------- Which file for which

local FILES = {
	units = {
		["interface\\targetingframe\\ui-targetingframe"] = "frame",
		["interface\\targetingframe\\ui-targetingframe-elite"] = "frame-elite",
		["interface\\targetingframe\\ui-targetingframe-rare"] = "frame-rare",
		["interface\\targetingframe\\ui-smalltargetingframe"] = "pet",
		["interface\\targetingframe\\ui-targetoftargetframe"] = "tot",
		["interface\\targetingframe\\ui-partyframe"] = "party",
		-- Unit Frame Big Health: the name and the health in one opening
		["interface\\addons\\shagutweaks\\img\\ui-targetingframe"] = "frame-big",
		["interface\\addons\\foreverui\\shagutweaks\\img\\ui-targetingframe"] = "frame-big",
		["interface\\addons\\shagutweaks\\img\\ui-targetingframe-elite"] = "frame-big-elite",
		["interface\\addons\\foreverui\\shagutweaks\\img\\ui-targetingframe-elite"] = "frame-big-elite",
		["interface\\addons\\shagutweaks\\img\\ui-targetingframe-rare"] = "frame-big-rare",
		["interface\\addons\\foreverui\\shagutweaks\\img\\ui-targetingframe-rare"] = "frame-big-rare",
	},
	bars = {
		["interface\\mainmenubar\\ui-mainmenubar-dwarf"] = "bar",
		["interface\\mainmenubar\\ui-mainmenubar-human"] = "bar",
		["interface\\mainmenubar\\ui-mainmenubar-keyring"] = "bar-keys",
		["interface\\mainmenubar\\ui-mainmenubar-maxlevel"] = "maxlevel",
		["interface\\paperdollinfoframe\\ui-reputationwatchbar"] = "reputation",
		["interface\\buttons\\ui-quickslot2"] = "button",
		["interface\\buttons\\ui-quickslot"] = "button",
		["interface\\buttons\\ui-button-keyring"] = "keyring-up",
		["interface\\buttons\\ui-button-keyring-down"] = "keyring-down",
		["interface\\mainmenubar\\ui-mainmenu-scrollupbutton-up"] = "pageup-up",
		["interface\\mainmenubar\\ui-mainmenu-scrollupbutton-down"] = "pageup-down",
		["interface\\mainmenubar\\ui-mainmenu-scrollupbutton-disabled"] = "pageup-disabled",
		["interface\\mainmenubar\\ui-mainmenu-scrolldownbutton-up"] = "pagedown-up",
		["interface\\mainmenubar\\ui-mainmenu-scrolldownbutton-down"] = "pagedown-down",
		["interface\\mainmenubar\\ui-mainmenu-scrolldownbutton-disabled"] = "pagedown-disabled",
		["interface\\buttons\\ui-microbuttoncharacter-up"] = "micro-character-up",
		["interface\\buttons\\ui-microbuttoncharacter-down"] = "micro-character-down",
	},
	minimap = {
		["interface\\minimap\\ui-minimap-border"] = "minimap",
		["interface\\minimap\\minimap-trackingborder"] = "tracking",
	},
	castbar = {
		["interface\\castingbar\\ui-castingbar-border"] = "cast",
		["interface\\castingbar\\ui-castingbar-flash"] = "cast-flash",
	},
}
for _, name in ipairs({ "spellbook", "talents", "quest", "socials", "world", "mainmenu", "help" }) do
	for _, state in ipairs({ "up", "down", "disabled" }) do
		FILES.bars["interface\\buttons\\ui-microbutton-" .. name .. "-" .. state] = "micro-" .. name .. "-" .. state
	end
end

local function find(set, path)
	if type(path) ~= "string" then return nil end
	path = string.gsub(string.lower(path), "%.%a%a%a$", "")
	return set[path] and ART .. set[path] or nil
end

-- The art has its colors: the Bronze palette is not laid over it. Dark is, and so is a border
-- color the player has chosen.
local function palette()
	local st = _G["ShaguTweaks"]
	if st.UIBorderOverride then return st.UIBorderOverride, true end
	local saved = _G["ShaguTweaks_config"]
	if saved and saved[st.T["Dark"]] == 1 and st.UITint then
		-- its gray is meant for the client's light art
		local c = st.UITint
		return { r = math.min(1, c.r * 1.8), g = math.min(1, c.g * 1.8), b = math.min(1, c.b * 1.8) }
	end
end

local function paint(texture)
	local color, plain = palette()
	_M.SetDesaturated(texture, plain and 1 or nil)
	if color then
		texture:SetVertexColor(color.r, color.g, color.b)
	else
		texture:SetVertexColor(1, 1, 1)
	end
end

-- From now on this texture shows the art whenever it is given the client's file
local function dress(texture, set)
	if texture.foreverSkin then
		if texture.foreverSkinned then paint(texture) end
		return
	end
	local path = texture:GetTexture()
	if not find(set, path) then return end
	texture.foreverSkin = true
	local old = texture.SetTexture
	texture.SetTexture = function(self, a, b, c, d)
		local art = find(set, a)
		texture.foreverSkinned = art ~= nil
		if type(a) == "number" then
			old(self, a, b, c, d or 1)
		else
			old(self, art or a)
		end
		if art then paint(self) end
	end
	_M.SetTexture(texture, path)
end

local STATES = { "Normal", "Pushed", "Disabled" }
local function dressButton(button, set)
	if button.foreverSkin or not button.SetNormalTexture then return end
	button.foreverSkin = true
	for _, state in ipairs(STATES) do
		local name = state
		local set1, get1 = button["Set" .. name .. "Texture"], button["Get" .. name .. "Texture"]
		if set1 and get1 then
			local own = get1(button)
			local path = own and own.GetTexture and own:GetTexture()
			button["Set" .. name .. "Texture"] = function(self, a)
				set1(self, find(set, a) or a)
			end
			if find(set, path) then button["Set" .. name .. "Texture"](button, path) end
			own = get1(button)
			if own and own.SetVertexColor and find(set, path) then paint(own) end
		end
	end
end

local function each(frame, set, depth, buttons)
	for _, region in ipairs({ _M.GetRegions(frame) }) do
		if region:GetObjectType() == "Texture" then dress(region, set) end
	end
	if buttons then
		local kind = frame:GetObjectType()
		if kind == "Button" or kind == "CheckButton" then dressButton(frame, set) end
	end
	if depth > 0 then
		for _, child in ipairs({ frame:GetChildren() }) do each(child, set, depth - 1, buttons) end
	end
end

local function walk(names, set, depth, buttons)
	for _, name in ipairs(names) do
		local frame = _G[name]
		if frame and frame.GetRegions then each(frame, set, depth, buttons) end
	end
end

-- The border the palettes of ShaguTweaks add around a button: the art has one
local function bare(button)
	local border = button and button.ShaguTweaks_border
	if border then border:SetAlpha(0) end
end

-- ------------------------------------------------------------------- Fills

local FLAT = "interface\\targetingframe\\ui-statusbar"
-- The pure colors of the client on the shaded fill are harsh: these are close to camelot's
local SOFT = { ["0-1-0"] = { 0.36, 0.78, 0.16 } }

local function fill(bar, file, soften)
	if not bar or bar.foreverFill then return end
	bar.foreverFill = true
	local texture = _M.GetStatusBarTexture(bar)
	local path = texture and texture.GetTexture and texture:GetTexture()
	if path and string.lower(path) ~= FLAT then return end
	local old = bar.SetStatusBarTexture
	bar.SetStatusBarTexture = function(self, a)
		if type(a) == "string" and string.lower(a) == FLAT then a = ART .. file end
		old(self, a)
	end
	old(bar, ART .. file)
	if soften then
		local color = bar.SetStatusBarColor
		bar.SetStatusBarColor = function(self, r, g, b, a)
			local soft = SOFT[(r or 0) .. "-" .. (g or 0) .. "-" .. (b or 0)]
			if soft then r, g, b = soft[1], soft[2], soft[3] end
			color(self, r, g, b, a or 1)
		end
		bar:SetStatusBarColor(bar:GetStatusBarColor())
	end
end

-- ------------------------------------------------------------------- The elements

local E = {}

local UNITS = { "PlayerFrame", "PetFrame", "TargetFrame", "TargetofTargetFrame", "PartyMemberFrame1", "PartyMemberFrame2",
	"PartyMemberFrame3", "PartyMemberFrame4" }

function E.units(late)
	local set = FILES.units
	walk(UNITS, set, 4)
	for _, name in ipairs(UNITS) do
		fill(_G[name .. "HealthBar"], "fill", true)
		fill(_G[name .. "ManaBar"], "fill")
	end
	for i = 1, 4 do
		fill(_G["PartyMemberFrame" .. i .. "PetFrameHealthBar"], "fill", true)
	end
	fill(_G["TargetofTargetHealthBar"], "fill", true)
	fill(_G["TargetofTargetManaBar"], "fill")
	if not late then
		local mana = _G["ManaBarColor"]
		if mana and mana[0] and mana[1] then
			mana[0].r, mana[0].g, mana[0].b = 0.10, 0.32, 0.95
			mana[1].r, mana[1].g, mana[1].b = 0.86, 0.10, 0.08
		end
	else
		-- ShaguTweaks' focus frame has no name of its own to look for
		for _, child in ipairs({ UIParent:GetChildren() }) do
			if child.artwork and child.artwork.GetTexture then dress(child.artwork, set) end
		end
	end
end

local BUTTONS = { "ActionButton", "BonusActionButton", "MultiBarBottomLeftButton", "MultiBarBottomRightButton",
	"MultiBarRightButton", "MultiBarLeftButton", "PetActionButton", "ShapeshiftButton" }
local MENU = { "CharacterMicroButton", "SpellbookMicroButton", "TalentMicroButton", "QuestLogMicroButton", "SocialsMicroButton",
	"WorldMapMicroButton", "MainMenuMicroButton", "HelpMicroButton", "ActionBarUpButton", "ActionBarDownButton", "KeyRingButton" }
local BAGS = { "MainMenuBarBackpackButton", "CharacterBag0Slot", "CharacterBag1Slot", "CharacterBag2Slot", "CharacterBag3Slot" }

-- width of the file on a button: the client draws it 66 wide on 36 pixels, 54 on 30
local function edge(button)
	local texture = _G[button:GetName() .. "NormalTexture2"] or _G[button:GetName() .. "NormalTexture"]
	if not texture then return end
	local size = _M.GetWidth(button) * 66 / 36
	texture:SetWidth(size)
	texture:SetHeight(size)
	texture:ClearAllPoints()
	texture:SetPoint("CENTER", button, "CENTER", 0, 0)
	return texture:GetTexture()
end

local function endCaps()
	local saved = _G["ShaguTweaks_config"]
	if saved and saved.gryphonStyle and saved.gryphonStyle ~= "default" then return end
	local art = ART .. (UnitFactionGroup("player") == "Horde" and "wyvern" or "gryphon")
	for _, name in ipairs({ "MainMenuBarLeftEndCap", "MainMenuBarRightEndCap" }) do
		_M.SetTexture(_G[name], art)
		paint(_G[name])
	end
end

function E.bars(late)
	local set = FILES.bars
	walk({ "MainMenuBar", "ReputationWatchBar", "BonusActionBarFrame" }, set, 5)
	walk(MENU, set, 0, true)
	for _, prefix in ipairs(BUTTONS) do
		for i = 1, 12 do
			local button = _G[prefix .. i]
			if button then
				dressButton(button, set)
				each(button, set, 0)
				if late then
					-- not when ShaguTweaks has emptied it (stance buttons, Reduced Action Bar Size)
					local path = edge(button)
					if type(path) == "string" and string.find(string.lower(path), "foreverui", 1, true) then bare(button) end
				end
			end
		end
	end
	for i = 0, 3 do walk({ "CharacterBag" .. i .. "Slot" }, set, 0, true) end
	walk({ "MainMenuBarBackpackButton" }, set, 0, true)
	fill(_G["MainMenuExpBar"], "fill")
	fill(_G["ReputationWatchStatusBar"], "fill")
	-- the ledges behind the stance and pet buttons: camelot has none
	for _, name in ipairs({ "ShapeshiftBarLeft", "ShapeshiftBarMiddle", "ShapeshiftBarRight", "SlidingActionBarTexture0",
			"SlidingActionBarTexture1" }) do
		if _G[name] then _G[name]:SetAlpha(0) end
	end
	if not late then return end
	for _, name in ipairs(MENU) do bare(_G[name]) end
	bare(_G["MainMenuBarPerformanceBarFrameButton"])
	local st, saved = _G["ShaguTweaks"], _G["ShaguTweaks_config"] or {}
	if saved[st.T["Item Rarity Borders"]] ~= 1 then
		for _, name in ipairs(BAGS) do bare(_G[name]) end
	end
	endCaps()
end

function E.minimap()
	walk({ "MinimapCluster" }, FILES.minimap, 6)
end

function E.castbar(late)
	walk({ "CastingBarFrame" }, FILES.castbar, 3)
	fill(_G["CastingBarFrameStatusBar"] or _G["CastingBarFrame"], "fill-cast")
	if not late then return end
	fill(_G["ShaguTargetCastbar"], "fill-cast")
	for _, child in ipairs({ UIParent:GetChildren() }) do
		if child.border and child.border.GetTexture and child:GetObjectType() == "StatusBar" then
			dress(child.border, FILES.castbar)
			fill(child, "fill-cast")
		end
	end
end

-- ------------------------------------------------------------------- Windows
-- ForeverUI has its own title bars and parchment. Bronze would shade the client's title bars, which
-- are no longer there, and lay copies of the client's paper on top: marked as done beforehand.
local function windows()
	for _, name in ipairs({ "MerchantFrame", "SpellBookFrame", "FriendsFrame", "QuestFrame", "GossipFrame", "QuestLogFrame",
			"CharacterFrame", "MacroFrame", "WorldMapFrame" }) do
		local frame = _G[name]
		if frame and not frame.stTitleBar then
			frame.stTitleBar = {}
		elseif frame and frame.stTitleBar.Hide then
			-- a window the client loads later: shaded before we could tell
			frame.stTitleBar:Hide()
		end
	end
	if _G["MailFrame"] then _G["MailFrame"].stTitleShade = true end
	if _G["InboxFrame"] then
		_G["InboxFrame"].stOriginalParchment, _G["InboxFrame"].stParchmentRetryHook = true, true
	end
	local function done(frame, depth)
		for _, region in ipairs({ _M.GetRegions(frame) }) do
			if region:GetObjectType() == "Texture" then
				region.stQuestPaper, region.stSpellbookPaper, region.stQuestLogCrops = true, true, region.stQuestLogCrops or {}
			end
		end
		if depth > 0 then
			for _, child in ipairs({ frame:GetChildren() }) do done(child, depth - 1) end
		end
	end
	for _, name in ipairs({ "SpellBookFrame", "QuestFrame", "GossipFrame", "QuestLogFrame" }) do
		if _G[name] then done(_G[name], 1) end
	end
end

local function all(late)
	for id, element in pairs(E) do
		if I.Element(id) then element(late) end
	end
end

-- Now, before ShaguTweaks takes note of the files and colors it goes back to; and again once it
-- has made its own frames and laid its palette
all(false)
windows()

local watcher = CreateFrame("Frame")
local passes = 0
_M.RegisterEvent(watcher, "PLAYER_ENTERING_WORLD")
_M.RegisterEvent(watcher, "ADDON_LOADED")
_M.SetScript(watcher, "OnEvent", function(self, event)
	if event == "ADDON_LOADED" then
		windows()
		if passes < 1 then passes = 1 end
		self.wait = 0.2
		self:Show()
		return
	end
	passes = 2
	self.wait = 0
	self:Show()
end)
_M.SetScript(watcher, "OnUpdate", function(self, elapsed)
	self.wait = (self.wait or 0) - elapsed
	if self.wait > 0 then return end
	self.wait = 1.5
	passes = passes - 1
	if passes <= 0 then self:Hide() end
	all(true)
	windows()
end)
watcher:Hide()
end)
