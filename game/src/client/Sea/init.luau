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
Sea.ready = false -- the big wave is there too; the calm sea shows some seconds earlier
Sea.puff = nil :: Content? -- a soft round puff of spray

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
-- -16 further out, below the trough in front of the big wave (about -13). Never done: the map streams in, and its water with it.
local BLOCK, EDGE, SWIM = 64, 1024, 300
local CHANNELS = { "SolidMaterial", "SolidOccupancy", "LiquidOccupancy" }
local function sink()
	local terrain = workspace.Terrain :: any
	local done = 0
	while true do
		for x = -EDGE, EDGE - BLOCK, BLOCK do
			for z = -EDGE, EDGE - BLOCK, BLOCK do
				local region =
					Region3.new(Vector3.new(x, -20, z), Vector3.new(x + BLOCK, 0, z + BLOCK))
				local cells = terrain:ReadVoxelChannels(region, 4, CHANNELS)
				local water, changed = cells.LiquidOccupancy, false
				for i, slab in water do
					for j, row in slab do
						for k, w in row do
							local near = Vector3.new(x + i * 4 - 2, 0, z + k * 4 - 2).Magnitude
								< SWIM
							local most = if near
								then (if j == 5 then 0.8 else 1)
								elseif j == 1 then 1
								else 0
							if w > most + 0.02 then
								row[k], changed = most, true
							end
						end
					end
				end
				if changed then
					terrain:WriteVoxelChannels(region, 4, {
						SolidMaterial = cells.SolidMaterial,
						SolidOccupancy = cells.SolidOccupancy,
						LiquidOccupancy = water,
					})
				end
				done += 1
				if done % 4 == 0 then -- a small part of each frame, once round in about 5 seconds
					task.wait()
				end
			end
		end
	end
end

-- Takes a few seconds, spread over many frames, and returns when the calm sea shows. The big wave is made after
-- that: nobody needs it before the first fish is reeled in. Errors when Roblox has no memory or no permission for it.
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
		local done, whyNot = pcall(function()
			Wave.build(folder)
			Wake.build(folder)
		end)
		if not done then
			warn("[sea] no big wave, the ride stays on flat water:", whyNot)
			return
		end
		Sea.puff = Wave.puff
		Sea.ready = true
	end)
	local wasAt = Vector3.zero
	local onWave = false
	RunService:BindToRenderStep("Sea", Enum.RenderPriority.Last.Value, function()
		local view = workspace.CurrentCamera.CFrame
		Sky.step(view)
		-- after a jump of the camera every colour is done at once, or old glitter stays for two frames
		local cut = (view.Position - wasAt).Magnitude > 30
		wasAt = view.Position
		local eye = lane:PointToObjectSpace(view.Position)
		local w = if Sea.ready then riding else nil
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
