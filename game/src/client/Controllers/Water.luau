--!strict
--!native
-- The sea of the approved film (Sea/), and below it the flat one from before, for a place where that cannot
-- run: it needs "Allow Mesh / Image APIs" in the experience's settings. FILM = false goes back to it.
--
-- The flat one, as in the first approved mockup: clean flat blue with a soft web of light that drifts.
-- Local to each player and laid just over the terrain's water, which stays for swimming. The web is drawn
-- as curves (Path2D) on one square of screen that lies on the sea and follows the camera, so nothing is
-- uploaded and no permission is needed. It was an EditableImage first (2026-12-27): with "Mesh / Image
-- APIs" off in the Creator Dashboard Roblox hands out a picture that shows as a magenta checkerboard.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local CastZone = require(ReplicatedStorage.Shared.CastZone)
local Sea = require(script.Parent.Parent.Sea)
local Smooth = require(script.Parent.Smooth)

-- Just above the terrain's water. Not higher: the ride lays its pools, fish shadow and wakes from 0.10 up,
-- and a higher sea hides them.
local LEVEL = 0.05
-- Thin, so the underside stays clear of the terrain's water at 0: at 0.05 the two met and flickered in
-- dark stripes, seen from below.
local THICK = 0.01
local FAR, PLATE = 4096, 2048
local COLOR = Color3.fromRGB(12, 142, 186)
local LINE, SOFT = Color3.fromRGB(170, 250, 255), Color3.fromRGB(40, 215, 240)
local CELLS, ACROSS, NEAR = 10, 5, 3 -- cells in one tile, tiles across, tiles across with the soft glow
local TILE = CELLS / 0.27 -- studs one tile covers
local PIXELS = 20 -- per stud
local BLOCKS = 10 -- the web is hidden in this many blocks across where they are off the screen
local REACH = 10 -- studs a curve may stick out of its block
-- One tile of the same web as an uploaded picture (tools/world/sheet_web.py). With it the web is a few draw
-- calls instead of about 1800. Empty: drawn with curves.
local PICTURE = "rbxassetid://73614315394630"
local PICTURE_SIZE, PARTS = 1024, 4 -- pixels across; each tile is laid in this many pieces across, to fade

local FILM = true

local Water = {}

local function plate(size: Vector3, at: Vector3, parent: Instance): Part
	local p = Instance.new("Part")
	p.Name = "Sea"
	p.Anchored = true
	p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = false, false, false, false
	p.Material = Enum.Material.SmoothPlastic
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Color = COLOR
	p.Size = size
	p.Position = at
	p.Parent = parent
	return p
end

local function hash(x: number, y: number, k: number): number
	local s = math.sin(x * 127.1 + y * 311.7 + k * 74.7) * 43758.5453
	return s - math.floor(s)
end

local function step(a: number, b: number, x: number): number
	local u = math.clamp((x - a) / (b - a), 0, 1)
	return u * u * (3 - 2 * u)
end

-- Smooth noise that repeats after `n` cells.
local function noise(x: number, y: number, n: number, k: number): number
	local i, j = math.floor(x), math.floor(y)
	local u, v = step(0, 1, x - i), step(0, 1, y - j)
	local a, b = hash(i % n, j % n, k), hash((i + 1) % n, j % n, k)
	local c, d = hash(i % n, (j + 1) % n, k), hash((i + 1) % n, (j + 1) % n, k)
	return (a + (b - a) * u) * (1 - v) + (c + (d - c) * u) * v
end

-- The web, cut into one curve per cell: the edges of the cell that its neighbours further on don't draw.
-- It repeats every CELLS. In studs from the tile's corner, with how brightly it is lit.
type Curve = { points: { Vector2 }, light: number }
local function web(): { Curve }
	local function seed(i: number, j: number): Vector2
		local a, b = i % CELLS, j % CELLS
		return Vector2.new(i + 0.12 + 0.76 * hash(a, b, 0), j + 0.12 + 0.76 * hash(a, b, 5))
	end
	-- bent a little, so the lines curve and swell instead of making straight-sided cells
	local function bent(p: Vector2): Vector2
		local u, v = p.X * 5 / CELLS, p.Y * 5 / CELLS
		return (p + Vector2.new(noise(u, v, 5, 11), noise(u, v, 5, 12)) * 1.4) / 0.27
	end
	local out: { Curve } = {}
	for j = 0, CELLS - 1 do
		for i = 0, CELLS - 1 do
			local me = seed(i, j)
			type Corner = { at: Vector2, mine: boolean } -- mine: this cell draws the edge that starts here
			local cell: { Corner } = {
				{ at = me + Vector2.new(-3, -3), mine = false },
				{ at = me + Vector2.new(3, -3), mine = false },
				{ at = me + Vector2.new(3, 3), mine = false },
				{ at = me + Vector2.new(-3, 3), mine = false },
			}
			for dj = -2, 2 do
				for di = -2, 2 do
					if di == 0 and dj == 0 then
						continue
					end
					local other = seed(i + di, j + dj)
					local way, middle = other - me, (other + me) / 2
					local cut: { Corner } = {}
					for n, a in cell do
						local b = cell[n % #cell + 1]
						local da, db = (a.at - middle):Dot(way), (b.at - middle):Dot(way)
						if da <= 0 then
							table.insert(cut, a)
						end
						if (da <= 0) ~= (db <= 0) then
							local at = a.at:Lerp(b.at, da / (da - db))
							local mine = if da <= 0 then dj > 0 or (dj == 0 and di > 0) else a.mine
							table.insert(cut, { at = at, mine = mine })
						end
					end
					cell = cut
				end
			end
			-- its own edges follow each other: start at the first one after an edge that is not
			local first = 1
			for n, a in cell do
				if a.mine and not cell[(n - 2) % #cell + 1].mine then
					first = n
				end
			end
			local points: { Vector2 } = {}
			for n = 0, #cell - 1 do
				local a, b = cell[(first + n - 1) % #cell + 1], cell[(first + n) % #cell + 1]
				if not a.mine then
					break
				end
				for q = 0, 3 do
					table.insert(points, bent(a.at:Lerp(b.at, q / 4)))
				end
				if not b.mine then
					table.insert(points, bent(b.at))
				end
			end
			if #points > 1 then
				local lit = step(0.25, 0.75, noise(i * 0.5, j * 0.5, CELLS / 2, 3))
				table.insert(out, { points = points, light = lit })
			end
		end
	end
	return out
end

-- The same curve without the points that hardly bend it: `off` is how many studs it may move. The points are
-- what the web costs each frame, not its number of strokes: 28448 of them took 8.5 ms, 10587 take 3.4, and
-- the same lines joined into 456 long strokes 6.5 (Studio on a laptop, 2026-12-28).
local function plain(points: { Vector2 }, off: number): { Vector2 }
	local out = { points[1] }
	local function split(i: number, j: number)
		local a, b = points[i], points[j]
		local along = b - a
		local most, at = off, nil
		for n = i + 1, j - 1 do
			local p = points[n] - a
			local t = math.clamp(p:Dot(along) / math.max(along:Dot(along), 1e-6), 0, 1)
			local far = (p - along * t).Magnitude
			if far > most then
				most, at = far, n
			end
		end
		if at then
			split(i, at)
			split(at, j)
		else
			table.insert(out, b)
		end
	end
	split(1, #points)
	return out
end

local function draw(
	curve: Curve,
	corner: Vector2,
	wide: number,
	color: Color3,
	seen: number,
	off: number
): Path2D
	local path = Instance.new("Path2D")
	path.Thickness = wide * PIXELS
	path.Color3 = color
	local points = {}
	for _, p in plain(curve.points, off) do
		local at = (corner + p) * PIXELS
		table.insert(points, Path2DControlPoint.new(UDim2.fromOffset(at.X, at.Y)))
	end
	path:SetControlPoints(points)
	local fade = Instance.new("UIGradient")
	fade.Transparency = NumberSequence.new(1 - seen)
	fade.Parent = path
	return path
end

-- The web from the picture: small squares that each show their piece of it, paler towards the rim.
local function lay(gui: SurfaceGui, wide: number)
	local many = ACROSS * PARTS
	local piece = PICTURE_SIZE / PARTS
	local middle = Vector2.new(many, many) / 2
	for y = 0, many - 1 do
		for x = 0, many - 1 do
			local away = (Vector2.new(x + 0.5, y + 0.5) - middle).Magnitude * wide / many
			local seen = 1 - step(wide * 0.25, wide * 0.5, away)
			if seen < 0.02 then
				continue
			end
			local image = Instance.new("ImageLabel")
			image.BackgroundTransparency = 1
			image.BorderSizePixel = 0
			image.Image = PICTURE
			image.ImageRectOffset = Vector2.new(x % PARTS, y % PARTS) * piece
			image.ImageRectSize = Vector2.new(piece, piece)
			image.ImageTransparency = 1 - seen
			image.Position = UDim2.fromScale(x / many, y / many)
			image.Size = UDim2.fromScale(1 / many, 1 / many)
			image.Parent = gui
		end
	end
end

-- Out to sea from the player's own dock, so that the sun stands where the film has it.
local function ownLane()
	local player = Players.LocalPlayer :: Player
	local plot = player:GetAttribute("Plot")
	for _, zone in CollectionService:GetTagged(CastZone.TAG) do
		if plot and zone:IsA("BasePart") and zone:GetAttribute("Index") == plot then
			Sea.setLane(CFrame.lookAt(Vector3.zero, zone.Position * Vector3.new(1, 0, 1)))
		end
	end
end

-- The sea saves work as soon as this device is slow, and turns into the light one when that was not enough.
local function follow()
	while true do
		Sea.save(Smooth.level)
		if Smooth.level == 2 then
			Sea.lighter()
		end
		task.wait(1)
	end
end

local flat: () -> ()

function Water.start()
	if FILM then
		local ok, why = pcall(Sea.start, Smooth.small) -- phones and tablets get the light sea at once
		if ok then
			task.spawn(follow)
			ownLane()
			local player = Players.LocalPlayer :: Player
			player:GetAttributeChangedSignal("Plot"):Connect(ownLane)
			CollectionService:GetInstanceAddedSignal(CastZone.TAG):Connect(ownLane)
			return
		end
		warn("[sea] the film's sea cannot run here, using the flat one:", why)
	end
	flat()
end

function flat()
	local folder = Instance.new("Folder")
	folder.Name = "SeaSurface"
	for x = -FAR + PLATE / 2, FAR - PLATE / 2, PLATE do
		for z = -FAR + PLATE / 2, FAR - PLATE / 2, PLATE do
			-- a little too large: where two only touch, a hairline shows
			plate(
				Vector3.new(PLATE + 2, THICK, PLATE + 2),
				Vector3.new(x, LEVEL - THICK / 2, z),
				folder
			)
		end
	end
	folder.Parent = workspace
	pcall(function()
		workspace.Terrain.WaterWaveSize = 0 -- no wave may poke through
	end)

	local wide = ACROSS * TILE
	local square = plate(Vector3.new(wide, 0.05, wide), Vector3.new(0, LEVEL, 0), folder)
	square.Name = "Web"
	square.Transparency = 1
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Top
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = PIXELS
	gui.LightInfluence = 0
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Active = false
	gui.Parent = square
	-- under each block: the soft glow and, on top of all glows, the lines
	type Block = {
		at: Vector3,
		glow: Frame,
		line: Frame,
		on: boolean,
		glows: boolean,
		edge: boolean, -- near the rim, where the web fades out anyway
	}
	local blocks: { Block } = {}
	local side = wide / BLOCKS
	local function sheet(order: number): Frame
		local f = Instance.new("Frame")
		f.BackgroundTransparency = 1
		f.Size = UDim2.fromScale(1, 1)
		f.ZIndex = order
		f.Parent = gui
		return f
	end
	local curved = PICTURE == ""
	if not curved then
		lay(gui, wide)
	end
	for y = 0, if curved then BLOCKS - 1 else -1 do
		for x = 0, BLOCKS - 1 do
			-- on a Top face the sheet's x runs towards -Z and its y towards X
			local at = Vector3.new((y + 0.5) * side - wide / 2, 0, wide / 2 - (x + 0.5) * side)
			table.insert(blocks, {
				at = at,
				glow = sheet(1),
				line = sheet(2),
				on = true,
				glows = true,
				edge = at.Magnitude > wide * 0.36,
			})
		end
	end
	local around = side * 0.71 + REACH

	RunService.RenderStepped:Connect(function()
		local camera = workspace.CurrentCamera
		if not camera then
			return
		end
		-- in whole tiles, so the web stays where it is while the square follows the camera
		local t = os.clock()
		local drift = Vector3.new((t * 0.9) % TILE, 0, (t * 0.6) % TILE)
		local look = camera.CFrame.LookVector * Vector3.new(1, 0, 1)
		local at = camera.CFrame.Position + look * wide * 0.25 - drift
		square.Position = Vector3.new(
			math.round(at.X / TILE) * TILE + drift.X,
			LEVEL + 0.02,
			math.round(at.Z / TILE) * TILE + drift.Z
		)
		local tall = math.tan(math.rad(camera.FieldOfView / 2))
		local broad = tall * camera.ViewportSize.X / math.max(camera.ViewportSize.Y, 1)
		local overX, overY =
			around * math.sqrt(1 + broad * broad), around * math.sqrt(1 + tall * tall)
		for _, b in blocks do
			local p = camera.CFrame:PointToObjectSpace(square.Position + b.at)
			local on = -p.Z > -around
				and math.abs(p.X) < -p.Z * broad + overX
				and math.abs(p.Y) < -p.Z * tall + overY
			-- a device that cannot keep up goes without the soft glow, then without the faint rim
			on = on and not (b.edge and Smooth.level >= 2)
			local glows = on and Smooth.level == 0
			if on ~= b.on then
				b.on = on
				b.line.Visible = on
			end
			if glows ~= b.glows then
				b.glows = glows
				b.glow.Visible = glows
			end
		end
	end)

	if not curved then
		return
	end
	local curves = web()
	local middle = Vector2.new(wide, wide) / 2
	for y = 0, ACROSS - 1 do
		for x = 0, ACROSS - 1 do
			local corner = Vector2.new(x, y) * TILE
			for _, c in curves do
				local away = ((corner + c.points[1]) - middle).Magnitude
				local seen = (0.25 + 0.75 * c.light) * (1 - step(wide * 0.25, wide * 0.5, away))
				if seen < 0.02 then
					continue
				end
				local start = (corner + c.points[1]) / side
				local column = math.clamp(math.floor(start.X), 0, BLOCKS - 1)
				local block =
					blocks[math.clamp(math.floor(start.Y), 0, BLOCKS - 1) * BLOCKS + column + 1]
				local glow = seen * (1 - step(0, NEAR * TILE / 2, away))
				if glow > 0.05 then
					draw(c, corner, 0.8, SOFT, glow * 0.22, 0.12).Parent = block.glow
				end
				local line = draw(c, corner, 0.2, LINE, seen * 0.55, 0.05 + 0.15 * away / wide)
				line.Parent = block.line
			end
			task.wait() -- a little each frame, so joining does not stutter
		end
	end
end

return Water
