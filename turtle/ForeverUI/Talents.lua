ForeverUI_File(function() setfenv(1, ForeverUI_Env)
-- ForeverUI for 1.12: camelot's talent window, the three trees side by side. Points are spent at
-- once, one click each, as in 1.12: there is no preview to apply. The client's TalentFrame is not
-- used; its key and micro button open this window.

local ForeverUI = ForeverUI or {}
_G.ForeverUI = ForeverUI

local Tpl = ForeverUI.Templates
local T = {}
ForeverUI.Talents = T

local SEP = string.char(92)
local N = { width = 832, top = 62, left = 8, tree = 270, gap = 3, head = 42, tiers = 7, stepX = 60, stepY = 54,
	node = 44, icon = 33, firstX = 45, bottom = 10 }
local FONT = "Fonts" .. SEP .. "FRIZQT__.TTF"
local TEXT_COLOR = { maxed = { 1, 0.82, 0 }, selectable = { 0.1, 1, 0.1 }, locked = { 0.5, 0.5, 0.5 }, disabled = { 0.5, 0.5, 0.5 } }
local BORDER = { maxed = "yellow", selectable = "green", locked = "locked", disabled = "gray" }

local function atlas(t, name)
	return ForeverUI.SetAtlas(t, name, true)
end

-- Tallest tier used by the class's trees (Turtle's reach 7, its client allows 8)
local function countTiers()
	local most = 7
	for tab = 1, GetNumTalentTabs() or 0 do
		for i = 1, GetNumTalents(tab) or 0 do
			local _, _, tier = GetTalentInfo(tab, i)
			if tier and tier > most then most = tier end
		end
	end
	return most
end

local function createNode(tree)
	local b = CreateFrame("Button", nil, tree)
	b:SetWidth(N.icon + 4)
	b:SetHeight(N.icon + 4)
	b:SetFrameLevel(tree:GetFrameLevel() + 3)
	b.shadow = _M.CreateTexture(b, nil, "BACKGROUND")
	atlas(b.shadow, "talents-node-square-shadow")
	b.shadow:SetWidth(N.node + 12)
	b.shadow:SetHeight(N.node + 12)
	b.shadow:SetPoint("CENTER", b, "CENTER", 0, 0)
	b.icon = _M.CreateTexture(b, nil, "ARTWORK")
	b.icon:SetWidth(N.icon)
	b.icon:SetHeight(N.icon)
	b.icon:SetPoint("CENTER", b, "CENTER", 0, 0)
	b.border = _M.CreateTexture(b, nil, "OVERLAY")
	b.border:SetWidth(N.node)
	b.border:SetHeight(N.node)
	b.border:SetPoint("CENTER", b, "CENTER", 0, 0)
	local hover = _M.CreateTexture(b, nil, "HIGHLIGHT")
	_M.SetTexture(hover, "Interface" .. SEP .. "Buttons" .. SEP .. "ButtonHilight-Square")
	hover:SetBlendMode("ADD")
	hover:SetAllPoints(b.icon)
	local top = CreateFrame("Frame", nil, b)
	top:SetAllPoints(b)
	top:SetFrameLevel(b:GetFrameLevel() + 1)
	b.rank = _M.CreateFontString(top, nil, "OVERLAY")
	b.rank:SetFont(FONT, 12, "OUTLINE")
	b.rank:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", 5, -4)
	_M.SetScript(b, "OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		GameTooltip:SetTalent(self.tab, self.index)
		GameTooltip:Show()
	end)
	_M.SetScript(b, "OnLeave", function() GameTooltip:Hide() end)
	_M.SetScript(b, "OnClick", function(self)
		LearnTalent(self.tab, self.index)
	end)
	return b
end

local function center(tier, column)
	return N.firstX + (column - 1) * N.stepX, -N.head - 30 - (tier - 1) * N.stepY
end

-- One straight piece of a prerequisite line, from a pool
local function piece(tree, x1, y1, x2, y2, open)
	tree.used = tree.used + 1
	local t = tree.lines[tree.used]
	if not t then
		t = _M.CreateTexture(tree.canvas, nil, "ARTWORK")
		tree.lines[tree.used] = t
	end
	if open then _M.SetTexture(t, 0.95, 0.78, 0.1, 1) else _M.SetTexture(t, 0.42, 0.42, 0.42, 1) end
	t:ClearAllPoints()
	if x1 == x2 then
		t:SetWidth(4)
		t:SetHeight(math.abs(y1 - y2) + 4)
		t:SetPoint("TOP", tree, "TOPLEFT", x1, math.max(y1, y2) + 2)
	else
		t:SetHeight(4)
		t:SetWidth(math.abs(x1 - x2) + 4)
		t:SetPoint("LEFT", tree, "TOPLEFT", math.min(x1, x2) - 2, y1)
	end
	t:Show()
end

-- sideways on the source's tier, then down to the target
local function connect(tree, tier, column, reqTier, reqColumn, open)
	local x1, y1 = center(reqTier, reqColumn)
	local x2, y2 = center(tier, column)
	if x1 ~= x2 then piece(tree, x1, y1, x2, y1, open) end
	if y1 ~= y2 then piece(tree, x2, y1, x2, y2, open) end
end

local function createTree(f, tab)
	local tree = CreateFrame("Frame", "ForeverUITalentTree" .. tab, f)
	tree:SetWidth(N.tree)
	tree:SetPoint("TOPLEFT", f, "TOPLEFT", N.left + (tab - 1) * (N.tree + N.gap), -N.top)
	tree:SetPoint("BOTTOM", f, "BOTTOM", 0, N.bottom)
	tree:SetFrameLevel(f:GetFrameLevel() + 1)
	-- the client's painting of the tree, in its four pieces: 320 x 384 with 300 x 331 painted
	tree.art = {}
	for i = 1, 4 do
		tree.art[i] = _M.CreateTexture(tree, nil, "BACKGROUND")
	end
	local canvas = CreateFrame("Frame", nil, tree)
	canvas:SetAllPoints(tree)
	canvas:SetFrameLevel(tree:GetFrameLevel() + 1)
	tree.canvas = canvas
	local band = _M.CreateTexture(canvas, nil, "BACKGROUND")
	_M.SetTexture(band, 0, 0, 0, 0.6)
	band:SetPoint("TOPLEFT", tree, "TOPLEFT", 0, 0)
	band:SetPoint("TOPRIGHT", tree, "TOPRIGHT", 0, 0)
	band:SetHeight(N.head)
	tree.icon = _M.CreateTexture(canvas, nil, "ARTWORK")
	tree.icon:SetWidth(28)
	tree.icon:SetHeight(28)
	tree.icon:SetPoint("LEFT", band, "LEFT", 10, 0)
	tree.name = _M.CreateFontString(canvas, nil, "OVERLAY")
	tree.name:SetFont(FONT, 15, "OUTLINE")
	tree.name:SetTextColor(1, 1, 1)
	tree.name:SetPoint("LEFT", tree.icon, "RIGHT", 8, 0)
	tree.spent = _M.CreateFontString(canvas, nil, "OVERLAY")
	tree.spent:SetFont(FONT, 18, "OUTLINE")
	tree.spent:SetTextColor(1, 0.82, 0)
	tree.spent:SetPoint("RIGHT", band, "RIGHT", -14, 0)
	Tpl.NineSlice(f, "InsetFrameTemplate", tree)
	tree.nodes, tree.lines, tree.used = {}, {}, 0
	return tree
end

-- Stretches the client's painting over the tree
local function paint(tree, file)
	local w, h = _M.GetWidth(tree), T.treeHeight
	local kx, ky = w / 300, h / 331
	local base = "Interface" .. SEP .. "TalentFrame" .. SEP .. file .. "-"
	local d = {
		{ "TopLeft", 0, 0, 256, 256, 1, 1 },
		{ "TopRight", 256, 0, 44, 256, 44 / 64, 1 },
		{ "BottomLeft", 0, 256, 256, 75, 1, 75 / 128 },
		{ "BottomRight", 256, 256, 44, 75, 44 / 64, 75 / 128 },
	}
	for i, p in ipairs(d) do
		local t = tree.art[i]
		_M.SetTexture(t, base .. p[1])
		t:SetTexCoord(0, p[6], 0, p[7])
		t:SetWidth(p[4] * kx)
		t:SetHeight(p[5] * ky)
		t:ClearAllPoints()
		t:SetPoint("TOPLEFT", tree, "TOPLEFT", p[2] * kx, -p[3] * ky)
	end
end

function T.Update()
	local f = T.frame
	if not f or not f:IsShown() then return end
	SetPortraitTexture(f.foreverSkin.portrait, "player")
	local points = UnitCharacterPoints("player") or 0
	f.points:SetText(ForeverUI.L.TALENTS_UNSPENT_POINTS .. ": |cffffffff" .. points .. "|r")
	for tab = 1, 3 do
		local tree = f.trees[tab]
		local name, icon, spent, file = GetTalentTabInfo(tab)
		if name then
			tree.name:SetText(name)
			tree.spent:SetText(spent)
			_M.SetTexture(tree.icon, icon)
			if not icon then tree.icon:Hide() end
			paint(tree, file)
			tree.used = 0
			local count = GetNumTalents(tab) or 0
			for i = 1, count do
				local _, texture, tier, column, rank, max, _, prereq = GetTalentInfo(tab, i)
				local b = tree.nodes[i] or createNode(tree)
				tree.nodes[i] = b
				b.tab, b.index = tab, i
				local open = (tier - 1) * 5 <= spent
				local met = true
				local reqs = { GetTalentPrereqs(tab, i) }
				for r = 1, _len(reqs) - 2, 3 do
					-- learnable: nil stops a list literal, so read it on its own
					if reqs[r] and reqs[r + 1] then
						local learnable = select(r + 2, GetTalentPrereqs(tab, i))
						if not learnable then met = false end
						connect(tree, tier, column, reqs[r], reqs[r + 1], learnable and open)
					end
				end
				local state
				if rank > 0 and rank >= max then
					state = "maxed"
				elseif not open then
					state = "locked"
				elseif rank > 0 or (met and points > 0) then
					state = "selectable"
				else
					state = "disabled"
				end
				_M.SetTexture(b.icon, texture)
				local v = (state == "locked") and 0.4 or ((state == "disabled") and 0.6 or 1)
				_M.SetDesaturated(b.icon, state == "locked" or state == "disabled")
				b.icon:SetVertexColor(v, v, v)
				atlas(b.border, "talents-node-square-" .. BORDER[state])
				b.rank:SetText((rank > 0 or state == "selectable") and (rank .. "/" .. max) or "")
				local c = TEXT_COLOR[state]
				b.rank:SetTextColor(c[1], c[2], c[3])
				local x, y = center(tier, column)
				b:ClearAllPoints()
				b:SetPoint("CENTER", tree, "TOPLEFT", x, y)
				b:Show()
			end
			for i = count + 1, _len(tree.nodes) do tree.nodes[i]:Hide() end
			for i = tree.used + 1, _len(tree.lines) do tree.lines[i]:Hide() end
			tree:Show()
		else
			tree:Hide()
		end
	end
end

local function build()
	if T.frame then return end
	local f = CreateFrame("Frame", "ForeverUITalentFrame", UIParent)
	T.frame = f
	f:Hide()
	T.treeHeight = N.head + 14 + countTiers() * N.stepY
	f:SetWidth(N.width)
	f:SetHeight(N.top + T.treeHeight + N.bottom)
	f:SetToplevel(true)
	f:EnableMouse(true)
	f:SetPoint("CENTER", UIParent, "CENTER", 0, 20)
	f.foreverSkin = Tpl.PortraitWindow(f, { portraitSide = 48, portraitX = 1, portraitY = 1.5, title = TALENTS })
	local close = CreateFrame("Button", "ForeverUITalentFrameCloseButton", f, "UIPanelCloseButton")
	close:SetPoint("TOPRIGHT", f, "TOPRIGHT", 1, 1)
	_M.SetScript(close, "OnClick", function() HideUIPanel(f) end)
	Tpl.CloseButton(close, f)
	close:SetFrameLevel(f:GetFrameLevel() + 22)
	f.points = _M.CreateFontString(f.foreverSkin.banner, nil, "OVERLAY", "GameFontNormal")
	f.points:SetPoint("TOPRIGHT", f, "TOPRIGHT", -20, -36)
	f.trees = {}
	for tab = 1, 3 do f.trees[tab] = createTree(f, tab) end
	UIPanelWindows["ForeverUITalentFrame"] = { area = "center", pushable = 0, whileDead = 1 }
	_M.SetScript(f, "OnShow", function()
		if SetButtonPulse then SetButtonPulse(TalentMicroButton, 0, 1) end
		PlaySound("TalentScreenOpen")
		UpdateMicroButtons()
		T.Update()
	end)
	_M.SetScript(f, "OnHide", function()
		PlaySound("TalentScreenClose")
		UpdateMicroButtons()
	end)
	_M.RegisterEvent(f, "CHARACTER_POINTS_CHANGED")
	_M.RegisterEvent(f, "SPELLS_CHANGED")
	_M.SetScript(f, "OnEvent", T.Update)
end

function T.Toggle()
	if UnitLevel("player") < 10 then return end
	build()
	if T.frame:IsShown() then HideUIPanel(T.frame) else ShowUIPanel(T.frame) end
end

ToggleTalentFrame = T.Toggle
end)
