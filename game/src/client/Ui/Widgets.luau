--!strict
-- Building blocks for the full-screen panels (board section 4): buttons, tabs, wallet, shop cards,
-- badge tiles, meters and pills. Sizes come from Theme.T / Theme.S so every screen matches.

local TweenService = game:GetService("TweenService")

local Kit = require(script.Parent.Kit)
local Theme = require(script.Parent.Theme)
local Icons = require(script.Parent.Icons)

local T, S = Theme.T, Theme.S

local Widgets = {}

-- Card art / badge colours per rarity (board ui3.css --c1..--m2, plus Divine and Secret).
local TIER: { [string]: { Color3 } } = {
	Common = { Color3.fromHex("95a4b3"), Color3.fromHex("5d6d7e") },
	Uncommon = { Color3.fromHex("79c96a"), Color3.fromHex("3f8a4a") },
	Rare = { Color3.fromHex("56b2ee"), Color3.fromHex("2b6cb5") },
	Epic = { Color3.fromHex("b48af0"), Color3.fromHex("6c47bd") },
	Legendary = { Color3.fromHex("f7cc5a"), Color3.fromHex("d0801f") },
	Mythic = { Color3.fromHex("ff7ab6"), Color3.fromHex("c2185b") },
	Divine = { Color3.fromHex("a8f3ff"), Color3.fromHex("2fa6c9") },
	Secret = { Color3.fromHex("6b4fa8"), Color3.fromHex("1f1238") },
}
Widgets.TIER = TIER
Widgets.CREAM = Color3.fromHex("fff8e6")
Widgets.BEIGE = Color3.fromHex("e9dfc8")
Widgets.BEIGE_LINE = Color3.fromHex("d6c9ac")
Widgets.WATER = { Color3.fromHex("5fd0e6"), Color3.fromHex("2496bd") }
Widgets.WARN = Color3.fromRGB(192, 86, 58)
Widgets.SOFT_LINE = Color3.fromRGB(207, 225, 234)

-- Painted plank buttons (Boardwalk kit). Each style picks a plank image and an optional tint;
-- purple / red / gold are the grey plank tinted, since only four colours were painted.
local PLANKS: { [string]: { image: string, tint: Color3?, dim: boolean? } } = {
	green = { image = "bw-btn-green" },
	orange = { image = "bw-btn-orange" },
	teal = { image = "bw-btn-teal" },
	gold = { image = "bw-btn-grey", tint = Color3.fromHex("ffcf5a") },
	purple = { image = "bw-btn-grey", tint = Color3.fromHex("b892ff") },
	red = { image = "bw-btn-grey", tint = Color3.fromHex("ff8f8f") },
	grey = { image = "bw-btn-wood" },
	locked = { image = "bw-btn-grey", dim = true },
}
-- Plank art is 640×~212 with a brass rivet in each corner; the slice keeps the rivets round.
local PLANK_SLICE = Rect.new(92, 76, 548, 134)
local PLANK_H = 212
Widgets.PLANKS = PLANKS

-- A 9-sliced plank image filling its parent (behind the parent's content).
function Widgets.plank(style: string, parent: GuiObject, height: number): ImageLabel
	local spec = PLANKS[style] or PLANKS.grey
	local img = Kit.make("ImageLabel", {
		Name = "Plank",
		Image = Icons[spec.image] or "",
		ImageColor3 = spec.tint or Color3.new(1, 1, 1),
		ScaleType = Enum.ScaleType.Slice,
		SliceCenter = PLANK_SLICE,
		SliceScale = height / PLANK_H,
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		ZIndex = parent.ZIndex,
		Parent = parent,
	})
	Kit.retryImage(img)
	return img
end

function Widgets.setPlank(img: ImageLabel, style: string)
	local spec = PLANKS[style] or PLANKS.grey
	img.Image = Icons[spec.image] or ""
	img.ImageColor3 = spec.tint or Color3.new(1, 1, 1)
end

function Widgets.tierColors(tier: string): { Color3 }
	return Widgets.TIER[tier] or Widgets.TIER.Common
end

-- Text label helper with automatic size.
function Widgets.label(text: string, size: number, props: { [string]: any }?): TextLabel
	return Kit.text(text, size, props)
end

-- Chunky button. style: green | orange | teal | gold | purple | red | grey | locked
function Widgets.button(
	text: string,
	style: string,
	width: number?,
	height: number?,
	iconId: string?
): TextButton
	local h = height or 52
	local b = Kit.make("TextButton", {
		Text = "",
		AutoButtonColor = false,
		Size = UDim2.fromOffset(width or 0, h),
		AutomaticSize = if width then Enum.AutomaticSize.None else Enum.AutomaticSize.X,
		BackgroundTransparency = 1,
	})
	local plank = Widgets.plank(style, b, h)
	local content = Kit.make("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		AutomaticSize = if width then Enum.AutomaticSize.None else Enum.AutomaticSize.X,
		Parent = b,
	}, {
		Kit.make("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			HorizontalAlignment = Enum.HorizontalAlignment.Center,
			VerticalAlignment = Enum.VerticalAlignment.Center,
			Padding = UDim.new(0, 6),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
		Kit.make("UIPadding", { PaddingLeft = UDim.new(0, 22), PaddingRight = UDim.new(0, 22) }),
	})
	if iconId then
		Kit.icon(iconId, math.floor(h * 0.6), { LayoutOrder = 1, Parent = content })
	end
	local label = Kit.title(
		text,
		math.max(T.label, math.floor(h * 0.58)), -- board buttons: label ≈ 0.6 of the plank height
		nil,
		{ LayoutOrder = 2, Parent = content }
	)
	local api = b :: any
	api:SetAttribute("Style", style)
	local function apply(s: string)
		Widgets.setPlank(plank, s)
		local spec = PLANKS[s] or PLANKS.grey
		-- White outlined labels on every plank; locked ones are dimmed.
		label.TextColor3 = if spec.dim then Color3.fromHex("ece6dc") else Theme.PAPER
		label.TextTransparency = if spec.dim then 0.15 else 0
	end
	apply(style)
	b:SetAttribute("Label", text)
	b:GetAttributeChangedSignal("Style"):Connect(function()
		apply(b:GetAttribute("Style") :: string)
	end)
	label.Name = "Label"
	return b
end

function Widgets.setButton(b: TextButton, text: string?, style: string?)
	local content = b:FindFirstChildOfClass("Frame")
	local label = content and content:FindFirstChild("Label") :: TextLabel?
	if text and label then
		label.Text = text
	end
	if style then
		b:SetAttribute("Style", style)
	end
end

-- Green "Owned" style chip with a drawn check mark, used instead of a button.
-- A leading "✓ " in text is dropped (older call sites); the check is always drawn.
local OWNED_INK = Color3.fromHex("1f4a17")
function Widgets.owned(text: string, width: number?, height: number?): Frame
	-- Board 4.8: a bright green plank with a dark check and white outlined "Owned".
	local label = string.gsub(text, "^✓%s*", "")
	local h = height or 48
	local f = Kit.make("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(width or 0, h),
		AutomaticSize = if width then Enum.AutomaticSize.None else Enum.AutomaticSize.X,
	})
	Widgets.plank("green", f, h)
	local row = Kit.make("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		AutomaticSize = if width then Enum.AutomaticSize.None else Enum.AutomaticSize.X,
		ZIndex = 2,
		Parent = f,
	}, {
		Kit.make("UIPadding", { PaddingLeft = UDim.new(0, 18), PaddingRight = UDim.new(0, 18) }),
		Kit.list(Enum.FillDirection.Horizontal, 6, Enum.HorizontalAlignment.Center),
	})
	Kit.check(math.floor(h * 0.55), OWNED_INK, { LayoutOrder = 1, ZIndex = 2, Parent = row })
	Kit.title(label, math.max(T.label, math.floor(h * 0.55)), nil, {
		LayoutOrder = 2,
		ZIndex = 2,
		Parent = row,
	})
	return f
end

-- Round badge with a check (done steps, claimed days).
function Widgets.checkBadge(size: number, bg: Color3, props: { [string]: any }?): Frame
	local p: { [string]: any } = { BackgroundColor3 = bg, Size = UDim2.fromOffset(size, size) }
	for k, v in props or {} do
		p[k] = v
	end
	local f = Kit.make("Frame", p, { Kit.round(), Kit.stroke(2, Theme.PAPER) })
	Kit.check(math.floor(size * 0.62), Theme.PAPER, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		ZIndex = (p.ZIndex or 1) + 1,
		Parent = f,
	})
	return f
end

-- Small rounded pill (counts, tags, "NEW").
function Widgets.pill(text: string, bg: Color3, fg: Color3, props: { [string]: any }?): TextLabel
	local p: { [string]: any } = {
		Text = text,
		Font = Theme.BODY_HEAVY,
		TextSize = T.caption,
		TextColor3 = fg,
		BackgroundColor3 = bg,
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromOffset(0, S.pill),
	}
	for k, v in props or {} do
		p[k] = v
	end
	return Kit.make("TextLabel", p, {
		Kit.round(),
		Kit.stroke(2),
		Kit.make("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8) }),
	})
end

-- Progress bar (green fill on beige track).
function Widgets.meter(width: number?, height: number?): (Frame, Frame)
	local track = Kit.make("Frame", {
		BackgroundColor3 = Color3.fromHex("e6dcc4"),
		Size = UDim2.new(if width then 0 else 1, width or 0, 0, height or 18),
		ClipsDescendants = true,
	}, { Kit.round(), Kit.stroke(2, Color3.fromHex("d2c4a5")) })
	local fill = Kit.make("Frame", {
		Size = UDim2.fromScale(0, 1),
		BorderSizePixel = 0,
		BackgroundColor3 = Color3.new(1, 1, 1),
		Parent = track,
	}, { Kit.round(), Kit.gradient(Color3.fromHex("7ee87f"), Color3.fromHex("2a9a3c")) })
	return track, fill
end

function Widgets.setMeter(fill: Frame, frac: number)
	TweenService:Create(fill, Theme.FAST, { Size = UDim2.fromScale(math.clamp(frac, 0, 1), 1) })
		:Play()
end

-- Board icons for the tab names used across screens.
local TAB_ICONS: { [string]: string } = {
	Rods = "bw-ico-rod",
	Bait = "bw-ico-bait",
	Fish = "bw-ico-fish",
	Rides = "bw-ico-surf",
	Passes = "bw-ico-ticket",
	Boosts = "bw-ico-boost",
	Coins = "bw-ico-coins",
	Pearls = "pearl",
	Spirits = "spirit-bubble-wisp",
	Boards = "bw-ico-surf",
}

-- Tabs row. Returns the row and a select(name) function; onSelect fires on click.
-- Board 4.8 tabs are ~80 px planks with a ~62 px icon and ~42 px outlined text.
local TAB_H = 72
Widgets.TAB_H = TAB_H
-- opts.compact: tighter padding and smaller text, for rows with five tabs (Bag).
function Widgets.tabs(
	names: { string },
	onSelect: (string) -> (),
	opts: { compact: boolean? }?
): (Frame, (string) -> ())
	local compact = opts ~= nil and opts.compact == true
	local padX = if compact then 14 else 26
	local row = Kit.make("Frame", {
		BackgroundTransparency = 1,
		AutomaticSize = Enum.AutomaticSize.XY,
		Size = UDim2.fromOffset(0, 0),
	}, { Kit.list(Enum.FillDirection.Horizontal, S.gap) })
	local buttons: { [string]: TextButton } = {}
	-- Plank tabs: the selected one is the sea-teal plank, the rest plain wood.
	local function selectTab(name: string)
		for n, b in buttons do
			local on = n == name
			Widgets.setPlank(b:FindFirstChild("Plank") :: ImageLabel, if on then "teal" else "grey")
			local label = b:FindFirstChild("Label", true) :: TextLabel
			label.TextTransparency = if on then 0 else 0.12
		end
	end
	for i, name in names do
		local b = Kit.make("TextButton", {
			Text = "",
			AutoButtonColor = false,
			BackgroundTransparency = 1,
			AutomaticSize = Enum.AutomaticSize.X,
			Size = UDim2.fromOffset(0, TAB_H),
			LayoutOrder = i,
			Parent = row,
		}, {
			Kit.make(
				"UIPadding",
				{ PaddingLeft = UDim.new(0, padX), PaddingRight = UDim.new(0, padX) }
			),
		})
		local plank = Widgets.plank("grey", b, TAB_H)
		-- The plank ignores the button's padding so it spans the whole tab.
		plank.Position = UDim2.fromOffset(-padX, 0)
		plank.Size = UDim2.new(1, padX * 2, 1, 0)
		-- Icon + name, as on the board's tabs.
		local content = Kit.make("Frame", {
			BackgroundTransparency = 1,
			AutomaticSize = Enum.AutomaticSize.XY,
			Size = UDim2.fromOffset(0, 0),
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.fromScale(0, 0.5),
			ZIndex = 2,
			Parent = b,
		}, { Kit.list(Enum.FillDirection.Horizontal, 6) })
		local iconId = TAB_ICONS[name]
		if iconId and Icons[iconId] then
			Kit.icon(
				iconId,
				if compact then TAB_H - 22 else TAB_H - 10,
				{ LayoutOrder = 1, Parent = content }
			)
		end
		local label = Kit.title(name, if compact then T.title + 2 else T.display + 2, nil, {
			LayoutOrder = 2,
			Parent = content,
		})
		label.Name = "Label"
		buttons[name] = b
		Kit.pressable(b, function()
			selectTab(name)
			onSelect(name)
		end)
	end
	return row, selectTab
end

-- Coin wallet on a short wooden plank. Returns the frame and its amount label.
-- icon: "coins" (default) or "pearl".
function Widgets.wallet(icon: string?): (Frame, TextLabel)
	local w = Kit.make("Frame", {
		BackgroundTransparency = 1,
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromOffset(0, TAB_H),
	})
	-- Plank behind (scale-sized, so it doesn't feed the automatic width) and the row on top.
	Widgets.plank("grey", w, TAB_H)
	local rowF = Kit.make("Frame", {
		BackgroundTransparency = 1,
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromScale(0, 1),
		ZIndex = 2,
		Parent = w,
	}, {
		Kit.list(Enum.FillDirection.Horizontal, 8),
		Kit.make("UIPadding", { PaddingLeft = UDim.new(0, 16), PaddingRight = UDim.new(0, 30) }),
	})
	local ic =
		Kit.icon(icon or (if Icons["bw-ico-coin"] then "bw-ico-coin" else "coins"), TAB_H - 14, {
			LayoutOrder = 1,
			Parent = rowF,
		})
	ic.Name = "Icon"
	local amount = Kit.title("0", T.display + 2, nil, { LayoutOrder = 2, Parent = rowF })
	return w, amount
end

-- Scrolling grid that grows with its children. Children are laid out in fixed-size cells.
-- rows: stretch cell heights so that many rows exactly fill the visible height (never below cell.Y).
function Widgets.grid(cell: Vector2, gap: number?, rows: number?): ScrollingFrame
	local sf = Kit.make("ScrollingFrame", {
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1),
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollBarThickness = 8,
		ScrollBarImageColor3 = Theme.LINE,
		ScrollingDirection = Enum.ScrollingDirection.Y,
	}, {
		Kit.make("UIGridLayout", {
			CellSize = UDim2.fromOffset(cell.X, cell.Y),
			CellPadding = UDim2.fromOffset(gap or 16, gap or 16),
			SortOrder = Enum.SortOrder.LayoutOrder,
			HorizontalAlignment = Enum.HorizontalAlignment.Left,
		}),
		-- Room for strokes / selection rings so they aren't clipped.
		Kit.make("UIPadding", {
			PaddingLeft = UDim.new(0, 8),
			PaddingRight = UDim.new(0, 12),
			PaddingTop = UDim.new(0, 10),
			PaddingBottom = UDim.new(0, 10),
		}),
	})
	-- Fit as many columns as the width allows, then stretch cells so each row is full
	-- (no ragged empty space on the right). Heights stay fixed.
	local layout = sf:FindFirstChildOfClass("UIGridLayout") :: UIGridLayout
	local g = gap or 16
	local function fit()
		local scale = 1
		local node: Instance? = sf
		while node do
			local s = node:FindFirstChildOfClass("UIScale")
			if s then
				scale *= s.Scale
			end
			node = node.Parent
		end
		local width = sf.AbsoluteSize.X / math.max(scale, 0.01) - 8 - 12 - sf.ScrollBarThickness
		if width <= 0 then
			return
		end
		local cols = math.max(1, math.floor((width + g) / (cell.X + g)))
		local cellW = math.floor((width - (cols - 1) * g) / cols)
		local cellH = cell.Y
		if rows then
			local height = sf.AbsoluteSize.Y / math.max(scale, 0.01) - 10 - 10
			cellH = math.max(cell.Y, math.floor((height - (rows - 1) * g) / rows))
		end
		layout.CellSize = UDim2.fromOffset(cellW, cellH)
	end
	sf:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	task.defer(fit)
	return sf
end

-- Vertical scrolling list.
function Widgets.list(gap: number?): ScrollingFrame
	return Kit.make("ScrollingFrame", {
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1),
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollBarThickness = 8,
		ScrollBarImageColor3 = Theme.LINE,
		ScrollingDirection = Enum.ScrollingDirection.Y,
	}, {
		Kit.list(Enum.FillDirection.Vertical, gap or 12),
		Kit.make("UIPadding", {
			PaddingLeft = UDim.new(0, 6),
			PaddingRight = UDim.new(0, 14),
			PaddingTop = UDim.new(0, 8),
			PaddingBottom = UDim.new(0, 8),
		}),
	})
end

export type CardOpts = {
	tier: string,
	icon: string,
	name: string,
	meta: string?,
	pill: string?,
	pillColor: Color3?,
	artHeight: number?,
	big: boolean?, -- larger name, description and button (Store cards, board 4.11)
	corner: string?, -- red ribbon tag over the top-right corner ("ONE\nTIME")
}

-- Red ribbon tag (bw-ribbon-tag, 475×304, its band already tilts ~8° up to the right) with
-- outlined white text, for "BEST SELLER" / "ONE TIME" corners. rot tilts the whole tag.
function Widgets.ribbonTag(text: string, width: number, rot: number): ImageLabel
	local h = math.floor(width * 304 / 475)
	local img = Kit.make("ImageLabel", {
		Image = Icons["bw-ribbon-tag"] or "",
		ScaleType = Enum.ScaleType.Fit,
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(width, h),
		Rotation = rot,
		ZIndex = 8,
	})
	Kit.retryImage(img)
	local lines = #string.split(text, "\n")
	local label = Kit.title(text, math.floor(width * (if lines > 1 then 0.17 else 0.15)), nil, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.42),
		Rotation = -8,
		LineHeight = 0.85,
		ZIndex = 9,
		Parent = img,
	})
	label.Name = "Label"
	return img
end

-- Coloured art band across the top of a rounded card, rounded on top and square at the bottom.
-- One gradient frame runs `radius` px past the band and a plain strip in the card colour hides
-- that overhang, so the gradient never has a seam (a separate square-off patch with its own
-- gradient left a visible step). Content placed below the band needs ZIndex ≥ 3.
-- `height` may be a number (px) or a UDim (scale + offset) for bands that scale with the card.
function Widgets.artTop(
	card: GuiObject,
	height: number | UDim,
	radius: number,
	colors: ColorSequence
): Frame
	local h: UDim = if typeof(height) == "number" then UDim.new(0, height) else height
	local art = Kit.make("Frame", {
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0,
		Size = UDim2.new(UDim.new(1, 0), UDim.new(h.Scale, h.Offset + radius)),
		Parent = card,
	}, {
		Kit.corner(radius),
		Kit.make("UIGradient", { Rotation = 110, Color = colors }),
	})
	Kit.make("Frame", {
		BackgroundColor3 = card.BackgroundColor3,
		BorderSizePixel = 0,
		Position = UDim2.new(UDim.new(0, 0), h),
		Size = UDim2.new(1, 0, 0, radius),
		ZIndex = 2,
		Parent = card,
	})
	return art
end

-- Compact shop card (board 4.8 – 4.11): rarity-coloured art band, name, one or two lines of meta,
-- a full-width action at the bottom. Two rows of these fit a panel without scrolling.
Widgets.CARD = Vector2.new(200, 200) -- minimum cell; grids stretch the width to fill each row

-- Dashed outline drawn from short bars (UIStroke has no dashes). Board 4.8 "More rods arrive".
function Widgets.dashed(f: GuiObject, color: Color3, dash: number?, inset: number?)
	local n, i, t = 9, inset or 6, 4
	local len = dash or 0.07
	for k = 0, n - 1 do
		local u = (k + 0.5) / n
		for _, edge in { 0, 1 } do
			Kit.make("Frame", { -- top / bottom
				BackgroundColor3 = color,
				BorderSizePixel = 0,
				AnchorPoint = Vector2.new(0.5, edge),
				Position = UDim2.new(u, 0, edge, if edge == 0 then i else -i),
				Size = UDim2.new(len, 0, 0, t),
				ZIndex = f.ZIndex + 1,
				Parent = f,
			}, { Kit.round() })
			Kit.make("Frame", { -- left / right
				BackgroundColor3 = color,
				BorderSizePixel = 0,
				AnchorPoint = Vector2.new(edge, 0.5),
				Position = UDim2.new(edge, if edge == 0 then i else -i, u, 0),
				Size = UDim2.new(0, t, len, 0),
				ZIndex = f.ZIndex + 1,
				Parent = f,
			}, { Kit.round() })
		end
	end
end

-- Board "more … arrive with each update" cell: dashed outline, a faded fish and two lines.
function Widgets.soonCard(text: string): Frame
	local f = Kit.make("Frame", { BackgroundColor3 = Color3.fromHex("f7ecd6") }, {
		Kit.corner(S.radius + 2),
	})
	Widgets.dashed(f, Color3.fromHex("b7a27e"))
	Kit.icon("bw-ico-fish", 90, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.3),
		ImageColor3 = Color3.fromHex("000000"),
		ImageTransparency = 0.72,
		ZIndex = 2,
		Parent = f,
	})
	Kit.text(text, T.body, {
		Font = Theme.DISPLAY,
		TextColor3 = Color3.fromHex("6d5a3e"),
		TextWrapped = true,
		AutomaticSize = Enum.AutomaticSize.None,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.new(1, -28, 0.42, 0),
		TextYAlignment = Enum.TextYAlignment.Top,
		ZIndex = 2,
		Parent = f,
	})
	return f
end

-- Make a button / chip fill the card's action slot.
function Widgets.fill(obj: GuiObject, parent: Instance)
	obj.AutomaticSize = Enum.AutomaticSize.None
	obj.AnchorPoint = Vector2.zero
	obj.Position = UDim2.new()
	obj.Size = UDim2.fromScale(1, 1)
	obj.Parent = parent
end

-- Plank header band (board 4: "You gain (forever):", "Rebirth Road", "YOU KEEP"…): a plank strip
-- across the section with the title in outlined white. style: "grey" (wood) or "teal".
function Widgets.band(text: string, style: string?, height: number?): Frame
	local h = height or 40
	local f = Kit.make("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, h),
	})
	Widgets.plank(style or "grey", f, h)
	Kit.title(text, if h >= 40 then T.title - 2 else T.label, nil, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		ZIndex = 2,
		Parent = f,
	})
	return f
end

-- Cream box with a coloured ribbon header pinned across its top (gain cards, keep/resets, chest…).
-- Returns the box and the content frame under the ribbon.
function Widgets.ribbonBox(title: string, color: Color3, ribbonH: number?): (Frame, Frame)
	local rh = ribbonH or 30
	local box = Kit.make("Frame", {
		BackgroundColor3 = Color3.fromHex("fff6e2"),
	}, { Kit.corner(S.radiusSm + 2), Kit.stroke(S.stroke) })
	local ribbon = Kit.make("Frame", {
		BackgroundColor3 = Color3.new(1, 1, 1),
		Position = UDim2.fromOffset(4, 4),
		Size = UDim2.new(1, -8, 0, rh),
		ZIndex = 2,
		Parent = box,
	}, {
		Kit.corner(6),
		Kit.stroke(2),
		Kit.make("UIGradient", {
			Rotation = 90,
			Color = ColorSequence.new(color, color:Lerp(Color3.new(0, 0, 0), 0.22)),
		}),
	})
	for _, x in { 0, 1 } do
		Kit.make("Frame", {
			BackgroundColor3 = Color3.fromHex("f2c14e"),
			AnchorPoint = Vector2.new(x, 0.5),
			Position = UDim2.new(x, if x == 0 then 6 else -6, 0.5, 0),
			Size = UDim2.fromOffset(9, 9),
			ZIndex = 3,
			Parent = ribbon,
		}, { Kit.round(), Kit.stroke(1.5, Color3.fromHex("9a6a12")) })
	end
	Kit.title(title, if rh >= 34 then T.title - 4 else T.label, nil, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		ZIndex = 3,
		Parent = ribbon,
	})
	local content = Kit.make("Frame", {
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(0, rh + 6),
		Size = UDim2.new(1, 0, 1, -(rh + 6)),
		ZIndex = 2,
		Parent = box,
	})
	return box, content
end

-- Brass rivets in a frame's corners (board 4 header cards, tags).
function Widgets.pins(f: GuiObject, inset: number?, size: number?)
	local i, s = inset or 8, size or 9
	for _, c in { { 0, 0 }, { 1, 0 }, { 0, 1 }, { 1, 1 } } do
		Kit.make("Frame", {
			BackgroundColor3 = Color3.fromHex("f2c14e"),
			AnchorPoint = Vector2.new(c[1], c[2]),
			Position = UDim2.new(
				c[1],
				if c[1] == 0 then i else -i,
				c[2],
				if c[2] == 0 then i else -i
			),
			Size = UDim2.fromOffset(s, s),
			ZIndex = f.ZIndex + 2,
			Parent = f,
		}, { Kit.round(), Kit.stroke(1.5, Color3.fromHex("9a6a12")) })
	end
end

-- Light-wood header card with rivets (board 4: "Tank earns", "In the tank now", the Index bar).
function Widgets.woodCard(props: { [string]: any }?): Frame
	local p: { [string]: any } = { BackgroundColor3 = Color3.fromHex("f8ecd2") }
	for k, v in props or {} do
		p[k] = v
	end
	local f = Kit.make("Frame", p, {
		Kit.corner(S.radiusSm + 2),
		Kit.stroke(S.stroke, Color3.fromHex("b98c5e")),
		Kit.make("UIGradient", {
			Rotation = 90,
			Color = ColorSequence.new(Color3.fromHex("fffaf0"), Color3.fromHex("f1e0bd")),
		}),
	})
	Widgets.pins(f, 8, 8)
	return f
end

-- Cream name tag on a light plank with a pin at each end ("Empty slot", fish names, "Slot 9").
function Widgets.tag(text: string, height: number?, props: { [string]: any }?): Frame
	local h = height or 34
	local p: { [string]: any } = {
		BackgroundColor3 = Color3.new(1, 1, 1),
		Size = UDim2.new(1, 0, 0, h),
	}
	for k, v in props or {} do
		p[k] = v
	end
	local f = Kit.make("Frame", p, {
		Kit.corner(8),
		Kit.stroke(S.stroke, Color3.fromHex("a8794c")),
		Kit.make("UIGradient", {
			Rotation = 90,
			Color = ColorSequence.new(Color3.fromHex("fff6e2"), Color3.fromHex("ecd9b4")),
		}),
	})
	for _, x in { 0, 1 } do
		Kit.make("Frame", {
			BackgroundColor3 = Color3.fromHex("f2c14e"),
			AnchorPoint = Vector2.new(x, 0.5),
			Position = UDim2.new(x, if x == 0 then 7 else -7, 0.5, 0),
			Size = UDim2.fromOffset(8, 8),
			ZIndex = f.ZIndex + 1,
			Parent = f,
		}, { Kit.round(), Kit.stroke(1.5, Color3.fromHex("9a6a12")) })
	end
	local label = Kit.text(text, if h >= 34 then T.body else T.label, {
		Name = "Label",
		Font = Theme.DISPLAY,
		TextColor3 = Theme.INK,
		AutomaticSize = Enum.AutomaticSize.None,
		Size = UDim2.new(1, -28, 1, 0),
		Position = UDim2.fromOffset(14, 0),
		TextTruncate = Enum.TextTruncate.AtEnd,
		ZIndex = f.ZIndex + 1,
		Parent = f,
	})
	label.TextScaled = false
	return f
end

-- Glass tank jar (board 4.5): wooden lid on top, pale water glass with bubbles and weed.
-- Returns the root (fills its cell) and the glass frame to put contents in.
local GLASS_TOP = Color3.fromHex("d9f6fb")
local GLASS_BOT = Color3.fromHex("8fd5e4")
function Widgets.jar(lidH: number, grey: boolean?): (Frame, Frame)
	local root = Kit.make("Frame", { BackgroundTransparency = 1 })
	local lid = Kit.make("Frame", {
		Name = "Lid",
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, lidH),
		ZIndex = 3,
		Parent = root,
	})
	if lidH > 0 then
		Widgets.plank("grey", lid, lidH)
	end
	local glass = Kit.make("Frame", {
		BackgroundColor3 = Color3.new(1, 1, 1),
		Position = UDim2.fromOffset(6, math.max(lidH - 6, 0)),
		Size = UDim2.new(1, -12, 1, -math.max(lidH - 6, 0)),
		ClipsDescendants = true,
		ZIndex = 2,
		Parent = root,
	}, {
		Kit.corner(14),
		Kit.stroke(S.stroke),
		Kit.make("UIGradient", {
			Rotation = 90,
			Color = if grey
				then ColorSequence.new(Color3.fromHex("e4e6e8"), Color3.fromHex("a9b0b6"))
				else ColorSequence.new(GLASS_TOP, GLASS_BOT),
		}),
	})
	-- Shine down the left side and a few bubbles.
	Kit.make("Frame", {
		BackgroundColor3 = Color3.new(1, 1, 1),
		BackgroundTransparency = 0.45,
		Position = UDim2.fromOffset(8, 10),
		Size = UDim2.new(0, 6, 1, -40),
		ZIndex = 2,
		Parent = glass,
	}, { Kit.round() })
	for _, b in { { 0.78, 0.18, 9 }, { 0.86, 0.32, 6 }, { 0.2, 0.4, 7 }, { 0.72, 0.5, 5 } } do
		Kit.make("Frame", {
			BackgroundTransparency = 1,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(b[1], b[2]),
			Size = UDim2.fromOffset(b[3], b[3]),
			ZIndex = 2,
			Parent = glass,
		}, { Kit.round(), Kit.stroke(1.5, Color3.new(1, 1, 1)) })
	end
	if not grey then
		-- Weed tufts at the bottom corners.
		for _, side in { 0, 1 } do
			for k = 0, 1 do
				Kit.make("Frame", {
					BackgroundColor3 = Color3.fromHex("5fae8a"),
					BackgroundTransparency = 0.35,
					AnchorPoint = Vector2.new(0.5, 1),
					Position = UDim2.new(side, if side == 0 then 16 + k * 9 else -16 - k * 9, 1, 6),
					Size = UDim2.fromOffset(7, 30 - k * 9),
					Rotation = if side == 0 then -8 + k * 14 else 8 - k * 14,
					ZIndex = 2,
					Parent = glass,
				}, { Kit.round() })
			end
		end
	end
	return root, glass
end

-- Board-4 card (4.8 Shop, 4.11 Store): cream paper face with a brown outline, a rarity ribbon
-- pinned across the top, the picture over a painted swatch in the rarity colour, name, one or two
-- description lines and a rounded button that doesn't run edge to edge.
-- Every part is a fraction of the card's height, measured off the boards, so a card looks the same
-- in any cell size (text uses TextScaled inside boxes of those heights).
-- Returns the card and the action holder (put a button / owned chip in it with Widgets.fill).
local CARD_RIBBON = 0.135 -- rarity ribbon
local CARD_NAME = 0.125 -- name line
local CARD_LINE = 0.082 -- each description line (room for wrapped text at ~19 px)
local CARD_BTN = 0.17 -- button height
local CARD_BTN_W = 0.84 -- button width
local CARD_FOOT = 0.045 -- under the button
local DESC_INK = Color3.fromHex("5b4430")
-- Product of the UIScales above obj (panels scale to fit the screen).
function Widgets.uiScale(obj: Instance): number
	local scale = 1
	local node: Instance? = obj
	while node do
		local s = node:FindFirstChildOfClass("UIScale")
		if s then
			scale *= s.Scale
		end
		node = node.Parent
	end
	return math.max(scale, 0.01)
end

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
		-- Rounded display face like the board's description lines (Nunito's small x-height read
		-- smaller than the board at the same size).
		meta.Font = Theme.DISPLAY
		local metaFit =
			Kit.make("UITextSizeConstraint", { MaxTextSize = 21, MinTextSize = 11, Parent = meta })
		-- Board description text is ~7% of the card height. Wrapped (multi-line) descriptions get
		-- that size directly; TextScaled alone picks sizes well under it.
		local function sizeText()
			local h = card.AbsoluteSize.Y / Widgets.uiScale(card)
			if h <= 0 then
				return
			end
			local px = math.clamp(math.floor(h * 0.074), 12, 22)
			if lines > 1 then
				meta.TextScaled = false
				meta.TextSize = px
			else
				metaFit.MaxTextSize = px
			end
		end
		card:GetPropertyChangedSignal("AbsoluteSize"):Connect(sizeText)
		task.defer(sizeText)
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

export type BadgeOpts = {
	tier: string,
	icon: string,
	name: string,
	corner: string?, -- bottom-left dark tag (weight / reach)
	zone: string?, -- top-right zone tag
	size: string?, -- top-left size tag (Big, Huge, Colossal)
	gear: boolean?, -- rarity-coloured art instead of water
	silhouette: boolean?,
}

-- Badge tile (board 4.2): light-wood card, rarity plank across the top with outlined white letters,
-- an inset water (or rarity) art box with the zone tag at its top and the weight tag at its foot,
-- name on the wood below. Returns the tile; selection ring via setSelected.
local BADGE_BAND = 30
function Widgets.badge(o: BadgeOpts): TextButton
	local colors = Widgets.tierColors(o.tier)
	local tile = Kit.make("TextButton", {
		Text = "",
		AutoButtonColor = false,
		BackgroundColor3 = Color3.new(1, 1, 1),
		ClipsDescendants = false,
	}, {
		Kit.corner(S.radiusSm),
		Kit.make("UIGradient", {
			Rotation = 90,
			Color = ColorSequence.new(Color3.fromHex("fff6e2"), Color3.fromHex("efdcb6")),
		}),
	})
	local stroke = Kit.stroke(S.stroke)
	stroke.Name = "Ring"
	stroke.Parent = tile
	-- Rarity plank
	local band = Kit.make("Frame", {
		BackgroundColor3 = Color3.new(1, 1, 1),
		Position = UDim2.fromOffset(4, 4),
		Size = UDim2.new(1, -8, 0, BADGE_BAND),
		ZIndex = 2,
		Parent = tile,
	}, {
		Kit.corner(6),
		Kit.stroke(2),
		Kit.make("UIGradient", {
			Rotation = 90,
			Color = ColorSequence.new(colors[1], colors[1]:Lerp(colors[2], 0.6)),
		}),
	})
	Kit.title(string.upper(o.tier), T.caption, nil, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		ZIndex = 3,
		Parent = band,
	})
	-- Art box, inset like a framed picture.
	local art = Kit.make("Frame", {
		Position = UDim2.fromOffset(6, BADGE_BAND + 8),
		Size = UDim2.new(1, -12, 1, -(BADGE_BAND + 8) - 34),
		BackgroundColor3 = Color3.new(1, 1, 1),
		ClipsDescendants = true,
		ZIndex = 2,
		Parent = tile,
	}, {
		Kit.corner(8),
		Kit.stroke(2),
		Kit.make("UIGradient", {
			Rotation = if o.gear then 110 else 90,
			Color = if o.gear
				then ColorSequence.new(colors[1], colors[2])
				else ColorSequence.new(Color3.fromHex("63cbe0"), Color3.fromHex("1f8fb0")),
		}),
	})
	if not o.gear then
		-- Reef weed in the bottom corner.
		for k = 0, 2 do
			Kit.make("Frame", {
				BackgroundColor3 = if k == 1
					then Color3.fromHex("e58fb8")
					else Color3.fromHex("6cc28a"),
				BackgroundTransparency = 0.25,
				AnchorPoint = Vector2.new(0.5, 1),
				Position = UDim2.new(1, -14 - k * 8, 1, 6),
				Size = UDim2.fromOffset(6, 26 - k * 5),
				Rotation = 10 - k * 10,
				ZIndex = 2,
				Parent = art,
			}, { Kit.round() })
		end
	end
	local icon = Kit.icon(o.icon, 80, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.56),
		Size = UDim2.fromScale(0.8, 0.8),
		ZIndex = 3,
		Parent = art,
	})
	Kit.make("UIAspectRatioConstraint", { Parent = icon })
	if o.silhouette and icon:IsA("ImageLabel") then
		icon.ImageColor3 = Color3.fromRGB(15, 40, 60)
		icon.ImageTransparency = 0.35
	end
	if o.zone then
		Widgets.pill(o.zone, Theme.PAPER, Theme.INK, {
			Font = Theme.DISPLAY,
			TextSize = T.caption,
			Size = UDim2.fromOffset(0, 20),
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, 0, 0, 4),
			ZIndex = 4,
			Parent = art,
		})
	end
	if o.size then
		Widgets.pill(string.upper(o.size), Theme.GOLD, Color3.fromHex("4a3200"), {
			TextSize = T.caption - 4,
			Size = UDim2.fromOffset(0, 18),
			AnchorPoint = Vector2.new(1, 1),
			Position = UDim2.new(1, -4, 1, -4),
			ZIndex = 4,
			Parent = art,
		})
	end
	if o.corner then
		Widgets.pill(o.corner, Color3.fromRGB(28, 40, 52), Theme.PAPER, {
			Font = Theme.DISPLAY,
			TextSize = T.caption + 1,
			Size = UDim2.fromOffset(0, 24),
			AnchorPoint = Vector2.new(0, 1),
			Position = UDim2.new(0, 4, 1, -4),
			ZIndex = 4,
			Parent = art,
		})
	end
	Kit.text(o.name, T.body, {
		Font = Theme.DISPLAY,
		TextColor3 = Theme.INK,
		TextTruncate = Enum.TextTruncate.AtEnd,
		AutomaticSize = Enum.AutomaticSize.None,
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 4, 1, -5),
		Size = UDim2.new(1, -8, 0, 26),
		ZIndex = 2,
		Parent = tile,
	})
	return tile
end

function Widgets.setSelected(tile: GuiObject, on: boolean)
	local ring = tile:FindFirstChild("Ring") :: UIStroke?
	if ring then
		ring.Color = if on then Theme.GOLD else Theme.LINE
		ring.Thickness = if on then 5 else S.stroke
	end
end

-- White rounded card with stroke and padding; children stack vertically.
function Widgets.box(props: { [string]: any }?): Frame
	local f = Kit.card(props or {})
	f.BackgroundColor3 = Theme.PAPER
	Kit.pad(S.pad).Parent = f
	return f
end

-- Section header: big word + small grey note.
function Widgets.header(title: string, note: string?): Frame
	local row = Kit.make("Frame", {
		BackgroundTransparency = 1,
		AutomaticSize = Enum.AutomaticSize.XY,
		Size = UDim2.fromOffset(0, 0),
	}, { Kit.list(Enum.FillDirection.Horizontal, 10) })
	Kit.text(title, T.title, { Font = Theme.DISPLAY, LayoutOrder = 1, Parent = row })
	if note then
		Kit.text(note, T.caption, { TextColor3 = Theme.INK2, LayoutOrder = 2, Parent = row })
	end
	return row
end

return Widgets
