<<<<
	elseif command == "list" then
====
	elseif command == "scale" then
		local percent = tonumber((string.gsub(argument, "%%", "")))
		-- 0.7 as well as 70
		if percent and percent <= 1 then percent = percent * 100 end
		if percent then ForeverUI.Scale.Set(percent) end
		say(string.format(L.SCALE_NOW, ForeverUI.Scale.Get()))
	elseif command == "list" then
>>>>
