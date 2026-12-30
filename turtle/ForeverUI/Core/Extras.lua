ForeverUI_File(function() setfenv(1, ForeverUI_Env)
-- What the files after this one share: the saved switches, the moment everything is on screen, a slow
-- clock, and what is known about items.

local ForeverUI = ForeverUI or {}
_G.ForeverUI = ForeverUI

local X = {}
ForeverUI.Extras = X

X.SKIN = "Interface\\AddOns\\ForeverUI\\art\\skin\\"

function X.DB()
	local db = ForeverUIDB
	if not db then
		db = {}
		ForeverUIDB = db
	end
	return db
end

-- Runs fn once the player is in the world and the modules and movable elements are in place
local waiting, there = {}, false
local start = CreateFrame("Frame")
local frames = 0
local function call(fn)
	local ok, message = pcall(fn)
	if not ok then geterrorhandler()(message) end
end
function X.Late(fn)
	if there then call(fn) else waiting[_len(waiting) + 1] = fn end
end
_M.RegisterEvent(start, "PLAYER_ENTERING_WORLD")
_M.SetScript(start, "OnEvent", function(self)
	_M.UnregisterEvent(self, "PLAYER_ENTERING_WORLD")
	_M.SetScript(self, "OnUpdate", function()
		frames = frames + 1
		if frames < 3 then return end
		_M.SetScript(self, "OnUpdate", nil)
		self:Hide()
		there = true
		for _, fn in ipairs(waiting) do call(fn) end
		waiting = nil
	end)
end)

-- fn(seconds since the last time), so often, while what is given back is shown.
-- One frame looks after all of them, and only when the next is due: most pictures cost one comparison.
local clocks, now, due = {}, 0, 0
local ticker = CreateFrame("Frame")
_M.SetScript(ticker, "OnUpdate", function(self, elapsed)
	now = now + (elapsed or 0)
	if now < due then return end
	local nearest = now + 60
	for _, c in ipairs(clocks) do
		if c.on then
			if now >= c.at then
				local passed = now - c.last
				c.last, c.at = now, now + c.seconds
				-- one that fails must not hold up the others
				local ok, message = pcall(c.fn, passed)
				if not ok then geterrorhandler()(message) end
			end
			if c.on and c.at < nearest then nearest = c.at end
		end
	end
	-- (one of them may have started another)
	due = ticker.again and now or nearest
	ticker.again = nil
end)
local Clock = {}
Clock.__index = Clock
function Clock:Show()
	if self.on then return end
	self.on, self.last, self.at = true, now, now + self.seconds
	due, ticker.again = math.min(due, self.at), true
end
function Clock:Hide() self.on = false end
function Clock:IsShown() return self.on end
function X.Every(seconds, fn)
	local c = setmetatable({ seconds = seconds, fn = fn }, Clock)
	table.insert(clocks, c)
	c:Show()
	return c
end

function X.Shown(frame, on)
	if on then frame:Show() else frame:Hide() end
end

-- One rectangle of a sheet, in its pixels
function X.Cell(texture, file, w, h, left, right, top, bottom)
	_M.SetTexture(texture, X.SKIN .. file)
	texture:SetTexCoord(left / w, right / w, top / h, bottom / h)
end

-- ------------------------------------------------------------------- Items

function X.ItemID(link)
	if not link then return nil end
	local _, _, id = string.find(link, "item:(%d+)")
	return tonumber(id)
end

-- What a merchant gives for one, when something knows it (ClassicAPI through ShaguTweaks)
function X.Price(id)
	local st = _G["ShaguTweaks"]
	local prices = st and st.SellValueDB
	if type(prices) ~= "table" or not id then return nil end
	local ok, price = pcall(function() return prices[id] end)
	return ok and tonumber(price) or nil
end

-- 1.12 names the kinds of items in the player's language; the auction house has the list
local kinds
function X.Kind(name)
	if not kinds then
		kinds = {}
		local list = { GetAuctionItemClasses() }
		local order = { "weapon", "armor", "container", "consumable", "goods", "projectile", "quiver", "recipe", "reagent", "misc" }
		for i, kind in ipairs(order) do
			if list[i] then kinds[list[i]] = kind end
		end
	end
	return kinds[name]
end

function X.Money(amount)
	local g = math.floor(amount / 10000)
	local s = math.floor((amount - g * 10000) / 100)
	local c = amount - g * 10000 - s * 100
	local text = ""
	if g > 0 then text = g .. "|cffffd700g|r " end
	if g > 0 or s > 0 then text = text .. s .. "|cffc7c7cfs|r " end
	return text .. c .. "|cffeda55fc|r"
end

function X.ClassColor(class)
	local c = class and (_G["RAID_CLASS_COLORS"] or {})[class]
	if c then return c.r, c.g, c.b end
	return 1, 0.82, 0
end
end)
