-- luau tools/studio-tests/sea_test.luau  (from the repo's root, no Roblox needed)
local SeaShape = require("../../game/src/shared/SeaShape")
local worst, top = 0, 0
for t = 0, 60, 0.5 do
	for r = 0, 900, 10 do
		local y = SeaShape.height(r * 0.6, -r * 0.8, t)
		assert(y == y)
		if r < 260 then
			worst = math.max(worst, math.abs(y))
		else
			top = math.max(top, y)
		end
	end
end
print("highest among the islands", worst, "outside", top)
assert(worst < 1.2, "the sea would come over the docks")
local w = { z = SeaShape.breakAt(-900, 0), t = 30, lock = 25, size = 1 }
local was = -99
for s = 0, 1, 0.1 do
	local x, y, z, nx, ny, nz = SeaShape.face(w, -900 - w.z, s)
	assert(math.abs(z + 900) < 1e-6 and math.abs(nx * nx + ny * ny + nz * nz - 1) < 1e-6)
	assert(y > was, "the wall must rise from foot to lip")
	was = y
	if s == 0 or s > 0.95 or math.abs(s - 0.5) < 0.01 then
		print("s", s, "at", x, y, "facing", nx, ny, nz)
	end
end
assert(was > 30 and was < 75)
for _, pull in { 0, 18, 36 } do -- the wall never turns into a roof under the board
	local v = { z = SeaShape.breakAt(-900, pull), t = 30, lock = 25, size = 1 }
	for s = 0, 1, 0.1 do
		local _, y, _, nx, ny = SeaShape.face(v, -900 - v.z, s)
		if s % 0.5 < 0.01 then
			print("pull", pull, "s", s, "y", y, "facing", nx, ny)
		end
		assert(nx > 0 or s < 0.1)
		assert(ny > -0.87, "a roof at s " .. s)
	end
end
local _, flat = SeaShape.skin({ z = -900, t = 30, lock = 25, size = 0 }, 0, 9)
assert(math.abs(flat) < 8, "no wave at size 0")
local q = { z = -900, t = 10, lock = 1e9, size = 0 }
assert(
	math.abs(SeaShape.around(q, 30, -900) - SeaShape.height(30, -900, 10)) < 1e-9,
	"the same sea before the wave comes"
)
assert(
	math.abs(SeaShape.around({ z = -900, t = 50, lock = 30, size = 0 }, 30, -900) - SeaShape.height(30, -900, 50))
		< 1e-9,
	"and the same after it has died"
)
local a = os.clock()
for i = 1, 20000 do
	SeaShape.face(w, 10, (i % 100) / 100)
end
print("face", (os.clock() - a) / 20000 * 1e6, "microseconds")
print("ok")

-- the wave takes over from the calm sea unseen: at size 0 its columns follow the same swell
do
	local W = require("../../game/src/shared/Data/WaveSkin")
	local w, worst = { z = -900, t = 30, lock = 33.4, size = 0 }, 0
	for q = -400, 400, 10 do
		local _, cx = SeaShape.crest(w, q)
		local xs = { SeaShape.crestX(w) - 430, SeaShape.crestX(w) - 320 }
		for i = SeaShape.FIRST, SeaShape.LAST do
			local x = SeaShape.skin(w, q, W.K[i])
			table.insert(xs, x)
		end
		for _, flat in { 215, 250, 292, 342 } do
			table.insert(xs, SeaShape.crestX(w) + flat)
		end
		for i = 1, #xs - 1 do
			assert(xs[i + 1] - xs[i] > -3, "columns cross")
			local a, b = SeaShape.height(xs[i], -900 + q, 30), SeaShape.height(xs[i + 1], -900 + q, 30)
			for u = 0.25, 0.75, 0.25 do
				local y = SeaShape.height(xs[i] + (xs[i + 1] - xs[i]) * u, -900 + q, 30)
				if xs[i] > -60 then -- by the player; farther off the columns are coarse at any size
					worst = math.max(worst, math.abs(a + (b - a) * u - y))
				end
			end
		end
	end
	print("taking over from the calm sea: off by at most", worst)
	assert(worst < 3)
end
