ForeverUI_File(function() setfenv(1, ForeverUI_Env)
-- The guild's tabard, for the banner and the portrait of the guild page. 1.12 has no function that
-- tells it, but the model of the tabard designer begins with the one the guild has: a small, unseen
-- one of it is asked for the names of its pictures (Background_<n>, Emblem_<design>_<color>).
-- What it said last is kept for each guild, for when it has not been told yet.

local ForeverUI = ForeverUI or {}
_G.ForeverUI = ForeverUI

local colors = ForeverUI.TabardColors
local model, probe, known, tries = nil, nil, nil, 0

local function store()
	ForeverUIDB = ForeverUIDB or {}
	ForeverUIDB.tabards = ForeverUIDB.tabards or {}
	return ForeverUIDB.tabards
end
local function key()
	local guild = IsInGuild() and GetGuildInfo("player")
	return guild and guild .. " - " .. (GetRealmName() or "")
end

-- the name of one of its pictures: some clients answer, others only put it on a texture
local function picture(m, name)
	local file
	if m[name .. "FileName"] then
		local ok, answer = pcall(m[name .. "FileName"], m)
		file = ok and answer or nil
	end
	if type(file) ~= "string" and m[name .. "Texture"] then
		_M.SetTexture(probe, "")
		pcall(m[name .. "Texture"], m, probe)
		file = probe:GetTexture()
	end
	return type(file) == "string" and file or ""
end

local function read(m)
	local _, _, background = string.find(picture(m, "GetUpperBackground"), "[Bb]ackground_(%d+)")
	local _, _, design, color = string.find(picture(m, "GetUpperEmblem"), "[Ee]mblem_(%d+)_(%d+)")
	if not (background and design) then return nil end
	return background .. ":" .. design .. ":" .. color
end

local function ask()
	if not model then
		local ok, m = pcall(CreateFrame, "TabardModel", nil, UIParent)
		if not ok or not m then return nil end
		model = m
		m:SetWidth(1)
		m:SetHeight(1)
		m:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", 0, 0)
		m:SetAlpha(0)
		probe = _M.CreateTexture(m, nil, "BACKGROUND")
		probe:SetAlpha(0)
	end
	model:Show()
	pcall(model.SetUnit, model, "player")
	pcall(model.InitializeTabardColors, model)
	local first = read(model)
	-- a guild without a tabard is offered another one each time
	pcall(model.InitializeTabardColors, model)
	local second = read(model)
	model:Hide()
	return first == second and first or nil
end

local function told(text)
	local _, _, background, design, color = string.find(text or "", "(%d+):(%d+):(%d+)")
	if not background then return nil end
	local ground, tint = colors.background[tonumber(background)], colors.emblem[tonumber(color)]
	if not (ground and tint) then return nil end
	return ground, tonumber(design), tint
end

-- colors of the ground, number of the emblem, color of the emblem; nil when unknown
function ForeverUI.GuildTabard()
	local k = key()
	if not k then return nil end
	if not (known and known[1] == k) then
		-- the server tells it a little after the login: a few times, then what was seen before
		local now = tries < 12 and ask() or nil
		tries = tries + 1
		if now then
			store()[k] = now
			known = { k, now }
		end
	end
	local text = known and known[1] == k and known[2] or store()[k]
	return told(text)
end

-- at the designer the guild's own comes first; after saving it is another one
local watcher = CreateFrame("Frame")
for _, event in ipairs({ "OPEN_TABARD_FRAME", "CLOSE_TABARD_FRAME", "PLAYER_GUILD_UPDATE", "GUILDTABARD_UPDATE" }) do pcall(watcher.RegisterEvent, watcher, event) end
local wait
_M.SetScript(watcher, "OnEvent", function(self, event)
	known, tries = nil, 0
	if event == "OPEN_TABARD_FRAME" and _G["TabardModel"] and key() then
		local text = _G["TabardModel"]:IsShown() and probe and read(_G["TabardModel"])
		if text then store()[key()] = text end
	end
end)
_M.SetScript(watcher, "OnUpdate", function(self, elapsed)
	wait = (wait or 0) + elapsed
	if wait < 1 then return end
	wait = 0
	local G = ForeverUI.Guild
	if G and G.entry and G.entry:IsVisible() and not known and tries < 12 then G.updateTabard() end
end)

-- The designer: the client lays the emblem beside the character in four pieces, of which it draws the lower ones
-- only, partly outside of the window. One banner in their place, as it will look on the guild page.
local SHEET = "Interface\\AddOns\\ForeverUI\\art\\guildframe\\guildemblemslg_01"
local shown
local function preview()
	local f, m = _G["TabardFrame"], _G["TabardModel"]
	if not f or not m then return end
	for _, part in ipairs({ "TopLeft", "TopRight", "BottomLeft", "BottomRight" }) do
		if _G["TabardFrameEmblem" .. part] then _G["TabardFrameEmblem" .. part]:Hide() end
	end
	if not shown then
		shown = CreateFrame("Frame", "ForeverUITabardPreview", f)
		shown:SetWidth(116)
		shown:SetHeight(114)
		shown:SetPoint("CENTER", f, "TOPLEFT", 243, -166)
		local function part(layer)
			local t = _M.CreateTexture(shown, nil, layer)
			t:SetAllPoints(shown)
			return t
		end
		shown.ground, shown.edge = part("BORDER"), part("OVERLAY")
		ForeverUI.SetAtlas(shown.ground, "communities-guildbanner-background", true)
		ForeverUI.SetAtlas(shown.edge, "communities-guildbanner-border", true)
		-- The client tells nobody which border a tabard has: a plain line, no white one that would look
		-- like an answer to the arrows, and where to see it
		shown.edge:SetVertexColor(0.42, 0.34, 0.22)
		local note = _M.CreateFontString(shown, nil, "OVERLAY", "GameFontDisableSmall")
		note:SetPoint("TOP", shown, "BOTTOM", 0, 16)
		note:SetWidth(150)
		note:SetText(ForeverUI.PanelTexts["Border: shown on the character"])
		shown.emblem = _M.CreateTexture(shown, nil, "ARTWORK")
		_M.SetTexture(shown.emblem, SHEET)
		shown.emblem:SetWidth(80)
		shown.emblem:SetHeight(94)
		shown.emblem:SetPoint("CENTER", shown, "CENTER", 0, 12)
		if not probe then
			probe = _M.CreateTexture(shown, nil, "BACKGROUND")
			probe:SetAlpha(0)
		end
	end
	local ground, design, tint = told(read(m))
	if not ground then
		shown:SetAlpha(0)
		return
	end
	shown:SetAlpha(1)
	shown.ground:SetVertexColor(ground[1], ground[2], ground[3])
	local x, y = math.mod(design, 16) / 16, math.floor(design / 16) / 16
	shown.emblem:SetTexCoord(x, x + 1 / 16, y, y + 1 / 16)
	shown.emblem:SetVertexColor(tint[1], tint[2], tint[3])
end
if _G["TabardFrame"] then
	hooksecurefunc("TabardFrame_UpdateTextures", preview)
	-- When the client loads the figure again (something about it changed) it wears the guild's old tabard, not
	-- the one being designed. One step on and back puts that on again; only once something was chosen.
	local model, chosen, anew = _G["TabardModel"], nil, 0
	for _, way in ipairs({ "Left", "Right" }) do
		if _G["TabardCustomization_" .. way] then hooksecurefunc("TabardCustomization_" .. way, function() chosen = true end) end
	end
	local load, start = model.SetUnit, model.InitializeTabardColors
	model.SetUnit = function(self, unit)
		load(self, unit)
		if chosen then anew = 2 end
	end
	model.InitializeTabardColors = function(self)
		start(self)
		chosen, anew = nil, 0
	end
	local function wear()
		if anew == 0 or not chosen then return end
		anew = anew - 1
		model:CycleVariation(5, 1)
		model:CycleVariation(5, -1)
	end
	-- (the model tells what it wears a moment after it is shown)
	local since = 0
	_M.HookScript(_G["TabardFrame"], "OnShow", function() since = 0 preview() end)
	_M.HookScript(_G["TabardFrame"], "OnUpdate", function()
		since = since + arg1
		-- (at once, and again when the figure had time to load)
		if anew == 2 then wear() end
		if since > 0.3 then
			since = 0
			wear()
			preview()
		end
	end)
end
end)
