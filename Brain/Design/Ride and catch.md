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
The rarity sets how long a catch is and how hard it fights. 

| | Common, Uncommon | Rare, Epic | Legendary and up |
|---|---|---|---|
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

## The fight: reel, then the drag
Kiel's idea (2026-12-28): "as the playing reel the fish from the island, then after the fish reaches the island, the fish will drag the player and it will be the A D mechanics". It replaced the first ride, where players steered and reeled at once; that one is in the git history before this date. It also answers "casting far away and sudenly it was near doesnt make sense": the player brings the fish in.

1. **Reel, from the dock: a tug-of-war** (since 2027-01-01, from [[One whole catch]]). Steering is the only press.
   - The fish swings round and runs to one side: hold the **other** side and it comes in. It thrashes on the spot: let go.
   - Pulling with it, or pulling in a thrash, wears the line. Doing it right heals it slowly. Worn through, it snaps. No bar; the line turns red. Out past 84 studs the fish is gone.
   - A change can be answered up to 0.3 seconds late without harm.
   - Every fish has a random temper, whatever its rarity (Kiel: difficulty "should not be based on the rarity"): a wild one runs in shorter bursts, wears the line faster and fools you more often. Rarity only makes the fight longer.
> The flat drag below, with its obstacles and ramps, is replaced in the code by the ride on the big wave (2027-01-01), see [[One whole catch]].

2. **The drag.** At the island it turns and pulls the player onto the board and out to sea. Only steering, no line bar.
   - Three hearts. A hit takes one, up to 4 picked-up coins and the combo, and slows the board. At zero the fish gets away.
   - A dash drags the board to its side. The words on the card say which way. **No arrows anywhere** (Kiel: "remove the arrow thingy everytime").
   - It is worn out after a set distance: 80, 367 or 747 studs, counted from where the pull off the dock ends (r = 315). Then the pulls and the catch.
   - Speed: 44, 55 and 66 studs a second, and up to 22% faster towards the end. Obstacles get closer together further out.

| Obstacle | What it does | From |
|---|---|---|
| Rock | Stands still. Purple crystals in Rare and Epic water, ice in Legendary water. In pairs with a gap from Epic up. | Common |
| Crates | Break when hit, cost no heart and give 3 coins | Common |
| Barrels | Still on Common, drift from Epic up | Common |
| Rope of floats | Closes one side, go round the open end | Epic |
| Rowing boat | Drifts slowly across | Epic |
| Shark fin | Patrols the whole lane | Epic |
| Whirlpool | Drags the board in, only the middle hurts | Epic |
| Tentacle | Bubbles first, then bursts up | Legendary |

- **Ramps** pay jump coins, more for each jump in a row without a hit. A Common drag is too short for one.

Numbers are in `game/src/shared/Fight.luau`. `luau tools/studio-tests/fight_test.luau` plays 300 times for each kind of made-up player (caught; seconds of reeling and dragging):

| Player | Common, Uncommon | Rare, Epic | Legendary up |
|---|---|---|---|
| Does nothing | 0% | 0% | 0% |
| Always holds one side | 34% | 22% | 13% |
| Beginner (0.45 s late, 22% wrong side at first) | 84%, 9 + 2 s | 79%, 12 + 6 s | 64%, 14 + 10 s |
| Average | 100%, 7 + 2 s | 99%, 9 + 6 s | 99%, 11 + 10 s |
| Good | 100%, 6 + 2 s | 100%, 7 + 6 s | 100%, 9 + 10 s |

These are rules playing, not people. Real players decide the final numbers.

## Pulled off the dock (2027-01-01, built and played through in Studio)

![[new-catch-in-game-2027-01-01.jpg]]

The player never jumps or pushes off: the line goes tight and the fish takes them. One of five at random, never the same twice in a row: grabs the post, ripped off at once, belly slide, whipped side to side, runs for it. Code: `client/Ride/Pulls.luau`; the reeling's look is in `client/Ride/Tug.luau`.
- The camera stays behind the player the whole ride and swings to the side only once the fish hangs still.
- Weight: a rounded guess when hooked ("Feels heavy… about 10 kg"), the exact kilos counting up in the arms, "New record!" when it is one.
- **Almost nothing on the screen** (Kiel, 2026-12-31: "Too much input"): reeling shows only a soft white glow on the half that is pressed and the red edge; the drag only three small hearts. No cards, bars, metres, keys or instructions. New players get words from the tutorial.
- The dock is one mesh, so the post cannot bend alone: the whole end of the dock gives toward the fish with each jerk, on that player's screen only.
- The camera walks round the player (`Num.orbit`) and never lerps past them. Cuts are allowed on the dock, none from the water on.
- No thumbstick during a catch: the left and right half of the screen steer, or A and D.
- Studio only: player attributes `TestPull` (1 to 5) picks the pull; `TestPilot` plays by itself, `"worn"` or `"away"` loses the fish while reeling.

## Getting on the board
Crouch at the edge, the board bursts out of the water, a front flip in slow motion, feet meet the board in the air, slam, then the fish pulls away.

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
