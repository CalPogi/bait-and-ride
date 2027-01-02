--!strict
-- Puts an older save of a player in place of the newer one, for the admin panel (Systems/AdminPanel).
-- What was paid for with Robux is never lost by it: bought since then, it is handed out again.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Types = require(ReplicatedStorage.Shared.Types)
local StoreData = require(ReplicatedStorage.Shared.Data.Store)
local Grant = require(script.Parent.Grant)

type Profile = Types.PlayerProfile

local Rewind = {}
Rewind.RECEIPTS_KEPT = 100

-- Remembers a receipt and what it bought, newest last.
function Rewind.remember(p: Profile, receipt: string, itemId: string)
	table.insert(p.receipts, receipt)
	p.paid[receipt] = itemId
	while #p.receipts > Rewind.RECEIPTS_KEPT do
		p.paid[table.remove(p.receipts, 1) :: string] = nil
	end
end

-- Changes `old` into the save to go on with. `now` is only read.
function Rewind.merge(old: Profile, now: Profile, time: number): Profile
	-- Not part of the play: kept as it is now.
	old.settings = now.settings
	old.seen = now.seen
	old.passes = now.passes
	old.robuxSpent = now.robuxSpent
	-- Numbers that name fish are never used twice.
	old.nextUid = math.max(old.nextUid, now.nextUid)
	-- The tank goes on from here, or it would pay for all the time in between.
	old.tankSettledAt = time
	for id in now.bought do
		old.bought[id] = true
	end
	for _, receipt in now.receipts do
		if not table.find(old.receipts, receipt) then
			local item = StoreData.byId[now.paid[receipt] or ""]
			Rewind.remember(old, receipt, now.paid[receipt] or "")
			for _, reward in if item and item.grants then item.grants else {} do
				Grant.give(old, reward)
			end
		end
	end
	return old
end

return table.freeze(Rewind)
