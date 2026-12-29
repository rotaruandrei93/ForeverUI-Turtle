ForeverUI_File(function() setfenv(1, ForeverUI_Env)
-- The options of ShaguTweaks as lines of the settings window (Options.lua), in place of its own
-- window. As there, a choice is kept aside (S.staged) until Apply, which reloads the interface:
-- its modules start with the interface.

local ForeverUI = ForeverUI or {}
_G.ForeverUI = ForeverUI

local I = ForeverUI.Integrations
local T = ForeverUI.OptionsTexts

local S = {}
ForeverUI.Tweaks = S

local function there()
	local st = _G["ShaguTweaks"]
	if type(st) ~= "table" or type(st.mods) ~= "table" or type(_G["ShaguTweaks_config"]) ~= "table" then return nil end
	if st.API and st.API.IsSupportedRuntime and not st.API.IsSupportedRuntime() then return nil end
	return st
end
S.There = there

local function preview(config)
	local st = there()
	if st and st.PreviewSettings then pcall(st.PreviewSettings, config) end
end

-- ------------------------------------------------------------------- Kept aside until Apply
function S.Start()
	local saved = _G["ShaguTweaks_config"] or {}
	S.staged = {}
	for k, v in pairs(saved) do S.staged[k] = v end
	S.staged.overwrites = {}
	for k, v in pairs(saved.overwrites or {}) do S.staged.overwrites[k] = v end
end

local function config()
	if not S.staged then S.Start() end
	return S.staged
end

function S.Pending()
	local saved = _G["ShaguTweaks_config"]
	if not S.staged or not saved then return false end
	for k, v in pairs(S.staged) do
		if k ~= "overwrites" and saved[k] ~= v then return true end
	end
	local before = saved.overwrites or {}
	for k, v in pairs(S.staged.overwrites) do
		if before[k] ~= v then return true end
	end
	return false
end

function S.Discard()
	S.staged = nil
	preview(_G["ShaguTweaks_config"])
end

function S.Apply()
	local saved = _G["ShaguTweaks_config"]
	for k, v in pairs(config()) do saved[k] = v end
	S.staged = nil
	-- the client keeps the mask of a square minimap through a reload
	pcall(Minimap.SetMaskTexture, Minimap, "Textures\\MinimapMask")
	ReloadUI()
end

local function staged()
	preview(config())
	if S.changed then S.changed() end
end

-- ------------------------------------------------------------------- One module, one or more lines
-- Why a module cannot be used now, or nil
local function blocked(mod)
	if mod.conflicts and IsAddOnLoaded(mod.conflicts) then return string.format(T.takenBy, mod.conflicts) end
	if I.Quiet(mod.title) then return T.quiet end
	local reason = mod.unavailable and mod.unavailable(config())
	if reason then return reason end
	for _, title in ipairs(mod.requires or {}) do
		if config()[title] ~= 1 then return string.format(T.needs, title) end
	end
	return nil
end

local function slider(mod, d, label)
	return { kind = "slider", label = label, tip = mod.description, min = d.min, max = d.max, step = d.step or 1,
		default = d.default or d.min,
		get = function() return tonumber(config().overwrites[d.key]) or d.default or d.min end,
		set = function(v)
			config().overwrites[d.key] = math.floor(v + 0.5)
			staged()
		end }
end

local function choice(mod)
	return { kind = "choice", label = mod.title, tip = mod.description, labels = mod.labels, values = mod.values, default = mod.default,
		get = function()
			local now = config()[mod.key]
			for _, v in ipairs(mod.values) do
				if v == now then return v end
			end
			return mod.default
		end,
		set = function(v)
			config()[mod.key] = v
			staged()
		end }
end

local function lines(mod, list)
	local first
	if mod.clientMod then
		return
	elseif mod.slider then
		first = slider(mod, mod.slider, mod.title)
	elseif mod.values then
		first = choice(mod)
	elseif mod.state then
		first = { kind = "button", label = mod.title, tip = mod.description,
			text = function() return mod.state.get() and (mod.state.stop or T.stopTest) or (mod.state.start or T.startTest) end,
			click = function()
				mod.state.set(not mod.state.get())
				preview(config())
			end }
	else
		first = { kind = "check", label = mod.title, tip = mod.description, default = mod.enabled and true or false,
			get = function() return config()[mod.title] == 1 and not blocked(mod) end,
			set = function(on)
				config()[mod.title] = on and 1 or 0
				staged()
			end }
	end
	list[_len(list) + 1] = first
	for _, d in ipairs(mod.sliders or {}) do list[_len(list) + 1] = slider(mod, d, d.label or d.key) end
	local usable = function() return not blocked(mod) end
	first.usable, first.why = usable, function() return blocked(mod) end
end

-- ------------------------------------------------------------------- Categories
-- Dark and Bronze: two modules, one choice
local function palette(st)
	local dark, bronze = st.T["Dark"], st.T["Bronze"]
	if not st.mods[dark] and not st.mods[bronze] then return nil end
	local o = { kind = "choice", label = st.T["UI Palette"], tip = st.T["Choose which palette recolors the interface: Default, Dark or Bronze."],
		labels = { st.T["Default"], dark, bronze }, values = { "none", "dark", "bronze" },
		get = function() return config()[dark] == 1 and "dark" or config()[bronze] == 1 and "bronze" or "none" end,
		set = function(v)
			config()[dark], config()[bronze] = v == "dark" and 1 or 0, v == "bronze" and 1 or 0
			staged()
		end }
	o.default = st.mods[dark] and st.mods[dark].enabled and "dark" or st.mods[bronze] and st.mods[bronze].enabled and "bronze" or "none"
	o.usable = function() return not I.Quiet("Dark") end
	o.why = function() return I.Quiet("Dark") and T.quiet or nil end
	return o
end

local function before(a, b)
	if (a.section or "") ~= (b.section or "") then return (a.section or "") < (b.section or "") end
	if (a.sortOrder or 0) ~= (b.sortOrder or 0) then return (a.sortOrder or 0) < (b.sortOrder or 0) end
	if a.sortAfter == b.title then return false end
	if b.sortAfter == a.title then return true end
	local x, y = a.sortAfter or a.title, b.sortAfter or b.title
	if x ~= y then return x < y end
	return a.title < b.title
end

-- its category -> modules, in order
local function gather(st)
	local by = {}
	local function put(mod)
		local c = mod.category or st.T["General"]
		by[c] = by[c] or {}
		table.insert(by[c], mod)
	end
	for title, mod in pairs(st.mods) do
		if mod.title ~= st.T["Dark"] and mod.title ~= st.T["Bronze"] and mod.expansions and mod.expansions.vanilla then put(mod) end
	end
	for _, option in ipairs(st.errorOptions or {}) do put(option) end
	for _, mods in pairs(by) do table.sort(mods, before) end
	return by
end

-- Which page of the settings window has which category; the rest are pages of their own
local PAGE = { general = { "General", "Interface" }, bars = { "Action Bar" }, units = { "Unit Frames" }, minimap = { "Minimap & World Map" },
	chat = { "Chat & Social" }, playerAuras = { "Player Auras" }, targetAuras = { "Target Auras" }, tooltip = { "Tooltip" },
	loot = { "Loot & Items" }, merchant = { "Merchant" }, macro = { "Macro" }, look = { "ForeverUI" } }

-- Adds the lines of a page to its list
function S.Fill(page, list)
	local st = there()
	if not st then return end
	local by = gather(st)
	local names = PAGE[page]
	if page == "mods" then
		-- modules of other addons
		local known = {}
		for _, set in pairs(PAGE) do
			for _, name in ipairs(set) do known[st.T[name]] = true end
		end
		names = {}
		for name in pairs(by) do
			if not known[name] then names[_len(names) + 1] = name end
		end
		table.sort(names)
	end
	for _, name in ipairs(names or {}) do
		local mods = by[page == "mods" and name or st.T[name]]
		local section
		if name == "Interface" then list[_len(list) + 1] = palette(st) end
		if page == "mods" then list[_len(list) + 1] = { kind = "section", text = name } end
		for _, mod in ipairs(mods or {}) do
			if mod.section and mod.section ~= section and not mod.clientMod then
				section = mod.section
				list[_len(list) + 1] = { kind = "section", text = section }
			end
			lines(mod, list)
		end
	end
end

function S.HasMods()
	local list = {}
	S.Fill("mods", list)
	return _len(list) > 0
end

-- ------------------------------------------------------------------- Its own window
-- Its modules, and other addons, ask for the window by name
function S.Adopt()
	if _G["ForeverUI_OtherTweaks"] or not _G["ShaguTweaks"] then return end
	local O = ForeverUI.Options
	_G["AdvancedSettingsGUI"] = {
		Show = function() O.Open() end,
		Hide = function() if O.window then O.window:Hide() end end,
		IsShown = function() return O.window and O.window:IsShown() end,
		IsVisible = function() return O.window and O.window:IsVisible() end,
		UpdateOptionAvailability = function() if O.window and O.window:IsShown() then O.Refresh() end end,
	}
	_G["GameMenuButtonAdvancedOptions"] = _G["ForeverUIGameMenuButtonSettings"]
	-- /st opens the settings; /st list, /st name value and /st reset as before
	local old = SlashCmdList["STWEAKS"]
	SlashCmdList["STWEAKS"] = function(text)
		text = string.gsub(text or "", "^%s*(.-)%s*$", "%1")
		if text == "" then O.Toggle() elseif text == "list" then old("") else old(text) end
	end
end

-- ------------------------------------------------------------------- The addon of its own
-- Still installed: its settings are in ShaguTweaks_config, which this addon saves too. Once it is
-- off, they are the settings of the one in here.
if _G["ForeverUI_OtherTweaks"] then
	StaticPopupDialogs["FOREVERUI_TWEAKS"] = { text = T.merge, button1 = YES, button2 = NO, timeout = 0, whileDead = 1,
		OnAccept = function()
			for i = 1, GetNumAddOns() do
				local name = GetAddOnInfo(i)
				if name and string.find(string.lower(name), "^shagutweaks") then DisableAddOn(name) end
			end
			ReloadUI()
		end }
	local asker = CreateFrame("Frame")
	_M.RegisterEvent(asker, "PLAYER_ENTERING_WORLD")
	_M.SetScript(asker, "OnEvent", function(self)
		_M.UnregisterEvent(self, "PLAYER_ENTERING_WORLD")
		StaticPopup_Show("FOREVERUI_TWEAKS")
	end)
end
end)
