--!strict
--!native
--!optimize 2
-- Where the fish of a tank swim: rows at different heights, each an oval the fish of that row follow at
-- one speed, evenly spread, so none ever meets another or the glass. Every fish keeps the size its weight
-- gives it, the same as in the hand (Kiel, 2027-01-01: "it should be the same size in the tank"). So what
-- doesn't fit at once takes turns: shifts() says who swims together. Plain numbers only, so it can be
-- checked outside Roblox.

local SAND, SURFACE = 0.45, 0.65 -- studs kept free over the bottom and under the surface
local GAP = 0.7 -- between two rows: they bob 0.3 up and down
local NOSE = 0.4 -- between two fish of a row
local GLASS = 0.45 -- also room for a tail to swing
local FULL = 6 -- fish in a row at most
local STEPS = 360
local LOOKS = 24 -- places on the oval where a fish is checked against the glass
local MOMENTS = 10 -- and moments at which the fish of a row are checked against each other
local START = { 0.57, 0.3, 0, 0.42, 0.15, 0.72 } -- where each row's first fish begins, from the bottom row up
local TAU = 2 * math.pi
-- the ovals a row may take, as shares of the room inside the glass
local LENGTHS = { 0.9, 0.78, 0.66, 0.54, 0.42, 0.3 }
local DEPTHS = { 0.8, 0.64, 0.5, 0.37, 0.25, 0.14, 0.07 }

export type Loop = { a: number, b: number, time: { number }, way: { number }, lap: number }
-- A fish swims with its middle on the oval, wherever its model's origin is: a whale's is near its nose, and
-- its tail would need twice the room. `ahead`: how far its middle lies in front of that origin
export type Guest = {
	ahead: number,
	long: number,
	wide: number,
	high: number,
	middle: number,
	scale: number,
	cruise: number,
} -- at the size its weight gives
export type Lane = {
	guest: number, -- which of the guests
	loop: Loop,
	long: number,
	scale: number,
	height: number,
	ahead: number,
	speed: number,
	from: number,
	row: number,
}
type Oval = { a: number, b: number, at: { number } } -- at: x, y and heading at LOOKS moments
type Row = { list: { number }, tall: number, oval: Oval }

local TankLanes = {}

-- The oval, walked once in `steps` small steps: seconds and studs so far at a speed of 1. Slower round the
-- ends, and a fish of `long` studs at `speed` turns no faster than its size allows: a clownfish whips
-- round, a whale takes its time.
local function walk(a: number, b: number, long: number, speed: number, steps: number): Loop
	local time, way = table.create(steps + 1, 0), table.create(steps + 1, 0)
	local spin = math.clamp(8 / long, 0.3, 2.5) -- radians a second
	for i = 1, steps do
		local w = (i - 0.5) / steps * TAU
		local sw, cw = math.sin(w), math.cos(w)
		local along = math.sqrt((a * sw) ^ 2 + (b * cw) ^ 2)
		local pace = 0.62 + 0.38 * sw ^ 2
		local turn = a * b / along ^ 3 * speed * pace -- radians a second it would take
		pace /= math.sqrt(1 + (turn / spin) ^ 2)
		local ds = along * TAU / steps
		way[i + 1] = way[i] + ds
		time[i + 1] = time[i] + ds / pace
	end
	return { a = a, b = b, time = time, way = way, lap = time[steps + 1] }
end

-- After `T` seconds on the oval: the angle, the studs swum and the speed.
function TankLanes.find(loop: Loop, T: number): (number, number, number)
	local time, way = loop.time, loop.way
	local laps = math.floor(T / loop.lap)
	local q = T - laps * loop.lap
	local steps = #time - 1
	local lo, hi = 1, steps + 1
	while hi - lo > 1 do
		local mid = (lo + hi) // 2
		if time[mid] <= q then
			lo = mid
		else
			hi = mid
		end
	end
	local span = time[hi] - time[lo]
	local e = (q - time[lo]) / span
	local w = (lo - 1 + e) / steps * TAU
	return w, laps * way[steps + 1] + way[lo] + (way[hi] - way[lo]) * e, (way[hi] - way[lo]) / span
end

-- The ovals to choose from, the one that leads past most of the glass first.
local function ovals(water: Vector3): { Oval }
	local list: { Oval } = {}
	for _, p in LENGTHS do
		for _, q in DEPTHS do
			local a, b = p * (water.X / 2 - GLASS), q * (water.Z / 2 - GLASS)
			if b < a and a < 9 * b then
				local at = table.create(LOOKS * 4)
				for i = 0, LOOKS - 1 do
					local w = i / LOOKS * TAU
					local x, y = -a * math.sin(w), b * math.cos(w)
					local along = math.sqrt(x * x + y * y)
					table.insert(at, a * math.cos(w))
					table.insert(at, b * math.sin(w))
					table.insert(at, x / along)
					table.insert(at, y / along)
				end
				table.insert(list, { a = a, b = b, at = at })
			end
		end
	end
	table.sort(list, function(m, n)
		return m.a * m.b > n.a * n.b
	end)
	return list
end

-- Does it stay behind the glass all the way round, as an oval seen from above?
local function inside(water: Vector3, oval: Oval, long: number, wide: number): boolean
	local at, l, d = oval.at, long / 2, wide / 2
	for i = 0, LOOKS / 4 do -- a quarter of the lap: the others mirror it
		local x, y, cx, cy = at[i * 4 + 1], at[i * 4 + 2], at[i * 4 + 3], at[i * 4 + 4]
		if
			math.abs(x) + math.sqrt((l * cx) ^ 2 + (d * cy) ^ 2) > water.X / 2 - GLASS
			or math.abs(y) + math.sqrt((l * cy) ^ 2 + (d * cx) ^ 2) > water.Z / 2 - GLASS
		then
			return false
		end
	end
	return true
end

-- Do `n` fish as large as the largest of the row never touch on their way round?
local function apart(oval: Oval, n: number, long: number, wide: number, speed: number): boolean
	local a, b, l, d = oval.a, oval.b, long / 2, wide / 2
	local loop = walk(a, b, long, speed, 60)
	local at = table.create(n * 4)
	for look = 0, MOMENTS - 1 do -- the picture repeats after each 1/n of a lap
		for i = 0, n - 1 do
			local w = TankLanes.find(loop, (i + look / MOMENTS) / n * loop.lap)
			local x, y = -a * math.sin(w), b * math.cos(w)
			local along = math.sqrt(x * x + y * y)
			at[i * 4 + 1], at[i * 4 + 2] = a * math.cos(w), b * math.sin(w)
			at[i * 4 + 3], at[i * 4 + 4] = x / along, y / along
		end
		for i = 0, n - 2 do
			for j = i + 1, n - 1 do
				local p, q = i * 4, j * 4
				local dx, dy = at[q + 1] - at[p + 1], at[q + 2] - at[p + 2]
				local acx, acy, bcx, bcy = at[p + 3], at[p + 4], at[q + 3], at[q + 4]
				local c, s = math.abs(acx * bcx + acy * bcy), math.abs(acx * bcy - acy * bcx)
				local far, side = l + l * c + d * s + NOSE, d + l * s + d * c + NOSE
				-- two boxes are apart if one of their four sides' directions parts them
				if
					math.abs(dx * acx + dy * acy) < far
					and math.abs(dy * acx - dx * acy) < side
					and math.abs(dx * bcx + dy * bcy) < far
					and math.abs(dy * bcx - dx * bcy) < side
				then
					return false
				end
			end
		end
	end
	return true
end

-- How fast a row swims: its fish's own cruising speeds, evened out.
local function speedOf(guests: { Guest }, list: { number }): number
	local speed, long = 0, 0
	for _, i in list do
		speed += guests[i].cruise / #list
		long = math.max(long, guests[i].long)
	end
	return math.clamp(speed, 1, math.max(3.6, long / 7))
end

-- Packs as many of `order` (tallest first) as fit in the tank at once, at most `share` to a row.
-- `free` is the height still free. Adds to `rows`, and returns who is left and the free height.
local function pack(
	water: Vector3,
	choice: { Oval },
	guests: { Guest },
	order: { number },
	share: number,
	rows: { Row },
	free: number
): ({ number }, number)
	local left = table.clone(order)
	local i = 1
	while i <= #left and #rows < #START do
		local first = left[i]
		local tall = guests[first].high + GAP
		if tall > free then
			i += 1
			continue
		end
		local list: { number }, oval: Oval? = {}, nil
		local long, wide = 0, 0
		local j, misses = i, 0
		while j <= #left and #list < share and misses < 3 do
			local g = guests[left[j]]
			local l, w = math.max(long, g.long), math.max(wide, g.wide)
			table.insert(list, left[j])
			local speed = speedOf(guests, list)
			local found: Oval? = nil
			for _, each in choice do
				if
					inside(water, each, l, w) and (#list == 1 or apart(each, #list, l, w, speed))
				then
					found = each
					break
				end
			end
			if found then
				oval, long, wide = found, l, w
				table.remove(left, j)
			else
				table.remove(list)
				j += 1
				misses += 1
			end
		end
		if oval then
			table.insert(rows, { list = list, tall = tall, oval = oval })
			free -= tall
		else
			i += 1
		end
	end
	return left, free
end

-- Who swims together, and where: one list of lanes for each turn. All fish get a turn. The lighter ones
-- that still fit beside the giants of another turn swim there too, so the tank is never emptier than it
-- must be.
function TankLanes.shifts(water: Vector3, guests: { Guest }): { { Lane } }
	local choice = ovals(water)
	local room = water.Y - SAND - SURFACE
	-- a fish larger than the tank itself is the only one that shrinks
	guests = table.clone(guests)
	local order: { number } = table.create(#guests)
	for i, g in guests do
		local k = 1
		while k > 0.05 do
			local fits = g.high * k + GAP <= room
			if fits then
				fits = false
				for _, each in choice do
					if inside(water, each, g.long * k, g.wide * k) then
						fits = true
						break
					end
				end
			end
			if fits then
				break
			end
			k *= 0.97
		end
		if k < 1 then
			guests[i] = {
				ahead = g.ahead * k,
				long = g.long * k,
				wide = g.wide * k,
				high = g.high * k,
				middle = g.middle * k,
				scale = g.scale * k,
				cruise = g.cruise * k,
			}
		end
		order[i] = i
	end
	table.sort(order, function(a, b)
		local ha, hb = guests[a].high, guests[b].high
		return if ha ~= hb then ha > hb else a < b
	end)

	local turns: { { Row } } = {}
	for share = 2, FULL do -- few to a row look best, if all fit that way
		local rows: { Row } = {}
		if #pack(water, choice, guests, order, share, rows, room) == 0 then
			turns = { rows }
			break
		end
	end
	if #turns == 0 then
		local left = order
		while #left > 0 do
			local rows: { Row } = {}
			local rest, free = pack(water, choice, guests, left, FULL, rows, room)
			if #rest == #left then
				break
			end
			if #turns > 0 or #rest > 0 then
				local more: { number } = {}
				for _, i in order do
					if not table.find(left, i) or table.find(rest, i) then
						table.insert(more, i)
					end
				end
				pack(water, choice, guests, more, FULL, rows, free)
			end
			left = rest
			table.insert(turns, rows)
		end
	end

	local out: { { Lane } } = {}
	for _, rows in turns do
		table.sort(rows, function(a, b)
			return if a.tall ~= b.tall then a.tall > b.tall else a.list[1] < b.list[1]
		end)
		-- the tallest row swims in the middle, the next under it, then over it, and so on outwards
		local stack: { Row } = {}
		local free = room
		for i, row in rows do
			table.insert(stack, if i % 2 == 0 then 1 else #stack + 1, row)
			free -= row.tall
		end
		local lanes: { Lane } = {}
		local z = SAND - water.Y / 2
		for r, row in stack do
			local tall = row.tall + free / #rows
			local long = 0
			for _, i in row.list do
				long = math.max(long, guests[i].long)
			end
			local speed = speedOf(guests, row.list)
			local loop = walk(row.oval.a, row.oval.b, long, speed, STEPS)
			for j, i in row.list do
				local g = guests[i]
				table.insert(lanes, {
					guest = i,
					loop = loop,
					long = g.long,
					scale = g.scale,
					height = z + tall / 2 - g.middle,
					ahead = g.ahead,
					speed = speed,
					from = START[r] + (j - 1) / #row.list,
					row = r,
				})
			end
			z += tall
		end
		table.insert(out, lanes)
	end
	return out
end

-- How a fish swims in bursts and glides: seconds of cruising done by time t, and the speed now.
function TankLanes.swim(t: number): (number, number)
	return t + 0.3 / 0.8 * math.sin(0.8 * t), 1 + 0.3 * math.cos(0.8 * t)
end

return table.freeze(TankLanes)
