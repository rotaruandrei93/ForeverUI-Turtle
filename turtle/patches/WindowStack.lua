<<<<
	local k = math.min(1, UIParent:GetWidth() / (f.frame:GetWidth() + f.extraW),
====
	local k = math.min(P.size or 1, UIParent:GetWidth() / (f.frame:GetWidth() + f.extraW),
>>>>
<<<<
-- ---------- Client panels kept on screen
====
-- after another size was chosen
function P.refit()
	for _, f in pairs(fits) do fit(f) end
end

-- ---------- Client panels kept on screen
>>>>
