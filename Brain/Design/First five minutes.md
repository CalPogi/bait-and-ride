# First five minutes

A guide for brand-new players, and the counts that show where they quit. Proposed 2026-12-31, **waiting for Kiel's okay, not in the game**. Shown on the design board, section 12: a 53-second film (12.1), stills (12.2) and the counts (12.3). How to rebuild it: [[First five minutes film]]. It replaces the tutorial described in [[Gameplay in the game]].

Kiel on the first drawing (2026-12-31): "why the design looks shi". It had a flat, empty sea, sticker fish and web-page cards. The film uses the 3D world Kiel approved for the ride instead.

## The guide
| Target time | Step | Guide line |
|---|---|---|
| 0:00 | Claim an island, one button | This island is yours |
| 0:15 | Walk to the ring of light at the dock's end | Go to the light |
| 0:30 | Cast | Hold to cast |
| 0:45 | Bite ("!") after about 1 s, then reel | Tap! Then: Hold to reel it in |
| 1:00 | The fish fights | Let go, then: Now hold again |
| 1:15 | The drag | Press left or right to steer |
| 1:45 | Catch card, always a Clownfish (Common, 40K): Sell glows | Sell your first fish |
| 2:00 | A second catch with no help | Now one on your own |
| 3:15 | Catch card, always an Uncommon (200K): Place glows | Put this one in your tank |
| 3:30 | The camera shows the fish in the tank, +11 a second | It earns coins here |
| 4:00 | Next goal, Driftwood Rod 40K / 800K; menus appear | Fish for your next rod |

- One short line at the top, never a card that pauses the ride (the old tutorial has 7 of those).
- The first line can't snap and the first fish can't get away. Both guide fish are Normal size, so the prices are the ones above.
- Selling and placing use the buttons on the catch card, so nobody has to find the market first.
- Place and Sell both always work. Placing the first fish swaps the order; keeping it makes the guide ask again on the next one.
- During the second catch a hint comes back after 6 seconds of doing nothing.
- Menus, Shop, Tank and Sell stay hidden until the end. Skip is always there. No arrows (Kiel's rule).
- Fishing follows the new casting and reeling plan (thread "Improve the actual gameplay"). If that changes, change these lines too.

## What we count
Roblox's own [[Onboarding analytics]], sent from the server. One-time funnel, in this order: Joined, Loaded in, Claimed an island, At the fishing spot, First cast, First bite, Reeled in, First catch, First sale, Second catch, First fish in the tank, Bought a rod.

Custom events: `GuideSkipped` (step), `LeftEarly` (value: seconds played; last step), `FishLost` (snapped, hearts or missed; which catch), `FirstCatchTime` (value: seconds).

- Start the funnel only for a save with an empty Index and `seen.tutorial` unset, or old players land in it.
- A later step marks the earlier ones done, so someone who places a fish before selling counts as having sold. Look at the custom events before blaming a step.
- "Loaded in", "At the fishing spot" and "Reeled in" are only known on the phone: the client reports them, and the server checks the order.
- `LeftEarly` is sent in PlayerRemoving. Not checked yet that Roblox accepts events there.
