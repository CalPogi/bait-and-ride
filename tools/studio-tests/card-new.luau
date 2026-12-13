-- Board-4 card (4.8 Shop, 4.11 Store): cream paper face with a brown outline, a rarity ribbon
-- pinned across the top, the picture over a painted swatch in the rarity colour, name, one or two
-- description lines and a rounded button that doesn't run edge to edge.
-- Every part is a fraction of the card's height, measured off the boards, so a card looks the same
-- in any cell size (text uses TextScaled inside boxes of those heights).
-- Returns the card and the action holder (put a button / owned chip in it with Widgets.fill).
local CARD_RIBBON = 0.135 -- rarity ribbon
local CARD_NAME = 0.125 -- name line
local CARD_LINE = 0.068 -- each description line
local CARD_BTN = 0.17 -- button height
local CARD_BTN_W = 0.84 -- button width
local CARD_FOOT = 0.045 -- under the button
local NUNITO = Font.new("rbxasset://fonts/families/Nunito.json", Enum.FontWeight.ExtraBold)
local DESC_INK = Color3.fromHex("5b4430")
function Widgets.card(o: CardOpts): (TextButton, Frame)
	local card = Kit.make("TextButton", {
		Text = "",
		AutoButtonColor = false,
		BackgroundColor3 = Color3.fromHex("fff6e2"),
	}, { Kit.corner(S.radiusSm + 2), Kit.stroke(S.stroke) })
	local colors = Widgets.tierColors(o.tier)
	-- Rarity ribbon, pinned at both ends.
	local ribbon = Kit.make("Frame", {
		BackgroundColor3 = Color3.new(1, 1, 1),
		Position = UDim2.fromOffset(4, 4),
		Size = UDim2.new(1, -8, CARD_RIBBON, -2),
		ZIndex = 4, -- above the picture, which may overhang its box
		Parent = card,
	}, {
		Kit.corner(6),
		Kit.stroke(2),
		Kit.make("UIGradient", {
			Rotation = 90,
			Color = ColorSequence.new(colors[1], colors[1]:Lerp(colors[2], 0.55)),
		}),
	})
	for _, x in { 0, 1 } do
		Kit.make("Frame", {
			BackgroundColor3 = Color3.fromHex("f2c14e"),
			AnchorPoint = Vector2.new(x, 0.5),
			Position = UDim2.new(x, if x == 0 then 7 else -7, 0.5, 0),
			Size = UDim2.fromOffset(10, 10),
			ZIndex = 5,
			Parent = ribbon,
		}, { Kit.round(), Kit.stroke(1.5, Color3.fromHex("9a6a12")) })
	end
	local tierText = Kit.title(o.tier, 26, nil, {
		AutomaticSize = Enum.AutomaticSize.None,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.78, 0.74),
		TextScaled = true,
		ZIndex = 5,
		Parent = ribbon,
	})
	Kit.make("UITextSizeConstraint", { MaxTextSize = 30, MinTextSize = 12, Parent = tierText })

	-- Bottom-up stack: foot, button, description lines, name. The picture fills what's left.
	local lines = 0
	if (o.meta or "") ~= "" then
		lines = 1
		for _ in string.gmatch(o.meta or "", "\n") do
			lines += 1
		end
		if o.big then
			lines = math.max(lines, 2) -- Store descriptions run to two lines (board 4.11)
		end
	end
	local btnTop = 1 - CARD_FOOT - CARD_BTN
	local metaTop = btnTop - 0.025 - lines * CARD_LINE
	local nameTop = metaTop - CARD_NAME

	local art = Kit.make("Frame", {
		BackgroundTransparency = 1,
		Position = UDim2.new(0, 0, CARD_RIBBON, 4),
		Size = UDim2.new(1, 0, nameTop - CARD_RIBBON, -4),
		ZIndex = 2,
		Parent = card,
	})
	art.Name = "Art"
	if Icons["bw-swatch"] then
		local sw = Kit.make("ImageLabel", {
			Image = Icons["bw-swatch"],
			ImageColor3 = colors[1],
			ImageTransparency = 0.45,
			ScaleType = Enum.ScaleType.Stretch,
			BackgroundTransparency = 1,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.52),
			Size = UDim2.fromScale(0.86, 0.92),
			ZIndex = 2,
			Parent = art,
		})
		Kit.retryImage(sw)
	end
	-- Icons carry ~10% transparent margin, so a square a bit taller than the box fills it.
	local pic = Kit.icon(o.icon, 80, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(1.22, 1.22),
		SizeConstraint = Enum.SizeConstraint.RelativeYY,
		ZIndex = 3,
		Parent = art,
	})
	pic.Name = "Pic"
	if o.corner then
		local tag = Widgets.ribbonTag(o.corner, 104, 30)
		tag.AnchorPoint = Vector2.new(1, 0)
		tag.Position = UDim2.new(1, 16, 0, 10)
		tag.Parent = card
	end
	if o.pill then
		Widgets.pill(o.pill, o.pillColor or Theme.GOLD, Color3.fromHex("4a3200"), {
			TextSize = T.caption - 2,
			Size = UDim2.fromOffset(0, 22),
			Position = UDim2.fromOffset(8, 2),
			ZIndex = 4,
			Parent = art,
		})
	end

	local name = Kit.text(o.name, 34, {
		Font = Theme.DISPLAY,
		TextColor3 = Theme.INK,
		TextScaled = true,
		AutomaticSize = Enum.AutomaticSize.None,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, nameTop),
		Size = UDim2.new(1, -16, CARD_NAME, 0),
		ZIndex = 3,
		Parent = card,
	})
	Kit.make("UITextSizeConstraint", { MaxTextSize = 36, MinTextSize = 14, Parent = name })
	if lines > 0 then
		local meta = Kit.text(o.meta or "", 18, {
			FontFace = NUNITO,
			TextColor3 = DESC_INK,
			TextScaled = true,
			TextWrapped = true,
			AutomaticSize = Enum.AutomaticSize.None,
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.fromScale(0.5, metaTop),
			Size = UDim2.new(1, -18, lines * CARD_LINE, 0),
			LineHeight = 0.95,
			ZIndex = 3,
			Parent = card,
		})
		meta.Name = "Meta"
		Kit.make("UITextSizeConstraint", { MaxTextSize = 21, MinTextSize = 11, Parent = meta })
	end
	local action = Kit.make("Frame", {
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, btnTop),
		Size = UDim2.fromScale(CARD_BTN_W, CARD_BTN),
		ZIndex = 3,
		Parent = card,
	})
	return card, action
end
