ForeverUI_File(function() setfenv(1, ForeverUI_Env)
-- The player's and the target's frame without a portrait: name, health and power in one slim plate,
-- with Forever's dragons around elite and rare targets. The client's bars and texts stay where they
-- are; only what sat around the portrait moves. Art and idea after DragonUI's compact frames.

local ForeverUI = ForeverUI or {}
_G.ForeverUI = ForeverUI

local P = {}
ForeverUI.Compact = P

local X = ForeverUI.Extras
local SKIN, db = X.SKIN, X.DB

-- the bars taller than the plate's wells
function P.Usable()
	local st = ForeverUI.Integrations.Tweaks()
	return not (st and _G["ShaguTweaks_config"][st.T["Unit Frame Big Health"]] == 1)
end
function P.On() return db().compact and P.Usable() and true or false end

-- the animated portrait is a model of its own over the client's picture (Tweaks: unitframes-classportrait.lua)
_G["ForeverUI_NoPortrait"] = function(frame) return (frame == PlayerFrame or frame == TargetFrame) and P.On() end

local homes = {}
-- region at this place while the plate is on, at its own otherwise
local function move(region, on, point, relative, relativePoint, x, y)
	if not region then return end
	if not homes[region] then
		if not on then return end
		local all = {}
		for i = 1, _M.GetNumPoints(region) do all[i] = { _M.GetPoint(region, i) } end
		homes[region] = all
	end
	region:ClearAllPoints()
	if on then
		region:SetPoint(point, relative, relativePoint, x, y)
	else
		for _, p in ipairs(homes[region]) do region:SetPoint(p[1], p[2], p[3], p[4], p[5]) end
	end
end
P.Move = move

local function plate(frame, x)
	local under = CreateFrame("Frame", nil, frame)
	under:SetFrameLevel(frame:GetFrameLevel())
	local back = _M.CreateTexture(under, nil, "BACKGROUND")
	_M.SetTexture(back, SKIN .. "compact-back")
	-- above the bars, below the texts of the client's texture frame
	local over = CreateFrame("Frame", nil, frame)
	over:SetFrameLevel(frame:GetFrameLevel() + 2)
	local rim = _M.CreateTexture(over, nil, "ARTWORK")
	_M.SetTexture(rim, ForeverUI.Skin.Art("compact-rim"))
	rim.foreverTheme = ForeverUI.Skin.Has("compact-rim")
	for _, t in ipairs({ back, rim }) do
		t:SetWidth(128)
		t:SetHeight(64)
		t:SetPoint("TOPLEFT", frame, "TOPLEFT", x - 4, -18)
	end
	under:Hide()
	over:Hide()
	return { under = under, over = over, rim = rim }
end

local mine, theirs
local dragon

-- which dragon a target has
local DRAGONS = {
	elite = { "gold", 143, 156, 71.5, 78, -50.5 },
	worldboss = { "goldwinged", 166, 156, 83, 78, -51.5 },
	rareelite = { "silverwinged", 170, 161, 85, 80.5, -54 },
	rare = { "silverwinged", 170, 161, 85, 80.5, -54 },
}
function P.Dragon()
	if not dragon then return end
	local d = P.On() and UnitExists("target") and DRAGONS[UnitClassification("target") or ""]
	if not d then
		dragon:Hide()
		return
	end
	_M.SetTexture(dragon, ForeverUI.Skin.Art("compact-" .. d[1]))
	dragon:SetVertexColor(1, 1, 1)
	ForeverUI.DarkMode.Now(dragon)
	dragon:SetTexCoord(0, d[2] / 256, 0, d[3] / 256)
	local k = 0.95
	dragon:SetWidth(d[4] * k)
	dragon:SetHeight(d[5] * k)
	dragon:ClearAllPoints()
	dragon:SetPoint("TOPLEFT", TargetFrame, "TOPLEFT", 126 + d[6] * k, -10)
	dragon:Show()
end

local function build()
	mine, theirs = plate(PlayerFrame, 106), plate(TargetFrame, 7)
	local wing = CreateFrame("Frame", nil, theirs.over)
	wing:SetFrameLevel(theirs.over:GetFrameLevel() + 1)
	dragon = _M.CreateTexture(wing, nil, "ARTWORK")
	dragon:Hide()
	-- resting and fighting: a light around the plate instead of around the portrait
	local light = _M.CreateTexture(mine.over, nil, "BACKGROUND")
	_M.SetTexture(light, SKIN .. "compact-status")
	light:SetBlendMode("ADD")
	light:SetWidth(128)
	light:SetHeight(64)
	light:SetPoint("TOPLEFT", PlayerFrame, "TOPLEFT", 102, -18)
	light:Hide()
	P.light = light
	hooksecurefunc("TargetFrame_CheckClassification", P.Dragon)
end

function P.Theme()
	if not mine then return end
	for _, p in ipairs({ mine, theirs }) do
		_M.SetTexture(p.rim, ForeverUI.Skin.Art("compact-rim"))
		p.rim:SetVertexColor(1, 1, 1)
		p.rim.foreverTheme = ForeverUI.Skin.Has("compact-rim")
		ForeverUI.DarkMode.Now(p.rim)
	end
	P.Dragon()
end

function P.Apply()
	local on = P.On()
	if not mine then
		if not on then return end
		build()
	end
	for _, p in ipairs({ mine, theirs }) do
		X.Shown(p.under, on)
		X.Shown(p.over, on)
	end
	for _, name in ipairs({ "PlayerPortrait", "PlayerFrameTexture", "PlayerFrameBackground",
		"TargetPortrait", "TargetFrameTexture", "TargetFrameBackground" }) do
		if _G[name] then X.Shown(_G[name], not on) end
	end
	local animate = _G["ShaguTweaks"] and _G["ShaguTweaks"].ApplyUnitFramePortrait
	if animate and _G["ShaguTweaks_config"].unitFramePortraitStyle == "animated" then
		animate(PlayerFrame)
		animate(TargetFrame)
	end
	local FX, U = ForeverUI.Effects, ForeverUI.UnitExtras
	-- the client's light sets ours; both follow the same event
	if FX.light then
		local texture = on and P.light or nil
		_M.SetTexture(FX.light, on and "" or SKIN .. "status")
		local client = PlayerStatusTexture
		P.alpha, P.color = P.alpha or client.SetAlpha, P.color or client.SetVertexColor
		client.SetAlpha = on and function(self, a) texture:SetAlpha(0.15 + 0.6 * a) end or P.alpha
		client.SetVertexColor = on and function(self, r, g, b) texture:SetVertexColor(r, g, b) end or P.color
	end
	move(PlayerLevelText, on, "RIGHT", PlayerFrame, "TOPLEFT", 221, -32)
	move(PlayerName, on, "CENTER", PlayerFrame, "TOPLEFT", 160, -32)
	move(PlayerAttackIcon, on, "CENTER", PlayerFrame, "TOPLEFT", 214, -32)
	move(PlayerLeaderIcon, on, "TOPLEFT", PlayerFrame, "TOPLEFT", 100, -8)
	move(PlayerMasterIcon, on, "TOPLEFT", PlayerFrame, "TOPLEFT", 118, -8)
	move(PlayerHitIndicator, on, "CENTER", PlayerFrame, "TOPLEFT", 165, -53)
	move(FX.rest, on, "CENTER", PlayerFrame, "TOPLEFT", 216, -14)
	move(TargetLevelText, on, "LEFT", TargetFrame, "TOPLEFT", 12, -32)
	move(TargetHighLevelTexture, on, "LEFT", TargetFrame, "TOPLEFT", 11, -32)
	move(TargetName, on, "CENTER", TargetFrame, "TOPLEFT", 70, -32)
	move(TargetRaidTargetIcon, on, "CENTER", TargetFrame, "TOPLEFT", 66, -18)
	move(TargetLeaderIcon, on, "TOPLEFT", TargetFrame, "TOPLEFT", 4, -8)
	move(_G["ForeverUICombo"], on, "CENTER", TargetFrame, "TOPLEFT", 98, -46)
	if U.badges.player then move(U.badges.player, on, "CENTER", PlayerFrame, "TOPLEFT", 90, -44) end
	if U.badges.target then move(U.badges.target, on, "CENTER", TargetFrame, "TOPLEFT", 150, -40) end
	P.Dragon()
	PlayerFrame_UpdateStatus()
end
hooksecurefunc("PlayerFrame_UpdateStatus", function()
	if P.light then X.Shown(P.light, P.On() and PlayerStatusTexture:IsShown()) end
end)

X.Late(P.Apply)
end)
