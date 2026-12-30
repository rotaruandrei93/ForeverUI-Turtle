ForeverUI_File(function() setfenv(1, ForeverUI_Env)
-- When a bar is to be seen: always, only under the mouse, in a fight, or with a target too. A bar
-- that fades keeps its place and its keys. After DragonUI's visibility rules.

local ForeverUI = ForeverUI or {}
_G.ForeverUI = ForeverUI

local F = {}
ForeverUI.Fading = F

local X, Motion = ForeverUI.Extras, ForeverUI.Motion
local db = X.DB

F.rules = { "always", "hover", "combat", "target" }
-- frame -> name of its text
F.bars = {
	{ "MainMenuBar", "mainBar" }, { "MultiBarBottomLeft", "bottomLeft" }, { "MultiBarBottomRight", "bottomRight" },
	{ "MultiBarRight", "right" }, { "MultiBarLeft", "right2" }, { "PetActionBarFrame", "pet" }, { "ShapeshiftBarFrame", "stance" },
	{ "ShaguTweaksExtraActionBar6", "bar6" }, { "ShaguTweaksExtraActionBar7", "bar7" },
}

function F.Get(name) return db().fade and db().fade[name] or "always" end

local function alpha(frame, v) frame:SetAlpha(v) end

-- how clear a hidden and a shown bar are, how long the change takes
F.standard = { hidden = 0, shown = 1, into = 0.1, out = 0.35 }
function F.Value(name) return db().fading and db().fading[name] or F.standard[name] end
function F.SetValue(name, v)
	db().fading = db().fading or {}
	db().fading[name] = v ~= F.standard[name] and v or nil
	for _, bar in ipairs(F.bars) do
		if _G[bar[1]] then _G[bar[1]].foreverOn = nil end
	end
	F.Update()
end

-- the module "Mouseover Right" hides its bar by itself
local function taken(frame)
	local hover = frame.ShaguTweaksMouseoverController
	return hover and hover.enabled
end

local function wanted(frame, rule)
	if rule == "always" or MouseIsOver(frame) then return true end
	-- something in the hand to put on a bar, elements being moved, keys being given
	if (CursorHasItem and CursorHasItem()) or (CursorHasSpell and CursorHasSpell()) then return true end
	if ForeverUI.Mover.active or ForeverUI.KeyBind.active then return true end
	if rule == "hover" then return false end
	if UnitAffectingCombat("player") then return true end
	return rule == "target" and UnitExists("target") and true or false
end

local clock
function F.Update(now)
	for _, bar in ipairs(F.bars) do
		local frame = _G[bar[1]]
		local rule = F.Get(bar[1])
		if frame and not taken(frame) and (rule ~= "always" or frame.foreverFaded) then
			local on = wanted(frame, rule)
			if on ~= frame.foreverOn then
				frame.foreverOn = on
				-- (a bar that is always there is whole)
				Motion.Go(frame, "fade", rule == "always" and 1 or F.Value(on and "shown" or "hidden"), now and 0 or F.Value(on and "into" or "out"), alpha)
			end
			frame.foreverFaded = rule ~= "always" or nil
		end
	end
end
function F.Set(name, rule)
	db().fade = db().fade or {}
	db().fade[name] = rule ~= "always" and rule or nil
	F.Apply()
end
function F.Apply()
	F.Update()
	X.Shown(clock, next(db().fade or {}))
end
clock = X.Every(0.1, function() F.Update() end)
clock:Hide()

X.Late(function()
	for _, bar in ipairs(F.bars) do
		local frame = _G[bar[1]]
		if frame then Motion.Go(frame, "fade", 1, 0, function() end) end
	end
	if next(db().fade or {}) then F.Apply() end
end)
end)
