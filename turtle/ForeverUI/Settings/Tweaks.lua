ForeverUI_File(function() setfenv(1, ForeverUI_Env)
-- The options of the modules (folder ShaguTweaks) as lines of the settings window (Options.lua).
-- They start with the interface: a choice is kept aside (S.staged) until Apply, which reloads.

local ForeverUI = ForeverUI or {}
_G.ForeverUI = ForeverUI

local I = ForeverUI.Integrations
local T = ForeverUI.OptionsTexts

local S = {}
ForeverUI.Tweaks = S

local there = I.Tweaks
S.There = there

local function preview(config)
	local st = there()
	if st and st.PreviewSettings then pcall(st.PreviewSettings, config) end
end

-- ------------------------------------------------------------------- Kept aside until Apply
-- Only what was changed; the rest is read from the saved settings, which others go on writing
-- meanwhile (places of elements)
local function over(saved)
	return setmetatable({}, { __index = saved })
end

function S.Start()
	local saved = _G["ShaguTweaks_config"] or {}
	saved.overwrites = saved.overwrites or {}
	S.staged = over(saved)
	rawset(S.staged, "overwrites", over(saved.overwrites))
end

local function config()
	if not S.staged then S.Start() end
	return S.staged
end
S.Config = config

-- how many options wait for the reload
function S.Pending()
	local saved = _G["ShaguTweaks_config"]
	if not S.staged or not saved then return 0 end
	local count = 0
	for k, v in pairs(S.staged) do
		if k ~= "overwrites" and saved[k] ~= v then count = count + 1 end
	end
	for k, v in pairs(S.staged.overwrites) do
		if saved.overwrites[k] ~= v then count = count + 1 end
	end
	return count
end

function S.Discard()
	S.staged = nil
	preview(_G["ShaguTweaks_config"])
end

function S.Apply()
	local saved, staged = _G["ShaguTweaks_config"], config()
	for k, v in pairs(staged) do
		if k ~= "overwrites" then saved[k] = v end
	end
	for k, v in pairs(staged.overwrites) do saved.overwrites[k] = v end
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
	local reason = mod.unavailable and mod.unavailable(config())
	if reason then return reason end
	for _, title in ipairs(mod.requires or {}) do
		if config()[title] ~= 1 then return string.format(T.needs, S.names[title] or title) end
	end
	return nil
end

-- changed, but not in use before the reload
local function waits(staged, saved, key)
	local v = rawget(staged, key)
	return v ~= nil and (saved or {})[key] ~= v
end

local function slider(mod, d, label)
	return { kind = "slider", label = label, tip = mod.description, min = d.min, max = d.max, step = d.step or 1,
		default = d.default or d.min, late = function() return waits(config().overwrites, (_G["ShaguTweaks_config"] or {}).overwrites, d.key) end,
		get = function() return tonumber(config().overwrites[d.key]) or d.default or d.min end,
		set = function(v)
			config().overwrites[d.key] = math.floor(v + 0.5)
			staged()
		end }
end

local function choice(mod)
	return { kind = "choice", label = mod.title, tip = mod.description, labels = mod.labels, values = mod.values, default = mod.default,
		late = function() return waits(config(), _G["ShaguTweaks_config"], mod.key) end,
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
			late = function() return waits(config(), _G["ShaguTweaks_config"], mod.title) end,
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
	first.module = mod.title
end

-- ------------------------------------------------------------------- Categories
-- Not options: the interface has one look (Migrate.lua)
local function fixed(st, mod)
	return mod.title == st.T["Dark"] or mod.title == st.T["Bronze"] or mod.key == "uiBorder"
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
		if not fixed(st, mod) and mod.expansions and mod.expansions.vanilla then put(mod) end
	end
	for _, option in ipairs(st.errorOptions or {}) do put(option) end
	for _, mods in pairs(by) do table.sort(mods, before) end
	return by
end

-- title of a module -> its name in the settings window, where that is another
S.names = {}

local taken = {}
function S.Begin() taken = {} end

-- One module by its English title: its lines go into the list
function S.Take(list, title)
	local st = there()
	if not st then return end
	local mod = st.mods[st.T[title]]
	for _, option in ipairs(not mod and st.errorOptions or {}) do
		if option.title == st.T[title] then mod = option end
	end
	if not mod or fixed(st, mod) or taken[mod] then return end
	taken[mod] = true
	lines(mod, list)
end

-- What nobody took of a category (of one of its parts, if named), under the headings it has
function S.Rest(list, category, part, plain)
	local st = there()
	if not st then return end
	local section
	for _, mod in ipairs(gather(st)[st.T[category]] or {}) do
		if not taken[mod] and not mod.clientMod and (not part or mod.section == st.T[part]) then
			if not plain and mod.section and mod.section ~= section then
				section = mod.section
				list[_len(list) + 1] = { kind = "section", text = section }
			end
			taken[mod] = true
			lines(mod, list)
		end
	end
end

local KNOWN = { "General", "Interface", "Action Bar", "Unit Frames", "Minimap & World Map", "Chat & Social", "Player Auras", "Target Auras",
	"Tooltip", "Loot & Items", "Merchant", "Macro" }

-- modules of other addons, each category under its name
function S.Others(list)
	local st = there()
	if not st then return end
	local known, names, by = {}, {}, gather(st)
	for _, name in ipairs(KNOWN) do known[st.T[name]] = true end
	for name in pairs(by) do
		if not known[name] then names[_len(names) + 1] = name end
	end
	table.sort(names)
	for _, name in ipairs(names) do
		list[_len(list) + 1] = { kind = "section", text = name }
		for _, mod in ipairs(by[name]) do lines(mod, list) end
	end
end

-- ------------------------------------------------------------------- Its own window
-- Its modules, and other addons, ask for the window by name
function S.Adopt()
	if _G["ForeverUI_OtherTweaks"] or not _G["ShaguTweaks"] then return end
	local O = ForeverUI.Options
	_G["AdvancedSettingsGUI"] = {
		Show = function() O.Open() end,
		Hide = O.Close,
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
