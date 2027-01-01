// node shot.js OUT TAG: draws OUT/_TAG.json as OUT/NAME.raw.png
const { chromium } = require('playwright'), fs = require('fs');
(async () => { const o = process.argv[2], s = JSON.parse(fs.readFileSync(`${o}/_${process.argv[3]}.json`)), b = await chromium.launch(), q = Object.entries(s);
  await Promise.all([0, 1, 2, 3].map(async () => { const p = await b.newPage({ viewport: { width: 1240, height: 1240 } });
    while (q.length) { const [n, v] = q.shift(); await p.setContent(`<body style="margin:0">${v}`); await p.screenshot({ path: `${o}/${n}.raw.png`, omitBackground: true }); } }));
  await b.close(); })();
