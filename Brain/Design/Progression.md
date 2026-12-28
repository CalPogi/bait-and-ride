# Progression

How rare fish are, what things cost and how fast coins come in, set so one update lasts about a month. **Status 2026-12-28: in the Studio place since version 225, not published. Tested there on a throwaway save: 20,000 catches at two distances, the prices, one catch and one rebirth. How long a month takes is by simulation only.** Numbers are Claude's, for Kiel to change.

Kiel, 2026-12-27: "progression like how rare things are, how many can u make, etc. that will make the players play a month coz Im planning to make the updates monthly". Read as: rarity odds, coins earned, and how many fish and rebirths a player gets.

## The target
A player who gives the game about an hour a day finishes the main road (5 rebirths, every rod and ride, the Ocean dome) around day 30. That hour is the top 10% of Roblox players ([[Playtime and pacing]]), so most players will not run out, and very heavy players will.

| Player | Minutes a day | Rebirth 1 | Rebirth 3 | Rebirth 5 | All gear | Ocean dome | After 30 days |
|---|---|---|---|---|---|---|---|
| Typical | 17 | day 8 | day 24 | day 56 | after 60 | after 60 | 1,020 bites, 14 Legendary, 1 Mythic |
| Regular | 35 | day 5 | day 16 | day 37 | day 42 | day 47 | 2,060 bites, 31 Legendary, 2 Mythic |
| Fan | 65 | day 3 | day 9 | day 25 | day 29 | day 31 | 3,760 bites, 59 Legendary, 5 Mythic |
| Grinder | 180 | day 1 | day 4 | day 11 | day 12 | day 14 | 10,270 bites, 190 Legendary, 19 Mythic |
| Fan with the coin, VIP and luck passes | 65 | day 2 | day 5 | day 13 | day 16 | day 18 | 3,690 bites, 66 Legendary, 5 Mythic |

Half of the made-up players are there by that day. Before this change every kind of player had all of it by day 1 to 3.

## What was wrong
- One Legendary in the tank earned 150K a second, 540M an hour, more than the first rebirth cost.
- A cast into a water gave that water's own rarity 55% of the time or more. With the Storm Rod, half of all bites were Mythic.
- Every rebirth cost the same 500M while income kept growing.
- Fiberglass, Carbon and Trident stopped exactly on a border, so they opened no new water.
- Cheap bait cost far more than its luck was worth.

## How rare (`Data/Odds.luau`)
One bite in how many, before luck. The border of each water is in `Data/Rarities.luau`.

| Water | Rare | Epic | Legendary | Mythic |
|---|---|---|---|---|
| Common (0 km) | 111 | 1,000 | never | never |
| Uncommon (1 km) | 27 | 333 | never | never |
| Rare (2.5 km) | 7 | 100 | 2,500 | never |
| Epic (4 km) | 5 | 26 | 500 | 10,000 |
| Legendary (5.5 km) | 4 | 17 | 111 | 3,330 |
| Mythic (7.5 km) | 4 | 12 | 67 | 667 |

- **Luck multiplies these.** +25% luck makes Epic, Legendary and Mythic 1.25 times as likely, and Rare half as much more. Luck from every source adds up; what is over +100% counts half. Rebirth gives no luck.
- **Everything stacked** (best rod, Golden Lure, Bubble Wisp, Lucky Charm, 2x Luck boost: +220%) makes a Mythic 1 in 348 instead of 1 in 664, and a Legendary 1 in 35 instead of 1 in 66.
- Storm makes Epic 1.3 times as likely and Blood Moon Mythic twice, as their cards always said.
- An average player loses about 1 in 25 Legendary and Mythic catches in the two-part catch ([[Ride and catch]]). These are made-up players; check again once Kiel has played it.
- The waters of the first two updates are filled in and switch on with `Config.RELEASED_UPDATE`. They hold only their own fish, from Uncommon up: [[Update plan]].

## What a fish makes
| | Common | Uncommon | Rare | Epic | Legendary | Mythic |
|---|---|---|---|---|---|---|
| Sells for (unchanged) | 40K | 200K | 900K | 4M | 20M | 100M |
| In the tank, a second | 2 | 11 | 50 | 220 | 1,100 | 5,500 |

A fish earns its own price in the tank in about five hours. Over a month a fan's coins come 54% from the tank, 34% from ramps and coins on the ride, 12% from selling.

## What a ride pays
- **A ramp** pays 25% of what the fish sells for, times the ride's bonus and the combo (up to 3). **A coin on the water** pays 3%. Both are in `Config.luau`.
- They were 15% and 1%. The two-part catch has no ramps for Common and Uncommon, fewer for the rest, and about half the coins, and a catch takes longer. With the old shares a fan finished around day 36.

## Rebirth
- **Resets:** coins (also those waiting in the tank), rods, rides, bait and the fish in the Bag.
- **Keeps:** tank and its fish, Index, passes, Pearls, spirits, limited gear from Draws.
- **Gives:** +25% coins for good, 3 Pearls, the next tank to buy at 1, 3 and 5, and a second spirit slot at 3.
- The button asks for a second tap and says how many Bag fish are lost.
- The page used to promise a "Title" that did not exist; that card now shows the spirit slot.

## What things cost
- **Rebirth 1 to 5:** 500M, 1.5B, 4B, 10B, 25B coins and 30, 35, 40, 45, 50 species. After that each costs 2.5 times the last, with 55 species, and never stops.
- **Tanks:** 50K, 2M, 100M (Rebirth 1), 1B (Rebirth 3), 12B (Rebirth 5).
- **Rods:** Storm 2B and Leviathan 10B; the rest are as they were. Reach: Fiberglass 4.2 km, Carbon 5.7, Trident and Magma 7.7.
- **Rides:** Hydrofoil 100M; the rest are as they were.
- **Bait, one cast:** Bread 5K, Pellets 15K, Spinner 30K, Fly 100K, Crankbait 200K, Popper 400K, Chum 600K, Jig 800K, Golden Lure 2M. Their luck: +5, 10, 15, 20, 25, 35, 15, 40 and 60%. Each about pays for itself in the water a player is in when they can afford it, except the Golden Lure, which is for hunting Mythics.
- **Easy bounty:** any size but Small, about 1 in 20 casts in Common water (was about 1 in 60).

## Each monthly update
The road needs a next stretch, or grinders (done by day 14) and fans leave. For each update:
1. Release its fish and water (`RELEASED_UPDATE`), with one top fish so rare that few get it in the month.
2. Add a rod that reaches the new water, at about 4 times the last rod's price.
3. Add one more tank or ride goal behind the next two or three rebirths.
4. Run the simulation and keep "fan" near day 30.

New water lies farther out from the same islands and needs a longer rod. No new island. Month by month: [[Update plan]].

## Check it
`lune run tools/studio-tests/economy_sim.luau` plays 60 days with made-up players on the game's real files. Add `20 fan` for 20 players of one kind. It also fails if the rolls do not match the table. `lune run tools/studio-tests/rebirth_test.luau` does ten rebirths on the real server code, with saving and joining again, and checks the stacked luck.

The simulation leaves out limited gear, spirits and boosts from the store, and it assumes players fish all the time they are in, so real players will be slower. Watch real players in the first week and tune.

Related: [[Design rules]], [[Draws]], [[Pearls]], [[Decisions]]
