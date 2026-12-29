<<<<
local N = {
	top = 48, down = 34, side = 28,
	button = { 200, 36 },
	section = 20,
}
====
-- smaller than the original (200 x 36 buttons, 48 / 34 / 28 margins): 1.12's menu is small, and
-- other addons add their buttons to it
local N = {
	top = 32, down = 22, side = 22,
	button = { 150, 25 },
	section = 10,
}
>>>>
<<<<
local function entries()
	return {
		{ GameMenuButtonOptions },
====
local function ownEntries()
	return {
		{ _G["GameMenuButtonShop"] },
		{ GameMenuButtonOptions },
>>>>
<<<<
		{ GameMenuButtonContinue, section = true },
	}
end

local FONTS = { GameFontHighlightLarge, GameFontHighlightLarge, GameFontDisableLarge }
====
		{ GameMenuButtonContinue, section = true },
	}
end

-- The buttons other addons put in the menu (ClassicAPI's AddOn Options, ShaguTweaks' Advanced
-- Options) would lie over ours where the client's own used to be: they join the column, above
-- our own.
local function entries()
	local list, known = {}, {}
	local own = ownEntries()
	for i = 1, 15 do
		if own[i] and own[i][1] then known[own[i][1]] = true end
	end
	for i = 1, 15 do
		local e = own[i]
		if e then
			if e[1] and e[1] == _G["ForeverUIGameMenuButtonSettings"] then
				for _, b in ipairs({ GameMenuFrame:GetChildren() }) do
					if b:GetObjectType() == "Button" and not known[b] and b:GetText()
						and b:GetText() ~= "" and b:GetWidth() > 60 then
						list[#list + 1] = { b }
					end
				end
			end
			list[#list + 1] = e
		end
	end
	return list
end

local FONTS = { GameFontHighlight, GameFontHighlight, GameFontDisable }
>>>>
<<<<
		{ _G["ForeverUIGameMenuButtonCustomize"] },
====
		{ _G["ForeverUIGameMenuButtonSettings"] or false },
		{ _G["ForeverUIGameMenuButtonCustomize"] },
>>>>
