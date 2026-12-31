ForeverUI_File(function() setfenv(1, ForeverUI_Env)
-- Two dragon heads by the settings button of the game menu: pointing at it opens their jaws, and they
-- breathe fire. After DragonUI by NeticSoul (MIT License, tools/dragonui/LICENSE.txt).

local ForeverUI = ForeverUI or {}
_G.ForeverUI = ForeverUI

local D = {}
ForeverUI.Dragons = D

local Motion = ForeverUI.Motion
local SHEET = "Interface\\AddOns\\ForeverUI\\art\\skin\\dragonbreath"
-- cells of 96 x 72 in 512 x 256: six positions of the jaw, and two flames below
local FRAMES, SCALE, TUCK, FLAMES = 6, 0.35, 15, 26
local MOUTH_X, MOUTH_Y, DROP = 9, 38, 8
local BLOB, LICK = { 0, 0.125 }, { 0.125, 0.25 }

local button = _G["ForeverUIGameMenuButtonSettings"]
local driver, heads
local over, open, due = false, 0, 0

local function coords(texture, left, right, top, bottom, mirror)
	if mirror then left, right = right, left end
	texture:SetTexCoord(left, right, top, bottom)
end

local function jaw(head, index)
	local row = math.floor(index / 4)
	local x, y = (index - row * 4) * 96, row * 72
	coords(head.texture, x / 512, (x + 96) / 512, y / 256, (y + 72) / 256, head.mirror)
end

-- the dragons of the dead breathe a cold fire
local cold = false
local function color(t, r, g, b)
	if cold then t:SetVertexColor(b, (g + 0.25) * 0.8, r) else t:SetVertexColor(r, g, b) end
end

local function flame(holder, mirror, sprite)
	local t = _M.CreateTexture(holder, nil, "OVERLAY")
	_M.SetTexture(t, SHEET)
	coords(t, sprite[1], sprite[2], 0.5625, 0.8125, mirror)
	t:SetBlendMode("ADD")
	t:Hide()
	return t
end

local function newHead(holder, mirror)
	local h = { mirror = mirror, sign = mirror and -1 or 1, anchor = mirror and "TOPRIGHT" or "TOPLEFT", flames = {} }
	h.texture = _M.CreateTexture(holder, nil, "BACKGROUND")
	_M.SetTexture(h.texture, ForeverUI.Skin.Art("dragonbreath"))
	h.texture:SetWidth(96 * SCALE)
	h.texture:SetHeight(72 * SCALE)
	local x, y = TUCK + 4 * SCALE, 55 * SCALE / 2 + 0.5
	if mirror then h.texture:SetPoint("TOPLEFT", button, "RIGHT", -x, y)
	else h.texture:SetPoint("TOPRIGHT", button, "LEFT", x, y) end
	h.core = flame(holder, mirror, BLOB)
	for i = 1, FLAMES do
		local blob = math.floor(i / 2) * 2 == i
		h.flames[i] = { texture = flame(holder, mirror, blob and BLOB or LICK), blob = blob, life = 0, age = 0 }
	end
	jaw(h, 0)
	return h
end

local function spark(head)
	for _, f in ipairs(head.flames) do
		if f.life == 0 then
			local speed, angle = 36 + math.random() * 20, (math.random() - 0.5) * 0.36
			f.age, f.life = 0, 0.42 + math.random() * 0.28
			f.vx, f.vy = -head.sign * speed * math.cos(angle), speed * math.sin(angle)
			f.rise, f.phase = 12 + math.random() * 10, math.random() * 6.28
			return
		end
	end
end

local function burn(head, dt, x, y)
	local alive = 0
	for _, f in ipairs(head.flames) do
		if f.life > 0 then
			f.age = f.age + dt
			local t = f.age / f.life
			if t >= 1 then
				f.life = 0
				f.texture:Hide()
			else
				alive = alive + 1
				-- white-yellow at birth, orange, dark red as it dies
				local fade = math.min(1, t / 0.12) * math.pow(1 - t, 1.3) * 0.95
				color(f.texture, 1 - 0.25 * t * t, 0.95 * math.pow(1 - t, 1.1) + 0.05, math.max(0, 0.5 * (1 - t * 2.2)))
				f.texture:SetAlpha(fade)
				f.texture:SetWidth(f.blob and 6 + 10 * t or 18 + 12 * t)
				f.texture:SetHeight(f.blob and 6 + 10 * t or 8 + 6 * t)
				f.texture:SetPoint("CENTER", head.texture, head.anchor, x + f.vx * f.age,
					y + f.vy * f.age + 0.5 * f.rise * f.age * f.age + math.sin(f.age * 18 + f.phase) * 1.2)
				f.texture:Show()
			end
		end
	end
	return alive
end

local function step(_, elapsed)
	local dt = math.min(elapsed, 0.05)
	local moving = Motion.Enabled()
	if over then open = moving and math.min(1, open + dt * 7) or 1
	else open = moving and math.max(0, open - dt * 5) or 0 end
	local breath = over and moving and open >= 0.5
	due = breath and due + dt * 40 or 0
	local births = math.floor(due)
	due = due - births
	local alive = 0
	for _, h in ipairs(heads) do
		jaw(h, math.floor(open * (FRAMES - 1) + 0.5))
		local x, y = h.sign * MOUTH_X * SCALE, -(MOUTH_Y + DROP * open) * SCALE
		for _ = 1, births do spark(h) end
		if breath then
			local size = 8 + 8 * open + math.random() * 2
			h.core:SetWidth(size)
			h.core:SetHeight(size)
			color(h.core, 1, 0.62, 0.2)
			h.core:SetAlpha(0.55 + math.random() * 0.25)
			h.core:SetPoint("CENTER", h.texture, h.anchor, x, y)
			h.core:Show()
		else
			h.core:Hide()
		end
		alive = alive + burn(h, dt, x, y)
	end
	if alive == 0 and (not over and open == 0 or over and not moving) then driver:Hide() end
end

local function rest()
	over, open, due = false, 0, 0
	for _, h in ipairs(heads) do
		jaw(h, 0)
		h.core:Hide()
		for _, f in ipairs(h.flames) do
			f.life = 0
			f.texture:Hide()
		end
	end
	driver:Hide()
end

-- Below the button: its own art covers the ends of the necks
local function build()
	local holder = CreateFrame("Frame", nil, button)
	holder:SetAllPoints(button)
	holder:SetFrameLevel(math.max(0, button:GetFrameLevel() - 1))
	D.holder = holder
	driver = CreateFrame("Frame", nil, holder)
	driver:Hide()
	_M.SetScript(driver, "OnUpdate", step)
	heads = { newHead(holder, false), newHead(holder, true) }
	_M.HookScript(button, "OnEnter", function()
		over = true
		driver:Show()
	end)
	_M.HookScript(button, "OnLeave", function()
		over = false
		driver:Show()
	end)
	_M.HookScript(button, "OnHide", rest)
end

function D.Theme()
	cold = ForeverUI.Skin.Which() == "crypt"
	for _, h in ipairs(heads or {}) do _M.SetTexture(h.texture, ForeverUI.Skin.Art("dragonbreath")) end
end

function D.Apply()
	if not button then return end
	if ForeverUIDB and ForeverUIDB.noDragons then
		if D.holder then D.holder:Hide() end
		return
	end
	if not D.holder then build() end
	D.Theme()
	D.holder:Show()
end
D.Apply()
end)
