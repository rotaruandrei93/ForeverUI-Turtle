-- ForeverUI for 1.12: the 3.3.5 client the addon was written for, as seen from 1.12.
-- Everything here lives in a private environment (ForeverUI_Env) that each file of the addon
-- enters with setfenv, so other addons never see these functions: reads fall through to the
-- real globals, writes go to them.
-- _len, _mod, _va, _str and _M are the targets of the source converter (tools/lua51to50.py).

local G = getfenv(0)
local env = {}
setmetatable(env, { __index = G, __newindex = G })
ForeverUI_Env = env
ForeverUI = ForeverUI or {}

local function set(name, value)
	rawset(env, name, value)
end
set("_G", G)

-- ------------------------------------------------------------------ Lua 5.1
local getn, setn, floor, strfind, strsub, strlen = table.getn, table.setn, math.floor, string.find, string.sub, string.len

local function len(t)
	if type(t) == "string" then
		return strlen(t)
	end
	-- one after the other while it is short; a long list is halved, as Lua 5.1 does (counting it anew
	-- for each entry added made long lists slow)
	local n = 0
	while t[n + 1] ~= nil do
		n = n + 1
		if n == 16 then
			local over = 32
			while t[over] ~= nil do
				n = over
				over = over * 2
			end
			while over - n > 1 do
				local mid = floor((n + over) / 2)
				if t[mid] == nil then over = mid else n = mid end
			end
			return n
		end
	end
	return n
end
set("_len", len)

set("_mod", function(a, b)
	return a - floor(a / b) * b
end)

-- "..." : arg carries its own count, nils included
set("_va", unpack)

local function size(t)
	return t.n or len(t)
end

local function slice(t, i, j)
	if i > j then
		return
	end
	return t[i], slice(t, i + 1, j)
end
set("unpack", function(t, i, j)
	return slice(t, i or 1, j or size(t))
end)

set("select", function(n, ...)
	if n == "#" then
		return arg.n
	end
	return slice(arg, n, arg.n)
end)

-- the captures of string.find, or the whole match without captures
local function match(s, pattern, init)
	local r = { strfind(s, pattern, init) }
	if not r[1] then
		return nil
	end
	if getn(r) == 2 then
		return strsub(s, r[1], r[2])
	end
	return slice(r, 3, getn(r))
end

local str = { match = match, gmatch = string.gfind }
setmetatable(str, { __index = string })
set("_str", str)
set("string", str)
set("strmatch", match)
set("strtrim", function(s)
	return (string.gsub(s, "^%s*(.-)%s*$", "%1"))
end)
set("strsplit", function(sep, s)
	local out, from = {}, 1
	while true do
		local at = strfind(s, sep, from, true)
		if not at then
			break
		end
		out[getn(out) + 1] = strsub(s, from, at - 1)
		setn(out, getn(out))
		from = at + 1
	end
	out[len(out) + 1] = strsub(s, from)
	return slice(out, 1, len(out))
end)

local m = { huge = 1 / 0, fmod = math.mod, modf = function(x)
	local i = x >= 0 and floor(x) or -floor(-x)
	return i, x - i
end }
setmetatable(m, { __index = math })
set("math", m)

-- table functions that agree with _len: 5.0 remembers a size of its own (setn), which
-- t[#t + 1] = v leaves behind
local tab = {}
setmetatable(tab, { __index = table })
function tab.insert(t, pos, v)
	local n = len(t)
	setn(t, n)
	if v == nil then
		table.insert(t, pos)
	else
		table.insert(t, pos, v)
	end
end
function tab.remove(t, pos)
	setn(t, len(t))
	if pos then
		return table.remove(t, pos)
	end
	return table.remove(t)
end
function tab.sort(t, f)
	setn(t, len(t))
	table.sort(t, f)
end
function tab.concat(t, sep, i, j)
	setn(t, len(t))
	return table.concat(t, sep or "", i or 1, j or len(t))
end
function tab.wipe(t)
	for k in pairs(t) do
		t[k] = nil
	end
	setn(t, 0)
	return t
end
set("table", tab)
set("tinsert", tab.insert)
set("tremove", tab.remove)
set("wipe", tab.wipe)
set("tContains", function(t, v)
	for _, x in ipairs(t) do
		if x == v then
			return 1
		end
	end
end)

-- -------------------------------------------------------------------- hooks
-- 1.12 has no hooksecurefunc. The hooked client functions that act on "this" in 1.12 and on
-- an argument in 3.3.5 get "this" first.
local THIS = { ActionButton_Update = true, PetPaperDollFrame_Update = true, UnitPopup_OnUpdate = true,
	BankFrameItemButton_OnUpdate = true }
local RENAMED = { BankFrameItemButton_Update = "BankFrameItemButton_OnUpdate" }
ForeverUI.missingHooks = {}

set("hooksecurefunc", function(t, name, fn)
	if type(t) == "string" then
		t, name, fn = G, t, name
	end
	if t == G and RENAMED[name] then
		name = RENAMED[name]
	end
	local old = t[name]
	if type(old) ~= "function" then
		ForeverUI.missingHooks[name] = true
		return
	end
	local withThis = t == G and THIS[name]
	t[name] = function(a1, a2, a3, a4, a5, a6, a7, a8, a9)
		local r1, r2, r3, r4, r5, r6 = old(a1, a2, a3, a4, a5, a6, a7, a8, a9)
		if withThis then
			fn(this, a1, a2, a3, a4)
		else
			fn(a1, a2, a3, a4, a5, a6, a7, a8, a9)
		end
		return r1, r2, r3, r4, r5, r6
	end
end)

-- ------------------------------------------------------------------ widgets
local M = {}
set("_M", M)
-- a method without a wrapper here is the client's own
setmetatable(M, { __index = function(t, name)
	local f = function(o, a1, a2, a3, a4, a5, a6, a7, a8, a9)
		local method = o[name]
		if method then
			return method(o, a1, a2, a3, a4, a5, a6, a7, a8, a9)
		end
		ForeverUI.missingMethods = ForeverUI.missingMethods or {}
		ForeverUI.missingMethods[name] = true
	end
	rawset(t, name, f)
	return f
end })

-- 1.12 gives the size of a frame sized by its anchors (UIParent too) in screen units, without the
-- frame's scale: wrong as soon as the interface has a UI scale. The edges are right.
local function unscaled(o, size, from, to)
	if not (size and from and to) then return size end
	local owner = o
	if not owner.GetEffectiveScale then owner = o:GetParent() end
	local real, scale = to - from, owner and owner.GetEffectiveScale and owner:GetEffectiveScale() or 1
	if math.abs(scale - 1) > 0.001 and real > 0 and math.abs(size - real * scale) < 0.01 + real * 0.001 then
		return real
	end
	return size
end

function M.GetWidth(o)
	return unscaled(o, o:GetWidth(), o:GetLeft(), o:GetRight())
end

function M.GetHeight(o)
	return unscaled(o, o:GetHeight(), o:GetBottom(), o:GetTop())
end

-- in UIParent's units
set("GetScreenWidth", function()
	return UIParent:GetRight() or G.GetScreenWidth()
end)
set("GetScreenHeight", function()
	return UIParent:GetTop() or G.GetScreenHeight()
end)

function M.SetSize(o, w, h)
	o:SetWidth(w)
	o:SetHeight(h or w)
end

function M.SetShown(o, shown)
	if shown then o:Show() else o:Hide() end
end

function M.IsMouseOver(o)
	return o:IsVisible() and MouseIsOver(o) or nil
end

function M.IsProtected()
	return nil
end

function M.SetFormattedText(o, text, ...)
	o:SetText(string.format(text, unpack(arg)))
end

function M.SetTexture(o, a, b, c, d)
	if not o then
		-- the line of this function says nothing: name the ones that called it
		error("no texture to put " .. tostring(a) .. " on\n" .. (debugstack and debugstack(3, 4, 0) or ""), 3)
	end
	if type(a) == "number" then
		return o:SetTexture(a, b, c, d or 1)
	end
	-- small art that a theme has its own copy of (Skin.lua)
	if M.Themed then a = M.Themed(o, a) end
	return o:SetTexture(a)
end

function M.SetNormalFontObject(o, font)
	if o.SetTextFontObject then
		o:SetTextFontObject(font)
	elseif o.SetNormalFontObject then
		o:SetNormalFontObject(font)
	end
end

function M.IsEnabled(o)
	local v = o:IsEnabled()
	return (v and v ~= 0) and 1 or nil
end

function M.SetChecked(o, v)
	o:SetChecked(v and 1 or nil)
end

-- a frame that fills itself on the next frame, once its text is measured by the client
function M.GetStringHeight(o)
	if o.GetStringHeight then
		return o:GetStringHeight()
	end
	-- without a height of its own, a text is as high as its lines
	local height = M.GetHeight(o)
	o:SetHeight(0)
	local lines = M.GetHeight(o)
	if math.abs(height - lines) > 0.5 then
		o:SetHeight(height)
	end
	return lines
end

-- --------- scripts
local watchFocus
-- 3.3.5 hands (self, ...) to a script; 1.12 sets this, event, arg1... and hands nothing.
-- The 3.3.5 form is kept in frame.foreverScripts, for GetScript and for the events that are
-- made up here.
local NO_SCRIPT = { OnAttributeChanged = true, OnTooltipSetItem = true, OnTooltipSetUnit = true, OnTooltipSetSpell = true,
	PreClick = true, PostClick = true, OnEnable = true, OnDisable = true }

local ARGS = { OnEvent = 9, OnUpdate = 1, OnMouseDown = 1, OnMouseUp = 1, OnClick = 1, OnMouseWheel = 1 }

local events = {}      -- 3.3.5 event -> frames, for the made-up ones
local alias = {}       -- 1.12 event -> function(send) giving the 3.3.5 form

local function client(kind, fn)
	if kind == "OnEvent" then
		return function()
			fn(this, event, arg1, arg2, arg3, arg4, arg5, arg6, arg7, arg8, arg9)
		end
	elseif kind == "OnUpdate" then
		return function()
			fn(this, arg1)
		end
	elseif kind == "OnClick" then
		return function()
			local s = this.foreverScripts
			if s and s.PreClick then
				s.PreClick(this, arg1)
			end
			fn(this, arg1)
			if s and s.PostClick then
				s.PostClick(this, arg1)
			end
		end
	end
	return function()
		fn(this, arg1, arg2, arg3, arg4)
	end
end

local function scripts(o)
	local s = o.foreverScripts
	if not s then
		s = {}
		o.foreverScripts = s
	end
	return s
end

-- 1.12 buttons have no OnEnable / OnDisable: their Enable and Disable run them, whoever calls
local function watchEnable(o)
	if o.foreverEnable then
		return
	end
	o.foreverEnable = true
	local enable, disable = o.Enable, o.Disable
	o.Enable = function(self)
		enable(self)
		local s = self.foreverScripts
		if s and s.OnEnable then s.OnEnable(self) end
	end
	o.Disable = function(self)
		disable(self)
		local s = self.foreverScripts
		if s and s.OnDisable then s.OnDisable(self) end
	end
end

function M.SetScript(o, kind, fn)
	scripts(o)[kind] = fn
	if (kind == "OnEnable" or kind == "OnDisable") and o.Enable then
		watchEnable(o)
	end
	if NO_SCRIPT[kind] then
		return
	end
	o:SetScript(kind, fn and client(kind, fn) or nil)
	if o.foreverFocusKnown and (kind == "OnEditFocusGained" or kind == "OnEditFocusLost") then
		watchFocus(o)
	end
end

-- calls a client script written for this / arg1 as a 3.3.5 one
local function asSelf(old, kind)
	return function(self, a1, a2, a3, a4)
		local t, o1, o2, o3, o4, oe = this, arg1, arg2, arg3, arg4, event
		if kind == "OnEvent" then
			event, a1, a2, a3, a4 = a1, a2, a3, a4, nil
		end
		this, arg1, arg2, arg3, arg4 = self, a1, a2, a3, a4
		old()
		this, arg1, arg2, arg3, arg4, event = t, o1, o2, o3, o4, oe
	end
end

function M.GetScript(o, kind)
	local s = o.foreverScripts and o.foreverScripts[kind]
	if s or NO_SCRIPT[kind] then
		return s
	end
	local old = o:GetScript(kind)
	return old and asSelf(old, kind) or nil
end

function M.HookScript(o, kind, fn)
	local s = scripts(o)
	if NO_SCRIPT[kind] then
		if (kind == "OnEnable" or kind == "OnDisable") and o.Enable then
			watchEnable(o)
		end
		local before = s[kind]
		s[kind] = before and function(self, a1, a2, a3)
			before(self, a1, a2, a3)
			fn(self, a1, a2, a3)
		end or fn
		return
	end
	local old = o:GetScript(kind)
	local new = client(kind, fn)
	if s[kind] then
		local before = s[kind]
		s[kind] = function(self, a1, a2, a3, a4, a5, a6, a7, a8, a9)
			before(self, a1, a2, a3, a4, a5, a6, a7, a8, a9)
			fn(self, a1, a2, a3, a4, a5, a6, a7, a8, a9)
		end
	end
	o:SetScript(kind, old and function()
		old()
		new()
	end or new)
end

-- whether an edit box has the focus: 1.12 does not say, so its two focus scripts are watched
watchFocus = function(o)
	o.foreverFocusKnown = true
	M.HookScript(o, "OnEditFocusGained", function(self) self.foreverFocus = 1 end)
	M.HookScript(o, "OnEditFocusLost", function(self) self.foreverFocus = nil end)
end
function M.HasFocus(o)
	if not o.foreverFocusKnown then
		watchFocus(o)
	end
	return o.foreverFocus
end

-- --------- events
-- 3.3.5 name -> 1.12 events that announce the same change
local SAME = {
	PLAYER_TALENT_UPDATE = { "CHARACTER_POINTS_CHANGED" },
	UPDATE_SHAPESHIFT_FORM = { "UPDATE_SHAPESHIFT_FORMS", "PLAYER_AURAS_CHANGED", "UPDATE_BONUS_ACTIONBAR" },
	UPDATE_SHAPESHIFT_USABLE = { "PLAYER_AURAS_CHANGED" },
	UPDATE_SHAPESHIFT_COOLDOWN = { "SPELL_UPDATE_COOLDOWN" },
	LOOT_SLOT_CHANGED = { "LOOT_SLOT_CLEARED" },
	PET_BAR_UPDATE_USABLE = { "PET_BAR_UPDATE" },
	PET_TALENT_UPDATE = { "UNIT_PET_TRAINING_POINTS" },
	HONOR_CURRENCY_UPDATE = { "PLAYER_PVP_KILLS_CHANGED" },
	GROUP_ROSTER_UPDATE = { "PARTY_MEMBERS_CHANGED", "RAID_ROSTER_UPDATE" },
}
-- 1.12 announces the player's auras apart
local EXTRA = { UNIT_AURA = "PLAYER_AURAS_CHANGED" }
-- sent by Fire below
local MADE = {
	UNIT_SPELLCAST_START = true, UNIT_SPELLCAST_STOP = true, UNIT_SPELLCAST_FAILED = true,
	UNIT_SPELLCAST_INTERRUPTED = true, UNIT_SPELLCAST_DELAYED = true, UNIT_SPELLCAST_SUCCEEDED = true,
	UNIT_SPELLCAST_CHANNEL_START = true, UNIT_SPELLCAST_CHANNEL_UPDATE = true, UNIT_SPELLCAST_CHANNEL_STOP = true,
	UNIT_AURA_PLAYER = true,
}

local relay = CreateFrame("Frame")
local relayed = {}     -- 1.12 event -> { 3.3.5 event -> true }

local function send(name, a1, a2, a3, a4)
	local list = events[name]
	if not list then
		return
	end
	for frame in pairs(list) do
		local s = frame.foreverScripts and frame.foreverScripts.OnEvent
		if s then
			s(frame, name, a1, a2, a3, a4)
		end
	end
end
ForeverUI.Fire = send

relay:SetScript("OnEvent", function()
	local list = relayed[event]
	if not list then
		return
	end
	local e = event
	for name in pairs(list) do
		if e == "PLAYER_AURAS_CHANGED" and name == "UNIT_AURA" then
			send(name, "player")
		else
			send(name, arg1, arg2, arg3)
		end
	end
end)

local function relayEvent(from, name)
	if not relayed[from] then
		relayed[from] = {}
		relay:RegisterEvent(from)
	end
	relayed[from][name] = true
end

function M.RegisterEvent(o, name)
	local others = SAME[name]
	if others or MADE[name] or EXTRA[name] then
		events[name] = events[name] or {}
		events[name][o] = true
	end
	if others then
		for _, from in ipairs(others) do
			relayEvent(from, name)
		end
		return
	end
	if MADE[name] then
		return
	end
	if EXTRA[name] then
		relayEvent(EXTRA[name], name)
	end
	o:RegisterEvent(name)
end

function M.UnregisterEvent(o, name)
	if events[name] then
		events[name][o] = nil
	end
	o:UnregisterEvent(name)
end

function M.UnregisterAllEvents(o)
	for _, list in pairs(events) do
		list[o] = nil
	end
	o:UnregisterAllEvents()
end

-- --------- attributes and secure templates
-- 1.12 has no secure code: a click acts from Lua, so the templates come down to an OnClick
-- that reads the attributes.
function M.SetAttribute(o, name, value)
	local a = o.foreverAttributes
	if not a then
		a = {}
		o.foreverAttributes = a
	end
	a[name] = value
	if name == "unit" then
		o.unit = value
	end
	local s = o.foreverScripts and o.foreverScripts.OnAttributeChanged
	if s then
		s(o, name, value)
	end
end

function M.GetAttribute(o, name)
	return o.foreverAttributes and o.foreverAttributes[name]
end

local function attribute(o, name, n)
	local a = o.foreverAttributes or {}
	return a[name .. n] or a["*" .. name .. n] or a[name]
end

local function targetUnit(unit)
	if SpellIsTargeting() then
		SpellTargetUnit(unit)
	elseif CursorHasItem() then
		DropItemOnUnit(unit)
	else
		TargetUnit(unit)
	end
end

local function secureClick(self, mouse)
	-- a frame of the raid: what was chosen for this button (ClickCast.lua)
	if self.display and ForeverUI.ClickCast and ForeverUI.ClickCast.Click(self.display, mouse, self.menu and function() self.menu(self, self.unit, mouse) end) then return end
	local n = mouse == "RightButton" and 2 or mouse == "MiddleButton" and 3 or 1
	local kind = attribute(self, "type", n)
	local unit = attribute(self, "unit", n)
	if n == 2 and SpellIsTargeting() then
		SpellStopTargeting()
	elseif kind == "target" and unit then
		targetUnit(unit)
	elseif kind == "menu" and self.menu then
		self.menu(self, unit, mouse)
	elseif kind == "spell" then
		local spell = attribute(self, "spell", n)
		if spell then
			CastSpellByName(spell)
		end
	elseif kind == "action" then
		UseAction(attribute(self, "action", n), 0, unit == "player" and 1 or nil)
	elseif kind == "click" then
		local b = attribute(self, "clickbutton", n)
		if b then
			b:Click()
		end
	elseif type(kind) == "function" then
		kind(self, unit, mouse)
	end
end
ForeverUI.SecureClick = secureClick

-- 1.12 has no "AnyUp" / "AnyDown", and a button registered for them alone gets no click at all
local ANY = { "LeftButton", "RightButton", "MiddleButton", "Button4", "Button5" }
function M.RegisterForClicks(o, ...)
	local names = {}
	for _, name in ipairs(arg) do
		if name == "AnyUp" or name == "AnyDown" then
			for _, button in ipairs(ANY) do
				table.insert(names, button .. strsub(name, 4))
			end
		else
			table.insert(names, name)
		end
	end
	o:RegisterForClicks(unpack(names))
end

local SECURE = { SecureActionButtonTemplate = true, SecureUnitButtonTemplate = true }
-- no script of its own: ForeverUI.StartRaidHeader does its work
local HEADER = "SecureRaidGroupHeaderTemplate"
-- templates the 1.12 client (and Turtle's) really has
local TEMPLATES = { UIDropDownMenuTemplate = true, SmallMoneyFrameTemplate = true, InputBoxTemplate = true, UIPanelButtonTemplate = true,
	GameTooltipTemplate = true, GameMenuButtonTemplate = true, ItemButtonTemplate = true, CooldownFrameTemplate = true,
	UIPanelCloseButton = true, UIPanelScrollFrameTemplate = true, FauxScrollFrameTemplate = true, UIPanelScrollBarTemplate = true,
	UICheckButtonTemplate = true, OptionsSliderTemplate = true, OptionsCheckButtonTemplate = true, ActionButtonTemplate = true,
	CharacterFrameTabButtonTemplate = true, ContainerFrameItemButtonTemplate = true, MoneyInputFrameTemplate = true }

set("CreateFrame", function(kind, name, parent, template)
	local secure, kept
	for t in string.gfind(template or "", "[^,%s]+") do
		if SECURE[t] then
			secure = true
		elseif t == HEADER then
			kept = kept
		elseif TEMPLATES[t] then
			kept = kept and (kept .. "," .. t) or t
		else
			ForeverUI.missingTemplates = ForeverUI.missingTemplates or {}
			ForeverUI.missingTemplates[t] = true
		end
	end
	if kind == "Cooldown" then
		kind = "Model"
		kept = "CooldownFrameTemplate"
	end
	local f = CreateFrame(kind, name, parent, kept)
	if kind == "EditBox" then
		watchFocus(f)
	end
	if secure then
		M.SetScript(f, "OnClick", secureClick)
	end
	return f
end)

-- Visibility drivers: "hide" keeps a frame hidden whoever shows it, the others follow the group.
-- The conditions the addon uses are [group:raid] and [group].
local drivers = {}
local function followDrivers()
	local raid = GetNumRaidMembers() > 0
	local group = raid or GetNumPartyMembers() > 0
	-- the raid frames can stand in for those of the party
	raid = not ForeverUI.NoRaidFrames and (raid or ForeverUI.PartyAsRaid and group)
	for f, rule in pairs(drivers) do
		local result
		for part in string.gfind(rule, "[^;]+") do
			local _, _, condition, value = string.find(part, "^%s*%[(.-)%]%s*(%a+)")
			if not condition then
				_, _, value = string.find(part, "(%a+)")
			end
			if not condition or (condition == "group:raid" and raid) or (condition == "group" and group) then
				result = value
				break
			end
		end
		if result == "show" then f:Show() elseif result == "hide" then f:Hide() end
	end
end
set("RegisterStateDriver", function(f, state, rule)
	if state ~= "visibility" then return end
	if rule == "hide" then
		f.Show = function() end
		f:Hide()
	else
		drivers[f] = rule
		followDrivers()
	end
end)
set("UnregisterStateDriver", function(f) drivers[f] = nil end)

-- Raid group headers: five buttons one under the other, given the raid units of their group in
-- the order of the raid list
local headers = {}
local function fillHeader(h)
	local group = tonumber(M.GetAttribute(h, "groupFilter"))
	local size = M.GetAttribute(h, "unitsPerColumn") or 5
	local n = 0
	-- (hidden ones have nobody to look after)
	for i = 1, ForeverUI.NoRaidFrames and 0 or GetNumRaidMembers() do
		local name, _, subgroup = GetRaidRosterInfo(i)
		if name and subgroup == group and n < size then
			n = n + 1
			M.SetAttribute(h.foreverButtons[n], "unit", "raid" .. i)
			h.foreverButtons[n]:Show()
		end
	end
	if ForeverUI.PartyAsRaid and group == 1 and GetNumRaidMembers() == 0 and GetNumPartyMembers() > 0 then
		for i = 0, math.min(GetNumPartyMembers(), size - 1) do
			n = n + 1
			M.SetAttribute(h.foreverButtons[n], "unit", i == 0 and "player" or "party" .. i)
			h.foreverButtons[n]:Show()
		end
	end
	for i = n + 1, size do
		h.foreverButtons[i]:Hide()
		M.SetAttribute(h.foreverButtons[i], "unit", nil)
	end
end
local function followRaid()
	followDrivers()
	for _, h in ipairs(headers) do
		fillHeader(h)
	end
end
-- called once the header has its attributes
function ForeverUI.StartRaidHeader(h)
	h.foreverButtons = {}
	local above
	for i = 1, M.GetAttribute(h, "unitsPerColumn") or 5 do
		local b = ForeverUI_Env.CreateFrame("Button", h:GetName() .. "UnitButton" .. i, h, M.GetAttribute(h, "template"))
		b:Hide()
		h.initialConfigFunction(b)
		b:SetWidth(M.GetAttribute(b, "initial-width"))
		b:SetHeight(M.GetAttribute(b, "initial-height"))
		if above then
			b:SetPoint("TOPLEFT", above, "BOTTOMLEFT", 0, 0)
		else
			b:SetPoint("TOPLEFT", h, "TOPLEFT", 0, 0)
		end
		above = b
		h.foreverButtons[i] = b
	end
	table.insert(headers, h)
	fillHeader(h)
end
local groupWatcher = CreateFrame("Frame")
for _, e in ipairs({ "PARTY_MEMBERS_CHANGED", "RAID_ROSTER_UPDATE", "PLAYER_ENTERING_WORLD" }) do
	groupWatcher:RegisterEvent(e)
end
groupWatcher:SetScript("OnEvent", followRaid)
ForeverUI.FollowGroup = followRaid
-- nothing is locked in combat on 1.12, even where another addon answers this with the real state
set("InCombatLockdown", function() return nil end)
for _, name in ipairs({ "UnitHasVehicleUI", "UnitTargetsVehicleInRaidUI", "GetReadyCheckStatus",
	"HasLFGRestrictions", "IsThreatWarningEnabled", "UnitGroupRolesAssigned", "GetSpellLink", "GetTradeSkillRecipeLink",
	"IsTradeSkillLinked", "GetTradeSkillListLink", "GetTradeSkillDescription", "GetTrainerServiceItemLink", "GetActionInfo",
	"GetTalentLink", "GetQuestLink", "GetGuildEventInfo", "QueryGuildEventLog", "IsAutoRepeatSpell", "IsAttackSpell", "GetInspectArenaTeamData", "UnitIsSameServer", "UnitThreatSituation" }) do
	if not G[name] then
		set(name, function() return nil end)
	end
end
-- ClassicAPI gives a spell's number where 3.3.5 gave its place in the book, the number coming 4th
if G.GetActionInfo then
	set("GetActionInfo", function(slot)
		local kind, id, sub = GetActionInfo(slot)
		if kind == "spell" then
			return kind, nil, nil, id
		end
		return kind, id, sub
	end)
end
set("GetNumCompanions", function() return 0 end)

-- shows a unit's frame while the unit exists
local watched = {}
set("RegisterUnitWatch", function(f)
	watched[f] = true
	ForeverUI.UpdateUnitWatch()
end)
set("UnregisterUnitWatch", function(f)
	watched[f] = nil
end)
function ForeverUI.UpdateUnitWatch()
	for f in pairs(watched) do
		local unit = M.GetAttribute(f, "unit") or f.unit
		if unit then
			if UnitExists(unit) then
				if not f:IsShown() then f:Show() end
			elseif f:IsShown() then
				f:Hide()
			end
		end
	end
end
local watcher = CreateFrame("Frame")
for _, e in ipairs({ "PLAYER_TARGET_CHANGED", "UNIT_PET", "PARTY_MEMBERS_CHANGED", "PLAYER_ENTERING_WORLD", "RAID_ROSTER_UPDATE" }) do
	watcher:RegisterEvent(e)
end
watcher:SetScript("OnEvent", ForeverUI.UpdateUnitWatch)
-- no event says that the target changed target
watcher:SetScript("OnUpdate", function()
	this.wait = (this.wait or 0) - arg1
	if this.wait <= 0 then
		this.wait = 0.2
		ForeverUI.UpdateUnitWatch()
		local name = UnitName("targettarget")
		if name ~= this.name then
			this.name = name
			send("UNIT_TARGET", "target")
		end
	end
end)
MADE.UNIT_TARGET = true

-- -------------------------------------------------------------------- units
local POWER = { [0] = "MANA", "RAGE", "FOCUS", "ENERGY", "HAPPINESS" }
set("UnitPowerType", function(unit)
	local t = UnitPowerType(unit)
	return t, POWER[t or 0]
end)
set("UnitPower", function(unit) return UnitMana(unit) end)
set("UnitPowerMax", function(unit) return UnitManaMax(unit) end)
set("PowerBarColor", { MANA = { r = 0, g = 0, b = 1 }, RAGE = { r = 1, g = 0, b = 0 }, FOCUS = { r = 1, g = .5, b = .25 },
	ENERGY = { r = 1, g = 1, b = 0 }, HAPPINESS = { r = 0, g = 1, b = 1 },
	[0] = { r = 0, g = 0, b = 1 }, { r = 1, g = 0, b = 0 }, { r = 1, g = .5, b = .25 }, { r = 1, g = 1, b = 0 } })
set("UnitSelectionColor", function(unit)
	if UnitIsPlayer(unit) then
		if UnitCanAttack(unit, "player") then
			if UnitCanAttack("player", unit) then return 1, 0, 0, 1 end
			return 0, 0, 1, 1
		elseif UnitCanAttack("player", unit) then
			return 1, 1, 0, 1
		elseif UnitIsPVP(unit) then
			return 0, 1, 0, 1
		end
		return 0, 0, 1, 1
	end
	local r = UnitReaction(unit, "player")
	if not r then return 0, 0, 1, 1 end
	if r <= 3 then return 1, 0, 0, 1 elseif r == 4 then return 1, 1, 0, 1 end
	return 0, 1, 0, 1
end)

-- Auras. 3.3.5: name, rank, icon, count, type, duration, expiration, caster, stealable,
-- consolidate, id. 1.12 knows no name (a tooltip does), and the time left of the player's only.
local scan
local function auraName(method, a, b, c)
	if not scan then
		scan = CreateFrame("GameTooltip", "ForeverUIScanTooltip", nil, "GameTooltipTemplate")
	end
	scan:SetOwner(WorldFrame, "ANCHOR_NONE")
	ForeverUIScanTooltipTextLeft1:SetText(nil)
	scan[method](scan, a, b, c)
	return ForeverUIScanTooltipTextLeft1:GetText()
end

local function playerAura(i, harmful)
	local index = GetPlayerBuff(i - 1, harmful and "HARMFUL" or "HELPFUL")
	if not index or index < 0 then
		return nil
	end
	local texture = GetPlayerBuffTexture(index)
	if not texture then
		return nil
	end
	local left = GetPlayerBuffTimeLeft(index)
	local timed = left and left > 0
	return auraName("SetPlayerBuff", index) or texture, "", texture, GetPlayerBuffApplications(index) or 0,
		harmful and GetPlayerBuffDispelType(index) or nil, timed and left or 0, timed and GetTime() + left or 0, "player",
		nil, nil, index
end

local function unitAura(unit, i, harmful)
	if harmful then
		local texture, count, kind = UnitDebuff(unit, i)
		if texture then
			return texture, "", texture, count or 0, kind, 0, 0
		end
	else
		local texture, count = UnitBuff(unit, i)
		if texture then
			return texture, "", texture, count or 0, nil, 0, 0
		end
	end
end

-- ClassicAPI (a client extension) knows names, times and casters for every unit. Its order is not
-- UnitBuff's: only its own tooltip method takes the same index. The player stays with 1.12's
-- list, whose index the buffs are cancelled by.
local function classicAuras(unit)
	return unit ~= "player" and type(C_UnitAuras) == "table" and C_UnitAuras.GetAuraDataByIndex and true or false
end
local auraData = {}
local function classicAura(unit, i, filter)
	local d = C_UnitAuras.GetAuraDataByIndex(unit, i, filter, auraData)
	if d and d.icon then
		return d.name or d.icon, "", d.icon, d.applications or 0, d.dispelName, d.duration or 0, d.expirationTime or 0,
			d.sourceUnit, d.isStealable, nil, d.spellId
	end
end
-- "PLAYER" -> "HELPFUL|PLAYER"
local function ranged(kind, filter)
	if not filter or filter == "" or filter == kind then
		return kind
	end
	return strfind(filter, kind, 1, true) and filter or kind .. "|" .. filter
end

local function aura(unit, i, filter)
	if type(i) ~= "number" then
		return nil
	end
	local harmful = filter and strfind(filter, "HARMFUL") and true or false
	if unit == "player" then
		return playerAura(i, harmful)
	end
	if classicAuras(unit) then
		return classicAura(unit, i, harmful and filter or ranged("HELPFUL", filter))
	end
	return unitAura(unit, i, harmful)
end
set("UnitAura", aura)
set("UnitBuff", function(unit, i, filter) return aura(unit, i, ranged("HELPFUL", filter)) end)
set("UnitDebuff", function(unit, i, filter) return aura(unit, i, ranged("HARMFUL", filter)) end)

function M.SetUnitAura(tip, unit, i, filter)
	local harmful = filter and strfind(filter, "HARMFUL")
	if unit == "player" then
		tip:SetPlayerBuff((GetPlayerBuff(i - 1, harmful and "HARMFUL" or "HELPFUL")))
	elseif classicAuras(unit) and tip.SetUnitAura then
		tip:SetUnitAura(unit, i, harmful and filter or ranged("HELPFUL", filter))
	elseif harmful then
		tip:SetUnitDebuff(unit, i)
	else
		tip:SetUnitBuff(unit, i)
	end
end
function M.SetUnitBuff(tip, unit, i, filter) M.SetUnitAura(tip, unit, i, ranged("HELPFUL", filter)) end
function M.SetUnitDebuff(tip, unit, i, filter) M.SetUnitAura(tip, unit, i, ranged("HARMFUL", filter)) end
set("CancelUnitBuff", function(unit, i)
	CancelPlayerBuff((GetPlayerBuff(i - 1, "HELPFUL")))
end)

-- ------------------------------------------------------------------ casting
-- UnitCastingInfo and UnitChannelInfo, built from the player's SPELLCAST_ events and, for the
-- other units, from ClassicAPI or SuperWoW's UNIT_CASTEVENT when the player runs one of them.
local casts = {}
local classicCasts = type(C_Spell) == "table" and C_Spell.UnitCastingInfo and C_Spell.UnitChannelInfo and true or false
local function casting(unit)
	if unit == "player" then
		return casts.player
	end
	if SUPERWOW_VERSION or SUPERWOW_STRING then
		local _, guid = UnitExists(unit)
		local c = guid and casts[guid]
		if c and c.finish > GetTime() then
			return c
		end
	end
end
-- name, rank, text, icon, start ms, end ms, trade skill, id, not interruptible
set("UnitCastingInfo", function(unit)
	if classicCasts and unit ~= "player" then
		-- no id: Fire sends none either, and the two are compared
		local name, text, icon, from, to, trade, _, shielded = C_Spell.UnitCastingInfo(unit)
		if name and from and to then
			return name, "", text or name, icon, from, to, trade, nil, shielded
		end
		return nil
	end
	local c = casting(unit)
	if c and not c.channel then
		return c.name, "", c.name, c.icon, c.start * 1000, c.finish * 1000, nil, c.id, nil
	end
end)
set("UnitChannelInfo", function(unit)
	if classicCasts and unit ~= "player" then
		local name, text, icon, from, to, trade, shielded = C_Spell.UnitChannelInfo(unit)
		if name and from and to then
			return name, "", text or name, icon, from, to, trade, shielded
		end
		return nil
	end
	local c = casting(unit)
	if c and c.channel then
		return c.name, "", c.name, c.icon, c.start * 1000, c.finish * 1000, nil, nil
	end
end)

local iconOf = {}
function ForeverUI.SpellIcon(name)
	if not name then
		return nil
	end
	if iconOf[name] == nil then
		local i = 1
		while true do
			local n = GetSpellName(i, "spell")
			if not n then
				break
			end
			iconOf[n] = GetSpellTexture(i, "spell")
			i = i + 1
		end
		iconOf[name] = iconOf[name] or false
	end
	return iconOf[name] or nil
end

local castWatcher = CreateFrame("Frame")
for _, e in ipairs({ "SPELLCAST_START", "SPELLCAST_STOP", "SPELLCAST_FAILED", "SPELLCAST_INTERRUPTED", "SPELLCAST_DELAYED",
	"SPELLCAST_CHANNEL_START", "SPELLCAST_CHANNEL_UPDATE", "SPELLCAST_CHANNEL_STOP", "SPELLS_CHANGED" }) do
	castWatcher:RegisterEvent(e)
end
-- the player's own come from the events above
local CLASSIC_CASTS = { UNIT_SPELLCAST_START = true, UNIT_SPELLCAST_STOP = true, UNIT_SPELLCAST_INTERRUPTED = true,
	UNIT_SPELLCAST_CHANNEL_START = true, UNIT_SPELLCAST_CHANNEL_STOP = true }
if classicCasts then
	for e in pairs(CLASSIC_CASTS) do
		castWatcher:RegisterEvent(e)
	end
elseif SUPERWOW_VERSION or SUPERWOW_STRING then
	castWatcher:RegisterEvent("UNIT_CASTEVENT")
end
castWatcher:SetScript("OnEvent", function()
	if CLASSIC_CASTS[event] then
		-- unit, cast guid, spell id, spell name, rank
		if arg1 ~= "player" then
			send(event, arg1, arg4, arg5)
		end
		return
	end
	local now, c = GetTime(), casts.player
	if event == "SPELLCAST_START" then
		casts.player = { name = arg1, icon = ForeverUI.SpellIcon(arg1), start = now, finish = now + arg2 / 1000 }
		send("UNIT_SPELLCAST_START", "player", arg1)
	elseif event == "SPELLCAST_CHANNEL_START" then
		-- duration first, and the name is the channel's label
		casts.player = { name = arg2, icon = ForeverUI.SpellIcon(arg2), start = now, finish = now + arg1 / 1000, channel = true }
		send("UNIT_SPELLCAST_CHANNEL_START", "player", arg2)
	elseif event == "SPELLCAST_DELAYED" then
		if c then
			c.start, c.finish = c.start + arg1 / 1000, c.finish + arg1 / 1000
			send("UNIT_SPELLCAST_DELAYED", "player", c.name)
		end
	elseif event == "SPELLCAST_CHANNEL_UPDATE" then
		if c then
			local length = c.finish - c.start
			c.finish = now + arg1 / 1000
			c.start = c.finish - length
			send("UNIT_SPELLCAST_CHANNEL_UPDATE", "player", c.name)
		end
	elseif event == "SPELLCAST_CHANNEL_STOP" then
		if c and c.channel then
			casts.player = nil
			send("UNIT_SPELLCAST_CHANNEL_STOP", "player", c.name)
		end
	elseif event == "SPELLCAST_STOP" then
		-- also sent for an instant cast while a channel runs
		if c and not c.channel then
			casts.player = nil
			send("UNIT_SPELLCAST_STOP", "player", c.name)
		end
	elseif event == "SPELLCAST_FAILED" or event == "SPELLCAST_INTERRUPTED" then
		if c and not c.channel then
			casts.player = nil
			send("UNIT_" .. event, "player", c.name)
		end
	elseif event == "SPELLS_CHANGED" then
		iconOf = {}
	elseif event == "UNIT_CASTEVENT" then
		-- caster guid, target guid, START / CAST / FAIL / CHANNEL / MAINHAND / OFFHAND, spell id, ms
		if arg3 == "START" or arg3 == "CHANNEL" then
			local name, _, icon
			if SpellInfo then
				name, _, icon = SpellInfo(arg4)
			end
			casts[arg1] = { name = name or "", icon = icon, start = now, finish = now + (arg5 or 0) / 1000,
				channel = arg3 == "CHANNEL", id = arg4 }
		elseif arg3 == "CAST" or arg3 == "FAIL" then
			casts[arg1] = nil
		else
			return
		end
		local _, target = UnitExists("target")
		if target == arg1 then
			send(arg3 == "START" and "UNIT_SPELLCAST_START" or arg3 == "CHANNEL" and "UNIT_SPELLCAST_CHANNEL_START"
				or arg3 == "FAIL" and "UNIT_SPELLCAST_INTERRUPTED" or "UNIT_SPELLCAST_STOP", "target")
		end
	end
end)

-- ---------------------------------------------------------- settings, clicks
-- 1.12's GetCVar raises an error on a name it does not know
local CVARS = { playerStatusText = "statusBarText", targetStatusText = "statusBarText", petStatusText = "statusBarText",
	partyStatusText = "statusBarText" }
local own = { showTargetOfTarget = "1", statusTextPercentage = "0", rotateMinimap = "0", showNewbieTips = "0",
	fullSizeFocusFrame = "0", threatWarning = "0", buffDurations = "1", questFadingDisable = "1", secureAbilityToggle = "1" }
local function getCVar(name)
	local real = CVARS[name] or name
	if own[real] then
		return ForeverUIDB and ForeverUIDB.cvars and ForeverUIDB.cvars[real] or own[real]
	end
	local ok, value = pcall(GetCVar, real)
	return ok and value or nil
end
set("GetCVar", getCVar)
set("GetCVarBool", function(name)
	local v = getCVar(name)
	return v and v ~= "0" and v ~= "" and 1 or nil
end)
set("SetCVar", function(name, value)
	local real = CVARS[name] or name
	if own[real] then
		ForeverUIDB = ForeverUIDB or {}
		ForeverUIDB.cvars = ForeverUIDB.cvars or {}
		ForeverUIDB.cvars[real] = tostring(value)
		return
	end
	pcall(SetCVar, real, value)
end)

set("IsModifiedClick", function(action)
	if action == "CHATLINK" or action == "SPLITSTACK" or action == "QUESTWATCHTOGGLE" or action == "COMPAREITEMS" then
		return IsShiftKeyDown()
	elseif action == "DRESSUP" then
		return IsControlKeyDown()
	elseif action == "SELFCAST" or action == "FOCUSCAST" then
		return IsAltKeyDown()
	elseif action == "PICKUPACTION" then
		return IsShiftKeyDown()
	elseif action then
		return nil
	end
	return IsShiftKeyDown() or IsControlKeyDown() or IsAltKeyDown()
end)
set("ChatEdit_InsertLink", function(text)
	if text and ChatFrameEditBox:IsVisible() then
		ChatFrameEditBox:Insert(text)
		return 1
	end
end)
set("ChatEdit_GetActiveWindow", function()
	return ChatFrameEditBox:IsVisible() and ChatFrameEditBox or nil
end)
-- opened by the caller, which then puts a link in it
set("ChatEdit_GetLastActiveWindow", function() return ChatFrameEditBox end)
set("HandleModifiedItemClick", function(link)
	if not link then
		return nil
	end
	if IsControlKeyDown() then
		DressUpItemLink(link)
		return 1
	elseif IsShiftKeyDown() and ChatFrameEditBox:IsVisible() then
		ChatFrameEditBox:Insert(link)
		return 1
	end
end)
-- 1.12 cannot read the mouse buttons
set("IsMouseButtonDown", function() return nil end)

-- spells: 1.12 knows the spell book only; SuperWoW also reads a spell by its number
set("GetSpellInfo", function(spell, book)
	if type(spell) == "number" and book then
		local name, rank = GetSpellName(spell, book)
		return name, rank, GetSpellTexture(spell, book)
	elseif type(spell) == "number" then
		if G.GetSpellInfo then
			return GetSpellInfo(spell)
		elseif SpellInfo then
			return SpellInfo(spell)
		end
		return nil
	elseif spell and ForeverUI.SpellIcon(spell) then
		return spell, "", ForeverUI.SpellIcon(spell)
	end
end)

-- items: 1.12 gives no item level
set("GetItemInfo", function(item)
	if not item then
		return nil
	end
	if type(item) == "string" then
		local _, _, id = strfind(item, "item:(%d+)")
		item = tonumber(id) or item
	end
	local name, link, quality, level, kind, subkind, stack, equip, texture = GetItemInfo(item)
	return name, link, quality, level, level, kind, subkind, stack, equip, texture
end)
set("GetContainerNumFreeSlots", function(bag)
	local free = 0
	for slot = 1, GetContainerNumSlots(bag) do
		if not GetContainerItemInfo(bag, slot) then
			free = free + 1
		end
	end
	return free, 0
end)

-- ------------------------------------------------------ client frame helpers
-- the arguments 1.12 takes in the other order
set("UIDropDownMenu_SetWidth", function(frame, width, padding) UIDropDownMenu_SetWidth(width, frame) end)
set("UIDropDownMenu_SetButtonWidth", function(frame, width) UIDropDownMenu_SetButtonWidth(width, frame) end)
set("UIDropDownMenu_SetText", function(frame, text) UIDropDownMenu_SetText(text, frame) end)
set("UIDropDownMenu_JustifyText", function(frame, justify) UIDropDownMenu_JustifyText(justify, frame) end)
set("UIDropDownMenu_SetAnchor", function(frame, x, y, point, relativeTo, relativePoint)
	UIDropDownMenu_SetAnchor(x, y, frame, point, relativeTo, relativePoint)
end)
set("UIDropDownMenu_CreateInfo", function() return {} end)
set("UIDropDownMenu_EnableDropDown", function(f)
	getglobal(f:GetName() .. "Button"):Enable()
end)
set("UIDropDownMenu_DisableDropDown", function(f)
	getglobal(f:GetName() .. "Button"):Disable()
end)
set("UIDropDownMenu_AddButton", function(info, level)
	local fn = info.func
	if fn and not info.foreverFunc then
		info.foreverFunc = fn
		info.func = function(a1, a2)
			fn(this, a1, a2, UIDropDownMenuButton_GetChecked and UIDropDownMenuButton_GetChecked())
		end
	end
	UIDropDownMenu_AddButton(info, level)
end)
set("PanelTemplates_TabResize", function(tab, padding, absolute, minWidth, maxWidth)
	PanelTemplates_TabResize(padding, tab, absolute, maxWidth)
end)
set("CooldownFrame_SetTimer", function(f, start, duration, enable)
	CooldownFrame_SetTimer(f, start or 0, duration or 0, enable or 0)
end)

-- buttons made in FrameXML that work on "this"
local function asThis(name)
	set(name, function(self, a1, a2, a3)
		local fn = G[name]
		local t = this
		this = self or t
		local r = fn(a1, a2, a3)
		this = t
		return r
	end)
end
for _, name in ipairs({ "ActionButton_Update", "ActionButton_UpdateUsable", "ActionButton_UpdateState", "ActionButton_UpdateCooldown",
	"ActionButton_UpdateHotkeys", "ActionButton_SetTooltip", "PaperDollItemSlotButton_Update", "PaperDollItemSlotButton_OnEnter",
	"BankFrameItemButton_OnUpdate", "UnitFrame_OnEnter", "UnitFrame_OnLeave", "CombatFeedback_Initialize", "CombatFeedback_OnUpdate",
	"CombatFeedback_OnCombatEvent", "MoneyFrame_SetType", "MoneyFrame_OnLoad", "SmallMoneyFrame_OnLoad", "MoneyFrame_UpdateMoney" }) do
	asThis(name)
end

set("GetQuestDifficultyColor", function(level) return GetDifficultyColor(level) end)
set("SetPortraitToTexture", function(texture, file)
	if type(texture) == "string" then
		texture = getglobal(texture)
	end
	-- the client rounds a texture given by its name, Turtle's also one given itself
	if G.SetPortraitToTexture and pcall(SetPortraitToTexture, texture:GetName() or texture, file) then
		return
	end
	texture:SetTexture(file)
end)

-- fonts 3.3.5 added: the 1.12 one that looks the same
local FONTS = { GameFontNormalLeft = "GameFontNormal", GameFontNormalSmallLeft = "GameFontNormalSmall",
	GameFontHighlightLeft = "GameFontHighlight", GameFontHighlightSmallLeft = "GameFontHighlightSmall",
	GameFontDisableSmallLeft = "GameFontDisableSmall", GameFontNormalMed3 = "GameFontNormal",
	GameFontHighlightMedium = "GameFontHighlight", SystemFont_Med2 = "GameFontNormal", SystemFont_Shadow_Large = "GameFontNormalLarge",
	GameFontHighlightSmallOutline = "GameFontHighlightSmall", FriendsFont_Normal = "GameFontNormal", FriendsFont_Small = "GameFontHighlightSmall", GameFontBlack = "GameFontNormal",
	GameFontBlackSmall = "GameFontNormalSmall", NumberFontNormalSmallGray = "NumberFontNormalSmallGray",
	NumberFontNormalRight = "NumberFontNormal", QuestFont = "QuestFont", QuestFontNormalSmall = "QuestFont",
	GameFontNormalLeftBottom = "GameFontNormal", GameFontNormalLeftGreen = "GameFontGreen", GameFontNormalLeftYellow = "GameFontNormal" }
local function font(name)
	return G[name] or G[FONTS[name] or ""]
end
for name in pairs(FONTS) do
	if not G[name] then
		set(name, font(name))
	end
end
-- a new font object must not undo the alignment set before
function M.SetFontObject(o, fontObject)
	local h = o.GetJustifyH and o:GetJustifyH()
	local v = o.GetJustifyV and o:GetJustifyV()
	o:SetFontObject(fontObject)
	if h then o:SetJustifyH(h) end
	if v then o:SetJustifyV(v) end
end
-- a font given by name
function M.CreateFontString(o, name, layer, inherits)
	if type(inherits) == "string" and not G[inherits] and FONTS[inherits] then
		inherits = FONTS[inherits]
	end
	return o:CreateFontString(name, layer, inherits)
end

-- a few texts 3.3.5 added
for name, value in pairs({ PLAYER_LIST_DELIMITER = ", ", PET_FOOD_DELIMIT = ", ", STAT_FORMAT = "%s:" }) do
	if not G[name] then
		set(name, value)
	end
end

-- the open dropdown menu, the frame itself
set("_menu", function(variable)
	local name = G[variable]
	return type(name) == "string" and G[name] or name
end)

-- ------------------------------------------------- what 1.12 has under another name
local ALIAS = { InviteUnit = "InviteByName", GuildPromote = "GuildPromoteByName", GuildDemote = "GuildDemoteByName",
	GuildUninvite = "GuildUninviteByName", GetCurrentKeyBoardFocus = "" }
for name, old in pairs(ALIAS) do
	if not G[name] and G[old] then
		set(name, G[old])
	end
end
set("CooldownFrame_Set", CooldownFrame_SetTimer)
if not G.UnitInRange then
	-- 1.12 measures no range: about 28 yards is the farthest it answers
	set("UnitInRange", function(unit) return CheckInteractDistance(unit, 4) end)
end
if not G.UnitIsRaidOfficer then
	set("UnitIsRaidOfficer", function(unit)
		for i = 1, GetNumRaidMembers() do
			if UnitIsUnit("raid" .. i, unit) then
				local _, rank = GetRaidRosterInfo(i)
				return rank > 0 and 1 or nil
			end
		end
	end)
end
set("IsCurrentSpell", function(id, book)
	return G.IsCurrentCast and book and IsCurrentCast(id, book) or nil
end)
set("GetMoneyString", function(money)
	local gold, silver, copper = floor(money / 10000), floor(math.mod(money, 10000) / 100), math.mod(money, 100)
	local text = ""
	if gold > 0 then text = gold .. "|cffffd700g|r " end
	if silver > 0 then text = text .. silver .. "|cffc7c7cfs|r " end
	if copper > 0 or text == "" then text = text .. copper .. "|cffeda55fc|r" end
	return text
end)
set("GetThreatStatusColor", function(status)
	if status == 3 then return 1, 0, 0 elseif status == 2 then return 1, .6, 0 elseif status == 1 then return 1, 1, .47 end
	return .69, .69, .69
end)
set("GetInboxItem", function(index) return GetInboxItem(index) end)

local VALUES = {
	ATTACHMENTS_MAX = 1, ATTACHMENTS_MAX_SEND = 1, ATTACHMENTS_MAX_RECEIVE = 1, ATTACHMENTS_PER_ROW_SEND = 7,
	ATTACHMENTS_PER_ROW_RECEIVE = 7, TRADE_ENCHANT_SLOT = 7, MAX_ARENA_TEAMS = 0, MAX_WATCHED_TOKENS = 0,
	MAX_ACCOUNT_MACROS = 18, MAX_CHARACTER_MACROS = 18, MODELFRAME_DEFAULT_ROTATION = 0.61, MAX_REPUTATION_REACTION = 8,
	CONSOLIDATE_BUFFS = "", ENABLE_COLORBLIND_MODE = "0", QUEST_DASH = "- ", CHAT_TAB_HIDE_DELAY = 1,
	CLASS_SORT_ORDER = { "WARRIOR", "PALADIN", "PRIEST", "SHAMAN", "DRUID", "ROGUE", "MAGE", "WARLOCK", "HUNTER" },
	CLASS_ICON_TCOORDS = { WARRIOR = { 0, .25, 0, .25 }, MAGE = { .25, .49609375, 0, .25 }, ROGUE = { .49609375, .7421875, 0, .25 },
		DRUID = { .7421875, .98828125, 0, .25 }, HUNTER = { 0, .25, .25, .5 }, SHAMAN = { .25, .49609375, .25, .5 },
		PRIEST = { .49609375, .7421875, .25, .5 }, WARLOCK = { .7421875, .98828125, .25, .5 }, PALADIN = { 0, .25, .5, .75 } },
	FACTION_AT_WAR_COLOR = { r = 1, g = 0, b = 0 }, FRIENDS_GRAY_COLOR = { r = .486, g = .518, b = .541 },
	FRIENDS_BUTTON_TYPE_WOW = 1, SQUELCH_TYPE_IGNORE = 1,
	FRIENDS_TEXTURE_AFK = "Interface\\AddOns\\ForeverUI\\art\\none", FRIENDS_TEXTURE_DND = "Interface\\AddOns\\ForeverUI\\art\\none",
	QuestDifficultyColors = { impossible = { r = 1, g = .1, b = .1 }, verydifficult = { r = 1, g = .5, b = .25 }, difficult = { r = 1, g = 1, b = 0 },
		standard = { r = .25, g = .75, b = .25 }, trivial = { r = .5, g = .5, b = .5 }, header = { r = .7, g = .7, b = .7 } },
	READY_CHECK_READY_TEXTURE = "", READY_CHECK_NOT_READY_TEXTURE = "", READY_CHECK_AFK_TEXTURE = "", READY_CHECK_WAITING_TEXTURE = "",
	-- texts 3.3.5 added
	HONOR_TODAY = "Today", HONOR_POINTS = "Honor Points", PVP = "PvP", ATTACK_POWER = "Attack Power", MELEE_CRIT_CHANCE = "Crit Chance",
	SHOW_ALL_SPELL_RANKS = "Show all spell ranks", ACTIVATE = "Activate", REWARD_TITLE = "Title", ABANDON_QUEST_ABBREV = "Abandon",
	SHARE_QUEST_ABBREV = "Share", TRACK_QUEST_ABBREV = "Track", QUEST_SUGGESTED_GROUP_NUM = "Suggested Players [%d]", QUESTS_LABEL = "Quests",
	FLOOR_NUMBER = "Level %d", AURAS = "Auras", STATISTICS = "Statistics", MOUNTS = "Mounts", COMPANIONS = "Companions",
	EQUIPMENT_MANAGER = "Equipment Manager", OBJECTIVES_VIEW_IN_QUESTLOG = "Show in Quest Log", DURABILITY = "Durability",
	TOOLTIP_TALENT_UNLEARN = "Right click to unlearn", LINK_TRADESKILL_TOOLTIP = "", CRAFT_IS_MAKEABLE = CRAFT_IS_MAKEABLE or "Have Materials",
	GAMES = "Games", WIN_LOSS = "Win - Loss", RATING = "Rating", ARENA_THIS_SEASON = "Season", PVP_TEAMSIZE = "(%dv%d)", PLAYER_V_PLAYER = "PvP",
	GUILD_EVENT_LOG = "Guild Event Log",
}
for name, value in pairs(VALUES) do
	if G[name] == nil then
		set(name, value)
	end
end
-- 1.12 names a player's class but gives no token for it. Another addon (ClassicAPI) may have the
-- names table already: the tokens are needed all the same.
do
	local tokens = {}
	for _, token in ipairs(VALUES.CLASS_SORT_ORDER) do
		tokens[strsub(token, 1, 1) .. strlower(strsub(token, 2))] = token
	end
	for _, list in ipairs({ G.LOCALIZED_CLASS_NAMES_MALE or {}, G.LOCALIZED_CLASS_NAMES_FEMALE or {} }) do
		for token, name in pairs(list) do
			tokens[name] = token
		end
	end
	local own, ownToken = UnitClass("player")
	if own and ownToken then
		tokens[own] = ownToken
	end
	if not G.LOCALIZED_CLASS_NAMES_MALE then
		local names = {}
		for name, token in pairs(tokens) do
			names[token] = names[token] or name
		end
		if ownToken then names[ownToken] = own end
		set("LOCALIZED_CLASS_NAMES_MALE", names)
	end
	set("GetGuildRosterInfo", function(i)
		local name, rank, index, level, class, zone, note, officer, online, status = GetGuildRosterInfo(i)
		return name, rank, index, level, class, zone, note, officer, online, status, class and tokens[class]
	end)
	set("GetWhoInfo", function(i)
		local name, guild, level, race, class, zone = GetWhoInfo(i)
		return name, guild, level, race, class, zone, class and tokens[class]
	end)
end

-- frames of 3.3.5 that have no counterpart: hidden ones answer in their place
local hidden = CreateFrame("Frame")
hidden:Hide()
for _, name in ipairs({ "MerchantGuildBankRepairButton", "InboxTooMuchMail", "SendMailMoneyButton", "OpenMailReportSpamButton",
	"WorldStateScoreFrameClass" }) do
	if not G[name] then
		local b = CreateFrame("CheckButton", nil, hidden)
		b:Hide()
		set(name, b)
	end
end
for _, name in ipairs({ "MerchantGuildBankRepairButtonIcon", "SendMailHorizontalBarLeft2" }) do
	set(name, hidden:CreateTexture(nil, "ARTWORK"))
end
set("GetBuybackItemLink", G.GetBuybackItemLink or function() return nil end)

-- the quality of an item, from the color of its link: 1.12 answers -1 for most bag slots
local function linkQuality(link)
	local _, _, hex = strfind(link or "", "|c%x%x(%x%x%x%x%x%x)")
	if not hex then
		return nil
	end
	for q = 0, 6 do
		local c = ITEM_QUALITY_COLORS[q]
		if c and strfind(string.lower(c.hex or ""), string.lower(hex), 1, true) then
			return q
		end
	end
end
ForeverUI.LinkQuality = linkQuality
set("GetContainerItemInfo", function(bag, slot)
	local texture, count, locked, quality, readable = GetContainerItemInfo(bag, slot)
	if texture and (not quality or quality < 0) then
		quality = linkQuality(GetContainerItemLink(bag, slot))
	end
	return texture, count, locked, quality, readable
end)

-- the portrait ring hangs over the left edge of a window
if UIParent.LEFT_OFFSET == 0 then
	UIParent.LEFT_OFFSET = 16
end

set("GetNumGuildEvents", G.GetNumGuildEvents or function() return 0 end)

function M.SetOwner(tip, owner, anchor, x, y)
	tip.foreverOwner = owner
	tip:SetOwner(owner, anchor, x or 0, y or 0)
end
function M.GetOwner(tip)
	local o = tip.foreverOwner
	return o and tip:IsOwned(o) and o or nil
end
function M.GetTexCoord(t)
	if t.GetTexCoord then
		return t:GetTexCoord()
	end
	return 0, 1, 0, 1
end

-- 1.12 takes r, g, b; the later client a colour name
local MONEY_COLORS = { white = { 1, 1, 1 }, red = { 1, 0.1, 0.1 }, gray = { 0.5, 0.5, 0.5 }, yellow = { 1, 0.82, 0 } }
local moneyColor = G.SetMoneyFrameColor
set("SetMoneyFrameColor", function(name, r, g, b)
	local c = MONEY_COLORS[r]
	if c then
		r, g, b = c[1], c[2], c[3]
	end
	if moneyColor and r and g then
		return moneyColor(name, r, g, b)
	end
end)

-- client functions that 3.3.5 gives the frame to first, and that read it from "this" in 1.12
local function framed(name)
	local old = G[name]
	if type(old) ~= "function" then return end
	set(name, function(frame, a1, a2, a3, a4, a5, a6)
		local before = this
		this = frame
		-- called through the globals: another addon may have replaced it since
		local r = G[name](a1, a2, a3, a4, a5, a6)
		this = before
		return r
	end)
end
for _, name in ipairs({ "CombatFeedback_Initialize", "CombatFeedback_OnCombatEvent",
	"CombatFeedback_OnUpdate", "MoneyFrame_SetType" }) do
	framed(name)
end
-- the argument says "the pet" there; a party member is found by the frame's number
set("PartyMemberBuffTooltip_Update", function(frame)
	local before = this
	this = frame
	PartyMemberBuffTooltip_Update(frame.unit == "pet" and 1 or nil)
	this = before
end)
set("GameTooltip_AddNewbieTip", function(frame, text, r, g, b, newbieText, noNormalText)
	local before = this
	this = frame
	if newbieText then
		GameTooltip_AddNewbieTip(text, r, g, b, newbieText, noNormalText)
	elseif text and not noNormalText then
		-- no beginner's text for this button: 1.12 would fail on it
		GameTooltip:SetOwner(frame, "ANCHOR_RIGHT")
		GameTooltip:SetText(text, r, g, b)
	end
	this = before
end)
set("IsPassiveSpell", IsSpellPassive)
-- 1.12 cannot take a weapon enchant off
if not CancelItemTempEnchantment then
	set("CancelItemTempEnchantment", function() end)
end
