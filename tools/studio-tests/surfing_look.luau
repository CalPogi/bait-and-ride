-- Checks where the player, the board and the camera are on the big wave, without Studio:
--   lune run tools/studio-tests/surfing_look.luau   (from the repo)
-- The water, the spray and the parts are stand-ins; the numbers are the game's own.
local roblox = require("@lune/roblox")
local offline = require("./offline")
local now = 100
local nothing = function() end
local Sea = { ready = true, now = function() return now end, ride = nothing, lane = function() return roblox.CFrame.new() end, wake = nothing, Wake = { hide = nothing } }
local part = setmetatable({}, { __newindex = nothing, __index = function() return nil end })
local Stage = { puff = nothing, splash = nothing, move = nothing, hide = nothing, neon = function(c) return c end, part = function() return part end }
local service = { GetService = function(_, name) return if name == "ReplicatedStorage" then offline.node("") else {} end }
local load = offline.load(
	{ game = service, Vector3 = roblox.Vector3, CFrame = roblox.CFrame, Enum = setmetatable({}, { __index = function() return setmetatable({}, { __index = function() return 0 end }) end }) },
	{ ["client/Sea"] = Sea, ["client/Ride/Stage"] = Stage, ["client/Ride/Doll"] = {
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
local worst, jump, under = 0, 0, 0
for n, level in { "easy", "medium", "hard", "hard" } do
	local f, play = Fight.new(level, n * 77 + 5, 1, true), Pilot.new(Fight, { seed = n, late = 0.2, jumps = 1 })
	while not f.over and f.steps < 7200 do
		f:step(play(f))
	end
	assert(f.part == "wave", "never got to the wave")
	local first = 1
	while f.log[first].part == "reel" do
		first += 1
	end
	Surfing.build()
	Surfing.reset()
	local last, lastCam = nil, nil
	for i = first, #f.log, 4 do
		local m, T = f.log[i], (i - first) / 120
		now += 4 / 120
		local size = math.clamp((T + 2.4) / 2.6, 0, 1)
		Surfing.set(m, T, size)
		local at = Surfing.place(m, T, 0)
		local view = Surfing.view(m, at, size, 4 / 120)
		Surfing.pose(m, 4 / 120)
		Surfing.fish(m, T, T, 0)
		Surfing.draw(f, function(a) return f.log[math.max(first, i - math.floor(a * 120))] end, T, T, size)
		for _, v in { at.p, at.board.LookVector, at.me.UpVector, view.from, view.to, view.up } do
			assert(v.X == v.X and v.Y == v.Y and v.Z == v.Z, "not a number")
		end
		if last then
			local step = (at.p - last).Magnitude
			worst = math.max(worst, step)
			jump = math.max(jump, (view.from - lastCam).Magnitude)
		end
		last, lastCam = at.p, view.from
		local wet = Surfing.water(view.from.X, view.from.Z)
		under += if view.from.Y < wet then 1 else 0
	end
end
print(string.format("largest move of the board between two frames %.1f studs, of the camera %.1f", worst, jump))
print(`frames with the camera under water: {under}`)
assert(worst < 9 and jump < 9 and under == 0)
