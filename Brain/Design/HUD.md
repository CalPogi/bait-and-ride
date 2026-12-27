# HUD

## Current layout (built, 2026-11-30)
- **Top centre:** travel bar: Shop, Tank, Sell, Surf. Big gradient pills, each with an illustrated icon.
- **Top left:** menu tiles, 2 wide (Index, Daily, Rewards, Rebirth, Store). White squares with illustrated icons and labels.
- **Top right:** weather + bait-stock card.
- **Bottom centre:** coins (big, gold, outlined) with tank income under them, then a 9-slot hotbar (rod, bait, then catches) and a Bag button. Since 2026-12-27 there is no wood behind them: every slot and the Bag is its own see-through cream card with a dark outline, like the Run button. The rod in hand and the equipped bait are solid cream with an orange edge.
- **Bottom right:** a big orange Cast button.
- Code: `game/src/client/Controllers/Hud.luau`; sizes come from `Theme.T` / `Theme.S`.

## User verdict (2026-12-04)
"still not satisfied with the hud, it feels ai-ish". Research first, generate references in Codex, and think about motion.

## Why it may read as AI-made (my critique)
- **Everything is shouting.** Every button is a glossy illustrated sticker in a thick dark outline at the same visual weight. Nothing is quiet, so there's no hierarchy.
- **Sticker icons on chrome.** Generated illustrations suit items and fish. On navigation buttons they look like stock AI asset packs.
- **Uniform outlines and radii.** The same 3 px navy stroke and round corners on everything is a template look.
- **No identity motif.** Nothing says *fishing / sea / surf* in the shapes themselves (no rope, buoy, wood, wave or tackle-box language); it could be any simulator.
- **Static.** No idle motion, no feedback, nothing reacts. Hit games feel alive. See [[UI motion]].
- **Too much at once.** Top bar, menu, status card, coins, hotbar and Cast are all visible while idle. Hit HUDs show far less (Grow a Garden: three small text buttons up top, money and a hotbar).

## Direction for the redesign (draft, from [[HUD references]])
- **The world is the screen.** Idle HUD covers much less area and hugs the edges.
- **One loud thing: Cast.** Everything else is quieter: smaller, flatter, fewer outlines.
- **Numbers float.** Coins become an icon + big outlined number with no pill; income is a small line under it.
- **Menu = loose icons with badges,** not white tiles in a grid. Sized by importance.
- **Status on demand.** A small weather icon + restock timer; tap to expand the bait-stock card.
- **One material with a fishing identity,** used only on a few key pieces. Candidates:
  1. Boardwalk: weathered wood plank + rope + brass.
  2. Buoy: red/white rings, a rope border, sea-glass teal.
  3. Tackle box: hinged green plastic, latches, lure compartments (good for the hotbar).
- **Travel buttons:** smaller, maybe one "Go" button that opens a compact destination picker, or flat signposts.
- **Hotbar:** keep the numbered slots (user decision), but make them thinner with lighter frames; the selected slot lifts.
- **Motion is part of the design.** See [[UI motion]].

## Reference generation
Generate 3 directions as full 16:9 HUD mockups over a gameplay scene, one per material. Prompts: [[HUD reference prompts]]. Pick one, then iterate. Store images in `_attachments/` and link them here.
- 2026-12-04: Codex isn't installed and is a coding agent, so the user chose ChatGPT in Brave. Generated in three fresh chats on the user's account.

### Round 1 results (2026-12-04)
| | Image | Read |
|---|---|---|
| A Boardwalk | ![[hud-ref-a-boardwalk.png]] | Strong identity: travel buttons are wooden signs hanging on rope. But the wood hotbar and the wood + red CAST are heavy and detailed, so it's busy again. |
| B Buoy | ![[hud-ref-b-buoy.png]] | **Cleanest hierarchy.** The life-ring CAST reads instantly and is on theme; travel buttons are rope tags; red-and-white bobbers make clever notification badges; the world dominates. Rope repeats on almost everything. |
| C Tackle box | ![[hud-ref-c-tacklebox.png]] | The most "fishing" metaphor. The reel-crank CAST is great for motion (the crank spins while charging). The green tray hotbar and lure chain are big and toy-like, and they cover a lot of the screen. |

**My pick:** B as the base, plus C's idea as motion: the life ring spins and the rope tightens while charging.

**User's pick (2026-12-04): A Boardwalk.** "love this but different cast and dont name it cast, it's kinda confusing and use the right icon". So:
- **Replaced 2026-12-26:** there is no cast button any more, only a line of text at the bottom of the screen (see [[Decisions]]). The two points below are history.
- The cast button has **no text label**; it's an icon-only button.
- It uses the game's own cast icon (the hook, `assets/art/icons/ui-cast.png`), not a fish.
- It keeps the boardwalk material (wood ring, rope, brass rivets) but needs a new shape.
- The look applies to **all pages** ("consider all pages"): panels, ribbons, tabs, cards, buttons, popups.

### Round 2 (2026-12-04)
The cast button was redone with our hook icon and no label (`hud-ref-a2-boardwalk.png`). Page references for Shop, Bag and the catch popup came out in the same style. The full kit is in [[Boardwalk UI kit]].
**Caveat:** these are paintings. In Roblox the pieces need to be flatter, simpler shapes (fewer rope fibres and textures), or the result reads as AI art again.

Related: [[HUD references]], [[AI-look tells]], [[UI motion]], [[Design rules]]
