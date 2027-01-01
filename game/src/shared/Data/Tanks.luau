--!strict
-- The aquarium's six sizes (Brain/Decisions, 2026-12-14): one tank that grows. The first upgrades cost
-- coins; the biggest ones also need rebirths. profile.tankSlots holds how many fish the tank holds.

export type Tank = {
	id: string, -- also the name of its picture
	name: string,
	holds: number,
	price: number,
	rebirth: number, -- rebirths needed before it can be bought
}

local sizes: { Tank } = {
	{ id = "tank-1-fishbowl", name = "Fishbowl", holds = 3, price = 0, rebirth = 0 },
	{ id = "tank-2-small", name = "Small tank", holds = 5, price = 50_000, rebirth = 0 },
	{ id = "tank-3-big", name = "Big tank", holds = 8, price = 2_000_000, rebirth = 0 },
	{ id = "tank-4-reef", name = "Reef tank", holds = 12, price = 100_000_000, rebirth = 1 },
	{ id = "tank-5-deep", name = "Deep tank", holds = 16, price = 1_000_000_000, rebirth = 3 },
	{ id = "tank-6-dome", name = "Ocean dome", holds = 24, price = 12_000_000_000, rebirth = 5 },
}

local Tanks = {}

Tanks.sizes = sizes

-- The smallest size that holds this many fish (the biggest one if none does). Saves from the old
-- one-slot-at-a-time tank round up to a size, so nobody loses room.
function Tanks.indexFor(slots: number): number
	for i, tank in sizes do
		if tank.holds >= slots then
			return i
		end
	end
	return #sizes
end

return table.freeze(Tanks)
