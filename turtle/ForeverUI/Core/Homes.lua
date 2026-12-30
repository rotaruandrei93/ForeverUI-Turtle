ForeverUI_File(function() setfenv(1, ForeverUI_Env)
-- ForeverUI: a window that was dragged goes back to its own place once it is closed.
-- The place it was dropped at (ForeverUIDB.positions) is forgotten then, so that the client, or the
-- window itself, puts it where it belongs the next time. With the option off it stays as dragged.

local ForeverUI = ForeverUI or {}
_G.ForeverUI = ForeverUI

local X, R = ForeverUI.Extras, ForeverUI.More
local D = ForeverUI.PanelTexts

local function shown(name)
	local f = _G[name]
	return f and f:IsVisible()
end
-- by the key of the saved place: is it open, what puts it back beyond the client's own work, and how
-- long it has to be closed (from the book of professions to a craft there is a moment without a window)
local WINDOWS = {
	sheet = { open = function() return shown("CharacterFrame") end },
	inspection = { open = function() return shown("InspectFrame") end },
	talents = { open = function() return shown("ForeverUITalentFrame") end },
	spellbook = { open = function() return shown("SpellBookFrame") end },
	professions = { wait = 0.5, open = function() return shown("ForeverUIProfessionsBook") or shown("TradeSkillFrame") end },
	social = { open = function() return shown("FriendsFrame") end, home = function()
		local f = ForeverUI.Social and ForeverUI.Social.frame
		if not f then return end
		f:ClearAllPoints()
		f:SetPoint("TOPLEFT", FriendsFrame, "TOPLEFT", 0, 0)
	end },
}

-- windows whose place is not saved: they only stay where they are until the next login
local LOOSE = { "WorldMapFrame", "ForeverUIOptions" }
local homes = {}
local function remember(name)
	local f, list = _G[name], {}
	for i = 1, _M.GetNumPoints(f) do list[i] = { _M.GetPoint(f, i) } end
	homes[name] = list[1] and list or nil
	return homes[name]
end
local function put(f, home)
	f:ClearAllPoints()
	for _, p in ipairs(home) do f:SetPoint(p[1], p[2] or UIParent, p[3], p[4], p[5]) end
end

-- ------------------------------------------------------------------- Every other window of the client
-- Dragged by the title as the large ones are. Some are only loaded when they are first needed.
local waiting = { "DressUpFrame", "MerchantFrame", "MailFrame", "BankFrame", "AuctionFrame", "GossipFrame", "QuestFrame",
	"ItemTextFrame", "ClassTrainerFrame", "TaxiFrame", "PetStableFrame", "TradeFrame", "MacroFrame", "KeyBindingFrame",
	"QuestLogFrame", "CraftFrame", "TabardFrame", "GuildRegistrarFrame", "PetitionFrame", "BattlefieldFrame", "HelpFrame",
	"WorldStateScoreFrame" }
local movable = {}
local function reapply(name)
	local f, p = _G[name], (X.DB().positions or {})[name]
	if not p or not f:IsShown() then return end
	local k = _M.GetEffectiveScale(f) / _M.GetEffectiveScale(UIParent)
	f:ClearAllPoints()
	f:SetPoint("TOP", UIParent, "TOP", p.x / k, p.y / k)
end
local function wire()
	for i = _len(waiting), 1, -1 do
		local name = waiting[i]
		local f = _G[name]
		if f and f:IsVisible() then
			table.remove(waiting, i)
			local skin = f.foreverSkin
			local handle = skin and (skin.banner or skin.container)
			if not handle then
				-- a window in the client's own drawing: the title lies a little inside
				handle = CreateFrame("Frame", nil, f)
				handle:SetPoint("TOPLEFT", f, "TOPLEFT", 70, -8)
				handle:SetPoint("TOPRIGHT", f, "TOPRIGHT", -62, -8)
				handle:SetHeight(26)
				handle:SetFrameLevel(f:GetFrameLevel() + 3)
			end
			-- (the client places most of them itself, but not those in the middle of the screen)
			local home = remember(name)
			ForeverUI.WindowStack.makeMovable(f, handle, name)
			WINDOWS[name] = { open = function() return shown(name) end, home = home and function() put(f, home) end }
			movable[_len(movable) + 1] = name
		end
	end
end
-- ------------------------------------------------------------------- Size
-- Some windows of the newer clients are drawn for a larger screen than others: those of friends,
-- guild, guild bank and quests came out much smaller than the character's. On top of that, everyone can choose. The three
-- that WindowStack fits to the screen take the size from there.
local BASE = { FriendsFrame = 1.25, GuildBankFrame = 1.25, QuestLogFrame = 1.25, QuestFrame = 1.25, GossipFrame = 1.25 }
local SIZED = { "FriendsFrame", "CharacterFrame", "InspectFrame", "TradeSkillFrame", "GuildBankFrame" }
for _, name in ipairs(waiting) do SIZED[_len(SIZED) + 1] = name end
local sized = {}
local function resize(name)
	local f = _G[name]
	if not f then return end
	if not sized[name] then
		local info = UIPanelWindows and UIPanelWindows[name]
		sized[name] = { f:GetScale() * (BASE[name] or 1), type(info) == "table" and (info.width or _M.GetWidth(f)) or nil }
		-- the client keeps this much room for it beside another window
		if sized[name][2] and BASE[name] then info.width = sized[name][2] * BASE[name] + 16 end
	end
	local k = sized[name][1] * R.Get("windowSize") / 100
	-- never higher than the screen
	k = math.min(k, math.max(sized[name][1], (_M.GetHeight(UIParent) - 20) / math.max(1, _M.GetHeight(f))))
	if math.abs(f:GetScale() - k) > 0.001 then f:SetScale(k) end
end
local function resizeAll()
	for _, name in ipairs(SIZED) do resize(name) end
	ForeverUI.WindowStack.size = R.Get("windowSize") / 100
	ForeverUI.WindowStack.refit()
end
ForeverUI.WindowSize = resizeAll

-- the client places its windows anew whenever one opens or closes
if type(UpdateUIPanelPositions) == "function" then
	hooksecurefunc("UpdateUIPanelPositions", function()
		for _, name in ipairs(movable) do reapply(name) end
	end)
end

local watcher = CreateFrame("Frame", nil, UIParent)
_M.SetScript(watcher, "OnUpdate", function(self, elapsed)
	local places = X.DB().positions
	if waiting[1] then wire() end
	-- those that are only loaded when they are needed
	for _, name in ipairs(SIZED) do
		if not sized[name] and _G[name] then resize(name) end
	end
	if not R.Get("windowsHome") then return end
	for key, w in pairs(WINDOWS) do
		if w.open() then
			w.closed = 0
		elseif places and places[key] then
			w.closed = (w.closed or 0) + elapsed
			if w.closed >= (w.wait or 0) then
				places[key] = nil
				if w.home then w.home() end
			end
		end
	end
	for _, name in ipairs(LOOSE) do
		local home = homes[name]
		if home and home.open and not shown(name) then
			local f = _G[name]
			home.open = nil
			put(f, home)
			if f:IsMovable() and f.SetUserPlaced then f:SetUserPlaced(false) end
		elseif shown(name) then
			if not home then remember(name) end
			if homes[name] then homes[name].open = true end
		end
	end
end)
-- the small and the large map each have their own place
for _, name in ipairs({ "WorldMapFrame_Minimize", "WorldMapFrame_Maximize" }) do
	if _G[name] then hooksecurefunc(name, function() homes.WorldMapFrame = nil end) end
end

R.Add("enhancements", D["Windows"], resizeAll, {
	{ "slider", "windowSize", D["Window Size"], D["Of the character sheet, spellbook, talents, social and all other windows, on top of Interface Size."], 100, 60, 160, 5, "%" },
	{ "check", "windowsHome", D["Closed Windows Return to Their Place"], D["Windows can be dragged by their title. Once closed, they open at their usual place again. Turned off, they stay where they were dragged. The bags always do."], true },
})
end)
