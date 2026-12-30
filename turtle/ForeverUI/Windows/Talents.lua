ForeverUI_File(function() setfenv(1, ForeverUI_Env)
-- ForeverUI for 1.12: camelot's talent window, the three trees side by side on the painting of the
-- class. As there, clicked points are provisional until Apply Changes; 1.12 has no preview of its
-- own, so they are counted here and learned one after the other. The client's TalentFrame is not
-- used; its key and micro button open this window.

local ForeverUI = ForeverUI or {}
_G.ForeverUI = ForeverUI

local Tpl, L = ForeverUI.Templates, ForeverUI.L
local T = {}
ForeverUI.Talents = T

local SEP = string.char(92)
local FONT = "Fonts" .. SEP .. "FRIZQT__.TTF"
local PORTRAIT = "Interface\\AddOns\\ForeverUI\\art" .. SEP .. "talents" .. SEP .. "portrait_"
-- from the window's upper left corner, downwards
local G = {
	width = 1218, height = 716,
	artLeft = 8, artRight = 1210, artTop = 82, artBottom = 672,
	bar = 128, middle = 609, columns = { 410, 811 },
	headerX = { 139, 540, 939 }, headerY = 174, lineY = 246,
	-- middle of each tree, first row, and from one talent to the next
	treeX = { 208, 607, 1010 }, firstY = 250, step = 59.5, lastY = 607,
	node = 40, icon = 36, shadow = 39, line = 6, headW = 14, headH = 12,
	pointsY = 105, searchY = 58,
}
local BORDER = { maxed = "yellow", selectable = "green", locked = "locked", disabled = "gray" }
local RANK = { maxed = { 1, 0.82, 0 }, selectable = { 0.1, 1, 0.1 }, locked = { 0.5, 0.5, 0.5 }, disabled = { 0.5, 0.5, 0.5 } }
local SHADE = { maxed = 1, selectable = 1, locked = 0.3, disabled = 0.75 }

local function atlas(t, name, w, h)
	ForeverUI.SetAtlas(t, name, w and true or nil)
	if w then
		t:SetWidth(w)
		t:SetHeight(h or w)
	end
end

-- ------------------------------------------------------------ The talents

-- [tab][index] = points clicked and not yet learned
local pending = { {}, {}, {} }
T.pending = pending
local trees = {}
-- planning a build with all the points of level 60: what is learned does not count (TalentBuilds.lua)
local MOST = 51

local tiers = 7

local function read()
	tiers = 7
	for tab = 1, 3 do
		local name, icon, spent, file = GetTalentTabInfo(tab)
		local tree = { name = name, icon = icon, learned = T.plan and 0 or spent or 0, spent = T.plan and 0 or spent or 0, file = file, talents = {}, at = {} }
		for i = 1, name and GetNumTalents(tab) or 0 do
			local n, texture, tier, column, rank, max = GetTalentInfo(tab, i)
			if n then
				if T.plan then rank = 0 end
				local add = math.min(pending[tab][i] or 0, max - rank)
				pending[tab][i] = add > 0 and add or nil
				local t = { tab = tab, index = i, name = n, icon = texture, tier = tier, column = column,
					learned = rank, rank = rank + math.max(0, add), max = max, needs = {} }
				tree.spent = tree.spent + math.max(0, add)
				tree.talents[_len(tree.talents) + 1] = t
				tree.at[tier .. ":" .. column] = t
				if tier > tiers then tiers = tier end
			end
		end
		for _, t in ipairs(tree.talents) do
			-- tier, column, learnable for each; the last can be nil, so not through a list
			for r = 1, 7, 3 do
				local tier, column = select(r, GetTalentPrereqs(tab, t.index))
				local source = tier and column and tree.at[tier .. ":" .. column]
				if source then t.needs[_len(t.needs) + 1] = source end
			end
		end
		trees[tab] = tree
	end
end

local function clicked()
	local n = 0
	for tab = 1, 3 do
		for _, add in pairs(pending[tab]) do n = n + add end
	end
	return n
end

local function left() return (T.plan and MOST or UnitCharacterPoints("player") or 0) - clicked() end
T.Left = left

local function met(t)
	for _, source in ipairs(t.needs) do
		if source.rank < source.max then return false end
	end
	return true
end

local function stateOf(t, points)
	if t.rank > 0 and t.rank >= t.max then return "maxed" end
	if (t.tier - 1) * 5 > trees[t.tab].spent then return "locked" end
	if t.rank > 0 or (met(t) and points > 0) then return "selectable" end
	return "disabled"
end

-- After a point is taken back: clicked points that no longer stand on anything go too
local function settle()
	repeat
		read()
		local fallen
		for tab = 1, 3 do
			local under = {}
			for _, t in ipairs(trees[tab].talents) do under[t.tier] = (under[t.tier] or 0) + t.rank end
			for _, t in ipairs(trees[tab].talents) do
				if not fallen and pending[tab][t.index] then
					local below = 0
					for tier = 1, t.tier - 1 do below = below + (under[tier] or 0) end
					if below < (t.tier - 1) * 5 or not met(t) then
						pending[tab][t.index] = nil
						fallen = true
					end
				end
			end
		end
	until not fallen
end

function T.Trees()
	read()
	return trees
end
T.Settle = settle

-- ------------------------------------------------------------ Learning
-- One point after the other: the server has to know one before it takes what stands on it

local learner = CreateFrame("Frame")
learner:Hide()
T.learner = learner

local function nextPoint()
	read()
	local best
	for tab = 1, 3 do
		for _, t in ipairs(trees[tab].talents) do
			if pending[tab][t.index] and (not best or t.tier < best.tier) then best = t end
		end
	end
	return best
end

local function rankOf(t)
	local _, _, _, _, rank = GetTalentInfo(t.tab, t.index)
	return rank or 0
end

-- The point on its way has arrived: it is no longer a clicked one
local function confirm()
	local t = learner.now
	if not t or rankOf(t) <= t.learned then return end
	local more = (pending[t.tab][t.index] or 1) - 1
	pending[t.tab][t.index] = more > 0 and more or nil
	learner.now = nil
end

local function stop()
	learner:Hide()
	learner.now = nil
	T.Update()
end

_M.SetScript(learner, "OnUpdate", function(self, elapsed)
	confirm()
	if self.now then
		self.waited = self.waited + elapsed
		-- refused: the rest stays provisional
		if self.waited > 4 then stop() end
		return
	end
	local t = nextPoint()
	if not t or (UnitCharacterPoints("player") or 0) < 1 then
		stop()
		return
	end
	self.now, self.waited = t, 0
	LearnTalent(t.tab, t.index)
end)

function T.Apply()
	if clicked() == 0 or learner:IsShown() then return end
	if T.plan then
		T.SavePlan()
		return
	end
	learner.now = nil
	learner:Show()
	T.Update()
end

function T.Undo()
	if learner:IsShown() then return end
	for tab = 1, 3 do pending[tab] = {} end
	T.Update()
end

function T.Click(t, button)
	if not t or learner:IsShown() then return end
	if button == "RightButton" then
		local add = pending[t.tab][t.index]
		if not add then return end
		pending[t.tab][t.index] = add > 1 and add - 1 or nil
		settle()
	elseif left() > 0 and t.rank < t.max and stateOf(t, left()) == "selectable" and met(t) then
		pending[t.tab][t.index] = (pending[t.tab][t.index] or 0) + 1
	else
		return
	end
	PlaySound("igMainMenuOptionCheckBoxOn")
	T.Update()
end

-- ------------------------------------------------------------ Search
-- In the names and in what the tooltips say

local said = {}
local function words(t)
	local key = t.tab .. ":" .. t.index
	if said[key] then return said[key] end
	local tip = T.reader
	if not tip then
		tip = CreateFrame("GameTooltip", "ForeverUITalentReader", nil, "GameTooltipTemplate")
		T.reader = tip
	end
	tip:SetOwner(UIParent, "ANCHOR_NONE")
	tip:SetTalent(t.tab, t.index)
	local all = ""
	for i = 2, tip:NumLines() or 0 do
		local line = _G["ForeverUITalentReaderTextLeft" .. i]
		all = all .. " " .. (line and line:GetText() or "")
	end
	tip:Hide()
	said[key] = string.lower(all)
	return said[key]
end

local function found(t, text)
	local name = string.lower(t.name)
	if name == text then return "exactmatch" end
	if string.find(name, text, 1, true) then return "match" end
	if string.len(text) > 2 and string.find(words(t), text, 1, true) then return "relatedmatch" end
end

-- ------------------------------------------------------------ Talents on screen

local function center(t)
	local step = math.min(G.step, (G.lastY - G.firstY) / (tiers - 1))
	return G.treeX[t.tab] + (t.column - 2.5) * G.step, -G.firstY - (t.tier - 1) * step
end

local function tooltip(b)
	local t = b.talent
	GameTooltip:SetOwner(b, "ANCHOR_RIGHT")
	GameTooltip:SetTalent(t.tab, t.index)
	if t.rank > t.learned then
		GameTooltip:AddLine("+" .. (t.rank - t.learned) .. "  (" .. t.rank .. "/" .. t.max .. ")", 0.1, 1, 0.1)
	end
	GameTooltip:Show()
end

local function createNode(page)
	local b = CreateFrame("Button", nil, page)
	b:SetWidth(G.node)
	b:SetHeight(G.node)
	b:SetFrameLevel(page:GetFrameLevel() + 2)
	b.shadow = _M.CreateTexture(b, nil, "BACKGROUND")
	atlas(b.shadow, "talents-node-square-shadow", G.shadow)
	b.shadow:SetPoint("CENTER", b, "CENTER", 0, 0)
	b.icon = _M.CreateTexture(b, nil, "BORDER")
	b.icon:SetWidth(G.icon)
	b.icon:SetHeight(G.icon)
	b.icon:SetPoint("CENTER", b, "CENTER", 0, 0)
	b.border = _M.CreateTexture(b, nil, "ARTWORK")
	b.border:SetPoint("CENTER", b, "CENTER", 0, 0)
	local hover = _M.CreateTexture(b, nil, "HIGHLIGHT")
	_M.SetTexture(hover, "Interface" .. SEP .. "Buttons" .. SEP .. "ButtonHilight-Square")
	hover:SetBlendMode("ADD")
	hover:SetAllPoints(b.icon)
	b.rank = _M.CreateFontString(b, nil, "OVERLAY")
	b.rank:SetFont(FONT, 16, "OUTLINE, THICKOUTLINE")
	b.rank:SetPoint("BOTTOM", b, "BOTTOM", 10, 3)
	b.mark = _M.CreateTexture(b, nil, "OVERLAY")
	b.mark:SetPoint("CENTER", b, "TOPRIGHT", -3, -3)
	b.mark:Hide()
	_M.RegisterForClicks(b, "LeftButtonUp", "RightButtonUp")
	_M.SetScript(b, "OnEnter", function(self) tooltip(self) end)
	_M.SetScript(b, "OnLeave", function() GameTooltip:Hide() end)
	_M.SetScript(b, "OnClick", function(self, button)
		T.Click(self.talent, button)
		if GameTooltip:IsOwned(self) then tooltip(self) end
	end)
	return b
end

local function acquire(page, list, layer)
	list.used = list.used + 1
	local t = list[list.used]
	if not t then
		t = _M.CreateTexture(page, nil, layer)
		list[list.used] = t
	end
	t:ClearAllPoints()
	t:Show()
	return t
end

-- the strip lies in the image; upright it is turned
local function strip(page, x1, y1, x2, y2, color)
	local t = acquire(page, page.lines, "BACKGROUND")
	local e = ForeverUI.AtlasEntry("talents-arrow-line-" .. color)
	_M.SetTexture(t, e[1])
	local u1, u2, v1, v2 = e[2], e[3], e[4], e[5]
	if x1 == x2 then
		t:SetTexCoord(u1, v2, u2, v2, u1, v1, u2, v1)
		t:SetWidth(G.line)
		t:SetHeight(math.abs(y2 - y1))
		t:SetPoint("TOP", page, "TOPLEFT", x1, math.max(y1, y2))
	else
		t:SetTexCoord(u1, u2, v1, v2)
		t:SetHeight(G.line)
		t:SetWidth(math.abs(x2 - x1))
		t:SetPoint("LEFT", page, "TOPLEFT", math.min(x1, x2), y1)
	end
end

local function head(page, x, y, side, color)
	local t = acquire(page, page.heads, "BORDER")
	local e = ForeverUI.AtlasEntry("talents-arrow-head-" .. color)
	_M.SetTexture(t, e[1])
	local u1, u2, v1, v2 = e[2], e[3], e[4], e[5]
	t:SetWidth(side == 0 and G.headW or G.headH)
	t:SetHeight(side == 0 and G.headH or G.headW)
	if side == 0 then
		t:SetTexCoord(u1, u2, v1, v2)
	elseif side > 0 then
		t:SetTexCoord(u2, v1, u1, v1, u2, v2, u1, v2)
	else
		t:SetTexCoord(u1, v2, u2, v2, u1, v1, u2, v1)
	end
	t:SetPoint("CENTER", page, "TOPLEFT", x, y)
end

-- sideways on the source's row, then down onto the talent
local function arrow(page, source, target, color)
	local x1, y1 = center(source)
	local x2, y2 = center(target)
	local r = G.node / 2 + G.headH / 2
	if y1 == y2 then
		local side = x2 > x1 and 1 or -1
		strip(page, x1, y1, x2 - side * r, y1, color)
		head(page, x2 - side * r, y1, side, color)
		return
	end
	if x1 ~= x2 then strip(page, x1, y1, x2 + (x2 > x1 and 3 or -3), y1, color) end
	strip(page, x2, y1, x2, y2 + r, color)
	head(page, x2, y2 + r, 0, color)
end

function T.Update()
	confirm()
	local f = T.frame
	if not f or not f:IsShown() then return end
	read()
	local points, page = left(), f.page
	local more = points > 0
	f.points:SetText(points)
	f.points:SetTextColor(more and 0.1 or 0.5, more and 1 or 0.5, more and 0.1 or 0.5)
	page.lines.used, page.heads.used = 0, 0
	local text = string.lower(f.search:GetText() or "")
	if text == "" then text = nil end
	local n = 0
	for tab = 1, 3 do
		local tree, h = trees[tab], f.headers[tab]
		if tree.name then
			h.name:SetText(tree.name)
			h.spent:SetText(tree.spent)
			-- the round picture the client makes; without it the square one under the ring
			if tree.icon then
				_M.SetTexture(h.icon, tree.icon)
				if SetPortraitToTexture then SetPortraitToTexture(h.icon, tree.icon) end
			end
			h:Show()
		else
			h:Hide()
		end
		for _, t in ipairs(tree.talents) do
			n = n + 1
			local b = page.nodes[n] or createNode(page)
			page.nodes[n] = b
			b.talent = t
			local state = stateOf(t, points)
			for _, source in ipairs(t.needs) do
				arrow(page, source, t, state == "maxed" and "yellow" or t.rank > 0 and "yellow" or state == "locked" and "locked" or "gray")
			end
			_M.SetTexture(b.icon, t.icon)
			local v = SHADE[state]
			_M.SetDesaturated(b.icon, state == "locked" or state == "disabled")
			b.icon:SetVertexColor(v, v, v)
			atlas(b.border, "talents-node-square-" .. BORDER[state], G.node)
			b.rank:SetText((t.rank > 0 or state == "selectable") and t.rank or "")
			local c = t.rank > t.learned and RANK.selectable or RANK[state]
			b.rank:SetTextColor(c[1], c[2], c[3])
			local match = text and found(t, text)
			if match then
				atlas(b.mark, "talents-search-" .. match, 44)
				b.mark:Show()
			else
				b.mark:Hide()
			end
			b:SetAlpha(text and not match and 0.35 or 1)
			b:ClearAllPoints()
			b:SetPoint("CENTER", page, "TOPLEFT", center(t))
			b:Show()
		end
	end
	for i = n + 1, _len(page.nodes) do page.nodes[i]:Hide() end
	for _, list in ipairs({ page.lines, page.heads }) do
		for i = list.used + 1, _len(list) do list[i]:Hide() end
	end
	local any = clicked() > 0
	if any and not learner:IsShown() then f.apply:Enable() else f.apply:Disable() end
	if any and not learner:IsShown() then f.undo:Show() else f.undo:Hide() end
	if T.Updated then T.Updated(f) end
end

-- ------------------------------------------------------------ The window

local function layer(f, level)
	local p = CreateFrame("Frame", nil, f)
	p:SetAllPoints(f)
	p:SetFrameLevel(f:GetFrameLevel() + level)
	return p
end

local function painting(f)
	local back = layer(f, 1)
	local stone = _M.CreateTexture(back, nil, "BACKGROUND")
	ForeverUI.SetAtlas(stone, "talents-background-c60", true)
	stone:SetPoint("TOPLEFT", f, "TOPLEFT", 3, -21)
	stone:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -3, 4)
	local front = layer(f, 2)
	local _, class = UnitClass("player")
	local art = _M.CreateTexture(front, nil, "BACKGROUND")
	ForeverUI.SetAtlas(art, "talent-background-" .. string.lower(class or "warrior"), true)
	art:SetPoint("TOPLEFT", f, "TOPLEFT", G.artLeft, -G.artTop)
	art:SetPoint("BOTTOMRIGHT", f, "TOPLEFT", G.artRight, -G.artBottom)
	-- the row of the points is darker than the trees
	local band = _M.CreateTexture(front, nil, "BORDER")
	_M.SetTexture(band, 0, 0, 0, 0.55)
	band:SetPoint("TOPLEFT", art, "TOPLEFT", 0, 0)
	band:SetPoint("BOTTOMRIGHT", f, "TOPLEFT", G.artRight, -G.bar)
	local rim = CreateFrame("Frame", nil, f)
	rim:SetPoint("TOPLEFT", art, "TOPLEFT", -2, 4)
	rim:SetPoint("BOTTOMRIGHT", art, "BOTTOMRIGHT", 2, -4)
	rim:SetFrameLevel(f:GetFrameLevel() + 3)
	ForeverUI.CreateNineSlice(rim, "talents-inner-frame-c60", 24, { 0, 0, 0, 0 }, "OVERLAY")
	for _, side in ipairs({ { "left", "RIGHT" }, { "right", "LEFT" } }) do
		local bar = _M.CreateTexture(rim, nil, "OVERLAY")
		atlas(bar, "talents-divider-" .. side[1] .. "-c60")
		-- 56 high, with its line 9 above the lower end and its shade filling the row of the points
		bar:SetPoint("BOTTOM" .. side[2], f, "TOPLEFT", G.middle, -G.bar - 9)
	end
	for _, x in ipairs(G.columns) do
		local post = _M.CreateTexture(rim, nil, "ARTWORK")
		atlas(post, "talents-divider-vertical-c60", 2, G.artBottom - G.bar - 4)
		post:SetPoint("TOP", f, "TOPLEFT", x, -G.bar - 2)
	end
end

local function header(f, tab)
	local h = CreateFrame("Frame", nil, f)
	h:SetWidth(48)
	h:SetHeight(48)
	h:SetPoint("CENTER", f, "TOPLEFT", G.headerX[tab], -G.headerY)
	h:SetFrameLevel(f:GetFrameLevel() + 8)
	h.icon = _M.CreateTexture(h, nil, "BORDER")
	h.icon:SetWidth(36)
	h.icon:SetHeight(36)
	h.icon:SetPoint("CENTER", h, "CENTER", 0, 0)
	local ring = _M.CreateTexture(h, nil, "ARTWORK")
	atlas(ring, "talents-main-ring-c60")
	ring:SetPoint("CENTER", h.icon, "CENTER", 0, 0)
	h.name = _M.CreateFontString(h, nil, "OVERLAY")
	h.name:SetFont(FONT, 16, "OUTLINE")
	h.name:SetTextColor(1, 1, 1)
	h.name:SetPoint("LEFT", h, "CENTER", 34, 0)
	local over = CreateFrame("Frame", nil, h)
	over:SetAllPoints(h)
	over:SetFrameLevel(h:GetFrameLevel() + 1)
	local box = _M.CreateTexture(over, nil, "ARTWORK")
	atlas(box, "talents-main-ring-box-c60")
	box:SetPoint("CENTER", h, "CENTER", 17, -15)
	h.spent = _M.CreateFontString(over, nil, "OVERLAY", "GameFontNormal")
	h.spent:SetPoint("CENTER", box, "CENTER", 0, 0)
	local line = _M.CreateTexture(h, nil, "OVERLAY")
	atlas(line, "talents-small-divider-c60")
	line:SetPoint("BOTTOM", f, "TOPLEFT", G.headerX[tab] + 63, -G.lineY + 32)
	return h
end

local function points(f, over)
	local box = _M.CreateTexture(over, nil, "ARTWORK")
	atlas(box, "talents-square-box-c60")
	box:SetPoint("RIGHT", f, "TOPLEFT", 1194, -G.pointsY)
	f.points = _M.CreateFontString(over, nil, "OVERLAY")
	f.points:SetFont(FONT, 26)
	f.points:SetShadowOffset(2, -2)
	f.points:SetShadowColor(0, 0, 0, 1)
	f.points:SetPoint("CENTER", box, "RIGHT", -28, 0)
	local text = _M.CreateFontString(over, nil, "OVERLAY", "GameFontHighlight")
	text:SetPoint("RIGHT", box, "RIGHT", -65, 0)
	text:SetText(L.TALENTS_UNSPENT_POINTS)
end

local function searchBox(f)
	local b = CreateFrame("EditBox", "ForeverUITalentSearchBox", f)
	b:SetFrameLevel(f:GetFrameLevel() + 8)
	b:SetAutoFocus(false)
	b:SetMaxLetters(40)
	b:SetWidth(186)
	b:SetHeight(24)
	b:SetPoint("RIGHT", f, "TOPLEFT", 1198, -G.searchY)
	_M.SetFontObject(b, GameFontHighlightSmall)
	b:SetTextInsets(18, 18, 0, 0)
	local l, r, m = _M.CreateTexture(b, nil, "BACKGROUND"), _M.CreateTexture(b, nil, "BACKGROUND"), _M.CreateTexture(b, nil, "BACKGROUND")
	atlas(l, "common-search-border-left", 8, 20)
	l:SetPoint("LEFT", b, "LEFT", -3, 0)
	atlas(r, "common-search-border-right", 8, 20)
	r:SetPoint("RIGHT", b, "RIGHT", 0, 0)
	ForeverUI.SetAtlas(m, "common-search-border-middle", true)
	m:SetHeight(20)
	m:SetPoint("LEFT", l, "RIGHT", 0, 0)
	m:SetPoint("RIGHT", r, "LEFT", 0, 0)
	local glass = _M.CreateTexture(b, nil, "OVERLAY")
	atlas(glass, "common-search-magnifyingglass", 10)
	glass:SetPoint("LEFT", b, "LEFT", 4, -1)
	glass:SetVertexColor(0.6, 0.6, 0.6)
	local hint = _M.CreateFontString(b, nil, "ARTWORK", "GameFontDisableSmall")
	hint:SetPoint("LEFT", b, "LEFT", 18, 0)
	hint:SetText(SEARCH)
	_M.SetScript(b, "OnTextChanged", function(self)
		if (self:GetText() or "") == "" then hint:Show() else hint:Hide() end
		T.Update()
	end)
	_M.SetScript(b, "OnEscapePressed", function(self)
		self:SetText("")
		self:ClearFocus()
	end)
	_M.SetScript(b, "OnEnterPressed", function(self) self:ClearFocus() end)
	return b
end

local function buttons(f)
	local b = CreateFrame("Button", "ForeverUITalentApplyButton", f, "UIPanelButtonTemplate")
	b:SetFrameLevel(f:GetFrameLevel() + 8)
	b:SetWidth(164)
	b:SetHeight(22)
	b:SetPoint("CENTER", f, "TOPLEFT", G.middle, -692)
	b:SetText(L.TALENTS_APPLY_CHANGES)
	Tpl.PanelButton(b)
	_M.SetScript(b, "OnClick", function() T.Apply() end)
	f.apply = b
	local undo = CreateFrame("Button", nil, f)
	undo:SetFrameLevel(f:GetFrameLevel() + 8)
	undo:SetWidth(25)
	undo:SetHeight(25)
	undo:SetPoint("LEFT", b, "RIGHT", 12, 0)
	local icon, hover = _M.CreateTexture(undo, nil, "ARTWORK"), _M.CreateTexture(undo, nil, "HIGHLIGHT")
	for _, t in ipairs({ icon, hover }) do
		atlas(t, "talents-button-undo", 21, 20)
		t:SetPoint("CENTER", undo, "CENTER", 0, 0)
	end
	hover:SetBlendMode("ADD")
	_M.SetScript(undo, "OnClick", function() T.Undo() end)
	_M.SetScript(undo, "OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		GameTooltip:SetText(L.TALENTS_UNDO_PENDING_CHANGES, 1, 1, 1)
		GameTooltip:Show()
	end)
	_M.SetScript(undo, "OnLeave", function() GameTooltip:Hide() end)
	f.undo = undo
end

local function build()
	if T.frame then return end
	local f = CreateFrame("Frame", "ForeverUITalentFrame", UIParent)
	T.frame = f
	f:Hide()
	f:SetWidth(G.width)
	f:SetHeight(G.height)
	f:SetToplevel(true)
	f:EnableMouse(true)
	f:SetPoint("TOP", UIParent, "TOP", 0, -60)
	local _, class = UnitClass("player")
	f.foreverSkin = Tpl.PortraitWindow(f, { portrait = PORTRAIT .. string.lower(class or "warrior"), portraitSide = 62,
		portraitX = -5, portraitY = 7, title = TALENTS })
	local close = CreateFrame("Button", "ForeverUITalentFrameCloseButton", f, "UIPanelCloseButton")
	close:SetPoint("TOPRIGHT", f, "TOPRIGHT", 1, 1)
	_M.SetScript(close, "OnClick", function() HideUIPanel(f) end)
	Tpl.CloseButton(close, f)
	close:SetFrameLevel(f:GetFrameLevel() + 22)
	painting(f)
	local over = layer(f, 8)
	points(f, over)
	f.headers = {}
	for tab = 1, 3 do f.headers[tab] = header(f, tab) end
	f.page = layer(f, 5)
	f.page.nodes, f.page.lines, f.page.heads = {}, { used = 0 }, { used = 0 }
	f.search = searchBox(f)
	buttons(f)
	if T.Built then T.Built(f) end
	UIPanelWindows["ForeverUITalentFrame"] = { area = "center", pushable = 0, whileDead = 1 }
	_M.SetScript(f, "OnShow", function()
		if SetButtonPulse then SetButtonPulse(TalentMicroButton, 0, 1) end
		PlaySound("TalentScreenOpen")
		UpdateMicroButtons()
		T.Update()
	end)
	_M.SetScript(f, "OnHide", function()
		PlaySound("TalentScreenClose")
		f.search:ClearFocus()
		UpdateMicroButtons()
	end)
	_M.RegisterEvent(f, "CHARACTER_POINTS_CHANGED")
	_M.RegisterEvent(f, "SPELLS_CHANGED")
	_M.SetScript(f, "OnEvent", function() T.Update() end)
	-- dragged by any place without a button, kept there, and never larger than the screen
	local Stack = ForeverUI.WindowStack
	Stack.makeMovable(f, f, "talents")
	Stack.fitToScreen("talents", f, f, 0, -60, 40, 40)
	Stack.register("talents", f, function() return { f } end)
end

function T.Toggle()
	if UnitLevel("player") < 10 then return end
	build()
	if T.frame:IsShown() then HideUIPanel(T.frame) else ShowUIPanel(T.frame) end
end

ToggleTalentFrame = T.Toggle
end)
