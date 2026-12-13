--!strict
-- Global leaderboards (board 4.14): Heaviest Catch, Robux Spent, Richest Tank.
-- Players' scores are written to OrderedDataStores every few minutes; the top 10 of each board is
-- published to clients as JSON in the ReplicatedStorage attribute "Leaderboards".
-- Without DataStore access (Studio API off) it shows the players in this server instead.

local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Economy = require(ReplicatedStorage.Shared.Economy)
local PlayerData = require(script.Parent.PlayerData)

local REFRESH = 120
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

local function nameOf(userId: number): string
	if names[userId] then
		return names[userId]
	end
	local ok, name = pcall(Players.GetNameFromUserIdAsync, Players, userId)
	names[userId] = if ok then name else "Player"
	return names[userId]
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
			local ok, pages = pcall(store.GetSortedAsync, store, false, 10)
			if ok then
				for _, entry in (pages :: DataStorePages):GetCurrentPage() do
					local userId = tonumber(entry.key) or 0
					table.insert(rows, {
						name = nameOf(userId),
						userId = userId,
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
