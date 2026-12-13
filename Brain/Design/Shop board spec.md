# Shop board spec

Measured from `_attachments/page-ref-shop.png` (1672×941) with a pixel grid, not by eye. Code: `game/src/client/Ui/Board.luau` and `Screens/Shop.luau`.

## Mapping
- The board's outer frame (x 155–1515, y 93–905) maps to our panel, 1280×762 units.
- kx = 0.941, ky = 0.938; unit = (board px − origin) × k.
- The board frame is about 31 units thick on the sides, 33 on top and 29 at the bottom.
- The Studio overlay draws the board at this mapping (`Screens.TestOverlay`).

## Fonts (calibrated in Studio)
- Cap height ÷ TextSize: FredokaOne 0.60, Gotham 0.58, Nunito 0.52. TextSize caps at 100.
- The board's lettering is about 20% narrower than FredokaOne. Text matches the board's cap height and shrinks only when it would overflow its box.

## Layout, in panel units
| Element | x | y | w | h | Text |
|---|---|---|---|---|---|
| Active tab (teal) | 72 | 55 | 235 | 83 | 53, icon 66 |
| Inactive tab (wood) | +15 gap | 68 | 216 | 68 | 47, icon 62 |
| Wallet plank | 884 | 53 | 308 | 78 | 57; coin 56 centred at x+64; text at x+115 |
| Close ring | centre 1249, 27 | | 114 | | |
| Card grid | 49 | 152 | 226 | 259 | gaps 12.5 × 8.5, 5×2 |
| Tip plank | 125 | 691 | 1031 | 56 | 34; starfish 50 at x+74; text at x+106 |

Tabs are bottom-aligned at y 138.

## Card (226×259)
| Part | y | h | Notes |
|---|---|---|---|
| Ribbon | −4 | 47 | per-rarity cut art; white tier text 34, outline #4c4444 |
| Paper | 38 | to bottom | cut art, 9-slice |
| Picture | 42–141 | | |
| Name | cap 143–165 | | FredokaOne 38, ink #3e2e26, max width 200 |
| Description | 175–190 | | Nunito Bold ~25, ink #463e3c, max width 206 |
| Button | 201 | 49 | 193 wide, centred, cut pill art |

Button labels: price is white FredokaOne 41 with outline #224010, star coin 34. The locked button's outline is #3e3430. The Owned button is a light-green pill with a dark check.

Related: [[Boardwalk UI kit]], [[Cutting board pieces]]
