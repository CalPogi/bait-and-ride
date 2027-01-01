--!strict
-- The weekend events: one each weekend, in turn, the same for every server. Saturday 00:00 to Monday 00:00 UTC.
-- Page: Screens/Events. Points and prizes: server/Systems/EventSystem. What the event changes is read from the
-- functions at the end (Catch, Economy, DailySystem). The numbers are Claude's.

local Types = require(script.Parent.Parent.Types)

-- at: points needed
export type Prize = { icon: string, label: string, tier: string, at: number, reward: Types.Reward }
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
local function prizes(steps: { number }, egg: string, eggName: string): { Prize }
	local function prize(
		step: number,
		tier: string,
		icon: string,
		label: string,
		kind: any,
		id: string?,
		amount: number
	): Prize
		return {
			icon = icon,
			label = label,
			tier = tier,
			at = steps[step],
			reward = { kind = kind, id = id, amount = amount, label = label, icon = icon },
		}
	end
	return {
		prize(1, "Common", "coins-pouch", "2M coins", "coins", nil, 2_000_000),
		prize(2, "Rare", "bait-golden-lure", "Lure x3", "bait", "bait-golden-lure", 3),
		prize(3, "Uncommon", "boost-luck", "Luck 30m", "boost", "luck", 30),
		prize(4, "Epic", "pearl", "Pearls x25", "pearls", nil, 25),
		prize(5, "Legendary", egg, eggName, "egg", egg, 1),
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

-- The event that is on right now, and its start.
function Events.on(now: number): (Event?, number)
	local event, start = Events.at(now)
	if now < start then
		return nil, start
	end
	return event, start
end

-- The event that began at `start`.
function Events.from(start: number): Event
	return list[(start - SATURDAY) // WEEK % #list + 1]
end

function Events.is(id: string, now: number): boolean
	local event = Events.on(now)
	return event ~= nil and event.id == id
end

Events.KRAKEN = 3 -- Kraken Hunt: this many times as often
Events.HUGE = 2 -- Giant Tide
Events.SELL = 1.5 -- Coin Rush
Events.BOUNTY_PEARLS = 2 -- Pearl Dive

return table.freeze(Events)
