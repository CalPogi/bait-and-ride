--!strict
-- Global leaderboards (board 4.14): Heaviest Catch, Robux Spent, Richest Tank.
-- Players' scores are written to OrderedDataStores every 2 minutes; the top 100 of each board is
-- published to clients as JSON in the ReplicatedStorage attribute "Leaderboards".
-- Without DataStore access (Studio API off) it shows the players in this server instead.

local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserService = game:GetService("UserService")

local Economy = require(ReplicatedStorage.Shared.Economy)
local PlayerData = require(script.Parent.PlayerData)

-- 3 boards x 1 GetSortedAsync per 2 minutes, well under the 5 + 2/player per minute budget.
local REFRESH = 120
local TOP = 100 -- one page; 100 is GetSortedAsync's max page size
local BOARDS = {
	{ id = "heaviest", store = "LB_Heaviest_v1", scale = 100 }, -- kg × 100
	{ id = "robux", store = "LB_Robux_v1", scale = 1 },
	{ id = "tank", store = "LB_Tank_v1", scale = 1 }, -- coins/s
}

local stores: { [string]: OrderedDataStore } = {}
local names: { [number]: string } = {}

local Leaderboards = {}

local function scoreOf(boardId: string, player: Player): number
	local profile = PlayerData.get(player)
	if not profile then
		return 0
	end
	if boardId == "heaviest" then
		return profile.heaviestKg
	elseif boardId == "robux" then
		return profile.robuxSpent
	end
	return Economy.tankIncomeTotal(profile)
end

-- Usernames for the given ids, in one batched web call for the ones not cached yet.
local function cacheNames(userIds: { number })
	local missing = {}
	for _, id in userIds do
		if not names[id] then
			table.insert(missing, id)
		end
	end
	if #missing == 0 then
		return
	end
	local ok, infos = pcall(UserService.GetUserInfosByUserIdsAsync, UserService, missing)
	if ok then
		for _, info in infos do
			names[info.Id] = info.Username
		end
		-- ids the call did not return are gone (deleted accounts): cache the fallback. On a failed
		-- call they stay uncached, so the next refresh retries.
		for _, id in missing do
			names[id] = names[id] or "Player"
		end
	end
end

local function refresh()
	local out: { [string]: { { name: string, userId: number, score: number } } } = {}
	for _, board in BOARDS do
		local store = stores[board.id]
		local rows = {}
		if store then
			for _, player in Players:GetPlayers() do
				local score = math.floor(scoreOf(board.id, player) * board.scale)
				if score > 0 then
					pcall(store.SetAsync, store, tostring(player.UserId), score)
				end
			end
			local ok, pages = pcall(store.GetSortedAsync, store, false, TOP)
			if ok then
				local page = (pages :: DataStorePages):GetCurrentPage()
				local ids = {}
				for i, entry in page do
					ids[i] = tonumber(entry.key) or 0
				end
				cacheNames(ids)
				for i, entry in page do
					table.insert(rows, {
						name = names[ids[i]] or "Player",
						userId = ids[i],
						score = entry.value / board.scale,
					})
				end
			end
		end
		if #rows == 0 then
			for _, player in Players:GetPlayers() do
				table.insert(rows, {
					name = player.Name,
					userId = player.UserId,
					score = scoreOf(board.id, player),
				})
			end
			table.sort(rows, function(a, b)
				return a.score > b.score
			end)
		end
		out[board.id] = rows
	end
	ReplicatedStorage:SetAttribute("Leaderboards", HttpService:JSONEncode(out))
end

function Leaderboards.init()
	if RunService:IsStudio() and workspace:GetAttribute("TestSave") then
		return -- a playtest must not end up on the boards (see PlayerData)
	end
	for _, board in BOARDS do
		local ok, store = pcall(DataStoreService.GetOrderedDataStore, DataStoreService, board.store)
		if ok then
			stores[board.id] = store
		end
	end
end

function Leaderboards.start()
	task.wait(5)
	while true do
		pcall(refresh)
		task.wait(REFRESH)
	end
end

return Leaderboards
