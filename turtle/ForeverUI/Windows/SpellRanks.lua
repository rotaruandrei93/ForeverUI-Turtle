ForeverUI_File(function() setfenv(1, ForeverUI_Env)
-- Lower ranks of a spell: a right click on it in the spellbook opens them beside its button, to
-- cast one or to drag it to an action bar. After DragonUI's spellbook/book_ranks.lua.

local ForeverUI = ForeverUI or {}
_G.ForeverUI = ForeverUI

local R, X, K, D = ForeverUI.More, ForeverUI.Extras, ForeverUI.Kit, ForeverUI.PanelTexts
local S = ForeverUI.SpellBook

R.Add("panels/spellbook", D["Spellbook"], nil, {
	{ "check", "lowerRanks", D["Lower Ranks on Right Click"], D["Right click a spell in the spellbook to see its lower ranks: cast one, or drag it to an action bar."], true },
})

-- the client lists the ranks of a spell one after the other, the highest last
local function ranks(spell)
	local list, slot = {}, spell.slot
	while slot > 1 and GetSpellName(slot - 1, spell.book) == spell.name do slot = slot - 1 end
	while true do
		local name, rank = GetSpellName(slot, spell.book)
		if name ~= spell.name then break end
		list[_len(list) + 1] = { slot = slot, book = spell.book, name = name, rank = rank or "", passive = false, icon = GetSpellTexture(slot, spell.book) }
		slot = slot + 1
	end
	return list
end

local function digits(b, text)
	if not b.foreverRank then
		if not text then return end
		b.foreverRank = K.Text(b, 11, { 1, 1, 1 }, "RIGHT", "OVERLAY")
		b.foreverRank:SetFont(K.FONT, 11, "OUTLINE")
		b.foreverRank:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -2, 2)
	end
	b.foreverRank:SetText(text or "")
end

local LIST = "ranks"
local opened = S.flyoutOpenedBy
function S.flyoutOpenedBy(k, fk)
	opened(k, fk)
	for i, b in ipairs(S.flyout.buttons) do
		digits(b, fk == LIST and b.spell and (string.gsub(b.spell.rank, "%D", "")) or nil)
	end
end

local use = S.useSpell
function S.useSpell(spell, mouse)
	if mouse == "RightButton" and R.Get("lowerRanks") and not spell.pet and not spell.passive and not IsShiftKeyDown() then
		local list = ranks(spell)
		if _len(list) > 1 then
			for k, c in pairs(S.cells or {}) do
				if c.spell == spell and c:IsVisible() then
					S.smallButtons(_len(list))
					S.flyoutData = S.flyoutData or {}
					S.flyoutData[LIST] = list
					PlaySound("igMainMenuOptionCheckBoxOn")
					GameTooltip:Hide()
					S.toggleFlyout(c.button, k, LIST)
					return
				end
			end
		end
	end
	return use(spell, mouse)
end
end)
