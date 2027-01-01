# Update plan

Two years of monthly updates from a first release in the first week of February 2027. **Status 2026-12-27: a proposal for Kiel to look at.** Kiel chose the start, the monthly rhythm, Frozen Fjord and Abyssal Trench first, and no new islands. Every other theme, date and number is Claude's idea.

Kiel, 2026-12-27: "if this game is being released in first week of February, then make a year plan or 2", and on a new island for the updates: "I don't think we need another island for that, similar to throw a food bro".

## The rule: farther, not elsewhere
- New water lies **farther out from the same eight islands**. A longer rod reaches it. No new island, no ferry trip, no second map.
- This is how Throw Food For Animals does it: you throw from one spot, and where the food lands decides the area, from 5 studs out to more than 6,000 ([source](https://axeetech.com/?p=120541)).
- **Each new water has its own fish, from Uncommon to Mythic, and one top fish above them:** a Divine in the Fjord, a Secret in the Trench, one or the other in later waters. No new Commons, and no fish from other waters bite there.
- The next water is always visible past the last buoy line, closed by fog, so players see what is coming.

## The rhythm
- **Big update:** new water, a rod, new fish, a next goal. A **small update** between them: one event or one new thing to do, mostly from what the game already has. Roblox advises keeping regular updates under about three weeks of work, because adding new systems every time can't be kept up ([source](https://create.roblox.com/docs/production/game-design/content-updates)).
- Updates go out on the first Saturday of the month. The dates are targets.
- Every update, small ones too, gives a player with an hour a day about 30 days to do ([[Progression]]).
- Event fish come back the next year, so nobody misses one for good.
- Fish and rarities are never sold ([[Design rules]]).

## Year 1
| Date | Update | Size | What is new | What keeps players for the month |
|---|---|---|---|---|
| 6 Feb 2027 | **First release** | | 66 fish, six waters to 9 km | 5 rebirths, all gear, the Ocean dome |
| 6 Mar | **1. Frozen Fjord** | Big | Water 9 to 10 km, 24 fish, the first Divine (Aurora Leviathan), a rod to 10 km | The new rod, the Divine, Rebirth 6 |
| 3 Apr | **2. Abyssal Trench** | Big | Water 10 to 12 km, 24 fish, the first Secret (Void Fish), a rod to 12 km | The new rod, the Secret, a seventh tank |
| 1 May | **3. Friends** | Small | Visit and like tanks, friend boost, a message to the server for a rare catch | Tank likes board, Index row rewards in Pearls |
| 5 Jun | **4. Summer Splash** | Small | Beach look, 6 summer fish, a ramp challenge | All 6 fish, the month's ramp record |
| 3 Jul | **5. Sunken City** | Big | Water 12 to 14 km among ruins, 14 fish, a rod | The new rod, one new Secret, the next rebirths |
| 7 Aug | **6. Shiny fish** | Small | Shiny versions of fish, a page for the weather mutations | A second Index to fill |
| 4 Sep | **7. Ember Sea** | Big | Hot water 14 to 16 km, 14 fish, a rod | The new rod, a new Mythic and Secret |
| 2 Oct | **8. Ghost Tide** | Small | Halloween: night sea, a ghost ship obstacle, 6 ghost fish | All 6 fish, a ghost board to earn |
| 6 Nov | **9. Fish mastery** | Small | Catch a kind many times for a badge and a small bonus | 100+ kinds to master |
| 4 Dec | **10. Winter Lights** | Small | Snow on the islands, 6 winter fish, a gift each day | All 6 fish, the gift calendar |
| 1 Jan 2028 | **11. Aurora Sea** | Big | Glowing water 16 to 18 km, 14 fish, a rod | The new rod, a second Divine |
| 5 Feb | **12. First birthday** | Small | Party on the hub, a birthday fish, last year's best moments | Birthday goals for the whole server |

## Year 2 (looser on purpose)
Decide each one about three months ahead, from what players did in year 1.

| Months of 2028 | Big (new water) | Small |
|---|---|---|
| Mar, Apr, May | **Coral Kingdom**, 18 to 20 km (April) | Boat parade; a server-wide giant fish to fight together |
| Jun, Jul, Aug | **Storm Belt**, 20 to 22 km (July) | Summer Splash returns with new fish; new ride tricks |
| Sep, Oct, Nov | **Moon Tide**, 22 to 24 km (September) | Ghost Tide returns; trading, if it can be made safe from scams |
| Dec, Jan, Feb 2029 | **Star Sea**, 24 to 26 km (January) | Winter Lights returns; second birthday |

## Fish in the first two updates
| | Uncommon | Rare | Epic | Legendary | Mythic | Top |
|---|---|---|---|---|---|---|
| Frozen Fjord (24) | 13 | 4 | 3 | 2 | 1 | 1 Divine |
| One in how many bites, no luck | 1.7 | 3.6 | 11 | 37 | 400 | 3,333 |
| Abyssal Trench (24) | 13 | 4 | 3 | 2 | 1 | 1 Secret |
| One in how many bites, no luck | 1.8 | 3.3 | 9 | 29 | 250 | 10,000 |

Seven fish in each were drawn as Commons. They are Uncommon now, so no art is lost. If 13 is too many, rate the best-looking ones up to Rare, as Kiel did for the base game:
- **Fjord:** Polar Cod, Arctic Char, Capelin, Silver Herring, Ice Goby, Snow Sculpin, Lumpsucker.
- **Trench:** Hatchetfish, Bristlemouth, Snailfish, Rattail, Cusk Eel, Spookfish, Lanternshark.

## What it takes to make
- **Fjord and Trench:** 48 fish have icons and numbers but no 3D model. Two sets of 24 are the most work in the whole plan, so they must start in January and February.
- **Later big updates:** 14 fish each, with icon, model and Kiel's approval. Small updates: up to 6.
- Each upload to Roblox still needs Kiel's yes.
- **If a month slips,** swap in a small update. Do not ship a half-made water.

## Needed in the code before 6 March
1. Done 2026-12-27: the water a cast lands in decides which fish bite (`Catch.water`, `Data/Odds.luau`). Switched off until `Config.RELEASED_UPDATE` is 1. Check: `lune run tools/studio-tests/waters_test.luau`.
2. The two new rods in `Data/Gear.luau`: past 9 km for the Fjord, past 10 km for the Trench.
3. Buoy lines, look and landmarks past 9 km, and the fog moved out to the next closed water.
4. Later waters (from Sunken City) come after the last rarity. Water and rarity are one list today (`Data/Rarities.luau`, `Data/Odds.luau`) and must be split by July.
5. The Index has room for three tabs; it needs a list by July.
6. Run the simulation for each update before setting its prices. None of the update prices are set yet.

## Depends on
- The game being ready for 6 February: [[What the game needs]].
- Real numbers. If players finish in two weeks or stop at day 3, the next update should fix that before it adds water.

Related: [[Progression]], [[World map]], [[Fish models]], [[Decisions]]
