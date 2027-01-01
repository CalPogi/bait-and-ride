--!strict
-- The weekend events: one each weekend, in turn, the same for every server. Saturday 00:00 to Monday 00:00 UTC.
-- A proposal until Kiel okays it: the page (Screens/Events) shows them, nothing in the game pays for them yet.

export type Prize = { icon: string, label: string, tier: string, at: number } -- at: points needed
export type Event = {
	id: string, -- also its pictures: event-<id>-bg, event-<id>
	name: string,
	effect: string, -- what the UI shows
	task: string, -- what gives a point
	icon: string,
	color: string, -- of its light
	prizes: { Prize },
}

local DAY = 86400
local WEEK = 7 * DAY
local SATURDAY = 2 * DAY -- 1 January 1970 was a Thursday

-- The same four steps every weekend, and a big one of its own.
local function prizes(steps: { number }, icon: string, label: string): { Prize }
	return {
		{ icon = "coins-pouch", label = "Coins", tier = "Common", at = steps[1] },
		{ icon = "bait-golden-lure", label = "Lure x3", tier = "Rare", at = steps[2] },
		{ icon = "boost-luck", label = "Luck 30m", tier = "Uncommon", at = steps[3] },
		{ icon = "pearl", label = "Pearls x25", tier = "Epic", at = steps[4] },
		{ icon = icon, label = label, tier = "Legendary", at = steps[5] },
	}
end

local list: { Event } = {
	{
		id = "kraken-hunt",
		name = "Kraken Hunt",
		effect = "The Kraken bites 3x as often",
		task = "Catch fish",
		icon = "kraken",
		color = "be5aff",
		prizes = prizes({ 5, 15, 30, 50, 80 }, "egg-storm", "Storm Egg"),
	},
	{
		id = "coin-rush",
		name = "Coin Rush",
		effect = "Every fish sells for 1.5x",
		task = "Sell fish",
		icon = "bw-ico-coins",
		color = "ffd84a",
		prizes = prizes({ 5, 15, 30, 50, 80 }, "egg-reef", "Reef Egg"),
	},
	{
		id = "giant-tide",
		name = "Giant Tide",
		effect = "Huge fish 2x as often",
		task = "Catch Big fish or larger",
		icon = "blue-whale",
		color = "8fe6ff",
		prizes = prizes({ 2, 5, 10, 18, 30 }, "egg-reef", "Reef Egg"),
	},
	{
		id = "pearl-dive",
		name = "Pearl Dive",
		effect = "Bounties give 2x pearls",
		task = "Finish bounties",
		icon = "pearl",
		color = "ffb0e0",
		prizes = prizes({ 1, 2, 3, 4, 6 }, "egg-reef", "Reef Egg"),
	},
}

local Events = {}
Events.list = table.freeze(list)

-- The event `weeks` weekends from the one that is on (or else the next one): itself, its start and its end.
function Events.at(now: number, weeks: number?): (Event, number, number)
	local week = (now - SATURDAY - 2 * DAY) // WEEK + 1 + (weeks or 0)
	local start = SATURDAY + week * WEEK
	return list[week % #list + 1], start, start + 2 * DAY
end

return table.freeze(Events)
