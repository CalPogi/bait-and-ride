--!strict
-- Pieces of the glossy look (design board section 15, Brain/Design/Screens v2.md): window, buttons, tabs,
-- cards, ribbons. Positions are px of the 1600 × 900 pictures in assets/art/ui/generated; Glossy.on turns
-- them into the 1672 × 941 canvas every page is drawn on.
--
-- Every piece is its own picture (Kiel: "make sure to generate them in layers"), with the words as real text
-- on top: `ui-<shape>-<colour>`, cut in nine so that it fits any size (tools/ui_pieces.py, Ui/Pieces). Without its
-- picture in Ui/Layers a piece is drawn with plain frames, so a page works before its art is there.

local GuiService = game:GetService("GuiService")

local Canvas = require(script.Parent.Canvas)
local Layers = require(script.Parent.Layers)
local Pieces = require(script.Parent.Pieces)

export type Surface = Canvas.Surface
export type Paint = { top: string, low: string, edge: string }

local Glossy = {}

local INK = "14284f" -- the dark blue outline round every piece and letter
Glossy.INK = INK
local WHITE = "ffffff"
local K = 1672 / 1600
local EDGE = 14
local ZOOM = 1.14

Glossy.paint = table.freeze({
	green = { top = "5ee04a", low = "1ea321", edge = "0f5a1c" },
	red = { top = "ff6259", low = "d81f2c", edge = "7a0f1c" },
	yellow = { top = "ffd84a", low = "ffae12", edge = "8a4a05" },
	blue = { top = "4fb8ff", low = "1b84ea", edge = "124a9c" },
	sky = { top = "a5ecff", low = "6fd0fb", edge = "1b4f9c" },
	deep = { top = "2f93f5", low = "1356c4", edge = "0d2f7c" },
	purple = { top = "c07af7", low = "9a47e6", edge = "3f1a86" },
	violet = { top = "7a3fd6", low = "36127c", edge = "1f0a52" },
	orange = { top = "ffa23c", low = "ef6d12", edge = "8a3505" },
	leaf = { top = "7be04f", low = "1f9a2e", edge = "0f5a1c" },
	pink = { top = "ff9fd0", low = "e84f9c", edge = "7d1c55" },
	rose = { top = "ff6078", low = "f5335f", edge = "4c1232" },
	storm = { top = "4a46a4", low = "39398c", edge = "02124a" },
	teal = { top = "4fe0cf", low = "12a39b", edge = "0b5551" },
	steel = { top = "7f9cc6", low = "4f6b98", edge = "2c4068" },
	white = { top = "ffffff", low = "d8e6f5", edge = "8ea6c4" },
	night = { top = "1d4f96", low = "12346e", edge = "0d2450" }, -- not found yet
	dark = { top = "b02236", low = "8c1226", edge = "5a0a18" }, -- the timer on a red header
	grey = { top = "b4bfcc", low = "7f8d9e", edge = "3f4a58" },
}) :: { [string]: Paint }

local COLOUR: { [Paint]: string } = {} -- the name of each paint
for name, paint in Glossy.paint do
	COLOUR[paint] = name
end

-- Each rarity's tile (a paint) and chip (a colour).
Glossy.rarity = table.freeze({
	Common = { paint = "teal", chip = "0f7f86" },
	Uncommon = { paint = "leaf", chip = "17782a" },
	Rare = { paint = "blue", chip = "1356c4" },
	Epic = { paint = "purple", chip = "5b21b0" },
	Legendary = { paint = "yellow", chip = "c46a05" },
	Mythic = { paint = "rose", chip = "c4143f" },
	Other = { paint = "pink", chip = "b3246f" }, -- Divine, Secret
}) :: { [string]: { paint: string, chip: string } }

-- A surface on a canvas page (ctx.body) in picture px. On a phone a window is drawn larger, up to the top and
-- bottom of the page, so that its words can be read; whole: the page needs the full picture, so it is not.
function Glossy.on(body: GuiObject, whole: boolean?): Surface
	local f = Instance.new("Frame")
	f.Name = "Glossy"
	f.BackgroundTransparency = 1
	f.Size = UDim2.fromOffset(1600, 900)
	local scale = Instance.new("UIScale")
	scale.Scale = K
	if not whole and Canvas.isPhone() then
		scale.Scale = K * ZOOM
		-- the middle of the window stays in the middle. The page leaves a strip as high as Roblox's top bar free
		-- at the bottom (Ui/Router): half of it goes above, so that the title is not behind Roblox's buttons
		local view = (workspace.CurrentCamera :: Camera).ViewportSize
		local bar = GuiService.TopbarInset.Height
		local drop = bar / 2 / math.min(view.X / 1672, (view.Y - bar) / 941)
		f.Position = UDim2.fromOffset(836 - 804 * K * ZOOM, 6 + drop - 40 * K * ZOOM)
	end
	scale.Parent = f
	f.Parent = body
	return Canvas.on(f)
end

-- The piece's picture, or nil while it is not uploaded.
local function art(
	s: Surface,
	name: string,
	x: number,
	y: number,
	w: number,
	h: number
): ImageLabel?
	local key = "v3-" .. name
	return if Layers[key] then Canvas.opaque(s, key, x, y, w, h) else nil
end

local function frame(
	s: Surface,
	x: number,
	y: number,
	w: number,
	h: number,
	color: string,
	radius: number
): Frame
	local _, f = Canvas.group(s, x, y, w, h, {
		BackgroundTransparency = 0,
		BackgroundColor3 = Color3.fromHex(color),
	})
	if radius > 0 then
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0, radius)
		corner.Parent = f
	end
	return f
end

local function fade(f: GuiObject, top: Color3, low: Color3)
	local g = Instance.new("UIGradient")
	f.BackgroundColor3 = Color3.new(1, 1, 1)
	g.Color = ColorSequence.new(top, low)
	g.Rotation = 90
	g.Parent = f
end

-- Draws a piece over (x, y, w, h), its outline included. k: how large its corners are (1 = as on the approved
-- screens); smaller when the piece is too small for them. Nil when its picture is missing.
function Glossy.piece(
	s: Surface,
	name: string,
	x: number,
	y: number,
	w: number,
	h: number,
	k: number?
): ImageLabel?
	local p, l = Pieces[name], Layers[name]
	if not p or not l then
		return nil
	end
	local img = Canvas.img(s, name, x, y, w, h)
	local left, top, right, low = p[3], p[4], p[5], p[6]
	if left > 0 then
		local size = math.min(k or 1, w / (left + right + 2), h / (top + low + 2))
		local dots = l.w / p[1] -- picture px to a page px
		img.ScaleType = Enum.ScaleType.Slice
		img.SliceCenter =
			Rect.new(left * dots, top * dots, (p[1] - right) * dots, (p[2] - low) * dots)
		img.SliceScale = size / dots
	end
	return img
end

-- Which shape a slab has, by its name; most are tiles.
local BUTTONS = {
	button = true,
	mark = true,
	count = true,
	sign = true,
	ends = true,
	list = true,
}
local PILLS = { wallet = "night", timer = "" }
local PILL = { dark = "dark", leaf = "green", night = "night", purple = "purple" }
local GREEN = { leaf = "green", deep = "blue" }

local function picture(
	s: Surface,
	name: string,
	x: number,
	y: number,
	w: number,
	h: number,
	paint: Paint
): ImageLabel?
	local color = COLOUR[paint] or "blue"
	local kind = string.match(name, "^%a+") :: string
	if name == "knob" then
		return Glossy.piece(s, "ui-knob", x - 4, y - 4, w + 8, h + 8)
	elseif PILLS[kind] then
		return Glossy.piece(s, "ui-pill-" .. (PILL[color] or "night"), x, y, w, h)
	elseif BUTTONS[kind] then
		-- as on the approved screens a button's corners grow with it
		local look = "ui-button-" .. (GREEN[color] or color)
		return Glossy.piece(s, look, x - 4, y - 4, w + 8, h + 8, math.min(1, (h + 8) / 88))
	elseif kind == "big" then -- rounder, as under a catch
		return Glossy.piece(s, "ui-big-" .. color, x - 4, y - 4, w + 8, h + 8, (h + 8) / 130)
	elseif name == "row" or name == "row-deep" then
		return Glossy.piece(s, "ui-" .. name, x - 2, y - 2, w + 4, h + 4)
	elseif name == "day" then
		return Glossy.piece(s, "ui-tile-day", x - 3, y - 3, w + 6, h + 6)
	end
	return Glossy.piece(
		s,
		"ui-tile-" .. color,
		x - 3,
		y - 3,
		w + 6,
		h + 6,
		if h < 90 then 0.8 else 1
	)
end

-- A glossy slab: outline, dark lower lip, body that gets darker downwards, a bright line along the top.
-- lip: how high the lower lip is. Returns a surface on the body, cut off at its edge.
function Glossy.slab(
	s: Surface,
	name: string,
	x: number,
	y: number,
	w: number,
	h: number,
	paint: Paint,
	radius: number,
	lip: number?
): Surface
	local low = lip or 6
	local inside = { BackgroundTransparency = 1, ClipsDescendants = true }
	if art(s, name, x, y, w, h) or picture(s, name, x, y, w, h, paint) then
		return (Canvas.group(s, x, y, w, h, inside))
	end
	local rim = frame(s, x, y, w, h, paint.edge, radius)
	local line = Instance.new("UIStroke")
	line.Color = Color3.fromHex(INK)
	line.Thickness = 4
	line.Parent = rim
	fade(
		frame(s, x, y, w, h - low, WHITE, radius),
		Color3.fromHex(paint.top),
		Color3.fromHex(paint.low)
	)
	if h > 40 then
		local shine = frame(s, x + radius * 0.8, y + 4, w - radius * 1.6, 4, WHITE, 2)
		shine.BackgroundTransparency = 0.45
	end
	return (Canvas.group(s, x, y, w, h, inside))
end

-- Where a window and what is on it stand, read off the approved screens: each page has its own numbers.
export type Place = {
	box: { number }, -- x, y, w, h
	head: number, -- where the sheet under the title bar starts
	icon: { number }, -- middle x, middle y, size
	title: { number }, -- left x, middle y, size
	cross: { number }, -- x, y, w, h
}
local USUAL: Place = {
	box = { 183, 110, 1242, 716 },
	head = 217,
	icon = { 326, 134, 182 },
	title = { 465, 168, 90 },
	cross = { 1273, 122, 103, 95 },
}

-- The line round the words on a card of each colour.
Glossy.line = table.freeze({
	yellow = "4a1d06",
	orange = "4a1606",
	green = "0a3a1c",
	leaf = "0a3a1c",
	purple = "2a0c56",
	violet = "1d0a46",
	pink = "40103a",
	rose = "4c1232",
	storm = "140c3c",
	red = "3d0712",
	teal = "073c42",
}) :: { [string]: string }

-- The window: sky blue body under a coloured header, the page's icon breaking out of it, title, red X.
function Glossy.window(
	s: Surface,
	paint: Paint,
	icon: string,
	title: string,
	close: () -> (),
	place: Place?
)
	local p = place or USUAL
	local b, i, t, c = p.box, p.icon, p.title, p.cross
	local color = COLOUR[paint] or "blue"
	if Glossy.piece(s, "ui-window-" .. (GREEN[color] or color), b[1], b[2], b[3], b[4]) then
		-- the sheet's picture starts with 8 px of shadow
		Glossy.piece(s, "ui-body", b[1] + 6, p.head - 8, b[3] - 12, b[2] + b[4] - 6 - p.head + 8)
	else
		Glossy.slab(s, "window", 188, 116, 1232, 704, Glossy.paint.sky, 44, 14)
		if not art(s, "header-" .. string.lower(title), 188, 116, 1232, 100) then
			local top = frame(s, 188, 116, 1232, 100, WHITE, 44)
			fade(top, Color3.fromHex(paint.top), Color3.fromHex(paint.low))
			-- square lower corners, so the header meets the body in a straight line
			local half = Color3.fromHex(paint.top):Lerp(Color3.fromHex(paint.low), 0.54)
			fade(frame(s, 188, 170, 1232, 46, WHITE, 0), half, Color3.fromHex(paint.low))
			frame(s, 188, 212, 1232, 4, INK, 0)
		end
	end
	if Canvas.has(icon) then
		Canvas.fit(s, icon, i[1], i[2], i[3], i[3])
	end
	local words = Canvas.text(s, title, t[1], t[2], t[3], WHITE, "0b0f33", 640, "left")
	local line = words:FindFirstChildOfClass("UIStroke")
	if line then
		line.Thickness *= 1.15
	end
	Glossy.close(s, c[1], c[2], c[3], c[4], close)
end

-- The red button with a white cross.
function Glossy.close(s: Surface, x: number, y: number, w: number, h: number, close: () -> ())
	if not Glossy.piece(s, "ui-close", x, y, w, h, h / 95) then
		Glossy.slab(s, "close", x, y, w, h, Glossy.paint.red, 20, 7)
	end
	if Canvas.has("ui-x") then
		Canvas.fit(s, "ui-x", x + w / 2, y + h * 0.48, h * 0.73, h * 0.73)
	else
		Canvas.text(s, "X", x + w / 2, y + h * 0.47, h * 0.72, WHITE, INK)
	end
	Canvas.button(s, x - 8, y - 8, w + 16, h + 16, close)
end

-- A button with words, and a small picture in front of them if `icon` is given.
function Glossy.button(
	s: Surface,
	x: number,
	y: number,
	w: number,
	h: number,
	kind: string,
	label: string,
	onClick: (() -> ())?,
	icon: string?,
	words: number? -- how large they are; else by the height
)
	local big = string.match(kind, "^big%-(.+)")
	local paint = Glossy.paint[big or kind]
	local name = if big then kind else "button-" .. kind
	Glossy.slab(s, name, x, y, w, h, paint, math.min(24, h * 0.36), h * 0.1)
	local size =
		Canvas.rowSize({ label }, words or h * 0.52, w - 36 - (if icon then h * 0.72 + 14 else 0))
	if icon then
		-- as on the approved screens: the picture stands at the left, the words in the middle of what is left
		local side = h * 0.74
		-- on a very wide button the two stand together in the middle
		local space = math.min((w - side - Canvas.textW(label, size)) / 3.2, w)
		Canvas.fit(s, icon, x + space * 1.1 + side / 2, y + h * 0.47, side, side)
		Canvas.text(
			s,
			label,
			x + w - space * 1.1 - Canvas.textW(label, size) / 2,
			y + h * 0.47,
			size,
			WHITE,
			paint.edge
		)
	else
		Canvas.text(s, label, x + w / 2, y + h * 0.46, size, WHITE, paint.edge, w - 24)
	end
	if onClick then
		Canvas.button(s, x, y, w, h, onClick)
	end
end

-- One tab of the column at the left: picture over its name. Yellow when it is the open one.
function Glossy.tab(
	s: Surface,
	x: number,
	y: number,
	w: number,
	h: number,
	icon: string,
	label: string,
	open: boolean
)
	local kind = if open then "yellow" else "blue"
	Glossy.slab(s, "tab-" .. kind, x, y, w, h, Glossy.paint[kind], 20, 7)
	Canvas.fit(s, icon, x + w / 2, y + h * 0.42, w * 0.62, h * 0.66)
	Canvas.text(s, label, x + w / 2, y + h * 0.815, 32, WHITE, INK, w - 16)
end

-- The column of tabs at the left of a window. It stays while the page is redrawn, so it keeps where it was
-- scrolled to. More than four do not fit with room between them: then the column scrolls and the last one in
-- view is cut in half, to show that there is more. Call what it returns with the tabs whenever they change.
export type Tab = { icon: string, label: string, open: boolean, locked: boolean? }
function Glossy.tabs(
	s: Surface,
	x: number,
	y: number,
	pick: (number) -> (),
	size: { number }? -- w, h and the room between two, when the page has its own
): ({ Tab }) -> ()
	local W = if size then size[1] else 174
	local inside: Frame? = nil
	return function(tabs: { Tab })
		local four = #tabs == 4
		local h, gap = if four then 128 else 142, if four then 16 else 18
		if size then
			h, gap = size[2], size[3]
		end
		local tall = #tabs * (h + gap) - gap
		local H = if #tabs > 4 then 534 else 560 -- a cut tab ends above the window's round corner
		if not inside then
			local column = Glossy.column(s, x, y, W, H, tall, true)
			local _, f = Canvas.group(column, x, y, W, tall)
			inside = f
		end
		local host = inside :: Frame
		host:ClearAllChildren()
		local ts = Canvas.on(host)
		for i, t in tabs do
			local at = (i - 1) * (h + gap)
			Glossy.tab(ts, 0, at, W, h, t.icon, t.label, t.open)
			if t.locked then
				Canvas.fit(ts, "bw-ico-lock", W - 30, at + 34, 46, 46)
			end
			Canvas.button(ts, 0, at, W, h, function()
				pick(i)
			end)
		end
	end
end

-- The light behind a thing on a card, and behind a catch: rays and a glow of one colour. Returns the rays.
Glossy.light = table.freeze({
	yellow = "fffbd0",
	orange = "ffe98a",
	leaf = "eaff8a",
	green = "eaff8a",
	purple = "f0b8ff",
	violet = "c79bff",
	pink = "ffe3f0",
	rose = "ffc2d0",
	storm = "8f7cff",
	teal = "d2fff4",
	blue = "b5eaff",
	sky = "ffffff",
	deep = "7fd0ff",
	red = "ffc2a8",
}) :: { [string]: string }
function Glossy.rays(
	s: Surface,
	cx: number,
	cy: number,
	across: number,
	color: string,
	clear: number
): ImageLabel
	local name = if Canvas.has("ui-rays") then "ui-rays" else "fx-rays"
	local rays = Canvas.img(s, name, cx - across / 2, cy - across / 2, across, across)
	rays.ImageColor3 = Color3.fromHex(color)
	rays.ImageTransparency = clear
	return rays
end

-- A card with light rays from `glow` (a point in the card, 0 to 1). Returns a surface cut off at its edge.
function Glossy.card(
	s: Surface,
	name: string,
	x: number,
	y: number,
	w: number,
	h: number,
	kind: string,
	glowX: number,
	glowY: number
): Surface
	local inside = Glossy.slab(s, name, x, y, w, h, Glossy.paint[kind], 20, 6)
	if not Layers["v3-" .. name] then
		local cx, cy = x + w * glowX, y + h * glowY
		Glossy.rays(inside, cx, cy, math.max(w, h) * 1.5, Glossy.light[kind] or WHITE, 0.45)
		-- a few sparkles, always at the same places of the card
		for i, at in { { 0.1, 0.22, 26 }, { 0.9, 0.3, 30 }, { 0.16, 0.62, 18 }, { 0.84, 0.66, 20 } } do
			if Canvas.has("ui-sparkle") and w > 200 then
				local star =
					Canvas.fit(inside, "ui-sparkle", x + w * at[1], y + h * at[2], at[3], at[3])
				star.ImageTransparency = 0.1 * (i % 3)
			end
		end
	end
	return inside
end

-- The red ribbon over a card's top left corner.
function Glossy.ribbon(s: Surface, x: number, y: number, label: string)
	local w = Canvas.textW(label, 30) + 44
	local g = Canvas.group(s, x - 10, y - 12, w, 46, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(x - 10 + w / 2 - s.ox, y + 11 - s.oy),
		Rotation = -9,
	})
	if not Glossy.piece(g, "ui-ribbon", x - 18, y - 17, w + 26, 64) then
		Glossy.slab(g, "ribbon", x - 10, y - 12, w, 46, Glossy.paint.red, 8, 5)
	end
	Canvas.text(g, label, x - 10 + w / 2, y + 9, 30, WHITE, "7a0f1c")
end

-- A round bubble with a picture and a word under it: one thing that is inside a pack.
function Glossy.bubble(s: Surface, cx: number, cy: number, r: number, icon: string, label: string)
	if not Glossy.piece(s, "ui-bubble", cx - r, cy - r, r * 2, r * 2) then
		local f = frame(s, cx - r, cy - r, r * 2, r * 2, "bfeaff", r)
		f.BackgroundTransparency = 0.6
		local line = Instance.new("UIStroke")
		line.Color = Color3.fromHex("d8f4ff")
		line.Thickness = 3
		line.Parent = f
	end
	Canvas.fit(s, icon, cx, cy - 2, r * 1.5, r * 1.5)
	Canvas.text(s, label, cx, cy + r + 10, 27, WHITE, INK, r * 2.3)
end

-- Large words that run from a light colour to a darker one, a little tilted: a pack's name, a catch's rarity.
function Glossy.words(
	s: Surface,
	text: string,
	cx: number,
	cy: number,
	size: number,
	colors: { string }, -- top, low, outline
	tilt: number
)
	local label = Canvas.textRot(s, text, cx, cy, size, WHITE, colors[3], tilt)
	local run = Instance.new("UIGradient")
	run.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromHex(colors[1])),
		ColorSequenceKeypoint.new(0.3, Color3.fromHex(colors[1])),
		ColorSequenceKeypoint.new(0.75, Color3.fromHex(colors[2])),
		ColorSequenceKeypoint.new(1, Color3.fromHex(colors[2])),
	})
	run.Rotation = 90
	run.Parent = label
	local line = label:FindFirstChildOfClass("UIStroke")
	if line then
		line.Thickness *= 1.3
	end
end

-- A rounded pill of one colour with words on it: a rarity, a timer.
function Glossy.chip(
	s: Surface,
	x: number,
	cy: number,
	h: number,
	color: string,
	label: string,
	edge: string?,
	light: boolean? -- a light edge at its lower right, as on the fish in the Index
)
	local w = Canvas.textW(label, h * 0.72) + h
	if light then
		local rim = Glossy.piece(s, "ui-chip", x + 2, cy - h / 2 + 1, w + 2, h)
		if rim then
			rim.ImageTransparency = 0.6
		end
	end
	local pill = Glossy.piece(s, "ui-chip", x, cy - h / 2, w, h)
	if pill then
		pill.ImageColor3 = Color3.fromHex(color)
	else
		frame(s, x, cy - h / 2, w, h, color, h / 2)
	end
	Canvas.text(s, label, x + w / 2, cy, h * 0.72, WHITE, edge or INK)
end

-- A bar that fills up, with words on it.
function Glossy.bar(
	s: Surface,
	x: number,
	y: number,
	w: number,
	h: number,
	part: number,
	label: string,
	slide: boolean? -- the blue one that sets something, not the yellow one that fills up
)
	local name = if slide then "ui-slide" else "ui-bar"
	local long = w * math.clamp(part, 0, 1)
	if Glossy.piece(s, name, x, y, w, h, h / 56) then
		if long > 1 then
			Glossy.piece(s, name .. "-fill", x, y, math.max(long, h), h, h / 56)
		end
		Canvas.text(s, label, x + w / 2, y + h / 2, h * 0.68, WHITE, INK, w - 40)
		return
	end
	local back = frame(s, x, y, w, h, "1c3468", h / 2)
	local line = Instance.new("UIStroke")
	line.Color = Color3.fromHex(INK)
	line.Thickness = 4
	line.Parent = back
	if long > 1 then
		local fill = frame(s, x, y, math.max(long, h), h, WHITE, h / 2)
		fade(fill, Color3.fromHex("ffe066"), Color3.fromHex("ffab10"))
	end
	Canvas.text(s, label, x + w / 2, y + h / 2, h * 0.68, WHITE, INK, w - 40)
end

-- A flat tile: fewer parts than a slab, for pages that show dozens of them.
function Glossy.tile(
	s: Surface,
	name: string,
	x: number,
	y: number,
	w: number,
	h: number,
	paint: Paint
): GuiObject
	local found = art(s, name, x, y, w, h) or picture(s, name, x, y, w, h, paint)
	if found then
		return found
	end
	local f = frame(s, x, y, w, h, WHITE, 20)
	fade(f, Color3.fromHex(paint.top), Color3.fromHex(paint.low))
	local line = Instance.new("UIStroke")
	line.Color = Color3.fromHex(INK)
	line.Thickness = 4
	line.Parent = f
	return f
end

-- A countdown in the header, left of the X. Returns its words and its frame.
function Glossy.timer(
	s: Surface,
	kind: string,
	words: string,
	at: { number }?, -- x, y, w, h
	clock: boolean?
): (TextLabel, Frame)
	local b = at or { 900, 136, 360, 62 }
	local ts, f = Canvas.group(s, b[1] - 50, b[2] - 10, b[3] + 60, b[4] + 20)
	Glossy.slab(ts, "timer", b[1], b[2], b[3], b[4], Glossy.paint[kind], 30, 4)
	local mid = b[1] + b[3] / 2 + (if clock then 14 else 0)
	if clock then
		Canvas.fit(ts, "timer", b[1] - 6, b[2] + b[4] / 2, 78, 78)
	end
	return Canvas.text(ts, words, mid, b[2] + b[4] / 2, 37, WHITE, INK, b[3] - 30), f
end

-- The green tick or the red cross on the corner of something that is needed.
function Glossy.mark(s: Surface, cx: number, cy: number, done: boolean)
	if done then
		Canvas.fit(s, "check", cx, cy, 52, 52)
	else
		Glossy.slab(s, "mark-no", cx - 22, cy - 20, 44, 40, Glossy.paint.red, 14, 4)
		Canvas.fit(s, "ui-x", cx, cy - 1, 30, 30)
	end
end

-- The red burst with a discount.
function Glossy.burst(s: Surface, cx: number, cy: number, r: number, label: string)
	if not art(s, "burst", cx - r, cy - r, r * 2, r * 2) then
		for i = 0, 2 do
			local f = frame(s, cx - r * 0.74, cy - r * 0.74, r * 1.48, r * 1.48, "e0202c", 6)
			f.AnchorPoint = Vector2.new(0.5, 0.5)
			f.Position = UDim2.fromOffset(cx - s.ox, cy - s.oy)
			f.Rotation = i * 30
		end
	end
	Canvas.textRot(s, label, cx, cy, r * 0.56, WHITE, "7a0f1c", 6)
end

-- A column that scrolls, with the blue bar at its right. tall: how high its contents are.
-- The returned surface keeps using the page's px; what lies below the view scrolls up.
function Glossy.column(
	s: Surface,
	x: number,
	y: number,
	w: number,
	h: number,
	tall: number,
	bare: boolean? -- no bar beside it
): Surface
	if tall <= h then
		return (Canvas.group(s, x, y, w, h))
	end
	local list = Instance.new("ScrollingFrame")
	list.BackgroundTransparency = 1
	list.BorderSizePixel = 0
	-- wider than the cards by EDGE, or their outlines and ribbons would be cut off at the sides
	list.Position = UDim2.fromOffset(x - EDGE - s.ox, y - EDGE - s.oy)
	list.Size = UDim2.fromOffset(w + EDGE * 2, h + EDGE * 2)
	-- in shares of the frame around the list (not of the list itself), so it follows the page's UIScale
	list.CanvasSize = UDim2.fromScale(0, (tall + EDGE * 2) / s.root.Size.Y.Offset)
	list.ScrollingDirection = Enum.ScrollingDirection.Y
	list.ScrollBarThickness = 0
	list.ScrollBarImageTransparency = 1 -- at thickness 0 Roblox still draws a hairline
	list.ZIndex = s.z + 1
	list.Parent = s.root
	s.z += 1
	if bare then
		return Canvas.on(list, x - EDGE, y - EDGE)
	end
	local track: GuiObject = Glossy.piece(s, "ui-scroll", x + w + 16, y - 2, 37, h + 4)
		or frame(s, x + w + 18, y, 20, h, "1356c4", 10)
	local thumb: GuiObject = Glossy.piece(s, "ui-thumb", x + w + 23, y + 5, 23, h * h / tall - 10)
		or frame(s, x + w + 20, y + 5, 16, h * h / tall - 10, "5ecbff", 8)
	local left = thumb.Position.X.Offset + s.ox
	list:GetPropertyChangedSignal("CanvasPosition"):Connect(function()
		local room = list.AbsoluteCanvasSize.Y - list.AbsoluteWindowSize.Y
		local at = if room > 0 then math.clamp(list.CanvasPosition.Y / room, 0, 1) else 0
		thumb.Position = UDim2.fromOffset(left - s.ox, y + 5 - s.oy + at * (h - h * h / tall))
	end)
	track.Name = "Track"
	return Canvas.on(list, x - EDGE, y - EDGE)
end

return table.freeze(Glossy)
