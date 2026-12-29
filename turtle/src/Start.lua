-- First file of the addon. ShaguTweaks is part of it (folder ShaguTweaks) and loads next, unless
--  * it is there already as an addon of its own, or
--  * ClassicAPI, which it needs, is not: ForeverUI then has its own bars and frames.
ForeverUI_OtherTweaks = ShaguTweaks ~= nil
ForeverUI_NoTweaks = ForeverUI_OtherTweaks or not tonumber(CLASSIC_API_VERSION)

if ForeverUI_NoTweaks and not ForeverUI_OtherTweaks then
	-- the key bindings of its two extra bars are listed all the same
	for bar = 6, 7 do
		setglobal("BINDING_HEADER_STBAR" .. bar, "Action Bar " .. bar .. " (ClassicAPI)")
		for i = 1, 12 do
			setglobal("BINDING_NAME_STBAR" .. bar .. "BUTTON" .. i, "Action Bar " .. bar .. " Button " .. i)
		end
	end
end

-- The rest of ForeverUI waits for the saved settings, which the client reads after the last file:
-- they say which bars and frames to make. Each file is a function (tools/build.py).
local files = {}
function ForeverUI_File(run)
	table.insert(files, run)
end

local starter = CreateFrame("Frame")
starter:RegisterEvent("ADDON_LOADED")
starter:SetScript("OnEvent", function()
	if arg1 ~= "ForeverUI" or not files then return end
	local list = files
	files = nil
	starter:UnregisterEvent("ADDON_LOADED")
	for i = 1, table.getn(list) do
		-- an error in one file must not stop the others
		local ok, message = pcall(list[i])
		if not ok then geterrorhandler()(message) end
	end
end)
