<<<<
	local k = math.min(1, UIParent:GetWidth() / (f.frame:GetWidth() + f.extraW),
====
	local k = math.min(P.size or 1, UIParent:GetWidth() / (f.frame:GetWidth() + f.extraW),
>>>>
<<<<
-- ---------- Client panels kept on screen
====
-- after another size was chosen
function P.refit()
	for _, f in pairs(fits) do fit(f) end
end

-- ---------- Client panels kept on screen
>>>>
<<<<
local fits = {}
====
-- The spellbook hangs in the middle of the screen by itself, but the client counts it among the
-- windows at the left and pushed the character sheet away for it, to where the book covered it. As
-- the one that gives way to all others, it leaves them their place.
if UIPanelWindows and UIPanelWindows["SpellBookFrame"] then UIPanelWindows["SpellBookFrame"].pushable = 8 end

-- How far a window of the middle has to go to the right for the client's windows at its left, as far
-- as the screen allows. Those that were dragged somewhere do not count.
local DRAGGED = { CharacterFrame = "sheet", InspectFrame = "inspection", TradeSkillFrame = "professions",
	ForeverUIProfessionsBook = "professions", FriendsFrame = "social" }
local SIDE_TABS = 44
local function besideOthers(f)
	if f.key ~= "spellbook" or not GetUIPanel then return f.x end
	local free = 0
	for _, area in ipairs({ "left", "doublewide", "center", "right" }) do
		local other = GetUIPanel(area)
		local name = other and other ~= f.panel and other ~= f.frame and other:GetName()
		if name and other:GetRight() and not positions()[DRAGGED[name] or name] then
			free = math.max(free, (other:GetRight() + SIDE_TABS) * relativeScale(other))
		end
	end
	if free == 0 then return f.x end
	local screen, half = UIParent:GetWidth(), f.frame:GetWidth() * relativeScale(f.frame) / 2
	return math.max(f.x, math.min(free + half, screen - half) - screen / 2)
end

local fits = {}
>>>>
<<<<
	anchorTop(f.frame, f.x, math.min(y, CLAMP_TOP))
====
	anchorTop(f.frame, besideOthers(f), math.min(y, CLAMP_TOP))
>>>>
<<<<
-- The delegate that places the panels is local to UIParent.lua; every placement goes through
====
for _, name in ipairs({ "ShowUIPanel", "HideUIPanel", "UpdateUIPanelPositions" }) do
	if type(_G[name]) == "function" then
		hooksecurefunc(name, function() if fits.spellbook then fit(fits.spellbook) end end)
	end
end
-- The delegate that places the panels is local to UIParent.lua; every placement goes through
>>>>
