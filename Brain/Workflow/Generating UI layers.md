# Generating UI layers

Every UI piece is generated whole in ChatGPT. Never cut, patch or flood-fill a piece out of a board or a combined render (user rule, 2026-12-10).

## How
- Work in one ChatGPT chat with the Shop board (`page-ref-shop.png`) attached once as the style reference, so later prompts can just say "Same style".
- One sheet per family: a 2×2 or 3×2 grid of separate, whole items with lots of empty space between them, on solid flat #FF00FF. Ask for no text, no icons and no background shadow.
- Download the raw sheet to `assets/art/sheets/gen/`. The only processing allowed is the scratchpad `split-sheet.ps1` (a crop around each item) plus `magkey.ps1`.
- `magkey.ps1` clears magenta that touches the image edge, plus any closed-in area of pure magenta (the inside of a frame). Only the 2 px rim next to the background gets soft alpha and de-tinting. Pink and purple art inside an item stays solid.
- The real background is about (252, 10, 252), not pure #FF00FF. Calibrate alpha against that colour or the edges keep a maroon fringe.
- **Redo instead of fixing:** if a piece is wrong, write a new prompt for just that piece.
  - Glass that shows magenta through it can't be keyed: ask for it filled with water.
  - A glow spilling onto the magenta leaves a pink halo: ask for no glow.
- Review every sheet on dark teal before showing it (see [[Working with the user]]).

## Layers (all generated 2026-12-10, 52 pieces)

| Sheet | Layers |
|---|---|
| Panel | panel-border, panel-wood |
| Chrome | title-sign, close-button, tip-plank |
| Buttons | tab-teal, tab-wood, pill-green, pill-grey, pill-owned, pill-orange |
| Ribbons | rib-common, rib-uncommon, rib-rare, rib-epic, rib-legendary, rib-mythic (flat bars, like the board) |
| Cards | card-paper, card-empty, tile-water, tile-unfound, tank-jar, select-frame |
| Bits | wallet-plank (dark), check, chip-dark, pill-timer, bar-track, bar-fill, badge-red, ticket, medal-gold, medal-silver, medal-bronze, tag-corner |
| Sections | header-gold, header-pink, header-teal, banner-blue, panel-purple, tile-day, tile-day7, stat-row, input-field |
| HUD | hud-nav-sign, hud-hotbar, hud-slot, hud-slot-selected, hud-bag-plank, hud-cast-ring, hud-cast-face, hud-hook (white hook glyph, no disc) |

## Assembling
- The panel border is drawn in five parts per axis: corner, beam, rope, beam, corner. Only the beams stretch, so the ropes and corners keep their shape. Source splits in `panel-border.png`: x 150 / 705 / 785 / 1330, y 180 / 395 / 555 / 785. Scale about 0.6 matches the board's frame thickness.
- The cast button is face, then ring, then `hud-hook`. The face is about 0.74 of the ring's size, the hook about 0.42.
- **Check close-ups, not just the whole screen.** At half size the first HUD mock looked like a match. Stacked crops (scratchpad `regions.ps1`: board above, mock below) showed rivets that were too big, a two-plank nav sign, rimmed slots, the wrong weather and Store icons, and no clock. All of those were regenerated (2026-12-10).
- **Place by registration, not by eye** (2026-12-10). Grid reading was off by up to 18 px; for example, the Store label is at y 715 on the board, not 697. The tools are `assets/art/ui/layers/_register.ps1` and `_mock-hud.ps1`.
  - `_register.ps1` slides and scales each layer (and each label, rendered in FredokaOne) over the board, keeping the spot with the best luminance correlation.
  - Trust scores above 0.6. Plain shapes (slots, planks, rings) score low; place those from the grid.
  - Check the result with a 50/50 blend of board and mock (`_mock-hud-blend.png`): anything misplaced shows a doubled outline.
  - Text is Roblox's FredokaOne from the Studio install, outline 0.175 em, with one size per group: left labels, nav, slot numbers, weights.
- **Required check for every regenerated piece** (user, 2026-12-10: "always remember these reqs"):
  1. Attach the board crop, and put the board's sampled hex colours and the piece's proportions in the prompt.
  2. Compare at one scale: the board piece next to the new layer drawn at the board piece's width, with both width-to-height ratios and an overlay (scratchpad `refcheck2.ps1`).
  3. Measure colour as the median of the fill only; averages that include text or outlines mislead.
  4. Call a piece 1:1 only when its shape, proportions, colour and detail all match. Otherwise regenerate it.
- **What reaches 1:1: an in-place edit of the board piece itself** (Shop, 2026-12-10). Describing a piece in words, even with pixel sizes and hex colours, got the colour right but missed proportions by 8–15% after four rounds. What worked:
  1. Isolate the board piece on #FF00FF magenta, enlarged, using a colour mask: sky = blue, the outline = dark pixels, a stroke = blue. Use nearest-neighbour scaling.
  2. Ask ChatGPT to *edit* that image: "keep the silhouette EXACTLY, same position", and only clean the edges, repaint the fill, or remove the text and icon.
  3. If the colour is off, do a second edit that changes colours only.
  4. Because the canvas position is kept, check the result pixel-for-pixel against the source: shape IoU, and heights at several columns.
  - Results: wave IoU 0.957, aspect +1%. Sign IoU 0.975, heights within 1%.
- **Shop pass 2 (2026-12-13):** all 13 remaining Shop pieces were regenerated from `shopA-src.png` / `shopB-src.png`. Every shape matches within about 1–3%; tab-teal, pill-green, rib-rare, rib-epic and card-paper are still off in colour. See PROGRESS.md.
  - **Lesson: board cuts carry floor scraps.** Bounding boxes of the cuts are inflated by bits of pale floor, under pills and ribbons and above the Bait tab. Measure width at the middle row and height at several columns instead, and check the board itself before calling a shape a miss.
  - **Lesson: hex-only colour passes don't converge.** Each colour-only edit overshot in a new direction. Attaching the board cut as a second image ("match the colours of the same piece in the second image") got closest.
  - **Lesson: ask for the ribbon *and* the button to go** when blanking the rod card. Otherwise ChatGPT keeps the grey ribbon.
- **Shop mock spacing (2026-12-13, measured 1:1 against the board):**
  - Text sizes on the 1672×941 board, in FredokaOne:
    - card name 27, ribbon label 25, stat line 17 with "   |   " between parts
    - pill text 29 (Owned 27), wallet 46, tabs 42 / 38, title 66
  - Every icon-plus-label is one unit centred on its plank (`PillUnit`): icon, a 12 px gap, then the text. That covers pills, tabs, the wallet (centre x 1262) and the title (centre x 830, text 60, the wave centred under the text). Fixed icon and text slots looked off-centre and jammed the check into "Owned".
  - Centre text vertically on the cap height of "H", not on the string's own bounds. Otherwise names with a g or y ride 2 px high.
  - **Use an even grid, not the board's wobble** (user, 2026-12-13: "still no, also the size of the empty one is off").
    - The board's columns wobble: centres 331 / 587 / 839 / 1090 / 1341, with ribbons 237–246 wide. Copying that made the gaps uneven.
    - The grid is least-squares fitted to those centres, pitch 252.3 from x 333.
    - Every card is 244 × 276 with an 8 px gap both ways. Rows are at y 254 / 538.
    - Ribbons are 240 × 47 at the card top; pills are 201 × 45, 218 below it.
    - The "more rods" card uses the same cell and size, drawn by opaque bounds. Its padded PNG made it oversized.
  - Draw every piece by its **opaque bounds** (`DrawOpaque` in `mock-shop.ps1`), not its PNG box. Split padding shifted pieces by 2–5 px.
  - The board's font is narrower than FredokaOne, so width and height can't both match. Match cap height for spacing and cap width with maxW. Ribbon labels 28, with maxW = ribbon width − 74.
  - Check by measuring, then a 50/50 blend. Eyeballing side by side missed 3–7 px offsets ("still not").
  - Check sheet: `ui/layers/_mock-shop-spacing-check.png` (board above, mock below).
- **Store mock spacing (2026-12-13, measured against `page-ref-store.png`):**
  - The board's card rows are uneven (row 1 y 234–514, row 2 about 524–815). The mock uses an even grid: 282×286 cards at x 587 / 885 / 1183 and y 235 / 529, 16 px between columns and 8 px between rows, so the rows span the hero card (y 235–815).
  - Pills are 209×46, 218 below the card top, price text 33. At 190×43 their rivets doubled in the blend.
  - Find small offsets by colour: the first row of ribbon fill (grey, purple, gold) and pill green, on board and mock. Dark-pixel edge runs were too noisy on the painted paper.
- **Shop rebuild status (2026-12-10, paused at the usage limit):**
  - **Matched 1:1 and installed:** shop-panel, title-sign, title-wave, wallet-plank, card-empty-glyph.
  - **Close button:** registers well (NCC 0.75), but has not had a full check yet.
  - **Failed registration, must be regenerated:** tab-teal, tab-wood, pill-owned/green/grey, tip-plank, rib-common/uncommon/rare/epic/legendary, card-paper, card-empty. All scored below 0.5.
  - **Their board boxes:** cut out with scratchpad `piece-iso.ps1` (`-DarkT 320 -FillT 330 -Win 14 -Pct 0.08`).
    - tab-teal 224,146 260x92
    - tab-wood 495,158 234x82
    - pill 216,467 230x63
    - tip-plank 281,828 1107x68
    - ribbons y 254, about 250x52
    - card 204,254 251x286
  - **Next:**
    1. Send the reference sheets `shopA-src.png` (tabs, pills, tip plank) and `shopB-src.png` (ribbons, both cards) to ChatGPT. Ask it to remove text and icons in place and turn leftover floor to magenta.
    2. Check each piece fitted to its bounds (aspect and IoU).
    3. Rebuild the Shop mock at board size with FredokaOne and the game's own data (`Gear.luau`), then compare.
- **Large pieces (whole panels):**
  - Build the board-piece mask by scanning in from each side for the dark outline followed by pale wood (`_frame-iso.ps1`). Limit each side's search to its edge band, fill gaps from neighbouring rows, and smooth with an outer-biased percentile.
  - ChatGPT copies mask artefacts, such as comb notches on the top edge, as if they were real. Always check edges against the *unmasked* board.
  - ChatGPT edits of big images drift on the canvas by about 20–30 px. Judge them by fitting to the board piece's bounds (`_panelfit.ps1`: aspect and IoU), not by the raw canvas.
  - When an edit drifts or changes detail, reattach the best earlier version and edit that one.
- **Measure board bounds from pixels, never by eye.** My hand-picked boxes were wrong by up to 24% and made matching layers look off. Use `_fitcheck.ps1`: a board mask by colour rule against the layer's alpha, giving aspect and IoU plus an edge overlay.
- **Attach a zoomed crop of the board when regenerating a piece.** Prompts in words alone gave a squat sign with big rope loops. With a 3× crop of the board's signs attached, the new sign and the Shop, Tank and Sell icons (`hud-ico-*`) registered at 0.91–0.95. The sign plank draws 199 × 93 at y 34, with fixed 110 px end caps.
- **Nav signs are deliberately bigger than the board** (user, 2026-12-10: "generate bigger panels so the items will get more space").
  - `hud-nav-sign` is a regenerated wide greyish plank (about 3.8 : 1).
  - It is drawn 240 × 100 at y 30, signs 14 px apart, with the group centred on the board's x 879. The icon (84 × 70 box), a 10 px gap and the word form one unit centred on the plank, with the word at the board's text size. Fixed slots for icon and word left too big a gap ("too much space in between").
  - The plank is drawn in strips cut at source x 125, 180, 335, 1112, 1265 and 1316. The rivet caps and both rope sections keep their shape; only the plain boards compress. Squeezing the whole middle made the ropes and knots thin.
- **Hotbar item icons fit a box, not a width.** The game's item icons are squarer than the board's fish, so sizing them to the board's width made them run into the number and weight labels.
  - Slots with a label: a 74 × 53 box centred at slot left + 48, top + 37.
  - Slot 1 (no label): 80 × 80, centred at top + 44.
  - The bag icon is 76 wide at (1256, 840).
  - The money, Restock and left-column spacing already matched the board and were left alone.
- The cast ring was regenerated thin, with its opening at about 82% of the outer size; it draws 355 wide. The old ring's band was too thick to match at any size.
- Superseded, eyeballed HUD placement on the 1672×941 board (`_mock-hud.ps1` holds the current numbers):
  - hotbar tray at x 272, 918 × 136, drawn with fixed 70 px end caps so the rivets stay round
  - slots 84 × 90 on an 89 px step from x 342
  - item icons 74, slot numbers 27
  - nav signs 200 wide, icon 72, text 38
  - left icons 100, labels 28
  - cast face 0.80 of the ring, hook 0.52
- The HUD's own icons are `hud-weather`, `hud-clock` and `hud-store`. The Store icon is a shop house with a blue door, not the fish-stall `ui-shop` icon.
- The Shop was assembled from these layers and checked against the board before upload (`assets/art/ui/layers/_mock-shop-vs-board.png`). The first ribbons were swallowtails and were regenerated as flat bars. The first wallet was too light and was regenerated darker.

Replaces [[Cutting board pieces]]. Related: [[Boardwalk UI kit]], [[Asset pipeline]].
