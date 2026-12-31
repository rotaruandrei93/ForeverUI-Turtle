<<<<
	local k = math.min(1, UIParent:GetWidth() / (f.frame:GetWidth() + f.extraW),
====
	local k = math.min(P.size or 1, UIParent:GetWidth() / (f.frame:GetWidth() + f.extraW),
>>>>
<<<<
-- ---------- Client panels kept on screen
====
-- after another size was chosen
function P.refit()
	for _, f in pairs(fits) do fit(f) end
	P.chain()
end

-- ---------- Client panels kept on screen
>>>>
<<<<
local fits = {}
====
-- The spellbook hangs in the middle of the screen by itself, but the client counts it among the
-- windows at the left and pushed the character sheet away for it, to where the book covered it. As
-- the one that gives way to all others, it leaves them their place.
if UIPanelWindows and UIPanelWindows["SpellBookFrame"] then UIPanelWindows["SpellBookFrame"].pushable = 8 end

-- Which key keeps the place of a window that was dragged; the part of it that is seen; how far its
-- tabs reach over its right edge
local DRAGGED = { CharacterFrame = "sheet", InspectFrame = "inspection", TradeSkillFrame = "professions",
	ForeverUIProfessionsBook = "professions", FriendsFrame = "social", SpellBookFrame = "spellbook", ForeverUITalentFrame = "talents" }
local SIDE_TABS = { ForeverUIProfessionsBook = 57, TradeSkillFrame = 57, SpellBookFrame = 57, BankFrame = 0 }
-- those that the client only has one of at a time: the next takes the place of the last
local TALKS = { GossipFrame = 1, QuestFrame = 1, MerchantFrame = 1, TaxiFrame = 1, TabardFrame = 1, GuildRegistrarFrame = 1, PetitionFrame = 1,
	BattlefieldFrame = 1, PetStableFrame = 1, ClassTrainerFrame = 1, CustomMerchantFrame = 1, MailFrame = 1, BankFrame = 1, AuctionFrame = 1 }
local fits = {}
local function seen(frame)
	for _, f in pairs(fits) do
		if f.panel == frame or f.frame == frame then return f.frame, f end
	end
	local social = frame == _G["FriendsFrame"] and ForeverUI.Social and ForeverUI.Social.frame
	return social or frame
end
-- how much of the screen's width it needs beside another
local function roomOf(frame)
	local body = seen(frame)
	local k, name = relativeScale(body), frame:GetName()
	local w = frame.foreverRoom and frame.foreverRoom * k or (body:GetWidth() + (SIDE_TABS[name] or 0)) * k + 8
	-- (the mail window with a letter beside it, the auctions with the dressing room, the guild with its rights)
	if name == "MailFrame" and _G["OpenMailFrame"] and _G["OpenMailFrame"]:IsVisible() then w = w + _G["OpenMailFrame"]:GetWidth() * k end
	if name == "AuctionFrame" and _G["AuctionDressUpFrame"] and _G["AuctionDressUpFrame"]:IsVisible() then w = w + 180 * k end
	return w
end

-- Whichever window opens goes to the right of those that are open, and none of them makes room by
-- moving over. The client asks a rank for that: it is told the one that has this answer.
local function prepare(frame)
	local info = UIPanelWindows[frame:GetName() or ""]
	if not info or frame:IsShown() then return end
	if info.area == "doublewide" then info.area = "left" end
	if info.area ~= "left" then return end
	info.width = roomOf(frame)
	local left, center, right = GetUIPanel("left"), GetUIPanel("center"), GetUIPanel("right")
	local function rank(f) return f and (UIPanelWindows[f:GetName()] or {}).pushable or 0 end
	for _, f in ipairs({ left or false, center or false, right or false }) do
		if f and TALKS[f:GetName()] and TALKS[frame:GetName()] then
			-- (alone the client replaces it)
			if f == left and not center then info.pushable = 0 UIPanelWindows[f:GetName()].pushable = 0 return end
			HideUIPanel(f)
			return prepare(frame)
		end
	end
	if right then info.pushable = rank(right) + 1
	elseif center then info.pushable = rank(center) + 1
	elseif left then info.pushable = math.max(1, rank(left)) end
end
if type(ShowUIPanel) == "function" then
	local show = ShowUIPanel
	_G["ShowUIPanel"] = function(frame, force)
		if frame and frame.GetName then prepare(frame) end
		return show(frame, force)
	end
end

-- where the open bags begin, when they lie at the right
local function bagsAt()
	local x
	for i = 1, NUM_CONTAINER_FRAMES do
		local bag = _G["ContainerFrame" .. i]
		if bag and bag:IsVisible() and bag:GetLeft() then
			local left = bag:GetLeft() * relativeScale(bag)
			if not x or left < x then x = left end
		end
	end
	return x
end

-- The client puts them side by side, but in numbers of the screen, which a window with a size of its
-- own counts in its own. The spellbook and the talents alone hang in the middle: what opens beside
-- them follows there, and all go to the left as far as it needs.
local EDGE = 16
local chaining
local function chain()
	if chaining or not GetUIPanel or InCombatLockdown() then return end
	local list, all = {}, 0
	for _, area in ipairs({ "left", "center", "right" }) do
		local frame = GetUIPanel(area)
		local name = frame and frame:GetName()
		local info = name and UIPanelWindows[name]
		if info and info.area == "left" and frame:IsShown() and not positions()[DRAGGED[name] or name] then
			local body, fitted = seen(frame)
			local o = { frame = frame, body = body, fit = fitted, name = name, room = roomOf(frame) }
			info.width = o.room
			table.insert(list, o)
			all = all + o.room
		end
	end
	local first = list[1]
	if not first then return end
	chaining = true
	local W, x = UIParent:GetWidth(), EDGE
	if first.fit then
		x = W / 2 + first.fit.x - first.body:GetWidth() * relativeScale(first.body) / 2
		if list[2] then x = math.max(EDGE, math.min(x, W - 8 - all)) end
		-- clear of the bags too, if there is room for both
		local bags = bagsAt()
		if bags and x + all > bags and EDGE + all <= bags then x = bags - all end
	end
	local top = UIParent.TOP_OFFSET or -104
	for _, o in ipairs(list) do
		local k = relativeScale(o.body)
		if o.fit then
			o.fit.at = x + o.body:GetWidth() * k / 2 - W / 2
			o.fit.place()
		else
			k = relativeScale(o.frame)
			-- (inspecting as high up as the character window)
			local y = o.name == "InspectFrame" and _G["CharacterFrame"] and top * _G["CharacterFrame"]:GetScale() / k or top
			o.frame:ClearAllPoints()
			o.frame:SetPoint("TOPLEFT", UIParent, "TOPLEFT", x / k, y)
		end
		x = x + o.room
	end
	chaining = nil
end
P.chain = chain
-- the bags opened, closed or changed their size
local bagged = CreateFrame("Frame")
bagged:Hide()
bagged:SetScript("OnUpdate", function(self)
	self:Hide()
	if ForeverUI.OneBag then ForeverUI.OneBag.Windows() end
	chain()
end)
for _, name in ipairs({ "ContainerFrame_OnShow", "ContainerFrame_OnHide", "updateContainerFrameAnchors" }) do
	if type(_G[name]) == "function" then hooksecurefunc(name, function() bagged:Show() end) end
end
function P.Bags() bagged:Show() end
-- the windows that are open: where they lie on the screen, and the room they need
function P.Open()
	local list = {}
	for name, info in pairs(UIPanelWindows) do
		local frame = _G[name]
		if (info.area == "left" or info.area == "doublewide") and frame and frame.IsVisible and frame:IsVisible() then
			local body = seen(frame)
			if body:GetLeft() then
				local k = relativeScale(body)
				table.insert(list, { frame = frame, room = roomOf(frame),
					box = { body:GetLeft() * k, body:GetBottom() * k, body:GetRight() * k, body:GetTop() * k } })
			end
		end
	end
	return list
end

>>>>
<<<<
	anchorTop(f.frame, f.x, math.min(y, CLAMP_TOP))
====
	anchorTop(f.frame, f.at or f.x, math.min(y, CLAMP_TOP))
>>>>
<<<<
-- The delegate that places the panels is local to UIParent.lua; every placement goes through
====
for _, name in ipairs({ "ShowUIPanel", "HideUIPanel", "UpdateUIPanelPositions" }) do
	if type(_G[name]) == "function" then
		hooksecurefunc(name, chain)
		hooksecurefunc(name, P.Bags)
	end
end
-- The delegate that places the panels is local to UIParent.lua; every placement goes through
>>>>
<<<<
	fits[key] = f
====
	f.place = function() fit(f) end
	fits[key] = f
>>>>
