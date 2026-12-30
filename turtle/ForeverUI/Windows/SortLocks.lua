ForeverUI_File(function() setfenv(1, ForeverUI_Env)
-- Slots the sort button leaves alone, and the end of the bags it sorts to. After DragonUI's bagsort.lua.

local ForeverUI = ForeverUI or {}
_G.ForeverUI = ForeverUI

local R, X, D = ForeverUI.More, ForeverUI.Extras, ForeverUI.PanelTexts
local L = {}
ForeverUI.SortLocks = L

-- each character has bags of its own
local function locks()
	local C = _G["ShaguTweaks_config"]
	if not C then
		C = {}
		_G["ShaguTweaks_config"] = C
	end
	C.SortLocks = C.SortLocks or {}
	return C.SortLocks
end
function L.Held(bag, slot) return R.Get("sortLock") ~= "none" and locks()[bag .. ":" .. slot] or false end
function L.Reversed() return R.Get("sortReverse") end

function L.Mark(button, bag, slot)
	local m, held = button.foreverLock, L.Held(bag, slot)
	if held and not m then
		m = CreateFrame("Frame", nil, button)
		m:SetWidth(16)
		m:SetHeight(16)
		m:SetPoint("TOPRIGHT", button, "TOPRIGHT", 1, 1)
		local t = _M.CreateTexture(m, nil, "OVERLAY")
		_M.SetTexture(t, X.SKIN .. "bag-lock")
		t:SetAllPoints(m)
		button.foreverLock = m
	end
	if m then
		m:SetFrameLevel(button:GetFrameLevel() + 4)
		X.Shown(m, held)
	end
end
local function bank()
	for i = 1, NUM_BANKGENERIC_SLOTS or 24 do
		local b = _G["BankFrameItem" .. i]
		if b then L.Mark(b, -1, b:GetID()) end
	end
end
local function paint()
	ForeverUI.BagExtras.Paint()
	bank()
end

local function chord(button)
	local way = R.Get("sortLock")
	if button ~= "LeftButton" or way == "none" or IsShiftKeyDown() or not IsAltKeyDown() then return false end
	return (IsControlKeyDown() and true or false) == (way == "ctrlalt")
end
local function toggle(bag, slot)
	local all, key = locks(), bag .. ":" .. slot
	all[key] = not all[key] or nil
	PlaySound("igMainMenuOptionCheckBoxOn")
	paint()
end
for name, bag in pairs({ ContainerFrameItemButton_OnClick = false, BankFrameItemButtonGeneric_OnClick = -1 }) do local bag = bag; local bag = bag
	local old = _G[name]
	if old then
		_G[name] = function(button, a, b)
			local slot = _G["this"]
			if chord(button) and slot and not CursorHasItem() then
				toggle(bag or slot:GetParent():GetID(), slot:GetID())
				return
			end
			return old(button, a, b)
		end
	end
end
local watcher = CreateFrame("Frame")
_M.RegisterEvent(watcher, "BANKFRAME_OPENED")
_M.SetScript(watcher, "OnEvent", bank)

local sort = _G["ForeverUIBagSortButton"]
if sort then
	for _, r in ipairs({ _M.GetRegions(sort) }) do r.foreverKeep = true end
	for _, get in ipairs({ "GetNormalTexture", "GetPushedTexture" }) do
		local r = sort[get](sort)
		if type(r) == "table" then r.foreverKeep = true end
	end
	_M.HookScript(sort, "OnEnter", function()
		local way = R.Get("sortLock")
		if way == "none" or not GameTooltip:IsOwned(sort) then return end
		GameTooltip:AddLine(way == "alt" and D["Alt + click a slot: sorting leaves it alone"] or D["Ctrl + Alt + click a slot: sorting leaves it alone"], 1, 1, 1)
		GameTooltip:Show()
	end)
end

R.Add("bags", D["Bag Sort"], paint, {
	{ "choice", "sortLock", D["Lock a Slot"], D["Sorting leaves locked slots alone. Click a slot this way to lock it, and again to free it."], "ctrlalt",
		{ { "ctrlalt", D["Ctrl + Alt + Click"] }, { "alt", D["Alt + Click"] }, { "none", D["Off"] } } },
	{ "check", "sortReverse", D["Sort to the Other End"], D["The free slots come first, the items last."], false },
	{ "button", function()
		local all = locks()
		for key in pairs(all) do all[key] = nil end
		paint()
	end, D["Free All Slots"], nil },
})
end)
