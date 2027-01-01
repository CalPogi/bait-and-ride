--!strict
-- The sky of the film Kiel approved, with its low sun ahead and to the right of the player's own dock, and
-- the haze that lets the sea end softly. Local to each player.

local Lighting = game:GetService("Lighting")

local Pictures = require(script.Parent.Pictures)

local SUN = Vector3.new(0.62, 0.25, -1).Unit -- in the lane's space, where the painted sun stands
local STEPS = 64

local Sky = {}
Sky.SUN = SUN

local sky: Sky? = nil
local haze: { Color3 } = {} -- the painted horizon, all the way round from -Z over +X
local turn = 0 -- how far the lane is turned from the map, in radians

-- The colour of the sky just above the sea, x and z from the middle of the picture box.
local function horizon(sides: { [string]: buffer }, n: number, x: number, z: number): Color3
	local front = math.abs(z) >= math.abs(x)
	local m = math.max(math.abs(x), math.abs(z))
	local b = if front
		then (if z < 0 then sides.Ft else sides.Bk)
		else (if x > 0 then sides.Rt else sides.Lf)
	local u = (if front then (if z < 0 then x else -x) else (if x > 0 then z else -z)) / m
	local row = math.clamp(math.floor((1 - 0.02 / m) / 2 * n), 0, n - 1)
	local i = row * n + math.clamp(math.floor((u + 1) / 2 * n), 0, n - 1)
	return Color3.fromRGB(
		buffer.readu8(b, i),
		buffer.readu8(b, n * n + i),
		buffer.readu8(b, 2 * n * n + i)
	)
end

-- Turns the sun and the sky so that they stand over this lane as in the film.
function Sky.face(lane: CFrame)
	local look = lane.LookVector
	turn = math.atan2(-look.X, -look.Z)
	local s = sky
	if not s then
		return
	end
	s.SkyboxOrientation = Vector3.new(0, math.deg(turn), 0)
	-- Roblox only takes an hour and a latitude: look for the pair that puts the sun there
	local want = lane:VectorToWorldSpace(SUN)
	local best, hour, north = -2, 12, 0
	local function try(a: number, b: number, c: number, d: number, ds: number, dh: number)
		for lat = a, b, ds do
			Lighting.GeographicLatitude = lat
			for h = c, d, dh do
				Lighting.ClockTime = h % 24
				local fit = Lighting:GetSunDirection():Dot(want)
				if fit > best then
					best, hour, north = fit, h, lat
				end
			end
		end
	end
	try(-90, 90, 0, 23.5, 10, 0.5)
	try(north - 10, north + 10, hour - 0.5, hour + 0.5, 2, 0.1)
	Lighting.GeographicLatitude, Lighting.ClockTime = north, hour % 24
end

function Sky.build()
	local sides: { [string]: buffer } = {}
	local n = 0
	for _, name in { "Ft", "Bk", "Lf", "Rt" } do
		sides[name], n = Pictures.side(name)
	end
	for a = 0, STEPS - 1 do
		local w = a / STEPS * math.pi * 2
		haze[a] = horizon(sides, n, math.sin(w), -math.cos(w))
	end
	local up, m = Pictures.side("Up")
	local s = Instance.new("Sky") :: any
	s.Name = "FilmSky"
	-- seen from inside, Roblox's left and right are swapped and its top is a quarter turn round
	s.SkyboxFrontContent = Pictures.sky(sides.Ft, n, false)
	s.SkyboxBackContent = Pictures.sky(sides.Bk, n, false)
	s.SkyboxLeftContent = Pictures.sky(sides.Rt, n, false)
	s.SkyboxRightContent = Pictures.sky(sides.Lf, n, false)
	s.SkyboxUpContent = Pictures.sky(up, m, true)
	s.SkyboxDownContent = s.SkyboxBackContent -- under the sea
	s.CelestialBodiesShown = false
	for _, old in Lighting:GetChildren() do
		if old:IsA("Sky") or old:IsA("Atmosphere") then -- an Atmosphere would switch the haze below off
			old.Parent = nil
		end
	end
	s.Parent = Lighting
	sky = s
	Lighting.FogStart, Lighting.FogEnd = 220, 2200
end

-- The haze takes the painted horizon's colour where the camera looks.
function Sky.step(view: CFrame)
	if not sky then
		return
	end
	local look = view.LookVector
	local a = ((math.atan2(look.X, -look.Z) + turn) / (math.pi * 2) * STEPS) % STEPS
	local i = math.floor(a)
	Lighting.FogColor = haze[i % STEPS]:Lerp(haze[(i + 1) % STEPS], a - i)
end

return Sky
