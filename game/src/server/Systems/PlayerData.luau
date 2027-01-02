--!strict
-- Loads, saves and replicates player profiles.
-- * UpdateAsync with retry/backoff and a session lock, so two servers never both own a profile.
-- * Autosave, save on leave, save everything on shutdown.
-- * If DataStores are unavailable (Studio without API access) the profile is kept in memory
--   only and is never saved, so a test session can't overwrite real data.
-- Other systems change data only through PlayerData.update(), which replicates the change.

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Types = require(ReplicatedStorage.Shared.Types)
local Config = require(ReplicatedStorage.Shared.Config)
local Gear = require(ReplicatedStorage.Shared.Data.Gear)
local Fish = require(ReplicatedStorage.Shared.Data.Fish)
local Sizes = require(ReplicatedStorage.Shared.Data.Sizes)
local Pets = require(ReplicatedStorage.Shared.Data.Pets)
local Tanks = require(ReplicatedStorage.Shared.Data.Tanks)
local Economy = require(ReplicatedStorage.Shared.Economy)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local TankCode = require(ReplicatedStorage.Shared.TankCode)
local Net = require(script.Parent.Parent.Net)

type Profile = Types.PlayerProfile

local STORE_NAME = "PlayerData_v1"
-- A lock older than this is treated as abandoned (the server crashed). Autosave renews it every minute of
-- play, and a save by a server that lost its lock is refused, so this can be short.
local LOCK_EXPIRY = 5 * 60
local LOAD_ATTEMPTS = 5

local store: DataStore? = nil
-- Playtests in Studio with the workspace attribute "TestSave" play as a new player and save nothing, so
-- nobody's real save is touched.
if not (RunService:IsStudio() and workspace:GetAttribute("TestSave")) then
	local ok, result = pcall(function()
		return DataStoreService:GetDataStore(STORE_NAME)
	end)
	if ok then
		store = result
	else
		warn("[PlayerData] DataStores unavailable, profiles will not save:", result)
	end
end

type Session = {
	profile: Profile,
	saveable: boolean, -- false when loaded without a DataStore or when the load failed
	dirty: boolean,
	pushQueued: boolean,
	leaving: boolean?, -- the last save has begun; an older save still under way must not land after it
}

local sessions: { [Player]: Session } = {}
-- User ids whose last save is still under way: joining again waits for it, or it would load the old save.
local leaving: { [number]: boolean } = {}
local loadedEvent = Instance.new("BindableEvent")

local PlayerData = {}
PlayerData.loaded = loadedEvent.Event -- fires (player, profile)
local changedEvent = Instance.new("BindableEvent")
PlayerData.changed = changedEvent.Event -- fires (player) after a change was sent to them

local function now(): number
	return workspace:GetServerTimeNow()
end

function PlayerData.default(): Profile
	return {
		version = Config.PROFILE_VERSION,
		coins = 0,
		pearls = 0,
		rebirths = 0,
		rodId = Gear.STARTER_ROD,
		baitId = Gear.STARTER_BAIT,
		rideId = Gear.STARTER_RIDE,
		ownedRods = { [Gear.STARTER_ROD] = true },
		ownedRides = { [Gear.STARTER_RIDE] = true },
		bait = {},
		passes = {},
		bag = {},
		tank = {},
		tankSlots = Tanks.sizes[1].holds,
		tankBank = 0,
		tankSettledAt = now(),
		index = {},
		bestCastM = 0,
		nextUid = 1,
		heaviestKg = 0,
		robuxSpent = 0,
		receipts = {},
		paid = {},
		daily = { streak = 0, lastDay = 0 },
		bounties = { day = 0, list = {}, chest = false },
		codes = {},
		social = {},
		boosts = {},
		pets = {},
		petsOut = {},
		freeEggs = { ["egg-reef"] = 1 }, -- everyone's first pet is free
		event = { start = 0, points = 0, claimed = 0 },
		styles = {},
		wears = {},
		bought = {},
		drawPity = {},
		seen = {},
		settings = { music = 1, sounds = 1, lowGraphics = false, shake = true },
	}
end

-- Minimum weights went up on 2026-12-27. A fish caught before that gets the middle weight of its size
-- class, and an Index record from then the best of what is left, but never less than the minimum.
local function reweigh(data: { [string]: any })
	local best: { [string]: number } = {}
	for _, list in { data.bag, data.tank } do
		for _, item in list do
			local species = Fish.byId[item.speciesId]
			if species and item.weightKg < species.minKg then
				local slice = (Sizes.byId[item.sizeId] or Sizes.byId.Normal).weightScale
				local kg = species.minKg
					+ (species.maxKg - species.minKg) * (slice.Min + slice.Max) / 2
				item.weightKg = math.round(kg * 100) / 100
			end
			best[item.speciesId] = math.max(best[item.speciesId] or 0, item.weightKg)
		end
	end
	for id, entry in data.index do
		local species = Fish.byId[id]
		if species and entry.bestKg < species.minKg then
			entry.bestKg = math.max(species.minKg, best[id] or 0)
		end
	end
end

-- Fill keys added after a profile was first saved. Bump PROFILE_VERSION for real migrations.
local function reconcile(data: { [string]: any }): Profile
	-- Gems were renamed to Pearls (2026-12-07): carry any balance over.
	if data.gems ~= nil then
		data.pearls = (data.pearls or 0) + data.gems
		data.gems = nil
	end
	-- The tutorial (2026-12-27) is for new players: a save with a catch in it has no need of it.
	if data.seen == nil and typeof(data.index) == "table" and next(data.index) ~= nil then
		data.seen = { tutorial = true }
	end
	-- Spirits became pets (2027-01-02): each one turns into the pet with its bonus.
	if data.spirits ~= nil and data.pets == nil then
		local pets: { [string]: boolean }, out: { string } = {}, {}
		for id, pet in Pets.SPIRITS do
			if data.spirits[id] then
				pets[pet] = true
			end
		end
		for _, id in data.spiritsEquipped or {} do
			local pet = Pets.SPIRITS[id]
			if pet and pets[pet] then
				table.insert(out, pet)
			end
		end
		data.pets, data.petsOut = pets, out
		data.spirits, data.spiritsEquipped = nil, nil
	end
	local defaults = PlayerData.default() :: any
	for key, value in defaults do
		if data[key] == nil then
			data[key] = value
		end
	end
	-- Tanks grow in sizes since 2026-12-26: an old slot count rounds up to a size.
	data.tankSlots = Tanks.sizes[Tanks.indexFor(data.tankSlots)].holds
	reweigh(data)
	data.version = Config.PROFILE_VERSION
	return data :: any
end

-- Errors that will never succeed on retry (no API access in Studio, forbidden). Fail fast on these.
-- Only in Studio: giving up turns saving off for everyone, so a live server always tries again.
local function isPermanent(err: unknown): boolean
	if not RunService:IsStudio() then
		return false
	end
	local msg = tostring(err)
	return string.find(msg, "403", 1, true) ~= nil
		or string.find(msg, "StudioAccessToApisNotAllowed", 1, true) ~= nil
		or string.find(msg, "API access", 1, true) ~= nil
end

local function withRetry<T>(label: string, fn: () -> T): (boolean, T | string)
	local delay = 1
	for attempt = 1, LOAD_ATTEMPTS do
		local ok, result = pcall(fn)
		if ok then
			return true, result
		end
		if isPermanent(result) then
			-- Studio without "Enable Studio Access to API Services": stop using DataStores this session.
			warn(
				`[PlayerData] DataStores not allowed here ({result}). Profiles will not save this session.`
			)
			store = nil
			return false, "permanent"
		end
		warn(`[PlayerData] {label} attempt {attempt} failed: {result}`)
		task.wait(delay)
		delay *= 2
	end
	return false, "gave up"
end

local function key(player: Player): string
	return "u_" .. player.UserId
end

-- Bring the tank bank up to date before saving so time on the clock isn't lost.
local function settleTank(profile: Profile)
	local t = now()
	profile.tankBank = Economy.tankBankAt(profile, t)
	profile.tankSettledAt = t
end

local function loadProfile(player: Player): (Profile, boolean)
	local ds = store
	if not ds then
		return PlayerData.default(), false
	end
	local jobId = if game.JobId ~= "" then game.JobId else "studio"
	for attempt = 1, LOAD_ATTEMPTS do
		local stolen = false
		local ok, result = withRetry("load", function()
			return ds:UpdateAsync(key(player), function(old: any)
				old = old or {}
				local lock = old.lock
				if lock and lock.jobId ~= jobId and os.time() - (lock.time or 0) < LOCK_EXPIRY then
					stolen = true
					return nil -- leave it alone; another server still owns it
				end
				old.lock = { jobId = jobId, time = os.time() }
				return old
			end)
		end)
		if not ok then
			if result == "permanent" then
				return PlayerData.default(), false -- no DataStore access: play on a fresh, unsaved profile
			end
			break
		end
		if not stolen then
			local data = (result :: any) or {}
			data.lock = nil
			return reconcile(data), true
		end
		task.wait(attempt * 2) -- the other server is probably mid-save on teleport
	end
	-- Could not load safely: let them play on a throwaway profile that never saves.
	Net.notice(player, "Your save couldn't load. Progress this session won't be saved.")
	return PlayerData.default(), false
end

-- true once this profile is written to the DataStore; false when it failed or was refused.
local function saveProfile(player: Player, release: boolean): boolean
	local session = sessions[player]
	local ds = store
	if not session or not session.saveable or not ds then
		return false
	end
	if release then
		session.leaving = true
	end
	local jobId = if game.JobId ~= "" then game.JobId else "studio"
	local ok, written = withRetry("save", function()
		return ds:UpdateAsync(key(player), function(old: any)
			if old and old.lock and old.lock.jobId ~= jobId then
				return nil -- someone else owns it now; don't clobber
			end
			if session.leaving and not release then
				return nil -- the last save has it all, and has given up the lock
			end
			-- Copied here, not before the call: the call waits, and a copy from before the wait would
			-- save old coins next to a newer Bag (the lists inside are not copied).
			settleTank(session.profile)
			session.dirty = false
			local snapshot = table.clone(session.profile) :: any
			snapshot.lock = if release then nil else { jobId = jobId, time = os.time() }
			return snapshot
		end)
	end)
	local saved = ok and written ~= nil
	if not saved then
		session.dirty = true -- the next autosave tries again
	end
	return saved
end

local function push(player: Player)
	local session = sessions[player]
	if not session or session.pushQueued then
		return
	end
	session.pushQueued = true
	task.defer(function()
		session.pushQueued = false
		if sessions[player] == session then
			local sent = table.clone(session.profile)
			sent.receipts, sent.paid = {}, {} -- the client has no use for them
			Net.fire(player, Remotes.Profile, sent)
			-- everyone sees everyone's tank; an unchanged text is not sent again
			player:SetAttribute(TankCode.ATTRIBUTE, TankCode.write(session.profile.tank))
			changedEvent:Fire(player)
		end
	end)
end

function PlayerData.get(player: Player): Profile?
	local session = sessions[player]
	return if session then session.profile else nil
end

-- Whether this player's progress can be saved at all (false on a throwaway profile).
function PlayerData.saves(player: Player): boolean
	local session = sessions[player]
	return session ~= nil and session.saveable and store ~= nil
end

-- Saves now and waits for it. true only when the DataStore has the profile as it is.
function PlayerData.saveNow(player: Player): boolean
	return saveProfile(player, false)
end

-- The only way to change a profile. fn mutates it in place; the change is replicated.
function PlayerData.update(player: Player, fn: (Profile) -> ()): boolean
	local session = sessions[player]
	if not session then
		return false
	end
	fn(session.profile)
	session.dirty = true
	push(player)
	return true
end

-- Puts an older copy of the save in place (the admin panel's rewind). merge says what stays from the newer one.
function PlayerData.replace(
	player: Player,
	old: { [string]: any },
	merge: (Profile, Profile, number) -> Profile
): boolean
	local session = sessions[player]
	if not session then
		return false
	end
	old.lock = nil
	session.profile = merge(reconcile(old), session.profile, now())
	session.dirty = true
	push(player)
	return true
end

function PlayerData.settleTank(player: Player)
	PlayerData.update(player, settleTank)
end

local function onPlayerAdded(player: Player)
	while leaving[player.UserId] do
		task.wait(0.2) -- ends by itself: a save gives up after LOAD_ATTEMPTS
	end
	local profile, saveable = loadProfile(player)
	if not player.Parent then
		-- Left while loading: release the lock we just took.
		sessions[player] =
			{ profile = profile, saveable = saveable, dirty = false, pushQueued = false }
		saveProfile(player, true)
		sessions[player] = nil
		return
	end

	-- Heaviest catch was added later; older saves rebuild it from the Index.
	for _, entry in profile.index do
		profile.heaviestKg = math.max(profile.heaviestKg, entry.bestKg)
	end

	-- Offline tank earnings since the last session.
	local away = now() - profile.tankSettledAt
	local offline = Economy.offlineEarnings(Economy.tankIncomeTotal(profile), away)
	profile.tankBank += offline
	profile.tankSettledAt = now()

	sessions[player] = { profile = profile, saveable = saveable, dirty = false, pushQueued = false }
	push(player)
	if offline > 0 then
		Net.notice(player, `Your tank earned {offline} coins while you were away`)
	end
	loadedEvent:Fire(player, profile)
end

local function onPlayerRemoving(player: Player)
	leaving[player.UserId] = true
	saveProfile(player, true)
	sessions[player] = nil
	leaving[player.UserId] = nil
end

function PlayerData.init()
	Players.PlayerAdded:Connect(onPlayerAdded)
	Players.PlayerRemoving:Connect(onPlayerRemoving)
	for _, player in Players:GetPlayers() do
		task.spawn(onPlayerAdded, player)
	end
	-- Studio-only test hook: playtests set profile fields through this (e.g. pearls) without a
	-- cheat remote. Lives in ServerStorage, which clients can't see.
	if RunService:IsStudio() then
		local hook = Instance.new("BindableFunction")
		hook.Name = "TestProfile"
		hook.OnInvoke = function(field: string, value: any)
			local player = Players:GetPlayers()[1]
			if player then
				PlayerData.update(player, function(p)
					(p :: any)[field] = value
				end)
			end
			return true
		end
		hook.Parent = game:GetService("ServerStorage")
	end
	game:BindToClose(function()
		if RunService:IsStudio() and not store then
			return
		end
		local pending = 0
		for player in sessions do
			pending += 1
			task.spawn(function()
				saveProfile(player, true)
				pending -= 1
			end)
		end
		local deadline = os.clock() + 25
		while pending > 0 and os.clock() < deadline do
			task.wait(0.2)
		end
	end)
end

function PlayerData.start()
	while true do
		task.wait(Config.AUTOSAVE_INTERVAL)
		for player, session in sessions do
			if session.dirty then
				task.spawn(saveProfile, player, false)
			end
		end
	end
end

return PlayerData
