-- Loads the game's own files outside Studio (lune), for tests that need no engine.
-- `script.Parent.X`, `ReplicatedStorage.Shared.X` and the like find the files as in Studio.
-- offline(globals, stubs, edits): stubs replace a file by its path under game/src, such as "server/Net";
-- edits change the text of one before it is loaded.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")

-- A stand-in for Roblox's Random, seeded so every run gives the same numbers.
local Random = {}
Random.__index = Random
function Random.new(seed: number?)
	return setmetatable({ s = (seed or 1) % 2147483647 + 1 }, Random)
end
function Random:NextNumber(a: number?, b: number?): number
	self.s = self.s * 48271 % 2147483647
	local u = self.s / 2147483647
	return if a then a + ((b :: number) - a) * u else u
end
function Random:NextInteger(a: number, b: number): number
	return math.min(b, a + math.floor(self:NextNumber() * (b - a + 1)))
end

local function node(path: string): any
	return setmetatable({}, {
		__index = function(_, key)
			if key == "path" then
				return path
			elseif key == "Parent" then
				return node((path:gsub("/?[^/]+$", "")))
			elseif key == "Shared" then
				return node("shared")
			end
			return node(if path == "" then key else `{path}/{key}`)
		end,
	})
end

local function offline(globals: { [string]: any }?, stubs: { [string]: any }?, edits: { [string]: (string) -> string }?)
	local loaded: { [string]: any } = table.clone(stubs or {})
	local function load(path: string): any
		if loaded[path] == nil then
			local env: { [string]: any } = {
				script = node(path),
				require = function(n)
					if type(n) == "string" then -- "./Surf": a neighbour, or something below one
						return load((path:gsub("[^/]+$", "")) .. n:gsub("^%./", ""))
					end
					return load(n.path)
				end,
				Color3 = roblox.Color3,
				NumberRange = roblox.NumberRange,
				Random = Random,
				-- a Thursday: no weekend event is on
				workspace = { GetServerTimeNow = function() return 0 end },
			}
			for key, value in globals or {} do
				env[key] = value
			end
			local text = fs.readFile(`game/src/{path}.luau`)
			local edit = edits and edits[path]
			loaded[path] = luau.load(
				if edit then edit(text) else text,
				{ debugName = path, environment = env }
			)() or {}
		end
		return loaded[path]
	end
	return load
end

return { load = offline, Random = Random, node = node }
