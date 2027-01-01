--!strict
-- The sea and the sky of the film Kiel approved, for the whole game (Controllers/Water starts it).
--
--   Sea.now()          the sea's clock, for SeaShape
--   Sea.setLane(cf)    which way is out to sea: the player's own lane (Ride/Stage.frame)
--   Sea.ride(wave)     every frame of the ride on the big wave; Sea.ride(nil) when it is over
--
-- Local to each player. Nothing is uploaded, but the experience needs "Allow Mesh / Image APIs".

local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")

local Calm = require(script.Calm)
local Pictures = require(script.Pictures)
local Sky = require(script.Sky)
local Wake = require(script.Wake)
local Wave = require(script.Wave)

export type Ride = Wave.Wave

local Sea = {}
Sea.ready = false

Sea.wake = Wake.draw -- the board's white trail: Sea.wake(Sea.lane(), points)

local lane = CFrame.identity
local riding: Wave.Wave? = nil

function Sea.now(): number
	return workspace:GetServerTimeNow() % 3600
end

function Sea.lane(): CFrame
	return lane
end

-- w: where and how big the wave is (SeaShape.Wave, and the tube's edges: see Sea/Wave). Its clock must be Sea.now().
function Sea.ride(w: Wave.Wave?)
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
	Lighting.Brightness, Lighting.ExposureCompensation = 1, 0
	Lighting.Ambient, Lighting.OutdoorAmbient =
		Color3.fromRGB(226, 228, 232), Color3.fromRGB(236, 236, 238)
	Lighting.EnvironmentDiffuseScale, Lighting.EnvironmentSpecularScale = 0.35, 0.2
	Lighting.ColorShift_Top = Color3.fromRGB(40, 26, 8)
	local tone = Instance.new("ColorGradingEffect") :: any
	tone.TonemapperPreset = Enum.TonemapperPreset.Retro -- keeps whites white
	tone.Parent = Lighting
	local terrain = workspace.Terrain
	terrain.WaterWaveSize, terrain.WaterReflectance, terrain.WaterTransparency = 0, 0, 1 -- stays for swimming
end

-- Takes a few seconds, spread over many frames. Errors when Roblox has no memory or no permission for it.
function Sea.start()
	local folder = Instance.new("Folder")
	folder.Name = "Sea"
	local camera = workspace.CurrentCamera
	local ok, why = pcall(function()
		Calm.fill(
			camera.CFrame.Position * Vector3.new(1, 0, 1) + Vector3.new(0, 200, 0),
			Sea.now(),
			true
		)
		Calm.build(folder)
		Sky.build()
		Wave.build(folder)
		Wake.build(folder)
	end)
	if not ok then
		folder:Destroy()
		error(why)
	end
	light()
	folder.Parent = workspace
	Sky.face(lane)
	Sea.ready = true
	local wasAt = Vector3.zero
	local onWave = false
	RunService:BindToRenderStep("Sea", Enum.RenderPriority.Last.Value, function()
		local view = workspace.CurrentCamera.CFrame
		Sky.step(view)
		-- after a jump of the camera every colour is done at once, or old glitter stays for two frames
		local cut = (view.Position - wasAt).Magnitude > 30
		wasAt = view.Position
		local eye = lane:PointToObjectSpace(view.Position)
		local w = riding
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
	end)
end

Sea.Pictures = Pictures
Sea.Wake = Wake

return Sea
