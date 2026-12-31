ForeverUI_File(function() setfenv(1, ForeverUI_Env)
-- SP_SwingTimer (EinBaum, MarcelineVQ) for the swing bars of this addon: its commands (/st), and the
-- values that macros read, such as st_timer. The bars stay those of ShaguTweaks.

local ForeverUI = ForeverUI or {}
_G.ForeverUI = ForeverUI

local R, X, D = ForeverUI.More, ForeverUI.Extras, ForeverUI.PanelTexts
local Get = R.Get
local st = _G["ShaguTweaks"]
if not st or not st.SwingLook then return end

local function apply()
	local look = st.SwingLook
	look.width, look.height, look.alpha = Get("swingWidth"), Get("swingHeight"), Get("swingAlpha") / 100
	look.noOffhand, look.noTimes, look.noNames = not Get("swingOffhand"), not Get("swingTimes"), not Get("swingNames")
	if st.ApplySwingLook then st.ApplySwingLook() end
end
R.Add("castbars/swing", D["Swing Timer"], apply, {
	{ "slider", "swingWidth", D["Width"], nil, 230, 100, 400, 5 },
	{ "slider", "swingHeight", D["Height"], nil, 15, 8, 32, 1 },
	{ "slider", "swingAlpha", D["Opacity"], nil, 100, 20, 100, 5, "%" },
	{ "check", "swingOffhand", D["Show the Off Hand"], nil, true },
	{ "check", "swingTimes", D["Show the Seconds"], nil, true },
	{ "check", "swingNames", D["Show the Names"], nil, true },
})
X.Late(apply)

-- the addon itself does all that follows when it is there
if IsAddOnLoaded("SP_SwingTimer") then return end

-- ------------------------------------------------------------------- What macros read
-- Seconds until the next swing, and how long one takes. Real globals, counted down as there.

local NAMES = { MainHand = "st_timer", OffHand = "st_timerOff", Ranged = "st_timerRange" }
for _, name in pairs(NAMES) do
	_G[name], _G[name .. "Max"] = 0, 1
end
local types = _G["Enum"] and _G["Enum"].PlayerSwingType
local ends = {}
local clock = CreateFrame("Frame")
clock:Hide()
_M.SetScript(clock, "OnUpdate", function(self)
	local now, any = GetTime(), nil
	for name, at in pairs(ends) do
		local left = at - now
		if left <= 0 then
			left = 0
			ends[name] = nil
		else
			any = true
		end
		_G[name] = left
	end
	if not any then self:Hide() end
end)
local events = _G["C_EventUtils"]
if types and (not events or events.IsEventValid("PLAYER_SWING")) then
	_M.RegisterEvent(clock, "PLAYER_SWING")
	_M.RegisterEvent(clock, "PLAYER_DEAD")
	_M.SetScript(clock, "OnEvent", function(self)
		if _G["event"] == "PLAYER_DEAD" then
			for name in pairs(ends) do
				ends[name] = nil
				_G[name] = 0
			end
			return
		end
		local left, kind = tonumber(_G["arg1"]), _G["arg2"]
		for key, name in pairs(NAMES) do
			if types[key] == kind and left then
				local main, off = UnitAttackSpeed("player")
				local whole = key == "MainHand" and main or key == "OffHand" and off or key == "Ranged" and UnitRangedDamage("player") or 0
				_G[name], _G[name .. "Max"] = left, math.max(whole or 0, left, 0.1)
				ends[name] = GetTime() + left
				self:Show()
			end
		end
	end)
end
_G["SP_ST_InRange"] = function()
	local swing = _G["C_SwingTimer"]
	if not types or not swing or not swing.IsTargetWithinSwingRange then return true end
	return swing.IsTargetWithinSwingRange(types.MainHand) ~= false
end

-- ------------------------------------------------------------------- /st

local function say(text) DEFAULT_CHAT_FRAME:AddMessage("|cffffd100ForeverUI:|r " .. text) end
local NUMBERS = { w = { "swingWidth", 100, 400, 1 }, h = { "swingHeight", 8, 32, 1 }, a = { "swingAlpha", 20, 100, 100 } }
local CHECKS = { offhand = "swingOffhand", timers = "swingTimes", names = "swingNames" }
local function module(name) return st.T[name] end
local function on(name)
	local c = _G["ShaguTweaks_config"]
	return c and c[module(name)] == 1
end
_G["SLASH_FOREVERUISWING1"], _G["SLASH_FOREVERUISWING2"] = "/st", "/swingtimer"
_G["SlashCmdList"]["FOREVERUISWING"] = function(text)
	local _, _, word, value = string.find(string.lower(text or ""), "^%s*(%S*)%s*(%S*)")
	if word == "move" then
		if not on("Swing Timer") then say(D["Turn on the Swing Timer in the settings first."]) return end
		ForeverUI.Mover.Hold(value ~= "off")
	elseif word == "reset" then
		for _, n in pairs(NUMBERS) do R.Set(n[1], nil) end
		for _, key in pairs(CHECKS) do R.Set(key, nil) end
		for _, id in ipairs({ "swingmainhand", "swingoffhand", "swingranged" }) do
			local element = ForeverUI_Movables.byID[id]
			if element and element.moved() then element.reset() end
		end
		apply()
		say("/st reset")
	elseif CHECKS[word] then
		local key = CHECKS[word]
		local v = not Get(key)
		if value == "1" or value == "on" then v = true elseif value == "0" or value == "off" then v = false end
		R.Set(key, v)
		apply()
		say("/st " .. word .. ": " .. (v and D["on"] or D["off"]))
	elseif word == "range" and _G["ShaguTweaks_config"] then
		local v = not on("Wand Timer")
		_G["ShaguTweaks_config"][module("Wand Timer")] = v and 1 or 0
		say(D["Wand Timer"] .. ": " .. (v and D["on"] or D["off"]) .. ". " .. D["Takes effect after /reload."])
	elseif NUMBERS[word] then
		local n, v = NUMBERS[word], tonumber(value)
		if v then
			R.Set(n[1], math.max(n[2], math.min(n[3], math.floor(v * n[4] + 0.5))))
			apply()
		end
		say("/st " .. word .. " " .. Get(n[1]) / n[4])
	else
		say("/st move, reset, w, h, a, timers, names, offhand, range")
		if word == "" and ForeverUI.Options then ForeverUI.Options.Open("castbars/swing") end
	end
end
end)
