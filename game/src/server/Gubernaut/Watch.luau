--!strict
-- Looks for two things: money that comes too fast, and errors in your scripts.

local Watch = {}

type Money = { id: string, maxPerMinute: number? }
type Seen = {
	log: { { t: number, m: { [string]: number }, sum: any } }, -- the last minute
	kept: { { slot: string, t: number, unix: number, sum: any } }, -- moments that can be rewound to
	did: { [string]: number },
	quiet: number, -- after one find, not again for a while
	earned: { [string]: number }, -- what the game itself said it paid out
	stamp: string,
	fresh: boolean?, -- start over: what they have just changed for a good reason
}
local seen: { [number]: Seen } = {}
local best: { [string]: { [number]: number } } = {} -- most made in a minute, for each money and player

function Watch.start(userId: number, sum: any)
	seen[userId] = {
		log = { { t = os.clock(), m = table.clone(sum.m), sum = sum } },
		kept = {},
		did = {},
		quiet = 0,
		earned = {},
		stamp = "",
		fresh = true,
	}
end
-- Money the game paid out and stands for. It is never taken for cheating.
function Watch.earned(userId: number, money: string, amount: number)
	local s = seen[userId]
	if s then
		s.earned[money] = (s.earned[money] or 0) + amount
	end
end
-- Their save changed for a good reason: bought with Robux, or put back from the panel.
function Watch.calm(userId: number)
	local s = seen[userId]
	if s then
		s.fresh = true
	end
end
function Watch.stop(userId: number)
	seen[userId] = nil
end
function Watch.did(userId: number, what: string, times: number)
	local s = seen[userId]
	if s then
		s.did[what] = (s.did[what] or 0) + times
	end
end
function Watch.kept(userId: number, slot: string)
	local s = seen[userId]
	if s then
		local last = s.log[#s.log]
		table.insert(
			s.kept,
			{ slot = slot, t = os.clock(), unix = DateTime.now().UnixTimestamp, sum = last.sum }
		)
		if #s.kept > 20 then
			table.remove(s.kept, 1)
		end
	end
end

-- More in a minute than the game allows? Says what, how fast, and the last moment before it.
-- worth, most and stamp come from the setup, if the game has them (see Setup.worth).
function Watch.look(
	userId: number,
	sum: any,
	money: { Money },
	worth: { [string]: number }?,
	most: { [string]: number }?,
	stamp: string?
): any?
	local s = seen[userId]
	if not s then
		return nil
	end
	local t = os.clock()
	local have: { [string]: number } = {}
	for _, k in money do
		have[k.id] = ((worth and worth[k.id]) or sum.m[k.id] or 0) - (s.earned[k.id] or 0)
	end
	if s.fresh or s.stamp ~= (stamp or "") then
		s.fresh, s.stamp = nil, stamp or ""
		table.clear(s.log)
	end
	table.insert(s.log, { t = t, m = have, sum = sum })
	while #s.log > 2 and t - s.log[1].t > 60 do
		table.remove(s.log, 1)
	end
	local found = nil
	for _, k in money do
		-- From the lowest point of the last minute: spending first must not hide it.
		local low, at = math.huge, 1
		for i, e in s.log do
			if (e.m[k.id] or 0) < low then
				low, at = e.m[k.id] or 0, i
			end
		end
		-- The jump began after the last time it was still about that low.
		for i = at, #s.log do
			if (s.log[i].m[k.id] or 0) - low <= math.max(1, have[k.id] - low) * 0.02 then
				at = i
			end
		end
		local gained = have[k.id] - low
		local limit = (most and most[k.id]) or k.maxPerMinute or 0
		local top = best[k.id] or {}
		best[k.id] = top
		if limit > 0 and gained > limit and t > s.quiet then
			local next = 0
			for id, n in top do
				if id ~= userId and n <= limit then
					next = math.max(next, n)
				end
			end
			local began = s.log[at].t
			local slot, unix, was = nil, nil, nil
			for _, c in s.kept do
				if c.t <= began then
					slot, unix, was = c.slot, c.unix, c.sum
				end
			end
			local note, times = "", 0
			for what, n in s.did do
				if n > times then
					note, times = what, n
				end
			end
			found = {
				money = k.id,
				before = math.floor(s.log[at].sum.m[k.id] or 0),
				gained = math.floor(gained),
				secs = math.max(1, math.ceil(t - began)),
				note = note,
				times = times,
				next = math.floor(next),
				most = math.floor(limit),
				slot = slot,
				at = unix,
				sum = was,
			}
			s.quiet = t + 600
		end
		top[userId] = math.max(top[userId] or 0, gained)
	end
	if t - s.log[1].t > 50 then
		table.clear(s.did)
	end
	return found
end

-- ---------- errors

type Err = {
	script: string,
	line: number,
	msg: string,
	n: number,
	first: number,
	last: number,
	users: { number },
}
local errors: { [string]: Err } = {}
local count = 0

local function note(message: string, source: string, line: number, userId: number?)
	local k = `{source}:{line}`
	local t = DateTime.now().UnixTimestamp
	local e = errors[k]
	if not e then
		if count >= 20 then
			return
		end
		count += 1
		e = {
			script = source,
			line = line,
			msg = string.sub(message, 1, 300),
			n = 0,
			first = t,
			last = t,
			users = {},
		}
		errors[k] = e
	end
	e.n += 1
	e.last = t
	if userId and #e.users < 50 and not table.find(e.users, userId) then
		table.insert(e.users, userId)
	end
end

-- An error your game already caught, for the player it happened to. Kit.error calls this.
function Watch.error(message: string, source: string?, userId: number?)
	local where, line, text = string.match(message, "([%w_]+):(%d+): (.*)$")
	note(text or message, source or where or "Script", tonumber(line) or 0, userId)
end
function Watch.errors(context: any, _add: (Err) -> ())
	context.Error:Connect(function(message: string, _trace: string, source: Instance?)
		local line = string.match(message, ":(%d+):")
		local text = string.match(message, ":%d+: (.*)$")
		note(text or message, if source then source.Name else "Script", tonumber(line) or 0, nil)
	end)
end
function Watch.flush(queue: any)
	for _, e in errors do
		queue:add("errors", e)
	end
	table.clear(errors)
	count = 0
end

return Watch
