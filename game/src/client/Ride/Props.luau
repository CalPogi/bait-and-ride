--!strict
-- The things of the ride that are built from plain parts: board, rod, line, bobber, wakes, the dark smudge
-- of the fish, the light under the water, and the ball of water that hangs in the air. All in the lane's
-- space (see Stage).

local Layers = require(script.Parent.Parent.Ui.Layers)
local Looks = require(script.Parent.Looks)
local Num = require(script.Parent.Num)
local Stage = require(script.Parent.Stage)

local clamp01, mix, ease, pop, rand = Num.clamp01, Num.mix, Num.ease, Num.pop, Num.rand
local make, part, oval = Stage.make, Stage.part, Stage.oval

local WHITE = Color3.new(1, 1, 1)
local INK = Color3.fromRGB(58, 32, 19)
local RODS, ROD_LENGTH = 9, 7.2

type InkDrop = { part: BasePart, from: Vector3, way: Vector3, born: number }
local DROPS, DROP_LIFE = 14, 0.7

local Props = {}

local built: Folder? = nil
local board: { { part: BasePart, at: CFrame } }
local boardModel: Model
local boardLook: string? = nil
local boardOutline: Highlight
local ink: { a: Attachment, b: Attachment, trail: Trail, on: boolean, drops: { InkDrop } }
local inkLook: Looks.Trail? = nil
local orbOutline: Highlight
local rod: { BasePart }
local reel: BasePart
local bobber: { { part: BasePart, at: CFrame } }
local pins: { Attachment } -- the two ends of the line
local line: Beam
local trails: { { a: Attachment, b: Attachment, trail: Trail, on: boolean } }
local smudge: { BasePart }
local lamp: { BasePart }
local lampLight: PointLight
local shafts: { { a: Attachment, b: Attachment, beam: Beam } }
local dome: BasePart
local orb: { BasePart }
local orbCore: BasePart
local spout: { BasePart }
local ribbons: { { BasePart } }
local night: BasePart
local BEADS = 34 -- in each ribbon of water round the ball
local rayGui: { [string]: { board: BillboardGui, image: ImageLabel } }
local rayPin: Attachment
local stars: { { pin: Attachment, board: BillboardGui } }
local planks: { BasePart }

local function pin(): Attachment
	return make("Attachment", { Parent = Stage.base() })
end
local function put(a: Attachment, at: Vector3)
	a.Position = at
end
local function picture(name: string, at: Attachment, parent: Instance): (BillboardGui, ImageLabel)
	local q = (Layers :: any)[name]
	local gui = make("BillboardGui", {
		Adornee = at,
		LightInfluence = 0,
		Brightness = 1.4,
		Enabled = false,
		Parent = parent,
	})
	local image = make("ImageLabel", {
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		Image = if q then q.id else "",
		ScaleType = Enum.ScaleType.Fit,
		Parent = gui,
	})
	return gui, image
end

local function tube(size: Vector3, color: Color3): Part
	return part({ Shape = Enum.PartType.Cylinder, Size = size, Color = color })
end
-- A cylinder's length runs along X: turn it to run along Y.
local UPRIGHT = CFrame.Angles(0, 0, math.pi / 2)

function Props.build()
	local f = Stage.folder()
	if built == f then
		return
	end
	built = f

	board, boardLook = {}, nil
	boardModel = make("Model", { Name = "Board", Parent = f })
	boardOutline = make("Highlight", {
		Adornee = boardModel,
		FillTransparency = 1,
		OutlineColor = INK,
		OutlineTransparency = 0,
		DepthMode = Enum.HighlightDepthMode.Occluded,
		Enabled = false,
		Parent = boardModel,
	})

	rod = {}
	for i = 1, RODS do
		local d = mix(0.30, 0.10, (i - 1) / (RODS - 1))
		rod[i] = tube(Vector3.new((ROD_LENGTH + 0.7) / RODS * 1.06, d, d), WHITE)
	end
	reel = tube(Vector3.new(0.36, 0.66, 0.66), WHITE)

	bobber = {
		{
			part = part({
				Shape = Enum.PartType.Ball,
				Size = Vector3.one * 1.7,
				Color = Color3.fromHex("f0392f"),
			}),
			at = CFrame.new(0, 0.05, 0),
		},
		{
			part = oval(Vector3.new(1.74, 1.1, 1.74), Color3.fromHex("fffaf0")),
			at = CFrame.new(0, -0.38, 0),
		},
		{
			part = oval(Vector3.new(1.80, 0.16, 1.80), Color3.fromHex("4a2416")),
			at = CFrame.new(0, 0.08, 0),
		},
		{
			part = tube(Vector3.new(0.8, 0.26, 0.26), Color3.fromHex("ffb52e")),
			at = CFrame.new(0, 1.1, 0) * UPRIGHT,
		},
	}

	pins = { pin(), pin() }
	pins[1].Axis, pins[1].SecondaryAxis = -Vector3.yAxis, Vector3.xAxis
	pins[2].Axis, pins[2].SecondaryAxis = Vector3.yAxis, Vector3.xAxis
	line = make("Beam", {
		Attachment0 = pins[1],
		Attachment1 = pins[2],
		FaceCamera = true,
		Segments = 24,
		LightInfluence = 0,
		Transparency = NumberSequence.new(0.05),
		Enabled = false,
		Parent = Stage.base(),
	})

	trails = {}
	for i, q in
		{
			{ 0.75, 1.5, 4.2 }, -- the board
			{ 0.6, 1.4, 5.5 }, -- the fish
			{ 0.5, 0.28, 1 }, -- the bobber in the air
		}
	do
		local a, b = pin(), pin()
		trails[i] = {
			a = a,
			b = b,
			on = false,
			trail = make("Trail", {
				Attachment0 = a,
				Attachment1 = b,
				FaceCamera = i == 3,
				Lifetime = q[2],
				MinLength = 0.4,
				LightInfluence = 0,
				Color = ColorSequence.new(WHITE, Color3.fromRGB(196, 238, 250)),
				Transparency = NumberSequence.new({
					NumberSequenceKeypoint.new(0, if i == 3 then 0.05 else 0.25),
					NumberSequenceKeypoint.new(0.3, if i == 3 then 0.4 else 0.62),
					NumberSequenceKeypoint.new(0.7, if i == 3 then 0.75 else 0.9),
					NumberSequenceKeypoint.new(1, 1),
				}),
				WidthScale = NumberSequence.new({
					-- water starts narrow under the board and the fish, and spreads
					NumberSequenceKeypoint.new(0, if i == 3 then 1 else 0.35),
					NumberSequenceKeypoint.new(0.1, 1),
					NumberSequenceKeypoint.new(1, if i == 3 then 0 else q[3]),
				}),
				Enabled = false,
				Parent = Stage.base(),
			}),
		}
	end

	local left, right = pin(), pin()
	ink = {
		a = left,
		b = right,
		on = false,
		drops = {},
		trail = make("Trail", {
			Attachment0 = left,
			Attachment1 = right,
			Lifetime = 1.3,
			MinLength = 0.3,
			LightInfluence = 0,
			Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0.1),
				NumberSequenceKeypoint.new(0.6, 0.45),
				NumberSequenceKeypoint.new(1, 1),
			}),
			WidthScale = NumberSequence.new(0.5, 2.2),
			Enabled = false,
			Parent = Stage.base(),
		}),
	}
	for i = 1, DROPS do
		ink.drops[i] = {
			part = part({ Shape = Enum.PartType.Ball, Size = Vector3.one * (0.14 + 0.3 * rand(i)) }),
			from = Vector3.zero,
			way = Vector3.zero,
			born = -9,
		}
	end

	local DARK = Color3.fromRGB(4, 58, 96)
	smudge = {}
	for i = 1, 4 do
		smudge[i] = oval(Vector3.new(1, 0.05, 1), DARK, { Transparency = 1 })
	end

	lamp, shafts = {}, {}
	for i = 1, 4 do
		lamp[i] = oval(
			Vector3.new(1, 0.05, 1),
			WHITE,
			{ Transparency = 1, Material = Enum.Material.Neon }
		)
	end
	lampLight =
		make("PointLight", { Range = 34, Shadows = false, Brightness = 0, Parent = lamp[1] })
	for i = 1, 6 do
		local a, b = pin(), pin()
		shafts[i] = {
			a = a,
			b = b,
			beam = make("Beam", {
				Attachment0 = a,
				Attachment1 = b,
				FaceCamera = true,
				LightInfluence = 0,
				LightEmission = 0.8,
				Segments = 2,
				Transparency = NumberSequence.new(0.5, 1),
				Enabled = false,
				Parent = Stage.base(),
			}),
		}
	end
	dome = oval(Vector3.one, Color3.fromHex("17b4d8"), { Transparency = 0.12 })

	-- the ball of water: dark edge, blue body, a light inside that shows through
	orb = {
		part({
			Shape = Enum.PartType.Ball,
			Size = Vector3.one * 6.6,
			Color = Color3.fromRGB(32, 140, 222),
		}),
		oval(Vector3.new(2.3, 1.3, 0.4), Color3.fromRGB(150, 222, 255)),
		oval(Vector3.new(0.8, 0.5, 0.3), WHITE),
	}
	orbCore = part({
		Shape = Enum.PartType.Ball,
		Size = Vector3.one * 6.62,
		Material = Enum.Material.Neon,
		Transparency = 1,
	})
	spout = {}
	for i = 1, 14 do
		local u = (i - 1) / 13
		local wide = 2 * (mix(4.2, 0.95, u ^ 0.5) + u ^ 9)
		spout[i] = tube(
			Vector3.new(1.05, wide, wide),
			if i % 2 == 0 then Color3.fromRGB(32, 140, 222) else Color3.fromRGB(60, 172, 238)
		)
	end
	local orbModel = make("Model", { Name = "Orb", Parent = f })
	for _, list in { orb, spout } do
		for _, p in list do
			p.Parent = orbModel
		end
	end
	-- each Highlight that is on costs the graphics card a pass over the screen, seen or not
	orbOutline = make("Highlight", {
		Enabled = false,
		Adornee = orbModel,
		FillTransparency = 1,
		OutlineColor = Color3.fromRGB(8, 33, 84),
		DepthMode = Enum.HighlightDepthMode.Occluded,
		Parent = orbModel,
	})
	ribbons = {}
	for n = 1, 3 do
		ribbons[n] = {}
		for i = 1, BEADS do -- close enough to run together
			ribbons[n][i] = part({
				Shape = Enum.PartType.Ball,
				Size = Vector3.one * (0.8 * math.sin(math.pi * ((i - 0.5) / BEADS) ^ 0.8) + 0.1),
				Color = if n == 2
					then Color3.fromRGB(150, 212, 250)
					else Color3.fromRGB(232, 246, 255),
				Material = Enum.Material.Neon,
			})
		end
	end
	night = part({
		Name = "Night",
		Size = Vector3.new(700, 420, 1),
		Color = Color3.fromRGB(8, 34, 92),
	})

	rayPin = pin()
	rayGui = {}
	for _, name in { "fx-rays", "fx-glow" } do
		local gui, image = picture(name, rayPin, f)
		rayGui[name] = { board = gui, image = image }
	end
	stars = {}
	for i = 1, 18 do
		local at = pin()
		stars[i] = { pin = at, board = (picture("fx-glint", at, f)) }
	end

	planks = {}
	for i = 1, 14 do
		planks[i] = part({
			Size = Vector3.new(0.42, 1.9, 0.18),
			Color = Color3.fromHex(if i % 2 == 0 then "c98544" else "a9652f"),
		})
	end
end

-- ---- board and rod ----
-- Dresses the board, the rod and the trail for this ride. Call after build.
function Props.look(rideId: string?, rodSkin: string?, trailId: string?)
	local id = rideId or ""
	if boardLook ~= id then
		boardLook = id
		for _, q in board do
			q.part:Destroy()
		end
		board = {}
		for _, q in Looks.board(id) do
			local p = oval(q.size, Color3.fromHex(q.color), { Parent = boardModel })
			table.insert(board, { part = p, at = q.at })
		end
	end
	local skin = Looks.rod(rodSkin)
	for i, m in rod do
		m.Color = Color3.fromHex(skin.piece(i, RODS))
	end
	reel.Color = Color3.fromHex(skin.reel)
	local look = Looks.trail(trailId)
	inkLook = look
	if look then
		ink.trail.Color = ColorSequence.new(Color3.fromHex(look.from), Color3.fromHex(look.to))
		for _, q in ink.drops do
			q.part.Color = Color3.fromHex(look.drop)
		end
	end
end

-- The trail of a pack: a dark ribbon behind the board, and drops thrown up from its tail.
local function spill(at: CFrame?)
	local on = at ~= nil and inkLook ~= nil
	if at and on then
		put(ink.a, at * Vector3.new(-0.7, 0.1, 2.9))
		put(ink.b, at * Vector3.new(0.7, 0.1, 2.9))
		if not ink.on then
			ink.trail:Clear()
		end
	end
	if ink.on ~= on then
		ink.on = on
		ink.trail.Enabled = on
	end
	local now = os.clock()
	for i, q in ink.drops do
		if not at or not on then
			q.born = -9
			Stage.hide(q.part)
			continue
		end
		local age = now - q.born
		if age > DROP_LIFE then
			-- spread over the life of a drop, so they never come all at once
			if (now / DROP_LIFE - i / DROPS) % 1 < 0.12 then
				q.born, age = now, 0
				q.from = at * Vector3.new(rand(i + now) - 0.5, 0.1, 3)
				q.way = at:VectorToWorldSpace(Vector3.new(rand(i * 3 + now) * 4 - 2, 0, 3))
					+ Vector3.new(0, 4 + 4 * rand(i * 7 + now), 0)
			else
				Stage.hide(q.part)
				continue
			end
		end
		Stage.move(q.part, CFrame.new(q.from + q.way * age - Vector3.new(0, 12 * age * age, 0)))
	end
end

function Props.board(at: CFrame?)
	spill(at)
	boardOutline.Enabled = at ~= nil
	for _, q in board do
		if at then
			Stage.move(q.part, at * q.at)
		else
			Stage.hide(q.part)
		end
	end
end

-- The rod bends towards whatever pulls it. Returns its tip.
function Props.rod(grip: Vector3, way: Vector3, toward: Vector3, bend: number, k: number): Vector3
	local p = grip - way * 0.7 * k
	local step = (ROD_LENGTH + 0.7) / RODS * k
	for i, m in rod do
		local d = way:Lerp(toward, bend * ((i - 0.5) / RODS) ^ 1.6).Unit
		local q = p + d * step
		Stage.move(
			m,
			CFrame.lookAt((p + q) / 2, q + Vector3.new(1e-4, 0, 0))
				* CFrame.Angles(0, math.pi / 2, 0)
		)
		p = q
	end
	Stage.move(reel, CFrame.new(grip + way * 0.55 * k - Vector3.new(0, 0.38, 0)))
	return p
end
function Props.hideRod()
	for _, m in rod do
		Stage.hide(m)
	end
	Stage.hide(reel)
end

local bobScale = 1
function Props.bobber(at: CFrame?, scale: number?)
	local s = scale or 1
	if at and math.abs(s - bobScale) > 0.01 then
		local by = s / bobScale
		bobScale = s
		for _, q in bobber do
			q.part.Size *= by
			q.at = CFrame.new(q.at.Position * by) * q.at.Rotation
		end
	end
	for _, q in bobber do
		if at then
			Stage.move(q.part, at * q.at)
		else
			Stage.hide(q.part)
		end
	end
end

function Props.line(a: Vector3?, b: Vector3, sag: number, color: Color3?, wide: number?)
	line.Enabled = a ~= nil
	if not a then
		return
	end
	put(pins[1], a)
	put(pins[2], b)
	line.CurveSize0, line.CurveSize1 = sag / 0.75, sag / 0.75
	local w = wide or 1
	line.Width0 = math.max(0.07, (a - Stage.eye).Magnitude * 0.0022) * w
	line.Width1 = math.max(0.07, (b - Stage.eye).Magnitude * 0.0022) * w
	line.Color = ColorSequence.new(color or WHITE)
end

-- 1: behind the board, 2: behind the fish, 3: behind the bobber. half: half its width at the front.
function Props.wake(i: number, at: Vector3?, half: number?, across: Vector3?, color: Color3?)
	local q = trails[i]
	local on = at ~= nil
	if at then
		local side = (across or Vector3.xAxis) * (half or 0.8)
		put(q.a, at - side)
		put(q.b, at + side)
		if not q.on then
			q.trail:Clear()
		end
		if color then
			q.trail.Color = ColorSequence.new(color, WHITE)
		end
	end
	if q.on ~= on then
		q.on = on
		q.trail.Enabled = on
	end
end

-- n: which way the water faces there, if it is not level.
-- A dark shape under the water: it tells the size and the way it swims, never the kind.
function Props.smudge(at: Vector3?, yaw: number, size: number, dark: number, t: number, n: Vector3?)
	for i, p in smudge do
		if not at or dark <= 0.02 then
			p.Transparency = 1
			continue
		end
		local u = (i - 1) / 3 -- from the head back to the tail
		local wide = size * mix(0.85, 0.24, u) * (1 + 0.06 * math.sin(t * 3 + i))
		local sway = 0.13 * size * u * math.sin(t * 7 - u * 3)
		local long = size * mix(1.1, 0.8, u)
		Stage.scale(p, Vector3.new(wide, 0.05, long))
		p.Transparency = 1 - dark * mix(0.62, 0.45, u)
		Stage.move(
			p,
			(
				if n
					then CFrame.fromMatrix(at + n * (i * 0.05), n:Cross(Vector3.zAxis).Unit, n)
					else CFrame.new(at.X, 0.10 + i * 0.012, at.Z)
			)
				* CFrame.Angles(0, yaw, 0)
				* CFrame.new(sway, 0, (u - 0.35) * size * 1.5)
		)
	end
end

-- ---- light under the water ----
function Props.lamp(at: Vector3, tint: Color3, glow: number, wide: number, up: number, t: number)
	local on = glow > 0.02
	for i, p in lamp do
		if on then
			local r = wide * mix(2.6, 0.7, (i - 1) / 3)
			Stage.scale(p, Vector3.new(r * 2, 0.05, r * 2))
			p.Color = Stage.neon(tint)
			p.Transparency = 1 - clamp01(glow) * mix(0.16, 0.6, (i - 1) / 3)
			Stage.move(p, CFrame.new(at.X, 0.12 + i * 0.015, at.Z))
		else
			p.Transparency = 1
		end
	end
	lampLight.Color, lampLight.Brightness = tint, if on then 2 * glow else 0
	for i, q in shafts do
		q.beam.Enabled = on
		if on then
			local lean = (i - 3.5) * 0.17 + 0.05 * math.sin(t * 1.3 + i)
			local across = (Stage.eye - at):Cross(Vector3.yAxis)
			across = if across.Magnitude > 0.1 then across.Unit else Vector3.xAxis
			local high = up * (0.7 + 0.5 * rand(i * 3))
			put(q.a, at + across * lean * 2 + Vector3.new(0, 0.1, 0))
			put(q.b, at + across * lean * high * 0.9 + Vector3.new(0, high, 0))
			q.beam.Width0, q.beam.Width1 = wide * 0.28, wide * 0.7
			q.beam.Color = ColorSequence.new(tint)
			local shown = clamp01(glow * 0.6 * (0.6 + 0.4 * math.sin(t * (3 + i * 0.7) + i * 2)))
			q.beam.Transparency = NumberSequence.new(1 - shown * 0.8, 1)
		end
	end
end

-- The sea lifting before the leap. near: 0 to 1.
function Props.dome(at: Vector3, near: number, tint: Color3)
	if near < 0.01 then
		Stage.hide(dome)
		return
	end
	local w, h = 4 + 6.8 * near, 0.4 + 6 * near * near
	Stage.scale(dome, Vector3.new(w, h, w))
	dome.Color = Color3.fromHex("17b4d8"):Lerp(tint, 0.35)
	Stage.move(dome, CFrame.new(at.X, -0.4, at.Z))
end

-- ---- time stands still: a ball of water on a twisting spout ----
local ORB_AWAY = true
local SPOT, SPOT2 = Vector3.new(2.3, 1.3, 0.4), Vector3.new(0.8, 0.5, 0.3)
function Props.orb(at: Vector3?, u: number, tint: Color3, eye: Vector3, t: number)
	if not at then
		if not ORB_AWAY then
			ORB_AWAY = true
			orbOutline.Enabled = false
			for _, list in { orb, spout, { orbCore, night } } do
				for _, p in list do
					Stage.hide(p)
				end
			end
			for _, list in ribbons do
				for _, p in list do
					Stage.hide(p)
				end
			end
		end
		return
	end
	if ORB_AWAY then
		ORB_AWAY = false
		orbOutline.Enabled = true
	end
	local beat = math.abs(math.sin(u * math.pi * 3)) ^ 6
	local size = (0.55 + 0.45 * pop(u, 0.12))
		* (1 + 0.05 * beat - 0.10 * ease(0.62, 0.82, u) + 0.30 * ease(0.86, 1, u))
	local r = 3.3 * size
	local shaky = Vector3.new(math.sin(t * 60), math.sin(t * 73), 0) * 0.12 * ease(0.6, 1, u)
	local mid = at + shaky
	local face = CFrame.lookAt(mid, eye) -- -Z to the camera
	Stage.scale(orb[1], Vector3.one * r * 2)
	Stage.move(orb[1], CFrame.new(mid))
	Stage.scale(orbCore, Vector3.one * r * 2.01)
	orbCore.Color = Stage.neon(tint)
	orbCore.Transparency = mix(0.92, 0.35, ease(0.05, 0.95, u))
	Stage.move(orbCore, CFrame.new(mid))
	-- two bright spots that lie flat on the ball
	for i, spot in { Vector3.new(1.05, 1.5, -2.65), Vector3.new(1.75, 0.55, -2.7) } do
		local on = spot.Unit * 3.28 * size
		Stage.scale(orb[i + 1], (if i == 1 then SPOT else SPOT2) * size)
		Stage.move(orb[i + 1], face * CFrame.lookAt(on, on * 2) * CFrame.Angles(0, 0, 0.5))
	end
	for i, p in spout do
		local v = (i - 1) / (#spout - 1)
		local w = u * 5 + v * 7
		Stage.move(
			p,
			CFrame.new(
				at.X + 0.35 * math.sin(w) * (1 - v * 0.5),
				at.Y + mix(-15, -2.2, v) * size,
				at.Z + 0.35 * math.cos(w)
			) * UPRIGHT
		)
	end
	for n, list in ribbons do
		for j, p in list do
			local v = (j - 0.5) / #list
			local w = n * 2.1 + v * 4.6 + u * 2.4
			local d = (4.2 + 0.5 * n + 1.2 * v) * size
			Stage.move(
				p,
				CFrame.new(
					at.X + math.cos(w) * d,
					at.Y + (mix(-4.2, 2.6, v) + 0.7 * n - 0.4) * size,
					at.Z + math.sin(w) * d
				)
			)
		end
	end
	local sight = (at - eye).Unit
	night.Color = Color3.fromRGB(8, 34, 92):Lerp(tint, 0.10 + 0.22 * u * u)
	Stage.move(night, CFrame.lookAt(at + sight * 55, eye))
	-- drops hang where they were thrown, drifting outward very slowly
	for j = 1, 110 do
		local y = 1 - 2 * rand(j * 3 + 1)
		local w = rand(j * 7) * 6.28
		local c = math.sqrt(1 - y * y)
		local d = 4.6 + 9 * rand(j * 11) ^ 1.5 + 1.2 * u
		Stage.puff(
			at.X + math.cos(w) * c * d,
			at.Y + y * d * 0.9,
			at.Z + math.sin(w) * c * d,
			0.08 + 0.36 * rand(j * 5) ^ 3
		)
	end
end

-- ---- light behind the catch ----
-- beams: how much of the rays is seen, if not as much as of the glow.
function Props.rays(
	at: Vector3?,
	size: number,
	tint: Color3,
	shown: number,
	t: number,
	beams: number?
)
	for name, q in rayGui do
		q.board.Enabled = at ~= nil and shown > 0.01
		if at then
			local s = if name == "fx-rays" then size * 1.7 else size
			q.board.Size = UDim2.fromScale(s, s)
			q.image.ImageColor3 = WHITE:Lerp(tint, 0.45)
			q.image.ImageTransparency = 1
				- (if name == "fx-rays" then beams or shown * 0.6 else shown * 0.8)
			q.image.Rotation = if name == "fx-rays" then t * 14 else 0
		end
	end
	if at then
		put(rayPin, at)
	end
end

function Props.star(i: number, at: Vector3?, size: number)
	local q = stars[i]
	if not q then
		return
	end
	q.board.Enabled = at ~= nil and size > 0.03
	if at then
		put(q.pin, at)
		q.board.Size = UDim2.fromScale(size, size)
	end
end
Props.STARS = 18

-- Planks of a broken crate, `a` seconds ago. nil puts them away.
function Props.planks(at: Vector3?, a: number)
	for i, m in planks do
		local y = if at then at.Y + (9 + 9 * rand(i * 5)) * a - 17 * a * a else -9
		if not at or a > 1.4 or y < -1 then
			Stage.hide(m)
			continue
		end
		local w, v = rand(i) * 6.28, 6 + 9 * rand(i * 3)
		Stage.move(
			m,
			CFrame.new(at.X + math.cos(w) * v * a, y, at.Z + math.sin(w) * v * a - 14 * a)
				* CFrame.Angles(a * 9 * rand(i * 7), w, a * 11 * rand(i * 9))
		)
	end
end

-- Puts every prop away.
function Props.clear()
	if not built then
		return
	end
	Props.board(nil)
	Props.hideRod()
	Props.bobber(nil)
	Props.line(nil, Vector3.zero, 0)
	for i = 1, #trails do
		Props.wake(i, nil)
	end
	Props.smudge(nil, 0, 1, 0, 0)
	Props.lamp(Vector3.zero, WHITE, 0, 1, 1, 0)
	Props.dome(Vector3.zero, 0, WHITE)
	Props.orb(nil, 0, WHITE, Vector3.zero, 0)
	Props.rays(nil, 1, WHITE, 0, 0)
	for i = 1, Props.STARS do
		Props.star(i, nil, 0)
	end
	Props.planks(nil, 0)
end

return Props
