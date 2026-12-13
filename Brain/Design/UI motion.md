# UI motion

Every UI piece should feel physical and responsive. Research is in [[Motion references]].

## Rules
1. **Respond on press,** not release: squash to 0.92 at once.
2. **Springs for anything touched** (buttons, tiles, slots). Tweens are fine for things that just appear.
3. **Enter = ease out with a little overshoot (Back). Exit = fast ease in.** Exits take about half as long as entries.
4. **Values never jump.** Counters roll, and the element bumps when the roll lands.
5. **Rewards travel.** Coins and fish fly from where they came from to where they go.
6. **Scale motion with the moment:** routine stays small and quick; rare or new gets the big show.
7. **Pair with sound:** click, pop, whoosh, chime with rising pitch for streaks.
8. **Respect phones:** pool instances, cap particles, and no full-screen effects on repeat actions.

## Timing tokens (proposed)
| Token | Value | Use |
|---|---|---|
| press | 0.06 s in, spring out | button squash |
| pop | 0.25 s Back Out | panels, badges, popups appearing |
| exit | 0.12 s Quad In | closing |
| roll | 0.6 s Quad Out | counters |
| fly | 0.45–0.7 s on a Bézier arc | coins, catches to hotbar |
| breathe | 2.4 s sine loop, ±3% | idle Cast button |
| wiggle | ±6° × 3 over 0.4 s, every 4 s | notification badges |

## Moments
The same moment table as in [[Motion references]]. The big ones in order: **catch → hotbar**, **coins → wallet**, **rare reveal**, **cast charge / perfect**.

## Code home
- A `Motion` module in `game/src/client/Ui/` (spring + presets). `Kit.pressable` should use it so every button gets the same press.
- Theme already has FAST / POP / SLIDE / COUNT tween infos; extend them rather than adding new ones in screens.

Related: [[HUD]], [[Decisions]]
