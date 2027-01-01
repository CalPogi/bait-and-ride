--!strict
-- A tank as one short text, "clownfish:0.35,phoenix-fish:21500:Gold": the server writes each player's
-- into the attribute "TankFish" so that everyone sees the fish in everyone's tank. Only what can be seen
-- goes in: kind, weight and mutation.

local Fish = require(script.Parent.Data.Fish)
local Tanks = require(script.Parent.Data.Tanks)
local Types = require(script.Parent.Types)

export type Shown = { speciesId: string, weightKg: number, mutation: string? }

local MOST = Tanks.sizes[#Tanks.sizes].holds

local TankCode = {}

TankCode.ATTRIBUTE = "TankFish"

function TankCode.write(tank: { Types.FishItem }): string
	local out: { string } = {}
	for _, item in tank do
		if #out == MOST then
			break
		end
		if Fish.byId[item.speciesId] then
			local tail = if item.mutation then ":" .. item.mutation else ""
			table.insert(out, string.format("%s:%.4g%s", item.speciesId, item.weightKg, tail))
		end
	end
	return table.concat(out, ",")
end

-- Leaves out anything it doesn't know, such as a fish from a newer server.
function TankCode.read(code: unknown): { Shown }
	local out: { Shown } = {}
	if typeof(code) ~= "string" then
		return out
	end
	for _, entry in string.split(code, ",") do
		local bits = string.split(entry, ":")
		local kg = tonumber(bits[2])
		if #out < MOST and Fish.byId[bits[1]] and kg and kg > 0 and kg < math.huge then
			table.insert(out, { speciesId = bits[1], weightKg = kg, mutation = bits[3] })
		end
	end
	return out
end

return table.freeze(TankCode)
