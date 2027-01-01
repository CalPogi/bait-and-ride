--!strict
-- Pure catch logic: cast power → distance → rarity → species → size → weight → value.
-- No Roblox services, so the server can run it authoritatively and tests can call it directly.
-- Pass a Random so results are reproducible in tests.

local Types = require(script.Parent.Types)
local Config = require(script.Parent.Config)
local Rarities = require(script.Parent.Data.Rarities)
local Events = require(script.Parent.Data.Events)
local Fish = require(script.Parent.Data.Fish)
local Odds = require(script.Parent.Data.Odds)
local Sizes = require(script.Parent.Data.Sizes)
local Weather = require(script.Parent.Data.Weather)

type Species = Types.Species
type Size = Types.Size
type MutationId = Types.MutationId

export type CatchResult = {
	speciesId: string,
	rarity: Types.RarityId,
	sizeId: Types.SizeId,
	weightKg: number,
	mutation: MutationId?,
	distanceM: number,
	perfect: boolean,
	value: number,
}

local Catch = {}

-- Releasing in the gold zone (88–96% power) is a Perfect cast.
Catch.PERFECT_MIN = 0.88
Catch.PERFECT_MAX = 0.96
Catch.PERFECT_MULT = 1.5

-- The charge bar at `seconds` after the player started to hold: up, down, and up again.
function Catch.power(seconds: number): number
	local u = (math.max(0, seconds) / Config.CAST_CHARGE_TIME) % 2
	return math.clamp(if u > 1 then 2 - u else u, 0.04, 1)
end

-- Seconds from letting go until the bobber lands.
function Catch.flight(distanceM: number): number
	return 1.38 + 1.2 * math.clamp(distanceM / 7000, 0, 1)
end

-- power is 0..1 from the charge bar. The rod's reach caps the result.
function Catch.distance(power: number, reachKm: number): (number, boolean)
	power = math.clamp(power, 0, 1)
	local perfect = power >= Catch.PERFECT_MIN and power <= Catch.PERFECT_MAX
	local m = power * reachKm * 1000
	if perfect then
		m *= Catch.PERFECT_MULT
	end
	return math.floor(math.min(m, reachKm * 1000)), perfect
end

-- The farthest open water a cast this far reaches, and the update whose fish live there.
function Catch.water(distanceM: number, maxUpdate: number): (Types.RarityId, number)
	local km = distanceM / 1000
	local water, update = Rarities.list[1].id, 0
	for _, r in Rarities.list do
		local from = Odds.fishOf[r.id] or 0
		if km > r.minKm and from <= maxUpdate then
			water, update = r.id, from
		end
	end
	return water, update
end

-- The chance of each rarity (they add up to 1) for a cast this far. Order follows Rarities.list.
function Catch.odds(
	distanceM: number,
	luck: number,
	weatherId: string?,
	maxUpdate: number
): { { id: Types.RarityId, chance: number } }
	local water = Catch.water(distanceM, maxUpdate)
	local weather = if weatherId then Weather.byId[weatherId] else nil
	local felt = Odds.felt(luck)
	local out, total = {}, 0
	for _, r in Rarities.list do
		local chance = Odds.waters[water][r.id] or 0
		if chance > 0 then
			chance *= 1 + felt * (Odds.luckShare[r.id] or 0)
			if weather and weather.odds then
				chance *= weather.odds[r.id] or 1
			end
			total += chance
			table.insert(out, { id = r.id, chance = chance })
		end
	end
	for _, o in out do
		o.chance /= total
	end
	return out
end

function Catch.rollRarity(
	distanceM: number,
	luck: number,
	weatherId: string?,
	rng: Random,
	maxUpdate: number
): Types.RarityId
	local odds = Catch.odds(distanceM, luck, weatherId, maxUpdate)
	local roll = rng:NextNumber()
	-- from the rarest down, so a rounding leftover lands on the commonest
	for i = #odds, 2, -1 do
		roll -= odds[i].chance
		if roll < 0 then
			return odds[i].id
		end
	end
	return odds[1].id
end

-- One of the fish of this rarity that came with this update, each as likely as the others but for those the
-- weather brought up.
function Catch.pickSpecies(
	rarity: Types.RarityId,
	update: number,
	rng: Random,
	up: { string }?
): Species
	local candidates: { Species } = {}
	for _, s in Fish.byRarity[rarity] do
		if s.update == update then
			for _ = 1, if up and table.find(up, s.id) then Weather.PICK_WEIGHT else 1 do
				table.insert(candidates, s)
			end
		end
	end
	return candidates[rng:NextInteger(1, #candidates)]
end

-- huge: how many times as often as normal a Huge one is; the share comes off Normal.
function Catch.rollSize(rng: Random, weightBonus: number, huge: number?): Size
	local more = Sizes.byId.Huge.chance * ((huge or 1) - 1)
	local total = 0
	for _, s in Sizes.list do
		total += s.chance
	end
	local roll = rng:NextNumber() * total * (1 - math.clamp(weightBonus, 0, 0.5))
	-- weightBonus shrinks the roll toward the end of the list (bigger sizes) by reversing it.
	for i = #Sizes.list, 1, -1 do
		local s = Sizes.list[i]
		roll -= s.chance + (if s.id == "Huge" then more elseif s.id == "Normal" then -more else 0)
		if roll <= 0 then
			return s
		end
	end
	return Sizes.list[2]
end

function Catch.rollWeight(species: Species, size: Size, rng: Random): number
	local t = size.weightScale.Min
		+ (size.weightScale.Max - size.weightScale.Min) * rng:NextNumber()
	local kg = species.minKg + (species.maxKg - species.minKg) * t
	return math.round(kg * 100) / 100
end

function Catch.value(species: Species, size: Size, mutation: MutationId?): number
	local base = Rarities.byId[species.rarity].baseValue
	local mult = size.valueMult
	if mutation then
		mult *= Weather.mutationMult[mutation]
	end
	return math.floor(base * mult)
end

export type RollInput = {
	distanceM: number, -- from Catch.distance() when the cast landed
	perfect: boolean,
	luck: number,
	weightBonus: number,
	weatherId: string,
	up: { string }?, -- the fish the weather brought up
	event: string?, -- the weekend event that is on
	maxUpdate: number, -- highest released update
}

-- How often the Kraken bites on an ordinary day.
function Catch.krakenChance(input: RollInput): number
	local kraken = Fish.byId.kraken
	local _, update = Catch.water(input.distanceM, input.maxUpdate)
	if update ~= kraken.update then
		return 0
	end
	local mine, all = 0, 0
	for _, s in Fish.byRarity[kraken.rarity] do
		if s.update == update then
			local up = input.up and table.find(input.up, s.id)
			local weight = if up then Weather.PICK_WEIGHT else 1
			all += weight
			mine += if s == kraken then weight else 0
		end
	end
	for _, o in Catch.odds(input.distanceM, input.luck, input.weatherId, input.maxUpdate) do
		if o.id == kraken.rarity then
			return o.chance * mine / all
		end
	end
	return 0
end

function Catch.roll(input: RollInput, rng: Random): CatchResult
	local rarity =
		Catch.rollRarity(input.distanceM, input.luck, input.weatherId, rng, input.maxUpdate)
	local _, update = Catch.water(input.distanceM, input.maxUpdate)
	local species = Catch.pickSpecies(rarity, update, rng, input.up)
	if input.event == "kraken-hunt" and species.id ~= "kraken" then
		-- what the other fish give up makes the Kraken bite KRAKEN times as often, whatever the water or the sky
		local p = Catch.krakenChance(input)
		if rng:NextNumber() < (Events.KRAKEN - 1) * p / (1 - p) then
			species = Fish.byId.kraken
		end
	end
	local size = Catch.rollSize(
		rng,
		input.weightBonus,
		if input.event == "giant-tide" then Events.HUGE else 1
	)
	local weightKg = Catch.rollWeight(species, size, rng)

	local mutation: MutationId? = nil
	local weather = Weather.byId[input.weatherId]
	if weather and weather.mutation and rng:NextNumber() < weather.mutationChance then
		mutation = weather.mutation
	end

	return {
		speciesId = species.id,
		rarity = species.rarity,
		sizeId = size.id,
		weightKg = weightKg,
		mutation = mutation,
		distanceM = input.distanceM,
		perfect = input.perfect,
		value = Catch.value(species, size, mutation),
	}
end

return table.freeze(Catch)
