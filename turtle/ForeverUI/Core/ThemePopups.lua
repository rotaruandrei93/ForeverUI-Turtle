ForeverUI_File(function() setfenv(1, ForeverUI_Env)
-- What a theme (Skin.lua) does to the client's small windows: questions, the splitter of stacks, the group
-- finder's checks, the tips; and to the buttons their XML gives them, which no function here ever sees.

local ForeverUI = ForeverUI or {}
_G.ForeverUI = ForeverUI

local W, Skin = ForeverUI.ThemeWindows, ForeverUI.Skin

-- everything in these can have buttons of the client's
local WINDOWS = {}
for name in string.gmatch([[StackSplitFrame CoinPickupFrame TutorialFrame LFTRoleCheckFrame LFTGroupReadyFrame LFTGroupReadyStatusFrame
	OptionsFrame SoundOptionsFrame UIOptionsFrame KeyBindingFrame HelpFrame GuildBankFrame GuildInfoFrame GuildMemberDetailFrame
	GuildControlPopupFrame GuildEventLogFrame RaidInfoFrame ReputationDetailFrame CharacterFrame WorldStateScoreFrame ScriptErrors
	NewTransmogAlertFrame ReadyCheckFrame PetRenamePopup ItemTextFrame MacroPopupFrame QuestTimerFrame GMSurveyFrame]], "%S+") do WINDOWS[_len(WINDOWS) + 1] = name end

-- an edge over the one they have: how wide, and how far inside its line runs
local EDGES = {
	LFTRoleCheckFrame = { 28, 5 }, LFTGroupReadyFrame = { 28, 5 }, LFTGroupReadyStatusFrame = { 28, 5 }, QuestTimerFrame = { 28, 5 },
	GuildInfoFrame = { 28, 5 }, GuildMemberDetailFrame = { 28, 5 }, RaidInfoFrame = { 28, 5 }, ReputationDetailFrame = { 28, 5 },
	ReadyCheckFrame = { 28, 5 }, PetRenamePopup = { 28, 5 }, TutorialFrame = { 22, 2.5 },
}
local CROSSES = { "LFTGroupReadyStatusFrameCloseButton", "GuildInfoCloseButton", "GuildMemberDetailCloseButton", "RaidInfoCloseButton", "ReputationDetailCloseButton" }
local BOXES = { "EditBox", "WideEditBox", "MoneyInputFrameGold", "MoneyInputFrameSilver", "MoneyInputFrameCopper" }

local used = false       -- a theme was on since the login: only then there is something to take back

local function buttonsIn(frame, depth)
	if frame:GetObjectType() == "Button" then Skin.Button(frame) end
	if depth == 0 then return end
	for _, child in ipairs({ frame:GetChildren() }) do buttonsIn(child, depth - 1) end
end

local edges, inputs = {}, {}
-- (a window that comes to the front does not always take along what was made for it later)
local function above(o, parent)
	local function level() o:SetFrameLevel(parent:GetFrameLevel() + 1) end
	_M.SetScript(o, "OnShow", level)
	level()
	return o
end
local function edge(name, on)
	local f, m = _G[name], EDGES[name]
	if not f or not on and not edges[f] then return end
	edges[f] = edges[f] or above(W.Edged(f), f)
	if on then W.Line(edges[f], f, f, m[1], m[2]) else edges[f]:Hide() end
end

-- where one types in a question: the client's rim gives way to a hollow with the theme's
local function input(box, on)
	local i = box and inputs[box]
	if not box or not on and not i then return end
	if not i then
		i = { old = {} }
		for _, r in ipairs({ _M.GetRegions(box) }) do
			local file = r:GetObjectType() == "Texture" and string.lower(r:GetTexture() or "") or ""
			if string.find(file, "chatinputborder", 1, true) or string.find(file, "common-input-border", 1, true) then
				i.old[_len(i.old) + 1] = r
				local name = string.lower(r:GetName() or "")
				if string.find(name, "left$") or string.find(file, "left$") then i.left = r
				elseif string.find(name, "right$") or string.find(file, "right$") then i.right = r end
			end
		end
		if not (i.left and i.right) then return end
		inputs[box] = i
		i.edge = above(W.Edged(box), box)
		i.ground = _M.CreateTexture(box, nil, "BACKGROUND")
		i.ground.foreverTheme = true
		_M.SetTexture(i.ground, 0.03, 0.03, 0.03, 0.9)
		-- (the chat's picture is 32 high, its line far inside)
		i.wide = string.find(string.lower(i.left:GetTexture() or ""), "chatinputborder", 1, true) and 1 or nil
		local inside = i.wide and 5 or 1
		i.ground:SetPoint("TOPLEFT", i.left, "TOPLEFT", inside, -inside)
		i.ground:SetPoint("BOTTOMRIGHT", i.right, "BOTTOMRIGHT", -inside, inside)
	end
	for _, r in ipairs(i.old) do
		if on then r:Hide() else r:Show() end
	end
	if on then
		W.Line(i.edge, i.left, i.right, i.wide and 13 or 11, i.wide and 5 or 1.5)
		i.ground:Show()
	else
		i.edge:Hide()
		i.ground:Hide()
	end
end

-- inside the character window and the spellbook: small buttons, resistances, and the paper of the book
local BUTTONS = { "CharacterModelFrameRotateLeftButton", "CharacterModelFrameRotateRightButton", "PetModelFrameRotateLeftButton", "PetModelFrameRotateRightButton",
	"InspectModelRotateLeftButton", "InspectModelRotateRightButton", "ForeverUICharacterRightPaneToggle", "ForeverUISpellBookNextPage", "ForeverUISpellBookPrevPage" }
local PAPER = { wildwood = { 0.88, 0.97, 0.80 }, crypt = { 0.80, 0.88, 1 } }
local function insides()
	for _, name in ipairs(BUTTONS) do W.Over(_G[name], "chat-button") end
	for i = 1, 5 do
		W.Over(_G["MagicResFrame" .. i], "aura")
		W.Over(_G["PetMagicResFrame" .. i], "aura")
	end
	local pages, c = _G["ForeverUISpellBookPages"], PAPER[Skin.Which() or ""] or { 1, 1, 1 }
	for _, side in ipairs(pages and { "left", "right", "singlePage" } or {}) do
		if pages[side] then pages[side]:SetVertexColor(c[1], c[2], c[3]) end
	end
end

function W.Popups()
	local on = Skin.Has("window")
	if not on and not used then return end
	used = true
	for _, name in ipairs(WINDOWS) do
		if _G[name] then buttonsIn(_G[name], 5) end
	end
	for name in pairs(EDGES) do edge(name, on) end
	for _, name in ipairs(CROSSES) do W.Cross(_G[name], on) end
	for _, name in ipairs({ "StackSplitFrame", "CoinPickupFrame" }) do
		for _, r in ipairs(_G[name] and { _M.GetRegions(_G[name]) } or {}) do
			Skin.Client(r)
			-- (the theme's has its colors: the tone laid over the client's goes)
			if on and r.GetTexture and string.find(string.lower(r:GetTexture() or ""), "\\split", 1, true) then
				r.foreverTone = true
				_M.SetDesaturated(r, nil)
				r:SetVertexColor(1, 1, 1)
				ForeverUI.DarkMode.Now(r)
			elseif not on and r.foreverTone then
				-- (ShaguTweaks keeps the tone of the palette there)
				local c = _G["TOOLTIP_DEFAULT_COLOR"] or { r = 1, g = 1, b = 1 }
				_M.SetDesaturated(r, nil)
				r:SetVertexColor(c.r, c.g, c.b)
				r.foreverTone = nil
				ForeverUI.DarkMode.Now(r)
			end
		end
	end
	for i = 1, 4 do
		for _, part in ipairs(BOXES) do input(_G["StaticPopup" .. i .. part], on) end
	end
	insides()
	if ForeverUI.Dragons and ForeverUI.Dragons.Theme then ForeverUI.Dragons.Theme() end
end

-- windows that are loaded when they are first opened
local later = CreateFrame("Frame")
_M.RegisterEvent(later, "ADDON_LOADED")
_M.SetScript(later, "OnEvent", function(self) self:Show() end)
_M.SetScript(later, "OnUpdate", function(self)
	self:Hide()
	W.Popups()
end)
later:Hide()

-- the group finder's own checkboxes, and that of the tips: ours, which have a look in every theme
local function checks()
	local Sk = ForeverUI.Skins
	if not Sk or not Sk.Check then return end
	for i = 1, 3 do
		local c = _G["LFTRoleCheckFrameRole" .. i .. "CheckButton"]
		if c then Sk.Check(c) end
	end
	for _, name in ipairs({ "TutorialFrameCheckButton", "ReputationDetailAtWarCheckBox", "ReputationDetailInactiveCheckBox", "ReputationDetailMainScreenCheckBox" }) do
		if _G[name] then Sk.Check(_G[name]) end
	end
end
local first = CreateFrame("Frame")
_M.RegisterEvent(first, "PLAYER_ENTERING_WORLD")
_M.SetScript(first, "OnEvent", function(self)
	_M.UnregisterEvent(self, "PLAYER_ENTERING_WORLD")
	checks()
end)
end)
