// SITE=built-folder node shoot-scenes.js OUT_DIR [names]   (SITE: see Brain/Workflow/Draws mockup.md)
const { chromium } = require('playwright'), fs = require('fs'), http = require('http'), path = require('path');
(async () => {
  const S = process.env.SITE, T = { '.html': 'text/html', '.js': 'text/javascript', '.json': 'application/json', '.webp': 'image/webp' };
  const srv = http.createServer((q, r) => { const f = path.join(S, q.url.split('?')[0]); if (!fs.existsSync(f)) { r.writeHead(404); return r.end(); } r.writeHead(200, { 'content-type': T[path.extname(f)] || '' }); r.end(fs.readFileSync(f)); }).listen(0);
  const b = await chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] }), p = await b.newPage({ viewport: { width: 1600, height: 1800 } });
  p.on('console', (m) => m.type() === 'error' && console.log(m.text().slice(0, 900))); p.on('pageerror', (e) => console.log('ERR', e.stack));
  await p.goto(`http://localhost:${srv.address().port}/scenes.html`); await p.waitForFunction(() => window.__ready, null, { timeout: 60000 });
  const out = process.argv[2]; fs.mkdirSync(out, { recursive: true });
  for (const n of (process.argv[3] || 'spirits,rods,boards,sky').split(',')) { await p.evaluate((x) => __shoot(x), n); const d = await p.evaluate(() => document.getElementById('gl').toDataURL('image/png')); fs.writeFileSync(`${out}/${n}.png`, Buffer.from(d.split(',')[1], 'base64')); console.log(n); }
  await b.close(); srv.close();
})().catch((e) => { console.error(e); process.exit(1); });
