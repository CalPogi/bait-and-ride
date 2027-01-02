-- Quit tracking (server/Analytics and Systems/Analytics) on the game's real code, without Studio:
--   lune run tools/studio-tests/analytics_test.luau   (from the repo)
-- Plays made-up players through the game loop and checks every event that would go to Roblox.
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

local function same(got: any, want: any, what: string)
	if got ~= want then
		error(`{what}: got {tostring(got)}, want {tostring(want)}`, 2)
	end
end

local checks = 0
local function ok(cond: any, what: string)
	checks += 1
	if not cond then
		error(what, 2)
	end
end

local added, fireAdded = signal()
local removing, fireRemoving = signal()
local studio = false
local attributes: { [string]: any } = {}
local analyticsCalls: { { any } } = {}
local analyticsBroken = false
local guids = 0

local function record(kind: string)
	return function(_, ...)
		if analyticsBroken then
			error("analytics is down")
		end
		table.insert(analyticsCalls, { kind, ... })
	end
end

local services: { [string]: any } = {
	ReplicatedStorage = offline.node(""),
	DataStoreService = {
		GetDataStore = function()
			error("no DataStores in this test")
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
	},
	HttpService = {
		GenerateGUID = function()
			guids += 1
			return `guid-{guids}`
		end,
	},
	AnalyticsService = {
		LogOnboardingFunnelStepEvent = record("onboarding"),
		LogFunnelStepEvent = record("funnel"),
		LogCustomEvent = record("custom"),
	},
}

local Enum = {
	AnalyticsCustomFieldKeys = {
		CustomField01 = { Name = "CustomField01" },
		CustomField02 = { Name = "CustomField02" },
		CustomField03 = { Name = "CustomField03" },
	},
}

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
			return 0
		end,
		GetAttribute = function(_, name)
			return attributes[name]
		end,
	},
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
	Enum = Enum,
	warn = function() end,
	print = function() end,
}

local stubs = {
	["shared/TankCode"] = { ATTRIBUTE = "Tank", write = function() return "" end },
	["server/Net"] = { on = function() end, fire = function() end, notice = function() end },
}

-- A fresh profile exactly as the game makes one.
local PlayerData0 = offline.load(globals, stubs)("server/Systems/PlayerData")
local function newProfile(): any
	return PlayerData0.default()
end

---------------------------------------------------------------- Tracker on its own
local load = offline.load(globals, stubs)
local Tracker = load("server/Analytics/Tracker")
local Steps = load("server/Analytics/Steps")
local Tanks = load("shared/Data/Tanks")

local clock = 0
local events: { { any } } = {}
local sink = {
	onboarding = function(player, step, name)
		table.insert(events, { "onboarding", player, step, name })
	end,
	funnel = function(player, funnel, id, step, name)
		table.insert(events, { "funnel", player, funnel, id, step, name })
	end,
	custom = function(player, name, value, fields)
		table.insert(events, { "custom", player, name, value, fields })
	end,
}
local n = 0
local tracker = Tracker.new({
	sink = sink,
	clock = function()
		return clock
	end,
	guid = function()
		n += 1
		return `c{n}`
	end,
})

local function take(kind: string?): { { any } }
	local out = {}
	for _, e in events do
		if kind == nil or e[1] == kind then
			table.insert(out, e)
		end
	end
	table.clear(events)
	return out
end

local function onboardingNames(list: { { any } }): string
	local names = {}
	for _, e in list do
		if e[1] == "onboarding" then
			table.insert(names, `{e[3]} {e[4]}`)
		end
	end
	return table.concat(names, ", ")
end

-- Plays one cast that ends in a catch, moving the profile the way Fishing does.
local function catchOne(player: any, profile: any)
	local saved: number? = nil
	local function keep(v: number?)
		if v ~= nil then
			profile.onboarding = v
			saved = v
		end
	end
	keep(tracker.phase(player, "Charging", {}))
	profile.bestCastM = math.max(profile.bestCastM, 400)
	keep(tracker.phase(player, "Waiting", { distanceM = 400 }))
	keep(tracker.phase(player, "Bite", { window = 1 }))
	keep(tracker.phase(player, "Towing", {}))
	profile.index["fish-sardine"] = { count = 1, bestKg = 1 }
	table.insert(profile.bag, { uid = "1", speciesId = "fish-sardine", sizeId = "Normal", weightKg = 1 })
	keep(tracker.phase(player, "Idle", {}))
	return saved
end

-- 1. A new player goes through the whole loop in one session.
do
	local me = { Name = "New1" }
	local p = newProfile()
	same(p.onboarding, nil, "a new save has no onboarding value yet")
	p.onboarding = tracker.joined(me, p)
	same(p.onboarding, 1, "a new player is tracked from Joined")
	catchOne(me, p)
	local list = take()
	same(onboardingNames(list), "1 Joined, 2 First cast, 3 First bite, 4 First ride, 5 First catch", "first catch steps")
	local funnel = {}
	for _, e in list do
		if e[1] == "funnel" then
			same(e[3], "Catch", "funnel name")
			same(e[4], "c1", "one id for the whole cast")
			table.insert(funnel, `{e[5]} {e[6]}`)
		end
	end
	same(table.concat(funnel, ", "), "1 Cast, 2 Landed, 3 Bite, 4 Ride, 5 Caught", "catch funnel")
	p.onboarding = tracker.sold(me) or p.onboarding
	same(p.onboarding, 6, "first sale")
	table.insert(p.tank, { uid = "2", speciesId = "fish-sardine", sizeId = "Normal", weightKg = 1 })
	p.onboarding = tracker.changed(me, p) or p.onboarding
	same(p.onboarding, 7, "first fish in the tank")
	p.ownedRods["rod-second"] = true
	p.onboarding = tracker.changed(me, p) or p.onboarding
	same(p.onboarding, 8, "first upgrade")
	p.pets["pet-any"] = true
	p.onboarding = tracker.changed(me, p) or p.onboarding
	same(p.onboarding, 9, "first pet")
	p.rebirths = 1
	p.onboarding = tracker.changed(me, p) or p.onboarding
	same(p.onboarding, 10, "first rebirth")
	same(p.onboarding, #Steps, "all steps")
	ok(tracker.changed(me, p) == nil, "nothing more once every step is done")
	same(onboardingNames(take()), "6 First sale, 7 First fish in tank, 8 First upgrade, 9 First pet, 10 First rebirth", "later steps")
	same(tracker.doing(me), "Just rebirthed", "doing right after a rebirth")
	clock += 31
	same(tracker.doing(me), "Idle", "doing once the rebirth is over 30 s ago")
	tracker.left(me)
	local e = take("custom")[1]
	same(e[3], "SessionEnd", "event on leaving")
	same(e[5][3], "New: done", "progress of a player who did every step")
end

-- 2. Steps done out of order are logged in order, and only once the steps before them are done.
do
	local me = { Name = "New2" }
	local p = newProfile()
	p.onboarding = tracker.joined(me, p)
	catchOne(me, p)
	take()
	p.pets["pet-any"] = true -- the free egg, hatched before selling anything
	table.insert(p.tank, { uid = "2", speciesId = "fish-sardine", sizeId = "Normal", weightKg = 1 })
	ok(tracker.changed(me, p) == nil, "pet and tank wait for the first sale")
	same(#take("onboarding"), 0, "no step jumped ahead")
	p.onboarding = tracker.sold(me) or p.onboarding
	same(onboardingNames(take()), "6 First sale, 7 First fish in tank", "sale lets the tank step through")
	p.ownedRides["ride-second"] = true
	p.onboarding = tracker.changed(me, p) or p.onboarding
	same(onboardingNames(take()), "8 First upgrade, 9 First pet", "a board counts as an upgrade; the pet follows")
	tracker.left(me)
	take()
end

-- 3. A player who played before tracking never enters the onboarding funnel.
do
	local me = { Name = "Old" }
	local p = newProfile()
	p.index["fish-sardine"] = { count = 4, bestKg = 2 }
	p.bestCastM, p.rebirths = 900, 4
	p.onboarding = tracker.joined(me, p)
	same(p.onboarding, Tracker.NOT_TRACKED, "old save is marked")
	catchOne(me, p)
	p.onboarding = tracker.sold(me) or p.onboarding
	same(#take("onboarding"), 0, "no onboarding events for an old save")
	same(p.onboarding, Tracker.NOT_TRACKED, "stays marked")
	ok(tracker.joined(me, p) == nil, "joining again changes nothing")
	same(Tracker.progress(p), "Returning: Rebirth 3-5", "progress of a returning player")
	tracker.left(me)
	take()
end

-- 4. A new player who left after the first cast goes on from there in the next session.
do
	local me = { Name = "Back" }
	local p = newProfile()
	p.onboarding, p.bestCastM = 2, 300
	ok(tracker.joined(me, p) == nil, "nothing new on joining")
	same(#take("onboarding"), 0, "Joined and First cast are not sent again")
	tracker.phase(me, "Charging", {})
	tracker.phase(me, "Waiting", {})
	p.onboarding = tracker.phase(me, "Bite", {}) or p.onboarding
	same(onboardingNames(take()), "3 First bite", "picks up at the next step")
	same(Tracker.progress(p), "New: First bite", "progress of a player part way")
	tracker.left(me)
	take()
end

-- 5. Lost catches, cancelled casts and the cap on the Catch funnel.
do
	local me = { Name = "Fisher" }
	local p = newProfile()
	p.index["fish-sardine"] = { count = 1, bestKg = 1 }
	p.onboarding = tracker.joined(me, p)
	take()
	tracker.phase(me, "Charging", {})
	tracker.phase(me, "Waiting", {})
	tracker.phase(me, "Bite", {})
	tracker.phase(me, "Idle", { escaped = true })
	local lost = take("custom")[1]
	same(lost[3], "CatchLost", "escaped fish")
	same(lost[5][1], "escaped", "reason")
	same(lost[5][2], "Bite", "stage")
	same(tracker.doing(me), "Just lost a fish", "doing after an escape")

	tracker.phase(me, "Charging", {})
	tracker.phase(me, "Waiting", {})
	tracker.phase(me, "Idle", {})
	lost = take("custom")[1]
	same(lost[5][1], "reeled", "reeled in while waiting")
	same(lost[5][2], "Landed", "stage when reeled in")
	same(tracker.doing(me), "Just reeled in", "doing after reeling in")

	tracker.phase(me, "Charging", {})
	tracker.phase(me, "Waiting", {})
	tracker.phase(me, "Bite", {})
	tracker.phase(me, "Towing", {})
	tracker.phase(me, "Idle", { lost = "snap" })
	lost = take("custom")[1]
	same(lost[5][1], "snap", "line snapped")
	same(lost[5][2], "Ride", "stage when the line snapped")

	tracker.phase(me, "Charging", {})
	tracker.phase(me, "Idle", { lost = "made-up" })
	same(take("custom")[1][5][1], "other", "an unknown reason is grouped")

	for _ = 1, 20 do
		tracker.phase(me, "Charging", {})
		tracker.phase(me, "Waiting", {})
		tracker.phase(me, "Idle", {})
	end
	local ids = {}
	for _, e in take("funnel") do
		ids[e[4]] = true
	end
	local count = 0
	for _ in ids do
		count += 1
	end
	same(count + 4, Tracker.CATCH_CAP, "casts in the Catch funnel are capped per session")
	same(#take("custom"), 0, "casts past the cap send no CatchLost either")
	tracker.left(me)
	take()
end

-- 6. Where players leave.
do
	local me = { Name = "Quitter" }
	local p = newProfile()
	p.onboarding = tracker.joined(me, p)
	take()
	clock += 20
	same(tracker.doing(me), "Never cast", "a player who never cast")
	clock += 4 * 60
	for _, phase in { "Charging", "Waiting", "Bite", "Towing" } do
		if phase == "Waiting" then
			p.bestCastM = 250
		end
		p.onboarding = tracker.phase(me, phase, {}) or p.onboarding
	end
	same(tracker.doing(me), "Riding", "in the ride")
	tracker.left(me)
	local e = take("custom")[1]
	same(e[3], "SessionEnd", "event")
	same(e[4], 4.3, "minutes, to a tenth")
	same(e[5][1], "Riding", "doing")
	same(e[5][2], "3-5", "minutes bucket")
	same(e[5][3], "New: First ride", "progress")
	tracker.left(me)
	same(#take(), 0, "leaving twice sends one event")
	same(Tracker.minutesBucket(0.5), "0-1", "bucket")
	same(Tracker.minutesBucket(19.9), "10-20", "bucket")
	same(Tracker.minutesBucket(200), "40+", "bucket")
end

-- 7. How many different values the custom fields can take (Roblox groups past 8,000 as "Other").
do
	local progress = 2 + (#Steps - 1) + 5 -- Unknown, New: done, New: <step>, Returning: <5 buckets>
	local doing, minutes, reasons, stages = 11, 7, 6, 5
	local combos = doing * minutes * progress + reasons * stages * progress
	ok(combos < 8000, `custom field combinations {combos} stay under 8,000`)
	print(`Custom field combinations at most: {combos}`)
end
print(`Tracker: new, out-of-order, old, returning, lost and quitting players. OK ({checks} extra checks)`)

---------------------------------------------------------------- Systems/Analytics connected to the game
local function wired(inStudio: boolean)
	studio = inStudio
	table.clear(analyticsCalls)
	local loadedS, fireLoaded = signal()
	local changedS, fireChanged = signal()
	local phaseS, firePhase = signal()
	local soldS, fireSold = signal()
	local profiles = {}
	local updates = 0
	local l = offline.load(globals, {
		["server/Systems/PlayerData"] = {
			loaded = loadedS,
			changed = changedS,
			get = function(player)
				return profiles[player]
			end,
			update = function(player, fn)
				updates += 1
				fn(profiles[player])
				return true
			end,
		},
		["server/Systems/Fishing"] = { PhaseChanged = phaseS },
		["server/Systems/Inventory"] = { Sold = soldS },
	})
	local Analytics = l("server/Systems/Analytics")
	Analytics.init()
	local me = { Name = "Wired" }
	profiles[me] = newProfile()
	fireLoaded(me, profiles[me])
	same(profiles[me].onboarding, 1, "onboarding kept in the save")
	firePhase(me, "Charging", {})
	profiles[me].bestCastM = 100
	firePhase(me, "Waiting", {})
	fireChanged(me)
	fireSold(me)
	analyticsBroken = true
	firePhase(me, "Bite", {}) -- must not throw
	analyticsBroken = false
	fireRemoving(me)
	return analyticsCalls, profiles[me], updates
end

local calls, p, updates = wired(true) -- in Studio
same(#calls, 0, "nothing is sent from Studio")
same(p.onboarding, 3, "Studio still keeps the step")
ok(updates >= 2, "steps saved through PlayerData.update")

calls, p = wired(false) -- a live server
local kinds = {}
for _, c in calls do
	kinds[c[1]] = (kinds[c[1]] or 0) + 1
end
same(kinds.onboarding, 2, "live: Joined and First cast sent (First bite failed on purpose)")
same(kinds.funnel, 2, "live: Cast and Landed sent")
same(kinds.custom, 1, "live: SessionEnd sent")
local last = calls[#calls]
same(last[3], "SessionEnd", "event name")
ok(last[5].CustomField01 and last[5].CustomField02 and last[5].CustomField03, "custom fields use Roblox's keys")
same(calls[1][3], 1, "step number")
same(calls[1][4], "Joined", "step name")
print("Systems/Analytics: sends only from live servers, keeps steps in the save, survives analytics errors. OK")
