--!strict
-- Pure catch logic: cast power → distance → rarity → species → size → weight → value.
-- No Roblox services, so the server can run it authoritatively and tests can call it directly.
-- Pass a Random so results are reproducible in tests.

local Types = require(script.Parent.Types)
local Config = require(script.Parent.Config)
local Rarities = require(script.Parent.Data.Rarities)
local Fish = require(script.Parent.Data.Fish)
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

-- Highest rarity whose water band the cast reached, then luck can bump it up one step.
function Catch.rarityAt(
	distanceM: number,
	luck: number,
	rng: Random,
	maxUpdate: number
): Types.RarityId
	local km = distanceM / 1000
	local best = Rarities.list[1]
	for _, r in Rarities.list do
		local available = Fish.byRarity[r.id] ~= nil
		if available and km > r.minKm then
			best = r
		end
	end
	-- Most bites in a band are the band's own rarity; some are one tier lower.
	local roll = rng:NextNumber()
	local stepDownChance = math.max(0.1, 0.45 - luck * 0.2)
	if roll < stepDownChance and best.order > 1 then
		best = Rarities.list[best.order - 1]
	end
	-- Ignore rarities whose species belong to updates not yet released.
	while best.order > 1 do
		local pool = Fish.byRarity[best.id]
		local ok = false
		if pool then
			for _, s in pool do
				if s.update <= maxUpdate then
					ok = true
					break
				end
			end
		end
		if ok then
			break
		end
		best = Rarities.list[best.order - 1]
	end
	return best.id
end

function Catch.pickSpecies(rarity: Types.RarityId, zoneUpdate: number, rng: Random): Species
	local pool = Fish.byRarity[rarity]
	local candidates: { Species } = {}
	for _, s in pool do
		if s.update == zoneUpdate then
			table.insert(candidates, s)
		end
	end
	if #candidates == 0 then
		candidates = pool
	end
	return candidates[rng:NextInteger(1, #candidates)]
end

function Catch.rollSize(rng: Random, weightBonus: number): Size
	local total = 0
	for _, s in Sizes.list do
		total += s.chance
	end
	local roll = rng:NextNumber() * total * (1 - math.clamp(weightBonus, 0, 0.5))
	-- weightBonus shrinks the roll toward the end of the list (bigger sizes) by reversing it.
	for i = #Sizes.list, 1, -1 do
		local s = Sizes.list[i]
		roll -= s.chance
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
	zoneUpdate: number, -- which map the player is fishing in
	maxUpdate: number, -- highest released update
}

function Catch.roll(input: RollInput, rng: Random): CatchResult
	local rarity = Catch.rarityAt(input.distanceM, input.luck, rng, input.maxUpdate)
	local species = Catch.pickSpecies(rarity, input.zoneUpdate, rng)
	local size = Catch.rollSize(rng, input.weightBonus)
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
