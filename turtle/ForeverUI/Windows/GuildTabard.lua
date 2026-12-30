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
	local _, _, background, design, color = string.find(text or "", "(%d+):(%d+):(%d+)")
	if not background then return nil end
	local ground, tint = colors.background[tonumber(background)], colors.emblem[tonumber(color)]
	if not (ground and tint) then return nil end
	return ground, tonumber(design), tint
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
end)
