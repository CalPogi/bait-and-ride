-- Purchases, saving and the other things a cheater would try, on the game's real server code:
--   lune run tools/studio-tests/purchase_test.luau   (from the repo)
local realTask = require("@lune/task")
local offline = require("./offline")
local task = setmetatable({
	wait = function(s)
		return realTask.wait((s or 0) / 100) -- the long waits between tries, a hundred times faster
	end,
}, { __index = realTask })

local function signal()
	local list = {}
	local s = {}
	function s:Connect(fn)
		table.insert(list, fn)
	end
	return s, function(...)
		for _, fn in list do
			realTask.spawn(fn, ...)
		end
	end
end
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

local clock = 1_000_000
local disk: { [string]: any } = {}
local broken, before, after = false, 0, 0 -- a store that fails, or is slow (seconds, real)
local store = {}
function store:UpdateAsync(key, fn)
	local slow, land = before, after
	if slow > 0 then
		realTask.wait(slow)
	end
	if broken then
		error("store is down")
	end
	local new = fn(copy(disk[key]))
	new = copy(new) -- Roblox takes the value when the function returns
	if land > 0 then
		realTask.wait(land)
	end
	if new ~= nil then
		disk[key] = new
	end
	return copy(new)
end

local added, fireAdded = signal()
local removing, fireRemoving = signal()
local promptDone, firePrompt = signal()
local here: { [number]: any } = {}
local owned, asked = {}, 0
local Market: any = {
	PromptGamePassPurchaseFinished = promptDone,
	UserOwnsGamePassAsync = function(_, _, id)
		asked += 1
		return owned[id] == true
	end,
}
local studio = false
local services: { [string]: any } = {
	ReplicatedStorage = offline.node(""),
	MarketplaceService = Market,
	DataStoreService = {
		GetDataStore = function()
			return store
		end,
	},
	RunService = {
		IsStudio = function()
			return studio
		end,
	},
	Players = {
		PlayerAdded = added,
		PlayerRemoving = removing,
		GetPlayers = function()
			return {}
		end,
		GetPlayerByUserId = function(_, id)
			return here[id]
		end,
	},
}
local handlers, sent = {}, nil
local phase = "Idle"
local globals = {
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
		GetAttribute = function() end,
	},
	task = task,
	warn = function() end,
	Enum = { ProductPurchaseDecision = { NotProcessedYet = "later", PurchaseGranted = "granted" } },
	Instance = {
		new = function()
			local s, fire = signal()
			return { Event = s, Fire = function(_, ...) fire(...) end }
		end,
	},
}
local load = offline.load(globals, {
	["shared/Remotes"] = setmetatable({}, { __index = function(_, k) return k end }),
	["shared/TankCode"] = { ATTRIBUTE = "Tank", write = function() return "" end },
	["server/Net"] = {
		on = function(name, fn) handlers[name] = fn end,
		fire = function(_, name, p)
			if name == "Profile" then
				sent = p
			end
		end,
		notice = function() end,
	},
	["server/RateLimit"] = { allow = function() return true end },
	["server/Gubernaut"] = { purchase = function() end }, -- the admin panel; tested in its own repository
	["server/Systems/Fishing"] = { phase = function() return phase end },
	["shared/Data/Store"] = (function()
		local pass = { id = "vip", kind = "pass", name = "VIP", robux = 499, robloxId = 11 }
		local product = {
			id = "pearls", kind = "product", name = "Pearls", robux = 80, robloxId = 22,
			grants = { { kind = "pearls", amount = 110 } },
		}
		-- The real Starter Pack and the real rules, with an id so that it can be bought.
		local real = offline.load({})("shared/Data/Store")
		local pack = copy(real.byId["starter-pack"])
		pack.robloxId = 33
		return {
			blocked = real.blocked,
			items = { pass, product, pack },
			byId = { vip = pass, pearls = product, ["starter-pack"] = pack },
			byRobloxId = { [11] = pass, [22] = product, [33] = pack },
		}
	end)(),
})
local PlayerData = load("server/Systems/PlayerData")
load("server/Systems/StoreSystem").init()
load("server/Systems/PetSystem").init()
PlayerData.init()

local function join(id)
	local player: any = { UserId = id, Name = "p" .. id, Parent = true, SetAttribute = function() end, GetAttribute = function() end }
	here[id] = player
	fireAdded(player)
	return player
end
local function leave(player)
	player.Parent = nil
	here[player.UserId] = nil
	fireRemoving(player)
end
local function buy(id, purchase)
	local got = {}
	realTask.spawn(function()
		got.answer = Market.ProcessReceipt({ PlayerId = id, ProductId = 22, PurchaseId = purchase, CurrencySpent = 80 })
	end)
	return got
end
local function settle(s)
	realTask.wait(s or 0.05)
end
local function check(name, ok)
	print((if ok then "ok    " else "FAIL  ") .. name)
	assert(ok, name)
end

-- One receipt sent again and again
local a = join(1)
settle()
check("first receipt is granted", (function() local r = buy(1, "A") settle() return r.answer == "granted" end)())
check("the same receipt again pays nothing", (function()
	local r = buy(1, "A")
	settle()
	return r.answer == "granted" and PlayerData.get(a).pearls == 110 and PlayerData.get(a).robuxSpent == 80
end)())
buy(1, "B") buy(1, "B")
settle()
check("twice at once pays once", PlayerData.get(a).pearls == 220)
check("it is on disk before Roblox hears granted", disk.u_1.pearls == 220 and #disk.u_1.receipts == 2)
check("receipts are not sent to the client", sent.pearls == 220 and #sent.receipts == 0)
leave(a) settle()
a = join(1) settle()
buy(1, "A") settle()
check("nor after joining again", PlayerData.get(a).pearls == 220)

-- The save fails
broken = true
local r = buy(1, "C")
settle(0.2)
check("not granted while the save fails", r.answer == nil)
broken = false
settle(0.6)
check("granted once the save works", r.answer == "granted" and disk.u_1.pearls == 330)
broken = true
r = buy(1, "D")
settle()
leave(a)
settle(1)
check("left before it was saved: Roblox is told later", r.answer == "later" and disk.u_1.pearls == 330)
broken = false
disk.u_1.lock = nil -- the failed last save kept it; it runs out by itself
a = join(1) settle()
r = buy(1, "D") settle()
check("and it is granted on the next join, once", r.answer == "granted" and PlayerData.get(a).pearls == 440)

-- The receipt comes before the save has loaded
before = 0.1
local b = join(2)
r = buy(2, "E")
check("waits for the save to load", r.answer == nil)
settle(0.4)
check("then grants", r.answer == "granted" and PlayerData.get(b).pearls == 110)
before = 0

-- Leaving and joining again during a slow last save
PlayerData.update(b, function(p) p.coins = 777 end)
after = 0.1
leave(b)
b = join(2)
settle(0.4)
check("joining again waits for the last save", PlayerData.get(b).coins == 777)
after = 0

-- An autosave that was waiting when the player left must not lock or overwrite the save
before = 0.1
realTask.spawn(PlayerData.saveNow, b)
before = 0
leave(b)
settle(0.3)
check("a late save does not take the lock back", disk.u_2.lock == nil)

-- A change made while a save is waiting is saved whole
before = 0.05
realTask.spawn(PlayerData.saveNow, a)
PlayerData.update(a, function(p)
	p.coins += 1000
	table.insert(p.receipts, "X")
end)
before = 0
settle(0.2)
check("coins and lists are saved from the same moment", disk.u_1.coins == 1000 and table.find(disk.u_1.receipts, "X") ~= nil)

-- Another server owns the save
disk.u_3 = { lock = { jobId = "other", time = os.time() } }
local c = join(3)
settle(0.6)
check("throwaway profile: no purchase is taken", (function() local x = buy(3, "F") settle() return x.answer == "later" and PlayerData.get(c).pearls == 0 end)())

-- Faked passes
firePrompt(a, 11, true) settle()
check("a faked pass purchase gives nothing", PlayerData.get(a).passes.vip == nil and asked > 0)
local spent = PlayerData.get(a).robuxSpent
firePrompt(a, 22, true) settle()
check("nor does a product id", PlayerData.get(a).robuxSpent == spent)
owned[11] = true
firePrompt(a, 11, true) firePrompt(a, 11, true) settle()
firePrompt(a, 11, true) settle()
check("a real pass counts once", PlayerData.get(a).passes.vip and PlayerData.get(a).robuxSpent == spent + 499)

-- Packs
local prompts = 0
Market.PromptProductPurchase = function() prompts += 1 end
local d = join(4)
settle()
handlers.BuyStore(d, "starter-pack")
check("a new player can buy the Starter Pack", prompts == 1)
Market.ProcessReceipt({ PlayerId = 4, ProductId = 33, PurchaseId = "S", CurrencySpent = 99 })
local dp = PlayerData.get(d)
check("it hands out everything inside", dp.coins == 25_000_000 and dp.bait["bait-spinner"] == 10
	and dp.ownedRides["ride-clownfish-board"] and dp.styles["rodskin-clownfish"])
check("the rod skin is worn at once", dp.wears.rod == "rodskin-clownfish")
local Gear = load("shared/Data/Gear")
check("a style board pays like the best other board", Gear.rampMult("ride-clownfish-board", {
	["ride-clownfish-board"] = true, ["ride-surfboard"] = true }) == 1.5 and Gear.rampMult("ride-bodyboard", { ["ride-surfboard"] = true }) == 1)
handlers.BuyStore(d, "starter-pack")
check("only once", prompts == 1)
local e = join(5)
settle()
PlayerData.update(e, function(p) p.rebirths = 1 end)
handlers.BuyStore(e, "starter-pack")
check("not after a rebirth", prompts == 1)

-- Pets
PlayerData.update(a, function(p) p.pets.cat = true end)
phase = "Towing"
handlers.EquipPet(a, "cat")
check("no pet swap in the middle of a catch", #PlayerData.get(a).petsOut == 0)
phase = "Idle"
handlers.EquipPet(a, "cat")
check("a pet can come along between catches", #PlayerData.get(a).petsOut == 1)
print("all good")
