--!strict
-- Draws (Brain/Design/Pets.md): hatches eggs for pearls, by the chances the page shows. An egg won in the game is
-- used first and costs nothing. After `sure` eggs without an Epic or better the next one is. A pet the player has
-- already turns into pearls. Pearls are sold, so where PolicyService restricts paid random items only eggs that
-- were won can be hatched.

local Players = game:GetService("Players")
local PolicyService = game:GetService("PolicyService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Pets = require(ReplicatedStorage.Shared.Data.Pets)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Net = require(script.Parent.Parent.Net)
local RateLimit = require(script.Parent.Parent.RateLimit)
local Guard = require(script.Parent.Parent.Guard)
local PlayerData = require(script.Parent.PlayerData)
local Fishing = require(script.Parent.Fishing)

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

-- One pet by the egg's chances; sure: only among the Epic and better ones.
function DrawSystem.roll(egg: Pets.Egg, sure: boolean, random: Random): Pets.Pet
	local total = 0
	for _, p in egg.pets do
		if not sure or Pets.SURE[p.rarity] then
			total += p.percent
		end
	end
	local pick = random:NextNumber() * total
	local last = egg.pets[1]
	for _, p in egg.pets do
		if not sure or Pets.SURE[p.rarity] then
			last = p
			pick -= p.percent
			if pick < 0 then
				break
			end
		end
	end
	return last
end

local function onDraw(player: Player, rawEgg: unknown, rawCount: unknown)
	if not RateLimit.allow(player, "draw", 0.8) then
		return
	end
	local id = Guard.str(rawEgg, 20)
	local egg = if id then Pets.eggById[id] else nil
	local count = Guard.num(rawCount, 1, 10)
	local profile = PlayerData.get(player)
	if not egg or egg.soon or (count ~= 1 and count ~= 10) or not profile then
		return
	end
	-- A new pet may come along at once, and bonuses count at several moments of a catch (see PetSystem).
	if Fishing.phase(player) ~= "Idle" then
		Net.notice(player, "Finish this catch first, then hatch eggs.")
		return
	end
	local free = count == 1 and (profile.freeEggs[egg.id] or 0) > 0
	local cost = if free then 0 elseif count == 10 then egg.cost10 else egg.cost1
	if not free then
		if egg.cost1 <= 0 then
			return -- never sold
		end
		if restricted[player] ~= false then
			Net.notice(player, "Eggs can't be bought where you are")
			return
		end
		if profile.pearls < cost then
			Net.notice(player, `You need {cost - profile.pearls} more pearls`)
			return
		end
	end

	local results: { { pet: string, new: boolean } } = {}
	PlayerData.settleTank(player) -- a new pet may raise tank income, but not for time already gone
	local saved = PlayerData.update(player, function(p)
		p.pearls -= cost
		if free then
			local left = p.freeEggs[egg.id] - 1
			p.freeEggs[egg.id] = if left > 0 then left else nil
		end
		local since = p.drawPity[egg.id] or 0
		for _ = 1, count :: number do
			since += 1
			local pet = DrawSystem.roll(egg, since >= egg.sure, rng)
			if Pets.SURE[pet.rarity] then
				since = 0
			end
			local new = not p.pets[pet.id]
			if new then
				p.pets[pet.id] = true
				if #p.petsOut < Pets.slots(p.rebirths) then
					table.insert(p.petsOut, pet.id)
				end
			else
				p.pearls += Pets.AGAIN[pet.rarity]
			end
			table.insert(results, { pet = pet.id, new = new })
		end
		p.drawPity[egg.id] = since
	end)
	if saved then
		Net.fire(player, Remotes.DrawResult, egg.id, results)
	end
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
