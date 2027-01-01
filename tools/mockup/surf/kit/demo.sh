python3 pack.py "${1:-.}" . && { echo '(function(){"use strict";const RAMP_AT=[];'; cat fish-motion.js world.js wave.js wave-ride.js demo-src.js; echo '})();'; } > demo.js; node --check demo.js
