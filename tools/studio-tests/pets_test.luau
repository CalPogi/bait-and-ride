-- Hatching, pets and the weekend events on the game's real server code:
--   lune run tools/studio-tests/pets_test.luau   (from the repo)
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
	PolicyService = {
		GetPolicyInfoForPlayerAsync = function(_, player)
			return { ArePaidRandomItemsRestricted = player.UserId == 9 }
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
local sent = {}
local caught, fireCaught = signal()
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
		fire = function(_, name, ...)
			sent[name] = { ... }
		end,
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
		Caught = caught,
		Ramp = signal(),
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


local Pets, Events, Fish, Catch =
	load("shared/Data/Pets"), load("shared/Data/Events"), load("shared/Data/Fish"), load("shared/Catch")
local Economy, Daily = load("shared/Economy"), load("shared/Data/Daily")
local PlayerData, Draws = load("server/Systems/PlayerData"), load("server/Systems/DrawSystem")
PlayerData.init()
Draws.init()
for _, name in { "PetSystem", "Inventory", "DailySystem", "EventSystem" } do
	load("server/Systems/" .. name).init()
end

local function join(id: number)
	local seen = {}
	local player = { UserId = id, Parent = {} }
	function player:SetAttribute(k, v) seen[k] = v end
	function player:GetAttribute(k) return seen[k] end
	fireAdded(player)
	return player, PlayerData.get(player)
end
local function check(name: string, ok: any)
	print((if ok then "ok    " else "FAIL  ") .. name)
	assert(ok, name)
end
local function size(t: any): number
	local n = 0
	for _ in t do
		n += 1
	end
	return n
end

-- The eggs
for _, egg in Pets.eggs do
	local sum = 0
	for _, pet in egg.pets do
		sum += pet.percent
	end
	check(egg.name .. ": chances add up to 100", egg.soon or math.abs(sum - 100) < 1e-9)
end
local rng, got = offline.Random.new(5), {}
local reef = Pets.eggById["egg-reef"]
for _ = 1, 100_000 do
	local pet = Draws.roll(reef, false, rng)
	got[pet.id] = (got[pet.id] or 0) + 1
end
for _, pet in reef.pets do
	assert(math.abs(got[pet.id] / 1000 - pet.percent) < 0.35, `{pet.id}: {got[pet.id] / 1000}% of {pet.percent}%`)
end
check("the chances are the ones shown", true)

local me, p = join(1)
check("the first egg is free", p.freeEggs["egg-reef"] == 1 and p.pearls == 0)
handlers.Draw(me, "egg-reef", 1)
check("it hatches, and the pet comes along", size(p.pets) == 1 and #p.petsOut == 1 and p.freeEggs["egg-reef"] == nil)
handlers.Draw(me, "egg-reef", 1)
check("the second one costs pearls", size(p.pets) == 1 and #sent.DrawResult[2] == 1)
p.pearls = 224
handlers.Draw(me, "egg-reef", 10)
check("one pearl short of ten", p.pearls == 224)
p.pearls = 225
local had = size(p.pets)
handlers.Draw(me, "egg-reef", 10)
local results = sent.DrawResult[2]
local new, back = 0, 0
for _, r in results do
	if r.new then
		new += 1
	else
		back += Pets.AGAIN[Pets.byId[r.pet].rarity]
	end
end
check("ten eggs: new pets kept, the others turn into pearls", #results == 10 and size(p.pets) == had + new and p.pearls == back)
for _, bad in { 2, 0, -1, 0 / 0, "x" } do
	p.pearls = 1000
	handlers.Draw(me, "egg-reef", bad)
	assert(p.pearls == 1000, "a made-up count")
end
handlers.Draw(me, "egg-frost", 1)
handlers.Draw(me, "egg-storm", 1)
handlers.Draw(me, "egg-storm", 10)
check("no eggs that are not out or never sold", p.pearls == 1000)
local worst, since = 0, 0
for _ = 1, 20_000 do
	p.pearls = 25
	handlers.Draw(me, "egg-reef", 1)
	since += 1
	if Pets.SURE[Pets.byId[sent.DrawResult[2][1].pet].rarity] then
		worst, since = math.max(worst, since), 0
	end
end
check(`an Epic or better within 50 eggs (longest wait {worst})`, worst <= 50 and worst > 30)
p.freeEggs["egg-storm"] = 40
for _ = 1, 40 do
	handlers.Draw(me, "egg-storm", 1)
	assert(Pets.SURE[Pets.byId[sent.DrawResult[2][1].pet].rarity], "a Storm Egg holds an Epic or better")
end
check("the Storm Egg always holds an Epic or better", p.freeEggs["egg-storm"] == nil)
phase, p.pearls = "Towing", 100
handlers.Draw(me, "egg-reef", 1)
check("no hatching in the middle of a catch", p.pearls == 100)
phase = "Idle"

-- Coming along
p.petsOut = {}
handlers.EquipPet(me, "fox")
task.wait(0.02) -- the profile is sent at the end of the frame
check("one comes along, everyone sees it", p.petsOut[1] == "fox" and me:GetAttribute("Pets") == "fox")
check("its bonus counts", Pets.perk(p, "luck") == 0.2)
handlers.EquipPet(me, "gull")
check("one place: the next one swaps in", #p.petsOut == 1 and p.petsOut[1] == "gull")
p.rebirths = 3
handlers.EquipPet(me, "fox")
check("two places from Rebirth 3", #p.petsOut == 2)
handlers.EquipPet(me, "gull")
check("and home again", #p.petsOut == 1 and p.petsOut[1] == "fox")
handlers.EquipPet(me, "nothing")
p.pets.cat = nil
handlers.EquipPet(me, "cat")
check("only pets the player has", #p.petsOut == 1)

-- Where paid random items are restricted
local r, rp = join(9)
rp.pearls = 1000
handlers.Draw(r, "egg-reef", 1)
check("restricted: the free egg hatches", size(rp.pets) == 1 and rp.pearls == 1000)
handlers.Draw(r, "egg-reef", 1)
check("restricted: none for pearls", rp.pearls == 1000)

-- Old saves
disk.u_5 = { coins = 5, index = {}, bag = {}, tank = {}, tankSlots = 4, pearls = 3, rebirths = 3,
	spirits = { ["spirit-foam-puff"] = true, ["spirit-bubble-wisp"] = true }, spiritsEquipped = { "spirit-foam-puff", "gone" } }
local _, old = join(5)
check("old spirits become pets", old.pets.cat and old.pets.axolotl and size(old.pets) == 2 and #old.petsOut == 1 and old.petsOut[1] == "cat")
check("and nothing else is lost", old.coins == 5 and old.pearls == 3 and (old :: any).spirits == nil)

-- The weekend events
local WEEK, DAY = 7 * 86400, 86400
local function goTo(id: string)
	for w = 1, 4 do
		local event, start = Events.at(clock, w)
		if event.id == id then
			clock = start + 3600
			return
		end
	end
end
local function fish(kind: string, sizeId: string)
	return { uid = "1", speciesId = kind, sizeId = sizeId, weightKg = 30 }
end
goTo("coin-rush")
local cod = fish("salmon", "Normal")
local rush = Economy.sellValue(old, cod)
p.bag = {}
for i = 1, 6 do
	table.insert(p.bag, { uid = tostring(i), speciesId = "salmon", sizeId = "Normal", weightKg = 30 })
end
handlers.SellFish(me, { "1", "2", "3", "4", "5", "6" })
check("Coin Rush: selling counts", p.event.points == 6)
local coins = p.coins
handlers.ClaimEvent(me, 5)
check("only what was reached is given", p.event.claimed == 1 and p.coins == coins + 2_000_000)
handlers.ClaimEvent(me, 1)
check("and once", p.coins == coins + 2_000_000)
for _ = 1, 30 do
	p.bag = { { uid = "1", speciesId = "salmon", sizeId = "Normal", weightKg = 30 } }
	handlers.SellFish(me, { "1" })
end
local boost = p.boosts.luck or 0
coins = p.coins
clock += 2 * DAY
check("after the weekend fish sell as before", math.abs(rush / Economy.sellValue(old, cod) - 1.5) < 1e-3)
handlers.ClaimEvent(me, 1)
check("prizes reached and not taken are given", (p.boosts.luck or 0) > boost and p.bait["bait-golden-lure"] == 3 and p.event.points == 0)
handlers.SellFish(me, { "1" })
check("no points on a weekday", p.event.points == 0)
goTo("giant-tide")
fireCaught(me, fish("salmon", "Normal"))
fireCaught(me, fish("salmon", "Huge"))
check("Giant Tide: only Big and larger count", p.event.points == 1)
goTo("kraken-hunt")
for _ = 1, 90 do
	fireCaught(me, fish("salmon", "Small"))
end
handlers.ClaimEvent(me, 5)
check("Kraken Hunt: the last prize is a Storm Egg", p.event.points == 80 and p.event.claimed == 5 and p.freeEggs["egg-storm"] == 1)
goTo("pearl-dive")
p.bounties = { day = Daily.today(), list = Daily.bountiesFor(Daily.today()), chest = false }
p.bounties.list[1].progress = 1
local pearls = p.pearls
handlers.ClaimBounty(me, 1)
check("Pearl Dive: a bounty gives 2 pearls and a point", p.pearls == pearls + 2 and p.event.points == 1)

-- What bites
local function share(event: string?, water: number, up: { string }?): (number, number)
	local r2, kraken, huge, n = offline.Random.new(11), 0, 0, 120_000
	for _ = 1, n do
		local c = Catch.roll({ distanceM = water, perfect = true, luck = 1, weightBonus = 0, weatherId = "fog", up = up, event = event, maxUpdate = 0 }, r2)
		kraken += if c.speciesId == "kraken" then 1 else 0
		huge += if c.sizeId == "Huge" then 1 else 0
	end
	return kraken / n, huge / n
end
local chance = Catch.krakenChance({ distanceM = 8000, luck = 1, weatherId = "fog", up = { "kraken" }, maxUpdate = 0 })
local k0, h0 = share(nil, 8000, { "kraken" })
local k1, h1 = share("kraken-hunt", 8000, { "kraken" })
local _, h2 = share("giant-tide", 8000)
print(string.format("Kraken %.3f%% (said %.3f%%), in the hunt %.3f%%; Huge %.2f%%, at the tide %.2f%%", k0 * 100, chance * 100, k1 * 100, h0 * 100, h2 * 100))
check("Kraken Hunt: three times as often", math.abs(k0 / chance - 1) < 0.1 and math.abs(k1 / chance - 3) < 0.15)
check("Giant Tide: twice as often", math.abs(h2 - 0.12) < 0.004 and math.abs(h1 - 0.06) < 0.004)
print("all good")
