ForeverUI_File(function() setfenv(1, ForeverUI_Env)
-- Places of the frames ForeverUI makes itself (objectives, raid, durability...): a default anchor
-- on the screen, the player's own place and size in ForeverUIDB.positions. They join the list of
-- movable elements (Start.lua); the moving is in Mover.lua.

ForeverUI = ForeverUI or {}

-- 1.12 locks nothing in combat: at once. The windows call these.
local quiet = CreateFrame("Frame")
ForeverUI.OutOfCombatWatcher = quiet
function ForeverUI.OutOfCombat(fn)
	fn()
end

-- Puts a client frame out of use. Hiding is not enough: its own code shows it again.
function ForeverUI.Suppress(frame)
	if not frame or frame.foreverSuppressed then return end
	if frame.UnregisterAllEvents then _M.UnregisterAllEvents(frame) end
	frame:Hide()
	if frame.HookScript then
		_M.HookScript(frame, "OnShow", function(self) self:Hide() end)
	end
	frame.foreverSuppressed = true
end

local Layout = {}
ForeverUI.Layout = Layout
Layout.systems = {}   -- id -> { frame, label, defaults, base }
Layout.order = {}

local L = ForeverUI.L

function Layout.Say(message)
	DEFAULT_CHAT_FRAME:AddMessage("|cffffd100ForeverUI|r: " .. message)
end
local say = Layout.Say

local function positions()
	ForeverUIDB = ForeverUIDB or {}
	ForeverUIDB.positions = ForeverUIDB.positions or {}
	return ForeverUIDB.positions
end

function Layout.IsDefault(id)
	local p = positions()[id]
	return not (p and p.point)
end

function Layout.Scale(id)
	local p = positions()[id]
	return p and p.scale or 1
end

-- The offsets are in the frame's units at 100 %, so that a size keeps the anchor in place
function Layout.Apply(id)
	local system = Layout.systems[id]
	if not system then return end
	if system.apply then
		system.apply()
		return
	end
	local p = positions()[id]
	local anchor, scale = p and p.point and p or system.defaults, p and p.scale or 1
	system.frame:SetScale(system.base * scale)
	system.frame:ClearAllPoints()
	system.frame:SetPoint(anchor.point, UIParent, anchor.relativePoint, anchor.x / scale, anchor.y / scale)
end

function Layout.SetScale(id, scale)
	local p = positions()[id] or {}
	p.scale = scale ~= 1 and scale or nil
	positions()[id] = next(p) and p or nil
	Layout.Apply(id)
end

function Layout.Reset(id)
	positions()[id] = nil
	Layout.Apply(id)
end

function Layout.SetDefaults(id, point, relativePoint, x, y)
	Layout.systems[id].defaults = { point = point, relativePoint = relativePoint, x = x, y = y }
	if Layout.IsDefault(id) then Layout.Apply(id) end
end

-- Fractions of a box for an anchor point: x from the left, y from the bottom
local function fractions(point)
	return string.find(point, "LEFT") and 0 or string.find(point, "RIGHT") and 1 or 0.5,
		string.find(point, "BOTTOM") and 0 or string.find(point, "TOP") and 1 or 0.5
end
Layout.Fractions = fractions

-- units of a frame in those of the screen
local function unit(frame) return _M.GetEffectiveScale(frame) / _M.GetEffectiveScale(UIParent) end

-- left, bottom in the frame's units. Kept from the point the element hangs on, so that a list goes
-- on growing the same way, and stays by its edge of the screen at another resolution.
function Layout.Move(id, left, bottom)
	local system = Layout.systems[id]
	local frame, point = system.frame, system.defaults.point
	local k, scale, fx, fy = unit(frame), Layout.Scale(id), fractions(point)
	local p = positions()[id] or {}
	p.point, p.relativePoint = point, point
	p.x = ((left + fx * _M.GetWidth(frame)) - fx * _M.GetWidth(UIParent) / k) * scale
	p.y = ((bottom + fy * _M.GetHeight(frame)) - fy * _M.GetHeight(UIParent) / k) * scale
	positions()[id] = p
	Layout.Apply(id)
end

-- point..y: the default anchor, on the screen
function Layout.Register(frame, id, label, point, relativePoint, x, y)
	Layout.systems[id] = { frame = frame, label = label, base = frame:GetScale(),
		defaults = { point = point, relativePoint = relativePoint, x = x, y = y } }
	table.insert(Layout.order, id)
	_M.SetClampedToScreen(frame, true)
	if frame:GetFrameStrata() ~= Layout.STRATA then frame:SetFrameStrata(Layout.STRATA) end
	Layout.Apply(id)
	ForeverUI_Movable(id, { label = label, frame = frame,
		shown = function() return frame:IsVisible() end,
		moved = function() return not Layout.IsDefault(id) end,
		move = function(left, top, bottom) Layout.Move(id, left, bottom) end,
		reset = function() Layout.Reset(id) end,
		scale = { get = function() return Layout.Scale(id) end, set = function(v) Layout.SetScale(id, v) end } })
	return frame
end

-- Takes hold of a frame that others go on placing (the client, a module): while moved() is true
-- their anchors are only written down, so the frame stays where the player put it and can always
-- go back to where it would be by now. Works on textures too.
function Layout.Hold(region, moved)
	local set, clear, own = region.SetPoint, region.ClearAllPoints, {}
	for i = 1, region.GetNumPoints and _M.GetNumPoints(region) or 1 do
		local point, relative, relativePoint, x, y = _M.GetPoint(region, i)
		if point then own[_len(own) + 1] = { point, relative or region:GetParent(), relativePoint, x, y } end
	end
	region.ClearAllPoints = function(self)
		own = {}
		if not moved() then clear(self) end
	end
	region.SetPoint = function(self, a, b, c, d, e)
		local anchor = { a, b, c, d, e }
		for i, old in ipairs(own) do
			if old[1] == a then
				own[i], anchor = anchor, nil
				break
			end
		end
		if anchor then own[_len(own) + 1] = anchor end
		if not moved() then set(self, a, b, c, d, e) end
	end
	local place = {}
	function place.at(point, relative, relativePoint, x, y)
		clear(region)
		set(region, point, relative, relativePoint, x, y)
	end
	function place.back()
		clear(region)
		for _, p in ipairs(own) do set(region, p[1], p[2], p[3], p[4], p[5]) end
	end
	-- the place it has when others do not say
	function place.default(point, relative, relativePoint, x, y)
		own = { { point, relative, relativePoint, x, y } }
	end
	return place
end

-- A client frame the client itself keeps placing (UIParent_ManageFramePositions): its anchors go on
-- being its default place, and are ignored while the player's own is in use.
function Layout.RegisterClientFrame(frame, id, label)
	local system = { frame = frame, label = label, base = frame:GetScale(), defaults = { point = "TOPRIGHT" } }
	local place = Layout.Hold(frame, function() return not Layout.IsDefault(id) end)
	Layout.systems[id] = system
	table.insert(Layout.order, id)
	local function apply()
		local p = positions()[id]
		frame:SetScale(system.base * Layout.Scale(id))
		if p and p.point then
			place.at(p.point, UIParent, p.relativePoint, p.x / Layout.Scale(id), p.y / Layout.Scale(id))
		else
			place.back()
		end
	end
	system.apply = apply
	apply()
	ForeverUI_Movable(id, { label = label, frame = frame,
		shown = function() return frame:IsVisible() end,
		moved = function() return not Layout.IsDefault(id) end,
		move = function(left, top, bottom) Layout.Move(id, left, bottom) end,
		reset = function() Layout.Reset(id) end,
		scale = { get = function() return Layout.Scale(id) end, set = function(v)
			Layout.SetScale(id, v)
		end } })
	return frame
end

-- ---------- Draw order
-- The playing screen is in LOW, with its levels, and MEDIUM holds only the windows and bags: any
-- of them is drawn over any element of the playing screen.
Layout.STRATA = "LOW"
local CLIENT_FRAMES = { "MainMenuBar", "DurabilityFrame" }
for i = 1, NUM_PET_ACTION_SLOTS or 10 do
	CLIENT_FRAMES[_len(CLIENT_FRAMES) + 1] = "PetActionButton" .. i
end
for _, name in ipairs(CLIENT_FRAMES) do
	local f = _G[name]
	if f and f:GetFrameStrata() ~= Layout.STRATA then f:SetFrameStrata(Layout.STRATA) end
end

-- the armored figure beside the minimap
if DurabilityFrame then Layout.RegisterClientFrame(DurabilityFrame, "durability", ForeverUI.MoverTexts.durability) end

SLASH_FOREVERUI1 = "/fui"
SLASH_FOREVERUI2 = "/foreverui"

SlashCmdList["FOREVERUI"] = function(message)
	local command, argument = string.match(message or "", "^(%S*)%s*(.*)$")
	command, argument = string.lower(command or ""), argument or ""
	if command == "" or command == "settings" or command == "options" or command == "config" then
		ForeverUI.Options.Toggle()
	elseif command == "setup" or command == "welcome" then
		ForeverUI.Welcome.Open()
	elseif command == "move" or command == "edit" then
		ForeverUI.Mover.Hold(not ForeverUI.Mover.held)
	elseif command == "reset" then
		local list = ForeverUI_Movables
		if argument == "" then
			ForeverUI.Mover.Reset()
			say(L.LAYOUT_RESET_ALL)
		elseif list.byID[argument] then
			list.byID[argument].reset()
			say(L.LAYOUT_RESET_ONE .. argument)
		else
			say(L.LAYOUT_UNKNOWN_ELEMENT .. argument)
		end
	elseif command == "scale" then
		local percent = tonumber((string.gsub(argument, "%%", "")))
		-- 0.7 as well as 70
		if percent and percent <= 2 then percent = percent * 100 end
		if percent then ForeverUI.Scale.Set(percent) end
		say(string.format(L.SCALE_NOW, ForeverUI.Scale.Get()))
		say(ForeverUI.Scale.Report())
	elseif command == "tooltip" then
		ForeverUI.Tooltips.Who()
	elseif command == "cooldowns" then
		ForeverUI.Cooldowns.Toggle()
	elseif command == "list" then
		say(L.LAYOUT_LIST_HEADER)
		for _, id in ipairs(ForeverUI_Movables.order) do
			local element = ForeverUI_Movables.byID[id]
			DEFAULT_CHAT_FRAME:AddMessage(string.format("   %s (%s)%s", id, element.label, element.moved() and L.LAYOUT_LIST_MOVED or ""))
		end
	else
		say(L.LAYOUT_HELP)
	end
end
end)
