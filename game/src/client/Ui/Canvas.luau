--!strict
-- Canvas: draws a screen from the uploaded ui-match layers at the exact numbers of its mock script
-- (tools/ui-match/mock-<screen>.ps1), in board px on the Router's 1672×941 canvas. Every function here
-- mirrors one in tools/ui-match/mock-lib.ps1 with the same arguments, so a mock ports line by line:
--   DrawOpaque → Canvas.opaque   Draw → Canvas.img      Fit → Canvas.fit     FitOpaque → Canvas.fitOpaque
--   DrawCapped → Canvas.capped   Text → Canvas.text     TextW → Canvas.textW PillUnit → Canvas.pill
--   IconH → Canvas.iconH         RowSize → Canvas.rowSize                     Glint → Canvas.glint
--   DrawW → Canvas.drawW         Tinted → Canvas.tinted   FitTinted → Canvas.fitTinted
--   TextRot → Canvas.textRot     Wrap → Canvas.wrap
--   Shine → Canvas.shine (fx-glow stretched onto the ellipse + fx-rays turning slowly; holds still
--   under GuiService.ReducedMotionEnabled). Glint twinkles the same way.
-- The mocks' blue background gradient is NOT drawn: in game the world shows behind the dim.
-- Each draw returns its Instance, so a screen can change text, swap images or hide things later.
-- Draw order is creation order (each surface counts its own ZIndex up).

local GuiService = game:GetService("GuiService")
local TextService = game:GetService("TextService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")

local Audio = require(script.Parent.Parent.Audio)
local Layers = require(script.Parent.Layers)

local Canvas = {}

-- FredokaOne: Roblox TextSize = 1.21 × the mock's em size (cap height 0.605 em vs 0.732 em in GDI;
-- widths agree within 1%). A centred label then puts the cap centre within 0.3% of the mock's cy.
local TEXT_K = 1.21
-- The mock's outline pen is 0.175 em, centred on the glyph edge, so 0.0875 em shows outside it.
local STROKE_K = 0.0875
-- GDI's ink bounds start ~0.04 em right of a left-aligned label's origin.
local BEARING_K = 0.04
local FONT = Enum.Font.FredokaOne

export type Surface = { root: GuiObject, ox: number, oy: number, z: number }
type Color = Color3 | string

local function col(c: Color): Color3
	return if typeof(c) == "string" then Color3.fromHex(c :: string) else c :: Color3
end

local function nextZ(s: Surface): number
	s.z += 1
	return s.z
end

local function layer(name: string)
	local l = Layers[name]
	if not l then
		warn(`[Canvas] no uploaded layer named {name}`)
	end
	return l
end

-- Width / height of a layer's whole image (the mocks' $im.Width / $im.Height).
-- Whether there is an uploaded picture of this name.
function Canvas.has(name: string): boolean
	return Layers[name] ~= nil
end

function Canvas.aspect(name: string): number
	local l = layer(name)
	return if l then l.w / l.h else 1
end

-- A drawing surface on a GuiObject whose top-left sits at board px (ox, oy).
function Canvas.on(root: GuiObject, ox: number?, oy: number?): Surface
	return { root = root, ox = ox or 0, oy = oy or 0, z = 0 }
end

-- A child Frame covering (x, y, w, h); returns a surface on it that keeps using absolute board px.
-- props can set Rotation, ClipsDescendants, Visible, etc.
function Canvas.group(
	s: Surface,
	x: number,
	y: number,
	w: number,
	h: number,
	props: { [string]: any }?
): (Surface, Frame)
	local f = Instance.new("Frame")
	f.BackgroundTransparency = 1
	f.BorderSizePixel = 0
	f.Position = UDim2.fromOffset(x - s.ox, y - s.oy)
	f.Size = UDim2.fromOffset(w, h)
	f.ZIndex = nextZ(s)
	for k, v in props or {} do
		(f :: any)[k] = v
	end
	f.Parent = s.root
	return Canvas.on(f, x, y), f
end

local function image(
	s: Surface,
	name: string,
	x: number,
	y: number,
	w: number,
	h: number,
	rect: boolean
): ImageLabel
	local l = layer(name)
	local img = Instance.new("ImageLabel")
	img.Name = name
	img.BackgroundTransparency = 1
	img.BorderSizePixel = 0
	img.Position = UDim2.fromOffset(x - s.ox, y - s.oy)
	img.Size = UDim2.fromOffset(w, h)
	img.ZIndex = nextZ(s)
	if l then
		img.Image = l.id
		if rect then
			img.ImageRectOffset = Vector2.new(l.o[1], l.o[2])
			img.ImageRectSize = Vector2.new(l.o[3], l.o[4])
		end
	end
	img.Parent = s.root
	return img
end

-- Draw: the whole image, transparent margin included, stretched onto the rect.
function Canvas.img(
	s: Surface,
	name: string,
	x: number,
	y: number,
	w: number,
	h: number
): ImageLabel
	return image(s, name, x, y, w, h, false)
end

-- DrawOpaque: the image's opaque bounds (alpha > 128) land exactly on the rect.
function Canvas.opaque(
	s: Surface,
	name: string,
	x: number,
	y: number,
	w: number,
	h: number
): ImageLabel
	return image(s, name, x, y, w, h, true)
end

-- Fit: whole image scaled to fit (bw, bh), centred on (cx, cy).
function Canvas.fit(
	s: Surface,
	name: string,
	cx: number,
	cy: number,
	bw: number,
	bh: number
): ImageLabel
	local l = layer(name)
	local iw, ih = if l then l.w else bw, if l then l.h else bh
	local k = math.min(bw / iw, bh / ih)
	return image(s, name, cx - iw * k / 2, cy - ih * k / 2, iw * k, ih * k, false)
end

-- FitOpaque: opaque bounds scaled to fit (bw, bh), centred on (cx, cy).
function Canvas.fitOpaque(
	s: Surface,
	name: string,
	cx: number,
	cy: number,
	bw: number,
	bh: number
): ImageLabel
	local l = layer(name)
	local ow, oh = if l then l.o[3] else bw, if l then l.o[4] else bh
	local k = math.min(bw / ow, bh / oh)
	return image(s, name, cx - ow * k / 2, cy - oh * k / 2, ow * k, oh * k, true)
end

-- IconH: opaque bounds at height h (narrowed to maxW if wider), centred on (cx, cy).
function Canvas.iconH(
	s: Surface,
	name: string,
	cx: number,
	cy: number,
	h: number,
	maxW: number
): ImageLabel
	local l = layer(name)
	local ow, oh = if l then l.o[3] else h, if l then l.o[4] else h
	local w = h * ow / oh
	if w > maxW then
		h = h * maxW / w
		w = maxW
	end
	return Canvas.fitOpaque(s, name, cx, cy, w, h)
end

-- Draws source rect o = { x, y, w, h } of a layer in three pieces along one axis: the first a and last b
-- source px keep the scale k, the middle stretches. (ScaleType.Slice is not used: with ImageRect and a
-- SliceScale it crops, and leaves a seam before the end cap.) The returned ImageLabel holds the pieces:
-- resize, move or hide it freely; ImageColor3 and ImageTransparency are passed on to them.
local function threePiece(
	s: Surface,
	name: string,
	x: number,
	y: number,
	w: number,
	h: number,
	whole: boolean,
	vertical: boolean,
	a: number?,
	b: number?
): ImageLabel
	local holder = image(s, name, x, y, w, h, false)
	holder.Image = ""
	local l = layer(name)
	if not l then
		return holder
	end
	local o = if whole then { 0, 0, l.w, l.h } else l.o
	local len, across = if vertical then o[4] else o[3], if vertical then o[3] else o[4]
	local k = (if vertical then w else h) / across
	local ca, cb = a or across, b or across
	if ca + cb >= len then -- short art: the caps meet, only the middle 2 px stretch
		ca = len // 2 - 1
		cb = ca
	end
	local function piece(): ImageLabel
		local p = Instance.new("ImageLabel")
		p.BackgroundTransparency = 1
		p.BorderSizePixel = 0
		p.Image = l.id
		p.Parent = holder
		for _, prop in { "ImageColor3", "ImageTransparency" } do
			holder:GetPropertyChangedSignal(prop):Connect(function()
				(p :: any)[prop] = (holder :: any)[prop]
			end)
		end
		return p
	end
	local middle, first, last = piece(), piece(), piece()
	local function put(p: ImageLabel, from: number, size: number, pos: UDim, dim: UDim)
		if vertical then
			p.ImageRectOffset = Vector2.new(o[1], o[2] + from)
			p.ImageRectSize = Vector2.new(across, size)
			p.Position = UDim2.new(UDim.new(0, 0), pos)
			p.Size = UDim2.new(UDim.new(1, 0), dim)
		else
			p.ImageRectOffset = Vector2.new(o[1] + from, o[2])
			p.ImageRectSize = Vector2.new(size, across)
			p.Position = UDim2.new(pos, UDim.new(0, 0))
			p.Size = UDim2.new(dim, UDim.new(1, 0))
		end
	end
	local function layout()
		local size = if vertical then holder.Size.Y.Offset else holder.Size.X.Offset
		-- A short bar (a nearly empty progress fill) would squash the middle into a stripe: leave the
		-- middle out and let the two ends meet.
		local short = size / k - ca - cb < (len - ca - cb) / 4
		local a1, b1 = ca, cb
		if short then
			a1 = size / k * ca / (ca + cb)
			b1 = size / k - a1
		end
		middle.Visible = not short
		-- the middle reaches 2 px under both ends, so rounding never leaves a hairline gap
		put(middle, ca, len - ca - cb, UDim.new(0, ca * k - 2), UDim.new(1, 4 - (ca + cb) * k))
		local lap = if short then 2 / k else 0
		put(first, 0, a1 + lap, UDim.new(0, 0), UDim.new(0, (a1 + lap) * k))
		put(last, len - b1, b1, UDim.new(1, -b1 * k), UDim.new(0, b1 * k))
	end
	layout()
	holder:GetPropertyChangedSignal("Size"):Connect(layout)
	return holder
end

-- DrawCapped: a bar whose square end caps (as wide as the art is tall) keep their shape while the
-- middle stretches to width w. Opaque bounds only, like the mock. leftCap / rightCap (uploaded px) override
-- the cap widths, for art whose ends are wider than tall (a sign with rope knots: mock Cap3 / SliceH).
function Canvas.capped(
	s: Surface,
	name: string,
	x: number,
	y: number,
	w: number,
	h: number,
	leftCap: number?,
	rightCap: number?
): ImageLabel
	return threePiece(s, name, x, y, w, h, false, false, leftCap, rightCap)
end

-- A card whose top and bottom source rows keep their scale while the middle stretches to height h
-- (mock-surf's Card). Whole image.
function Canvas.stacked(
	s: Surface,
	name: string,
	x: number,
	y: number,
	w: number,
	h: number,
	top: number,
	bottom: number
): ImageLabel
	return threePiece(s, name, x, y, w, h, true, true, top, bottom)
end

-- DrawW: the whole image at width w, height from its aspect.
function Canvas.drawW(s: Surface, name: string, x: number, y: number, w: number): ImageLabel
	return Canvas.img(s, name, x, y, w, w / Canvas.aspect(name))
end

-- Tinted: the whole image multiplied by colour c at opacity alpha. On white/light art (bw-swatch) this
-- matches the mock's flat tint; darker pixels stay darker than the mock's.
function Canvas.tinted(
	s: Surface,
	name: string,
	x: number,
	y: number,
	w: number,
	h: number,
	c: Color,
	alpha: number
): ImageLabel
	local img = Canvas.img(s, name, x, y, w, h)
	img.ImageColor3 = col(c)
	img.ImageTransparency = 1 - alpha
	return img
end

-- FitTinted: opaque bounds fitted like fitOpaque, as a silhouette. Roblox can't flatten an image to one
-- colour, so it is drawn black at the opacity that gives the same shade over the tile as the mock's
-- colour c at alpha (black at a' ≈ the luminance drop of c at alpha).
-- ponytail: the sticker's white rim stays in the silhouette (mock strips it); bake silhouettes if it shows.
function Canvas.fitTinted(
	s: Surface,
	name: string,
	cx: number,
	cy: number,
	bw: number,
	bh: number,
	c: Color,
	alpha: number,
	under: Color?
): ImageLabel
	local img = Canvas.fitOpaque(s, name, cx, cy, bw, bh)
	local k, u = col(c), col(under or "d7b482")
	local lum = function(v: Color3): number
		return 0.299 * v.R + 0.587 * v.G + 0.114 * v.B
	end
	local target = (1 - alpha) * lum(u) + alpha * lum(k)
	img.ImageColor3 = Color3.new(0, 0, 0)
	img.ImageTransparency = math.clamp(target / lum(u), 0, 1)
	return img
end

-- TextW: drawn width of t at the mock's size.
function Canvas.textW(t: string, size: number): number
	return TextService:GetTextSize(t, size * TEXT_K, FONT, Vector2.new(1e5, 1e5)).X
end

-- Whether the page is drawn on a phone (same test as Controllers/Hud): there it is about 0.38 of the board,
-- so text needs 26 board px or more to be read.
function Canvas.isPhone(): boolean
	local camera = workspace.CurrentCamera
	local view = if camera then camera.ViewportSize else Vector2.new(1920, 1080)
	return (UserInputService.TouchEnabled and view.X / view.Y >= 1.6) or view.Y < 480
end

-- RowSize: one font size for a row of labels, the size at which the widest fits maxW.
function Canvas.rowSize(texts: { string }, size: number, maxW: number): number
	for _, t in texts do
		local w = Canvas.textW(t, size)
		if w > maxW then
			size = size * maxW / w
		end
	end
	return math.floor(size)
end

local function fitSize(t: string, size: number, maxW: number): number
	while maxW > 0 and size > 4 and Canvas.textW(t, size) > maxW do
		size *= 0.95
	end
	return size
end

-- Text: FredokaOne centred on (cx, cy) (align "left": starts at cx), shrunk ×0.95 until it fits maxW
-- (0 = no limit), with an optional outline. Change it later with Canvas.setText.
function Canvas.text(
	s: Surface,
	t: string,
	cx: number,
	cy: number,
	size: number,
	fill: Color,
	stroke: Color?,
	maxW: number?,
	align: string?
): TextLabel
	local mw = maxW or 0
	local left = align == "left"
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.BorderSizePixel = 0
	label.Font = FONT
	label.TextColor3 = col(fill)
	label.AnchorPoint = Vector2.new(if left then 0 else 0.5, 0.5)
	label.TextXAlignment = if left then Enum.TextXAlignment.Left else Enum.TextXAlignment.Center
	label.TextYAlignment = Enum.TextYAlignment.Center
	label.ZIndex = nextZ(s)
	label:SetAttribute("size", size)
	label:SetAttribute("maxW", mw)
	label:SetAttribute("cx", cx - s.ox)
	label:SetAttribute("left", left)
	if stroke then
		local st = Instance.new("UIStroke")
		st.Color = col(stroke)
		st.LineJoinMode = Enum.LineJoinMode.Round
		st.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
		st.Parent = label
	end
	label.Position = UDim2.fromOffset(cx - s.ox, cy - s.oy)
	label.Parent = s.root
	Canvas.setText(label, t)
	return label
end

-- Sets a Canvas.text label's text, refitting it to its maxW the way Canvas.text does.
function Canvas.setText(label: TextLabel, t: string)
	local size =
		fitSize(t, label:GetAttribute("size") :: number, label:GetAttribute("maxW") :: number)
	local left = label:GetAttribute("left") :: boolean
	local cx = label:GetAttribute("cx") :: number
	label.Text = t
	label.TextSize = size * TEXT_K
	label.Size = UDim2.fromOffset(Canvas.textW(t, size) + 4, size * TEXT_K * 1.3)
	label.Position = UDim2.new(
		0,
		if left then cx - size * BEARING_K else cx,
		label.Position.Y.Scale,
		label.Position.Y.Offset
	)
	local st = label:FindFirstChildOfClass("UIStroke")
	if st then
		st.Thickness = size * STROKE_K
	end
end

-- TextRot: Canvas.text rotated by deg (clockwise, like GDI) around its centre (cx, cy).
function Canvas.textRot(
	s: Surface,
	t: string,
	cx: number,
	cy: number,
	size: number,
	fill: Color,
	stroke: Color?,
	deg: number
): TextLabel
	local label = Canvas.text(s, t, cx, cy, size, fill, stroke)
	label.Rotation = deg
	return label
end

-- Wrap: word-wraps t to maxW at size; returns the lines.
function Canvas.wrap(t: string, size: number, maxW: number): { string }
	local lines, cur = {}, ""
	for _, w in string.split(t, " ") do
		local try = if cur ~= "" then cur .. " " .. w else w
		if cur ~= "" and Canvas.textW(try, size) > maxW then
			table.insert(lines, cur)
			cur = w
		else
			cur = try
		end
	end
	if cur ~= "" then
		table.insert(lines, cur)
	end
	return lines
end

-- PillUnit: icon + white outlined text centred as one block on (cx, cy). Returns the text label and the icon.
function Canvas.pill(
	s: Surface,
	name: string,
	iw: number,
	ih: number,
	t: string,
	size: number,
	stroke: Color,
	cx: number,
	cy: number,
	gap: number?
): (TextLabel, ImageLabel)
	local g = gap or 12
	local tw = Canvas.textW(t, size)
	local x0 = cx - (iw + g + tw) / 2
	local icon = Canvas.fit(s, name, x0 + iw / 2, cy, iw, ih)
	local label = Canvas.text(s, t, x0 + iw + g, cy, size, Color3.new(1, 1, 1), stroke, 0, "left")
	return label, icon
end

-- The hanging title sign every page wears: the same sign, text size, icon box and wave, so titles match
-- from page to page (Brain/Design/Design rules.md). cx = the panel's centre. A long title shrinks to stay
-- on the plank between its rivets. nudge moves the words along the plank (a sign on the left of the screen
-- has Roblox's own buttons over its near end).
local TITLE_SIZE, TITLE_ICON, TITLE_GAP, TITLE_MAX_W = 62, 84, 12, 440
function Canvas.titleSign(s: Surface, icon: string, t: string, cx: number, nudge: number?)
	Canvas.img(s, "title-sign", cx - 254.5, 3, 509, 170)
	local mid = cx + (nudge or 0)
	local a = Canvas.aspect(icon)
	local iw, ih = TITLE_ICON * math.min(1, a), TITLE_ICON * math.min(1, 1 / a)
	local size = Canvas.rowSize({ t }, TITLE_SIZE, TITLE_MAX_W - iw - TITLE_GAP)
	Canvas.pill(s, icon, iw, ih, t, size, "3e2818", mid, 96, TITLE_GAP)
	-- the wave sits under the text's centre
	Canvas.img(s, "title-wave", mid + (iw + TITLE_GAP) / 2 - 80, 126, 160, 24)
end

-- Plays a tween forever; holds still under reduced motion; ends with the instance.
function Canvas.loop(inst: Instance, info: TweenInfo, goal: { [string]: any })
	if (GuiService :: any).ReducedMotionEnabled then
		return
	end
	local t = TweenService:Create(inst, info, goal)
	inst.Destroying:Once(function()
		t:Cancel()
	end)
	t:Play()
end

-- Shine: the boards' golden pop-up light. fx-glow (the soft ellipse) fills the ellipse (cx, cy, rx, ry);
-- fx-rays (18 wedges, a centred circle) is a 2·rx square on (cx, cy) that turns once in 40 s.
-- Its light spills past the ellipse vertically (accepted).
function Canvas.shine(
	s: Surface,
	cx: number,
	cy: number,
	rx: number,
	ry: number
): (ImageLabel, ImageLabel)
	local glow = Canvas.img(s, "fx-glow", cx - rx, cy - ry, 2 * rx, 2 * ry)
	local rays = Canvas.img(s, "fx-rays", cx - rx, cy - rx, 2 * rx, 2 * rx)
	rays.AnchorPoint = Vector2.new(0.5, 0.5)
	rays.Position = UDim2.fromOffset(cx - s.ox, cy - s.oy)
	Canvas.loop(
		rays,
		TweenInfo.new(40, Enum.EasingStyle.Linear, Enum.EasingDirection.In, -1),
		{ Rotation = 360 }
	)
	return glow, rays
end

-- Glint: the boards' painted sparkle with its warm halo (one baked layer), w = the sparkle's width.
-- It twinkles: size 0.75-1.1 about its centre and a little transparency, Sine InOut, reversing for ever;
-- each sparkle gets its own 1-2 s beat and start delay so they are out of step.
function Canvas.glint(s: Surface, cx: number, cy: number, w: number): ImageLabel
	local img = Canvas.fit(s, "fx-glint", cx, cy, w * 1.7, w * 1.7)
	if (GuiService :: any).ReducedMotionEnabled then
		return img
	end
	local full = img.Size
	img.AnchorPoint = Vector2.new(0.5, 0.5)
	img.Position = UDim2.fromOffset(cx - s.ox, cy - s.oy)
	img.Size = UDim2.fromOffset(full.X.Offset * 0.75, full.Y.Offset * 0.75)
	img.ImageTransparency = 0.35
	task.delay(math.random() * 1.5, function()
		if img.Parent then
			Canvas.loop(
				img,
				TweenInfo.new(
					1 + math.random(),
					Enum.EasingStyle.Sine,
					Enum.EasingDirection.InOut,
					-1,
					true
				),
				{
					Size = UDim2.fromOffset(full.X.Offset * 1.1, full.Y.Offset * 1.1),
					ImageTransparency = 0,
				}
			)
		end
	end)
	return img
end

-- An invisible click area over (x, y, w, h), drawn on top of what is already there. The art under it
-- dips slightly while pressed.
function Canvas.button(
	s: Surface,
	x: number,
	y: number,
	w: number,
	h: number,
	onClick: () -> ()
): TextButton
	local b = Instance.new("TextButton")
	b.Text = ""
	b.BackgroundTransparency = 1
	b.AutoButtonColor = false
	b.Position = UDim2.fromOffset(x - s.ox, y - s.oy)
	b.Size = UDim2.fromOffset(w, h)
	b.ZIndex = nextZ(s) + 100
	b.Activated:Connect(function()
		Audio.play("click")
		onClick()
	end)
	b.Parent = s.root
	return b
end

return Canvas
