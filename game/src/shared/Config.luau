--!strict
-- Tunable gameplay values. NOTE: replicated to clients — nothing secret here,
-- and the server never trusts a client-reported value from this file.

return table.freeze({
	GAME_NAME = "Bait & Ride",
	-- Roblox group for the "Join the Group" reward (0 = not set up yet; the card says so).
	GROUP_ID = 0,
	AUTOSAVE_INTERVAL = 60,
	PROFILE_VERSION = 1,

	-- Highest released content update (0 = base game, 1 = Frozen Fjord, 2 = Abyssal Trench).
	RELEASED_UPDATE = 0,

	-- Studs per second (Roblox's default walk is 16). Running: client/Controllers/Run.
	WALK_SPEED = 20,
	RUN_SPEED = 38,

	PLOTS_PER_SERVER = 8,
	BASE_BAG_SIZE = 40,
	BIGGER_BAG_BONUS = 40,

	-- Offline tank earnings: capped so idling can't outpace playing.
	OFFLINE_CAP_HOURS = 8,
	OFFLINE_RATE = 0.5,

	-- Seconds a charge takes from 0 to 100% power. It then goes back down, and up again (Catch.power).
	CAST_CHARGE_TIME = 1.35,
	-- How far the client-reported power may differ from what the server timed (lag allowance).
	CAST_POWER_TOLERANCE = 0.15,

	-- Fishing timings (seconds).
	-- Counted from when the bobber lands (Catch.flight).
	BITE_DELAY_MIN = 0.9,
	BITE_DELAY_MAX = 2.6,
	HOOK_WINDOW = 1.8,
	-- The ride itself is in shared/Fight. A ride that has not ended by now is lost (the tutorial pauses it).
	RIDE_TIMEOUT = 240,

	-- Coins on the ride.
	-- Each jump over the lip pays this share of the towed fish's rarity base value (× board).
	RAMP_SHARE = 0.35,
	RAMP_PAID = 3, -- only so many jumps of a ride pay, or jumping all the time beats fishing
	-- Each coin on the water pays this share.
	SEA_COIN_SHARE = 0.02,
})
