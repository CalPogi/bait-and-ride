-- Rebirths a made-up player ten times on the game's real server code, saves, leaves and joins again:
--   lune run tools/studio-tests/rebirth_test.luau   (from the repo)
-- Also checks that luck from every source together keeps rare fish rare.
local task = require("@lune/task")
local offline = require("./offline")

local function signal()
	local list = {}
	local s = {}
	function s:Connect(fn)
		table.insert(list, fn)
	end
	return s, function(...)
		for _, fn in list do
			fn(...)
		end
	end
end

local added, fireAdded = signal()
local removing, fireRemoving = signal()
local clock = 1_000_000 -- server time, moved by hand
local disk: { [string]: any } = {}
local function copy(v: any): any
	if type(v) ~= "table" then
		return v
	end
	local out = {}
	for k, x in v do
		out[k] = copy(x)
	end
	return out
end
local store = {}
function store:UpdateAsync(key, fn)
	local new = fn(copy(disk[key]))
	if new ~= nil then
		disk[key] = copy(new)
	end
	return copy(new)
end

local services: { [string]: any } = {
	ReplicatedStorage = offline.node(""),
	DataStoreService = {
		GetDataStore = function()
			return store
		end,
	},
	RunService = {
		IsStudio = function()
			return false
		end,
	},
	Players = {
		PlayerAdded = added,
		PlayerRemoving = removing,
		GetPlayers = function()
			return {}
		end,
	},
}
local handlers, notices = {}, {}
local events = setmetatable({}, {
	__index = function(_, k)
		return k
	end,
})
local phase = "Idle"
local load = offline.load({
	game = {
		JobId = "test",
		GetService = function(_, name)
			return services[name]
		end,
		BindToClose = function() end,
	},
	workspace = {
		GetServerTimeNow = function()
			return clock
		end,
		GetAttribute = function()
			return nil
		end,
	},
	task = task,
	Instance = {
		new = function()
			local s, fire = signal()
			return {
				Event = s,
				Fire = function(_, ...)
					fire(...)
				end,
			}
		end,
	},
}, {
	["shared/Remotes"] = events,
	["shared/TankCode"] = {
		ATTRIBUTE = "Tank",
		write = function()
			return ""
		end,
	},
	["server/Net"] = {
		on = function(name, fn)
			handlers[name] = fn
		end,
		fire = function() end,
		notice = function(_, text)
			table.insert(notices, text)
		end,
	},
	["server/RateLimit"] = {
		allow = function()
			return true
		end,
	},
	["server/Systems/Fishing"] = {
		phase = function()
			return phase
		end,
	},
	["server/Systems/BaitStock"] = {
		remaining = function()
			return 99
		end,
		take = function() end,
	},
})

local Rebirth, Gear, Fish =
	load("shared/Data/Rebirth"), load("shared/Data/Gear"), load("shared/Data/Fish")
local Economy, Tanks, Catch =
	load("shared/Economy"), load("shared/Data/Tanks"), load("shared/Catch")
local PlayerData, Inventory = load("server/Systems/PlayerData"), load("server/Systems/Inventory")
PlayerData.init()
Inventory.init()

local me = { UserId = 1, Parent = {}, SetAttribute = function() end }
local function join()
	fireAdded(me)
	return PlayerData.get(me)
end
local function same(a: any, b: any, what: string)
	assert(a == b, `{what}: got {a}, wanted {b}`)
end
local function size(t: any): number
	local n = 0
	for _ in t do
		n += 1
	end
	return n
end
local rebirth = function()
	handlers.Rebirth(me)
end

local p = join()
p.passes["2x-coins"] = true
p.pearls = 7
p.spirits["spirit-bubble-wisp"] = true
p.spiritsEquipped = { "spirit-bubble-wisp" }
p.ownedRods["rod-galaxy"] = true -- limited, from Draws
p.tank = { { uid = "t1", speciesId = "kraken", sizeId = "Normal", weightKg = 20000 } }

for n = 1, 10 do
	local cost, species = Rebirth.cost(n - 1), Rebirth.species(n - 1)
	same(p.rebirths, n - 1, "rebirths before")
	assert(n == 1 or cost > Rebirth.cost(n - 2), "each rebirth costs more")

	-- each requirement alone holds it back, and so does being mid-cast
	p.coins, p.index = cost, {}
	for i = 1, species do
		p.index[Fish.list[i].id] = { count = 1, bestKg = 10 }
	end
	rebirth()
	same(p.rebirths, n - 1, "no Trident Rod")
	handlers.Buy(me, "rod", "rod-trident")
	assert(p.ownedRods["rod-trident"], "bought the Trident Rod")
	p.coins = cost - 1
	rebirth()
	same(p.rebirths, n - 1, "one coin short")
	p.coins = cost
	local first = Fish.list[1].id
	p.index[first] = nil
	rebirth()
	same(p.rebirths, n - 1, "one species short")
	p.index[first] = { count = 1, bestKg = 10 }
	phase = "Towing"
	rebirth()
	same(p.rebirths, n - 1, "mid-ride")
	phase = "Idle"

	p.bait["bait-jig"], p.baitId = 10, "bait-jig"
	p.ownedRides["ride-surfboard"], p.rideId = true, "ride-surfboard"
	p.rodId = if n % 2 == 0 then "rod-galaxy" else "rod-trident"
	p.bag = { { uid = "b1", speciesId = "cod", sizeId = "Normal", weightKg = 30 } }
	p.tankBank = 5e9
	clock += 3600
	local slots, before = p.tankSlots, Economy.tankIncomeTotal(p) / Rebirth.coinMult(n - 1)
	rebirth()

	same(p.rebirths, n, "rebirths")
	same(p.coins, 0, "coins")
	handlers.CollectTank(me)
	same(p.coins, 0, "coins left waiting in the tank")
	same(size(p.ownedRods), 2, "rods: the starter and the limited one")
	same(p.rodId, if n % 2 == 0 then "rod-galaxy" else Gear.STARTER_ROD, "rod in hand")
	same(size(p.ownedRides), 1, "rides")
	same(p.rideId, Gear.STARTER_RIDE, "ride")
	same(size(p.bait) + #p.bag, 0, "bait and bag")
	same(p.baitId, Gear.STARTER_BAIT, "bait in use")
	same(#p.tank, 1, "tank fish")
	same(p.tankSlots, slots, "tank size")
	same(size(p.index), species, "index")
	same(p.pearls, 7 + n * Rebirth.PEARLS_PER_REBIRTH, "pearls")
	assert(p.passes["2x-coins"] and p.spirits["spirit-bubble-wisp"], "passes and spirits")
	local after = Economy.tankIncomeTotal(p) / Rebirth.coinMult(n)
	assert(
		math.abs(after - before) < 1e-6 * before,
		"income grows by the rebirth bonus and nothing else"
	)

	rebirth() -- a second tap does nothing
	same(p.rebirths, n, "double tap")

	-- the tanks open at their rebirth, not before
	for _ = 1, #Tanks.sizes do
		p.coins = 1e15
		handlers.UpgradeTank(me)
	end
	local most = 0
	for _, t in Tanks.sizes do
		most = if t.rebirth <= n then t.holds else most
	end
	same(p.tankSlots, most, "biggest tank open")
	p.coins = 0

	-- leave and come back
	fireRemoving(me)
	assert(PlayerData.get(me) == nil)
	p = join()
	same(p.rebirths, n, "rebirths after joining again")
	same(p.pearls, 7 + n * Rebirth.PEARLS_PER_REBIRTH, "pearls after joining again")
	same(p.tankSlots, most, "tank after joining again")
	assert(p.ownedRods["rod-galaxy"] and not p.ownedRods["rod-trident"], "rods after joining again")
end
print("Rebirth: 10 in a row, each refused when anything is missing, each saved. OK")

-- Luck: the best of everything at once, in the farthest water.
local bait, rod = 0, 0
for _, b in Gear.baits do
	bait = math.max(bait, b.luck)
end
for _, list in { Gear.rods, Gear.limitedRods } do
	for _, r in list do
		rod = math.max(rod, r.luck)
	end
end
local function show(what: string, luck: number, sky: string?): { [string]: number }
	local text, by = "", {}
	for _, o in Catch.odds(8000, luck, sky, 0) do
		by[o.id] = o.chance
		if o.id ~= "Common" and o.id ~= "Uncommon" then
			text ..= string.format("  %s 1 in %.0f", o.id, 1 / o.chance)
		end
	end
	print(string.format("%-42s +%3.0f%%%s", what, luck * 100, text))
	return by
end
print("\nLuck in Mythic water:")
local none = show("none", 0)
show("Leviathan Rod", 0.25)
show("best rod and bait", rod + bait)
show("and Bubble Wisp, Lucky Charm", rod + bait + 0.05 + 0.25)
local all = show("and the 2x Luck boost", rod + bait + 0.05 + 0.25 + 1)
show("the same under a Blood Moon", rod + bait + 0.05 + 0.25 + 1, "blood-moon")
assert(all.Mythic < 0.005 and all.Legendary < 0.05, "luck makes rare fish common")
assert(all.Mythic / none.Mythic < 2.6, "luck is worth too much")
