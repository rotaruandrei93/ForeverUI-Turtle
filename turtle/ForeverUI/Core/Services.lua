ForeverUI_File(function() setfenv(1, ForeverUI_Env)
-- Small things done for the player: repairs at a merchant, invitations of friends and guild mates,
-- the arrow on what can be bought back, /tt. After DragonUI's merchant parts and autoaccept.lua.

local ForeverUI = ForeverUI or {}
_G.ForeverUI = ForeverUI

local S = {}
ForeverUI.Services = S

local X, T = ForeverUI.Extras, ForeverUI.OptionsTexts
local db = X.DB

local function say(text) DEFAULT_CHAT_FRAME:AddMessage("|cffffd100ForeverUI|r: " .. text, 1, 1, 1) end

-- ------------------------------------------------------------------- Repairs

function S.Repair()
	if not db().autoRepair or not CanMerchantRepair() then return end
	local cost, needed = GetRepairAllCost()
	if not needed or not cost or cost <= 0 then return end
	if cost > GetMoney() then
		say(string.format(T.repairPoor, X.Money(cost)))
		return
	end
	RepairAllItems()
	say(string.format(T.repaired, X.Money(cost)))
end

-- ------------------------------------------------------------------- Invitations

local function friend(name)
	for i = 1, GetNumFriends() or 0 do
		if GetFriendInfo(i) == name then return true end
	end
	return false
end
local function guildmate(name)
	if not IsInGuild() then return false end
	for i = 1, GetNumGuildMembers(true) or 0 do
		if GetGuildRosterInfo(i) == name then return true end
	end
	return false
end

function S.Invited(name)
	if not name then return end
	if not ((db().acceptFriends and friend(name)) or (db().acceptGuild and guildmate(name))) then return end
	AcceptGroup()
	-- closing the question otherwise declines
	local dialog = StaticPopupDialogs["PARTY_INVITE"]
	if dialog then dialog.inviteAccepted = 1 end
	StaticPopup_Hide("PARTY_INVITE")
	say(string.format(T.accepted, name))
end

-- the lists come from the server only when asked
function S.Ask()
	if db().acceptFriends then ShowFriends() end
	if db().acceptGuild and IsInGuild() then GuildRoster() end
end

local watcher = CreateFrame("Frame")
_M.RegisterEvent(watcher, "MERCHANT_SHOW")
_M.RegisterEvent(watcher, "PARTY_INVITE_REQUEST")
_M.SetScript(watcher, "OnEvent", function(self, event, name)
	if event == "MERCHANT_SHOW" then
		S.Repair()
		return
	end
	-- a frame later: the client's question must be there to be answered
	_M.SetScript(self, "OnUpdate", function()
		_M.SetScript(self, "OnUpdate", nil)
		S.Invited(name)
	end)
end)
X.Late(S.Ask)

-- ------------------------------------------------------------------- The arrow

local slot = _G["MerchantBuyBackItemItemButton"]
if slot then
	local over = CreateFrame("Frame", nil, slot)
	over:SetAllPoints(slot)
	over:SetFrameLevel(slot:GetFrameLevel() + 3)
	local arrow = _M.CreateTexture(over, nil, "ARTWORK")
	ForeverUI.SetAtlas(arrow, "common-icon-undo", true)
	arrow:SetWidth(20)
	arrow:SetHeight(20)
	arrow:SetPoint("CENTER", over, "CENTER", 0, -1)
	S.arrow = over
	local function update() X.Shown(over, (GetNumBuybackItems() or 0) > 0) end
	hooksecurefunc("MerchantFrame_Update", update)
	update()
end

-- ------------------------------------------------------------------- /tt: a whisper to the target

if not SlashCmdList["TELLTARGET"] and not SlashCmdList["TT"] then
	_G["SLASH_FOREVERUITT1"] = "/tt"
	SlashCmdList["FOREVERUITT"] = function(text)
		if text and text ~= "" and UnitIsPlayer("target") and not UnitIsUnit("target", "player") then
			SendChatMessage(text, "WHISPER", nil, UnitName("target"))
		end
	end
end
end)
