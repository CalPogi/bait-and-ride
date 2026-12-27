// Writes the film's sound to a file: SITE=built-folder node soundtrack.js OUT.wav (needs Playwright)
const { chromium } = require('playwright'), fs = require('fs'), http = require('http'), path = require('path');
(async () => {
  const T = { '.html': 'text/html', '.js': 'text/javascript', '.json': 'application/json', '.webp': 'image/webp' };
  const srv = http.createServer((q, r) => { const f = path.join(process.env.SITE, q.url === '/' ? 'index.html' : q.url.split('?')[0]); if (!fs.existsSync(f)) { r.writeHead(404); return r.end(); } r.writeHead(200, { 'content-type': T[path.extname(f)] }); r.end(fs.readFileSync(f)); }).listen(0);
  const b = await chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader'] }), p = await b.newPage({ viewport: { width: 320, height: 200 } });
  p.on('pageerror', (e) => console.log('ERR', e.message)); await p.addInitScript(() => { window.__step = 1; }); await p.goto('http://localhost:' + srv.address().port); await p.waitForFunction(() => window.__film, null, { timeout: 25000 });
  const out = await p.evaluate(async () => {
    const rate = 44100, n = Math.ceil(__film.end * rate), ctx = new OfflineAudioContext(1, n, rate), s = new __film.Sound(ctx); for (let i = 0; i < __film.end * 30; i++) s.frame(i / 30, (i + 1) / 30, i / 30);
    const d = (await ctx.startRendering()).getChannelData(0), v = new Int16Array(n); let top = 0; for (const x of d) top = Math.max(top, Math.abs(x)); for (let i = 0; i < n; i++) v[i] = d[i] / Math.max(1, top / .95) * 32767;
    const by = new Uint8Array(v.buffer); let t = ''; for (let i = 0; i < by.length; i += 32768) t += String.fromCharCode(...by.subarray(i, i + 32768)); return [btoa(t), top];
  });
  const d = Buffer.from(out[0], 'base64'), h = Buffer.alloc(44); h.write('RIFF', 0); h.writeUInt32LE(36 + d.length, 4); h.write('WAVEfmt ', 8); h.writeUInt32LE(16, 16); h.writeUInt16LE(1, 20); h.writeUInt16LE(1, 22); h.writeUInt32LE(44100, 24); h.writeUInt32LE(88200, 28); h.writeUInt16LE(2, 32); h.writeUInt16LE(16, 34); h.write('data', 36); h.writeUInt32LE(d.length, 40);
  fs.writeFileSync(process.argv[2], Buffer.concat([h, d])); console.log('loudest', out[1].toFixed(2)); await b.close(); srv.close();
})().catch((e) => { console.error(e); process.exit(1); });
