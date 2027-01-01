-- How long the sea's own sums take a frame, and how much it hands to Roblox, outside Studio:
--   lune run tools/studio-tests/sea_bench.luau [GAME/SRC]     (another folder: an older version to compare with)
-- Runs the real Calm, Wave and Sheet on stand-ins for Roblox's meshes. What Roblox does with them is not in the time.
local fs, luau, process = require("@lune/fs"), require("@lune/luau"), require("@lune/process")
local root = process.args[1] or "game/src"

local sent, calls = 0, 0
local function mesh()
	local n, m = 0, {}
	local function id()
		n += 1
		return n
	end
	m.AddVertex, m.AddUV, m.AddColor, m.AddNormal, m.AddTriangle = id, id, id, id, id
	local function nothing() end
	m.SetFaceNormals, m.SetFaceUVs, m.SetFaceColors, m.Destroy = nothing, nothing, nothing, nothing
	m.GetFaces, m.GetNormals = function()
		return {}
	end, function()
		return {}
	end
	m.BatchSetValues = function(_, ids)
		sent += #ids
		calls += 1
	end
	return m
end
local function look()
	return { Clone = look }
end
local V3 = setmetatable({ new = vector.create, zero = vector.zero }, {})
local frame = setmetatable({}, {
	__mul = function(a)
		return a
	end,
})
local pieces = {}
local stubs = {
	vector = vector,
	Vector3 = V3,
	Vector2 = {
		zero = { 0, 0 },
		new = function(a, b)
			return { a, b }
		end,
	},
	Color3 = {
		new = function(a, b, c)
			return { R = a or 0, G = b or 0, B = c or 0 }
		end,
		fromRGB = function() end,
	},
	CFrame = {
		new = function()
			return frame
		end,
		identity = frame,
	},
	Content = {
		fromObject = function(x)
			return x
		end,
	},
	Enum = setmetatable({}, {
		__index = function(t)
			return t
		end,
	}),
	task = { wait = function() end },
}
local services = {
	AssetService = {
		CreateEditableMesh = mesh,
		CreateEditableMeshAsync = mesh,
		CreateMeshPartAsync = function()
			local p = {}
			table.insert(pieces, p)
			return p
		end,
	},
	ReplicatedStorage = {
		Shared = {
			SeaShape = "shared/SeaShape",
			Data = { WaveSkin = "shared/Data/WaveSkin" },
		},
	},
}
stubs.game = {
	GetService = function(_, name)
		return services[name] or {}
	end,
}
local loaded: { [string]: any } = {}
local parent = {}
for _, name in { "Pictures", "Sheet", "Sky", "Calm", "Wave", "Wake" } do
	parent[name] = "client/Sea/" .. name
end
parent.Data = { WaveSkin = "shared/Data/WaveSkin" }
local function load(path: any): any
	if path == "./Data/WaveSkin" then
		path = "shared/Data/WaveSkin"
	end
	if loaded[path] then
		return loaded[path]
	end
	local code = fs.readFile(`{root}/{path}.luau`)
	if path == "client/Sea/Sky" then
		return { SUN = vector.normalize(vector.create(0.62, 0.25, -1)) }
	end
	-- a vector of Studio's has Min and Max
	code = code:gsub("lo:Min%(at%[c%]%), hi:Max%(at%[c%]%)", "vector.min(lo, at[c]), vector.max(hi, at[c])")
	if path == "client/Sea/Wave" then
		code = code:gsub("local puff = Pictures.puff%(%).-\nend\n\nlocal function stand", "end\nlocal function stand")
		code = code:gsub("\tstand%(.-\n", "\n")
		code = code:gsub("\tif deep == 0 then.-\n\tend", "")
	end
	stubs.script = { Parent = parent }
	stubs.require = load
	local env = setmetatable(table.clone(stubs), { __index = getfenv() })
	local result = luau.load(code, { debugName = path, environment = env, codegenEnabled = false })()
	if path == "client/Sea/Pictures" then
		result.water = look
		result.breathe = function() end
	end
	loaded[path] = result
	return result
end

local Calm, Wave, Sheet = load("client/Sea/Calm"), load("client/Sea/Wave"), load("client/Sea/Sheet")
Calm.fill(vector.create(0, 200, 0), 0, true)
Calm.build({})
local calmParts = #pieces
Wave.build({})
print("meshes", calmParts, #pieces - calmParts)
local function run(name: string, step: (number) -> ())
	for i = 1, 30 do
		step(i)
	end
	sent, calls = 0, 0
	local worst, from = 0, os.clock()
	for i = 31, 330 do
		local a = os.clock()
		step(i)
		worst = math.max(worst, os.clock() - a)
	end
	print(
		string.format(
			"%-6s %.2f ms a frame, slowest %.2f; %d values in %.1f calls",
			name,
			(os.clock() - from) / 300 * 1000,
			worst * 1000,
			sent / 300,
			calls / 300
		)
	)
end
Sheet.look(vector.create(0.1, -0.2, -0.97))
run("calm", function(i)
	Calm.step(frame, vector.create(6, 11, -226), 40 + i / 30, false)
end)
run("wave", function(i)
	local w = { z = -900 - i * 3, t = 40 + i / 30, lock = 40, size = 1, tube = 0 }
	Wave.step(frame, w, vector.create(20, 20, w.z + 60), false)
end)
