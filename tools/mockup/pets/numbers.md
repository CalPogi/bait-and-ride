# Pearls and pet eggs: simulation numbers (2026-12-31)

Script: `tools/pets/pearl_sim.luau` (copy of economy_sim; its default report is identical to the original). `lune run tools/pets/pearl_sim.luau study out.json` and `... pace 100 out.json`.

## 1. First 30 days, free, draft amounts

20 simulated players per kind. Egg results replay each player's month 500 times (20 players alone, one replay each, is in `singles20`).

| pearls from | typical | regular | fan | grinder |
|---|---|---|---|---|
| rare | 25.1 | 54.4 | 103.2 | 286.3 |
| epic | 16.2 | 39.3 | 71.2 | 213.4 |
| legendary | 4.3 | 11.3 | 31.8 | 100.5 |
| mythic | 0.5 | 2 | 3 | 19.5 |
| bounty | 30 | 60 | 90 | 90 |
| chest | 0 | 0 | 90 | 90 |
| streak | 40 | 40 | 40 | 40 |
| boss | 20.3 | 67 | 150 | 150 |
| rows | 45 | 50 | 51.5 | 58.5 |
| rebirth | 9.5 | 12 | 14.9 | 18.6 |
| total | 190.8 | 335.9 | 645.5 | 1066.8 |

|  | typical | regular | fan | grinder |
|---|---|---|---|---|
| pearls / 25 (no refunds) | 7.6 | 13.4 | 25.8 | 42.7 |
| free eggs | 8.2 | 9 | 10 | 11.2 |
| eggs opened, buying singles | 18.2 | 27.7 | 48.4 | 78 |
| eggs, saving for 10 at 225 | 9.7 | 20.6 | 44.7 | 80 |
| pets owned of 13 | 9.4 | 10.9 | 12.2 | 12.8 |
| has an Epic or better | 87% | 96% | 100% | 100% |
| has the Legendary | 42% | 56% | 76% | 89% |
| median day of first Epic+ | 11 | 7 | 4 | 2 |

## 2. Guarantee

| guarantee | share of runs that reach it | triggers per 1,000 eggs |
|---|---|---|
| Epic+ at 25 | 6.10% | 7.1 |
| Epic+ at 30 | 3.41% | 3.86 |
| Epic+ at 50 | 0.33% | 0.37 |
| Legendary at 60 | 16.6% | 5.93 |
| Legendary at 80 | 9.0% | 2.96 |
| Legendary at 100 | 4.9% | 1.54 |

Legendary rows are computed alone, ignoring the small effect of Epic-guarantee Legendaries.

Owning all 13 (100,000 collections, buying singles, refunds spent again):

| setup | mean eggs | median | 9 in 10 by | pearls needed from outside (mean) | saw Epic guarantee | saw Legendary guarantee |
|---|---|---|---|---|---|---|
| draft50 | 59.8 | 53 | 98 | 1073 | 1.9% | 0.0% |
| draft50_tenPackPrice | 59.8 | 53 | 98 | 924 | 1.9% | 0.0% |
| epic25 | 57.4 | 51 | 92 | 1029 | 30.8% | 0.0% |
| epic30 | 58.5 | 52 | 94 | 1048 | 18.2% | 0.0% |
| epic30_leg100 | 57.2 | 52 | 94 | 1027 | 17.6% | 4.4% |
| epic30_leg60 | 54.1 | 52 | 80 | 977 | 15.3% | 17.7% |
| epic30_leg80 | 56 | 52 | 80 | 1009 | 16.9% | 8.6% |
| epic50_leg100 | 58.3 | 53 | 98 | 1048 | 1.7% | 5.1% |
| epic50_leg60 | 55 | 53 | 82 | 992 | 1.1% | 19.5% |
| epic50_leg80 | 57 | 53 | 82 | 1027 | 1.5% | 9.7% |
| none | 60 | 53 | 98 | 1076 | 0.0% | 0.0% |

## 3. Mythic water, one in N bites (sunny)

| raw luck | felt | Epic | Legendary | Mythic | with felt cap 160: Epic / Leg / Mythic |
|---|---|---|---|---|---|
| +0% | +0% | 12.5 | 66.4 | 664.3 | 12.5 / 66.4 / 664.3 |
| +10% | +10% | 11.6 | 61.8 | 617.7 | 11.6 / 61.8 / 617.7 |
| +30% | +30% | 10.2 | 54.6 | 545.9 | 10.2 / 54.6 / 545.9 |
| +50% | +50% | 9.2 | 49.3 | 493.2 | 9.2 / 49.3 / 493.2 |
| +220% | +160% | 6.5 | 34.8 | 348.4 | 6.5 / 34.8 / 348.4 |
| +325% | +212.5% | 5.9 | 31.5 | 315.3 | 6.5 / 34.8 / 348.4 |

A felt cap of +160% equals today's full stack (raw +220%), so new luck sources would add nothing to a fully stacked player.

## 4. Fan pace (65 min a day), median day, 100 players (20 players in brackets)

| setup | rebirth 5 | all gear | mean rebirth 5 / all gear |
|---|---|---|---|
| base | 25 (25) | 29 (29) | 24.9 / 28.6 |
| friendLuck20Half | 24 (24) | 28 (27) | 24.3 / 27.9 |
| petLuck20 | 24 (23) | 28 (27) | 24.2 / 27.7 |
| petLuck20_friend | 24 (24) | 27 (27) | 23.8 / 27.4 |
| petSell20 | 25 (26) | 28 (29) | 24.6 / 28.2 |
| petTank15 | 24 (24) | 27 (28) | 24.0 / 27.5 |
| twoPetsTankLuck_friend | 22 (22) | 25 (26) | 22.2 / 25.5 |

Fan still ends near day 30: one pet or friend luck saves about 1 day; two pets plus friend luck saves 3 to 4 (day 22 rebirth 5, day 25 all gear).

## Recommended change

The draft is too generous: regular 27.7 eggs (target 10 to 15), fan 48.4 (target 20 to 30).

Use: catch chance 5% (same amounts), first boss win 2, chest 1 (as in the game now), Index row 5 (as in Pearls.md), no free egg at rebirth (keep 3 pearls). Keep bounty 1, day-7 10, refunds and 25 price.

| recommended | typical | regular | fan | grinder |
|---|---|---|---|---|
| pearls | 133.1 | 217.3 | 365.2 | 577.7 |
| eggs | 11 | 15.3 | 23.6 | 36.3 |
| pets of 13 | 7.3 | 8.8 | 10.4 | 11.7 |
| Epic+ share | 0.715 | 0.828 | 0.931 | 0.984 |
| Legendary share | 0.275 | 0.367 | 0.508 | 0.658 |
| median first Epic day | 17 | 14 | 8 | 7 |

If regular must be under 15: also cut day-7 pearls to 5 (regular 14.3, fan 22.4). Other variants are in `numbers.json` under `tuning`.

## Assumptions

- Every pearl goes to Reef Eggs; none to Draws, which also spend pearls. No bought pearls, codes, or first-Mythic bonus. The draft replaces the game's current chest pearl.
- Catch pearls only for landed bites, not the free streak fish. Free streak fish do count for the Fish Index.
- Daily play. Bounties always finished: typical 1, regular 2, fan and grinder 3 plus the chest. First boss win of a day: chance 1/7, 3/7, 1, 1 per day.
- Index row = all base species of one rarity. Eggs are opened the day they are earned; the 50th-egg counter includes free eggs.
- Pet perks do not change parts 1 to 3. In part 4 pet perks start on day 5; friend luck is on for the first half of each day's play.
- Economy sim limits still apply (no spirits, limited gear or store boosts; players fish the whole session), so real players will be slower.
- Note: today's original sim gives regular rebirth 5 on day 39 and all gear on day 44; Progression.md says 37 and 42. Fan matches (25, 29).
