--!strict
-- Kept moments of each player's save, in this game's own DataStore. They never leave Roblox:
-- the panel only learns when each was made and what was in it in short.

local DataStoreService = game:GetService("DataStoreService")

export type Item = { k: string, n: string, c: number?, note: string?, id: string? }
export type Sum = { m: { [string]: number }, s: { [string]: number }, i: { Item } }

local Saves = {}
local store: DataStore? = nil
local keep = 24
local place: { [number]: number } = {} -- which of the places is next, for each player

function Saves.init(n: number)
	keep = n
	local ok, s = pcall(DataStoreService.GetDataStore, DataStoreService, "Gubernaut", "saves")
	store = if ok then s else nil
end

local function copy(x: any): any
	if typeof(x) ~= "table" then
		return x
	end
	local out = {}
	for k, v in x do
		out[k] = copy(v)
	end
	return out
end

local function key(userId: number, name: string): string
	return `{userId}/{name}`
end

local function write(userId: number, name: string, save: any): boolean
	local s = store
	if not s then
		return false
	end
	local data = copy(save) -- it may change while we wait
	local ok, err = pcall(function()
		s:SetAsync(key(userId, name), { t = DateTime.now().UnixTimestamp, save = data }, { userId })
	end)
	if not ok then
		warn(`[Gubernaut] A copy of {userId}'s save couldn't be kept: {err}`)
	end
	return ok
end
local function load(userId: number, name: string): any
	local s = store
	assert(s, "This server can’t use DataStores.")
	local got = s:GetAsync(key(userId, name))
	assert(got and got.save, "That moment isn’t kept any more.")
	return got.save
end

-- Keeps this moment and says where. The places are used in turn, so a player never takes more room than `keep` saves.
function Saves.keep(userId: number, save: any): string?
	local s = store
	if not s then
		return nil
	end
	if not place[userId] then
		local ok, n = pcall(s.GetAsync, s, key(userId, "place"))
		if not ok then
			return nil -- not knowing the place could write over a good one
		end
		place[userId] = n or 0
	end
	local n = place[userId] % keep
	local slot = `p{n}`
	if not write(userId, slot, save) then
		return nil
	end
	place[userId] = n + 1
	pcall(s.SetAsync, s, key(userId, "place"), n + 1, { userId })
	return slot
end

-- Copies a moment to where newer ones don't write over it.
function Saves.pin(userId: number, slot: string): string?
	local ok, save = pcall(load, userId, slot)
	if not ok then
		return nil
	end
	return if write(userId, "pinned", save) then "pinned" else nil
end

function Saves.forget(userId: number)
	place[userId] = nil
end

-- Puts a kept save in place. First the current one is kept under `name`, so this can be undone.
function Saves.swap(setup: any, player: Player, from: string, name: string)
	local old = load(player.UserId, from)
	local now = setup.get(player)
	assert(now ~= nil, "Their save isn’t loaded.")
	assert(
		write(player.UserId, name, now),
		"A copy of today’s save couldn’t be kept, so nothing was changed."
	)
	-- Waiting for the DataStore took a moment. Take what they have right now, not from before the wait.
	now = setup.get(player)
	assert(now ~= nil and player.Parent, "They left the game.")
	setup.replace(player, old, copy(now))
	assert(
		setup.saveNow(player),
		"Their save was put back in the game, but Roblox hasn’t saved it yet. Try again."
	)
end

return Saves
