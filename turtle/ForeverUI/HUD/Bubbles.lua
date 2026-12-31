ForeverUI_File(function() setfenv(1, ForeverUI_Env)
-- The speech bubbles over heads. The game draws them in its world, not in the interface: "Interface
-- Size" does nothing to them, which leaves them huge beside a small interface. Each gets a bubble of
-- its own over it, in the size of the interface and just as large as its words; the game goes on
-- saying where it is and when it goes.

local ForeverUI = ForeverUI or {}
_G.ForeverUI = ForeverUI

local R, X, D = ForeverUI.More, ForeverUI.Extras, ForeverUI.PanelTexts
local B = { all = {} }
ForeverUI.Bubbles = B

local ART = "Interface\\AddOns\\ForeverUI\\art\\skin\\"
local WIDEST, PAD, CORNER = 260, 9, 8

R.Add("chat", D["Speech Bubbles"], function() B.Refresh() end, {
	{ "slider", "bubbleSize", D["Size"], D["Of the bubbles over the heads of those who speak."], 100, 50, 250, 5, "%" },
	{ "slider", "bubbleAlpha", D["Background Opacity"], nil, 90, 0, 100, 5, "%" },
})

-- nine pieces of one picture, whose corners keep their size
local function box(f)
	local cuts, pieces = { 0, 0.25, 0.75, 1 }, {}
	for row = 1, 3 do
		for column = 1, 3 do
			local t = _M.CreateTexture(f, nil, "BACKGROUND")
			_M.SetTexture(t, ART .. "bubble")
			t:SetTexCoord(cuts[column], cuts[column + 1], cuts[row], cuts[row + 1])
			t:SetPoint("TOPLEFT", f, column == 1 and (row == 3 and "BOTTOMLEFT" or "TOPLEFT") or column == 2 and (row == 3 and "BOTTOMLEFT" or "TOPLEFT")
				or (row == 3 and "BOTTOMRIGHT" or "TOPRIGHT"), column == 1 and 0 or column == 2 and CORNER or -CORNER,
				row == 1 and 0 or row == 2 and -CORNER or CORNER)
			t:SetPoint("BOTTOMRIGHT", f, column == 3 and (row == 1 and "TOPRIGHT" or "BOTTOMRIGHT") or column == 2 and (row == 1 and "TOPRIGHT" or "BOTTOMRIGHT")
				or (row == 1 and "TOPLEFT" or "BOTTOMLEFT"), column == 3 and 0 or column == 2 and -CORNER or CORNER,
				row == 3 and 0 or row == 2 and CORNER or -CORNER)
			pieces[_len(pieces) + 1] = t
		end
	end
	local tail = _M.CreateTexture(f, nil, "BORDER")
	_M.SetTexture(tail, ART .. "bubble-tail")
	tail:SetWidth(16)
	tail:SetHeight(16)
	-- its upper end covers the line of the box
	tail:SetPoint("TOP", f, "BOTTOM", -4, 2)
	pieces[_len(pieces) + 1] = tail
	return pieces
end

local function scale()
	local world = _M.GetEffectiveScale(WorldFrame)
	return _M.GetEffectiveScale(UIParent) / (world and world > 0 and world or 1) * R.Get("bubbleSize") / 100
end

local function look(bubble, own)
	local words, text = own.words, own.source:GetText() or ""
	local k = scale()
	own:SetScale(k)
	own.said = text
	words:SetWidth(0)
	words:SetText(text)
	local wide = words:GetStringWidth()
	if wide > WIDEST then
		words:SetWidth(WIDEST)
		wide = WIDEST
	end
	own:SetWidth(math.max(24, wide + 2 * PAD))
	own:SetHeight(math.max(24, _M.GetHeight(words) + 2 * PAD - 4))
	own:ClearAllPoints()
	-- the game's box ends a little over the lower edge of its frame, the tail in it
	own:SetPoint("BOTTOM", bubble, "BOTTOM", 0, 12 / k)
	B.Theme(own)
end

-- With a theme the edge is that of its windows, and the ground lies within it
function B.Theme(own)
	local Skin, a = ForeverUI.Skin, R.Get("bubbleAlpha") / 100
	local on = Skin.Has("bubble-tail")
	for _, t in ipairs(own.pieces) do
		t:SetAlpha(a)
		if on then t:Hide() else t:Show() end
	end
	local o = own.themed
	if not on then
		if o then
			o:Hide()
			own.ground:Hide()
		end
		return
	end
	if not o then
		o = CreateFrame("Frame", nil, own)
		own.themed = o
		o.foreverTheme = true
		o.tail = _M.CreateTexture(o, nil, "OVERLAY")
		o.tail.foreverTheme = true
		o.tail:SetWidth(18)
		o.tail:SetHeight(18)
		o.tail:SetPoint("TOP", own, "BOTTOM", -4, 2.6)
		own.ground = _M.CreateTexture(own, nil, "BACKGROUND")
		own.ground.foreverTheme = true
		_M.SetTexture(own.ground, 0.075, 0.07, 0.065, 1)
		own.ground:SetPoint("TOPLEFT", own, "TOPLEFT", 1, -1)
		own.ground:SetPoint("BOTTOMRIGHT", own, "BOTTOMRIGHT", -1, 1)
	end
	local edge = math.min(24, math.floor(math.min(_M.GetWidth(own), _M.GetHeight(own)) / 2))
	local file = Skin.Art("window")
	if o.edge ~= edge or o.file ~= file then
		o.edge, o.file = edge, file
		local out = edge / 4 - 1
		o:ClearAllPoints()
		o:SetPoint("TOPLEFT", own, "TOPLEFT", -out, out)
		o:SetPoint("BOTTOMRIGHT", own, "BOTTOMRIGHT", out, -out)
		o:SetBackdrop({ edgeFile = file, edgeSize = edge })
	end
	o:SetBackdropBorderColor(1, 1, 1, a)
	_M.SetTexture(o.tail, Skin.Art("bubble-tail"))
	o.tail:SetAlpha(a)
	own.ground:SetAlpha(a)
	own.ground:Show()
	o:Show()
end

local function dress(bubble)
	local source
	local regions = { _M.GetRegions(bubble) }
	for _, r in ipairs(regions) do
		if r:GetObjectType() == "FontString" then source = r end
	end
	if not source then return end
	for _, r in ipairs(regions) do
		if r:GetObjectType() == "Texture" then
			_M.SetTexture(r, "")
			ForeverUI.Unseen(r)
		end
	end
	local own = CreateFrame("Frame", nil, bubble)
	bubble.foreverBubble = own
	own.source = source
	own.pieces = box(own)
	own.words = _M.CreateFontString(own, nil, "OVERLAY")
	-- the game's own letters: they have the characters of every language it can show
	local font = source:GetFont()
	own.words:SetFont(font or ForeverUI.Kit.FONT, 12)
	own.words:SetShadowOffset(1, -1)
	own.words:SetShadowColor(0, 0, 0, 1)
	own.words:SetPoint("CENTER", own, "CENTER", 0, 0)
	B.all[_len(B.all) + 1] = bubble
	local function follow()
		if own.said ~= source:GetText() then look(bubble, own) end
		local r, g, b = source:GetTextColor()
		own.words:SetTextColor(r or 1, g or 1, b or 1)
		if source:IsShown() then source:Hide() end
	end
	follow()
	_M.SetScript(own, "OnUpdate", follow)
end

function B.Refresh()
	for _, bubble in ipairs(B.all) do look(bubble, bubble.foreverBubble) end
end

local function isBubble(f)
	if f.foreverBubble or f:GetName() then return false end
	for _, r in ipairs({ _M.GetRegions(f) }) do
		local file = r.GetTexture and r:GetTexture()
		if type(file) == "string" and string.find(string.lower(file), "chatbubble", 1, true) then return true end
	end
	return false
end

-- A bubble comes to the world shortly after the words come to the chat. The game keeps those it made
-- for the next ones, so there is nothing to look for unless the world has more frames than before.
local known, left = 0, 0
local seeker = CreateFrame("Frame")
seeker:Hide()
_M.SetScript(seeker, "OnUpdate", function(self, elapsed)
	left = left - elapsed
	if left < 0 then self:Hide() end
	local count = WorldFrame:GetNumChildren()
	if count == known then return end
	known = count
	for _, f in ipairs({ WorldFrame:GetChildren() }) do
		if isBubble(f) then dress(f) end
	end
end)
_M.SetScript(seeker, "OnEvent", function(self)
	-- another addon that takes care of them
	if _G["pfChatBubbles"] then return end
	left = 1
	self:Show()
end)
for _, event in ipairs({ "SAY", "YELL", "PARTY", "PARTY_LEADER", "MONSTER_SAY", "MONSTER_YELL", "MONSTER_PARTY" }) do
	pcall(seeker.RegisterEvent, seeker, "CHAT_MSG_" .. event)
end
end)
