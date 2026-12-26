// Pictures for the design board: NODE_PATH=$(npm root -g) node shots.js BOARD_JSON OUT_DIR  (needs Playwright)
const { chromium } = require('playwright'), fs = require('fs'), http = require('http'), path = require('path');
const [data, out] = process.argv.slice(2);
const VIEWS = { front: [.8, .18, 1.3], side: [.08, .08, .6], face: [1.52, .06, 1.6], back: [-.8, .45, 1.9] };
const page = `<body style="margin:0"><canvas id=c style="display:block;width:1600px;height:900px"></canvas><script>${fs.readFileSync(path.join(__dirname, 'engine.js'), 'utf8')}
window.start = async () => { window.v = new FishView(document.getElementById('c')); await v.load('data'); };
window.shot = (js, w, soft) => { eval(js); if (!w) return v.c.toDataURL('image/webp', .9);
  // crop to the fish, then fit it in a 5:4 picture
  const c = document.createElement('canvas'), x = c.getContext('2d', { willReadFrequently: true }); c.width = v.c.width; c.height = v.c.height; x.drawImage(v.c, 0, 0);
  const d = x.getImageData(0, 0, c.width, c.height).data; let l = 1e9, r = 0, t = 1e9, b = 0;
  for (let j = 0; j < c.height; j += 2) for (let i = 0; i < c.width; i += 2) if (d[(j * c.width + i) * 4 + 3] > (soft ? 90 : 200)) { l = Math.min(l, i); r = Math.max(r, i); t = Math.min(t, j); b = Math.max(b, j); }
  const k = Math.max((r - l) / 1.25, b - t) * (soft ? 1.12 : 1.04), o = document.createElement('canvas'); o.width = w; o.height = w * .8;
  const y = o.getContext('2d'); y.imageSmoothingQuality = 'high'; y.drawImage(v.c, (l + r) / 2 - k * .625, (t + b) / 2 - k / 2, k * 1.25, k, 0, 0, w, w * .8);
  // the Mythic's glow fades out before the edge of the picture
  if (soft) { y.globalCompositeOperation = 'destination-in'; for (const g of [y.createLinearGradient(0, 0, w, 0), y.createLinearGradient(0, 0, 0, w * .8)]) { [[0, 0], [.1, 1], [.9, 1], [1, 0]].forEach(([a, q]) => g.addColorStop(a, 'rgba(0,0,0,' + q + ')')); y.fillStyle = g; y.fillRect(0, 0, w, w * .8); } }
  return o.toDataURL('image/webp', .9); };</script>`;
(async () => {
  fs.mkdirSync(out, { recursive: true });
  const s = http.createServer((q, r) => { r.setHeader('content-type', q.url === '/data' ? 'application/json' : 'text/html'); r.end(q.url === '/data' ? fs.readFileSync(data) : page); }).listen(0);
  await new Promise((r) => s.once('listening', r));
  const b = await chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader'] }), p = await b.newPage({ viewport: { width: 1600, height: 900 } });
  p.on('pageerror', (e) => console.log('Error', e));
  await p.goto(`http://127.0.0.1:${s.address().port}/`);
  await p.evaluate('start()');
  await p.evaluate('lids = () => 0');  // nobody blinks in a photo
  const save = async (name, js, w, soft) => fs.writeFileSync(`${out}/${name}.webp`, Buffer.from((await p.evaluate(([j, k, q]) => shot(j, k, q), [js, w, soft])).split(',')[1], 'base64'));
  await save('poster-tank', 'drawTank(v, 4, .28, .16)');
  await save('poster-close', "drawClose(v, 'phoenix-fish', .2, .6, .18)");
  for (const n of Object.keys(JSON.parse(fs.readFileSync(data)).fish)) for (const [view, [yaw, pitch, t]] of Object.entries(VIEWS)) {
    const mythic = n === 'phoenix-fish', open = view === 'front' || view === 'face';  // 9.9: wings of fire open; 5: at rest
    await save(`${n}-${view}`, `v.plain = true; drawClose(v, '${n}', ${mythic ? (open ? 9.9 : 5) : t}, ${mythic && view === 'front' ? .35 : yaw}, ${pitch})`, view === 'front' ? 600 : 300, mythic);
  }
  await b.close(); s.close();
})();
