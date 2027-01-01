--!strict
--!native
-- The big wave of the ride, with the sea around it, on one sheet. Where the water is comes from
-- shared/SeaShape (same numbers, worked out here by rows and columns because every point moves every frame).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local SeaShape = require(ReplicatedStorage.Shared.SeaShape)
local Pictures = require(script.Parent.Pictures)
local Sheet = require(script.Parent.Sheet)

export type Wave = Sheet.Ride

local create = vector.create
local sin, cos, sqrt, max, min, abs, exp, floor, clamp =
	math.sin, math.cos, math.sqrt, math.max, math.min, math.abs, math.exp, math.floor, math.clamp

local function ease(a: number, b: number, x: number): number
	local u = clamp((x - a) / (b - a), 0, 1)
	return u * u * (3 - 2 * u)
end
local function mix(a: number, b: number, u: number): number
	return a + (b - a) * u
end

local WaveSkin = SeaShape.SKIN
local LIGHT = WaveSkin.COLUMNS ~= nil -- the light sea's points
local Q, K, FLAT, X, Y = WaveSkin.Q, WaveSkin.K, WaveSkin.FLAT, WaveSkin.X, WaveSkin.Y
local FOAM, LABEL, LANDS = WaveSkin.FOAM, WaveSkin.LABEL, WaveSkin.LANDS
local NQ, NK = #Q, #K
local FIRST, LAST = SeaShape.FIRST, SeaShape.LAST
local TILE, WRAP = Sheet.TILE, Sheet.WRAP
local REACH = { -1950, 1950 } -- the sea's edge lies inside the haze

local column: { number } = {} -- where the flat columns are, from the crest
for i = 1, NK do
	column[i] = clamp(FLAT[i], REACH[1], REACH[2])
end
local middle = 1 -- the row at the break
for j = 1, NQ do
	if abs(Q[j]) < abs(Q[middle]) then
		middle = j
	end
end
local green: { number } = table.create(NQ * NK, 0)
local lit: { number } = {} -- the same over a wider patch: which picture lies there, 0 navy to 1 green

-- Ahead, the flat columns to the right bend so that they run out below the sun: its path is narrow, and straight columns
-- there are far wider. bent: how far from the crest each point of those lies, where that is not its column's place.
local AHEAD, ASIDE = 35, 85 -- where the rider's camera is, from the break and from the crest
local bent: { [number]: number } = {}
if not LIGHT then
	for j = 1, NQ do
		local much = SeaShape.ease(-110, -420, Q[j])
		if much > 0 then
			local out = AHEAD - max(Q[j], -1300)
			local mid, away = ASIDE + 0.62 * out, 1.18 * out
			local near = max(215, mid - 0.13 * away)
			local far = max(mid + 0.13 * away + 60, 940)
			local to = {
				215,
				(215 + near) / 2 + 5,
				near + 10,
				mid - 0.075 * away,
				mid - 0.042 * away,
				mid + 0.042 * away,
				mid + 0.075 * away,
				mid + 0.13 * away,
				far,
				far + 0.4 * (REACH[2] - far),
				REACH[2],
			}
			for i = LAST + 1, NK do
				bent[(j - 1) * NK + i] = mix(column[i], to[i - LAST], much)
			end
		end
	end
end

local rim: { number } = table.create(NQ * NK, 0) -- see Calm
for j = 1, NQ do
	for i = 1, NK do
		if FLAT[i] < 1e8 then
			local n = (j - 1) * NK + i
			rim[n] = SeaShape.rim(bent[n] or column[i], Q[j])
		end
	end
end

local feet: { number } = {} -- each row's column at the foot of the wall
for j = 1, NQ do
	feet[j] = LAST
	for i = LAST, FIRST, -1 do
		if K[i] >= WaveSkin.LOW[j] then
			feet[j] = i
		end
	end
end

local function levelOf(j: number, i: number): string
	local n = (j - 1) * NK + i
	local foam = (FOAM[n] + FOAM[n + 1] + FOAM[n + NK] + FOAM[n + NK + 1]) / 4
	local q = (Q[j] + Q[j + 1]) / 2
	local out = X[n] - X[(j - 1) * NK + feet[j]] -- past the foot of the wall
	if K[i] >= 8.4 and (q <= 45 or out >= 0.5 and q < LANDS + 30) or K[i] < 8.4 and q < LANDS then
		foam = 0 -- not broken yet, or the lip has not come down there: smooth
	elseif q >= LANDS + 30 and foam > 0 then
		-- the white water thins out towards its outer edge, raggedly
		local torn = math.noise(q * 0.045, K[i] * 0.9, 5)
		foam *= clamp(1 - ease(12.4, 16, K[i]) + 0.7 * torn * ease(11, 13.5, K[i]), 0, 1)
		if LIGHT and (q > LANDS + 130 or K[i] > 13) then
			foam = 0 -- its large cells would end in a straight edge; the mist lies there
		end
	end
	-- the tube's wall, and a good way out over the flat water, where the change of picture hardly shows
	if
		K[i] >= 8.4
		and FLAT[i] > 1e8
		and out < 0.5
		and q > 45
		and q < LANDS + 75
		and foam > 0.12
		and foam < 0.9
	then
		return "T"
	end
	local aside = if FLAT[i] < 1e8
		then ((bent[n] or column[i]) + (bent[n + NK] or column[i])) / 2
		else 0
	if bent[n + 1] and FLAT[i] < 1e8 then
		aside = (
			bent[n]
			+ bent[n + 1]
			+ (bent[n + NK] or column[i])
			+ (bent[n + NK + 1] or column[i + 1])
		) / 4
	end
	local u = (lit[n] + lit[n + 1] + lit[n + NK] + lit[n + NK + 1]) / 4
	-- No picture of its own for the lip: the open sea's torn foam there was a dark band with hard edges across the
	-- green top of the wave, and a wide one on the light sea. The spray (sprays.lip) makes the lip white.
	if foam < 0.27 and u > 0 then
		local step = Pictures.CLEAN + (#Pictures.GREENS - Pictures.CLEAN) * u // 1
		return string.upper(string.sub(Pictures.GREENS, step, step))
	end
	-- below the sun, seen from the rider's camera
	local sunny = if out > 0.3
			and foam < 0.10
			and abs(Q[j] - AHEAD) < 1500
		then Pictures.sunny((if FLAT[i] < 1e8 then aside else X[n] * SeaShape.H) - ASIDE, q - AHEAD)
		else nil
	if sunny then
		return if LIGHT and sunny == "p" then "o" else sunny
	end
	local far = Pictures.far(max(if FLAT[i] < 1e8 then abs(aside) else 0, abs(q) - 200))
	if foam < 0.10 and far then
		return far
	end
	if foam < 0.10 then
		if K[i] >= 8 and FLAT[i] > 1e8 and Y[n] < 0.25 and abs(q) < 500 then
			return "p" -- the wall's points of sun thin out towards the flat water
		end
		return if K[i] >= 8 and Y[n] < 0.25 or FLAT[i] < 1e8 then "o" else "O"
	end
	return if foam < 0.27 then "1" elseif foam < 0.5 then "2" else "3"
end

local sheet = Sheet.new(NQ, NK, levelOf)
local BACK = 1 -- the last near row
do
	local front, right = 1, LAST
	while Q[front] < -250 do
		front += 1
	end
	while Q[BACK] < 170 do
		BACK += 1
	end
	while FLAT[right] > 1e8 or FLAT[right] < 300 do
		right += 1
	end
	sheet:near(front, BACK, FIRST, right, if LIGHT then BACK else nil)
	sheet.joined = true
end
local own: { any } = table.create(NQ * NK) -- each point's colour without the ride's edges
local touched: { number } = {} -- the points whose colour the edges changed

for j = 1, NQ do
	local q = Q[j]
	-- by the break the light comes through the upright face, whose edge is only half as high as the crest
	local edge = 1
	local high = WaveSkin.HIGH[j]
	for i = FIRST, LAST do
		local n = (j - 1) * NK + i
		if LIGHT and i < LAST and K[i] <= high and K[i + 1] > high then -- between two of its few columns
			local u = (high - K[i]) / (K[i + 1] - K[i])
			edge = clamp(0.92 * mix(Y[n], Y[n + 1], u), 0.3, 1)
		elseif not LIGHT and K[i] >= 8 and K[i] <= high then
			edge = clamp(0.92 * Y[n], 0.3, 1)
		end
	end
	local by = ease(-70, -10, q) * (1 - ease(50, 90, q))
	edge = mix(1, edge, by)
	for i = 1, NK do
		local n = (j - 1) * NK + i
		local up = if FLAT[i] > 1e8 then max(0, Y[n]) else 0
		local back = 1 - ease(7.2, 8.7, K[i])
		-- light comes through where the wave is thin
		local thin = min(1, up / edge)
			+ 0.28 * math.noise((if LIGHT then WaveSkin.COLUMNS[i] else i) * 0.34, q * 0.012, 3)
		local g = max(ease(0.66 - 0.06 * by, 1.10, thin), ease(0.10, 0.42, thin) * back)
			* ease(0.12, 0.42, up + (if up > 0 then 0.25 * back else 0))
		local tube = if K[i] >= 8
			then ease(20, 75, q) * (1 - ease(LANDS + 60, LANDS + 100, q))
			else 0
		local out = if FLAT[i] > 1e8 then X[n] - X[(j - 1) * NK + feet[j]] else 9 -- past the foot of the wall
		tube *= 1 - ease(0.6, 2, out)
		g *= 1 - 0.85 * tube * ease(8.4, 9, K[i]) -- the tube's wall is navy, only the lip stays green
		local deep = ease(0.1, 0.5, up) * 0.8
		local m = ease(0.35, 0.95, thin + 0.15 * back)
		local top = ease(0.80, 1.02, up / edge) * 0.6 -- brightest just below the crest
		local navy = create(mix(0.045, 0.04, deep), mix(0.085, 0.15, deep), mix(0.20, 0.30, deep))
		local teal = create(mix(0.025, 0.07, m), mix(0.34, 0.60, m), mix(0.40, 0.50, m))
		teal += (create(0.20, 0.70, 0.60) - teal) * top
		own[n] = navy + (teal * 1.25 - navy) * g -- Roblox's light takes a quarter
		green[n] = g
		local foot = if K[i] >= 8 and FLAT[i] > 1e8 then 1 - ease(0.2, 1.4, out) else 0
		-- a steep face is turned away from the sun: hardly any glitter there, and little sky
		local wall = max(ease(0.02, 0.22, up) * (1 - back), 0.8 * foot)
		sheet.shine[n] = (1 - 0.94 * g) * (1 - tube) * (1 - 0.85 * wall)
		sheet.sky[n] = (1 - 0.6 * g) * (1 - 0.88 * tube) * (1 - 0.75 * wall)
	end
end
for n = 1, NQ * NK do
	sheet.base[n] = own[n]
end
local BLUR = if LIGHT then 1 else 3
for j = 1, NQ do
	for i = 1, NK do
		local sum, count = 0, 0
		for b = max(1, j - BLUR), min(NQ, j + BLUR) do
			for a = max(1, i - BLUR - 1), min(NK, i + BLUR + 1) do
				sum += green[(b - 1) * NK + a]
				count += 1
			end
		end
		lit[(j - 1) * NK + i] = clamp((sum / count - 0.03) / 0.6, 0, 1)
	end
end
sheet.lit = lit
local ownShine, ownSky = table.clone(sheet.shine), table.clone(sheet.sky)

local Wave = {}
Wave.puff = nil :: Content?
Wave.sheet = sheet

local C, S = { {}, {}, {}, {} } :: { { number } }, { {}, {}, {}, {} } :: { { number } }
local flatX: { number } = table.create(NK, 0) -- where each column is, and how much swell it keeps
local hush: { number } = table.create(NK, 0)

-- White water below the clear stretch of the tube's wall and a pale curtain above it, near the rider.
local NAVY = create(0.045, 0.085, 0.20) -- as in Calm
local WHITE, CURTAIN = create(0.93, 0.95, 0.96), create(0.76, 0.89, 0.94)
local faded = 0
local slid = 0
local function edges(w: Wave)
	-- a small wave has the calm sea's colour, so that it can take over from it unseen
	local fade = 1 - ease(0.1, 0.7, w.size)
	if fade ~= faded then
		faded = fade
		for n = 1, NQ * NK do
			sheet.base[n] = own[n] + (NAVY - own[n]) * fade
			sheet.shine[n] = mix(ownShine[n], 1, fade)
			sheet.sky[n] = mix(ownSky[n], 1, fade)
		end
		table.clear(touched)
	end
	for _, n in touched do
		sheet.base[n] = own[n]
	end
	table.clear(touched)
	local tube, low, high, rider = w.tube or 0, w.low, w.high, w.rider
	if tube < 0.02 or not low or not high or not rider then
		return
	end
	local here = rider - w.z
	for j = 1, NQ do
		local near = 1 - ease(50, 95, abs(Q[j] - here + 25)) -- a little more ahead than behind
		if near <= 0 then
			continue
		end
		for i = FIRST, LAST do
			if K[i] < 8 then
				continue
			end
			local s = SeaShape.toS(K[i], Q[j])
			-- a white line at the foot, a curtain that thins out towards the roof
			local under = ease(low + 0.03, low - 0.03, s) * (1 - ease(low - 0.06, low - 0.2, s))
			local over = ease(high - 0.03, high + 0.05, s)
				* (1 - 0.6 * ease(high + 0.05, high + 0.3, s))
			local a = max(under, over) * near * tube * 0.5
			if a > 0.01 then
				local n = (j - 1) * NK + i
				sheet.base[n] = own[n] + ((if under > over then WHITE else CURTAIN) - own[n]) * a
				table.insert(touched, n)
			end
		end
	end
end

-- A wave with its foot further out moves the flat columns beside it along, the near ones most.
local placed: { number } = table.clone(column)
local aslant: { [number]: number } = bent
local widened = 0
local function widen(by: number)
	if by == widened then
		return
	end
	widened = by
	local function to(x: number): number
		return if x > 0
			then x + by * (1 - ease(215, 1100, x))
			else x - by * (1 - ease(-320, -1100, x))
	end
	for i, x in column do
		placed[i] = to(x)
	end
	aslant = {}
	for n, x in bent do
		aslant[n] = to(x)
	end
end

-- One train of the swell at x; r, i: its turn in this row.
local function swell(
	train: any,
	x: number,
	r: number,
	i: number,
	slide: number,
	kept: number
): number
	local p = train.kx * x
	local c, s = cos(p), sin(p)
	if slide > 0 then
		p += train.kx * slide
		c += (cos(p) - c) * kept
		s += (sin(p) - s) * kept
	end
	return c * r - s * i
end

-- eye: the camera in the lane's space
function Wave.fill(w: Wave, eye: Vector3, all: boolean)
	edges(w)
	-- in the ride the camera looks ahead, along the wave
	sheet:begin(all, if Sheet.ahead > 0.85 and eye.Z - w.z < Q[BACK] - 20 then 2 else 0)
	local T = SeaShape.TRAINS
	local T1, T2, T3, T4 = T[1], T[2], T[3], T[4]
	local a1, a2, a3, a4, b1, b2, b3, b4 = T1.a, T2.a, T3.a, T4.a, T1.b, T2.b, T3.b, T4.b
	local flat = b1 + b2 + b3 + b4
	local t, size = w.t, clamp(w.size, 0, 1)
	local crestX, slide, kept = SeaShape.crestX(w), SeaShape.slide(w), SeaShape.kept(w)
	slid = slide
	local h0, x0 = SeaShape.crest(w, Q[middle])
	local X = SeaShape.shape(w)
	local H, SPREAD, wide = SeaShape.high, SeaShape.SPREAD, SeaShape.wide(w.size)
	widen(SeaShape.wider)
	for i = 1, NK do
		-- on the wave itself the swell is taken at the middle row's place: it is long and low there
		local x = if FLAT[i] > 1e8
			then x0 + X[(middle - 1) * NK + i] * (h0 + (H - h0) * wide * SPREAD[i])
			else crestX + placed[i]
		flatX[i] = x
		hush[i] = SeaShape.hush(w, x - crestX)
		for a, q in T do
			local p = q.kx * x
			local c, s = cos(p), sin(p)
			if slide > 0 then
				p += q.kx * slide
				c += (cos(p) - c) * kept
				s += (sin(p) - s) * kept
			end
			C[a][i], S[a][i] = c, s
		end
	end
	local c1, c2, c3, c4, s1, s2, s3, s4 = C[1], C[2], C[3], C[4], S[1], S[2], S[3], S[4]
	local at, uv = sheet.at, sheet.uv
	-- with the drift of the calm sea's ripples, so that nothing jumps when this sheet takes over from it
	local run, off = crestX + slide + Sheet.drift - t * 2.2, w.z + t * 0.7
	local u0 = (run - floor(run / WRAP) * WRAP) / TILE
	local v0 = (off - floor(off / WRAP) * WRAP) / TILE
	local shelter, shore = SeaShape.shelter, SeaShape.shore
	local LIP, CHURN, churn = SeaShape.LIP, SeaShape.CHURN, SeaShape.churn
	local height = max(0, eye.Y)
	for j = 1, NQ do
		local first, last = sheet:range(j)
		if last == 0 then
			continue
		end
		local q = Q[j]
		local z = w.z + q
		local h, cx = SeaShape.crest(w, q)
		local p = T1.kz * z - T1.w * t + T1.ph
		local r1, i1 = cos(p), sin(p)
		p = T2.kz * z - T2.w * t + T2.ph
		local r2, i2 = cos(p), sin(p)
		p = T3.kz * z - T3.w * t + T3.ph
		local r3, i3 = cos(p), sin(p)
		p = T4.kz * z - T4.w * t + T4.ph
		local r4, i4 = cos(p), sin(p)
		-- the other ridges of the swell, to the left and the right
		local out = ease(-397, -667, z) * size
		local leftX, rightX =
			crestX - 940 + 34 * sin(z * 0.0042 + 2), crestX + 980 + 34 * sin(z * 0.0042 + 3)
		local leftH = 34 * out * (0.62 + 0.38 * sin(z * 0.0075 + 4.2))
		local rightH = 30 * out * (0.62 + 0.38 * sin(z * 0.0075 + 6.3))
		local v = v0 + q / TILE
		local base = (j - 1) * NK
		local broad = mix(h, H, SeaShape.swelling(size, q)) -- how wide the wave is here
		-- the foam and ripples lie where the water itself has gone (LABEL), so they stretch up the face with it
		local aside = cx - crestX
		local foot = cx + X[base + LAST] * mix(broad, H, wide) - aside - LABEL[base + LAST] * broad
		local head = cx
			+ X[base + FIRST] * mix(broad, H, wide)
			- aside
			- LABEL[base + FIRST] * broad
		local lip = SeaShape.lip(q, z, t) * h / H
		local near = abs(z) < 700
		for i = first, last do
			local n = base + i
			local x = flatX[i]
			local w1, w2 = c1[i] * r1 - s1[i] * i1, c2[i] * r2 - s2[i] * i2
			local w3, w4 = c3[i] * r3 - s3[i] * i3, c4[i] * r4 - s4[i] * i4
			local calm = hush[i]
			local other = aslant[n]
			if other then
				x = crestX + other
				calm = SeaShape.hush(w, other)
				w1, w2 = swell(T1, x, r1, i1, slide, kept), swell(T2, x, r2, i2, slide, kept)
				w3, w4 = swell(T3, x, r3, i3, slide, kept), swell(T4, x, r4, i4, slide, kept)
			end
			local y = calm
				* (
					w1 * (a1 + 2 * b1 * w1)
					+ w2 * (a2 + 2 * b2 * w2)
					+ w3 * (a3 + 2 * b3 * w3)
					+ w4 * (a4 + 2 * b4 * w4)
					- flat
				)
			if near then
				local r = sqrt(x * x + z * z)
				local far = 1 / max(r, 1)
				y = y * shelter(r) + shore(r, x * far, z * far, t)
			end
			if i >= FIRST and i <= LAST then
				x = cx + mix(X[n] * broad, X[(middle - 1) * NK + i] * H, wide * SPREAD[i])
				y += Y[n] * h
				if CHURN[n] > 0 then
					y += CHURN[n] * h / H * churn(x, z, t)
				end
				at[n] = create(x + LIP[i] * lip, y, q)
				-- a small wave's ripples lie where the calm sea's do
				uv[n] = Vector2.new(u0 + mix(aside + LABEL[n] * broad, x - crestX, wide) / TILE, v)
			else
				if leftH > 0.05 or rightH > 0.05 then
					local d = (x - leftX) / 120
					if d > -3 and d < 3 then
						y += leftH * exp(-d * d)
					end
					d = (x - rightX) / 130
					if d > -3 and d < 3 then
						y += rightH * exp(-d * d)
					end
				end
				at[n] = create(x, y + rim[n] * (height - y), q) -- the edge is level, or swell would stand above the haze
				uv[n] = Vector2.new(
					u0 + (x - mix(if i < FIRST then head else foot, crestX, wide)) / TILE,
					v
				)
			end
		end
	end
	sheet:light(create(eye.X, eye.Y, eye.Z - w.z))
end

-- ---------- spray ----------
local WHITE_WATER, CREAM = Color3.fromRGB(236, 238, 240), Color3.fromRGB(246, 234, 212)
type Spray = { part: Part, emitter: ParticleEmitter, rate: number }
local sprays: { [string]: Spray } = {}

local function spray(
	folder: Instance,
	puff: Content,
	box: Vector3,
	rate: number,
	size: { number },
	life: NumberRange,
	seen: number,
	up: number,
	color: Color3
): Spray
	local part = Instance.new("Part")
	part.Name = "Spray"
	part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch = true, false, false, false
	part.Transparency, part.Size = 1, box
	local e = Instance.new("ParticleEmitter") :: any
	e.TextureContent = puff
	e.Shape, e.ShapeStyle = Enum.ParticleEmitterShape.Box, Enum.ParticleEmitterShapeStyle.Volume
	e.Rate, e.Lifetime, e.LockedToPart = rate, life, true
	e.Speed, e.EmissionDirection = NumberRange.new(up * 0.4, up), Enum.NormalId.Top
	e.Size = NumberSequence.new(size[1], size[2])
	e.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.3, 1 - seen),
		NumberSequenceKeypoint.new(1, 1),
	})
	e.Color, e.LightInfluence = ColorSequence.new(color), 0.2
	e.Rotation, e.RotSpeed = NumberRange.new(0, 360), NumberRange.new(-25, 25)
	e.Enabled = false
	e.Parent = part
	part.Parent = folder
	return { part = part, emitter = e, rate = rate }
end

function Wave.build(folder: Instance)
	local w: Wave = { z = -900, t = 30, lock = 0, size = 1 }
	Wave.fill(w, Vector3.new(60, 200, -860), true)
	sheet:show(false)
	sheet:build(folder, "Wave")
	local puff = Pictures.puff()
	Wave.puff = puff
	sprays.crash = spray(
		folder,
		puff,
		Vector3.new(44, 34, if LIGHT then 300 else 260),
		-- the light sea has hardly any points under this mist (tools/sea/light.py): fewer puffs, but larger and denser
		if LIGHT then 32 else 55,
		if LIGHT then { 18, 42 } else { 12, 34 },
		NumberRange.new(1.6, 2.8),
		if LIGHT then 0.62 else 0.5,
		14,
		WHITE_WATER
	)
	sprays.lip = spray(
		folder,
		puff,
		Vector3.new(10, 6, 200),
		60,
		{ 2, 9 },
		NumberRange.new(0.7, 1.4),
		0.45,
		8,
		CREAM
	)
	sprays.mouth = spray(
		folder,
		puff,
		Vector3.new(100, 62, 30),
		42,
		{ 32, 52 },
		NumberRange.new(0.4, 0.8),
		0.6,
		3,
		CREAM
	)
end

local function stand(s: Spray, cf: CFrame, much: number)
	s.part.CFrame = cf
	s.emitter.Enabled = much > 0.1
	s.emitter.Rate = s.rate * much
end

function Wave.step(lane: CFrame, w: Wave, eye: Vector3, all: boolean)
	Wave.fill(w, eye, all)
	sheet:send(lane * CFrame.new(0, 0, w.z))
	sheet:bare(ease(0.05, 0.9, w.size)) -- there is no foam lace in front of the big wave
	local x, k = SeaShape.crestX(w), SeaShape.high / SeaShape.H
	stand(sprays.crash, lane * CFrame.new(x + 62 * k, 20 * k, w.z + LANDS + 70), w.size)
	stand(sprays.lip, lane * CFrame.new(x + 40 * k, 56 * k, w.z + LANDS / 2), w.size)
	-- cream mist in the tube's mouth, gone well before the camera gets there on the way out
	local deep = ease(0.9, 1, w.tube or 0)
	stand(sprays.mouth, lane * CFrame.new(x + 92 * k, 32 * k, w.z - 10), w.size * deep)
	if deep == 0 then
		sprays.mouth.emitter:Clear()
	end
end

function Wave.free()
	sheet:free()
	for _, s in sprays do
		s.part:Destroy()
	end
	table.clear(sprays)
end

function Wave.hide()
	Sheet.drift = (Sheet.drift + slid) % Sheet.WRAP -- the calm sea's ripples go on from where the ride left them
	slid = 0
	sheet:show(false)
	for _, s in sprays do
		s.emitter.Enabled = false
		s.emitter:Clear()
	end
end

return Wave
