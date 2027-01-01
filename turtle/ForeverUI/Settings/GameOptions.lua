ForeverUI_File(function() setfenv(1, ForeverUI_Env)
-- The client's own options in the look of ForeverUI's settings: the same frame, list, banners and
-- controls. What it does, and which options there are, stays the client's.

local ForeverUI = ForeverUI or {}
_G.ForeverUI = ForeverUI

-- ------------------------------------------------------------------- UI Scale
-- The client's slider goes from 0.64 to 1, which on one screen is all too small and on another all too
-- large, and it knows nothing of our sizes. It becomes Interface Size: one number, in both windows.
-- "Use UI Scale" beside it has nothing left to do: 100 is the size that suits the screen.
local Z = ForeverUI.Scale
local wanted
local later = CreateFrame("Frame")
later:Hide()
local function take()
	later:Hide()
	local v = wanted
	wanted = nil
	if v and v ~= Z.Get() then Z.Set(v) end
end
-- (a frame later: the client calls this from its slider, when that is let go, and goes on with it)
_M.SetScript(later, "OnUpdate", take)
_G["ForeverUI_GetInterfaceSize"] = function() return wanted or Z.Get() end
_G["ForeverUI_SetInterfaceSize"] = function(value)
	wanted = tonumber(value)
	later:Show()
end
-- the client shows no number at its sliders: this one tells its percent
if _G["OptionsFrame"] then
	local teller = CreateFrame("Frame", nil, _G["OptionsFrame"])
	_M.SetScript(teller, "OnUpdate", function()
		for i = 1, 6 do
			local o = _G["OptionsFrameSlider" .. i]
			if not o then return end
			if o.option and o.option.getter == "ForeverUI_GetInterfaceSize" and o:IsVisible() then
				local value = math.floor(o.control:GetValue() + 0.5)
				if o.foreverTold ~= value or not string.find(o.label:GetText() or "", "%", 1, true) then
					o.foreverTold = value
					o.label:SetText((_G[o.option.name] or "UI Scale") .. ": " .. value .. "%")
				end
			end
		end
	end)
end
for _, category in ipairs(_G["GameOptions"] or {}) do
	for i = _len((category.options or {})), 1, -1 do
		local o = category.options[i]
		local cvar = type(o.cvar) == "string" and string.lower(o.cvar)
		if cvar == "useuiscale" then
			table.remove(category.options, i)
		elseif cvar == "uiscale" then
			category.options[i] = { name = o.name, desc = ForeverUI.PanelTexts["Size of the whole interface, 100 suits your screen. The same setting as Interface Size in ForeverUI."],
				type = "slider", getter = "ForeverUI_GetInterfaceSize", setter = "ForeverUI_SetInterfaceSize",
				numberLabels = true, minval = Z.min, maxval = Z.max, step = Z.step, defaultValue = Z.standard }
		end
	end
end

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
inset:SetPoint("TOPLEFT", f, "TOPLEFT", P.margin.side, -P.margin.top)
inset:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -P.margin.side, P.margin.bottom)
-- drawn by the window itself, over its ground and under all it holds
f.foreverInset = inset
P.Slices(inset, "options_innerframe", { 212, 40, 88, 168 }, "BORDER", nil, host)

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
	-- ("24-bit color 24-bit depth 4x multisample" found room for half of it)
	local c = part("DisplayMultisamplingDropDownControl")
	local middle, words = part("DisplayMultisamplingDropDownControlMiddle"), part("DisplayMultisamplingDropDownControlText")
	if c and middle and words and not c.foreverWide then
		c.foreverWide = true
		c:SetWidth(_M.GetWidth(c) + 105)
		middle:SetWidth(_M.GetWidth(middle) + 105)
		words:SetWidth(_M.GetWidth(words) + 105)
	end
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
