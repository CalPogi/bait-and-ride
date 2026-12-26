# Bait & Ride

Roblox fishing simulator. Cast far → rarer fish. Bait boosts luck. Fish go in an aquarium for idle coins. The hooked fish tows you on a ride (surfboard etc.) over ramps for bonus coins. Plots per player, a 112-fish Index, rebirths.

## Where things live
| What | Where |
|---|---|
| Rojo project (code) | `game/` (src/shared, src/server, src/client) |
| Generated art | `assets/art/` (icons, ui, sheets); asset ids in `assets/art/icon-asset-ids.json` |
| Early studies | `concepts/` |
| Design canvas | https://claude.ai/artifact/1YmpfBMHSMyYhpsT4GqkBQ (52 boards, 6 sections; how to refresh it: [[Updating the design board]]) |
| Roblox place | "Bait & Ride", placeId 123585525999986, universe 10779789088 |

## Status (2026-12-04)
- Core loop, HUD and all 14 screens are built and tested over MCP.
- Screens were re-checked pixel by pixel on 2026-11-30.
- The user isn't happy with the HUD: it "feels AI-ish". See [[HUD]].
- The next focus is HUD redesign plus UI motion. See [[UI motion]].

## Not set up yet
- Roblox group id (`Config.GROUP_ID`), Robux pass and product ids (`Store.luau`, all 0)
- World map: plots, shop stalls, leaderboard boards (parts tagged `OpensScreen`)
- Auto-collect pass behaviour; receipt de-duplication in ProcessReceipt

Related: [[Design rules]], [[Decisions]]
