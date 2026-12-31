#!/bin/sh
# dist/surf.js: one file, one global (window.BRSurf); three.min.js loads before it
set -e; cd "$(dirname "$0")"
{ echo "(function () {"; echo "'use strict';"; echo 'function mount(root) {'; echo 'const RAMP_AT = [];'; cat fish-motion.js world.js wave.js ride-src.js; echo 'return startSurf(root);'; echo '}'; echo 'window.BRSurf = { mount };'; echo '})();'; } > dist/surf.js
node --check dist/surf.js; wc -c dist/surf.js
