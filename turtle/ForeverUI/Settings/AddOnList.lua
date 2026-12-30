ForeverUI_File(function() setfenv(1, ForeverUI_Env)
-- The addon manager inside the game, from the Esc menu or with /addons: what belongs together lies
-- under one line, and nothing changes until it is confirmed. After DragonUI's addonmanager.lua.

local ForeverUI = ForeverUI or {}
_G.ForeverUI = ForeverUI

local A = {}
ForeverUI.AddOnList = A

local X, K, Motion, T = ForeverUI.Extras, ForeverUI.Kit, ForeverUI.Motion, ForeverUI.OptionsTexts
local D, P                     -- (Panel.lua comes later)
local WIDTH, HEIGHT, ROW = 620, 479, 22
local LEAST, MOST = { 520, 300 }, { 1400, 1000 }
local STEPS = { 75, 90, 100, 110, 125, 150, 175, 200 }
local GOLD, OFF, RED = { 1, 0.82, 0 }, { 0.5, 0.5, 0.5 }, { 1, 0.15, 0.1 }

local window
local rows, start, shut = {}, {}, {}
local version, confirmed
local function needed(i)
	if not _G["GetAddOnDependencies"] then return nil end
	return GetAddOnDependencies(i)
end
A.rows = rows

local function plain(text)
	text = string.gsub(text or "", "|c%x%x%x%x%x%x%x%x", "")
	return (string.gsub(text, "|r", ""))
end
local function info(i)
	local name, title, notes, enabled, loadable, reason = GetAddOnInfo(i)
	enabled = enabled and enabled ~= 0 and true or false
	return name, title or name, plain(notes), enabled, loadable, reason
end

-- ------------------------------------------------------------------- Icons
-- of the addon itself where it names one, or of what it is about; else its first letter

local ICONS = { foreverui = "INV_Misc_Head_Dragon_01", atlas = "INV_Misc_Map_01", ["atlasloot"] = "INV_Box_01", aux = "INV_Misc_Coin_01", ["aux-addon"] = "INV_Misc_Coin_01",
	bagnon = "INV_Misc_Bag_07", bigwigs = "INV_Misc_Head_Dragon_01", decursive = "Spell_Nature_RemoveCurse", gatherer = "INV_Misc_Flower_02",
	healbot = "Spell_Holy_FlashHeal", healcomm = "Spell_Holy_Heal", omen = "Ability_Warrior_Sunder", outfitter = "INV_Chest_Plate12", postal = "INV_Letter_15",
	questie = "INV_Misc_Book_09", pfquest = "INV_Misc_Book_09", ["pfquest-turtle"] = "INV_Misc_Book_09", tomtom = "INV_Misc_Map_01", trinketmenu = "INV_Jewelry_Talisman_07",
	shagudps = "Spell_Lightning_LightningBolt01", dpsmate = "Spell_Lightning_LightningBolt01", bettercharacterstats = "INV_Chest_Plate12",
	cleveroidmacros = "Ability_Rogue_Disguise", supercleveroidmacros = "Ability_Rogue_Disguise", twthreat = "Ability_Warrior_Sunder", minimapbuttonbag = "INV_Misc_Bag_08" }

local function letter(text)
	for i = 1, string.len(text) do
		local c = string.byte(text, i)
		if c >= 194 then return string.sub(text, i, i + (c >= 240 and 3 or c >= 224 and 2 or 1)) end
		if string.find(string.sub(text, i, i), "%w") then return string.upper(string.sub(text, i, i)) end
	end
	return "?"
end
-- the same for a name every time
local function tint(name)
	local n = 0
	for i = 1, string.len(name) do n = math.mod(n * 31 + string.byte(name, i), 360) end
	local h = n / 60
	local s = math.floor(h)
	local f, v, low = h - s, 0.55, 0.3
	local down, up = v - (v - low) * f, low + (v - low) * f
	local all = { { v, up, low }, { down, v, low }, { low, v, up }, { low, down, v }, { up, low, v }, { v, low, down } }
	return unpack(all[s + 1])
end
local function icon(row, i, name, title)
	local file = GetAddOnMetadata(i, "X-IconTexture") or GetAddOnMetadata(i, "X-Icon")
	local known = ICONS[string.lower(name)]
	if (not file or file == "") and known then file = "Interface\\Icons\\" .. known end
	if file and file ~= "" then
		_M.SetTexture(row.icon, file)
		row.icon:SetVertexColor(1, 1, 1)
		if string.find(string.lower(file), "interface.icons") then row.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93) else row.icon:SetTexCoord(0, 1, 0, 1) end
		row.letter:SetText("")
	else
		_M.SetTexture(row.icon, "Interface\\Buttons\\WHITE8X8")
		row.icon:SetTexCoord(0, 1, 0, 1)
		row.icon:SetVertexColor(tint(string.lower(name)))
		row.letter:SetText(letter(plain(title)))
	end
end

-- ------------------------------------------------------------------- What belongs together

local tree = {}
local function arrange()
	tree = {}
	local at, under = {}, {}
	for i = 1, GetNumAddOns() do at[string.lower((GetAddOnInfo(i)))] = i end
	for i = 1, GetNumAddOns() do
		-- up to the addon that needs no other
		local top, seen = i, {}
		while not seen[top] do
			seen[top] = true
			local need = needed(top)
			if need and at[string.lower(need)] then top = at[string.lower(need)] end
		end
		if seen[i] and top ~= i then
			under[top] = under[top] or {}
			table.insert(under[top], i)
		else
			tree[_len(tree) + 1] = { index = i }
		end
	end
	for _, one in ipairs(tree) do one.children = under[one.index] end
end

local function matches(i, want)
	local name, title = GetAddOnInfo(i)
	return want == "" or string.find(string.lower(name .. " " .. plain(title)), want, 1, true)
end
local function lines()
	local want = window and string.lower(window.search:GetText() or "") or ""
	local list = {}
	for _, one in ipairs(tree) do
		local own, any = matches(one.index, want), false
		for _, child in ipairs(one.children or {}) do any = any or matches(child, want) end
		if own or any then
			list[_len(list) + 1] = { index = one.index, parent = one.children ~= nil }
			if one.children and not shut[(GetAddOnInfo(one.index))] then
				for _, child in ipairs(one.children) do
					if own or matches(child, want) then list[_len(list) + 1] = { index = child, child = true } end
				end
			end
		end
	end
	return list
end

-- ------------------------------------------------------------------- Lines

local function make(n)
	local row = CreateFrame("Button", nil, window.scroll.child)
	row:SetHeight(ROW)
	row:SetPoint("TOPLEFT", window.scroll.child, "TOPLEFT", 0, -(n - 1) * ROW)
	row.over = _M.CreateTexture(row, nil, "BACKGROUND")
	_M.SetTexture(row.over, 1, 0.82, 0, 0.08)
	row.over:SetAllPoints(row)
	row.over:Hide()
	row.box = P.Art(row, "checkbox-minimal", "BORDER", true)
	row.box:SetWidth(24)
	row.box:SetHeight(23)
	row.mark = P.Art(row, "checkmark-minimal", "ARTWORK", true)
	row.mark:SetAllPoints(row.box)
	row.icon = _M.CreateTexture(row, nil, "ARTWORK")
	row.icon:SetWidth(16)
	row.icon:SetHeight(16)
	row.icon:SetPoint("LEFT", row.box, "RIGHT", 4, 0)
	row.letter = K.Text(row, 11, { 1, 1, 1 }, "CENTER", "OVERLAY")
	row.letter:SetPoint("CENTER", row.icon, "CENTER", 0, 0)
	row.state = K.Text(row, 11, OFF, "RIGHT")
	row.state:SetPoint("RIGHT", row, "RIGHT", -6, 0)
	row.title = K.Text(row, 12, GOLD)
	row.title:SetPoint("LEFT", row.icon, "RIGHT", 8, 0)
	row.title:SetPoint("RIGHT", row.state, "LEFT", -10, 0)
	row.title:SetHeight(14)
	local fold = CreateFrame("Button", nil, row)
	row.fold = fold
	fold:SetWidth(16)
	fold:SetHeight(16)
	fold:SetPoint("LEFT", row, "LEFT", 6, 0)
	fold:SetHighlightTexture("Interface\\Buttons\\UI-PlusButton-Hilight")
	_M.SetScript(fold, "OnClick", function()
		local name = GetAddOnInfo(row.index)
		shut[name] = not shut[name] or nil
		A.Fill()
	end)
	_M.SetScript(row, "OnClick", function(self)
		local name, _, _, enabled = info(self.index)
		-- with it this window would be gone
		if name == "ForeverUI" then return end
		PlaySound(enabled and "igMainMenuOptionCheckBoxOff" or "igMainMenuOptionCheckBoxOn")
		if enabled then DisableAddOn(self.index) else EnableAddOn(self.index) end
		A.Paint()
	end)
	_M.SetScript(row, "OnEnter", function(self)
		self.over:Show()
		local name, title, notes = info(self.index)
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		GameTooltip:SetText(title, 1, 1, 1)
		if notes ~= "" then GameTooltip:AddLine(notes, 1, 0.8, 0, 1) end
		local v = GetAddOnMetadata(self.index, "Version")
		if v then GameTooltip:AddLine(string.format(T.version, v), 0.6, 0.6, 0.6) end
		local needs = { needed(self.index) }
		if _len(needs) > 0 then GameTooltip:AddLine(string.format(T.needs, table.concat(needs, ", ")), 0.6, 0.6, 0.6, 1) end
		GameTooltip:Show()
	end)
	_M.SetScript(row, "OnLeave", function(self)
		self.over:Hide()
		GameTooltip:Hide()
	end)
	rows[n] = row
	return row
end

function A.Paint()
	local on = {}
	for i = 1, GetNumAddOns() do
		local name, _, _, enabled = info(i)
		on[string.lower(name)] = enabled
	end
	for _, row in ipairs(rows) do
		if row.index then
			local name, _, _, enabled, _, reason = info(row.index)
			local missing
			for _, need in ipairs({ needed(row.index) }) do
				if on[string.lower(need)] == false then missing = true end
			end
			local text, color, titled = "", OFF, GOLD
			if name == "ForeverUI" then
				text = D["Protected"]
			elseif not enabled then
				text, titled = _G["ADDON_DISABLED"] or D["Disabled"], OFF
			elseif missing then
				text, color, titled = D["Parent Disabled"], RED, RED
			elseif reason and reason ~= "DISABLED" and not IsAddOnLoaded(row.index) then
				text, color, titled = _G["ADDON_" .. reason] or reason, RED, RED
			elseif IsAddOnLoadOnDemand(row.index) then
				text = _G["ADDON_DEMAND_LOADED"] or T.onDemand
			end
			row.state:SetText(text)
			row.state:SetTextColor(color[1], color[2], color[3])
			row.title:SetTextColor(titled[1], titled[2], titled[3])
			X.Shown(row.mark, enabled)
			row.box:SetAlpha(name == "ForeverUI" and 0.5 or 1)
			row.mark:SetAlpha(name == "ForeverUI" and 0.5 or 1)
		end
	end
	local n = 0
	for i = 1, GetNumAddOns() do
		local name, _, _, enabled = info(i)
		if start[name] ~= nil and start[name] ~= enabled then n = n + 1 end
	end
	window.count:SetText(n == 0 and "" or n == 1 and T.pendingOne or string.format(T.pendingMany, n))
end

function A.Fill()
	if not window or not window.scroll then return end
	local list = lines()
	local width = _M.GetWidth(window.scroll)
	window.scroll.child:SetWidth(width)
	for n, line in ipairs(list) do
		local row = rows[n] or make(n)
		local name, title = info(line.index)
		row.index = line.index
		row:SetWidth(width)
		row.box:ClearAllPoints()
		row.box:SetPoint("LEFT", row, "LEFT", line.child and 36 or 24, 0)
		row.title:SetText(title)
		icon(row, line.index, name, title)
		X.Shown(row.fold, line.parent)
		if line.parent then
			row.fold:SetNormalTexture("Interface\\Buttons\\" .. (shut[name] and "UI-PlusButton-Up" or "UI-MinusButton-Up"))
		end
		row:Show()
	end
	for i = _len(list) + 1, _len(rows) do
		rows[i].index = nil
		rows[i]:Hide()
	end
	window.scroll.Fit(_len(list) * ROW)
	A.Paint()
end

-- ------------------------------------------------------------------- The window

local function all(on)
	return function()
		for i = 1, GetNumAddOns() do
			if on then EnableAddOn(i) elseif GetAddOnInfo(i) ~= "ForeverUI" then DisableAddOn(i) end
		end
		A.Paint()
	end
end

local function memory()
	window.memory:SetText(D["Addon Memory:"] .. string.format(" %.1f MB", (gcinfo()) / 1024))
end

local function scaled()
	local s = (X.DB().addonsScale or 100) / 100
	window:SetScale(math.min(s, _M.GetHeight(UIParent) / (_M.GetHeight(window) + 16), _M.GetWidth(UIParent) / (_M.GetWidth(window) + 16)))
end

local function build()
	D, P = ForeverUI.PanelTexts, ForeverUI.Panel
	local f = P.Window("ForeverUIAddOns", D["Addon Manager"])
	window = f
	A.window = f
	f:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
	f:SetMinResize(LEAST[1], LEAST[2])
	f:SetMaxResize(MOST[1], MOST[2])
	local saved = X.DB().addonsSize or { WIDTH, HEIGHT }
	K.Size(f, saved[1], saved[2])
	_M.SetScript(f.close, "OnClick", function() f:Hide() end)
	-- the ground of the settings has a column for its list at the left
	for _, r in ipairs({ _M.GetRegions(f.inset) }) do r:Hide() end
	K.Panel(f.inset, { 0.05, 0.04, 0.03, 0.55 }, { 0.3, 0.24, 0.16 })

	version = ForeverUI.More.CVar("checkAddonVersion")
	if version then
		local old = P.Check(f, D["Load out of date AddOns"], nil, function(on) SetCVar("checkAddonVersion", on and "0" or "1") end)
		old:SetPoint("TOPLEFT", f, "TOPLEFT", 44, -32)
		old.Fit(230)
		old:SetHeight(28)
		f.old = old
	end
	-- the size of the window, by steps
	local cog = CreateFrame("Button", nil, f)
	cog:SetWidth(20)
	cog:SetHeight(20)
	cog:SetPoint("TOPRIGHT", f, "TOPRIGHT", -20, -36)
	_M.RegisterForClicks(cog, "LeftButtonUp", "RightButtonUp")
	for _, layer in ipairs({ "ARTWORK", "HIGHLIGHT" }) do
		local t = _M.CreateTexture(cog, nil, layer)
		_M.SetTexture(t, "Interface\\Icons\\INV_Misc_Gear_01")
		t:SetTexCoord(0.08, 0.92, 0.08, 0.92)
		t:SetAllPoints(cog)
		if layer == "HIGHLIGHT" then
			t:SetBlendMode("ADD")
			t:SetAlpha(0.4)
		end
	end
	local function tip(self)
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		GameTooltip:SetText(D["Scale"] .. ": " .. (X.DB().addonsScale or 100) .. "%", 1, 1, 1)
		GameTooltip:AddLine(D["Left click: bigger. Right click: smaller."], 1, 0.82, 0)
		GameTooltip:Show()
	end
	_M.SetScript(cog, "OnClick", function(self, button)
		local now, at = X.DB().addonsScale or 100, 3
		for i, step in ipairs(STEPS) do if step == now then at = i end end
		at = math.max(1, math.min(_len(STEPS), at + ((button or _G["arg1"]) == "RightButton" and -1 or 1)))
		X.DB().addonsScale = STEPS[at] ~= 100 and STEPS[at] or nil
		scaled()
		tip(self)
	end)
	_M.SetScript(cog, "OnEnter", tip)
	_M.SetScript(cog, "OnLeave", function() GameTooltip:Hide() end)
	f.search = P.Search("ForeverUIAddOnsSearch", f, 170, _G["SEARCH"] or T.search, function() A.Fill() end)
	f.search:SetPoint("RIGHT", cog, "LEFT", -6, 0)
	f.search:SetFrameLevel(f:GetFrameLevel() + 5)

	f.memory = K.Text(f.inset, 11, { 1, 1, 1 })
	f.memory:SetPoint("TOPLEFT", f.inset, "TOPLEFT", 12, -8)
	f.count = K.Text(f.inset, 11, { 1, 0.6, 0.1 }, "RIGHT")
	f.count:SetPoint("TOPRIGHT", f.inset, "TOPRIGHT", -12, -8)
	local rule = P.Divider(f.inset)
	rule:SetPoint("TOPLEFT", f.inset, "TOPLEFT", 6, -25)
	rule:SetPoint("TOPRIGHT", f.inset, "TOPRIGHT", -6, -25)
	f.scroll = P.Scroll(f.inset, "ForeverUIAddOnsScroll")
	f.scroll:SetPoint("TOPLEFT", f.inset, "TOPLEFT", 4, -30)

	local on = P.Button(f, D["Enable All"], all(true), 110)
	on:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 20, 14)
	local off = P.Button(f, D["Disable All"], all(false), 110)
	off:SetPoint("LEFT", on, "RIGHT", 5, 0)
	local cancel = P.Button(f, _G["CANCEL"], function() f:Hide() end, 80)
	cancel:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -20, 14)
	local ok = P.Button(f, D["OK / Reload"], function()
		confirmed = true
		ReloadUI()
	end, 100)
	ok:SetPoint("RIGHT", cancel, "LEFT", -5, 0)

	local function fit()
		f.scroll:SetWidth(_M.GetWidth(f) - 2 * P.margin.side - 30)
		f.scroll:SetHeight(_M.GetHeight(f) - P.margin.top - P.margin.bottom - 36)
		A.Fill()
	end
	P.Grip(f, function()
		X.DB().addonsSize = { _M.GetWidth(f), _M.GetHeight(f) }
		fit()
	end)
	fit()
	_M.SetScript(f, "OnHide", function()
		f:StopMovingOrSizing()
		PlaySound("igMainMenuClose")
		-- without the reload all goes back as it was
		if confirmed then return end
		for i = 1, GetNumAddOns() do
			local name, _, _, enabled = info(i)
			if start[name] ~= nil and start[name] ~= enabled then
				if start[name] then EnableAddOn(i) else DisableAddOn(i) end
			end
		end
		if version then SetCVar("checkAddonVersion", version) end
		start = {}
	end)
	f.wait = 0
	_M.SetScript(f, "OnUpdate", function(self, elapsed)
		f.wait = f.wait + (elapsed or 0)
		if f.wait < 5 then return end
		f.wait = 0
		memory()
	end)
	table.insert(UISpecialFrames, "ForeverUIAddOns")
end

function A.Open()
	if window and window:IsShown() then return end
	arrange()
	for i = 1, GetNumAddOns() do
		local name, _, _, enabled = info(i)
		start[name] = enabled
	end
	if not window then build() end
	version = ForeverUI.More.CVar("checkAddonVersion")
	if window.old then window.old.Set(version == "0") end
	scaled()
	Motion.Open(window)
	memory()
	A.Fill()
	PlaySound("igMainMenuOpen")
end
function A.Toggle() if window and window:IsShown() then window:Hide() else A.Open() end end

_G["SLASH_FOREVERUIADDONS1"] = "/addons"
SlashCmdList["FOREVERUIADDONS"] = A.Toggle

-- in the Esc menu, unless something already put such a list there (GameMenu.lua places it)
X.Late(function()
	if _G["GameMenuButtonAddOns"] or not GameMenuFrame then return end
	local b = CreateFrame("Button", "ForeverUIGameMenuButtonAddOns", GameMenuFrame, "GameMenuButtonTemplate")
	b:SetText(T.addons)
	_M.SetScript(b, "OnClick", function()
		PlaySound("igMainMenuOption")
		HideUIPanel(GameMenuFrame)
		A.Open()
	end)
	ForeverUI.GameMenu.Layout()
end)
end)
