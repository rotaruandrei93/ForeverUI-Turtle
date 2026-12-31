ForeverUI_File(function() setfenv(1, ForeverUI_Env)
-- What other addons write into an item's tooltip. BoW-EPGP puts its prices under the item, or, when the tooltip
-- has no lines left, in a box of its own below it: a thin line over the first, and the second as the item's own foot.

local ForeverUI = ForeverUI or {}
_G.ForeverUI = ForeverUI

local R, T = ForeverUI.More, ForeverUI.Tooltips
local MARK = "BoW-EPGP"

local function line(tip, i, side)
	return _G[tip:GetName() .. "Text" .. (side or "Left") .. i]
end

-- the line in the middle of the empty row that comes before the prices
local foot
local function rule(tip)
	-- (its box is made some time after the login)
	if _G["shootyepgp_tooltip"] then foot(_G["shootyepgp_tooltip"]) end
	local at
	if R.Get("skinAddons") then
		for i = tip:NumLines() or 0, 2, -1 do
			local text = line(tip, i) and line(tip, i):GetText()
			if text and string.find(text, MARK, 1, true) then at = i - 1 break end
		end
	end
	local r = tip.foreverRule
	local before = at and line(tip, at)
	if not before or before:GetText() ~= " " then
		if r then r:Hide() end
		return
	end
	if not r then
		r = _M.CreateTexture(tip, nil, "ARTWORK")
		_M.SetTexture(r, 1, 1, 1, 1)
		r:SetHeight(1)
		tip.foreverRule = r
	end
	r:SetVertexColor(0.62, 0.45, 0.25, 0.8)
	r:ClearAllPoints()
	r:SetPoint("LEFT", before, "LEFT", 0, 0)
	r:SetWidth(math.max(1, _M.GetWidth(tip) - 20))
	r:Show()
end

local seen = {}
local function follow(tip)
	if not tip or seen[tip] then return end
	seen[tip] = true
	hooksecurefunc(tip, "Show", rule)
	_M.HookScript(tip, "OnTooltipCleared", function(self)
		if self.foreverRule then self.foreverRule:Hide() end
	end)
end

-- its own box: the name and the price in one row, in the item's colors, its edge on the edge of the item's
function foot(box)
	if box.foreverFoot then return end
	box.foreverFoot = true
	local busy
	hooksecurefunc(box, "Show", function(self)
		if busy or not R.Get("skinAddons") then return end
		busy = true
		local rows, title = {}, line(self, 1):GetText()
		for i = 2, self:NumLines() do rows[_len(rows) + 1] = { line(self, i):GetText(), line(self, i, "Right"):GetText() } end
		if title and rows[1] and rows[1][1] == " " and rows[1][2] then
			self:ClearLines()
			self:AddDoubleLine(title, rows[1][2], 1, 0.82, 0, 1, 0.82, 0)
			for i = 2, _len(rows) do self:AddDoubleLine(rows[i][1] or " ", rows[i][2] or " ", 1, 0.82, 0, 1, 0.82, 0) end
			for _, side in ipairs({ "Left", "Right" }) do
				_M.SetFontObject(line(self, 1, side), "GameTooltipText")
				line(self, 1, side):SetTextColor(1, 0.82, 0)
			end
			self:Show()
		end
		T.Skin(self)
		local point, tip, at = _M.GetPoint(self, 1)
		local own, its = self.foreverNineSlice, tip and tip.foreverNineSlice
		if own and its then
			for name, t in pairs(own) do
				if its[name] then t:SetVertexColor(its[name]:GetVertexColor()) end
			end
		end
		if tip and (point == "TOPLEFT" or point == "BOTTOMLEFT") then
			local y = point == "TOPLEFT" and 3 or -3
			self:ClearAllPoints()
			self:SetPoint(point, tip, at, 0, y)
			self:SetPoint(point == "TOPLEFT" and "TOPRIGHT" or "BOTTOMRIGHT", tip, at == "BOTTOMLEFT" and "BOTTOMRIGHT" or "TOPRIGHT", 0, y)
		end
		busy = nil
	end)
end

local function look()
	for _, name in ipairs({ "GameTooltip", "ItemRefTooltip", "AtlasLootTooltip" }) do follow(_G[name]) end
end
local first = CreateFrame("Frame")
_M.RegisterEvent(first, "PLAYER_ENTERING_WORLD")
_M.RegisterEvent(first, "ADDON_LOADED")
_M.SetScript(first, "OnEvent", look)

-- "/fui tooltip" with the mouse on an item: whose texts lie on its tooltip besides the tooltip's own
local function box(f)
	local l, r, t, b, s = f:GetLeft(), f:GetRight(), f:GetTop(), f:GetBottom(), 1
	if not (l and r and t and b) then return end
	if f.GetEffectiveScale then s = _M.GetEffectiveScale(f) elseif f:GetParent() then s = _M.GetEffectiveScale(f:GetParent()) end
	return l * s, r * s, t * s, b * s
end
function T.Who()
	local say = function(text) DEFAULT_CHAT_FRAME:AddMessage("|cffffd100ForeverUI|r " .. text) end
	local tip = GameTooltip
	local l, r, t, b = box(tip)
	if not tip:IsVisible() or not l then return say("/fui tooltip: no tooltip is shown") end
	local lines, found = tip:NumLines() or 0, 0
	local f = EnumerateFrames()
	while f do
		if f:IsVisible() and (f:GetFrameStrata() == "TOOLTIP") then
			for _, o in ipairs({ _M.GetRegions(f) }) do
				local text = o:GetObjectType() == "FontString" and o:IsVisible() and o:GetText()
				local _, _, n = string.find(o:GetName() or "", "^GameTooltipText%a+(%d+)$")
				if text and text ~= "" and text ~= " " and not (n and tonumber(n) <= lines) then
					local ol, oright, ot, ob = box(o)
					if ol and ol < r and oright > l and ob < t and ot > b then
						local names, up = {}, f
						while up and up ~= UIParent and _len(names) < 4 do
							names[_len(names) + 1] = up:GetName() or "?"
							up = up:GetParent()
						end
						found = found + 1
						if found <= 12 then say("\"" .. text .. "\" - " .. (o:GetName() or "?") .. " in " .. table.concat(names, " < ")) end
					end
				end
			end
		end
		f = EnumerateFrames(f)
	end
	say(found .. " texts on the tooltip that are not its own, " .. lines .. " lines")
end
end)
