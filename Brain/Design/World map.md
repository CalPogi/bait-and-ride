# World map

**Status: rejected 2026-12-17 (user: "I want something more better than the mock map").** The new target is the painting `concepts/map/targets/map-1.png`, waiting for approval. The sizes, tags and nine slots below still hold; the look and layout do not. Models: [[Painted 3D models]].

## What was wrong with the first version (boards 2.1 to 2.5)
- Every island was a flat disc at the same height.
- The sea was empty, though the ride is the game's hook.
- Cast distance decides rarity, but nothing in the world showed distance.
- The tank, which earns the coins and is the thing to show off, was hidden in a house.
- Spawn faced the leaderboards, with the rest of the hub behind the player.
- There was no place for Draws, Spirits, Daily, bounties, codes, weather, rebirth or the updates.

## The new version
1. **Nine slots, not eight.** Eight plots plus the **Party Pier** in the front slot, where up to eight players fish side by side. (2026-12-26: no fishing on the hub any more, see [[Decisions]].)
2. **A hub with height.** Plaza, then a hill with waterfalls, then the lighthouse on top, visible from anywhere at sea.
3. **Every screen has a place.** See the table below.
4. **Six waters you can see.** Each rarity band has its own landmark and a buoy line in its rarity colour.
5. **Ramps in every lane.** Landmarks sit between lanes, so the cast path stays clear. The giant bones are the exception: you ride through them.
6. **The tank stands outside** and is swapped for the bigger model at each of the six sizes. The house gets its own rise from the fourth tank size up.
7. **Fog wall at 9 km** with ice and purple spires showing above it, so players see the updates coming. New water opens behind it, farther out from the same islands (2026-12-27, [[Update plan]]): the fog moves out and a longer rod reaches it. No new island and no ferry trip; the ferry is scenery.

## Sizes
Scale: **1 km on the HUD = 100 studs.** A 9 km cast lands 900 studs out, so an 11 second Mythic tow runs at about 80 studs a second. Check the feel in Studio before building the far sea.

| Thing | Studs from the centre |
|---|---|
| Hub edge | 90 |
| Plot centres (sand about 58 by 62, [[Bigger islands]]) | 206 |
| End of every dock | 281 |
| Uncommon / Rare / Epic water starts | 360 / 510 / 660 |
| Legendary / Mythic water starts | 810 / 1,010 |
| Fog wall | 1,160 and out |

Slots are 40 degrees apart. Plot `i` is at `i x 40` degrees; the Party Pier is at 0 (front). All docks end at the same distance, so one set of rings fits every player. The rings count from the first docks: the lanes and their buoys stand 31 studs farther out since 2026-12-31.

## What to tag
| Place | Tag | Attributes |
|---|---|---|
| Each plot's teleport spot | `Plot` | `Index` = 1 to 8 |
| Open end of each island dock | `CastZone` | `Index` (only that plot's owner casts there) |
| Rod & Bait | `OpensScreen`, `Spot:Shop` | `Screen` = Shop |
| Fish Market | `OpensScreen`, `Spot:Sell` | `Screen` = Bag |
| Surf Shack | `OpensScreen` | `Screen` = Surf |
| Three leaderboards | `OpensScreen` | `Screen` = Leaderboards |
| Daily Gift (bounties too) | `OpensScreen` | `Screen` = Daily |
| Rewards + codes board | `OpensScreen` | `Screen` = Rewards |
| Spirit Spring | `OpensScreen` (two parts) | `Screen` = Draws, Spirits |
| Kiosk beside the lighthouse | `OpensScreen` | `Screen` = Rebirth |

Code to write: `Spot:Tank` goes to the first tagged part, so with eight plots it must go to the player's own. Nothing reads ramps, tank models, the Weather Bell or the ferry yet.

## Keeping it light on phones
- Landmarks are a handful of models reused nine times, streamed in by distance.
- The sea is one coloured surface, not terrain out to 1,200 studs.
- Saltwind Harbor kit (CC0) for docks, houses, boats and props: use LOD1 for anything far away. The harbour inn alone is 20,000 triangles up close.

The layout script behind the pictures is `concepts/map/map.html`.

Related: [[Bait & Ride]], [[What the game needs]], [[Draws]], [[Spirits]]
