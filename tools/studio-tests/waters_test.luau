-- Casts into every water, with each update switched on in turn, and checks which fish bite:
--   lune run tools/studio-tests/waters_test.luau   (from the repo)
local offline = require("./offline")
local load = offline.load()
local Catch, Fish = load("shared/Catch"), load("shared/Data/Fish")
local Config, Daily = load("shared/Config"), load("shared/Data/Daily")
local TOP = { [0] = "Mythic", "Divine", "Secret" }

assert(Config.RELEASED_UPDATE == 0, "the updates must stay switched off")
for update = 1, 2 do
	local kinds, text = {}, ""
	for _, s in Fish.list do
		if s.update == update then
			kinds[s.rarity] = (kinds[s.rarity] or 0) + 1
		end
	end
	assert(not kinds.Common, "an update has no Commons")
	for _, r in { "Uncommon", "Rare", "Epic", "Legendary", "Mythic", TOP[update] } do
		assert(kinds[r], `update {update} has no {r}`)
		text ..= ` {r} {kinds[r]}`
	end
	print(`Update {update}:{text}`)
end

local rng = offline.Random.new(3)
for released = 0, 2 do
	for _, km in { 0.5, 2, 3, 5, 7, 8.9, 9.5, 11 } do
		local home = math.min(released, if km > 10 then 2 elseif km > 9 then 1 else 0)
		local seen: { [string]: number } = {}
		for _ = 1, 60_000 do
			local got = Catch.roll({
				distanceM = km * 1000,
				perfect = true,
				luck = 1,
				weightBonus = 0,
				weatherId = "sunny",
				maxUpdate = released,
			}, rng)
			local s = Fish.byId[got.speciesId]
			assert(
				s.update == home,
				`{s.name} (update {s.update}) bit at {km} km with update {released} out`
			)
			seen[s.id] = (seen[s.id] or 0) + 1
		end
		if released == 2 then
			local text = ""
			for _, o in Catch.odds(km * 1000, 0, "sunny", released) do
				text ..= string.format("  %s 1 in %.4g", o.id, 1 / o.chance)
			end
			print(`{km} km:{text}`)
		end
	end
end
for day = 20_000, 20_400 do
	local fish = Fish.byId[Daily.bountiesFor(day)[1].param]
	assert(fish.update == 0, `the bounty asks for {fish.name}, which is not out`)
end
print("Only fish that are out bite, each in its own water. OK")
