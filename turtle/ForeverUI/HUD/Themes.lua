ForeverUI_File(function() setfenv(1, ForeverUI_Env)
-- The choice of a theme: other art on the bars, statues, minimap, cast bars and classic unit frames
-- (Skin.lua). The art is not ours: it comes in an addon of its own, made by tools/theme.py.

local ForeverUI = ForeverUI or {}
_G.ForeverUI = ForeverUI

local R, D = ForeverUI.More, ForeverUI.PanelTexts
local themes = _G["ForeverUI_Themes"]
if type(themes) ~= "table" then return end

local names, list = {}, { { "none", "WoW Forever" } }
for key in pairs(themes) do names[_len(names) + 1] = key end
table.sort(names)
for _, key in ipairs(names) do list[_len(list) + 1] = { key, themes[key].name } end

R.Add("general", D["Theme"], function(key)
	if key then ForeverUI.Skin.Theme() end
end, {
	{ "choice", "theme", D["Theme"], D["The art of the action bars, statues, minimap and cast bars, and of the classic unit frames."], "none", list },
})
end)
