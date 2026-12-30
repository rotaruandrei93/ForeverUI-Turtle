ForeverUI_File(function() setfenv(1, ForeverUI_Env)
-- 01_character_select: atlas table for the 3.3.5 client
-- generated from manifeste_interface.json (client wow_classic_beta 1.60.1.69893)
-- usage: UIAtlas.Apply(texture, "atlas-name")

UIAtlas = UIAtlas or { sheets = {}, data = {} }

local S = {
	[2] = "Interface\\AddOns\\ForeverUI\\art\\common\\minimalcheckboxc60", -- 32 x 32
	[3] = "Interface\\AddOns\\ForeverUI\\art\\common\\minimalcheckbox-hd", -- 64 x 64, refined x4 (tools/refine_fields.py)
	[9] = "Interface\\AddOns\\ForeverUI\\art\\unknown\\8203429", -- 256 x 128
	[11] = "Interface\\AddOns\\ForeverUI\\art\\dialogframe\\uiframedialogboxbackgrounddark", -- 64 x 64
}

local D = {
	["checkbox-minimal"] = {2, 0.031250, 0.968750, 0.031250, 0.937500, 30, 29},
	["checkmark-minimal"] = {3, 0.015625, 0.484375, 0.500000, 0.953125, 30, 29},
	["checkmark-minimal-disabled"] = {3, 0.515625, 0.984375, 0.015625, 0.468750, 30, 29},
	["heavybronze-frame-basic"] = {9, 0.003906, 0.316406, 0.007812, 0.632812, 80, 80},
	["ui-dialogbox-background-dark"] = {11, 0.000000, 1.000000, 0.000000, 1.000000, 64, 64},
}

for name, entry in pairs(D) do
	entry[1] = S[entry[1]]
	UIAtlas.data[name] = entry
end
end)
