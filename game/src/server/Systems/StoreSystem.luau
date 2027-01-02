--!strict
-- Robux store (board 4.11). Items with robloxId 0 aren't for sale yet.
-- * Passes: granted only when Roblox itself says the player owns them, on join and after a purchase.
-- * Products: granted in ProcessReceipt, once per PurchaseId. The id is kept in the profile beside what it
--   bought, and Roblox hears "granted" only after that profile is saved. If it isn't (the player left, the
--   save failed), neither is kept, and Roblox sends the receipt again on the next join.

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Types = require(ReplicatedStorage.Shared.Types)
local StoreData = require(ReplicatedStorage.Shared.Data.Store)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Net = require(script.Parent.Parent.Net)
local RateLimit = require(script.Parent.Parent.RateLimit)
local Guard = require(script.Parent.Parent.Guard)
local Grant = require(script.Parent.Parent.Grant)
local Gubernaut = require(script.Parent.Parent.Gubernaut)
local Rewind = require(script.Parent.Parent.Rewind)
local PlayerData = require(script.Parent.PlayerData)

local SAVE_RETRY = 15 -- seconds; each save already tries a few times by itself

local StoreSystem = {}

local function ownsPass(player: Player, passId: number): boolean
	local ok, owns =
		pcall(MarketplaceService.UserOwnsGamePassAsync, MarketplaceService, player.UserId, passId)
	return ok and owns == true
end

local function grantPass(player: Player, item: StoreData.StoreItem, bought: boolean)
	PlayerData.settleTank(player) -- a pass can raise tank income, but not for time already gone
	PlayerData.update(player, function(p)
		if bought and not p.passes[item.id] then
			p.robuxSpent += item.robux
		end
		p.passes[item.id] = true
	end)
end

local function syncPasses(player: Player)
	for _, item in StoreData.items do
		if item.kind == "pass" and item.robloxId ~= 0 and ownsPass(player, item.robloxId) then
			grantPass(player, item, false)
		end
	end
end

-- A modified client can send this event for a pass it never bought, so it is only a hint to go and ask.
local function onPassPrompt(player: Player, passId: number, bought: boolean)
	local item = StoreData.byRobloxId[passId]
	local profile = PlayerData.get(player)
	if not bought or not item or item.kind ~= "pass" or not profile or profile.passes[item.id] then
		return
	end
	if not RateLimit.allow(player, "pass-" .. item.id, 1) then
		return
	end
	if ownsPass(player, passId) then
		grantPass(player, item, true)
	end
end

local function onBuy(player: Player, raw: unknown)
	local id = Guard.str(raw, 40)
	local item = if id then StoreData.byId[id] else nil
	if not item or not RateLimit.allow(player, "store", 1) then
		return
	end
	local profile = PlayerData.get(player)
	local why = if profile then StoreData.blocked(profile, item, os.time()) else nil
	if why then
		Net.notice(player, why)
		return
	end
	if item.robloxId == 0 then
		Net.notice(player, `{item.name} isn't on sale yet`)
		return
	end
	if not PlayerData.saves(player) and not RunService:IsStudio() then
		Net.notice(
			player,
			"Your save isn't loaded, so nothing can be bought right now. Try rejoining."
		)
		return
	end
	if item.kind == "pass" then
		MarketplaceService:PromptGamePassPurchase(player, item.robloxId)
	else
		MarketplaceService:PromptProductPurchase(player, item.robloxId)
	end
end

-- Hands out what this receipt paid for, once. false: it was handed out before. Roblox only repeats receipts it
-- has not heard "granted" for, so keeping the newest ones (Rewind.RECEIPTS_KEPT) is enough.
function StoreSystem.hand(
	p: Types.PlayerProfile,
	item: StoreData.StoreItem,
	receipt: string,
	robux: number
): boolean
	if table.find(p.receipts, receipt) then
		return false
	end
	Rewind.remember(p, receipt, item.id)
	for _, r in item.grants :: any do
		Grant.give(p, r)
	end
	-- Paid is paid: a second receipt for a one-time pack still hands everything out.
	if item.once then
		p.bought[item.id] = true
	end
	p.robuxSpent += robux
	return true
end

local function processReceipt(receipt: { [string]: any }): Enum.ProductPurchaseDecision
	local later = Enum.ProductPurchaseDecision.NotProcessedYet
	local player = Players:GetPlayerByUserId(receipt.PlayerId)
	local item = StoreData.byRobloxId[receipt.ProductId]
	if not player or not item or not item.grants then
		return later
	end
	local id = tostring(receipt.PurchaseId)
	local robux = receipt.CurrencySpent or item.robux
	Gubernaut.purchase(player, id, item.id, robux, false) -- if it never arrives, the admin panel says so
	-- Roblox sends old receipts on joining, maybe before the save is loaded, and not again until the next
	-- join or purchase. Waiting here is allowed.
	while player.Parent and not PlayerData.get(player) do
		task.wait(0.5)
	end
	-- In Studio without saving, purchases are free tests: let them through.
	local testing = RunService:IsStudio() and not PlayerData.saves(player)
	if not testing and not PlayerData.saves(player) then
		return later
	end

	local fresh = false
	local there = PlayerData.update(player, function(p)
		fresh = StoreSystem.hand(p, item, id, robux)
	end)
	if not there then
		return later
	end
	if fresh then
		Net.notice(player, `Thanks! {item.name} added`)
	end
	while not testing and not PlayerData.saveNow(player) do
		if not PlayerData.get(player) then
			return later -- left; if the last save did land, the id is in it and nothing is given twice
		end
		task.wait(SAVE_RETRY)
	end
	Gubernaut.purchase(player, id, item.id, robux, true)
	return Enum.ProductPurchaseDecision.PurchaseGranted
end

function StoreSystem.init()
	Net.on(Remotes.BuyStore, onBuy)
	MarketplaceService.ProcessReceipt = processReceipt
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(onPassPrompt)
	PlayerData.loaded:Connect(syncPasses)
end

return StoreSystem
