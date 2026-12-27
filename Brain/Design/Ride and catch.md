# Ride and catch

The proposed fight, board jump and catch, playable in the mockup (see [[Gameplay film]]). **Status 2026-12-27: waiting for Kiel's look. Not in the game.**

![[gameplay-film-3.jpg]]

## What Kiel asked for (2026-12-27)
- "better animation when fish is getting catched, I need anticipation"
- "a better mechanic regarding that ride bar yeah? something that keeps the thing challenging"
- "I also need a better animation when he gets on the board"
- "make sure the sihlouette of the fish not that obvious"
- "I cant reel it mid air"
- "make the reel moving to add challege but maybe only in medium up"
- "a better animation for the build up and catch as well"
- "the harder it is, the faster it gets, and the obstacles becomes harder while reeling it"
- "I dont want ai slop sound effects"

## The ride bar: line tension
- Hold to reel and the tension climbs. Let go and it falls.
- **Gold zone:** the fish tires fastest. On Easy it stays put (62% to 86%). On Medium and Hard it slides to a new place every few seconds, and it is narrower. Below it reeling barely works. Above it, red: the line is about to snap.
- Full bar for 0.4 seconds: the line snaps and the fish is lost.
- **Dashes:** arrows show the side 0.7 seconds ahead. Steering the same way softens the pull; staying put makes it spike. Below 40% strength the fish dashes twice in a row.
- **Reeling works in the air**, and tires the fish 1.5 times as fast, so a jump is worth reeling through.
- **Speed:** 43, 54 and 66 studs a second on Easy, Medium and Hard, and up to 22% faster as the fish wears out.
- **Obstacles:** rocks, and barrels that drift sideways on Medium and Hard. They get closer together further out, and come faster and denser at each level. A hit jolts the line, slows the board, ends the combo and gives the fish 4% back.
- **Ramps** take 9% of its strength and rest the line, but the way to a ramp can be against a dash. That is the choice that keeps it interesting.
- **Deep water** is the time limit: the fish gets away if it is not tired before the end of the lane.
- In the game, rarity sets the level, a better rod could widen the gold zone, and a better ride could steer faster.

Numbers are in `tools/mockup/ride/fight.js`. `node test-fight.js` rides 300 times for each kind of made-up player:

| Player | Easy | Medium | Hard |
|---|---|---|---|
| Only holds reel | 0% | 0% | 0% |
| Does nothing | 0% | 0% | 0% |
| Beginner | 95% | 77% | 38% |
| Average | 99% | 94% | 51% |
| Good | 100% | 98% | 73% |

These are rules playing, not people. Real players decide the final numbers.

## Getting on the board
Crouch at the edge, the board bursts out of the water, a front flip in slow motion, feet meet the board in the air, slam, then the line goes tight and pulls away.

## The build-up
1. "It stopped fighting..." Seen from above, a huge soft shadow slides under the small board.
2. Close on the player's worried face. Then the line jerks and nearly pulls them in.
3. Three pulls, each on a "Pull!" prompt and each from its own camera: from the side, from the water, circling a whirlpool. The water glows a better rarity each time (blue, purple, gold).
4. The light goes out and nothing happens for a second. Then the sea lifts the board.

## The catch
1. It bursts out and the picture freezes: a ball of water with a "?".
2. The camera cuts to the front. The fish faces it, with no rod in the way, and the rarity slams in.
3. It rolls, drops into the player's arms, pushes the board under, and is hoisted overhead with its name.

Rarer fish should get the long version and Commons a short one, so it does not get old.

## Sound
No generated sound effects (Kiel). The mockup is silent. When this is built, pick real recorded sounds from Roblox's own audio library in Studio and let Kiel hear them first.

## Keep it a surprise
Under water the fish is a soft smudge that tells only its size. No outline of the kind before the reveal.

Sources: [[Fishing fight references]].
