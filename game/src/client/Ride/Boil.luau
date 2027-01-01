--!strict
--!native
-- The "?" of the film Kiel approved (tools/mockup/catch/burst.js): a ball of sea water that hangs in the air
-- with streams winding up into it. The fish fights in there; every kick bulges the ball and turns its light to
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
local STREAMS, LONG = 6, 20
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
local streams: Mesh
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
		streams = weave(STREAMS, LONG, 2, function(g, j, i)
			return V(
				if i == 1 then -9 else 9,
				mix(-18, 18, (j - 1) / (LONG - 1)),
				if g % 2 == 0 then -9 else 9
			)
		end, function(g, j, i)
			return Vector2.new(i - 1, (j - 1) / (LONG - 1) * 1.3 + g * 0.37)
		end, Sea.Pictures.wake(true), "Streams")
		ball.part.Parent, streams.part.Parent = folder, folder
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
		ball.part.LocalTransparencyModifier, streams.part.LocalTransparencyModifier = 1, 1
		dark.Transparency = 1
		Stage.hide(dark)
	end
end

-- u: 0 to 1 through the moment. glows: the light, one colour more with each kick. Gives how hard it kicks
-- now, its colour and its size, for the light behind it.
function Boil.draw(
	u: number,
	at: Vector3,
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

	-- the streams climb the way it came and wind in
	local fade = 1 - ease(0.8, 0.95, u)
	local n = 0
	for g = 0, STREAMS - 1 do
		local spin = g * 1.047 + u * 9 + (g % 2) * 0.4
		local wide = (1 + 0.7 * rand(g * 7)) * (1 - 0.55 * pull) * fade
		local was: Vector3? = nil
		for j = 0, LONG - 1 do
			local v = j / (LONG - 1)
			local b = 1 - v
			local r = (mix(1, 1.25, v) + 0.5 * sin(v * 5 + g))
				* (if v < 0.8 then mix(1.7, 0.9, v / 0.8) else 0.9)
			local w = spin + v * 7
			local p = V(
				2.5 * b + 0.8 * sin(b * 4 + t * 5) + cos(w) * r,
				-15 * b ^ 1.2 + sin(w + 0.6) * r * 0.55 * v,
				1.6 * sin(b * 3 + t * 3) + sin(w) * r
			)
			local along = if was then p - was else Vector3.yAxis
			was = p
			local side = along:Cross(toEye)
			side = if side.Magnitude > 1e-3 then side.Unit else right
			local half = (wide * sin(PI * v ^ 0.8) + 0.03)
				* ease(0, 0.2, v)
				* 1.25
				* ease(0, 0.3, fade)
			streams.at[n + 1], streams.at[n + 2] = p - side * half, p + side * half
			local c = WHITE:Lerp(hot, clamp01(glow * 0.35))
			streams.color[n + 1], streams.color[n + 2] = c, c
			n += 2
		end
	end
	local flow = Vector2.new(0, (u * 1.6 + 0.25 * kick) % 1 - 1) -- the water runs up into the ball
	for i, p in streams.rest do
		streams.uv[i] = p - flow
	end
	local mesh = streams.mesh :: any
	mesh:BatchSetValues(streams.uid, streams.uv)
	send(streams, CFrame.new(at))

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
