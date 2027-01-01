--!strict
-- Islands. A server has Config.PLOTS_PER_SERVER of them; everyone who joins gets the lowest free one by
-- themselves, starts on it and keeps it until they leave. The index is the player attribute "Plot".
-- In the map, plots are BaseParts tagged "Plot" with an integer attribute "Index".

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)

local owners: { [number]: Player } = {}
local waiting: { Player } = {} -- more players than islands: first come, first served

local Plots = {}

local function plotPart(index: number): BasePart?
	for _, p in CollectionService:GetTagged("Plot") do
		if p:IsA("BasePart") and p:GetAttribute("Index") == index then
			return p
		end
	end
	return nil
end

-- Every new character starts on its player's island, once Roblox has put it at the spawn.
local function moveHome(player: Player, character: Model)
	local index = player:GetAttribute("Plot")
	local part = if typeof(index) == "number" then plotPart(index) else nil
	if not part or not character:WaitForChild("HumanoidRootPart", 10) then
		return
	end
	task.wait()
	if player.Character == character and character.Parent then
		character:PivotTo(part.CFrame + Vector3.new(0, 5, 0))
	end
end

-- Gives the player an island, never a second one. False while all are taken.
local function give(player: Player): boolean
	local free: number? = nil
	for i = 1, Config.PLOTS_PER_SERVER do
		if owners[i] == player then
			return true
		elseif not owners[i] and not free then
			free = i
		end
	end
	if not free then
		return false
	end
	owners[free] = player
	player:SetAttribute("Plot", free)
	return true
end

local function onJoin(player: Player)
	if not give(player) and not table.find(waiting, player) then
		table.insert(waiting, player)
	end
	player.CharacterAdded:Connect(function(character)
		moveHome(player, character)
	end)
	if player.Character then
		moveHome(player, player.Character)
	end
end

local function onLeave(player: Player)
	local queued = table.find(waiting, player)
	if queued then
		table.remove(waiting, queued)
	end
	for index, owner in owners do
		if owner == player then
			owners[index] = nil
		end
	end
	-- whoever waited is playing already: they get the island without being moved
	if waiting[1] and give(waiting[1]) then
		table.remove(waiting, 1)
	end
end

function Plots.init()
	Players.PlayerRemoving:Connect(onLeave)
	Players.PlayerAdded:Connect(onJoin)
	for _, player in Players:GetPlayers() do
		task.spawn(onJoin, player)
	end
end

return Plots
