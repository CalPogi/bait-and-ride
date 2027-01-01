--!strict
--!native
-- The shape of the sea and of the big wave, as in the film Kiel approved (tools/mockup/catch/realwater.js).
-- Only numbers: no Roblox services, so the server and the tests can use it too. Everything is in the lane's
-- space (see client/Ride/Stage): -Z straight out to sea, +X to the right, Y up from still water, zero in the
-- middle of the map. `t` is the sea's clock in seconds; on a client take it from Sea.now().
--
--   SeaShape.height(x, z, t)   the open sea, with the small weak waves that run in to the islands
--   SeaShape.skin(w, q, k)     a place on the big wave: x, y, z
--   SeaShape.face(w, q, s)     the same by the ride's own measure: s is 0 at the foot of the wall, 1 at the lip

local WaveSkin = require("./Data/WaveSkin") -- by path, so plain luau can run the tests
local WaveLight = require("./Data/WaveLight")

local sin, cos, sqrt, exp, abs, floor, max, min, clamp =
	math.sin, math.cos, math.sqrt, math.exp, math.abs, math.floor, math.max, math.min, math.clamp
local TAU = math.pi * 2

local function ease(a: number, b: number, x: number): number
	local u = clamp((x - a) / (b - a), 0, 1)
	return u * u * (3 - 2 * u)
end
local function mix(a: number, b: number, u: number): number
	return a + (b - a) * u
end

local SeaShape = {}

local DOCK, H = 247, 60 -- H: how high the film's wave is, from still water to where its top would be
local GRAVITY = 9.81 / 0.28 -- a stud is 0.28 m
SeaShape.H = H
SeaShape.high, SeaShape.wider = H, 0 -- this ride's wave: its height, and how much further out its foot is
local LANDS = WaveSkin.LANDS -- this far behind the break the lip hits the water: the tube lies between
SeaShape.SPEED = sqrt(GRAVITY * 2.28 * H) -- how fast a breaking wave this high runs, studs a second
SeaShape.HOME = -14.14 -- x of the crest during the ride

-- ---------- the open sea: four wave trains, each at the speed its length gives it ----------
type Train = { a: number, b: number, kx: number, kz: number, w: number, ph: number }
local TRAINS: { Train } = {}
for i, v in { { 230, 2.3, 0 }, { 150, 1.5, 0.34 }, { 96, 1, -0.42 }, { 61, 0.6, 0.62 } } do
	local k = TAU / v[1]
	TRAINS[i] = {
		a = v[2],
		b = 0.5 * k * v[2] * v[2], -- makes the tops sharper than the troughs
		kx = k * cos(v[3]),
		kz = k * sin(v[3]),
		w = sqrt(GRAVITY * k),
		ph = (i - 1) * 2.1,
	}
end
SeaShape.TRAINS = TRAINS

-- slid: how far it has slid under the wave, kept: how much of that counts
local function open(x: number, z: number, t: number, slid: number, kept: number): number
	local y = 0
	for _, T in TRAINS do
		local p = T.kx * x + T.kz * z - T.w * t + T.ph
		local c = cos(p)
		if slid > 0 then
			c += (cos(p + T.kx * slid) - c) * kept
		end
		y += c * (T.a + 2 * T.b * c) - T.b
	end
	return y
end

-- How much of the swell is left: little among the islands, all of it far out. r: studs from the middle.
function SeaShape.shelter(r: number): number
	return mix(0.1, 1, ease(290, 680, r))
end

-- Small weak waves that run in to the islands. ix, iz: x / r and z / r, which way it is from the middle.
local GAP, RUN = 230, 24 -- studs between two of them, studs a second
function SeaShape.shore(r: number, ix: number, iz: number, t: number): number
	if r < 235 or r > 700 then
		return 0
	end
	local bend = r + 22 * sin(3 * ix + 4 * iz + 1) + 9 * sin(11 * ix - 6 * iz)
	local u = (bend + RUN * t) / GAP
	local n = floor(u + 0.5)
	local d = (u - n) * GAP -- from the nearest crest; more is further out
	local wide = if d < 0 then 24 else 42 -- steeper on the side it runs to
	local y = exp(-(d / wide) ^ 2) * ease(700, 500, bend) * ease(240, 300, r)
	return 2.6 * y * (0.62 + 0.38 * sin(2.3 * n + 5 * ix - 3 * iz))
end

SeaShape.ease = ease
-- How far the sea's sheet is raised to the camera's height, by studs from the camera: all in the haze.
local EDGE = { 1600, 1850 } -- the haze is complete at 1600: Sea/Sky
function SeaShape.rim(x: number, z: number): number
	return ease(EDGE[1], EDGE[2], sqrt(x * x + z * z))
end

function SeaShape.height(x: number, z: number, t: number): number
	local r = sqrt(x * x + z * z)
	local far = 1 / max(r, 1)
	return SeaShape.shelter(r) * open(x, z, t, 0, 1) + SeaShape.shore(r, x * far, z * far, t)
end

-- ---------- the big wave ----------
export type Wave = {
	z: number, -- where along the lane it is breaking
	t: number, -- the sea's clock
	lock: number, -- the moment on that clock when it reaches the rider; before, it comes in from the left
	size: number, -- 0: not there, 1: full
	form: Form?, -- the same table for the whole ride; without it the wave is the film's
}
-- What kind of wave it is, each from 0 to 1; 0.5 is the film's.
export type Form = {
	seed: number, -- where its high and low places come
	big: number, -- how high
	steep: number, -- a long, lazy slope or a hollow, upright wall
	wild: number, -- how much height, line and steepness change along the way
}
local USUAL: Form = { seed = 0.5, big = 0.5, steep = 0.5, wild = 0.5 }
SeaShape.usual = USUAL -- for waves without a form
-- What follows from the form. Made once a ride: see SeaShape.shape.
local form: Form? = nil
local high, run = H, SeaShape.SPEED -- the wave's height, and how fast a wave this high runs
local rough, wilder = 0.3, 0 -- how much of the unevenness counts; 0 to 1 what is wilder than the film's
local steeper = 0 -- -1 to 1
local turn = 0 -- moves the high and low places

-- The crest stands at this x. It runs in until `lock`; from then on the view travels with it.
function SeaShape.crestX(w: Wave): number
	return SeaShape.HOME - SeaShape.SPEED * max(0, w.lock - w.t)
end
-- How far the sea has slid under the wave since then.
function SeaShape.slide(w: Wave): number
	SeaShape.shape(w)
	return run * max(0, w.t - w.lock)
end
-- As the wave dies the swell goes back to where the calm sea has it, or it would jump when that takes over.
function SeaShape.kept(w: Wave): number
	return ease(0, 0.6, w.size)
end
-- q: studs along the crest from where it breaks (+ is where it has broken). Gives its height and its x.
function SeaShape.crest(w: Wave, q: number): (number, number)
	SeaShape.shape(w)
	local a = 1 - ease(-70, 120, abs(q - LANDS / 2) - LANDS)
	-- its high and low places belong to the sea: the rider passes them, they do not come along
	local z = q + w.z
	local h = mix(
		0.96 + 0.26 * sin(z * 0.0125 + 1 + turn) + 0.07 * sin(z * 0.029 + 2.3 * turn),
		1,
		a * 0.6 * (1 - wilder)
	)
	local line = 26 * sin(z * 0.0062 + 0.6 + 1.7 * turn) * (1 - a * (1 - wilder))
	if wilder > 0 then
		line += wilder * (24 * sin(z * 0.0062 + 0.6 + 1.7 * turn) + 20 * sin(
			z * 0.0145 + 3.1 * turn
		))
	end
	local out = ease(-DOCK - 5, -DOCK - 130, z) * clamp(w.size, 0, 1)
	-- it grows out of nothing, so that taking over from the calm sea does not show
	local least = mix(0.001, 0.03, ease(0, 0.1, w.size))
	return high * (1 + (h - 1) * rough - 0.07 * wilder) * mix(least, 1, out),
		SeaShape.crestX(w) + 0.4 * line
end
-- What the wave leaves of the swell around it, by x from the crest.
function SeaShape.hush(w: Wave, fromCrest: number): number
	return mix(1, mix(0.12, 1, ease(60, 330, abs(fromCrest - 40))), clamp(w.size, 0, 1))
end

-- The sea around the wave, where the wave's own skin is not counted.
function SeaShape.around(w: Wave, x: number, z: number): number
	local r = sqrt(x * x + z * z)
	local far = 1 / max(r, 1)
	return SeaShape.shelter(r)
			* SeaShape.hush(w, x - SeaShape.crestX(w))
			* open(x, z, w.t, SeaShape.slide(w), SeaShape.kept(w))
		+ SeaShape.shore(r, x * far, z * far, w.t)
end

-- The wave's points by rows (Q) and columns (K): what client/Sea/Wave draws and where the board stands, so the two
-- always agree. The light sea (SeaShape.use) keeps some of the rows and columns, for devices that are too slow.
export type Skin = {
	Q: { number },
	K: { number },
	FLAT: { number },
	X: { number },
	Y: { number },
	FOAM: { number },
	LABEL: { number },
	LOW: { number },
	HIGH: { number },
	LANDS: number,
	COLUMNS: { number }?, -- the light sea: which columns of all these are
}
local SKIN: Skin = WaveSkin :: any
SeaShape.SKIN = SKIN
SeaShape.FIRST, SeaShape.LAST = 1, 1 -- the columns on the wave itself
local Q, K, SX, SY = SKIN.Q, SKIN.K, SKIN.X, SKIN.Y -- SX: as this ride's form has it
local NK, first, last = #K, 1, 1
local function slot(list: { number }, v: number, from: number, to: number): (number, number)
	v = clamp(v, list[from], list[to])
	local a, b = from, to
	while b - a > 1 do
		local m = (a + b) // 2
		if list[m] <= v then
			a = m
		else
			b = m
		end
	end
	return a, (v - list[a]) / max(1e-6, list[b] - list[a])
end

-- While the wave is small its clean outer columns stay as far apart as on the full one, so that they still carry
-- the swell; only the white part is narrow. SPREAD: which columns. wide: how much, 0 from size 0.6 on.
local SPREAD: { number } = {}
SeaShape.SPREAD = SPREAD
function SeaShape.wide(size: number): number
	return 1 - ease(0.1, 0.6, size)
end

local middle = 1 -- the row at the break
-- One point of the grid that client/Sea/Wave draws: its x and y. There too the swell is taken at the middle row.
-- Before it breaks a wave is a low, wide swell that only gets higher: there it has its full width at once.
function SeaShape.swelling(size: number, q: number): number
	return ease(0, 0.15, size) * (1 - ease(-140, -60, q))
end
-- The lip falls unevenly: how far out it reaches here and now, more or less, in studs. LIP: how much by column.
local LIP: { number } = {}
SeaShape.LIP = LIP
function SeaShape.lip(q: number, z: number, t: number): number
	local much = ease(-20, 60, q) * (1 - ease(LANDS + 70, LANDS + 120, q))
	if much <= 0 then
		return 0
	end
	return 1.9
		* much
		* (
			sin(z * 0.19 + t * 1.7)
			+ 0.8 * sin(z * 0.083 - t * 2.3 + 1)
			+ 0.6 * sin(z * 0.41 + t * 3.1)
		)
end
-- White water behind the break churns. CHURN: how much at each point, in studs.
local CHURN: { number } = {}
SeaShape.CHURN = CHURN
function SeaShape.churn(x: number, z: number, t: number): number
	return sin(x * 0.23 - t * 2.9 + 2 * sin(z * 0.11)) * sin(z * 0.21 + t * 2.1)
		+ 0.5 * sin(x * 0.47 + z * 0.39 - t * 4.7)
end

local function point(w: Wave, j: number, i: number, x0: number, h0: number): (number, number)
	local h, cx = SeaShape.crest(w, Q[j])
	local n = (j - 1) * NK + i
	local wide = SeaShape.wide(w.size) * SPREAD[i]
	local mid = SX[(middle - 1) * NK + i]
	local at = x0 + mix(mid * h0, mid * high, wide)
	local swell = SeaShape.around(w, at, w.z + Q[j])
	local x = cx + mix(SX[n] * mix(h, high, SeaShape.swelling(w.size, Q[j])), mid * high, wide)
	local y = SY[n] * h + swell
	if CHURN[n] > 0 then
		y += CHURN[n] * h / high * SeaShape.churn(x, w.z + Q[j], w.t)
	end
	return x + LIP[i] * h / high * SeaShape.lip(Q[j], w.z + Q[j], w.t), y
end

-- k: 0 to 8 up the back, 8 to 16 from the lip down the open face. Between the drawn points it goes straight, as
-- the drawn water does, or a board would sink into it.
function SeaShape.skin(w: Wave, q: number, k: number): (number, number, number)
	local j, u = slot(Q, q, 1, #Q)
	local i, v = slot(K, k, first, last)
	local h0, x0 = SeaShape.crest(w, Q[middle])
	local ax, ay = point(w, j, i, x0, h0)
	local bx, by = point(w, j, i + 1, x0, h0)
	local cx, cy = point(w, j + 1, i, x0, h0)
	local dx, dy = point(w, j + 1, i + 1, x0, h0)
	return mix(mix(ax, bx, v), mix(cx, dx, v), u), mix(mix(ay, by, v), mix(cy, dy, v), u), w.z + q
end

-- s: 0 at the foot of the wall, 1 at the top of what a board can ride; in k. Where the lip has thrown over, the
-- ride stays on the wall and never goes up the roof.
-- Even steps of s are even steps along the water, whatever its shape: WALL has the k of s = 0, 1 / STEPS ... 1 by rows.
local STEPS = 12
local WALL: { number } = {}

local function thinned(): Skin
	local rows, columns = WaveLight.ROWS, WaveLight.COLUMNS
	local across = #WaveSkin.K
	local function some(list: { number }, which: { number }): { number }
		local out = {}
		for a, n in which do
			out[a] = list[n]
		end
		return out
	end
	local function grid(list: { number }): { number }
		local out = {}
		for _, j in rows do
			for _, i in columns do
				table.insert(out, list[(j - 1) * across + i])
			end
		end
		return out
	end
	return {
		Q = some(WaveSkin.Q, rows),
		K = some(WaveSkin.K, columns),
		FLAT = some(WaveSkin.FLAT, columns),
		X = grid(WaveSkin.X),
		Y = grid(WaveSkin.Y),
		FOAM = grid(WaveSkin.FOAM),
		LABEL = grid(WaveSkin.LABEL),
		LOW = some(WaveSkin.LOW, rows),
		HIGH = some(WaveSkin.HIGH, rows),
		LANDS = WaveSkin.LANDS,
		COLUMNS = columns,
	}
end

-- light: the few points or all of them. Never during a ride.
function SeaShape.use(light: boolean)
	SKIN = if light then thinned() else WaveSkin :: any
	SeaShape.SKIN = SKIN
	Q, K, SX, SY = SKIN.Q, SKIN.K, SKIN.X, SKIN.Y
	NK = #K
	first, last = NK, 1
	for i = 1, NK do
		if SKIN.FLAT[i] > 1e8 then
			first, last = min(first, i), i
		end
	end
	SeaShape.FIRST, SeaShape.LAST = first, last
	middle = 1
	for j = 1, #Q do
		if abs(Q[j]) < abs(Q[middle]) then
			middle = j
		end
	end
	SPREAD, LIP, CHURN = {}, {}, {}
	for i = 1, NK do
		SPREAD[i] = if K[i] <= 4 or K[i] > 15.2 then 1 else 0
	end
	for i = 1, NK do
		local d = (K[i] - 7.6) / 1.2
		LIP[i] = if i >= first and i <= last then exp(-d * d) else 0
	end
	for j = 1, #Q do
		local much = ease(LANDS, LANDS + 60, Q[j]) * (1 - ease(LANDS + 150, LANDS + 400, Q[j]))
		for i = 1, NK do
			local n = (j - 1) * NK + i
			CHURN[n] = if i > first and i < last then 2.6 * much * clamp(SKIN.FOAM[n], 0, 1) else 0
		end
	end
	SeaShape.SPREAD, SeaShape.LIP, SeaShape.CHURN = SPREAD, LIP, CHURN
	form = nil
	SeaShape.shape(nil)
end

local function measure()
	table.clear(WALL)
	for j = 1, #Q do
		local low, high = SKIN.LOW[j], SKIN.HIGH[j]
		local long: { number } = { 0 }
		local wasX, wasY = 0, 0
		for a = 0, 60 do
			local i, v = slot(K, mix(low, high, a / 60), first, last)
			local n = (j - 1) * NK + i
			local x, y = mix(SX[n], SX[n + 1], v), mix(SY[n], SY[n + 1], v)
			if a > 0 then
				long[a + 1] = long[a] + sqrt((x - wasX) ^ 2 + (y - wasY) ^ 2)
			end
			wasX, wasY = x, y
		end
		for b = 0, STEPS do
			local a, v = slot(long, long[61] * b / STEPS, 1, 61)
			WALL[(j - 1) * (STEPS + 1) + b + 1] = mix(low, high, (a - 1 + v) / 60)
		end
	end
end

-- Makes the wave's shape for its form, if it has another one than the last. Gives the points' x for height 1.
-- From the calculated wave: steep ones are narrower, and their top leans over the foot; lazy ones are the opposite.
function SeaShape.shape(w: Wave?): { number }
	local f: Form = w and w.form or SeaShape.usual
	if f == form then
		return SX
	end
	form = f
	steeper = clamp(2 * f.steep - 1, -1, 1)
	local bigger = clamp(2 * f.big - 1, -1, 1)
	wilder = clamp(2 * f.wild - 1, 0, 1)
	high = H + bigger * (if bigger < 0 then 15 else 20)
	run = sqrt(GRAVITY * 2.28 * high)
	rough = if wilder > 0 then mix(0.3, 0.6, wilder) else 0.3 * clamp(2 * f.wild, 0, 1)
	turn = (f.seed - 0.5) * 40
	local wide = if steeper < 0 then 1 - 0.2 * steeper else 1 - 0.16 * steeper
	local lean = (if steeper < 0 then 0.12 else 0.3) * steeper
	local from = SKIN.X
	if wide == 1 and lean == 0 then
		SX = from
	else
		SX = table.create(#from)
		for n, x in from do
			local y = SY[n]
			SX[n] = if SKIN.FLAT[(n - 1) % NK + 1] > 1e8 then x * wide + lean * y * abs(y) else x
		end
	end
	-- the foot is further out or closer than the film's
	local reach = high * wide * (1 + 0.33 * max(rough, 0.3)) + 6 * wilder
	local more = 3.35 * (reach - H * (1 + 0.33 * 0.3))
	SeaShape.high, SeaShape.wider = high, if more < 0 then 0.7 * more else more + min(more, 10)
	measure()
	return SX
end
SeaShape.use(false)

function SeaShape.toK(s: number, q: number): number
	local j, u = slot(Q, q, 1, #Q)
	local b = min(floor(s * STEPS), STEPS - 1)
	local v = s * STEPS - b
	local n = (j - 1) * (STEPS + 1) + b + 1
	local m = n + STEPS + 1
	return mix(mix(WALL[n], WALL[n + 1], v), mix(WALL[m], WALL[m + 1], v), u)
end
-- The other way round: the s of a k.
function SeaShape.toS(k: number, q: number): number
	local was = SeaShape.toK(0, q)
	for b = 1, STEPS do
		local now = SeaShape.toK(b / STEPS, q)
		if k >= now or b == STEPS then
			return (b - 1 + (k - was) / min(-1e-6, now - was)) / STEPS
		end
		was = now
	end
	return 1
end
-- A place on the wall and which way it faces there: x, y, z and the normal's x, y, z.
function SeaShape.face(
	w: Wave,
	q: number,
	s: number
): (number, number, number, number, number, number)
	SeaShape.shape(w)
	local k = SeaShape.toK(s, q)
	local x, y, z = SeaShape.skin(w, q, k)
	local ax, ay, az = SeaShape.skin(w, q, k - 0.25)
	local bx, by, bz = SeaShape.skin(w, q, k + 0.25)
	local cx, cy, cz = SeaShape.skin(w, q - 4, k)
	local dx, dy, dz = SeaShape.skin(w, q + 4, k)
	local ux, uy, uz = bx - ax, by - ay, bz - az -- down the face
	local vx, vy, vz = dx - cx, dy - cy, dz - cz -- along the crest
	local nx, ny, nz = vy * uz - vz * uy, vz * ux - vx * uz, vx * uy - vy * ux
	local l = 1 / max(1e-6, sqrt(nx * nx + ny * ny + nz * nz))
	return x, y, z, nx * l, ny * l, nz * l
end
-- On the open wall the rider is this far behind the break: there the face beside them stands upright, and its crest
-- climbs the screen at 50 to 70 degrees as in the film. Further ahead it is a slope of 35.
local OPEN = 3
-- Where the wave must break for a rider at z: pull is 0 on the open wall, 36 deep in the tube.
-- since: seconds since the wave has come in. At first it breaks far behind the rider, and then the break catches up.
-- A steep wave breaks further ahead, a lazy one further behind; on a wild one that changes along the way.
function SeaShape.breakAt(z: number, pull: number, since: number?, kind: Form?): number
	if kind and kind ~= form then
		SeaShape.shape({ z = z, t = 0, lock = 0, size = 1, form = kind })
	end
	local ahead = clamp(
		OPEN
			+ (if steeper < 0 then 12 else 4) * steeper
			+ wilder * (13 * sin(z * 0.0105 + 2.9 * turn) + 5 * sin(z * 0.023 + turn)),
		-17,
		13
	)
	local behind = if since then 300 * (1 - ease(-1.6, 1.7, since)) * (1 - ease(0, 36, pull)) else 0
	local u = clamp(pull / 36, 0, 1) -- nearly even, or the board would be thrown down the wall on the way in
	return z - mix(ahead, 105, mix(u, ease(0, 1, u), 0.25)) + behind
end

return SeaShape
