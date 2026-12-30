ForeverUI_File(function() setfenv(1, ForeverUI_Env)
-- Talent builds: keep the points of the talent window under a name, plan with all the points of
-- level 60, lay a build on the talents one has, give it to others as a line of text.
-- After DragonUI's talents/build_*.lua. A line is "name#CLASS:tree-tree-tree", one digit for each
-- talent from the upper left on, without the zeros at the end; the talent calculators' own
-- "055-3-" is taken too.

local ForeverUI = ForeverUI or {}
_G.ForeverUI = ForeverUI

local X, K, P, D = ForeverUI.Extras, ForeverUI.Kit, ForeverUI.Panel, ForeverUI.PanelTexts
local T = ForeverUI.Talents
local B = {}
ForeverUI.TalentBuilds = B

local function class()
	local _, c = UnitClass("player")
	return c or "WARRIOR"
end
local function say(text) DEFAULT_CHAT_FRAME:AddMessage("|cffffd100ForeverUI|r: " .. text, 1, 1, 1) end

function B.Kept()
	local db = X.DB()
	db.builds = db.builds or {}
	db.builds[class()] = db.builds[class()] or {}
	return db.builds[class()]
end

-- ------------------------------------------------------------ Lines of digits

local function ordered(tree)
	local list = {}
	for _, t in ipairs(tree.talents) do list[_len(list) + 1] = t end
	table.sort(list, function(a, b)
		if a.tier ~= b.tier then return a.tier < b.tier end
		return a.column < b.column
	end)
	return list
end

-- what the window shows now
function B.Code()
	local parts = {}
	for tab, tree in ipairs(T.Trees()) do
		local s = ""
		for _, t in ipairs(ordered(tree)) do s = s .. t.rank end
		parts[tab] = (string.gsub(s, "0+$", ""))
	end
	return table.concat(parts, "-")
end

-- code, name and class of a line that was given; nil when there is none in it
function B.Read(line)
	line = string.gsub(string.gsub(line or "", "^%s+", ""), "%s+$", "")
	local _, _, name, whose, code = string.find(line, "^(.-)#(%u+):(%d*%-%d*%-%d*)$")
	if not code then
		_, _, code = string.find(line, "(%d*%-%d*%-%d*)$")
		-- a tree without points may be left out
		if not code then
			_, _, code = string.find(line, "(%d+%-%d+)$")
			if code then code = code .. "-" end
		end
		if not code and string.find(line, "^%d+$") then code = line .. "--" end
	end
	if not code or not string.find(code, "[1-5]") then return end
	return code, name ~= "" and name or nil, whose
end

-- wanted points: [tab][index]
local function wanted(code)
	local _, _, a, b, c = string.find(code, "^(%d*)%-(%d*)%-(%d*)$")
	local parts, want = { a or "", b or "", c or "" }, {}
	for tab, tree in ipairs(T.Trees()) do
		want[tab] = {}
		for i, t in ipairs(ordered(tree)) do
			want[tab][t.index] = math.min(tonumber(string.sub(parts[tab], i, i)) or 0, t.max)
		end
	end
	return want
end

-- The build on the window as points not yet learned, as many as there are; the tree with most of
-- the build first. Gives the points still missing and those learned elsewhere.
function B.Lay(code)
	for tab = 1, 3 do T.pending[tab] = {} end
	local want, trees = wanted(code), T.Trees()
	local left, sums, order, missing, astray = T.Left(), {}, { 1, 2, 3 }, 0, 0
	for tab = 1, 3 do
		sums[tab] = 0
		for _, v in pairs(want[tab]) do sums[tab] = sums[tab] + v end
	end
	table.sort(order, function(a, b)
		if sums[a] ~= sums[b] then return sums[a] > sums[b] end
		return a < b
	end)
	for _, tab in ipairs(order) do
		for _, t in ipairs(ordered(trees[tab])) do
			local add = want[tab][t.index] - t.learned
			if add < 0 then
				astray = astray - add
			elseif add > 0 then
				local now = math.min(add, left)
				T.pending[tab][t.index] = now > 0 and now or nil
				left = left - now
				missing = missing + add - now
			end
		end
	end
	T.Settle()
	T.Update()
	return missing, astray
end

-- ------------------------------------------------------------ Saved builds

local function at(name)
	for i, b in ipairs(B.Kept()) do
		if b.name == name then return b, i end
	end
end
B.At = at

function B.Save(name, code)
	name = string.gsub(string.gsub(string.gsub(name or "", "#", ""), "^%s+", ""), "%s+$", "")
	if name == "" then return end
	local b = at(name)
	if not b then
		b = { name = name }
		table.insert(B.Kept(), b)
	end
	b.code = code or B.Code()
	B.chosen = name
	T.Update()
	return name
end

function B.Load(name)
	local b = at(name)
	if not b then return end
	B.chosen = name
	local missing, astray = B.Lay(b.code)
	if not T.plan then
		if astray > 0 then
			say(string.format(D["%s: %d of your learned points are not in this build."], name, astray))
		elseif missing > 0 then
			say(string.format(D["%s: %d points come with later levels."], name, missing))
		end
	end
end

function B.Delete(name)
	local _, i = at(name)
	if i then table.remove(B.Kept(), i) end
	if B.chosen == name then B.chosen = nil end
	T.Update()
end

function B.Import(line)
	local code, name, whose = B.Read(line)
	if not code then
		say(D["There is no talent build in this text."])
		return
	end
	if whose and whose ~= class() then
		say(D["This talent build is for another class."])
		return
	end
	name = name or D["Imported"]
	local free, n = name, 1
	while at(free) and at(free).code ~= code do
		n = n + 1
		free = name .. " " .. n
	end
	B.Save(free, code)
	B.Load(free)
	return free
end

-- ------------------------------------------------------------ Planning

local own
function B.Plan(on)
	on = on and true or nil
	if T.plan == on or T.learner:IsShown() then return end
	if on then
		own = { T.pending[1], T.pending[2], T.pending[3] }
		-- begins with what there is
		local code = B.Code()
		T.plan = true
		B.Lay(code)
	else
		T.plan = nil
		for tab = 1, 3 do T.pending[tab] = own and own[tab] or {} end
		own = nil
		T.Settle()
	end
	T.Update()
end

-- ------------------------------------------------------------ Questions

local function box(dialog) return _G[dialog:GetName() .. "EditBox"] end
local function ask(which, text, letters, start, accept)
	StaticPopupDialogs[which] = {
		text = text, button1 = ACCEPT, button2 = CANCEL, hasEditBox = 1, maxLetters = letters, timeout = 0, whileDead = 1, hideOnEscape = 1,
		OnShow = function()
			local b = box(_G["this"])
			b:SetText(start())
			b:HighlightText()
			b:SetFocus()
		end,
		OnAccept = function() accept(box(_G["this"]:GetParent()):GetText()) end,
		EditBoxOnEnterPressed = function()
			local text = _G["this"]:GetText()
			_G["this"]:GetParent():Hide()
			accept(text)
		end,
		EditBoxOnEscapePressed = function() _G["this"]:GetParent():Hide() end,
	}
end
ask("FOREVERUI_BUILD_SAVE", D["Name of the talent build:"], 30, function() return B.chosen or UnitName("player") or "" end, function(text) B.Save(text) end)
ask("FOREVERUI_BUILD_IMPORT", D["Paste a talent build:"], 200, function() return "" end, function(text) B.Import(text) end)
ask("FOREVERUI_BUILD_SHARE", D["Copy this line with Ctrl+C:"], 200, function() return (B.chosen or "") .. "#" .. class() .. ":" .. B.Code() end, function() end)
StaticPopupDialogs["FOREVERUI_BUILD_DELETE"] = {
	text = D["Delete the talent build '%s'?"], button1 = YES, button2 = NO, timeout = 0, whileDead = 1, hideOnEscape = 1,
	OnAccept = function() if B.chosen then B.Delete(B.chosen) end end,
}
function T.SavePlan() StaticPopup_Show("FOREVERUI_BUILD_SAVE") end

-- ------------------------------------------------------------ On the window, left and right of Apply

function T.Built(f)
	local row = CreateFrame("Frame", nil, f)
	row:SetFrameLevel(f:GetFrameLevel() + 23)
	row:SetPoint("TOPLEFT", f, "TOPLEFT", 0, 0)
	row:SetWidth(1)
	row:SetHeight(1)
	local drop = P.Drop(row, "", function()
		local lines = {}
		for _, b in ipairs(B.Kept()) do lines[_len(lines) + 1] = { text = b.name, value = b.name } end
		if _len(lines) == 0 then lines[1] = { text = D["No talent builds yet"], value = "" } end
		return lines, B.chosen or (B.Kept()[1] and "" or nil)
	end, function(name) if name ~= "" then B.Load(name) end end)
	drop:SetWidth(200)
	drop.button:ClearAllPoints()
	drop.button:SetWidth(200)
	drop.button:SetPoint("CENTER", f, "TOPLEFT", 120, -692)
	local function button(text, x, click, tip)
		local b = P.Button(row, text, click, 90)
		b.SetLabel(text)
		b:SetPoint("LEFT", f, "TOPLEFT", x, -692)
		_M.SetScript(b, "OnEnter", function(self)
			GameTooltip:SetOwner(self, "ANCHOR_TOP")
			GameTooltip:SetText(text, 1, 1, 1)
			GameTooltip:AddLine(tip, nil, nil, nil, 1)
			GameTooltip:Show()
		end)
		_M.SetScript(b, "OnLeave", function() GameTooltip:Hide() end)
		return b
	end
	f.builds = { drop = drop }
	f.builds.save = button(D["Save"], 230, T.SavePlan, D["Keep the points shown here, learned or not, under a name."])
	f.builds.plan = button(D["Plan"], 330, function() B.Plan(not T.plan) end, D["Try out a build with all 51 points of level 60, whatever is learned. Nothing is spent."])
	local x = 790
	for _, o in ipairs({ { "share", D["Share"], function() StaticPopup_Show("FOREVERUI_BUILD_SHARE") end, D["The points shown here as a line of text."] },
		{ "import", D["Import"], function() StaticPopup_Show("FOREVERUI_BUILD_IMPORT") end, D["A line from Share, or the points of a talent calculator such as 055-3-02."] },
		{ "delete", D["Delete"], function() StaticPopup_Show("FOREVERUI_BUILD_DELETE", B.chosen) end, D["Delete the chosen talent build."] } }) do
		f.builds[o[1]] = button(o[2], x, o[3], o[4])
		x = x + _M.GetWidth(f.builds[o[1]]) + 10
	end
	_M.HookScript(f, "OnHide", function() B.Plan(false) end)
end

local label
function T.Updated(f)
	if not f.builds then return end
	f.builds.drop.Set()
	f.builds.delete.Able(B.chosen and true or false)
	if not label then label = f.apply:GetText() end
	f.apply:SetText(T.plan and D["Save Build"] or label)
	f.builds.plan.SetLabel(T.plan and D["My Talents"] or D["Plan"])
	-- while planning, the large button in the middle saves: no second one beside it
	if T.plan then f.builds.save:Hide() else f.builds.save:Show() end
	f.builds.plan:ClearAllPoints()
	f.builds.plan:SetPoint("LEFT", f, "TOPLEFT", T.plan and 230 or 330, -692)
	f.foreverSkin.title:SetText(T.plan and TALENTS .. " - " .. D["Plan"] or TALENTS)
end
end)
