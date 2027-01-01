--!strict
-- The sea and the sky of the film Kiel approved, for the whole game (Controllers/Water starts it).
--
--   Sea.now()          the sea's clock, for SeaShape
--   Sea.setLane(cf)    which way is out to sea: the player's own lane (Ride/Stage.frame)
--   Sea.start(light)   light: a coarser sea with smaller and fewer pictures, for weak devices
--   Sea.lighter()      from the full sea to the light one while playing, as soon as no catch is running
--   Sea.save(level)    0 to 2, as Controllers/Smooth counts: leaves out more and more, at once, without a rebuild
--   Sea.ride(wave)     every frame of the ride on the big wave; Sea.ride(nil) when it is over
--
-- Local to each player. Nothing is uploaded, but the experience needs "Allow Mesh / Image APIs".

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Pictures = require(script.Pictures)
local SeaShape = require(ReplicatedStorage.Shared.SeaShape)
local Sheet = require(script.Sheet)
local Sky = require(script.Sky)
local Wake = require(script.Wake)

-- Calm and Wave work out their grids when they are loaded, for the full or the light sea. So each time a fresh copy
-- is loaded, and nothing of the old one stays in memory.
local copies: { [string]: ModuleScript } = {}
local function load(name: string): any
	local old = copies[name]
	if old then
		old:Destroy()
	end
	local copy = script:FindFirstChild(name):Clone() :: ModuleScript
	copy.Name = name .. "Now"
	copy.Parent = script
	copies[name] = copy
	return (require :: any)(copy)
end
local Calm: any, Wave: any = nil, nil

export type Ride = Sheet.Ride

local Sea = {}
Sea.ready = false -- the big wave is there too; the calm sea shows some seconds earlier
Sea.light = false -- the light sea is on, or being made
Sea.busy = false -- a catch is running (Ride/Show)
Sea.puff = nil :: Content? -- a soft round puff of spray

Sea.wake = Wake.draw -- the board's white trail: Sea.wake(Sea.lane(), points)

-- Studio only, for tools/studio-tests/sea_cost.luau: the workspace attribute TestSea leaves one thing out, to see
-- what it costs ("still": the sheets, "unsent": moving their meshes, "sink": lowering the map's water).
local STUDIO = RunService:IsStudio()
local function without(what: string): boolean
	return STUDIO and workspace:GetAttribute("TestSea") == what
end

local lane = CFrame.identity
local riding: Ride? = nil

function Sea.now(): number
	return workspace:GetServerTimeNow() % 3600
end

function Sea.lane(): CFrame
	return lane
end

-- w: where and how big the wave is (SeaShape.Wave, and the tube's edges: see Sea/Wave). Its clock must be Sea.now().
function Sea.ride(w: Ride?)
	riding = w
end

function Sea.setLane(cf: CFrame)
	local look = cf.LookVector * Vector3.new(1, 0, 1)
	local flat = CFrame.lookAt(Vector3.zero, if look.Magnitude > 0.01 then look else -Vector3.zAxis)
	if flat.LookVector:Dot(lane.LookVector) < 0.99999 or not Sea.ready then
		lane = flat
		Sky.face(lane)
	end
end

-- The light the sheets' colours were mixed for: bright shade, without a tint. The sun does not reach the water
-- (Sheet.AWAY), so its strength is only for the islands.
local function light()
	Lighting.Brightness, Lighting.ExposureCompensation = 2.2, 0
	Lighting.Ambient, Lighting.OutdoorAmbient =
		Color3.fromRGB(150, 146, 146), Color3.fromRGB(165, 160, 158) -- brighter burns out sand and clothes
	Lighting.EnvironmentDiffuseScale, Lighting.EnvironmentSpecularScale = 0.35, 0.2
	Lighting.ColorShift_Top = Color3.fromRGB(70, 42, 12)
	local tone = Instance.new("ColorGradingEffect") :: any
	tone.TonemapperPreset = Enum.TonemapperPreset.Retro -- keeps whites white
	tone.Parent = Lighting
	local terrain = workspace.Terrain
	terrain.WaterWaveSize, terrain.WaterReflectance, terrain.WaterTransparency = 0, 0, 1 -- stays for swimming
	terrain.WaterColor = Color3.fromRGB(5, 23, 66)
end

-- The map's own water lies flat at 0, and would cover every trough of the swell. So it is lowered, on this
-- player's screen only: a little by the islands, where people swim and the swell stays above -0.7, and to
-- -16 further out, below the trough in front of the big wave (about -13). The map streams in, and its water with
-- it, so the blocks round the camera, and a little ahead of it, are looked at again and again: soon when there was
-- no water yet, after AGAIN seconds when it was low already. Reading blocks costs time, so a few a frame at most.
-- Water that streams out and in again is back at its old height, and a ride does that to dozens of blocks. So one
-- point of many more blocks is looked at every frame (`risen`), and a block whose water is back is lowered at once:
-- a turn in the queue can take a minute, behind all the blocks that have no water. Water never came back beyond PEEK.
local BLOCK, NEAR, FAR, AHEAD, SWIM, AGAIN, PEEK = 64, 576, 1728, 192, 300, 25, 1152
local CHANNELS = { "SolidMaterial", "SolidOccupancy", "LiquidOccupancy" }
-- Whether the water in the middle of a block stands higher than it should. Cheap: one point.
local function risen(x: number, z: number): boolean
	local at = Vector3.new(x + BLOCK / 2, -4, z + BLOCK / 2)
	local cell = (workspace.Terrain :: any):ReadVoxelChannels(
		Region3.new(at, at + Vector3.new(4, 4, 4)),
		4,
		{ "LiquidOccupancy" }
	)
	local most = if Vector3.new(at.X + 2, 0, at.Z + 2).Magnitude < SWIM then 0.8 else 0
	return cell.LiquidOccupancy[1][1][1] > most + 0.02
end
-- Returns whether there was any water.
local function lower(x: number, z: number): boolean
	local terrain = workspace.Terrain :: any
	local region = Region3.new(Vector3.new(x, -20, z), Vector3.new(x + BLOCK, 0, z + BLOCK))
	local water = terrain:ReadVoxelChannels(region, 4, { "LiquidOccupancy" }).LiquidOccupancy
	local found, changed = false, false
	for i, slab in water do
		for j, row in slab do
			for k, w in row do
				if w > 0.02 then
					found = true
					local near = Vector3.new(x + i * 4 - 2, 0, z + k * 4 - 2).Magnitude < SWIM
					local most = if near then (if j == 5 then 0.8 else 1) elseif j == 1 then 1 else 0
					if w > most + 0.02 then
						row[k], changed = most, true
					end
				end
			end
		end
	end
	if changed then
		local cells = terrain:ReadVoxelChannels(region, 4, CHANNELS)
		terrain:WriteVoxelChannels(region, 4, {
			SolidMaterial = cells.SolidMaterial,
			SolidOccupancy = cells.SolidOccupancy,
			LiquidOccupancy = water,
		})
	end
	return found
end
local function sink()
	local spots: { Vector3 } = {} -- blocks round the camera, the nearest first
	local most = FAR // BLOCK
	for x = -most, most do
		for z = -most, most do
			local spot = Vector3.new(x, 0, z) * BLOCK
			if spot.Magnitude <= FAR then
				table.insert(spots, spot)
			end
		end
	end
	table.sort(spots, function(a, b)
		return a.Magnitude < b.Magnitude
	end)
	local close = 1
	while close < #spots and spots[close].Magnitude <= NEAR do
		close += 1
	end
	local seen = close
	while seen < #spots and spots[seen].Magnitude <= PEEK do
		seen += 1
	end
	local due: { [Vector3]: number } = {} -- when to look at a block again
	local outer = close
	local peekNear, peekFar = 1, close
	while true do
		local eye = workspace.CurrentCamera.CFrame
		local look = eye.LookVector * Vector3.new(1, 0, 1)
		local p = eye.Position + (if look.Magnitude > 0.1 then look.Unit else look) * AHEAD
		local middle = Vector3.new(p.X // BLOCK, 0, p.Z // BLOCK) * BLOCK
		local now, left = os.clock(), if Sea.light then 2 else 4
		local function visit(n: number)
			local spot = middle + spots[n]
			if now >= (due[spot] or 0) then
				left -= 1
				local low, by = lower(spot.X, spot.Z), n < close
				due[spot] = now
					+ if low then (if by then AGAIN else 4 * AGAIN) elseif by then 2 else 6
			end
		end
		local function peek(n: number)
			local spot = middle + spots[n]
			if left > 0 and risen(spot.X, spot.Z) then
				due[spot] = nil
				visit(n)
			end
		end
		debug.profilebegin("Sink")
		for _ = 1, 24 do -- all the near ones in about half a second
			peek(peekNear)
			peekNear = if peekNear >= close - 1 then 1 else peekNear + 1
		end
		for _ = 1, 16 do
			peek(peekFar)
			peekFar = if peekFar >= seen then close else peekFar + 1
		end
		for n = 1, close - 1 do
			if left <= 1 then -- one is kept for those further out
				break
			end
			visit(n)
		end
		for _ = 1, 150 do
			if left <= 0 then
				break
			end
			visit(outer)
			outer = if outer >= #spots then close else outer + 1
		end
		debug.profileend()
		repeat
			task.wait()
		until not without("sink")
	end
end

function Sea.save(level: number)
	Sheet.saving = math.clamp(level, 0, 2)
end

local folder: Folder
local building = true -- until the big wave is there, or cannot be made
local jumped = false -- a new sheet is there: all its colours at once

-- the first camera is taken high up: see Sheet.build
local function makeCalm(now: any)
	local p = workspace.CurrentCamera.CFrame.Position
	now.fill(p * Vector3.new(1, 0, 1) + Vector3.new(0, 200, 0), Sea.now(), true)
	now.build(folder)
end
local function makeWave()
	building = true
	local done, whyNot = pcall(function()
		Wave.build(folder)
	end)
	Pictures.rest()
	if not done then
		building = false
		warn("[sea] no big wave, the ride stays on flat water:", whyNot)
		return
	end
	while Sea.busy do -- not in the middle of a catch: that one ends on the water it began with
		task.wait(0.2)
	end
	Sea.puff = Wave.puff
	Sea.ready = true
	building = false
end

-- Takes a few seconds, and a catch that begins meanwhile is on flat water. The full sea's wave goes first, or a
-- device that is short of memory would have to hold both.
function Sea.lighter()
	if Sea.light or not Calm then
		return
	end
	Sea.light = true
	task.spawn(function()
		while building or Sea.busy or riding do
			task.wait(0.2)
		end
		Sea.ready = false
		Wave.free()
		SeaShape.use(true)
		local free = Pictures.lighten()
		free(Calm.sheet.used)
		local old, new = Calm, load("Calm")
		new.sheet:show(false)
		local ok, why = pcall(makeCalm, new)
		if not ok then
			new.free()
			warn("[sea] no light sea, the old one stays:", why)
			return
		end
		Calm = new
		jumped = true
		new.sheet:show(true)
		old.free()
		free()
		Wave = load("Wave")
		makeWave()
	end)
end

-- Takes a few seconds, spread over many frames, and returns when the calm sea shows. The big wave is made after
-- that: nobody needs it before the first fish is reeled in. Errors when Roblox has no memory or no permission for it.
function Sea.start(light_: boolean?)
	Sea.light = light_ == true
	Pictures.light = Sea.light
	SeaShape.use(Sea.light)
	folder = Instance.new("Folder")
	folder.Name = "Sea"
	local ok, why = pcall(function()
		local calm = load("Calm")
		Wave = load("Wave")
		makeCalm(calm)
		Sky.build()
		Calm = calm
	end)
	if not ok then
		folder:Destroy()
		error(why)
	end
	light()
	task.spawn(sink)
	folder.Parent = workspace
	Sky.face(lane)
	Pictures.BUSY = 0.008
	task.spawn(function()
		local done, whyNot = pcall(Wake.build, folder)
		if done then
			makeWave()
		else
			building = false
			warn("[sea] no big wave, the ride stays on flat water:", whyNot)
		end
	end)
	local wasAt = Vector3.zero
	local onWave = false
	RunService:BindToRenderStep("Sea", Enum.RenderPriority.Last.Value, function()
		local view = workspace.CurrentCamera.CFrame
		Sky.step(view)
		-- after a jump of the camera every colour is done at once, or old glitter stays for two frames
		local cut = jumped or (view.Position - wasAt).Magnitude > 30
		jumped = false
		wasAt = view.Position
		local eye = lane:PointToObjectSpace(view.Position)
		Sheet.look(lane:VectorToObjectSpace(view.LookVector))
		local w = if Sea.ready then riding else nil
		if without("still") and (w ~= nil) == onWave then
			return
		end
		Sheet.still = without("unsent")
		debug.profilebegin("Sea")
		if (w ~= nil) ~= onWave then
			onWave = w ~= nil
			cut = true
			Calm.sheet:show(not onWave)
			if onWave then
				Wave.sheet:show(true)
			else
				Wave.hide()
				Wake.hide()
			end
		end
		if w then
			Wave.step(lane, w, eye, cut)
		else
			Calm.step(lane, eye, Sea.now(), cut)
		end
		debug.profileend()
	end)
end

Sea.Pictures = Pictures
Sea.Wake = Wake

return Sea
