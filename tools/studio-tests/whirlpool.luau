-- Writes the "?"'s ball and whirlpool (client/Ride/Boil) as triangles, to look at them outside Studio:
--   lune run tools/studio-tests/whirlpool.luau OUT [FROM TO]; lune run tools/studio-tests/foam_picture.luau OUT/foam
--   python3 tools/studio-tests/whirlpool.py OUT
local fs = require("@lune/fs")
local out = require("@lune/process").args[1]
local roblox = require("@lune/roblox")
local offline = require("./offline")
local V = roblox.Vector3
local meshes = {}
local function mesh()
	local n = 0
	local m = { uv = {}, at = {}, color = {}, alpha = {}, faces = {} }
	local function id()
		n += 1
		return n
	end
	m.AddNormal, m.AddVertex, m.AddUV, m.AddColor = id, id, id, id
	m.AddTriangle = function(_, a, b, c)
		table.insert(m.faces, { a, b, c })
		return #m.faces
	end
	m.SetFaceNormals, m.SetFaceUVs, m.SetFaceColors = id, id, id
	m.SetColorAlpha = function(_, c, a)
		m.alpha[c] = a
	end
	m.BatchSetValues = function(_, ids, values)
		for i, v in ids do
			m.at[v] = values[i]
		end
	end
	return m
end
local nothing = function() end
local puffs = {}
local Stage = {
	folder = nothing, hide = nothing, move = nothing,
	part = function() return {} end, cf = function(c) return c end,
	puff = function(x, y, z, s) if s > 0.045 then table.insert(puffs, `{x} {y} {z} {s}`) end end,
}
local load = offline.load({
	game = { GetService = function() return { CreateEditableMesh = mesh } end },
	Vector3 = V, Vector2 = roblox.Vector2, CFrame = roblox.CFrame, Color3 = roblox.Color3,
}, {
	["client/Sea"] = { ready = true, Pictures = { water = nothing, column = nothing } },
	["client/Sea/Sheet"] = {
		fixed = function(m) return m end,
		part = function(m, _, name) meshes[name] = m return {} end,
	},
	["client/Ride/Stage"] = Stage,
})
local Boil = load("client/Ride/Boil")
Boil.build()
assert(Boil.ready, "not built")
local glows = { roblox.Color3.fromRGB(120, 200, 255), roblox.Color3.fromRGB(110, 220, 140), roblox.Color3.fromRGB(90, 150, 255), roblox.Color3.fromRGB(190, 110, 255) }
-- from=0.3 to=0.64: ten moments evenly between those
local first, last = tonumber(require("@lune/process").args[2]) or 0.3, tonumber(require("@lune/process").args[3]) or 0.633
for shot = 1, 10 do
	local u = first + (last - first) * (shot - 1) / 9
	table.clear(puffs)
	local at = V.new(0, 30, 0)
	local w = 0.62 + 0.38 * u
	local eye = at + V.new(math.cos(w) * 20, 1.2 * u - 3.2, -math.sin(w) * 20)
	local before = os.clock()
	Boil.draw(u, at, 0, glows, eye, u * 2)
	if shot == 1 then
		print(`{math.round((os.clock() - before) * 1e5) / 100} ms outside Studio`)
	end
	for name, m in meshes do
		local lines = {}
		for _, f in m.faces do
			local w = {}
			for _, a in f do -- vertex, uv and colour were added one after the other
				local p, t, c = m.at[a] + at, m.at[a + 1], m.at[a + 2]
				t = t or roblox.Vector2.zero
				assert(p.X == p.X and p.Y == p.Y, "not a number")
				table.insert(w, `{p.X} {p.Y} {p.Z} {t.X} {t.Y} {c.R} {c.G} {c.B} {m.alpha[a + 2] or 1}`)
			end
			table.insert(lines, table.concat(w, " "))
		end
		fs.writeFile(`{out}/{name}-{shot}.txt`, table.concat(lines, "\n"))
	end
	fs.writeFile(`{out}/puffs-{shot}.txt`, table.concat(puffs, "\n"))
end
