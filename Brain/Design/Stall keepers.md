# Stall keepers

Every stall in the hub has a keeper standing **inside** it, behind the counter, whom you walk up to and talk to (user asks 2026-12-21: "every stall should have a npc that we can talk to", then "I want them inside every stall and u should use roblox model as base, also redesign the stalls so they can fit inside"). The keeper is the way into that stall's page: the stall spot keeps its `Spot:` tag for HUD teleports but has no prompt of its own.

| Keeper | Stall | Look (Roblox catalog items) | Choices |
|---|---|---|---|
| Captain Reel | Rod shop, inside the counter window | Classic Fisherman's Cap, Snow Beard, Blue Plaid Shirt, Jeans | Show me rods, Show me bait |
| Marina | Fish market, behind the middle ice table | Brunette Action Ponytail, Teal Shirt | Sell all fish, Let me pick |
| Kai | Surf shack, left bay of the counter | True Blue Hair, Epic Sunglasses, Kukui Nut Lei, Jean Shorts | Show me rides |
| Pip | Gift hut, behind the counter | Silly Birthday Cake Hat, Straight Blonde Hair | Daily gift, Rewards and codes |
| Old Tom | Kiosk beside the lighthouse | Navy Captain Hat, Snow Beard, navy torso | Rebirth |
| Luma | Kiosk in the crystal cave | Counterfeit Wizard's Hat, Purple and Teal Top | Draws, Spirits |

## Rules
- Keepers are Roblox R15 rigs (Players:CreateHumanoidModelFromDescription) dressed with Roblox-made catalog items, not our own models. The chibi Baku keepers were rejected ("wtf is this?").
- They stand inside the stall on a hidden step about a stud up, so they show from the waist up over the counter. Counters keep their middle clear; stock sits at the ends.
- Stalls without a counter of their own get a small kiosk (`KioskLight`, `KioskCave` in `lib-hub.js`).

## How it's built
- Looks and dialogue: `game/src/shared/Data/Npcs.luau` (`look` = skin/torso hex and catalog ids).
- Placement: the keeper loop in `tools/forge/layout.js` puts an `Npc` spot (floor point, yaw 0 = stall front).
- Studio: `build.luau` builds the rig at each `Npc` spot, anchors the root, gives the dynamic head a smile via FaceControls, tags the root `Npc` and the model `Keeper`.
- Client: `Controllers/WorldPrompts.luau` adds the Talk prompt, which `Controllers/PromptBubbles.luau` draws as a card in the speech bubble's style; `Controllers/Keepers.luau` plays Roblox's R15 idle (507766388) and a wave (507770239) when you talk; `Controllers/Dialogue.luau` is the speech bubble that floats beside the keeper's head: their line types out, the choices sit under it, and walking 20 studs away ends the talk (Kiel, 2026-12-26: "simple dialogue similar to grow a garden, a floating one beside the npc").

![[keeper-dialogue-2026-12-26.jpg]]

![[keeper2-rod.jpg]] ![[keeper2-sell.jpg]] ![[keeper2-gift.jpg]] ![[keeper2-lighthouse.jpg]] ![[keeper2-cave.jpg]]

Related: [[World map]], [[Design rules]]
