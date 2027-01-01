# Surf wave

**Proposal, second look, 2027-01-01. Not in the game: Kiel has to say yes first** (design board section 14: a 24 second film, and his clip next to our wave; also `/mnt/project-files/surf-and-boss/wave-film.mp4` and `wave-side-by-side.jpg`). Kiel asked for "a better water system, a wave with like surfing". The wave comes before [[Boss chase]].

Kiel rejected the first look: "not even remotely close with the reference bro", "Why are u always guessing". It was cartoon styled and drawn from four pictures. This one was made from 16 frames of his clip and compared frame by frame before he saw it.

## The look, from his clip
- Navy sea with fine ripples; the top of the wave and its whole back glow green; light comes through where the water is thin.
- White foam with dark holes on the steep face, stretched into streaks in the tube.
- Low sun: cream glow, glitter on the water, grey-lilac haze at the horizon, thin streaky clouds. The tube's mouth is a bright cream mist.
- The wave is about ten riders high. The rider is small (16 to 25% of the picture), stands, on a dark board with cyan light and a thick torn wake.
- The camera sits behind the board, leans with the wall and pulls back in the air.
- Still weaker than the clip: the crashing white water far away (0:14) is smaller, and the foam has fewer round holes.

## What the player does
The drag part of [[Fishing on a phone]] happens on one big curling wave.
- The hooked fish is only a dark shape under the wall. It pulls the player along by the line, so the board moves by itself.
- Hold the left or right half: left climbs the wall, right drops down. A quick tap nudges. Last finger wins. A, D and the arrows do the same.
- **Off the lip**: climbing over the top throws the player into the air, like a ramp. No jump button: Kiel wants no buttons on the tow screen.
- **Tube**: the lip races over the player for about 6 seconds with an "In the tube" timer. Longer inside means more coins.
- Too low when the lip lands: a splash and 1.2 s at about half speed. The ride goes on.

Claude's numbers, not Kiel's: wave 60 studs high, 78 studs a second, fish about 30 studs ahead, big air +25 coins, tube 10 coins a second. They must be fitted to [[Progression]] before building. Open: hearts from the drag are not in this mockup, and the drag there is 10 to 12 s while a wave with a jump and a full tube needs about 15 s.

**2026-12-31, Kiel on the fishing video:** "he should be standing bro, also where is the wave Im telling u about". So the rider stands on the board the whole ride, and the wave is shown inside one full catch, not as its own film. `tools/mockup/surf/kit/` is the wave as a drop-in for the fishing mockup; its README has the calls and numbers.

## How the wave is made
`tools/mockup/surf/ocean.js`: one sheet of 38,950 triangles for sea and wave, reshaped every frame from a few cross sections, with its own shader for water, foam and sky. `ride2.js`: rider, board, spray and camera. `film2.js`: the ride in the film. **This is a browser mockup. Roblox has no custom shaders**, so the same look needs textures, lighting and a test there first: [[Surf wave in Roblox]].

## Rebuild the film
In one folder: the files of `tools/mockup/surf/`, `three.min.js`, and from `tools/mockup/ride/` `fish-motion.js` and `world.js` (apply `world.patch`, then change `const coins =` to `var coins =`). Run `build.sh`, serve on port 8150. `cmp.js` draws one still per reference frame (`stills.json`), `side.sh` puts them next to the clip's frames (`ref/sNN.jpg`, board section "Wave reference, second by second"), `rec.js FROM TO` takes the film's frames at 30 a second. `kit/` packs the wave for other mockups.

![[surf-wave.jpg]]

## How close Roblox gets (tested 2027-01-01)
Film and Roblox side by side, and the speed: [[Realistic water test in Studio]]. The first version went flat at low graphics and ran about 25 frames a second on the laptop. The lighter version (half the points, glitter painted into the water) keeps its glitter, foam and green at low graphics and runs at 47 to 50. Use the lighter one. Still open: the board's wake blinks out at moments, foam is blocky close up, the glitter is colder than the film's, the horizon edge shows. Phones are untested.

## A calculated wave (2027-01-01)
Kiel: "simulate a real wave bruh". Until then the wave was seven hand-drawn cross sections, blended and scaled.
- `tools/sea/breaking.py` solves the water equations offline (two-dimensional potential flow, free surface as a row of water particles, flat bottom) from a swell until the lip lands. Checked: 256 and 320 points give the same height, energy drift under 0.03%.
- `tools/sea/skin.py` turns it into `shared/Data/WaveSkin.luau`. **Why along the crest = time:** the break runs along the crest at the ride's 78 studs a second, so each slice is one moment of the calculation. The calculated wave runs 68.4 studs a second; the game's speed from the formula is 69.5.
- Not calculated: the white water after the lip has landed, and the spray.

## Every ride has its own wave (2027-01-01)
Kiel: the waves are "too consistent to the point it's the same run every time". So a ride's wave has a form (`SeaShape.Form`), four numbers from 0 to 1; 0.5 each is the film's wave, unchanged.

![[wave-six-forms.jpg]]
Each from top to bottom: the start, on the wall, from the side. Drawn outside Studio.

| Number | What it does |
|---|---|
| `big` | 45 to 80 studs (the film's is 60); the highest point above the water is between 47 and 93 with the swell |
| `steep` | the wall 20 % wider to 16 % narrower, its top leaning back or over the foot; a lazy wave breaks further behind the rider, a hollow one further ahead |
| `wild` | how much height and line of the crest change along the way, and where beside the rider it breaks: peaks, shoulders and dips |
| `seed` | where those come |

- **Calculated:** the shape itself (`tools/sea/breaking.py`), its scale with the height, and how fast the water slides under it (the square root of the height).
- **Not calculated:** the change of steepness (the calculated shape is stretched and sheared), the places of peaks and dips, the same tube length along the crest for every height (a real one grows with the height), and the speed at which the wave comes in.
- The form must be the same table for the whole ride; a new one costs about 3 ms once, and nothing per frame.
- A higher or lazier wall is longer from foot to lip, up to 1.9 times. The same `s` a second is then faster over the water.
- Checks: `surfing_look.luau [light] form=seed,big,steep,wild` and `sea_forms_test.luau`.
