cd "$(dirname "$0")"; { echo '(function(){"use strict";const RAMP_AT=[];'; cat fish-motion.js world.js ocean.js ride2.js page.js film2.js; echo '})();'; } > app.js; node --check app.js
