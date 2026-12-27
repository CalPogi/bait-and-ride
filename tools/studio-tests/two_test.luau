-- The same as fight_test, for the two-part catch:  luau tools/studio-tests/two_test.luau  (from the repo)
-- Prints how each kind of made-up player does, how long both parts take, and that a packed ride replays the same.
local Fight = require("../../game/src/shared/Fight") :: any
local Pilot = require("../../game/src/client/Ride/Pilot") :: any
local function bot(late, sure, dodge)
	return function(seed)
		return Pilot.new(Fight, { seed = seed, late = late, sure = sure, dodge = dodge })
	end
end
local players = {
	{ "does nothing", function() return function() return 0, false end end },
	{ "holds reel all the time", function() return function() return 0, true end end },
	{ "beginner", bot(0.36, 0.45, 0.55) },
	{ "average", bot(0.25, 0.55, 0.8) },
	{ "good", bot(0.16, 0.65, 0.95) },
}
local wrong = 0
for _, who in players do
	for _, level in { "easy", "medium", "hard" } do
		local n = { tired = 0, snap = 0, slack = 0, hearts = 0, away = 0 }
		local reeled, dragged, drags, jumps, bumps, got = 0, 0, 0, 0, 0, 0
		for i = 0, 299 do
			local seed = i * 77 + 5
			local f, play = Fight.new(level, seed, 1, true, true), who[2](i + 1)
			local presses, last = {}, -1
			while not f.over do
				local code = Fight.code(play(f))
				if code ~= last then
					last = code
					table.insert(presses, f.steps)
					table.insert(presses, code)
				end
				f:step(Fight.decode(code))
				assert(f.steps < 120 * 60, "never ends")
			end
			local again = Fight.replay(level, seed, 1, Fight.pack(presses), true)
			if again.over ~= f.over or again.steps ~= f.steps or again.got ~= f.got or #again.jumps ~= #f.jumps then
				wrong += 1
			end
			n[f.over] += 1
			if f.part == "drag" then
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
			"%-24s%-7s caught %3d%%  snapped %3d%%  slack %3d%%  no hearts %3d%%  away %d%%  reel %.1f s, drag %.1f s, %.1f jumps, %.1f hits, %.1f coins",
			who[1], level, n.tired / 3, n.snap / 3, n.slack / 3, n.hearts / 3, n.away / 3,
			reeled / d, dragged / d, jumps / 300, bumps / 300, got / 300
		))
	end
end
print(`replays that differ: {wrong}`)
assert(wrong == 0)
