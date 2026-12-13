# Main HUD study

## What strong Roblox simulator HUDs do

1. **Respect Roblox's reserved zones.**
   - Roblox's own top bar (menu, chat, backpack) sits top-left, and the player list sits top-right.
   - On phones, the move joystick takes the bottom-left and the jump button takes the bottom-right.
   - Game UI that sits in those spots gets covered, or blocks the player's thumbs.
2. **One clear "what next".**
   - Top games keep a small objective tracker on screen, such as "Catch 3 Rare fish 1/3" or "Next rod 62%".
   - New players always know the next step, which helps them stick around.
3. **Group by job.**
   - Currency goes in one place.
   - Menus go in one tidy column of the same size, all labelled.
   - Live timers (boosts, events) sit together.
   - The main action is the biggest thing, within thumb reach.
4. **Keep the middle clear.** The character, the line and the water are the game, so the UI frames them rather than covering them.
5. **Show urgency and reasons to come back.** Event countdowns, active boost timers and gift-ready dots.

## My current HUD, checked against that

| Problem | Why it matters |
|---|---|
| Coins pill in the top-left | Collides with Roblox's top bar |
| 2×3 menu grid over the house | Covers about 20% of the scene and looks cluttered |
| Settings is as big as Store | A rarely used button gets the same weight as a money maker |
| No objective tracker | New players don't know what to do next |
| No progress goal | The next rod and Index % aren't visible |
| No boost or event timers | No urgency |
| Rod chip in the bottom-left | That's the mobile joystick zone |
| Cast at the very bottom-right corner | Overlaps the mobile jump button |

## New layout

- **Top-centre:** coins + income, plus a thin "next rod" progress bar under them.
- **Left middle:** a single column of 5 labelled menu buttons (Shop, Bag, Index, Quests, Store), vertically centred so it clears both the Roblox top bar and the joystick.
- **Right top:**
  - A quest tracker card showing the current bounty with a progress bar.
  - Active timers: a 2× Luck boost and the Golden Hour event.
  - Gift and settings as small round buttons.
- **Bottom-centre:** the rod slot and the bait hotbar in one bar.
- **Right:** a big Cast button, raised above the mobile jump zone.
