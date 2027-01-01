--!strict
-- Pieces of the glossy look (design board section 15, Brain/Design/Screens v2.md): window, buttons, tabs,
-- cards, ribbons. Positions are px of the 1600 × 900 pictures in assets/art/ui/generated; Glossy.on turns
-- them into the 1672 × 941 canvas every page is drawn on.
--
-- Every piece is its own picture (Kiel: "make sure to generate them in layers"), with the words as real text
-- on top. Until the picture `v3-<name>` is uploaded and in Ui/Layers, the piece is drawn with plain frames in
-- the same place, size and colour, so a page works before its art is there.

local GuiService = game:GetService("GuiService")

local Canvas = require(script.Parent.Canvas)
local Layers = require(script.Parent.Layers)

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
	teal = { top = "4fe0cf", low = "12a39b", edge = "0b5551" },
	steel = { top = "7f9cc6", low = "4f6b98", edge = "2c4068" },
	white = { top = "ffffff", low = "d8e6f5", edge = "8ea6c4" },
	night = { top = "1d4f96", low = "12346e", edge = "0d2450" }, -- not found yet
	dark = { top = "b02236", low = "8c1226", edge = "5a0a18" }, -- the timer on a red header
	grey = { top = "b4bfcc", low = "7f8d9e", edge = "3f4a58" },
}) :: { [string]: Paint }

-- Each rarity's tile (a paint) and chip (a colour).
Glossy.rarity = table.freeze({
	Common = { paint = "teal", chip = "0f7f86" },
	Uncommon = { paint = "leaf", chip = "17782a" },
	Rare = { paint = "blue", chip = "1356c4" },
	Epic = { paint = "purple", chip = "5b21b0" },
	Legendary = { paint = "yellow", chip = "c46a05" },
	Mythic = { paint = "pink", chip = "b3246f" },
	Other = { paint = "red", chip = "8c1226" }, -- Divine, Secret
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
	if art(s, name, x, y, w, h) then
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

-- The window: sky blue body under a coloured header, the page's icon breaking out of it, title, red X.
function Glossy.window(s: Surface, paint: Paint, icon: string, title: string, close: () -> ())
	Glossy.slab(s, "window", 188, 116, 1232, 704, Glossy.paint.sky, 44, 14)
	if not art(s, "header-" .. string.lower(title), 188, 116, 1232, 100) then
		local top = frame(s, 188, 116, 1232, 100, WHITE, 44)
		fade(top, Color3.fromHex(paint.top), Color3.fromHex(paint.low))
		-- square lower corners, so the header meets the body in a straight line
		local half = Color3.fromHex(paint.top):Lerp(Color3.fromHex(paint.low), 0.54)
		fade(frame(s, 188, 170, 1232, 46, WHITE, 0), half, Color3.fromHex(paint.low))
		frame(s, 188, 212, 1232, 4, INK, 0)
	end
	if Canvas.has(icon) then
		Canvas.fit(s, icon, 326, 130, 176, 176)
	end
	Canvas.text(s, title, if Canvas.has(icon) then 462 else 240, 168, 82, WHITE, INK, 560, "left")
	Glossy.slab(s, "close", 1280, 130, 92, 78, Glossy.paint.red, 20, 7)
	Canvas.textRot(s, "X", 1326, 167, 58, WHITE, INK, 0)
	Canvas.button(s, 1272, 122, 108, 94, close)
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
	icon: string?
)
	local paint = Glossy.paint[kind]
	Glossy.slab(s, "button-" .. kind, x, y, w, h, paint, math.min(24, h * 0.36), h * 0.1)
	local size = Canvas.rowSize({ label }, h * 0.56, w - 32 - (if icon then h * 0.62 + 8 else 0))
	if icon then
		Canvas.pill(
			s,
			icon,
			h * 0.62,
			h * 0.62,
			label,
			size,
			paint.edge,
			x + w / 2,
			y + h * 0.46,
			8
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
	Canvas.fit(s, icon, x + w / 2, y + h * 0.4, w * 0.6, h * 0.62)
	Canvas.text(s, label, x + w / 2, y + h * 0.8, 30, WHITE, INK, w - 16)
end

-- The column of tabs at the left of a window. It stays while the page is redrawn, so it keeps where it was
-- scrolled to. More than four do not fit with room between them: then the column scrolls and the last one in
-- view is cut in half, to show that there is more. Call what it returns with the tabs whenever they change.
export type Tab = { icon: string, label: string, open: boolean, locked: boolean? }
function Glossy.tabs(s: Surface, x: number, y: number, pick: (number) -> ()): ({ Tab }) -> ()
	local W, H = 174, 560
	local inside: Frame? = nil
	return function(tabs: { Tab })
		local four = #tabs == 4
		local h, gap = if four then 128 else 142, if four then 16 else 18
		local tall = #tabs * (h + gap) - gap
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
		local across = h * 1.7
		local cx, cy = x + w * glowX, y + h * glowY
		local rays = Canvas.img(inside, "fx-rays", cx - across / 2, cy - across / 2, across, across)
		rays.ImageTransparency = 0.72
		local glow = Canvas.img(inside, "fx-glow", cx - h * 0.6, cy - h * 0.5, h * 1.2, h)
		glow.ImageTransparency = 0.45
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
	Glossy.slab(g, "ribbon", x - 10, y - 12, w, 46, Glossy.paint.red, 8, 5)
	Canvas.text(g, label, x - 10 + w / 2, y + 9, 30, WHITE, "7a0f1c")
end

-- A round bubble with a picture and a word under it: one thing that is inside a pack.
function Glossy.bubble(s: Surface, cx: number, cy: number, r: number, icon: string, label: string)
	if not art(s, "bubble", cx - r, cy - r, r * 2, r * 2) then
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

-- A rounded pill of one colour with words on it: a rarity, a timer.
function Glossy.chip(
	s: Surface,
	x: number,
	cy: number,
	h: number,
	color: string,
	label: string,
	edge: string?
)
	local w = Canvas.textW(label, h * 0.72) + h
	frame(s, x, cy - h / 2, w, h, color, h / 2)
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
	label: string
)
	local back = frame(s, x, y, w, h, "1c3468", h / 2)
	local line = Instance.new("UIStroke")
	line.Color = Color3.fromHex(INK)
	line.Thickness = 4
	line.Parent = back
	local long = w * math.clamp(part, 0, 1)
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
	local picture = art(s, name, x, y, w, h)
	if picture then
		return picture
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
function Glossy.timer(s: Surface, kind: string, words: string): (TextLabel, Frame)
	local ts, f = Canvas.group(s, 900, 130, 360, 78)
	Glossy.slab(ts, "timer", 900, 136, 360, 62, Glossy.paint[kind], 30, 4)
	return Canvas.text(ts, words, 1080, 165, 36, WHITE, INK, 330), f
end

-- The green tick or the red cross on the corner of something that is needed.
function Glossy.mark(s: Surface, cx: number, cy: number, done: boolean)
	if done then
		Canvas.fit(s, "check", cx, cy, 52, 52)
	else
		Glossy.slab(s, "mark-no", cx - 22, cy - 20, 44, 40, Glossy.paint.red, 14, 4)
		Canvas.text(s, "X", cx, cy - 1, 30, WHITE, INK)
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
	local track = frame(s, x + w + 18, y, 20, h, "1356c4", 10)
	local thumb = frame(s, x + w + 20, y + 2, 16, h * h / tall - 4, "5ecbff", 8)
	list:GetPropertyChangedSignal("CanvasPosition"):Connect(function()
		local room = list.AbsoluteCanvasSize.Y - list.AbsoluteWindowSize.Y
		local at = if room > 0 then math.clamp(list.CanvasPosition.Y / room, 0, 1) else 0
		thumb.Position = UDim2.fromOffset(x + w + 20 - s.ox, y + 2 - s.oy + at * (h - h * h / tall))
	end)
	track.Name = "Track"
	return Canvas.on(list, x - EDGE, y - EDGE)
end

return table.freeze(Glossy)
