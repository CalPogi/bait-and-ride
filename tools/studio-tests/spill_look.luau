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
local Spill = load("client/Ride/Spill")
local worst, jump, under, off = 0, 0, 0, 0
local lost = 0
for n = 1, 40 do
	if lost >= 5 then
		break
	end
	local level = if n % 2 == 0 then "hard" else "medium"
	local f, play = Fight.new(level, n * 77 + 5, 1, true), Pilot.new(Fight, { seed = n, late = 0.45, stray = 0.14 })
	while not f.over do
		f:step(play(f))
	end
	if f.over ~= "hearts" then
		continue
	end
	lost += 1
	now += 50
	local m = f.log[#f.log]
	Surfing.form = f.surf.form
	Surfing.clear()
	local on, view
	for i = -60, 0 do
		now += 1 / 30
		Surfing.set(m, f.t + i / 30, 1)
		on = Surfing.place(m, f.t, 0)
		view = Surfing.view(m, on, 1, 1 / 30)
	end
	Spill.begin({ me = on.me, board = on.board, pose = Surfing.pose(m, 1), moment = m, at = f.t, view = { from = view.from, to = view.to, up = view.up, fov = view.fov } })
	local was, cam, me = nil, view.from, on.me
	local doll = { k = 1, put = function(_, cf) me = cf end }
	for i = 0, math.floor(Spill.finish * 60) do
		local e = i / 60
		now += 1 / 60
		local v = Spill.draw(e, doll)
		for _, q in { v.from, v.to, v.up, me.Position, Spill.at(e) } do
			assert(q.X == q.X and q.Y == q.Y and q.Z == q.Z, `not a number at {e}`)
		end
		local p = me * roblox.Vector3.new(0, 2.6, 0)
		if was and math.abs(e - 1) > 0.05 then -- the white hides that cut
			worst, jump = math.max(worst, (p - was).Magnitude), math.max(jump, (v.from - cam).Magnitude)
		end
		was, cam = p, v.from
		local wet = Surfing.water(v.from.X, v.from.Z)
		under += if v.from.Y < wet + 0.5 then 1 else 0
		-- how far from the middle of the picture the player is
		off = math.max(off, math.deg((v.to - v.from):Angle(p - v.from)))
		if lost == 1 and i % 20 == 0 then
			print(string.format("%.1f s  player %4d %3d %5d  camera %4d %3d %5d  white %.1f", e, p.X, p.Y, p.Z, v.from.X, v.from.Y, v.from.Z, Spill.white(e)))
		end
	end
	assert(Spill.white(1) > 0.95, "the cut shows")
end
print(string.format("%d lost rides: largest move in a frame, player %.1f, camera %.1f; camera under water %d; player at most %.0f degrees off the middle", lost, worst, jump, under, off))
assert(lost > 0 and worst < 6 and jump < 6 and under == 0 and off < 30)
