-- Checks that the catch is fair, without Studio:  luau tools/studio-tests/fight_test.luau  (from the repo)
-- Prints how each kind of made-up player does, how long both parts take, and that a packed ride replays the same.
local Fight = require("../../game/src/shared/Fight") :: any
local Pilot = require("../../game/src/client/Ride/Pilot") :: any
local function bot(late, slips, stray)
	return function(seed)
		return Pilot.new(Fight, { seed = seed, late = late, slips = slips, stray = stray })
	end
end
local players = {
	{ "does nothing", function() return function() return 0, false end end },
	{ "holds one side", function() return function() return 1, false end end },
	{ "beginner", bot(0.42, 0.22, 0.13) },
	{ "average", bot(0.28, 0.08, 0.08) },
	{ "good", bot(0.18, 0.02, 0.05) },
}
local COUNT = tonumber((...)) or 300
local only = select(2, ...) -- one level, so that three can run side by side
local wrong = 0
for _, who in players do
	for _, level in if only then { only } else { "easy", "medium", "hard" } do
		local n = { tired = 0, snap = 0, away = 0, hearts = 0 }
		local reeled, dragged, drags, jumps, bumps, got = 0, 0, 0, 0, 0, 0
		for i = 0, COUNT - 1 do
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
				assert(f.steps < 120 * 100, "never ends")
			end
			local again = Fight.replay(level, seed, 1, Fight.pack(presses))
			if again.over ~= f.over or again.steps ~= f.steps or again.got ~= f.got or #again.jumps ~= #f.jumps then
				wrong += 1
			end
			n[f.over] += 1
			if f.part == "wave" then
				reeled += f.steps / 120 - f.t
				dragged += f.t
				drags += 1
			end
			jumps += #f.jumps
			got += f.got
			bumps += Fight.RULES.hearts - f.hearts
		end
		local d = math.max(1, drags)
		print(string.format(
			"%-24s%-7s caught %3d%%  snapped %3d%%  away %3d%%  no hearts %3d%%  reel %.1f s, ride %.1f s, %.1f jumps, %.1f hearts missing, %.1f coins",
			who[1], level, n.tired * 100 / COUNT, n.snap * 100 / COUNT, n.away * 100 / COUNT, n.hearts * 100 / COUNT,
			reeled / d, dragged / d, jumps / COUNT, bumps / COUNT, got / COUNT
		))
	end
end
print(`replays that differ: {wrong}`)
assert(wrong == 0)
