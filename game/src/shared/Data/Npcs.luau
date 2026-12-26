--!strict
-- Stall keepers: who stands at each stall, what they say, and the choices they offer.
-- The map's Npc spots (tools/forge/layout.js) carry the key; Controllers/Dialogue reads this table.
-- `look` dresses a Roblox R15 rig (tools/forge/build.luau): skin and torso colours as hex, Roblox catalog item ids
-- for hat, hair, face accessory, neck, classic shirt and pants.

export type Choice = {
	label: string,
	screen: string?, -- opens this screen; none = say goodbye
	args: any?,
}

export type Look = {
	skin: string,
	torso: string?,
	hat: string?,
	hair: string?,
	faceAcc: string?,
	neck: string?,
	shirt: number?,
	pants: number?,
}

export type Npc = {
	name: string,
	look: Look,
	role: string,
	lines: { string }, -- one is picked each time you talk
	choices: { Choice },
}

local BYE: Choice = { label = "Bye!" }

local Npcs: { [string]: Npc } = {
	Rod = {
		name = "Captain Reel",
		look = {
			skin = "EAB892",
			hat = "125886373",
			faceAcc = "330294871",
			shirt = 398635081,
			pants = 129458426,
		},
		role = "Rod & Bait",
		lines = {
			"Ahoy! A better rod casts farther, and farther out the fish get rarer.",
			"Out of bait? Fresh stock comes in on the timer, so check back often.",
			"Every legend started with a bamboo rod. What'll it be?",
		},
		choices = {
			{ label = "Show me rods", screen = "Shop", args = { tab = "Rods" } },
			{ label = "Show me bait", screen = "Shop", args = { tab = "Bait" } },
			BYE,
		},
	},
	Sell = {
		name = "Marina",
		look = {
			skin = "F2C9A6",
			hair = "2042026822",
			shirt = 382537702,
			pants = 382537569,
		},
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
			},
			{ label = "Let me pick", screen = "Bag", args = { tab = "Fish" } },
			BYE,
		},
	},
	Surf = {
		name = "Kai",
		look = {
			skin = "A0694B",
			torso = "F28C28",
			hair = "451221329",
			faceAcc = "42847660",
			neck = "114542811",
			pants = 382537806,
		},
		role = "Surf Shack",
		lines = {
			"Hooked something big? Hop on a board and ride it in!",
			"A better board jumps the ramps out in the lanes for bigger bonuses.",
			"Surf's up! Want to see the boards?",
		},
		choices = {
			{ label = "Show me rides", screen = "Surf" },
			BYE,
		},
	},
	Gift = {
		name = "Pip",
		look = {
			skin = "FFD9B5",
			hat = "34247194",
			hair = "376526888",
			shirt = 398634295,
			pants = 144076760,
		},
		role = "Gift Hut",
		lines = {
			"Hi hi! Come by every day and the gifts get bigger.",
			"Got a code? I'll swap it for treats!",
			"Bounties done? Your chest is waiting!",
		},
		choices = {
			{ label = "Daily gift", screen = "Daily" },
			{ label = "Rewards and codes", screen = "Rewards" },
			BYE,
		},
	},
	Rebirth = {
		name = "Old Tom",
		look = {
			skin = "D9A47E",
			torso = "1F3A68",
			hat = "1098283",
			faceAcc = "330294871",
			pants = 382537569,
		},
		role = "Lighthouse",
		lines = {
			"The light shows the way to bigger seas. Ready to start over, stronger?",
			"Rebirth keeps your tank and your Index, and every coin after that comes faster.",
		},
		choices = {
			{ label = "Rebirth", screen = "Rebirth" },
			BYE,
		},
	},
	Cave = {
		name = "Luma",
		look = {
			skin = "F5E0D0",
			hat = "1743924583",
			shirt = 4047886060,
			pants = 382537569,
		},
		role = "Crystal Cave",
		lines = {
			"The crystals hum today... shall we see what they give you?",
			"The sea spirits follow those who catch with care.",
		},
		choices = {
			{ label = "Draws", screen = "Draws" },
			{ label = "Spirits", screen = "Spirits" },
			BYE,
		},
	},
}

return table.freeze(Npcs)
