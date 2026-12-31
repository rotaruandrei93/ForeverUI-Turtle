ForeverUI_File(function() setfenv(1, ForeverUI_Env)
-- The choice of a theme: other art on the bars, statues, minimap, cast bars and unit frames (Skin.lua), windows and
-- bags (ThemeWindows.lua),
-- drawn by tools/theme_art.py.

local ForeverUI = ForeverUI or {}
_G.ForeverUI = ForeverUI

local R, D = ForeverUI.More, ForeverUI.PanelTexts

R.Add("general", D["Theme"], function(key)
	if key then ForeverUI.Skin.Theme() end
end, {
	{ "choice", "theme", D["Theme"], D["The art of the bars, statues, minimap, unit frames, raid frames, buffs, swing timer, cast bars, nameplates, chat, speech bubbles, windows, bags, buttons, sliders and tooltips."], "none",
		{ { "none", "WoW Forever" }, { "wildwood", D["Wildwood"] }, { "crypt", D["Crypt"] } } },
})

-- the small buttons are all there now
ForeverUI.ThemeWindows.Apply()
end)
