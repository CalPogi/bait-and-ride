// SITE=built-folder node shoot.js plan | stills OUT 1,2.5,9 | film OUT PART OF (FRAMES=n, FIRST=n to redo only the end) : steps the whole catch; frames 30 a second. PULLS=1: only the ways off the dock, one after another; PULLS=5: from the fifth on
const { chromium } = require('playwright'), fs = require('fs'), http = require('http'), path = require('path');
(async () => {
  const [, , what, out, a, of] = process.argv, SITE = process.env.SITE, T = { '.html': 'text/html', '.js': 'text/javascript', '.json': 'application/json', '.webp': 'image/webp', '.woff2': 'font/woff2' };
  const srv = http.createServer((q, r) => { const f = path.join(SITE, q.url === '/' ? 'index.html' : q.url.split('?')[0]); if (!fs.existsSync(f)) { r.writeHead(404); return r.end(); } r.writeHead(200, { 'content-type': T[path.extname(f)] || 'text/plain' }); r.end(fs.readFileSync(f)); }).listen(0);
  const b = await chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] });
  try {
    const p = await b.newPage({ viewport: { width: 1280, height: 592 } }); p.setDefaultTimeout(60000); p.on('pageerror', (e) => console.log('ERR', e.stack)); p.on('console', (m) => m.type() === 'error' && console.log(m.text().slice(0, 900)));
    if (process.env.PULLS) await p.addInitScript((n) => { window.__pulls = n; }, +process.env.PULLS);
    await p.addInitScript(() => { let k = 1; window.reseed = (n) => { k = n >>> 0; }; Math.random = () => { k = (k + 0x6D2B79F5) >>> 0; let t = Math.imul(k ^ (k >>> 15), 1 | k); t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t; return ((t ^ (t >>> 14)) >>> 0) / 4294967296; };
      window.off = false; for (const n of ['drawElements', 'drawArrays', 'drawElementsInstanced', 'drawArraysInstanced']) { const o = WebGL2RenderingContext.prototype[n]; WebGL2RenderingContext.prototype[n] = function (...x) { if (!window.off) return o.apply(this, x); }; } });
    await p.goto(`http://localhost:${srv.address().port}/`); await p.waitForFunction(() => window.__show);
    await p.evaluate(() => { window.n = 0; window.tick = (off) => { window.off = off; reseed(++window.n * 7919); __show.step(); reseed(window.n * 104729); __show.draw(); }; });
    if (what === 'plan') console.log(JSON.stringify(await p.evaluate(() => { const L = []; let was = ''; for (let i = 0; i < 3000; i++) { tick(true); const S = __show.S; if (S.part !== was) { L.push([S.part, +(i / 30).toFixed(2)]); was = S.part; } if ((S.part === 'catch' && S.t >= 8.8) || (window.__pulls && S.over)) { L.push(['end', i]); break; } } const S = __show.S; return { cuts: S.cuts, L, over: S.over, air1: S.air1, tube0: S.tube0, jumps: S.jumps, p0: S.p0, ev: __show.duel?.events.map((e) => e.n[1] + e.t.toFixed(1)).join(' '), last: __show.ride.sim.last }; })));
    else if (what === 'stills') { fs.mkdirSync(out, { recursive: true }); for (const t of a.split(',')) { await p.evaluate((n) => { while (window.n < n - 1) tick(true); tick(false); }, Math.round(t * 30)); await p.screenshot({ path: `${out}/${(+t).toFixed(2).padStart(6, '0')}.jpg`, type: 'jpeg', quality: 88 }); } }
    else { fs.mkdirSync(out, { recursive: true }); const N = +process.env.FRAMES; for (let i = 0; i < N; i++) { const mine = i % of == a && i >= +(process.env.FIRST || 0); await p.evaluate((m) => tick(!m), mine); if (mine) await p.screenshot({ path: `${out}/f-${String(i).padStart(5, '0')}.jpg`, type: 'jpeg', quality: 93 }); } console.log('done', a); }
  } finally { await b.close(); srv.close(); }
})().catch((e) => { console.error(e); process.exit(1); });
