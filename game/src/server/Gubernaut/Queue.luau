--!strict
-- What waits to be told to the panel. It has a limit, so a panel that is down never fills the server's memory.

local LIMITS = {
	joins = 200,
	leaves = 200,
	points = 200,
	errors = 20,
	cheats = 20,
	troubles = 20,
	helps = 20,
	buys = 100,
	moments = 50,
	results = 50,
}

local Queue = {}
Queue.__index = Queue

export type Queue = typeof(setmetatable({} :: { lists: { [string]: { any } } }, Queue))

function Queue.new(): Queue
	return setmetatable({ lists = {} }, Queue)
end

function Queue.add(self: Queue, kind: string, what: any)
	local list = self.lists[kind]
	if not list then
		list = {}
		self.lists[kind] = list
	end
	table.insert(list, what)
	-- Twice as much may wait here as goes in one call. Then the oldest goes.
	if #list > LIMITS[kind] * 2 then
		table.remove(list, 1)
	end
end

-- Only so many of each in one call; the rest goes with the next one.
function Queue.take(self: Queue): { [string]: any }
	local out: { [string]: any } = {}
	for kind, list in self.lists do
		local max = LIMITS[kind]
		if #list <= max then
			out[kind] = list
			self.lists[kind] = nil
		else
			out[kind] = table.move(list, 1, max, 1, {})
			self.lists[kind] = table.move(list, max + 1, #list, 1, {})
		end
	end
	return out
end

function Queue.putBack(self: Queue, batch: { [string]: any })
	for kind, list in batch do
		local later = self.lists[kind] or {}
		local all = table.move(later, 1, #later, #list + 1, table.clone(list))
		while #all > LIMITS[kind] * 2 do
			table.remove(all, 1)
		end
		self.lists[kind] = all
	end
end

-- 0 to 99 for this player and feature. Each feature picks other players.
function Queue.bucket(userId: number, id: string): number
	local h = 5381
	for _, b in { string.byte(id .. ":" .. tostring(userId), 1, -1) } do
		h = (h * 33 + b) % 2147483647
	end
	return h % 100
end

return Queue
