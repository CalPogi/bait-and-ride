--!strict
-- The first-time steps of Bait & Ride, in the order a new player meets them. Each one is logged once per
-- player with AnalyticsService's onboarding funnel, so the Creator Dashboard shows how many new players get
-- to each step and where they stop (Brain/Project/Quit tracking.md).
--
-- To add a step (for example the first-five-minutes guide): put it where it belongs in the list with a
-- `done` check. Keep the numbers in order; Roblox counts a step as reached when any later one is logged,
-- so a step is logged only after every step before it is done. Renaming a step makes the dashboard warn
-- for the dates that span the change, so pick names that will last.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Types = require(ReplicatedStorage.Shared.Types)
local Tanks = require(ReplicatedStorage.Shared.Data.Tanks)

type Profile = Types.PlayerProfile

-- What happened this session and is not kept in the save (a bite, a sale).
export type Seen = { [string]: boolean }

export type Step = {
	name: string,
	done: (profile: Profile, seen: Seen) -> boolean,
}

local function count(set: { [string]: boolean }): number
	local n = 0
	for _ in set do
		n += 1
	end
	return n
end

local function caughtOne(profile: Profile): boolean
	return next(profile.index) ~= nil
end

local steps: { Step } = {
	{
		name = "Joined",
		done = function()
			return true
		end,
	},
	{
		name = "First cast",
		done = function(profile, seen)
			return seen.cast == true or profile.bestCastM > 0
		end,
	},
	{
		name = "First bite",
		done = function(profile, seen)
			return seen.bite == true or caughtOne(profile)
		end,
	},
	{
		name = "First ride",
		done = function(profile, seen)
			return seen.ride == true or caughtOne(profile)
		end,
	},
	{
		name = "First catch",
		done = function(profile)
			return caughtOne(profile)
		end,
	},
	{
		name = "First sale",
		done = function(_, seen)
			return seen.sold == true
		end,
	},
	{
		name = "First fish in tank",
		done = function(profile)
			return #profile.tank > 0
		end,
	},
	{
		name = "First upgrade",
		done = function(profile)
			return count(profile.ownedRods) > 1
				or count(profile.ownedRides) > 1
				or profile.tankSlots > Tanks.sizes[1].holds
		end,
	},
	{
		name = "First pet",
		done = function(profile)
			return next(profile.pets) ~= nil
		end,
	},
	{
		name = "First rebirth",
		done = function(profile)
			return profile.rebirths > 0
		end,
	},
}

return steps
