--!strict
-- Weigh-in size classes. A catch rolls a size, then a weight inside that size's slice of the
-- species range. Heavier = physically larger model (scale follows weight).

local Types = require(script.Parent.Parent.Types)

type Size = Types.Size

local list: { Size } = {
	{ id = "Small", chance = 25, weightScale = NumberRange.new(0, 0.2), valueMult = 0.7 },
	{ id = "Normal", chance = 50, weightScale = NumberRange.new(0.2, 0.6), valueMult = 1 },
	{ id = "Big", chance = 18, weightScale = NumberRange.new(0.6, 0.8), valueMult = 1.5 },
	{ id = "Huge", chance = 6, weightScale = NumberRange.new(0.8, 0.95), valueMult = 2.5 },
	{ id = "Colossal", chance = 1, weightScale = NumberRange.new(0.95, 1), valueMult = 5 },
}

local byId: { [string]: Size } = {}
for _, s in list do
	table.freeze(s)
	byId[s.id] = s
end

return table.freeze({
	list = table.freeze(list),
	byId = table.freeze(byId),
})
