// Pictures for the design board: NODE_PATH=$(npm root -g) node shots.js BOARD_DIR ICON_DIR OUT_DIR  (needs Playwright)
// two posters, and for each rarity one picture with every fish beside its icon: six to a row, each cell 300 x 200, drawn at twice that
const { chromium } = require('playwright'), fs = require('fs'), http = require('http'), path = require('path');
const [data, icons, out] = process.argv.slice(2);
const page = `<body style="margin:0"><canvas id=c style="display:block;width:1600px;height:900px"></canvas><script>${fs.readFileSync(path.join(__dirname, 'engine.js'), 'utf8')}
const LOOKS = ${fs.readFileSync(path.join(__dirname, 'looks.json'), 'utf8')};
window.start = async () => { window.v = new FishView(document.getElementById('c')); await v.load((n) => '/data/' + n); lids = () => 0; gulp = () => window.wide ?? 1; return v.list; };  // nobody blinks in a photo
window.poster = async (names, js) => { await v.need(...names); eval(js); return v.c.toDataURL('image/webp', .9); };
// the fish cut out of a big picture and fitted in w x h: its place is measured without effects, then a Mythic gets room for its own
function cut(y, X, Y, w, h, draw, mythic, name) {
  const c = document.createElement('canvas'), x = c.getContext('2d', { willReadFrequently: true });
  v.bare = true; draw(); c.width = v.c.width; c.height = v.c.height; x.drawImage(v.c, 0, 0);
  const d = x.getImageData(0, 0, c.width, c.height).data; let l = 1e9, r = 0, t = 1e9, b = 0;
  for (let j = 0; j < c.height; j += 2) for (let i = 0; i < c.width; i += 2) if (d[(j * c.width + i) * 4 + 3] > 200) { l = Math.min(l, i); r = Math.max(r, i); t = Math.min(t, j); b = Math.max(b, j); }
  if (mythic) { const q = b - t; l -= .3 * (r - l); t -= .08 * q; b += .08 * q; }
  v.bare = false; draw(); x.clearRect(0, 0, c.width, c.height); x.drawImage(v.c, 0, 0);
  if (mythic) { x.globalCompositeOperation = 'destination-in'; const g = x.createLinearGradient(l, 0, l + .3 * (r - l), 0); g.addColorStop(0, 'transparent'); g.addColorStop(1, '#000'); x.fillStyle = g; x.fillRect(0, 0, c.width, c.height); }  // the trail fades out
  const gold = /Legendary|Mythic/.test(v.list[name].rarity) ? .13 * Math.max(r - l, b - t) : 0;  // and Legendaries and Mythics for their glow, which may reach past its place
  const k = Math.min(w / (r - l), h / (b - t)), W = (r - l) * k, H = (b - t) * k;
  y.drawImage(c, l - gold, t - gold, r - l + 2 * gold, b - t + 2 * gold, X + (w - W) / 2 - gold * k, Y + (h - H) / 2 - gold * k, W + 2 * gold * k, H + 2 * gold * k);
}
window.rows = async (names) => {
  const o = document.createElement('canvas'), y = o.getContext('2d'); o.width = 3600; o.height = Math.ceil(names.length / 6) * 400; y.imageSmoothingQuality = 'high';
  for (const [i, n] of names.entries()) {
    await v.need(n); const X = i % 6 * 600, Y = Math.floor(i / 6) * 400, m = v.list[n].rarity === 'Mythic', im = new Image(); im.src = '/icons/' + n + '.png'; await im.decode();
    const k = Math.min(210 / im.width, 230 / im.height); y.drawImage(im, X + 30 + (210 - im.width * k) / 2, Y + 60 + (230 - im.height * k) / 2, im.width * k, im.height * k);
    v.plain = true; const [yaw, pitch, lean, still = 2.7, wide = 1] = LOOKS[n] || LOOKS['']; v.still = still; window.wide = wide;
    cut(y, X + 250, Y + 40, 330, 270, () => drawClose(v, n, 1.3, yaw, pitch, lean), m, n);
  }
  return o.toDataURL('image/webp', .88);
};</script>`;
(async () => {
  fs.mkdirSync(out, { recursive: true });
  const s = http.createServer((q, r) => { const [, kind, name] = q.url.split('/'); if (!name) { r.setHeader('content-type', 'text/html'); return r.end(page); } r.end(fs.readFileSync(path.join(kind === 'icons' ? icons : data, path.basename(name)))); }).listen(0);
  await new Promise((r) => s.once('listening', r));
  const b = await chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader'] }), p = await b.newPage({ viewport: { width: 1600, height: 900 } });
  p.on('pageerror', (e) => console.log('Error', e));
  await p.goto(`http://127.0.0.1:${s.address().port}/`);
  const list = await p.evaluate('start()'), save = (name, url) => fs.writeFileSync(`${out}/${name}.webp`, Buffer.from(url.split(',')[1], 'base64'));
  save('poster-tank', await p.evaluate("poster(FIRST.map(([n]) => n), 'drawTank(v, 4, .28, .16)')"));
  save('poster-close', await p.evaluate(`poster(['phoenix-fish'], "drawClose(v, 'phoenix-fish', .2, .35, .1)")`));
  for (const rarity of new Set(Object.values(list).map((f) => f.rarity))) save(`all-${rarity.toLowerCase()}`, await p.evaluate((n) => rows(n), Object.keys(list).filter((n) => list[n].rarity === rarity)));
  await b.close(); s.close();
})();
