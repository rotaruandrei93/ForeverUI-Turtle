ForeverUI_File(function() setfenv(1, ForeverUI_Env)
-- The one standard for action buttons: the client's main bar. Every button of every bar (stance and
-- pet buttons are 30 wide in the client) has its size and spacing, and what lies on a button
-- (border, cooldown, autocast) its proportions.

local ForeverUI = ForeverUI or {}
_G.ForeverUI = ForeverUI

local B = { size = ForeverUI_BUTTON, gap = ForeverUI_GAP }
ForeverUI.Bars = B

-- prefix of the names -> direction of the row
B.rows = { { "ActionButton" }, { "BonusActionButton" }, { "MultiBarBottomLeftButton" }, { "MultiBarBottomRightButton" },
	{ "MultiBarRightButton", true }, { "MultiBarLeftButton", true }, { "PetActionButton" }, { "ShapeshiftButton" },
	{ "ShaguTweaksExtraActionBar6Button" }, { "ShaguTweaksExtraActionBar7Button", true } }

-- The bars that can have fewer buttons, or more than one row: ShaguTweaks_config.BarLook[frame] =
-- { count, columns }
B.frames = { MultiBarBottomLeftButton = "MultiBarBottomLeft", MultiBarBottomRightButton = "MultiBarBottomRight",
	MultiBarRightButton = "MultiBarRight", MultiBarLeftButton = "MultiBarLeft",
	ShaguTweaksExtraActionBar6Button = "ShaguTweaksExtraActionBar6", ShaguTweaksExtraActionBar7Button = "ShaguTweaksExtraActionBar7" }

-- buttons shown and columns of a row
function B.Look(row)
	local look = ((_G["ShaguTweaks_config"] or {}).BarLook or {})[B.frames[row[1]] or ""] or {}
	return look.count or 12, look.columns or (row[2] and 1 or 12), look.gap
end

function B.SetLook(row, field, value)
	local config = _G["ShaguTweaks_config"]
	config.BarLook = config.BarLook or {}
	local frame = B.frames[row[1]]
	local look = config.BarLook[frame] or {}
	look[field] = value
	config.BarLook[frame] = look
	B.Apply()
end

-- a button that is not part of the main bar
function B.Free(button)
	local name = button:GetName() or ""
	return not (string.find(name, "^ActionButton") or string.find(name, "^BonusActionButton"))
end

-- one that has no stone ground behind it: all but the main bar's, and those too once it is put away
function B.Alone(button)
	local more = (ForeverUIDB or {}).more
	return B.Free(button) or more and more.barGround == false or false
end

-- the main bar without the menu and the bags (MainBar.lua)
function B.Apart()
	local more = (ForeverUIDB or {}).more
	return more and more.apart and true or false
end

-- fn(button) for each of them
function B.Each(fn)
	for _, row in ipairs(B.rows) do
		for i = 1, 12 do
			local button = _G[row[1] .. i]
			if button then fn(button, i, row) end
		end
	end
end

-- A texture of the client that is never to be seen. 1.12 has one alpha for a texture, and whoever
-- colors it (Dark UI, the client itself) without naming one makes it whole again.
function ForeverUI.Unseen(texture)
	if not texture or texture.foreverUnseen or not (texture.SetVertexColor and texture.SetAlpha) then return end
	texture.foreverUnseen = true
	local color, alpha = texture.SetVertexColor, texture.SetAlpha
	texture.SetVertexColor = function(self, r, g, b) color(self, r, g, b, 0) end
	texture.SetAlpha = function() end
	alpha(texture, 0)
end

-- An empty slot of the other bars is clear, with a thin frame (WoW Forever): only the main bar has a
-- ground. The client draws that frame half clear, which leaves it pale on a bright ground.
local function ground(button)
	if button.foreverGround then return end
	local under = CreateFrame("Frame", nil, button)
	under:SetAllPoints(button)
	under:SetFrameLevel(math.max(0, button:GetFrameLevel() - 1))
	button.foreverGround = under
	local t = _M.CreateTexture(under, nil, "BACKGROUND")
	_M.SetTexture(t, "Interface\\AddOns\\ForeverUI\\art\\skin\\slot")
	t:SetWidth(B.size)
	t:SetHeight(B.size)
	t:SetPoint("CENTER", under, "CENTER", 0, 0)
end

B.Ground = ground

-- The textures of a button's border. A name can belong to something else (another addon's frame, or
-- nothing of use): only what can be colored counts.
local function rims(button)
	local name, found = button:GetName(), {}
	for _, border in ipairs({ _G[name .. "NormalTexture2"] or false, _G[name .. "NormalTexture"] or false,
		button.GetNormalTexture and button:GetNormalTexture() or false }) do
		if type(border) == "table" and border.SetVertexColor and border.SetWidth then found[_len(found) + 1] = border end
	end
	return found
end

local function whole(button)
	for _, border in ipairs(rims(button)) do
		if not border.foreverWhole then
			border.foreverWhole = true
			local color = border.SetVertexColor
			border.SetVertexColor = function(self, r, g, b) color(self, r, g, b, 1) end
			border:SetVertexColor(1, 1, 1)
		end
	end
end

-- the border file is 66 wide on 36 pixels
function B.Border(button)
	local texture = rims(button)[1]
	if not texture then return end
	local size = B.size * 66 / 36
	texture:SetWidth(size)
	texture:SetHeight(size)
	texture:ClearAllPoints()
	texture:SetPoint("CENTER", button, "CENTER", 0, 0)
end

-- The two rows above the main bar are a little tighter than it and leave its ends to the statues.
-- first: where the row begins in its frame, which the client puts 8 and 518 from the bar's left end.
local NARROW = 5
local function first(prefix)
	-- one above the other, over half a bar
	if B.Apart() then return 6.5 end
	return prefix == "MultiBarBottomLeftButton" and 10.5 or 0.5
end

local function fit(button, i, row)
	local stance = row[1] == "ShapeshiftButton"
	local above = stance or string.find(row[1], "^MultiBarBottom")
	if above and i == 1 then
		button:ClearAllPoints()
		-- the stances begin where the row under them does: the client puts their frame 22 (or 8, over
		-- the reduced bar) further to the right
		local x = first(stance and "MultiBarBottomLeftButton" or row[1])
		if stance then x = x - (x == 6.5 and 8 or 22) end
		button:SetPoint("BOTTOMLEFT", button:GetParent(), "BOTTOMLEFT", x, stance and 3 or 0)
	end
	-- the bar of a stance begins one pixel beside the one it takes the place of
	if row[1] == "BonusActionButton" and i == 1 then
		button:ClearAllPoints()
		button:SetPoint("CENTER", ActionButton1, "CENTER", 0, 0)
	end
	button:SetWidth(B.size)
	button:SetHeight(B.size)
	local count, columns, gap = 12, nil, nil
	if B.frames[row[1]] then count, columns, gap = B.Look(row) end
	-- (on its own, the main bar is exactly as wide as the rows above it)
	gap = gap or above and not B.Apart() and NARROW or B.gap
	if i > 1 then
		button:ClearAllPoints()
		if row[2] then
			button:SetPoint("TOP", _G[row[1] .. (i - 1)], "BOTTOM", 0, -gap)
		else
			button:SetPoint("LEFT", _G[row[1] .. (i - 1)], "RIGHT", gap, 0)
		end
	end
	if B.frames[row[1]] then
		local start, step = _G[row[1] .. 1], B.size + gap
		local column, line = (i - 1) - math.floor((i - 1) / columns) * columns, math.floor((i - 1) / columns)
		if i > count then
			-- out of the screen: the client shows its buttons again and again, and a key goes on working
			button:ClearAllPoints()
			button:SetPoint("TOPRIGHT", UIParent, "TOPLEFT", -600, 0)
		elseif i > 1 and columns ~= (row[2] and 1 or 12) then
			button:ClearAllPoints()
			-- the bars at the side grow to the left and down, the others to the right and up
			if row[2] then
				button:SetPoint("TOPRIGHT", start, "TOPRIGHT", -column * step, -line * step)
			else
				button:SetPoint("BOTTOMLEFT", start, "BOTTOMLEFT", column * step, line * step)
			end
		end
	end
	B.Border(button)
	whole(button)
	local free, icon = B.Free(button), _G[button:GetName() .. "Icon"]
	if free then ground(button) end
	if icon then
		-- without the pale rim every icon file has, and inside the cut corners of the thin frame
		icon:SetTexCoord(0.06, 0.94, 0.06, 0.94)
		icon:ClearAllPoints()
		icon:SetPoint("CENTER", button, "CENTER", 0, 0)
		local side = B.Alone(button) and B.size - 3 or B.size
		icon:SetWidth(side)
		icon:SetHeight(side)
	end
	local name = button:GetName()
	local cooldown, model = _G[name .. "Cooldown"], _G["ActionButton1Cooldown"]
	if cooldown and cooldown ~= model then
		cooldown:SetScale(model:GetScale())
		cooldown:ClearAllPoints()
		cooldown:SetWidth(B.size)
		cooldown:SetHeight(B.size)
		cooldown:SetPoint("CENTER", button, "CENTER", 0, -1)
	end
	local able, auto = _G[name .. "AutoCastable"], _G[name .. "AutoCast"]
	if able then
		able:SetWidth(58 * B.size / 30)
		able:SetHeight(58 * B.size / 30)
	end
	if auto then auto:SetScale(B.size / 30) end
end

function B.Apply()
	-- one button that is not as expected must not keep the others from their place
	B.Each(function(button, i, row)
		local ok, message = pcall(fit, button, i, row)
		if not ok and not button.foreverOdd then
			button.foreverOdd = true
			geterrorhandler()("ForeverUI, " .. (button:GetName() or "?") .. ": " .. tostring(message))
		end
	end)
	-- the page arrows and their number: beside the first button, on the statue
	if ActionBarUpButton then
		for button, y in pairs({ [ActionBarUpButton] = 34, [ActionBarDownButton] = 17 }) do
			button:ClearAllPoints()
			button:SetPoint("CENTER", MainMenuBarArtFrame, "BOTTOMLEFT", -11, y)
			button:SetHitRectInsets(6, 6, 8, 8)
		end
		if ForeverUI.Eagles then ForeverUI.Eagles.Level() end
		MainMenuBarPageNumber:SetParent(ActionBarUpButton)
		MainMenuBarPageNumber:ClearAllPoints()
		MainMenuBarPageNumber:SetPoint("CENTER", ActionBarUpButton, "CENTER", 0, -8.5)
		MainMenuBarPageNumber:SetFont(MainMenuBarPageNumber:GetFont(), 9)
		MainMenuBarPageNumber:SetTextColor(1, 0.82, 0.25)
	end
	-- as high as its buttons: the pet bar rests on it
	ShapeshiftBarFrame:SetHeight(B.size + 3)
end
B.Apply()

-- the client sets the borders of the stance buttons again and again
local function borders()
	for i = 1, 10 do B.Border(_G["ShapeshiftButton" .. i]) end
end
hooksecurefunc("UIParent_ManageFramePositions", borders)
hooksecurefunc("ShapeshiftBar_Update", borders)

local watcher = CreateFrame("Frame")
_M.RegisterEvent(watcher, "PLAYER_ENTERING_WORLD")
_M.SetScript(watcher, "OnEvent", function(self)
	_M.UnregisterEvent(self, "PLAYER_ENTERING_WORLD")
	B.Apply()
end)
end)
