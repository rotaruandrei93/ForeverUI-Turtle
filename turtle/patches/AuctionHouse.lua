<<<<
function H.PaintArrow(button, kind)
====
function H.PaintArrow(button, kind, sort)
>>>>
<<<<
	local _, inverse = GetAuctionSort(kind, 1)
====
	local inverse = kind and sort and IsAuctionSortReversed(kind, sort)
>>>>
<<<<
	-- Auctions: price and duration, label on the left, menu on the right
	for _, v in ipairs({ { PriceDropDown, AUCTION_PRICE, M.price }, { DurationDropDown, AUCTION_DURATION, M.duration } }) do
....
	end
end

====
end

>>>>
<<<<
	place(ShowOnPlayerCheckButton, "TOPLEFT", IsUsableCheckButton, "TOPLEFT", 0, -P.cellStep)
====
	place(ShowOnPlayerCheckButton, "TOPLEFT", IsUsableCheckButton, "TOPLEFT", 0, -P.cellStep)
	-- the labels of 1.12 are texts of the page, not of the check boxes
	place(BrowseIsUsableText, "LEFT", IsUsableCheckButton, "RIGHT", 0, 0)
	place(BrowseShowOnCharacterText, "LEFT", ShowOnPlayerCheckButton, "RIGHT", 0, 0)
	place(BrowseSearchButton, "TOPRIGHT", AuctionFrameBrowse, "TOPLEFT", 822, -38)
>>>>
<<<<
			AuctionFrameTab_OnClick(_G["AuctionFrameTab" .. i])
====
			AuctionFrameTab_OnClick(i)
>>>>

<<<<
	local g = piece(0.953125, 0.9921875, 0, 0.296875)
====
	-- (the right end mirrored: the left one of the picture is grey)
	local g = piece(0.0546875, 0, 0, 0.296875)
>>>>
