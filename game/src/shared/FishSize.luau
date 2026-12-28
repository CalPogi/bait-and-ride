--!strict
-- How large a fish is. Only its weight decides (the same sums as tools/fish/board/engine.js): a heavier
-- fish is always longer, whatever its kind. Up to a tonne, twice the weight is a seventh more in length: that
-- is where most catches are, and the difference has to show. Over a tonne it hardly grows: about 11 studs
-- is the most that can turn round in a tank 13.2 deep.

local Types = require(script.Parent.Types)

export type Box = { { number } } -- its lowest and highest corner, in the fish's own axes: forward, left, up

local LIGHT, HEAVY = 0.2, 0.03 -- how fast size grows with weight, under and over a tonne
local TONNE = 1000
local ROUND = 0.1 -- how much its bulk counts beside its length: 0 is length alone

local FishSize = {}
-- Is it held over the head, or in both hands in front? In studs: from 5.2 long, or when it is more than 2.4
-- tall, because in front it would cover the player's face. The catch and carrying both ask here.
local LONG, TALL = 5.2, 2.4
function FishSize.overhead(long: number, tall: number): boolean
	return math.max(long, tall) >= LONG or tall > TALL
end

-- The middle of a Normal catch.
function FishSize.usual(species: Types.Species): number
	return species.minKg + 0.4 * (species.maxKg - species.minKg)
end

function FishSize.studs(species: Types.Species, kg: number?): number
	local weight = kg or FishSize.usual(species)
	return 2.46 * math.min(weight, TONNE) ^ LIGHT * math.max(weight / TONNE, 1) ^ HEAVY
end

-- How much to scale the model, whose measurements are `box`. Its longest side is what one sees as its size,
-- so that follows the weight; a long thin fish runs only a little longer than a round one.
function FishSize.scale(species: Types.Species, box: Box, kg: number?): number
	local l = box[2][1] - box[1][1]
	local w = box[2][2] - box[1][2]
	local h = box[2][3] - box[1][3]
	local long = math.max(l, w, h)
	local bulk = 1.45 * (l * w * h) ^ (1 / 3)
	return FishSize.studs(species, kg) / (long ^ (1 - ROUND) * bulk ^ ROUND)
end

return table.freeze(FishSize)
