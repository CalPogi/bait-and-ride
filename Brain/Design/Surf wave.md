# Surf wave

**Proposal, 2026-12-31. Not in the game: Kiel wants to see it on the design board and say yes first** (section 14, a film of 18 seconds; also `/mnt/project-files/surf-and-boss/surf-ride.mp4`). Kiel asked for "a better water system, a wave with like surfing", like the Ref 13 pictures in section 9 of the board. The wave comes before [[Boss chase]].

## What the player does
The drag part of [[Fishing on a phone]] happens on one big curling wave.
- The hooked fish is only a dark shape under the wall. It pulls the player along by the line, so the board moves by itself.
- Hold the left or right half: left climbs the wall, right drops down. A quick tap nudges. Last finger wins. A, D and the arrows do the same.
- **Off the lip**: climbing over the top throws the player into the air, like a ramp. No jump button: Kiel wants no buttons on the tow screen.
- **Tube**: the lip races over the player for about 6 seconds with an "In the tube" timer. Longer inside means more coins.
- Too low when the lip lands: a splash and 1.2 s at about half speed. The ride goes on.

Claude's numbers, not Kiel's: wave 24 studs high, 46 studs a second, fish about 30 studs ahead, big air +25 coins, tube 10 coins a second. They must be fitted to [[Progression]] before building. Open: hearts from the drag are not in this mockup, and the drag there is 10 to 12 s while a wave with a jump and a full tube needs about 15 s.

**2026-12-31, Kiel on the fishing video:** "he should be standing bro, also where is the wave Im telling u about". So the rider stands on the board the whole ride, and the wave is shown inside one full catch, not as its own film. `tools/mockup/surf/kit/` is the wave as a drop-in for the fishing mockup; its README has the calls and numbers.

## How the wave is made
`tools/mockup/surf/wave.js`: one fixed shape (8,184 triangles) that moves along with the rider; foam and streaks scroll over it. Height comes from a formula, so nothing needs physics. How to do that in Roblox and what is still unproven: [[Surf wave in Roblox]].

## Rebuild the film
Copy `tools/mockup/ride/` (with its built files, see [[Gameplay film]]) into a folder, apply `world.patch` to `world.js`, add the files of `tools/mockup/surf/` and `three.min.js`, `mkdir dist`, run `build.sh`, serve on port 8123. `look/ride-shot.js` takes stills, `look/film.js ride PART PARTS` the frames at 30 a second; ffmpeg joins them.

![[surf-wave.jpg]]
