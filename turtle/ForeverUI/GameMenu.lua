ForeverUI_File(function() setfenv(1, ForeverUI_Env)
-- ForeverUI: the Esc menu (GameMenuFrame) in Camelot's style (MainMenuFrameTemplate: column
-- margins 48 top, 34 bottom, 28 sides; a section adds 20 above its first button).
-- The client's buttons stay, in their order: their clicks are secure (Logout, Quit) and a
-- button of ours would not be.

local ForeverUI = ForeverUI or {}
_G.ForeverUI = ForeverUI

local Tpl = ForeverUI.Templates

local M = {}
ForeverUI.GameMenu = M

-- smaller than the original (200 x 36 buttons, 48 / 34 / 28 margins): 1.12's menu is small, and
-- other addons add their buttons to it
local N = {
	top = 32, down = 22, side = 22,
	button = { 150, 25 },
	section = 10,
}

-- camelot GameFontNormalMed1: SystemFont_Med2 (FRIZQT 13), shadow (1, -1), yellow
local function headerFont()
	local f = CreateFont("ForeverUIGameMenuHeaderFont")
	_M.SetFontObject(f, SystemFont_Med2 or GameFontNormal)
	f:SetShadowOffset(1, -1)
	f:SetShadowColor(0, 0, 0)
	f:SetTextColor(1, 0.82, 0)
	return f
end

-- buttons, top to bottom; section: a gap above the button
local function ownEntries()
	return {
		{ _G["GameMenuButtonShop"] },
		{ GameMenuButtonOptions },
		{ GameMenuButtonSoundOptions },
		{ GameMenuButtonMacOptions },
		{ GameMenuButtonUIOptions },
		{ GameMenuButtonKeybindings },
		{ GameMenuButtonMacros },
		{ GameMenuButtonRatings },
		{ _G["GameMenuButtonAddOns"] },
		{ _G["ForeverUIGameMenuButtonSettings"] or false },
		{ _G["ForeverUIGameMenuButtonCustomize"] },
		{ _G["ForeverUIGameMenuButtonHelp"], section = true },
		{ GameMenuButtonLogout, section = true },
		{ GameMenuButtonQuit },
		{ GameMenuButtonContinue, section = true },
	}
end

-- The buttons other addons put in the menu (ClassicAPI's AddOn Options, ShaguTweaks' Advanced
-- Options) would lie over ours where the client's own used to be: they join the column, above
-- our own.
local function entries()
	local list, known = {}, {}
	local own = ownEntries()
	for i = 1, 15 do
		if own[i] and own[i][1] then known[own[i][1]] = true end
	end
	for i = 1, 15 do
		local e = own[i]
		if e then
			if e[1] and e[1] == _G["ForeverUIGameMenuButtonSettings"] then
				for _, b in ipairs({ GameMenuFrame:GetChildren() }) do
					if b:GetObjectType() == "Button" and not known[b] and b:GetText()
						and b:GetText() ~= "" and _M.GetWidth(b) > 60 then
						list[_len(list) + 1] = { b }
					end
				end
			end
			list[_len(list) + 1] = e
		end
	end
	return list
end

local FONTS = { GameFontHighlight, GameFontHighlight, GameFontDisable }

local function skinButton(b)
	if b.foreverThreeSlice then return end
	b:SetWidth(N.button[1])
	b:SetHeight(N.button[2])
	Tpl.ThreeSliceButton(b, "128-redbutton", FONTS)
	_M.HookScript(b, "OnShow", M.Layout)
end

-- Lays out the column: each shown button in place, then the menu size.
-- Runs on every button's OnShow: ACP's AddOns button and Log Out (when Ratings is shown)
-- re-anchor Log Out in their own OnShow, after the menu.
function M.Layout()
	local f = GameMenuFrame
	local y = N.top
	local queued = false
	for _, e in ipairs(entries()) do
		local b = e[1]
		if e.section then
			queued = true
		end
		if b and b:IsShown() then
			skinButton(b)
			if queued then
				y = y + N.section
				queued = false
			end
			b:ClearAllPoints()
			b:SetPoint("TOPLEFT", f, "TOPLEFT", N.side, -y)
			y = y + N.button[2]
		end
	end
	f:SetWidth(N.side + N.button[1] + N.side)
	f:SetHeight(y + N.down)
end

if GameMenuFrame then
	local f = GameMenuFrame
	f:SetBackdrop(nil)
	if GameMenuFrameHeader then
		GameMenuFrameHeader:SetAlpha(0)
	end
	-- the client's title has no name: it is the frame's MAIN_MENU text
	for _, r in ipairs({ _M.GetRegions(f) }) do
		if r:GetObjectType() == "FontString" and r:GetText() == MAIN_MENU then
			r:SetAlpha(0)
		end
	end
	Tpl.DialogFrame(f)
	M.header = Tpl.Header(f, MAINMENU_BUTTON, headerFont())
	for _, e in ipairs(entries()) do
		if e[1] then
			skinButton(e[1])
		end
	end
	-- a button added after us (ACP's AddOns) is skinned by the layout on first show
	_M.HookScript(f, "OnShow", M.Layout)
	M.Layout()
end
end)
