--!strict
--!native
-- A sheet of water: a grid of points that is reshaped every frame (Calm and Wave say where the points are).
-- Its colours are worked out per point: the sky's shine, the sun's path and the green of a thin crest. The
-- picture on top has dark ripples that break the bright parts into glitter, and the foam.
--
-- This is the most expensive thing the client runs each frame, so it keeps to plain arrays and vectors.
-- Phones other than Android run it uncompiled.

local AssetService = game:GetService("AssetService")

local Pictures = require(script.Parent.Pictures)
local Sky = require(script.Parent.Sky)

local create, dot, cross, unit = vector.create, vector.dot, vector.cross, vector.normalize
local min = math.min

local SUN = Sky.SUN :: any
local SHINE, GOLD = create(0.40, 0.50, 0.66), create(1, 0.85, 0.66)
local WIDEST = 1950 -- studs one mesh may reach (Roblox stops at 2048)

type Piece = {
	part: MeshPart,
	mesh: EditableMesh,
	index: { number }, -- which points of the grid it has
	vid: { number },
	nid: { number },
	uid: { number },
	cid: { number },
	at: { any },
	normal: { any },
	uv: { any },
	color: { any },
	mid: any,
}

local Sheet = {}
Sheet.__index = Sheet

Sheet.TILE = 80 -- studs one picture covers

export type Sheet = typeof(setmetatable(
	{} :: {
		rows: number,
		across: number,
		at: { any }, -- where each point is, in the sheet's own space (set by fill)
		uv: { any },
		base: { any }, -- the water's own colour, without the light
		shine: { number }, -- how much of the sun it shows
		calm: { boolean }, -- no sky shine: the green part
		normal: { any },
		color: { any },
		level: (number, number) -> string, -- which picture lies on the cell at (row, across)
		pieces: { Piece },
		phase: number,
		shown: boolean,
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
		calm = table.create(n, false),
		normal = table.create(n, Vector3.yAxis :: any),
		color = table.create(n, Color3.new() :: any),
		level = level,
		pieces = {} :: { Piece },
		phase = 0,
		shown = true,
	}, Sheet)
end

-- Normals, and the colours of a third of the rows (`all`: of every row). eye: the camera in the sheet's space.
function Sheet.light(self: Sheet, eye: any, all: boolean)
	local rows, across = self.rows, self.across
	local at, base, shine, calm = self.at, self.base, self.shine, self.calm
	local normal, color = self.normal, self.color
	self.phase = (self.phase + 1) % 3
	local phase = self.phase
	for j = 1, rows do
		local a, b = if j > 1 then -across else 0, if j < rows then across else 0
		local from, to = (j - 1) * across + 1, j * across
		local paint = all or j % 3 == phase
		for n = from, to do
			local l, r = if n > from then n - 1 else n, if n < to then n + 1 else n
			local up = unit(cross(at[n + b] - at[n + a], at[r] - at[l]))
			normal[n] = up
			if paint then
				local view = unit(eye - at[n])
				local f = dot(up, view)
				if f < 0 then
					up, f = -up, -f
				end
				f = 1 - f
				local c = base[n]
				local glint = dot(up, unit(view + SUN))
				if not calm[n] then
					c += (SHINE - c) * (0.03 + 0.62 * f * f * f * f)
				end
				if glint > 0.86 then
					c += GOLD * (1.35 * glint ^ 34 * shine[n])
				end
				color[n] = Color3.new(min(1, c.x), min(1, c.y), min(1, c.z))
			end
		end
	end
end

function Sheet.send(self: Sheet, all: boolean)
	local at, normal, uv, color = self.at, self.normal, self.uv, self.color
	for i, p in self.pieces do
		local index, P, N, U, mid = p.index, p.at, p.normal, p.uv, p.mid
		for a, n in index do
			P[a], N[a], U[a] = at[n] - mid, normal[n], uv[n]
		end
		local mesh = p.mesh :: any
		mesh:BatchSetValues(p.vid, P)
		mesh:BatchSetValues(p.nid, N)
		mesh:BatchSetValues(p.uid, U)
		if all or i % 3 == self.phase then
			local C = p.color
			for a, n in index do
				C[a] = color[n]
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
	nid: { number },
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
		local v, n, u = copy:GetFaceVertices(f), copy:GetFaceNormals(f), copy:GetFaceUVs(f)
		local c = if cid then copy:GetFaceColors(f) else nil
		for i = 1, 3 do
			local a = slot[v[i]]
			nid[a], uid[a] = n[i], u[i]
			if cid and c then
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

-- Makes the meshes from where the points are now: fill and light the sheet first. Takes many frames.
-- x, z: how far apart the points are, along the middle row and column.
function Sheet.build(
	self: Sheet,
	folder: Instance,
	name: string,
	x: (number) -> number,
	z: (number) -> number
)
	local across = self.across
	local at, normal, uv, color = self.at, self.normal, self.uv, self.color
	local cutX, cutZ = cuts(across, x), cuts(self.rows, z)
	local groups: { [string]: { number } } = {}
	for j = 1, self.rows - 1 do
		for i = 1, across - 1 do
			local key = `{self.level(j, i)} {cutX[i]} {cutZ[j]}`
			local list = groups[key] or {}
			groups[key] = list
			table.insert(list, (j - 1) * across + i)
		end
	end
	for key, list in groups do
		local look = Pictures.water(string.sub(key, 1, 1))
		local lo, hi = at[list[1]] :: Vector3, at[list[1]] :: Vector3
		for _, n in list do
			for _, c in { n, n + 1, n + across, n + across + 1 } do
				lo, hi = lo:Min(at[c]), hi:Max(at[c])
			end
		end
		local mid = (lo + hi) / 2
		local mesh = AssetService:CreateEditableMesh()
		assert(mesh, "no memory left for the sea's meshes")
		local p = {
			index = {},
			vid = {},
			nid = {},
			uid = {},
			cid = {},
			at = {},
			normal = {},
			uv = {},
			color = {},
			mid = mid,
		} :: any
		local known: { [number]: number } = {}
		local function point(n: number): number
			local a = known[n]
			if not a then
				table.insert(p.index, n)
				a = #p.index
				known[n] = a
				p.vid[a] = mesh:AddVertex(at[n] - mid)
				p.nid[a] = mesh:AddNormal(normal[n])
				p.uid[a] = mesh:AddUV(uv[n])
				p.cid[a] = mesh:AddColor(color[n], 1)
			end
			return a
		end
		for _, n in list do
			local a, b, c, d = point(n), point(n + 1), point(n + across), point(n + across + 1)
			for _, t in { { a, c, b }, { b, c, d } } do
				local f = mesh:AddTriangle(p.vid[t[1]], p.vid[t[2]], p.vid[t[3]])
				mesh:SetFaceNormals(f, { p.nid[t[1]], p.nid[t[2]], p.nid[t[3]] })
				mesh:SetFaceUVs(f, { p.uid[t[1]], p.uid[t[2]], p.uid[t[3]] })
				mesh:SetFaceColors(f, { p.cid[t[1]], p.cid[t[2]], p.cid[t[3]] })
			end
			Pictures.breathe()
		end
		p.mesh = Sheet.fixed(mesh, p.vid, p.nid, p.uid, p.cid)
		p.part = Sheet.part(p.mesh, look, name)
		p.part.LocalTransparencyModifier = if self.shown then 0 else 1
		p.part.Parent = folder
		table.insert(self.pieces, p)
	end
end

function Sheet.place(self: Sheet, cf: CFrame)
	for _, p in self.pieces do
		p.part.CFrame = cf * CFrame.new(p.mid)
	end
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
