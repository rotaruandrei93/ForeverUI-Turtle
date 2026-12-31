ForeverUI_File(function() setfenv(1, ForeverUI_Env)
-- The Forever art on the client's own bars, unit frames, minimap and cast bars. Only the files
-- change: each one here has the size and the openings of the client's file it takes the place of
-- (tools/skin.py), so everything the modules move, resize, crop or hide goes on working.

local ForeverUI = ForeverUI or {}
_G.ForeverUI = ForeverUI

local Bars = ForeverUI.Bars

local ART = "Interface\\AddOns\\ForeverUI\\art\\skin\\"

-- A theme is another art for the same places, in a folder of its own (tools/theme_art.py); what it does
-- not have stays ours
-- What is no picture of its own takes a color of the theme:
-- metal, what is bronze without one (nil: it stays that); plate, the lines at a nameplate; roll, the frames in which the
-- group rolls; paper and ground, of books and quests and behind the words of the guild; light, under who is chosen;
-- card, behind the client's own cards; line, around a tooltip
local THEMES = {
	wildwood = { plate = { 0.4, 0.27, 0.15 }, roll = { 0.95, 0.62, 0.36 }, paper = { 0.88, 0.97, 0.8 }, ground = { 0.72, 1, 0.45 }, light = { 0.42, 0.72, 0.22 }, card = { 0.055, 0.075, 0.03 }, line = { 0.5, 0.62, 0.27 } },
	crypt = { metal = { 0.62, 0.61, 0.62 }, plate = { 0.34, 0.33, 0.33 }, roll = { 0.58, 0.55, 0.54 }, paper = { 0.92, 0.86, 0.82 }, ground = { 1, 0.92, 0.88 }, light = { 0.7, 0.24, 0.14 }, card = { 0.055, 0.05, 0.05 }, line = { 0.52, 0.42, 0.38 } },
	frost = { metal = { 0.6, 0.7, 0.8 }, plate = { 0.26, 0.36, 0.46 }, roll = { 0.55, 0.72, 0.88 }, paper = { 0.84, 0.93, 1 }, ground = { 0.72, 0.9, 1 }, light = { 0.28, 0.58, 0.8 }, card = { 0.035, 0.05, 0.065 }, line = { 0.42, 0.58, 0.7 } },
	molten = { metal = { 0.66, 0.56, 0.5 }, plate = { 0.36, 0.22, 0.15 }, roll = { 0.8, 0.46, 0.26 }, paper = { 0.97, 0.85, 0.76 }, ground = { 1, 0.8, 0.64 }, light = { 0.86, 0.34, 0.08 }, card = { 0.065, 0.045, 0.035 }, line = { 0.66, 0.36, 0.18 } },
	moonlight = { metal = { 0.68, 0.7, 0.82 }, plate = { 0.32, 0.32, 0.44 }, roll = { 0.66, 0.64, 0.88 }, paper = { 0.9, 0.89, 1 }, ground = { 0.84, 0.8, 1 }, light = { 0.46, 0.34, 0.8 }, card = { 0.048, 0.044, 0.068 }, line = { 0.54, 0.52, 0.74 } },
	titan = { metal = { 0.72, 0.64, 0.52 }, plate = { 0.38, 0.31, 0.22 }, roll = { 0.8, 0.64, 0.42 }, paper = { 0.96, 0.91, 0.82 }, ground = { 1, 0.92, 0.78 }, light = { 0.24, 0.56, 0.72 }, card = { 0.055, 0.05, 0.042 }, line = { 0.56, 0.48, 0.34 } },
	fel = { metal = { 0.52, 0.57, 0.46 }, plate = { 0.22, 0.3, 0.16 }, roll = { 0.54, 0.72, 0.34 }, paper = { 0.9, 0.95, 0.8 }, ground = { 0.8, 1, 0.58 }, light = { 0.34, 0.78, 0.1 }, card = { 0.04, 0.055, 0.03 }, line = { 0.4, 0.6, 0.2 } },
	tide = { metal = { 0.58, 0.68, 0.66 }, plate = { 0.3, 0.36, 0.32 }, roll = { 0.52, 0.74, 0.72 }, paper = { 0.86, 0.95, 0.93 }, ground = { 0.74, 0.98, 1 }, light = { 0.16, 0.58, 0.6 }, card = { 0.035, 0.052, 0.055 }, line = { 0.4, 0.58, 0.54 } },
	horde = { metal = { 0.64, 0.56, 0.5 }, plate = { 0.34, 0.24, 0.18 }, roll = { 0.78, 0.48, 0.36 }, paper = { 0.97, 0.88, 0.78 }, ground = { 1, 0.82, 0.7 }, light = { 0.76, 0.18, 0.1 }, card = { 0.062, 0.046, 0.038 }, line = { 0.62, 0.36, 0.26 } },
	alliance = { metal = { 0.72, 0.74, 0.8 }, plate = { 0.36, 0.34, 0.28 }, roll = { 0.86, 0.74, 0.42 }, paper = { 0.92, 0.93, 1 }, ground = { 0.8, 0.86, 1 }, light = { 0.2, 0.4, 0.82 }, card = { 0.04, 0.046, 0.065 }, line = { 0.62, 0.54, 0.32 } },
	holy = { metal = { 0.92, 0.8, 0.58 }, plate = { 0.52, 0.42, 0.24 }, roll = { 1, 0.84, 0.5 }, paper = { 1, 0.96, 0.86 }, ground = { 1, 0.91, 0.74 }, light = { 0.8, 0.62, 0.22 }, card = { 0.068, 0.058, 0.04 }, line = { 0.74, 0.62, 0.36 } },
}
local OLD = { elfwood = "wildwood", undead = "crypt" }
local THEMED = {}
for name in string.gmatch([[bar bar-keys button button-free reputation maxlevel pill level gryphon minimap tracking cast
	frame frame-elite frame-rare frame-big frame-big-elite frame-big-rare pet tot party
	modern-player modern-target modern-elite modern-rare modern-pet modern-tot modern-party
	window window-ring growth portrait micro-frame plate-edge plate-rim chat-button chat-tab aura aura-tint slot-rim slot-tint raid-rim swing-frame
	cast-thin compact-rim compact-gold compact-goldwinged compact-silverwinged bubble-tail coin-ring loot-card dragonbreath micro-keyring-up micro-keyring-down]], "%S+") do THEMED[name] = true end
for name in string.gmatch("character professions spellbook talents honor quest socials groupfinder world mainmenu help", "%S+") do
	for _, state in ipairs({ "up", "down", "disabled" }) do THEMED["micro-" .. name .. "-" .. state] = true end
end
-- one picture in several parts of the interface: each part asks for it by a name of its own
local SAME = { item = "aura", ["item-tint"] = "aura-tint", page = "chat-button", map = "window", loot = "window", tips = "window" }
for name in pairs(SAME) do THEMED[name] = true end
-- The parts that can be left without the theme (Themes.lua), and what belongs to them; the rest are windows
local PART = {}
for part, names in pairs({
	Bars = "bar bar-keys button button-free reputation maxlevel pill",
	Ends = "gryphon",
	Minimap = "minimap tracking coin-ring",
	Units = "frame frame-elite frame-rare frame-big frame-big-elite frame-big-rare pet tot party level modern-player modern-target modern-elite modern-rare modern-pet modern-tot modern-party compact-rim compact-gold compact-goldwinged compact-silverwinged",
	Raid = "raid-rim",
	Auras = "aura aura-tint",
	Swing = "swing-frame",
	Cast = "cast cast-thin",
	Plates = "plate-edge plate-rim",
	Chat = "chat-button chat-tab",
	Bubbles = "bubble-tail",
	Tracker = "questtrackerc60",
	Map = "map",
	Loot = "loot loot-card",
	Tips = "tips",
	Buttons = "128-redbutton-left-c60 128-redbutton-left-pressed-c60 128-redbutton-left-disabled-c60 _128-redbutton-center-c60 _128-redbutton-center-pressed-c60 _128-redbutton-center-disabled-c60 128-redbutton-right-c60 128-redbutton-right-pressed-c60 128-redbutton-right-disabled-c60 128-redbutton-highlight redbuttonsc60 panel-up panel-down panel-disabled panel-highlight popup-up popup-down popup-disabled popup-highlight silver-up silver-down silver-highlight minimalsliderbarc60 minimalscrollbarproportionalc60 minimalscrollbarverticalc60 minimalcheckboxc60 commondropdownc60 commondropdown",
}) do
	for name in string.gmatch(names, "%S+") do PART[name] = part end
end
for name in pairs(THEMED) do
	if string.find(name, "^micro%-") then PART[name] = "Micro" end
end
-- art that no theme draws, by how the end of its path begins
local ALSO = { { "skin\\wyvern", "Ends" }, { "skin\\pageup", "Ends" }, { "skin\\pagedown", "Ends" }, { "skin\\minimap", "Minimap" }, { "skin\\dial", "Minimap" }, { "hud\\uiminimap", "Minimap" },
	{ "skin\\modern", "Units" }, { "skin\\compact", "Units" }, { "hud\\uipartyframe", "Units" }, { "skin\\resource", "Units" }, { "skin\\micro", "Micro" }, { "skin\\bag%-ground", "Bars" },
	{ "hud\\uiactionbar", "Bars" }, { "hud\\uiexperiencebar", "Bars" }, { "skin\\group%-tab", "Raid" }, { "tooltips\\", "Tips" }, { "questframe\\questtracker", "Tracker" }, { "common\\commondropdown", "Buttons" } }
local theme, chosen
local without = {}
local function has(name) return theme and not without[PART[name] or "Windows"] or false end
-- (these are asked for where it is known already that the part has the theme)
local SHARED = { window = true, growth = true, ["window-ring"] = true, portrait = true, aura = true, ["aura-tint"] = true, ["chat-button"] = true, ["slot-rim"] = true, ["slot-tint"] = true }

-- What is seen many times side by side is there in four ways. Which one a button has goes by its number, so
-- that neighbours differ; the main bar's picture is drawn with the same (tools/theme_art.py)
local VARIED, ORDER, ways = { button = true, ["button-free"] = true, aura = true, ["aura-tint"] = true }, { 1, 3, 2, 4, 2, 1, 4, 3, 1, 4, 2, 3 }, setmetatable({}, { __mode = "k" })
local function way(owner)
	if ways[owner] then return ways[owner] end
	local b, name = owner, nil
	for i = 1, 3 do
		name = b and b.GetName and b:GetName()
		if type(name) == "string" and string.find(name, "%d") then break end
		b = b and b.GetParent and b:GetParent()
		name = nil
	end
	if not name then return 1 end
	name = string.gsub(name, "^Bonus", "")
	local _, _, n = string.find(name, "(%d+)%D*$")
	n = tonumber(n) + string.len(string.gsub(name, "%d", "")) * 5
	ways[owner] = ORDER[n - math.floor(n / 12) * 12 + 1]
	return ways[owner]
end
local function art(name, owner)
	if theme and THEMED[name] and (SHARED[name] or has(name)) then
		name = SAME[name] or name
		if owner and VARIED[name] then
			local w = way(owner)
			if w > 1 then name = name .. "-v" .. w end
		end
		return ART .. theme .. "\\" .. name
	end
	return ART .. name
end
local function choose()
	local more = (ForeverUIDB or {}).more or {}
	if more.theme and OLD[more.theme] then more.theme = OLD[more.theme] end
	theme = more.theme and THEMES[more.theme] and more.theme or nil
	chosen = theme or ""
	without = {}
	for _, part in ipairs({ "Bars", "Ends", "Micro", "Minimap", "Units", "Raid", "Auras", "Swing", "Cast", "Plates", "Chat", "Bubbles", "Tracker", "Map", "Loot", "Tips", "Windows", "Buttons" }) do
		if theme and more["theme" .. part] == false then
			without[part] = true
			chosen = chosen .. " " .. part
		end
	end
end
choose()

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
		["interface\\addons\\foreverui\\tweaks\\img\\ui-targetingframe"] = "frame-big",
		["interface\\addons\\shagutweaks\\img\\ui-targetingframe-elite"] = "frame-big-elite",
		["interface\\addons\\foreverui\\tweaks\\img\\ui-targetingframe-elite"] = "frame-big-elite",
		["interface\\addons\\shagutweaks\\img\\ui-targetingframe-rare"] = "frame-big-rare",
		["interface\\addons\\foreverui\\tweaks\\img\\ui-targetingframe-rare"] = "frame-big-rare",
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

-- the buttons beside the main bar have a frame of their own
FILES.free = {}
for file, art in pairs(FILES.bars) do FILES.free[file] = art == "button" and "button-free" or art end

-- and those of the main bar one or the other
FILES.main = {}
for file, art in pairs(FILES.bars) do FILES.main[file] = art end

-- the other look of the unit frames (Modern.lua)
local MODERN = { frame = "modern-target", ["frame-elite"] = "modern-elite", ["frame-rare"] = "modern-rare",
	pet = "modern-pet", tot = "modern-tot", party = "modern-party" }
local modern = false

local function find(set, path, texture)
	if type(path) ~= "string" then return nil end
	path = string.gsub(string.gsub(string.lower(path), "%.%a%a%a$", ""), "[\\/]+", "\\")
	if modern and set == FILES.units and MODERN[set[path]] then
		return art(texture and texture == _G["PlayerFrameTexture"] and "modern-player" or MODERN[set[path]])
	end
	return set[path] and art(set[path], texture) or nil
end

-- The art has its colors: the Bronze palette is not laid over it
local function paint(texture)
	_M.SetDesaturated(texture, nil)
	texture:SetVertexColor(1, 1, 1)
	if ForeverUI.DarkMode then ForeverUI.DarkMode.Now(texture) end
end

local dressed, filled = {}, {}
local pictures, buttons = {}, {}      -- all that change with the theme

-- From now on this texture shows the art whenever it is given the client's file
local function dress(texture, set)
	if texture.foreverSkin then
		if texture.foreverSkinned then paint(texture) end
		return
	end
	local path = texture:GetTexture()
	if not find(set, path, texture) then return end
	texture.foreverSkin = true
	pictures[_len(pictures) + 1] = texture
	local old = texture.SetTexture
	if set == FILES.units then dressed[_len(dressed) + 1] = texture end
	texture.SetTexture = function(self, a, b, c, d)
		local art = find(set, a, self)
		texture.foreverPath = a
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
	local given = {}
	buttons[_len(buttons) + 1] = { button, given }
	for _, state in ipairs(STATES) do
		local name = state
		local set1, get1 = button["Set" .. name .. "Texture"], button["Get" .. name .. "Texture"]
		if set1 and get1 then
			local own = get1(button)
			local path = own and own.GetTexture and own:GetTexture()
			button["Set" .. name .. "Texture"] = function(self, a)
				given[name] = a
				set1(self, find(set, a, self) or a)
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

local BRIGHT = { 0.48, 0.92, 0.18 }

local function fill(bar, file, soften)
	if not bar or bar.foreverFill then return end
	bar.foreverFill = true
	local texture = _M.GetStatusBarTexture(bar)
	local path = texture and texture.GetTexture and texture:GetTexture()
	if path and string.lower(path) ~= FLAT then return end
	local old = bar.SetStatusBarTexture
	bar.SetStatusBarTexture = function(self, a)
		self.foreverFlat = type(a) == "string" and string.lower(a) == FLAT
		if self.foreverFlat then a = ART .. (modern and file == "fill" and "modern-fill" or file) end
		old(self, a)
	end
	filled[_len(filled) + 1] = bar
	bar:SetStatusBarTexture(path or FLAT)
	if soften then
		local color = bar.SetStatusBarColor
		bar.SetStatusBarColor = function(self, r, g, b, a)
			local soft = SOFT[(r or 0) .. "-" .. (g or 0) .. "-" .. (b or 0)]
			if soft and modern then soft = BRIGHT end
			if soft then r, g, b = soft[1], soft[2], soft[3] end
			color(self, r, g, b, a or 1)
		end
		bar.foreverColor = function() color(bar, unpack(modern and BRIGHT or SOFT["0-1-0"])) end
		bar:SetStatusBarColor(bar:GetStatusBarColor())
	end
end

-- The unit frames in one look or the other, at once
ForeverUI.Skin = ForeverUI.Skin or {}
function ForeverUI.Skin.Modern(on)
	if modern == on then return end
	modern = on
	for _, texture in ipairs(dressed) do
		if texture.foreverPath then _M.SetTexture(texture, texture.foreverPath) end
	end
	for _, bar in ipairs(filled) do
		if bar.foreverFlat then
			local r, g, b = bar:GetStatusBarColor()
			bar:SetStatusBarTexture(FLAT)
			bar:SetStatusBarColor(r, g, b)
			-- a full, unhurt green is the look's own
			local was = on and SOFT["0-1-0"] or BRIGHT
			if bar.foreverColor and r and math.abs(r - was[1]) + math.abs(g - was[2]) + math.abs(b - was[3]) < 0.05 then
				bar.foreverColor()
			end
		end
	end
end

-- a picture of ours, or the theme's in its place
ForeverUI.Skin.Art = art

-- Buttons, tabs and boxes come out of the client's sheets, through one function (Compat.lua). A theme has
-- copies of those files, laid out the same; every texture that shows one is noted for the change of theme.
local SHEETS, sheeted = {}, setmetatable({}, { __mode = "k" })
for folder, names in pairs({
	buttons = "128-redbutton-left-c60 128-redbutton-left-pressed-c60 128-redbutton-left-disabled-c60 _128-redbutton-center-c60 _128-redbutton-center-pressed-c60 _128-redbutton-center-disabled-c60 128-redbutton-right-c60 128-redbutton-right-pressed-c60 128-redbutton-right-disabled-c60 128-redbutton-highlight redbuttonsc60 minimalsliderbarc60 minimalscrollbarproportionalc60 minimalscrollbarverticalc60",
	framegeneral = "uiframetabsc60 uiframetabs uiframediamondmetalheader2xc60 uiframe uiframehorizontal uiframevertical",
	common = "commondropdownc60 commondropdown commonsidetabc60 minimalcheckboxc60 commonframedividerc60 commonbuttonlistc60 commonstatbarc60 commonsearch commoninsideframec60 bluemenu-main bluemenu-vert bluemenu-goldborder-horiz moneyframe commoncoinbox",
	spellbook = "spellbooktabsc60 spellbookelements spellbookelementsc60",
	paperdollinfoframe = "paperdollinfopart1c60",
	talentframe = "talents talentsc60",
	professions = "professionsbookc60 professions-slot-frame professions-slot-frame-green professions-slot-frame-blue professions-slot-frame-epic professions-slot-frame-legendary professions-skillbar-frame professions_recipe_active professions-recipe-header-left professions-recipe-header-middle professions-recipe-header-right",
	classtrainerframe = "trainertextures",
	mailframe = "ui-mailframebg",
	merchantframe = "merchant",
	moneyframe = "ui-moneyframe-border",
	bankframe = "bankframepanelc60 bankframebackgroundc60",
	auctionframe = "auctionhouse auctionhouse-background-categories",
	taxiframe = "ui-taxi-line",
	helpframe = "cs_helptextures cs_helptextures_tile",
}) do
	for name in string.gmatch(names, "%S+") do SHEETS["Interface\\AddOns\\ForeverUI\\art\\" .. folder .. "\\" .. name] = name end
end
-- the client's own button, and of the quest tracker's sheet the buttons only (ThemeWindows.lua)
for _, state in ipairs({ "Up", "Down", "Disabled", "Highlight" }) do
	SHEETS["Interface\\Buttons\\UI-Panel-Button-" .. state] = "panel-" .. string.lower(state)
	SHEETS["Interface\\Buttons\\UI-DialogBox-Button-" .. state] = "popup-" .. string.lower(state)
end
for _, state in ipairs({ "Up", "Down", "Highlight" }) do SHEETS["Interface\\Buttons\\UI-Silver-Button-" .. state] = "silver-" .. string.lower(state) end
SHEETS["Interface\\MoneyFrame\\UI-MoneyFrame"] = "split"
SHEETS["Interface\\FriendsFrame\\WhoFrame-ColumnTabs"] = "column-tabs"
SHEETS["Interface\\MerchantFrame\\UI-Merchant-LabelSlots"] = "label-slot"
SHEETS["Interface\\MailFrame\\MailItemBorder"] = "mail-row"
SHEETS["Interface\\HelpFrame\\HelpFrameTab-Active"] = "tab-on"
SHEETS["Interface\\HelpFrame\\HelpFrameTab-Inactive"] = "tab-off"
for _, sign in ipairs({ "Plus", "Minus" }) do
	SHEETS["Interface\\Buttons\\UI-" .. sign .. "Button-Up"] = "fold-" .. string.lower(sign)
	SHEETS["Interface\\Buttons\\UI-" .. sign .. "Button-Down"] = "fold-" .. string.lower(sign) .. "-down"
end
-- (two files of ours for one picture: always the finer one)
local FINER = "Interface\\AddOns\\ForeverUI\\art\\buttons\\minimalsliderbarc60-hd"
SHEETS[FINER] = "minimalsliderbarc60"
local TRACKER = "Interface\\AddOns\\ForeverUI\\art\\questframe\\questtrackerc60"
SHEETS[TRACKER .. "#"] = "questtrackerc60"
-- (what is on parchment keeps the client's: only those of the trade window)
local NAMES = "Interface\\QuestFrame\\UI-QuestItemNameFrame"
SHEETS[NAMES .. "#"] = "name-slot"
function ForeverUI.Skin.TradeName(texture) _M.SetTexture(texture, _M.Themed(texture, NAMES .. "#")) end
-- a theme's copy -> what it is one of: some textures are given again what they show
local plain = {}
for path, name in pairs(SHEETS) do
	for t in pairs(THEMES) do plain[ART .. t .. "\\" .. name] = path end
end
for t in pairs(THEMES) do plain[ART .. t .. "\\minimalsliderbarc60"] = FINER end
-- pictures the client's own XML gave: their path can be written in any way
local given = {}
for path in pairs(SHEETS) do given[string.lower(path)] = path end
function ForeverUI.Skin.Client(t)
	local file = t and t.GetTexture and t:GetTexture()
	local path = type(file) == "string" and given[string.lower(file)]
	if path then _M.SetTexture(t, _M.Themed(t, path)) end
end
function ForeverUI.Skin.Button(b)
	for _, get in ipairs({ "GetNormalTexture", "GetPushedTexture", "GetDisabledTexture", "GetHighlightTexture" }) do
		if b[get] then ForeverUI.Skin.Client(b[get](b)) end
	end
end
-- the buttons of the client's questions, which nothing here has made anew
function ForeverUI.Skin.Popups()
	for i = 1, 4 do
		for k = 1, 3 do
			local b = _G["StaticPopup" .. i .. "Button" .. k]
			if b then ForeverUI.Skin.Button(b) end
		end
	end
end
function ForeverUI.Skin.TrackerButton(texture) _M.SetTexture(texture, _M.Themed(texture, TRACKER .. "#")) end
function _M.Themed(texture, path)
	path = path and plain[path] or path
	if path and SHEETS[path] == "minimalsliderbarc60" then path = FINER end
	local name = path and SHEETS[path]
	if not name then
		if sheeted[texture] and sheeted[texture] ~= tostring(path) .. "#" then sheeted[texture] = nil end
		return path
	end
	sheeted[texture] = path
	return has(name) and ART .. theme .. "\\" .. name or (string.gsub(path, "#$", ""))
end
local function resheet()
	local list = {}
	for texture, path in pairs(sheeted) do list[_len(list) + 1] = { texture, path } end
	for _, l in ipairs(list) do
		-- (it can have been given something else without this function)
		local now, plain = string.lower(l[1]:GetTexture() or ""), string.gsub(string.lower(l[2]), "#$", "")
		if string.find(now, SHEETS[l[2]], 1, true) or string.find(now, plain, 1, true) then _M.SetTexture(l[1], _M.Themed(l[1], l[2])) end
	end
end
-- whether this picture is in a part that is left without the theme (DarkMode.lua: a theme's metal is not for it)
local lefts = {}
function ForeverUI.Skin.Left(path)
	if not theme or not next(without) then return false end
	local part = lefts[path]
	if not part then
		local low = string.gsub(string.lower(path), "%.%a+$", "")
		local _, _, name = string.find(low, "([^\\]+)$")
		part = PART[name]
		for _, a in ipairs(ALSO) do
			if not part and string.find(low, "\\" .. a[1]) then part = a[2] end
		end
		part = part or "Windows"
		lefts[path] = part
	end
	return without[part] or false
end
-- the theme; with a name only where that has it
function ForeverUI.Skin.Colors(what)
	local out = {}
	for t, colors in pairs(THEMES) do out[t] = colors[what] end
	return out
end
function ForeverUI.Skin.Which(name)
	if name and not has(name) then return nil end
	return theme
end
function ForeverUI.Skin.Has(name) return THEMED[name] and has(name) or false end
-- The theme that is chosen now, at once
function ForeverUI.Skin.Theme()
	local was = chosen
	choose()
	if chosen == was then return end
	for _, texture in ipairs(pictures) do
		if texture.foreverPath then _M.SetTexture(texture, texture.foreverPath) end
	end
	for _, b in ipairs(buttons) do
		for name, file in pairs(b[2]) do b[1]["Set" .. name .. "Texture"](b[1], file) end
	end
	ForeverUI.MainBar.Art()
	resheet()
	ForeverUI.ThemeWindows.Apply()
	ForeverUI.DarkMode.Apply()
	ForeverUI.Eagles.Apply()
	Bars.Apply()
end

function ForeverUI.Skin.MainButtons(alone)
	local art = alone and "button-free" or "button"
	local slot = "interface\\buttons\\ui-quickslot"
	if FILES.main[slot] == art then return end
	FILES.main[slot], FILES.main[slot .. "2"] = art, art
	for _, prefix in ipairs({ "ActionButton", "BonusActionButton" }) do
		for i = 1, 12 do
			local t = _G[prefix .. i]:GetNormalTexture()
			if t and t.foreverPath then _M.SetTexture(t, t.foreverPath) else _G[prefix .. i]:SetNormalTexture("Interface\\Buttons\\UI-Quickslot2") end
		end
	end
	Bars.Apply()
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

local MENU = { "CharacterMicroButton", "SpellbookMicroButton", "TalentMicroButton", "QuestLogMicroButton", "SocialsMicroButton",
	"WorldMapMicroButton", "MainMenuMicroButton", "HelpMicroButton", "ActionBarUpButton", "ActionBarDownButton", "KeyRingButton",
	"ForeverUIProfessionsMicroButton", "ForeverUIHonorMicroButton", "ForeverUIGroupFinderMicroButton" }
local BAGS = { "MainMenuBarBackpackButton", "CharacterBag0Slot", "CharacterBag1Slot", "CharacterBag2Slot", "CharacterBag3Slot" }

-- The client draws both bars 13 high under a frame of 10 and lets the main bar cover the rest. Where
-- that is not under them (moved, faded, at the highest level) the fill stuck out below the frame.
-- On the half bar both have a plain frame of their own, as wide as the buttons: the client's art is
-- lost when it is made thin. Its lines are as fine as the screen allows, at any size.
local function plain(bar, on)
	local f = bar.foreverFrame
	if not on then
		if f then f:Hide() end
		return
	end
	if not f then
		f = CreateFrame("Frame", nil, bar)
		f:SetAllPoints(bar)
		bar.foreverFrame = f
		f.lines = {}
		-- the ten parts, and over them the border of the buttons, with round ends
		for i = 1, 9 do
			local t = _M.CreateTexture(f, nil, "ARTWORK")
			_M.SetTexture(t, "Interface\\Buttons\\WHITE8X8")
			t:SetVertexColor(0, 0, 0, 0.45)
			f.lines[i] = t
		end
		f.rim = {}
		for i = 1, 3 do
			local t = _M.CreateTexture(f, nil, "OVERLAY")
			_M.SetTexture(t, ART .. "pill")
			t:SetTexCoord(i == 1 and 0 or i == 2 and 0.25 or 0.75, i == 1 and 0.25 or i == 2 and 0.75 or 1, 0, 1)
			f.rim[i] = t
		end
	end
	f:SetFrameLevel(bar:GetFrameLevel() + 2)
	local thick = 1.3 / math.max(0.3, _M.GetEffectiveScale(bar))
	local l, w, h = f.lines, _M.GetWidth(bar), _M.GetHeight(bar)
	-- so much higher than the bar that the bar's square corners lie under its round ones
	local high = h / 0.7
	local out = (high - h) / 2
	for i, t in ipairs(f.rim) do
		t:ClearAllPoints()
		t:SetHeight(high)
		t:SetWidth(i == 2 and w + 2 * out - high or high / 2)
	end
	f.rim[1]:SetPoint("LEFT", f, "LEFT", -out, 0)
	f.rim[2]:SetPoint("LEFT", f, "LEFT", high / 2 - out, 0)
	f.rim[3]:SetPoint("RIGHT", f, "RIGHT", out, 0)
	for i = 1, 9 do
		l[i]:ClearAllPoints()
		l[i]:SetWidth(thick)
		l[i]:SetHeight(h)
		l[i]:SetPoint("CENTER", f, "LEFT", w * i / 10, 0)
	end
	f:Show()
end

local function progress()
	local exp, rep = _G["MainMenuExpBar"], _G["ReputationWatchStatusBar"]
	local more = ForeverUI.More
	local function chosen(key, standard) return more and more.Get(key) or standard end
	-- In share % of the width that the client, or the reduced bar, gives it. art: names of the four pieces
	-- of the frame, their height, and how far above the bar they begin
	local function size(key, bars, h, art)
		local bar, share = bars[1], chosen(key, 100) / 100
		if not bar.foreverWide or math.abs(_M.GetWidth(bar) - bar.foreverWide * bar.foreverShare) > 1 then
			bar.foreverWide, bar.foreverShare = _M.GetWidth(bar), 1
		end
		local wide = bar.foreverWide * share
		if share ~= bar.foreverShare then
			for _, f in ipairs(bars) do f:SetWidth(wide) end
			bar.foreverShare = share
		end
		local narrow = bar.foreverWide < 600
		local piece = narrow and 256 * share or wide / 4
		for _, a in ipairs(art) do
			for i = 0, narrow and 1 or 3 do
				local t = _G[a[1] .. i]
				t:ClearAllPoints()
				t:SetWidth(piece)
				t:SetHeight(a[2])
				if narrow and i == 1 then t:SetPoint("TOPRIGHT", bar, "TOPRIGHT", 0, a[3]) else t:SetPoint("TOPLEFT", bar, "TOPLEFT", piece * i, a[3]) end
			end
		end
	end
	-- on their own they are slimmer
	local apart = more and Bars.Apart() or false
	local slim = apart and 8 or 10
	local h = more and more.Any("expHeight") and more.Get("expHeight") or slim
	exp:SetHeight(h)
	size("expWidth", { exp }, h, { { "MainMenuXPBarTexture", h, 0 } })
	if _G["ExhaustionLevelFillBar"] then _G["ExhaustionLevelFillBar"]:SetHeight(h) end
	if more and (more.Any("repWidth", "repHeight") or rep.foreverSized) then
		-- the client's is 8 high over the experience bar and 13 in its place
		rep.foreverSized = true
		h = more.Any("repHeight") and more.Get("repHeight") or math.min(slim, _M.GetHeight(rep))
		rep:SetHeight(h)
		_G["ReputationWatchBar"]:SetHeight(h + 1)
		size("repWidth", { rep, _G["ReputationWatchBar"] }, h, { { "ReputationXPBarTexture", h, 0 }, { "ReputationWatchBarTexture", h * 11 / 8, h / 4 } })
	elseif _M.GetHeight(rep) > slim then
		rep:SetHeight(slim)
		if apart then _G["ReputationWatchBar"]:SetHeight(slim + 1) end
	end
	plain(exp, apart)
	plain(rep, apart)
	if more then
		for i = 0, 3 do
			for _, piece in ipairs({ "MainMenuXPBarTexture", "ReputationXPBarTexture", "ReputationWatchBarTexture" }) do more.Hide(_G[piece .. i], apart) end
		end
	end
	-- its words over the border
	local words = _G["ReputationWatchBarOverlayFrame"]
	if words and words:GetFrameLevel() < rep:GetFrameLevel() + 4 then words:SetFrameLevel(rep:GetFrameLevel() + 4) end
	local text = _G["ReputationWatchStatusBarText"]
	text:SetFont(ForeverUI.Kit.FONT or "Fonts\\FRIZQT__.TTF", 11, "OUTLINE")
	text:ClearAllPoints()
	text:SetPoint("CENTER", rep, "CENTER", 0, 0)
end
hooksecurefunc("ReputationWatchBar_Update", progress)
ForeverUI.SizeProgress = progress

function E.bars(late)
	local set = FILES.bars
	-- first: the stance and pet bars are children of the main bar in the client, but not part of it
	Bars.Each(function(button)
		local own = Bars.Free(button) and FILES.free or FILES.main
		dressButton(button, own)
		each(button, own, 0)
		if not late then return end
		Bars.Border(button)
		bare(button)
	end)
	walk({ "MainMenuBar", "ReputationWatchBar", "BonusActionBarFrame" }, set, 5)
	walk(MENU, set, 0, true)
	for i = 0, 3 do walk({ "CharacterBag" .. i .. "Slot" }, set, 0, true) end
	walk({ "MainMenuBarBackpackButton" }, set, 0, true)
	fill(_G["MainMenuExpBar"], "fill")
	fill(_G["ReputationWatchStatusBar"], "fill")
	-- the ledges behind the stance and pet buttons: camelot has none
	for _, name in ipairs({ "ShapeshiftBarLeft", "ShapeshiftBarMiddle", "ShapeshiftBarRight", "SlidingActionBarTexture0",
			"SlidingActionBarTexture1" }) do
		ForeverUI.Unseen(_G[name])
	end
	if not late then return end
	progress()
	for _, name in ipairs(MENU) do bare(_G[name]) end
	bare(_G["MainMenuBarPerformanceBarFrameButton"])
	local st, saved = _G["ShaguTweaks"], _G["ShaguTweaks_config"] or {}
	if not st or saved[st.T["Item Rarity Borders"]] ~= 1 then
		for _, name in ipairs(BAGS) do bare(_G[name]) end
	end
end

function E.minimap()
	walk({ "MinimapCluster" }, FILES.minimap, 6)
	E.rounds()
end

-- (addons can make their buttons late)
function ForeverUI.Skin.MapButtons()
	walk({ "MinimapCluster", "ShaguTweaksAddonButtonDrawer", "AtlasCFMButtonFrame", "VCB_BF_MINIMAP_FRAME", "LFTMinimapButton" }, FILES.minimap, 6)
end

-- The battleground and dungeon buttons: one coin each, with its rim drawn in it
function E.rounds()
	local function rimless(button)
		for _, region in ipairs({ _M.GetRegions(button) }) do
			local path = region:GetObjectType() == "Texture" and region:GetTexture()
			if type(path) == "string" and (string.find(string.lower(path), "trackingborder", 1, true)
				or string.lower(path) == string.lower(art("tracking"))) then ForeverUI.Unseen(region) end
		end
	end
	local function coin(button, icon, size)
		if not button or not icon or icon.foreverCoin then return end
		icon.foreverCoin = icon.SetTexture
		rimless(button)
		icon:ClearAllPoints()
		icon:SetPoint("CENTER", button, "CENTER", 0, 0)
		icon:SetWidth(size)
		icon:SetHeight(size)
		return true
	end
	local function crest(button, icon)
		if not coin(button, icon, 32) then return end
		icon.SetTexture = function(self)
			local side = UnitFactionGroup("player")
			self:foreverCoin(ART .. (side == "Horde" and "battleground-horde" or "battleground-alliance"))
		end
		_M.SetTexture(icon)
	end
	crest(_G["MiniMapBattlefieldFrame"], _G["MiniMapBattlefieldIcon"])
	crest(_G["TWMiniMapBattlefieldFrame"], _G["TWMiniMapBattlefieldFrameIcon"])
	-- the client counts through 29 files; here they are cells of one, in the same order
	local eye = _G["LFTMinimapButtonEye"]
	if coin(_G["LFTMinimapButton"], eye, 44) then
		eye.SetTexture = function(self, path)
			local _, _, index = string.find(path or "", "(%d+)$")
			index = math.min(28, tonumber(index) or 0)
			local row = math.floor(index / 8)
			local column = index - row * 8
			self:SetTexCoord(column / 8, (column + 1) / 8, row / 4, (row + 1) / 4)
		end
		eye:foreverCoin(ART .. "eye")
		_M.SetTexture(eye, "0")
	end
end

-- the bars that ShaguTweaks makes: the palettes color their border anew with every spell
function ForeverUI.Skin.Castbar(bar)
	if not bar.border then return end
	dress(bar.border, FILES.castbar)
	if bar.border.foreverSkinned then paint(bar.border) end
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
	for _, element in pairs(E) do element(late) end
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
