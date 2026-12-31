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
	mounts = { open = function() return shown("ForeverUIMounts") end },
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
-- The windows drawn for WoW Forever's large screens are a fifth smaller than the rest of the
-- interface; those as narrow as the client's own, and what other addons open, keep its size.
-- (not the auction house: its lists are written small already.)
-- On top of that, everyone can choose. The three that WindowStack fits to the screen take the size from there.
local LARGE = 0.8
local BASE = { CharacterFrame = LARGE, InspectFrame = LARGE, TradeSkillFrame = LARGE, BankFrame = LARGE, ForeverUIProfessionsBook = LARGE }
local SIZED = { "FriendsFrame", "CharacterFrame", "InspectFrame", "TradeSkillFrame", "GuildBankFrame", "LFTFrame", "ForeverUIProfessionsBook" }
for _, name in ipairs(waiting) do SIZED[_len(SIZED) + 1] = name end
-- these are not windows of the game world: only kept inside the screen
local FITTED = { OptionsFrame = true, GameMenuFrame = true }
for name in pairs(FITTED) do SIZED[_len(SIZED) + 1] = name end
local sized = {}
local function chosen(name)
	return R.Get("windowSize") / 100 * (name == "BankFrame" and (R.Get("bankSize") or 100) / 100 or 1)
end
local function resize(name)
	local f = _G[name]
	if not f then return end
	if not sized[name] then
		local info = UIPanelWindows and UIPanelWindows[name]
		sized[name] = { f:GetScale() * (BASE[name] or 1), type(info) == "table" and (info.width or _M.GetWidth(f)) or nil }
	end
	-- never larger than the screen
	local W, H = ForeverUI.Scale.Size()
	-- (the client hangs those at the left 104 of their own units below its top)
	local info = UIPanelWindows and UIPanelWindows[name]
	local above = type(info) == "table" and info.area ~= "center" and name ~= "BankFrame" and 104 or 20
	local k = math.min(sized[name][1] * (FITTED[name] and 1 or chosen(name)), H / math.max(1, _M.GetHeight(f) + above),
		(W - 20) / math.max(1, _M.GetWidth(f)))
	if math.abs(f:GetScale() - k) > 0.001 then
		f:SetScale(k)
		ForeverUI.WindowLetters = true
	end
	-- the client keeps this much room for it beside another window
	if f.foreverRoom and type(info) == "table" then
		info.width = f.foreverRoom * k
	elseif sized[name][2] and (BASE[name] or k ~= sized[name][1]) then
		UIPanelWindows[name].width = sized[name][2] * (BASE[name] or 1) * k / sized[name][1]
	end
end
-- the bank grows and shrinks with its slots: what size it is meant to have, and whether it has the room
function ForeverUI.WindowWanted(name) return (BASE[name] or 1) * chosen(name) end
ForeverUI.WindowFit = resize
local function resizeAll()
	for _, name in ipairs(SIZED) do resize(name) end
	ForeverUI.WindowStack.size = LARGE * R.Get("windowSize") / 100
	ForeverUI.WindowStack.refit()
	ForeverUI.BagsScale(LARGE * R.Get("windowSize") / 100 * (R.Get("bagSize") or 100) / 100)
	if ForeverUI.Bank and BankFrame:IsShown() then ForeverUI.Bank.Layout() end
	local map = ForeverUI.WorldMap
	if map and map.window and map.window:IsShown() then WorldMapFrame:SetScale(map.Scale()) end
end
ForeverUI.WindowSize = resizeAll

-- The client keeps the width it measured for a text when the size of its window changes, and then
-- cuts off or wraps the last letters. Written again, a text is measured again.
local function rewrite(frame, depth)
	local kind = frame:GetObjectType()
	if kind == "EditBox" or kind == "SimpleHTML" or kind == "MessageFrame" or kind == "ScrollingMessageFrame" then return end
	local label = kind == "Button" and frame.GetFontString and frame:GetFontString()
	for _, r in ipairs({ _M.GetRegions(frame) }) do
		if r:GetObjectType() == "FontString" then
			local text = r:GetText()
			if text and text ~= "" then
				r:SetText("")
				r:SetText(text)
			end
			-- the label in the middle of a button has the whole button, and a little more
			if label and r == label and _M.GetNumPoints(r) <= 1 and (_M.GetPoint(r, 1) or "CENTER") == "CENTER" then
				r:SetWidth(math.max(_M.GetWidth(frame), (r:GetStringWidth() or 0) + 12))
			end
		end
	end
	if depth > 0 then
		for _, child in ipairs({ frame:GetChildren() }) do rewrite(child, depth - 1) end
	end
end
local LETTERS = { "SpellBookFrame", "ForeverUITalentFrame", "ForeverUIProfessionsBook", "ForeverUIMounts" }
for _, name in ipairs(SIZED) do LETTERS[_len(LETTERS) + 1] = name end
local function letters()
	for _, name in ipairs(LETTERS) do
		local f = _G[name]
		if f and f:IsVisible() then
			local k = _M.GetEffectiveScale(f)
			if math.abs((f.foreverLetters or 0) - k) > 0.0001 then
				f.foreverLetters = k
				rewrite(f, 12)
			end
		end
	end
end

-- the client places its windows anew whenever one opens or closes
if type(UpdateUIPanelPositions) == "function" then
	hooksecurefunc("UpdateUIPanelPositions", function()
		for _, name in ipairs(movable) do reapply(name) end
	end)
end

local watcher = CreateFrame("Frame", nil, UIParent)
hooksecurefunc("ShowUIPanel", function() watcher.wait = 1 end)
_M.SetScript(watcher, "OnUpdate", function(self, elapsed)
	-- a window that opens is seen to at once, the rest ten times a second
	self.wait = (self.wait or 0) + elapsed
	self.passed = (self.passed or 0) + elapsed
	-- (the texts of one that changed its size at the next picture)
	if ForeverUI.WindowLetters then
		ForeverUI.WindowLetters = nil
		letters()
	end
	if self.wait < 0.1 then return end
	elapsed, self.wait, self.passed = self.passed, 0, 0
	local places = X.DB().positions
	if waiting[1] then wire() end
	letters()
	-- those that are only loaded when they are needed
	for _, name in ipairs(SIZED) do
		if not sized[name] and _G[name] then
			resize(name)
			ForeverUI.WindowStack.chain()
		end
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
