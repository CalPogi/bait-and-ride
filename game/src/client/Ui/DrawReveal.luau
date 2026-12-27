--!strict
-- Full-screen draw reveal (Brain/Design/Draws.md), at the numbers of tools/mockup/draws/pull.js, on a
-- 1672×941 stage that fits the window while the night sky fills it to the edges.
--   1. A star falls through the night, takes the colour of the best prize in the pull and lands in the
--      sea; a clam comes up in its light and opens. Legendary and Mythic show purple first and climb.
--   2. Each prize on its own: a dark shape that lights up, stars, name, New! or the pearls it turned into.
--      Tap to go on; Skip jumps to the end.
--   3. A ×10 ends on ten cards, best first, with OK and Again.
-- Reduced motion leaves the pull out and shows everything at rest.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Audio = require(script.Parent.Parent.Audio)
local Canvas = require(script.Parent.Canvas)
local DrawArt = require(script.Parent.DrawArt)
local Kit = require(script.Parent.Kit)
local Layers = require(script.Parent.Layers)

type Surface = Canvas.Surface

export type Item = {
	name: string,
	icon: string,
	rarity: string,
	label: string?, -- perk / stat / amount line
	new: boolean,
	refund: number,
}

local W, H = 1672, 941
local WHITE = Color3.new(1, 1, 1)
local INK = DrawArt.INK
local HUE, DEEP, NIGHT = DrawArt.HUE, DrawArt.DEEP, DrawArt.NIGHT
local EPIC = 4 -- rank

-- The pull, in seconds.
local FALL = 2.05 -- the star reaches the water
local TURN = 1.15 -- it takes its colour
local CLIMB = 0.42 -- one step up from purple
local LAND_X, SEA_Y = 836, 700
local HORIZON = 0.84 -- where the water meets the light, as a share of the sky picture's height

local DrawReveal = {}

local current: ScreenGui? = nil

local function lerp(a: number, b: number, t: number): number
	return a + (b - a) * t
end

local function smooth(a: number, b: number, x: number): number
	local t = math.clamp((x - a) / (b - a), 0, 1)
	return t * t * (3 - 2 * t)
end

local function tween(obj: Instance, info: TweenInfo, props: { [string]: any })
	TweenService:Create(obj, info, props):Play()
end

-- A frame far larger than the stage, so it reaches the window's edges on any screen.
local function cover(parent: Instance, color: Color3, alpha: number, z: number): Frame
	return Kit.make("Frame", {
		BackgroundColor3 = color,
		BackgroundTransparency = 1 - alpha,
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(-W, -H),
		Size = UDim2.fromOffset(W * 3, H * 3),
		ZIndex = z,
		Parent = parent,
	})
end

local function layerFrame(parent: Instance, z: number): Frame
	return Kit.make("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(W, H),
		ZIndex = z,
		Parent = parent,
	})
end

-- ---------- the pull ----------

-- Legendary and Mythic climb through purple (and gold) while the clam shakes.
local function climbs(rank: number): number
	return if rank > EPIC then rank - EPIC else 0
end

local function pullLength(rank: number): number
	local n = climbs(rank)
	return 3.35 + (if n > 0 then n + 1 else 0) * CLIMB
end

-- Where the star is at u (0 to 1) along its fall.
local function path(u: number): (number, number)
	return lerp(150, LAND_X, u ^ 1.35) + 90 * math.sin(u * math.pi), lerp(60, SEA_Y, u ^ 1.8)
end

type Night = { draw: (pan: number, zoom: number, ox: number, oy: number) -> (), world: Frame }

-- The tall night picture: stars at the top, the moonlit sea at the bottom. It always covers the window.
local function night(stage: Frame, gui: ScreenGui, scale: UIScale): Night
	local world = Kit.make("Frame", {
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, SEA_Y / H),
		Size = UDim2.fromOffset(W, H),
		ZIndex = 1,
		Parent = stage,
	})
	local zoomScale = Kit.make("UIScale", { Parent = world })
	local art = Layers["bg-sky"]
	local aspect = if art then art.w / art.h else 1600 / 1800
	local sky: GuiObject
	if art then
		sky = Kit.make("ImageLabel", {
			Image = art.id,
			BackgroundTransparency = 1,
			ZIndex = 1,
			Parent = world,
		})
	else
		sky = Kit.make("Frame", { BorderSizePixel = 0, ZIndex = 1, Parent = world }, {
			Kit.make("UIGradient", {
				Rotation = 90,
				Color = ColorSequence.new({
					ColorSequenceKeypoint.new(0, Color3.fromHex("0a1040")),
					ColorSequenceKeypoint.new(HORIZON - 0.02, Color3.fromHex("4a5cc0")),
					ColorSequenceKeypoint.new(HORIZON, Color3.fromHex("23408f")),
					ColorSequenceKeypoint.new(1, Color3.fromHex("0f1c52")),
				}),
			}),
		})
	end
	local function draw(pan: number, zoom: number, ox: number, oy: number)
		-- the window in stage px; what sticks out past the stage on each side
		local k = math.max(scale.Scale, 0.01)
		local vw, vh = gui.AbsoluteSize.X / k, gui.AbsoluteSize.Y / k
		local over = math.max(0, vh - H) / 2 + 30
		local h = math.max((vw + 80) / aspect, (H - SEA_Y + over) / (1 - HORIZON))
		sky.Size = UDim2.fromOffset(h * aspect, h)
		sky.Position = UDim2.fromOffset((W - h * aspect) / 2, lerp(-over, SEA_Y - HORIZON * h, pan))
		zoomScale.Scale = zoom
		world.Position = UDim2.fromOffset(W / 2 + ox, SEA_Y + oy)
	end
	return { draw = draw, world = world }
end

type Drop = { frame: Frame, x: number, vx: number, vy: number, r: number }

-- Builds everything the pull moves and returns the function that draws moment t of it.
local function buildPull(sky: Night, flash: Frame, best: string, count: number): (number) -> ()
	local rank = DrawArt.rank(best)
	local stop = pullLength(rank)
	local rng = Random.new()
	local root = layerFrame(sky.world, 2)

	-- colours the light goes through: big prizes only show purple until the clam is up
	local seq = {}
	if climbs(rank) > 0 then
		for r = EPIC, rank do
			table.insert(seq, HUE[DrawArt.RARITIES[r]])
		end
	else
		seq = { HUE[best] }
	end

	local fall, sea = layerFrame(root, 2), layerFrame(root, 1)
	sea.Visible = false

	-- the falling star
	local TRAIL = 26
	local trail, sparks, streaks = {}, {}, {}
	for i = 1, TRAIL do
		trail[i] = DrawArt.fx(fall, "glow", 2)
	end
	for i = 1, 16 do
		sparks[i] = {
			img = DrawArt.fx(fall, "star", 3),
			dx = rng:NextNumber(-45, 45),
			dy = rng:NextNumber(-45, 45),
		}
	end
	if count > 1 then
		for i = 1, 9 do
			local line = Kit.make("Frame", {
				BackgroundColor3 = WHITE,
				BorderSizePixel = 0,
				AnchorPoint = Vector2.new(0.5, 0.5),
				Rotation = 58,
				Parent = fall,
			}, {
				Kit.round(),
				Kit.make("UIGradient", {
					Color = ColorSequence.new(Color3.fromHex("7fb0ff"), Color3.fromHex("e8f3ff")),
					Transparency = NumberSequence.new(1, 0),
				}),
			})
			streaks[i] = {
				line = line,
				len = rng:NextNumber(200, 320),
				x = -100 + (i - 1) * 200 + rng:NextNumber(0, 60),
				drop = rng:NextNumber(700, 900),
			}
		end
	end
	local halo, core = DrawArt.fx(fall, "glow", 4), DrawArt.fx(fall, "glow", 5)
	local star, burst = DrawArt.fx(fall, "star", 6), DrawArt.fx(fall, "ring", 4)

	-- the landing: a column of light, the pool under it, rings, drops, and the clam
	local function column(color: Color3): Frame
		return Kit.make("Frame", {
			BackgroundColor3 = color,
			BorderSizePixel = 0,
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.fromOffset(LAND_X, SEA_Y),
			ZIndex = 2,
			Parent = sea,
		}, {
			Kit.make("UIGradient", {
				Transparency = NumberSequence.new({
					NumberSequenceKeypoint.new(0, 1),
					NumberSequenceKeypoint.new(0.32, 0.6),
					NumberSequenceKeypoint.new(0.5, 0.15),
					NumberSequenceKeypoint.new(0.68, 0.6),
					NumberSequenceKeypoint.new(1, 1),
				}),
			}),
		})
	end
	local beam, beamCore = column(WHITE), column(WHITE)
	local pool = DrawArt.fx(sea, "glow", 3)
	local rings = {}
	for i = 1, 4 do
		rings[i] = DrawArt.fx(sea, "ring", 3)
	end
	local rays = DrawArt.fx(sea, "rays", 4)
	local drops: { Drop } = {}
	for i = 1, 36 do
		local a = -math.pi / 2 + rng:NextNumber(-0.95, 0.95)
		local v = rng:NextNumber(520, 1240)
		drops[i] = {
			frame = Kit.make("Frame", {
				BackgroundColor3 = Color3.fromHex("bfe6ff"),
				AnchorPoint = Vector2.new(0.5, 0.5),
				ZIndex = 5,
				Parent = sea,
			}, { Kit.round(), Kit.stroke(1.5, Color3.fromHex("3b6fc4")) }),
			x = LAND_X + rng:NextNumber(-95, 95),
			vx = math.cos(a) * v * 0.75,
			vy = math.sin(a) * v,
			r = 3 + 10 * rng:NextNumber() ^ 2,
		}
	end
	local clamGlow = DrawArt.fx(sea, "glow", 6)
	local clam = Canvas.fit(Canvas.on(sea), "pearl", LAND_X, SEA_Y, 330, 330)
	clam.AnchorPoint = Vector2.new(0.5, 0.5)
	clam.ZIndex = 7
	local clamW, clamH = clam.Size.X.Offset / 330, clam.Size.Y.Offset / 330
	local clamLight = DrawArt.fx(sea, "glow", 8)
	local glints = {}
	for i = 1, 14 do
		glints[i] = { img = DrawArt.fx(sea, "star", 9), at = rng:NextNumber() }
	end

	local function drawFall(t: number, c: Color3)
		for i, st in streaks do
			local v = math.clamp((t - 0.35 - (i - 1) * 0.07) / 1.25, 0, 1)
			local a = math.sin(v * math.pi) * 0.75
			st.line.Visible = a > 0.01
			st.line.BackgroundTransparency = 1 - a
			st.line.Size = UDim2.fromOffset(st.len, 6)
			st.line.Position = UDim2.fromOffset(st.x + v * 560, -80 + v * st.drop)
		end
		local u = math.clamp((t - 0.45) / (FALL - 0.45), 0, 1)
		local lit = if u > 0 then 1 else 0
		for i, img in trail do
			local q, k = u - i * 0.0135, 1 - i / TRAIL
			local x, y = path(math.max(q, 0))
			local size = 17 * k ^ 1.3 * (1 + u * 0.6) * 6
			DrawArt.put(
				img,
				x,
				y,
				size,
				size,
				c:Lerp(WHITE, k * 0.6),
				if q > 0 then 0.75 * k else 0
			)
		end
		local x, y = path(u)
		local wide = 2 * (130 + 110 * u)
		DrawArt.put(halo, x, y, wide, wide, c, 0.95 * lit)
		DrawArt.put(core, x, y, wide * 0.4, wide * 0.4, WHITE, lit)
		local size = 2 * (78 + 40 * u)
		DrawArt.put(star, x, y, size, size, WHITE, lit, math.deg(t * 5))
		for i, sp in sparks do
			local born = i / #sparks
			local age = u - born
			local a = if age < 0 or age > 0.34 then 0 else 1 - age / 0.34
			local px, py = path(born)
			local sz = 2 * (13 * a + 3)
			DrawArt.put(
				sp.img,
				px + sp.dx * (1 + age * 3) - age * 140,
				py + sp.dy + age * 150,
				sz,
				sz,
				c:Lerp(WHITE, 0.5),
				a,
				i * 57
			)
		end
		-- a ring runs out where the star takes its colour
		local turn = (t - TURN) / 0.45
		local bx, by = path((TURN - 0.45) / (FALL - 0.45))
		local r = 2 * (40 + 330 * smooth(0, 1, turn))
		DrawArt.put(burst, bx, by, r, r, c, if turn > 0 and turn < 1 then (1 - turn) * 0.9 else 0)
	end

	local function drawSea(t: number, hit: number, c: Color3, climb: number, at: number)
		local open, grow = smooth(0, 0.18, hit), smooth(FALL + 0.5, stop, t)
		local beat = if at > 1 then math.exp(-((climb + 0.15) % 1) * 5) else 0
		local w = 2 * lerp(20, 210, open) * (1 + 0.7 * beat + 0.8 * grow)
		beam.BackgroundColor3 = c
		beam.BackgroundTransparency = 1 - open
		beam.Size = UDim2.fromOffset(w, H * 2)
		beamCore.BackgroundTransparency = 1 - 0.8 * open
		beamCore.Size = UDim2.fromOffset(w * 0.45, H * 2)
		local r = 2 * 760 * open * (1 + 0.3 * grow)
		DrawArt.put(pool, LAND_X, SEA_Y, r, r * 0.24, c, 0.9)
		for i, ring in rings do
			local q = hit * 0.75 - (i - 1) * 0.2
			q = if q > 0 then q % 1.1 else 0
			local rr = 2 * (80 + 700 * q)
			local a = if q > 0 then 0.8 * (1 - q / 1.1) else 0
			DrawArt.put(ring, LAND_X, SEA_Y, rr, rr * 0.24, c:Lerp(WHITE, 0.55), a)
		end
		DrawArt.put(rays, LAND_X, 470, 1900, 1900, c, 0.75 * grow, math.deg(t * 0.5))
		for _, d in drops do
			local y = d.vy * hit + 1050 * hit * hit
			d.frame.Visible = y < 30
			if d.frame.Visible then
				local small = d.r * (1 - 0.4 * math.clamp(hit, 0, 1))
				d.frame.Size = UDim2.fromOffset(small * 3.4, small * 2)
				d.frame.Position = UDim2.fromOffset(d.x + d.vx * hit, SEA_Y + y)
				d.frame.Rotation = math.deg(math.atan2(d.vy + 2100 * hit, d.vx))
			end
		end
		local up = smooth(0.18, 0.62, hit)
		local over = 1 + 0.18 * math.sin(math.clamp((hit - 0.18) / 0.5, 0, 1) * math.pi)
		local size = 330 * up * over * (1 + 0.10 * beat + 0.12 * grow)
		local y = lerp(SEA_Y + 30, 470, up)
		clam.Visible = up > 0
		clam.Size = UDim2.fromOffset(size * clamW, size * clamH)
		clam.Position = UDim2.fromOffset(LAND_X, y)
		clam.Rotation = math.deg(math.sin(t * 52) * (0.02 + 0.05 * grow + 0.05 * beat))
		local wide = 2 * (430 + 190 * grow + 150 * beat)
		DrawArt.put(clamGlow, LAND_X, y, wide, wide, c, 0.85 * up)
		local light = 2 * (90 + 420 * grow * grow + 120 * beat)
		local shine = (0.55 + 0.45 * grow) * up
		DrawArt.put(clamLight, LAND_X, y + size * 0.06, light, light, c:Lerp(WHITE, 0.7), shine)
		for i, g in glints do
			local q = (hit * 0.9 + g.at) % 1
			local a, far = i * 2.4 + t, lerp(430, 120, q)
			local sz = 2 * 17 * math.sin(q * math.pi)
			DrawArt.put(
				g.img,
				LAND_X + math.cos(a) * far,
				y + math.sin(a) * far * 0.8,
				sz,
				sz,
				c:Lerp(WHITE, 0.6),
				0.95 * up,
				math.deg(t * 3)
			)
		end
	end

	local heard = 0 -- 1: the star falls, 2: it lands, then one for each colour, then the clam opens
	return function(t: number)
		local hit = t - FALL
		local shake = if hit > 0 then 16 * math.exp(-hit * 6) else 0
		local pan = smooth(0.55, FALL - 0.05, t)
		sky.draw(
			pan,
			1 + 0.05 * pan + 0.10 * smooth(FALL, stop, t),
			shake * math.sin(t * 90),
			shake * math.cos(t * 77)
		)
		local steps = #seq - 1
		local climb = math.clamp((hit - 0.55) / (CLIMB * math.max(1, steps)), 0, 1) * steps
		local at = math.min(#seq, math.floor(climb + 0.15) + 1)
		local c = HUE.Common:Lerp(seq[at], smooth(TURN, TURN + 0.2, t))
		fall.Visible, sea.Visible = hit < 0, hit >= 0
		local said = if hit < 0 then 1 elseif t < stop - 0.3 then at + 1 else #seq + 2
		if said > heard then
			heard = said
			if said == 1 then
				Audio.play("draw-fall")
			elseif said == 2 then
				Audio.play("draw-land")
			elseif said == #seq + 2 then
				Audio.play("draw-open")
			else
				Audio.play("draw-climb", 1 + 0.12 * (said - 3))
			end
		end
		if hit < 0 then
			drawFall(t, c)
		else
			drawSea(t, hit, c, climb, at)
		end
		-- out of the dark at the start, white on the landing and when the clam opens
		local dark = 1 - smooth(0, 0.4, t)
		local bang = if hit > 0 then 0.75 * math.exp(-hit * 13) else 0
		flash.BackgroundColor3 = if t < 0.4 then Color3.fromHex("0a1040") else c:Lerp(WHITE, 0.85)
		flash.BackgroundTransparency = 1 - math.max(dark, bang, smooth(stop - 0.22, stop, t))
	end
end

-- ---------- what you got ----------

local function calm(): boolean
	return (GuiService :: any).ReducedMotionEnabled
end

-- Hides a thing until `wait` seconds from now, then slides it in from dx to its place.
local function slideIn(obj: GuiObject, wait: number, dx: number, dy: number?)
	if calm() then
		return
	end
	local home = obj.Position
	obj.Visible = false
	obj.Position = home + UDim2.fromOffset(dx, dy or 0)
	task.delay(wait, function()
		if obj.Parent then
			obj.Visible = true
			tween(
				obj,
				TweenInfo.new(0.36, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
				{ Position = home }
			)
		end
	end)
end

-- The same, growing (or shrinking) from a scale to 1 around its middle.
local function popIn(obj: GuiObject, wait: number, from: number)
	if calm() then
		return
	end
	local size, anchor = obj.Size, obj.AnchorPoint
	obj.Position += UDim2.fromOffset(
		size.X.Offset * (0.5 - anchor.X),
		size.Y.Offset * (0.5 - anchor.Y)
	)
	obj.AnchorPoint = Vector2.new(0.5, 0.5)
	obj.Visible = false
	local scale = Kit.make("UIScale", { Scale = from, Parent = obj })
	task.delay(wait, function()
		if obj.Parent then
			obj.Visible = true
			tween(
				scale,
				TweenInfo.new(0.28, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
				{ Scale = 1 }
			)
		end
	end)
end

local function newRibbon(
	s: Surface,
	x: number,
	y: number,
	w: number,
	h: number,
	size: number
): Frame
	local r, f = Canvas.group(s, x, y, w, h)
	Canvas.opaque(r, "rv-new", x, y, w, h)
	Canvas.text(r, "New!", x + w / 2, y + h * 0.42, size, WHITE, INK, w - 20)
	return f
end

-- One prize, full screen.
local function onePage(page: Frame, item: Item, i: number, count: number)
	local rank, c = DrawArt.rank(item.rarity), HUE[item.rarity]
	local big = rank >= EPIC
	cover(page, DEEP[item.rarity]:Lerp(NIGHT, 0.35), 0.5, 1)
	local glow = DrawArt.fx(page, "glow", 2)
	DrawArt.put(glow, 1150, 440, 2000, 2000, c, 0.95)
	if big then
		local rays = DrawArt.fx(page, "rays", 3)
		DrawArt.put(rays, 1150, 440, 1500, 1500, c:Lerp(WHITE, 0.5), 0.5)
		Canvas.loop(
			rays,
			TweenInfo.new(40, Enum.EasingStyle.Linear, Enum.EasingDirection.In, -1),
			{ Rotation = 360 }
		)
	end
	local band = Kit.make("Frame", {
		BackgroundColor3 = NIGHT,
		BorderSizePixel = 0,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(W / 2, 665),
		Size = UDim2.fromOffset(W * 1.8, 210),
		Rotation = -4,
		ZIndex = 4,
		Parent = page,
	}, {
		Kit.make("UIGradient", {
			Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0.15),
				NumberSequenceKeypoint.new(0.55, 0.42),
				NumberSequenceKeypoint.new(0.8, 1),
				NumberSequenceKeypoint.new(1, 1),
			}),
		}),
	})
	slideIn(band, 0.1, -W * 1.8)

	local s = Canvas.on(page)
	s.z = 10
	local art = Canvas.fit(s, item.icon, 1150, 450, 700, 680)
	local lit = if big then 0.62 else 0.38 -- when the dark shape lights up
	if not calm() then
		art.AnchorPoint = Vector2.new(0.5, 0.5)
		art.Position = UDim2.fromOffset(1150 + 260, 450)
		art.ImageColor3 = Color3.new(0, 0, 0)
		local grow = Kit.make("UIScale", { Scale = 1.25, Parent = art })
		local come = TweenInfo.new(lit * 0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
		tween(art, come, { Position = UDim2.fromOffset(1150, 450) })
		tween(grow, come, { Scale = 1 })
		local on =
			TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 0, false, lit)
		tween(art, on, { ImageColor3 = WHITE })
		local burst = DrawArt.fx(page, "glow", 5)
		DrawArt.put(burst, 1150, 450, 300, 300, WHITE, 1)
		burst.Visible = false
		task.delay(lit, function()
			if burst.Parent then
				burst.Visible = true
				tween(
					burst,
					TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
					{ Size = UDim2.fromOffset(1700, 1700), ImageTransparency = 1 }
				)
				task.delay(0.5, function()
					burst.Visible = false
				end)
			end
		end)
	end

	local say = lit + 0.08
	local size = if #item.name > 12 then 80 else 96
	slideIn(Canvas.text(s, item.name, 110, 622, size, WHITE, INK, 840, "left"), say, -160)
	for n, st in DrawArt.stars(s, item.rarity, 112, 530, 60) do
		popIn(st, say + 0.18 + n * 0.08, 3)
	end
	local sub = item.rarity
	if item.refund > 0 then
		sub = `You have it already: +{item.refund} pearls`
	elseif item.label and not string.find(item.name, item.label, 1, true) then
		sub = `{item.rarity}  ·  {item.label}`
	end
	slideIn(Canvas.text(s, sub, 114, 707, 36, WHITE, INK, 820, "left"), say + 0.09, -160)
	if item.new then
		popIn(newRibbon(s, 108, 408, 150, 78, 34), say + 0.42 + rank * 0.07, 0.1)
	end
	if count > 1 then
		Canvas.text(s, `{i} of {count}`, W / 2, 60, 32, WHITE, INK)
		Canvas.text(s, "Tap to go on", W / 2, 894, 26, WHITE, INK)
	end
end

-- One of the ten tall cards.
local CARD_W, CARD_H, CARD_STEP, CARD_Y = 142, 490, 152, 186
local function card(s: Surface, item: Item, x: number, wait: number)
	local c, y = HUE[item.rarity], CARD_Y
	local g, f = DrawArt.box(s, x, y, CARD_W, CARD_H, c, 1, 18, 4)
	local inner, face = DrawArt.box(g, x + 5, y + 5, CARD_W - 10, CARD_H - 10, WHITE, 1, 13)
	Kit.make("UIGradient", {
		Rotation = 90,
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromHex("0f1140"):Lerp(c, 0.08)),
			ColorSequenceKeypoint.new(0.46, DEEP[item.rarity]),
			ColorSequenceKeypoint.new(1, c),
		}),
		Parent = face,
	})
	local cx = x + CARD_W / 2
	Canvas.fit(inner, item.icon, cx, y + 181, 126, 190)
	DrawArt.stars(inner, item.rarity, cx, y + 304, 20, true)
	for i, line in Canvas.wrap(item.name, 23, 126) do
		Canvas.text(inner, line, cx, y + 341 + (i - 1) * 26, 23, WHITE, INK, 128)
	end
	if item.refund > 0 then
		Canvas.pill(inner, "pearl", 26, 26, `+{item.refund}`, 20, INK, cx, y + CARD_H - 34, 4)
	end
	if item.new then
		newRibbon(g, x + 19, y - 16, 104, 54, 23)
	end
	slideIn(f, wait, 0, -160)
end

function DrawReveal.close()
	if current then
		current:Destroy()
		current = nil
	end
end

-- items: in draw order. cost and onAgain are for the button that draws the same count again.
function DrawReveal.play(items: { Item }, cost: number, onAgain: () -> ())
	DrawReveal.close()
	local count = #items
	if count == 0 then
		return
	end
	local player = Players.LocalPlayer :: Player
	local gui = Kit.make("ScreenGui", {
		Name = "DrawReveal",
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		ClipToDeviceSafeArea = false, -- the lights run on under a phone's notch
		DisplayOrder = 30,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		Parent = player:WaitForChild("PlayerGui"),
	})
	current = gui
	local stage = Kit.make("Frame", {
		Name = "Stage",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(W, H),
		Parent = gui,
	})
	local scale = Kit.make("UIScale", { Parent = stage })
	cover(stage, Color3.fromHex("0a1040"), 1, 0)
	local sky = night(stage, gui, scale)
	local function rest()
		sky.draw(1, 1, 0, 0)
	end
	local flash = cover(stage, WHITE, 0, 40)
	local pulling: RBXScriptConnection? = nil
	local function fit()
		local size = gui.AbsoluteSize
		scale.Scale = math.min(size.X / W, size.Y / H)
		if not pulling then
			rest()
		end
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	fit()

	-- drawn all but invisible from the start, so the ribbon has loaded by the time a prize wears it
	Canvas.img(Canvas.on(stage), "rv-new", 108, 408, 150, 78).ImageTransparency = 0.99

	local s = Canvas.on(stage)
	s.z = 50
	local page: Frame? = nil
	local step, since = 0, 0 -- step: the prize on show; count + 1 = the cards
	local function newPage(): Frame
		if page then
			page:Destroy()
		end
		local p = layerFrame(stage, 10)
		page = p
		return p
	end

	-- Tap anywhere to go on. It also keeps taps away from the page behind.
	local tap = Kit.make("TextButton", {
		Name = "Tap",
		Text = "",
		AutoButtonColor = false,
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(-W, -H),
		Size = UDim2.fromOffset(W * 3, H * 3),
		ZIndex = 9,
		Parent = stage,
	})

	local function buttons(okX: number, againX: number, y: number)
		DrawArt.priceButton(s, { "rv-btn-cream" }, "OK", nil, okX, y, 300, 112, DrawReveal.close)
		DrawArt.priceButton(
			s,
			{ "rv-btn-orange" },
			`Again ×{count}`,
			cost,
			againX,
			y,
			330,
			112,
			onAgain
		)
	end

	local skip: TextButton
	local function showAll()
		step = count + 1
		skip.Visible = false
		local p = newPage()
		cover(p, Color3.fromHex("090a30"), 0.35, 0)
		local ps = Canvas.on(p)
		Canvas.text(ps, "You got", W / 2, 88, 64, WHITE, INK)
		local row = table.clone(items)
		table.sort(row, function(a: Item, b: Item)
			local ra, rb = DrawArt.rank(a.rarity), DrawArt.rank(b.rarity)
			if ra ~= rb then
				return ra > rb
			end
			if a.new ~= b.new then
				return a.new
			end
			return a.name < b.name
		end)
		local x0 = W / 2 - CARD_STEP * count / 2 + (CARD_STEP - CARD_W) / 2
		for i, item in row do -- the lights go under every card
			if DrawArt.rank(item.rarity) >= EPIC then
				ps.z += 1
				local glow = DrawArt.fx(p, "glow", ps.z)
				local cx = x0 + (i - 1) * CARD_STEP + CARD_W / 2
				DrawArt.put(glow, cx, CARD_Y + CARD_H / 2, 420, 860, HUE[item.rarity], 1)
				Canvas.loop(
					glow,
					TweenInfo.new(0.9, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
					{ ImageTransparency = 0.35 }
				)
			end
		end
		for i, item in row do
			card(ps, item, x0 + (i - 1) * CARD_STEP, (i - 1) * 0.055)
			task.delay((i - 1) * 0.055, function()
				Audio.play("draw-card")
			end)
		end
		buttons(516, 850, 772)
	end

	local function showOne(i: number)
		step, since = i, os.clock()
		local rank = DrawArt.rank(items[i].rarity)
		Audio.play(
			if rank > EPIC then "win-big" elseif rank == EPIC then "win-medium" else "win-small"
		)
		onePage(newPage(), items[i], i, count)
		if count == 1 then
			skip.Visible = false
			buttons(960, 1290, 800)
		end
	end

	local function endPull()
		if pulling then
			pulling:Disconnect()
			pulling = nil
		end
		for _, c in sky.world:GetChildren() do
			if c:IsA("Frame") and c.ZIndex == 2 then -- what the pull drew over the sky
				c:Destroy()
			end
		end
		rest()
		flash.BackgroundTransparency = 1
	end

	skip = DrawArt.plank(s, "Skip", 1482, 34, 150, 62, function()
		endPull()
		if count > 1 then
			showAll()
		else
			showOne(1)
		end
	end)

	tap.Activated:Connect(function()
		if step == 0 or count == 1 or step > count or os.clock() - since < 0.25 then
			return
		end
		if step == count then
			showAll()
		else
			showOne(step + 1)
		end
	end)

	if calm() then
		showOne(1)
		return
	end
	local best = items[1].rarity
	for _, item in items do
		if DrawArt.rank(item.rarity) > DrawArt.rank(best) then
			best = item.rarity
		end
	end
	local draw = buildPull(sky, flash, best, count)
	local t0, stop = os.clock(), pullLength(DrawArt.rank(best))
	draw(0)
	local conn = RunService.RenderStepped:Connect(function()
		local t = os.clock() - t0
		if t < stop then
			draw(t)
		else
			endPull()
			-- the white of the opening clam fades off the first prize
			flash.BackgroundTransparency = 0
			tween(flash, TweenInfo.new(0.35), { BackgroundTransparency = 1 })
			showOne(1)
		end
	end)
	pulling = conn
	gui.Destroying:Once(function()
		conn:Disconnect()
	end)
end

return DrawReveal
