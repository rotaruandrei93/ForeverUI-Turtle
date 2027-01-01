ForeverUI_File(function() setfenv(1, ForeverUI_Env)
-- Profiles: every setting of the interface under a name, for all characters. One is taken over with a
-- reload; the settings in use stay those of the character. After DragonUI's profiles.

local ForeverUI = ForeverUI or {}
_G.ForeverUI = ForeverUI

local P = {}
ForeverUI.Profiles = P

local X, D = ForeverUI.Extras, ForeverUI.PanelTexts
local db = X.DB
-- what is no setting of one profile; plateBase and plateSet: the client's own state
P.KEEP = { layouts = true, owners = true, characters = true, items = true, gold = true, profiles = true, cvars = true, mapWindowChosen = true,
	plateBase = true, plateSet = true, clicks = true }

local function config()
	_G["ShaguTweaks_config"] = _G["ShaguTweaks_config"] or {}
	return _G["ShaguTweaks_config"]
end
local function copy(v)
	if type(v) ~= "table" then return v end
	local t = {}
	for k, x in pairs(v) do t[k] = copy(x) end
	return t
end
local function kept()
	db().profiles = db().profiles or {}
	return db().profiles
end

function P.Take()
	local all = { ours = {}, tweaks = copy(config()) }
	for key, v in pairs(db()) do
		if not P.KEEP[key] then all.ours[key] = copy(v) end
	end
	return all
end
-- Takes effect with the reload that follows
function P.Put(all)
	local function fill(t, from, keep)
		local old = {}
		for key in pairs(t) do if not (keep and keep[key]) then old[_len(old) + 1] = key end end
		for _, key in ipairs(old) do t[key] = nil end
		for key, v in pairs(from) do if not (keep and keep[key]) then t[key] = copy(v) end end
	end
	fill(db(), all.ours or {}, P.KEEP)
	fill(config(), all.tweaks or {})
end

function P.Names()
	local names = {}
	for name in pairs(kept()) do names[_len(names) + 1] = name end
	table.sort(names)
	return names
end
function P.Chosen()
	if P.chosen and kept()[P.chosen] then return P.chosen end
	return P.Names()[1]
end
function P.Save(name)
	name = string.gsub(string.gsub(name or "", "^%s+", ""), "%s+$", "")
	if name == "" then return end
	kept()[name] = P.Take()
	P.chosen = name
	return name
end
function P.Load(name)
	if not name or not kept()[name] then return end
	P.Put(kept()[name])
	ReloadUI()
end
function P.Delete(name)
	if name then kept()[name] = nil end
	P.chosen = nil
end

local function refresh() if ForeverUI.Options.window then ForeverUI.Options.Refresh() end end
StaticPopupDialogs["FOREVERUI_PROFILE_SAVE"] = {
	text = D["Name of the profile:"], button1 = ACCEPT, button2 = CANCEL, hasEditBox = 1, maxLetters = 30, timeout = 0, whileDead = 1, hideOnEscape = 1,
	OnShow = function()
		local box = _G[_G["this"]:GetName() .. "EditBox"]
		box:SetText(P.Chosen() or UnitName("player") or "")
		box:SetFocus()
	end,
	OnAccept = function()
		P.Save(_G[_G["this"]:GetParent():GetName() .. "EditBox"]:GetText())
		refresh()
	end,
	EditBoxOnEnterPressed = function()
		P.Save(_G["this"]:GetText())
		_G["this"]:GetParent():Hide()
		refresh()
	end,
	EditBoxOnEscapePressed = function() _G["this"]:GetParent():Hide() end,
}
StaticPopupDialogs["FOREVERUI_PROFILE_LOAD"] = {
	text = D["Use the profile %s? Settings that are in no profile are lost. The interface reloads."],
	button1 = YES, button2 = NO, timeout = 0, whileDead = 1, hideOnEscape = 1, OnAccept = function() P.Load(P.Chosen()) end,
}
StaticPopupDialogs["FOREVERUI_PROFILE_DELETE"] = {
	text = D["Are you sure you want to delete the profile '%s'? This cannot be undone."],
	button1 = YES, button2 = NO, timeout = 0, whileDead = 1, hideOnEscape = 1,
	OnAccept = function()
		P.Delete(P.Chosen())
		refresh()
	end,
}
end)
