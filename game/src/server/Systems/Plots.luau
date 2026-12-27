--!strict
-- Plot claiming (board 4.1). A server has Config.PLOTS_PER_SERVER plots; a player claims the lowest
-- free one and keeps it until they leave. The claimed index is the player attribute "Plot".
-- When the map exists, plots are BaseParts tagged "Plot" with an integer attribute "Index";
-- claiming moves the player there. Until then claiming just assigns the number.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Net = require(script.Parent.Parent.Net)
local RateLimit = require(script.Parent.Parent.RateLimit)

local owners: { [number]: Player } = {}

local Plots = {}

local function freePlot(): number?
	for i = 1, Config.PLOTS_PER_SERVER do
		if not owners[i] then
			return i
		end
	end
	return nil
end

local function publishFree()
	local free = Config.PLOTS_PER_SERVER
	for _ in owners do
		free -= 1
	end
	ReplicatedStorage:SetAttribute("PlotsFree", free)
end

local function plotPart(index: number): BasePart?
	for _, p in CollectionService:GetTagged("Plot") do
		if p:IsA("BasePart") and p:GetAttribute("Index") == index then
			return p
		end
	end
	return nil
end

local function onClaim(player: Player)
	if not RateLimit.allow(player, "plot", 1) or player:GetAttribute("Plot") then
		return
	end
	local index = freePlot()
	if not index then
		Net.notice(player, "All plots are taken on this server")
		return
	end
	owners[index] = player
	publishFree()
	player:SetAttribute("Plot", index)
	local part = plotPart(index)
	local character = player.Character
	if part and character then
		character:PivotTo(part.CFrame + Vector3.new(0, 5, 0))
	end
	Net.notice(player, `Plot {index} is yours!`)
end

function Plots.init()
	publishFree()
	Net.on(Remotes.ClaimPlot, onClaim)
	Players.PlayerRemoving:Connect(function(player)
		local index = player:GetAttribute("Plot")
		if typeof(index) == "number" and owners[index] == player then
			owners[index] = nil
			publishFree()
		end
	end)
end

return Plots
