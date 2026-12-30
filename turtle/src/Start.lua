-- First file of the addon. The folder ShaguTweaks (its modules) loads next, unless
--  * it is there already as an addon of its own, or
--  * ClassicAPI, which it needs, is not.
ForeverUI_OtherTweaks = ShaguTweaks ~= nil
ForeverUI_NoTweaks = ForeverUI_OtherTweaks or not tonumber(CLASSIC_API_VERSION)

if ForeverUI_NoTweaks and not ForeverUI_OtherTweaks then
	-- the key bindings of its two extra bars are listed all the same
	for bar = 6, 7 do
		setglobal("BINDING_HEADER_STBAR" .. bar, "Action Bar " .. bar .. " (ClassicAPI)")
		for i = 1, 12 do
			setglobal("BINDING_NAME_STBAR" .. bar .. "BUTTON" .. i, "Action Bar " .. bar .. " Button " .. i)
		end
	end
end

-- Every action button of every bar: the client's own main bar (src/Bars.lua)
ForeverUI_BUTTON = 36
ForeverUI_GAP = 6

-- ------------------------------------------------------------------- What can be moved
-- One list for the whole interface. An element is declared once, by the file that has it; the
-- handling (Ctrl+Shift+Alt, dragging, snapping, sizes) is in src/Mover.lua alone. Fields:
--   label     its name on screen
--   frame     the frame, or a function giving it: left, top... are in its units
--   moved()   true while it has a place of the player's own
--   move(left, top, bottom)   puts it there and keeps the place
--   reset()   back to its own place
-- and when needed
--   parts()   the frames to outline, when not the frame itself
--   shown()   false: not now (by default: while the frame is visible)
--   usable()  false: not in use at all
--   preview(on)   shows something in place of an element that is often hidden
--   start(), done()   around a drag
--   follow()   takes its place again after another element was moved or resized
--   resize(width, height)   given a corner to pull
--   scale     { get = , set = }: size with the mouse wheel, 1 for 100 %
ForeverUI_Movables = { order = {}, byID = {} }

-- The frame of an element, nil while there is none: some are only made when needed (the target's
-- buffs), their element has a function that looks for it
function ForeverUI_FrameOf(element)
	if type(element.frame) == "function" then return element.frame() end
	return element.frame
end

function ForeverUI_Movable(id, element)
	local M = ForeverUI_Movables
	if not M.byID[id] then table.insert(M.order, id) end
	element.id = id
	M.byID[id] = element
	return element
end

-- An element whose place is saved as { left, bottom } under one key of the settings
function ForeverUI_MovableKey(id, label, frame, key, restore, preview, usable)
	return ForeverUI_Movable(id, { label = label, frame = frame, preview = preview, usable = usable,
		moved = function() return ShaguTweaks_config[key] ~= nil end,
		move = function(left, top, bottom)
			ShaguTweaks_config[key] = { left, bottom }
			restore()
		end,
		reset = function()
			ShaguTweaks_config[key] = nil
			restore()
		end })
end

function ForeverUI_Settle()
	local M = ForeverUI_Movables
	for i = 1, table.getn(M.order) do
		local element = M.byID[M.order[i]]
		if element.follow then element.follow() end
	end
end

function ForeverUI_IsMoved(id)
	local element = ForeverUI_Movables.byID[id]
	return element and element.moved() or false
end

-- ------------------------------------------------------------------- The rest of the addon
-- waits for the saved settings, which the client reads after the last file. Each file is a function
-- (tools/build.py).
local files = {}
function ForeverUI_File(run)
	table.insert(files, run)
end

local starter = CreateFrame("Frame")
starter:RegisterEvent("ADDON_LOADED")
starter:SetScript("OnEvent", function()
	if arg1 ~= "ForeverUI" or not files then return end
	local list = files
	files = nil
	starter:UnregisterEvent("ADDON_LOADED")
	for i = 1, table.getn(list) do
		-- an error in one file must not stop the others
		local ok, message = pcall(list[i])
		if not ok then geterrorhandler()(message) end
	end
end)
