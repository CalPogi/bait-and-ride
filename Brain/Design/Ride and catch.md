# Ride and catch

The proposed fight, board jump and catch, playable in the mockup (see [[Gameplay film]]). **Status 2026-12-27: waiting for Kiel's look. Not in the game.**

![[gameplay-film-2.jpg]]

## What Kiel asked for (2026-12-27)
- "better animation when fish is getting catched, I need anticipation"
- "a better mechanic regarding that ride bar yeah? something that keeps the thing challenging"
- "I also need a better animation when he gets on the board"
- "make sure the sihlouette of the fish not that obvious"

## The ride bar: line tension
- Hold to reel and the tension climbs. Let go and it falls.
- **Gold zone** (62% to 86%): the fish tires fastest. Below it reeling barely works. Above it, red: the line is about to snap.
- Full bar for 0.4 seconds: the line snaps and the fish is lost.
- **Dashes:** arrows show the side 0.7 seconds ahead. Steering the same way softens the pull; staying put makes it spike. Below 40% strength the fish dashes twice in a row.
- **Ramps** take 9% of its strength and rest the line, but the way to a ramp can be against a dash. That is the choice that keeps it interesting.
- **Deep water** is the time limit: the fish gets away if it is not tired before the end of the lane.
- In the game, rarity sets the level, a better rod could widen the gold zone, and a better ride could steer faster.

Numbers are in `tools/mockup/ride/fight.js`. `node test-fight.js` rides 300 times for each kind of made-up player:

| Player | Easy | Medium | Hard |
|---|---|---|---|
| Only holds reel | 0% | 0% | 0% |
| Does nothing | 0% | 0% | 0% |
| Beginner | 99% | 80% | 5% |
| Average | 99% | 88% | 35% |
| Good | 100% | 94% | 65% |

These are rules playing, not people. Real players decide the final numbers.

## Getting on the board
Crouch at the edge, the board bursts out of the water, a front flip in slow motion, feet meet the board in the air, slam, then the line goes tight and pulls away.

## The catch
1. The fish stops. Bars close in, the sea goes quiet, two heartbeats.
2. Three pulls, each on a "Pull!" prompt. The water glows a better rarity each time (blue, purple, gold) and boils more.
3. It bursts out and the picture freezes: a ball of water with a "?".
4. The fish shows, the rarity slams in, and the player catches it overhead.

Rarer fish should get the long version and Commons a short one, so it does not get old.

## Keep it a surprise
Under water the fish is a soft smudge that tells only its size. No outline of the kind before the reveal.

Sources: [[Fishing fight references]].
