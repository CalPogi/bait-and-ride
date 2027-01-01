-- The whole life of the sea outside Studio, on stand-ins for Roblox: full, a ride, lighter() during a catch, light.
--   lune run tools/studio-tests/sea_light_test.luau
-- Checks that lighter() waits for the catch, that nothing is used after it was given back, and that the old meshes
-- and pictures are gone.
local stub = require("./sea_stub")("game/src")
local Sea = stub.load("client/Sea/init")
local count = stub.count
local function now(): string
	return string.format("%d meshes, %d pictures of %.1f MB", count.meshes, count.images, count.bytes / 2 ^ 20)
end
local function until_(what: string, done: () -> boolean, most: number)
	for _ = 1, most do
		if done() then
			return
		end
		stub.tick()
	end
	error("never: " .. what)
end
local function ride(frames: number)
	local w = { z = -900, t = Sea.now(), lock = Sea.now() + 1, size = 1, tube = 0 }
	for i = 1, frames do
		w.z -= 3
		w.t += 1 / 30
		Sea.ride(w)
		stub.tick()
	end
	Sea.ride(nil)
	stub.tick()
end
Sea.start(false)
print("calm sea, full:", now())
until_("the full wave", function()
	return Sea.ready
end, 1e5)
print("with the wave: ", now())
do -- white water from far ahead to behind the player
	local band = { id = 7, from = 900, long = 30, low = 0, top = 0.4, lowTurn = 0, topTurn = 0.1, seen = 1 }
	for i = 0, 60 do
		Sea.Froth.draw(Sea.lane(), { [8] = band }, function(r, s)
			return vector.create(s * 40 - 20, s * 50, -r), vector.create(0.7, 0.7, 0)
		end, 640 + i * 5, i / 30)
	end
	Sea.Froth.hide()
end
local full, most = count.bytes, 0
local water = Sea.Pictures.water("j") -- the "?"'s ball keeps one
ride(20)
Sea.busy = true
Sea.lighter()
Sea.lighter()
ride(20)
for _ = 1, 50 do
	stub.tick()
end
assert(Sea.ready and count.bytes >= full, "it did not wait for the catch")
Sea.busy = false
until_("the light wave", function()
	most = math.max(most, count.bytes)
	return Sea.light and not Sea.ready
end, 1e5)
until_("the light wave", function()
	most = math.max(most, count.bytes)
	return Sea.ready
end, 1e5)
print("light after full:", now(), string.format("at most %.1f MB on the way", most / 2 ^ 20))
assert(not water.ColorMap.gone and water.ColorMap.alive, "a picture that was lent is gone")
for level = 0, 2 do
	Sea.save(level)
	ride(20)
	for _ = 1, 20 do
		stub.tick()
	end
end
Sea.save(0)
local swapped = count.meshes

local other = require("./sea_stub")("game/src")
local Light = other.load("client/Sea/init")
Light.start(true)
for _ = 1, 1e5 do
	if Light.ready then
		break
	end
	other.tick()
end
print(
	"light from the start:",
	other.count.meshes,
	"meshes,",
	string.format("%d pictures of %.1f MB", other.count.images, other.count.bytes / 2 ^ 20)
)
assert(swapped == other.count.meshes, "meshes are left over")
print("ok")
