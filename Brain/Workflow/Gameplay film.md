# Gameplay film

A 35 second animated mockup of one catch: cast, bite, hook, ride, two jumps, leap, catch card, tank. Kiel asked for it on 2026-12-27 ("give me like a animation mockup of the idea we had in mind and Ill see if I like it"). Waiting for Kiel's look. **Nothing in it is built in the game yet.**

![[gameplay-film-2026-12-27.jpg]]

## What it shows
- The real map, seen from plot 2's lane, with the fish-style textures from [[World textures]] and the Golden Turtle from [[Fish models]].
- The cast lands 6.4 km out, in Legendary water. The fish pulls the player back out along that lane.
- A and D steer between coins and into ramps. A ramp hit tires the fish and pays.
- Prices follow the game code: ramps pay 3M, then 6M with the combo; the Huge turtle sells for 50M and earns 375K a second.
- **Made up for the film:** sea coins at 200K each, the spin on the second jump, and the player's look.

## What the game has today
The ride is a timer (`TOW_SECONDS`) and a stamina bar. The player never moves, and the steer buttons count as ramp hits without the server checking where the player is. There is no line, bobber, fish shadow, splash or sound. See [[What the game needs]].

## Rebuild it
Files are in `tools/mockup/ride/`.
1. `python3 build_kit.py OUT` packs the map pieces, textures and menu art.
2. Copy `*.js` (not `shoot.js`), `index.html` and everything in `fish/` into `OUT`. The fish files were taken from the design board, so refresh them from there when a model changes.
3. Add `three.min.js` from the npm package `three@0.160.0` (`build/three.min.js`).
4. Serve `OUT` over http. `film.js` holds the timing, the ride path, the poses and the cameras; `world.js` holds how things look.
5. `shoot.js` takes stills at chosen seconds. For the video, take one every 1/30 s and join them with ffmpeg.
