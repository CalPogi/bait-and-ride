--!strict
-- Shared type definitions. Types that cross the client/server boundary
-- (remote payloads, profile schema, game data) live here so both sides agree.

export type RarityId =
	"Common"
	| "Uncommon"
	| "Rare"
	| "Epic"
	| "Legendary"
	| "Mythic"
	| "Divine"
	| "Secret"

export type Rarity = {
	id: RarityId,
	order: number, -- 1 = Common
	color: Color3,
	minKm: number, -- water band where this rarity starts biting
	maxKm: number,
	baseValue: number, -- coins for an average-weight catch, before size and mutation
	tankIncome: number, -- coins per second in a tank, before multipliers
}

export type SizeId = "Small" | "Normal" | "Big" | "Huge" | "Colossal"

export type Size = {
	id: SizeId,
	chance: number, -- weight of this size in the roll (out of the sum of all chances)
	weightScale: NumberRange, -- where in the species kg range this size lands (0 = min, 1 = max)
	valueMult: number,
}

export type Species = {
	id: string, -- matches the icon name in assets/art/icons
	name: string,
	rarity: RarityId,
	zone: string,
	minKg: number,
	maxKg: number,
	update: number, -- 0 = base game, 1 = Frozen Fjord, 2 = Abyssal Trench
}

export type Rod = {
	id: string,
	name: string,
	reachKm: number,
	luck: number, -- additive, 0.05 = +5%
	price: number, -- coins, 0 = starter
	perk: string?,
	rarity: string?, -- limited gear only
	limited: boolean?, -- never sold for coins, kept on Rebirth
}

export type Bait = {
	id: string,
	name: string,
	luck: number,
	price: number, -- coins per single bait (the shop sells packs of 10)
	infinite: boolean?,
	perk: string?,
}

export type Ride = {
	id: string,
	name: string,
	rampMult: number,
	style: boolean?, -- a look only: pays like the best other board the player owns
	price: number,
	rarity: string?,
	limited: boolean?,
}

export type MutationId = "Wet" | "Electric" | "Shadow" | "Frozen" | "Gold" | "Blood" | "Celestial"

export type Weather = {
	id: string,
	name: string,
	event: boolean, -- rare scheduled server event vs normal rotation
	durationSec: number,
	mutation: MutationId?,
	mutationChance: number, -- chance per catch while this weather is active
	odds: { [RarityId]: number }?, -- multiplies the chance of a rarity (Data/Odds)
	fish: { string }?, -- the rare fish it can bring up
	effect: string,
}

-- One caught fish, in the Bag or in a tank.
export type FishItem = {
	uid: string,
	speciesId: string,
	sizeId: SizeId,
	weightKg: number,
	mutation: MutationId?,
}

export type IndexEntry = {
	count: number,
	bestKg: number,
}

export type Settings = {
	music: number, -- 0 to 1
	sounds: number, -- 0 to 1
	lowGraphics: boolean,
	shake: boolean, -- the camera shakes in the ride
}

export type PlayerProfile = {
	settings: Settings,
	version: number,
	coins: number,
	pearls: number, -- premium currency (replaced the unused gems)
	rebirths: number,
	rodId: string,
	baitId: string,
	rideId: string,
	ownedRods: { [string]: boolean },
	ownedRides: { [string]: boolean },
	bait: { [string]: number },
	passes: { [string]: boolean },
	bag: { FishItem },
	tank: { FishItem },
	tankSlots: number,
	tankBank: number, -- coins earned by the tank and not collected yet
	tankSettledAt: number, -- server time the bank was last brought up to date
	index: { [string]: IndexEntry },
	bestCastM: number,
	nextUid: number,
	heaviestKg: number,
	robuxSpent: number,
	receipts: { string }, -- PurchaseIds already handed out (server only, never sent to the client)
	daily: { streak: number, lastDay: number },
	bounties: { day: number, list: { Bounty }, chest: boolean },
	codes: { [string]: boolean },
	social: { [string]: boolean },
	boosts: { [string]: number }, -- boost id → server time it runs out
	pets: { [string]: boolean }, -- owned pet ids (Data/Pets)
	petsOut: { string }, -- the ones that come along
	freeEggs: { [string]: number }, -- egg id → eggs won and not hatched yet
	event: { start: number, points: number, claimed: number }, -- the weekend event it counts for; prizes taken
	styles: { [string]: boolean }, -- owned looks that change no numbers: rod skins and trails
	wears: { [string]: string }, -- slot ("rod", "trail") → the style worn there
	bought: { [string]: boolean }, -- one-time store items already bought
	drawPity: { [string]: number }, -- egg id → eggs since the last Epic or better
	seen: { [string]: boolean }, -- parts of a catch the player may skip, and "tutorial" once it is done
	onboarding: number?, -- last first-time step sent to analytics; -1 = played before tracking (server/Analytics)
}

-- Something the game hands out: daily rewards, bounties, codes, store products, draws.
export type Reward = {
	kind: "coins" | "bait" | "fish" | "boost" | "pearls" | "egg" | "rod" | "ride" | "style",
	id: string?, -- bait, fish species, boost, egg, rod, ride or style id
	amount: number, -- coins, bait count, pearls, or boost minutes
	label: string, -- what the UI shows, e.g. "500K", "×10", "Free Epic fish"
	icon: string,
}

export type Bounty = {
	kind: "catchRarity" | "catchSpecies" | "ramps",
	param: string?, -- rarity id or species id
	minKg: number?,
	target: number,
	progress: number,
	difficulty: "Easy" | "Medium" | "Hard",
	title: string,
	sub: string,
	icon: string,
	reward: Reward,
	claimed: boolean,
}

-- Fishing state the client sees (the server is the source of truth).
export type FishingPhase = "Idle" | "Charging" | "Waiting" | "Bite" | "Towing"

return nil
