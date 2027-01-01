# One whole catch

**Approved 2027-01-01, being built into the game.** Film of the first part: `/mnt/project-files/fishing-on-a-phone/cast-and-reel-3.mp4`. Replaces [[Fishing on a phone]] after Kiel turned that one down.

| Part | Where it comes from |
| --- | --- |
| Throw: side view, then the camera chases the hook | The film Kiel approved on 2026-12-27, same cameras ([[Ride and catch]]) |
| Screen: only the power bar, no Run or Jump, press anywhere | Kiel, 2026-12-31 |
| Reeling: the tug-of-war below | **Claude's own idea**, waiting for Kiel |
| The pull off the dock, below | Kiel, 2027-01-01: "it should be like the fish really pulled the player out its place". The steps are Claude's |
| Ride: the wave | [[Surf wave]], being redone against Kiel's reference clip |
| Catch: thrown off the lip with the fish | Claude's own idea; approved by Kiel in the film on 2027-01-01 ("the whole catch works for me") |

## Reeling: a tug-of-war
The same two presses as the ride: left half, right half.
- The fish runs to one side. Hold the **other** side: the rod bends over, the line goes gold and the fish comes in.
- It thrashes on the spot, seen from the water. Let go, or the line wears out. The line goes red and the edge of the screen with it. No bar.
- Worn in, the line goes slack for a second, then it pulls the player off the dock.

Numbers and rules: `tools/mockup/catch/duel.js`; `node test-duel.js` tries them. At middle difficulty it takes 9 to 13 s. Good players win nearly always, average ones 82%, slow ones 10%, which is **too hard for beginners**: tune before building. Holding one side, mashing or doing nothing never wins. **The game has its own, softer numbers:** `Fight.DUEL` in `game/src/shared/Fight.luau`, results in [[Ride and catch]].

## The pull: nobody jumps
The approved film's leap (crouch, somersault, board meets the feet) read as "the player jumped with the surf board". Every move must now follow the line.
1. The line goes dead: the player falls back, arms flailing, finds their feet, creeps forward and peers. The dock shakes. (Kiel sent the old standing shot back: "fix this part as well".)
2. The fish bolts and the line snaps tight. Arms and rod go first, the body a beat later.
3. Heels plough down 7 studs of planks in three tugs: leaning far back, feet scrambling, rod bent double, line red, scrape marks, wood chips and dust. No water on dry planks.
4. Off the edge, one hand catches the corner post. Stretched between post and fish, the hand slips twice, then goes (Claude's idea, 2027-01-01). Flies low and flat, no flip.
5. Chest on the water, one skip, dragged through spray onto the board that lies off the dock.
6. The pull itself brings them up to their feet. They stand for the ride.
7. No cut into the ride (Kiel: "the transition from this to this isnt smooth"): one camera move, the same wake fading, the fish swinging over to its place, coins rising out of the sea.

Times and paths: `show.js`, from `LULL` to `draw_drag`. About 2 s quiet and 5.4 s of pull.

### Five ways off the dock
Kiel, 2027-01-01: "do multiple variant of that animation where the fish pulls the player". Shown in `/mnt/project-files/fishing-on-a-phone/five-pulls.mp4`, waiting for Kiel's pick; Claude proposes one at random per catch.
1. Grabs the post (the steps above). 2. Ripped off at once: no warning, flat flight, four skips. 3. Belly slide: flat on the chest down the planks. 4. Over the rope: the fish cuts sideways, cartwheel over the side rope. 5. Runs for it: off the end, on through the air, across the water.

All share the bolt, the line snapping tight, the board in the water and the pull up to standing. Each is one entry in `PULLS` in `show.js` (path of the hips, tilt, pose, camera); `PULLS=1` films them one after another.

## Rebuild the film
`sh tools/mockup/catch/kit.sh OUT WAVE_KIT BUILT`, then `SITE=OUT node tools/mockup/catch/shoot.js film FRAMES_DIR PART PARTS` ffmpeg joins them at 30 a second.

## On the new big wave (2027-01-01, waiting for Kiel's look)
- Whole film, 47 s: throw 0, reeling 7.9, line goes dead 16.1, pulled off the dock 18.1, wave 25, catch 38.2. Video: `whole-catch.mp4` in the project files, folder `fishing-on-a-phone`.
- The ride has coins and the tube, no obstacles: the reference clip has none. Kiel has not decided on that.
- The catch stays on the real sea: launch off the lip, line pulls the fish out of the wave, "?" build-up, fish lands in the hands, splash down with the wave breaking behind. Claude's own idea, like the tug-of-war reeling.
- The landing height follows the real swell (`water_at`), or the player sinks into it. Round cartoon drops are turned into soft spray there (`soften`).

## Realistic water, one straight shot (approved 2027-01-01: "the whole catch works for me and I love the sea")
- Videos: `whole-catch-3.mp4` (49 s) and `five-pulls-2.mp4` (25 s), same folder. Throw 0, reeling 7.9, line goes dead 16.1, pulled off 18.1, ride 23.5, catch 39.9.
- Water and sky of the wave kit in every scene (`realwater.js`); everything else stays cartoon.
- No cut between drag and ride: the player is towed over flat water, the big wave comes in from the left and lifts them.
- Pull 4 is now "Whipped side to side"; "Over the rope" is gone (Kiel: "change the over the rope in 5 pulls").
- "?" build-up (`burst.js`): a ball of sea water on a spout, three kicks that change its colour by rarity, sucked in, then it bursts. Claude's own idea.

### Wave numbers
- 1 stud = 0.28 m, so gravity is 35 studs/s².
- Open sea: five wave trains, third-order Stokes shape (sharp tops, flat valleys), speed = sqrt(g L / 2 pi).

| Length (studs) | Speed (studs/s) |
|---|---|
| 230 | 35.8 |
| 150 | 28.9 |
| 96 | 23.1 |
| 61 | 18.4 |
| 39 | 14.7 |

- Steepness about 0.02, far under the breaking limit of 1/7, so the open sea has no white caps.
- Big wave: 60 studs (about 17 m), 69 studs/s, from sqrt(2.28 g h). Shore wave: 8 studs, 25 studs/s.
- Foam only where a wave breaks. The water surface stays in place while the wave passes through it, so it streams up the face.
- Not physics: the curl and tube follow Kiel's clip, and the rider's jumps are timed for the film.
- Not tested: how close Roblox gets to this water, and phones.

## Two pulls redone (approved 2027-01-01: "that works")
Kiel: "make the run for it pull animation better. same with grabs the post". Videos: `two-pulls-redone.mp4`, `five-pulls-3.mp4`, same folder.
- **Grabs the post** (3.2 s on the dock): dragged past the corner post, hooks it with one arm, dead stop. The body whips out like a pendulum round the hand, then hangs stretched between post and fish. The grip goes elbow, wrist, fingertips, one jerk of the fish each. Looks at the hand, at the fish, at the hand again. The post leans with the pull and springs back when the fingers go. One side for the camera the whole way.
- **Runs for it** (1.6 s on the dock): chest torn forward, legs chase it. Every step is planted and does not slide. Heels brake once and lose, three longer steps, the last foot finds no dock. Falls at real gravity while the legs keep going, then runs over the water onto the board. No crouch and no push-off, or it reads as a jump.
- For both: face, hat and rod change with each beat; no cut after the first second.

## One camera on the sea (2027-01-01, `whole-catch-4.mp4`, waiting for Kiel's look)
Kiel: "maybe remove the sudden camera change while the player is in the ocean before the fish stops moving".
- From the drag until the fish hangs still in the "?" ball there is no cut. The camera stays behind the player for the whole ride, jumps and tube included.
- At the last jump it swings round to the side in 1.7 s, at the speed of the jump, and is there when the fish stops.
- The only jump left after that is the burst that shows the fish. Use the same rule in the game.

## Building it (2027-01-01)
Kiel: "it lacks info on where and how far is the hook is going", "also put info on how heavy that fish is", then "dont make the video, just straight up build it and put it in the game". So: no more films, this goes into the game. Not a yes to uploads or publishing.
- **Throw:** from the release until the bite, metres counting up at the top, under it a tag with the water the hook is over in that water's colour, popping at each buoy line. A ring with soft light waits on the water where it lands (Claude's idea). Nothing but the bar while charging. Drawn in `show.js` (`hud`, `landing_mark`).
- **Weight:** exact kilos count up when the fish lands in the arms, rounded and short when it is hooked, so the kind stays a secret.
- **Order:** reeling, pulls, camera, throw, weight; then the sea and the wave ride, when the Roblox water test is done. Until then the ride after the pull is the one in the game now.

- **Wave ride rules** (`game/src/shared/Surf.luau`, run by `Fight.luau`): left climbs, right drops. Over the lip is a jump and pays jump coins; leaving the tube pays two coins a second. In the tube a clear stretch of wall slides up and down; outside it for 0.35 s, or too long at the foot, costs one of three hearts. What comes when: "A different ride every time" below. The clear stretch and the hearts are Claude's idea.
- **How the ride looks** (`client/Ride/Surfing.luau`): places player, fish, coins and camera on the wave from [[Surf wave]]'s sea (`client/Sea`). The wave comes in from the left during the pull and carries the player after 1.6 s. Over, it dies down in 1.6 s and the board lies on the calm sea for the "?" and the catch. **Not as in the film yet:** the film throws the player off the lip with the fish. Where the sea cannot run (no mesh permission) the same ride goes left and right on flat water.
- **The ending** (`client/Ride/Lip.luau`, called by `Show.luau` where the sea runs): a won ride shoots up the wall for 0.45 s, then the film's throw: over the lip, "?" for 2 s (Common and Uncommon skip it), burst, fish in the arms, landing 205 studs in front of the wave. No "Pull!" presses there, as in the film. On flat water the older ending with the pulls stays. Not played in Studio yet.
- **The "?"** (`client/Ride/Boil.luau`): the film's ball of sea water over a whirlpool, made of the sea's pictures on the device. `Props.orb` is the plain one where the sea can't run. Spray from 0.24 studs up is a soft puff instead of a white ball (`Stage.soften`). Not seen in Studio yet.
- **No weight when hooked** (Kiel, 2027-01-01: "dont tell the player how heavy it is in the start"). Only the exact kilos at the catch.
- **Checks without Studio:** `luau tools/studio-tests/fight_test.luau` (results below), `luau tools/studio-tests/ride_plan.luau` (rides differ, there is always a way through, one held key loses) and `lune run tools/studio-tests/surfing_look.luau` (board never leaps, camera never under water). Not played in Studio yet.

## A different ride every time (2027-01-02, `Surf.plan`)
Kiel, after playing version 305: "the run is too easy and the wave are too consistent to the point it's the same run every time the player plays, also I want it to be longer".
- **Sections**, drawn by the fish's luck, never the same twice in a row, each tighter towards the end of the ride:
  - *open*: coins in one of five lines, time for a jump
  - *tube*: 1.4 to 4.2 s; its clear stretch wanders, sways, waits and leaps, or slides to one side
  - *foam*: two to five heaps of white water, each leaving another way past: up and down, stairs, anywhere, or round an island
  - *squeeze*: one long lane between white water that climbs or drops
  - *pull*: the fish drags the board up and down again and again
- **Length:** about 14, 20 and 28 s (was 7, 12, 16), and 12, 26 and 38% faster at the end. Nearly every ride has white water.
- **White water** is drawn by `Sea/Froth.luau`: thin along the lip and the foot at first, closing in until a second before the player is there. Jumping over it works.
  Flat on the wall it showed too late, because the wall ahead is seen almost along its face, so soft foam stands up from it (`heaps` in `client/Ride/Surfing.luau`). Above, near the lip, a steep wave still hides it until the player is close; the coins lead the way.
![[white-water-in-studio.jpg]]
- **Hearts:** three, and one comes back after 5 s without a fall. After a jump the left key must be let go before the next, and hanging on to the lip costs hearts.
- **Made-up players** (150 catches each), both parts together:

| Player | Short ride | Middle | Long ride |
|---|---|---|---|
| Beginner | 82% | 48% | 18% |
| Average | 100% | 92% | 75% |
| Good | 100% | 100% | 100% |

![[four-rides-at-3s.jpg]]
Four catches in Studio, each about 3 s into the ride.
- Each ride has its own wave too: `form` holds its height (45 to 80 studs), steepness, wildness and where its peaks come. It is drawn more often far from the middle, so two waves look different. See [[Surf wave]].

## The whirlpool under the "?" (2027-01-02)
Kiel, on the ribbons that hung off the ball's left side: "the whirlpool couldve been better, center it".
- **Second try (2027-01-02).** Kiel on the first funnel (place version 315): "whirlpool animation looks shi". Its foam was four even stripes that turned as one stiff piece, like a screw or a barber pole, on a wide flat disc. Now it moves as in the approved film: a thick column of torn white water that shoots up into the ball, straight under it.
- Rules for its movement: nothing turns as one piece. The inner foam climbs at 24 studs/s and turns 2.6 rad/s, the outer layer at 0.72 and 0.58 of that. The outline is lumps that travel up with the water. The column swings like a hose with both ends under the ball. Foam is measured in studs, so it never stretches when the column shrinks.
- **Third pass, the foam.** In Studio (version 326) the second try was still a flat white paper cone with a clean cut under the ball. Now it has its own picture (`Sea.Pictures.column`): blots of the film's size, twice as long as wide, repeating both ways, so there is no seam, stripe or mirror. The foam runs on past the blue water, outside the ball and up around its lower side, and ends in tongues, so no edge shows there.
- Every kick adds speed and sends a swell up; drops tear off its side and fall back, spray circles its foot; at the end the ball drinks it up. The camera stays close, as in the film.
- Learned from: [tornado effect](https://80.lv/articles/creating-a-tornado-in-unity/) (inner layers faster than outer, outline pushed by moving noise), [water effects](https://80.lv/articles/making-layered-water-vfx-inspired-by-avatar-the-last-airbender) (foam where water meets air, layers out of step), [waterspouts](https://education.nationalgeographic.org/resource/waterspout/) (spray ring at the foot).
- The film above, the game's shape below (drawn outside Studio, 15 pictures a second): ![[whirlpool-film-above-game-below.jpg]]
- **Tuned in Studio (2027-01-02).** Two layers of foam covered each other's holes and the column became a white paper tube. So now there is one layer, over the blue water inside. Large gaps are torn into it (`hole`) and travel up with the water. The foam glows at a fifth of the wake's strength and its colour is a light grey: brighter than that, all of it turns flat white. At the end the column thins out to a thread (`wide`) instead of leaving a stump, and spray hides where it enters the ball.
- Film on top, place version 315 in the middle, now at the bottom: ![[whirlpool-film-315-now.jpg]]
- **Third pass tuned in Studio (place version 338).** The foam's colour and the fading at its ends did nothing: Roblox ignores the colours and alpha of a mesh's points under a see-through SurfaceAppearance (tested with five strips in Edit). So the tint is now on the picture (`FOAM`), and the foam's upper edge itself is cut into tongues (`tongue`, 0.64 to 1 of the ball's half height below its middle). The picture goes round twice and covers 8.5 studs of height, which gives blots of the film's size. The blue water stays as wide as the foam, or rags hang beside the ball.
- Film on top, place version 326 in the middle, 338 at the bottom: ![[whirlpool-film-326-now.jpg]]
- The whole "?" at 12 pictures a second: full sea ![[whirlpool-in-studio-12-a-second.jpg]] light sea ![[whirlpool-light-sea-12-a-second.jpg]]
- Still different from the film: the blots are more streaky and the blue between them lighter, the ball is smoother and bluer without the foam net inside, at the strongest kick the foam's corners stand out a little beside the ball.
- Cost in version 338: `Boil.draw` 1.65 ms a frame at 28.6 fps on the full sea, 1.74 ms at 33.2 fps on the light sea, on Kiel's laptop while the "?" shows. Drawing the foam's picture takes 0.12 to 0.19 s spread over 5 to 7 frames, the slowest 33 ms.
- Look at it without Studio: `tools/studio-tests/whirlpool.luau` and `whirlpool.py`.

## Losing the ride: a wipeout (2027-01-02)
Kiel, on the stiff rider on a suddenly flat sea: "wtf is this animation in this state". Now (`client/Ride/Spill.luau`, 4.7 s):
- 0 to 1 s: thrown off the board, a turn and a half down the wall, the board shoots away, the lip comes down and, from 0.45 s on, when the throw has been seen, white water closes in until the picture is white.
- Behind the white the wave is gone and the calm sea is back, so the wave never shrinks on screen; that shrinking gave the hard straight edge between two waters.
- 1.5 s: the head comes up beside the floating board; shakes the water off; the fish swims out to sea and jumps twice; "It got away!" at 1.9 s; the head drops.
- In Studio at 10 pictures a second: full sea ![[wipeout-full-sea.jpg]] light sea ![[wipeout-light-sea.jpg]]
- The first 1.2 s since version 338, the throw is seen before the white: ![[wipeout-first-1-2-s.jpg]] A straight edge between two waters still shows for about 0.3 s, low in the picture, just before the white.
- With the white from 0.56 s (2027-01-02, a Rare lost on hearts, every picture of a 30-a-second recording): the throw and the tumble are seen, and that edge no longer shows. In the last 0.1 s the spray cloud's lower side is cut straight where it meets the water, faint behind the white.
- Seen in version 326: when the last hit comes inside thick white water, the throw off the board is hidden behind a round white cloud. Of the fish only its wake and splashes show, not its shadow or body.
- Check: `lune run tools/studio-tests/spill_look.luau`. Losing while reeling at the dock is as before.

## Pictures of the approved film, to compare the game with
Left to right, top to bottom: reeling and the catch at 4 pictures a second, the five pulls at 5.
![[reeling-film.jpg]]
![[five-pulls.jpg]]
![[five-pulls-4-5.jpg]]
![[catch-film.jpg]]

## A and D everywhere in the run (Kiel, 2027-01-01)
"I should be able to move A D during the run." **Why:** dead keys feel broken. So they steer from the moment the player is in the water, while the wave comes in, and at half strength while knocked over.

## Played in Studio next to the film (2027-01-02, place version 305, full sea)
![[side-by-side.jpg]]
Film left, game right, 19 moments; single pictures are in `_attachments/game-vs-film/`. This replaces the "not played in Studio yet" notes above.
- **Foam of the trail:** round holes of many sizes, fading at both ends. Foam positions wrap for the whole trail at once (`Sea/Wake.luau`), never point by point, or it squeezes into dots for a moment.
- **Foam behind the dragged player** leans with the water (`Show.luau`, `foam`): lying flat, one half went under on a swell.
- **Water normals** turn with the camera for every normal the fixed mesh has (`Sea/Sheet.luau`); fixed copies keep one per point, and the ones left behind turned near water grey.
- **Camera after a jump** never lets the player get further than 0.38 radians from the middle (`Surfing.view`).
- **Known differences** (all 19 pictures are from one catch at `TestSmooth` 0, the full sea):
  - the throw shows the metres and the water's tag, which Kiel asked for; hearts, coin texts, the Skip button and Roblox's own buttons are on screen too
  - fewer islands and ships on the horizon, and other ones
  - less spray on the wave's face and along its crest (27, 28.5, 34.5, 40.5), and the wall behind the rider is darker more often
  - the sun's path on the water is weaker in the ride, the foam is whiter
  - hardly any white water round the posts when the player is dragged (19.5)
  - the "?" ball is rounder and bluer, with more glow
  - 21 to 32 frames per second on Kiel's laptop, and there the light sea takes over by itself after a while: see [[Performance]]
