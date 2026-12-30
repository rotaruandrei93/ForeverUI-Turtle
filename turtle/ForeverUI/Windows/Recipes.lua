ForeverUI_File(function() setfenv(1, ForeverUI_Env)
-- Track Recipe: the reagents of a chosen recipe, with what the bags hold of them, under the quests in
-- the tracker. The check is on the recipe's card. After camelot's "Track Recipe".

local ForeverUI = ForeverUI or {}
_G.ForeverUI = ForeverUI

local X, K, D, T, M = ForeverUI.Extras, ForeverUI.Kit, ForeverUI.PanelTexts, ForeverUI.ObjectiveTracker, ForeverUI.Professions
local C = {}
ForeverUI.Recipes = C
if not T or not M then return end

-- of this character: { { name, trade, { { item, name, needed }... } }... }
local function kept()
	local config = _G["ShaguTweaks_config"]
	if type(config) ~= "table" then return {} end
	config.TrackedRecipes = config.TrackedRecipes or {}
	return config.TrackedRecipes
end
local function at(name)
	for i, r in ipairs(kept()) do
		if r[1] == name then return i end
	end
end
C.At = at

local function held()
	local counts = {}
	for bag = 0, 4 do
		for slot = 1, GetContainerNumSlots(bag) or 0 do
			local id = X.ItemID(GetContainerItemLink(bag, slot))
			if id then
				local _, count = GetContainerItemInfo(bag, slot)
				counts[id] = (counts[id] or 0) + math.max(1, count or 1)
			end
		end
	end
	return counts
end

function T.Recipes()
	local list = {}
	if _len(kept()) == 0 then return list end
	local counts = held()
	for i, r in ipairs(kept()) do
		local lines = {}
		for j, reagent in ipairs(r[3]) do
			local have = reagent[1] and counts[reagent[1]] or 0
			lines[j] = { string.format("%d/%d %s", have, reagent[3], reagent[2]), have >= reagent[3] }
		end
		list[i] = { name = r[1], title = r[1], lines = lines }
	end
	return list
end

function C.Toggle(name)
	local list, i = kept(), at(name)
	if i then
		table.remove(list, i)
	else
		local id = M.selected
		if not id then return end
		local reagents = {}
		for j = 1, GetTradeSkillNumReagents(id) or 0 do
			local reagent, _, needed = GetTradeSkillReagentInfo(id, j)
			-- the server may not have told its name yet
			if reagent then reagents[_len(reagents) + 1] = { X.ItemID(GetTradeSkillReagentItemLink(id, j)), reagent, needed or 1 } end
		end
		if _len(reagents) == 0 then return end
		list[_len(list) + 1] = { name, (GetTradeSkillLine()), reagents }
	end
	T.Update()
	C.Paint()
end

-- right click or Shift: off the list; else the profession
function T.RecipeClick(name, button)
	local i = at(name)
	if not i then return end
	if button == "RightButton" or IsShiftKeyDown() then return C.Toggle(name) end
	CastSpellByName(kept()[i][2])
end

local check
function C.Paint()
	local skin = M.skin
	if not skin or not skin.card then return end
	if not check then
		local card = skin.card
		check = CreateFrame("CheckButton", "ForeverUITrackRecipe", card.content, "UICheckButtonTemplate")
		check:SetWidth(22)
		check:SetHeight(22)
		if ForeverUI.Skins then ForeverUI.Skins.Check(check) end
		check.text = K.Text(check, 11, { 1, 0.82, 0 }, "LEFT")
		check.text:SetPoint("LEFT", check, "RIGHT", 3, 0)
		check.text:SetText(D["Track Recipe"])
		-- at the right end of the line "Reagents:", clear of long names above
		check:SetPoint("LEFT", skin.reagents, "TOPLEFT", 215 - check.text:GetStringWidth(), -9)
		check:SetHitRectInsets(0, -check.text:GetStringWidth() - 4, 0, 0)
		_M.SetScript(check, "OnClick", function()
			PlaySound("igMainMenuOptionCheckBoxOn")
			C.Toggle((GetTradeSkillInfo(M.selected)))
		end)
		C.check = check
	end
	local name = M.selected and GetTradeSkillInfo(M.selected)
	X.Shown(check, name and (GetTradeSkillNumReagents(M.selected) or 0) > 0)
	check:SetChecked(name and at(name) and 1 or nil)
end
hooksecurefunc(M, "UpdateCard", C.Paint)

-- bags change many times at once
local waiter = CreateFrame("Frame")
waiter:Hide()
_M.SetScript(waiter, "OnUpdate", function(self)
	self:Hide()
	T.Update()
end)
local watcher = CreateFrame("Frame")
_M.RegisterEvent(watcher, "BAG_UPDATE")
_M.SetScript(watcher, "OnEvent", function() if _len(kept()) > 0 then waiter:Show() end end)
end)
