--!strict
-- Surf Shack (board 4.10): rides, buy only. Uses the Shop's board layout (no tabs) until the
-- Surf board gets its own measured spec.

local Shop = require(script.Parent.Shop)

local Screen = {}
Screen.title = "Surf Shack"
Screen.fullPanel = true

function Screen.build(ctx)
	return Shop.layout(
		ctx,
		{ "Rides" },
		"Buy rides here, <b>equip them from your Bag.</b> A fish tows you on your ride."
	)
end

return Screen
