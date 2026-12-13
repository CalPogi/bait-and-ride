# UI audit: Fishing Game Concepts (v1)

Reviewed 13 screens on the canvas: Main HUD, Cast HUD, Tow HUD, Claim, Bait, Rods, Surf Shack, Bag, Aquarium, Fish Index, Daily, Store, Leaderboards. Also reviewed: my own v2 style test (Fish roster sample).

Roblox players are mostly on phones, so every finding is judged at phone size as well as PC.

## What works (keep it)

| What | Why it works |
|---|---|
| **The five rarity colours** (grey, green, blue, purple, gold), used on Bait, Rods, Bag and Index | One learnable code across the whole game |
| **One card pattern in every shop** (tag on top edge, icon, name, stats, button at bottom) | Once a player learns one shop, they can read the rest |
| **Button states:** Owned (grey), Equip (blue), Equipped (gold), Price (green) | You can tell where you stand with each item at a glance |
| **Cast HUD power meter**, coloured by rarity, with a locked "needs Trident" zone | Shows the progression goal right when the player feels it. The best screen in the set |
| **Coin balance and a close button in the same place** in every panel | Predictable |
| **Leaderboards**: big rows, rank medals, a pinned "You" row | Easy to scan from across the plaza |
| **Claim prompt**: one panel, one action, one tip | The clearest screen in the set |
| **Teaching footer lines** ("Your rod decides how far…") | Teaches the rules where they matter |

## What doesn't work (fix it)

### Critical
1. **The frame takes over the screen.** The coral-and-stone border plus the corner coral take about 35% of each shop panel. The cards get roughly 55% of the screen, so at phone size the stat text drops to about 6 pt. The orange coral is the most saturated thing on screen, so it pulls the eye before the title or the button does.
2. **Colours mean more than one thing.** Green means Uncommon, and also Buy, Income, Quest progress and Collect. Blue means Rare, and also Equip, Add slot and the active tab. Gold means Legendary, and also Equipped and every title plate. A player can't tell whether a green border means "Uncommon" or "you can buy this".
3. **Surf Shack and Store use rarity colours for things that aren't rarities.** Tier 2 board is green, Tier 3 blue, Tier 4 gold. The Store passes are coloured more or less at random. Both teach the wrong meaning.
4. **Every fish is the same placeholder model, recoloured.** The Bag and the Index (40 slots) show identical silhouettes, so collecting has no visual payoff.

### Moderate
5. **Weak type hierarchy.** One family at about 3 sizes. Tag labels ("reaches Uncommon", "Tier 1", "PASS") are about 11 px on an 800-wide screen, too small for phones. Stat labels are thin grey-blue on navy, which is low contrast.
6. **No clear primary action.** Every card has an equally loud button, and nothing marks the next sensible upgrade. The Store has five identical green price chips and no "best value" cue.
7. **Uneven spacing.** Bait cards have a big empty gap between the description and the button. Index rows end at different lengths, so the reward column floats. The leaderboards leave about 100 px dead under row 10. The Daily "Day 7" tile doesn't line up with the grid, and the "Daily Gift" heading collides with the coral.
8. **"Sell all Common" is a red button,** which reads as dangerous, and it sits beside the selected-fish info, which is a different job.
9. **The Tow HUD uses a heart icon for fish stamina,** which reads as the player's own health.
10. **The Claim prompt only shows the [E] key.** Mobile players need a tap button.

### Minor
11. **Mixed casing:** screen titles in UPPERCASE, card names in Title Case, tags in lower case.
12. **The world behind the shops is a flat teal wash,** so you lose any sense of place while shopping.
13. **Rarity is shown by colour alone in several places.** Green, blue and purple are hard to tell apart for colour-blind players.

## Self-critique: my v2 style test (Fish roster sample)

| Works | Doesn't |
|---|---|
| Each species has its own silhouette | The pedestal rings poke out from behind the cards. Models need their own stage area inside each card |
| Lilita One and Fredoka make a clear hierarchy | About 140 px of empty band at the bottom, so it's top-heavy |
| Equal card widths and padding | The "Night" tag is purple, which collides with Epic. Same mistake as the audit point about colour meanings |
| | The green sell chip collides with Uncommon green |
| | The ray's tail spears out of its space, and its eyes read oddly |
| | Bubbles drift over the subtitle text |
| | It mixes presentation-board styling with in-game UI styling |

## UI v2 rules (derived from the above)

1. **Content first.** Panels are clean navy with a single inner stroke and no ornament border. Panels are at most about 85% of the screen and the 3D world stays visible, dimmed, behind them.
2. **Every colour has one job:**
   - **Rarity colours** are only for rarity: card borders, rarity tags and rarity text. Each one always comes with its rarity *word*, never colour alone.
   - **Orange** is the one primary action (Buy, Claim, Collect, Cast), with dark text on it. There's one orange button per view, on the most useful item.
   - **Teal** is for selection and navigation: active tab, selected item, progress bars.
   - **Navy** is for secondary actions. Owned and Equipped are *states*, shown as an outline with a check mark, not a colour.
   - **Coin gold** is only the coin icon and coin numbers. **Red** is only for close and for irreversible actions, which also need a confirm step.
   - Tiers that aren't rarities (gear, passes) use numbered tier badges, not rarity colours.
3. **Type:** Lilita One for screen titles, item names and big numbers. Fredoka for everything else. All sizes below are on the 1600×1000 render:

   | Role | Size |
   |---|---|
   | Screen title | 52 |
   | Item name | 32 |
   | Number | 28 |
   | Body | 22 |
   | Label | 18 minimum |

   Casing: screen titles and names in Title Case, tags in UPPERCASE with letter spacing.
4. **Spacing** on an 8 px grid:

   | Element | Value |
   |---|---|
   | Panel padding | 40 |
   | Gap between cards | 24 |
   | Card padding | 24 |
   | List row height | 72 |

   In every card, the content sits at the top, the button sits at the bottom, and all cards in a row are the same height.
5. **Every species and every item gets its own low-poly model,** rendered in a stage area inside its card.
6. **Mobile first.**
   - Touch targets are at least 88 px on the render (44 pt).
   - The HUD's thumb actions sit in the bottom corners.
   - Each key prompt pairs with a tap button.
