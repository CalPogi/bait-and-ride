-- Plays the game's real numbers for a month with made-up players, without Studio:
--   lune run tools/studio-tests/economy_sim.luau [players of each kind] [kind]   (from the repo)
-- It loads the game's own shared files, so a changed price or chance shows up here at once.
-- Read the table as "about": the players follow simple rules (see `play`), real ones decide.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local process = require("@lune/process")
local roblox = require("@lune/roblox")

local SHARED = "game/src/shared/"
local DAYS = 60

-- A stand-in for Roblox's Random, seeded so every run gives the same table.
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

-- Lets the game's files require each other by `script.Parent...`, as in Studio.
local loaded: { [string]: any } = {}
local function node(path: string): any
	return setmetatable({}, {
		__index = function(_, key)
			if key == "path" then
				return path
			elseif key == "Parent" then
				return node((path:gsub("/?[^/]+$", "")))
			end
			return node(if path == "" then key else `{path}/{key}`)
		end,
	})
end
local function load(path: string): any
	if loaded[path] == nil then
		local env = {
			script = node(path),
			require = function(n)
				return load(n.path)
			end,
			Color3 = roblox.Color3,
			NumberRange = roblox.NumberRange,
			Random = Random,
		}
		loaded[path] = luau.load(
			fs.readFile(`{SHARED}{path}.luau`),
			{ debugName = path, environment = env }
		)() or {}
	end
	return loaded[path]
end

local Config, Catch, Economy = load("Config"), load("Catch"), load("Economy")
local Fish, Gear, Tanks = load("Data/Fish"), load("Data/Gear"), load("Data/Tanks")
local Rarities, Rebirth = load("Data/Rarities"), load("Data/Rebirth")
local Weather, Daily = load("Data/Weather"), load("Data/Daily")

local baseFish = 0
for _, s in Fish.list do
	baseFish += if s.update <= Config.RELEASED_UPDATE then 1 else 0
end

-- Rides measured by fight_test.luau: chance to catch, jumps and coins, on easy, medium and hard water.
-- Seconds are a whole catch (Brain/Design/Ride and catch.md) plus the time to walk, sell and look around.
local SECONDS = { 17 + 8, 27 + 8, 38 + 8 }
local AVERAGE =
	{ catch = { 0.99, 0.91, 0.62 }, jumps = { 1.1, 2.6, 4.1 }, coins = { 6.8, 13.3, 22.1 } }
local GOOD = { catch = { 1, 0.96, 0.79 }, jumps = { 1.1, 2.0, 4.1 }, coins = { 6.6, 11.7, 21.9 } }
-- Minutes a day: the middle, top 25% and top 10% of Roblox players (Brain/Research/Playtime and pacing.md).
local KINDS = {
	{ id = "typical", minutes = 17, perfect = 0.4, skill = AVERAGE },
	{ id = "regular", minutes = 35, perfect = 0.5, skill = AVERAGE },
	{ id = "fan", minutes = 65, perfect = 0.6, skill = AVERAGE },
	{ id = "grinder", minutes = 180, perfect = 0.75, skill = GOOD },
	{
		id = "payer",
		minutes = 65,
		perfect = 0.6,
		skill = AVERAGE,
		passes = { ["2x-coins"] = true, vip = true, ["lucky-charm"] = true },
	},
}
local BAITS_IN_STOCK = 4 -- the shop shows 4 of the 9 paid baits; the dearest is rarely one of them
local STOCK = { 30, 26, 22, 18, 14, 10, 8, 6, 2 }

local function count(t: { [any]: any }): number
	local n = 0
	for _ in t do
		n += 1
	end
	return n
end

local function play(kind: any, seed: number): any
	local rng = Random.new(seed * 7919 + kind.minutes)
	local p: any = {
		coins = 0,
		rebirths = 0,
		passes = kind.passes or {},
		spiritsEquipped = {},
		index = {},
		tank = {},
		tankSlots = Tanks.sizes[1].holds,
	}
	local rod, ride, bait, baitLeft = 1, 1, Gear.baits[1], 0
	local log: any =
		{ at = {}, casts = 0, caught = {}, earned = { fish = 0, ride = 0, tank = 0, gifts = 0 } }
	local day, recent, luckLeft = 1, 0, 0
	local function mark(what: string)
		log.at[what] = log.at[what] or day
	end
	local function earn(from: string, coins: number)
		p.coins += coins
		log.earned[from] += coins
	end
	local function keep(item: any)
		local s = Fish.byId[item.speciesId]
		p.index[s.id] = true
		log.caught[s.rarity] = (log.caught[s.rarity] or 0) + 1
		mark("first " .. s.rarity)
		if count(p.index) == baseFish then
			mark("all fish")
		end
		-- the tank keeps the best earners, the rest is sold
		table.insert(p.tank, item)
		table.sort(p.tank, function(a, b)
			return Economy.tankIncome(p, a) > Economy.tankIncome(p, b)
		end)
		if #p.tank > p.tankSlots then
			earn("fish", Economy.sellValue(p, table.remove(p.tank)))
		end
	end
	local function shop()
		while true do
			local want, price = nil, math.huge
			local function offer(what: string, cost: number?)
				if cost and cost < price then
					want, price = what, cost
				end
			end
			local nextTank = Tanks.sizes[Tanks.indexFor(p.tankSlots) + 1]
			if nextTank and p.rebirths >= nextTank.rebirth then
				offer("tank", nextTank.price)
			end
			local trident = Gear.rods[rod].reachKm >= Gear.rodById[Rebirth.REQUIRED_ROD].reachKm
			local rebirth = Rebirth.cost(p.rebirths)
			local late = p.rebirths >= 5
			local nextRod, nextRide = Gear.rods[rod + 1], Gear.rides[ride + 1]
			if nextRod and (not trident or late) then
				offer("rod", nextRod.price)
			end
			if nextRide and (late or nextRide.price < rebirth * 0.15) then
				offer("ride", nextRide.price)
			end
			if trident and (not late or (not nextRod and not nextRide)) then
				offer("rebirth", rebirth)
			end
			if not want or p.coins < price then
				return
			end
			if want == "rebirth" then
				if count(p.index) < Rebirth.species(p.rebirths) then
					return
				end
				p.rebirths += 1
				p.coins = 0
				rod, ride, bait, baitLeft = 1, 1, Gear.baits[1], 0
				mark("rebirth " .. p.rebirths)
				continue
			end
			p.coins -= price
			if want == "tank" then
				p.tankSlots = nextTank.holds
				mark(nextTank.name)
			elseif want == "rod" then
				rod += 1
				mark(Gear.rods[rod].name)
			else
				ride += 1
				mark(Gear.rides[ride].name)
			end
			if rod == #Gear.rods and ride == #Gear.rides then
				mark("all gear")
			end
		end
	end
	local function buyBait()
		bait = Gear.baits[1]
		local pool = table.clone(STOCK)
		for _ = 1, BAITS_IN_STOCK do
			local total = 0
			for _, w in pool do
				total += w
			end
			local pick = rng:NextNumber() * total
			for i, w in pool do
				pick -= w
				if pick <= 0 and w > 0 then
					pool[i] = 0
					local b = Gear.baits[i + 1]
					-- worth it when it costs less than about what its luck adds to a catch
					if
						b.price < recent * b.luck * 0.6
						and b.price * 10 < p.coins * 0.5
						and b.luck > bait.luck
					then
						bait = b
					end
					break
				end
			end
		end
		if not bait.infinite then
			p.coins -= bait.price * 10
			baitLeft = 10
		end
	end
	while day <= DAYS do
		if day > 1 then
			local away = 86400 - kind.minutes * 60
			earn("tank", Economy.offlineEarnings(Economy.tankIncomeTotal(p), away))
		end
		local gift = Daily.STREAK[(day - 1) % #Daily.STREAK + 1]
		if gift.kind == "coins" then
			earn("gifts", gift.amount)
		elseif gift.kind == "fish" then
			keep({ speciesId = gift.id, sizeId = "Normal" })
		elseif gift.kind == "boost" then
			luckLeft += gift.amount * 60
		end
		local left, sky, skyLeft = kind.minutes * 60, Weather.byId.sunny, 0
		while left > 0 do
			if skyLeft <= 0 then
				local event = rng:NextNumber() < 0.1
				local pool = {}
				for _, w in Weather.list do
					if w.event == event and w ~= sky then
						table.insert(pool, w)
					end
				end
				sky = pool[rng:NextInteger(1, #pool)]
				skyLeft = sky.durationSec
			end
			if baitLeft <= 0 then
				buyBait()
			end
			baitLeft -= 1
			local reach = Gear.rods[rod].reachKm
			local perfect = rng:NextNumber() < kind.perfect
			local far = math.floor(reach * 1000 * (if perfect then 1 else rng:NextNumber(0.7, 1)))
			local luck = Gear.rods[rod].luck
				+ bait.luck
				+ (if luckLeft > 0 then 1 else 0)
				+ (if p.passes["lucky-charm"] then 0.25 else 0)
			local result = Catch.roll({
				distanceM = far,
				perfect = perfect,
				luck = luck,
				weightBonus = if bait.perk == "weight" then 0.25 else 0,
				weatherId = sky.id,
				zoneUpdate = 0,
				maxUpdate = Config.RELEASED_UPDATE,
			}, rng)
			log.casts += 1
			local order = Rarities.byId[result.rarity].order
			local level = if order <= 2 then 1 elseif order <= 4 then 2 else 3
			local before = p.coins
			local jumps = kind.skill.jumps[level]
			jumps = math.floor(jumps) + (if rng:NextNumber() < jumps % 1 then 1 else 0)
			local rideCoins = kind.skill.coins[level] * Economy.seaCoin(p, result.rarity)
			for i = 1, jumps do
				rideCoins += Economy.rampCoins(p, Gear.rides[ride].rampMult, i, result.rarity)
			end
			earn("ride", rideCoins)
			if rng:NextNumber() < kind.skill.catch[level] then
				keep(result)
			end
			recent += (p.coins - before - recent) * 0.05
			local secs = SECONDS[level]
			earn("tank", Economy.tankIncomeTotal(p) * secs)
			left -= secs
			skyLeft -= secs
			luckLeft -= secs
			shop()
			mark("catch")
		end
		if kind.minutes >= 35 then -- bounties and their chest
			for _, r in Daily.CHEST do
				if r.kind == "coins" then
					earn("gifts", r.amount)
				end
			end
		end
		if day == 7 or day == 30 then
			log["day" .. day] = {
				fish = count(p.index),
				rebirths = p.rebirths,
				caught = table.clone(log.caught),
				casts = log.casts,
				earned = table.clone(log.earned),
			}
		end
		day += 1
	end
	return log
end

local MARKS = {
	"Driftwood Rod",
	"Fiberglass Rod",
	"Carbon Rod",
	"Trident Rod",
	"Big tank",
	"first Epic",
	"first Legendary",
	"first Mythic",
	"rebirth 1",
	"rebirth 2",
	"rebirth 3",
	"rebirth 4",
	"rebirth 5",
	"rebirth 6",
	"Ocean dome",
	"Leviathan Rod",
	"all gear",
	"all fish",
}
local n = tonumber(process.args[1]) or 20

-- Does the roll give the chances the table promises, and nothing from an update that is not out?
do
	local rng = Random.new(7)
	print("One in how many bites, with no luck (rolled 200,000 times each):")
	for _, r in Rarities.list do
		if r.order > 6 + Config.RELEASED_UPDATE then
			break
		end
		local far = r.minKm * 1000 + 1
		local odds, seen, sum, text = Catch.odds(far, 0, "sunny", Config.RELEASED_UPDATE), {}, 0, ""
		for _ = 1, 200_000 do
			local got = Catch.rollRarity(far, 0, "sunny", rng, Config.RELEASED_UPDATE)
			seen[got] = (seen[got] or 0) + 1
		end
		for _, o in odds do
			sum += o.chance
			local expect = o.chance * 200_000
			assert(
				math.abs((seen[o.id] or 0) - expect) < 5 * math.sqrt(expect) + 1,
				`{r.id} water: {o.id} came {seen[o.id] or 0} times, not about {expect}`
			)
			assert(Rarities.byId[o.id].order <= 6 + Config.RELEASED_UPDATE)
			text ..= string.format("  %s %.4g", o.id, 1 / o.chance)
		end
		assert(math.abs(sum - 1) < 1e-9)
		print(`  {r.id} water:{text}`)
	end
end
for _, kind in KINDS do
	if process.args[2] and process.args[2] ~= kind.id then
		continue
	end
	local logs = {}
	for i = 1, n do
		table.insert(logs, play(kind, i))
	end
	local function middle(get: (any) -> number): (number, number)
		local all = {}
		for _, l in logs do
			table.insert(all, get(l))
		end
		table.sort(all)
		return all[math.ceil(n / 2)], all[math.ceil(n * 0.9)]
	end
	print(`\n{kind.id}: {kind.minutes} min a day. Day reached by half of them (by 9 in 10)`)
	for _, m in MARKS do
		local half, most = middle(function(l)
			return l.at[m] or 999
		end)
		local function show(d: number)
			return if d == 999 then `after {DAYS}` else tostring(d)
		end
		print(string.format("  %-16s %-9s (%s)", m, show(half), show(most)))
	end
	for _, d in { "day7", "day30" } do
		local fish = middle(function(l)
			return l[d].fish
		end)
		local rebirths = middle(function(l)
			return l[d].rebirths
		end)
		local casts = middle(function(l)
			return l[d].casts
		end)
		local sum, parts = 0, {}
		for _, from in { "fish", "ride", "tank", "gifts" } do
			local v = middle(function(l)
				return l[d].earned[from]
			end)
			sum += v
			table.insert(parts, { from, v })
		end
		local text = ""
		for _, q in parts do
			text ..= string.format(" %s %.0f%%", q[1], q[2] / sum * 100)
		end
		local by = ""
		for _, r in Rarities.list do
			local v = middle(function(l)
				return l[d].caught[r.id] or 0
			end)
			by ..= if v > 0 then ` {r.id} {v}` else ""
		end
		print(
			string.format(
				"  %s: %d casts, %d kinds, rebirth %d, %.3g coins:%s |%s",
				d,
				casts,
				fish,
				rebirths,
				sum,
				text,
				by
			)
		)
	end
end
