--!strict
-- The board stall opens the shop on its boards: one shop, one look.

local Shop = require(script.Parent.Shop)

local Screen = {}
Screen.title = "Boards"
Screen.canvas = true

function Screen.build(ctx)
	local args: { [string]: any } = { tab = "Boards" }
	return Shop.build({ body = ctx.body, args = args, close = ctx.close, open = ctx.open })
end

return Screen
