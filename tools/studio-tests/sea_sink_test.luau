-- Sea/Sink outside Studio, on a made-up map whose water streams in and out round the player at its old height.
-- lune run tools/studio-tests/sea_sink_test.luau
local fs, luau = require("@lune/fs"), require("@lune/luau")
local BLOCK, REGION, OUT = 64, 64, 1152 -- water is there within OUT
local clock, wet, reads, blocks, cells = 0, {}, 0, 0, 0 -- wet: [column "x z"] = its water from the bottom
local function land(x: number, z: number): boolean -- an island with a slanting shore, and a thin strip of water in it
	return x + 0.3 * z > 400 and x + 0.3 * z < 700 and not (math.abs(x - 530) < 3)
end
local function column(x: number, z: number, loaded: (number, number) -> any)
	local there = loaded(x // REGION, z // REGION)
	if not there then
		return nil
	end
	local key = (x // 4) * 100000 + z // 4
	local c = there[key]
	if not c and not land(x, z) then
		c = { 1, 1, 1, 1, 1 }
		there[key] = c
	end
	return c
end
local function loaded(a, b)
	return wet[a * 1000 + b]
end
local terrain = {}
function terrain.ReadVoxelChannels(_, r, size, channels)
	assert(size == 4)
	reads += 1
	local out = {}
	local lo, hi = r[1], r[2]
	assert(lo.x % 4 == 0 and lo.z % 4 == 0)
	for x = lo.x, hi.x - 4, 4 do
		local slab = {}
		for y = lo.y, hi.y - 4, 4 do
			local row = {}
			for z = lo.z, hi.z - 4, 4 do
				local c = column(x, z, loaded)
				cells += 1
				table.insert(row, if c then c[(y + 20) // 4 + 1] else 0)
			end
			table.insert(slab, row)
		end
		table.insert(out, slab)
	end
	local all = {}
	for _, n in channels do
		all[n] = out
	end
	return all
end
function terrain.WriteVoxelChannels(_, r, _, what)
	blocks += 1
	for i, slab in what.LiquidOccupancy do
		for j, row in slab do
			for k, w in row do
				local c = column(r[1].x + i * 4 - 4, r[1].z + k * 4 - 4, loaded)
				if c then
					c[j] = w
				end
			end
		end
	end
end
local code = fs.readFile("game/src/client/Sea/Sink.luau")
code = code:gsub("(%(middle %- was%))%.Magnitude", "vector.magnitude%1")
	:gsub("(Vector3%.new%b())%.Magnitude", "vector.magnitude(%1)")
	:gsub("(%(corner %- middle%))%.Magnitude", "vector.magnitude%1")
	:gsub("ahead%.Magnitude", "vector.magnitude(ahead)")
	:gsub("ahead%.Unit", "vector.normalize(ahead)")
	:gsub("os%.clock", "clock")
local Sink = luau.load(code, {
	environment = {
		workspace = { Terrain = terrain },
		Vector3 = { new = vector.create },
		Region3 = {
			new = function(a, b)
				return { a, b }
			end,
		},
		clock = function()
			return clock
		end,
	},
})()
local function stream(p: vector)
	local n = OUT // REGION + 1
	local a, b = p.x // REGION, p.z // REGION
	for key in wet do
		local i = (key + 500) // 1000
		local j = key - i * 1000
		if math.max(math.abs(i - a), math.abs(j - b)) > n + 1 then
			wet[key] = nil
		end
	end
	for i = a - n, a + n do
		for j = b - n, b + n do
			wet[i * 1000 + j] = wet[i * 1000 + j] or {}
		end
	end
end
-- Blocks with water still too high, by distance: under 320, under 640, all (within reach).
local function high(p: vector, reach: number?): { number }
	local out = { 0, 0, 0 }
	for key in wet do
		local i = (key + 500) // 1000
		local j = key - i * 1000
		local found = false
		for x = i * 64, i * 64 + 60, 4 do
			for z = j * 64, j * 64 + 60, 4 do
				local c = column(x, z, loaded)
				local near = math.sqrt((x + 2) ^ 2 + (z + 2) ^ 2) < 300
				if c and c[5] > (if near then 0.82 else 0.02) then
					found = true
				end
			end
		end
		local away = math.sqrt((i * 64 + 32 - p.x) ^ 2 + (j * 64 + 32 - p.z) ^ 2)
		if found and away < (reach or math.huge) then
			out[1] += if away < 320 then 1 else 0
			out[2] += if away < 640 then 1 else 0
			out[3] += 1
		end
	end
	return out
end
local most = 4
local function run(name: string, seconds: number, speed: number, from: vector): vector
	local p = from
	for s = 1, seconds do
		for _ = 1, 30 do
			clock += 1 / 30
			p += vector.create(0, 0, -speed / 30)
			stream(p)
			Sink.step({ Position = p, LookVector = vector.create(0, 0, -1) }, most)
		end
		local h = high(p)
		print(`{name} {s} s: too high within 320 studs {h[1]}, within 640 {h[2]}, all {h[3]}`)
	end
	return p
end
local dock = vector.create(0, 10, 0)
run("joining", 12, 0, dock)
run("ride", 24, 75, dock)
wet = {} -- back at the dock: all of it came in anew
reads, blocks, cells = 0, 0, 0
run("back", 12, 0, dock)
assert(high(dock)[2] == 0, "water close by stays high")
for _ = 1, 110 * 30 do -- the strips along the shore need all the lines' places
	clock += 1 / 30
	Sink.step({ Position = dock, LookVector = vector.create(0, 0, -1) }, most)
end
reads, blocks, cells = 0, 0, 0
run("at rest", 10, 0, dock)
print(`at rest: {reads / 300} reads and {cells / 300} cells a frame, {blocks} blocks written`)
assert(reads < 60, "too many reads at rest")
local last = high(dock, 800) -- it looks round a point 192 studs ahead of the camera
assert(last[3] == 0, "some water stays high")
-- water comes back while the camera stands still
for key in wet do
	if key % 3 == 0 then
		wet[key] = {}
	end
end
run("it came back", 30, 0, dock)
assert(high(dock)[2] == 0, "water that came back stays high")
print("ok")
