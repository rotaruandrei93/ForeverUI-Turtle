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
	if not texture or texture.foreverUnseen then return end
	texture.foreverUnseen = true
	local color, alpha = texture.SetVertexColor, texture.SetAlpha
	texture.SetVertexColor = function(self, r, g, b) color(self, r, g, b, 0) end
	texture.SetAlpha = function() end
	alpha(texture, 0)
end

-- The dark ground of a slot: the main bar has it in its art, the other buttons get it from here. The
-- client draws the border of an empty slot half clear, which leaves it pale on a bright ground.
local function ground(button)
	if button.foreverGround then return end
	local under = CreateFrame("Frame", nil, button)
	under:SetAllPoints(button)
	under:SetFrameLevel(math.max(0, button:GetFrameLevel() - 1))
	button.foreverGround = under
	local t = _M.CreateTexture(under, nil, "BACKGROUND")
	_M.SetTexture(t, "Interface\\AddOns\\ForeverUI\\art\\skin\\slot")
	t:SetWidth(B.size + 1)
	t:SetHeight(B.size + 1)
	t:SetPoint("CENTER", under, "CENTER", 0, 0)
end
local function whole(button)
	local name = button:GetName()
	for _, border in ipairs({ _G[name .. "NormalTexture"] or false, _G[name .. "NormalTexture2"] or false }) do
		if border and not border.foreverWhole then
			border.foreverWhole = true
			local color = border.SetVertexColor
			border.SetVertexColor = function(self, r, g, b) color(self, r, g, b, 1) end
			border:SetVertexColor(1, 1, 1)
		end
	end
end

-- the border file is 66 wide on 36 pixels
function B.Border(button)
	local texture = _G[button:GetName() .. "NormalTexture2"] or _G[button:GetName() .. "NormalTexture"]
	if not texture then return end
	local size = B.size * 66 / 36
	texture:SetWidth(size)
	texture:SetHeight(size)
	texture:ClearAllPoints()
	texture:SetPoint("CENTER", button, "CENTER", 0, 0)
end

local function fit(button, i, row)
	button:SetWidth(B.size)
	button:SetHeight(B.size)
	if i > 1 then
		button:ClearAllPoints()
		if row[2] then
			button:SetPoint("TOP", _G[row[1] .. (i - 1)], "BOTTOM", 0, -B.gap)
		else
			button:SetPoint("LEFT", _G[row[1] .. (i - 1)], "RIGHT", B.gap, 0)
		end
	end
	B.Border(button)
	whole(button)
	if row[1] ~= "ActionButton" and row[1] ~= "BonusActionButton" then ground(button) end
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
	B.Each(fit)
	-- the page arrows and their number, in the middle of their part of the bar
	if ActionBarUpButton then
		ActionBarUpButton:ClearAllPoints()
		ActionBarUpButton:SetPoint("CENTER", MainMenuBarArtFrame, "TOPLEFT", 527, -22)
		ActionBarDownButton:ClearAllPoints()
		ActionBarDownButton:SetPoint("CENTER", MainMenuBarArtFrame, "TOPLEFT", 527, -42)
		MainMenuBarPageNumber:ClearAllPoints()
		MainMenuBarPageNumber:SetPoint("CENTER", MainMenuBarArtFrame, "TOPLEFT", 542, -32)
	end
	-- as high as its buttons: the pet bar rests on it
	ShapeshiftBarFrame:SetHeight(B.size + 3)
end
B.Apply()

-- the player's face inside the frame of its button, not over it
if MicroButtonPortrait then
	MicroButtonPortrait:SetWidth(15)
	MicroButtonPortrait:SetHeight(21)
	MicroButtonPortrait:ClearAllPoints()
	MicroButtonPortrait:SetPoint("TOP", CharacterMicroButton, "TOP", 0, -30)
end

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
