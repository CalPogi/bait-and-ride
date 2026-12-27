--!strict
-- Drawing shared by the Draws page and its reveal (Brain/Design/Draws.md): rarity colours, star rows,
-- name plates, the soft white effects that take a colour, the painted scenes and their rope frame.
-- The scenes, the frame and the effects sheet (assets/art/ui/draws) are drawn once they are in
-- Ui/Layers; until then plain shapes stand in, so the page works either way.

local Canvas = require(script.Parent.Canvas)
local Kit = require(script.Parent.Kit)
local Layers = require(script.Parent.Layers)

type Surface = Canvas.Surface

local DrawArt = {}

DrawArt.INK = "3e2415"
DrawArt.NIGHT = Color3.fromHex("0a092a")

DrawArt.HUE = {
	Common = Color3.fromHex("cfe3f5"),
	Uncommon = Color3.fromHex("8ff07a"),
	Rare = Color3.fromHex("5bbcff"),
	Epic = Color3.fromHex("c266ff"),
	Legendary = Color3.fromHex("ffc93a"),
	Mythic = Color3.fromHex("ff6fae"),
} :: { [string]: Color3 }

DrawArt.DEEP = {
	Common = Color3.fromHex("5d7389"),
	Uncommon = Color3.fromHex("2f8a45"),
	Rare = Color3.fromHex("1f6fc0"),
	Epic = Color3.fromHex("6a35c4"),
	Legendary = Color3.fromHex("d07c08"),
	Mythic = Color3.fromHex("cf2f7a"),
} :: { [string]: Color3 }

DrawArt.RARITIES = { "Common", "Uncommon", "Rare", "Epic", "Legendary", "Mythic" }

-- 1 (Common) to 6 (Mythic); also the number of stars.
function DrawArt.rank(rarity: string): number
	return table.find(DrawArt.RARITIES, rarity) or 1
end

-- fx-draws is a 1024 px sheet of four white pictures, 512 px each.
local FX_CELL: { [string]: Vector2 } = {
	glow = Vector2.new(0, 0),
	ring = Vector2.new(512, 0),
	star = Vector2.new(0, 512),
	rays = Vector2.new(512, 512),
}
local FX_STAND_IN: { [string]: string } = { star = "cl-spark", rays = "bw-sunburst" }

-- A white effect ("glow", "ring", "star" or "rays") placed by its centre; colour it with put().
function DrawArt.fx(parent: Instance, kind: string, z: number): ImageLabel
	local img = Kit.make("ImageLabel", {
		Name = kind,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		AnchorPoint = Vector2.new(0.5, 0.5),
		ZIndex = z,
	})
	local sheet = Layers["fx-draws"]
	local other = Layers[FX_STAND_IN[kind] or ""]
	if sheet then
		img.Image = sheet.id
		img.ImageRectOffset = FX_CELL[kind]
		img.ImageRectSize = Vector2.new(512, 512)
	elseif other then
		img.Image = other.id
	else
		img:SetAttribute("disc", true)
		Kit.round().Parent = img
	end
	img.Parent = parent
	return img
end

-- Moves an effect: centre, size, colour, opacity (0 hides it) and turn in degrees.
function DrawArt.put(
	img: ImageLabel,
	x: number,
	y: number,
	w: number,
	h: number,
	color: Color3,
	alpha: number,
	turn: number?
)
	img.Visible = alpha > 0.01 and w > 0.5
	if not img.Visible then
		return
	end
	img.Position = UDim2.fromOffset(x, y)
	img.Size = UDim2.fromOffset(w, h)
	img.Rotation = turn or 0
	if img:GetAttribute("disc") then
		img.BackgroundColor3 = color
		img.BackgroundTransparency = 1 - 0.25 * math.min(alpha, 1)
	else
		img.ImageColor3 = color
		img.ImageTransparency = 1 - math.min(alpha, 1)
	end
end

-- A painted scene covering (x, y, w, h) without stretching, its bottom edge on the area's bottom edge.
-- The caller clips it. dim multiplies its colours.
function DrawArt.scene(
	s: Surface,
	name: string,
	x: number,
	y: number,
	w: number,
	h: number,
	dim: Color3?
): GuiObject
	if not Layers[name] then
		local _, f = Canvas.group(s, x, y, w, h, { BackgroundTransparency = 0 })
		f.BackgroundColor3 = dim or Color3.new(1, 1, 1)
		Kit.gradient(Color3.fromHex("1b2c74"), Color3.fromHex("3f7fc4")).Parent = f
		return f
	end
	local a = Canvas.aspect(name)
	local iw = math.max(w, h * a)
	local img = Canvas.img(s, name, x + (w - iw) / 2, y + h - iw / a, iw, iw / a)
	img.ImageColor3 = dim or Color3.new(1, 1, 1)
	return img
end

-- The hollow rope frame. Corners and the knot halfway along each side keep their shape; only the wood
-- between them stretches. Numbers are px of the 1024×662 picture.
local FRAME_K = 0.767
local CORNER, SIDE = 115, 70
local function sideCuts(len: number, knot: number, knotLen: number, size: number): { { number } }
	local wood = (size - (2 * CORNER + knotLen) * FRAME_K) / 2
	local c, k = CORNER * FRAME_K, knotLen * FRAME_K
	-- from, length in the picture; from, length on the page
	return {
		{ CORNER, knot - CORNER, c, wood },
		{ knot, knotLen, c + wood, k },
		{ knot + knotLen, len - CORNER - knot - knotLen, c + wood + k, wood },
	}
end

function DrawArt.ropeFrame(s: Surface, x: number, y: number, w: number, h: number)
	local l = Layers["rope-frame"]
	local _, f = Canvas.group(s, x, y, w, h)
	if not l then
		Kit.make("Frame", {
			BackgroundTransparency = 1,
			Position = UDim2.fromOffset(20, 20),
			Size = UDim2.new(1, -40, 1, -40),
			Parent = f,
		}, { Kit.corner(20), Kit.stroke(16, Color3.fromHex("c98a4f")) })
		return
	end
	local function piece(sx: number, sy: number, sw: number, sh: number, px, py, pw, ph)
		Kit.make("ImageLabel", {
			BackgroundTransparency = 1,
			Image = l.id,
			ImageRectOffset = Vector2.new(sx, sy),
			ImageRectSize = Vector2.new(sw, sh),
			Position = UDim2.fromOffset(px, py),
			Size = UDim2.fromOffset(pw, ph),
			Parent = f,
		})
	end
	local c, t = CORNER * FRAME_K, SIDE * FRAME_K
	for _, cut in sideCuts(l.w, 482, 60, w) do
		-- 1 px longer than its slot, so rounding leaves no gap
		piece(cut[1], 0, cut[2], SIDE, cut[3], 0, cut[4] + 1, t)
		piece(cut[1], l.h - SIDE, cut[2], SIDE, cut[3], h - t, cut[4] + 1, t)
	end
	for _, cut in sideCuts(l.h, 283, 82, h) do
		piece(0, cut[1], SIDE, cut[2], 0, cut[3], t, cut[4] + 1)
		piece(l.w - SIDE, cut[1], SIDE, cut[2], w - t, cut[3], t, cut[4] + 1)
	end
	for _, right in { 0, 1 } do
		for _, low in { 0, 1 } do
			local sx, sy = right * (l.w - CORNER), low * (l.h - CORNER)
			piece(sx, sy, CORNER, CORNER, right * (w - c), low * (h - c), c, c)
		end
	end
end

-- A row of rarity stars, size px each, starting at x (or centred on it); returns them and the width.
function DrawArt.stars(
	s: Surface,
	rarity: string,
	x: number,
	cy: number,
	size: number,
	centred: boolean?
): ({ ImageLabel }, number)
	local n = DrawArt.rank(rarity)
	local x0 = if centred then x - n * size / 2 else x
	local out = {}
	for i = 1, n do
		table.insert(out, Canvas.fit(s, "rw-star", x0 + (i - 0.5) * size, cy, size, size))
	end
	return out, n * size
end

-- A rounded box in one colour.
function DrawArt.box(
	s: Surface,
	x: number,
	y: number,
	w: number,
	h: number,
	color: Color3,
	alpha: number,
	radius: number,
	border: number?
): (Surface, Frame)
	local inner, f = Canvas.group(s, x, y, w, h)
	f.BackgroundColor3 = color
	f.BackgroundTransparency = 1 - alpha
	Kit.corner(radius).Parent = f
	if border then
		Kit.stroke(border, Color3.fromHex(DrawArt.INK)).Parent = f
	end
	return inner, f
end

-- Name plate in the prize's rarity colours, centred on cx with its top at y.
function DrawArt.plate(
	s: Surface,
	rarity: string,
	name: string,
	stat: string,
	cx: number,
	y: number
)
	local starsW = DrawArt.rank(rarity) * 18
	local w = math.max(Canvas.textW(name, 29), starsW + 6 + Canvas.textW(stat, 20)) + 38
	local p, f = DrawArt.box(s, cx - w / 2, y, w, 74, Color3.new(1, 1, 1), 1, 14, 3)
	Kit.make("UIGradient", {
		Rotation = 90,
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, DrawArt.HUE[rarity]:Lerp(DrawArt.DEEP[rarity], 0.25)),
			ColorSequenceKeypoint.new(0.7, DrawArt.DEEP[rarity]),
			ColorSequenceKeypoint.new(1, DrawArt.DEEP[rarity]),
		}),
		Parent = f,
	})
	local x = cx - w / 2 + 18
	Canvas.text(p, name, x, y + 23, 29, "ffffff", DrawArt.INK, 0, "left")
	DrawArt.stars(p, rarity, x, y + 53, 18)
	Canvas.text(p, stat, x + starsW + 6, y + 53, 20, "ffffff", nil, 0, "left")
end

-- A button that dips when pressed. Returns a surface on it (absolute board px) to draw its face on.
function DrawArt.button(
	s: Surface,
	x: number,
	y: number,
	w: number,
	h: number,
	onClick: () -> ()
): (Surface, TextButton)
	s.z += 1
	local b = Kit.make("TextButton", {
		Text = "",
		AutoButtonColor = false,
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(x + w / 2 - s.ox, y + h / 2 - s.oy),
		Size = UDim2.fromOffset(w, h),
		ZIndex = s.z,
		Parent = s.root,
	})
	Kit.pressable(b, onClick)
	return Canvas.on(b, x, y), b
end

-- A cream plank button with one word, and an icon before it if given.
function DrawArt.plank(
	s: Surface,
	text: string,
	x: number,
	y: number,
	w: number,
	h: number,
	onClick: () -> (),
	icon: string?
): TextButton
	local b, root = DrawArt.button(s, x, y, w, h, onClick)
	Canvas.opaque(b, "tag-cream", x, y, w, h)
	local size, ink = h * 0.4, "4a2d1a"
	if icon then
		local iw = h * 0.64
		local x0 = x + (w - iw - 8 - Canvas.textW(text, size)) / 2
		Canvas.fitOpaque(b, icon, x0 + iw / 2, y + h / 2, iw, iw)
		Canvas.text(b, text, x0 + iw + 8, y + h / 2, size, ink, nil, 0, "left")
	else
		Canvas.text(b, text, x + w / 2, y + h / 2, size, ink, nil, w - 30)
	end
	return root
end

-- A painted button with a word over its pearl price: "Draw ×10" / 450. art lists the layers it can wear
-- (the first shows); returns them by name with the button.
function DrawArt.priceButton(
	s: Surface,
	art: { string },
	text: string,
	cost: number?,
	x: number,
	y: number,
	w: number,
	h: number,
	onClick: () -> ()
): ({ [string]: ImageLabel }, TextButton, Surface)
	local b, root = DrawArt.button(s, x, y, w, h, onClick)
	local faces = {}
	for i, name in art do
		faces[name] = Canvas.opaque(b, name, x, y, w, h)
		faces[name].Visible = i == 1
	end
	local cx = x + w / 2
	if cost then
		Canvas.text(b, text, cx, y + 36, 34, "ffffff", DrawArt.INK, w - 40)
		Canvas.pill(b, "pearl", 38, 38, tostring(cost), 31, DrawArt.INK, cx, y + 75, 8)
	else
		Canvas.text(b, text, cx, y + h / 2, 38, "ffffff", DrawArt.INK, w - 40)
	end
	return faces, root, b
end

return DrawArt
