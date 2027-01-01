--!strict
--!native
-- What the ride is drawn with: spray, splashes, rings on the water, and helpers to build small things.
-- Everything is placed in the lane's own space: -Z straight out to sea, +X to the right, Y up from the
-- water, zero in the middle of the map. Nothing here is uploaded and nothing collides.
--
-- Spray is a fixed set of white balls in a few sizes. They are only moved, never resized, all in one call
-- a frame, so a big splash costs about the same as a small one.

local Smooth = require(script.Parent.Parent.Controllers.Smooth)
local Num = require(script.Parent.Num)
local ease, rand = Num.ease, Num.rand

local AWAY = CFrame.new(0, -300, 0)
local BALLS =
	{ { 0.07, 150 }, { 0.13, 190 }, { 0.24, 110 }, { 0.40, 80 }, { 0.68, 40 }, { 1.25, 24 } } -- radius, how many
local SHARE = { 1, 0.7, 0.45 } -- of each size of drop, by Smooth.level
local NEAR = 0.011 -- the biggest a drop may look: its radius for each stud from the camera
local RINGS = 14
local SOFT, FLUFF = 0.05, 1.9 -- from this radius a drop is a soft puff, drawn this much wider: its edge fades out

local Stage = {}

Stage.frame = CFrame.identity
Stage.eye = Vector3.zero -- the camera, in the lane's space

local folder: Folder? = nil
local base: Part -- things that need a part to hang on
type Balls = { radius: number, parts: { BasePart }, used: number, last: number }
local balls: { Balls } = {}
local soft = false
local rings: { CylinderHandleAdornment } = {}
local ringN = 0
local away: { [BasePart]: boolean } = setmetatable({}, { __mode = "k" }) :: any -- put out of sight and still there: no need to move it again
local share = 1
Stage.share = 1 -- how much of the spray this device gets, for the emitters
local moveParts: { BasePart }, moveTo: { CFrame } = {}, {}

function Stage.make(class: string, props: { [string]: any }): any
	local inst = Instance.new(class) :: any
	for k, v in props do
		if k ~= "Parent" then
			inst[k] = v
		end
	end
	inst.Parent = props.Parent
	return inst
end
local make = Stage.make

function Stage.part(props: { [string]: any }): Part
	local p = make("Part", {
		Anchored = true,
		CanCollide = false,
		CanQuery = false,
		CanTouch = false,
		CastShadow = false,
		Material = Enum.Material.SmoothPlastic,
		TopSurface = Enum.SurfaceType.Smooth,
		BottomSurface = Enum.SurfaceType.Smooth,
		CFrame = AWAY,
	})
	for k, v in props do
		if k ~= "Parent" then
			p[k] = v
		end
	end
	p.Parent = props.Parent or folder
	return p
end

-- The colour to give a Neon part so that it looks like `c`: Neon pushes every colour towards its extremes
-- (gold turns lemon, purple turns pink). Measured from screenshots in Studio.
function Stage.neon(c: Color3): Color3
	local function f(v: number): number
		return 0.13 + 0.51 * v ^ 1.6
	end
	return Color3.new(f(c.R), f(c.G), f(c.B))
end

-- A smooth oval of any width, height and length.
function Stage.oval(size: Vector3, color: Color3, props: { [string]: any }?): Part
	local p = Stage.part({ Size = size, Color = color })
	make("SpecialMesh", { MeshType = Enum.MeshType.Sphere, Parent = p })
	for k, v in props or {} do
		(p :: any)[k] = v
	end
	return p
end

function Stage.folder(): Folder
	return folder :: Folder
end
function Stage.base(): Part
	return base
end

-- Builds the pool the first time. Between rides it stays, out of sight.
function Stage.open(frame: CFrame)
	Stage.frame = frame
	local f = folder
	if f and f.Parent then
		base.CFrame = frame
		return
	end
	f = make("Folder", { Name = "RideStage", Parent = workspace })
	folder = f
	base = Stage.part({ Name = "Base", Size = Vector3.one, Transparency = 1, CFrame = frame })
	balls, rings, soft = {}, {}, false
	table.clear(away)
	for _, q in BALLS do
		local set = { radius = q[1], parts = {} :: { BasePart }, used = 0, last = 0 }
		for i = 1, q[2] do
			set.parts[i] = Stage.part({
				Name = "Spray",
				Shape = Enum.PartType.Ball,
				Size = Vector3.one * q[1] * 2,
				Color = Color3.fromRGB(236, 248, 255),
				Material = Enum.Material.Neon, -- flat white, no shine
			})
		end
		table.insert(balls, set)
	end
	for i = 1, RINGS do
		rings[i] = make("CylinderHandleAdornment", {
			Adornee = base,
			Height = 0.04,
			Color3 = Color3.new(1, 1, 1),
			Visible = false,
			Parent = base,
		})
	end
end

-- With the sea's picture of a puff the larger drops turn from hard balls into soft spray, as in the film.
function Stage.soften(puff: Content)
	if soft then
		return
	end
	soft = true
	for _, set in balls do
		local clear = math.clamp(0.45 - 0.25 * set.radius, 0, 1) -- the film's: small drops are the clearest
		if set.radius < SOFT then
			for _, p in set.parts do
				p.Transparency = clear + 0.25 -- a ball has no soft edge
			end
			continue
		end
		for i, p in set.parts do
			p.Transparency = 1
			local wide = 2 * set.radius * FLUFF
			local gui = make("BillboardGui", {
				Adornee = p,
				LightInfluence = 0,
				Size = UDim2.fromScale(wide, wide),
				Parent = p,
			})
			make("ImageLabel", {
				BackgroundTransparency = 1,
				Size = UDim2.fromScale(1, 1),
				ImageContent = puff,
				ImageColor3 = Color3.fromRGB(240, 246, 252),
				ImageTransparency = clear,
				Rotation = i * 67 % 360,
				Parent = gui,
			})
		end
	end
end

function Stage.at(v: Vector3): Vector3
	return Stage.frame * v
end
function Stage.cf(cf: CFrame): CFrame
	return Stage.frame * cf
end

-- Queue a part for this frame's one big move.
function Stage.move(p: BasePart, cf: CFrame)
	away[p] = nil
	table.insert(moveParts, p)
	table.insert(moveTo, Stage.frame * cf)
end
function Stage.hide(p: BasePart)
	if away[p] then
		return
	end
	away[p] = true
	table.insert(moveParts, p)
	table.insert(moveTo, AWAY)
end

-- Resizes a part, but only when the change can be seen: resizing costs far more than moving.
function Stage.scale(p: BasePart, size: Vector3)
	if (p.Size - size).Magnitude > 0.02 * size.Magnitude then
		p.Size = size
	end
end

function Stage.begin(eye: Vector3)
	share = SHARE[Smooth.level + 1]
	Stage.share = share
	Stage.eye = eye
	ringN = 0
	for _, set in balls do
		set.used = 0
	end
end

function Stage.puff(x: number, y: number, z: number, s: number)
	local eye = Stage.eye
	local d = Vector3.new(x - eye.X, y - eye.Y, z - eye.Z).Magnitude
	s = math.min(s, d * NEAR) * ease(2, 6, d) -- near ones stay drops, not balls
	if s < 0.045 then
		return
	end
	for i, set in balls do
		if s <= set.radius * 1.35 or i == #balls then
			if set.used < #set.parts * share then
				set.used += 1
				Stage.move(set.parts[set.used], CFrame.new(x, y, z))
			end
			return
		end
	end
end
local puff = Stage.puff

-- A crown of water thrown up at `at`, `a` seconds ago.
function Stage.splash(at: Vector3, a: number, big: number, seed: number, n: number)
	if a < 0 or a > 1.7 then
		return
	end
	local root = math.sqrt(big)
	for i = 0, n - 1 do
		local w = rand(i + seed) * 6.28
		local out = (2 + 7 * rand(i * 3 + seed)) * root
		local up = (7 + 13 * rand(i * 7 + seed)) * root * (if i % 3 == 0 then 1.35 else 1)
		local y = up * a - 15 * a * a
		if y > -0.4 then
			local d = out * a + 0.5 * big
			puff(
				at.X + math.cos(w) * d,
				at.Y + y,
				at.Z + math.sin(w) * d,
				big ^ 0.55
					* (0.09 + 0.24 * rand(i * 5 + seed) ^ 2.2)
					* math.min(1, a * 9)
					* (1 - ease(0.6, 1.6, a))
			)
		end
	end
end

-- A flat ring on the water. a: how strong, 0 to 1.
function Stage.ring(at: Vector3, r: number, a: number, color: Color3?)
	if a <= 0.01 or r <= 0 or ringN >= #rings then
		return
	end
	ringN += 1
	local q = rings[ringN]
	q.CFrame = CFrame.new(at.X, 0.16, at.Z) * CFrame.Angles(math.pi / 2, 0, 0)
	q.Radius, q.InnerRadius = r, r * 0.9
	q.Transparency = 1 - math.min(1, a)
	q.Color3 = color or Color3.new(1, 1, 1)
	q.Visible = true
end

-- Moves everything that was drawn this frame.
function Stage.finish()
	for _, set in balls do
		for i = set.used + 1, set.last do
			Stage.hide(set.parts[i])
		end
		set.last = set.used
	end
	for i = ringN + 1, #rings do
		rings[i].Visible = false
	end
	if #moveParts > 0 then
		workspace:BulkMoveTo(moveParts, moveTo, Enum.BulkMoveMode.FireCFrameChanged)
		table.clear(moveParts)
		table.clear(moveTo)
	end
end

-- Puts everything away.
function Stage.close()
	Stage.begin(Vector3.zero)
	Stage.finish()
end

return Stage
