--!strict
-- The fish a player carries, as one short text in the attribute "Carrying": "<uid>|<kind:kg:mutation>".
-- The server writes it, every client draws it (Controllers/Carry).

local TankCode = require(script.Parent.TankCode)
local Types = require(script.Parent.Types)

local CarryCode = {}

CarryCode.ATTRIBUTE = "Carrying"

function CarryCode.write(item: Types.FishItem): string
	return `{item.uid}|{TankCode.write({ item })}`
end

-- The fish and its uid in the owner's Bag, or nothing.
function CarryCode.read(code: unknown): (TankCode.Shown?, string?)
	if typeof(code) ~= "string" then
		return nil, nil
	end
	local uid, fish = string.match(code, "^([^|]+)|(.+)$")
	return TankCode.read(fish)[1], uid
end

return table.freeze(CarryCode)
