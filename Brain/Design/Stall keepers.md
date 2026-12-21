# Stall keepers

Every stall in the hub has a chibi keeper you walk up to and talk to (user ask 2026-12-21: "every stall should have a npc that we can talk to"). The keeper is the way into that stall's page: the old floating prompt on the stall spot is gone, but the spot keeps its `Spot:` tag so the HUD travel buttons still teleport there.

| Keeper | Stall | Where they stand | Choices |
|---|---|---|---|
| Captain Reel | Rod shop | behind the counter, on a hidden step | Show me rods, Show me bait |
| Marina | Fish market | out front of the ice tables | Sell all fish, Let me pick |
| Kai | Surf shack | out front, right of the counter | Show me rides |
| Pip | Gift hut | out front of the gift counter | Daily gift, Rewards and codes |
| Old Tom | Lighthouse | beside the door | Rebirth |
| Luma | Crystal cave | among the crystals | Draws, Spirits |

Every list ends with "Bye!". Each keeper says one of a few random lines in a card above the buttons.

## How it's built
- Models: `tools/forge/lib-npc.js`, Baku script, ~6.2 studs tall (placed at 1.1x), facing the front. Clothes use the wood and sea trim sheets; skin is the plain-colour mesh (matte). Uploaded once as Model 115137375958439 (`keepers-2026-12-21.glb`).
- Placement: the keeper loop in `tools/forge/layout.js`; each also places an `Npc` spot with its key.
- Studio: `build.luau` turns an `Npc` spot into an invisible part tagged `Npc` with attribute `Npc = <key>`. Stall spots with `talk:true` are not tagged `OpensScreen`.
- Client: `Controllers/WorldPrompts.luau` gives each `Npc` part a "Talk" prompt (ObjectText = name). It opens the `Talk` screen (`Screens/Talk.luau`), which reads `shared/Data/Npcs.luau`: name, role, lines, and choices `{label, screen, args, style}`.
- To add a keeper: add the model to `lib-npc.js`, a row to the keeper loop, and an entry to `Npcs.luau`.

![[keeper-talk.jpg]]
![[keeper-rod.jpg]] ![[keeper-sell.jpg]] ![[keeper-gift.jpg]] ![[keeper-rebirth.jpg]]

Related: [[World map]], [[Painted 3D models]], [[Design rules]]
