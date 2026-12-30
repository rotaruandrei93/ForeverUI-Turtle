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

function Sk.Box(b)
	if b.foreverDressed then return end
	b.foreverDressed = true
	Sk.Strip(b, "common-input-border", "ui-chatinputborder")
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
	local box = CreateFrame("Frame", nil, dd)
	box:SetFrameLevel(dd:GetFrameLevel())
	box:SetPoint("TOPLEFT", left, "TOPLEFT", 17, -18)
	box:SetPoint("BOTTOMRIGHT", right, "BOTTOMRIGHT", -16, 20)
	P.Slices(box, "common-dropdown-textholder-c60", { 16, 19, 12, 14 }, "BACKGROUND", { 8, 8, 7, 9 })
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
			elseif name and _G[name .. "LeftDisabled"] then Sk.Tab(child) end
		elseif kind == "EditBox" then
			for _, t in ipairs(textures(child)) do
				if has(t, "common-input-border") then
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

local function follow(own, title)
	local text = title.GetText and title:GetText()
	if text and text ~= "" and own.said ~= text then
		own.said = text
		own:SetText(text)
	end
end

-- o.top: how far the title bar stands above the addon's frame; o.title: its title, taken over;
-- o.close: its close button; o.sides: how far ours goes beyond the others (left, right, bottom)
function Sk.Window(frame, o)
	if frame.foreverWindow then return frame.foreverWindow end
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
function Sk.Dialog(frame)
	if frame.foreverWindow then return end
	frame:SetBackdrop(nil)
	local host = CreateFrame("Frame", nil, frame)
	host:SetFrameLevel(frame:GetFrameLevel())
	host:SetAllPoints(frame)
	host:EnableMouse(false)
	Tpl.DialogFrame(host)
	frame.foreverWindow = host
end

-- a dark plate with a thin edge: meters and lists
function Sk.Plate(frame, alpha)
	if not frame or frame.foreverWindow then return end
	frame:SetBackdrop({ bgFile = "Interface\\Tooltips\\UI-Tooltip-Background", edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border", tile = true, tileSize = 16,
		edgeSize = 12, insets = { left = 3, right = 3, top = 3, bottom = 3 } })
	frame:SetBackdropColor(0.03, 0.03, 0.03, alpha or 0.85)
	frame:SetBackdropBorderColor(0.62, 0.52, 0.32)
	frame.foreverWindow = frame
end

-- the band of the quest tracker over a title
function Sk.Band(frame, over)
	if not frame or frame.foreverBand then return end
	local band = _M.CreateTexture(frame, nil, "ARTWORK")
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

-- one frame: dressed when it stands in the client's dialog border
function Sk.Try(frame)
	if frame.foreverWindow or frame.foreverTried or frame.foreverKeep or not frame.GetBackdrop then return end
	local name = frame:GetName()
	if not name or ours(name) then return end
	if not string.find(edge(frame), "ui-dialogbox", 1, true) then return end
	frame.foreverTried = true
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

LIST["Outfitter"] = function()
	local f = _G["OutfitterFrame"]
	Sk.Strip(f, "outfitterframe-")
	hide(_G["OutfitterMainFrameButtonBarBackground"])
	Sk.Window(f, { title = _G["OutfitterFrameTitle"], close = _G["OutfitterCloseButton"] })
	Sk.Inside(f)
	local trench = _G["OutfitterMainFrameScrollbarTrench"]
	if trench then Sk.Strip(trench) end
	-- its button in the strip above the statistics
	local open = _G["OutfitterButton"]
	open:ClearAllPoints()
	open:SetPoint("TOPRIGHT", _G["CharacterFrame"], "TOPRIGHT", -4, -30)
	open:SetFrameLevel(_G["CharacterFrame"]:GetFrameLevel() + 25)
	-- beside our character window and its tabs
	f:ClearAllPoints()
	-- (our sheet is a fifth smaller than the windows of other addons)
	f:SetScale(1.25)
	f:SetPoint("TOPLEFT", _G["CharacterFrame"], "TOPRIGHT", 46 / 1.25, 0)
	-- its rows stood against our edge
	local first = _G["OutfitterItem0"]
	local point, other, otherPoint, x, y = _M.GetPoint(first, 1)
	first:SetPoint(point, other, otherPoint, (x or 0) + 6, y or 0)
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
			name:SetWidth(168)
			name:SetJustifyV("MIDDLE")
		end
		local thing = _G["OutfitterItem" .. i .. "CategoryName"]
		if thing and row then
			thing:ClearAllPoints()
			thing:SetPoint("LEFT", row, "LEFT", 27, 0)
			thing:SetJustifyV("MIDDLE")
		end
	end
	-- the name of the outfit on the screen lay over every window
	local plate = _G["OutfitterCurrentOutfit"]
	if plate then plate:SetFrameStrata("LOW") end
	for _, name in ipairs({ "OutfitterNameOutfitDialog", "OutfitterRebuildOutfitDialog" }) do
		if _G[name] then Sk.Try(_G[name]) end
	end
end

-- damage and threat meters
local function meter(frame, title, away)
	if not frame then return end
	for _, name in ipairs(away or {}) do hide(_G[name]) end
	Sk.Plate(frame)
	if title then Sk.Band(title) end
end
LIST["TWThreat"] = function()
	meter(_G["TWTMain"], nil, { "TWTMainTitleBG", "TWTMainBarsBG" })
	if _G["TWTMainTitle"] and _G["TWTMainTitle"].CreateTexture then Sk.Band(_G["TWTMainTitle"]) end
end
LIST["KLHThreatMeter"] = function()
	meter(_G["KLHTM_Frame"], nil, { "KLHTM_RaidFrameLine", "KLHTM_RaidFrameBottomLine", "KLHTM_SelfFrameLine", "KLHTM_SelfFrameBottomLine" })
	local gui = _G["KLHTM_Gui"]
	if type(gui) == "table" and gui.title and gui.title.back then gui.title.back:Hide() end
end
LIST["SW_Stats"] = function()
	for i = 1, 10 do
		if _G["SW_BarFrame" .. i] then Sk.Plate(_G["SW_BarFrame" .. i]) end
	end
end
LIST["SuperMacro"] = function()
	if _G["SuperMacroFrame"] then Sk.Inside(_G["SuperMacroFrame"]) end
end

-- ------------------------------------------------------------------- When

local done = {}
local function named()
	for name, fn in pairs(LIST) do
		if not done[name] and IsAddOnLoaded(name) then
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
		if frame.GetBackdrop then pcall(Sk.Try, frame) end
		frame = next(frame)
	end
end

R.Add("addons", D["In ForeverUI's Look"], nil, {
	{ "check", "skinAddons", D["Forever Look for Other AddOns"], D["Windows of AtlasLoot, Outfitter, TurtleMail, Postal, TrinketMenu, LazyPig and others. Takes effect after /reload."], true },
})

X.Late(function()
	if not R.Get("skinAddons") then return end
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
		for _, f in ipairs(list) do pcall(Sk.Try, f) end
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
	end)
end)
end)
