--!strict
--!native
-- The sea as in the approved mockup: clean flat blue with a soft web of light that drifts and breathes.
-- Local to each player and laid just over the terrain's water, which stays for swimming. The web is drawn
-- by the game itself into a picture that repeats (AssetService:CreateEditableImage), so nothing is
-- uploaded. Where that is not allowed the sea is the plain blue: published games need "Mesh / Image APIs"
-- switched on in the Creator Dashboard. Near the camera the web is stacked in three squares, so it fades
-- out with distance instead of ending at a line.

local AssetService = game:GetService("AssetService")
local RunService = game:GetService("RunService")

local LEVEL = 0.05 -- just above the terrain's water, below the lowest dock plank
local FAR, PLATE = 4096, 2048
local COLOR = Color3.fromRGB(12, 168, 208)
local PIXELS, CELLS, FRAMES, PERIOD = 256, 14, 40, 7.85
local TILE = CELLS / 0.27 -- studs one picture covers
local PATCHES = { { 3, 0.35 }, { 6, 0.45 }, { 10, 0.6 } } -- how many pictures across, how see-through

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

-- One moment of the web. It repeats at its edges and, after FRAMES of them, in time.
local function web(frame: number): buffer
	local out = buffer.create(PIXELS * PIXELS * 4)
	local px: { number }, py: { number } = {}, {}
	for j = 0, CELLS - 1 do
		for i = 0, CELLS - 1 do
			local w = frame / FRAMES * 2 * math.pi
			table.insert(px, 0.5 + 0.42 * math.sin(w + 6.28 * hash(i, j, 0)))
			table.insert(py, 0.5 + 0.42 * math.sin(w + 6.28 * hash(i, j, 5)))
		end
	end
	for y = 0, PIXELS - 1 do
		for x = 0, PIXELS - 1 do
			-- bent a little, so the lines curve and swell instead of making straight-sided cells
			local across, down = x / PIXELS * 7, y / PIXELS * 7
			local u = x / PIXELS * CELLS + 1.5 * noise(across, down, 7, 11)
			local v = y / PIXELS * CELLS + 1.5 * noise(across, down, 7, 12)
			local i, j = math.floor(u), math.floor(v)
			local a, b = 9, 9
			for dj = -1, 1 do
				local row = ((j + dj) % CELLS) * CELLS
				for di = -1, 1 do
					local n = row + (i + di) % CELLS + 1
					local dx, dy = i + di + px[n] - u, j + dj + py[n] - v
					local d = dx * dx + dy * dy
					if d < a then
						a, b = d, a
					elseif d < b then
						b = d
					end
				end
			end
			local e = math.sqrt(b) - math.sqrt(a)
			local lit = 0.25 + 0.75 * step(0.30, 0.75, noise(across * 5 / 7, down * 5 / 7, 5, 3))
			local light = 0.62 * (1 - step(0.01, 0.12, e)) * lit
				+ 0.20 * (1 - step(0, 0.40, e)) * (0.35 + 0.65 * lit)
			buffer.writeu32(
				out,
				(y * PIXELS + x) * 4,
				-- alpha, blue, green, red
				bit32.lshift(math.floor(math.min(1, light) * 255), 24) + 0xfff8c8
			)
		end
		if y % 32 == 31 then
			task.wait() -- a little each frame, so joining does not stutter
		end
	end
	return out
end

function Water.start()
	local folder = Instance.new("Folder")
	folder.Name = "SeaSurface"
	for x = -FAR + PLATE / 2, FAR - PLATE / 2, PLATE do
		for z = -FAR + PLATE / 2, FAR - PLATE / 2, PLATE do
			plate(Vector3.new(PLATE, 0.05, PLATE), Vector3.new(x, LEVEL - 0.025, z), folder)
		end
	end
	folder.Parent = workspace
	pcall(function()
		workspace.Terrain.WaterWaveSize = 0 -- no wave may poke through
	end)

	local ok, image = pcall(function()
		return AssetService:CreateEditableImage({ Size = Vector2.new(PIXELS, PIXELS) }) :: any
	end)
	if not ok or not image then
		warn("[Water] no picture for the web of light, plain sea instead:", image)
		return
	end
	local patches: { { part: Part, texture: Texture } } = {}
	local shown, why = pcall(function()
		for i, q in PATCHES do
			local wide = q[1] * TILE
			local p = plate(Vector3.new(wide, 0.05, wide), Vector3.new(0, LEVEL, 0), folder)
			p.Name = "Web"
			p.Transparency = 1
			local texture = Instance.new("Texture") :: any
			texture.Face = Enum.NormalId.Top
			texture.StudsPerTileU, texture.StudsPerTileV = TILE, TILE
			texture.Transparency = q[2]
			texture.ZIndex = i
			texture.ColorMapContent = (Content :: any).fromObject(image)
			texture.Parent = p
			table.insert(patches, { part = p, texture = texture })
		end
	end)
	if not shown then
		warn("[Water] the web of light can't be shown:", why)
		return
	end

	local frames: { buffer } = {}
	local size = Vector2.new(PIXELS, PIXELS)
	local last = -1
	RunService.RenderStepped:Connect(function()
		local camera = workspace.CurrentCamera
		if not camera then
			return
		end
		local t = os.clock()
		local at = camera.CFrame.Position
		local ahead = camera.CFrame.LookVector * Vector3.new(1, 0, 1)
		for i, q in patches do
			-- in whole pictures, so the web stays where it is while the square follows the camera
			local lead = at + ahead * PATCHES[i][1] * TILE * 0.3
			q.part.Position = Vector3.new(
				math.round(lead.X / TILE) * TILE,
				LEVEL + i * 0.012,
				math.round(lead.Z / TILE) * TILE
			)
			q.texture.OffsetStudsU, q.texture.OffsetStudsV = (t * 0.9) % TILE, (t * 0.6) % TILE
		end
		if #frames == FRAMES then
			local n = math.floor(t / PERIOD * FRAMES) % FRAMES
			if n ~= last then
				last = n
				image:WritePixelsBuffer(Vector2.zero, size, frames[n + 1])
			end
		end
	end)
	for i = 1, FRAMES do
		frames[i] = web(i - 1)
		if i == 1 then
			image:WritePixelsBuffer(Vector2.zero, size, frames[1])
		end
	end
end

return Water
