# Draws mockup

How to rebuild the playable mockup of the new [[Draws]] page. Files are in `tools/mockup/draws/`.

1. The scenes come from the map pieces of the [[Gameplay film]]. Make a folder SITE: run `python3 tools/mockup/ride/build_kit.py SITE`, then copy in `fight.js`, `fish-motion.js` and `world.js` from `tools/mockup/ride/`, `scenes.html` and `scenes.js` from here, and `three.min.js` from the npm package `three@0.160.0`.
2. `SITE=SITE node shoot-scenes.js SCENES` takes the four pictures (seconds, no graphics card needed). Sky, sea, sun and camera of each are in `LOOKS` in `scenes.js`. The pictures in use are in `assets/art/ui/draws/`.
3. `python3 build.py SCENES OUT` packs the page. Serve OUT over http.
4. `draws.js` is the page, `pull.js` the falling star and the clam, drawn from its own clock. Open with `?still` to hold every animation, and use `__draws` to jump to a moment.

Related: [[Draws]], [[Gacha reveal references]]
