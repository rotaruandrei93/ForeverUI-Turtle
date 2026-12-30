ForeverUI_File(function() setfenv(1, ForeverUI_Env)
-- The names of the channels before a line of chat: [4], [World] or [4. World]. Chat Tweaks cuts the
-- client's own words down too ([G], [From]): with names they are whole ([Guild], [Whisper]).
local R, D = ForeverUI.More, ForeverUI.PanelTexts

local function mode() return R.Get("chatNames") end

-- what Chat Tweaks and other addons cut the client's words down to
local LETTERS = { G = "GUILD", O = "OFFICER", P = "PARTY", R = "RAID", RL = "RAID_LEADER", RW = "RAID_WARNING", BG = "BATTLEGROUND",
	BL = "BATTLEGROUND_LEADER", H = "HARDCORE", S = "SAY", Y = "YELL" }
local ENGLISH = { GUILD = "Guild", OFFICER = "Officer", PARTY = "Party", RAID = "Raid", RAID_LEADER = "Raid Leader", RAID_WARNING = "Raid Warning",
	BATTLEGROUND = "Battleground", BATTLEGROUND_LEADER = "Battleground Leader", HARDCORE = "Hardcore", SAY = "Say", YELL = "Yell" }
local function whisper() return _G["WHISPER"] or "Whisper" end

-- The client's own words as they were when it started: in its language
local WORDS = {}
for kind, english in pairs(ENGLISH) do
	local _, _, word = string.find(_G["CHAT_" .. kind .. "_GET"] or "", "^%[(.-)%]")
	WORDS[kind] = word and string.len(word) > 3 and word or _G["CHAT_MSG_" .. kind] or english
end

local function named(number, name)
	if not name then
		local _, full = GetChannelName(tonumber(number))
		name = full and string.gsub(full, "%s%-%s.*", "")
	end
	if not name or name == "" then return end
	-- joined as "world" it is still a name
	return string.gsub(name, "^%l", string.upper)
end

-- called for every line that goes into a chat window
local function header(text)
	if type(text) ~= "string" then return text end
	local how = mode()
	local link = string.find(text, "|Hplayer", 1, true)
	if not link or link < 2 then return text end
	local head, rest = string.sub(text, 1, link - 1), string.sub(text, link)
	if not string.find(head, "[", 1, true) then return text end
	if how == "number" then
		return string.gsub(head, "%[(%d+)%. [^%]]*%]", "[%1]") .. rest
	end
	local function label(number, name)
		local known = named(number, name)
		-- (Lua 5.0 takes a piece away for which nothing is returned)
		if not known then return "[" .. number .. (name and ". " .. name or "") .. "]" end
		name = known
		return how == "full" and "[" .. name .. "]" or "[" .. number .. ". " .. name .. "]"
	end
	local count
	head, count = string.gsub(head, "%[(%d+)%. ([^%]]*)%]", label)
	if count == 0 then head = string.gsub(head, "%[(%d%d?)%]", function(number) return label(number) end) end
	head = string.gsub(head, "%[(%u%u?)%]", function(letters)
		return "[" .. (letters == "W" and whisper() or LETTERS[letters] and WORDS[LETTERS[letters]] or letters) .. "]"
	end)
	return head .. rest
end
-- Chat Tweaks (shagutweaks/mods/chat-tweaks.lua) sends its lines through this
_G["ForeverUI_ChatHeader"] = header

-- The client builds a line from these: with whole names they are ours, else what they were
local before, ready
local function strings()
	-- not before the modules have written theirs, which is what to go back to
	if not ready then return end
	local full = mode() ~= "number"
	if before and not full then
		for name, own in pairs(before) do _G[name] = own end
		before = nil
	elseif full then
		before = before or {}
		local function set(name, value)
			if _G[name] == value or type(_G[name]) ~= "string" then return end
			before[name] = before[name] or _G[name]
			_G[name] = value
		end
		set("CHAT_WHISPER_GET", "[" .. whisper() .. "] %s: ")
		set("CHAT_WHISPER_INFORM_GET", "[" .. D["Whisper to"] .. "] %s: ")
		for kind, word in pairs(WORDS) do set("CHAT_" .. kind .. "_GET", "[" .. word .. "] %s: ") end
	end
end

R.Add("chat", D["Chat"], strings, {
	{ "choice", "chatNames", D["Channel Names"], D["What stands before a line of chat. With names it is also [Guild] and [Whisper] instead of [G] and [From]."], "number",
		{ { "number", D["Short: [4] [G]"] }, { "full", D["Full: [World] [Guild]"] }, { "both", D["Full with Number: [4. World]"] } } },
})

local watcher = CreateFrame("Frame")
_M.RegisterEvent(watcher, "PLAYER_ENTERING_WORLD")
_M.SetScript(watcher, "OnEvent", function(self)
	_M.UnregisterAllEvents(self)
	-- a moment later: other addons write the strings and wrap the windows on the same event
	self.wait, ready = 1, true
	strings()
	_M.SetScript(self, "OnUpdate", function(self, elapsed)
		self.wait = self.wait - elapsed
		if self.wait > 0 then return end
		_M.SetScript(self, "OnUpdate", nil)
		strings()
		for i = 1, NUM_CHAT_WINDOWS do
			local f = _G["ChatFrame" .. i]
			-- without Chat Tweaks the numbers were never cut: there "number" leaves the line alone
			if f and not f.ShaguTweaksChatTweaksHooked then
				local add = f.AddMessage
				f.AddMessage = function(frame, text, a1, a2, a3, a4, a5)
					return add(frame, mode() ~= "number" and header(text) or text, a1, a2, a3, a4, a5)
				end
			end
		end
	end)
end)
end)
