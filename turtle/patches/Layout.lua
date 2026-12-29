<<<<
	elseif command == "list" then
====
	elseif command == "settings" or command == "options" or command == "config" then
		ForeverUI.Options.Toggle()
	elseif command == "cooldowns" then
		ForeverUI.Cooldowns.Toggle()
	elseif command == "shagutweaks" then
		ForeverUI.Integrations.ToggleTweaks()
	elseif command == "scale" then
		local percent = tonumber((string.gsub(argument, "%%", "")))
		-- 0.7 as well as 70
		if percent and percent <= 1 then percent = percent * 100 end
		if percent then ForeverUI.Scale.Set(percent) end
		say(string.format(L.SCALE_NOW, ForeverUI.Scale.Get()))
	elseif command == "list" then
>>>>
<<<<
	local anchor = Layout.Anchor(id)
	local k = unit(system, Layout.Scale(id))
====
	local anchor = Layout.Anchor(id)
	-- An element fitted to its room (the right bars) loses that fit once moved: it keeps the
	-- size it had, now as the player's own
	if system.baseScale ~= 1 and Layout.IsDefault(id) then
		local fitted = current()[id] or {}
		fitted.scale = (fitted.scale or 1) * system.baseScale
		current()[id] = fitted
		system.baseScale = 1
	end
	local k = unit(system, Layout.Scale(id))
>>>>
