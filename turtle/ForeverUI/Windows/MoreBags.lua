ForeverUI_File(function() setfenv(1, ForeverUI_Env)
-- All bags in one window. The client's bags stay what they are, each with its buttons, so all that
-- others put on them goes on working; they only lose their frames, and their slots lie side by side in
-- the window of the backpack. Above them a tab for each kind of thing. After DragonUI's bagster.

local ForeverUI = ForeverUI or {}
_G.ForeverUI = ForeverUI

local R, X, D, K = ForeverUI.More, ForeverUI.Extras, ForeverUI.PanelTexts, ForeverUI.Kit
local Get, S = R.Get, ForeverUI.BagSections
local B = { kind = "all" }
ForeverUI.OneBag = B

local SLOT, GAP, SIDE, TOP, BOTTOM = 37, 5, 9, 74, 34
local TABS = 26

-- How large a slot is, how far apart they are, and how many lie in a row: as chosen, or as many as the
-- chosen number of rows takes
local function measures(bags)
	SLOT, GAP = Get("bagSlot"), Get("bagGap")
	local rows, all = Get("bagRows"), 0
	if rows == 0 then return Get("bagColumns") end
	for bag = 0, 4 do all = all + (bags[bag] and bags[bag].size or 0) end
	-- (narrower than that the title and the search field have no room)
	return math.max(math.ceil(200 / (SLOT + GAP)), math.ceil(all / rows))
end
-- The size of a slot is a scale: its edges, its numbers and the cooldown grow with it
local function put(b, main, x, y)
	local k = SLOT / 37
	b:SetScale(k)
	b:SetWidth(37)
	b:SetHeight(37)
	b:ClearAllPoints()
	b:SetPoint("TOPLEFT", main, "TOPLEFT", x / k, y / k)
	b:Show()
end

local tabs
local function on() return Get("oneBag") end
-- the frames of the bags that are open, by the number of the bag
local function open()
	local list = {}
	for i = 1, NUM_CONTAINER_FRAMES do
		local f = _G["ContainerFrame" .. i]
		if f:IsShown() and f:GetID() >= 0 and f:GetID() <= 4 and (f.size or 0) > 1 then list[f:GetID()] = f end
	end
	return list
end

-- true for a bag whose slots lie in the common window (or are that window)
function B.Holds(frame)
	if not on() or not frame then return false end
	local id = frame:GetID()
	if id < 0 or id > 4 or (frame.size or 0) <= 1 then return false end
	return open()[0] ~= nil
end
-- true when it is wider at this scale than the room there is
function B.Wide(frame, scale, room)
	return on() and frame:GetID() == 0 and _M.GetWidth(frame) * scale > room
end
B.On = on
function B.Stacked(list)
	if not on() or not open()[0] then return list end
	local rest = {}
	for _, f in ipairs(list) do
		if f:GetID() == 0 or not B.Holds(f) then rest[_len(rest) + 1] = f end
	end
	return rest
end

-- The frame around a bag put away or brought back: client frames change their bag at every opening
local function chrome(frame, away)
	if not away and not frame.foreverBare then return end
	if frame.foreverBare == away then return end
	frame.foreverBare = away
	for _, part in ipairs({ _M.GetRegions(frame) }) do
		if part.foreverPanel or part == frame.foreverPortrait or not part:GetName() then R.Hide(part, away) end
	end
	for _, child in ipairs({ frame:GetChildren() }) do
		local name = child:GetName()
		if not name or not string.find(name, "Item%d+$") then
			child.foreverBagAlpha = child.foreverBagAlpha or child:GetAlpha()
			child:SetAlpha(away and 0 or child.foreverBagAlpha)
		end
	end
	local close, portrait = _G[frame:GetName() .. "CloseButton"], _G[frame:GetName() .. "PortraitButton"]
	for _, b in ipairs({ close, portrait }) do b:EnableMouse(not away) end
	frame:EnableMouse(not away)
end
function B.Bare(frame) chrome(frame, B.Holds(frame) and frame:GetID() ~= 0) end

-- ------------------------------------------------------------------- Layers and places

-- The client raises what is clicked or opened, with its children, over all else. In one window none of the
-- bags may do so while they are open: the ground of the backpack came to lie over the slots of the others as
-- soon as it was dragged. The backpack rises as it opens, and by B.Front when a window is above it.
local function rises(frame, on)
	if frame.SetToplevel and frame.foreverFlat ~= not on then
		frame.foreverFlat = not on
		frame:SetToplevel(on)
	end
end
local function covers(a, b)
	return a and b and a[1] < b[3] - 1 and a[3] > b[1] + 1 and a[2] < b[4] - 1 and a[4] > b[2] + 1
end
local function box(frame)
	if not frame:GetLeft() then return nil end
	local k = _M.GetEffectiveScale(frame) / _M.GetEffectiveScale(UIParent)
	return { frame:GetLeft() * k, frame:GetBottom() * k, frame:GetRight() * k, frame:GetTop() * k }
end
-- the windows in front of the backpack, where they lie over it
local function ahead(main)
	local list, own = {}, box(main)
	for _, w in ipairs(ForeverUI.WindowStack.Open()) do
		if w.frame:GetFrameLevel() > main:GetFrameLevel() and covers(w.box, own) then list[_len(list) + 1] = w.frame end
	end
	table.sort(list, function(a, b) return a:GetFrameLevel() < b:GetFrameLevel() end)
	return list
end
function B.Front()
	local main = open()[0]
	if not on() or not main then return end
	-- (wherever that window lies: the bag may be dragged onto it from here)
	local above
	for _, w in ipairs(ForeverUI.WindowStack.Open()) do
		if w.frame:GetFrameLevel() >= main:GetFrameLevel() then above = true end
	end
	if not above then return end
	-- (only such a frame can be raised)
	main:SetToplevel(true)
	_M.Raise(main)
	main:SetToplevel(false)
	main.foreverFlat = true
	-- all slots anew over it
	B.Ask()
end
local function level(main, bags)
	-- (the slots are set anew from here, and must not come up into a window in front of the bag)
	local front = ahead(main)
	B.level = main:GetFrameLevel()
	if tabs then tabs:SetFrameLevel(B.level + 3) end
	for bag = 0, 4 do
		local f = bags[bag]
		if f then
			if bag > 0 then f:SetFrameLevel(B.level) end
			for i = 1, f.size do _G[f:GetName() .. "Item" .. i]:SetFrameLevel(B.level + 4) end
		end
	end
	for _, f in ipairs(front) do _M.Raise(f) end
end

-- Each window goes where it is dragged; the rest is stacked at the right as before
local function key(frame) return on() and frame:GetID() == 0 and "one" or "bag" .. frame:GetID() end
-- A bag that was dragged to where a window now lies gives way to it, to the corner of the bags, until
-- that window is closed; unless there is no room for both, or it is put there while the window is open.
local function yields(frame, own, w)
	local was = frame.foreverAside
	if was and was:IsVisible() then return true end
	frame.foreverAside = nil
	if frame.foreverStays and not frame.foreverStays:IsVisible() then frame.foreverStays = nil end
	if frame.foreverMoving then return false end
	local open, all = ForeverUI.WindowStack.Open(), 0
	for _, o in ipairs(open) do all = all + o.room end
	if 16 + all + w + 8 > _M.GetWidth(UIParent) then return false end
	for _, o in ipairs(open) do
		if covers(o.box, own) and o.frame ~= frame.foreverStays then
			frame.foreverAside = o.frame
			return true
		end
	end
	return false
end
local function place(frame, scale)
	local p = (X.DB().bagPlaces or {})[key(frame)]
	if not p then return false end
	frame.foreverIn = nil
	frame:SetScale(scale)
	-- (the place is kept in the units of the screen, whatever the size of the bags)
	local W, H = _M.GetWidth(UIParent), _M.GetHeight(UIParent)
	local w, h = _M.GetWidth(frame) * scale, _M.GetHeight(frame) * scale
	local right = math.max(math.min(w, W), math.min(W, p[1]))
	local bottom = math.max(0, math.min(math.max(0, H - h), p[2]))
	if yields(frame, { right - w, bottom, right, bottom + h }, w) then return false end
	frame.foreverBox = { right / scale - _M.GetWidth(frame), bottom / scale, right / scale, bottom / scale + _M.GetHeight(frame) }
	frame:ClearAllPoints()
	frame:SetPoint("BOTTOMRIGHT", UIParent, "BOTTOMLEFT", right / scale, bottom / scale)
	return true
end
-- of the open bags those that are still to be stacked
local placed = {}
function B.Placed(list, scale)
	local rest = {}
	for _, f in ipairs(list) do
		B.Bare(f)
		f.foreverBox = nil
		if not f.foreverMoving and not place(f, scale) then
			-- the backpack first, whatever was opened before it: it is the widest
			if f:GetID() == 0 then table.insert(rest, 1, f) else rest[_len(rest) + 1] = f end
		end
	end
	placed = list
	-- the bags in the window of the backpack are as large as it
	if on() then
		for _, f in pairs(open()) do
			if f.foreverIn then f:SetScale(scale) end
		end
	end
	return rest
end
-- a window opened or closed: does a dragged bag have to go, or may it come back
function B.Windows()
	local places = X.DB().bagPlaces
	if not places then return end
	for _, f in ipairs(placed) do
		if f:IsVisible() and places[key(f)] and not f.foreverMoving then
			local was = f.foreverAside
			local own = box(f)
			if was and not was:IsVisible() or not was and own and yields(f, own, own[3] - own[1]) then
				f.foreverAside = nil
				return ForeverUI.BagsStack()
			end
		end
	end
end
-- From the lower right corner upwards, then in columns to the left; around those that were dragged.
-- All in units of the bags: x from the right end of the screen, y from its bottom.
function B.Pile(list, scale, x, y, top, gap)
	local W, boxes = _M.GetWidth(UIParent) / scale, {}
	for _, f in ipairs(placed) do
		if f.foreverBox then boxes[_len(boxes) + 1] = f.foreverBox end
	end
	local bottom, wide = y, 0
	-- A bag that was dragged to where the window of the backpack now lies (the key ring, while that
	-- was closed) goes beside it, or both would show through each other
	local main
	for _, f in ipairs(placed) do
		if key(f) == "one" then main = f end
	end
	if main then
		local m = main.foreverBox or { W - x - _M.GetWidth(main), y, W - x, y + _M.GetHeight(main) }
		for _, f in ipairs(placed) do
			local b = f.foreverBox
			if f ~= main and b and b[1] < m[3] and b[3] > m[1] and b[2] < m[4] and b[4] > m[2] then
				f.foreverBox = nil
				list[_len(list) + 1] = f
				for i, other in ipairs(boxes) do
					if other == b then table.remove(boxes, i) break end
				end
			end
		end
	end
	for _, f in ipairs(list) do
		local w, h = _M.GetWidth(f), _M.GetHeight(f)
		for try = 1, 30 do
			local hit
			for _, b in ipairs(boxes) do
				if W - x > b[1] and W - x - w < b[3] and y < b[4] and y + h > b[2] then hit = b break end
			end
			if hit then
				y = hit[4] + gap
				wide = math.max(wide, W - x - hit[1])
			end
			if y + h > top and (y > bottom or hit) then
				-- a new column, unless the screen ends there
				if W - x - math.max(wide, 1) - gap - w < 0 then
					y = bottom
					break
				end
				x, y, wide = x + math.max(wide, 1) + gap, bottom, 0
			elseif not hit then
				break
			end
		end
		f.foreverIn = nil
		f:SetScale(scale)
		f:ClearAllPoints()
		f:SetPoint("BOTTOMRIGHT", UIParent, "BOTTOMRIGHT", -x, y)
		y, wide = y + h + gap, math.max(wide, w)
	end
end
for i = 1, NUM_CONTAINER_FRAMES do
	local f = _G["ContainerFrame" .. i]
	f:SetMovable(true)
	f:RegisterForDrag("LeftButton")
	_M.SetScript(f, "OnDragStart", function(self)
		if X.DB().bagLock and key(self) == "one" then return end
		-- a bag that lies in the window of the backpack does not go alone
		if self.foreverIn then return end
		self.foreverMoving = true
		self:StartMoving()
	end)
	local function stop(self)
		if not self.foreverMoving then return end
		self.foreverMoving = nil
		self:StopMovingOrSizing()
		if self.SetUserPlaced then self:SetUserPlaced(false) end
		local db, scale = X.DB(), self:GetScale()
		db.bagPlaces = db.bagPlaces or {}
		-- (dropped on a window on purpose)
		self.foreverAside, self.foreverStays = nil, nil
		for _, o in ipairs(ForeverUI.WindowStack.Open()) do
			if covers(o.box, box(self)) then self.foreverStays = o.frame end
		end
		if self:GetRight() then db.bagPlaces[key(self)] = { self:GetRight() * scale, self:GetBottom() * scale } end
		if ForeverUI.BagsStack then ForeverUI.BagsStack() end
		if on() then B.Ask() end
	end
	_M.SetScript(f, "OnDragStop", stop)
	_M.HookScript(f, "OnMouseDown", function(self)
		if self:GetID() == 0 then B.Front() end
	end)
	f.foreverStop = stop
end

-- ------------------------------------------------------------------- Kinds

local function belongs(link, bag, slot)
	local kind = B.kind
	if kind == "all" then return true end
	if not link then return false end
	local id = X.ItemID(link)
	local name, _, _, _, _, group = GetItemInfo(id or 0)
	local class = name and X.Kind(group)
	if kind == "gear" then return class == "weapon" or class == "armor" end
	if kind == "use" then return class == "consumable" end
	if kind == "goods" then return class == "goods" or class == "reagent" or class == "recipe" end
	if kind == "quest" then return name and class == nil or false end
	return true
end
local function quality(link)
	local _, _, _, hex = string.find(link or "", "(|c(%x%x)(%x%x%x%x%x%x))")
	for q = 0, 5 do
		local _, _, _, code = GetItemQualityColor(q)
		if code and hex and string.lower(string.sub(code, -6)) == string.lower(hex) then return q end
	end
	return nil
end
local KINDS = {
	{ "all", D["All"], "INV_Misc_Bag_08", "bagTabAll" }, { "gear", D["Equipment"], "INV_Chest_Chain", "bagTabGear" },
	{ "use", D["Usable"], "INV_Potion_54", "bagTabUse" }, { "goods", D["Trade Goods"], "INV_Fabric_Linen_01", "bagTabGoods" },
	{ "quest", D["Quest Items"], "INV_Misc_Note_01", "bagTabQuest" },
}
local function buildTabs()
	tabs = CreateFrame("Frame", "ForeverUIBagTabs", UIParent)
	tabs.list = {}
	-- whatever else moves the backpack in depth, its slots go with it
	_M.SetScript(tabs, "OnUpdate", function()
		local bags = open()
		if bags[0] and bags[0]:GetFrameLevel() ~= B.level then level(bags[0], bags) end
	end)
	for i, kind in ipairs(KINDS) do local kind = kind; local kind = kind
		local t = CreateFrame("Button", nil, tabs)
		t:SetWidth(TABS)
		t:SetHeight(TABS)
		t.icon = _M.CreateTexture(t, nil, "ARTWORK")
		_M.SetTexture(t.icon, "Interface\\Icons\\" .. kind[3])
		t.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
		t.icon:SetPoint("TOPLEFT", t, "TOPLEFT", 2, -2)
		t.icon:SetPoint("BOTTOMRIGHT", t, "BOTTOMRIGHT", -2, 2)
		t.edge = _M.CreateTexture(t, nil, "BACKGROUND")
		_M.SetTexture(t.edge, "Interface\\Buttons\\WHITE8X8")
		t.edge:SetAllPoints(t)
		_M.SetScript(t, "OnClick", function()
			PlaySound("igMainMenuOptionCheckBoxOn")
			B.kind = kind[1]
			B.Lay()
		end)
		_M.SetScript(t, "OnEnter", function(self)
			GameTooltip:SetOwner(self, "ANCHOR_TOP")
			GameTooltip:SetText(kind[2])
		end)
		_M.SetScript(t, "OnLeave", function() GameTooltip:Hide() end)
		tabs.list[i] = t
	end
	-- by quality: grey to purple
	tabs.shades = {}
	for q = 0, 4 do local q = q; local q = q
		local t = CreateFrame("Button", nil, tabs)
		t:SetWidth(16)
		t:SetHeight(16)
		t:SetPoint("RIGHT", tabs, "RIGHT", -(4 - q) * 20, 0)
		t.edge = _M.CreateTexture(t, nil, "BACKGROUND")
		_M.SetTexture(t.edge, "Interface\\Buttons\\WHITE8X8")
		t.edge:SetAllPoints(t)
		t.fill = _M.CreateTexture(t, nil, "ARTWORK")
		_M.SetTexture(t.fill, "Interface\\Buttons\\WHITE8X8")
		t.fill:SetPoint("TOPLEFT", t, "TOPLEFT", 2, -2)
		t.fill:SetPoint("BOTTOMRIGHT", t, "BOTTOMRIGHT", -2, 2)
		_M.SetScript(t, "OnClick", function()
			PlaySound("igMainMenuOptionCheckBoxOn")
			B.shade = B.shade ~= q and q or nil
			B.Lay()
		end)
		_M.SetScript(t, "OnEnter", function(self)
			GameTooltip:SetOwner(self, "ANCHOR_TOP")
			GameTooltip:SetText(_G["ITEM_QUALITY" .. q .. "_DESC"] or "", GetItemQualityColor(q))
		end)
		_M.SetScript(t, "OnLeave", function() GameTooltip:Hide() end)
		tabs.shades[q] = t
	end
end

-- ------------------------------------------------------------------- The window

-- The square button beside the cross: the window stays where it is
local lock
local function lockLook()
	lock:SetNormalTexture(X.SKIN .. (X.DB().bagLock and "bag-lock" or "bag-unlock"))
end
local function lockTip(self)
	GameTooltip:SetOwner(self, "ANCHOR_TOP")
	GameTooltip:SetText(X.DB().bagLock and D["Locked: the window stays where it is"] or D["Unlocked: drag the window by its frame"], 1, 1, 1)
	GameTooltip:Show()
end
function B.Lock(main)
	if not lock then
		lock = CreateFrame("Button", "ForeverUIBagLock", UIParent)
		lock:SetWidth(24)
		lock:SetHeight(24)
		local shine = ForeverUI.AtlasEntry("redbutton-highlight")
		lock:SetHighlightTexture(shine[1], "ADD")
		if lock:GetHighlightTexture() then ForeverUI.SetAtlas(lock:GetHighlightTexture(), "redbutton-highlight", true) end
		_M.SetScript(lock, "OnClick", function(self)
			PlaySound("igMainMenuOptionCheckBoxOn")
			X.DB().bagLock = not X.DB().bagLock or nil
			lockLook()
			lockTip(self)
		end)
		_M.SetScript(lock, "OnEnter", lockTip)
		_M.SetScript(lock, "OnLeave", function() GameTooltip:Hide() end)
		lockLook()
	end
	lock:SetParent(main)
	lock:SetFrameLevel(main:GetFrameLevel() + 5)
	lock:ClearAllPoints()
	-- as large as the cross, close beside it
	lock:SetPoint("TOPRIGHT", main, "TOPRIGHT", -22, 0)
	lock:Show()
end

local function again()
	B.Lay()
	if ForeverUI.BagsStack then ForeverUI.BagsStack() end
end
function B.Lay()
	local bags = open()
	local main = bags[0]
	if not on() or not main then
		if tabs then tabs:Hide() end
		if lock then lock:Hide() end
		B.kind, B.shade = "all", nil
		return
	end
	if not tabs then buildTabs() end
	local columns = measures(bags)
	-- all slots, or those of the chosen kind; on a tab the empty ones are left out
	local list, all, full = {}, 0, 0
	if not Get("bagQuality") then B.shade = nil end
	local function fits(link) return not B.shade or link and quality(link) == B.shade end
	for bag = 0, 4 do
		local f = bags[bag]
		if f then
			chrome(f, bag ~= 0)
			-- the first button is the last slot
			for i = f.size, 1, -1 do
				local b = _G[f:GetName() .. "Item" .. i]
				local link = GetContainerItemLink(bag, b:GetID())
				all, full = all + 1, full + (link and 1 or 0)
				if belongs(link, bag, b:GetID()) and fits(link) then list[_len(list) + 1] = b else b:Hide() end
			end
		end
	end
	local shown = 0
	for i, kind in ipairs(KINDS) do
		local t = tabs.list[i]
		local want = Get(kind[4])
		X.Shown(t, want)
		if want then
			t:ClearAllPoints()
			t:SetPoint("LEFT", tabs, "LEFT", shown * (TABS + 4), 0)
			shown = shown + 1
			local chosen = B.kind == kind[1]
			t.edge:SetVertexColor(chosen and 1 or 0.3, chosen and 0.82 or 0.3, chosen and 0 or 0.3)
			t.icon:SetVertexColor(chosen and 1 or 0.6, chosen and 1 or 0.6, chosen and 1 or 0.6)
		end
	end
	local everything, headed = B.kind == "all" and not B.shade, Get("bagSections")
	local shades, step, groups, unknown, packed = Get("bagQuality"), SLOT + GAP
	if headed then
		local items = {}
		for i, b in ipairs(list) do items[i] = { b = b, bag = b:GetParent():GetID(), slot = b:GetID() } end
		groups, unknown = S.Group(items, Get("bagAllFree"))
		for _, o in ipairs(items) do
			if o.away then o.b:Hide() end
		end
		S.Unknown("bagFolded", unknown, B.Ask)
		-- headings take room: side by side rather than higher than the screen, or it would have to shrink
		if everything then
			local room = (_M.GetHeight(UIParent) - 120) / (0.8 * Get("windowSize") * Get("bagSize") / 10000) - TOP - BOTTOM - ((shown > 0 or shades) and TABS + 6 or 0)
			columns, packed = S.Fit(groups, "bagFolded", columns, step, room, Get("bagRows") > 0)
			B.columns, B.packed = columns, packed
		else
			columns, packed = B.columns or columns, B.packed
		end
	end
	local width = columns * step - GAP
	for q = 0, 4 do
		local t = tabs.shades[q]
		X.Shown(t, shades)
		local r, g, b = GetItemQualityColor(q)
		local lit = not B.shade or B.shade == q
		t.fill:SetVertexColor(lit and r or r * 0.35, lit and g or g * 0.35, lit and b or b * 0.35)
		t.edge:SetVertexColor(B.shade == q and 1 or 0.2, B.shade == q and 0.82 or 0.2, B.shade == q and 0 or 0.2)
	end
	-- not enough room beside the tabs: a line of their own
	local below = shades and shown > 0 and shown * (TABS + 4) + 100 > width
	for q = 0, 4 do
		local t = tabs.shades[q]
		t:ClearAllPoints()
		if below then t:SetPoint("TOPRIGHT", tabs, "BOTTOMRIGHT", -(4 - q) * 20, -3) else t:SetPoint("RIGHT", tabs, "RIGHT", -(4 - q) * 20, 0) end
	end
	local top = TOP + ((shown > 0 or shades) and TABS + 6 or 0) + (below and 19 or 0)
	local rows = math.max(1, math.ceil(_len(list) / columns))
	-- a tab does not make the window jump: it stays as high as with everything
	local high
	if headed then
		high = math.max(step, S.High(groups, "bagFolded", columns, step, packed))
		S.Place(groups, { key = "bagFolded", frame = main, holder = tabs, columns = columns, packed = packed, step = step, x = SIDE, y = top,
			put = function(o, x, y) put(o.b, main, x, y) end, again = again })
		for _, g in ipairs(groups) do
			for _, o in ipairs(g.list) do
				if o.away then o.b:Hide() end
			end
		end
	else
		S.Clear("bagFolded")
		high = rows * (SLOT + GAP)
	end
	B.high = everything and high or math.max(high, B.high or 1)
	main:SetWidth(width + 2 * SIDE)
	main:SetHeight(top + B.high - GAP + BOTTOM)
	if ForeverUI.UpdatePanelCorners then ForeverUI.UpdatePanelCorners(main) end
	tabs:SetParent(main)
	tabs:SetWidth(width)
	tabs:SetHeight(TABS)
	tabs:ClearAllPoints()
	tabs:SetPoint("TOPLEFT", main, "TOPLEFT", SIDE, -TOP + 2)
	X.Shown(tabs, shown > 0 or shades or headed)
	for bag = 1, 4 do
		local f = bags[bag]
		if f then
			f:SetScale(main:GetScale())
			f:ClearAllPoints()
			f:SetAllPoints(main)
			f.foreverIn = true
		end
	end
	-- a row that is not full is the first one, at its right end, or the last one
	local before = everything and not Get("bagShortLast") and rows * columns - _len(list) or 0
	if _len(list) == 0 then before = 0 end
	for at, b in ipairs(headed and {} or list) do
		local i = at + before
		local row = math.floor((i - 1) / columns)
		put(b, main, SIDE + (i - 1 - row * columns) * (SLOT + GAP), -top - row * (SLOT + GAP))
	end
	for bag = 0, 4 do
		if bags[bag] then rises(bags[bag], false) end
	end
	level(main, bags)
	local purse = _G[main:GetName() .. "MoneyFrame"]
	if purse then
		purse:ClearAllPoints()
		purse:SetPoint("BOTTOMLEFT", main, "BOTTOMLEFT", 8, 15)
		purse:SetPoint("BOTTOMRIGHT", main, "BOTTOMRIGHT", -8, 15)
		purse:Show()
	end
	local title = main.foreverTitle
	if title then title:SetText(D["Combined Backpack"] .. (headed and "  " .. full .. "/" .. all or "")) end
	B.Lock(main)
	ForeverUI.WindowStack.Bags()
	if ForeverUI.BagsLayout then ForeverUI.BagsLayout() end
end

-- once, after all that a change of the bags sets off
local later = CreateFrame("Frame")
later:Hide()
local turned
_M.SetScript(later, "OnUpdate", function(self)
	self:Hide()
	turned = nil
	B.Lay()
	if ForeverUI.BagsStack then ForeverUI.BagsStack() end
end)
function B.Ask() later:Show() end

-- The backpack brings the other bags with it, and takes them along
local busy
local function together()
	if busy or not on() then return end
	busy = true
	if IsBagOpen(0) then
		for bag = 1, 4 do
			if (GetContainerNumSlots(bag) or 0) > 0 and not IsBagOpen(bag) then OpenBag(bag) end
		end
	else
		for bag = 1, 4 do CloseBag(bag) end
	end
	busy, turned = nil, true
	B.Ask()
end
hooksecurefunc("ToggleBackpack", together)
hooksecurefunc("OpenBackpack", together)
-- the client's counts the open bags, which here go with the backpack
local openAll = _G["OpenAllBags"]
_G["OpenAllBags"] = function(force)
	if not on() then return openAll(force) end
	if not UIParent:IsVisible() then return end
	if IsBagOpen(0) then
		if not force then ToggleBackpack() end
	else
		ToggleBackpack()
	end
end
hooksecurefunc("CloseBackpack", together)
-- The client leaves the backpack open when it was before a merchant came, and closes the other bags: the one
-- window stayed with the backpack's items only. All bags are the whole window.
local closeAll = _G["CloseAllBags"]
_G["CloseAllBags"] = function()
	if on() then ContainerFrame1.backpackWasOpen = nil end
	closeAll()
end
-- The button and the key of any bag open and close the one window: taken alone, its slots only went
-- missing from it. (What opens the backpack and then each bag in one go has them all with the first.)
local toggle = _G["ToggleBag"]
_G["ToggleBag"] = function(id)
	if not on() or busy or not id or id < 1 or id > 4 then
		toggle(id)
		if id == 0 then together() end
	elseif not turned and (GetContainerNumSlots(id) or 0) > 0 then
		ToggleBackpack()
	end
end
hooksecurefunc("ContainerFrame_OnHide", function()
	local frame = _G["this"]
	if frame and frame.foreverStop then frame.foreverStop(frame) end
	if frame and frame.foreverBare then chrome(frame, false) end
	if frame and frame.foreverFlat then rises(frame, true) end
	-- free of the window it lay in, which may lie in this one the next time
	if frame and frame.foreverIn then
		frame.foreverIn = nil
		frame:ClearAllPoints()
	end
	if not busy and on() and frame and frame:GetID() == 0 then together() end
end)

local function change(key)
	if not key then return end
	if key == "oneBag" then
		local was = IsBagOpen(0)
		CloseAllBags()
		for i = 1, NUM_CONTAINER_FRAMES do
			local f = _G["ContainerFrame" .. i]
			f:Hide()
			chrome(f, false)
			rises(f, true)
		end
		B.Lay()
		if ForeverUI.BagsApply then ForeverUI.BagsApply() end
		if was then _G["OpenAllBags"](true) end
	elseif key == "bagSize" then
		ForeverUI.WindowSize()
	else
		B.kind, B.shade = "all", nil
		B.Lay()
		if ForeverUI.BagsStack then ForeverUI.BagsStack() end
	end
end
R.Add("bags", D["One Window"], change, {
	{ "check", "oneBag", D["All Bags in One Window"], nil, false },
	{ "slider", "bagSize", D["Bag Size"], D["Of all bags, on top of Window Size. They get smaller by themselves when the screen has no room."], 125, 50, 200, 5, "%" },
	{ "slider", "bagColumns", D["Slots per Row"], nil, 10, 5, 24, 1, usable = function() return on() and Get("bagRows") == 0 end },
	{ "slider", "bagRows", D["Rows"], D["0: as many as the slots per row make. Otherwise the slots are spread over this many rows."], 0, 0, 20, 1, usable = on },
	{ "slider", "bagSlot", D["Slot Size"], nil, 37, 24, 56, 1, usable = on },
	{ "slider", "bagGap", D["Slot Spacing"], nil, 5, 0, 16, 1, usable = on },
	{ "check", "bagShortLast", D["Short Row at the Bottom"], D["The row that is not full comes last instead of first."], false, usable = function() return on() and not Get("bagSections") end },
	{ "check", "bagSections", D["Sections"], D["Items under headings: quest, equipment, consumables... A click on a heading folds it up."], true, usable = on },
	{ "check", "bagAllFree", D["All Free Slots"], D["Otherwise only one of them is shown."], true, usable = function() return on() and Get("bagSections") end },
	{ "check", "bagQuality", D["Quality Filter Row"], D["Five colors above the slots: a click shows only the items of that quality."], false, usable = on },
	{ "check", "bagTabAll", D["Show 'All' Tab"], nil, false, usable = on },
	{ "check", "bagTabGear", D["Show Equipment Tab"], nil, false, usable = on },
	{ "check", "bagTabUse", D["Show Usable Tab"], nil, false, usable = on },
	{ "check", "bagTabGoods", D["Show Trade Goods Tab"], nil, false, usable = on },
	{ "check", "bagTabQuest", D["Show Quest Tab"], nil, false, usable = on },
})

R.Add("bags", D["Bank"], function(key)
	if key == "bankSize" then ForeverUI.WindowSize() elseif key and BankFrame:IsShown() then ForeverUI.Bank.Layout() end
	-- (one that was as high as the screen goes back down when it is smaller again)
	if key and BankFrame:IsShown() then UpdateUIPanelPositions() end
end, {
	{ "slider", "bankSize", D["Bank Size"], D["On top of Window Size. It gets smaller by itself when the screen has no room."], 125, 50, 200, 5, "%" },
	{ "slider", "bankColumns", D["Slots per Row"], D["More are taken when the bank would not fit the screen."], 14, 8, 24, 1, usable = function() return Get("bankRows") == 0 end },
	{ "slider", "bankRows", D["Rows"], D["0: as many as the slots per row make. Otherwise the slots are spread over this many rows."], 0, 0, 20, 1 },
	{ "slider", "bankSlot", D["Slot Size"], nil, 37, 24, 56, 1 },
	{ "slider", "bankGap", D["Slot Spacing"], nil, 4, 0, 16, 1 },
	{ "check", "bankShortLast", D["Short Row at the Bottom"], D["The row that is not full comes last instead of first."], true, usable = function() return not Get("bankSections") end },
	{ "check", "bankSections", D["Sections"], D["Items under headings: quest, equipment, consumables... A click on a heading folds it up."], true },
	{ "check", "bankAllFree", D["All Free Slots"], D["Otherwise only one of them is shown."], true, usable = function() return Get("bankSections") end },
})

R.Add("bags", D["Position"], nil, {
	{ "button", function()
		X.DB().bagPlaces = nil
		if ForeverUI.BagsStack then ForeverUI.BagsStack() end
	end, D["Reset Bag Positions"], D["Drag a bag by its frame to move it. This puts all of them back to the right edge."] },
})
-- a click on a slot brings the bags to the front too, whichever of them it is in
if _G["ContainerFrameItemButton_OnClick"] then hooksecurefunc("ContainerFrameItemButton_OnClick", B.Front) end
end)
