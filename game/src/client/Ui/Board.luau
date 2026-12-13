--!strict
-- Board pieces: blank art cut from the design boards (assets/art/ui/board) laid out in panel units
-- measured off the board, so a page built from them matches its board 1:1.
-- Spec and numbers: Brain/Design/Shop board spec.md. Cutting: Brain/Workflow/Cutting board pieces.md.
-- Panel units = the Router's 1280×762 design size; board px × K = panel units.

local TextService = game:GetService("TextService")

local Kit = require(script.Parent.Kit)
local Theme = require(script.Parent.Theme)
local Icons = require(script.Parent.Icons)

local Board = {}

local K = 0.94 -- board px → panel units; also the SliceScale, so cut ends keep board thickness
Board.K = K

local FONT = Theme.DISPLAY -- FredokaOne: cap height = 0.60 × TextSize (measured in Studio)
local NUNITO = Font.new("rbxasset://fonts/families/Nunito.json", Enum.FontWeight.Bold)

-- Text colours sampled from the board.
Board.INK = Color3.fromHex("3e2e26") -- card names
Board.META = Color3.fromHex("463e3c") -- card description line
Board.TIP_INK = Color3.fromHex("3e2a1e")
local OUTLINE = {
	ribbon = Color3.fromHex("4c4444"),
	green = Color3.fromHex("224010"),
	grey = Color3.fromHex("3e3430"),
	owned = Color3.fromHex("2f5a12"),
	teal = Color3.fromHex("04262c"),
	wood = Color3.fromHex("4a2e1e"),
	wallet = Color3.fromHex("2e1e16"),
}

-- Cut art: size in board px and the end caps the 9-slice keeps unstretched (l, r, t, b).
type Art = { w: number, h: number, l: number, r: number, t: number?, b: number? }
local ART: { [string]: Art } = {
	["bw-card-paper"] = { w = 258, h = 242, l = 26, r = 22, t = 10, b = 16 },
	["bw-rib-common"] = { w = 254, h = 50, l = 50, r = 56 },
	["bw-rib-uncommon"] = { w = 248, h = 50, l = 41, r = 43 },
	["bw-rib-rare"] = { w = 240, h = 50, l = 71, r = 74 },
	["bw-rib-epic"] = { w = 245, h = 50, l = 76, r = 79 },
	["bw-rib-legendary"] = { w = 246, h = 50, l = 48, r = 48 },
	["bw-btn-pill-green"] = { w = 218, h = 62, l = 38, r = 35 },
	["bw-btn-pill-grey"] = { w = 221, h = 64, l = 45, r = 40 },
	["bw-btn-pill-owned"] = { w = 219, h = 61, l = 35, r = 33 },
	["bw-tab-teal"] = { w = 258, h = 96, l = 36, r = 40 },
	["bw-tab-wood"] = { w = 238, h = 81, l = 31, r = 41 },
	["bw-wallet-plank"] = { w = 328, h = 83, l = 33, r = 31 },
	["bw-tip-plank"] = { w = 1096, h = 60, l = 47, r = 36 },
}

-- A cut piece as a 9-slice image. margin: how far (panel units) the art's transparent edge sits
-- outside the element it dresses, so the visible shape lands on the measured rect.
function Board.art(id: string, margin: number?, props: { [string]: any }?): ImageLabel
	local a = ART[id]
	local m = margin or 0
	local p: { [string]: any } = {
		Image = Icons[id] or "",
		BackgroundTransparency = 1,
		ScaleType = Enum.ScaleType.Slice,
		SliceCenter = Rect.new(a.l, a.t or 0, a.w - a.r, a.h - (a.b or 0)),
		SliceScale = K,
		Position = UDim2.fromOffset(-m, -m),
		Size = UDim2.new(1, 2 * m, 1, 2 * m),
	}
	for k, v in props or {} do
		p[k] = v
	end
	local img = Kit.make("ImageLabel", p)
	Kit.retryImage(img)
	return img
end

-- White board lettering with a dark outline (ribbons, buttons, tabs, wallet).
function Board.title(
	text: string,
	size: number,
	outline: Color3,
	props: { [string]: any }?
): TextLabel
	local p: { [string]: any } = {
		Text = text,
		TextSize = size,
		Font = FONT,
		TextColor3 = Color3.new(1, 1, 1),
		BackgroundTransparency = 1,
		AutomaticSize = Enum.AutomaticSize.XY,
		Size = UDim2.fromOffset(0, 0),
	}
	for k, v in props or {} do
		p[k] = v
	end
	local label = Kit.make("TextLabel", p)
	Kit.make("UIStroke", {
		Thickness = math.max(2, size * 0.085),
		Color = outline,
		LineJoinMode = Enum.LineJoinMode.Round,
		Parent = label,
	})
	return label
end

-- Largest TextSize ≤ size at which text fits in maxW (the board's font is narrower than ours, so
-- long strings shrink rather than overrun; short ones keep the board's cap height).
function Board.fitSize(text: string, size: number, font: Enum.Font, maxW: number): number
	local plain = string.gsub(text, "<[^>]+>", "")
	local s = size
	while s > 12 do
		if TextService:GetTextSize(plain, s, font, Vector2.new(4000, 200)).X <= maxW then
			break
		end
		s -= 1
	end
	return s
end

local function fitFace(label: TextLabel, maxW: number)
	-- FontFace (Nunito) has no Enum.Font; measure with the async bounds API instead.
	local params = Instance.new("GetTextBoundsParams")
	params.Text = label.Text
	params.Font = label.FontFace
	params.Width = 4000
	local s = label.TextSize
	while s > 12 do
		params.Size = s
		local ok, b = pcall(TextService.GetTextBoundsAsync, TextService, params)
		if not ok or b.X <= maxW then
			break
		end
		s -= 1
	end
	label.TextSize = s
end

-- Card: 226×259, rarity ribbon on top, cut paper body, picture, name, description, button slot.
Board.CARD = Vector2.new(226, 259)
local RIB_IDS: { [string]: string } = {
	Common = "bw-rib-common",
	Uncommon = "bw-rib-uncommon",
	Rare = "bw-rib-rare",
	Epic = "bw-rib-epic",
	Legendary = "bw-rib-legendary",
}
export type CardOpts = { tier: string, icon: string, name: string, meta: string? }
function Board.card(o: CardOpts): (TextButton, Frame)
	local W, H = Board.CARD.X, Board.CARD.Y
	local card = Kit.make("TextButton", {
		Text = "",
		AutoButtonColor = false,
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(W, H),
	})
	-- Paper: crop starts 7 board px left of the card and 41 below its top (under the ribbon).
	Board.art("bw-card-paper", 0, {
		Position = UDim2.fromOffset(-7 * K, 41 * K),
		Size = UDim2.new(1, 13 * K, 1, -41 * K + 7 * K),
		ZIndex = 1,
		Parent = card,
	})
	local ribId = RIB_IDS[o.tier] or RIB_IDS.Legendary
	local ribbon = Board.art(ribId, 0, {
		Position = UDim2.fromOffset(-3 * K, -4 * K),
		Size = UDim2.new(1, 6 * K, 0, 50 * K),
		ZIndex = 4,
		Parent = card,
	})
	-- Ribbon body is board y 255–300 of the card (crop starts at 251): text centred at 26.5 px.
	local tier = Board.title(o.tier, 34, OUTLINE.ribbon, {
		AutomaticSize = Enum.AutomaticSize.None,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0, 26.5 * K),
		Size = UDim2.fromOffset(W - 60, 40),
		ZIndex = 5,
		Parent = ribbon,
	})
	tier.TextSize = Board.fitSize(o.tier, 34, FONT, W - 70)

	-- Picture: board art box y 45–150 px of the card; icons carry ~10% clear margin.
	local art = Kit.make("Frame", {
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(0, 45 * K),
		Size = UDim2.fromOffset(W, 105 * K),
		ZIndex = 2,
		Parent = card,
	})
	art.Name = "Art"
	if Icons["bw-swatch"] then
		local sw = Kit.make("ImageLabel", {
			Image = Icons["bw-swatch"],
			ImageColor3 = Board.tierTint(o.tier),
			ImageTransparency = 0.55,
			ScaleType = Enum.ScaleType.Stretch,
			BackgroundTransparency = 1,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.6),
			Size = UDim2.fromOffset(180 * K, 80 * K),
			ZIndex = 2,
			Parent = art,
		})
		Kit.retryImage(sw)
	end
	local pic = Kit.icon(o.icon, 80, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(1.22, 1.22),
		SizeConstraint = Enum.SizeConstraint.RelativeYY,
		ZIndex = 3,
		Parent = art,
	})
	pic.Name = "Pic"

	-- Name: cap top at board 152 px, cap 24 px → FredokaOne 38 (cap 0.6); box top = cap top − 0.2·size.
	local nameSize = Board.fitSize(o.name, 38, FONT, W - 26)
	Kit.make("TextLabel", {
		Text = o.name,
		TextSize = nameSize,
		Font = FONT,
		TextColor3 = Board.INK,
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		-- cap centre at board 164 px of the card
		Position = UDim2.new(0.5, 0, 0, 164 * K),
		Size = UDim2.fromOffset(W - 10, nameSize),
		ZIndex = 3,
		Parent = card,
	})
	if o.meta and o.meta ~= "" then
		local meta = Kit.make("TextLabel", {
			Text = o.meta,
			TextSize = 25,
			FontFace = NUNITO,
			TextColor3 = Board.META,
			BackgroundTransparency = 1,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, 0, 0, 195 * K), -- digit centre at board 195 px
			Size = UDim2.fromOffset(W - 10, 26),
			ZIndex = 3,
			Parent = card,
		})
		meta.Name = "Meta"
		task.spawn(fitFace, meta, W - 22)
	end
	-- Button slot: board x 20–230 of 246, y 214–266 px.
	local action = Kit.make("Frame", {
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 214 * K),
		Size = UDim2.fromOffset(math.floor(W * 0.855), 52 * K),
		ZIndex = 3,
		Parent = card,
	})
	action.Name = "Action"
	return card, action
end

local TINTS: { [string]: string } = {
	Common = "9a9a9a",
	Uncommon = "7fc35a",
	Rare = "5aa6e6",
	Epic = "c98be6",
	Legendary = "f2c14e",
	Mythic = "ff7aa8",
}
function Board.tierTint(tier: string): Color3
	return Color3.fromHex(TINTS[tier] or TINTS.Common)
end

-- Pill button (board card buttons): "green" buy, "grey" locked, "owned". Fills its parent.
local PILL = {
	green = { art = "bw-btn-pill-green", icon = "bw-coin-star", iconW = 34, iconH = 34, size = 41 },
	grey = { art = "bw-btn-pill-grey", icon = "bw-ico-lock", iconW = 34, iconH = 34, size = 41 },
	owned = { art = "bw-btn-pill-owned", icon = "bw-check", iconW = 38, iconH = 33, size = 37 },
}
function Board.pill(kind: string, text: string, showIcon: boolean?): ImageButton
	local s = PILL[kind] or PILL.green
	local b = Kit.make("ImageButton", {
		BackgroundTransparency = 1,
		Image = "",
		AutoButtonColor = false,
		Size = UDim2.fromScale(1, 1),
	})
	-- Crops carry ~4 board px of clear edge round the pill.
	Board.art(s.art, 4 * K, { ZIndex = b.ZIndex, Parent = b })
	local row = Kit.make("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		ZIndex = b.ZIndex + 1,
		Parent = b,
	}, {
		Kit.list(Enum.FillDirection.Horizontal, 8, Enum.HorizontalAlignment.Center),
	})
	local iconW = 0
	if showIcon ~= false and Icons[s.icon] then
		iconW = s.iconW + 8
		local ic = Kit.make("ImageLabel", {
			Image = Icons[s.icon],
			BackgroundTransparency = 1,
			ScaleType = Enum.ScaleType.Fit,
			Size = UDim2.fromOffset(s.iconW, s.iconH),
			LayoutOrder = 1,
			ZIndex = b.ZIndex + 1,
			Parent = row,
		})
		Kit.retryImage(ic)
	end
	local label = Board.title(text, s.size, OUTLINE[kind], {
		LayoutOrder = 2,
		ZIndex = b.ZIndex + 1,
		Parent = row,
	})
	label.Name = "Label"
	label.TextSize = Board.fitSize(text, s.size, FONT, 193 - 24 - iconW)
	return b
end

-- Tabs (board: active teal 235×83, inactive wood 216×68, 15 apart, bottom-aligned).
local TAB = {
	on = { art = "bw-tab-teal", w = 235, h = 83, text = 53, icon = 66, outline = OUTLINE.teal },
	off = { art = "bw-tab-wood", w = 216, h = 68, text = 47, icon = 62, outline = OUTLINE.wood },
}
function Board.tabs(
	items: { { name: string, icon: string } },
	onSelect: (string) -> ()
): (Frame, (string) -> ())
	local holder = Kit.make("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(800, TAB.on.h),
	})
	local current = ""
	local function draw()
		for _, c in holder:GetChildren() do
			c:Destroy()
		end
		local x = 0
		for _, it in items do
			local st = if it.name == current then TAB.on else TAB.off
			local tab = Kit.make("TextButton", {
				Text = "",
				AutoButtonColor = false,
				BackgroundTransparency = 1,
				Position = UDim2.fromOffset(x, TAB.on.h - st.h),
				Size = UDim2.fromOffset(st.w, st.h),
				Parent = holder,
			})
			tab.Name = it.name
			Board.art(st.art, 4 * K, { Parent = tab })
			local row = Kit.make("Frame", {
				BackgroundTransparency = 1,
				Size = UDim2.fromScale(1, 1),
				ZIndex = 2,
				Parent = tab,
			}, {
				Kit.list(Enum.FillDirection.Horizontal, 10, Enum.HorizontalAlignment.Center),
			})
			Kit.icon(it.icon, st.icon, { LayoutOrder = 1, ZIndex = 2, Parent = row })
			local label = Board.title(it.name, st.text, st.outline, {
				LayoutOrder = 2,
				ZIndex = 2,
				Parent = row,
			})
			label.TextSize = Board.fitSize(it.name, st.text, FONT, st.w - st.icon - 50)
			Kit.pressable(tab, function()
				if it.name ~= current then
					current = it.name
					draw()
					onSelect(it.name)
				end
			end)
			x += st.w + 15
		end
	end
	return holder, function(name: string)
		current = name
		draw()
		onSelect(name)
	end
end

-- Wallet: dark plank 308×78, star coin 56 centred 64 in, amount from 115 in.
function Board.wallet(): (Frame, TextLabel)
	local f = Kit.make("Frame", { BackgroundTransparency = 1, Size = UDim2.fromOffset(308, 78) })
	Board.art("bw-wallet-plank", 0, { Parent = f })
	local coin = Kit.make("ImageLabel", {
		Image = Icons["bw-coin-star"] or "",
		BackgroundTransparency = 1,
		ScaleType = Enum.ScaleType.Fit,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0, 64, 0.5, 0),
		Size = UDim2.fromOffset(60, 62),
		ZIndex = 2,
		Parent = f,
	})
	Kit.retryImage(coin)
	local amount = Board.title("0", 57, OUTLINE.wallet, {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 112, 0.5, 0),
		ZIndex = 2,
		Parent = f,
	})
	amount:GetPropertyChangedSignal("Text"):Connect(function()
		amount.TextSize = Board.fitSize(amount.Text, 57, FONT, 308 - 112 - 22)
	end)
	return f, amount
end

-- Tip plank 1031×56: starfish 50 centred 74 in, "Tip:" in white + the line in dark ink from 106 in.
function Board.tip(text: string): Frame
	local f = Kit.make("Frame", { BackgroundTransparency = 1, Size = UDim2.fromOffset(1031, 56) })
	Board.art("bw-tip-plank", 0, { Parent = f })
	Kit.icon("bw-starfish", 50, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0, 74, 0.5, 0),
		ZIndex = 2,
		Parent = f,
	})
	local row = Kit.make("Frame", {
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(106, 0),
		Size = UDim2.new(1, -106 - 30, 1, 0),
		ZIndex = 2,
		Parent = f,
	}, {
		Kit.list(Enum.FillDirection.Horizontal, 8, Enum.HorizontalAlignment.Left),
	})
	local size = Board.fitSize("Tip: " .. text, 34, FONT, 1031 - 106 - 40)
	Board.title("Tip:", size, OUTLINE.wallet, { LayoutOrder = 1, ZIndex = 2, Parent = row })
	Kit.make("TextLabel", {
		Text = text,
		RichText = true,
		TextSize = size,
		Font = FONT,
		TextColor3 = Board.TIP_INK,
		BackgroundTransparency = 1,
		AutomaticSize = Enum.AutomaticSize.XY,
		Size = UDim2.fromOffset(0, 0),
		LayoutOrder = 2,
		ZIndex = 2,
		Parent = row,
	})
	return f
end

-- "More coming" card: same paper, no ribbon, dashed inset border, faded fish and a short line.
function Board.soon(text: string): Frame
	local f = Kit.make("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(Board.CARD.X, Board.CARD.Y),
	})
	Board.art("bw-card-paper", 0, {
		Position = UDim2.fromOffset(-7 * K, -2),
		Size = UDim2.new(1, 13 * K, 1, 2 + 7 * K),
		Parent = f,
	})
	local inner = Kit.make("Frame", {
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(12, 12),
		Size = UDim2.new(1, -24, 1, -24),
		ZIndex = 2,
		Parent = f,
	})
	-- dashed border
	local dash, gap, col = 14, 9, Color3.fromHex("9b836b")
	local iw, ih = Board.CARD.X - 24, Board.CARD.Y - 24
	local function run(horizontal: boolean, len: number, x: number, y: number)
		local n = math.floor((len + gap) / (dash + gap))
		local used = n * dash + (n - 1) * gap
		local start = (len - used) / 2
		for i = 0, n - 1 do
			local o = start + i * (dash + gap)
			Kit.make("Frame", {
				BackgroundColor3 = col,
				BorderSizePixel = 0,
				Position = if horizontal
					then UDim2.fromOffset(x + o, y)
					else UDim2.fromOffset(x, y + o),
				Size = if horizontal then UDim2.fromOffset(dash, 3) else UDim2.fromOffset(3, dash),
				ZIndex = 2,
				Parent = inner,
			}, { Kit.corner(2) })
		end
	end
	run(true, iw - 24, 12, 0)
	run(true, iw - 24, 12, ih - 3)
	run(false, ih - 24, 0, 12)
	run(false, ih - 24, iw - 3, 12)
	Kit.icon("bw-ico-fish", 96, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.27),
		ImageColor3 = Color3.fromHex("000000"),
		ImageTransparency = 0.68,
		ZIndex = 3,
		Parent = inner,
	})
	Kit.make("TextLabel", {
		Text = text,
		TextSize = 30,
		Font = FONT,
		TextColor3 = Board.INK,
		TextWrapped = true,
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0.47),
		Size = UDim2.new(1, -20, 0.45, 0),
		TextYAlignment = Enum.TextYAlignment.Top,
		ZIndex = 3,
		Parent = inner,
	})
	return f
end

return Board
