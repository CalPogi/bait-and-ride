-- Loads the game's own Sea modules outside Studio, on stand-ins for Roblox (for sea_bench and sea_light_test).
-- make(root, compiled) gives: load(path), count (meshes, images and what was handed over), tick() for a frame.
local fs, luau = require("@lune/fs"), require("@lune/luau")

return function(root: string, compiled: boolean?)
	local count = { meshes = 0, images = 0, bytes = 0, points = 0, sent = 0, calls = 0, parts = 0 }
	local function nothing() end
	local function mesh(from)
		local n, m = 0, { alive = true }
		if type(from) == "table" and from.alive then
			n = from.n
		end
		local function id()
			n += 1
			m.n = n
			return n
		end
		count.meshes += 1
		m.AddUV, m.AddColor, m.AddNormal, m.AddTriangle = id, id, id, id
		m.AddVertex = function()
			m.corners = (m.corners or 0) + 1
			return id()
		end
		m.SetFaceNormals, m.SetFaceUVs, m.SetFaceColors, m.SetColorAlpha = nothing, nothing, nothing, nothing
		m.GetFaces, m.GetNormals = function()
			return {}
		end, function()
			return {}
		end
		m.BatchSetValues = function(_, ids)
			assert(m.alive, "a mesh is used after it was given back")
			count.sent += #ids
			count.calls += 1
		end
		m.Destroy = function()
			assert(m.alive, "a mesh is given back twice")
			m.alive = false
			count.meshes -= 1
		end
		return m
	end
	local function thing(class)
		local t = { ClassName = class }
		t.Destroy = function(self)
			if self.gone then
				return
			end
			self.gone = true
			self.Parent = nil
		end
		t.Clone = function(self)
			assert(not self.gone, "a look is copied after it was given back")
			local c = thing(class)
			for k, v in self do
				if c[k] == nil then
					c[k] = v
				end
			end
			return c
		end
		t.IsA = function(self, what)
			return self.ClassName == what
		end
		t.GetChildren, t.Clear = function()
			return {}
		end, nothing
		return t
	end
	local frameMeta = {}
	local frame = setmetatable({}, frameMeta)
	frameMeta.__mul = function()
		return frame
	end
	frameMeta.__index = {
		LookVector = vector.create(0, 0, -1),
		Position = vector.create(0, 12, -226),
		PointToObjectSpace = function(_, p)
			return p
		end,
		VectorToObjectSpace = function(_, p)
			return p
		end,
		VectorToWorldSpace = function(_, p)
			return p
		end,
	}
	local function pair(a, b)
		return { a, b, X = a, Y = b }
	end
	local enum
	enum = setmetatable({}, {
		__index = function()
			return enum
		end,
	})
	local waiting: { thread } = {}
	local own: { [thread]: boolean } = {} -- those started here: only they wait
	local steps: { () -> () } = {}
	local function spawn(f, ...)
		local co = if type(f) == "thread" then f else coroutine.create(f)
		own[co] = true
		local ok, why = coroutine.resume(co, ...)
		assert(ok, why)
		if coroutine.status(co) ~= "dead" then
			table.insert(waiting, co)
		end
		return co
	end
	local function color(a, b, c)
		return {
			R = a or 0,
			G = b or 0,
			B = c or 0,
			Lerp = function(s)
				return s
			end,
		}
	end
	local stubs: any = {
		Vector3 = {
			new = function(x, y, z)
				return vector.create(x or 0, y or 0, z or 0)
			end,
			zero = vector.zero,
		},
		Vector2 = { zero = pair(0, 0), new = pair },
		Color3 = { new = color, fromRGB = color },
		CFrame = {
			new = function()
				return frame
			end,
			lookAt = function()
				return frame
			end,
			identity = frame,
		},
		Content = {
			fromObject = function(x)
				return x
			end,
		},
		Instance = { new = thing },
		NumberRange = { new = pair },
		NumberSequence = { new = pair },
		NumberSequenceKeypoint = { new = pair },
		ColorSequence = { new = pair },
		Region3 = { new = pair },
		Random = {
			new = function(seed)
				local s = seed or 7
				return {
					NextNumber = function()
						s = (s * 48271) % 2147483647
						return s / 2147483647
					end,
				}
			end,
		},
		Enum = enum,
		warn = function(...)
			error("warned: " .. table.concat({ ... }, " "))
		end,
		task = {
			wait = function()
				if own[coroutine.running()] then
					coroutine.yield()
				end
			end,
			spawn = spawn,
		},
		debug = setmetatable({ profilebegin = nothing, profileend = nothing }, { __index = debug }),
		typeof = function(x)
			return if type(x) == "table" and x.static then "Content" else typeof(x)
		end,
	}
	stubs.workspace = {
		CurrentCamera = { CFrame = frame },
		GetServerTimeNow = os.clock,
		GetAttribute = nothing,
		Terrain = {
			ReadVoxelChannels = function()
				return { LiquidOccupancy = {} }
			end,
		},
	}
	local picture = {
		CreateEditableImage = function(_, o)
			local bytes = o.Size.X * o.Size.Y * 4
			local image = { alive = true }
			count.images += 1
			count.bytes += bytes
			image.WritePixelsBuffer = nothing
			image.Destroy = function()
				assert(image.alive, "a picture is given back twice")
				image.alive = false
				count.images -= 1
				count.bytes -= bytes
			end
			return image
		end,
		CreateSurfaceAppearanceAsync = function(_, o)
			local look = thing("SurfaceAppearance")
			for k, v in o do
				look[k] = v
			end
			return look
		end,
		CreateDataModelContentAsync = function()
			return "ok", { static = true }
		end,
		CreateEditableMesh = function()
			return mesh()
		end,
		CreateEditableMeshAsync = function(_, from)
			return mesh(from)
		end,
		CreateMeshPartAsync = function()
			count.parts += 1
			local p = thing("MeshPart")
			local was = p.Destroy
			p.Destroy = function(self)
				count.parts -= 1
				was(self)
			end
			return p
		end,
	}
	local lighting = thing("Lighting")
	lighting.GetSunDirection = function()
		return {
			Dot = function()
				return 0
			end,
		}
	end
	local services = {
		AssetService = picture,
		Lighting = lighting,
		RunService = {
			IsStudio = function()
				return false
			end,
			BindToRenderStep = function(_, _, _, f)
				table.insert(steps, f)
			end,
		},
		ReplicatedStorage = {
			Shared = { SeaShape = "shared/SeaShape", Data = { WaveSkin = "shared/Data/WaveSkin" } },
		},
	}
	stubs.game = {
		GetService = function(_, name)
			return services[name] or {}
		end,
	}

	-- how large the packed pictures are, in numbers
	local SIDE = { look0 = 1024, look1 = 1024, look2 = 1024, lookT = 1024, look3 = 512, lookR = 512 }
	local PLANES = { lookR = 1, puff = 1 }
	local loaded: { [string]: any } = {}
	local parent: any = { Data = { WaveSkin = "shared/Data/WaveSkin" } }
	for _, name in { "Pictures", "Sheet", "Sky", "Calm", "Wave", "Wake", "Froth", "Sink" } do
		parent[name] = "client/Sea/" .. name
	end
	parent.FindFirstChild = function(_, name)
		return {
			Clone = function()
				return { copy = "client/Sea/" .. name, Destroy = nothing }
			end,
		}
	end
	-- the unpacking is Roblox's own: empty pictures of the right size
	local function read(path: string): string
		do
			local code = fs.readFile(path)
			if path:match("Pictures%.luau$") then
				local a = assert(code:find("local function raw(", 1, true))
				local b = assert(code:find("Pictures.raw = raw", 1, true))
				code = code:sub(1, a - 1) .. "local raw = RAW\n" .. code:sub(b)
			end
			return code
		end
	end
	local load
	function load(path: any, fresh: boolean?): any
		if type(path) == "table" and path.copy then
			return load(path.copy, true)
		end
		if path == parent then
			path = "client/Sea/init"
		end
		path = path:gsub("^%./", "shared/")
		if loaded[path] and not fresh then
			return loaded[path]
		end
		local code = read(`{root}/{path}.luau`)
		-- a vector of Studio's has Min, Max, Dot, Unit and Magnitude
		code = code:gsub("([%w%.]+):Min(%b())", function(a, b)
			return if a:match("^b%.") or b == "(at[c])" then `vector.min({a}, {b})` else nil
		end)
		code = code:gsub("([%w%.]+):Max(%b())", function(a, b)
			return if a:match("^b%.") or b == "(at[c])" then `vector.max({a}, {b})` else nil
		end)
		code = code:gsub("lo:Min%(at%[c%]%), hi:Max%(at%[c%]%)", "vector.min(lo, at[c]), vector.max(hi, at[c])")
		code = code:gsub("Vector3%.new%(0%.62, 0%.25, %-1%)%.Unit", "vector.normalize(vector.create(0.62, 0.25, -1))")
		code = code:gsub("([%w%.]+)%.LookVector:Dot%b()", "0")
		code = code:gsub("%(base%[first %+ ACROSS %- 1%] %- base%[first%]%)%.Magnitude", "vector.magnitude(base[first + ACROSS - 1] - base[first])")
		code = code:gsub("([%w]+)%.Magnitude", "vector.magnitude(%1)")
		code = code:gsub("%((%b())%.Magnitude", "(vector.magnitude%1")
			:gsub("(%([%w%.]+ %- [%w%.]+%))%.Magnitude", "vector.magnitude%1")
		code = code:gsub("([%w]+)%.Unit", "vector.normalize(%1)")
		code = code:gsub("task%.spawn%(sink%)", "") -- there is no map here
		local env = table.clone(stubs)
		env.script = if path == "client/Sea/init" then setmetatable({}, { __index = parent }) else { Parent = parent }
		env.require = load
		local result = luau.load(code, {
			debugName = path,
			environment = setmetatable(env, { __index = getfenv() }),
			codegenEnabled = compiled == true,
			optimizationLevel = 2,
		})()
		loaded[path] = result
		return result
	end
	stubs.RAW = function(name)
		local side, planes = SIDE[name] or 128, PLANES[name] or 2
		if name:sub(1, 3) == "sky" then
			side, planes = 384, 3
		end
		return buffer.create(side * side * planes)
	end
	return {
		load = load,
		count = count,
		frame = frame,
		look = function(x, y, z)
			frameMeta.__index.LookVector = vector.create(x, y, z)
		end,
		tick = function()
			for _, f in steps do
				f()
			end
			local now = waiting
			waiting = {}
			for _, co in now do
				spawn(co)
			end
		end,
	}
end
