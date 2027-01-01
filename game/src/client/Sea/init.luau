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

local Froth = require(script.Froth)
local Pictures = require(script.Pictures)
local SeaShape = require(ReplicatedStorage.Shared.SeaShape)
local Sheet = require(script.Sheet)
local Sink = require(script.Sink)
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

-- Keeps the map's own water below the swell: see Sink.
local function sink()
	while true do
		debug.profilebegin("Sink")
		Sink.step(workspace.CurrentCamera.CFrame, if Sea.light then 2 else 4, Sea.light)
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
			done, whyNot = pcall(Froth.build, folder)
		end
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
				Froth.hide()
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
Sea.Froth = Froth

return Sea
