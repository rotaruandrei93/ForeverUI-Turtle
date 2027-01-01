ForeverUI_File(function() setfenv(1, ForeverUI_Env)
-- Click casting: a spell, a macro or an action on each mouse button, alone or with Shift, Ctrl or Alt, for
-- a click on the frame of someone in the group. Chosen in a small window: with that open, a click on a spell in
-- the spellbook casts nothing, it gives the spell that button. A button without a choice does what it did.

local ForeverUI = ForeverUI or {}
_G.ForeverUI = ForeverUI

local C = {}
ForeverUI.ClickCast = C

local R, X, K, P, D = ForeverUI.More, ForeverUI.Extras, ForeverUI.Kit, ForeverUI.Panel, ForeverUI.PanelTexts
local S = ForeverUI.SpellBook

local KEYS = { LeftButton = "BUTTON1", RightButton = "BUTTON2", MiddleButton = "BUTTON3", Button4 = "BUTTON4", Button5 = "BUTTON5",
	WheelUp = "MOUSEWHEELUP", WheelDown = "MOUSEWHEELDOWN" }
local BUTTONS = { "LeftButtonUp", "RightButtonUp", "MiddleButtonUp", "Button4Up", "Button5Up" }

-- spells belong to a character, whatever settings it shares with others
local function list()
	local db = X.DB()
	db.clicks = db.clicks or {}
	local who = (GetRealmName and GetRealmName() or GetCVar("realmName") or "") .. " " .. (UnitName("player") or "")
	db.clicks[who] = db.clicks[who] or {}
	return db.clicks[who]
end
C.List = list

-- the button with what is held down, as the client writes its keys
local function whole(mouse)
	local key = KEYS[mouse or ""]
	if not key then return end
	if IsShiftKeyDown() then key = "SHIFT-" .. key end
	if IsControlKeyDown() then key = "CTRL-" .. key end
	if IsAltKeyDown() then key = "ALT-" .. key end
	return key
end
local function find(key)
	for i, b in ipairs(list()) do
		if b.key == key then return b, i end
	end
end

-- "Shift + Left Click" (the client has no name for the first two buttons)
local function keyText(key)
	local _, _, button = string.find(key, "([^%-]+)$")
	local text = button == "BUTTON1" and D["Left Click"] or button == "BUTTON2" and D["Right Click"] or GetBindingText(button, "KEY_")
	for _, m in ipairs({ { "SHIFT", "Shift" }, { "CTRL", "Ctrl" }, { "ALT", "Alt" } }) do
		if string.find(key, m[1] .. "-", 1, true) then text = m[2] .. " + " .. text end
	end
	return text
end

-- every rank one has of a spell: { slot, rank } ..., the highest last
local function ranks(name)
	local all, i = {}, 1
	while true do
		local spell, rank = GetSpellName(i, "spell")
		if not spell then return all end
		if spell == name then all[_len(all) + 1] = { slot = i, rank = rank or "" } end
		i = i + 1
	end
end
local function macroAt(name)
	local all, own = GetNumMacros()
	for i = 1, 36 do
		if i <= (all or 0) or i > 18 and i <= 18 + (own or 0) then
			if GetMacroInfo(i) == name then return i end
		end
	end
end

-- ------------------------------------------------------------------- What a click does

-- (a name that ends in a bracket, as "Faerie Fire (Feral)", would be read as one with its rank)
local function words(b)
	if b.rank and b.rank ~= "" then return b.name .. "(" .. b.rank .. ")" end
	return string.find(b.name, "(", 1, true) and b.name .. "()" or b.name
end

local function cast(text, unit)
	if _G["SUPERWOW_VERSION"] or _G["SUPERWOW_STRING"] then
		_G["CastSpellByName"](text, unit)
		if SpellIsTargeting() then SpellTargetUnit(unit) end
		return
	end
	-- the client alone casts at the target: that changes for this moment
	local had, same = UnitExists("target"), UnitIsUnit("target", unit)
	if not same then TargetUnit(unit) end
	_G["CastSpellByName"](text)
	if SpellIsTargeting() then SpellTargetUnit(unit) end
	if SpellIsTargeting() then SpellStopTargeting() end
	if same then return end
	if had then TargetLastTarget() else ClearTarget() end
end

-- line by line through the line of the chat, as the client's own macros go; whom one points at is [@mouseover]
local function macro(name, unit)
	local id = macroAt(name)
	if not id then return end
	local macros = _G["CleveRoids"]
	if macros and macros.SetMouseoverFrom then macros.SetMouseoverFrom("foreverclick", unit) end
	if _G["RunMacro"] then
		_G["RunMacro"](id)
	else
		local _, _, body = GetMacroInfo(id)
		local box = _G["ChatFrameEditBox"]
		local draft = box:GetText()
		for line in string.gmatch(body or "", "[^\r\n]+") do
			if string.sub(line, 1, 1) ~= "#" then
				box:SetText(line)
				ChatEdit_SendText(box)
			end
		end
		box:SetText(draft or "")
	end
	if macros and macros.ClearMouseoverFrom then macros.ClearMouseoverFrom("foreverclick") end
end

local ACTIONS = {
	{ "target", D["Target"], "Interface\\Icons\\Ability_Hunter_SniperShot", function(unit) TargetUnit(unit) end },
	{ "assist", D["Assist"], "Interface\\Icons\\Ability_DualWield", function(unit) AssistUnit(unit) end },
	{ "menu", D["Open Menu"], "Interface\\Icons\\INV_Misc_Note_01" },
}
local function action(kind)
	for _, a in ipairs(ACTIONS) do if a[1] == kind then return a end end
end

-- true when this click is taken; menu: what opens the menu of that frame
function C.Click(unit, mouse, menu)
	if not R.Get("clickCast") or not unit or not UnitExists(unit) or SpellIsTargeting() or CursorHasItem() then return end
	local b = find(whole(mouse))
	if not b then return end
	if b.kind == "spell" then cast(words(b), unit)
	elseif b.kind == "macro" then macro(b.name, unit)
	elseif b.kind == "menu" then if menu then menu() end
	else action(b.kind)[4](unit) end
	return true
end

-- ------------------------------------------------------------------- The frames

-- the client's own functions for a click, by name, as its frames call them
local function wrap(name, unitOf, others)
	local old = _G[name]
	if type(old) ~= "function" then return end
	_G[name] = function(a, b)
		local mouse = type(a) == "string" and a or _G["arg1"]
		if not others or R.Get("clickOthers") then
			local function menu()
				local was = _G["arg1"]
				_G["arg1"] = "RightButton"
				old(type(a) == "string" and "RightButton" or a, b)
				_G["arg1"] = was
			end
			if C.Click(unitOf(a), mouse, menu) then return end
		end
		-- (the client takes any button but the left one for the right one)
		if mouse ~= "LeftButton" and mouse ~= "RightButton" then return end
		old(a, b)
	end
end
wrap("PartyMemberFrame_OnClick", function(f) return "party" .. (type(f) == "table" and f or this):GetID() end)
wrap("PartyMemberPetFrame_OnClick", function() return "partypet" .. this:GetParent():GetID() end)
wrap("PlayerFrame_OnClick", function() return "player" end, true)
wrap("PetFrame_OnClick", function() return "pet" end, true)
wrap("TargetFrame_OnClick", function() return "target" end, true)
wrap("TargetofTarget_OnClick", function() return "targettarget" end, true)

-- frame, the unit it is for, one of the others
local function frames()
	local all = {}
	local function add(name, unit, other) if _G[name] then all[_len(all) + 1] = { _G[name], unit, other } end end
	for i = 1, 4 do
		add("PartyMemberFrame" .. i, "party" .. i)
		add("PartyMemberFrame" .. i .. "PetFrame", "partypet" .. i)
	end
	add("PlayerFrame", "player", true)
	add("PetFrame", "pet", true)
	add("TargetFrame", "target", true)
	add("TargetofTargetFrame", "targettarget", true)
	for _, f in ipairs(ForeverUI.RaidFrame and ForeverUI.RaidFrame.buttons or {}) do all[_len(all) + 1] = { f } end
	return all
end
local wheeled = {}
-- as many buttons as a mouse has; the wheel only when it is given something, as it then no longer zooms there
function C.Listen()
	local on, wheel = R.Get("clickCast"), false
	for _, b in ipairs(list()) do if string.find(b.key, "WHEEL", 1, true) then wheel = true end end
	for _, e in ipairs(frames()) do
		local f, unit = e[1], e[2]
		if on and unit and not f.foreverClicks then
			f.foreverClicks = true
			_M.RegisterForClicks(f, unpack(BUTTONS))
		end
		local want = on and wheel and (not e[3] or R.Get("clickOthers")) or nil
		if want and not wheeled[f] then
			_M.SetScript(f, "OnMouseWheel", function(self, way) C.Click(unit or f.display or f.unit, way > 0 and "WheelUp" or "WheelDown") end)
		end
		if want ~= wheeled[f] and (want or wheeled[f] ~= nil) then
			wheeled[f] = want or false
			f:EnableMouseWheel(want and true or false)
		end
	end
end

-- the lists of the client's raid window, when it is first opened
local late = CreateFrame("Frame")
_M.RegisterEvent(late, "ADDON_LOADED")
_M.RegisterEvent(late, "RAID_ROSTER_UPDATE")
_M.SetScript(late, "OnEvent", function(self)
	if not self.raid and _G["RaidPulloutButton_OnClick"] then
		self.raid = true
		wrap("RaidPulloutButton_OnClick", function() return this.unit or this:GetParent().unit end)
	end
	if event == "RAID_ROSTER_UPDATE" then C.Listen() end
end)

-- ------------------------------------------------------------------- The window

local window, open
local rows = {}
local ROW = 36

function C.Assign(mouse, kind, name, rank, icon)
	local key = whole(mouse)
	if not key then return end
	local all = list()
	local _, at = find(key)
	if at then table.remove(all, at) end
	table.insert(all, { key = key, kind = kind, name = name, rank = rank, icon = icon })
	-- by button, each alone first
	local function order(b)
		local _, _, button = string.find(b.key, "([^%-]+)$")
		return button .. string.format("%03d", string.len(b.key)) .. b.key
	end
	table.sort(all, function(a, b) return order(a) < order(b) end)
	PlaySound("igMainMenuOptionCheckBoxOn")
	if not R.Get("clickCast") then R.Change("clickCast", true) end
	C.Listen()
	C.Paint(key)
end

local function assignSpell(spell, mouse)
	if spell.passive or spell.pet then return end
	local all = ranks(spell.name)
	local last = all[_len(all)]
	-- (of the highest rank only the name: the next one learned takes its place)
	C.Assign(mouse, "spell", spell.name, last and last.rank ~= spell.rank and spell.rank or nil, spell.icon)
end
local use = S.useSpell
function S.useSpell(spell, mouse)
	if open then return assignSpell(spell, mouse) end
	return use(spell, mouse)
end

local function step(b, way)
	local all = ranks(b.name)
	local at = _len(all)
	for i, r in ipairs(all) do if r.rank == b.rank then at = i end end
	at = math.max(1, math.min(_len(all), at + way))
	b.rank = at < _len(all) and all[at].rank or nil
	C.Paint()
end

local WIDTH, ACROSS, SIDE = 400, 12, 26
local function row(i)
	local w = rows[i]
	if w then return w end
	w = CreateFrame("Frame", nil, window.list.child)
	rows[i] = w
	w:SetHeight(ROW)
	w:SetPoint("TOPLEFT", window.list.child, "TOPLEFT", 0, -ROW * (i - 1))
	w:SetPoint("RIGHT", window.list.child, "RIGHT", 0, 0)
	w.ground = _M.CreateTexture(w, nil, "BACKGROUND")
	_M.SetTexture(w.ground, 1, 1, 1, math.mod(i, 2) == 1 and 0.04 or 0)
	w.ground:SetAllPoints(w)
	w.light = _M.CreateTexture(w, nil, "BORDER")
	_M.SetTexture(w.light, 1, 0.82, 0, 0.18)
	w.light:SetAllPoints(w)
	w.icon = _M.CreateTexture(w, nil, "ARTWORK")
	K.Size(w.icon, 26, 26)
	w.icon:SetPoint("LEFT", w, "LEFT", 5, 0)
	w.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
	w.name = K.Text(w, 12, K.color.white)
	w.sub = K.Text(w, 11, { 0.6, 0.6, 0.6 })
	w.key = K.Text(w, 12, K.color.gold, "RIGHT")
	w.key:SetPoint("RIGHT", w, "RIGHT", -28, 0)
	w.steps = {}
	w:EnableMouse(true)
	_M.SetScript(w, "OnEnter", function(self) if self.full then P.Tip(self, self.full, {}) end end)
	_M.SetScript(w, "OnLeave", function() GameTooltip:Hide() end)
	for _, way in ipairs({ -1, 1 }) do local way = way;
		local way = way
		local b = CreateFrame("Button", nil, w)
		K.Size(b, 11, 19)
		b:SetHitRectInsets(-4, -4, 0, 0)
		local art = P.Art(b, way < 0 and "minimal_sliderbar_button_left" or "minimal_sliderbar_button_right")
		art:SetPoint("CENTER", b, "CENTER", 0, 0)
		_M.SetScript(b, "OnClick", function()
			PlaySound("igMainMenuOptionCheckBoxOn")
			step(w.b, way)
		end)
		w.steps[way] = b
	end
	w.steps[-1]:SetPoint("LEFT", w, "LEFT", 38, -8)
	local x = CreateFrame("Button", nil, w)
	K.Size(x, 18, 18)
	x:SetPoint("RIGHT", w, "RIGHT", -5, 0)
	local cross = K.Text(x, 14, { 0.7, 0.35, 0.3 }, "CENTER")
	cross:SetPoint("CENTER", x, "CENTER", 0, 0)
	cross:SetText("x")
	_M.SetScript(x, "OnEnter", function(self)
		cross:SetTextColor(1, 0.5, 0.4)
		P.Tip(self, D["Remove"], {})
	end)
	_M.SetScript(x, "OnLeave", function()
		cross:SetTextColor(0.7, 0.35, 0.3)
		GameTooltip:Hide()
	end)
	_M.SetScript(x, "OnClick", function()
		local _, at = find(w.b.key)
		if at then table.remove(list(), at) end
		PlaySound("igMainMenuOptionCheckBoxOff")
		C.Listen()
		C.Paint()
	end)
	return w
end

-- lit: the key that was just given something
function C.Paint(lit)
	if not window then return end
	local all = list()
	local at
	window.on.Set(R.Get("clickCast"))
	for i, b in ipairs(all) do
		local w = row(i)
		w.b = b
		w:Show()
		local icon, sub, known, many = b.icon, nil, true, false
		if b.kind == "spell" then
			local have = ranks(b.name)
			known, many = _len(have) > 0, _len(have) > 1
			sub = not known and D["Not learned"] or b.rank or many and D["Highest rank"] or nil
			w.name:SetText(b.name)
		elseif b.kind == "macro" then
			local id = macroAt(b.name)
			known = id ~= nil
			if id then _, icon = GetMacroInfo(id) end
			sub = known and D["Macro"] or D["This macro no longer exists"]
			w.name:SetText(b.name)
		else
			w.name:SetText(action(b.kind)[2])
		end
		_M.SetTexture(w.icon, icon)
		if not w.icon:GetTexture() then _M.SetTexture(w.icon, "Interface\\Icons\\INV_Misc_QuestionMark") end
		_M.SetDesaturated(w.icon, not known and 1 or nil)
		w.name:ClearAllPoints()
		w.name:SetPoint("LEFT", w, "LEFT", 38, sub and 7 or 0)
		w.sub:SetText(sub or "")
		w.sub:ClearAllPoints()
		w.sub:SetPoint("LEFT", w, "LEFT", many and 53 or 38, -8)
		for way, s in pairs(w.steps) do X.Shown(s, many) end
		w.steps[1]:ClearAllPoints()
		w.steps[1]:SetPoint("LEFT", w.sub, "RIGHT", 5, 0)
		local c = known and { 0.6, 0.6, 0.6 } or { 1, 0.4, 0.3 }
		w.sub:SetTextColor(c[1], c[2], c[3])
		w.key:SetText(keyText(b.key))
		-- a long name ends before the keys
		w.name:SetWidth(0)
		local room = WIDTH - 60 - 38 - 28 - 8 - w.key:GetStringWidth()
		w.full = w.name:GetStringWidth() > room and w.name:GetText() or nil
		if w.full then w.name:SetWidth(room) end
		w.name:SetHeight(14)
		X.Shown(w.light, b.key == lit)
		if b.key == lit then at = i end
	end
	for i = _len(all) + 1, _len(rows) do rows[i]:Hide() end
	X.Shown(window.none, _len(all) == 0)
	window.list.Fit(math.max(10, _len(all) * ROW))
	if at then window.list.To((at - 3) * ROW) end
end

-- one of the macros, or of what is no spell: given to the button it is clicked with
local function giver(parent, side, icon, title, click)
	local b = CreateFrame("Button", nil, parent)
	K.Size(b, side, side)
	local t = _M.CreateTexture(b, nil, "ARTWORK")
	t:SetAllPoints(b)
	t:SetTexCoord(0.07, 0.93, 0.07, 0.93)
	_M.SetTexture(t, icon)
	b.icon, b.title = t, title
	local glow = _M.CreateTexture(b, nil, "HIGHLIGHT")
	_M.SetTexture(glow, "Interface\\Buttons\\ButtonHilight-Square")
	glow:SetBlendMode("ADD")
	glow:SetAllPoints(b)
	_M.RegisterForClicks(b, unpack(BUTTONS))
	b:EnableMouseWheel(true)
	_M.SetScript(b, "OnClick", function(self, mouse) click(self, mouse) end)
	_M.SetScript(b, "OnMouseWheel", function(self, way) click(self, way > 0 and "WheelUp" or "WheelDown") end)
	_M.SetScript(b, "OnEnter", function(self) P.Tip(self, self.title, { { D["Click it with the mouse button you want."] } }) end)
	_M.SetScript(b, "OnLeave", function() GameTooltip:Hide() end)
	return b
end

local function macros()
	local all, own = GetNumMacros()
	local n = 0
	for i = 1, 36 do
		if i <= (all or 0) or i > 18 and i <= 18 + (own or 0) then
			local name, icon = GetMacroInfo(i)
			if name then
				n = n + 1
				local b = window.macros[n]
				if not b then
					b = giver(window, SIDE, nil, nil, function(self, mouse) C.Assign(mouse, "macro", self.title, nil, self.icon:GetTexture()) end)
					window.macros[n] = b
					b:SetPoint("TOPLEFT", window, "TOPLEFT", 20 + math.mod(n - 1, ACROSS) * (SIDE + 4), -178 - math.floor((n - 1) / ACROSS) * (SIDE + 4))
				end
				_M.SetTexture(b.icon, icon)
				-- (one without a picture, or with one that the client does not have)
				if not b.icon:GetTexture() then _M.SetTexture(b.icon, "Interface\\Icons\\INV_Misc_QuestionMark") end
				b.title = name
				b:Show()
			end
		end
	end
	for i = n + 1, _len(window.macros) do window.macros[i]:Hide() end
	X.Shown(window.macroWords, n > 0)
	local lines = math.ceil(n / ACROSS)
	local top = n > 0 and 182 + lines * (SIDE + 4) or 160
	window.inset:ClearAllPoints()
	window.inset:SetPoint("TOPLEFT", window, "TOPLEFT", 14, -top)
	window.inset:SetPoint("BOTTOMRIGHT", window, "BOTTOMRIGHT", -14, 42)
	window:SetHeight(top + 42 + 236)
end

local function build()
	window = P.Window("ForeverUIClickCast", D["Click Casting"], true)
	C.window = window
	window:SetWidth(WIDTH)
	window:SetPoint("CENTER", UIParent, "CENTER", 240, 40)
	window.macros = {}
	window.on = P.Check(window, D["Turn On Click Casting"], nil, function(v) R.Change("clickCast", v) end)
	window.on:SetPoint("TOPLEFT", window, "TOPLEFT", 18, -28)
	window.on:SetHeight(window.on.Fit(WIDTH - 40))
	local help = K.Text(window, 11, K.color.white)
	help:SetPoint("TOPLEFT", window, "TOPLEFT", 20, -62)
	help:SetJustifyV("TOP")
	help:SetWidth(WIDTH - 40)
	help:SetText((K.Wrap(D["Open your spellbook and click a spell with the mouse button you want for it. Hold Shift, Ctrl or Alt to add that key. The wheel works too."], 11, WIDTH - 44, 4)))
	local function heading(text, y)
		local t = K.Text(window, 12, K.color.gold)
		t:SetPoint("TOPLEFT", window, "TOPLEFT", 20, y)
		t:SetText(text)
		return t
	end
	heading(D["Or one of these, in the same way"], -108)
	local x = 20
	for _, a in ipairs(ACTIONS) do local a = a;
		local a = a
		local b = giver(window, SIDE, a[3], a[2], function(self, mouse) C.Assign(mouse, a[1], nil, nil, a[3]) end)
		b:SetPoint("TOPLEFT", window, "TOPLEFT", x, -126)
		local t = K.Text(b, 12, K.color.white)
		t:SetPoint("LEFT", b, "RIGHT", 6, 0)
		t:SetText(a[2])
		b:SetHitRectInsets(0, -8 - K.Measure(a[2], 12), 0, 0)
		x = x + SIDE + 24 + K.Measure(a[2], 12)
	end
	window.macroWords = heading(D["Your macros"], -160)
	local s = P.Scroll(window.inset, "ForeverUIClickCastList")
	window.list = s
	s:SetPoint("TOPLEFT", window.inset, "TOPLEFT", 6, -6)
	s.Spread(window.inset, WIDTH - 28 - 32, 26, 6, 6)
	window.none = K.Text(window.inset, 12, { 0.6, 0.6, 0.6 }, "CENTER")
	window.none:SetPoint("CENTER", window.inset, "CENTER", 0, 0)
	window.none:SetText(D["Nothing chosen yet."])
	local book = P.Button(window, D["Open Spellbook"], function()
		if not SpellBookFrame:IsVisible() then ToggleSpellBook(BOOKTYPE_SPELL) end
	end, 130)
	book:SetPoint("BOTTOMLEFT", window, "BOTTOMLEFT", 14, 11)
	local done = P.Button(window, D["Done"], function() window:Hide() end, 110)
	done:SetPoint("BOTTOMRIGHT", window, "BOTTOMRIGHT", -14, 11)
	-- the wheel over a spell, while this is open
	local function wheels(on)
		for _, c in pairs(S.cells or {}) do
			local cell, b = c, c.button
			if b then
				if on and not b.foreverWheel then
					b.foreverWheel = true
					_M.SetScript(b, "OnMouseWheel", function(self, way)
						if open and cell.spell and not cell.spell.flyout then assignSpell(cell.spell, way > 0 and "WheelUp" or "WheelDown") end
					end)
				end
				b:EnableMouseWheel(on and true or false)
			end
		end
	end
	local wait = 0
	_M.SetScript(window, "OnUpdate", function(self, elapsed)
		wait = wait - (elapsed or 0)
		if wait > 0 then return end
		wait = 0.5
		wheels(true)
	end)
	_M.SetScript(window, "OnShow", function()
		open = true
		macros()
		C.Paint()
	end)
	_M.SetScript(window, "OnHide", function()
		open = nil
		wheels(false)
	end)
	table.insert(UISpecialFrames, "ForeverUIClickCast")
end

-- beside the book, not on its pages (the client's own frame is smaller than what one sees)
local function beside()
	local book = _G["ForeverUISpellBookContent"]
	if not book or not book:GetRight() then return end
	local mine, k = _M.GetEffectiveScale(window), _M.GetEffectiveScale(book) / _M.GetEffectiveScale(window)
	local wide = UIParent:GetRight() * _M.GetEffectiveScale(UIParent) / mine
	local left, right = book:GetLeft() * k - 20, book:GetRight() * k + 20
	local x = right
	if right + WIDTH > wide then x = left >= WIDTH and left - WIDTH or wide - WIDTH end
	window:ClearAllPoints()
	window:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", x, book:GetTop() * k + 20)
end

function C.Toggle()
	if not window then build() end
	if window:IsShown() then return window:Hide() end
	if ForeverUI.Options and ForeverUI.Options.Close then ForeverUI.Options.Close() end
	if not SpellBookFrame:IsVisible() then ToggleSpellBook(BOOKTYPE_SPELL) end
	window:Show()
	beside()
end

-- the red button in the title bar of the spellbook, left of the one for its size
local opener
local function button()
	local book = S.book
	if opener or not book or not book.size then return end
	opener = CreateFrame("Button", "ForeverUIClickCastButton", book)
	K.Size(opener, _M.GetWidth(book.size), _M.GetHeight(book.size))
	opener:SetFrameLevel(book:GetFrameLevel() + 22)
	opener:SetPoint("TOPRIGHT", book.size, "TOPLEFT", 0, 0)
	ForeverUI.Skin.Title(opener, "bag-mouse")
	local shine = ForeverUI.AtlasEntry("redbutton-highlight")
	opener:SetHighlightTexture(shine[1], "ADD")
	if opener:GetHighlightTexture() then ForeverUI.SetAtlas(opener:GetHighlightTexture(), "redbutton-highlight", true) end
	_M.SetScript(opener, "OnClick", function()
		GameTooltip:Hide()
		PlaySound("igMainMenuOption")
		C.Toggle()
	end)
	_M.SetScript(opener, "OnEnter", function(self) P.Tip(self, D["Click Casting"], { { D["Cast on your group with a click on their frames."] } }, "ANCHOR_TOP") end)
	_M.SetScript(opener, "OnLeave", function() GameTooltip:Hide() end)
	-- a book of another size: beside it again
	_M.HookScript(book.size, "OnClick", function() if window and window:IsShown() then beside() end end)
end
_M.HookScript(SpellBookFrame, "OnShow", button)
X.Late(button)
_G["SLASH_FOREVERUICLICKS1"] = "/clicks"
_G["SLASH_FOREVERUICLICKS2"] = "/clickcast"
SlashCmdList["FOREVERUICLICKS"] = C.Toggle

R.Add("unitframes/raid", D["Click Casting"], function() C.Listen() if window and window:IsShown() then C.Paint() end end, {
	{ "check", "clickCast", D["Turn On Click Casting"], D["Click the frame of someone in your party or raid to cast on them, without changing your target. A button you have given nothing does what it always did."], false },
	{ "button", C.Toggle, D["Choose Spells and Buttons"], D["Which spell each mouse button casts, alone or with Shift, Ctrl or Alt. Also: /clicks"] },
	{ "check", "clickOthers", D["Also on Your Own Frame, Pet and Target"], D["The same clicks on your own frame, your pet, your target and its target."], true },
})
end)
