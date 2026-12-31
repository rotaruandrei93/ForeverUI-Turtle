ForeverUI_File(function() setfenv(1, ForeverUI_Env)
-- The choice of a theme: other art on the bars, statues, minimap, cast bars and unit frames (Skin.lua),
-- drawn by tools/theme_art.py.

local ForeverUI = ForeverUI or {}
_G.ForeverUI = ForeverUI

local R, D = ForeverUI.More, ForeverUI.PanelTexts

R.Add("general", D["Theme"], function(key)
	if key then ForeverUI.Skin.Theme() end
end, {
	{ "choice", "theme", D["Theme"], D["The art of the action bars, statues, minimap and cast bars, and of the unit frames."], "none",
		{ { "none", "WoW Forever" }, { "wildwood", D["Wildwood"] }, { "crypt", D["Crypt"] } } },
})
end)
