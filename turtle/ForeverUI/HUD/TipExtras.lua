ForeverUI_File(function() setfenv(1, ForeverUI_Env)
-- What other addons write into an item's tooltip. BoW-EPGP puts its prices under the item, or, when the tooltip
-- has no lines left (the client knows 30), in a box of its own. Here both look the same: a thin line, and the rows
-- below it in the item's own frame, which grows by the height of that box.

local ForeverUI = ForeverUI or {}
_G.ForeverUI = ForeverUI

local T = ForeverUI.Tooltips
local MARK = "BoW-EPGP"

local function line(tip, i, side)
	return _G[tip:GetName() .. "Text" .. (side or "Left") .. i]
end

local function thread(tip)
	local r = tip.foreverRule
	if not r then
		r = _M.CreateTexture(tip, nil, "ARTWORK")
		_M.SetTexture(r, 1, 1, 1, 1)
		r:SetHeight(1)
		tip.foreverRule = r
	end
	r:SetVertexColor(0.62, 0.45, 0.25, 0.8)
	r:SetAlpha(0.8)
	r:ClearAllPoints()
	r:Show()
	return r
end

-- the box in the item's tooltip: its height and the client's own one for the tooltip
local GAP = 6
local function fit(box, tip)
	local natural = _M.GetHeight(tip)
	-- (already grown, and the client has not set its size anew)
	if tip.foreverGrown and math.abs(natural - tip.foreverGrown) < 0.5 then natural = tip.foreverNatural end
	local need = 0
	for i = 1, box:NumLines() do
		local left, right = line(box, i), line(box, i, "Right")
		need = math.max(need, (left:GetStringWidth() or 0) + (right:GetStringWidth() or 0) + 40)
	end
	if _M.GetWidth(tip) < need then tip:SetWidth(need) end
	tip.foreverNatural = natural
	tip:SetHeight(natural + _M.GetHeight(box) - GAP)
	tip.foreverGrown = _M.GetHeight(tip)
end

-- the line in the middle of the empty row that comes before the prices
local foot
local function rule(tip)
	local box = _G["shootyepgp_tooltip"]
	if box then
		-- (its box is made some time after the login)
		foot(box)
		-- shown anew, with more lines: the client has given it its own height again
		if box.foreverTip == tip and box:IsShown() then fit(box, tip) end
	end
	local at
	for i = tip:NumLines() or 0, 2, -1 do
		local text = line(tip, i) and line(tip, i):GetText()
		if text and string.find(text, MARK, 1, true) then at = i - 1 break end
	end
	local before = at and line(tip, at)
	if not before or before:GetText() ~= " " then
		if tip.foreverRule then tip.foreverRule:Hide() end
		return
	end
	local r = thread(tip)
	r:SetPoint("LEFT", before, "LEFT", 0, 0)
	r:SetWidth(math.max(1, _M.GetWidth(tip) - 20))
end

local seen = {}
local function follow(tip)
	if not tip or seen[tip] then return end
	seen[tip] = true
	hooksecurefunc(tip, "Show", rule)
	_M.HookScript(tip, "OnTooltipCleared", function(self)
		if self.foreverRule then self.foreverRule:Hide() end
		-- another item: the rows of the last one go
		local box = _G["shootyepgp_tooltip"]
		if box and box.foreverTip == self then
			box.foreverTip = nil
			box:Hide()
		end
		self.foreverGrown = nil
	end)
end

-- the box without a ground and a frame; the name and the price in one row
function foot(box)
	if box.foreverFoot then return end
	box.foreverFoot = true
	local busy
	hooksecurefunc(box, "Show", function(self)
		if busy then return end
		local _, tip = _M.GetPoint(self, 1)
		if not tip or tip == UIParent or not tip.NumLines then return end
		busy = true
		local rows, title = {}, line(self, 1):GetText()
		for i = 2, self:NumLines() do rows[_len(rows) + 1] = { line(self, i):GetText(), line(self, i, "Right"):GetText() } end
		-- (once: after that the first row has its right half)
		if title and rows[1] and rows[1][1] == " " and rows[1][2] and not line(self, 1, "Right"):IsShown() then
			self:ClearLines()
			self:AddDoubleLine(title, rows[1][2], 1, 0.82, 0, 1, 0.82, 0)
			for i = 2, _len(rows) do self:AddDoubleLine(rows[i][1] or " ", rows[i][2] or " ", 1, 0.82, 0, 1, 0.82, 0) end
			for _, side in ipairs({ "Left", "Right" }) do
				_M.SetFontObject(line(self, 1, side), "GameTooltipText")
				line(self, 1, side):SetTextColor(1, 0.82, 0)
			end
			self:Show()
		end
		follow(tip)
		self.foreverTip = tip
		fit(self, tip)
		self:ClearAllPoints()
		self:SetPoint("BOTTOMLEFT", tip, "BOTTOMLEFT", 0, 0)
		self:SetPoint("BOTTOMRIGHT", tip, "BOTTOMRIGHT", 0, 0)
		self:SetScale(_M.GetEffectiveScale(tip) / _M.GetEffectiveScale(self:GetParent()))
		self:SetFrameLevel(tip:GetFrameLevel() + 3)
		for _, r in ipairs({ _M.GetRegions(self) }) do
			if r:GetObjectType() == "Texture" then r:SetAlpha(0) end
		end
		for _, c in ipairs({ self:GetChildren() }) do c:Hide() end
		if self.GetBackdrop and self:GetBackdrop() then
			self:SetBackdropColor(0, 0, 0, 0)
			self:SetBackdropBorderColor(0, 0, 0, 0)
		end
		local r = thread(self)
		r:SetPoint("TOPLEFT", self, "TOPLEFT", 10, -GAP / 2)
		r:SetWidth(math.max(1, _M.GetWidth(tip) - 20))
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
			local parts = { _M.GetRegions(f) }
			-- (what is typed in a field is not among its regions)
			if f:GetObjectType() == "EditBox" then parts[_len(parts) + 1] = f end
			for _, o in ipairs(parts) do
				local kind = o:GetObjectType()
				local text = (kind == "FontString" or kind == "EditBox") and o:IsVisible() and o:GetText()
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
