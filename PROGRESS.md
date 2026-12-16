# Bait & Ride: progress

Last updated 2026-12-17. Roblox fishing simulator: cast far for rarer fish, bait boosts luck, fish fill an aquarium for idle coins, and a hooked fish tows you on a ride over ramps.

The design source of truth is the Obsidian vault in `Brain/`. Start at `Brain/00 Home.md`. Decisions, with the reason for each, are in `Brain/Decisions.md`.

## Repo layout

| Folder | What |
|---|---|
| `game/` | Rojo project (Luau): `src/shared`, `src/server`, `src/client`. Run `wally install` to restore `Packages/`. Lint with `stylua src; selene src`. |
| `assets/art/icons/` | Item icons: fish, rods, bait, rides, spirits, boosts, Draws. Their Roblox ids are in `assets/art/icon-asset-ids.json`. |
| `assets/art/ui/layers/` | The UI pieces. `_mock-<screen>.png` are the approved mockups. |
| `assets/art/ui/layers-1024/`, `fx/` | Upload copies of the biggest pieces, and the light effects. Both made by `make-layers.ps1`. |
| `assets/art/sheets/` | Style reference sheets for making new art. New raw sheets can go in `gen/`; delete them once the pieces are cut. |
| `Brain/_attachments/` | Design boards: `page-ref-*.png` (screens) and `hud-ref-*.png` (HUD directions). |
| `concepts/` | Early studies (text), and `render/tools/cut-sheets.html`, which cuts icon sheets. |
| `tools/ui-match/` | Scripts that make, check and upload UI pieces (list below). |
| `tools/studio-tests/` | Push, screenshot and test scripts run in Studio over MCP. |

**Cleaned up on 2026-12-17:** raw generation sheets, board cut-outs, concept renders, check pictures, retired icons and one-off scripts. To get one back, restore it from commit `7294ea7`. The long per-screen mock notes were cut from this file in the same clean-up; the numbers live in each `mock-*.ps1`.

**Left out of the repo on purpose:** `assets/underwater-ui-pack/` (third-party, not ours to redistribute), `game/Packages/` (restore with Wally), local tool config and logs.

## Finished
- **Core loop:** cast, bite, catch, tow ride, aquarium idle coins, plots, 112-fish Index, rebirths.
- **14 screens:** Bag, Claim, Daily, Draws, Index, Leaderboards, Rebirth, Reveal, Rewards, Shop, Spirits, Store, Surf, Tank.
- **On their approved mockup art** (drawn from uploaded layers through `Ui/Canvas.luau`, each compared with its mockup in Studio): Bag, Claim, Daily, Index, Rebirth, Reveal, Rewards, Shop, Store, Surf, and the HUD with working red "!" alerts.
- **Approved mockups not in the game yet:** Tank and Leaderboards.
- **Data:** rods, bait and rides in `src/shared/Data/Gear.luau`; fish in `Fish.luau`; spirits in `Spirits.luau`.

## Left to do
- **Map:** tag parts along the water's edge with `CastZone`. Until then players can cast anywhere and always see the hook, never the hotbar.
- **Leaderboards:** merge the Top 100 pull request, then draw the screen from its mockup (`mock-leaderboards.ps1`).
- **Tank:** `Tank.luau` and `Rebirth.slotUnlocks` still use the old slots. Change them to the six growing tank sizes (`icons/tank-1-fishbowl` to `tank-6-dome`, see Decisions), swap the tank model on the plot, then draw the screen from its mockup (`mock-tank.ps1`).
- **No mockup yet:** Draws, Spirits, and the panels shown while casting and being towed.
- **Phones:** Roblox's movement stick slightly overlaps the Rebirth and Store buttons.
- **Missing art:** icons for the four pearl packs (all use `pearl.png`) and the rebirth perks in `Brain/Design/Pearls.md`.
- **Not set up yet:** Roblox group id (`Config.GROUP_ID`); Robux pass and product ids in `Store.luau` (all 0); world map plots, shop stalls and leaderboard boards (parts tagged `OpensScreen`); auto-collect pass; receipt de-duplication.
- **Open design questions** (`Brain/Open questions.md`): tutorial, Settings, Tide Pass, Fjord/Trench travel, economy sheet, offline-earnings cap, server size, mutation Index, Pearls research.

## Rules the user set (apply to all art work)
- **Regenerate, never cut or patch.** Every UI layer is its own ChatGPT generation, never cut out of a board.
- **Prove 1:1 before calling something a match.** Attach the board crop, compare at the same size, and only call it a match when shape, proportions, colour and detail all agree. List any deliberate deviation.
- **Keep the game's own fish and item icons.** Never regenerate fish, rods or bait for the UI; use `assets/art/icons/`.
- **Shops are buy-only.** Equipping happens in the Bag.
- **Mythic+ fish keep their designs**, redrawn in the house style.
- **Testing goes through the Roblox Studio MCP only.**
- **Don't add extra summary boards to the design canvas.**

## Prompts and methods

**The method that reaches 1:1** (details in `Brain/Workflow/Generating UI layers.md`):
1. Cut the board piece onto #FF00FF magenta by its outline. Use `piece-iso.ps1` for small pieces and `frame-iso.ps1` for whole panels.
2. Ask ChatGPT to edit that image in place.
3. If the colour is off, do a second edit that changes colour only.
4. Check the result fitted to the board piece's bounds: aspect within about 2% and IoU of 0.95 or more.

**A. In-place edit** (used for the sign, wave and panel)
> Edit the attached image. It is the exact `<piece>` from the design board, cut out on magenta. Keep its silhouette EXACTLY: same position on the canvas, same width, same HEIGHT, same ragged outline on all four sides, same `<ropes / rivets / details>` in the same places and sizes. Do not make it taller or shorter. Changes: (1) remove `<the text / icon>` and paint the same `<wood / fill>` in its place so it is EMPTY; (2) remove any stray scraps of background outside it; (3) smooth jagged pixel edges into crisp painted edges. Keep the colours and the dark brown outline exactly as they are. Background stays solid flat #FF00FF magenta. No shadow, no text.

**B. Colour-only pass**
> The shape is now perfect. Edit your last image and change ONLY the colours: keep every outline, edge, crack, knot, rivet and its position and size identical. Make it match the board: `<hex values sampled from the board>`. Background stays solid flat #FF00FF magenta.

If an edit drifts, reattach the best earlier version and say "Edit THIS attached image".

**Other prompt lists**
- `tools/ui-match/page-prompts.json`: the prompts used to generate the 10 Boardwalk page boards (shared prefix plus one per page).
- `Brain/Design/HUD reference prompts.md`: the prompts for the 3 HUD directions.

## Tools (`tools/ui-match/`)
- **Making pieces:** `grab.ps1` saves a ChatGPT download; `split-sheet.ps1` splits a magenta sheet into pieces; `cut-boxes.ps1` does it with hand-placed boxes (use it for round pieces); `magkey.ps1` and `key.ps1` remove the magenta.
- **Cutting board pieces:** `piece-iso.ps1` (small) and `frame-iso.ps1` (panels). Older methods: `cut2.ps1`, `mask.ps1`, `paper.ps1`.
- **Checks:** `refcheck2.ps1` (board vs piece vs overlay), `fitcheck.ps1` and `panelfit.ps1` (shape overlap), `register.ps1` (finds a piece on the board), `compare-sheet.ps1` and `regions.ps1` (close-ups), `grid.ps1`, `crop.ps1`.
- **Mockups:** `mock-<screen>.ps1` writes `_mock-<screen>.png` plus comparison pictures, which can be deleted after use. The HUD's is `mock-hud3.ps1`. Shared helpers are in `mock-lib.ps1`.
- **Into the game:** list the piece in `layer-paths.txt`, then `make-layers.ps1 -Prepare`, `upload.ps1`, and `make-layers.ps1 -Lua`. Steps are in `Brain/Workflow/Testing in Studio.md`.
- **Path note:** some of the older scripts were written for a temp folder, so check the paths at the top before reuse.
