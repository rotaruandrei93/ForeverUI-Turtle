ForeverUI_File(function() setfenv(1, ForeverUI_Env)
-- The client's own frames, declared as movable elements (Start.lua; the handling is in Mover.lua):
-- bars, unit frames, minimap, cast bar, buffs, loot rolls. Places are kept where they always were,
-- in ShaguTweaks_config, so those of earlier versions go on being used.
--   ActionBarPositions[frame], MoveUnitframes[frame] = { left, top } in the frame's units
--   ElementScale[frame] = size, 1 for 100 %
--   CastBarPosition = { left, bottom }; TargetOfTargetPosition, LootRollPositions[look] = { x, y }

local ForeverUI = ForeverUI or {}
_G.ForeverUI = ForeverUI

-- a separate ShaguTweaks has its own movers
if ForeverUI_OtherTweaks then return end

local Layout = ForeverUI.Layout
local N = ForeverUI.MoverTexts

ShaguTweaks_config = ShaguTweaks_config or {}
local C = ShaguTweaks_config

local applies = {}             -- run when the world is there
local function unit(frame) return _M.GetEffectiveScale(frame) / _M.GetEffectiveScale(UIParent) end

C.ElementScale = C.ElementScale or {}
-- The size of a frame, as a share of the one it has. saved(): its corner in its own units, or nil;
-- that corner stays where it is on the screen. Offsets of its default place stay the same too.
-- own: a bar that hangs on the screen itself, with the size of the bars instead of the interface's
local rescale, factor = {}, ForeverUI.Scale.Bars()
local function sizing(frame, key, saved, apply, own)
	local base = frame:GetScale()
	local sizes = C.ElementScale
	local function size() frame:SetScale(base * (own and factor or 1) * (sizes[key] or 1)) end
	size()
	if own then
		rescale[_len(rescale) + 1] = function()
			size()
			apply()
		end
	end
	return { get = function() return sizes[key] or 1 end, set = function(v)
		local p, k = saved(), (sizes[key] or 1) / v
		if p then p[1], p[2] = p[1] * k, p[2] * k end
		sizes[key] = v ~= 1 and v or nil
		size()
		apply()
		ForeverUI_Settle()
	end }
end

-- Called whenever one of the two sizes may have changed
function ForeverUI.BarScale()
	local now = ForeverUI.Scale.Bars()
	if math.abs(now - factor) < 0.001 then return end
	factor = now
	for _, fn in ipairs(rescale) do fn() end
	if ForeverUI.MainBar then
		ForeverUI.MainBar.y = nil
		ForeverUI.MainBar.Apply()
	end
	ForeverUI_Settle()
end

-- ------------------------------------------------------------------- One frame, one saved corner
-- store: table of C; key: in it; o: more fields of the element, and
--   home   { point, relative, relativePoint, x, y }: its place, for a frame the client may already
--          have put elsewhere (layout-cache.txt, where earlier versions left some)
--   after  once placed or put back
local function hold(frame, store, key, label, o)
	o = o or {}
	C[store] = C[store] or {}
	local saved = C[store]
	local function moved() return saved[key] ~= nil end
	local placed = frame.IsUserPlaced and frame:IsMovable() and frame:IsUserPlaced()
	local place = Layout.Hold(frame, moved)
	if placed and o.home then place.default(o.home[1], _G[o.home[2]] or UIParent, o.home[3], o.home[4], o.home[5]) end
	local function apply()
		local p = saved[key]
		-- low: with its frame at the edge of the screen, not only its buttons
		if p then place.at("TOPLEFT", UIParent, "BOTTOMLEFT", p[1], o.low and math.max(p[2], _M.GetHeight(frame)) or p[2]) end
	end
	applies[_len(applies) + 1] = function()
		-- a place the client kept by itself becomes one of ours
		if not saved[key] and frame.IsUserPlaced and frame:IsMovable() and frame:IsUserPlaced() and o.home then
			local left, top = frame:GetLeft(), frame:GetTop()
			place.back()
			if left and top and (math.abs(frame:GetLeft() - left) > 1 or math.abs(frame:GetTop() - top) > 1) then
				saved[key] = { left, top }
			end
		end
		apply()
		if o.after then o.after() end
	end
	apply()
	local element = { label = label, frame = frame, moved = moved,
		move = function(left, top)
			saved[key] = { left, top }
			apply()
		end,
		reset = function()
			saved[key] = nil
			place.back()
			if o.after then o.after() end
		end,
		done = o.after }
	if o.sizes then element.scale = sizing(frame, key, function() return saved[key] end, apply, o.bar and frame:GetParent() == UIParent) end
	for _, field in ipairs({ "shown", "parts", "usable", "start" }) do element[field] = o[field] end
	ForeverUI_Movable(key, element)
	return element
end

-- for the files that make theirs later
ForeverUI.Hold = hold

-- ------------------------------------------------------------------- Bars

local function relayout()
	UIParent_ManageFramePositions()
	if _G["ReputationWatchBar_Update"] then _G["ReputationWatchBar_Update"]() end
end

-- true when a frame hangs on another one: as its child, or by its anchor
local function dependsOn(frame, owner, depth)
	if not frame or frame == UIParent or depth > 12 then return false end
	if frame == owner then return true end
	if frame.GetParent and dependsOn(frame:GetParent(), owner, depth + 1) then return true end
	for i = 1, frame.GetNumPoints and _M.GetNumPoints(frame) or 0 do
		local _, other = _M.GetPoint(frame, i)
		if type(other) == "string" then other = _G[other] end
		if other and dependsOn(other, owner, depth + 1) then return true end
	end
	return false
end

local bars = {}
-- Moving one bar must not take along those that rest on it: they stay where they are
local function pinOthers(owner)
	for _, bar in ipairs(bars) do
		if bar.frame ~= owner and not (bar.progress and owner == MainMenuBar) and not bar.moved() and dependsOn(bar.frame, owner, 0) then
			local left, top = bar.frame:GetLeft(), bar.frame:GetTop()
			if left and top then bar.move(left, top) end
		end
	end
end

local function bar(name, label, prefix, count, o)
	local frame = _G[name]
	if not frame then return end
	o = o or {}
	o.bar = true
	o.start = function() pinOthers(frame) end
	o.after = relayout
	if prefix then
		-- the buttons, not the art around them
		o.parts = function()
			local p, n = prefix, count
			if name == "MainMenuBar" and BonusActionBarFrame:IsVisible() then p = "BonusActionButton" end
			if name == "ShapeshiftBarFrame" then n = GetNumShapeshiftForms() end
			if not ForeverUI.Bars or not ForeverUI.Bars.frames[p] then return { _G[p .. 1], _G[p .. n] } end
			local all = {}
			for i = 1, ForeverUI.Bars.Look({ p, o.upright }) do all[i] = _G[p .. i] end
			return all
		end
	end
	o.shown = o.shown or function()
		local hover = frame.ShaguTweaksMouseoverController
		return frame:IsVisible() or (hover and hover.enabled)
	end
	bars[_len(bars) + 1] = hold(frame, "ActionBarPositions", name, label, o)
	bars[_len(bars)].progress, bars[_len(bars)].bar = o.progress, true
end

local T = _G["ShaguTweaks"] and ShaguTweaks.T
local function reduced() return ForeverUI.Bars.Apart() end

bar("MainMenuBar", N.mainBar, "ActionButton", 12, { low = true, sizes = true })
-- what is part of the main bar grows with it, but stays where it was put
do
	local scale = bars[_len(bars)].scale
	local set = scale.set
	scale.set = function(v)
		local k = scale.get() / v
		local lists = { C.ActionBarPositions, C.EndCaps or {} }
		for _, key in ipairs({ "PetActionBarFrame", "ShapeshiftBarFrame", "MainMenuExpBar", "ReputationWatchBar", "left", "right" }) do
			for _, list in ipairs(lists) do
				if type(list[key]) == "table" then list[key] = { list[key][1] * k, list[key][2] * k } end
			end
		end
		set(v)
		if ForeverUI.MainBar then
			ForeverUI.MainBar.y = nil
			ForeverUI.MainBar.Apply()
		end
		relayout()
	end
end
bar("MultiBarBottomLeft", N.bottomLeft, "MultiBarBottomLeftButton", 12, { sizes = true })
bar("MultiBarBottomRight", N.bottomRight, "MultiBarBottomRightButton", 12, { sizes = true })
bar("MultiBarRight", N.right, "MultiBarRightButton", 12, { sizes = true, upright = true })
bar("MultiBarLeft", N.right2, "MultiBarLeftButton", 12, { sizes = true, upright = true })
bar("PetActionBarFrame", N.pet, "PetActionButton", 10, { sizes = true })
bar("ShapeshiftBarFrame", N.stance, "ShapeshiftButton", 10, { sizes = true })
-- Both go with the main bar until they have a place of their own. Up to 3.6 they could not be moved,
-- but were left behind when the main bar was: those places were nobody's choice.
if not C.ProgressFree then
	C.ProgressFree = true
	if C.ActionBarPositions and not reduced() then
		C.ActionBarPositions.MainMenuExpBar, C.ActionBarPositions.ReputationWatchBar = nil, nil
	end
end
bar("MainMenuExpBar", N.experience, nil, nil, { sizes = true, progress = true })
bar("ReputationWatchBar", N.reputation, nil, nil, { sizes = true, progress = true })
hooksecurefunc("ReputationWatchBar_Update", function()
	-- alone over the main bar, it takes the room of the experience bar
	if C.ActionBarPositions.MainMenuExpBar and not reduced() then
		ReputationWatchBar:ClearAllPoints()
		ReputationWatchBar:SetPoint("TOP", MainMenuBar, "TOP", 0, 0)
	end
end)

-- ------------------------------------------------------------------- Frames
local units = C.MoveUnitframes or {}
C.MoveUnitframes = units

hold(PlayerFrame, "MoveUnitframes", "PlayerFrame", N.player, { sizes = true, home = { "TOPLEFT", "UIParent", "TOPLEFT", -19, -4 } })
hold(TargetFrame, "MoveUnitframes", "TargetFrame", N.target, { sizes = true, home = { "TOPLEFT", "UIParent", "TOPLEFT", 250, -4 },
	shown = function() return true end })
for i = 1, 4 do
	hold(_G["PartyMemberFrame" .. i], "MoveUnitframes", "PartyMemberFrame" .. i, string.format(N.party, i), { sizes = true })
end
hold(MinimapCluster, "MoveUnitframes", "MinimapCluster", N.minimap, {
	home = { "TOPRIGHT", "UIParent", "TOPRIGHT", 0, 0 },
	parts = function() return { Minimap } end,
	after = function()
		local st = _G["ShaguTweaks"]
		if st and st.ScheduleMinimapClamp then st.ScheduleMinimapClamp() end
	end })

-- frames of the modules, once those have made them
local function late()
	T = _G["ShaguTweaks"] and ShaguTweaks.T
	bar("ShaguTweaksExtraActionBar6", N.bar6, "ShaguTweaksExtraActionBar6Button", 12, { sizes = true })
	bar("ShaguTweaksExtraActionBar7", N.bar7, "ShaguTweaksExtraActionBar7Button", 12, { sizes = true, upright = true })
	local focus = _G["ShaguTweaksFocusFrame"]
	if focus then
		hold(focus, "MoveUnitframes", "ShaguTweaksFocusFrame", N.focus, { sizes = true,
			home = { "TOPLEFT", "UIParent", "CENTER", 187.5, 175 }, shown = function() return true end })
	end
	local clock, timer = _G["MinimapClock"], _G["MinimapTimer"]
	if clock then
		-- frame rate and latency hang on the clock: outlined with it
		hold(clock, "MoveUnitframes", "Clock", N.clock, { parts = function()
			local list = { clock }
			for _, name in ipairs({ "ShaguTweaksMinimapFPS", "ShaguTweaksMinimapLatency" }) do
				if _G[name] and _G[name]:IsVisible() then list[_len(list) + 1] = _G[name] end
			end
			return list
		end })
	end
	if timer then hold(timer, "MoveUnitframes", "MinimapTimer", N.timer) end
	local own = _G["ShaguTweaks"] and ShaguTweaks.PlayerAuras
	if own and own.active then return end
	local function rebuild()
		if BuffButtons_UpdatePositions then BuffButtons_UpdatePositions() end
	end
	local function row(from, to)
		return function()
			local list = {}
			for i = from, to do
				local b = _G["BuffButton" .. i]
				if b and (i == from or b:IsVisible()) then list[_len(list) + 1] = b end
			end
			return list
		end
	end
	hold(BuffButton0, "MoveUnitframes", "BuffButton0", N.buffs, { after = rebuild, parts = row(0, 31) })
	if _G["BuffButton32"] then
		hold(_G["BuffButton32"], "MoveUnitframes", "BuffButton32", N.debuffs, { after = rebuild, parts = row(32, 47) })
	end
	if _G["TempEnchant1"] then hold(_G["TempEnchant1"], "MoveUnitframes", "TempEnchant1", N.weapon, { after = rebuild }) end
end

-- ------------------------------------------------------------------- Cast bar
do
	local place = Layout.Hold(CastingBarFrame, function() return C.CastBarPosition ~= nil end)
	local function apply()
		local p = C.CastBarPosition
		if p then place.at("BOTTOMLEFT", UIParent, "BOTTOMLEFT", p[1], p[2]) else place.back() end
	end
	applies[_len(applies) + 1] = apply
	ForeverUI_Movable("castbar", { label = N.castbar, frame = CastingBarFrame,
		shown = function() return true end,
		moved = function() return C.CastBarPosition ~= nil end,
		-- the swing timers rest on the cast bar until they have a place of their own
		start = function()
			local st = _G["ShaguTweaks"]
			if st and st.FreezeSwingBars then st.FreezeSwingBars() end
		end,
		move = function(left, top, bottom)
			C.CastBarPosition = { left, bottom }
			apply()
		end,
		reset = function()
			C.CastBarPosition = nil
			apply()
			UIParent_ManageFramePositions()
		end,
		scale = sizing(CastingBarFrame, "castbar", function() return C.CastBarPosition end, apply) })
end

-- ------------------------------------------------------------------- Target of target
if TargetofTargetFrame then
	local frame = TargetofTargetFrame
	-- the client's place, a little further from the level of the target
	frame:ClearAllPoints()
	frame:SetPoint("TOPLEFT", TargetFrame, "TOPLEFT", 113, -73)
	local place = Layout.Hold(frame, function() return C.TargetOfTargetPosition ~= nil end)
	-- moved away, it leaves its room to the target's debuffs
	local update = TargetDebuffButton_Update
	local function no() end
	TargetDebuffButton_Update = function()
		if not C.TargetOfTargetPosition then return update() end
		frame.IsShown = no
		update()
		frame.IsShown = nil
	end
	local function apply()
		local p = C.TargetOfTargetPosition
		if p then place.at("BOTTOMLEFT", UIParent, "BOTTOMLEFT", p.x / unit(frame), p.y / unit(frame)) else place.back() end
		local st = _G["ShaguTweaks"]
		if st then st.TargetOfTargetMoved = p ~= nil end
		if UnitExists("target") then TargetDebuffButton_Update() end
		if st and st.OnTargetAurasChanged then st.OnTargetAurasChanged() end
	end
	applies[_len(applies) + 1] = apply
	ForeverUI_Movable("targetoftarget", { label = N.targetoftarget, frame = frame,
		shown = function() return true end,
		moved = function() return C.TargetOfTargetPosition ~= nil end,
		follow = apply,
		move = function(left, top, bottom)
			C.TargetOfTargetPosition = { x = left * unit(frame), y = bottom * unit(frame) }
			apply()
		end,
		reset = function()
			C.TargetOfTargetPosition = nil
			apply()
		end })
end

-- ------------------------------------------------------------------- Loot rolls
-- The four hang on the first one. The Improved Roll Frames have a place of their own.
local function rolls()
	local st = _G["ShaguTweaks"]
	local improved = st and st.roll and st.roll.frames
	local list = {}
	for i = 1, 4 do list[i] = improved and improved[i] or _G["GroupLootFrame" .. i] end
	local first, look = list[1], improved and "improved" or "default"
	if not first then return end
	C.LootRollPositions = C.LootRollPositions or {}
	local saved = C.LootRollPositions
	local place = Layout.Hold(first, function() return saved[look] ~= nil end)
	local function apply()
		local p = saved[look]
		if p then place.at("BOTTOMLEFT", UIParent, "BOTTOMLEFT", p.x / unit(first), p.y / unit(first)) else place.back() end
	end
	apply()
	ForeverUI_Movable("lootrolls", { label = N.rolls, frame = first,
		shown = function() return true end,
		moved = function() return saved[look] ~= nil end,
		move = function(left, top, bottom)
			saved[look] = { x = left * unit(first), y = bottom * unit(first) }
			apply()
		end,
		reset = function()
			saved[look] = nil
			apply()
		end })
end

-- ------------------------------------------------------------------- Places of ForeverUI's former bars
-- Up to 2.0 a second set of bars and frames could be chosen, with places of its own. Whoever used it
-- (Migrate.lua) finds the same places on the ones that are left.
local FORMER = { playerframe = "PlayerFrame", targetframe = "TargetFrame", partyframe = "PartyMemberFrame1", minimap = "MinimapCluster",
	actionbar = "MainMenuBar", multibarbottomleft = "MultiBarBottomLeft", multibarbottomright = "MultiBarBottomRight",
	multibarright = "MultiBarRight", multibarleft = "MultiBarLeft", pet = "PetActionBarFrame", stances = "ShapeshiftBarFrame",
	castbar = "castbar" }
local function adopt()
	if not C.foreverAdopt then return end
	C.foreverAdopt = nil
	for id, name in pairs(FORMER) do
		local p = ForeverUIDB and ForeverUIDB.positions and ForeverUIDB.positions[id]
		local element = ForeverUI_Movables.byID[name]
		if p and p.scale and element and element.scale then element.scale.set(p.scale) end
		if p and p.point and element and not element.moved() then
			local frame = element.frame
			local k, fx, fy = unit(frame), Layout.Fractions(p.point)
			local gx, gy = Layout.Fractions(p.relativePoint or p.point)
			local left = (gx * _M.GetWidth(UIParent) + p.x) / k - fx * _M.GetWidth(frame)
			local bottom = (gy * _M.GetHeight(UIParent) + p.y) / k - fy * _M.GetHeight(frame)
			element.move(left, bottom + _M.GetHeight(frame), bottom)
		end
	end
end

-- ------------------------------------------------------------------- Another size of the interface
-- Places are kept from the lower left corner of the screen, in its units. With another size or
-- resolution the screen has more or fewer of them: what sat at an edge has to stay at that edge, and
-- what sat around the middle around the middle. PositionScreen = { width, height } they are made for.

-- which part of the added length lies before something from a to b on a screen of this length
local function share(a, b, length, wide)
	if wide then return 0.5 end
	if a < 100 and a <= length - b then return 0 end
	if length - b < 100 then return 1 end
	if math.abs((a + b) / 2 - length / 2) < length / 6 then return 0.5 end
	return (a + b) / 2 < length / 2 and 0 or 1
end

-- what belongs to the main bar, which is in the middle and wider than a third of the screen
local MIDDLE = {}
for _, id in ipairs({ "MainMenuBar", "MultiBarBottomLeft", "MultiBarBottomRight", "ShapeshiftBarFrame", "PetActionBarFrame",
	"MainMenuExpBar", "ReputationWatchBar", "eagleleft", "eagleright", "castbar", "ForeverUIGCD" }) do MIDDLE[id] = true end

local BARS = { eagleleft = true, eagleright = true, ForeverUIMenuPanel = true, ForeverUIBagPanel = true }
local function shift(element, dx, dy, old)
	local frame = ForeverUI_FrameOf(element)
	if not frame or not frame:GetLeft() or not frame:GetTop() then return end
	-- only those that hang on that corner: others follow the screen by themselves
	local _, relative, corner = _M.GetPoint(frame, 1)
	if corner ~= "BOTTOMLEFT" or not (relative == UIParent or relative == "UIParent" or relative == nil) then return end
	local k = unit(frame)
	-- the bars in units of their own: those of the interface may change without them
	if BARS[element.id] or element.bar then k = k / ForeverUI.Scale.Bars() end
	local left, bottom = frame:GetLeft() * k, frame:GetBottom() * k
	local wide, high = _M.GetWidth(frame) * k, _M.GetHeight(frame) * k
	-- Still where the last change put it: on from the same edge and the same reckoned place, so that
	-- it comes back to where it was when the size does
	local fit = element.foreverFit
	if fit and math.abs(fit.atX - left) < 1.5 and math.abs(fit.atY - bottom) < 1.5 then
		left, bottom = fit.x, fit.y
	else
		local bar = MIDDLE[element.id] and math.abs(left + wide / 2 - old[1] / 2) < 620
		fit = { shareX = share(left, left + wide, old[1], bar), shareY = share(bottom, bottom + high, old[2]),
			-- what somebody put over an edge stays there, nothing else gets there
			outX = left < -1 or left + wide > old[1] + 1, outY = bottom < -1 or bottom + high > old[2] + 1 }
		element.foreverFit = fit
	end
	fit.x, fit.y = left + fit.shareX * dx, bottom + fit.shareY * dy
	fit.atX, fit.atY = fit.x, fit.y
	if not fit.outX and wide <= old[1] + dx then fit.atX = math.max(0, math.min(fit.x, old[1] + dx - wide)) end
	if not fit.outY and high <= old[2] + dy then fit.atY = math.max(0, math.min(fit.y, old[2] + dy - high)) end
	element.move(fit.atX / k, (fit.atY + high) / k, fit.atY / k)
end

-- Up to 3.2 the size could change without the places: rows over the main bar that are only out of
-- line with it go back to where they belong
local function straighten()
	local all = ForeverUI_Movables.byID
	if not all.MainMenuBar or all.MainMenuBar.moved() then return end
	for _, name in ipairs({ "MultiBarBottomLeft", "MultiBarBottomRight", "ShapeshiftBarFrame", "PetActionBarFrame" }) do
		local element = all[name]
		if element and element.moved() then
			local frame = element.frame
			local left, top, bottom = frame:GetLeft(), frame:GetTop(), frame:GetBottom()
			element.reset()
			if left and top and bottom and (not frame:GetTop() or math.abs(frame:GetTop() - top) > 14) then element.move(left, top, bottom) end
		end
	end
end

local fitter = CreateFrame("Frame")
fitter:Hide()
_M.SetScript(fitter, "OnUpdate", function(self, elapsed)
	self.wait = self.wait - elapsed
	if self.wait > 0 then return end
	self:Hide()
	local W, H = ForeverUI.Scale.Size()
	local first = not C.PositionScreen
	local old = C.PositionScreen or ForeverUI.Scale.before or { W, H }
	C.PositionScreen = { W, H }
	-- the same for the bars, whose units are others
	local f = ForeverUI.Scale.Bars()
	local BW, BH = W / f, H / f
	local before = C.PositionBars or old
	C.PositionBars = { BW, BH }
	local moved = math.abs(W - old[1]) > 1 or math.abs(H - old[2]) > 1
	local bars = math.abs(BW - before[1]) > 1 or math.abs(BH - before[2]) > 1
	if moved or bars then
		for _, id in ipairs(ForeverUI_Movables.order) do local id = id;
			local element = ForeverUI_Movables.byID[id]
			-- one that fails must not keep the others from their place
			local ok, message = pcall(function()
				if not element.moved() then return end
				if BARS[id] or element.bar then
					if bars then shift(element, BW - before[1], BH - before[2], before) end
				elseif moved then
					shift(element, W - old[1], H - old[2], old)
				end
			end)
			if not ok and not element.foreverOdd then
				element.foreverOdd = true
				geterrorhandler()("ForeverUI, " .. id .. ": " .. tostring(message))
			end
		end
	end
	if first then straighten() end
end)
local entered
function ForeverUI.Refit()
	if not entered then return end
	fitter.wait = 0.1
	fitter:Show()
end

local watcher = CreateFrame("Frame")
_M.RegisterEvent(watcher, "PLAYER_ENTERING_WORLD")
_M.SetScript(watcher, "OnEvent", function(self)
	-- a frame later: the modules place theirs on the same event
	_M.SetScript(self, "OnUpdate", function()
		_M.SetScript(self, "OnUpdate", nil)
		if not self.ready then
			self.ready = true
			late()
			rolls()
			adopt()
		end
		for _, apply in ipairs(applies) do apply() end
		relayout()
		-- once the modules have placed theirs too
		entered = true
		fitter.wait = 0.2
		fitter:Show()
	end)
end)
end)
