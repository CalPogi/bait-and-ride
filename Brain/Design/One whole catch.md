# One whole catch

**Proposal, 2027-01-01. Not in the game.** Film of the first part: `/mnt/project-files/fishing-on-a-phone/cast-and-reel.mp4`. Replaces [[Fishing on a phone]] after Kiel turned that one down.

| Part | Where it comes from |
| --- | --- |
| Throw: side view, then the camera chases the hook | The film Kiel approved on 2026-12-27, same cameras ([[Ride and catch]]) |
| Screen: only the power bar, no Run or Jump, press anywhere | Kiel, 2026-12-31 |
| Reeling: the tug-of-war below | **Claude's own idea**, waiting for Kiel |
| Leap onto the board, standing | The approved film |
| Ride: the wave | [[Surf wave]], being redone against Kiel's reference clip |
| Catch: thrown off the lip with the fish | **Claude's own idea**, drafted, not shown. It needs the new wave |

## Reeling: a tug-of-war
The same two presses as the ride: left half, right half.
- The fish runs to one side. Hold the **other** side: the rod bends over, the line goes gold and the fish comes in.
- It thrashes on the spot, seen from the water. Let go, or the line wears out. The line goes red and the edge of the screen with it. No bar.
- Worn in, the line goes slack for a second, then it pulls the player off the dock.

Numbers and rules: `tools/mockup/catch/duel.js`; `node test-duel.js` tries them. At middle difficulty it takes 9 to 13 s. Good players win nearly always, average ones 82%, slow ones 10%, which is **too hard for beginners**: tune before building. Holding one side, mashing or doing nothing never wins.

## Rebuild the film
`sh tools/mockup/catch/kit.sh OUT WAVE_KIT BUILT`, then `SITE=OUT node tools/mockup/catch/shoot.js film FRAMES_DIR PART PARTS` with `FRAMES=606 SHORT=1` for the first part; ffmpeg joins them at 30 a second.
