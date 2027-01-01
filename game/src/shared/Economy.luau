--!strict
-- Pure money math shared by server (authoritative) and client (display only).

local Types = require(script.Parent.Types)
local Config = require(script.Parent.Config)
local Rarities = require(script.Parent.Data.Rarities)
local Sizes = require(script.Parent.Data.Sizes)
local Fish = require(script.Parent.Data.Fish)
local Weather = require(script.Parent.Data.Weather)
local Rebirth = require(script.Parent.Data.Rebirth)
local Pets = require(script.Parent.Data.Pets)
local Events = require(script.Parent.Data.Events)
local Catch = require(script.Parent.Catch)

type Profile = Types.PlayerProfile
type FishItem = Types.FishItem

local Economy = {}

function Economy.coinMult(profile: Profile): number
	local mult = Rebirth.coinMult(profile.rebirths)
	if profile.passes["2x-coins"] then
		mult *= 2
	end
	if profile.passes.vip then
		mult *= 1.1
	end
	return mult
end

local function mutationMult(item: FishItem): number
	return if item.mutation then Weather.mutationMult[item.mutation] else 1
end

-- As of now: a fish sells for more during Coin Rush.
function Economy.sellValue(profile: Profile, item: FishItem): number
	local species = Fish.byId[item.speciesId]
	local size = Sizes.byId[item.sizeId]
	return math.floor(
		Catch.value(species, size, item.mutation)
			* Economy.coinMult(profile)
			* (1 + Pets.perk(profile, "sellValue"))
			* (if Events.is("coin-rush", workspace:GetServerTimeNow()) then Events.SELL else 1)
	)
end

function Economy.tankIncome(profile: Profile, item: FishItem): number
	local species = Fish.byId[item.speciesId]
	local rarity = Rarities.byId[species.rarity]
	local size = Sizes.byId[item.sizeId]
	return rarity.tankIncome
		* size.valueMult
		* mutationMult(item)
		* Economy.coinMult(profile)
		* (1 + Pets.perk(profile, "tankIncome"))
end

function Economy.tankIncomeTotal(profile: Profile): number
	local total = 0
	for _, item in profile.tank do
		total += Economy.tankIncome(profile, item)
	end
	return total
end

-- Coins in the tank bank at time `now` (no state change). Used for the live display.
function Economy.tankBankAt(profile: Profile, now: number): number
	local elapsed = math.max(0, now - profile.tankSettledAt)
	return profile.tankBank + Economy.tankIncomeTotal(profile) * elapsed
end

-- Earnings while the player was offline: reduced rate, capped hours.
function Economy.offlineEarnings(incomePerSec: number, secondsAway: number): number
	local capped = math.clamp(secondsAway, 0, Config.OFFLINE_CAP_HOURS * 3600)
	return math.floor(incomePerSec * capped * Config.OFFLINE_RATE)
end

function Economy.bagSize(profile: Profile): number
	return Config.BASE_BAG_SIZE
		+ (if profile.passes["bigger-bag"] then Config.BIGGER_BAG_BONUS else 0)
end

function Economy.speciesCaught(profile: Profile): number
	local n = 0
	for _ in profile.index do
		n += 1
	end
	return n
end

-- Ramp coins for one ramp jump during a tow. combo is 1-based (3rd ramp in a row = 3).
-- Scales with the rarity of the fish doing the towing, so ramps stay a bonus on top of the catch.
function Economy.rampCoins(
	profile: Profile,
	rampMult: number,
	nth: number,
	rarity: Types.RarityId
): number
	if nth > Config.RAMP_PAID then
		return 0
	end
	return math.floor(
		Rarities.byId[rarity].baseValue
			* Config.RAMP_SHARE
			* rampMult
			* Economy.coinMult(profile)
			* (1 + Pets.perk(profile, "rampCoins"))
	)
end

-- What one coin on the water pays during a ride.
function Economy.seaCoin(profile: Profile, rarity: Types.RarityId): number
	return math.floor(
		Rarities.byId[rarity].baseValue * Config.SEA_COIN_SHARE * Economy.coinMult(profile)
	)
end

return table.freeze(Economy)
