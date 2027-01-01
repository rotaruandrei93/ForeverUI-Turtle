ForeverUI_File(function() setfenv(1, ForeverUI_Env)
-- What a theme (Skin.lua) does to the client's small windows: questions, the splitter of stacks, the group
-- finder's checks, the tips; and to the buttons their XML gives them, which no function here ever sees.

local ForeverUI = ForeverUI or {}
_G.ForeverUI = ForeverUI

local W, Skin = ForeverUI.ThemeWindows, ForeverUI.Skin

-- everything in these can have buttons of the client's
local WINDOWS = {}
for name in string.gmatch([[StackSplitFrame CoinPickupFrame TutorialFrame LFTRoleCheckFrame LFTGroupReadyFrame LFTGroupReadyStatusFrame
	OptionsFrame SoundOptionsFrame UIOptionsFrame KeyBindingFrame HelpFrame GuildBankFrame GuildInfoFrame GuildMemberDetailFrame
	GuildControlPopupFrame GuildEventLogFrame RaidInfoFrame ReputationDetailFrame CharacterFrame WorldStateScoreFrame ScriptErrors
	QuestFrame GossipFrame ClassTrainerFrame QuestLogFrame FriendsFrame TradeSkillFrame CraftFrame MerchantFrame MailFrame OpenMailFrame TradeFrame
	PetStableFrame PetitionFrame GuildRegistrarFrame TabardFrame DressUpFrame AuctionFrame BankFrame InspectFrame BattlefieldFrame TaxiFrame
	NewTransmogAlertFrame ReadyCheckFrame PetRenamePopup ItemTextFrame MacroFrame MacroPopupFrame LFTFrame QuestTimerFrame GMSurveyFrame
	ArenaQueueFrame ArenaRegistrarFrame ArenaFrameDetailsFrame TransmogFrame
	ShopFrame ShopDressUpFrame BarbershopFrame CustomMerchantFrame AuctionDressUpFrame StationeryPopupFrame]], "%S+") do WINDOWS[_len(WINDOWS) + 1] = name end

-- an edge over the one they have: how wide, and how far inside its line runs
local EDGES = {
	LFTRoleCheckFrame = { 28, 5 }, LFTGroupReadyFrame = { 28, 5 }, LFTGroupReadyStatusFrame = { 28, 5 }, QuestTimerFrame = { 28, 5 },
	GuildInfoFrame = { 28, 5 }, GuildMemberDetailFrame = { 28, 5 }, RaidInfoFrame = { 28, 5 }, ReputationDetailFrame = { 28, 5 },
	ReadyCheckFrame = { 28, 5 }, PetRenamePopup = { 28, 5 }, TutorialFrame = { 22, 2.5 },
}
local CROSSES = { "LFTGroupReadyStatusFrameCloseButton", "GuildInfoCloseButton", "GuildMemberDetailCloseButton", "RaidInfoCloseButton", "ReputationDetailCloseButton" }
local BOXES = { "EditBox", "WideEditBox", "MoneyInputFrameGold", "MoneyInputFrameSilver", "MoneyInputFrameCopper" }

-- Turtle's own windows (its group finder, its wardrobe, its shop) get our frame without a theme too: while one of
-- these is dressed, plainly is true
local plainly = false
local function dressed() return Skin.Has("window") or plainly end
local function always(run)
	return function(a)
		local was = plainly
		plainly = true
		run(a)
		plainly = was
	end
end

-- (what looks well as Turtle made it, and is dressed with a theme only)
local function themed(run)
	return function(a)
		local was = plainly
		plainly = false
		run(a)
		plainly = was
	end
end

local used = false       -- a theme was on since the login: only then there is something to take back

-- a button of three pieces (UIPanelButtonTemplate2): the client gives them their picture anew at each click
local function pieces(b)
	-- (by what it is made of, not by name: the client has two with the same)
	local parts = b.foreverPieces
	if not parts then
		parts = {}
		for _, r in ipairs({ _M.GetRegions(b) }) do
			if r:GetObjectType() == "Texture" and string.find(string.lower(r:GetName() or ""), "[te]$") and string.find(string.lower(r:GetTexture() or ""), "ui-panel-button-", 1, true) then parts[_len(parts) + 1] = r end
		end
		if _len(parts) ~= 3 then return end
		b.foreverPieces = parts
		local function dress()
			for _, t in ipairs(parts) do Skin.Client(t) end
		end
		_M.HookScript(b, "OnMouseDown", dress)
		_M.HookScript(b, "OnMouseUp", dress)
	end
	for _, t in ipairs(parts) do Skin.Client(t) end
end
local function buttonsIn(frame, depth)
	if frame:GetObjectType() == "Button" then
		Skin.Button(frame)
		pieces(frame)
	end
	if depth == 0 then return end
	for _, child in ipairs({ frame:GetChildren() }) do buttonsIn(child, depth - 1) end
end

local edges, inputs = {}, {}
-- (a window that comes to the front does not always take along what was made for it later)
local function above(o, parent)
	local function level() o:SetFrameLevel(parent:GetFrameLevel() + 1) end
	_M.SetScript(o, "OnShow", level)
	level()
	return o
end
local function edge(name, on)
	local f, m = _G[name], EDGES[name]
	if not f or not on and not edges[f] then return end
	edges[f] = edges[f] or above(W.Edged(f), f)
	if on then W.Line(edges[f], f, f, m[1], m[2]) else edges[f]:Hide() end
end

-- where one types in a question: the client's rim gives way to a hollow with the theme's
local function input(box, on)
	local i = box and inputs[box]
	if not box or not on and not i then return end
	if not i then
		i = { old = {} }
		for _, r in ipairs({ _M.GetRegions(box) }) do
			local file = r:GetObjectType() == "Texture" and string.lower(r:GetTexture() or "") or ""
			if string.find(file, "chatinputborder", 1, true) or string.find(file, "common-input-border", 1, true) or string.find(file, "trainer-filterborder", 1, true) then
				i.old[_len(i.old) + 1] = r
				local name = string.lower(r:GetName() or "")
				if string.find(name, "left$") or string.find(file, "left$") then i.left = r
				elseif string.find(name, "right$") or string.find(file, "right$") then i.right = r end
			end
		end
		if not (i.left and i.right) then return end
		inputs[box] = i
		i.edge = above(W.Edged(box), box)
		i.ground = _M.CreateTexture(box, nil, "BACKGROUND")
		i.ground.foreverTheme = true
		_M.SetTexture(i.ground, 0.03, 0.03, 0.03, 0.9)
		-- (the chat's picture is 32 high, its line far inside)
		local file = string.lower(i.left:GetTexture() or "")
		i.wide = string.find(file, "chatinputborder", 1, true) and 1 or nil
		i.low = string.find(file, "filterborder", 1, true) and 1 or nil
		local inside = i.wide and 5 or i.low and 4 or 1
		i.ground:SetPoint("TOPLEFT", i.left, "TOPLEFT", inside, -inside)
		i.ground:SetPoint("BOTTOMRIGHT", i.right, "BOTTOMRIGHT", -inside, inside)
	end
	for _, r in ipairs(i.old) do
		if on then r:Hide() else r:Show() end
	end
	if on then
		W.Line(i.edge, i.left, i.right, i.wide and 13 or i.low and 10 or 11, i.wide and 5 or i.low and 4 or 1.5)
		i.ground:Show()
	else
		i.edge:Hide()
		i.ground:Hide()
	end
end

-- inside the character window and the spellbook: small buttons, resistances, and the paper of the book
local BUTTONS = { "CharacterModelFrameRotateLeftButton", "CharacterModelFrameRotateRightButton", "PetModelFrameRotateLeftButton", "PetModelFrameRotateRightButton",
	"InspectModelRotateLeftButton", "InspectModelRotateRightButton", "InspectModelFrameRotateLeftButton", "InspectModelFrameRotateRightButton", "ForeverUICharacterRightPaneToggle", "ForeverUISpellBookNextPage", "ForeverUISpellBookPrevPage",
	"InboxPrevPageButton", "InboxNextPageButton", "MerchantPrevPageButton", "MerchantNextPageButton" }
local PAPER = { wildwood = { 0.88, 0.97, 0.80 }, crypt = { 0.92, 0.86, 0.82 } }
local function insides()
	for _, name in ipairs(BUTTONS) do W.Over(_G[name], "page") end
	for i = 1, 5 do
		W.Over(_G["MagicResFrame" .. i], "item")
		W.Over(_G["PetMagicResFrame" .. i], "item")
	end
	local pages, c = _G["ForeverUISpellBookPages"], PAPER[Skin.Which("window") or ""] or { 1, 1, 1 }
	for _, side in ipairs(pages and { "left", "right", "singlePage" } or {}) do
		if pages[side] then pages[side]:SetVertexColor(c[1], c[2], c[3]) end
	end
end

-- quests, professions, friends and guild. The pages of parchment and the cards of the professions come out of
-- the atlas: an edge around each, and the paper in the theme's tone
local sheets = {}
local function page(texture, p)
	local on, parent = Skin.Has("window"), p.paper and texture:GetParent() or texture
	if not on and not p.edge then return end
	if not p.edge then
		p.edge = above(W.Edged(parent), parent)
		-- (the page can go without its window)
		if p.paper then
			hooksecurefunc(texture, "Hide", function() p.edge:Hide() end)
			hooksecurefunc(texture, "Show", function() if Skin.Has("window") then p.edge:Show() end end)
		end
	end
	if p.paper then
		local c = PAPER[Skin.Which("window") or ""] or { 1, 1, 1 }
		texture:SetVertexColor(c[1], c[2], c[3])
	end
	-- (beside a quest giver the words begin where the page does)
	if on then W.Line(p.edge, texture, texture, p.paper and 22 or 26, not p.paper and 4 or parent == _G["QuestLogFrame"] and 1.5 or -1.5) else p.edge:Hide() end
	if on and not texture:IsShown() then p.edge:Hide() end
end
-- the brown ground behind the words of the guild
local GROUND = { wildwood = { 0.72, 1, 0.45, 1 }, crypt = { 1, 0.92, 0.88, 1 } }
local grounds = {}
local function ground(texture)
	local c = GROUND[Skin.Which("window") or ""]
	if not c and not texture.foreverGround then return end
	texture.foreverGround = c and true or nil
	_M.SetDesaturated(texture, c and c[4] or nil)
	if c then texture:SetVertexColor(c[1], c[2], c[3]) else texture:SetVertexColor(1, 1, 1) end
end
function W.Ground(texture)
	grounds[texture] = true
	ground(texture)
end
function W.Inner(texture, name)
	if name ~= "questbg-parchment" then return end
	sheets[texture] = sheets[texture] or { paper = true }
	page(texture, sheets[texture])
end
function W.Panel(frame)
	sheets[frame] = sheets[frame] or {}
	page(frame, sheets[frame])
end
-- the light under the friend who is chosen: blue without a theme
local LIGHT = { wildwood = { 0.42, 0.72, 0.22 }, crypt = { 0.70, 0.24, 0.14 } }
local lights = {}
function W.Light(texture, r, g, b)
	lights[texture] = lights[texture] or { r, g, b }
	local c = LIGHT[Skin.Which("window") or ""] or lights[texture]
	texture:SetVertexColor(c[1], c[2], c[3])
end

-- a rim over a picture that is smaller than its button, or lies elsewhere
local function around(b, icon, layer)
	if not (b and icon) then return end
	W.Over(b, "item")
	local t = b.foreverTheme
	if not t then return end
	t:SetDrawLayer(layer or "OVERLAY")
	t:ClearAllPoints()
	t:SetPoint("TOPLEFT", icon, "TOPLEFT", -2, 2)
	t:SetPoint("BOTTOMRIGHT", icon, "BOTTOMRIGHT", 2, -2)
end
-- what a merchant sells (a place without goods has no button), a trainer teaches and a letter brings
local letters, lessons = {}, {}
-- (a lesson's row is made when it is first needed; its ground is a button's own picture)
function W.Lesson(b, icon)
	lessons[b] = icon
	Skin.Button(b)
	around(b, icon)
end
-- the ground behind the name of what a merchant sells
local function labelled(label)
	if not label then return end
	Skin.Client(label)
	ForeverUI.DarkMode.Now(label)
	-- (the client's grey is that of the dark mode by chance, which then gives the bronze below it back)
	if Skin.Has("window") and label:GetVertexColor() and ForeverUI.DarkMode.Bronze(ForeverUI.DarkMode.Below(label)) then
		label:SetVertexColor(0.5, 0.5, 0.5)
		_M.SetDesaturated(label, nil)
	end
end
local function trade()
	for i = 1, 12 do
		local item = _G["MerchantItem" .. i]
		local b = _G["MerchantItem" .. i .. "ItemButton"]
		around(item, b, "ARTWORK")
		around(b, b)
		labelled(_G["MerchantItem" .. i .. "NameFrame"])
	end
	for b, icon in pairs(lessons) do around(b, icon) end
	for _, name in ipairs({ "MerchantBuyBackItemItemButton", "MerchantRepairItemButton", "MerchantRepairAllButton", "SendMailPackageButton",
		"OpenMailLetterButton", "OpenMailPackageButton", "OpenMailMoneyButton" }) do around(_G[name], _G[name]) end
	Skin.Client(_G["MerchantBuyBackItemNameFrame"])
	for i = 1, 7 do
		for _, r in ipairs(_G["MailItem" .. i] and { _M.GetRegions(_G["MailItem" .. i]) } or {}) do Skin.Client(r) end
	end
	-- the paper one writes on, and that of a letter
	local on, c = Skin.Has("window"), PAPER[Skin.Which("window") or ""] or { 1, 1, 1 }
	for _, name in ipairs({ "StationeryBackground", "OpenStationeryBackground" }) do
		local left, right = _G[name .. "Left"], _G[name .. "Right"]
		if left and right and (on or letters[name]) then
			left:SetVertexColor(c[1], c[2], c[3])
			right:SetVertexColor(c[1], c[2], c[3])
			letters[name] = letters[name] or above(W.Edged(left:GetParent()), left:GetParent())
			if on then
				W.Line(letters[name], left, right, 22, 1)
				-- (the paper ends before its picture does)
				letters[name]:SetPoint("BOTTOMRIGHT", right, "BOTTOMRIGHT", -9, -4.5)
			else
				letters[name]:Hide()
			end
		end
	end
end

-- the outline of an item says its quality: the theme's rim in that color, or in its own where there is none
local outlines = {}
local function outline(t, r, g, b)
	local c = outlines[t] or {}
	outlines[t] = c
	c[1], c[2], c[3] = r, g, b
	local on = Skin.Has("slot-rim")
	if not on and not c.file then
		t:SetVertexColor(r, g, b)
		return
	end
	local plain = math.max(r, g, b) - math.min(r, g, b) < 0.1
	-- (where there is a rim around the button already it covers that one)
	local button = t:GetParent()
	local wide = button.foreverTheme and button.foreverTheme ~= true
	local file = on and Skin.Art(wide and (plain and "item" or "item-tint") or plain and "slot-rim" or "slot-tint", wide and button or nil) or nil
	if c.file ~= file then
		if not c.file then c.old = { t:GetTexture(), _M.GetWidth(t), _M.GetHeight(t) } end
		c.file = file
		_M.SetTexture(t, file or c.old[1])
		if wide then
			t:ClearAllPoints()
			if on then
				t:SetPoint("TOPLEFT", button, "TOPLEFT", -2, 2)
				t:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", 2, -2)
			else
				t:SetWidth(c.old[2])
				t:SetHeight(c.old[3])
				t:SetPoint("CENTER", button, "CENTER", 0, 0)
			end
		end
	end
	if on and plain then t:SetVertexColor(1, 1, 1) else t:SetVertexColor(r, g, b) end
end
W.Outline = outline

-- the second portrait of the trade window
local rings = {}
function W.Ring(corner)
	local t = rings[corner]
	if not Skin.Has("portrait") then
		if t then t:Hide() end
		rings[corner] = t or false
		return
	end
	if not t then
		t = _M.CreateTexture(corner:GetParent(), nil, "OVERLAY")
		t.foreverTheme = true
		t:SetWidth(72)
		t:SetHeight(72)
		t:SetPoint("CENTER", corner, "TOPLEFT", 38, -37.5)
		rings[corner] = t
	end
	_M.SetTexture(t, Skin.Art("portrait"))
	t:Show()
end

local COLUMNS = {}
for of, names in pairs({ Browse = "Quality Level Duration HighBidder CurrentBid", Bid = "Quality Level Duration Buyout Status Bid", Auctions = "Quality Duration HighBidder Bid" }) do
	for name in string.gmatch(names, "%S+") do COLUMNS[_len(COLUMNS) + 1] = of .. name .. "Sort" end
end
-- the theme's art has its colors: the tone ShaguTweaks laid over the client's goes, and comes back without it
local function natural(t)
	if not t then return end
	local on = Skin.Has("window")
	if on and not t.foreverTone then
		local r, g, b = ForeverUI.DarkMode.Below(t)
		t.foreverTone = { r or 1, g or 1, b or 1 }
	end
	if not t.foreverTone then return end
	local c = on and { 1, 1, 1 } or t.foreverTone
	t:SetVertexColor(c[1], c[2], c[3])
	if not on then t.foreverTone = nil end
	ForeverUI.DarkMode.Now(t)
end
local function stores()
	for i = 1, 7 do
		for _, side in ipairs({ "TradePlayerItem", "TradeRecipientItem" }) do
			local item, b, name = _G[side .. i], _G[side .. i .. "ItemButton"], _G[side .. i .. "NameFrame"]
			around(item, b, "ARTWORK")
			around(b, b)
			if name then
				Skin.TradeName(name)
				natural(name)
			end
		end
	end
	for _, name in ipairs({ "ForeverUIBagSortButton", "ForeverUIBankSortButton" }) do around(_G[name], _G[name]) end
	for _, name in ipairs(COLUMNS) do
		for _, part in ipairs({ "Left", "Middle", "Right" }) do
			Skin.Client(_G[name .. part])
			natural(_G[name .. part])
		end
	end
	for i = 1, 15 do
		local b = _G["AuctionFilterButton" .. i]
		if b then natural(b:GetNormalTexture()) end
	end
	for corner in pairs(rings) do W.Ring(corner) end
	for t, c in pairs(outlines) do outline(t, c[1], c[2], c[3]) end
end

-- a card: a dark ground with the theme's edge, in the place of what the client draws there
local CARD = { wildwood = { 0.055, 0.075, 0.03 }, crypt = { 0.055, 0.05, 0.05 } }
local cards = {}
local function card(key, parent, edge, inset, lay)
	local on, c = Skin.Has("window"), cards[key]
	if not on then
		if c then c:Hide() end
		return
	end
	if not c then
		c = CreateFrame("Frame", nil, parent)
		c.foreverTheme = true
		c:SetFrameLevel(parent:GetFrameLevel())
		lay(c)
		c.ground = _M.CreateTexture(c, nil, "BACKGROUND")
		c.ground.foreverTheme = true
		c.ground:SetAllPoints(c)
		c.edge = above(W.Edged(c), c)
		cards[key] = c
	end
	local g = CARD[Skin.Which("window") or ""]
	_M.SetTexture(c.ground, g[1], g[2], g[3], 0.75)
	W.Line(c.edge, c, c, edge, inset)
	c:Show()
end
-- what the client drew there goes meanwhile
local gone = {}
local function away(t)
	if not t then return end
	if dressed() then
		if t:IsShown() then
			gone[t] = true
			t:Hide()
		end
	elseif gone[t] then
		gone[t] = nil
		t:Show()
	end
end
local function pictures(frame, file)
	for _, r in ipairs(frame and { _M.GetRegions(frame) } or {}) do
		if gone[r] or r:GetObjectType() == "Texture" and string.find(string.lower(r:GetTexture() or ""), file, 1, true) then away(r) end
	end
end

-- honor: a card for each stretch of time, one on the other, each as high as its words
local function honor(name)
	local page = _G[name]
	if not page then return end
	pictures(page, "ui-character-honor")
	-- (HonorTab.lua lays them out in sections, once the page is needed)
	local sections = ForeverUI.HonorTab.pages[name]
	if not sections then return end
	for time, s in pairs(sections) do local s = s;
		local s = s
		card(name .. time, page, 20, 0, function(c)
			c:SetPoint("TOPLEFT", s, "TOPLEFT", -5, 4)
			c:SetPoint("BOTTOMRIGHT", s, "BOTTOMRIGHT", 5, name == "HonorFrame" and -4 or -1)
		end)
	end
end

-- the rim of a talent in the color the client gives its slot; grey is the theme's own
local function talent(b, slot, r, g, b1)
	if not Skin.Has("item-tint") then return W.Over(b, "item") end
	local plain = math.max(r, g, b1) - math.min(r, g, b1) < 0.1
	around(b, b, "ARTWORK")
	_M.SetTexture(b.foreverTheme, Skin.Art(plain and "item" or "item-tint", b))
	if plain then r, g, b1 = 0.75, 0.75, 0.75 end
	b.foreverTheme:SetVertexColor(r, g, b1)
end
local talents = {}
local function tree()
	for i = 1, 30 do
		local b, slot = _G["TWTalentFrameTalent" .. i], _G["TWTalentFrameTalent" .. i .. "Slot"]
		if b and slot then
			if not talents[slot] then
				talents[slot] = { 0.5, 0.5, 0.5 }
				hooksecurefunc(slot, "SetVertexColor", function(_, r, g, b1)
					-- (ShaguTweaks has one tone for everything, or white)
					if r == 1 and g == 1 and b1 == 1 or ForeverUI.DarkMode.Bronze(r, g, b1) then return end
					local c = talents[slot]
					c[1], c[2], c[3] = r, g, b1
					talent(b, slot, r, g, b1)
				end)
			end
			local c = talents[slot]
			talent(b, slot, c[1], c[2], c[3])
		end
	end
	local scroll = _G["TWTalentFrameScrollFrame"]
	local bar = _G["TWTalentFrameScrollFrameScrollBar"]
	if not (scroll and bar) then return end
	pictures(scroll, "ui-character-scrollbar")
	card("talents", scroll, 11, 0, function(c)
		c:SetPoint("TOPLEFT", bar, "TOPLEFT", -3, 19)
		c:SetPoint("BOTTOMRIGHT", bar, "BOTTOMRIGHT", 3, -19)
	end)
	for _, way in ipairs({ "Up", "Down" }) do
		local b = _G["TWTalentFrameScrollFrameScrollBarScroll" .. way .. "Button"]
		around(b, b)
	end
end

-- the stable, the tabards and the dressing room: a line around what one looks at, rims on its buttons
local views = {}
local rims = {}
local function view(key, parent, first, last, edge, inset)
	local on = Skin.Has("window")
	local rim = rims[key]
	if plainly and not on and not rim and parent and first and last then
		-- without a theme: the thin rim of our insets
		rim = above(CreateFrame("Frame", nil, parent), parent)
		rim:SetPoint("TOPLEFT", first, "TOPLEFT", 0, 0)
		rim:SetPoint("BOTTOMRIGHT", last, "BOTTOMRIGHT", 0, 0)
		ForeverUI.DecorateInset(rim)
		rim.background:Hide()
		rims[key] = rim
	end
	if rim then
		if on then rim:Hide() else rim:Show() end
	end
	if not (parent and first and last) or not on and not views[key] then return end
	views[key] = views[key] or above(W.Edged(parent), parent)
	if on then W.Line(views[key], first, last, edge, inset) else views[key]:Hide() end
end
-- a line in the place of that of a box of the client's (a backdrop)
local function boxed(f)
	if not f then return end
	view(f, f, f, f, 11, 2.5)
	if dressed() then
		-- (it can have got a color since)
		local r, g, b, a = f:GetBackdropBorderColor()
		if not f.foreverRim or (a or 1) > 0 and (r or 0) + (g or 0) + (b or 0) > 0 then f.foreverRim = { r or 1, g or 1, b or 1 } end
		f:SetBackdropBorderColor(0, 0, 0, 0)
	elseif f.foreverRim then
		f:SetBackdropBorderColor(f.foreverRim[1], f.foreverRim[2], f.foreverRim[3], 1)
		f.foreverRim = nil
	end
end
local OUTER = { "TopLeft", "Top", "TopRight", "LeftTop", "LeftBottom", "RightTop", "RightBottom", "BottomLeft", "Bottom", "BottomRight" }
local function looks()
	local scene, info = _G["ForeverUIPetStableScene"], _G["PetStablePetInfo"]
	if scene and info then
		-- (over the model lies what the pet eats, and what holds that)
		view("stable", info:GetParent(), scene, scene, 24, 1)
		around(info, info)
		around(_G["PetStableCurrentPet"], _G["PetStableCurrentPet"])
		for i = 1, 4 do around(_G["PetStableStabledPet" .. i], _G["PetStableStabledPet" .. i]) end
		for _, name in ipairs({ "PetStableModelRotateLeftButton", "PetStableModelRotateRightButton", "ForeverUIPetStableResetButton" }) do W.Over(_G[name], "page") end
	end
	local room = _G["DressUpFrame"]
	local skin = room and room.foreverSkin
	if skin and skin.scene then
		view("dress", skin.scene, skin.scene, skin.scene, 24, 1)
		for _, way in ipairs({ "Left", "Right" }) do W.Over(_G["DressUpModelRotate" .. way .. "Button"], "page") end
	end
	local tabard, outer = _G["TabardFrame"], "TabardFrameOuterFrame"
	local last = _G[outer .. "BottomRight"]
	if tabard and last then
		for _, part in ipairs(OUTER) do away(_G[outer .. part]) end
		view("tabard", tabard, _G[outer .. "TopLeft"], last, 24, 3)
		away(_G["TabardFrameCustomizationBorder"])
		card("tabard", _G["TabardFrameCustomizationFrame"], 24, 0, function(c)
			c:SetPoint("TOPLEFT", _G["TabardFrameCustomization1LeftButton"], "TOPLEFT", -1, 1)
			c:SetPoint("BOTTOMRIGHT", last, "BOTTOMRIGHT", -3, 3)
		end)
		for i = 1, 5 do
			for _, part in ipairs({ "Left", "Middle", "Right" }) do away(_G["TabardFrameCustomization" .. i .. part]) end
			for _, way in ipairs({ "Left", "Right" }) do W.Over(_G["TabardFrameCustomization" .. i .. way .. "Button"], "page") end
		end
		for _, way in ipairs({ "Left", "Right" }) do W.Over(_G["TabardCharacterModelRotate" .. way .. "Button"], "page") end
		local cost = _G["TabardFrameCostFrame"]
		if cost then
			boxed(cost)
		end
	end
end

-- the ground of a small window, below its own words, and the edge around it
local floors = {}
local function floor(f, x1, y1, x2, y2)
	local on, t = dressed(), floors[f]
	if not on and not t then return end
	if not t then
		t = _M.CreateTexture(f, nil, "BACKGROUND")
		t.foreverTheme = true
		t:SetPoint("TOPLEFT", f, "TOPLEFT", x1, y1)
		t:SetPoint("BOTTOMRIGHT", f, "TOPLEFT", x2, y2)
		floors[f] = t
	end
	if on then
		local g = CARD[Skin.Which("window") or ""] or { 0.05, 0.045, 0.04 }
		_M.SetTexture(t, g[1], g[2], g[3], 0.96)
		t:Show()
	else
		t:Hide()
	end
	if on and not Skin.Has("window") and not rims[f] then
		-- without a theme: the metal our questions have
		local rim = above(CreateFrame("Frame", nil, f), f)
		rim:SetPoint("TOPLEFT", t, "TOPLEFT", -5, 5)
		rim:SetPoint("BOTTOMRIGHT", t, "BOTTOMRIGHT", 5, -5)
		ForeverUI.Templates.NineSlice(rim, "Dialog")
		for _, r in ipairs({ _M.GetRegions(rim) }) do ForeverUI.DarkMode.Now(r) end
		rims[f] = rim
	end
	view(f, f, t, t, 32, 2)
end
-- its scroll bar, where the client drew a trough
local function trough(key, scroll)
	local name = scroll and scroll:GetName() .. "ScrollBar"
	local bar = name and _G[name]
	if not bar then return end
	card(key, scroll, 11, 0, function(c)
		c:SetPoint("TOPLEFT", bar, "TOPLEFT", -3, 19)
		c:SetPoint("BOTTOMRIGHT", bar, "BOTTOMRIGHT", 3, -19)
	end)
	for _, way in ipairs({ "Up", "Down" }) do around(_G[name .. "Scroll" .. way .. "Button"], _G[name .. "Scroll" .. way .. "Button"]) end
	if plainly then ForeverUI.Templates.Bar(bar) end
end

-- macros: their places and the pictures to choose from
local function choices()
	for i = 1, 20 do
		local b = _G["MacroPopupButton" .. i]
		if b and (Skin.Has("window") or b.foreverTheme) then around(b, b, "ARTWORK") end
	end
end
local picker
local function macros()
	local f, popup = _G["MacroFrame"], _G["MacroPopupFrame"]
	if not f or not f.foreverSkin then return end
	-- (the light on the chosen one stays over the rim)
	for i = 1, 18 do around(_G["MacroButton" .. i], _G["MacroButton" .. i], "ARTWORK") end
	around(_G["MacroFrameSelectedMacroButton"], _G["MacroFrameSelectedMacroButton"])
	pictures(f, "ui-classtrainer-horizontalbar")
	card("macros", f, 24, 0, function(c)
		c:SetPoint("TOPLEFT", f, "TOPLEFT", 7, -64)
		c:SetPoint("BOTTOMRIGHT", f, "TOPRIGHT", -9, -213)
	end)
	if not popup then return end
	picker(popup)
end
function picker(popup)
	pictures(popup, "macropopup-")
	floor(popup, 7, -6, 291, -291)
	local scroll = _G["MacroPopupScrollFrame"]
	pictures(scroll, "ui-classtrainer-scrollbar")
	trough("macroicons", scroll)
	-- (its pictures are made when it is first opened)
	if not popup.foreverRims then
		popup.foreverRims = true
		_M.HookScript(popup, "OnShow", choices)
	end
	choices()
	input(_G["MacroPopupEditBox"], Skin.Has("window"))
	input(_G["MacroPopupFrameSearchBox"], Skin.Has("window"))
end
picker = always(picker)
local function keys()
	local f = _G["KeyBindingFrame"]
	local skin = f and f.foreverSkin
	if not skin or not skin.inner then return end
	view("keys", skin.container:GetParent(), skin.inner[1], skin.inner[_len(skin.inner)], 26, 2)
	input(_G["KeyBindingFrameSearchBox"], Skin.Has("window"))
end

-- the client's cross in the corner of a frame of ours
local function crossed(b, frame)
	local on = dressed()
	W.Cross(b, on)
	for _, state in ipairs(on and b and { "Normal", "Pushed" } or {}) do
		local t = b["Get" .. state .. "Texture"](b)
		t:ClearAllPoints()
		t:SetWidth(24)
		t:SetHeight(24)
		t:SetPoint("CENTER", frame, "TOPRIGHT", -14, -11)
	end
end

-- a window of the client's with a theme: the frame ours have, one level below it, so that all its words
-- stay above. Its places are counted from the upper left of the client's window.
local frames = {}
local function framed(f, x1, y1, x2, y2, title, round)
	local on, w = dressed(), frames[f]
	if not on then
		if w then w:Hide() end
		return w
	end
	if not w then
		w = CreateFrame("Frame", nil, f)
		frames[f] = w
		w:SetPoint("TOPLEFT", f, "TOPLEFT", x1, y1)
		w:SetPoint("BOTTOMRIGHT", f, "TOPLEFT", x2, y2)
		w:SetFrameLevel(math.max(0, f:GetFrameLevel() - 1))
		if round then
			w.skin = ForeverUI.Templates.PortraitWindow(w, { portrait = round, portraitSide = 60, portraitX = -6, portraitY = 8, title = title })
			w.skin.portrait.foreverTheme = true
			w.skin.portrait:SetVertexColor(1, 1, 1)
		else
			w.skin = ForeverUI.Templates.Window(w, title)
			w.skin.background.foreverTheme = true
			w.skin.stripes:Hide()
		end
		-- (what is clicked comes to the front, and does not always take all of this along)
		_M.SetScript(w, "OnUpdate", function(self)
			if self.foreverEach then self.foreverEach() end
			local level = math.max(0, f:GetFrameLevel() - 1)
			local by = level - self:GetFrameLevel()
			if by == 0 then return end
			local at = {}
			for _, c in ipairs({ self:GetChildren() }) do at[c] = c:GetFrameLevel() end
			self:SetFrameLevel(level)
			for c, was in pairs(at) do c:SetFrameLevel(was + by) end
		end)
	end
	if not round then
		local g = CARD[Skin.Which("window") or ""] or { 0.05, 0.045, 0.04 }
		_M.SetTexture(w.skin.background, g[1] * 1.4, g[2] * 1.4, g[3] * 1.4, 0.96)
	end
	w:Show()
	return w
end
-- a darker field in it, with a line around
local function field(w, key, x1, y1, x2, y2, edge)
	if not w then return end
	w.fields = w.fields or {}
	local t = w.fields[key]
	if not t then
		t = _M.CreateTexture(w, nil, "BORDER")
		t.foreverTheme = true
		_M.SetTexture(t, 0, 0, 0, 0.5)
		t:SetPoint("TOPLEFT", w, "TOPLEFT", x1, y1)
		t:SetPoint("BOTTOMRIGHT", w, "BOTTOMRIGHT", x2, y2)
		w.fields[key] = t
	end
	view(t, w, t, t, edge or 24, 0)
end
local function clear(t)
	if t and (dressed() or t.foreverClear) then
		t.foreverClear = dressed() or nil
		t:SetAlpha(t.foreverClear and 0 or 1)
	end
end

-- one of its places: a ground and a rim of its own
local function place(b)
	if not b then return end
	local on = dressed()
	if on and not b.foreverHole then
		b.foreverHole = _M.CreateTexture(b, nil, "BACKGROUND")
		b.foreverHole.foreverTheme = true
		b.foreverHole:SetPoint("CENTER", b, "CENTER", 0, -1)
	end
	if on then
		-- the client's hollow in the rim of a theme, or the place our bags have
		local themed = Skin.Has("window")
		if themed then
			_M.SetTexture(b.foreverHole, "Interface\\Buttons\\UI-EmptySlot-Disabled")
			b.foreverHole:SetTexCoord(0, 1, 0, 1)
		else
			ForeverUI.SetAtlas(b.foreverHole, "bags-item-slot64", true)
		end
		b.foreverHole:ClearAllPoints()
		b.foreverHole:SetPoint("CENTER", b, "CENTER", 0, themed and -1 or 0)
		b.foreverHole:SetWidth(themed and 64 or _M.GetWidth(b))
		b.foreverHole:SetHeight(themed and 64 or _M.GetHeight(b))
	end
	if b.foreverHole then
		if on then b.foreverHole:Show() else b.foreverHole:Hide() end
	end
	around(b, b, "ARTWORK")
end
-- and what an addon adds to it: a second set of places, and one more button at the side (VaultTemplates.lua)
function W.Templates()
	local more = _G["GuildBankFrameRestockButton"]
	if more then
		pictures(more, "ui-guildbankframe-tab")
		around(more, more, "ARTWORK")
	end
	local set = _G["GuildBankFrameTemplateSlots"]
	if not set then return end
	pictures(set, "ui-guildbankframe-slots")
	for i = 1, 98 do place(_G["GuildBankTemplateSlot" .. i]) end
end
-- the guild's bank: its places lie in one picture, which goes; each gets its own ground and rim
local vault
function vault()
	local f, on = _G["GuildBankFrame"], Skin.Has("window")
	if not f then return end
	local fresh = not frames[f]
	pictures(f, "ui-guildbankframe-")
	field(framed(f, 12, -13, 766, -434, ""), "vault", 10, -49, -11, 53)
	crossed(_G["GuildBankFrameCloseButton"], frames[f])
	for _, name in ipairs({ "TabTitle", "WithdrawalsTitle" }) do
		for _, part in ipairs({ "", "Left", "Right" }) do clear(_G["GuildBankFrame" .. name .. "Background" .. part]) end
	end
	pictures(_G["GuildBankFrameSlots"], "ui-guildbankframe-slots")
	for i = 1, 98 do place(_G["GuildBankFrameItem" .. i]) end
	W.Templates()
	for i = 1, 5 do
		local b = _G["GuildBankFrameGuildTab" .. i]
		pictures(b, "ui-guildbankframe-tab")
		around(b, b, "ARTWORK")
	end
	-- the choice of name and picture for one of its tabs
	local set = _G["GuildBankFrameTabSettings"]
	if set then
		pictures(set, "ui-guildbankframe-tabconfig")
		floor(set, -3, 1, 229, -369)
		crossed(_G["GuildBankFrameTabSettingsCloseButton"], floors[set])
		input(_G["GuildBankFrameTabSettingsTabNameEditBox"], on)
		trough("vaulticons", _G["GuildBankFrameTabSettingsScrollFrame"])
		for i = 1, 30 do around(_G["GuildBankFrameIcon" .. i], _G["GuildBankFrameIcon" .. i], "ARTWORK") end
	end
	if fresh then
		for _, o in ipairs({ f, set }) do
			_M.HookScript(o, "OnShow", function() vault() end)
		end
	end
end

vault = always(vault)
W.Templates = always(W.Templates)

-- help, and the options
local help
function help()
	local f, on = _G["HelpFrame"], Skin.Has("window")
	if f then
		local fresh = not frames[f]
		pictures(f, "\\helpframe-")
		away(_G["HelpFrameHeader"])
		for _, r in ipairs({ _M.GetRegions(f) }) do
			if r:GetObjectType() == "FontString" and r:GetText() and r:GetText() == _G["HELP_FRAME_TITLE"] then away(r) end
		end
		field(framed(f, 7, -7, 593, -497, _G["HELP_FRAME_TITLE"]), "help", 10, -44, -11, 34)
		crossed(_G["HelpFrameCloseButton"], frames[f])
		for _, name in ipairs({ "HelpFrameGMScrollFrame", "HelpFrameOpenTicketScrollFrame" }) do
			pictures(_G[name], "ui-character-scrollbar")
			trough(name, _G[name])
		end
		if fresh then _M.HookScript(f, "OnShow", function() help() end) end
	end
	boxed(_G["TicketStatusFrame"])
	local o = _G["OptionsFrame"]
	if o and o.foreverInset then
		view("options", o, o.foreverInset, o.foreverInset, 26, 2)
		input(_G["OptionsFrameSearchBox"], on)
	end
end
help = always(help)

-- where one signs up for arenas and battlegrounds, where a team is founded, and where clothes change their looks
local function lit(s)
	if not s then return end
	if dressed() then
		if not s.foreverInk then s.foreverInk = { s:GetTextColor() } end
		s:SetTextColor(0.9, 0.88, 0.82)
	elseif s.foreverInk then
		s:SetTextColor(s.foreverInk[1], s.foreverInk[2], s.foreverInk[3])
		s.foreverInk = nil
	end
end
-- a window with a round picture; what it is called lies below our metal, so that says it again
local function portrayed(f, y1, x2, y2, name, picture, unit, cross)
	local fresh = not frames[f]
	local w = framed(f, 16, y1, x2, y2, name:GetText() or "", picture)
	if not w then return end
	if dressed() then
		w.skin.title:SetText(name:GetText() or "")
		if unit then SetPortraitTexture(w.skin.portrait, unit) end
	end
	name:SetAlpha(dressed() and 0 or 1)
	if fresh then hooksecurefunc(name, "SetText", function() w.skin.title:SetText(name:GetText() or "") end) end
	if cross then
		if not w.crossAt then w.crossAt = cross:GetFrameLevel() - f:GetFrameLevel() end
		cross:SetFrameLevel(f:GetFrameLevel() + (dressed() and 22 or w.crossAt))
		crossed(cross, w)
	end
	return w, fresh
end
-- a search box of the client's: its hint in the letters of all else, its cross only when there is something to clear
local function searched(box)
	local cross = _G[box:GetName() .. "ClearButton"]
	if box.foreverSearched or not dressed() then return end
	box.foreverSearched = true
	local label = _G[box:GetName() .. "Label"]
	if label then label:SetFont(STANDARD_TEXT_FONT, 12) end
	box:SetFont(STANDARD_TEXT_FONT, 12)
	if not cross then return end
	local function look()
		if (box:GetText() or "") ~= "" then cross:Show() else cross:Hide() end
	end
	_M.HookScript(box, "OnTextChanged", look)
	look()
end
-- What ClassicAPI puts beside the client's title and places anew with every text: beside ours, over the window
local function beside(b, f, w)
	if not b or not w then return end
	local on = dressed()
	if not b.foreverBeside then
		b.foreverBeside = { level = b:GetFrameLevel() - f:GetFrameLevel(), at = { _M.GetPoint(b, 1) } }
		local set = b.SetPoint
		b.SetPoint = function(self, point, to, other, x, y)
			self.foreverBeside.at = { point, to, other, x, y }
			if w:IsShown() then
				set(self, "LEFT", w.skin.title, "CENTER", (w.skin.title:GetStringWidth() or 0) / 2 + 5, 0)
			else
				set(self, point, to, other, x, y)
			end
		end
	end
	b:SetFrameLevel(f:GetFrameLevel() + (on and 22 or b.foreverBeside.level))
	local at = b.foreverBeside.at
	b:ClearAllPoints()
	if at[1] then b:SetPoint(at[1], at[2], at[3], at[4], at[5]) end
end
local QUEUE = "Interface\\BattlefieldFrame\\UI-Battlefield-Icon"
local contest
function contest()
	local on = dressed()
	for _, name in ipairs({ "ArenaQueueFrame", "BattlefieldFrame" }) do
		local f = _G[name]
		if f and (on or frames[f]) then
			pictures(f, "\\ui-battlefield-")
			local w, fresh = portrayed(f, -13, 351, -438, _G[name .. "FrameLabel"], QUEUE, nil, _G[name .. "CloseButton"])
			field(w, "list", 6, -58, -6, 155)
			field(w, "words", 6, -275, -6, 27)
			lit(_G[name .. "ArenaDescription"])
			lit(_G[name .. "ZoneDescription"])
			if fresh then _M.HookScript(f, "OnShow", function() contest() end) end
		end
	end
	if _G["BattlefieldListScrollFrame"] then
		pictures(_G["BattlefieldListScrollFrame"], "ui-character-scrollbar")
		trough("battles", _G["BattlefieldListScrollFrame"])
		if on then ForeverUI.Templates.Bar(_G["BattlefieldListScrollFrameScrollBar"]) end
	end
	local f = _G["ArenaRegistrarFrame"]
	if f and (on or frames[f]) then
		pictures(f, "ui-questgreeting")
		away(_G["ArenaRegistrarFramePortrait"])
		local w, fresh = portrayed(f, -18, 351, -446, _G["ArenaRegistrarFrameNpcNameText"], QUEUE, "npc", _G["ArenaRegistrarFrameCloseButton"])
		field(w, "words", 6, -58, -6, 30)
		lit(_G["ArenaRegistrarFrameText"])
		input(_G["ArenaRegistrarFrameEditBox"], on)
		if fresh then _M.HookScript(f, "OnShow", function() contest() end) end
	end
end
contest = always(contest)
-- what a battle leaves behind, with a theme only
local function scores()
	boxed(_G["ArenaFrameDetailsFrame"])
	-- the scores of a battleground are in a window of ours
	local score = _G["WorldStateScoreFrame"] and _G["WorldStateScoreFrame"].foreverSkin
	if score then
		view("score", _G["WorldStateScoreFrame"], score.band, score.band, 20, 0)
	end
end

local SLOTS = { "Head", "Shoulder", "Back", "Chest", "Shirt", "Tabard", "Wrist", "Hands", "Waist", "Legs", "Feet", "MainHand", "SecondaryHand", "Ranged" }
-- one of the looks to choose from: the client's ground and glow stay, with a line around
local function look(b)
	if not b.foreverPlace then
		b.foreverPlace = _M.CreateTexture(b, nil, "BACKGROUND")
		b.foreverPlace.foreverTheme = true
		b.foreverPlace:SetPoint("TOPLEFT", b, "TOPLEFT", 0, -5)
		b.foreverPlace:SetPoint("BOTTOMRIGHT", b, "TOPLEFT", 87, -121)
		_M.SetTexture(b.foreverPlace, 0, 0, 0, 0.35)
	end
	if dressed() then b.foreverPlace:Show() else b.foreverPlace:Hide() end
	view(b, b, b.foreverPlace, b.foreverPlace, 20, 0)
end
look = themed(look)
-- its two tabs, drawn as those of our settings: the open one runs into the page below it
local function wardrobeTabs()
	local on = dressed()
	for i, name in ipairs({ "TransmogFrameItemsButton", "TransmogFrameSetsButton" }) do
		local b = _G[name]
		local t = b.foreverTab
		if on and not t then
			t = CreateFrame("Frame", nil, b)
			t:SetFrameLevel(b:GetFrameLevel())
			t:SetPoint("TOPLEFT", _G["TransmogFrame"], "TOPLEFT", 254 + (i - 1) * 83, -47)
			t:SetWidth(81)
			t:SetHeight(27)
			t.draw = ForeverUI.Panel.TabArt(t)
			t.words = _G[name .. "Text"]
			t.at = { _M.GetPoint(t.words, 1) }
			b.foreverTab = t
		end
		if t then
			local chosen = not _M.IsEnabled(b) or _M.IsEnabled(b) == 0
			for _, get in ipairs({ "GetNormalTexture", "GetPushedTexture", "GetDisabledTexture", "GetHighlightTexture" }) do
				local r = b[get] and b[get](b)
				if r then r:SetAlpha(on and 0 or 1) end
			end
			t.words:ClearAllPoints()
			if on then
				t:Show()
				t.draw(chosen)
				t.words:SetPoint("BOTTOM", t, "BOTTOM", 0, chosen and 7 or 5)
			else
				t:Hide()
				t.words:SetPoint(t.at[1], t.at[2], t.at[3], t.at[4], t.at[5])
			end
		end
	end
end
wardrobeTabs = always(wardrobeTabs)
local wardrobe
function wardrobe()
	local f, on = _G["TransmogFrame"], dressed()
	if not f or not on and not frames[f] then return end
	for _, name in ipairs({ "Background1", "Background2", "Portrait", "RaceBackground" }) do away(_G["TransmogFrame" .. name]) end
	local w, fresh = portrayed(f, -14, 733, -502, _G["TransmogFrameTitleText"], QUEUE, "npc", _G["TransmogFrameCloseButton"])
	-- the land behind oneself, of which the client showed what its picture left open
	if not w.land then
		w.land = _M.CreateTexture(w, nil, "BORDER")
		w.land.foreverTheme = true
		w.land:SetPoint("TOPLEFT", f, "TOPLEFT", 23, -109)
		w.land:SetPoint("BOTTOMRIGHT", f, "TOPLEFT", 247, -470)
		w.land:SetTexCoord(5 / 442, 229 / 442, 39 / 442, 400 / 442)
	end
	if on then _M.SetTexture(w.land, _G["TransmogFrameRaceBackground"]:GetTexture()) end
	view("land", w, w.land, w.land, 24, 0)
	field(w, "looks", 236, -59, -7, 7)
	field(w, "coins", 7, -460, -628, 8, 10)
	input(_G["TransmogFrameSearch"], Skin.Has("window"))
	searched(_G["TransmogFrameSearch"])
	if fresh then
		-- the coins inside their field, the button from there to the end of the picture above; the chosen outfit from the left
		local coin, count, apply = _G["TransmogFrameCurrencyIcon"], _G["TransmogFrameCurrencyText"], _G["TransmogFrameApplyButton"]
		coin:ClearAllPoints()
		coin:SetPoint("LEFT", f, "TOPLEFT", 29, -484)
		count:ClearAllPoints()
		count:SetPoint("LEFT", f, "TOPLEFT", 45, -484)
		count:SetWidth(58)
		apply:ClearAllPoints()
		apply:SetPoint("RIGHT", f, "TOPLEFT", 247, -484)
		apply:SetWidth(134)
		_G["TransmogFrameOutfitsText"]:SetJustifyH("LEFT")
		hooksecurefunc("Transmog_SwitchTab", wardrobeTabs)
	end
	wardrobeTabs()
	for _, slot in ipairs(SLOTS) do
		local b = _G[slot .. "Slot"]
		if b and b:GetParent() == f then
			if Skin.Has("window") or gone[_G[slot .. "SlotBorder"]] then
				local was = plainly
				plainly = false
				away(_G[slot .. "SlotBorder"])
				plainly = was
			end
			around(b, _G[slot .. "SlotItemIcon"], "BORDER")
		end
	end
	for _, name in ipairs({ "TransmogFrameLeftArrow", "TransmogFrameRightArrow" }) do W.Over(_G[name], "page") end
	local i = 1
	while _G["TransmogLook" .. i .. "Button"] do
		look(_G["TransmogLook" .. i .. "Button"])
		i = i + 1
	end
	if fresh then
		w.known = i
		-- (the client makes them when it first has so many to show)
		w.foreverEach = function()
			local b = _G["TransmogLook" .. w.known .. "Button"]
			if b then
				look(b)
				w.known = w.known + 1
			end
		end
		_M.HookScript(f, "OnShow", function() wardrobe() end)
	end
	-- (what it says at first was wider than the room it had, and lost its end)
	local words, none = _G["TransmogFrameInstructions"], _G["TransmogFrameNoTransmogs"]
	for t, y in pairs({ [words] = -431, [none] = -267 }) do
		t:ClearAllPoints()
		t:SetWidth(452)
		t:SetPoint("CENTER", f, "TOPLEFT", 489, y)
	end
end
wardrobe = always(wardrobe)

-- the rest: Turtle's shop, its barber and the merchants who want tokens, enchanting, and small windows
local function again(f, fresh, run)
	if fresh then _M.HookScript(f, "OnShow", function() run() end) end
end
-- a kind of goods in the shop: our own ground in the place of the client's
local function kind(b)
	clear(b:GetNormalTexture())
	if not b.foreverPlace then
		b.foreverPlace = _M.CreateTexture(b, nil, "BACKGROUND")
		b.foreverPlace.foreverTheme = true
		b.foreverPlace:SetPoint("TOPLEFT", b, "TOPLEFT", 2, -2)
		b.foreverPlace:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -2, 2)
		_M.SetTexture(b.foreverPlace, 0, 0, 0, 0.45)
	end
	if dressed() then b.foreverPlace:Show() else b.foreverPlace:Hide() end
	view(b, b, b.foreverPlace, b.foreverPlace, 12, 0)
end
kind = themed(kind)
local shop, others
-- where one tries on what it sells: our dressing room's scenery in the place of the client's frame
local fitting = always(function()
	local room = _G["ShopDressUpFrame"]
	if room then
		away(_G["ShopDressUpBackground"])
		away(_G["ShopDressUpBorder"])
		floor(room, 0, 10, 278, -409)
		if not room.foreverScene then
			room.foreverScene = {}
			for i, part in ipairs({ { 1, 10, -314, 255 / 256 }, { 3, -314, -409, 0.58 } }) do
				local t = _M.CreateTexture(room, nil, "BORDER")
				t.foreverTheme = true
				_M.SetTexture(t, DressUpTexturePath() .. part[1])
				t:SetTexCoord(0, 0.86, 0, part[4])
				t:SetPoint("TOPLEFT", room, "TOPLEFT", 0, part[2])
				t:SetPoint("BOTTOMRIGHT", room, "TOPLEFT", 278, part[3])
				room.foreverScene[i] = t
			end
		end
		crossed(_G["ShopDressUpFrameCloseButton"], floors[room])
	end
end)
function shop()
	local f, on = _G["ShopFrame"], dressed()
	if not f or not on and not frames[f] then return end
	local fresh = not frames[f]
	for _, name in ipairs({ "Background1", "Background2", "Portrait" }) do away(_G["ShopFrame" .. name]) end
	local name = _G["ShopFrameTitleText"]
	local w = portrayed(f, -13, 697, -456, name, QUEUE, nil, _G["ShopFrameCloseButton"])
	-- (the client's round picture is painted into its ground: the crate its button at the minimap has)
	SetPortraitToTexture(w.skin.portrait, "Interface\\Icons\\INV_Crate_03")
	-- (how tall the client's window and its list are changes with its versions: ours goes by them)
	local list, bar = _G["ShopFrameCategoriesScrollFrame"], _G["ShopFrameCategoriesScrollFrameScrollBar"]
	local top, foot = f:GetTop(), _G["ShopFramePreviousButton"]:GetBottom()
	local tall = math.max(_M.GetHeight(f), 109 + _M.GetHeight(list), top and foot and top - foot + 36 or 0)
	w:SetPoint("BOTTOMRIGHT", f, "TOPLEFT", 697, 4 - tall)
	local under = math.max(8, tall - 82 - _M.GetHeight(list))
	field(w, "kinds", 7, -57, -469, under)
	field(w, "goods", 216, -57, -7, 56)
	w.fields.kinds:SetPoint("BOTTOMRIGHT", w, "BOTTOMRIGHT", -469, under)
	-- the goods fill the room there is
	local k = on and math.max(1, (tall - 130) / 332) or 1
	for i = 1, 8 do
		local b = _G["ShopFrameEntryFrame" .. i]
		if b then
			b:SetHeight(166 * k)
			for _, t in ipairs({ b:GetNormalTexture(), b:GetPushedTexture(), b:GetHighlightTexture() }) do t:SetHeight(200 * k) end
		end
	end
	input(_G["ShopFrameSearchBox"], Skin.Has("window"))
	trough("shop", list)
	if on then
		searched(_G["ShopFrameSearchBox"])
		ForeverUI.Templates.Bar(bar)
		-- (the round pictures of the kinds stood on the line around them)
		list:SetPoint("TOPLEFT", f, "TOPLEFT", 26, -74)
		-- (the slim bar lies in the middle of its frame: the list runs on into the free half)
		-- (not in a theme, whose bar has a frame of its own there)
		local MORE = Skin.Has("window") and 0 or 8
		list:SetWidth(181 + MORE)
		_G["ShopFrameCategoriesScrollFrameChild"]:SetWidth(181 + MORE)
		bar:ClearAllPoints()
		bar:SetPoint("TOPLEFT", list, "TOPRIGHT", 3 - MORE, -16)
		bar:SetPoint("BOTTOMLEFT", list, "BOTTOMRIGHT", 3 - MORE, 16)
	end
	for i = 1, 8 do
		local b = _G["ShopFrameEntryFrame" .. i]
		if b and Skin.Has("window") then view(b, b, b, b, 20, 2) elseif views[b] then views[b]:Hide() end
	end
	for _, name in ipairs({ "ShopFramePreviousButton", "ShopFrameNextButton" }) do W.Over(_G[name], "page") end
	local kinds = _G["ShopFrameCategoriesScrollFrameChild"]
	for _, b in ipairs({ kinds:GetChildren() }) do
		if b:GetObjectType() == "Button" then
			kind(b)
			-- as far as the scroll bar; the ones below another start further in
			local _, _, _, x = _M.GetPoint(b, 1)
			b.foreverWide = b.foreverWide or _M.GetWidth(b)
			b:SetWidth(on and _M.GetWidth(list) - (x or 2) or b.foreverWide)
		end
	end
	w.known = kinds:GetNumChildren()
	-- (the server names them when the shop is first opened)
	w.foreverEach = function()
		if kinds:GetNumChildren() ~= w.known then shop() end
		-- (nothing to scroll: no handle)
		local _, most = bar:GetMinMaxValues()
		for _, t in ipairs(bar.foreverBar and bar.foreverBar.cursor or {}) do
			if (most or 0) > 0 then t:Show() else t:Hide() end
		end
	end
	fitting()
	if fresh then _M.HookScript(f, "OnShow", function() shop() end) end
end
shop = always(shop)

-- The small map of a battleground, as faint as one has made it: a window as small as it, whose title bar is
-- what one drags and clicks with the right button. That was a tab which came with the mouse.
local battlemap = always(function()
	local f, tab = _G["BattlefieldMinimap"], _G["BattlefieldMinimapTab"]
	if not f or not tab then return end
	local cross, fresh = _G["BattlefieldMinimapCloseButton"], not frames[f]
	away(_G["BattlefieldMinimapBackground"])
	away(_G["BattlefieldMinimapCorner"])
	-- (the pictures of a map end before its 225 by 150)
	local w = framed(f, -8, 26, 227, -153, tab:GetText())
	field(w, "map", 7, -25, -7, 6, 20)
	crossed(cross, w)
	if not fresh then return end
	cross:ClearAllPoints()
	cross:SetPoint("CENTER", w, "TOPRIGHT", -14, -11)
	for _, r in ipairs({ _M.GetRegions(tab) }) do r:SetAlpha(0) end
	-- a map is 1002 by 668 of its twelve pictures' 1024 by 768: the last column and row end with it, not on the frame
	for i = 1, 12 do
		local t = _G["BattlefieldMinimap" .. i]
		local x, y = math.mod(i, 4) == 0 and 234 / 256 or 1, i > 8 and 156 / 256 or 1
		t:SetWidth(56 * x)
		t:SetHeight(56 * y)
		t:SetTexCoord(0, x, 0, y)
	end
	local function sit()
		cross:SetFrameLevel(w:GetFrameLevel() + 14)
		-- the tab stays where the client keeps it, 5 above the map, and takes the mouse over the title bar
		local by = _M.GetEffectiveScale(f) / _M.GetEffectiveScale(tab)
		tab:SetHitRectInsets(-8 * by, _M.GetWidth(tab) - 200 * by, _M.GetHeight(tab) + 5 - 26 * by, -5)
	end
	local function fade()
		local alpha = _G["BattlefieldMinimapBackground"]:GetAlpha()
		-- (never so faint that one does not find it with the mouse)
		if alpha < 0.4 and MouseIsOver(w) then alpha = 0.4 end
		if math.abs(w:GetAlpha() - alpha) > 0.01 then w:SetAlpha(alpha) end
	end
	w.foreverEach = fade
	_M.HookScript(f, "OnShow", sit)
	sit()
	fade()
end)
function others()
	local on = dressed()
	-- merchants whose goods cost tokens
	local f = _G["CustomMerchantFrame"]
	if f and (on or frames[f]) then
		pictures(f, "\\ui-merchant-")
		away(_G["CustomMerchantFramePortrait"])
		local w, fresh = portrayed(f, -13, 351, -411, _G["CustomMerchantNameText"], QUEUE, "npc", _G["CustomMerchantFrameCloseButton"])
		field(w, "goods", 6, -57, -6, 80)
		field(w, "pages", 6, -319, -6, 27)
		for i = 1, 10 do
			local item, b = _G["CustomMerchantItem" .. i], _G["CustomMerchantItem" .. i .. "ItemButton"]
			around(item, b, "ARTWORK")
			around(b, b)
			labelled(_G["CustomMerchantItem" .. i .. "NameFrame"])
		end
		for _, name in ipairs({ "CustomMerchantPrevPageButton", "CustomMerchantNextPageButton" }) do W.Over(_G[name], "page") end
		again(f, fresh, others)
	end
	-- enchanting, and what a pet learns
	f = _G["CraftFrame"]
	if f and (on or frames[f]) then
		pictures(f, "\\tw-tradeskill-")
		away(_G["CraftFramePortrait"])
		for _, name in ipairs({ "CraftExpandTabLeft", "CraftExpandTabMiddle", "CraftExpandTabRight", "CraftDetailScrollFrameTop", "CraftDetailScrollFrameBottom" }) do clear(_G[name]) end
		pictures(_G["CraftListScrollFrame"], "ui-classtrainer-scrollbar")
		local w, fresh = portrayed(f, -13, 689, -438, _G["CraftFrameTitleText"], QUEUE, "player", _G["CraftFrameCloseButton"])
		beside(_G["CraftFrameLinkButton"], f, w)
		beside(_G["CraftFrameLinkNameButton"], f, w)
		field(w, "list", 6, -81, -335, 32)
		field(w, "craft", 340, -81, -6, 32)
		boxed(_G["CraftRankFrameBorder"])
		-- (the client's list of reagents reaches below the window)
		_G["CraftDetailScrollFrame"]:SetHeight(on and 290 or 400)
		_G["CraftDetailScrollFrame"]:SetPoint("TOPRIGHT", f, "TOPRIGHT", on and -112 or -100, -110)
		-- (19 lines of 16)
		_G["CraftListScrollFrame"]:SetHeight(304)
		trough("crafts", _G["CraftListScrollFrame"])
		trough("craft", _G["CraftDetailScrollFrame"])
		input(_G["CraftFrameSearchBox"], on)
		around(_G["CraftIcon"], _G["CraftIcon"])
		for i = 1, 8 do around(_G["CraftReagent" .. i], _G["CraftReagent" .. i .. "IconTexture"]) end
		again(f, fresh, others)
	end
	-- what one tries on in the auction house
	f = _G["AuctionDressUpFrame"]
	if f and (on or floors[f]) then
		local fresh = not floors[f]
		pictures(f, "auctionhousedressupframe-")
		pictures(_G["AuctionDressUpFrameCloseButton"], "auctionhousedressupframe-")
		floor(f, 2, -11, 179, -382)
		crossed(_G["AuctionDressUpFrameCloseButton"], floors[f])
		for _, side in ipairs({ "Left", "Right" }) do W.Over(_G["AuctionDressUpModelRotate" .. side .. "Button"], "page") end
		again(f, fresh, others)
	end
	f = _G["StationeryPopupFrame"]
	if f and (on or floors[f]) then
		local fresh = not floors[f]
		pictures(f, "mailpopup-")
		pictures(_G["StationeryPopupScrollFrame"], "ui-classtrainer-scrollbar")
		floor(f, 6, -6, 214, -291)
		-- (our mail window is as wide as it looks, the client's was not)
		f:ClearAllPoints()
		f:SetPoint("TOPLEFT", _G["MailFrame"], "TOPRIGHT", 2, -34)
		trough("papers", _G["StationeryPopupScrollFrame"])
		for i = 1, 5 do around(_G["StationeryPopupButton" .. i], _G["StationeryPopupButton" .. i], "ARTWORK") end
		again(f, fresh, others)
	end
	-- the barber
	f = _G["BarbershopFrame"]
	if f and (on or floors[f]) then
		local fresh = not floors[f]
		pictures(f, "ui-barbershop")
		pictures(_G["BarbershopFrameMoneyFrame"], "ui-moneyframe-border")
		floor(f, 24, -56, 244, -278)
		for i = 1, 3 do
			for _, way in ipairs({ "Prev", "Next" }) do W.Over(_G["BarbershopFrameSelector" .. i .. way], "page") end
		end
		again(f, fresh, others)
	end
	-- what a game master would like to know
	f = _G["GMSurveyFrame"]
	if f and (on or frames[f]) then
		local fresh = not frames[f]
		pictures(f, "\\helpframe-")
		away(_G["GMSurveyHeader"])
		local w = framed(f, 7, -7, 598, -547, _G["GMSURVEY_TITLE"])
		field(w, "questions", 10, -44, -11, 34)
		crossed(_G["GMSurveyCloseButton"], w)
		pictures(_G["GMSurveyScrollFrame"], "ui-character-scrollbar")
		trough("survey", _G["GMSurveyScrollFrame"])
		trough("comment", _G["GMSurveyCommentScrollFrame"])
		for i = 1, 10 do boxed(_G["GMSurveyQuestion" .. i]) end
		boxed(_G["GMSurveyCommentFrame"])
		again(f, fresh, others)
	end
	battlemap()
end
others = always(others)

-- the group finder is Turtle's, one picture with holes in it: with a theme it gets the frame our windows have
local finder
local LFT = "Interface\\FrameXML\\LFT\\images\\"
local finding
-- one's own group
local founding = always(function()
	local new = _G["LFTNewGroupFrame"]
	if new then
		pictures(new, "newgroupframe")
		floor(new, 2, -4, 287, -353)
		boxed(_G["LFTNewGroupTitleBackground"])
		boxed(_G["LFTNewGroupDescriptionBackground"])
		for i = 1, 3 do input(_G["LFTNewGroupRole" .. i .. "EditBox"], Skin.Has("window")) end
	end
end)
-- The two pages: that of the dungeons has no line for the search, and its list begins where that would be
local function seat()
	local f, scroll, queue = _G["LFTFrame"], _G["LFTFrameScrollFrame"], _G["LFTFrameMainButton"]
	if not finder or not scroll or not queue then return end
	local bar = _G["LFTFrameScrollFrameScrollBar"]
	queue = queue:IsShown() and dressed()
	local top = queue and -127 or -157
	finder.wall:SetPoint("TOPLEFT", f, "TOPLEFT", 22, top)
	local i = 1
	while _G["LFTFrameInstanceEntry" .. i] do
		local b = _G["LFTFrameInstanceEntry" .. i]
		b:ClearAllPoints()
		b:SetPoint("TOPLEFT", f, "TOPLEFT", queue and 27 or 25, queue and -131 - 23 * (i - 1) or -157 - 21 * (i - 1))
		-- (the first rows stand above what the wheel reaches)
		if i < 3 and not b.foreverWheel then
			b.foreverWheel = true
			b:EnableMouseWheel(true)
			_M.SetScript(b, "OnMouseWheel", function(self, way) bar:SetValue(bar:GetValue() - way * _M.GetHeight(bar) / 2) end)
		end
		i = i + 1
	end
	if not dressed() then return end
	bar:ClearAllPoints()
	bar:SetPoint("TOPLEFT", f, "TOPLEFT", 325, top - 15)
	bar:SetPoint("BOTTOMLEFT", f, "TOPLEFT", 325, -394)
	-- (nothing to scroll: no handle)
	local v, thumb = bar.foreverBar, bar:GetThumbTexture()
	for _, t in ipairs(v and v.cursor or {}) do
		if thumb:IsShown() then t:Show() else t:Hide() end
	end
end
seat = always(seat)
function finding()
	local f, on = _G["LFTFrame"], dressed()
	if not f or not on and not finder then return end
	pictures(f, "\\lft\\images\\")
	for _, r in ipairs({ _M.GetRegions(f) }) do
		if r:GetObjectType() == "FontString" and r:GetText() and r:GetText() == _G["LFT_MINIMAP_TOOLTIP_LINE_1"] then away(r) end
	end
	away(f.stTitleBar)
	local scroll, warning = _G["LFTFrameScrollFrame"], _G["LFTFrameWarningText"]
	if not finder then
		local w = CreateFrame("Frame", nil, f)
		finder = w
		w:SetPoint("TOPLEFT", f, "TOPLEFT", 16, -14)
		w:SetPoint("BOTTOMRIGHT", f, "TOPLEFT", 351, -437)
		w:SetFrameLevel(f:GetFrameLevel())
		ForeverUI.Templates.PortraitWindow(w, { portrait = LFT .. "ui-lfg-portrait", portraitSide = 60, portraitX = -6, portraitY = 8, title = _G["LFT_MINIMAP_TOOLTIP_LINE_1"] })
		-- (over the ground of the window, below what stands on it)
		w.roles = _M.CreateTexture(w, nil, "BORDER")
		w.roles.foreverTheme = true
		w.roles:SetPoint("TOPLEFT", f, "TOPLEFT", 23, -40)
		w.roles:SetPoint("BOTTOMRIGHT", f, "TOPLEFT", 345, -122)
		w.wall = _M.CreateTexture(w, nil, "BORDER")
		w.wall.foreverTheme = true
		_M.SetTexture(w.wall, LFT .. "ui-lfg-background-dungeonwall")
		w.wall:SetTexCoord(0, 300 / 512, 0, 1)
		w.wall:SetPoint("TOPLEFT", f, "TOPLEFT", 22, -157)
		w.wall:SetPoint("BOTTOMRIGHT", f, "TOPLEFT", 321, -409)
		-- what the client says in the middle of the list lies in the window itself
		w.words = CreateFrame("Frame", nil, w)
		w.words:SetAllPoints(w)
		w.words:SetFrameLevel(f:GetFrameLevel() + 2)
		if warning then
			w.said = _M.CreateFontString(w.words, nil, "OVERLAY", "GameFontNormal")
			w.said:SetTextColor(1, 1, 1)
			w.said:SetAllPoints(warning)
			hooksecurefunc(warning, "SetText", function() w.said:SetText(warning:GetText() or "") end)
		end
		-- (ShaguTweaks gives title and boxes their tone some time after the login)
		for _, name in ipairs({ "LFTFrame", "LFTNewGroupFrame" }) do
			if _G[name] then _M.HookScript(_G[name], "OnShow", function() finding() end) end
		end
		-- the bar of the other windows; the buttons in line with the list; what is chosen from the left
		if on then
			ForeverUI.Templates.Bar(_G["LFTFrameScrollFrameScrollBar"])
			_G["LFTFrameNewGroupButton"]:ClearAllPoints()
			_G["LFTFrameNewGroupButton"]:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 22, 80)
			for _, name in ipairs({ "LFTFrameMainButton", "LFTFrameSendMessageButton" }) do
				_G[name]:ClearAllPoints()
				_G[name]:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -39, 80)
			end
			_G["LFTFrameDropDownText"]:SetJustifyH("LEFT")
		end
		for _, name in ipairs({ "LFT_Tab_OnClick", "LFT_UpdateGroupsList", "LFT_UpdateInstances" }) do
			if _G[name] then hooksecurefunc(name, function() seat() end) end
		end
		-- the cross of the client over the metal
		for _, b in ipairs({ f:GetChildren() }) do
			local t = b:GetObjectType() == "Button" and not b:GetName() and b:GetNormalTexture()
			if t and string.find(string.lower(t:GetTexture() or ""), "minimizebutton-up", 1, true) then
				w.cross = b
				b:SetFrameLevel(f:GetFrameLevel() + 22)
			end
		end
	end
	if on then finder:Show() else finder:Hide() end
	crossed(finder.cross, finder)
	if warning then
		warning:SetAlpha(on and 0 or 1)
		finder.said:SetText(warning:GetText() or "")
	end
	if on then
		local g = CARD[Skin.Which("window") or ""] or { 0, 0, 0 }
		_M.SetTexture(finder.roles, g[1], g[2], g[3], 0.75)
		local c = PAPER[Skin.Which("window") or ""] or { 1, 1, 1 }
		finder.wall:SetVertexColor(c[1] * 0.9, c[2] * 0.9, c[3] * 0.9)
	end
	view("roles", finder.words, finder.roles, finder.roles, 24, 0)
	view("wall", finder.words, finder.wall, finder.wall, 24, 0)
	trough("finder", scroll)
	W.Over(_G["LFTFrameRefreshButton"], "page")
	founding()
	input(_G["LFTFrameSearch"], Skin.Has("window"))
	if _G["LFTFrameSearch"] then searched(_G["LFTFrameSearch"]) end
	seat()
end
finding = always(finding)

-- the page of a map in the tone the others have
local maps = {}
function W.Chart(texture)
	maps[texture] = true
	local c = PAPER[Skin.Which("window") or ""]
	if c or texture.foreverMap then texture:SetVertexColor(unpack(c or { 1, 1, 1 })) end
	texture.foreverMap = c and true or nil
end

-- (the page of honor is laid out when it is first opened)
local SMALLTABS = { "HonorFrameTab1", "HonorFrameTab2", "ArenaFrameTab1", "ArenaFrameTab2", "TWTalentFrameTab1", "TWTalentFrameTab2", "TWTalentFrameTab3" }
function W.Pages()
	if not Skin.Has("window") and not used then return end
	honor("HonorFrame")
	honor("InspectHonorFrame")
	for _, name in ipairs({ "ArenaFrame", "InspectArenaFrame" }) do
		for i = 1, 3 do
			local team = _G[name .. "Team" .. i]
			if team then
				for _, part in ipairs({ "Top", "Left", "Right", "Bottom", "Background" }) do away(_G[name .. "Team" .. i .. part]) end
				card(name .. i, team, 24, 0, function(c)
					c:SetPoint("TOPLEFT", team, "TOPLEFT", 5, -7)
					c:SetPoint("BOTTOMRIGHT", team, "BOTTOMRIGHT", -5, 0)
				end)
			end
		end
	end
	for _, name in ipairs(SMALLTABS) do
		for _, part in ipairs({ "Left", "Middle", "Right" }) do
			for _, state in ipairs({ "", "Disabled" }) do
				local t = _G[name .. part .. state]
				Skin.Client(t)
				natural(t)
			end
		end
	end
	tree()
	looks()
	macros()
	keys()
	finding()
	vault()
	help()
	contest()
	scores()
	wardrobe()
	shop()
	others()
	for texture in pairs(maps) do W.Chart(texture) end
end

-- the pictures of what a quest gives or wants, and what a recipe needs
local function icons()
	for _, kind in ipairs({ "QuestLogItem", "QuestDetailItem", "QuestRewardItem", "QuestProgressItem", "ForeverUITradeSkillReagent" }) do
		for i = 1, 10 do
			local b = _G[kind .. i]
			local icon = b and (_G[kind .. i .. "IconTexture"] or b.icon)
			if icon then
				-- (a colored outline of what it is worth lies over it)
				around(b, icon, kind == "ForeverUITradeSkillReagent" and "ARTWORK" or nil)
			end
		end
	end
end

-- what the client opens and shuts its groups with gets its picture anew each time
local function folds()
	if not Skin.Which() then return end
	Skin.Button(_G["QuestLogCollapseAllButton"])
	for i = 1, _G["QUESTS_DISPLAYED"] or 6 do
		if _G["QuestLogTitle" .. i] then Skin.Button(_G["QuestLogTitle" .. i]) end
	end
	for i = 1, 14 do
		if _G["ClassTrainerSkill" .. i] then Skin.Button(_G["ClassTrainerSkill" .. i]) end
	end
	if _G["ClassTrainerCollapseAllButton"] then Skin.Button(_G["ClassTrainerCollapseAllButton"]) end
end
local folding = {}
local function lists()
	for _, name in ipairs({ "QuestLog_Update", "ClassTrainerFrame_Update" }) do
		if _G[name] and not folding[name] then
			folding[name] = true
			hooksecurefunc(name, folds)
		end
	end
	folds()
	icons()
	trade()
	stores()
	W.Pages()
	for texture, p in pairs(sheets) do page(texture, p) end
	for texture, c in pairs(lights) do W.Light(texture, c[1], c[2], c[3]) end
	for texture in pairs(grounds) do ground(texture) end
	for _, name in ipairs({ "roster", "info" }) do W.Over(_G["ForeverUIGuildSideTab" .. name], "item") end
	local column = _G["ForeverUIGuildList"]
	if column and (Skin.Has("window") or column.foreverEdge) then
		if not column.foreverEdge then
			column.foreverEdge = W.Edged(column)
			column.foreverEdge:SetFrameLevel(column:GetFrameLevel() + 8)
		end
		if Skin.Has("window") then W.Line(column.foreverEdge, column, column, 26, 5) else column.foreverEdge:Hide() end
	end
end

function W.Popups()
	local on = Skin.Which()
	if not on and not used then return end
	used = true
	for _, name in ipairs(WINDOWS) do
		if _G[name] then buttonsIn(_G[name], 5) end
	end
	for name in pairs(EDGES) do edge(name, on) end
	for _, name in ipairs(CROSSES) do W.Cross(_G[name], on) end
	for _, name in ipairs({ "StackSplitFrame", "CoinPickupFrame" }) do
		for _, r in ipairs(_G[name] and { _M.GetRegions(_G[name]) } or {}) do
			Skin.Client(r)
			-- (the theme's has its colors: the tone laid over the client's goes)
			if on and r.GetTexture and string.find(string.lower(r:GetTexture() or ""), "\\split", 1, true) then
				r.foreverTone = true
				_M.SetDesaturated(r, nil)
				r:SetVertexColor(1, 1, 1)
				ForeverUI.DarkMode.Now(r)
			elseif not on and r.foreverTone then
				-- (ShaguTweaks keeps the tone of the palette there)
				local c = _G["TOOLTIP_DEFAULT_COLOR"] or { r = 1, g = 1, b = 1 }
				_M.SetDesaturated(r, nil)
				r:SetVertexColor(c.r, c.g, c.b)
				r.foreverTone = nil
				ForeverUI.DarkMode.Now(r)
			end
		end
	end
	for i = 1, 4 do
		for _, part in ipairs(BOXES) do input(_G["StaticPopup" .. i .. part], on) end
	end
	insides()
	lists()
	if ForeverUI.Dragons and ForeverUI.Dragons.Theme then ForeverUI.Dragons.Theme() end
end

-- windows that are loaded when they are first opened
local later = CreateFrame("Frame")
_M.RegisterEvent(later, "ADDON_LOADED")
_M.SetScript(later, "OnEvent", function(self) self:Show() end)
_M.SetScript(later, "OnUpdate", function(self)
	self:Hide()
	W.Popups()
	vault()
	macros()
	others()
	W.Ticks()
end)
later:Hide()

-- the checkboxes of windows that come later (enchanting with its own part of the client)
local ticked = {}
function W.Ticks()
	local Sk = ForeverUI.Skins
	for _, name in ipairs(Sk and Sk.Check and { "CraftFrameMatsCheckButton", "CraftFrameSkillCheckButton", "ShopFrameAutoDress" } or {}) do
		if _G[name] and not ticked[name] then
			ticked[name] = true
			Sk.Check(_G[name])
		end
	end
end

-- the group finder's own checkboxes, and that of the tips: ours, which have a look in every theme
local function checks()
	local Sk = ForeverUI.Skins
	if not Sk or not Sk.Check then return end
	W.Ticks()
	for i = 1, 3 do
		local c = _G["LFTRoleCheckFrameRole" .. i .. "CheckButton"]
		if c then Sk.Check(c) end
	end
	for _, name in ipairs({ "TutorialFrameCheckButton", "ReputationDetailAtWarCheckBox", "ReputationDetailInactiveCheckBox", "ReputationDetailMainScreenCheckBox" }) do
		if _G[name] then Sk.Check(_G[name]) end
	end
	for i = 1, 3 do
		local c, b, ground = _G["LFTFrameRole" .. i .. "CheckButton"], _G["LFTFrameRole" .. i], _G["LFTFrameRole" .. i .. "Background"]
		if c then Sk.Check(c) end
		if b and ground then ground.foreverGrey = function() return not ForeverUI.Templates.Truthy(_M.IsEnabled(b)) and 1 or nil end end
	end
	for i = 1, 40 do
		local c = _G["LFTFrameInstanceEntry" .. i .. "CheckButton"]
		if c then Sk.Check(c) end
	end
	if _G["LFTNewGroupUseRolesButton"] then Sk.Check(_G["LFTNewGroupUseRolesButton"]) end
	-- who is in an arena team: beside the buttons at our character window, not under them
	local members = _G["ArenaFrameDetailsFrame"]
	if members and _G["ArenaFrame"] then
		members:ClearAllPoints()
		members:SetPoint("TOPLEFT", CharacterFrame, "TOPRIGHT", 44, -28)
	end
	-- its lists and tabs too
	for _, name in ipairs({ "LFTFrameDropDown", "LFTNewGroupFramePresetDropDown", "GuildBankFrameTabSettingsAccessDropdown", "GuildBankFrameTabSettingsWithdrawalsDropdown", "ArenaRegistrarFrameDropDown", "TransmogFrameOutfits" }) do
		if _G[name] then Sk.Drop(_G[name]) end
	end
	-- (an addon can give the guild bank a fourth)
	for i = 1, 4 do
		if _G["LFTFrameTab" .. i] then Sk.Tab(_G["LFTFrameTab" .. i]) end
		if _G["GuildBankFrameTab" .. i] then Sk.Tab(_G["GuildBankFrameTab" .. i]) end
	end
	-- (the client lets these two overlap: apart as those of the guild bank)
	local one, two = _G["LFTFrameTab1"], _G["LFTFrameTab2"]
	if one and two and two.foreverTab then
		two:ClearAllPoints()
		two:SetPoint("LEFT", one, "RIGHT", -10, 0)
	end
end
local first = CreateFrame("Frame")
_M.RegisterEvent(first, "PLAYER_ENTERING_WORLD")
_M.SetScript(first, "OnEvent", function(self)
	_M.UnregisterEvent(self, "PLAYER_ENTERING_WORLD")
	checks()
	-- (with a theme they have been dressed along with the rest)
	finding()
	contest()
	wardrobe()
	shop()
	vault()
	help()
	macros()
	others()
end)
end)
