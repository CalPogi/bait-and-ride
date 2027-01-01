-- Every player gets exactly one island on joining, also after leaving and coming back:
--   lune run tools/studio-tests/plots_test.luau   (from the repo)
local fs = require("@lune/fs")
local luau = require("@lune/luau")

local joined, left
local here = {}
local Players = {
	PlayerAdded = {
		Connect = function(_, fn)
			joined = fn
		end,
	},
	PlayerRemoving = {
		Connect = function(_, fn)
			left = fn
		end,
	},
	GetPlayers = function()
		return here
	end,
}
local parts = {}
for i = 1, 8 do
	parts[i] = {
		CFrame = 0,
		IsA = function()
			return true
		end,
		GetAttribute = function()
			return i
		end,
	}
end
local services = {
	Players = Players,
	CollectionService = {
		GetTagged = function()
			return parts
		end,
	},
	ReplicatedStorage = { Shared = { Config = "Config" } },
}
local function player(name)
	local p = { name = name, attributes = {}, moved = 0 }
	p.Character = {
		Parent = true,
		WaitForChild = function()
			return true
		end,
	}
	p.CharacterAdded = {
		Connect = function(_, fn)
			p.respawn = function()
				fn(p.Character)
			end
		end,
	}
	function p.Character:PivotTo()
		p.moved += 1
	end
	function p:GetAttribute(k)
		return self.attributes[k]
	end
	function p:SetAttribute(k, v)
		self.attributes[k] = v
	end
	return p
end
local Plots = luau.load(fs.readFile("game/src/server/Systems/Plots.luau"), {
	environment = {
		game = {
			GetService = function(_, n)
				return services[n]
			end,
		},
		require = function()
			return { PLOTS_PER_SERVER = 8 }
		end,
		Vector3 = {
			new = function()
				return 0
			end,
		},
		task = {
			wait = function() end,
			spawn = function(fn, ...)
				fn(...)
			end,
		},
	},
})()

local early = player("early")
here = { early }
Plots.init()
joined(early) -- told twice: still one island
assert(early:GetAttribute("Plot") == 1 and early.moved >= 1, "a player who was here before the script")
local all = { early }
for i = 2, 10 do
	all[i] = player("p" .. i)
	joined(all[i])
end
local seen = {}
for i = 1, 8 do
	local plot = all[i]:GetAttribute("Plot")
	assert(plot and not seen[plot], "one island each")
	seen[plot] = true
end
assert(not all[9]:GetAttribute("Plot"), "a ninth player waits")
left(all[3])
assert(all[9]:GetAttribute("Plot") == 3 and all[9].moved == 0, "the first who waited gets it, unmoved")
all[9].respawn()
assert(all[9].moved == 1, "after dying a player starts on their island")
all[10].respawn()
assert(all[10].moved == 0, "without an island a player stays at the hub")
left(all[10]) -- leaves while waiting
left(all[5])
local back = player("p5")
joined(back)
assert(back:GetAttribute("Plot") == 5, "back in the game, one free island")
left(back)
joined(player("x"))
print("plots: all fine")
