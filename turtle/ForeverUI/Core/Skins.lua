ForeverUI_File(function() setfenv(1, ForeverUI_Env)
-- The windows of other addons in the look of ForeverUI: frame, header, close button, boxes, tabs and
-- scroll bars. Whatever stands in the client's own dialog frame is dressed by itself; the addons
-- with art of their own are named below. Only looks: what an addon does stays as it is.

local ForeverUI = ForeverUI or {}
_G.ForeverUI = ForeverUI

local Sk = {}
ForeverUI.Skins = Sk

local R, X, D, P = ForeverUI.More, ForeverUI.Extras, ForeverUI.PanelTexts, ForeverUI.Panel
local Tpl, S = ForeverUI.Templates, ForeverUI.Social

-- windows of the client itself: they have their own files here
local CLIENT = {}
for name in string.gfind("ArenaFrame BattlefieldMinimap DialogBoxFrame EBCMinimapDropdown GMSurveyHeader GameMenuFrame GroupLootFrameTemplate GuildInfoCancelButton GuildInfoFrame GuildMemberDetailFrame HelpFrame KeyBindingFrame LFTGroupReadyFrame LFTGroupReadyStatusFrame LFTRoleCheckFrame OpacityFrame OptionsFrame PetPopupButtonTemplate PetRenamePopup QuestTimerFrame RaidInfoFrame ReputationDetailFrame SoundOptionsFrame StaticPopup2ButtonTemplate StaticPopup2Template StaticPopupButtonTemplate StaticPopupTemplate UIDropDownListTemplate UIOptionsFrame", "%S+") do CLIENT[name] = true end

local function path(texture)
	local file = texture and texture.GetTexture and texture:GetTexture()
	return type(file) == "string" and string.lower((string.gsub(file, "/", "\\"))) or ""
end
local function has(texture, word) return string.find(path(texture), word, 1, true) ~= nil end
local function normal(b) return b.GetNormalTexture and b:GetNormalTexture() or nil end
local function textures(frame)
	local list = {}
	for _, r in ipairs({ _M.GetRegions(frame) }) do
		if r:GetObjectType() == "Texture" then list[_len(list) + 1] = r end
	end
	return list
end
local function hide(texture)
	if not texture then return end
	texture:SetAlpha(0)
	texture:Hide()
end
Sk.Hide = hide

-- all of a frame's textures, or those with one of these words in their file
function Sk.Strip(frame, ...)
	local words = arg
	for _, t in ipairs(textures(frame)) do
		if words.n == 0 then hide(t) end
		for i = 1, words.n do
			if has(t, words[i]) then hide(t) end
		end
	end
end

-- ------------------------------------------------------------------- Parts

function Sk.Check(c)
	if c.foreverDressed then return end
	c.foreverDressed = true
	S.skinCell(c)
end

-- a small cross where the button is
function Sk.Cross(b)
	if b.foreverDressed then return end
	b.foreverDressed = true
	local side = math.min(24, (_M.GetWidth(b) or 24) * 0.75)
	for _, v in ipairs({ { "SetNormalTexture", "GetNormalTexture", "redbutton-exit" }, { "SetPushedTexture", "GetPushedTexture", "redbutton-exit-pressed" },
		{ "SetDisabledTexture", "GetDisabledTexture", "redbutton-exit-disabled" }, { "SetHighlightTexture", "GetHighlightTexture", "redbutton-highlight" } }) do
		local e = ForeverUI.AtlasEntry(v[3])
		b[v[1]](b, e[1])
		local t = b[v[2]](b)
		if t then
			ForeverUI.SetAtlas(t, v[3], true)
			t:ClearAllPoints()
			t:SetPoint("CENTER", b, "CENTER", 0, 0)
			t:SetWidth(side)
			t:SetHeight(side)
			if v[1] == "SetHighlightTexture" then t:SetBlendMode("ADD") end
		end
	end
end

-- the grey button of the client's questions, as our red one
function Sk.Button(b)
	if b.foreverDressed then return end
	b.foreverDressed = true
	Tpl.PanelButton(b)
end

function Sk.Box(b)
	if b.foreverDressed then return end
	b.foreverDressed = true
	Sk.Strip(b, "common-input-border", "ui-chatinputborder", "filterborder")
	b:SetBackdrop(nil)
	S.skinInput(b)
end

-- the bar of a scroll frame, or a slider lying down
function Sk.Slider(s)
	if s.foreverDressed then return end
	local thumb = s:GetThumbTexture()
	if has(thumb, "scrollbar") and s:GetName() then
		s.foreverDressed = true
		Tpl.Bar(s)
	elseif has(thumb, "ui-sliderbar-button-horizontal") then
		s.foreverDressed = true
		s:SetBackdrop(nil)
		local left, right, middle = P.Art(s, "minimal_sliderbar_left", "BACKGROUND"), P.Art(s, "minimal_sliderbar_right", "BACKGROUND"),
			P.Art(s, "_minimal_sliderbar_middle", "BACKGROUND", true)
		left:SetPoint("LEFT", s, "LEFT", 0, 0)
		right:SetPoint("RIGHT", s, "RIGHT", 0, 0)
		middle:SetPoint("TOPLEFT", left, "TOPRIGHT", 0, 0)
		middle:SetPoint("BOTTOMRIGHT", right, "BOTTOMLEFT", 0, 0)
		local e = ForeverUI.AtlasEntry("minimal_sliderbar_button")
		s:SetThumbTexture(e[1])
		thumb = s:GetThumbTexture()
		_M.SetTexture(thumb, e[1])                    -- (through the function that knows the theme)
		thumb:SetTexCoord(e[2], e[3], e[4], e[5])
		thumb:SetWidth(20)
		thumb:SetHeight(19)
	end
end

-- UIDropDownMenuTemplate, painted where it stands: the addon's places stay right
function Sk.Drop(dd)
	if dd.foreverDressed or dd.foreverButton then return end
	local name = dd:GetName()
	local left, middle, right, button = _G[name .. "Left"], _G[name .. "Middle"], _G[name .. "Right"], _G[name .. "Button"]
	if not (left and middle and right and button) then return end
	dd.foreverDressed = true
	left:SetAlpha(0)
	middle:SetAlpha(0)
	right:SetAlpha(0)
	-- only a place: drawn by the list itself, below its words. A frame of its own came to lie over the
	-- words and the arrow when the client raised the window
	local box = CreateFrame("Frame", nil, dd)
	box:SetPoint("TOPLEFT", left, "TOPLEFT", 17, -18)
	box:SetPoint("BOTTOMRIGHT", right, "BOTTOMRIGHT", -16, 20)
	P.Slices(box, "common-dropdown-textholder-c60", { 16, 19, 12, 14 }, "BACKGROUND", { 8, 8, 7, 9 }, dd)
	Tpl.ClearArt(button)
	local arrow = _M.CreateTexture(button, nil, "OVERLAY")
	ForeverUI.SetAtlas(arrow, "common-dropdown-a-button")
	arrow:SetPoint("RIGHT", box, "RIGHT", 1, -3)
end

-- A tab with the client's art: ours over it, following it
local tabs = {}
local function followTab(o)
	local own, name = o.foreverTab, o:GetName()
	local away = _G[name .. "LeftDisabled"]
	local chosen, text = away:IsShown() and true or false, o:GetText()
	if own.chosen == chosen and own.said == text then return end
	own.chosen, own.said = chosen, text
	own:SetText(text or "")
	S.selectTab(own, chosen, true)
end
function Sk.Tab(o)
	local name = o:GetName()
	if o.foreverTab or not name or not _G[name .. "LeftDisabled"] then return end
	for _, piece in ipairs({ "Left", "Middle", "Right", "LeftDisabled", "MiddleDisabled", "RightDisabled" }) do
		local t = _G[name .. piece]
		if t then t:SetAlpha(0) end
	end
	if o.GetHighlightTexture and o:GetHighlightTexture() then o:GetHighlightTexture():SetAlpha(0) end
	local words = o.GetFontString and o:GetFontString() or _G[name .. "Text"]
	if words then words:SetAlpha(0) end
	local own = S.createTab(o, nil, false)
	own:EnableMouse(false)
	own:SetPoint("TOPLEFT", o, "TOPLEFT", 8, 0)
	own:SetPoint("TOPRIGHT", o, "TOPRIGHT", -8, 0)
	o.foreverTab = own
	tabs[_len(tabs) + 1] = o
	followTab(o)
end

-- everything inside a frame that carries the client's art
function Sk.Inside(frame, depth)
	depth = depth or 6
	for _, child in ipairs({ frame:GetChildren() }) do
		local kind, name = child:GetObjectType(), child:GetName()
		if child.foreverKeep then
			kind = nil
		elseif kind == "CheckButton" then
			if has(normal(child), "ui-checkbox-up") then Sk.Check(child) end
		elseif kind == "Button" then
			if has(normal(child), "ui-panel-minimizebutton-up") then Sk.Cross(child)
			elseif has(normal(child), "ui-dialogbox-button-up") then Sk.Button(child)
			elseif name and _G[name .. "LeftDisabled"] then Sk.Tab(child) end
		elseif kind == "EditBox" then
			for _, t in ipairs(textures(child)) do
				if has(t, "common-input-border") or has(t, "ui-classtrainer-filterborder") then
					Sk.Box(child)
					break
				end
			end
		elseif kind == "Slider" then
			Sk.Slider(child)
		elseif name and _G[name .. "Middle"] and _G[name .. "Middle"].GetTexture and has(_G[name .. "Middle"], "labelframe") then
			Sk.Drop(child)
		end
		if kind and depth > 1 then Sk.Inside(child, depth - 1) end
	end
end

-- ------------------------------------------------------------------- Windows

-- windows whose title we show ourselves: it can change while they are open
local titled = {}
local function follow(own, title)
	local text = title.GetText and title:GetText()
	if text and text ~= "" and own.said ~= text then
		own.said = text
		own:SetText(text)
	end
end

-- o.top: how far the title bar stands above the addon's frame; o.title: its title, taken over;
-- o.close: its close button; o.sides: how far ours goes beyond the others (left, right, bottom)
-- those without a parent, which are not found from the interface downwards (DarkMode.lua)
Sk.loose = {}
local function known(frame)
	if frame.GetParent and not frame:GetParent() then Sk.loose[_len(Sk.loose) + 1] = frame end
	if ForeverUI.DarkMode then ForeverUI.DarkMode.Soon(frame) end
end
function Sk.Window(frame, o)
	if frame.foreverWindow then return frame.foreverWindow end
	known(frame)
	o = o or {}
	local sides = o.sides or { 0, 0, 0 }
	local host = CreateFrame("Frame", nil, frame)
	host:SetFrameLevel(frame:GetFrameLevel())
	host:SetPoint("TOPLEFT", frame, "TOPLEFT", -sides[1], o.top or 0)
	host:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", sides[2], -sides[3])
	host:EnableMouse(false)
	if frame.SetBackdrop then frame:SetBackdrop(nil) end
	host.metal = Tpl.Window(host, type(o.title) == "string" and o.title or "")
	_M.SetTexture(host.metal.background, 0.07, 0.066, 0.07, 0.94)
	-- the names above belong to the window: the mouse takes it there too
	if (o.top or 0) > 0 and frame.SetHitRectInsets then frame:SetHitRectInsets(-sides[1], -sides[2], -o.top, -sides[3]) end
	if type(o.title) == "table" then
		o.title:SetAlpha(0)
		follow(host.metal.title, o.title)
		local own, title = host.metal.title, o.title
		_M.SetScript(host, "OnShow", function() follow(own, title) end)
		titled[_len(titled) + 1] = { host = host, own = own, title = title }
	end
	if o.close then
		o.close.foreverDressed = true
		Tpl.CloseButton(o.close, host)
		o.close:SetFrameLevel(host:GetFrameLevel() + 12)
	end
	frame.foreverWindow = host
	return host
end

-- a small one, without a title
function Sk.Dialog(frame, sides)
	if frame.foreverWindow then return end
	known(frame)
	frame:SetBackdrop(nil)
	local host = CreateFrame("Frame", nil, frame)
	host:SetFrameLevel(frame:GetFrameLevel())
	sides = sides or { 0, 0, 0 }
	host:SetPoint("TOPLEFT", frame, "TOPLEFT", -sides[1], 0)
	host:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", sides[2], -sides[3])
	host:EnableMouse(false)
	Tpl.DialogFrame(host)
	frame.foreverWindow = host
end

-- a dark plate with a thin edge: meters and lists
function Sk.Plate(frame, alpha)
	if not frame or frame.foreverWindow then return end
	known(frame)
	frame:SetBackdrop({ bgFile = "Interface\\Tooltips\\UI-Tooltip-Background", edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border", tile = true, tileSize = 16,
		edgeSize = 12, insets = { left = 3, right = 3, top = 3, bottom = 3 } })
	frame:SetBackdropColor(0.03, 0.03, 0.03, alpha or 0.85)
	frame:SetBackdropBorderColor(0.62, 0.52, 0.32)
	frame.foreverWindow = frame
end

-- the inner boxes of a window: their edge in the colour of our frames
function Sk.Edges(frame, depth)
	for _, child in ipairs({ frame:GetChildren() }) do
		local b = child:GetObjectType() ~= "Slider" and child.GetBackdrop and child:GetBackdrop()
		local file = type(b) == "table" and type(b.edgeFile) == "string" and string.lower(b.edgeFile) or ""
		if string.find(file, "ui-tooltip-border", 1, true) or string.find(file, "ui-sliderbar-border", 1, true) then
			child:SetBackdropBorderColor(0.62, 0.52, 0.32)
			child:SetBackdropColor(0.03, 0.03, 0.03, 0.6)
		end
		if (depth or 4) > 1 then Sk.Edges(child, (depth or 4) - 1) end
	end
end

-- dressed when it is opened for the first time: an addon can have a hundred windows
function Sk.Opened(frame, fn)
	local function once()
		if frame.foreverOpened then return end
		frame.foreverOpened = true
		if SKTEST then fn(frame) else pcall(fn, frame) end
	end
	if frame:IsShown() then once() else _M.HookScript(frame, "OnShow", once) end
end

-- the band of the quest tracker over a title
function Sk.Band(frame, over)
	if not frame or frame.foreverBand then return end
	local band = _M.CreateTexture(frame, nil, "BORDER")
	ForeverUI.SetAtlas(band, "ui-questtracker-primary-objective-header", true)
	band:SetAllPoints(over or frame)
	frame.foreverBand = band
end

local function headerOf(frame)
	for _, t in ipairs(textures(frame)) do
		if has(t, "ui-dialogbox-header") or has(t, "ui-dialogbox-gold-header") then return t end
	end
end
local function titleOf(frame, header)
	local name = frame:GetName()
	local first
	for _, r in ipairs({ _M.GetRegions(frame) }) do
		if r:GetObjectType() == "FontString" and r:GetText() and r:GetText() ~= "" then
			local point, other, _, _, y = _M.GetPoint(r, 1)
			if header and other == header then return r end
			if not first and point == "TOP" and (y or 0) > -22 then first = r end
		end
	end
	if first then return first end
	if name then
		for _, ending in ipairs({ "Title", "TitleText", "HeaderText", "_Title", "Header" }) do
			local r = _G[name .. ending]
			if r and r.GetText then return r end
		end
	end
end
local function closeOf(frame)
	for _, child in ipairs({ frame:GetChildren() }) do
		if child:GetObjectType() == "Button" and has(normal(child), "ui-panel-minimizebutton-up") then
			local point = _M.GetPoint(child, 1)
			if point == "TOPRIGHT" then return child end
		end
	end
end

local function edge(frame)
	local b = frame.GetBackdrop and frame:GetBackdrop()
	return type(b) == "table" and type(b.edgeFile) == "string" and string.lower(b.edgeFile) or ""
end
local OWN = { "^ForeverUI", "^Shagu", "^pf", "^StaticPopup", "^GroupLootFrame", "^ColorPicker", "^Turtle_", "^Transmog", "^DropDownList", "^LFT", "^Blizzard" }
local function ours(name)
	if CLIENT[name] then return true end
	for _, start in ipairs(OWN) do
		if string.find(name, start) then return true end
	end
	return false
end

-- ------------------------------------------------------------------- Which addons
-- Every addon with a look has its own switch; those without one share "skinAddons". The frames of
-- an addon are known by how their names begin.
R.defaults.skinAddons = true
local OWNERS = { AtlasLoot = "^AtlasLoot", Outfitter = "^Outfitter", LazyPig = "^LazyPig", TrinketMenu = "^TrinketMenu", TWThreat = "^TWT", KLHThreatMeter = "^KLHTM",
	SW_Stats = "^SW_", SuperMacro = "^SuperMacro", WIM = "^WIM_", DPSMate = "^DPSMate", MyRolePlay = "^mrp", TurtleRP = "^TurtleRP", NoteIt = "^NoteInput",
	FlightMap = "^FlightMap" }
-- its folder, "_LazyPig", or its name
local function plainName(name) return (string.gsub(name, "^_", "")) end
function Sk.Looks(name)
	return R.Get("look_" .. plainName(name)) ~= false
end
function Sk.SetLooks(name, on)
	local v
	if not on then v = false end
	R.Set("look_" .. plainName(name), v)
end
-- what was in force when the windows were dressed
local started = {}
function Sk.Waiting(name)
	if started[name] == nil then return false end
	return started[name] ~= Sk.Looks(name)
end
function Sk.Started(names)
	for _, name in ipairs(names) do started[name] = Sk.Looks(name) end
end
local function allowed(frame)
	local name = frame.GetName and frame:GetName()
	if not name then return false end
	for addon, start in pairs(OWNERS) do
		if string.find(name, start) then return Sk.Looks(addon) end
	end
	return R.Get("skinAddons") and true or false
end

-- The tooltips of a library many addons share (Tablet 2.0: BoW-EPGP, FuBar and others): plain frames, made
-- when they are first needed. They get the frame of the other tooltips, and as dark a ground: three
-- quarters is what the library starts with, so another value has been chosen and stays.
local function tablet(f)
	local T = ForeverUI.Tooltips
	if f.foreverNineSlice then return end
	known(f)
	T.Skin(f)
	local function strength(a) return a and math.abs(a - 0.75) > 0.01 and a or 1 end
	function f.SetBackdropColor(self, r, g, b, a)
		local c = _G["TOOLTIP_DEFAULT_BACKGROUND_COLOR"]
		if (r or 0) + (g or 0) + (b or 0) == 0 then r, g, b = c.r, c.g, c.b end
		T.Tint(self, true, r, g, b, strength(a))
	end
	function f.SetBackdropBorderColor(self, r, g, b, a)
		local c = _G["TOOLTIP_DEFAULT_COLOR"]
		T.Tint(self, false, c.r, c.g, c.b, strength(a))
	end
	f:SetBackdropColor(f.r, f.g, f.b, f.transparency)
	f:SetBackdropBorderColor(1, 1, 1, f.transparency)
end

-- one frame: dressed when it stands in the client's dialog border
function Sk.Try(frame)
	if frame.foreverWindow or frame.foreverTried or frame.foreverKeep or not frame.GetBackdrop then return end
	local name = frame:GetName()
	if not name or ours(name) then return end
	if string.find(name, "^Tablet20") then return tablet(frame) end
	if not string.find(edge(frame), "ui-dialogbox", 1, true) then return end
	frame.foreverTried = true
	-- only an edge, around something that lies below it: a ground of ours would hide that
	local ground = frame:GetBackdrop().bgFile
	if type(ground) ~= "string" or ground == "" then
		frame:SetBackdrop({ edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border", edgeSize = 14, insets = { left = 3, right = 3, top = 3, bottom = 3 } })
		frame:SetBackdropBorderColor(0.62, 0.52, 0.32)
		return
	end
	local header = headerOf(frame)
	if header then
		local title = titleOf(frame, header)
		hide(header)
		Sk.Window(frame, { top = 20, title = title, close = closeOf(frame) })
	else
		Sk.Dialog(frame)
	end
	Sk.Inside(frame)
end

-- ------------------------------------------------------------------- Addons with art of their own

local LIST = {}
Sk.LIST = LIST

LIST["AtlasLoot"] = function()
	Sk.Try(_G["AtlasLootDefaultFrame"])
	Sk.Try(_G["AtlasLootOptionsFrame"])
	Sk.Inside(_G["AtlasLootItemsFrame"])
	-- its ten bookmarks are chat tabs painted black, the empty ones half as strong: over our ground
	-- only their edges showed. A plate for those that hold something, nothing for the others.
	for i = 0, 10 do
		local b = _G[i == 0 and "AtlasLootDefaultFrameFloatingBookmarkButton" or "AtlasLootDefaultFrameBookmark" .. i]
		if b and b.SetActive then
			local name = b:GetName()
			for _, piece in ipairs({ "Left", "Middle", "Right" }) do
				if _G[name .. piece] then _G[name .. piece]:Hide() end
			end
			-- on the tab itself, below its text; the tab's picture starts 13 below its top
			local plate = P.Slices(b, "common-dropdown-textholder-c60", { 16, 19, 12, 14 }, "BACKGROUND", { 6, 6, -6, 8 })
			local light = b:GetHighlightTexture()
			if light then
				_M.SetTexture(light, 1, 0.82, 0, 0.22)
				light:ClearAllPoints()
				light:SetPoint("TOPLEFT", b, "TOPLEFT", 3, -14)
				light:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -3, 2)
				-- AtlasLoot sets it anew whenever it opens
				function light.SetPoint() end
			end
			function b.SetActive(self, active)
				self.isActive = active
				for _, t in ipairs(plate) do
					if active then t:Show() else t:Hide() end
				end
			end
			b:SetActive(b.isActive)
		end
	end
end

LIST["_LazyPig"] = function()
	for _, name in ipairs({ "LazyPigOptionsFrame", "LazyPigKeybindsFrame" }) do
		if _G[name] then Sk.Try(_G[name]) end
	end
end

LIST["TrinketMenu"] = function()
	local f = _G["TrinketMenu_OptFrame"]
	Sk.Strip(f)
	Sk.Window(f, { title = _G["TrinketMenu_Title"], close = _G["TrinketMenu_CloseButton"] })
	Sk.Inside(f)
	local lock = _G["TrinketMenu_LockButton"]
	lock:ClearAllPoints()
	lock:SetPoint("RIGHT", _G["TrinketMenu_CloseButton"], "LEFT", -2, 0)
	lock:SetFrameLevel(f:GetFrameLevel() + 14)
	for _, name in ipairs({ "TrinketMenu_SubOptFrame", "TrinketMenu_SubQueueFrame" }) do
		local inner = _G[name]
		if inner then
			Sk.Strip(inner, "chatframebackground")
			if inner.SetBackdropBorderColor then inner:SetBackdropBorderColor(0.62, 0.52, 0.32) end
		end
	end
	-- the two trinkets and the choice beside them as action buttons
	local st = _G["ShaguTweaks"]
	for _, name in ipairs({ "TrinketMenu_Trinket0", "TrinketMenu_Trinket1" }) do
		local b = _G[name]
		if b and st and st.StyleActionButton then pcall(st.StyleActionButton, b, b:GetNormalTexture(), true) end
	end
	for i = 1, 30 do
		local b = _G["TrinketMenu_Menu" .. i]
		if b and st and st.StyleActionButton then pcall(st.StyleActionButton, b, b:GetNormalTexture(), true) end
	end
	for _, name in ipairs({ "TrinketMenu_MainFrame", "TrinketMenu_MenuFrame" }) do
		local bar = _G[name]
		if bar and bar.SetBackdropBorderColor then bar:SetBackdropBorderColor(0.62, 0.52, 0.32) end
	end
end

-- where it stands: in either look, as our character sheet is another than the client's
local outfitterPlace
function outfitterPlace()
	local f, open, sheet = _G["OutfitterFrame"], _G["OutfitterButton"], _G["CharacterFrame"]
	if not f then return end
	-- its button beside the arrow that folds the statistics away. Its picture is 38 wide in a
	-- button of 64, with 17 empty at the right: nothing of that may lie over the arrow.
	if open then
		local fold = sheet.foreverCollapse
		open:ClearAllPoints()
		if fold then
			open:SetPoint("RIGHT", fold, "LEFT", 14, 0)
		else
			open:SetPoint("TOPRIGHT", sheet, "TOPRIGHT", -40, -24)
		end
		open:SetHitRectInsets(8, 18, 5, 5)
		open:SetFrameLevel(sheet:GetFrameLevel() + 25)
		if not sheet.foreverOutfitter then
			sheet.foreverOutfitter = true
			_M.HookScript(sheet, "OnShow", function() pcall(outfitterPlace) end)
		end
	end
	-- "Enable none" and "Enable all", between the weapons and our edge: centred below the weapons and
	-- the ammunition (178 wide), with room above and below
	local weapon = _G["CharacterMainHandSlot"]
	for i, name in ipairs({ "OutfitterEnableAll", "OutfitterEnableNone" }) do
		local b = _G[name]
		if b and weapon then
			b:SetWidth(82)
			b:SetHeight(17)
			b:ClearAllPoints()
			b:SetPoint("TOP", weapon, "BOTTOM", 69 + (i == 1 and -44 or 44), -8)
		end
	end
	-- beside our character window and its tabs (our sheet is a fifth smaller than the windows of other addons)
	f:ClearAllPoints()
	f:SetScale(1.25)
	f:SetPoint("TOPLEFT", sheet, "TOPRIGHT", 46 / 1.25, 0)
end
LIST["Outfitter"] = function()
	local f = _G["OutfitterFrame"]
	Sk.Strip(f, "outfitterframe-")
	hide(_G["OutfitterMainFrameButtonBarBackground"])
	Sk.Window(f, { title = _G["OutfitterFrameTitle"], close = _G["OutfitterCloseButton"] })
	Sk.Inside(f)
	local trench = _G["OutfitterMainFrameScrollbarTrench"]
	if trench then Sk.Strip(trench) end
	-- its rows stood against our edge
	local first = _G["OutfitterItem0"]
	local point, other, otherPoint, x, y = _M.GetPoint(first, 1)
	-- and the last of them against the button below
	first:SetPoint(point, other, otherPoint, (x or 0) + 6, (y or 0) + 6)
	-- their arrows stood away from the scroll bar, and that against our edge
	local scroll = _G["OutfitterMainFrameScrollFrame"]
	if scroll then scroll:SetWidth(219) end
	for i = 0, 13 do
		local row = _G["OutfitterItem" .. i]
		local box, expand, name = _G["OutfitterItem" .. i .. "OutfitSelected"], _G["OutfitterItem" .. i .. "CategoryExpand"], _G["OutfitterItem" .. i .. "OutfitName"]
		if row and box then
			box:SetWidth(17)
			box:SetHeight(17)
			box:ClearAllPoints()
			box:SetPoint("LEFT", row, "LEFT", 6, 0)
		end
		if row and expand then
			expand:ClearAllPoints()
			expand:SetPoint("LEFT", row, "LEFT", 5, 0)
		end
		if name and row then
			name:ClearAllPoints()
			name:SetPoint("LEFT", row, "LEFT", 27, 0)
			name:SetWidth(180)
			name:SetJustifyV("MIDDLE")
		end
		local thing = _G["OutfitterItem" .. i .. "CategoryName"]
		if thing and row then
			thing:ClearAllPoints()
			thing:SetPoint("LEFT", row, "LEFT", 27, 0)
			thing:SetJustifyV("MIDDLE")
		end
	end
	-- its tabs in the size of those of our windows: the window itself is a quarter larger than they are.
	-- Held at both ends, so that the client does not make them wider again.
	local size, left = 1 / 1.25, 8
	for i = 1, 3 do
		local tab = _G["OutfitterFrameTab" .. i]
		local own = tab and tab.foreverTab
		if own then
			own:SetScale(size)
			local wide = S.tabWidth(own) * size
			tab:SetHeight(32 * size)
			tab:ClearAllPoints()
			tab:SetPoint("TOPLEFT", f, "BOTTOMLEFT", left - 8 * size, 2)
			tab:SetPoint("TOPRIGHT", f, "BOTTOMLEFT", left + wide + 8 * size, 2)
			left = left + wide + 3 * size
		end
	end
	local new = _G["OutfitterNewButton"]
	if new then
		new:SetHeight(19)
		new:ClearAllPoints()
		new:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -11, 9)
	end
	-- the name of the outfit on the screen lay over every window
	local plate = _G["OutfitterCurrentOutfit"]
	if plate then plate:SetFrameStrata("LOW") end
	for _, name in ipairs({ "OutfitterNameOutfitDialog", "OutfitterRebuildOutfitDialog" }) do
		if _G[name] then Sk.Try(_G[name]) end
	end
end

-- windows that stand in the 384 x 512 art of the client: what is empty around that art
local SHEET = { -12, -34, -72 }

-- all of these that exist
local function each(names, fn)
	for name in string.gfind(names, "%S+") do
		if _G[name] then fn(_G[name]) end
	end
end
-- every frame whose name begins so
local function named_like(start, fn)
	local next = _G["EnumerateFrames"]
	local frame = next and next()
	while frame do
		local name = frame.GetName and frame:GetName()
		if name and string.find(name, start) then fn(frame, name) end
		frame = next(frame)
	end
end
local function icon(b)
	local st = _G["ShaguTweaks"]
	if b and st and st.StyleActionButton then pcall(st.StyleActionButton, b, b:GetNormalTexture(), true) end
end

-- damage and threat meters. The plate is their own backdrop, not a frame of ours: they set the
-- levels of what stands in them
LIST["TWThreat"] = function()
	local f = _G["TWTMain"]
	each("TWTMainTitleBG TWTMainBarsBG", hide)
	Sk.Plate(f)
	Sk.Band(f, _G["TWTMainTitleBG"])
	each("TWTMainCloseButton TWTMainTankModeWindowCloseButton", Sk.Cross)
	local tank = _G["TWTMainTankModeWindow"]
	if tank then
		hide(_G["TWTMainTankModeWindowTitleBG"])
		Sk.Plate(tank)
		Sk.Band(tank, _G["TWTMainTankModeWindowTitleBG"])
	end
	local set = _G["TWTMainSettings"]
	hide(_G["TWTMainSettingsTitleBG"])
	Sk.Window(set, { title = _G["TWTMainSettingsTitle"], close = _G["TWTMainSettingsCloseButton"] })
	for i = 1, 3 do
		if _G["TWTMainSettingsTab" .. i] then _G["TWTMainSettingsTab" .. i]:SetBackdrop(nil) end
	end
	Sk.Inside(set)
end

LIST["KLHThreatMeter"] = function()
	each("KLHTM_TitleFrameBackground KLHTM_RaidFrameLine KLHTM_RaidFrameBottomLine KLHTM_SelfFrameLine KLHTM_SelfFrameBottomLine", hide)
	Sk.Plate(_G["KLHTM_Frame"])
	Sk.Band(_G["KLHTM_TitleFrame"])
	local set = _G["KLHTM_OptionsFrame"]
	if set then
		each("KLHTM_OptionsFrameTitleBackground", hide)
		Sk.Plate(set, 0.94)
		if _G["KLHTM_OptionsFrameTitle"] then Sk.Band(_G["KLHTM_OptionsFrameTitle"]) end
		Sk.Inside(set)
	end
end

LIST["SW_Stats"] = function()
	for _, title in ipairs(_G["SW_Registerd_BF_Titles"] or {}) do
		local bar = _G[title]
		local f = bar and bar:GetParent()
		if f and f ~= UIParent then
			if _G[title .. "_Texture"] then hide(_G[title .. "_Texture"]) end
			Sk.Plate(f, f == _G["SW_BarFrame1"] and 0.85 or 0.94)
			Sk.Band(bar)
			Sk.Inside(f)
		end
	end
end

-- its meters are made and painted by one function, also later: ours goes after it
local function dpsmate()
	local set = _G["DPSMateSettings"]
	for _, window in pairs(set and set["windows"] or {}) do
		local name = "DPSMate_" .. (window["name"] or "")
		local edge, head, title, ground = _G[name .. "_Border"], _G[name .. "_Head"], _G[name .. "_Head_Background"], _G[name .. "_ScrollFrame_Background"]
		if edge and head and title and ground then
			edge:SetBackdropBorderColor(0.62, 0.52, 0.32)
			for _, t in ipairs({ title, ground }) do
				_M.SetTexture(t, 0.03, 0.03, 0.03)
				t:SetVertexColor(1, 1, 1)
				t:SetAlpha(0.85)
			end
			Sk.Band(head)
		end
	end
end
local function report(f)
	local name = f:GetName()
	Sk.Window(f, { title = _G[name .. "_Title"], close = _G[name .. "_CloseButton"] or _G[name .. "_Close"] })
	-- its other buttons stood in what is the title bar now
	local mode = _G[name .. "_SwitchMode"]
	if mode then
		mode:ClearAllPoints()
		mode:SetPoint("TOPRIGHT", f, "TOPRIGHT", -14, -28)
	end
	Sk.Inside(f)
	Sk.Edges(f)
end
LIST["DPSMate"] = function()
	local M = _G["DPSMate"]
	local make = M.InitializeFrames
	M.InitializeFrames = function(self)
		make(self)
		pcall(dpsmate)
	end
	dpsmate()
	Sk.Opened(_G["DPSMate_ConfigMenu"], report)
	named_like("^DPSMate_Details", function(f, name)
		if _G[name .. "_Title"] and _G[name .. "_CloseButton"] and f.GetBackdrop and f:GetBackdrop() then Sk.Opened(f, report) end
	end)
end

-- The settings of ShaguDPS, built when they are first opened; its meters are dressed in
-- Integrations.lua. A choice between two arrows becomes a box with ours beside it.
local function choice(f)
	local wide = f.values and true or false
	f:SetBackdrop(nil)
	-- in line with its name
	local point, other, to, x, y = _M.GetPoint(f, 1)
	f:ClearAllPoints()
	f:SetPoint(point, other, to, x, y - 2)
	-- (the texture of the bars lies in the box, the words over it)
	P.Slices(f, "common-dropdown-textholder-c60", { 16, 19, 12, 14 }, "BACKGROUND", { wide and -12 or -8, wide and -12 or -8, 6, 8 })
	f.texture:ClearAllPoints()
	f.texture:SetPoint("TOPLEFT", f, "TOPLEFT", 20, -3)
	f.texture:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -20, 3)
	for way, b in pairs({ left = f.left, right = f.right }) do local b = b;
		Tpl.ClearArt(b)
		b:SetBackdrop(nil)
		_M.SetScript(b, "OnEnter", nil)
		_M.SetScript(b, "OnLeave", nil)
		if b.caption then b.caption:Hide() end
		b:SetWidth(16)
		b:SetHeight(18)
		local art = P.Art(b, "minimal_sliderbar_button_" .. way)
		art:SetPoint("CENTER", b, "CENTER", 0, 0)
		-- as those of our sliders: pale when there is nothing more that way
		local function follow() art:SetAlpha(_M.IsEnabled(b) and _M.IsEnabled(b) ~= 0 and 1 or 0.35) end
		hooksecurefunc(b, "Enable", follow)
		hooksecurefunc(b, "Disable", follow)
		follow()
	end
end
local function meterSettings(f)
	-- the plate of its title, or the bar of its flat theme
	Sk.Strip(f, "ui-dialogbox-header")
	for _, r in ipairs({ _M.GetRegions(f) }) do
		if r:GetObjectType() == "FontString" and string.find(r:GetText() or "", "^ShaguDPS$") then r:SetAlpha(0) end
	end
	hide(f.title)
	if f.caption then f.caption:SetAlpha(0) end
	if f.border then f.border:Hide() end
	local close = f.btnClose or closeOf(f)
	if f.btnClose then
		close:SetBackdrop(nil)
		_M.SetScript(close, "OnEnter", nil)
		_M.SetScript(close, "OnLeave", nil)
		close.caption:Hide()
	end
	local host = Sk.Window(f, { title = "ShaguDPS", close = close, sides = f.btnClose and { 9, 7, 4 } or nil })
	-- the ground of its lines
	local ground = _M.CreateTexture(host, nil, "BORDER")
	_M.SetTexture(ground, 0, 0, 0, 0.35)
	ground:SetPoint("TOPLEFT", host, "TOPLEFT", 7, -25)
	ground:SetPoint("BOTTOMRIGHT", host, "BOTTOMRIGHT", -5, 5)
	Tpl.NineSlice(host, "InsetFrameTemplate", ground, "ARTWORK")
	Sk.Inside(f)
	for _, child in ipairs({ f:GetChildren() }) do
		if child.change and child.left and child.right and child.texture and child.caption then choice(child) end
	end
end
LIST["ShaguDPS"] = function()
	local f = _G["ShaguDPSSettings"]
	if f then Sk.Opened(f, meterSettings) end
end

LIST["SuperMacro"] = function()
	local f = _G["SuperMacroFrame"]
	hide(_G["SuperMacroFramePortrait"])
	_G["SuperMacroFrameMainBackground"]:SetBackdrop(nil)
	Sk.Window(f, { top = -3, title = _G["SuperMacroFrameTitle"], close = _G["SuperMacroFrameCloseButton"], sides = { -3, -32, -72 } })
	Sk.Inside(f)
	Sk.Edges(f)
	local choose = _G["SuperMacroPopupFrame"]
	if choose then
		Sk.Strip(choose, "macropopup")
		Sk.Dialog(choose, { -4, 4, 12 })
		if _G["SuperMacroPopupScrollFrame"] then Sk.Strip(_G["SuperMacroPopupScrollFrame"], "scrollbar") end
		Sk.Inside(choose)
	end
	local set = _G["SuperMacroOptionsFrame"]
	if set then
		Sk.Strip(set, "macroframe-icon", "ui-spellbookpanel")
		Sk.Window(set, { top = -12, title = _G["SuperMacroOptionsTitleText"], close = _G["SuperMacroOptionsCloseButton"], sides = SHEET })
		Sk.Inside(set)
	end
end

-- a conversation: the name in the title bar, the class in the corner, a box to write in
local function conversation(f)
	if f.foreverWindow then return end
	local name = f:GetName()
	local host = Sk.Window(f, { title = _G[name .. "From"], close = _G[name .. "ExitButton"] })
	local class = _G[name .. "ClassIcon"]
	if class then
		class:SetAlpha(0)
		local own, said = _M.CreateTexture(host.metal.container, nil, "OVERLAY"), nil
		own:SetWidth(44)
		own:SetHeight(44)
		own:SetPoint("TOPLEFT", f, "TOPLEFT", -10, 11)
		_M.SetScript(host.metal.container, "OnUpdate", function()
			local file = class:GetTexture()
			if file ~= said then
				said = file
				_M.SetTexture(own, file)
			end
		end)
	end
	local history = _G[name .. "HistoryButton"]
	if history then
		history:SetFrameLevel(host:GetFrameLevel() + 12)
		history:SetWidth(16)
		history:SetHeight(16)
		history:ClearAllPoints()
		history:SetPoint("RIGHT", _G[name .. "ExitButton"], "LEFT", -2, 0)
	end
	local write = _G[name .. "MsgBox"]
	if write then
		local box = CreateFrame("Frame", nil, f)
		box:SetFrameLevel(math.max(0, write:GetFrameLevel() - 1))
		box:SetPoint("TOPLEFT", write, "TOPLEFT", -10, -2)
		box:SetPoint("BOTTOMRIGHT", write, "BOTTOMRIGHT", 2, 6)
		box:EnableMouse(false)
		Sk.Plate(box, 0.6)
	end
	for i = 1, 5 do icon(_G[name .. "ShortcutFrameButton" .. i]) end
	local sure = _G[name .. "IgnoreConfirm"]
	if sure then Sk.Plate(sure, 0.97) end
end
LIST["WIM"] = function()
	local shown = _G["WIM_WindowOnShow"]
	if shown then
		_G["WIM_WindowOnShow"] = function()
			local f = _G["this"]
			shown()
			if f and f.GetName and _G[(f:GetName() or "") .. "MsgBox"] then pcall(conversation, f) end
		end
	end
	named_like("^WIM_msgFrame", function(f, name)
		if _G[name .. "MsgBox"] then conversation(f) end
	end)
	each("WIM_Options WIM_HistoryFrame WIM_Help WIM_Options_AliasWindow WIM_Options_FilterWindow", function(f)
		Sk.Try(f)
		Sk.Edges(f, 6)
	end)
	each("WIM_Icon_ToolTip WIM_ConversationMenu WIM_ToggleWindow", function(f)
		Sk.Plate(f, 0.94)
		Sk.Inside(f)
	end)
	local copy = _G["WIM_urlCopy"]
	if copy then
		Sk.Strip(copy)
		Sk.Window(copy, { top = 4, title = _G["WIM_urlCopyTitleBar"], close = _G["WIM_urlCopyExitButton"], sides = { 0, 20, 26 } })
	end
end

LIST["MyRolePlay"] = function()
	local f, sheet = _G["mrpUniversalFrame"], _G["CharacterFrame"]
	Sk.Strip(f)
	Sk.Window(f, { top = 28, title = "MyRolePlay", sides = { -12, -34, -46 } })
	-- beside our character sheet, in the size of the other addons' windows there
	f:SetScale(1.25)
	f:ClearAllPoints()
	f:SetPoint("TOPLEFT", sheet, "TOPRIGHT", 46 / 1.25 - 12, -28)
	local page = _G["mrpCharacterFrame"]
	if page then
		page:ClearAllPoints()
		page:SetPoint("TOPLEFT", f, "TOPLEFT", 0, 0)
	end
	-- its headers were made for a wider window: the word alone is enough
	each("mrpIdentityFrameTitle mrpAppearanceFrameTitle mrpLoreFrameTitle", hide)
	Sk.Inside(f)
	-- its button lay over the name of the character
	local open = _G["mrpUniversalFrameToggle"]
	if open then
		Sk.Button(open)
		open:SetWidth(88)
		open:SetHeight(18)
		open:SetText("MyRolePlay")
		open:ClearAllPoints()
		open:SetPoint("TOPRIGHT", sheet, "TOPRIGHT", -36, -31)
		open:SetFrameLevel(sheet:GetFrameLevel() + 25)
	end
	each("CharacterSheet1Portrait mrpCharacterSheet1PortraitFrameBorder mrpCharacterSheet1VersionHeader", hide)
	each("mrpCharacterSheet1Main mrpEnterInformation", Sk.Try)
end

LIST["NoteIt"] = function()
	local f = _G["NoteInputFrame"]
	Sk.Strip(f)
	Sk.Window(f, { top = -12, title = _G["NoteInputTitleText"], close = _G["NoteInputFrameCloseButton"], sides = { -10, -32, -30 } })
	Sk.Inside(f)
	Sk.Edges(f)
end

LIST["TurtleRP"] = function()
	local f = _G["TurtleRP_AdminSB"]
	if f then
		Sk.Strip(f, "wizardturtle", "ui-spellbookpanel")
		Sk.Window(f, { top = -12, title = _G["TurtleRP_AdminSB_TitleText"], close = _G["TurtleRP_AdminSB_SpellBookCloseButton"], sides = SHEET })
		Sk.Inside(f)
	end
	f = _G["TurtleRP_DirectoryFrame"]
	if f then
		Sk.Strip(f, "wizardturtle", "ui-classtrainer-", "whoframe-bot")
		Sk.Window(f, { top = -12, title = _G["TurtleRP_DirectoryFrame_TitleText"], close = _G["TurtleRP_DirectoryFrame_CloseButton"], sides = SHEET })
		Sk.Inside(f)
	end
end

LIST["FlightMap"] = function()
	if _G["FlightMapOptionsFrame"] then Sk.Try(_G["FlightMapOptionsFrame"]) end
	-- the time of the flight, as a plain bar of ours
	local bar = _G["FlightMapTimesFrame"]
	if bar then
		each("FlightMapTimesBorder FlightMapTimesFlash", function(t) _M.SetTexture(t, nil) end)
		local rim = CreateFrame("Frame", nil, bar)
		rim:SetPoint("TOPLEFT", bar, "TOPLEFT", -4, 4)
		rim:SetPoint("BOTTOMRIGHT", bar, "BOTTOMRIGHT", 4, -4)
		rim:SetBackdrop({ edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border", edgeSize = 12, insets = { left = 3, right = 3, top = 3, bottom = 3 } })
		rim:SetBackdropBorderColor(0.62, 0.52, 0.32)
	end
end

-- crafty's bar under the profession window has no name; it sets the levels of what is in it, so
-- the plate is its own backdrop. What is searched there is searched in our list as well.
local function crafty(f)
	if f.foreverWindow or not (f.SearchBox and f.MaterialsButton and f.LinkButton) then return end
	Sk.Plate(f, 0.94)
	Sk.Box(f.SearchBox)
	_M.HookScript(f.SearchBox, "OnTextChanged", function()
		local ours, trade = _G["ForeverUITradeSkillSearchBox"], _G["TradeSkillFrame"]
		if ours and trade and trade:IsShown() and ours:GetText() ~= f.SearchBox:GetText() then ours:SetText(f.SearchBox:GetText()) end
	end)
end
LIST["crafty"] = function()
	local next = _G["EnumerateFrames"]
	local frame = next and next()
	while frame do
		if type(frame.SearchBox) == "table" then crafty(frame) end
		frame = next(frame)
	end
end

-- ------------------------------------------------------------------- When

local done = {}
local function named()
	for name, fn in pairs(LIST) do
		if not done[name] and IsAddOnLoaded(name) and Sk.Looks(name) then
			done[name] = true
			-- another version of an addon can lack what is named here
			if SKTEST then fn() else pcall(fn) end
		end
	end
end
local function all()
	local next = _G["EnumerateFrames"]
	if not next then return end
	local frame = next()
	while frame do
		if frame.GetBackdrop and allowed(frame) then pcall(Sk.Try, frame) end
		frame = next(frame)
	end
end

X.Late(function()
	if IsAddOnLoaded("Outfitter") then pcall(outfitterPlace) end
	named()
	all()
	-- what an addon makes later, as soon as it is on the screen
	local fresh, watcher = {}, CreateFrame("Frame")
	local make = _G["CreateFrame"]
	_G["CreateFrame"] = function(kind, name, parent, template)
		local f = make(kind, name, parent, template)
		if name and kind == "Frame" then
			fresh[_len(fresh) + 1] = f
			watcher:Show()
		end
		return f
	end
	watcher:Hide()
	_M.SetScript(watcher, "OnUpdate", function(self)
		local list = fresh
		fresh = {}
		self:Hide()
		for _, f in ipairs(list) do
			if allowed(f) then pcall(Sk.Try, f) end
		end
	end)
	local loader = CreateFrame("Frame")
	_M.RegisterEvent(loader, "ADDON_LOADED")
	_M.SetScript(loader, "OnEvent", function()
		named()
		all()
	end)
	X.Every(0.1, function()
		for i = 1, _len(tabs) do
			if tabs[i]:IsVisible() then followTab(tabs[i]) end
		end
		for i = 1, _len(titled) do
			local t = titled[i]
			if t.host:IsVisible() then follow(t.own, t.title) end
		end
	end)
end)

-- What other addons put into the macro window: a red button beside the one that changes the macro, not
-- over the text
local macros = CreateFrame("Frame")
macros:Hide()
_M.SetScript(macros, "OnUpdate", function(self)
	self:Hide()
	local f = _G["MacroFrame"]
	if not f or not f.foreverSkin and not _G["MacroEditButton"] then return end
	local beside = _G["MacroEditButton"]
	for _, b in ipairs({ f:GetChildren() }) do
		local name = b:GetName() or ""
		local fits = b:GetObjectType() == "Button" and not string.find(name, "^Macro") and not b.foreverDressed
		if fits and (b:GetText() or "") == "" then
			-- a label that is no part of the button
			for _, r in ipairs({ _M.GetRegions(b) }) do
				if r:GetObjectType() == "FontString" and (r:GetText() or "") ~= "" then
					b:SetText(r:GetText())
					r:Hide()
					break
				end
			end
		end
		if fits and (b:GetText() or "") ~= "" then
			b:SetBackdrop(nil)
			pcall(Sk.Button, b)
			b:SetHeight(_M.GetHeight(beside))
			b:SetWidth(math.max(80, (b:GetTextWidth() or 0) + 24))
			b:ClearAllPoints()
			b:SetPoint("LEFT", beside, "RIGHT", 6, 0)
			beside = b
		end
	end
end)
hooksecurefunc("ShowUIPanel", function(frame)
	if frame and frame == _G["MacroFrame"] then macros:Show() end
end)

-- the box over the world map (worldmap-reveal.lua), which the client made
local reveal = CreateFrame("Frame")
_M.RegisterEvent(reveal, "PLAYER_ENTERING_WORLD")
_M.SetScript(reveal, "OnEvent", function(self)
	_M.UnregisterEvent(self, "PLAYER_ENTERING_WORLD")
	local c = _G["shagutweaks_mapreveal_onmap"]
	if c then
		Sk.Check(c)
		c:SetWidth(20)
		c:SetHeight(19)
	end
end)
end)
