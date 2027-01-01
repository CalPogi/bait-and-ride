--!strict
--!native
-- A sheet of water: a grid of points that is reshaped every frame (Calm and Wave say where the points are).
-- Its colours are worked out per point: the sky's shine, the sun's path and the green of a thin crest. The
-- picture on top has dark ripples that break the bright parts into glitter, and the foam.
--
-- This is the most expensive thing the client runs each frame, so it keeps to plain arrays and vectors.
-- Phones other than Android run it uncompiled.

local AssetService = game:GetService("AssetService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Pictures = require(script.Parent.Pictures)
local SeaShape = require(ReplicatedStorage.Shared.SeaShape)
local Sky = require(script.Parent.Sky)

local create, dot, cross, unit = vector.create, vector.dot, vector.cross, vector.normalize
local min, exp = math.min, math.exp

local SUN = Sky.SUN :: any
local SHINE, GOLD = create(0.50, 0.60, 0.74), create(1, 0.90, 0.74)
-- The sun and the sky are painted into the colours. The meshes face away from Roblox's own sun, or it lays a
-- grey-purple sheen over the dark water.
local AWAY = -Sky.SUN
-- Water fades into the haze sooner than the islands do (Lighting's fog): cool, and warm towards the sun.
local HAZE, WARM = create(0.47, 0.56, 0.69), create(0.84, 0.76, 0.66)
local LOW = unit(create(SUN.x, 0, SUN.z))
local ROOM = 120 -- studs the water may move out of the box its mesh was built with
local WIDEST = 1950 -- studs one mesh may reach (Roblox stops at 2048)

type Piece = {
	part: MeshPart,
	mesh: EditableMesh,
	index: { number }, -- which points of the grid it has
	vid: { number },
	uid: { number },
	cid: { number },
	nid: { number }, -- its normals, one for each point (Roblox splits them in the copy): see Sheet.look
	way: { any }, -- what they were last set to
	at: { any },
	uv: { any },
	color: { any },
	mid: any,
	band: number, -- which part of the sheet it lies in: see Sheet.near
	gain: { number }?, -- with lift: see Pictures.level
	lift: { any }?,
	looks: { [number]: SurfaceAppearance }?, -- only for Sheet.bare
}

-- What the ride tells the wave (Sea.ride).
export type Ride = SeaShape.Wave & {
	rider: number?, -- z of the rider, for the two below
	tube: number?, -- 0 to 1: how far inside the tube they are
	low: number?, -- the clear stretch of wall in the tube, as the ride counts it (0 the foot, 1 the lip):
	high: number?, -- white water shows below `low` and a heavy curtain above `high`
}

local Sheet = {}
Sheet.__index = Sheet

Sheet.TILE = 40 -- studs one picture covers
Sheet.WRAP = 160 -- where the sheets start counting again: a whole number of pictures
Sheet.AWAY = AWAY
Sheet.normal = AWAY :: any
Sheet.still = false -- only in tests: see Sea's TestSea
Sheet.saving = 0 -- 0 to 2: how much a slow device leaves out (Sea.save)
Sheet.ahead = 0 -- how much the camera looks out to sea, 1 straight out
Sheet.drift = 0 -- studs the ripples have slid under the waves ridden so far

export type Sheet = typeof(setmetatable(
	{} :: {
		rows: number,
		across: number,
		at: { any }, -- where each point is, in the sheet's own space (set by fill)
		uv: { any },
		base: { any }, -- the water's own colour, without the light
		shine: { number }, -- how much of the sun it shows
		sky: { number }, -- and how much of the sky
		color: { any },
		lit: { number }, -- how green each point's picture should be, 0 to 1
		top: { number }, -- how bright each point's colour may get: see Pictures.THIN
		level: (number, number) -> string, -- which picture lies on the cell at (row, across)
		pieces: { Piece },
		phase: number,
		shown: boolean,
		bald: number, -- the step of Sheet.bare
		split: number?, -- the light sea has two far parts: left and right of the near one belong to what is ahead up to
		-- this row, and to what is behind from it on
		box: { number }, -- first and last row, first and last column of the near part
		turn: number, -- which far part is worked out in this frame: 1 ahead, 2 behind, 3 left and right, more: none
		tints: number, -- the near colours are done in so many parts
		tint: number, -- and this is the part for this frame, or -1
		rest: boolean, -- the near part waits too
		used: { [string]: boolean }, -- its pictures
		whole: boolean, -- everything is
		blind: number, -- the far part nobody can see now, 1 or 2, or 0
		slow: boolean, -- the far colours change so slowly that half the rows a turn are enough
		round: number,
		joined: boolean, -- the far part ahead and the sides take the same turn
	},
	Sheet
))

function Sheet.new(rows: number, across: number, level: (number, number) -> string): Sheet
	local n = rows * across
	return setmetatable({
		rows = rows,
		across = across,
		at = table.create(n, vector.zero :: any),
		uv = table.create(n, Vector2.zero :: any),
		base = table.create(n, create(0.02, 0.09, 0.26) :: any),
		shine = table.create(n, 1),
		sky = table.create(n, 1),
		color = table.create(n, Color3.new() :: any),
		lit = table.create(n, 0),
		top = table.create(n, 1),
		level = level,
		pieces = {} :: { Piece },
		phase = 0,
		shown = true,
		bald = 0,
		split = nil :: number?,
		box = { 1, rows, 1, across },
		turn = 1,
		tints = 3,
		tint = 0,
		rest = false,
		used = {} :: { [string]: boolean },
		whole = true,
		blind = 0,
		slow = false,
		round = 0,
		joined = false,
	}, Sheet)
end

-- The near part of the sheet is worked out every frame, the far part in three parts in turn: a third of the work, and
-- two frames more or less cannot be seen there. Rows j0 to j1 and columns i0 to i1 are near.
function Sheet.near(self: Sheet, j0: number, j1: number, i0: number, i1: number, split: number?)
	self.box = { j0, j1, i0, i1 }
	self.split = split
end
-- At the start of each frame. all: everything now. blind: the far part (1 or 2) that nobody can see, or 0.
function Sheet.begin(self: Sheet, all: boolean, blind: number)
	local saving = Sheet.saving
	local cycle = if saving > 0 then 6 else 3
	self.phase = (self.phase + 1) % cycle
	self.turn = self.phase + 1
	-- the calm sea moves slowly: at the last level its near part can wait every second frame. The wave's never
	local half = saving > 1 and self.slow
	self.rest = half and self.phase % 2 == 1
	self.tints = if half then 3 else cycle
	if self.phase == 0 then
		self.round = 1 - self.round
	end
	self.whole = all or self.blind ~= 0 and self.blind ~= blind
	self.blind = blind
	if self.whole then
		self.rest = false
	end
	self.tint = if self.rest then -1 elseif half then self.phase // 2 else self.phase
end
-- The columns of row j that are worked out in this frame, first and last; 1, 0 for none.
function Sheet.range(self: Sheet, j: number): (number, number)
	local box, turn, split = self.box, self.turn, self.split
	local j0, j1 = box[1], box[2]
	local ahead, behind = turn == 1 and self.blind ~= 1, turn == 2 and self.blind ~= 2
	if self.whole or ahead and j <= j0 or behind and j >= j1 then
		return 1, self.across
	elseif j < j0 or j > j1 then
		return 1, 0
	elseif
		if split
			then ahead and j <= split or behind and j >= split
			else turn == (if self.joined then 1 else 3)
	then
		return 1, self.across
	elseif self.rest then
		return 1, 0
	end
	return box[3], box[4]
end

-- The colours of row j from column first to last. eye: the camera in the sheet's space.
local function row(self: Sheet, eye: any, j: number, first: number, last: number)
	local across = self.across
	local at, base, shine, sky = self.at, self.base, self.shine, self.sky
	local color, top = self.color, self.top
	local a, b = if j > 1 then -across else 0, if j < self.rows then across else 0
	local from, to = (j - 1) * across + 1, j * across
	for n = from + first - 1, from + last - 1 do
		local l, r = if n > from then n - 1 else n, if n < to then n + 1 else n
		local up = unit(cross(at[n + b] - at[n + a], at[r] - at[l]))
		local away = eye - at[n]
		local far = vector.magnitude(away)
		local view = away / far
		local f = dot(up, view)
		if f < 0 then
			up, f = -up, -f
		end
		f = 1 - f
		local c = base[n]
		local glint = dot(up, unit(view + SUN))
		-- close by one looks between the ripples, not along them: dark water, hardly any sky
		local near = min(1, far * 0.006)
		c += (SHINE - c) * ((0.24 + 0.62 * f * f * f * f) * sky[n] * (0.35 + 0.65 * near))
		if glint > 0.9 then
			-- the sun's path: a strip under the sun, not the whole sea
			local flat = math.sqrt(view.x * view.x + view.z * view.z)
			local along = -dot(view, LOW) / (flat + 1e-6)
			if along > 0.8 then
				-- narrower further out, as wide as the sun at the horizon
				local wide = along ^ (26 + min(260, far * 0.5))
				c += GOLD * (3.4 * glint ^ 48 * wide * shine[n])
			end
		end
		if far > 60 then
			local to = -dot(view, LOW)
			to = if to > 0 then to * to * to * to else 0
			c += (HAZE + (WARM - HAZE) * to - c) * (1 - exp((60 - far) * 0.0008))
		end
		local m = top[n]
		color[n] = Color3.new(min(m, c.x), min(m, c.y), min(m, c.z))
	end
end

-- The colours of what is worked out in this frame; of the near part a third of the rows.
function Sheet.light(self: Sheet, eye: any)
	local box, tints = self.box, self.tints
	local phase = self.tint
	local j0, j1, i0, i1 = box[1], box[2], box[3], box[4]
	for j = 1, self.rows do
		local from, to = self:range(j)
		if self.whole then
			row(self, eye, j, from, to)
		elseif j < j0 or j > j1 then
			if not self.slow or j % 2 == self.round then
				row(self, eye, j, from, to)
			end
		else
			if j % tints == phase then
				row(self, eye, j, i0, i1)
			end
			if from < i0 and to > 0 then
				row(self, eye, j, from, i0 - 1)
			end
			if to > i1 then
				row(self, eye, j, i1 + 1, to)
			end
		end
	end
end

local function evened(c: Color3, gain: number, lift: any): Color3
	return Color3.new(
		math.clamp(c.R * gain + lift.x, 0, 1),
		math.clamp(c.G * gain + lift.y, 0, 1),
		math.clamp(c.B * gain + lift.z, 0, 1)
	)
end

-- Which way all the water faces for Roblox's own light: to the camera, but never to the sun. Facing away from the
-- camera it got a grey sheen from Roblox's sky, and facing the sun a purple one. look: the camera's, in the sheet's space.
function Sheet.look(look: any)
	Sheet.ahead = -look.Z
	local n = create(-look.X, 0.6 - look.Y, -look.Z)
	local sun = dot(n, SUN)
	if sun > 0 then
		n -= SUN * sun
	end
	Sheet.normal = unit(n)
end

-- Hands this frame's part of the sheet to Roblox. cf: where the sheet is. A far piece stays where it was until its
-- next turn: its water is right for that place, and would slide to and fro if it went along.
function Sheet.send(self: Sheet, cf: CFrame)
	if Sheet.still then
		return
	end
	local at, uv, color = self.at, self.uv, self.color
	local whole, tints = self.whole, self.tints
	local phase = self.tint
	local turn = if self.turn == self.blind then -1 else self.turn -- -1: no far piece
	-- A sheet that moves along must be joined: with the part ahead newer than the sides the sea opened up between them,
	-- by as much as the ride moves in a frame.
	local sides = if self.joined then 1 else 3
	for i, p in self.pieces do
		local band = if p.band == 3 then sides else p.band
		if not (whole or band == 0 and not self.rest or band == turn) then
			if p.band == 2 then
				p.part.CFrame = cf * CFrame.new(p.mid) -- held back it would leave a gap behind the near part
			end
			continue
		end
		local index, P, U, mid = p.index, p.at, p.uv, p.mid
		for a, n in index do
			P[a], U[a] = at[n] - mid, uv[n]
		end
		local mesh = p.mesh :: any
		mesh:BatchSetValues(p.vid, P)
		mesh:BatchSetValues(p.uid, U)
		p.part.CFrame = cf * CFrame.new(mid)
		if whole or p.band > 0 or i % tints == phase then
			local way, now = p.way, Sheet.normal
			if not way[1] or dot(way[1], now) < 0.9998 then
				for a = 1, #p.nid do
					way[a] = now
				end
				mesh:BatchSetValues(p.nid, way)
			end
			local C, gain, lift = p.color, p.gain, p.lift
			if gain and lift then
				for a, n in index do
					C[a] = evened(color[n], gain[a], lift[a])
				end
			else
				for a, n in index do
					C[a] = color[n]
				end
			end
			mesh:BatchSetValues(p.cid, C)
		end
	end
end

-- A mesh that can still grow holds 10 MB of the small memory Roblox gives these; a copy of fixed size about 1.
-- The points keep their ids, the rest are read back.
function Sheet.fixed(
	mesh: EditableMesh,
	vid: { number },
	uid: { number },
	cid: { number }?
): EditableMesh
	local copy = (AssetService :: any):CreateEditableMeshAsync(
		Content.fromObject(mesh),
		{ FixedSize = true }
	)
	mesh:Destroy()
	assert(copy, "no memory left for the sea's meshes")
	local slot: { [number]: number } = {}
	for a, v in vid do
		slot[v] = a
	end
	for _, f in copy:GetFaces() do
		local v, u = copy:GetFaceVertices(f), copy:GetFaceUVs(f)
		local c = if cid then copy:GetFaceColors(f) else nil
		for i = 1, 3 do
			local a = slot[v[i]]
			if a then
				uid[a] = u[i]
			end
			if a and cid and c then
				cid[a] = c[i]
			end
		end
	end
	return copy
end

function Sheet.part(mesh: EditableMesh, look: SurfaceAppearance, name: string): MeshPart
	local part = AssetService:CreateMeshPartAsync(Content.fromObject(mesh), {
		CollisionFidelity = Enum.CollisionFidelity.Box,
		RenderFidelity = Enum.RenderFidelity.Precise,
	})
	part.Name = name
	part.Anchored = true
	part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = false, false, false, false
	part.DoubleSided = true
	part.Color = Color3.new(1, 1, 1)
	look.Parent = part
	return part
end

-- Cuts a line of points into stretches a mesh can hold: for each step, which stretch it is in.
local function cuts(n: number, at: (number) -> number): { number }
	local out: { number } = {}
	local now, from = 1, at(1)
	for i = 1, n - 1 do
		if math.abs(at(i + 1) - from) > WIDEST then
			now += 1
			from = at(i)
		end
		out[i] = now
	end
	return out
end

-- As few meshes as will do: each takes cells of its group until it is as wide as a mesh may be.
type Box = { lo: Vector3, hi: Vector3, list: { number } }
local function packed(
	groups: { [string]: { number } },
	at: { any },
	across: number
): { [string]: { number } }
	local out = {}
	for key, list in groups do
		table.sort(list, function(a, b)
			return at[a].x < at[b].x
		end)
		local boxes: { Box } = {}
		for _, n in list do
			local lo, hi = at[n] :: Vector3, at[n] :: Vector3
			for _, c in { n + 1, n + across, n + across + 1 } do
				lo, hi = lo:Min(at[c]), hi:Max(at[c])
			end
			local found = false
			for _, b in boxes do
				local wide = b.hi:Max(hi) - b.lo:Min(lo)
				if wide.X <= WIDEST and wide.Z <= WIDEST then
					b.lo, b.hi = b.lo:Min(lo), b.hi:Max(hi)
					table.insert(b.list, n)
					found = true
					break
				end
			end
			if not found then
				table.insert(boxes, { lo = lo, hi = hi, list = { n } })
			end
		end
		for i, b in boxes do
			out[`{key} {i}`] = b.list
		end
	end
	return out
end

-- Makes the meshes from where the points are now: fill and light the sheet first, with the camera as high as it
-- will get: Roblox hides a part by the box it has now. Takes many frames.
-- x, z: how far apart the points are, along the middle row and column.
function Sheet.build(
	self: Sheet,
	folder: Instance,
	name: string,
	x: (number) -> number,
	z: (number) -> number
)
	local across = self.across
	local at, uv, color = self.at, self.uv, self.color
	local cutX, cutZ = cuts(across, x), cuts(self.rows, z)
	local groups: { [string]: { number } } = {}
	local top, box, split = self.top, self.box, self.split
	for n = 1, self.rows * across do
		top[n] = 4
	end
	for j = 1, self.rows - 1 do
		for i = 1, across - 1 do
			local level = Pictures.pick(self.level(j, i))
			if not Pictures.THIN[level] then
				local n = (j - 1) * across + i
				top[n], top[n + 1], top[n + across], top[n + across + 1] = 1, 1, 1, 1
			end
			local band = if j < box[1]
				then 1
				elseif j >= box[2] then 2
				elseif i < box[3] or i >= box[4] then (if not split
					then 3
					elseif j < split then 1
					else 2)
				else 0
			local key = if split then `{level} {band}` else `{level} {band} {cutX[i]} {cutZ[j]}`
			local list = groups[key] or {}
			groups[key] = list
			table.insert(list, (j - 1) * across + i)
		end
	end
	if split then
		groups = packed(groups, at, across)
	end
	for key, list in groups do
		local level = string.sub(key, 1, 1)
		local band = tonumber(string.sub(key, 3, 3)) :: number
		local turned = level == "O" -- on the wave its ripples turn to lie along the crest
		local bare = turned or level == "o" -- open water that loses its foam lace little by little: see Sheet.bare
		if bare then
			level = "0"
		end
		self.used[level] = true
		local look = Pictures.look(level)
		local even = turned
			or Pictures.THIN[level] ~= nil
			or level ~= "T" and level ~= string.lower(level)
		local lo, hi = at[list[1]] :: Vector3, at[list[1]] :: Vector3
		for _, n in list do
			for _, c in { n, n + 1, n + across, n + across + 1 } do
				lo, hi = lo:Min(at[c]), hi:Max(at[c])
			end
		end
		local mid = (lo + hi) / 2
		local mesh = AssetService:CreateEditableMesh()
		assert(mesh, "no memory left for the sea's meshes")
		local away = mesh:AddNormal(AWAY)
		local p = {
			index = {},
			vid = {},
			uid = {},
			cid = {},
			at = {},
			uv = {},
			color = {},
			mid = mid,
			band = band,
			gain = if even then {} else nil,
			lift = if even then {} else nil,
		} :: any
		local known: { [number]: number } = {}
		local function point(n: number): number
			local a = known[n]
			if not a then
				table.insert(p.index, n)
				a = #p.index
				known[n] = a
				p.vid[a] = mesh:AddVertex(at[n] - mid)
				p.uid[a] = mesh:AddUV(uv[n])
				local c = color[n]
				if even then
					p.gain[a], p.lift[a] =
						Pictures.level(if turned then "E" else level, self.lit[n])
					c = evened(c, p.gain[a], p.lift[a])
				end
				p.cid[a] = mesh:AddColor(c, 1)
			end
			return a
		end
		for _, n in list do
			local a, b, c, d = point(n), point(n + 1), point(n + across), point(n + across + 1)
			for _, t in { { a, c, b }, { b, c, d } } do
				local f = mesh:AddTriangle(p.vid[t[1]], p.vid[t[2]], p.vid[t[3]])
				mesh:SetFaceNormals(f, { away, away, away })
				mesh:SetFaceUVs(f, { p.uid[t[1]], p.uid[t[2]], p.uid[t[3]] })
				mesh:SetFaceColors(f, { p.cid[t[1]], p.cid[t[2]], p.cid[t[3]] })
			end
			Pictures.breathe()
		end
		-- Roblox hides a part by the box it is built with, and the water moves out of that: a triangle without area
		-- makes the box wider on all sides, the middle stays
		local size = hi - lo
		local wide = create(
			size.x / 2 + math.min(ROOM, (2040 - size.x) / 2),
			size.y / 2 + math.min(ROOM, (2040 - size.y) / 2),
			size.z / 2 + math.min(ROOM, (2040 - size.z) / 2)
		)
		local f = mesh:AddTriangle(
			mesh:AddVertex(-wide :: any),
			mesh:AddVertex(wide :: any),
			mesh:AddVertex(Vector3.zero)
		)
		mesh:SetFaceNormals(f, { away, away, away })
		mesh:SetFaceUVs(f, { p.uid[1], p.uid[1], p.uid[1] })
		mesh:SetFaceColors(f, { p.cid[1], p.cid[1], p.cid[1] })
		p.mesh = Sheet.fixed(mesh, p.vid, p.uid, p.cid)
		p.nid, p.way = p.mesh:GetNormals(), {}
		p.part = Sheet.part(p.mesh, look, name)
		p.part.LocalTransparencyModifier = if self.shown then 0 else 1
		p.part.Parent = folder
		if bare then
			p.looks = { [0] = look }
			for step = 1, Pictures.CLEAN do
				local letter = string.sub(Pictures.GREENS, step, step)
				letter = Pictures.pick(
					if turned and step == Pictures.CLEAN then string.upper(letter) else letter
				)
				self.used[letter] = true
				p.looks[step] = Pictures.look(letter)
			end
		end
		table.insert(self.pieces, p)
	end
end

-- How much of the lace is gone on the cells of level "O", in steps nobody sees. much: 0 to 1.
function Sheet.bare(self: Sheet, much: number)
	local step = math.round(much * Pictures.CLEAN)
	if step == self.bald then
		return
	end
	self.bald = step
	for _, p in self.pieces do
		local looks = p.looks
		if looks then
			for i, look in looks do
				look.Parent = if i == step then p.part else nil
			end
		end
	end
end

-- Gives all its memory back.
function Sheet.free(self: Sheet)
	for _, p in self.pieces do
		for _, look in p.looks or {} do
			look:Destroy()
		end
		p.part:Destroy()
		p.mesh:Destroy()
	end
	table.clear(self.pieces)
end

function Sheet.show(self: Sheet, on: boolean)
	if on ~= self.shown then
		self.shown = on
		for _, p in self.pieces do
			p.part.LocalTransparencyModifier = if on then 0 else 1
		end
	end
end

return Sheet
