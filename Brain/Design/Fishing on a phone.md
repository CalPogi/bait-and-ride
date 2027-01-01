# Fishing on a phone

> **Turned down by Kiel, 2027-01-01 (Manila).** The throw lacked the side view and the camera on the hook, the reeling was "ass", the player must stand on the board, the wave was missing and the catch had no thrill. What replaces it: [[One whole catch]]. The list of wishes and the bare screen below still hold; the hold-and-let-go reel and the belly drag do not.


**Proposal, 2026-12-31. Not in the game: Kiel wants to see it on the design board and say yes first** (section 13; playable: https://claude.ai/artifact/Jr7LP3vLBjpqwWZYFFF21V). If approved it replaces "The fight" in [[Ride and catch]].

Kiel's list after playing on an Android phone: no Run and Jump while casting, press anywhere, only the power bar, less input and a better mechanic in reeling, a bare tow screen, a player who looks dragged along against their will, more difficulty that is not based on rarity, and steering by pressing the left or right of the screen.

## What the player does
- **Cast**: hold anywhere, let go in the gold end. One bar, no words. Run and Jump go the moment the finger is down. In the game a still finger casts and a finger that drags on the left walks (not in the mockup).
- **Reel**: hold while the fish rests, let go while it fights. The fish is the sign: a quiet shadow, then bubbles and a trembling line, then white water. Holding in a fight wears the line; only then the same bar shows what is left of it. A press within .3 s after a fight is a strong pull.
- **Dragged**: heels skid, off the dock belly first, then flat on the water behind the fish. Every wrench throws the player down again. Hold or tap the left or right half of the screen. Three hearts show for 1.4 s after a hit, nothing else.

## How hard
`hard = .36 + .07 x catches in a row + temper` (calm -.15, feisty 0, wild +.18; 40/40/20 for every rarity). A loss resets the row. A new player's first fish is always calm. Simulated, caught at 0 / 3 / 6 in a row: beginner 49 / 21 / 5%, average 86 / 71 / 47%, good 93 / 86 / 68%. The game now: average 97 to 100%. If approved, [[Progression]] needs new catch rates and times (about 9 to 13 s of reeling and 11 to 12 s of drag for every fish).

## The mockup
`tools/mockup/phone/`: `rules.js` (numbers, tested by `node test-rules.js`), `stage.js` (3D), `play.js` and `index.html` (screen and touch); `CONTRACT.md` says how they fit. Copy them with `world.js`, `fish-motion.js` and the built files of `../ride` (see [[Gameplay film]]) into one folder and serve it. `look/` takes pictures: `SITE=folder OUT=pictures node look/real.js NAME 844 390 look/strip.js`.
