ForeverUI_File(function() setfenv(1, ForeverUI_Env)
-- The templates that BoW-EPGP (or GuildBankster) adds to the guild bank: a second set of places, a button at
-- the side and a card beside the window. They come after everything has got its look, so they get theirs here.

local ForeverUI = ForeverUI or {}
_G.ForeverUI = ForeverUI

local R, Sk, W, K = ForeverUI.More, ForeverUI.Skins, ForeverUI.ThemeWindows, ForeverUI.DarkMode

-- the same picture in the bank's own frame has the color of the metal already
local function like(frame, other)
	if not (frame and other) then return end
	local colors = {}
	for _, r in ipairs({ _M.GetRegions(other) }) do
		local path = r:GetObjectType() == "Texture" and r:GetTexture()
		if path then colors[string.lower(path)] = r end
	end
	for _, r in ipairs({ _M.GetRegions(frame) }) do
		local path = r:GetObjectType() == "Texture" and r:GetTexture()
		local from = path and string.find(string.lower(path), "guildbankframe", 1, true) and colors[string.lower(path)]
		if from then
			local red, green, blue = K.Below(from)
			r:SetVertexColor(red, green, blue, r:GetAlpha())
			K.Now(r)
		end
	end
end

-- the card: our window with its title, lower by that and further from the tabs
local TITLE, SIDE = 24, 6
local function card()
	local c = _G["BoWEPGPGuildTemplateCard"]
	if not c or c.foreverWindow or not R.Get("skinAddons") then return end
	c.foreverKeep = true
	-- its own ground and frame (the flag keeps it from bringing them back)
	c.blzStoneOff = true
	if c.blzMetal then c.blzMetal:Hide() end
	local title, words
	for _, r in ipairs({ _M.GetRegions(c) }) do
		if r:GetObjectType() == "Texture" then
			local layer = r.GetDrawLayer and r:GetDrawLayer()
			-- (the icon, the bar and the marks of color are smaller than any part of the ground)
			if layer == "BACKGROUND" or layer == "BORDER" or r ~= c.icon and _M.GetHeight(r) > 32 then
				r:SetAlpha(0)
				r:Hide()
			end
		elseif r ~= c.tab and r ~= c.hint and c.icon then
			local _, beside = _M.GetPoint(r, 1)
			if beside == c.icon then title = r end
		end
	end
	Sk.Window(c, { top = TITLE, title = title or "", sides = { SIDE, SIDE, 4 } })
	if title and c.tab then
		c.tab:ClearAllPoints()
		c.tab:SetPoint("LEFT", c.icon, "RIGHT", 8, 0)
	end
	-- (it ran into the edge)
	if c.hint then c.hint:SetWidth(180) end
	-- it slides in each time, always counted from the bank
	local set = c.SetPoint
	c.SetPoint = function(self, point, to, at, x, y)
		if to == _G["GuildBankFrame"] and x and y then x, y = x + SIDE, y - TITLE end
		set(self, point, to, at, x, y)
	end
	c:ClearAllPoints()
	c:SetPoint("TOPLEFT", _G["GuildBankFrame"], "TOPRIGHT", 46, -14)
end

local dressed
local function templates()
	card()
	local set = _G["GuildBankFrameTemplateSlots"]
	if dressed or not set then return end
	dressed = true
	like(set, _G["GuildBankFrameSlots"])
	for i = 1, 98 do like(_G["GuildBankTemplateSlot" .. i], _G["GuildBankFrameItem" .. i]) end
	W.Templates()
end

local first = CreateFrame("Frame")
_M.RegisterEvent(first, "PLAYER_ENTERING_WORLD")
_M.SetScript(first, "OnEvent", function(self)
	_M.UnregisterEvent(self, "PLAYER_ENTERING_WORLD")
	local bank = _G["GuildBankFrame"]
	if not bank then return end
	for _, name in ipairs({ "BoWGBS_TemplateTab_OnClick", "BoWGBS_UpdateTemplateDisplay" }) do
		if type(_G[name]) == "function" then hooksecurefunc(name, templates) end
	end
	_M.HookScript(bank, "OnShow", function() like(_G["GuildBankFrameRestockButton"], _G["GuildBankFrameGuildTab1"]) end)
end)
end)
