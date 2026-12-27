# Gameplay film

A 51 second, silent animated mockup of one catch, which can also be played at three levels: cast, bite, hook, board jump, ride, build-up, leap, catch card, tank. Kiel asked for the first version on 2026-12-27 ("give me like a animation mockup of the idea we had in mind and Ill see if I like it") and for a harder ride and a tenser catch the same day; the design is in [[Ride and catch]]. **Nothing in it is built in the game yet.**

![[gameplay-film-3.jpg]]

## What it shows
- The real map, seen from plot 2's lane, with the fish-style textures from [[World textures]] and the Golden Turtle from [[Fish models]].
- Prices follow the game code: ramps pay 3M, 6M, then 9M with the combo; the Huge turtle sells for 50M and earns 375K a second.
- **Made up for the film:** sea coins at 200K each, the spins, the rocks and barrels in the lane, five extra ramps from 860 studs out, and the player's look.

## What the game has today
The ride is a timer (`TOW_SECONDS`) and a stamina bar. The player never moves, and the steer buttons count as ramp hits without the server checking where the player is. There is no line, bobber, fish shadow, splash or sound. See [[What the game needs]].

## Rebuild it
Files are in `tools/mockup/ride/`.
1. `python3 build_kit.py OUT` packs the map pieces, textures and menu art.
2. Copy `*.js` (not `shoot.js` or `test-fight.js`), `index.html` and everything in `fish/` into `OUT`. The fish files were taken from the design board, so refresh them from there when a model changes.
3. Add `three.min.js` from the npm package `three@0.160.0` (`build/three.min.js`).
4. Serve `OUT` over http. `fight.js` holds the ride's rules and numbers, `film.js` the timing, the poses and the cameras; `world.js` holds how things look.
5. `shoot.js` takes stills at chosen seconds. For the video, take one every 1/30 s and join them with ffmpeg.
