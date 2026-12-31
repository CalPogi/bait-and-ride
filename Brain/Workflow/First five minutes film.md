# First five minutes film

A 53-second silent film of the new-player guide ([[First five minutes]]), shot in the 3D world of the [[Gameplay film]]. Made 2026-12-31 after Kiel rejected the first drawing.

Files are in `tools/mockup/first-five/`. The video and stills are also on the design board, section 12.
1. Build the gameplay film's folder as in [[Gameplay film]], steps 1 to 3.
2. Copy everything from `tools/mockup/first-five/` over it. `film.js`, `world.js`, `main.js`, `index.html` and `fish.json` replace the film's own: they are patched copies.
3. `guide.js` holds the shots, their lengths and the guide lines.
4. `SITE=<folder> SIZE=800x360 node gshoot.js 5,12.5 OUT` takes stills at those seconds. `render.sh` takes all 1,586 frames in four parallel parts; join them at 30 a second with ffmpeg and lay `skip.png` over them until 48.9 s.
5. `boards.py` writes the three boards. The paths in it and in `render.sh` are from the machine it was made on, so change them.

The board takes files up to 32 MB: the film is 18.8 MB.
