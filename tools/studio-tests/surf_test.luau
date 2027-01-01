-- Checks that the wave ride is fair, without Studio:  luau tools/studio-tests/surf_test.luau  (from the repo)
local Surf = require("../../game/src/shared/Surf") :: any
local Fight = require("../../game/src/shared/Fight") :: any
-- late: seconds behind; sloppy: how far it strays before it corrects
local function bot(late, sloppy)
	return function()
		local seen, hand = {}, 0
		return function(f)
			local low, high = Surf.clear(f)
			local want = (low + high) / 2
			if f.phase == "open" then
				want = 0.5
				for i = f.first, math.min(#f.coins, f.first + 8) do
					if f.coins[i].r > f.r + 8 then
						want = f.coins[i].s
						break
					end
				end
			end
			table.insert(seen, { want, f.s + f.v * 0.12 })
			local p = seen[math.max(1, #seen - math.round(late * 120))]
			local d = p[1] - p[2]
			hand = if math.abs(d) > sloppy then -math.sign(d) elseif math.abs(d) < sloppy / 3 then 0 else hand
			return hand
		end
	end
end
local players = {
	{
		"does nothing",
		function()
			return function()
				return 0
			end
		end,
	},
	{
		"holds left",
		function()
			return function()
				return -1
			end
		end,
	},
	{
		"holds right",
		function()
			return function()
				return 1
			end
		end,
	},
	{ "beginner", bot(0.42, 0.13) },
	{ "average", bot(0.28, 0.08) },
	{ "good", bot(0.16, 0.05) },
}
for _, who in players do
	for _, level in { "easy", "medium", "hard" } do
		local won, long, hits, got, airs, tubes = 0, 0, 0, 0, 0, 0
		for i = 1, 100 do
			local luck = Fight.luck(i * 77 + 5)
			local f, play = Surf.new(level, luck(), luck, 315), who[2]()
			while not f.over do
				f:step(play(f))
				assert(f.steps < 120 * 60, "never ends")
			end
			won += if f.over == "tired" then 1 else 0
			long += f.t
			hits += 3 - f.hearts
			got += f.got
			airs += f.airs
			tubes += f.tubes
		end
		print(
			string.format(
				"%-14s%-7s caught %3d%%  %.1f s, %.1f hits, %.1f coins, %.1f airs, %.1f tubes",
				who[1],
				level,
				won,
				long / 100,
				hits / 100,
				got / 100,
				airs / 100,
				tubes / 100
			)
		)
	end
end
