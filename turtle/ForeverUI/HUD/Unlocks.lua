ForeverUI_File(function() setfenv(1, ForeverUI_Env)
-- What a level brings: the class trainer's offers, noted at each visit, are shown under the level-up
-- banner and in the chat once their level is reached. After DragonUI's levelupenhance.lua; its list
-- is made of 3.3.5's data, here the trainer of this very realm tells.

local ForeverUI = ForeverUI or {}
_G.ForeverUI = ForeverUI

local R, X, K, D = ForeverUI.More, ForeverUI.Extras, ForeverUI.Kit, ForeverUI.PanelTexts
local FX = ForeverUI.Effects
local U = {}
ForeverUI.Unlocks = U

local MOST = 8

-- "name|rank" -> { level, icon }
local function noted()
	local db = X.DB()
	local _, class = UnitClass("player")
	db.unlocks = db.unlocks or {}
	db.unlocks[class or "?"] = db.unlocks[class or "?"] or {}
	return db.unlocks[class or "?"]
end

function U.Note()
	if IsTradeskillTrainer and IsTradeskillTrainer() then return end
	local list = noted()
	for i = 1, GetNumTrainerServices() or 0 do
		local name, rank, kind = GetTrainerServiceInfo(i)
		if name and kind ~= "header" then
			local level = GetTrainerServiceLevelReq(i)
			if level and level > 1 then list[name .. "|" .. (rank or "")] = { level, GetTrainerServiceIcon(i) } end
		end
	end
end

local function known(name, rank)
	local i = 1
	while true do
		local n, r = GetSpellName(i, "spell")
		if not n then return false end
		if n == name and (r == rank or rank == "") then return true end
		i = i + 1
	end
end

-- those of the levels after `from`, up to `to`: { name, rank, icon }
function U.At(from, to)
	local found = {}
	for key, o in pairs(noted()) do
		if o[1] > from and o[1] <= to then
			local _, _, name, rank = string.find(key, "^(.-)|(.*)$")
			if name and not known(name, rank) then found[_len(found) + 1] = { name = name, rank = rank, icon = o[2] } end
		end
	end
	table.sort(found, function(a, b) return a.name < b.name end)
	return found
end

local rows, holder = {}, nil
local function show(found)
	if not holder then
		holder = CreateFrame("Frame", nil, FX.banner)
		K.Size(holder, 10)
		holder:SetPoint("TOP", FX.banner, "BOTTOM", 0, -6)
	end
	-- in two columns once there are many
	local n = math.min(_len(found), MOST)
	local columns = n > 4 and 2 or 1
	for i = 1, n do
		local r = rows[i]
		if not r then
			r = CreateFrame("Frame", nil, holder)
			K.Size(r, 190, 24)
			r.icon = _M.CreateTexture(r, nil, "ARTWORK")
			K.Size(r.icon, 20)
			r.icon:SetPoint("LEFT", r, "LEFT", 0, 0)
			r.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
			r.text = K.Text(r, 12, K.color.gold, "LEFT", "OVERLAY")
			r.text:SetPoint("LEFT", r.icon, "RIGHT", 6, 0)
			r.text:SetWidth(164)
			r.text:SetHeight(13)
			r.text:SetShadowOffset(1, -1)
			r.text:SetShadowColor(0, 0, 0, 1)
			rows[i] = r
		end
		local o = found[i]
		_M.SetTexture(r.icon, o.icon or "Interface\\Icons\\INV_Misc_QuestionMark")
		r.text:SetText(o.name .. (o.rank ~= "" and " |cffb0b0b0" .. o.rank .. "|r" or ""))
		local column, line = math.mod(i - 1, columns), math.floor((i - 1) / columns)
		r:ClearAllPoints()
		r:SetPoint("TOPLEFT", holder, "TOP", (column - columns / 2) * 196, -line * 26)
		r:Show()
	end
	for i = n + 1, _len(rows) do rows[i]:Hide() end
	if n > 0 then
		holder:Show()
		if FX.banner.left then FX.banner.left = FX.banner.left + 3 end
	else
		holder:Hide()
	end
end

local last = UnitLevel("player")
function U.Reached(level)
	local found = level > last and U.At(last, level) or {}
	last = level
	if FX.banner and FX.banner:IsShown() then show(R.Get("unlockBanner") and found or {}) end
	if _len(found) > 0 and R.Get("unlockChat") then
		local names = {}
		for i, o in ipairs(found) do names[i] = "|cff71d5ff" .. o.name .. "|r" .. (o.rank ~= "" and " (" .. o.rank .. ")" or "") end
		DEFAULT_CHAT_FRAME:AddMessage("|cffffd100ForeverUI|r: " .. string.format(D["Your trainer has something new: %s"], table.concat(names, ", ")), 1, 1, 1)
	end
end

local events = CreateFrame("Frame")
for _, e in ipairs({ "TRAINER_SHOW", "TRAINER_UPDATE", "PLAYER_LEVEL_UP", "PLAYER_ENTERING_WORLD" }) do _M.RegisterEvent(events, e) end
_M.SetScript(events, "OnEvent", function(self, event, level)
	if event == "PLAYER_LEVEL_UP" then
		-- after the banner of the same moment
		self.level = level or UnitLevel("player")
		_M.SetScript(self, "OnUpdate", function(me)
			_M.SetScript(me, "OnUpdate", nil)
			U.Reached(me.level)
		end)
	elseif event == "PLAYER_ENTERING_WORLD" then
		last = UnitLevel("player")
	else
		U.Note()
	end
end)

R.Add("enhancements", D["Level-Up"], nil, {
	{ "check", "unlockBanner", D["New Spells under the Banner"], D["What your class trainer offers at the new level. ForeverUI learns the list when you visit the trainer."], true,
		usable = function() return not X.DB().noLevelUp end },
	{ "check", "unlockChat", D["New Spells in the Chat"], nil, true },
})
end)
