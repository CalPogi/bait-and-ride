--!strict
-- Per-player, per-action cooldowns. Returns false when a request comes in too fast.

local Players = game:GetService("Players")

local last: { [Player]: { [string]: number } } = {}

Players.PlayerRemoving:Connect(function(player)
	last[player] = nil
end)

local RateLimit = {}

function RateLimit.allow(player: Player, key: string, minGap: number): boolean
	local now = os.clock()
	local byKey = last[player]
	if not byKey then
		byKey = {}
		last[player] = byKey
	end
	local prev = byKey[key]
	if prev and now - prev < minGap then
		return false
	end
	byKey[key] = now
	return true
end

return table.freeze(RateLimit)
