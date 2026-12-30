ForeverUI_File(function() setfenv(1, ForeverUI_Env)
-- The client's own options in the look of ForeverUI's settings: the same frame, list, banners and
-- controls. What it does, and which options there are, stays the client's.

local ForeverUI = ForeverUI or {}
_G.ForeverUI = ForeverUI

local Sk, P = ForeverUI.Skins, ForeverUI.Panel
local f = _G["OptionsFrame"]
local function part(name) return _G["OptionsFrame" .. name] end
if not f or not part("CategoryList") or not part("ContentScrollFrame") then return end

local WIDTH, HEIGHT, LIST = 690, 566, 198

for _, name in ipairs({ "TopLeft", "TopRight", "Top", "BottomLeft", "BottomRight", "Bottom" }) do
	local t = part(name)
	if t then ForeverUI.Unseen(t) end
end
f:SetWidth(WIDTH)
f:SetHeight(HEIGHT)

-- its header: only the place where one takes hold of the window is left of it
local header = part("Header")
local title
if header then
	for _, r in ipairs({ _M.GetRegions(header) }) do
		if r:GetObjectType() == "FontString" then title = r else Sk.Hide(r) end
	end
	header:ClearAllPoints()
	header:SetPoint("TOPLEFT", f, "TOPLEFT", 0, 0)
	header:SetPoint("BOTTOMRIGHT", f, "TOPRIGHT", -34, -30)
end
local close = CreateFrame("Button", nil, f)
_M.SetScript(close, "OnClick", function() HideUIPanel(f) end)
local host = Sk.Window(f, { title = title, close = close })
_M.SetTexture(host.metal.background, 0.1216, 0.1176, 0.1294, 0.96)

local inset = CreateFrame("Frame", nil, f)
inset:SetFrameLevel(f:GetFrameLevel())
inset:SetPoint("TOPLEFT", f, "TOPLEFT", P.margin.side, -P.margin.top)
inset:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -P.margin.side, P.margin.bottom)
P.Slices(inset, "options_innerframe", { 212, 40, 88, 168 })

local function place(frame, ...)
	if not frame then return end
	frame:ClearAllPoints()
	for i = 1, arg.n, 5 do frame:SetPoint(arg[i], arg[i + 1], arg[i + 2], arg[i + 3], arg[i + 4]) end
end

-- ------------------------------------------------------------------- The list

local list = part("CategoryList")
place(list, "TOPLEFT", inset, "TOPLEFT", 3, -3)
local mark = part("CategoryListHighlightTexture")
if mark then
	ForeverUI.SetAtlas(mark, "options_list_active", true)
	mark:SetVertexColor(1, 1, 1)
	mark:SetBlendMode("BLEND")
end
local rows = {}
for i = 1, 40 do
	local b = part("CategoryListCategory" .. i)
	if not b then break end
	rows[i] = b
	local bar = _G[b:GetName() .. "Bar"]
	bar:SetAlpha(0)
	local art = P.Art(b, "options_categoryheader_" .. 1, "BACKGROUND", true)
	local e = ForeverUI.AtlasEntry("options_categoryheader_" .. 1)
	art:SetTexCoord(e[2], e[3], e[4], e[4] + (e[5] - e[4]) * 32 / 144)
	art:SetWidth(LIST + 1)
	art:SetHeight(25)
	art:SetPoint("TOPLEFT", b, "TOPLEFT", -2, 4)
	b.foreverArt = art
	local over = b:GetHighlightTexture()
	if over then
		ForeverUI.SetAtlas(over, "options_list_hover", true)
		over:SetVertexColor(1, 1, 1)
	end
end
-- the rows are the client's, shown anew whenever the list moves
local function paint()
	for _, b in ipairs(rows) do
		if _G[b:GetName() .. "Bar"]:IsShown() then b.foreverArt:Show() else b.foreverArt:Hide() end
	end
end
hooksecurefunc("OptionsFrame_UpdateCategories", paint)
paint()

-- ------------------------------------------------------------------- The options

local scroll, child = part("ContentScrollFrame"), part("ContentScrollFrameChild")
place(scroll, "TOPLEFT", inset, "TOPLEFT", LIST + 14, -8, "BOTTOMRIGHT", inset, "BOTTOMRIGHT", -26, 8)
for _, name in ipairs({ "ContentScrollFrame", "CategoryListScrollFrame" }) do
	local bar = part(name .. "ScrollBar")
	for _, piece in ipairs({ "Top", "Middle", "Bottom" }) do
		local t = part(name .. "ScrollBar" .. piece)
		if t and t.SetAlpha then t:SetAlpha(0) end
	end
	if bar then Sk.Slider(bar) end
end
-- twelve fit in now
if (_G["NUM_OPTIONS_TO_DISPLAY"] or 12) < 12 then _G["NUM_OPTIONS_TO_DISPLAY"] = 12 end

-- they are made when their page is first opened
local function controls()
	if child then Sk.Inside(child, 3) end
end
hooksecurefunc("OptionsListButton_OnClick", controls)
hooksecurefunc("OptionsFrame_OnShow", controls)

-- ------------------------------------------------------------------- Search and buttons

local search, results = part("SearchBox"), part("SearchResults")
if search then
	search:SetWidth(330)
	place(search, "BOTTOMRIGHT", inset, "TOPRIGHT", 0, 6)
end
if results then
	results:SetBackdropBorderColor(0.62, 0.52, 0.32)
	results:SetBackdropColor(0.03, 0.03, 0.03, 0.95)
	-- the client opens them upwards, from the foot of the window
	hooksecurefunc("OptionsFrame_Search", function()
		place(results, "TOPRIGHT", search, "BOTTOMRIGHT", 0, -2)
	end)
end
place(part("Cancel"), "BOTTOMRIGHT", f, "BOTTOMRIGHT", -P.margin.side, 13)
place(part("Okay"), "RIGHT", part("Cancel"), "LEFT", -6, 0)
place(part("Defaults"), "BOTTOMLEFT", f, "BOTTOMLEFT", P.margin.side, 13)
if part("Defaults") then Sk.Button(part("Defaults")) end
end)
