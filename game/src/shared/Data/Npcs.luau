--!strict
-- Stall keepers: who stands at each stall, what they say, and the choices they offer.
-- The map's Npc spots (tools/forge/layout.js) carry the key; the Talk screen reads this table.

export type Choice = {
	label: string,
	screen: string?, -- opens this screen; none = say goodbye
	args: any?,
	style: string?, -- plank colour (Widgets.PLANKS)
}

export type Npc = {
	name: string,
	role: string,
	lines: { string }, -- one is picked each time you talk
	choices: { Choice },
}

local BYE: Choice = { label = "Bye!", style = "grey" }

local Npcs: { [string]: Npc } = {
	Rod = {
		name = "Captain Reel",
		role = "Rod & Bait",
		lines = {
			"Ahoy! A better rod casts farther, and farther out the fish get rarer.",
			"Out of bait? Fresh stock comes in on the timer, so check back often.",
			"Every legend started with a bamboo rod. What'll it be?",
		},
		choices = {
			{ label = "Show me rods", screen = "Shop", args = { tab = "Rods" }, style = "orange" },
			{ label = "Show me bait", screen = "Shop", args = { tab = "Bait" }, style = "teal" },
			BYE,
		},
	},
	Sell = {
		name = "Marina",
		role = "Fish Market",
		lines = {
			"Fresh catch? Big and Huge ones fetch a much better price!",
			"Keep the rare ones for your tank and sell me the rest!",
			"Ooh, let me see what's in that bag of yours.",
		},
		choices = {
			{
				label = "Sell all fish",
				screen = "Bag",
				args = { tab = "Fish", bulk = true },
				style = "green",
			},
			{ label = "Let me pick", screen = "Bag", args = { tab = "Fish" }, style = "teal" },
			BYE,
		},
	},
	Surf = {
		name = "Kai",
		role = "Surf Shack",
		lines = {
			"Hooked something big? Hop on a board and ride it in!",
			"A better board jumps the ramps out in the lanes for bigger bonuses.",
			"Surf's up! Want to see the boards?",
		},
		choices = {
			{ label = "Show me rides", screen = "Surf", style = "teal" },
			BYE,
		},
	},
	Gift = {
		name = "Pip",
		role = "Gift Hut",
		lines = {
			"Hi hi! Come by every day and the gifts get bigger.",
			"Got a code? I'll swap it for treats!",
			"Bounties done? Your chest is waiting!",
		},
		choices = {
			{ label = "Daily gift", screen = "Daily", style = "orange" },
			{ label = "Rewards and codes", screen = "Rewards", style = "purple" },
			BYE,
		},
	},
	Rebirth = {
		name = "Old Tom",
		role = "Lighthouse",
		lines = {
			"The light shows the way to bigger seas. Ready to start over, stronger?",
			"Rebirth keeps your tank and your Index, and every coin after that comes faster.",
		},
		choices = {
			{ label = "Rebirth", screen = "Rebirth", style = "gold" },
			BYE,
		},
	},
	Cave = {
		name = "Luma",
		role = "Crystal Cave",
		lines = {
			"The crystals hum today... shall we see what they give you?",
			"The sea spirits follow those who catch with care.",
		},
		choices = {
			{ label = "Draws", screen = "Draws", style = "purple" },
			{ label = "Spirits", screen = "Spirits", style = "teal" },
			BYE,
		},
	},
}

return table.freeze(Npcs)
