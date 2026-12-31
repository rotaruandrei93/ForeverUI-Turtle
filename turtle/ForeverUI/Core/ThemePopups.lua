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
	NewTransmogAlertFrame ReadyCheckFrame PetRenamePopup ItemTextFrame MacroPopupFrame QuestTimerFrame GMSurveyFrame]], "%S+") do WINDOWS[_len(WINDOWS) + 1] = name end

-- an edge over the one they have: how wide, and how far inside its line runs
local EDGES = {
	LFTRoleCheckFrame = { 28, 5 }, LFTGroupReadyFrame = { 28, 5 }, LFTGroupReadyStatusFrame = { 28, 5 }, QuestTimerFrame = { 28, 5 },
	GuildInfoFrame = { 28, 5 }, GuildMemberDetailFrame = { 28, 5 }, RaidInfoFrame = { 28, 5 }, ReputationDetailFrame = { 28, 5 },
	ReadyCheckFrame = { 28, 5 }, PetRenamePopup = { 28, 5 }, TutorialFrame = { 22, 2.5 },
}
local CROSSES = { "LFTGroupReadyStatusFrameCloseButton", "GuildInfoCloseButton", "GuildMemberDetailCloseButton", "RaidInfoCloseButton", "ReputationDetailCloseButton" }
local BOXES = { "EditBox", "WideEditBox", "MoneyInputFrameGold", "MoneyInputFrameSilver", "MoneyInputFrameCopper" }

local used = false       -- a theme was on since the login: only then there is something to take back

local function buttonsIn(frame, depth)
	if frame:GetObjectType() == "Button" then Skin.Button(frame) end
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
			if string.find(file, "chatinputborder", 1, true) or string.find(file, "common-input-border", 1, true) then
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
		i.wide = string.find(string.lower(i.left:GetTexture() or ""), "chatinputborder", 1, true) and 1 or nil
		local inside = i.wide and 5 or 1
		i.ground:SetPoint("TOPLEFT", i.left, "TOPLEFT", inside, -inside)
		i.ground:SetPoint("BOTTOMRIGHT", i.right, "BOTTOMRIGHT", -inside, inside)
	end
	for _, r in ipairs(i.old) do
		if on then r:Hide() else r:Show() end
	end
	if on then
		W.Line(i.edge, i.left, i.right, i.wide and 13 or 11, i.wide and 5 or 1.5)
		i.ground:Show()
	else
		i.edge:Hide()
		i.ground:Hide()
	end
end

-- inside the character window and the spellbook: small buttons, resistances, and the paper of the book
local BUTTONS = { "CharacterModelFrameRotateLeftButton", "CharacterModelFrameRotateRightButton", "PetModelFrameRotateLeftButton", "PetModelFrameRotateRightButton",
	"InspectModelRotateLeftButton", "InspectModelRotateRightButton", "ForeverUICharacterRightPaneToggle", "ForeverUISpellBookNextPage", "ForeverUISpellBookPrevPage",
	"InboxPrevPageButton", "InboxNextPageButton", "MerchantPrevPageButton", "MerchantNextPageButton" }
local PAPER = { wildwood = { 0.88, 0.97, 0.80 }, crypt = { 0.80, 0.88, 1 } }
local function insides()
	for _, name in ipairs(BUTTONS) do W.Over(_G[name], "chat-button") end
	for i = 1, 5 do
		W.Over(_G["MagicResFrame" .. i], "aura")
		W.Over(_G["PetMagicResFrame" .. i], "aura")
	end
	local pages, c = _G["ForeverUISpellBookPages"], PAPER[Skin.Which() or ""] or { 1, 1, 1 }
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
		local c = PAPER[Skin.Which() or ""] or { 1, 1, 1 }
		texture:SetVertexColor(c[1], c[2], c[3])
	end
	-- (beside a quest giver the words begin where the page does)
	if on then W.Line(p.edge, texture, texture, p.paper and 22 or 26, not p.paper and 4 or parent == _G["QuestLogFrame"] and 1.5 or -1.5) else p.edge:Hide() end
	if on and not texture:IsShown() then p.edge:Hide() end
end
-- the brown ground behind the words of the guild
local GROUND = { wildwood = { 0.72, 1, 0.45, 1 }, crypt = { 0.80, 0.98, 1, 1 } }
local grounds = {}
local function ground(texture)
	local c = GROUND[Skin.Which() or ""]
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
local LIGHT = { wildwood = { 0.42, 0.72, 0.22 }, crypt = { 0.30, 0.60, 0.72 } }
local lights = {}
function W.Light(texture, r, g, b)
	lights[texture] = lights[texture] or { r, g, b }
	local c = LIGHT[Skin.Which() or ""] or lights[texture]
	texture:SetVertexColor(c[1], c[2], c[3])
end

-- a rim over a picture that is smaller than its button, or lies elsewhere
local function around(b, icon, layer)
	if not (b and icon) then return end
	W.Over(b, "aura")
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
local function trade()
	for i = 1, 12 do
		local item = _G["MerchantItem" .. i]
		local b = _G["MerchantItem" .. i .. "ItemButton"]
		around(item, b, "ARTWORK")
		around(b, b)
		Skin.Client(_G["MerchantItem" .. i .. "NameFrame"])
	end
	for b, icon in pairs(lessons) do around(b, icon) end
	for _, name in ipairs({ "MerchantBuyBackItemItemButton", "MerchantRepairItemButton", "MerchantRepairAllButton", "SendMailPackageButton",
		"OpenMailLetterButton", "OpenMailPackageButton", "OpenMailMoneyButton" }) do around(_G[name], _G[name]) end
	Skin.Client(_G["MerchantBuyBackItemNameFrame"])
	for i = 1, 7 do
		for _, r in ipairs(_G["MailItem" .. i] and { _M.GetRegions(_G["MailItem" .. i]) } or {}) do Skin.Client(r) end
	end
	-- the paper one writes on, and that of a letter
	local on, c = Skin.Has("window"), PAPER[Skin.Which() or ""] or { 1, 1, 1 }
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
	local file = on and Skin.Art(wide and (plain and "aura" or "aura-tint") or plain and "slot-rim" or "slot-tint") or nil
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
local CARD = { wildwood = { 0.055, 0.075, 0.03 }, crypt = { 0.045, 0.06, 0.075 } }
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
	local g = CARD[Skin.Which() or ""]
	_M.SetTexture(c.ground, g[1], g[2], g[3], 0.75)
	W.Line(c.edge, c, c, edge, inset)
	c:Show()
end
-- what the client drew there goes meanwhile
local gone = {}
local function away(t)
	if not t then return end
	if Skin.Has("window") then
		if not gone[t] and t:IsShown() then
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
local TIMES = { "CurrentSession", "Yesterday", "ThisWeek", "LastWeek", "LifeTime" }
local function honor(name, x)
	local page, bar = _G[name], _G[name .. "ProgressBar"]
	if not (page and bar) then return end
	pictures(page, "ui-character-honor")
	for i, time in ipairs(TIMES) do
		local title, following = _G[name .. time .. "Title"], TIMES[i + 1] and _G[name .. TIMES[i + 1] .. "Title"]
		local last = _G[name .. "LifeTimeRank"]
		if title and (following or last) then
			card(name .. time, page, 20, 0, function(c)
				c:SetWidth(315)
				c:SetPoint("TOPLEFT", title, "TOPLEFT", x, 5)
				if following then c:SetPoint("BOTTOMLEFT", following, "TOPLEFT", x, 5) else c:SetPoint("BOTTOMLEFT", last, "BOTTOMLEFT", x - 10, -8) end
			end)
		end
	end
	away(bar.foreverEdge)
	local on = Skin.Has("window")
	if on and not bar.foreverLine then
		bar.foreverLine = above(W.Edged(bar), bar)
		if not bar.foreverTrough then
			bar.foreverUnder = _M.CreateTexture(page, nil, "BACKGROUND")
			bar.foreverUnder.foreverTheme = true
			_M.SetTexture(bar.foreverUnder, 0, 0, 0, 0.55)
			bar.foreverUnder:SetAllPoints(bar)
		end
	end
	if on then W.Line(bar.foreverLine, bar, bar, 12, -1) elseif bar.foreverLine then bar.foreverLine:Hide() end
	if bar.foreverUnder then
		if on then bar.foreverUnder:Show() else bar.foreverUnder:Hide() end
	end
end

-- the rim of a talent in the color the client gives its slot; grey is the theme's own
local function talent(b, slot, r, g, b1)
	if not Skin.Has("aura-tint") then return W.Over(b, "aura") end
	local plain = math.max(r, g, b1) - math.min(r, g, b1) < 0.1
	around(b, b, "ARTWORK")
	_M.SetTexture(b.foreverTheme, Skin.Art(plain and "aura" or "aura-tint"))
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
local function view(key, parent, first, last, edge, inset)
	local on = Skin.Has("window")
	if not (parent and first and last) or not on and not views[key] then return end
	views[key] = views[key] or above(W.Edged(parent), parent)
	if on then W.Line(views[key], first, last, edge, inset) else views[key]:Hide() end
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
		for _, name in ipairs({ "PetStableModelRotateLeftButton", "PetStableModelRotateRightButton", "ForeverUIPetStableResetButton" }) do W.Over(_G[name], "chat-button") end
	end
	local room = _G["DressUpFrame"]
	local skin = room and room.foreverSkin
	if skin and skin.scene then
		view("dress", skin.scene, skin.scene, skin.scene, 24, 1)
		for _, way in ipairs({ "Left", "Right" }) do W.Over(_G["DressUpModelRotate" .. way .. "Button"], "chat-button") end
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
			for _, way in ipairs({ "Left", "Right" }) do W.Over(_G["TabardFrameCustomization" .. i .. way .. "Button"], "chat-button") end
		end
		for _, way in ipairs({ "Left", "Right" }) do W.Over(_G["TabardCharacterModelRotate" .. way .. "Button"], "chat-button") end
		local cost = _G["TabardFrameCostFrame"]
		if cost then
			view("cost", cost, cost, cost, 11, 2.5)
			local on = Skin.Has("window")
			if on then
				if not cost.foreverRim then
					local r, g, b = cost:GetBackdropBorderColor()
					cost.foreverRim = { r or 1, g or 1, b or 1 }
				end
				cost:SetBackdropBorderColor(0, 0, 0, 0)
			elseif cost.foreverRim then
				cost:SetBackdropBorderColor(cost.foreverRim[1], cost.foreverRim[2], cost.foreverRim[3], 1)
				cost.foreverRim = nil
			end
		end
	end
end

-- the page of a map in the tone the others have
local maps = {}
function W.Chart(texture)
	maps[texture] = true
	local c = PAPER[Skin.Which() or ""]
	if c or texture.foreverMap then texture:SetVertexColor(unpack(c or { 1, 1, 1 })) end
	texture.foreverMap = c and true or nil
end

-- (the page of honor is laid out when it is first opened)
local SMALLTABS = { "HonorFrameTab1", "HonorFrameTab2", "ArenaFrameTab1", "ArenaFrameTab2", "TWTalentFrameTab1", "TWTalentFrameTab2", "TWTalentFrameTab3" }
function W.Pages()
	if not Skin.Has("window") and not used then return end
	honor("HonorFrame", -10)
	honor("InspectHonorFrame", -14)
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
	for _, name in ipairs({ "roster", "info" }) do W.Over(_G["ForeverUIGuildSideTab" .. name], "aura") end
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
	local on = Skin.Has("window")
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
end)
later:Hide()

-- the group finder's own checkboxes, and that of the tips: ours, which have a look in every theme
local function checks()
	local Sk = ForeverUI.Skins
	if not Sk or not Sk.Check then return end
	for i = 1, 3 do
		local c = _G["LFTRoleCheckFrameRole" .. i .. "CheckButton"]
		if c then Sk.Check(c) end
	end
	for _, name in ipairs({ "TutorialFrameCheckButton", "ReputationDetailAtWarCheckBox", "ReputationDetailInactiveCheckBox", "ReputationDetailMainScreenCheckBox" }) do
		if _G[name] then Sk.Check(_G[name]) end
	end
end
local first = CreateFrame("Frame")
_M.RegisterEvent(first, "PLAYER_ENTERING_WORLD")
_M.SetScript(first, "OnEvent", function(self)
	_M.UnregisterEvent(self, "PLAYER_ENTERING_WORLD")
	checks()
end)
end)
