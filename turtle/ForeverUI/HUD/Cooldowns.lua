ForeverUI_File(function() setfenv(1, ForeverUI_Env)
-- Time left on the cooldowns (1.12 only draws the sweep): action, stance and pet bars, bags,
-- character. /fui cooldowns turns them off and on. Not under an addon that has its own.

local ForeverUI = ForeverUI or {}
_G.ForeverUI = ForeverUI

local L = ForeverUI.L
local C = {}
ForeverUI.Cooldowns = C

local SHORTEST = 2.5          -- not for the global cooldown
local STEP = 0.1
local OTHERS = { "OmniCC", "pfUI", "CooldownCount", "CooldownTimers" }

local function enabled()
	return not (ForeverUIDB and ForeverUIDB.hideCooldowns)
end

local other
local function otherAddon()
	if other == nil then
		other = false
		for _, name in ipairs(OTHERS) do
			if IsAddOnLoaded(name) then other = true end
		end
	end
	-- a setting of ShaguTweaks: may change
	return other or ForeverUI.Integrations.OtherCooldowns()
end

-- text, r, g, b
local function describe(left)
	if left >= 3600 then
		return math.ceil(left / 3600) .. "h", 0.7, 0.7, 0.7
	elseif left >= 100 then
		return math.ceil(left / 60) .. "m", 1, 1, 1
	elseif left > 5 then
		return tostring(math.ceil(left)), 1, 0.82, 0
	end
	return tostring(math.max(1, math.ceil(left))), 1, 0.2, 0.1
end

-- Left of a cooldown, nil once over. A start in the future is one from before the client's
-- clock went round (a computer on for weeks).
local function remaining(start, duration)
	local now = GetTime()
	if start > now + 60 then start = start - 4294967.296 end
	local left = start + duration - now
	return left > 0 and left or nil
end

local function update(timer)
	local left = enabled() and timer.cooldown:IsShown() and remaining(timer.start, timer.duration)
	if not left then
		timer:Hide()
		return
	end
	local text, r, g, b = describe(left)
	if text ~= timer.shown then
		timer.shown = text
		timer.text:SetText(text)
		timer.text:SetTextColor(r, g, b)
	end
end

local function build(cooldown, button)
	local timer = CreateFrame("Frame", nil, button)
	timer:SetAllPoints(button)
	timer.cooldown = cooldown
	timer.text = _M.CreateFontString(timer, nil, "OVERLAY")
	timer.text:SetPoint("CENTER", timer, "CENTER", 0, 0)
	timer.elapsed = 0
	-- ClassicAPI's cooldown frames draw numbers of their own
	if cooldown.SetHideCountdownNumbers then
		cooldown:SetHideCountdownNumbers(true)
	end
	_M.SetScript(timer, "OnUpdate", function(self, elapsed)
		self.elapsed = self.elapsed + elapsed
		if self.elapsed >= STEP then
			self.elapsed = 0
			update(self)
		end
	end)
	cooldown.foreverTimer = timer
	return timer
end

-- The sweep lies over its button's icon and the number over the sweep. A button that is given another
-- level (the ones of a stance, over the main bar) may leave them where they were: behind the icon.
function C.Over(cooldown)
	local button = cooldown:GetParent()
	if not button or not button.GetFrameLevel then return end
	local strata, level = button:GetFrameStrata(), button:GetFrameLevel() + 1
	if cooldown:GetFrameStrata() ~= strata then cooldown:SetFrameStrata(strata) end
	if cooldown:GetFrameLevel() < level then cooldown:SetFrameLevel(level) end
	level = cooldown:GetFrameLevel() + 1
	for _, key in ipairs({ "cooldowntext", "stCountdownNativeFrame", "foreverTimer" }) do
		local text = cooldown[key]
		if text then
			if text:GetFrameStrata() ~= strata then text:SetFrameStrata(strata) end
			if text:GetFrameLevel() < level then text:SetFrameLevel(level) end
		end
	end
end

hooksecurefunc("CooldownFrame_SetTimer", function(cooldown, start, duration, enable)
	if not cooldown then return end
	C.Over(cooldown)
	local timer = cooldown.foreverTimer
	start, duration = start or 0, duration or 0
	if not (start > 0 and duration >= SHORTEST and (enable or 0) > 0) or not enabled() or otherAddon() then
		if timer then timer:Hide() end
		return
	end
	local button = cooldown:GetParent()
	local size = button and _M.GetHeight(button) or 0
	if size < 20 then return end
	timer = timer or build(cooldown, button)
	timer.start, timer.duration, timer.shown = start, duration, nil
	timer:SetFrameLevel(cooldown:GetFrameLevel() + 2)
	timer.text:SetFont(STANDARD_TEXT_FONT, math.floor(math.min(size, 45) * 0.42 + 0.5), "OUTLINE")
	timer:Show()
	update(timer)
end)

function C.Toggle()
	ForeverUIDB = ForeverUIDB or {}
	ForeverUIDB.hideCooldowns = enabled() and true or nil
	ForeverUI.Layout.Say(enabled() and L.COOLDOWNS_ON or L.COOLDOWNS_OFF)
end

-- (the buttons were laid out before this file was there)
ForeverUI.Eagles.Level()
end)
