-- What Controllers/Detail leaves out, on the real map and without Studio: lune run tools/studio-tests/detail_test.luau
-- Counts the triangles in front of some cameras with everything drawn, and with the savings on, for a
-- monitor and a phone. Roblox's own coarser meshes, the terrain and the shadows are not in these numbers.
local fs = require("@lune/fs")
local roblox = require("@lune/roblox")
local serde = require("@lune/serde")
local offline = require("./offline")
local V, CF = roblox.Vector3, roblox.CFrame

local ART = "assets/art/models/painted/"
local data = serde.decode("json", fs.readFile(ART .. "map-data.json"))
local ink = serde.decode("json", fs.readFile(ART .. "outline-data.json"))
local function vec(t)
	return V.new(t[1], t[2], t[3])
end
local function signal()
	return { Connect = function() end }
end

-- the parts tools/forge/build.luau would make
local groups, parts, order = {}, {}, {}
for _, e in data.list do
	if not groups[e.g] then
		groups[e.g] = {
			Name = e.g,
			DescendantAdded = signal(),
			DescendantRemoving = signal(),
			inside = {},
			GetDescendants = function(self)
				return self.inside
			end,
		}
		table.insert(order, groups[e.g])
	end
	local s = if e.s then vec(e.s) else V.one
	local frame = CF.new(vec(e.a)) * CF.Angles(0, e.r, 0)
	local function put(name, q, line)
		local p = {
			Name = name,
			Position = (frame * CF.new(vec(q.center) * s)).Position,
			Size = vec(q.size) * s,
			LocalTransparencyModifier = 0,
			tris = q.tris,
			group = e.g,
			line = line,
			IsA = function(_, class)
				return class == "MeshPart"
			end,
			GetAttribute = function()
				return line
			end,
		}
		table.insert(groups[e.g].inside, p)
		table.insert(parts, p)
	end
	for k, mesh in data.pieces[e.p].meshes do
		put(`{e.p}_{k}`, mesh, nil)
		local o = ink[`{e.p}_{k}`]
		if o and e.g ~= "Lanes" then
			local grown = (vec(o.size) - vec(mesh.size)) / 2
			put("Outline", o, math.max(grown.X, grown.Y, grown.Z) * math.max(s.X, s.Y, s.Z))
		end
	end
end

local frame
local camera = {}
local smooth = { level = 0, off = false }
local load = offline.load({
	Vector3 = V,
	game = {
		GetService = function()
			return {
				RenderStepped = {
					Connect = function(_, f)
						frame = f
					end,
				},
			}
		end,
	},
	workspace = {
		CurrentCamera = camera,
		WaitForChild = function()
			return {
				ChildAdded = signal(),
				GetChildren = function()
					return order
				end,
			}
		end,
	},
}, { ["client/Controllers/Smooth"] = smooth })
load("client/Controllers/Detail").start()

local function look(from, to, screen)
	-- built by hand: Lune's CFrame.lookAt faces the other way than Roblox's
	local back = (from - to).Unit
	local right = V.yAxis:Cross(back).Unit
	camera.CFrame = CF.fromMatrix(from, right, back:Cross(right), back)
	camera.FieldOfView = 70
	camera.ViewportSize = screen
	for _ = 1, 40 do
		frame()
	end
end
local function count(): (number, number)
	local all, drawn = 0, 0
	local screen = camera.ViewportSize
	local tall = math.tan(math.rad(35))
	local wide = tall * screen.X / screen.Y
	for _, p in parts do
		if p.group == "Lanes" then
			continue
		end
		local q = camera.CFrame:PointToObjectSpace(p.Position)
		local r = p.Size.Magnitude / 2
		if
			-q.Z > -r
			and math.abs(q.X) < -q.Z * wide + r * math.sqrt(1 + wide * wide)
			and math.abs(q.Y) < -q.Z * tall + r * math.sqrt(1 + tall * tall)
		then
			all += p.tris
			if p.LocalTransparencyModifier == 0 then
				drawn += p.tris
			end
		end
	end
	return all, drawn
end

local VIEWS = {
	{ "plaza, walking", V.new(0, 14, 62), V.new(0, 20, -30) },
	{ "plaza, from above", V.new(0, 95, 62), V.new(5, 42, -45) },
	{ "main pier", V.new(0, 30, 150), V.new(0, 20, 0) },
	{ "island 1, hub behind", V.new(160, 25, 185), V.new(0, 15, 0) },
	{ "dock 1, out to sea", V.new(120, 14, 140), V.new(200, 5, 240) },
	{ "far out, looking back", V.new(330, 8, 400), V.new(0, 10, 0) },
}
for _, screen in { { "monitor", V.new(1920, 1080, 0) }, { "phone", V.new(844, 390, 0) } } do
	print(`{screen[1]}: thousand triangles, all / level 0 / 1 / 2`)
	for _, v in VIEWS do
		local row = {}
		for level = 0, 2 do
			smooth.level = level
			look(v[2], v[3], screen[2])
			local all, drawn = count()
			row[1] = row[1] or all // 1000
			table.insert(row, `{drawn // 1000} (-{math.round(100 * (1 - drawn / all))}%)`)
		end
		smooth.level = 0
		print(string.format("  %-22s", v[1]), table.concat(row, "  "))
	end
end

-- rules that must hold
local function hidden(p)
	return p.LocalTransparencyModifier == 1
end
look(V.new(0, 14, 62), V.new(0, 20, -30), V.new(1920, 1080, 0))
for _, p in parts do
	local far = (p.Position - camera.CFrame.Position).Magnitude
	local sunk = p.Position.Y + p.Size.Y / 2 < 0.05
	assert(p.group ~= "Lanes" or not hidden(p), "the lanes belong to SeaLanes")
	assert(far > 60 or sunk or not hidden(p), `{p.Name} is hidden {far} studs away`)
	assert(p.group == "Lanes" or not sunk or hidden(p), `{p.Name} is drawn under the sea`)
end
look(V.new(0, -6, 250), V.new(0, -8, 200), V.new(1920, 1080, 0))
for _, p in parts do
	local far = (p.Position - camera.CFrame.Position).Magnitude
	assert(far > 60 or not hidden(p), `under water {p.Name} is hidden {far} studs away`)
end
smooth.off = true
look(V.new(0, 14, 62), V.new(0, 20, -30), V.new(1920, 1080, 0))
for _, p in parts do
	assert(not hidden(p), "TestSmooth -1 must draw everything")
end
print("ok")
