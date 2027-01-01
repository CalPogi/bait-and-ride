-- Checks where the player, the board and the camera are on the big wave, without Studio:
--   lune run tools/studio-tests/surfing_look.luau [light] [form=seed,big,steep,wild]   (from the repo)
-- The water, the spray and the parts are stand-ins; the numbers are the game's own.
local roblox = require("@lune/roblox")
local offline = require("./offline")
local now = 100
local nothing = function() end
local Sea = { ready = true, now = function() return now end, ride = nothing, lane = function() return roblox.CFrame.new() end, wake = nothing, Wake = { hide = nothing }, Froth = { hide = nothing, draw = nothing } }
local part = setmetatable({}, { __newindex = nothing, __index = function() return nil end })
local Stage = { puff = nothing, splash = nothing, move = nothing, hide = nothing, neon = function(c) return c end, part = function() return part end }
Stage.begin, Stage.cf, Stage.folder = nothing, function(c) return c end, nothing
local Props = setmetatable({ STARS = 0, rod = function(grip) return grip end }, { __index = function() return nothing end })
local service = { GetService = function(_, name) return if name == "ReplicatedStorage" then offline.node("") else {} end }
local load = offline.load(
	{ game = service, Vector3 = roblox.Vector3, Vector2 = roblox.Vector2, CFrame = roblox.CFrame, Enum = setmetatable({}, { __index = function() return setmetatable({}, { __index = function() return 0 end }) end }) },
	{ ["client/Sea"] = Sea, ["client/Ride/Stage"] = Stage, ["client/Ride/Props"] = Props, ["client/Ride/Boil"] = { KICKS = { 0.17, 0.42, 0.62 }, LAST = 0.78, ready = false, hide = nothing }, ["client/Fish/FishModel"] = {}, ["client/Ride/Doll"] = {
		mix = function(a, b, t)
			local q = {}
			for k, v in a do
				q[k] = if type(v) == "number" then v + (b[k] - v) * t else v:Lerp(b[k], t)
			end
			return q
		end,
	} }
)
local Fight, SeaShape, Surfing, Pilot = load("shared/Fight"), load("shared/SeaShape"), load("client/Ride/Surfing"), load("client/Ride/Pilot")
local args = require("@lune/process").args
local light = args[1] == "light" -- on the light sea's wave, whose points are further apart
for _, a in args do
	local v = a:match("^form=(.+)") and a:sub(6):split(",")
	if v then
		SeaShape.usual = { seed = tonumber(v[1]), big = tonumber(v[2]), steep = tonumber(v[3]), wild = tonumber(v[4]) }
	end
end
SeaShape.use(light)
local Lip = load("client/Ride/Lip")
local worst, jump, under, leap = 0, 0, 0, 0
local lipBody, lipCamera, lipWet, lipLow = 0, 0, 0, 99
for n, level in { "easy", "medium", "hard", "hard" } do
	local f, play = Fight.new(level, n * 77 + 5, 1, true), Pilot.new(Fight, { seed = n, late = 0.2, jumps = 1 })
	while not f.over and f.steps < 12000 do
		f:step(play(f))
	end
	assert(f.part == "wave", "never got to the wave")
	local first = 1
	while f.log[first].part == "reel" do
		first += 1
	end
	Surfing.form = if SeaShape.usual.seed ~= nil and #args > (if light then 1 else 0) then SeaShape.usual else f.surf.form
	Surfing.build()
	Surfing.reset()
	local last, lastCam, flew = nil, nil, false
	for i = first, #f.log, 4 do
		local m, T = f.log[i], (i - first) / 120
		now += 4 / 120
		local size = math.clamp((T + 2.4) / 2.6, 0, 1)
		Surfing.set(m, T, size)
		local at = Surfing.place(m, T, 0)
		local view = Surfing.view(m, at, size, 4 / 120)
		Surfing.pose(m, 4 / 120)
		Surfing.fish(m, T, T, 0)
		Surfing.draw(f, function(a) return f.log[math.clamp(i - math.floor(a * 120), first, #f.log)] end, T, T, size)
		for _, v in { at.p, at.board.LookVector, at.me.UpVector, view.from, view.to, view.up } do
			assert(v.X == v.X and v.Y == v.Y and v.Z == v.Z, "not a number")
		end
		if last then
			local step = (at.p - last).Magnitude
			if m.air and not flew then
				leap = math.max(leap, step) -- off the lip: from where the board was to the lip itself
			else
				worst = math.max(worst, step)
			end
			jump = math.max(jump, (view.from - lastCam).Magnitude)
		end
		last, lastCam, flew = at.p, view.from, m.air ~= nil
		local wet = Surfing.water(view.from.X, view.from.Z)
		under += if view.from.Y < wet then 1 else 0
	end
	if f.over ~= "tired" then
		print(`{level}: lost, no throw to look at`)
		continue
	end
	-- the throw over the lip: it must go on from the ride without a cut, and land on the water
	local m = table.clone(f.log[#f.log])
	m.s, m.climb = 0.96, 1
	local T = (#f.log - first) / 120
	Surfing.set(m, T, 1)
	local on, view = Surfing.place(m, T, 0), nil
	for _ = 1, 30 do
		view = Surfing.view(m, on, 1, 1 / 30)
	end
	local doll = { k = 1, grip = on.p + roblox.Vector3.new(0, 3, 0), put = nothing }
	Lip.begin(level, {
		me = on.me, board = on.board, pose = Surfing.pose(m, 1), fish = Surfing.fish(m, T, T, 0), wave = Surfing.wave(),
		view = { from = view.from, to = view.to, up = view.up, fov = view.fov, tilt = 0 },
	}, {})
	local was, cam = on.me.Position, view.from
	local small = n % 2 == 0
	local sight = (view.to - view.from).Unit
	local turned = 0
	for i = 0, math.floor(Lip.finish * 60) do
		local e = i / 60
		local v, p, at = Lip.draw(e, 1 / 60, doll, { small = small, hold = 2.9, below = 1, above = 1, long = 5 })
		for _, q in { v.from, v.to, v.up, p, at } do
			assert(q.X == q.X and q.Y == q.Y and q.Z == q.Z, `not a number at {e}`)
		end
		if math.abs(e - Lip.open) > 0.05 then -- the burst is a cut on purpose
			lipBody, lipCamera = math.max(lipBody, (p - was).Magnitude), math.max(lipCamera, (v.from - cam).Magnitude)
			turned = math.max(turned, math.deg(math.acos(math.clamp(sight:Dot((v.to - v.from).Unit), -1, 1))))
		end
		sight = (v.to - v.from).Unit
		local w = Surfing.wave()
		lipWet += if v.from.Y < SeaShape.around(w, v.from.X, v.from.Z) - 3 then 1 else 0
		lipLow = math.min(lipLow, (at - v.from).Magnitude)
		was, cam = p, v.from
		if n == 3 and i % 30 == 0 then
			print(string.format("%.1f s  player %4d %3d %5d  fish %4d %3d %5d  camera %4d %3d %5d  fov %d", e, p.X, p.Y, p.Z, at.X, at.Y, at.Z, v.from.X, v.from.Y, v.from.Z, v.fov))
		end
	end
	local w, p = Surfing.wave(), Lip.at(Lip.finish) -- the wave's own skin there must be as high as the sea the board floats on
	for i = 0, 200 do
		local x, y = SeaShape.skin(w, p.Z - w.z, i * 0.1)
		if math.abs(x - p.X) < 12 then
			assert(math.abs(y - SeaShape.around(w, x, p.Z)) < 1.5, `the wave stands {y} high where the board lands`)
		end
	end
	print(string.format("%s: largest turn of the camera in one frame %.1f degrees", level, turned))
end
print(string.format("largest move of the board between two frames %.1f studs, of the camera %.1f", worst, jump))
print(`frames with the camera under water: {under}`)
-- A step up the wall is a part of its length, so a longer wall gets longer steps; the longest is where a jump begins.
local function length(): number
	local most = 0
	for z = -3000, -600, 20 do
		local w = { z = SeaShape.breakAt(z, 0, nil, SeaShape.usual), t = 0, lock = 0, size = 1 }
		local all, x, y = 0, SeaShape.face(w, z - w.z, 0)
		for b = 1, 12 do
			local nx, ny = SeaShape.face(w, z - w.z, b / 12)
			all, x, y = all + math.sqrt((nx - x) ^ 2 + (ny - y) ^ 2), nx, ny
		end
		most = math.max(most, all)
	end
	return most
end
local long = length()
SeaShape.usual = { seed = 0.5, big = 0.5, steep = 0.5, wild = 0.5 }
long /= length()
print(string.format("the wall is %.2f times as long as the film's", long))
print(string.format("the first frame of a jump: %.1f studs", leap))
assert(worst < 9 * math.max(1, long) and leap < (if light then 11 else 10) * math.max(1, 1.2 * long) and jump < 9 and under == 0)
print(string.format("thrown over the lip: largest move in a frame, player %.1f, camera %.1f; nearest the fish comes %.1f; camera in the water %d", lipBody, lipCamera, lipLow, lipWet))
