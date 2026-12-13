# Pearls (premium currency), draft 2026-12-04

Replaces the unused **gems** field (rebirth "+3 gems"). The ocean theme fits better, and one premium currency is simpler. Coins stay the soft currency.

> Research pending: web search was rate-limited on 2026-12-04. Still to check: Roblox's developer-product and paid-random-item rules, and how Pet Sim 99 diamonds and Grow a Garden spend premium currency.

## Rules (from [[Design rules]])
- **Pearls are bought, never sold.** Players buy them with Robux (the Store's Pearls tab) or earn them. There is no way to sell pearls or trade them back into coins.
- **Fish and rarities are never sold**, for Robux or Pearls. Pearls buy *style, speed and convenience*, never a specific catch.
- Everything that affects progression can also be earned with coins or free Pearls.
- Paid random draws show their odds and are blocked where PolicyService restricts them (see [[Draws]], 2026-12-08).

## Earn free (so every player has some)
| Source | Amount |
|---|---|
| Rebirth | 3 / 5 / 8 … (replaces gems) |
| Daily streak Day 7 | 10 |
| Bounty chest | 1 |
| Index row complete | 5 |
| First Mythic catch | 10 |
| Codes (Discord / TikTok) | 5–15 |

## Buy with Robux (developer products, "Pearls" tab in the Store)
Handful 20 · Pouch 110 (+10%) · Chest 600 (+20%) · Treasure 1,300 (+30%). Prices TBD.

## Spend on
**Spirits** (see [[Spirits]]): 40 for a Common, 120 for an Uncommon. They're the first thing to build.

**Style (the main sink)**
- Rod skins (Coral glow, Neon, Pirate…)
- Ride skins and **splash trails** behind the tow
- Dock and plot decor: lanterns, flags, a hammock, a lighthouse lamp
- Aquarium themes: sand, kelp forest, sunken ship, glow cave
- Name-tag colours and the catch-pose emote

**Speed and convenience**
- Instant bait-shop restock (personal, once per restock)
- +Bag space steps (alongside the Bigger Bag pass)
- Tank auto-collect for 24 h (a taste of the pass)
- Reroll one daily bounty

**Boosts (timed, stackable caps)**
- 2× Luck 15 min, 2× Weight 15 min, Lucky Hour for the whole server (social, shows the buyer's name)

**Rebirth perks** (fills the "gem perks" gap)
- Permanent small perks bought with rebirth Pearls: +5% coins, +1 bait-stock pack, faster tow…

## UI
- HUD: a pearl icon + count beside coins (smaller, no box).
- Store: a **Pearls** tab (buy packs) and a **Pearl Shop** page (skins, decor, boosts).
- Pearl prices are shown in pearl-pink with the pearl icon, never confused with coins.

Related: [[Decisions]], [[Boardwalk UI kit]], [[Open questions]]
