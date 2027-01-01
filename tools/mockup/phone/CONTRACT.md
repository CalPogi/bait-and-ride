# Fishing on a phone: how the playable mockup is put together

What it has to show (Kiel, 2026-12-31): casting shows only a power bar; Run and Jump go away; press anywhere on the screen;
reeling takes less input and has a better mechanic; the tow screen has nothing on it; the player looks dragged along against
their will; steering is pressing the left or right half of the screen; fishing is harder, and rarity does not decide how hard.

Three plain scripts, loaded in this order: `three.min.js`, `world.js` + `fish-motion.js` (from `../ride`, not changed), `rules.js`, `stage.js`, `play.js`.
No modules, no libraries, no sounds, no arrows drawn on screen, no wood. All shared names are global.

## rules.js: numbers only, runs in node
`new Game({ seed, streak })`, then `game.step(dt, { hold, side, tap })` at a fixed 1/120 s.
- `hold`: a finger, the mouse or Space is down (cast and reel). `side`: -1, 0 or 1 (which half of the screen is held). `tap`: -1, 0 or 1, only on the step where a side is first pressed.
- `game.next()` starts the next fish with the streak kept or lost. `game.events` gets `{ name, at, ... }` for one-off moments; play.js and stage.js read them by index and never remove them.

Fields that the other files may read:
```
phase   'idle' 'power' 'fly' 'wait' 'bite' 'reel' 'yank' 'drag' 'land' 'lost'
t       seconds in this phase      clock  seconds since new Game
power   0..1    gold [.88,.96]     perfect  true after a cast let go in the gold
LAND    distance where the bobber falls (DOCK 247 + 60..180)     flight  seconds in the air
hard    0..1 how hard this fish is        temper 'calm' 'feisty' 'wild'        streak  fish in a row
fish    { r, x, vx, mood }   r is distance from the origin along -z. mood: 'rest' 'warn' 'fight' (used in reel and in drag)
moodT, moodFor   seconds in the mood and how long it lasts
pulling true while reel + hold + the fish gives way      line  1 whole .. 0 snaps      heave  seconds since the last perfect pull (99 if none)
me      { r, x, y, v, vx, lean, air, bump, jerk, jerkDir }   the player on the water. bump: seconds since the last hit (99). jerk: seconds since the fish last wrenched them (99). air: 0..1 through a jump, else 0
hearts  3..0      left  1..0 how much of the drag remains
course  { ramps: [{r,x,s,base,top,h,half}], blocks: [{kind,r,x,half,drift,pace,ph,hit}], coins: [{r,x,y,i,hit}] }   blockX(o, dragClock) as in ../ride/fight.js; dragClock = game.ride
why     'snap' 'away' 'hearts' when lost
YANK 2.1  LAND_FOR 3.2  LOST_FOR 2.2    how long those scenes last; the phase then goes to 'idle' by itself through next()
```
**Reel** (one finger, nothing to aim): the fish takes turns resting and fighting. Hold while it rests and it comes in. Let go while it fights: holding then wears the line out until it snaps, and letting go costs a little distance. `warn` comes just before a fight: the only tell. Press within .30 s after a fight ends and you get a strong pull (`heave`). The bite and the first pull are the same press. It gets away if it swims out too far.
**Drag**: the fish hauls the player along and wrenches them to one side every few seconds (`warn`, then a jerk). Pressing a half of the screen leans that way; a quick tap is a nudge.
**How hard**: from the fish's temper (picked at random, the same odds for every rarity) and the streak. Nothing about rarity enters rules.js.

## stage.js: the 3D picture
`await buildStage()` once, `drawStage(game, renderer, cam, dt)` each frame. Keeps its own smoothed values. Never changes `game`.

## play.js + index.html: screen, fingers, loop
Reads the finger, steps the rules, calls drawStage, draws the few things on the screen.
