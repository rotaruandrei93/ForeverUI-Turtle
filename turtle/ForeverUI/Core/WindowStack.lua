ForeverUI_File(function() setfenv(1, ForeverUI_Env)
-- ForeverUI: keeps the large windows (character sheet, spellbook, talents) from interleaving,
-- lets them be moved, and scales them down or raises them on a small screen. Each window sets
-- explicit frame levels relative to its root, so two roots of the same strata mix on screen,
-- and Raise only lifts the root. Open windows are stacked back to front instead; an opened or
-- clicked window comes to the front.

ForeverUI = ForeverUI or {}

local P = { windows = {}, order = {} }
ForeverUI.WindowStack = P

-- Highest frame level in a subtree
local function highestLevel(frame)
	local n = frame:GetFrameLevel()
	for _, child in ipairs({ frame:GetChildren() }) do
		local m = highestLevel(child)
		if m > n then n = m end
	end
	return n
end

-- Lowest frame level in a subtree: a client frame can sit below its root
local function lowestLevel(frame)
	local n = frame:GetFrameLevel()
	for _, child in ipairs({ frame:GetChildren() }) do
		local m = lowestLevel(child)
		if m < n then n = m end
	end
	return n
end

-- Frame levels of a subtree, parents before children
local function collect(frame, list)
	table.insert(list, { frame, frame:GetFrameLevel() })
	for _, child in ipairs({ frame:GetChildren() }) do collect(child, list) end
	return list
end

-- Moves the root to a level and shifts its descendants by the same gap. Depending on the
-- client, SetFrameLevel may already move the children, so only misplaced frames are reset.
-- The gap never takes a frame below 0: clamped there, a list and its rows ended on the same
-- level and the list, which takes the mouse, caught their clicks (spellbook settings, search
-- results).
local function placeLevel(root, level)
	local gap = level - root:GetFrameLevel()
	local low = lowestLevel(root)
	if low + gap < 0 then gap = -low end
	if gap == 0 then return end
	for _, e in ipairs(collect(root, {})) do
		local wanted = e[2] + gap
		if e[1]:GetFrameLevel() ~= wanted then e[1]:SetFrameLevel(wanted) end
	end
end

-- In combat a protected root (the spellbook has secure buttons) cannot change level;
-- the other windows stack around it.
local function isBlocked(f)
	return InCombatLockdown() and f.root.IsProtected and _M.IsProtected(f.root)
end

local function openWindows()
	local l = {}
	for _, key in ipairs(P.order) do
		local f = P.windows[key]
		if f.root:IsVisible() then table.insert(l, f) end
	end
	return l
end

-- Puts the given window at the front and restacks the open windows in order
function P.bringToFront(key)
	local f = P.windows[key]
	if not f then return end
	for i, c in ipairs(P.order) do
		if c == key then table.remove(P.order, i) break end
	end
	table.insert(P.order, key)
	local level
	for _, g in ipairs(openWindows()) do
		-- Each window's lowest frame goes one level above the previous window's highest frame;
		-- the back window returns to its base level, so levels do not grow with each click.
		if not isBlocked(g) then
			if level then
				placeLevel(g.root, g.root:GetFrameLevel() + level - lowestLevel(g.root))
			else
				placeLevel(g.root, g.base)
			end
		end
		level = highestLevel(g.root) + 1
	end
end

-- Front-most open window under the mouse
local function underMouse()
	local l = openWindows()
	for i = _len(l), 1, -1 do
		for _, zone in ipairs(l[i].zones()) do
			if zone and zone:IsVisible() and MouseIsOver(zone) then return l[i] end
		end
	end
end

-- Registers a window. root: frame whose level moves; zones: function returning the frames
-- that belong to the window on screen (overflowing art, outside tabs)
function P.register(key, root, zones)
	if P.windows[key] then return end
	P.windows[key] = { key = key, root = root, zones = zones, base = root:GetFrameLevel() }
	table.insert(P.order, key)
	_M.HookScript(root, "OnShow", function() P.bringToFront(key) end)
	if root:IsVisible() then P.bringToFront(key) end
end

-- Detects clicks on the next frame: 3.3.5 has no global click event, and a click on a
-- button does not reach its parent. Nothing to do while only one window is open.
local watcher = CreateFrame("Frame")
P.watcher = watcher
local pressed = false
_M.SetScript(watcher, "OnUpdate", function()
	local down = IsMouseButtonDown("LeftButton") or IsMouseButtonDown("RightButton")
	if down and not pressed then
		local l = openWindows()
		-- Restack even when the front window is clicked: the client's Raise (toplevel roots)
		-- only lifts the root
		if _len(l) > 1 then
			local f = underMouse()
			if f then P.bringToFront(f.key) end
		end
	end
	pressed = down and true or false
end)

-- ---------- Moving
-- Saved window positions (ForeverUIDB), read on each show: saved variables load after the files
local function positions()
	ForeverUIDB = ForeverUIDB or {}
	ForeverUIDB.positions = ForeverUIDB.positions or {}
	return ForeverUIDB.positions
end

-- Scale of a frame relative to UIParent
local function relativeScale(frame)
	return _M.GetEffectiveScale(frame) / _M.GetEffectiveScale(UIParent)
end

-- Anchors a window by its top center. x, y: offset from UIParent's top center, in UIParent
-- units (anchor offsets count in the frame's own units, hence the division by its scale)
local function anchorTop(frame, x, y)
	local k = relativeScale(frame)
	frame:ClearAllPoints()
	frame:SetPoint("TOP", UIParent, "TOP", x / k, y / k)
end

-- Makes a window draggable by its title bar and remembers its position.
-- frame: window; handle: drag area; key: saved position key
-- The window is re-anchored by its top center, so width changes (small spellbook, pet
-- talents) stay centered. Out of combat only: the spellbook has secure buttons.
function P.makeMovable(frame, handle, key)
	frame:SetMovable(true)
	_M.SetClampedToScreen(frame, true)
	handle:EnableMouse(true)
	handle:RegisterForDrag("LeftButton")
	_M.SetScript(handle, "OnDragStart", function()
		if not InCombatLockdown() then frame:StartMoving() end
	end)
	_M.SetScript(handle, "OnDragStop", function()
		frame:StopMovingOrSizing()
		if InCombatLockdown() then return end
		local k = relativeScale(frame)
		local cx = frame:GetCenter()
		local ux = UIParent:GetCenter()
		local x, y = cx * k - ux, frame:GetTop() * k - UIParent:GetTop()
		anchorTop(frame, x, y)
		-- The position is ours: the client must not save it too
		if frame.SetUserPlaced then frame:SetUserPlaced(false) end
		positions()[key] = { x = x, y = y }
	end)
	local function restorePosition()
		local p = positions()[key]
		if not p or InCombatLockdown() then return end
		anchorTop(frame, p.x, p.y)
	end
	_M.HookScript(frame, "OnShow", restorePosition)
	restorePosition()
end

-- ---------- Fitting to the screen
-- camelot's checkFit (UIParentPanelManager, FrameUtil.UpdateScaleForFitSpecific): a window
-- that does not fit in UIParent with its margins is scaled down until it does. The scale goes
-- on the client panel holding the window, so the close button the panel keeps scales with it.
-- The default position is clamped like ClampUIPanelY: bottom at least 140 above the screen's,
-- top at least 10 below it.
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
	local w = frame.foreverRoom and frame.foreverRoom * k or (_M.GetWidth(body) + (SIDE_TABS[name] or 0)) * k + 8
	-- (the mail window with a letter beside it, the auctions with the dressing room, the guild with its rights)
	if name == "MailFrame" and _G["OpenMailFrame"] and _G["OpenMailFrame"]:IsVisible() then w = w + _M.GetWidth(_G["OpenMailFrame"]) * k end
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
	local W, x = _M.GetWidth(UIParent), EDGE
	if first.fit then
		x = W / 2 + first.fit.x - _M.GetWidth(first.body) * relativeScale(first.body) / 2
		if list[2] then x = math.max(EDGE, math.min(x, W - 8 - all)) end
		-- clear of the bags too, if there is room for both
		local bags = bagsAt()
		if bags and x + all > bags and EDGE + all <= bags then x = bags - all end
	end
	local top = UIParent.TOP_OFFSET or -104
	for _, o in ipairs(list) do
		local k = relativeScale(o.body)
		if o.fit then
			o.fit.at = x + _M.GetWidth(o.body) * k / 2 - W / 2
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
_M.SetScript(bagged, "OnUpdate", function(self)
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

local CLAMP_BOTTOM, CLAMP_TOP = 140, -10
-- Nothing is resized between PLAYER_LEAVING_WORLD / PLAYER_LOGOUT and PLAYER_ENTERING_WORLD:
-- moving the talent window while the client destroys the UI crashes it (Talents.lua)
local leaving = false

local function fit(f)
	if leaving or not f.panel:IsVisible() then return end
	-- the spellbook holds secure buttons: in combat, scale and anchor wait for its end
	if InCombatLockdown() then
		f.pending = true
		return
	end
	f.pending = nil
	local k = math.min(P.size or 1, _M.GetWidth(UIParent) / (_M.GetWidth(f.frame) + f.extraW),
		_M.GetHeight(UIParent) / (_M.GetHeight(f.frame) + f.extraH))
	if math.abs(f.panel:GetScale() - k) > 0.001 then f.panel:SetScale(k) end
	local p = positions()[f.key]
	if p then
		anchorTop(f.frame, p.x, p.y)
		return
	end
	-- UIParent starts at the screen's bottom: its top is its height
	local y = f.y
	local bottom = _M.GetHeight(UIParent) + y - _M.GetHeight(f.frame) * relativeScale(f.frame)
	if bottom < CLAMP_BOTTOM then y = y + CLAMP_BOTTOM - bottom end
	anchorTop(f.frame, f.at or f.x, math.min(y, CLAMP_TOP))
end

-- Scales a window down when it does not fit the screen. key: saved position key
-- (makeMovable); panel: client frame holding the window, whose scale is set; frame: the
-- window, anchored by its top center; x, y: its default offset from UIParent's top center,
-- in UIParent units; extraW, extraH: margins (checkFitExtraWidth, checkFitExtraHeight)
function P.fitToScreen(key, panel, frame, x, y, extraW, extraH)
	local f = { key = key, panel = panel, frame = frame, x = x, y = y, extraW = extraW, extraH = extraH }
	f.place = function() fit(f) end
	fits[key] = f
	_M.HookScript(panel, "OnShow", function() fit(f) end)
	_M.HookScript(frame, "OnSizeChanged", function() fit(f) end)
	fit(f)
end

-- after another size was chosen
function P.refit()
	for _, f in pairs(fits) do fit(f) end
	P.chain()
end

-- ---------- Client panels kept on screen
-- camelot's panel manager raises a panel whose bottom would come within 140 of the screen's
-- (ClampUIPanelY), up to 10 below the screen's top. 3.3.5's always puts it at the same height
-- (TOP_OFFSET, -104), so a tall panel (the bank) leaves a short screen. The clamp runs
-- after each placement, when the panel changes size and when the screen changes; in combat a
-- panel may be protected, so it waits for the end.
local AREAS = { "left", "doublewide", "center", "right" }
local clampHooked = {}

local function clampPanel(frame)
	if leaving or not frame:IsShown() or _M.GetNumPoints(frame) ~= 1 then return end
	local left, top = frame:GetLeft(), frame:GetTop()
	if not left or not top then return end
	local k = relativeScale(frame)
	local y = top * k - _M.GetHeight(UIParent)
	local bottom = _M.GetHeight(UIParent) + y - _M.GetHeight(frame) * k
	if bottom >= CLAMP_BOTTOM then return end
	local wanted = math.min(y + CLAMP_BOTTOM - bottom, CLAMP_TOP)
	if wanted <= y then return end
	frame:ClearAllPoints()
	frame:SetPoint("TOPLEFT", UIParent, "TOPLEFT", left, wanted / k)
end

-- Is the frame one of the panels the client places now
local function isPlacedPanel(frame)
	for _, area in ipairs(AREAS) do
		if GetUIPanel(area) == frame then return true end
	end
	return false
end

local clampPending = false
local function clampPanels()
	if not GetUIPanel then return end
	if InCombatLockdown() then
		clampPending = true
		return
	end
	clampPending = false
	for _, area in ipairs(AREAS) do
		local frame = GetUIPanel(area)
		if frame then
			if not clampHooked[frame] then
				clampHooked[frame] = true
				_M.HookScript(frame, "OnSizeChanged", function(self)
					if not InCombatLockdown() and isPlacedPanel(self) then clampPanel(self) end
				end)
			end
			clampPanel(frame)
		end
	end
end
for _, name in ipairs({ "ShowUIPanel", "HideUIPanel", "UpdateUIPanelPositions" }) do
	if type(_G[name]) == "function" then
		hooksecurefunc(name, chain)
		hooksecurefunc(name, P.Bags)
	end
end
-- The delegate that places the panels is local to UIParent.lua; every placement goes through
-- these globals
for _, name in ipairs({ "ShowUIPanel", "HideUIPanel", "UpdateUIPanelPositions" }) do
	if type(_G[name]) == "function" then hooksecurefunc(name, clampPanels) end
end

local fitWatcher = CreateFrame("Frame")
for _, event in ipairs({ "DISPLAY_SIZE_CHANGED", "UI_SCALE_CHANGED", "PLAYER_REGEN_ENABLED",
	"PLAYER_ENTERING_WORLD", "PLAYER_LEAVING_WORLD", "PLAYER_LOGOUT" }) do
	_M.RegisterEvent(fitWatcher, event)
end
_M.SetScript(fitWatcher, "OnEvent", function(_, event)
	if event == "PLAYER_LEAVING_WORLD" or event == "PLAYER_LOGOUT" then
		leaving = true
		return
	end
	if event == "PLAYER_ENTERING_WORLD" then leaving = false end
	for _, f in pairs(fits) do
		if event ~= "PLAYER_REGEN_ENABLED" or f.pending then fit(f) end
	end
	if event ~= "PLAYER_REGEN_ENABLED" or clampPending then clampPanels() end
end)

-- The client's raid warnings and boss emotes (RaidWarning.xml) are HIGH, above its own windows,
-- but the map, journal and loot window here have HIGH parts too: frames of one strata interleave
-- by frame level, so the messages mixed with them. One strata up, they stay above the windows.
for _, name in ipairs({ "RaidWarningFrame", "RaidBossEmoteFrame" }) do
	local f = _G[name]
	if f then
		f:SetFrameStrata("DIALOG")
	end
end
end)
