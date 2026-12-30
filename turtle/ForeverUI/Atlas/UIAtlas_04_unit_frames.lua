ForeverUI_File(function() setfenv(1, ForeverUI_Env)
-- 04_unit_frames: atlas table for the 3.3.5 client
-- generated from manifeste_interface.json (client wow_classic_beta 1.60.1.69893);
-- unit frame sheets 12-14 from 1.60.1.70450 by tools/refresh_unitframes_c60.py
-- usage: UIAtlas.Apply(texture, "atlas-name")

UIAtlas = UIAtlas or { sheets = {}, data = {} }

local S = {
	[1] = "Interface\\AddOns\\ForeverUI\\art\\raidframe\\raidframevertical", -- 64 x 32
	[2] = "Interface\\AddOns\\ForeverUI\\art\\raidframe\\raidframehorizontal", -- 16 x 64
	[3] = "Interface\\AddOns\\ForeverUI\\art\\containerframe\\bagslots2x", -- 512 x 128
	[4] = "Interface\\AddOns\\ForeverUI\\art\\optionsframe\\optionsc60", -- 1024 x 1024
	[5] = "Interface\\AddOns\\ForeverUI\\art\\optionsframe\\options", -- 1024 x 1024
	[6] = "Interface\\AddOns\\ForeverUI\\art\\hud\\uiunitframe", -- 1024 x 512
	[7] = "Interface\\AddOns\\ForeverUI\\art\\raidframe\\raidframe", -- 256 x 128
	[8] = "Interface\\AddOns\\ForeverUI\\art\\raidframe\\raidframehpbgwhite", -- 32 x 32
	[9] = "Interface\\AddOns\\ForeverUI\\art\\raidframe\\raidframehpfill", -- 32 x 32
	[14] = "Interface\\AddOns\\ForeverUI\\art\\hud\\uiroguecombopointsc60", -- 512 x 256
}

local D = {
	["!raidframe-absorb-edge"] = {1, 0.671875, 0.796875, 0.000000, 1.000000, 8, 32},
	["!raidframe-dispel-vertical"] = {1, 0.015625, 0.640625, 0.000000, 0.250000, 40, 8},
	["_raidframe-dispel-highlight-horizontal"] = {2, 0.000000, 0.500000, 0.015625, 0.640625, 8, 40},
	["_raidframe-resource-background"] = {2, 0.000000, 1.000000, 0.671875, 0.765625, 16, 6},
	["_raidframe-resource-fill"] = {2, 0.000000, 1.000000, 0.796875, 0.890625, 16, 6},
	["bag-arrow"] = {3, 0.945312, 0.984375, 0.007812, 0.257812, 20, 32},
	["options_categoryheader_1"] = {4, 0.000977, 0.195312, 0.749023, 0.889648, 199, 144},
	["options_categoryheader_2"] = {4, 0.000977, 0.195312, 0.606445, 0.747070, 199, 144},
	["options_categoryheader_3"] = {4, 0.197266, 0.391602, 0.609375, 0.750000, 199, 144},
	["options_horizontaldivider"] = {4, 0.197266, 0.812500, 0.606445, 0.607422, 630, 1},
	["options_innerframe"] = {4, 0.000977, 0.866211, 0.000977, 0.604492, 886, 618},
	["options_list_active"] = {5, 0.589844, 0.772461, 0.000977, 0.021484, 187, 21},
	["options_list_hover"] = {4, 0.000977, 0.183594, 0.891602, 0.912109, 187, 21},
	["options_tab_active_left"] = {4, 0.868164, 0.875000, 0.000977, 0.026367, 7, 26},
	["options_tab_active_middle"] = {4, 0.876953, 0.877930, 0.000977, 0.026367, 1, 26},
	["options_tab_active_right"] = {4, 0.909180, 0.916016, 0.000977, 0.026367, 7, 26},
	["options_tab_left"] = {4, 0.917969, 0.924805, 0.000977, 0.023438, 7, 23},
	["options_tab_middle"] = {4, 0.935547, 0.936523, 0.000977, 0.023438, 1, 23},
	["options_tab_right"] = {4, 0.926758, 0.933594, 0.000977, 0.023438, 7, 23},
	["raid frame"] = {6, 0.917969, 0.988281, 0.312500, 0.378906, 72, 34},
	["raidframe-absorb-overabsorb"] = {7, 0.847656, 0.910156, 0.007812, 0.257812, 16, 32},
	["raidframe-agroframe"] = {7, 0.003906, 0.277344, 0.007812, 0.273438, 70, 34},
	["raidframe-dispelhighlight"] = {7, 0.285156, 0.558594, 0.007812, 0.273438, 70, 34},
	["raidframe-hp-bg-white"] = {8, 0.000000, 1.000000, 0.000000, 1.000000, 32, 32},
	["raidframe-hp-fill"] = {9, 0.000000, 1.000000, 0.000000, 1.000000, 32, 32},
	["raidframe-icon-debuffbleed"] = {7, 0.542969, 0.625000, 0.648438, 0.812500, 21, 21},
	["raidframe-icon-debuffcurse"] = {7, 0.632812, 0.714844, 0.648438, 0.812500, 21, 21},
	["raidframe-icon-debuffdisease"] = {7, 0.542969, 0.625000, 0.828125, 0.992188, 21, 21},
	["raidframe-icon-debuffmagic"] = {7, 0.632812, 0.714844, 0.828125, 0.992188, 21, 21},
	["raidframe-icon-debuffpoison"] = {7, 0.722656, 0.804688, 0.289062, 0.453125, 21, 21},
	["raidframe-icon-lfr"] = {7, 0.003906, 0.175781, 0.289062, 0.632812, 44, 44},
	["raidframe-icon-mainassist"] = {7, 0.812500, 0.894531, 0.289062, 0.453125, 21, 21},
	["raidframe-icon-maintank"] = {7, 0.902344, 0.984375, 0.289062, 0.453125, 21, 21},
	["raidframe-icon-outofsight"] = {7, 0.003906, 0.175781, 0.648438, 0.992188, 44, 44},
	["raidframe-icon-phasing"] = {7, 0.183594, 0.355469, 0.289062, 0.632812, 44, 44},
	["raidframe-icon-rez"] = {7, 0.183594, 0.355469, 0.648438, 0.992188, 44, 44},
	["raidframe-icon-summonaccepted"] = {7, 0.363281, 0.535156, 0.289062, 0.632812, 44, 44},
	["raidframe-icon-summondeclined"] = {7, 0.363281, 0.535156, 0.648438, 0.992188, 44, 44},
	["raidframe-icon-summonpending"] = {7, 0.542969, 0.714844, 0.289062, 0.632812, 44, 44},
	["raidframe-icon-vehicle"] = {7, 0.722656, 0.804688, 0.468750, 0.632812, 21, 21},
	["raidframe-shield-overshield"] = {7, 0.917969, 0.980469, 0.007812, 0.257812, 16, 32},
	["raidframe-targetframe"] = {7, 0.566406, 0.839844, 0.007812, 0.273438, 70, 34},
	["ui-hud-unitframe-player-combaticon"] = {6, 0.983398, 0.999023, 0.259766, 0.291016, 16, 16},
	["ui-hud-unitframe-player-group-leadericon"] = {6, 0.208008, 0.223633, 0.957031, 0.988281, 16, 16},
	["uf-roguecp-bg-dis"] = {14, 0.001953, 0.044922, 0.863281, 0.949219, 22, 22},
	["uf-roguecp-bg-shadow"] = {14, 0.001953, 0.050781, 0.664062, 0.761719, 25, 25},
	["uf-roguecp-icon-red"] = {14, 0.076172, 0.103516, 0.671875, 0.726562, 14, 14},
	["uf-roguecp-slash-red"] = {14, 0.001953, 0.505859, 0.003906, 0.507812, 258, 129},
}

for name, entry in pairs(D) do
	entry[1] = S[entry[1]]
	UIAtlas.data[name] = entry
end
end)
