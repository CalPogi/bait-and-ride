# Ride and catch

The proposed fight, board jump and catch, playable in the mockup (see [[Gameplay film]]). **Status 2026-12-27: approved ("all looks good now, u can put it now in the game") and written into the game. How it is built: [[Gameplay in the game]].**

![[gameplay-film-5.jpg]]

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
- "a better casting animation. also think about a solution coz casting far away and sudenly it was near doesnt make sense"
- On the burst: "I want the popup animation better"
- On the length: "do u think it's too long for a gameplay?", then "let's go with that" to three lengths and a skip, and "I need more obstacle variations"
- "I shoundt be able to cast in other islands"

## Three lengths (Kiel approved the idea, 2026-12-27)
The rarity sets how long a catch is and how hard it fights. Times are for the mockup's film, from the cast to the catch card.

| | Common, Uncommon | Rare, Epic | Legendary and up |
|---|---|---|---|
| Whole catch | about 17 s | about 27 s | about 38 s |
| Ride, average player | 6 s | 11 s | 14 s |
| Pulls | 1 | 2 | 3 |
| Build-up | straight to the pull | worried face, then the pulls | shadow from above, face, pulls, light out |
| Time stands still | no | 0.75 s | 1.6 s |

- **Skip:** a scene can be skipped once the player has seen it (the chase to the dock, the build-up, the reveal, the card). The ride never can. In the game, remember what was seen for each player.
- The fish is shown at its game size, so a Clownfish is held out in two hands and an Orca is lifted overhead.

## The cast
- Hold: the player steps back, points at the sea and swings the rod behind. The bar goes up and down; light gathers at the tip near the gold.
- Let go: a side view of the step and the whip. The rod lags, then springs past the arm. The camera then chases the bobber, and the water's name changes at each buoy line.
- The power decides the distance. The gold zone is the game's own (88% to 96%, ×1.5).
- Players cast only at their own island. In the game, keep using `CastZone.playerNear(player)`.

## From far to near
The cast lands up to 6.4 km out, but the ride starts at the dock with the fish close by. The fix is that the hooked fish comes to you: the line goes slack, a wake appears on the horizon and races in while the distance counts down, the fish turns hard in front of the dock, and the line snaps tight and pulls the player onto the board. It takes about 2 seconds.

## The two-part catch (the default since 2026-12-28)

Kiel's idea: "as the playing reel the fish from the island, then after the fish reaches the island, the fish will drag the player and it will be the A D mechanics". Everyone gets it. The first version, with steering and reeling at once, is still behind the "Ride" button under Run (in Studio and for the owner, `Controllers/RideSwitch.luau`) and is removed once Kiel has played this one and is happy.

1. **Reel, from the dock.** Only the line bar. In the gold the fish comes closest; above it slower, below it slowest. In a dash it swims out again: let go, which always slackens the line here. A snapped line, or 4 seconds of a slack one, loses it. The card counts the metres to the island.
2. **The drag.** At the island it turns and pulls the player out (the same jump to the board). Only steering, no line bar. Three hearts; a hit takes one and 4 picked-up coins; at zero it gets away. A dash drags the board to its side. It is worn out after a set distance, then the pulls and the catch as before.

| | Common, Uncommon | Rare, Epic | Legendary up |
|---|---|---|---|
| Reel (average test player) | 3 s | 7 s | 11 s |
| Drag | 3 s | 7 s | 11 s |

From Rare up a fish fights in one of three ways, picked at random for now: long runs, quick jerks, or calm and then all at once. Numbers: `Fight.TWO` and `STYLES` in `shared/Fight.luau`. Test: `luau tools/studio-tests/two_test.luau`.

## The ride bar: line tension
- Hold to reel and the tension climbs. Let go and it falls.
- **Gold zone:** the fish tires fastest. On a Common it stays put (62% to 86%). From Epic up it slides to a new place every few seconds, and it is narrower. Below it reeling barely works. Above it, red: the line is about to snap.
- Full bar for a moment: the line snaps and the fish is lost. 0.4 seconds for Common and Uncommon, 0.5 for Rare and Epic, 0.7 from Legendary up. A white strip along the bottom of the bar drains to show the time left.
- **Only what the player can see moves the line:** reeling, a dash, and hitting something (the bar says so). During a dash, letting go is not always enough: the further the board is from the fish, the harder it pulls, so the bar says "Steer with the fish!".
- **Dashes:** the words on the fight card, the lit steering key and the fish itself show the side 0.7 seconds ahead. **No arrows anywhere** (Kiel: "remove the arrow thingy everytime"). Steering the same way softens the pull; staying put makes it spike. Below 40% strength the fish dashes twice in a row.
- **Reeling works in the air**, and tires the fish 1.5 times as fast, so a jump is worth reeling through.
- **Speed:** 44, 55 and 66 studs a second on Common, Epic and Legendary, and up to 22% faster as the fish wears out.
- **Obstacles** get closer together further out. Hitting one jolts the line, slows the board, ends the combo and gives the fish 4% back.

| Obstacle | What it does | From |
|---|---|---|
| Rock | Stands still. Purple crystals in Rare and Epic water, ice in Legendary water. In pairs with a gap from Epic up. | Common |
| Crates | Break when hit: a small jolt, and 3 coins | Common |
| Barrels | Still on Common, drift from Epic up | Common |
| Rope of floats | Closes one side, go round the open end | Epic |
| Rowing boat | Drifts slowly across | Epic |
| Shark fin | Patrols the whole lane | Epic |
| Whirlpool | Drags the board in, only the middle hurts | Epic |
| Tentacle | Bubbles first, then bursts up | Legendary |

- **Ramps** take 9% of its strength and rest the line, but the way to a ramp can be against a dash. That is the choice that keeps it interesting.
- **Deep water** is the time limit: the fish gets away if it is not tired before the end of the lane.
- In the game, rarity sets the level, a better rod could widen the gold zone, and a better ride could steer faster.

Numbers are in `tools/mockup/ride/fight.js`. `node test-fight.js` rides 300 times for each kind of made-up player:

| Player | Common | Epic | Legendary |
|---|---|---|---|
| Only holds reel | 0% | 0% | 0% |
| Does nothing | 0% | 0% | 0% |
| Beginner | 99% | 77% | 45% |
| Average | 100% | 91% | 62% |
| Good | 100% | 97% | 79% |

These are rules playing, not people. Real players decide the final numbers.

## Getting on the board
Crouch at the edge, the board bursts out of the water, a front flip in slow motion, feet meet the board in the air, slam, then the line goes tight and pulls away.

## The build-up
This is the Legendary version; smaller catches use parts of it (see the table above).
1. "It stopped fighting..." Seen from above, a huge soft shadow slides under the small board.
2. Close on the player's worried face. Then the line jerks and nearly pulls them in.
3. Three pulls, each on a "Pull!" prompt and each from its own camera: from the side, from the water, circling a whirlpool. The water glows a better rarity each time (blue, purple, gold).
4. The light goes out and nothing happens for a second. Then the sea lifts the board.

## The catch
1. It bursts out and time stops: a ball of water on a spout, with ribbons of water turning round it. The light inside goes from blue to purple to gold, then cracks through. No fish shape is shown.
2. The ball bursts in every direction and the fish lunges at the camera, facing it, with no rod in the way. The rarity slams in.
3. It rolls, drops into the player's arms, pushes the board under, and is hoisted overhead with its name.

## Sound
No generated sound effects (Kiel). The mockup is silent. When this is built, pick real recorded sounds from Roblox's own audio library in Studio and let Kiel hear them first.

## Keep it a surprise
Under water the fish is a soft smudge that tells only its size. No outline of the kind before the reveal.

Sources: [[Fishing fight references]].
