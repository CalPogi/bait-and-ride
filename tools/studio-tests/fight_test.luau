-- Checks that the fight is fair, without Studio:  luau tools/studio-tests/fight_test.luau  (from the repo)
-- Each kind of made-up player rides 300 times on every level. Also checks that a packed ride replays the same.
local Fight = require("../../game/src/shared/Fight") :: any
local R, KINDS = Fight.RULES, Fight.KINDS
local Pilot = require("../../game/src/client/Ride/Pilot") :: any
local function bot(o)
	return Pilot.new(Fight, o)
end
local players = {
	{ "does nothing", function() return function() return 0, false end end },
	{ "holds reel all the time", function() return function() return 0, true end end },
	{ "beginner", function(seed) return bot({ seed = seed, late = 0.36, sure = 0.45, dodge = 0.55 }) end },
	{ "average", function(seed) return bot({ seed = seed, late = 0.25, sure = 0.55, dodge = 0.8 }) end },
	{ "good", function(seed) return bot({ seed = seed, late = 0.16, sure = 0.65, dodge = 0.95 }) end },
}
local wrong, slowest = 0, 0
for _, who in players do
	for _, level in { "easy", "medium", "hard" } do
		local n, time, jumps, bumps = { tired = 0, snap = 0, away = 0 }, 0, 0, 0
		for i = 0, 299 do
			local seed = i * 77 + 5
			local f, play = Fight.new(level, seed, 1, true), who[2](i + 1)
			local presses, last = {}, -1
			while not f.over do
				local code = Fight.code(play(f))
				if code ~= last then
					last = code
					table.insert(presses, f.steps)
					table.insert(presses, code)
				end
				f:step(Fight.decode(code))
			end
			local t0 = os.clock()
			local again = Fight.replay(level, seed, 1, Fight.pack(presses))
			slowest = math.max(slowest, os.clock() - t0)
			if again.over ~= f.over or again.steps ~= f.steps or again.got ~= f.got or #again.jumps ~= #f.jumps then
				wrong += 1
			end
			n[f.over] += 1
			time += f.t
			jumps += #f.jumps
			for _, e in f.events do
				bumps += if e.name == "bump" then 1 else 0
			end
		end
		print(string.format("%-26s%-8scaught %3d%%  snapped %3d%%  got away %3d%%  %.1f s, %.1f jumps, %.1f hits", who[1], level, n.tired / 3, n.snap / 3, n.away / 3, time / 300, jumps / 300, bumps / 300))
	end
end
print(`replays that differ: {wrong}; slowest replay {math.round(slowest * 1e4) / 10} ms`)
assert(wrong == 0)
assert(#KINDS == 0 and R.start == 262)
