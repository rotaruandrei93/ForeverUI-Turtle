<<<<
C.skinAll()
====
C.skinAll()

-- 1.12: the chat sits right above the bars, which are taller here than the client's. Raised over
-- the highest one shown, input box included; a chat the player has moved stays where it is.
local CLEAR = 34
function C.PlaceDefault()
	local chat = DEFAULT_CHAT_FRAME
	if not chat or chat:IsUserPlaced() then return end
	local left, scale = chat:GetLeft(), chat:GetEffectiveScale()
	if not left then return end
	local right = left + chat:GetWidth()
	local top = 85
	for _, name in ipairs({ "ActionButton1", "MultiBarBottomLeftButton1", "ShapeshiftButton1", "PetActionButton1", "BonusActionButton1" }) do
		local b = _G[name]
		if b and b:IsVisible() and b:GetTop() then
			local k = b:GetEffectiveScale() / scale
			if b:GetLeft() * k < right and b:GetRight() * k > left and b:GetTop() * k > top then
				top = b:GetTop() * k
			end
		end
	end
	-- a bar the player has dragged high up is not something to climb over
	if top > 300 then top = 85 end
	local bottom = top + CLEAR
	if chat:GetBottom() and math.abs(chat:GetBottom() - bottom) < 0.5 then return end
	chat:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", 32, bottom)
end
C.placer = CreateFrame("Frame")
C.placer.wait = 0
C.placer:SetScript("OnUpdate", function(self, elapsed)
	self.wait = self.wait - elapsed
	if self.wait > 0 then return end
	self.wait = 0.5
	C.PlaceDefault()
end)
hooksecurefunc("UIParent_ManageFramePositions", C.PlaceDefault)
if FCF_UpdateDockPosition then hooksecurefunc("FCF_UpdateDockPosition", C.PlaceDefault) end
>>>>
<<<<
watcher:RegisterEvent("ADDON_LOADED")
watcher:SetScript("OnEvent", function(self, _, addon)
	if addon ~= "ForeverUI" then return end
	self:UnregisterEvent("ADDON_LOADED")
====
watcher:RegisterEvent("PLAYER_LOGIN")
watcher:SetScript("OnEvent", function(self)
	self:UnregisterEvent("PLAYER_LOGIN")
>>>>
