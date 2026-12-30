ForeverUI_File(function() setfenv(1, ForeverUI_Env)
-- 05_character_sheet: atlas table for the 3.3.5 client
-- generated from manifeste_interface.json (client wow_classic_beta 1.60.1.69893)
-- usage: UIAtlas.Apply(texture, "atlas-name")

UIAtlas = UIAtlas or { sheets = {}, data = {} }

local S = {
	[1] = "Interface\\AddOns\\ForeverUI\\art\\characterselection\\timerunningglues", -- 2048 x 2048
	[2] = "Interface\\AddOns\\ForeverUI\\art\\common\\commonbuttontertiaryc60", -- 256 x 256
	[3] = "Interface\\AddOns\\ForeverUI\\art\\common\\commonframedividerc60", -- 16 x 64
	[4] = "Interface\\AddOns\\ForeverUI\\art\\common\\commoninsideframec60", -- 128 x 128
	[10] = "Interface\\AddOns\\ForeverUI\\art\\paperdollinfoframe\\paperdollinfopart1c60", -- 1024 x 1024
	[11] = "Interface\\AddOns\\ForeverUI\\art\\paperdollinfoframe\\paperdollinfopart2c60", -- 1024 x 1024
}

local D = {
	["character-emptysocket"] = {1, 0.413574, 0.423828, 0.234863, 0.245117, 21, 21},
	["common-button-tertiary-normal"] = {2, 0.191406, 0.371094, 0.429688, 0.562500, 46, 34},
	["common-button-tertiary-pressed"] = {2, 0.191406, 0.371094, 0.570312, 0.703125, 46, 34},
	["common-button-tertiary-square-depressed-hover"] = {2, 0.832031, 0.964844, 0.003906, 0.136719, 34, 34},
	["common-button-tertiary-square-depressed-normal"] = {2, 0.191406, 0.324219, 0.851562, 0.984375, 34, 34},
	["common-button-tertiary-square-disabled"] = {2, 0.378906, 0.511719, 0.429688, 0.562500, 34, 34},
	["common-button-tertiary-square-hover"] = {2, 0.378906, 0.511719, 0.570312, 0.703125, 34, 34},
	["common-button-tertiary-square-normal"] = {2, 0.378906, 0.511719, 0.710938, 0.843750, 34, 34},
	["common-button-tertiary-square-pressed"] = {2, 0.378906, 0.511719, 0.851562, 0.984375, 34, 34},
	["common-button-tertiary-square-selected"] = {2, 0.519531, 0.652344, 0.429688, 0.562500, 34, 34},
	["common-framedivider"] = {3, 0.062500, 0.750000, 0.015625, 0.796875, 11, 50},
	["common-insideframe"] = {4, 0.007812, 0.843750, 0.007812, 0.843750, 107, 107},
	["ui-character-info-button-pullside"] = {10, 0.090820, 0.110352, 0.000977, 0.042969, 20, 43},
	["ui-character-info-button-pullside-open"] = {10, 0.133789, 0.153320, 0.000977, 0.042969, 20, 43},
	["ui-character-info-button-pullside-pressed"] = {10, 0.112305, 0.131836, 0.000977, 0.042969, 20, 43},
	["ui-character-info-button-pullup"] = {10, 0.155273, 0.197266, 0.000977, 0.020508, 43, 20},
	["ui-character-info-button-pullup-open"] = {10, 0.155273, 0.197266, 0.022461, 0.041992, 43, 20},
	["ui-character-info-button-pullup-pressed"] = {10, 0.046875, 0.088867, 0.000977, 0.020508, 43, 20},
	["ui-character-info-gearslot"] = {10, 0.000977, 0.054688, 0.898438, 0.952148, 55, 55},
	["ui-character-info-gearslotsmall"] = {10, 0.218750, 0.261719, 0.000977, 0.043945, 44, 44},
	["ui-character-info-general-bg"] = {11, 0.000977, 0.389648, 0.000977, 0.454102, 398, 464},
	["ui-character-info-itemlevel-bounce"] = {10, 0.263672, 0.462891, 0.000977, 0.021484, 204, 21},
	["ui-character-info-line-bounce"] = {10, 0.491211, 0.699219, 0.000977, 0.018555, 213, 18},
	["ui-character-info-racebg-overlay"] = {10, 0.230469, 0.281250, 0.046875, 0.105469, 52, 60},
	["ui-character-info-scrollline"] = {10, 0.701172, 0.906250, 0.000977, 0.007812, 210, 7},
	["ui-character-info-scrollline-long"] = {10, 0.283203, 0.658203, 0.046875, 0.054688, 384, 8},
	["ui-character-info-stat-bg"] = {11, 0.621094, 0.848633, 0.376953, 0.750977, 233, 383},
	["ui-character-info-stat-stonebg"] = {10, 0.459961, 0.687500, 0.859375, 0.942383, 233, 85},
	["ui-character-info-stattab"] = {10, 0.161133, 0.202148, 0.422852, 0.463867, 42, 42},
	["ui-character-info-stattab-selected"] = {10, 0.161133, 0.202148, 0.848633, 0.889648, 42, 42},
	["ui-character-info-title"] = {10, 0.283203, 0.479492, 0.056641, 0.087891, 201, 32},
}

for name, entry in pairs(D) do
	entry[1] = S[entry[1]]
	UIAtlas.data[name] = entry
end
end)
