--!strict
--!native
-- The "?" of the film Kiel approved (tools/mockup/catch/burst.js): a ball of sea water that hangs in the air
-- over a whirlpool, whose water winds up into it (Kiel, 2027-01-02: "center it"). The fish fights in there; every kick bulges the ball and turns its light to
-- the next colour, then it pulls itself together and bursts. Made of the sea's own pictures, so only where
-- Sea.ready; Props.orb is the plain one.

local AssetService = game:GetService("AssetService")

local Sea = require(script.Parent.Parent.Sea)
local Sheet = require(script.Parent.Parent.Sea.Sheet)
local Num = require(script.Parent.Num)
local Stage = require(script.Parent.Stage)

local clamp01, mix, ease, pop, rand = Num.clamp01, Num.mix, Num.ease, Num.pop, Num.rand
local sin, cos, exp, sqrt, max, PI = math.sin, math.cos, math.exp, math.sqrt, math.max, math.pi

local function V(x: number, y: number, z: number): Vector3
	return Vector3.new(x, y, z)
end

local Boil = {}
Boil.KICKS, Boil.LAST = { 0.17, 0.42, 0.62 }, 0.78 -- of the whole moment; after that it holds its breath
Boil.ready = false

local WAYS = { V(0.55, 0.25, -0.8).Unit, V(0.75, -0.15, 0.65).Unit, V(0.62, 0.72, -0.3).Unit }
local ROWS, ROUND = 18, 26 -- of the ball
local LAYERS, LONG, TURNS = 1, 24, 31 -- of the funnel: blue water, and the torn foam that rushes up around it. One layer
-- of foam: two of them cover each other's holes, and the column turns into a white tube
-- The foam's pictures side by side round the column, how often they wind round it on the way up, and how many studs
-- of height one picture covers: large torn patches, as in the film
local BANDS, TWIST, PATCH = 2, 0.45, 8
local CLIMB = 24 -- studs a second the water goes up
local DEEP, CLEAR, SKY =
	Color3.new(0.02, 0.15, 0.30), Color3.new(0.06, 0.56, 0.60), Color3.new(0.50, 0.76, 0.90)
local WHITE = Color3.new(1, 1, 1)
local SHADE, FOAM = Color3.new(0.14, 0.33, 0.45), Color3.new(0.62, 0.68, 0.72) -- of the foam: brighter and it is flat white

type Mesh = {
	part: MeshPart,
	mesh: EditableMesh,
	vid: { number },
	uid: { number },
	cid: { number },
	at: { Vector3 },
	color: { Color3 },
	rest: { Vector2 }, -- where each point lies on the picture
	uv: { Vector2 },
	thick: { number }, -- how much of its picture shows, 0 to 1
}
local ball: Mesh
local funnel: Mesh
local core: Mesh
local ground: { Vector3 } = {} -- the ball's points at rest
local dark: BasePart

-- A mesh of several grids, `rows` by `across` points each. at, uv: of a point (grid, row, column).
local function weave(
	grids: number,
	rows: number,
	across: number,
	at: (number, number, number) -> Vector3,
	uv: (number, number, number) -> Vector2,
	look: SurfaceAppearance,
	name: string
): Mesh
	local mesh = AssetService:CreateEditableMesh()
	assert(mesh, "no memory left for the ball of water")
	local away = mesh:AddNormal(Sheet.AWAY)
	local m =
		{ vid = {}, uid = {}, cid = {}, at = {}, color = {}, rest = {}, uv = {}, thick = {} } :: any
	for g = 1, grids do
		for j = 1, rows do
			for i = 1, across do
				local p = at(g, j, i)
				table.insert(m.at, p)
				table.insert(m.color, WHITE)
				table.insert(m.vid, mesh:AddVertex(p))
				table.insert(m.rest, uv(g, j, i))
				table.insert(m.uid, mesh:AddUV(m.rest[#m.rest]))
				table.insert(m.cid, mesh:AddColor(WHITE, 1))
			end
		end
	end
	for g = 0, grids - 1 do
		for j = 0, rows - 2 do
			for i = 1, across - 1 do
				local a = (g * rows + j) * across + i
				for _, t in { { a, a + across, a + 1 }, { a + 1, a + across, a + across + 1 } } do
					local f = mesh:AddTriangle(m.vid[t[1]], m.vid[t[2]], m.vid[t[3]])
					mesh:SetFaceNormals(f, { away, away, away })
					mesh:SetFaceUVs(f, { m.uid[t[1]], m.uid[t[2]], m.uid[t[3]] })
					mesh:SetFaceColors(f, { m.cid[t[1]], m.cid[t[2]], m.cid[t[3]] })
				end
			end
		end
	end
	m.mesh = Sheet.fixed(mesh, m.vid, m.uid, m.cid)
	m.part = Sheet.part(m.mesh, look, name)
	m.part.LocalTransparencyModifier = 1
	return m
end

local function send(m: Mesh, cf: CFrame)
	local mesh = m.mesh :: any
	mesh:BatchSetValues(m.vid, m.at)
	mesh:BatchSetValues(m.cid, m.color)
	m.part.CFrame = Stage.cf(cf)
	m.part.LocalTransparencyModifier = 0
end

-- Takes a few frames. Call it again after every Stage.open: it does nothing when it is all there.
local building = false
function Boil.build()
	if building or not Sea.ready or (Boil.ready and dark.Parent) then
		return
	end
	building, Boil.ready = true, false
	local folder = Stage.folder()
	local ok, why = pcall(function()
		-- as big as it gets: Roblox decides from these points whether it can be seen
		ground = {}
		ball = weave(1, ROWS, ROUND, function(_, j, i)
			local v, w = (j - 1) / (ROWS - 1) * PI, (i - 1) / (ROUND - 1) * 2 * PI
			local p = V(cos(w) * sin(v), cos(v), sin(w) * sin(v))
			table.insert(ground, p)
			return p * 7
		end, function(_, j, i)
			return Vector2.new((i - 1) / (ROUND - 1) * 2, (j - 1) / (ROWS - 1))
		end, Sea.Pictures.water("j"), "Ball")
		local foam = Sea.Pictures.wake()
		foam.EmissiveStrength *= 0.2 -- it is seen against the dark: with the wake's glow it is flat white, like paper
		funnel = weave(LAYERS, LONG, TURNS, function(g, j, i)
			local w = (i - 1) / (TURNS - 1) * 2 * PI
			return V(cos(w) * 13, mix(-32, 6, (j - 1) / (LONG - 1)), sin(w) * 13)
		end, function(g, j, i)
			local v, round = (j - 1) / (LONG - 1), (i - 1) / (TURNS - 1)
			-- The picture is torn at both sides, which would show as a stripe: only its middle is used, there and back
			local there = math.abs((round * BANDS) % 2 - 1)
			-- one whole picture higher once round, so that the foam winds and never looks mirrored
			return Vector2.new(0.16 + 0.68 * there, g * 0.31 + round)
		end, foam, "Whirlpool")
		for g = 0, LAYERS - 1 do -- it has no edge: it thins out into the sea and into the ball
			for j = 0, LONG - 1 do
				local v = j / (LONG - 1)
				for i = 1, TURNS do
					funnel.thick[(g * LONG + j) * TURNS + i] = ease(0, 0.16, v)
						* (1 - ease(0.93, 1, v))
				end
			end
		end
		core = weave(1, LONG, TURNS, function(_, j, i)
			local w = (i - 1) / (TURNS - 1) * 2 * PI
			return V(cos(w) * 13, mix(-32, 6, (j - 1) / (LONG - 1)), sin(w) * 13)
		end, function(_, j, i)
			return Vector2.new((i - 1) / (TURNS - 1) * 2, (j - 1) / (LONG - 1) * 2)
		end, Sea.Pictures.water("j"), "Core")
		for j = 0, LONG - 1 do
			for i = 1, TURNS do
				core.mesh:SetColorAlpha(core.cid[j * TURNS + i], ease(0, 0.22, j / (LONG - 1)))
			end
		end
		ball.part.Parent, core.part.Parent, funnel.part.Parent = folder, folder, folder
		dark = Stage.part({
			Name = "Dark",
			Size = V(900, 520, 1),
			Color = Color3.fromRGB(7, 22, 58),
			Transparency = 1,
		})
	end)
	if ok then
		Boil.ready = true
	else
		warn("[ride] no ball of water, using the plain one:", why)
	end
	building = false
end

local shown = false
function Boil.hide()
	if shown then
		shown = false
		for _, m in { ball, core, funnel } do
			m.part.LocalTransparencyModifier = 1
		end
		dark.Transparency = 1
		Stage.hide(dark)
	end
end

-- u: 0 to 1 through the moment. glows: the light, one colour more with each kick. Gives how hard it kicks
-- now, its colour and its size, for the light behind it. sea: how high the water under it stands.
function Boil.draw(
	u: number,
	at: Vector3,
	sea: number,
	glows: { Color3 },
	eye: Vector3,
	t: number
): (number, Color3, number)
	shown = true
	local KICKS = Boil.KICKS
	local pull = ease(Boil.LAST - 0.06, 0.95, u)
	local amp, kick, dip = {}, 0, 0
	local tint = glows[1]
	for i, k in KICKS do
		local a = (u - k) * 2
		local hit = if a < 0
			then 0
			else exp(-a * (6 - i))
				* math.min(1, a * 22)
				* (1 + 0.25 * sin(a * 30))
				* (0.38 + 0.24 * i)
		amp[i] = hit
		kick = max(kick, hit)
		dip += 0.13 * ease(k - 0.055, k - 0.012, u) * (1 - ease(k - 0.012, k + 0.01, u))
		tint = tint:Lerp(glows[math.min(i + 1, #glows)], ease(k, k + 0.05, u))
	end
	local size = 4
		* (0.72 + 0.28 * pop(u + 0.02, 0.1))
		* (1 - dip)
		* (1 - 0.46 * pull)
		* (1 + 0.03 * sin(u * 190) * ease(0.9, 1, u))
	local beat = u * 2.3 * 2.2 + 0.5 * kick
	local tall = mix(1.32, 1.24, ease(0, 0.14, u)) * (1 + 0.05 * sin(u * 24) * (1 - pull))
	local thin = 1 / sqrt(tall)
	local glow = 0.16
		+ 0.16 * ease(KICKS[1], KICKS[1] + 0.05, u)
		+ 0.2 * ease(KICKS[2], KICKS[2] + 0.05, u)
		+ 0.2 * ease(KICKS[3], KICKS[3] + 0.05, u)
		+ 0.25 * kick
		+ 0.3 * pull
	local toEye = (eye - at).Unit
	local right = V(0, 1, 0):Cross(toEye).Unit
	local over = toEye:Cross(right)

	-- something dark turns over in there, never clear enough to tell what
	local there = 0.85 * ease(0, 0.1, u) * (1 - ease(0.9, 0.98, u))
	local turn = u * 7 + 2.2 * (ease(0.1, 0.2, u) + ease(0.36, 0.45, u) + ease(0.56, 0.66, u))
	local fx, fy = 0.12 * sin(u * 19) * (1 - pull), 0.1 * sin(u * 15 + 1) * (1 - pull)
	local ct, st = cos(turn), sin(turn)
	local hot = tint:Lerp(WHITE, 0.15)
	local bright = 0.75 * ease(0.9, 1, u)
	for n, p in ground do
		local a = 0.085 * sin(p.Y * 2.3 + beat * 6)
			+ 0.06 * sin(p.X * 2.9 - beat * 7.3 + p.Z * 1.6)
			+ 0.03 * sin(p.Z * 4.6 + beat * 9 + p.Y * 3)
		local q = p * (1 + a)
		for i, way in WAYS do
			local d = max(0, p:Dot(way))
			q += way * (amp[i] * d ^ 5 * 0.8) - p * (amp[i] * 0.16 * (1 - d))
		end
		ball.at[n] = V(q.X * thin, q.Y * tall, q.Z * thin) * size
		local v = max(0, p:Dot(toEye))
		local c = DEEP:Lerp(CLEAR, clamp01(v * 0.9 + a * 2.5))
		c = c:Lerp(hot, clamp01(glow * (0.25 + 0.75 * v ^ 1.4) * 0.28))
		if v > 0.2 then
			local x, y = p:Dot(right) - fx, p:Dot(over) - fy
			x, y = x * ct - y * st, x * st + y * ct
			y += 0.18 * sin(x * 4 + beat * 9)
			local d = sqrt((x / 0.74) ^ 2 + (y / mix(0.36, 0.13, ease(-0.1, 0.7, x))) ^ 2)
			c = c:Lerp(Color3.new(0.005, 0.03, 0.09), (1 - ease(0.35, 1.25, d)) * there)
		end
		c = c:Lerp(SKY, 0.85 * (1 - v) ^ 3.2)
		ball.color[n] = c:Lerp(WHITE, bright)
	end
	send(ball, CFrame.new(at))

	-- The whirlpool: a thick column of torn white water that shoots up from the sea into the middle of the ball, as in
	-- the film, only straight under it. Nothing in it may turn as one piece: the inner water climbs and turns faster
	-- than the outer, its outline is lumps that travel up with the water, and a kick of the fish only ever adds speed.
	local gone = ease(Boil.LAST + 0.04, 0.97, u)
	local top = -0.6 * tall * size
	local foot = mix(math.clamp(sea - at.Y, -34, top - 6), top - 0.5, gone ^ 1.5)
	local wide = 0.68 * size * thin * (1 - gone) ^ 0.7 -- at the end it runs out to a thread, not to a stump
	local rush = 0 -- seconds the kicks have added, only ever more
	for i, k in KICKS do
		local a = (u - k) * 2
		if a > 0 then
			rush += (0.10 + 0.05 * i) * (1 - exp(-a * 5))
		end
	end
	local run = t + rush
	local up = CLIMB * run
	-- w: round it, h: studs up in the water itself
	local function lumps(w: number, h: number): number
		return 0.13 * sin(2 * w + h * 0.42)
			+ 0.10 * sin(3 * w - h * 0.71 + 1.3)
			+ 0.07 * sin(h * 0.93 + 2.1 * sin(w))
			+ 0.05 * sin(5 * w + h * 1.37 + 4)
	end
	for g = 0, LAYERS do -- 0: the blue water inside
		local m = if g == 0 then core else funnel
		local n = if g == 2 then LONG * TURNS else 0
		local fast = if g == 2 then 0.72 else 1
		local turn = run * (if g == 2 then 1.5 else 2.6)
		for j = 0, LONG - 1 do
			local v = j / (LONG - 1)
			local y = mix(foot, top, v)
			-- it opens towards the sea, and closes a little where it goes into the ball
			local r = wide * (1 + 0.55 * (1 - v) ^ 1.5 - 0.5 * ease(0.78, 1, v))
				+ (1 - gone) * 4.5 * exp(-v * 11)
			for i, k in KICKS do -- each kick sends a swell up
				local a = (u - k) * 2
				if a > 0 then
					r += 0.55 * (0.4 + 0.3 * i) * exp(-((v - 0.35 - a * 2.4) * 5) ^ 2)
				end
			end
			r += if g == 0 then -0.16 elseif g == 1 then 0 else 0.22
			-- it swings like a hose, but both ends stay under the ball's middle
			local sway = sin(PI * v) * (1 - gone)
			local cx = sway * (0.75 * sin(t * 3.1 - v * 4) + 0.3 * sin(t * 5.3 + v * 7))
			local cz = sway * 0.75 * cos(t * 2.6 - v * 3.5)
			for i = 0, TURNS - 1 do
				n += 1
				local w = i / (TURNS - 1) * 2 * PI
				local a = w + turn + TWIST * 2 * PI * v -- the water itself goes round
				local x, z = cos(a), sin(a)
				local lump = lumps(w, y - up * fast)
				local q = max(0.05, r) * (1 + lump)
				-- the blue water dips under the sea at its rim, so that no edge shows
				local low = if g == 0 then 1.5 * exp(-v * 12) else 0
				m.at[n] = V(cx + x * q, y - low, cz + z * q)
				local front = x * toEye.X + z * toEye.Z -- 1 towards the camera, 0 at the sides, -1 at the back
				if g == 0 then
					local c = DEEP:Lerp(CLEAR, clamp01(0.55 + 0.4 * max(0, front) + 1.2 * lump))
					c = c:Lerp(hot, clamp01(glow * 0.35))
					m.color[n] = c:Lerp(SKY, 0.5 * (1 - math.abs(front)) ^ 3)
				else
					-- lumps that stand out catch the light; the sides are in shade
					local c = SHADE:Lerp(FOAM, clamp01(0.4 + 0.6 * front + 2.5 * lump))
					-- torn open in large patches that travel up with the water, where the blue inside shows
					local h = y - up
					local hole = sin(2 * w + 0.9 * h + 1.5 * sin(0.47 * h))
							* sin(0.8 * h - 3 * w + 2)
						+ 0.35 * sin(5 * w + 1.9 * h)
					m.mesh:SetColorAlpha(m.cid[n], m.thick[n] * (1 - 0.9 * ease(0.04, 0.3, hole)))
					m.color[n] = c:Lerp(hot, clamp01(glow * 0.16))
				end
				local rest = m.rest[n]
				-- by height, not by row: the picture must not stretch when the column does
				m.uv[n] = if g == 0
					then Vector2.new(rest.X, (y - up) / 12)
					else Vector2.new(rest.X, rest.Y + (y - up * fast) / PATCH)
			end
		end
	end
	for _, m in { core, funnel } do
		local mesh = m.mesh :: any
		mesh:BatchSetValues(m.uid, m.uv)
		send(m, CFrame.new(at))
	end
	-- torn off on the way up: drops that leave its side, fly out and fall back; and spray where it stands on the sea
	for j = 1, 54 do
		local life = 0.45 + 0.35 * rand(j * 5)
		local age = t / life + rand(j * 3)
		local n = math.floor(age)
		local a = (age - n) * life
		local w = rand(j * 7 + n * 13) * 6.28 + 2.6 * a
		local y = mix(foot, top, rand(j * 11 + n * 5)) + 15 * a - 24 * a * a
		local d = wide * 1.15 + (4 + 7 * rand(j * 17 + n)) * a
		Stage.puff(
			at.X + cos(w) * d,
			at.Y + y,
			at.Z + sin(w) * d,
			(0.12 + 0.34 * rand(j * 19 + n) ^ 2) * (1 - a / life) * (1 - gone)
		)
	end
	for j = 1, 30 do
		local w, far = j * 2.4 + run * 1.8, 3.4 + 3.6 * rand(j * 13)
		Stage.puff(
			at.X + cos(w) * far,
			at.Y + foot + 0.3 + 1.2 * rand(j * 17) * (1 + sin(t * 6 + j)),
			at.Z + sin(w) * far,
			(0.35 + 0.5 * rand(j * 19)) * (1 - gone)
		)
	end

	for j = 1, 16 do -- and where it shoots into the ball, so that no edge shows there
		local w = j * 2.4 + run * 3
		local d = wide * (0.75 + 0.5 * rand(j * 41))
		Stage.puff(
			at.X + cos(w) * d,
			at.Y + top - 0.25 * size + 0.9 * sin(t * 9 + j * 1.7),
			at.Z + sin(w) * d,
			(0.3 + 0.45 * rand(j * 43)) * (1 - gone)
		)
	end

	-- the world behind it goes dark; a pane, so the sky and the wave still show through
	dark.Transparency = 1 - 0.72 * ease(0, 0.25, u)
	Stage.move(dark, CFrame.lookAt(at - toEye * 17, eye))

	-- drops hang there, are thrown out by each kick, and are all sucked back in before the end
	local suck = 1 - 0.86 * ease(Boil.LAST, 0.97, u) ^ 1.5
	for j = 1, 70 do
		local y, w = 1 - 2 * rand(j * 3 + 1), rand(j * 7) * 6.28 + u * 0.8
		local c = sqrt(1 - y * y)
		local d = (1.25 * size + 9 * rand(j * 11) ^ 1.4 + 1.4 * u + 2.2 * kick * rand(j)) * suck
		Stage.puff(
			at.X + cos(w) * c * d,
			at.Y + y * d * 0.9 - 0.6 * u,
			at.Z + sin(w) * c * d,
			0.09 + 0.4 * rand(j * 5) ^ 3
		)
	end
	for i, k in KICKS do
		local a = (u - k) * 2
		if a <= 0 then
			continue
		end
		for j = 1, 24 + 12 * i do
			local s = j * 4.7 + i * 91
			local way = (WAYS[i] + V(rand(s + 2) - 0.5, rand(s + 3) - 0.5, rand(s + 4) - 0.5) * 1.1).Unit
			local d = (size * 0.95 + (7 + 24 * rand(s + 1)) * (1 - exp(-a * 3.2)) * 0.5) * suck
			Stage.puff(
				at.X + way.X * d,
				at.Y + way.Y * d - 1.6 * a * a,
				at.Z + way.Z * d,
				(0.10 + 0.6 * rand(s + 5) ^ 3) * (1 - 0.45 * clamp01(a))
			)
		end
	end
	return kick, tint, size
end

return Boil
