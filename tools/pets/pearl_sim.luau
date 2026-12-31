-- COPY of tools/studio-tests/economy_sim.luau, extended for the pet and pearl design study (no game files changed).
--   lune run tools/pets/pearl_sim.luau [20] [kind]     the original report, unchanged
--   lune run tools/pets/pearl_sim.luau study <out.json> parts 1 to 3 (pearls, eggs, guarantee, odds)
--   lune run tools/pets/pearl_sim.luau pace <players> <out.json>   part 4 (fan pace with pet and friend luck)
-- Plays the game's real numbers for a month with made-up players, without Studio:
--   lune run tools/studio-tests/economy_sim.luau [players of each kind] [kind]   (from the repo)
-- It loads the game's own shared files, so a changed price or chance shows up here at once.
-- Read the table as "about": the players follow simple rules (see `play`), real ones decide.
local process = require("@lune/process")
local offline = require("../studio-tests/offline")

local DAYS = 60

local Random = offline.Random
local fromGame = offline.load()
local function load(path: string): any
	return fromGame(`shared/{path}`)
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
local SECONDS = { 18 + 8, 31 + 8, 44 + 8 }
local AVERAGE =
	{ catch = { 1, 0.99, 0.96 }, jumps = { 0, 1.7, 2.8 }, coins = { 4.2, 8.9, 11.5 } }
local GOOD = { catch = { 1, 1, 0.99 }, jumps = { 0, 1.6, 2.7 }, coins = { 4.6, 9.1, 10.7 } }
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

-- o (all optional): days, petSell, petTank, luck (all from day 5), friend (luck for the first half of play),
-- timeline (record what earns pearls each day; uses its own random stream, so the run itself does not change)
local function play(kind: any, seed: number, o: any?): any
	o = o or {}
	local days = o.days or DAYS
	local timeline = {}
	local prng = Random.new((seed * 2654435761 + kind.minutes * 40503) % 2147483646)
	for _ = 1, 12 do
		prng:NextNumber()
	end
	local today: any = nil
	local rowDone = {}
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
	local function petOn(): boolean
		return day >= 5
	end
	local function tankTotal(): number
		return Economy.tankIncomeTotal(p) * (1 + (if petOn() then o.petTank or 0 else 0))
	end
	local function checkRows()
		for _, r in Rarities.list do
			if not rowDone[r.id] then
				local total, got = 0, 0
				for _, f in Fish.byRarity[r.id] or {} do
					if f.update <= Config.RELEASED_UPDATE then
						total += 1
						got += if p.index[f.id] then 1 else 0
					end
				end
				if total > 0 and got == total then
					rowDone[r.id] = true
					today.rows += 1
				end
			end
		end
	end
	local function keep(item: any)
		local s = Fish.byId[item.speciesId]
		p.index[s.id] = true
		checkRows()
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
			earn("fish", Economy.sellValue(p, table.remove(p.tank)) * (1 + (if petOn() then o.petSell or 0 else 0)))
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
				today.rebirth += 1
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
	while day <= days do
		today = { rare = 0, epic = 0, legendary = 0, mythic = 0, bounty = 0, chest = 0, streak = 0, boss = 0, rows = 0, rebirth = 0, tutorial = 0 }
		timeline[day] = today
		if day == 1 then
			today.tutorial = 1
		end
		if day % 7 == 0 then
			today.streak = 1
		end
		if day > 1 then
			local away = 86400 - kind.minutes * 60
			earn("tank", Economy.offlineEarnings(tankTotal(), away))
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
				+ (if petOn() then o.luck or 0 else 0)
				+ (if o.friend and left > kind.minutes * 30 then o.friend else 0)
			local result = Catch.roll({
				distanceM = far,
				perfect = perfect,
				luck = luck,
				weightBonus = if bait.perk == "weight" then 0.25 else 0,
				weatherId = sky.id,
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
				local key = string.lower(result.rarity)
				if order >= 3 and prng:NextNumber() < 0.1 then
					today[key] += 1
				end
			end
			recent += (p.coins - before - recent) * 0.05
			local secs = SECONDS[level]
			earn("tank", tankTotal() * secs)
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
		today.bounty = if kind.id == "typical" then 1 elseif kind.id == "regular" then 2 else 3
		today.chest = if today.bounty == 3 then 1 else 0
		local bossChance = if kind.id == "typical" then 1 / 7 elseif kind.id == "regular" then 3 / 7 else 1
		today.boss = if prng:NextNumber() < bossChance then 1 else 0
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
	log.timeline = timeline
	return log
end

local serde = require("@lune/serde")
local fs = require("@lune/fs")
local Odds = load("Data/Odds")

local RARITY = { "Common", "Uncommon", "Rare", "Epic", "Legendary" }
local PETS = {}
for _, row in { { "Common", 4, 11 }, { "Uncommon", 3, 9.5 }, { "Rare", 3, 5.5 }, { "Epic", 2, 4 }, { "Legendary", 1, 3 } } do
	for _ = 1, row[2] do
		table.insert(PETS, { rarity = row[1], chance = row[3] })
	end
end
local REFUND = { Common = 5, Uncommon = 8, Rare = 12, Epic = 25, Legendary = 60 }
local DRAFT = { rare = 1, epic = 2, legendary = 5, mythic = 10, bounty = 1, chest = 3, streak = 10, boss = 5, rows = 10, rebirth = 3, streakEgg = 1, rebirthEgg = 1 }
local SOURCES = { "rare", "epic", "legendary", "mythic", "bounty", "chest", "streak", "boss", "rows", "rebirth" }

local function mixed(seed: number): any
	local r = Random.new((seed * 2654435761 + 12345) % 2147483646)
	for _ = 1, 12 do
		r:NextNumber()
	end
	return r
end

-- A player's pet shelf. epicAt / legAt: the egg that is forced (the 50th). legAt is nil in the draft.
local function shelf(rng: any, epicAt: number?, legAt: number?, refundScale: number?): any
	local c: any = { owned = {}, kinds = 0, eggs = 0, sinceEpic = 0, sinceLeg = 0, forced = 0, forcedLeg = 0, refunds = 0 }
	function c.open(): number
		c.eggs += 1
		local pet
		local forceLeg = legAt ~= nil and c.sinceLeg >= (legAt :: number) - 1
		local forceEpic = epicAt ~= nil and c.sinceEpic >= (epicAt :: number) - 1
		if forceLeg then
			pet = 13
			c.forcedLeg += 1
		elseif forceEpic then
			c.forced += 1
			pet = if rng:NextNumber() < 8 / 11 then (if rng:NextNumber() < 0.5 then 11 else 12) else 13
		else
			local roll = rng:NextNumber() * 100
			pet = 13
			for i, q in PETS do
				roll -= q.chance
				if roll < 0 then
					pet = i
					break
				end
			end
		end
		local r = PETS[pet].rarity
		c.sinceEpic = if r == "Epic" or r == "Legendary" then 0 else c.sinceEpic + 1
		c.sinceLeg = if r == "Legendary" then 0 else c.sinceLeg + 1
		if c.owned[pet] then
			local back = math.floor(REFUND[r] * (refundScale or 1))
			c.refunds += back
			return back
		end
		c.owned[pet] = true
		c.kinds += 1
		return 0
	end
	return c
end

-- Opens a month of eggs from one player's timeline. tens: saves up and buys 10 for 225.
local function month(timeline: any, amounts: any, seed: number, tens: boolean): any
	local c = shelf(mixed(seed), 50, nil, amounts.refundScale)
	local wallet, firstEpic = 0, nil
	local function open(day: number)
		wallet += c.open()
		if not firstEpic and (c.owned[11] or c.owned[12] or c.owned[13]) then
			firstEpic = day
		end
	end
	for day = 1, 30 do
		local t = timeline[day]
		for _, src in SOURCES do
			wallet += t[src] * amounts[src]
		end
		for _ = 1, t.tutorial + t.streak * amounts.streakEgg + t.rebirth * amounts.rebirthEgg do
			open(day)
		end
		if tens then
			while wallet >= 225 do
				wallet -= 225
				for _ = 1, 10 do
					open(day)
				end
			end
		else
			while wallet >= 25 do
				wallet -= 25
				open(day)
			end
		end
	end
	return { eggs = c.eggs, pets = c.kinds, epic = c.owned[11] or c.owned[12] or c.owned[13] or false, leg = c.owned[13] or false, first = firstEpic or 999, forced = c.forced, refunds = c.refunds, left = wallet }
end

local function round(x: number, d: number?): number
	local m = 10 ^ (d or 1)
	return math.round(x * m) / m
end

local function eggStats(logs: any, amounts: any, reps: number, tens: boolean): any
	local n, sum, firsts = 0, { eggs = 0, pets = 0, epic = 0, leg = 0, forced = 0, refunds = 0, left = 0, anyForced = 0 }, {}
	local eggList = {}
	for i, l in logs do
		for k = 1, reps do
			local m = month(l.timeline, amounts, i * 100003 + k * 17, tens)
			n += 1
			for _, key in { "eggs", "pets", "forced", "refunds", "left" } do
				sum[key] += m[key]
			end
			sum.epic += if m.epic then 1 else 0
			sum.leg += if m.leg then 1 else 0
			sum.anyForced += if m.forced > 0 then 1 else 0
			table.insert(firsts, m.first)
			table.insert(eggList, m.eggs)
		end
	end
	table.sort(firsts)
	table.sort(eggList)
	local med = firsts[math.ceil(n / 2)]
	return {
		eggs = round(sum.eggs / n),
		eggsP10 = eggList[math.ceil(n * 0.1)],
		eggsP90 = eggList[math.ceil(n * 0.9)],
		pets = round(sum.pets / n),
		epicShare = round(sum.epic / n, 3),
		legendaryShare = round(sum.leg / n, 3),
		medianFirstEpicDay = if med == 999 then ">30" else med,
		dupRefundPearls = round(sum.refunds / n),
		guaranteeShare = round(sum.anyForced / n, 4),
	}
end

local function pearlsBySource(logs: any, amounts: any): any
	local out, total = {}, 0
	for _, src in SOURCES do
		local v = 0
		for _, l in logs do
			for day = 1, 30 do
				v += l.timeline[day][src] * amounts[src]
			end
		end
		out[src] = round(v / #logs)
		total += v / #logs
	end
	local free, reb = 0, 0
	for _, l in logs do
		for day = 1, 30 do
			local t = l.timeline[day]
			free += t.tutorial + t.streak * amounts.streakEgg + t.rebirth * amounts.rebirthEgg
			reb += t.rebirth
		end
	end
	out.total = round(total)
	out.eggsAt25 = round(total / 25)
	out.eggsAtTenPack = round(total / 22.5)
	out.freeEggs = round(free / #logs)
	out.rebirthsBy30 = round(reb / #logs)
	return out
end

local function tuned(change: any): any
	local a = table.clone(DRAFT)
	for k, v in change do
		a[k] = v
	end
	return a
end

if process.args[1] == "study" then
	local result: any = { draft = DRAFT, part1 = {}, tuning = {}, part2 = {}, part3 = {} }
	local all = {}
	for _, kind in KINDS do
		if kind.id == "payer" then
			continue
		end
		local logs = {}
		for i = 1, 20 do
			table.insert(logs, play(kind, i, { days = 30 }))
		end
		all[kind.id] = logs
		result.part1[kind.id] = {
			pearls = pearlsBySource(logs, DRAFT),
			singles20 = eggStats(logs, DRAFT, 1, false),
			singles = eggStats(logs, DRAFT, 500, false),
			tens = eggStats(logs, DRAFT, 500, true),
		}
		print("done", kind.id)
	end
	local TUNES = {
		draft = {},
		catchHalf = { rare = 0.5, epic = 1, legendary = 2.5, mythic = 5 },
		boss2 = { boss = 2 },
		boss3 = { boss = 3 },
		boss2_row5 = { boss = 2, rows = 5 },
		boss2_chest1 = { boss = 2, chest = 1 },
		boss2_chest1_row5 = { boss = 2, chest = 1, rows = 5 },
		boss2_chest2_row5_catchHalf = { boss = 2, chest = 2, rows = 5, rare = 0.5, epic = 1, legendary = 2.5, mythic = 5 },
		boss3_chest1_catchHalf = { boss = 3, chest = 1, rare = 0.5, epic = 1, legendary = 2.5, mythic = 5 },
		boss2_chest1_catchHalf = { boss = 2, chest = 1, rare = 0.5, epic = 1, legendary = 2.5, mythic = 5 },
		boss2_chest1_catchHalf_noRebirthEgg = { boss = 2, chest = 1, rare = 0.5, epic = 1, legendary = 2.5, mythic = 5, rebirthEgg = 0 },
		A_catch5pct_boss2_chest1_noRebirthEgg = { boss = 2, chest = 1, rare = 0.5, epic = 1, legendary = 2.5, mythic = 5, rebirthEgg = 0 },
		B_A_plus_row5 = { boss = 2, chest = 1, rows = 5, rare = 0.5, epic = 1, legendary = 2.5, mythic = 5, rebirthEgg = 0 },
		C_B_plus_streak5 = { boss = 2, chest = 1, rows = 5, streak = 5, rare = 0.5, epic = 1, legendary = 2.5, mythic = 5, rebirthEgg = 0 },
		D_A_plus_halfRefund = { boss = 2, chest = 1, rare = 0.5, epic = 1, legendary = 2.5, mythic = 5, rebirthEgg = 0, refundScale = 0.5 },
		E_B_plus_halfRefund = { boss = 2, chest = 1, rows = 5, rare = 0.5, epic = 1, legendary = 2.5, mythic = 5, rebirthEgg = 0, refundScale = 0.5 },
		F_halfRefund_only = { refundScale = 0.5 },
		G_catch5pct_halfRefund_boss2_chest1 = { boss = 2, chest = 1, rare = 0.5, epic = 1, legendary = 2.5, mythic = 5, refundScale = 0.5 },
		H_noCatch_boss2_chest1_noRebirthEgg = { boss = 2, chest = 1, rare = 0, epic = 0, legendary = 0, mythic = 0, rebirthEgg = 0 },
		noCatch = { rare = 0, epic = 0, legendary = 0, mythic = 0 },
		noCatch_boss2 = { rare = 0, epic = 0, legendary = 0, mythic = 0, boss = 2 },
		noCatch_boss2_chest1 = { rare = 0, epic = 0, legendary = 0, mythic = 0, boss = 2, chest = 1 },
	}
	for name, change in TUNES do
		local row = {}
		for id, logs in all do
			local a = tuned(change)
			local e = eggStats(logs, a, 200, false)
			local by = pearlsBySource(logs, a)
			row[id] = { pearls = by.total, eggs = e.eggs, pets = e.pets, epicShare = e.epicShare, legendaryShare = e.legendaryShare, firstEpic = e.medianFirstEpicDay }
		end
		result.tuning[name] = row
	end

	-- part 2: exact trigger rates (a cycle ends at the first hit or at the N-th egg)
	local function guarantee(p: number, N: number): any
		local q = 1 - p
		local cycle = (1 - q ^ N) / p
		return {
			cycleReachesGuarantee = round(q ^ (N - 1), 5),
			meanEggsPerHit = round(cycle, 2),
			triggersPer1000Eggs = round(1000 * q ^ (N - 1) / cycle, 2),
		}
	end
	result.part2.epicPlus = { n25 = guarantee(0.11, 25), n30 = guarantee(0.11, 30), n50 = guarantee(0.11, 50) }
	result.part2.legendary = { n60 = guarantee(0.03, 60), n80 = guarantee(0.03, 80), n100 = guarantee(0.03, 100) }
	local function collect(epicAt: number?, legAt: number?, price: number): any
		local N = 100000
		local eggs, bought, refunds, forced, hit, hitLeg = {}, 0, 0, 0, 0, 0
		local total = 0
		for k = 1, N do
			local c = shelf(mixed(k * 31), epicAt, legAt)
			local wallet, injected = 0, 0
			while c.kinds < 13 do
				if wallet < price then
					injected += price - wallet
					wallet = price
				end
				wallet -= price
				wallet += c.open()
			end
			table.insert(eggs, c.eggs)
			total += c.eggs
			bought += injected
			refunds += c.refunds
			forced += c.forced
			hit += if c.forced > 0 then 1 else 0
			hitLeg += if c.forcedLeg > 0 then 1 else 0
		end
		table.sort(eggs)
		return {
			meanEggs = round(total / N),
			medianEggs = eggs[N // 2],
			p90Eggs = eggs[math.floor(N * 0.9)],
			meanPearlsFromOutside = round(bought / N, 0),
			meanPearlsGross = round(total * price / N, 0),
			meanRefunds = round(refunds / N, 0),
			shareSeeingEpicGuarantee = round(hit / N, 4),
			shareSeeingLegendaryGuarantee = round(hitLeg / N, 4),
		}
	end
	result.part2.all13 = {
		draft50 = collect(50, nil, 25),
		draft50_tenPackPrice = collect(50, nil, 22.5),
		none = collect(nil, nil, 25),
		epic25 = collect(25, nil, 25),
		epic30 = collect(30, nil, 25),
		epic30_leg60 = collect(30, 60, 25),
		epic30_leg80 = collect(30, 80, 25),
		epic30_leg100 = collect(30, 100, 25),
		epic50_leg60 = collect(50, 60, 25),
		epic50_leg80 = collect(50, 80, 25),
		epic50_leg100 = collect(50, 100, 25),
	}

	-- part 3: Mythic water, sunny; raw luck and the felt luck it becomes
	local function odds(raw: number, cap: number?): any
		local felt = Odds.felt(raw)
		local use = raw
		if cap and felt > cap then
			use = 1 + (cap - 1) * 2
		end
		local row: any = { raw = raw * 100, felt = round(Odds.felt(use) * 100, 1) }
		for _, c in Catch.odds(7501, use, "sunny", Config.RELEASED_UPDATE) do
			if c.id == "Epic" or c.id == "Legendary" or c.id == "Mythic" then
				row[c.id] = round(1 / c.chance, 1)
			end
		end
		return row
	end
	for _, raw in { 0, 0.1, 0.3, 0.5, 2.2, 3.25 } do
		table.insert(result.part3, { uncapped = odds(raw), cap160 = odds(raw, 1.6) })
	end
	fs.writeFile(process.args[2], serde.encode("json", result))
	return
end

if process.args[1] == "pace" then
	local players = tonumber(process.args[2]) or 20
	local fan = KINDS[3]
	local VARIANTS = {
		{ "base", {} },
		{ "petSell20", { petSell = 0.2 } },
		{ "petTank15", { petTank = 0.15 } },
		{ "petLuck20", { luck = 0.2 } },
		{ "friendLuck20Half", { friend = 0.2 } },
		{ "petLuck20_friend", { luck = 0.2, friend = 0.2 } },
		{ "twoPetsTankLuck_friend", { petTank = 0.15, luck = 0.2, friend = 0.2 } },
	}
	local out = {}
	for _, v in VARIANTS do
		local o = table.clone(v[2])
		o.days = 45
		local r5, gear, r5sum, gearsum = {}, {}, 0, 0
		for i = 1, players do
			local l = play(fan, i, o)
			local a, b = l.at["rebirth 5"] or 999, l.at["all gear"] or 999
			table.insert(r5, a)
			table.insert(gear, b)
			r5sum += math.min(a, 46)
			gearsum += math.min(b, 46)
		end
		table.sort(r5)
		table.sort(gear)
		local half, most = math.ceil(players / 2), math.ceil(players * 0.9)
		out[v[1]] = { rebirth5 = r5[half], rebirth5_p90 = r5[most], allGear = gear[half], allGear_p90 = gear[most], rebirth5_mean = r5sum / players, allGear_mean = gearsum / players }
		print(v[1], serde.encode("json", out[v[1]]))
	end
	fs.writeFile(process.args[3], serde.encode("json", out))
	return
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
