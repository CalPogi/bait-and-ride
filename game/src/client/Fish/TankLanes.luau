--!strict
--!native
--!optimize 2
-- Where the fish of a tank swim: rows at different heights, each an oval the fish of that row follow at
-- one speed, evenly spread, so none ever meets another or the glass. The same oval, rows and sizes as the
-- design board's tank (lanes, LOOP and drawTank in tools/fish/board/engine.js), stretched from its two
-- fish a row to a full Ocean dome of 24. Plain numbers only, so it can be checked outside Roblox.

-- The room inside the glass, in shares of the water block (its own size comes from the map).
local INSIDE = {
	loopX = 6.5 / 24.8, -- half the oval's length and depth, of the water's length and depth: narrow, so the
	loopZ = 1.9 / 13.2, -- largest fish have room to turn
	crowdX = 7.6 / 24.8, -- wider when more than FEW share the tank: all are smaller then, and need the way
	crowdZ = 2.9 / 13.2,
	longest = 12.5 / 24.8, -- the largest a fish may be, of the water's length and depth
	widest = 11 / 13.2,
	sand = 0.45, -- studs kept free over the bottom and under the surface
	surface = 0.65,
	gap = 0.7, -- between two rows: they bob 0.3 up and down
	nose = 0.4, -- between two fish of a row
	glass = 0.45, -- also room for a tail to swing
}
local FEW = 6
local STEPS = 360
local START = { 0.57, 0.3, 0, 0.42, 0.15, 0.72 } -- where each row's first fish begins, from the bottom row up
local TAU = 2 * math.pi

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
	studs: number, -- how large its weight makes it (FishSize.studs)
} -- at the size its weight gives
export type Lane = {
	scale: number,
	height: number,
	ahead: number,
	speed: number,
	from: number,
	row: number,
}

local TankLanes = {}

-- The oval for `n` fish, walked once in small steps: seconds and studs so far at a speed of 1, slower round
-- the ends.
function TankLanes.loop(water: Vector3, n: number): Loop
	local crowd = n > FEW
	local a = water.X * (if crowd then INSIDE.crowdX else INSIDE.loopX)
	local b = water.Z * (if crowd then INSIDE.crowdZ else INSIDE.loopZ)
	local time, way = table.create(STEPS + 1, 0), table.create(STEPS + 1, 0)
	for i = 1, STEPS do
		local w = (i - 0.5) / STEPS * TAU
		local ds = math.sqrt((a * math.sin(w)) ^ 2 + (b * math.cos(w)) ^ 2) * TAU / STEPS
		way[i + 1] = way[i] + ds
		time[i + 1] = time[i] + ds / (0.62 + 0.38 * math.sin(w) ^ 2)
	end
	return { a = a, b = b, time = time, way = way, lap = time[STEPS + 1] }
end

-- After `T` seconds on the oval: the angle, the studs swum and the speed.
function TankLanes.find(loop: Loop, T: number): (number, number, number)
	local time, way = loop.time, loop.way
	local laps = math.floor(T / loop.lap)
	local q = T - laps * loop.lap
	local lo, hi = 1, STEPS + 1
	while hi - lo > 1 do
		local mid = (lo + hi) // 2
		if time[mid] <= q then
			lo = mid
		else
			hi = mid
		end
	end
	local e = (q - time[lo]) / (time[hi] - time[lo])
	local w = (lo - 1 + e) / STEPS * TAU
	local sw = math.sin(w)
	return w, laps * way[STEPS + 1] + way[lo] + (way[hi] - way[lo]) * e, 0.62 + 0.38 * sw * sw
end

-- Where a fish is at a share of the lap, and which way it heads.
local function spot(loop: Loop, share: number): (number, number, number, number)
	local w = TankLanes.find(loop, share * loop.lap)
	local x, y = -loop.a * math.sin(w), loop.b * math.cos(w)
	local speed = math.sqrt(x * x + y * y)
	return loop.a * math.cos(w), loop.b * math.sin(w), x / speed, y / speed
end

-- How large (1 = as it is) a fish may be to stay behind the glass all the way round, as an oval seen
-- from above.
local function behindGlass(water: Vector3, loop: Loop, g: Guest): number
	local least = math.huge
	for i = 0, 7 do -- a quarter of the lap: the others mirror it
		local x, y, cx, cy = spot(loop, i / 28)
		local l, d = g.long / 2, g.wide / 2
		local ex = math.sqrt((l * cx) ^ 2 + (d * cy) ^ 2)
		local ey = math.sqrt((l * cy) ^ 2 + (d * cx) ^ 2)
		least = math.min(
			least,
			(water.X / 2 - INSIDE.glass - math.abs(x)) / ex,
			(water.Z / 2 - INSIDE.glass - math.abs(y)) / ey
		)
	end
	return least
end

-- How large two boxes may be, seen from above, before they touch: the best of the four directions that
-- could keep them apart. (cx, cy) is where each heads, l and d half its length and width.
local function clear(
	dx: number,
	dy: number,
	acx: number,
	acy: number,
	al: number,
	ad: number,
	bcx: number,
	bcy: number,
	bl: number,
	bd: number
): number
	local c, s = math.abs(acx * bcx + acy * bcy), math.abs(acx * bcy - acy * bcx)
	return math.max(
		(math.abs(dx * acx + dy * acy) - INSIDE.nose) / (al + bl * c + bd * s),
		(math.abs(dy * acx - dx * acy) - INSIDE.nose) / (ad + bl * s + bd * c),
		(math.abs(dx * bcx + dy * bcy) - INSIDE.nose) / (bl + al * c + ad * s),
		(math.abs(dy * bcx - dx * bcy) - INSIDE.nose) / (bd + al * s + ad * c)
	)
end

-- Where the fish of a row of `n` are at 24 moments of the lap: x, y and heading of each, one after another.
local function places(loop: Loop, n: number): { number }
	local list = table.create(24 * n * 4)
	for step = 0, 23 do
		for i = 1, n do
			local x, y, cx, cy = spot(loop, step / 24 + i / n)
			table.insert(list, x)
			table.insert(list, y)
			table.insert(list, cx)
			table.insert(list, cy)
		end
	end
	return list
end

-- Do the fish of one row never touch on their way round? `at` is its places().
local function apart(at: { number }, row: { Guest }, fit: { number }): boolean
	local n = #row
	for step = 0, 23 do
		for i = 1, n do
			local p = (step * n + i - 1) * 4
			local ax, ay, acx, acy = at[p + 1], at[p + 2], at[p + 3], at[p + 4]
			local a, ka = row[i], fit[i]
			for j = i + 1, n do
				local q = (step * n + j - 1) * 4
				local bx, by, bcx, bcy = at[q + 1], at[q + 2], at[q + 3], at[q + 4]
				local b, kb = row[j], fit[j]
				local most = clear(
					bx - ax,
					by - ay,
					acx,
					acy,
					a.long / 2 * ka,
					a.wide / 2 * ka,
					bcx,
					bcy,
					b.long / 2 * kb,
					b.wide / 2 * kb
				)
				if most < 1 then
					return false
				end
			end
		end
	end
	return true
end

-- Splits `n` fish over `rows`; the first rows get the tallest fish, and fewer of them.
local function split(n: number, rows: number): { number }
	local counts = table.create(rows, n // rows)
	if n <= 6 and rows == math.ceil(n / 2) then -- the board's own order: two and two, the last row what is left
		for i = 1, rows do
			counts[i] = math.min(2, n - 2 * (i - 1))
		end
		return counts
	end
	for i = 1, n % rows do
		counts[rows + 1 - i] += 1
	end
	return counts
end

-- A place for every guest, in the order given.
function TankLanes.plan(water: Vector3, loop: Loop, guests: { Guest }): { Lane }
	local n = #guests
	local lanes: { Lane } = table.create(n)
	if n == 0 then
		return lanes
	end
	-- none may be longer or wider than the tank allows
	local fit = table.create(n, 1)
	local order: { number } = table.create(n)
	for i, g in guests do
		fit[i] = math.min(
			1,
			water.X * INSIDE.longest / g.long,
			water.Z * INSIDE.widest / g.wide,
			behindGlass(water, loop, g)
		)
		order[i] = i
	end
	-- a fish the glass holds back (a whale) also holds back the lighter ones, so none looks larger than it
	table.sort(order, function(a, b)
		local sa, sb = guests[a].studs, guests[b].studs
		return if sa ~= sb then sa > sb else a < b
	end)
	local most = math.huge
	for _, i in order do
		most = math.min(most, guests[i].studs * fit[i])
		fit[i] = most / guests[i].studs
	end
	local function high(i: number): number
		return guests[i].high * fit[i]
	end
	table.sort(order, function(a, b)
		local ha, hb = high(a), high(b)
		return if ha ~= hb then ha > hb else a < b
	end)

	-- When it gets full, all shrink, the largest most: a small one would vanish if all shrank alike, and
	-- the heavier one still stays the larger. `press` is how hard: 0 leaves them as they are. It counts from
	-- the size their weight gives, so one the glass already holds back isn't shrunk twice.
	local function pressed(press: number): { number }
		local out = table.create(n, 1)
		for i, g in guests do
			out[i] = math.min(fit[i], 1 / (1 + press * g.studs))
		end
		return out
	end
	local room = water.Y - INSIDE.sand - INSIDE.surface
	local known: { [number]: { number } } = {}
	local function fits(rows: number, size: { number }): boolean
		local counts = split(n, rows)
		local sum, i = INSIDE.gap * rows, 1
		for _, count in counts do
			local tall = 0
			for j = i, i + count - 1 do
				tall = math.max(tall, guests[order[j]].high * size[order[j]])
			end
			sum += tall
			i += count
		end
		if sum > room then
			return false
		end
		i = 1
		for _, count in counts do
			if count > 1 then
				local row, sizes = {}, {}
				for j = i, i + count - 1 do
					table.insert(row, guests[order[j]])
					table.insert(sizes, size[order[j]])
				end
				known[count] = known[count] or places(loop, count)
				if not apart(known[count], row, sizes) then
					return false
				end
			end
			i += count
		end
		return true
	end

	-- the number of rows that lets the fish be largest
	local least, rows = math.huge, 1
	for r = if n <= 6 then math.ceil(n / 2) else math.ceil(n / 6), math.min(n, #START) do
		if fits(r, fit) then
			least, rows = 0, r
			break
		end
		local lo, hi = 0, math.min(least, 4)
		if not fits(r, pressed(hi)) then
			continue
		end
		for _ = 1, 14 do
			local mid = (lo + hi) / 2
			if fits(r, pressed(mid)) then
				hi = mid
			else
				lo = mid
			end
		end
		least, rows = hi, r
	end
	local size = pressed(if least == math.huge then 4 else least)
	local function tallOf(first: number, count: number): number
		local tall = 0
		for j = first, first + count - 1 do
			tall = math.max(tall, guests[order[j]].high * size[order[j]])
		end
		return tall
	end

	-- the tallest row swims in the middle, the next under it, then over it, and so on outwards
	local counts = split(n, rows)
	local stack: { number } = {}
	for i = 1, rows do
		if i % 2 == 0 then
			table.insert(stack, 1, i)
		else
			table.insert(stack, i)
		end
	end
	local begins, sum, i = {}, 0, 1
	for r, count in counts do
		begins[r] = i
		sum += tallOf(i, count)
		i += count
	end
	local spare = (room - sum) / rows
	local z = INSIDE.sand - water.Y / 2
	for row, r in stack do
		local first, count = begins[r], counts[r]
		local tall = tallOf(first, count) + spare
		local speed = 0
		for j = first, first + count - 1 do
			local g = order[j]
			speed += guests[g].cruise * size[g] / count
		end
		for j = first, first + count - 1 do
			local g = order[j]
			local k = size[g]
			lanes[g] = {
				scale = guests[g].scale * k,
				height = z + tall / 2 - guests[g].middle * k,
				ahead = guests[g].ahead * k,
				speed = math.clamp(speed, 1, 3.6),
				from = START[row] + (j - first) / count,
				row = row,
			}
		end
		z += tall
	end
	return lanes
end

-- How a fish swims in bursts and glides: seconds of cruising done by time t, and the speed now.
function TankLanes.swim(t: number): (number, number)
	return t + 0.3 / 0.8 * math.sin(0.8 * t), 1 + 0.3 * math.cos(0.8 * t)
end

return table.freeze(TankLanes)
