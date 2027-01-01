#!/bin/sh
# kit.sh OUT WAVE_KIT BUILT: puts the page together. WAVE_KIT: the wave kit's folder; BUILT: a folder with the ride mockup's built files (map.json, fish.json, *.webp, three.min.js)
set -e; H="$(cd "$(dirname "$0")" && pwd)"; mkdir -p "$1"
cp "$3"/*.webp "$3"/map.json "$3"/fish.json "$3"/three.min.js "$1"/; cp "$H"/../ride/fish-motion.js "$H"/../ride/film.js "$H"/../ride/fight.js "$1"/
cp "$2"/world.js "$2"/wave.js "$2"/wave-ride.js "$2"/fredoka-one.woff2 "$1"/; cp "$H"/index.html "$H"/duel.js "$H"/show.js "$H"/realwater.js "$H"/burst.js "$1"/
# the wave comes in while the ride is already going, and the tube is a little shorter
sed -i 's/wave.set(sim.t < 2 ? -26 \* (1 - rise) : 0,/wave.set(-26 * (1 - rise),/; s/t - this.at > 6.4/t - this.at > (RD.tube || 6.4)/' "$1"/wave-ride.js; grep -q 'RD.tube ||' "$1"/wave-ride.js; grep -q 'wave.set(-26' "$1"/wave-ride.js


# the approved cast, in the same water
sed -i "s/renderer.setClearColor('#bfe6f7', 1); renderer.render(scene, cam);/REAL.flat(S.s); REAL.soften(); puffs.count = 0; landing_mark(); &/" "$1"/film.js; grep -q 'REAL.flat' "$1"/film.js
python3 "$H"/patch-kit.py "$1"/wave-ride.js
