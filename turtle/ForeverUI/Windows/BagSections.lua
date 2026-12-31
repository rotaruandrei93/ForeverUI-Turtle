ForeverUI_File(function() setfenv(1, ForeverUI_Env)
-- Items under headings, in the one window of all bags and in the bank: potions with potions, armor with
-- armor. What has no heading of its own lies on top with the free slots. Only where a slot is shown changes,
-- nothing is moved from one to another.

local ForeverUI = ForeverUI or {}
_G.ForeverUI = ForeverUI

local X, D = ForeverUI.Extras, ForeverUI.PanelTexts
local S = {}
ForeverUI.BagSections = S

local HEAD, REST = 22, 4
local PARTS = { { "top" }, { "weapon", D["Weapons"] }, { "armor", D["Armor"] }, { "potion", D["Potions"] }, { "food", D["Food & Drink"] },
	{ "use", D["Consumables"] }, { "quest", D["Quest Items"] }, { "reagent", D["Reagents"] }, { "goods", D["Trade Goods"] },
	{ "recipe", D["Recipes"] }, { "ammo", D["Ammunition"] }, { "junk", D["Junk"] } }
-- the client calls all of these only "Consumable": their pictures tell more
local FOOD = { "inv_misc_food", "inv_drink", "inv_misc_fish", "spell_misc_food" }

-- its heading, and by what it is put in order below that; nil when the client does not know the item yet
local function part(link, picture)
	local name, _, quality, _, _, group, sub, _, place = GetItemInfo(X.ItemID(link) or 0)
	if not name then return nil end
	local class = X.Kind(group)
	picture = string.lower(picture or "")
	sub = sub or ""
	if quality == 0 then return "junk", sub, 0, name end
	if class == "weapon" then return "weapon", sub, quality, name end
	if class == "armor" then return "armor", place or "", quality, name end
	if class == "consumable" then
		if string.find(picture, "inv_potion", 1, true) then return "potion", picture, quality, name end
		for _, word in ipairs(FOOD) do
			if string.find(picture, word, 1, true) then return "food", picture, quality, name end
		end
		return "use", picture, quality, name
	end
	if class == "goods" or class == "reagent" or class == "recipe" then return class, sub, quality, name end
	if class == "projectile" then return "ammo", sub, quality, name end
	-- (keys are of no kind the auction house has, as what belongs to a quest)
	if class == nil and not string.find(picture, "_key_", 1, true) then return "quest", "", quality, name end
	-- the hearthstone before the others
	return "top", X.ItemID(link) == 6948 and "" or "~" .. sub, quality, name
end
local function before(a, b)
	if a.free ~= b.free then return b.free end
	if a.sub ~= b.sub then return a.sub < b.sub end
	if a.quality ~= b.quality then return a.quality > b.quality end
	if a.name ~= b.name then return a.name < b.name end
	return a.at < b.at
end

-- list: { b = its button, bag =, slot = }. Answers the parts that have something, in their order, and
-- true when the client did not know all of the items
function S.Group(list, all)
	local by, unknown, free = {}, false, 0
	for at, o in ipairs(list) do
		local link, kind = GetContainerItemLink(o.bag, o.slot), "top"
		o.at, o.free, o.sub, o.quality, o.name = at, not link, "~", 0, ""
		if link then
			local k, sub, quality, name = part(link, (GetContainerItemInfo(o.bag, o.slot)))
			if k then kind, o.sub, o.quality, o.name = k, sub, quality or 0, name else unknown = true end
		else
			free = free + 1
		end
		-- one free slot is enough to put things on
		if link or all or free == 1 then
			by[kind] = by[kind] or {}
			table.insert(by[kind], o)
		else
			o.away = true
		end
	end
	local groups = {}
	for _, p in ipairs(PARTS) do
		if by[p[1]] then
			table.sort(by[p[1]], before)
			groups[_len(groups) + 1] = { id = p[1], title = p[2], list = by[p[1]] }
		end
	end
	return groups, unknown
end

local function folds(key)
	local db = X.DB()
	db[key] = db[key] or {}
	return db[key]
end
local ruler
local function wide(text)
	if not ruler then
		ruler = _M.CreateFontString(UIParent, nil, "ARTWORK", "GameFontNormal")
		ruler:Hide()
	end
	ruler:SetText(text)
	return ruler:GetStringWidth() + 12
end
local function title(g, closed) return closed and "+ " .. g.title .. "  |cffa0a0a0" .. _len(g.list) .. "|r" or g.title end
-- Where each of them lies: one below the other, or, when packed, the small ones side by side.
-- Answers how high all of it is.
local function plan(groups, key, columns, step, packed)
	local shut, all = folds(key), columns * step
	local x, y, high = 0, 0, 0
	for _, g in ipairs(groups) do
		g.closed = g.title and shut[g.id]
		g.head = g.title and HEAD or 0
		local rows = g.closed and 0 or math.ceil(_len(g.list) / columns)
		local w = rows > 1 and all or rows * _len(g.list) * step
		if g.title then w = math.max(w, wide(title(g, g.closed))) else w = all end
		if high > 0 and (not packed or x + w > all) then x, y, high = 0, y + high + REST, 0 end
		g.x, g.y = x, y
		x, high = x + w + step / 2, math.max(high, g.head + rows * step)
	end
	return y + high
end
-- How many slots in a row, and whether packed: as many as asked for, one group below the other, as long as
-- that is not higher than the room; then side by side, then a little wider
function S.Fit(groups, key, columns, step, room, fixed)
	if plan(groups, key, columns, step) <= room then return columns end
	if fixed then return columns, true end
	for more = 0, math.ceil(columns * 0.6) do
		if plan(groups, key, columns + more, step, true) <= room then return columns + more, true end
	end
	return columns, true
end
S.High = plan

local heads = {}
local function head(key, frame, i, again)
	heads[key] = heads[key] or {}
	local h = heads[key][i]
	if not h then
		h = CreateFrame("Button", nil, frame)
		h:SetHeight(HEAD)
		h.text = _M.CreateFontString(h, nil, "ARTWORK", "GameFontNormal")
		h.text:SetPoint("LEFT", h, "LEFT", 1, 0)
		_M.SetScript(h, "OnClick", function(self)
			local shut = folds(key)
			shut[self.part] = not shut[self.part] or nil
			PlaySound("igMainMenuOptionCheckBoxOn")
			again()
		end)
		_M.SetScript(h, "OnEnter", function(self) self.text:SetTextColor(1, 1, 1) end)
		_M.SetScript(h, "OnLeave", function(self) self.text:SetTextColor(1, 0.82, 0) end)
		heads[key][i] = h
	end
	return h
end
function S.Clear(key, from)
	for i = from or 1, _len((heads[key] or {})) do heads[key][i]:Hide() end
end
-- o: key, frame (the window), holder (whose level the headings have), columns, packed, step, x, y (downwards),
-- put(item, x, y), again (lays all of it anew)
function S.Place(groups, o)
	local n = 0
	plan(groups, o.key, o.columns, o.step, o.packed)
	for _, g in ipairs(groups) do
		if g.title then
			n = n + 1
			local h = head(o.key, o.holder, n, o.again)
			h.part = g.id
			h.text:SetText(title(g, g.closed))
			h:SetWidth(wide(title(g, g.closed)))
			h:SetFrameLevel(o.holder:GetFrameLevel() + 2)
			h:ClearAllPoints()
			h:SetPoint("TOPLEFT", o.frame, "TOPLEFT", o.x + g.x, -o.y - g.y)
			h:Show()
		end
		for i, item in ipairs(g.list) do
			item.away = g.closed
			if not g.closed then
				local row = math.floor((i - 1) / o.columns)
				o.put(item, o.x + g.x + (i - 1 - row * o.columns) * o.step, -o.y - g.y - g.head - row * o.step)
			end
		end
	end
	S.Clear(o.key, n + 1)
end

-- What the client did not know it asks for: once more in a moment, a few times
local waiting, tries = {}, {}
local later = CreateFrame("Frame")
later:Hide()
_M.SetScript(later, "OnUpdate", function(self, elapsed)
	self.left = self.left - elapsed
	if self.left > 0 then return end
	self:Hide()
	local list = waiting
	waiting = {}
	for _, again in pairs(list) do again() end
end)
function S.Unknown(key, unknown, again)
	if not unknown then
		tries[key] = nil
		return
	end
	tries[key] = (tries[key] or 0) + 1
	if tries[key] > 5 then return end
	waiting[key] = again
	later.left = 1
	later:Show()
end
end)
