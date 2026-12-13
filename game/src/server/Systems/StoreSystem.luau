--!strict
-- Robux store (board 4.11). Passes are checked on join and after purchase; products are granted in
-- ProcessReceipt, which only reports success once the player's profile has the reward (so Roblox
-- retries if the player left or data isn't loaded). Items with robloxId 0 aren't for sale yet.

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local StoreData = require(ReplicatedStorage.Shared.Data.Store)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Net = require(script.Parent.Parent.Net)
local RateLimit = require(script.Parent.Parent.RateLimit)
local Guard = require(script.Parent.Parent.Guard)
local Grant = require(script.Parent.Parent.Grant)
local PlayerData = require(script.Parent.PlayerData)

local StoreSystem = {}

local function syncPasses(player: Player)
	for _, item in StoreData.items do
		if item.kind == "pass" and item.robloxId ~= 0 then
			local ok, owns = pcall(
				MarketplaceService.UserOwnsGamePassAsync,
				MarketplaceService,
				player.UserId,
				item.robloxId
			)
			if ok and owns then
				PlayerData.update(player, function(p)
					p.passes[item.id] = true
				end)
			end
		end
	end
end

local function onBuy(player: Player, raw: unknown)
	local id = Guard.str(raw, 40)
	local item = if id then StoreData.byId[id] else nil
	if not item or not RateLimit.allow(player, "store", 1) then
		return
	end
	if item.robloxId == 0 then
		Net.notice(player, `{item.name} isn't on sale yet`)
		return
	end
	if item.kind == "pass" then
		MarketplaceService:PromptGamePassPurchase(player, item.robloxId)
	else
		MarketplaceService:PromptProductPurchase(player, item.robloxId)
	end
end

local function processReceipt(receipt: { [string]: any }): Enum.ProductPurchaseDecision
	local player = Players:GetPlayerByUserId(receipt.PlayerId)
	local item = StoreData.byRobloxId[receipt.ProductId]
	if not player or not item or not item.grants or not PlayerData.get(player) then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	-- NOTE: a receipt can be retried; production should also record PurchaseId in the profile
	-- and skip ones already granted. Kept simple until products exist.
	PlayerData.update(player, function(p)
		for _, r in item.grants :: any do
			Grant.give(p, r)
		end
		p.robuxSpent += receipt.CurrencySpent or item.robux
	end)
	Net.notice(player, `Thanks! {item.name} added`)
	return Enum.ProductPurchaseDecision.PurchaseGranted
end

function StoreSystem.init()
	Net.on(Remotes.BuyStore, onBuy)
	MarketplaceService.ProcessReceipt = processReceipt
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, passId, bought)
		local item = StoreData.byRobloxId[passId]
		if bought and item then
			PlayerData.update(player, function(p)
				p.passes[item.id] = true
				p.robuxSpent += item.robux
			end)
		end
	end)
	PlayerData.loaded:Connect(syncPasses)
end

return StoreSystem
