<<<<
	state = "Interface" .. SEP .. "FriendsFrame" .. SEP .. "StatusIcon-",
====
	state = "Interface" .. SEP .. "ForeverUI" .. SEP .. "status" .. SEP .. "",
>>>>
<<<<
	{ id = 4, text = "CHAT" },
	{ id = 5, text = "RAID" },
====
	{ id = 4, text = "RAID" },
>>>>
<<<<
		if FriendsFrame.selectedSquelchType == SQUELCH_TYPE_IGNORE and GetSelectedIgnore() == e.index then
====
		if GetSelectedIgnore() == e.index then
>>>>
<<<<
	showRegion(b.message, not ignore)
====
	showRegion(b.message, not ignore)
	showRegion(b.removeFriend, not ignore)
	active(b.removeFriend, (GetSelectedFriend() or 0) > 0)
>>>>
<<<<
		local index = 0
		if FriendsFrame.selectedSquelchType == SQUELCH_TYPE_IGNORE then
			index = GetSelectedIgnore() or 0
		end
		active(b.remove, index > 0)
====
		active(b.remove, (GetSelectedIgnore() or 0) > 0)
>>>>
<<<<
for name, id in pairs({ ToggleFriendsPanel = 1, ToggleIgnorePanel = 2 }) do
====
for panelName, panelTab in pairs({ ShowFriendsPanel = 1, ShowIgnorePanel = 2 }) do
	local name, id = panelName, panelTab
>>>>
<<<<
		local ok = FriendsFrame.selectedSquelchType == SQUELCH_TYPE_IGNORE and (GetSelectedIgnore() or 0) > 0
		if not ok and (GetNumIgnores() or 0) > 0 then
			FriendsFrame_SelectSquelched(SQUELCH_TYPE_IGNORE, 1)
		end
====
		if (GetSelectedIgnore() or 0) == 0 and (GetNumIgnores() or 0) > 0 then
			SetSelectedIgnore(1)
		end
		FriendsFrame.selectedIgnore = GetSelectedIgnore()
>>>>
<<<<
			FriendsFrame_SelectFriend(FRIENDS_BUTTON_TYPE_WOW, 1)
		end
		FriendsFrame.selectedFriend = GetSelectedFriend()
		FriendsFrame.selectedFriendType = FRIENDS_BUTTON_TYPE_WOW
====
			SetSelectedFriend(1)
		end
		FriendsFrame.selectedFriend = GetSelectedFriend()
>>>>
<<<<
			FriendsFrame_SelectFriend(FRIENDS_BUTTON_TYPE_WOW, l.id)
====
			SetSelectedFriend(l.id)
>>>>
<<<<
		FriendsFrame_SelectSquelched(l.squelch, l.id)
====
		SetSelectedIgnore(l.id)
>>>>
<<<<
	b.add:SetScript("OnClick", function(self) FriendsFrameAddFriendButton_OnClick(self) end)
====
	b.add:SetScript("OnClick", function()
		-- OnClick of FriendsFrameAddFriendButton, from the client XML
		if UnitCanCooperate("player", "target") and UnitIsPlayer("target") then
			AddFriend(UnitName("target"))
		else
			StaticPopup_Show("ADD_FRIEND")
		end
	end)
	b.removeFriend = button(txt("REMOVE_FRIEND"), G.width - 2 * G.buttonW - 14)
	b.removeFriend:SetPoint("LEFT", b.add, "RIGHT", 2, 0)
	b.removeFriend:SetScript("OnClick", function()
		if (GetSelectedFriend() or 0) > 0 then RemoveFriend(GetSelectedFriend()) end
	end)
>>>>
<<<<
	b.message:SetScript("OnClick", function(self) FriendsFrameSendMessageButton_OnClick(self) end)
====
	b.message:SetScript("OnClick", function() FriendsFrame_SendMessage() end)
>>>>
<<<<
	b.remove = button(txt("REMOVE_PLAYER"), G.buttonW)
====
	b.remove = button(txt("STOP_IGNORE"), G.buttonW)
>>>>
<<<<
	b.remove:SetScript("OnClick", function(self) FriendsFrameUnsquelchButton_OnClick(self) end)
====
	b.remove:SetScript("OnClick", function()
		FriendsFrame.selectedIgnore = GetSelectedIgnore()
		if (FriendsFrame.selectedIgnore or 0) > 0 then FriendsFrame_UnIgnore() end
	end)
>>>>
<<<<
		if S.frame:IsVisible() and (FriendsFrame.selectedTab or 1) == 1 then S.update() end
	end)
====
		if S.frame:IsVisible() and (FriendsFrame.selectedTab or 1) == 1 then S.update() end
	end)
	-- the client's own lists are redrawn on the same events
	for _, name in ipairs({ "FriendsList_Update", "IgnoreList_Update" }) do
		hooksecurefunc(name, function()
			if S.frame:IsVisible() and (FriendsFrame.selectedTab or 1) == 1 then S.update() end
		end)
	end
>>>>
<<<<
			list[#list + 1] = { kind = "header", text = txt("IGNORED") }
====
>>>>
<<<<
	l.line:SetTexture(G.separator)
====
	l.line:SetTexture(1, 1, 1, 0.08)
>>>>
<<<<
	f.title:SetPoint("TOP", banner, "TOP", 0, G.titleTextY)
====
	-- the middle of the window, not of the room between the portrait and the close button
	f.title:SetPoint("TOP", banner, "TOP", -(G.titleX1 + G.titleX2) / 2, G.titleTextY)
	-- wide enough whatever the size of the window
	f.title:SetWidth(260)
>>>>
<<<<
	return _G[key] or key
====
	-- the texts this port adds are in its own environment, not among the client's
	return _G[key] or ForeverUI_Env[key] or key
>>>>
<<<<
	titleX1 = 58, titleX2 = -24, titleY = -1, titleH = 20, titleTextY = -5,
====
	titleX1 = 58, titleX2 = -24, titleY = -1, titleH = 20, titleTextY = -4.5,
>>>>
<<<<
	a.title:SetPoint("TOP", a, "TOP", 0, -6)
====
	a.title:SetPoint("TOP", a, "TOP", 0, -5.5)
>>>>
<<<<
	c.text:SetText(text or "")
====
	c.text:SetText(text or "")
	c.text:SetJustifyH("LEFT")
	c.text:SetWidth((c.text:GetStringWidth() or 0) + 12)
>>>>
<<<<
			s:SetVertexColor(G.highlightTint[1], G.highlightTint[2], G.highlightTint[3])
====
			ForeverUI.ThemeWindows.Light(s, G.highlightTint[1], G.highlightTint[2], G.highlightTint[3])
>>>>
