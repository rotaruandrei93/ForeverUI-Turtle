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
		{ { "none", "WoW Forever" }, { "wildwood", D["Wildwood"] }, { "crypt", D["Crypt"] },
			{ "frost", D["Frost"] }, { "molten", D["Molten"] }, { "moonlight", D["Moonlight"] }, { "titan", D["Titan"] }, { "fel", D["Fel"] }, { "tide", D["Tide"] },
			{ "horde", D["Horde"] }, { "alliance", D["Alliance"] }, { "holy", D["Holy"] } } },
})

-- where it is to be seen: a part without it has the look of WoW Forever
local parts = {}
for _, p in ipairs({ { "Bars", "Action Bars" }, { "Ends", "Eagles and Vultures" }, { "Micro", "Micro Menu" }, { "Minimap", "Minimap" }, { "Units", "Unit Frames" },
	{ "Raid", "Raid Frames" }, { "Auras", "Buffs and Debuffs" }, { "Swing", "Swing Timer" }, { "Cast", "Cast Bars" }, { "Plates", "Nameplates" }, { "Chat", "Chat" },
	{ "Bubbles", "Speech Bubbles" }, { "Tracker", "Quest Tracker" }, { "Map", "World Map" }, { "Loot", "Loot" }, { "Tips", "Tooltips and Menus" },
	{ "Windows", "Windows and Bags" }, { "Buttons", "Buttons, Checkboxes and Sliders" } }) do
	parts[_len(parts) + 1] = { "check", "theme" .. p[1], D[p[2]], nil, true,
		usable = function() return R.Get("theme") ~= "none" end }
end
R.Add("general", D["Where the Theme Is Shown"], function(key)
	if key then ForeverUI.Skin.Theme() end
end, parts)

-- the small buttons are all there now
ForeverUI.ThemeWindows.Apply()
end)
