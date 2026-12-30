ForeverUI_File(function() setfenv(1, ForeverUI_Env)
-- The mounts, companions and toys of Turtle WoW in a window of their own: search, favorites, a random
-- one with /mount and /companion. The game keeps them as spells in tabs of the spellbook; it can not
-- show their models before they are called. After DragonUI's collections.

local ForeverUI = ForeverUI or {}
_G.ForeverUI = ForeverUI

local R, X, K, P, D = ForeverUI.More, ForeverUI.Extras, ForeverUI.Kit, ForeverUI.Panel, ForeverUI.PanelTexts
local Tpl = ForeverUI.Templates
local M = {}
ForeverUI.Mounts = M

local WIDTH, HEIGHT, ROW, ROWS = 640, 500, 40, 9
-- the tabs of the spellbook, by the icon the server gives them
local KINDS = {
	{ id = "mounts", icon = "interface\\icons\\ability_mount_ridinghorse", name = D["Mounts"], act = D["Mount"] },
	{ id = "pets", icon = "interface\\icons\\spell_shaman_hex", name = D["Companions"], act = D["Summon"] },
	{ id = "toys", icon = "interface\\icons\\inv_misc_toy_10", name = D["Toys"], act = D["Use"] },
}

local function favorites()
	local db = X.DB()
	db.favorites = db.favorites or {}
	return db.favorites
end

-- { slot, name, icon } of a kind, favorites first
function M.List(kind)
	local list, liked = {}, favorites()
	for i = 1, GetNumSpellTabs() or 0 do
		local _, texture, offset, count = GetSpellTabInfo(i)
		if texture and string.lower(texture) == kind.icon then
			for slot = offset + 1, offset + count do
				local name = GetSpellName(slot, "spell")
				if name and not IsPassiveSpell(slot, "spell") then
					list[_len(list) + 1] = { slot = slot, name = name, icon = GetSpellTexture(slot, "spell"), liked = liked[name] }
				end
			end
		end
	end
	table.sort(list, function(a, b)
		if a.liked ~= b.liked then return a.liked and true or false end
		return a.name < b.name
	end)
	return list
end

function M.Random(kind)
	local list, liked = M.List(kind), {}
	for _, o in ipairs(list) do if o.liked then liked[_len(liked) + 1] = o end end
	if _len(liked) > 0 then list = liked end
	if _len(list) == 0 then
		DEFAULT_CHAT_FRAME:AddMessage("|cffffd100ForeverUI|r: " .. D["Nothing here yet."], 1, 1, 1)
		return
	end
	CastSpell(list[math.random(1, _len(list))].slot, "spell")
end

-- ------------------------------------------------------------------- What it says about one

local reader
local function words(slot)
	if not reader then reader = CreateFrame("GameTooltip", "ForeverUIMountReader", nil, "GameTooltipTemplate") end
	reader:SetOwner(UIParent, "ANCHOR_NONE")
	reader:SetSpell(slot, "spell")
	local text
	for i = 2, reader:NumLines() or 0 do
		local line = _G["ForeverUIMountReaderTextLeft" .. i]
		local s = line and line:GetText()
		if s and s ~= "" then text = (text and text .. "\n" or "") .. s end
	end
	reader:Hide()
	return text or ""
end

-- ------------------------------------------------------------------- The window

local window, kind, chosen, top = nil, KINDS[1], nil, 0
local shown = {}

local function visible()
	local text = string.lower(window.search:GetText() or "")
	shown = {}
	for _, o in ipairs(M.List(kind)) do
		if text == "" or string.find(string.lower(o.name), text, 1, true) then shown[_len(shown) + 1] = o end
	end
end

local function detail()
	local o, side = nil, window.side
	for _, s in ipairs(shown) do if s.name == chosen then o = s end end
	o = o or shown[1]
	chosen = o and o.name
	X.Shown(side, o)
	if not o then return end
	side.slot = o.slot
	_M.SetTexture(side.icon, o.icon)
	side.name:SetText(o.name)
	side.words:SetText(words(o.slot))
	side.use.SetLabel(kind.act)
	side.like.SetLabel(o.liked and D["Remove Favorite"] or D["Favorite"])
end

function M.Update()
	if not window or not window:IsShown() then return end
	visible()
	detail()
	local most = math.max(0, _len(shown) - ROWS)
	top = math.max(0, math.min(top, most))
	for i, row in ipairs(window.rows) do
		local o = shown[top + i]
		row.item = o
		if o then
			_M.SetTexture(row.icon, o.icon)
			row.name:SetText(o.name)
			X.Shown(row.star, o.liked)
			X.Shown(row.mark, o.name == chosen)
			row:Show()
		else
			row:Hide()
		end
	end
	for i, tab in ipairs(window.tabs) do tab.Select(KINDS[i] == kind) end
	X.Shown(window.empty, _len(shown) == 0)
	window.count:SetText(string.format(D["%d collected"], _len(M.List(kind))))
	local bar = window.bar
	bar.quiet = true
	bar:SetMinMaxValues(0, math.max(1, most))
	bar:SetValue(top)
	bar.quiet = nil
	X.Shown(bar, most > 0)
end

local function build()
	local f = CreateFrame("Frame", "ForeverUIMounts", UIParent)
	window = f
	M.frame = f
	f:Hide()
	K.Size(f, WIDTH, HEIGHT)
	f:SetToplevel(true)
	f:EnableMouse(true)
	f:SetPoint("TOP", UIParent, "TOP", 0, -100)
	f.skin = Tpl.PortraitWindow(f, { portrait = "Interface\\Icons\\Ability_Mount_RidingHorse", portraitSide = 60, portraitX = -5, portraitY = 7, title = D["Pets & Mounts"] })
	if SetPortraitToTexture then SetPortraitToTexture(f.skin.portrait, "Interface\\Icons\\Ability_Mount_RidingHorse") end
	local close = CreateFrame("Button", nil, f, "UIPanelCloseButton")
	close:SetPoint("TOPRIGHT", f, "TOPRIGHT", 1, 1)
	_M.SetScript(close, "OnClick", function() f:Hide() end)
	Tpl.CloseButton(close, f)
	close:SetFrameLevel(f:GetFrameLevel() + 22)
	table.insert(UISpecialFrames, "ForeverUIMounts")

	f.tabs = {}
	local x = 66
	for i, k in ipairs(KINDS) do local k = k; local k = k
		local tab = P.Tab(f, k.name, function()
			kind, chosen, top = k, nil, 0
			M.Update()
		end)
		tab:SetPoint("BOTTOMLEFT", f, "TOPLEFT", x, -58)
		x = x + _M.GetWidth(tab) + 2
		f.tabs[i] = tab
	end
	f.search = P.Search("ForeverUIMountsSearch", f, 180, SEARCH or "Search", function()
		top = 0
		M.Update()
	end)
	f.search:SetPoint("TOPRIGHT", f, "TOPRIGHT", -14, -32)

	local list = K.Panel(CreateFrame("Frame", nil, f), { 0, 0, 0, 0.45 }, K.color.line)
	list:SetPoint("TOPLEFT", f, "TOPLEFT", 12, -62)
	K.Size(list, 290, ROWS * ROW + 8)
	list:EnableMouseWheel(true)
	_M.SetScript(list, "OnMouseWheel", function(self, delta)
		top = top - delta * 3
		M.Update()
	end)
	f.rows = {}
	for i = 1, ROWS do
		local row = CreateFrame("Button", nil, list)
		K.Size(row, 262, ROW - 2)
		row:SetPoint("TOPLEFT", list, "TOPLEFT", 4, -4 - (i - 1) * ROW)
		row.mark = P.Art(row, "options_list_active", "BACKGROUND", true)
		row.mark:SetAllPoints(row)
		local over = P.Art(row, "options_list_hover", "HIGHLIGHT", true)
		over:SetAllPoints(row)
		row.icon = _M.CreateTexture(row, nil, "ARTWORK")
		K.Size(row.icon, 32)
		row.icon:SetPoint("LEFT", row, "LEFT", 4, 0)
		row.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
		row.name = K.Text(row, 13, K.color.gold)
		row.name:SetPoint("LEFT", row.icon, "RIGHT", 8, 0)
		row.name:SetWidth(192)
		row.name:SetHeight(14)
		row.star = _M.CreateTexture(row, nil, "OVERLAY")
		_M.SetTexture(row.star, "Interface\\TargetingFrame\\UI-RaidTargetingIcons")
		row.star:SetTexCoord(0, 0.25, 0, 0.25)
		K.Size(row.star, 14)
		row.star:SetPoint("RIGHT", row, "RIGHT", -6, 0)
		row:RegisterForDrag("LeftButton")
		_M.RegisterForClicks(row, "LeftButtonUp", "RightButtonUp")
		_M.SetScript(row, "OnDragStart", function(self) if self.item then PickupSpell(self.item.slot, "spell") end end)
		_M.SetScript(row, "OnClick", function(self, button)
			if not self.item then return end
			PlaySound("igMainMenuOptionCheckBoxOn")
			chosen = self.item.name
			if button == "RightButton" then CastSpell(self.item.slot, "spell") end
			M.Update()
		end)
		_M.SetScript(row, "OnDoubleClick", function(self) if self.item then CastSpell(self.item.slot, "spell") end end)
		_M.SetScript(row, "OnEnter", function(self)
			if not self.item then return end
			GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
			GameTooltip:SetSpell(self.item.slot, "spell")
			GameTooltip:AddLine(D["Right click: use. Drag: onto an action bar."], 0.5, 0.5, 0.5)
			GameTooltip:Show()
		end)
		_M.SetScript(row, "OnLeave", function() GameTooltip:Hide() end)
		f.rows[i] = row
	end
	local bar = CreateFrame("Slider", "ForeverUIMountsBar", list)
	bar:SetOrientation("VERTICAL")
	bar:SetWidth(16)
	bar:SetPoint("TOPRIGHT", list, "TOPRIGHT", -3, -6)
	bar:SetPoint("BOTTOMRIGHT", list, "BOTTOMRIGHT", -3, 6)
	bar:SetThumbTexture("Interface\\Buttons\\WHITE8X8")
	bar:GetThumbTexture():SetWidth(16)
	bar:GetThumbTexture():SetHeight(60)
	bar:EnableMouse(true)
	bar:SetMinMaxValues(0, 1)
	bar:SetValueStep(1)
	Tpl.Bar(bar)
	_M.SetScript(bar, "OnValueChanged", function(self, v)
		if self.quiet then return end
		top = math.floor((v or 0) + 0.5)
		M.Update()
	end)
	f.bar = bar
	f.empty = K.Text(list, 13, K.color.gray, "CENTER")
	f.empty:SetPoint("CENTER", list, "CENTER", 0, 0)
	f.empty:SetWidth(240)
	f.empty:SetText(D["Nothing here yet."])

	local side = K.Panel(CreateFrame("Frame", nil, f), { 0, 0, 0, 0.45 }, K.color.line)
	side:SetPoint("TOPLEFT", list, "TOPRIGHT", 8, 0)
	side:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -12, HEIGHT - 62 - ROWS * ROW - 8)
	f.side = side
	local pick = CreateFrame("Button", nil, side)
	K.Size(pick, 72)
	pick:SetPoint("TOP", side, "TOP", 0, -36)
	pick:RegisterForDrag("LeftButton")
	_M.SetScript(pick, "OnDragStart", function() PickupSpell(side.slot, "spell") end)
	_M.SetScript(pick, "OnClick", function() CastSpell(side.slot, "spell") end)
	K.Panel(pick, { 0, 0, 0, 1 }, K.color.bronze)
	side.icon = _M.CreateTexture(pick, nil, "ARTWORK")
	side.icon:SetPoint("TOPLEFT", pick, "TOPLEFT", 2, -2)
	side.icon:SetPoint("BOTTOMRIGHT", pick, "BOTTOMRIGHT", -2, 2)
	side.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
	side.name = K.Text(side, 18, K.color.gold, "CENTER")
	side.name:SetPoint("TOP", pick, "BOTTOM", 0, -14)
	side.name:SetWidth(280)
	side.words = K.Text(side, 12, K.color.white, "CENTER")
	side.words:SetPoint("TOP", side.name, "BOTTOM", 0, -12)
	side.words:SetWidth(270)
	side.use = P.Button(side, D["Summon"], function() CastSpell(side.slot, "spell") end, 120)
	side.use:SetPoint("BOTTOMRIGHT", side, "BOTTOM", -5, 14)
	side.like = P.Button(side, D["Favorite"], function()
		favorites()[chosen] = not favorites()[chosen] or nil
		M.Update()
	end, 120)
	side.like:SetPoint("BOTTOMLEFT", side, "BOTTOM", 5, 14)

	f.count = K.Text(f, 12, K.color.gray)
	f.count:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 18, 24)
	f.random = P.Button(f, D["Random Favorite"], function() M.Random(kind) end, 160)
	f.random:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -14, 18)

	_M.SetScript(f, "OnShow", function()
		PlaySound("igSpellBookOpen")
		M.Update()
	end)
	_M.SetScript(f, "OnHide", function() PlaySound("igSpellBookClose") end)
	_M.RegisterEvent(f, "SPELLS_CHANGED")
	_M.SetScript(f, "OnEvent", function() M.Update() end)
	local Stack = ForeverUI.WindowStack
	Stack.makeMovable(f, f, "mounts")
	Stack.fitToScreen("mounts", f, f, 0, -100, 40, 40)
	Stack.register("mounts", f, function() return { f } end)
end

function M.Toggle()
	if not window then build() end
	X.Shown(window, not window:IsShown())
end
_G["ForeverUI_ToggleMounts"] = M.Toggle

_G["SLASH_FOREVERUIMOUNTS1"] = "/mounts"
SlashCmdList["FOREVERUIMOUNTS"] = M.Toggle
_G["SLASH_FOREVERUIMOUNT1"] = "/mount"
SlashCmdList["FOREVERUIMOUNT"] = function() M.Random(KINDS[1]) end
_G["SLASH_FOREVERUICOMPANION1"] = "/companion"
SlashCmdList["FOREVERUICOMPANION"] = function() M.Random(KINDS[2]) end
_G["BINDING_NAME_FOREVERUIMOUNTS"] = D["Pets & Mounts"]
_G["BINDING_HEADER_FOREVERUIWINDOWS"] = "ForeverUI"

R.Add("panels/mounts", D["Pets & Mounts"], nil, {
	{ "button", M.Toggle, D["Open the Window"], D["Your mounts, companions and toys. /mounts opens it too, or a key (Key Bindings, ForeverUI). /mount calls a random favorite, /companion a random companion."] },
})
end)
