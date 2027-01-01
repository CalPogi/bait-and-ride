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
local LAYERS, LONG, TURNS = 2, 22, 28 -- of the funnel: dark water, and the foam that winds up around it
local BANDS, TWIST = 4, 1.9 -- streaks of foam side by side, and how often they wind round on the way up
local DEEP, CLEAR, SKY =
	Color3.new(0.02, 0.15, 0.30), Color3.new(0.06, 0.56, 0.60), Color3.new(0.50, 0.76, 0.90)
local WHITE = Color3.new(1, 1, 1)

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
	local m = { vid = {}, uid = {}, cid = {}, at = {}, color = {}, rest = {}, uv = {} } :: any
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
		funnel = weave(LAYERS, LONG, TURNS, function(g, j, i)
			local w = (i - 1) / (TURNS - 1) * 2 * PI
			return V(cos(w) * 13, mix(-32, 6, (j - 1) / (LONG - 1)), sin(w) * 13)
		end, function(g, j, i)
			local v, round = (j - 1) / (LONG - 1), (i - 1) / (TURNS - 1)
			-- whole streaks, so that the picture meets itself at the back; closer together as the funnel narrows
			local n = if g == 1 then BANDS - 1 else BANDS
			return Vector2.new(round * n + TWIST * v ^ 0.7 * n + g * 0.37, v * 1.6 + g * 0.31)
		end, Sea.Pictures.wake(), "Whirlpool")
		for g = 0, LAYERS - 1 do -- it has no edge: it thins out into the sea and into the ball
			for j = 0, LONG - 1 do
				local v = j / (LONG - 1)
				for i = 1, TURNS do
					funnel.mesh:SetColorAlpha(
						funnel.cid[(g * LONG + j) * TURNS + i],
						ease(0, 0.16, v) * (1 - ease(0.8, 1, v)) * (if g == 0 then 0.9 else 0.5)
					)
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

	-- The whirlpool stands on the sea right under the ball: wide and flat on the water, narrow in the middle, and
	-- round the ball's underside at the top. Every kick runs up it as a bulge, and at the end the ball drinks it.
	local gone = ease(Boil.LAST + 0.02, 0.96, u)
	local top = -0.8 * tall * size
	local foot = mix(math.clamp(sea - at.Y, -30, top - 6), top - 0.5, gone)
	local neck = 0.34 * size * thin * (1 - 0.4 * gone)
	local spin = t * 7 + 5 * kick
	local n = 0
	for g = 0, LAYERS do -- 0: the dark water inside
		local m = if g == 0 then core else funnel
		if g == 1 then
			n = 0
		end
		for j = 0, LONG - 1 do
			local v = j / (LONG - 1)
			local y = mix(foot, top, v)
			local r = neck * (1 + 0.1 * sin(v * 9 - t * 6))
				+ (1 - gone) * (8.5 * exp(-v * 9) + 1.6 * exp(-v * 2.6))
				+ 0.2 * size * thin * ease(0.74, 1, v)
			for i, k in KICKS do
				local a = (u - k) * 2
				if a > 0 then
					r += 0.9 * amp[i] * exp(-((v - a * 2.2) * 6) ^ 2)
				end
			end
			r += if g == 0
				then -0.18
				elseif g == 1 then 0
				else 0.3 * (1 - v) + 0.2 * sin(v * 14 - t * 5)
			r = max(0.05, r)
			-- it bends a little, but both ends stay under the ball's middle
			local sway = 0.45 * sin(PI * v)
			local cx, cz = sway * sin(t * 2.6 + v * 4), sway * cos(t * 2.1 + v * 3)
			for i = 0, TURNS - 1 do
				n += 1
				local w = i / (TURNS - 1) * 2 * PI
				local x, z = cos(w), sin(w)
				local lump = 1
					+ 0.07 * sin(2 * w + spin - v * 8)
					+ 0.04 * sin(3 * w + spin * 1.4 + v * 11)
				-- the dark water dips under the sea at its rim, so that no edge shows
				local low = if g == 0 then 1.5 * exp(-v * 12) else 0
				m.at[n] = V(cx + x * r * lump, y - low, cz + z * r * lump)
				local front = x * toEye.X + z * toEye.Z -- 1 towards the camera, 0 at the sides, -1 at the back
				if g == 0 then
					local c = DEEP:Lerp(CLEAR, clamp01(0.25 + 0.55 * max(0, front) + 0.25 * v))
					c = c:Lerp(hot, clamp01(glow * 0.3 * v))
					m.color[n] = c:Lerp(SKY, 0.6 * (1 - math.abs(front)) ^ 3)
				else
					-- round: bright in front, blue towards the sides and dim at the back
					local c = CLEAR:Lerp(WHITE, clamp01(0.32 + 0.6 * front))
					m.color[n] = c:Lerp(hot, clamp01(glow * 0.3))
				end
			end
		end
	end
	-- the streaks run round and up, the outer ones faster; whole pictures are left out, or the numbers grow
	for i, p in funnel.rest do
		local fast = if i > LONG * TURNS then 1.35 else 1
		funnel.uv[i] = p + Vector2.new(-spin * 0.16 * BANDS * fast, -u * 2.4 * fast)
	end
	for i, p in core.rest do
		core.uv[i] = p + Vector2.new(-spin * 0.1, -u * 1.2)
	end
	for _, m in { core, funnel } do
		local mesh = m.mesh :: any
		mesh:BatchSetValues(m.uid, m.uv)
		send(m, CFrame.new(at))
	end
	-- spray thrown off where it stands on the sea, and drops that climb around it
	for j = 1, 36 do
		local w, far = j * 2.4 + spin * 0.5, 5 + 4.5 * rand(j * 13)
		Stage.puff(
			at.X + cos(w) * far,
			at.Y + foot + 0.3 + 1.1 * rand(j * 17) * (1 + math.sin(t * 6 + j)),
			at.Z + sin(w) * far,
			(0.35 + 0.5 * rand(j * 19)) * (1 - gone)
		)
		local v = (rand(j * 23) + t * (0.35 + 0.3 * rand(j * 29))) % 1
		local r = neck * 1.7 + 5 * exp(-v * 7) + 1.2 * rand(j * 31)
		local a = j * 1.9 + spin * 0.8
		Stage.puff(
			at.X + cos(a) * r,
			at.Y + mix(foot, top, v),
			at.Z + sin(a) * r,
			(0.1 + 0.16 * rand(j * 37)) * sin(PI * v) * (1 - gone)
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
