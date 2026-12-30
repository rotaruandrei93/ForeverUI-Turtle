ForeverUI_File(function() setfenv(1, ForeverUI_Env)
-- Rogues: the chosen poisons put on the weapons, with /poison or on their own when one has worn off.
-- DragonUI's "Rogue Poisons" asks its realm to do it; here the client does, as on a right click.

local ForeverUI = ForeverUI or {}
_G.ForeverUI = ForeverUI

local R, X, D = ForeverUI.More, ForeverUI.Extras, ForeverUI.PanelTexts
local _, class = UnitClass("player")
if class ~= "ROGUE" then return end
local G = {}
ForeverUI.Poisons = G

-- items by kind, the weakest first
local KINDS = {
	instant = { 6947, 6949, 6950, 8926, 8927, 8928 }, deadly = { 2892, 2893, 8984, 8985, 20844 }, crippling = { 3775, 3776 },
	mind = { 5237, 6951, 9186 }, wound = { 10918, 10920, 10921, 10922 },
}
local NAMES = { instant = D["Instant Poison"], deadly = D["Deadly Poison"], crippling = D["Crippling Poison"], mind = D["Mind-numbing Poison"], wound = D["Wound Poison"] }
local HANDS = { { 16, "poisonMain" }, { 17, "poisonOff" } }

local function say(text) DEFAULT_CHAT_FRAME:AddMessage("|cffffd100ForeverUI|r: " .. text, 1, 1, 1) end

-- bag, slot of the best of a kind that this level may use
local function find(kind)
	local rank, level = {}, UnitLevel("player")
	for i, id in ipairs(KINDS[kind] or {}) do rank[id] = i end
	local best, bag, slot = 0, nil, nil
	for b = 0, 4 do
		for s = 1, GetContainerNumSlots(b) do
			local id = X.ItemID(GetContainerItemLink(b, s))
			local r = id and rank[id]
			if r and r > best then
				local _, _, _, _, needs = GetItemInfo(id)
				if not needs or needs <= level then best, bag, slot = r, b, s end
			end
		end
	end
	return bag, slot
end

-- the first hand without anything on it that has a poison chosen
local function bare()
	local main, _, _, off = GetWeaponEnchantInfo()
	for i, hand in ipairs(HANDS) do
		local has = i == 1 and main or i == 2 and off
		if R.Get(hand[2]) ~= "none" and not has and GetInventoryItemLink("player", hand[1]) and (i == 1 or not OffhandHasWeapon or OffhandHasWeapon()) then
			return hand[1], R.Get(hand[2])
		end
	end
end

-- a click on an item means something else in these
local function busy()
	if UnitAffectingCombat("player") or UnitIsDeadOrGhost("player") or UnitOnTaxi("player") or SpellIsTargeting() or CursorHasItem() then return true end
	for _, name in ipairs({ "MerchantFrame", "BankFrame", "GuildBankFrame", "MailFrame", "SendMailFrame", "TradeFrame", "AuctionFrame", "CastingBarFrame" }) do
		local f = _G[name]
		if f and f:IsVisible() then return true end
	end
	local _, _, hidden = GetShapeshiftFormInfo(1)
	return hidden and true or false
end

local told
function G.Apply(asked)
	if busy() then return end
	local hand, kind = bare()
	if not hand then
		if asked then say(D["Your weapons have what you chose."]) end
		return
	end
	local bag, slot = find(kind)
	if not bag then
		-- once, not every few seconds
		if asked or told ~= kind then say(string.format(D["No %s in your bags."], NAMES[kind])) end
		told = kind
		return
	end
	told = nil
	UseContainerItem(bag, slot)
	if SpellIsTargeting() then PickupInventoryItem(hand) end
	return true
end

local x, y, wait = 0, 0, 0
X.Every(1, function()
	wait = wait - 1
	if wait > 0 then return end
	local inside = IsInInstance and IsInInstance()
	if not (inside and R.Get("poisonInside") or not inside and R.Get("poisonOutside")) then return end
	-- standing still for a second: walking would stop it
	local a, b = GetPlayerMapPosition("player")
	local still = a == x and b == y
	x, y = a, b
	if still and not busy() then
		if G.Apply() then wait = 5 else wait = 3 end
	end
end)

_G["SLASH_FOREVERUIPOISON1"] = "/poison"
_G["SLASH_FOREVERUIPOISON2"] = "/poisons"
SlashCmdList["FOREVERUIPOISON"] = function() G.Apply(true) end

local choice = { { "none", D["None"] } }
for _, kind in ipairs({ "instant", "deadly", "crippling", "mind", "wound" }) do choice[_len(choice) + 1] = { kind, NAMES[kind] } end
local function chosen() return R.Get("poisonMain") ~= "none" or R.Get("poisonOff") ~= "none" end
R.Add("enhancements", D["Rogue Poisons"], function() told = nil end, {
	{ "choice", "poisonMain", D["Main Hand"], D["The best one in your bags is taken. /poison puts it on, once for each weapon."], "none", choice },
	{ "choice", "poisonOff", D["Off Hand"], nil, "none", choice },
	{ "check", "poisonInside", D["Automatic in Dungeons and Raids"], D["When a poison has worn off, out of combat, not in stealth and standing still."], false, usable = chosen },
	{ "check", "poisonOutside", D["Automatic Everywhere Else"], nil, false, usable = chosen },
})
end)
