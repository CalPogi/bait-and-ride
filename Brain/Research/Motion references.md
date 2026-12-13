# Motion references

What makes UI motion feel satisfying ("juice"), and how it maps onto Roblox.

## Principles
- **Juice = feedback that makes the game feel responsive without changing mechanics.** The classic demo is the GDC Europe 2012 talk "Juice it or lose it" (Jonasson & Purho): a plain Breakout clone gets flash, shake, floating text, sound and particles, and becomes fun.
- **Press = squash.** Scale down a few percent on press and spring back on release. Keep the volume: squash wider, stretch thinner.
- **Springs beat fixed tweens.** A spring can be re-kicked mid-motion (press again during a bounce) without snapping, and it feels rubbery and alive.
- **Ease out on enter, ease in on exit.** Things decelerate into place and accelerate away.
- **Acknowledge input instantly,** on press and not on release, so no tap feels ignored.
- **The counter reacts.** When a value is added, the HUD element pulses or bumps. Reward text floats up and fades.
- **Coins fly to the counter.** Particles travel from the source to the wallet; the counter ticks up as they land.
- **Sound is half of it.** Every motion pairs with a click, pop or chime.
- **Restraint.** A reward sequence that delights on day 1 can annoy by day 30. Big motion for big moments only, and keep repeat actions short.
- Disney's 12 principles apply to UI: anticipation, follow-through, overshoot, staging and timing.

## Seen in games
- **Supercell:** buttons squash hard and overshoot on release. Reward chests shake (anticipation) before bursting. Currency counters roll up with a pop on each increment.
- **Pet Simulator 99:** coins burst out of breakables and stream to the player; the counter bumps.
- **Animal Crossing:** the catch pose with a caption is a staged hero moment where everything else pauses.
- **Balatro** (from the reward-design article): numbers shake and scale with size, and big multipliers get bigger shakes and pitch-rising sounds.

## Plan for Bait & Ride (draft; see [[UI motion]])
| Moment | Motion |
|---|---|
| Any button press | squash to 0.92, spring back with ~10% overshoot, click |
| Cast charge | Cast button pulses with power; ring fills; slight shake near max |
| Perfect zone | gold flash plus a quick punch-scale on the button |
| Bite | "!" pops above the player; HUD dims the non-essentials |
| Catch | the fish card flies from the water to the hotbar slot; slot bumps; weight counts up |
| New species / rare | screen-edge flash in the rarity colour, confetti, short hold before the Reveal popup |
| Coins gained | coin sprites arc to the wallet; the counter rolls up and bumps per wave |
| Panel open/close | pop in from 0.85 with Back easing (already in Router); close shrinks fast |
| Idle | Cast button breathes slowly; notification badges wiggle every few seconds |

## Roblox notes
- TweenService covers eased tweens. Springs need a small spring module stepped on RenderStepped (spring constant + damping).
- UIScale is the cheap way to squash a whole button.
- Coin streams: pooled ImageLabels in a top-level ScreenGui, moved along a quadratic Bézier, not new instances per coin.

## Sources
- [Squeezing more juice out of your game design (GameAnalytics)](https://www.gameanalytics.com/blog/squeezing-more-juice-out-of-your-game-design)
- [Instant game feel: springs explained (Game Developer)](https://gamedeveloper.com/game-platforms/instant-game-feel---springs-explained)
- [3 game juice techniques from Slime Road](https://www.gamedeveloper.com/design/3-game-juice-techniques-from-slime-road)
- [Squash and stretch (Josh Comeau)](https://joshwcomeau.com/animation/squash-and-stretch)
- [Disney's 12 principles applied to UI (IxDF)](https://ixdf.org/literature/article/ui-animation-how-to-apply-disney-s-12-principles-of-animation-to-ui-design)
- [Making a game feel juicy with simple effects (itch.io)](https://itch.io/blog/1059831/making-a-game-feel-juicy-with-simple-effects)
- [Where game feel comes from: flash, shake, floating text](https://eastondev.com/blog/en/posts/dev/20260521-game-feedback-feel/)
- [The reward moment is the product](https://dev.to/patilrb/the-reward-moment-is-the-product-43h6)
- [Why winning feels so good: reward design from arcades to Balatro](https://www.psu.com/news/why-winning-feels-so-good-reward-design-from-arcades-to-balatro/)
- [Clicking and rewards in Empires & Allies](https://gamedeveloper.com/design/clicking-and-rewards-in-empires-and-allies)
- [Game feel (Wikipedia)](https://www.wikipedia.org/wiki/Game_feel)
- [Roblox DevForum: achieving button fluidity](https://devforum.roblox.com/t/how-do-i-achieve-this-button-fluidity/2274415)
