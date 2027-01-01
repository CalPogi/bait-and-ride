--!strict
-- Draws (Brain/Design/Draws.md): spend Pearls on a banner, roll prizes by the published weights,
-- apply the Legendary pity, refund duplicates, and send the results back for the reveal.
-- Paid random items are blocked where PolicyService says they're restricted.

local Players = game:GetService("Players")
local PolicyService = game:GetService("PolicyService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Draws = require(ReplicatedStorage.Shared.Data.Draws)
local Spirits = require(ReplicatedStorage.Shared.Data.Spirits)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Net = require(script.Parent.Parent.Net)
local RateLimit = require(script.Parent.Parent.RateLimit)
local Guard = require(script.Parent.Parent.Guard)
local Grant = require(script.Parent.Parent.Grant)
local PlayerData = require(script.Parent.PlayerData)

type Banner = Draws.Banner
type Prize = Draws.Prize

local DrawSystem = {}

local rng = Random.new()
-- player → true when paid random items are restricted for them (unknown counts as restricted).
local restricted: { [Player]: boolean } = {}

local function checkPolicy(player: Player)
	local ok, info = pcall(function()
		return PolicyService:GetPolicyInfoForPlayerAsync(player)
	end)
	local blocked = not ok or (info :: any).ArePaidRandomItemsRestricted == true
	restricted[player] = blocked
	player:SetAttribute("DrawsRestricted", blocked)
end

local function roll(banner: Banner, pityOnly: boolean): number
	local total = 0
	for _, p in banner.prizes do
		if not pityOnly or Draws.PITY_RARITIES[p.rarity] then
			total += p.weight
		end
	end
	local pick = rng:NextNumber() * total
	local last = 1
	for i, p in banner.prizes do
		if not pityOnly or Draws.PITY_RARITIES[p.rarity] then
			last = i
			pick -= p.weight
			if pick <= 0 then
				return i
			end
		end
	end
	return last
end

local function onDraw(player: Player, rawBanner: unknown, rawCount: unknown)
	if not RateLimit.allow(player, "draw", 0.8) then
		return
	end
	local id = Guard.str(rawBanner, 20)
	local banner = if id then Draws.byId[id] else nil
	local count = Guard.num(rawCount, 1, 10)
	local profile = PlayerData.get(player)
	if not banner or (count ~= 1 and count ~= 10) or not profile then
		return
	end
	if restricted[player] ~= false then
		Net.notice(player, "Draws aren't available where you are")
		return
	end
	local cost = if count == 10 then banner.cost10 else banner.cost1
	if profile.pearls < cost then
		Net.notice(player, `You need {cost - profile.pearls} more pearls`)
		return
	end

	local results: { { index: number, new: boolean, refund: number } } = {}
	PlayerData.settleTank(player) -- a new spirit may raise tank income, but not for time already gone
	local saved = PlayerData.update(player, function(p)
		p.pearls -= cost
		local pity = p.drawPity[banner.id] or 0
		for _ = 1, count :: number do
			pity += 1
			local forced = banner.pity ~= nil and pity >= (banner.pity :: number)
			local index = roll(banner, forced)
			local prize: Prize = banner.prizes[index]
			if Draws.PITY_RARITIES[prize.rarity] then
				pity = 0
			end
			local refund = 0
			local new = false
			if Draws.owned(p, prize) then
				refund = Draws.refund(prize)
				p.pearls += refund
			else
				new = prize.kind == "spirit" or prize.kind == "rod" or prize.kind == "ride"
				Grant.give(p, prize)
				-- A new spirit fills an empty slot straight away.
				if prize.kind == "spirit" and #p.spiritsEquipped < Spirits.slots(p.rebirths) then
					table.insert(p.spiritsEquipped, prize.id :: string)
				end
			end
			table.insert(results, { index = index, new = new, refund = refund })
		end
		if banner.pity then
			p.drawPity[banner.id] = pity
		end
	end)
	if not saved or #results == 0 then
		return
	end
	if banner.id == "spirits" then
		local fresh = PlayerData.get(player)
		player:SetAttribute(
			"Spirits",
			if fresh then table.concat(fresh.spiritsEquipped, ",") else ""
		)
	end
	Net.fire(player, Remotes.DrawResult, banner.id, results)
end

function DrawSystem.init()
	Net.on(Remotes.Draw, onDraw)
	Players.PlayerAdded:Connect(checkPolicy)
	for _, player in Players:GetPlayers() do
		task.spawn(checkPolicy, player)
	end
	Players.PlayerRemoving:Connect(function(player)
		restricted[player] = nil
	end)
end

return DrawSystem
