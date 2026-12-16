# Bait & Ride: progress

Last updated 2026-12-13. Roblox fishing simulator: cast far for rarer fish, bait boosts luck, fish fill an aquarium for idle coins, and a hooked fish tows you on a ride over ramps.

The design source of truth is the Obsidian vault in `Brain/`. Start at `Brain/00 Home.md`. Decisions, with the reason for each, are in `Brain/Decisions.md`.

## Repo layout

| Folder | What |
|---|---|
| `game/` | Rojo project (Luau): `src/shared`, `src/server`, `src/client`. Run `wally install` to restore `Packages/`. Lint with `stylua src; selene src`. |
| `assets/art/icons/` | Game item icons: fish, rods, bait, rides, spirits, boosts, Draws, HUD icons. `_retired/` holds old versions. |
| `assets/art/ui/` | UI art. `ui/layers/` holds the regenerated Boardwalk UI layers; files starting with `_` are checks and mocks, not game art. |
| `assets/art/sheets/` | Generation sheets. `gen/` has the raw ChatGPT outputs; `board-cuts/` has board pieces cut onto magenta, used as references for regeneration. |
| `assets/art/icon-asset-ids.json` | Roblox asset ids for uploaded icons. |
| `Brain/_attachments/` | Design boards: `page-ref-*.png` (12 screens) and `hud-ref-*.png` (HUD directions). |
| `concepts/` | HTML render kit (`render/`), its renders (`render/out/`) and review sheets (`checks/`). |
| `tools/ui-match/` | PowerShell tools for regenerating and checking layers against the boards (list below), plus `page-prompts.json`. |
| `tools/studio-tests/` | Small Luau scripts run in Studio over MCP. |

**Left out on purpose:**
- `assets/underwater-ui-pack/`: a third-party pack (40 MB), not ours to redistribute.
- `game/Packages/`: restore it with Wally.
- Local tool config, logs, and about 120 MB of throwaway measurement crops.

## Finished

**Game (code in `game/`, tested over the Roblox Studio MCP)**
- Core loop: cast, bite, catch, tow ride, aquarium idle coins, plots, 112-fish Index, rebirths.
- **10 screens rebuilt from the approved mocks (2026-12-17):** Claim, Shop, Surf, Store, Bag, Index, Rebirth, Daily, Rewards, Reveal. They draw the mocks' own uploaded layers through `Ui/Canvas.luau`, and each was compared with its mock in Studio. The HUD uses its mock's art too, and its red "!" alerts work (checked on desktop and on a simulated iPhone 17 Pro). Still on the older art: Tank, Leaderboards, Draws, Spirits, and the panels shown while casting and towing.
- The map needs parts tagged `CastZone` along the water's edge before the hook/hotbar swap takes effect.
- 14 screens built: Bag, Claim, Daily, Draws, Index, Leaderboards, Rebirth, Reveal, Rewards, Shop, Spirits, Store, Surf, Tank.
- Data: rods, bait and rides in `src/shared/Data/Gear.luau`; fish in `Fish.luau`; spirits in `Spirits.luau`.

**Art**
- Chibi sticker style for all icons; 34 off-style Mythic+ icons were redrawn (`Brain/Design/Off-style assets.md`).
- 7 spirits: `assets/art/icons/spirit-*.png`. Design in `Brain/Design/Spirits.md`.
- Pearls, the premium currency: `assets/art/ui/pearl.png`. Design in `Brain/Design/Pearls.md`.
- Draws (Pearl banners): `bw-ico-draws*.png`. Design in `Brain/Design/Draws.md`.
- Boost and perk icons: `boost-luck.png`, `boost-weight.png`, `bw-ico-boost.png`, `pass-lucky-charm.png`, `ui-rebirth-gem.png`.
- The Boardwalk UI kit was chosen as the look for the HUD and every page (`Brain/Design/Boardwalk UI kit.md`). There are design boards for 12 screens and the HUD.

**Boardwalk HUD: approved**
- Rebuilt from regenerated layers (`assets/art/ui/layers/hud-*.png`). The user approved it.
- Mock: `assets/art/ui/layers/_mock-hud.png`, built by `tools/ui-match/mock-hud3.ps1`.
- Deliberate deviations the user asked for:
  - nav signs are bigger (240x100), with icon and word centred together
  - item icons stay the game's own

**Shop screen layers matched 1:1 to `Brain/_attachments/page-ref-shop.png`**

| Layer | Proportions vs board | Shape overlap (IoU) | Notes |
|---|---|---|---|
| `shop-panel.png` (frame + floor, one layer) | +1.2% | 0.971 | Colour within about 7 levels |
| `title-sign.png` (empty, with rope knots) | 0% | 0.975 | |
| `title-wave.png` | +2% | 0.957 | |
| `wallet-plank.png` | 2% | | |
| `card-empty-glyph.png` | 1% | | |

Check sheets: `ui/layers/_refcheck-shop.png` and `ui/layers/_compare-shop-panel.png`.

## Store screen: approved (2026-12-13)

**Board:** `Brain/_attachments/page-ref-store.png`. The Store has **four tabs** (Passes, Boosts, Coins, Pearls), because pearls are bought with Robux but never sold (see Decisions).

**Reused from the Shop:** shop-panel, title-sign (drawn at 85% so the tabs fit under it), title-wave, close-button, tab-teal and tab-wood (246×80, 14 px apart), card-paper, rib-common/uncommon/rare/epic/legendary, tip-plank.

**New layers, regenerated in ChatGPT and installed in `assets/art/ui/layers/`:**
- vip-card, card-mythic: from `sheets/board-cuts/storeA-src.png`, raw `sheets/gen/storeA-gen1.png`. vip-card is about 7% narrower than the board (aspect 0.567 against 0.612); a plain frame, so it is drawn at the board's size.
- vip-banner, gamepass-plank, pill-green-rivet, rib-mythic (replaces the old hot-pink one, now in `icons/_retired/store-layers-pass1/`), pin-best, pin-one: from `storeB-src.png`, raw `storeB-gen1.png`.
- The board cuts are in `sheets/board-cuts/store-pieces/`.

**Measured on the board (1672×941):**
- cards: columns at x 587 / 885 / 1183, 282 wide with 16 px gaps. Rows: the board's are uneven (row 1 is y 234–514, row 2 about 524–815). The mock uses an even grid: 282×286 cards at y 235 / 529, 8 px between rows, so the two rows span the hero card exactly (as the Shop uses an even grid)
- ribbons span the full card width, 37 tall; draw them with `DrawCapped` so the rivets keep their shape
- pills 209×46 (outline), 218 below the card top, price text 33 (the Shop's are 201×45 at the same offset)
- hero card x 214–571 (357 wide), y 235–815
- tabs row at y 141; the sign plank bottom must stay at or above y 136

**Mock (2026-12-13):** `tools/ui-match/mock-store.ps1` builds the Passes tab from the layers and `Store.luau` data. Outputs: `ui/layers/_mock-store.png`, `_mock-store-vs-board.png`, `_mock-store-blend.png`.

**Checked against the board (2026-12-13, measured, then a 50/50 blend):**
- Matched: row 1 ribbons (y 234 vs 236), card columns, hero card, card titles and pill rows in row 1, tip plank.
- Fixed in the script: row 2 sat 8 px low (ribbon rivets doubled in the blend) and the pills were too small (190×43 against the board's 209×46, so their rivets doubled). Now 282×286 cards with an 8 px row gap and 209×46 pills. Check sheet: `ui/layers/_mock-store-grid-check.png` (card layers only, before and after, blended with the board).
- **The committed `_mock-store*.png` files are from before this fix.** The script needs Windows (System.Drawing and the FredokaOne font from the Roblox install), so they were not rebuilt.
- Deliberate deviations: four tabs (the board has three); title sign at 85%; the game's own pass icons and descriptions from `Store.luau`; card text uses the Shop's ink (#3e2e26 / #4a3a32), which is lighter than this board's near-black brown (about #1e0804); the Epic card stays plain paper (the board tints it lavender).

**Other tabs (2026-12-13, script only, not rendered yet):** `mock-store.ps1 -Tab Boosts|Coins|Pearls` (or `-All`) builds them from `Store.luau`: no hero card, one row of the same 282×286 cards, centred at x 830 and in the grid area (y 382), as the game's `Screens/Store.luau` centres short tabs. Boosts 3 cards, Coins 2, Pearls 4. Pearls cards use the corner pin for "POPULAR" and "BEST VALUE". Outputs `_mock-store-<tab>.png`. Layout preview from the layers only (no text): `ui/layers/_mock-store-tabs-layout.png`. The board draws Passes only, so these have nothing to match 1:1.
- Gaps: all four Pearls cards share the one `pearl.png` icon (no pack art for handful, pouch, chest or treasure); the single row leaves the lower half of the panel empty.

**Next:**
1. ~~Render on Windows~~ Done 2026-12-13. All four tabs are rendered; the overview is `ui/layers/_mock-store-all-tabs.png`.
   - The Passes tab measured against the board: row 1 pills, names, descriptions and the hero text are within 0–2 px. Row 2 pills sit 3–6 px above the board's, because the board's rows are uneven; the even grid is kept.
   - One-line pin text ("POPULAR") now shrinks to fit the pin.
2. ~~Ask about short tabs~~ The user chose one centred row (2026-12-13). The user approved the whole Store mock ("Approved", 2026-12-13).
3. If they want it, generate pack icons for the four pearl packs in the house style.

## Shop mock: approved (2026-12-13)

**Status:** the user approved the pass-2 layers as they are ("looks fine to me"). They are now the live layers in `assets/art/ui/layers/`; the old versions are in `assets/art/icons/_retired/shop-layers-pass1/`. The Shop mock is rebuilt by `tools/ui-match/mock-shop.ps1`: one-layer panel, FredokaOne, game data from `Gear.luau` plus Catalog TIERS9, and repo-relative paths. Outputs: `ui/layers/_mock-shop.png`, `_mock-shop-vs-board.png` and `_mock-shop-blend.png` (a 50/50 blend; shapes show no doubled outlines). Placement comes from `register.ps1` where it agreed with the board grid. The tip plank and rod card scored under 0.3, so they are placed from the grid.

**Approved:** after spacing fixes, the user said "Looks right" (2026-12-13).
- The card grid is even: 244×276 cards with 8 px gaps.
- The empty card is the same size as the rod cards.
- Both tabs are the same size, 246×80 at y 166, clear of the title sign.
- Icon-and-text pairs are centred as one unit: title, wallet, tabs and pills.

The rules are in `Brain/Workflow/Generating UI layers.md` (Shop mock spacing) and `Brain/Decisions.md`.

**Next:** repeat the process for the next screen (see Left to do), or build the Shop in React-Lua from these numbers.

### History of this step

**Update 2026-12-13 (pass 2, done on the second computer):** all 13 pieces below were regenerated from `shopA-src.png` / `shopB-src.png` with prompt C plus fix edits. The candidates are in `assets/art/ui/layers/_candidates-shop/`; the review sheet is `ui/layers/_review-shop-pass2.png`. They are **not yet copied over the live layers**.
- **Shape:** every piece matches its board piece within about 1–3% in width and height. (tip-plank is about 3% taller.) The source cuts include floor scraps (under the pills and ribbons, and above the Bait tab), so measure with mid-row widths and mid-column heights, not bounding boxes. The Bait tab's top is flat on the board; the step in `shopA-src.png` is floor.
- **Colour** (median fill against the board cut):
  - within about 9 levels: tab-wood, pill-owned, pill-grey, tip-plank, rib-common, rib-uncommon, rib-legendary, card-empty
  - **still off:** tab-teal (+12 G, +18 B), pill-green (−22 B), rib-rare and rib-epic (about 10–14), card-paper (warmer than the board)
- ChatGPT colour-only edits overshoot in a new direction each pass; hex values alone don't converge. Attaching the board cut as a colour reference got closest (pass 4).
- Raw sheets: `sheets/gen/shopA-gen1..4.png`, `shopB-gen1-*.png`, `shopB-gen2.png`. Splits: `sheets/gen/shop*-split*/`.

The original note follows. The mock couldn't be built yet: the remaining older Shop layers failed registration against the board, scoring below 0.5 where a good match is about 0.75. They must be regenerated first:
- `tab-teal`, `tab-wood`
- `pill-owned`, `pill-green`, `pill-grey`
- `tip-plank`
- `rib-common`, `rib-uncommon`, `rib-rare`, `rib-epic`, `rib-legendary`
- `card-paper`, `card-empty`

`close-button.png` registers well (0.75) but still needs its full check.

Board boxes measured with `tools/ui-match/piece-iso.ps1 -DarkT 320 -FillT 330 -Win 14 -Pct 0.08`, in board pixels on the 1672x941 board:

| Piece | x, y | w x h |
|---|---|---|
| tab-teal | 224, 146 | 260x92 |
| tab-wood | 495, 158 | 234x82 |
| pill (owned/green) | 216, 467 / 476, 467 | 230x63 |
| pill-grey | 216, 750 | 229x64 |
| tip-plank | 281, 828 | 1107x68 |
| ribbons | x 204 / 465 / 721 / 969 / 1220, y 254 | about 250x52 |
| card (with ribbon) | 204, 254 | 251x286 |
| "more rods" card | 1218, 541 | 254x280 |
| shop-panel | 131, 80 | 1399x844 |
| title-sign (with knots) | 575, 3 | 509x170 |
| title-wave | 739, 124 | 210x28 |
| wallet-plank | 1097, 152 | 328x83 |
| empty glyph | 1289, 582 | 117x67 |

**Next steps (done 2026-12-13)**
1. Send `assets/art/sheets/board-cuts/shopA-src.png` (tip plank, both tabs, three pills) and `shopB-src.png` (five ribbons, rod card, "more rods" card) to ChatGPT, using prompt C below.
2. Split and key the results (`split-sheet.ps1`). Fit each one to its board box and check it with `fitcheck.ps1`, `panelfit.ps1` and `refcheck2.ps1`. Regenerate any piece that misses.
3. Rebuild the Shop mock at 1672x941. Rewrite `tools/ui-match/mock-shop.ps1`, which still uses the old orange border:
   - FredokaOne text
   - the game's own rod data from `Gear.luau`, in the board's card format
   - tip text: "Buy here, equip from your Bag…" (the Shop is buy-only)
   - the anchor coin, the `bait-shrimp.png` tab icon and `check.png` in the Owned pill
4. Compare the mock to the board with zoomed close-ups and send it to the user.

## Left to do
- **Bag approved (2026-12-14):** `tools/ui-match/mock-bag.ps1` writes `ui/layers/_mock-bag.png`, `-vs-board` and `-blend`.
  - It draws the Shop panel (the user's choice) with the new layers: `fish-card`, `select-ring`, `bar-<rarity>` (all 8 rarities), `chip-white`, `chip-weight`, `plate-grey`, `picture-water`, `stat-plank`, `btn-teal`, `btn-orange` and `btn-green`.
  - The user asked for no grid tray and no detail panel: the cards and the detail column sit straight on the panel. Fish icons are fitted by their visible pixels (`FitOpaque` in `mock-lib.ps1`), and the fish card was regenerated (`sheets/gen/bagE-card-gen1.png`) because the first one had cream patches outside its corners.
  - Tab icons are one matched set (`icons/tab-fish`, `tab-rods`, `tab-bait`, `tab-rides`, `tab-spirits`; sheet `sheets/gen/tabicons-gen1.png`), made because the user asked for icons that look alike.
  - Layout: everything spans the tab row's edges (x 145-1524) and is centred between the tabs and the frame's inner bottom (y 315-819). The cards are 170x244, 16 px apart. The detail column is x 1091-1524, 32 px from the grid, with plate, picture, plank and buttons 12 px apart.
  - Differences from the board: there are 5 tabs (the game's), the title sign is the plain one, and Butterflyfish shows as Common (as in `Fish.luau`).
- **Tank (Aquarium) approved (2026-12-14):** the page was redesigned around one growing tank (see Decisions). `Brain/_attachments/page-ref-tank.png` is the new board; the old jar board is `page-ref-tank-jars-old.png`.
  - `tools/ui-match/mock-tank.ps1` writes `ui/layers/_mock-tank.png`, `-vs-board` and `-blend`.
  - New layers: `head-card`, `tank-scene`, `next-board`, `tank-card`, `tank-card-empty`, `tag-cream`, `banner-<rarity>` (all 8), `chip-teal`, `chip-green`, `pill-orange` (drawn with `DrawCapped`) and `pill-purple` (for the Rebirth button).
  - The six tank sizes are `icons/tank-1-fishbowl` through `tank-6-dome`. They are also the models to build for the player's plot.
  - Layout: header boards at the board's bounds. Below them, the left column is x 186-1072 (tank, then 5 fish cards of 166x226, 14 px apart) and the Next size board is x 1092-1482, both y 330-842.
  - **Game code still uses the old slots:** `Tank.luau` and `Rebirth.slotUnlocks` (8 base slots plus single rebirth slots) need changing to the tank sizes, and the plot needs the tank model swap.
- **Index approved (2026-12-14):** `tools/ui-match/mock-index.ps1` writes `ui/layers/_mock-index.png`, `-vs-board` and `-blend`.
  - New layers: `plate-<rarity>` (all 8), `idx-tile-caught`, `idx-tile-empty`, `scroll-track` and `scroll-thumb`. Tab icons `icons/tab-base`, `tab-fjord` and `tab-trench` match the Bag's tab set.
  - Same panel bounds as the Aquarium. Rows are a 210x118 plate plus 8 tiles of 118 (10 apart), 146 apart from y 278, with the scrollbar at x 1440.
  - Uncaught fish are silhouettes of the game's own icons with the white sticker rim removed (`FitTinted` and `SilMask1` in `mock-lib.ps1`). Tinting the icon in the game (`ImageColor3`) would keep the rim and look like a blob, so the game needs these rim-free silhouettes too.
  - Caught examples use the game's species (the board shows a crab, a starfish and a hermit crab, which the game doesn't have).
- **Daily approved (2026-12-14):** `tools/ui-match/mock-daily.ps1` writes `ui/layers/_mock-daily.png`, `-vs-board` and `-blend`.
  - New layers:
    - streak: `streak-medal`, `day-card-<grey|green|blue|purple|pink>`, `day-card-day7`, `arrow-next`, `chip-claimed`
    - bounties: `board-bounties`, `sign-plank`, `bounty-row`, `tag-<easy|medium|hard>`, `bar-dark`, `bar-green`
    - chest: `board-chest`, `bounty-chest-pic`, `done-plank`, `reward-tile`, `btn-grey`
  - New icons: `bw-ico-bounties` (clipboard) and `ui-clock`.
  - Layout: the panel's inner edges are x 177..1488, and its bottom frame starts at y 867. Everything keeps a 16 px margin inside that (x 193..1472, bottom 851), so nothing overlaps the panel frame.
  - Top row: the medal column is 190 wide, the six day cards are 133x208 and 142.4 apart from x 395, and Day 7 is at 1252,170 (220x228).
  - Section boards (y 412..851): bounties at x 193..953, chest at x 962..1472. Their frames are about 38 px once placed, so the inner areas are x 232..914 and x 1000..1433, both y 450..813.
  - Spacing rule: 14 px padding inside each frame, 12 px between items. The 60 px signs are centred on the top frame line (y 431) between the rope knots, and the content runs from y 473 to 799.
  - Bounty rows (x 246..900) each have a tag-over-picture column, a centred title-and-bar block, and the reward icon and label centred in the green box.
  - The chest stack is: picture, done plank, three 127x88 tiles 12 apart, and the Open button.
  - The section boards were regenerated (`dailyC-gen2`) after the user's review: the first pass was orange with sticker outlines, and these are pale weathered wood like the board's.
  - Rewards and bounty text come from `Data/Daily.luau`. The board shows a different fish for Day 3, coins instead of the coin pouch for Day 4, and 2x Luck for the Hard bounty.
  - The board's sunburst behind the bounty chest is left out.
- **Rewards approved (2026-12-14):** `tools/ui-match/mock-rewards.ps1` writes `ui/layers/_mock-rewards.png`, `-vs-board` and `-blend`.
  - New layers:
    - banner: `chest-banner`, `rope-track` (three empty nodes), `node-done`, `pill-slate`
    - cards: `social-card-<green|purple|blue|pink>` (with the crayon patch), `tag-dark`, `btn-pill-<teal|grey|lime>`
    - code bar: `code-plank`, `code-field`, `btn-redeem`
  - Layout: same panel margins as Daily (x 193..1472, bottom 851). Three bands 14 apart: the banner at 162..322, cards at 336..736 (310x400, 13 apart) and the full-width code bar at 750..851.
  - Icons: `rw-*` is one set redrawn from the board's own icons (card pictures, lure, clover, star, lock, check, code, ticket, gift, chest, jig, coin). The TikTok logo is swapped for a music note. Button and prize icons are drawn at one fixed height (32 px), not fitted to a box.
  - Cards are spaced from the measured frame: header ends at +62, cream +8..+302 down to +393, 14 px padding and 12 px gaps.
  - The banner's middle column sits inside the blue face (181..302), with rows 10 apart. Round pieces are cut with roomy manual boxes, because split-sheet's tight boxes flattened the nodes.
  - Content follows the game: steps in order group, discord and tiktok. Discord is claimed, so the chest shows 1 / 3. Group shows Soon because `GROUP_ID` is 0. The cards use the game's `bw-ico-chat` and `bw-ico-video` icons.
- **Rebirth approved (2026-12-14):** `tools/ui-match/mock-rebirth.ps1` writes `ui/layers/_mock-rebirth.png`, `-vs-board` and `-blend`.
  - New layers:
    - left column: `rebirth-panel`, `req-row`, `pill-tan`, `bar-grey`, `bar-green`
    - right column: `band-plank`, `gain-card-<teal|green|blue|purple>`, `keep-box`, `resets-box`
    - road: `road-node-gold|brown`, `road-rope` (tiled), `road-tag-gold|brown`
    - icons: `rb-*`, one set redrawn from the board's icons with a white rim
  - Layout: left 193..613, right 627..1472, everything 162..851, with 12 px gaps.
  - Icons fill their slots: gain pictures 86 px, keep/resets icons 72 px, row icons 58 px, the big shell 172 px. The user rejected the smaller first pass as too small.
  - Labels in a row share one font size (`RowSize`): the size at which the longest label fits.
  - Content follows the game: pearls instead of gems ("+3 pearls", "For spirits & draws", Pearls kept), x1.25 coins, and the road's Slot 9..12, Deep Tank and Mythic Tank. Nodes 5 and 10 are locked.
  - `tools/ui-match/cut-boxes.ps1` cuts pieces from a generated sheet by hand-placed roomy boxes. Use it instead of `split-sheet` for round pieces or when the naming order would be wrong.
- **Leaderboards approved by the user (2026-12-15):** `tools/ui-match/mock-leaderboards.ps1` writes `ui/layers/_mock-leaderboards.png`, `-vs-board` and `-blend`.
  - New layers: `lb-note`, `lb-head-gold|pink|teal`, `lb-box`, `lb-row-you`, `lb-pill`, `lb-pill-you`, `lb-medal-1|2|3|n`. Icons: `lb-trophy`, `lb-crown`, `lb-bowl`. Painted heads `lb-head-0..9` and `lb-head-vip` stand in for the game's Roblox headshots.
  - Layout: the title sign hangs down to y 173, so the page starts 12 px below it. Note plank 185..233, then three 417-wide columns 14 apart. Header planks 245..323 cover the list boxes' top frame (boxes 305..851). Rows are 50.2 px, from 331.
  - Row spacing: medal | 6 | head | 6 | name | 8 | value pill. Names, values and titles each share one size across all three boards.
  - Values use the game's formats: "812 kg" (whole kg from 100 up), "R$ 45,200" and "2.1M/s".
  - Top 100 (user decision, see Decisions): the note says Top 100, and each list scrolls with a 26 px scrollbar (Index art) after the value pills.
- **Claim, Surf and Reveal approved by the user (2026-12-15).** Built by three Sonnet agents in parallel from one brief, then reviewed and fixed. Scripts `tools/ui-match/mock-claim.ps1`, `mock-surf.ps1`, `mock-reveal.ps1`; layers `cl-*`, `sf-*`, `rv-*`.
  - Claim: own pop-up frame (`cl-frame`) and sign. Perk icons drawn at one height of 178, labels rivet to rivet (maxW 196).
  - Surf: big shop panel. Toolbar 186..248, cards 4x2 of 310.75x279 from y 260, hint plank on the bottom frame (842..888) like the board.
    Follows the game: ramp multipliers x1..x3 (board shows x1.25 on all) and the longer hint text. Not in the game yet: the Skins tab, ride rarities and the locked state (taken from the board).
  - Reveal: own pop-up frame (`rv-frame`), tilted photo card with the repo's clownfish. Stat rows from y 316, labels from x 887 (maxW 158), coin 56.
  - Claim and Reveal have the boards' golden light behind the pop-up: `Shine` (glow + 18 rays, brightest on the frame edge, gone ~250 px past it) and `Glint` sparkles (`cl-spark` with a warm halo), both in `mock-lib.ps1`.
- **Other screens:** Draws and Spirits have no board yet.
- **Rebirth-perk icons:** none exist yet (Pearls.md: +5% coins, +1 bait-stock pack, faster tow…).
- **Building the UI in the game:** after the user approves the matched layers, upload them, build the HUD and pages in React-Lua (jsdotlua React 17 via Wally), lint, test over the MCP, and update the vault.
- **Not set up yet:** Roblox group id (`Config.GROUP_ID`); Robux pass and product ids in `Store.luau` (all 0); world map plots, shop stalls and leaderboard boards (parts tagged `OpensScreen`); auto-collect pass; receipt de-duplication.
- **Open design questions** (`Brain/Open questions.md`):
  - Screens: tutorial, Settings, Tide Pass, Fjord/Trench travel.
  - Rules: economy sheet, offline-earnings cap, server size, mutation Index.
  - Pearls research is still pending.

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

**C. Prepared for the next Shop step** (send with `shopA-src.png`, then again with `shopB-src.png`)
> Edit the attached image. Each item is an exact piece from the design board, cut out on magenta. For every item keep its silhouette, size and position EXACTLY. Remove all text, icons, checkmarks, coins, padlocks, rods and the starfish, and paint the same fill (wood, teal, green, grey, ribbon colour, card paper) in their place so every piece is EMPTY. Keep rivets, outlines, the dashed border on the "more rods" card, and the colours exactly. Turn any scraps of pale floor or card paper around a piece into magenta. On the rod card also remove the rarity ribbon and the pastel brush stroke so only the blank paper card remains. Background stays solid flat #FF00FF magenta. No shadow, no new text.

**Other prompt lists**
- `tools/ui-match/page-prompts.json`: the prompts used to generate the 10 Boardwalk page boards (shared prefix plus one per page).
- `Brain/Design/HUD reference prompts.md`: the prompts for the 3 HUD directions.

## Tools (`tools/ui-match/`)
- **Generation and keying:**
  - `grab.ps1` saves a ChatGPT download.
  - `split-sheet.ps1` splits and keys a magenta sheet.
  - `magkey.ps1` / `key.ps1` key out magenta.
- **Cutting board pieces:** `piece-iso.ps1`, `frame-iso.ps1`.
- **Checks:**
  - `refcheck2.ps1`: same-scale board vs layer vs overlay, with aspect and median colour.
  - `fitcheck.ps1`: shape IoU with an edge overlay.
  - `panelfit.ps1`: bounds-normalised IoU for big pieces.
  - `register.ps1`: NCC position search.
  - `compare-sheet.ps1`: zoomed close-ups.
  - `grid.ps1`: measuring grid.
- **Mocks:** `mock-hud3.ps1` (current HUD), `mock-shop.ps1` (old, needs the rewrite above).
- **Studio push:** `push*.ps1`, `upload.ps1`.
- **Path note:** the scripts were written for a temp scratchpad folder, so fix the paths at the top before reuse.
