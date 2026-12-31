ForeverUI_File(function() setfenv(1, ForeverUI_Env)
-- The first login: how the interface is to look, on one page, each choice shown at once. Later from
-- the settings (General) or with /fui setup.

local ForeverUI = ForeverUI or {}
_G.ForeverUI = ForeverUI

local R, X, D, K, P = ForeverUI.More, ForeverUI.Extras, ForeverUI.PanelTexts, ForeverUI.Kit, ForeverUI.Panel
local W = {}
ForeverUI.Welcome = W

local CARD, GAP, LEFT = 196, 10, 32
local alone = _G["ForeverUI_OtherTweaks"]

local function percent(v) return math.floor(v + 0.5) .. "%" end
-- title of the row, what is chosen now, and the cards: value, name, words, what it does
local ROWS = {
	not alone and { D["Main Bar"], function() return ForeverUI.MainBar.Kind() end, {
		{ "long", D["One Long Bar"], D["Buttons, menu and bags together, with the statues."], function() ForeverUI.MainBar.Preset("long")() end },
		{ "short", D["Without Menu and Bags"], D["The same bar, only its buttons. Menu and bags in the corner."], function() ForeverUI.MainBar.Preset("short")() end },
		{ "centered", D["Centered"], D["Only the buttons in the middle, menu and bags in the corner."], function() ForeverUI.MainBar.Preset("centered")() end },
	} } or false,
	{ D["Colors"], function() return R.Get("dark") and "dark" or "bronze" end, {
		{ "bronze", D["Bronze"], D["The metal of WoW Forever."], function() R.Change("dark", false) end },
		{ "dark", D["Dark"], D["Dark grey metal."], function() R.Change("dark", true) end },
	} },
	not alone and { D["Unit Frames"], function() return ForeverUI.UnitLook.Style() end, {
		{ "classic", D["Classic"], D["Portrait and bars, as in WoW Forever."], function() ForeverUI.UnitLook.SetStyle("classic") end },
		{ "modern", D["Modern"], D["Larger bars, the name above them."], function() ForeverUI.UnitLook.SetStyle("modern") end },
		{ "plate", D["Compact"], D["Bars alone, without portrait."], function() ForeverUI.UnitLook.SetStyle("plate") end },
	} } or false,
	{ D["Bags"], function() return R.Get("oneBag") and "one" or "each" end, {
		{ "each", D["Separate Bags"], D["A window for each bag."], function() R.Change("oneBag", false) end },
		{ "one", D["One Window"], D["All bags together."], function() R.Change("oneBag", true) end },
	} },
}

local frame
local function paint()
	for _, c in ipairs(frame.cards) do
		local on = c.now() == c.value
		c:SetBackdropColor(on and 0.30 or 0.10, on and 0.24 or 0.09, on and 0.08 or 0.08, 1)
		c:SetBackdropBorderColor(on and 1 or 0.35, on and 0.82 or 0.30, on and 0 or 0.22, 1)
		c.title:SetTextColor(1, on and 1 or 0.82, on and 1 or 0)
	end
	for _, s in ipairs(frame.sliders) do s.Set(s.get()) end
end

local function card(row, entry, x, y)
	local c = CreateFrame("Button", nil, frame)
	c:SetWidth(CARD)
	c:SetHeight(46)
	c:SetPoint("TOPLEFT", frame, "TOPLEFT", x, y)
	c:SetFrameLevel(frame:GetFrameLevel() + 5)
	K.Panel(c, { 0.1, 0.09, 0.08 }, { 0.35, 0.3, 0.22 })
	c.title = K.Text(c, 12, P.gold)
	c.title:SetPoint("TOPLEFT", c, "TOPLEFT", 9, -7)
	c.title:SetText(entry[2])
	local words = K.Text(c, 10, P.gray)
	words:SetPoint("TOPLEFT", c, "TOPLEFT", 9, -21)
	words:SetWidth(CARD - 16)
	words:SetHeight(22)
	words:SetJustifyV("TOP")
	words:SetText(entry[3])
	c.value, c.now = entry[1], row[2]
	_M.SetScript(c, "OnClick", function()
		if c.now() == c.value then return end
		PlaySound("igMainMenuOptionCheckBoxOn")
		entry[4]()
		paint()
	end)
	_M.SetScript(c, "OnEnter", function()
		if c.now() ~= c.value then c:SetBackdropBorderColor(0.8, 0.65, 0.2, 1) end
	end)
	_M.SetScript(c, "OnLeave", paint)
	table.insert(frame.cards, c)
end

local function build()
	frame = P.Window("ForeverUIWelcome", "ForeverUI", true)
	frame.cards, frame.sliders = {}, {}
	local head = K.Text(frame, 15, P.white)
	head:SetPoint("TOPLEFT", frame, "TOPLEFT", LEFT - 6, -31)
	head:SetText(D["Welcome! How should it look?"])
	local y = -76
	for _, row in ipairs(ROWS) do
		if row then
			local title = K.Text(frame.inset, 13, P.gold)
			title:SetPoint("TOPLEFT", frame, "TOPLEFT", LEFT, y)
			title:SetText(row[1])
			for i, entry in ipairs(row[3]) do card(row, entry, LEFT + (i - 1) * (CARD + GAP), y - 17) end
			y = y - 75
		end
	end
	local Z = ForeverUI.Scale
	local list = {
		{ D["Interface"], Z.min, Z.max, Z.Get, Z.Set },
		{ D["Windows"], 60, 160, function() return R.Get("windowSize") end, function(v) R.Change("windowSize", v) end },
	}
	if not alone then table.insert(list, 2, { D["Action Bars"], Z.min, Z.max, Z.GetBars, Z.SetBars }) end
	local title = K.Text(frame.inset, 13, P.gold)
	title:SetPoint("TOPLEFT", frame, "TOPLEFT", LEFT, y)
	title:SetText(D["Size"])
	for i, s in ipairs(list) do
		local slider = P.Slider(frame.inset, { label = s[1], min = s[2], max = s[3], step = 5, format = percent, release = true, change = s[5] })
		slider:SetPoint("TOPLEFT", frame, "TOPLEFT", LEFT - 4 + (i - 1) * (CARD + GAP), y - 12)
		slider.get = s[4]
		table.insert(frame.sliders, slider)
	end
	y = y - 78
	frame:SetWidth(2 * LEFT + 3 * CARD + 2 * GAP)
	frame:SetHeight(-y + P.margin.bottom)
	frame:SetPoint("CENTER", UIParent, "CENTER", 0, 20)
	local note = K.Text(frame, 10, P.gray)
	note:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 20, 17)
	note:SetText(D["Again at any time: /fui setup"])
	local done = P.Button(frame, D["Done"], function() frame:Hide() end)
	done:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -18, 12)
	local all = P.Button(frame, D["All Settings"], function()
		frame:Hide()
		ForeverUI.Options.Open()
	end)
	all:SetPoint("RIGHT", done, "LEFT", -8, 0)
	table.insert(UISpecialFrames, "ForeverUIWelcome")
end

function W.Open()
	if not frame then build() end
	paint()
	frame:Show()
	ForeverUI.DarkMode.Soon(frame)
end

-- By itself only where ForeverUI is new (Migrate.lua), and not in the middle of a fight
X.Late(function()
	if X.DB().welcome ~= "due" then return end
	local clock
	clock = X.Every(1, function()
		if UnitAffectingCombat("player") then return end
		clock:Hide()
		X.DB().welcome = nil
		W.Open()
	end)
end)
end)
