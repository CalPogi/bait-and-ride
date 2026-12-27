--!strict
-- How large a fish is, from its weight (the same sums as tools/fish/board/engine.js). A heavier kind is
-- larger, and a heavier catch of the same kind grows faster than that, so a Colossal one shows. Real
-- sizes would leave the small fish as dots beside a whale, so the steps are much smaller.

local Types = require(script.Parent.Types)

export type Box = { { number } } -- its lowest and highest corner, in the fish's own axes: forward, left, up

local FishSize = {}

-- The middle of a Normal catch.
function FishSize.usual(species: Types.Species): number
	return species.minKg + 0.4 * (species.maxKg - species.minKg)
end

function FishSize.studs(species: Types.Species, kg: number?): number
	local usual = FishSize.usual(species)
	return 2.4 * usual ^ 0.105 * ((kg or usual) / usual) ^ 0.22
end

-- How much to scale the model, whose measurements are `box`. Long thin fish run longer than round ones
-- of the same weight.
function FishSize.scale(species: Types.Species, box: Box, kg: number?): number
	local l = box[2][1] - box[1][1]
	local w = box[2][2] - box[1][2]
	local h = box[2][3] - box[1][3]
	local long = math.max(l, w, h)
	return FishSize.studs(species, kg) / math.sqrt(long * 1.56 * (l * w * h) ^ (1 / 3))
end

return table.freeze(FishSize)
