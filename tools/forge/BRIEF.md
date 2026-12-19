# Modeling brief

Make models that match the painting `concepts/map/targets/map-1.png`. Look at it first (also the crop left of `concepts/map/training/compare.png`), and at `shop-eye.png` in the same folder for the quality already reached. Plain, boxy or half-finished models were rejected by the owner.

## Files
- `forge.js`: shape helpers, already mapped to the painted sheets. Read it all before you write. Do not edit it or `pieces.js`/`view.js`; put extra helpers in your own file.
- `pieces.js`: `piece(name, fn(W,N,L,S), options)`; its header explains the options.
- Your own file `lib-<yours>.js` imports from those two and only calls `piece(...)`. `lib-land.js` is a small example (cliffs, grass, palms, bushes). Reuse those ideas, but do not copy its pieces: the layout places them.
- Sheets in `assets/art/textures`: `trim-wood.png` (W), `trim-nature.png` (N), `trim-sea.png` (S). Row names are in `BAND`, small square pictures in `TILE` (wood only). L is one plain colour per piece.

## Rules
- 1 unit = 1 stud. People are 5.5 studs tall, so doors are 8 high, counters 3.2, railings 3. z is up, the front faces -y, the piece stands on z = 0 with its origin in the middle of its footprint unless your task says otherwise.
- At most 19,500 triangles per mesh; stay under the number given per piece. Use `slat`/`deck` for floors, `board` for what you see up close, few `coil`s (each is about 700 triangles; use step:8 and turns:2 for small ones).
- Wood boards are about 1.6 to 2 wide on buildings (chunky, as painted). Vary the bands; `dark` for beams, `tan` for trims, a few `grey`.
- Anything people walk on or bump into gets `solids`, not mesh collision. Stairs are one sloped strip. Leave doorways and walkways open.
- Nothing may float, poke through, or show a hole from any side a player can see. Open meshes (blades, slats) are drawn two-sided.
- Signs carry pictures (`pics`), never lettering. Available icons: list `assets/art/icons`.

## Looking at your work
Run from the repo root; use your own session name and write pictures only to your own scratch folder:
`/c/Users/titus/Tools/baku/current/bin/ba.exe --session NAME script --root "$F" --module_paths "$F" --params "{...}" view.js` with `F="C:/Users/titus/Desktop/Game Dev/bait-and-ride/tools/forge"`.
`view.js` says what the params are. The JSON answer has each piece's x position, so aim the cameras from that. Look at every piece from the front, from player height, and from behind, beside the matching part of the painting. Fix what looks wrong and look again, at least three rounds. Then shut your session down: `ba.exe --session NAME session.shutdown`.

## Do not
Touch other files, Roblox Studio, git, the browser or the web.

## Report back
Piece names with triangles and sizes, the paths of your final pictures, and plainly anything that still looks weak.
