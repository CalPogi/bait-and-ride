-- luau tools/studio-tests/sea_test.luau  (from the repo's root, no Roblox needed)
local SeaShape = require("../../game/src/shared/SeaShape")
local worst, top = 0, 0
for t = 0, 60, 0.5 do
	for r = 0, 900, 10 do
		local y = SeaShape.height(r * 0.6, -r * 0.8, t)
		assert(y == y)
		if r < 260 then worst = math.max(worst, math.abs(y)) else top = math.max(top, y) end
	end
end
print("highest among the islands", worst, "outside", top)
assert(worst < 1.2, "the sea would come over the docks")
local w = { z = SeaShape.breakAt(-900, 0), t = 30, lock = 25, size = 1 }
local was = -1
for s = 0, 1, 0.1 do
	local x, y, z, nx, ny, nz = SeaShape.face(w, -900 - w.z, s)
	assert(math.abs(z + 900) < 1e-6 and math.abs(nx * nx + ny * ny + nz * nz - 1) < 1e-6)
	assert(y > was, "the wall must rise from foot to lip")
	was = y
	if s == 0 or s > 0.95 or math.abs(s - 0.5) < 0.01 then print("s", s, "at", x, y, "facing", nx, ny, nz) end
end
assert(was > 40 and was < 75)
for _, pull in { 0, 18, 36 } do -- the wall never turns into a roof under the board
	local v = { z = SeaShape.breakAt(-900, pull), t = 30, lock = 25, size = 1 }
	for s = 0, 1, 0.1 do
		local _, y, _, nx, ny = SeaShape.face(v, -900 - v.z, s)
		if s % 0.5 < 0.01 then print("pull", pull, "s", s, "y", y, "facing", nx, ny) end
		assert(nx > 0 or s < 0.1)
		assert(ny > -0.87, "a roof at s " .. s)
	end
end
local _, flat = SeaShape.skin({ z = -900, t = 30, lock = 25, size = 0 }, 0, 9)
assert(math.abs(flat) < 8, "no wave at size 0")
local q = { z = -900, t = 10, lock = 1e9, size = 0 }
assert(math.abs(SeaShape.around(q, 30, -900) - SeaShape.height(30, -900, 10)) < 1e-9, "the same sea before the wave comes")
local a = os.clock() for i = 1, 20000 do SeaShape.face(w, 10, (i % 100) / 100) end
print("face", (os.clock() - a) / 20000 * 1e6, "microseconds") print("ok")
