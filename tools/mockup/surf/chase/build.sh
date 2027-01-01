#!/bin/sh
# dist/chase.js: one file, one global (window.BRChase). three.min.js loads on its own, before it.
set -e
cd "$(dirname "$0")"
mkdir -p dist
{
  echo '(function () {'
  echo "'use strict';"
  sed -n '1,/\/\*END SIM\*\//p' chase-src.js
  echo 'function mount(root, urls) {'
  echo '// from fight.js only RAMP_AT is read by world.js, and the chase has no ramps'
  echo 'const RAMP_AT = [];'
  cat fish-motion.js world.js wave.js
  sed -n '/\/\*VIEW\*\//,$p' chase-src.js
  echo 'return startChase(root, urls);'
  echo '}'
  echo 'window.BRChase = { mount };'
  echo '})();'
} > dist/chase.js
node --check dist/chase.js
cp map.json serpent.json sheet-sea-serpent.webp dist/
cp -L trim-nature.webp dist/trim-nature.webp
echo "built dist/chase.js $(wc -c < dist/chase.js) bytes"
