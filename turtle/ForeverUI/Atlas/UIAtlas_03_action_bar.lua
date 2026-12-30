ForeverUI_File(function() setfenv(1, ForeverUI_Env)
-- 03_barre_action: atlas table for the 3.3.5 client
-- Generated from manifeste_interface.json (client wow_classic_beta 1.60.1.69893)
-- Usage: UIAtlas.Apply(texture, "atlas-name")

UIAtlas = UIAtlas or { sheets = {}, data = {} }

local S = {
	[2] = "Interface\\AddOns\\ForeverUI\\art\\hud\\uiactionbar", -- 256 x 1024
	[10] = "Interface\\AddOns\\ForeverUI\\art\\hud\\uiactionbarframe2xc60", -- 128 x 128
	[11] = "Interface\\AddOns\\ForeverUI\\art\\hud\\uiactionbarc60", -- 512 x 512
}

local D = {
	["_ui-hud-actionbar-iconframe-flyoutmidleft"] = {2, 0.000000, 0.125000, 0.000977, 0.046875, 32, 47},
	["ui-hud-actionbar-flyout"] = {2, 0.894531, 0.964844, 0.462891, 0.469727, 18, 7},
	["ui-hud-actionbar-flyout-down"] = {2, 0.917969, 0.992188, 0.237305, 0.245117, 19, 8},
	["ui-hud-actionbar-flyout-mouseover"] = {2, 0.894531, 0.964844, 0.471680, 0.478516, 18, 7},
	["ui-hud-actionbar-frame"] = {10, 0.007812, 0.867188, 0.007812, 0.867188, 110, 110},
	["ui-hud-actionbar-frame-divider-threeslice-edgebottom"] = {11, 0.947266, 0.970703, 0.001953, 0.031250, 12, 15},
	["ui-hud-actionbar-frame-divider-threeslice-edgetop"] = {11, 0.974609, 0.998047, 0.001953, 0.029297, 12, 14},
	["ui-hud-actionbar-iconframe"] = {11, 0.001953, 0.091797, 0.876953, 0.964844, 46, 45},
	["ui-hud-actionbar-iconframe-down"] = {2, 0.707031, 0.886719, 0.508789, 0.552734, 46, 45},
	["ui-hud-actionbar-iconframe-flyoutbottom"] = {2, 0.707031, 0.890625, 0.600586, 0.605469, 47, 5},
	["ui-hud-actionbar-iconframe-flyoutbottomleft"] = {2, 0.964844, 0.984375, 0.132812, 0.178711, 5, 47},
	["ui-hud-actionbar-iconframe-flyoutbutton"] = {2, 0.707031, 0.890625, 0.673828, 0.702148, 47, 29},
	["ui-hud-actionbar-iconframe-flyoutbuttonleft"] = {2, 0.707031, 0.820312, 0.704102, 0.750000, 29, 47},
	["ui-hud-actionbar-iconframe-mouseover"] = {2, 0.707031, 0.886719, 0.627930, 0.671875, 46, 45},
}

for name, entry in pairs(D) do
	entry[1] = S[entry[1]]
	UIAtlas.data[name] = entry
end
end)
