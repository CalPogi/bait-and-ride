// Pictures for the design board: NODE_PATH=$(npm root -g) node shots.js BOARD_DIR ICON_DIR OUT_DIR  (needs Playwright)
// two posters, and for each rarity one picture with every fish beside its icon: six to a row, each cell 300 x 200, drawn at twice that
const { chromium } = require('playwright'), fs = require('fs'), http = require('http'), path = require('path');
const [data, icons, out] = process.argv.slice(2);
const page = `<body style="margin:0"><canvas id=c style="display:block;width:1600px;height:900px"></canvas><script>${fs.readFileSync(path.join('/home/user/bait-and-ride/tools/fish/board', 'engine.js'), 'utf8')}
const LOOKS = ${fs.readFileSync(path.join('/home/user/bait-and-ride/tools/fish/board', 'looks.json'), 'utf8')};
window.start = async () => { window.v = new FishView(document.getElementById('c')); await v.load((n) => '/data/' + n); lids = () => 0; gulp = () => 1; return v.list; };  // nobody blinks in a photo
window.poster = async (names, js) => { await v.need(...names); eval(js); return v.c.toDataURL('image/webp', .9); };
// the fish cut out of a big picture and fitted in w x h: its place is measured without effects, then a Mythic gets room for its own
function cut(y, X, Y, w, h, draw, mythic) {
  const c = document.createElement('canvas'), x = c.getContext('2d', { willReadFrequently: true });
  v.bare = true; draw(); c.width = v.c.width; c.height = v.c.height; x.drawImage(v.c, 0, 0);
  const d = x.getImageData(0, 0, c.width, c.height).data; let l = 1e9, r = 0, t = 1e9, b = 0;
  for (let j = 0; j < c.height; j += 2) for (let i = 0; i < c.width; i += 2) if (d[(j * c.width + i) * 4 + 3] > 200) { l = Math.min(l, i); r = Math.max(r, i); t = Math.min(t, j); b = Math.max(b, j); }
  if (mythic) { const q = b - t; l -= .3 * (r - l); t -= .08 * q; b += .08 * q; }
  v.bare = false; draw(); x.clearRect(0, 0, c.width, c.height); x.drawImage(v.c, 0, 0);
  if (mythic) { x.globalCompositeOperation = 'destination-in'; const g = x.createLinearGradient(l, 0, l + .3 * (r - l), 0); g.addColorStop(0, 'transparent'); g.addColorStop(1, '#000'); x.fillStyle = g; x.fillRect(0, 0, c.width, c.height); }  // the trail fades out
  const k = Math.min(w / (r - l), h / (b - t)), W = (r - l) * k, H = (b - t) * k;
  y.drawImage(c, l, t, r - l, b - t, X + (w - W) / 2, Y + (h - H) / 2, W, H);
}
window.pair = async (n) => {
  await v.need(n); const o=document.createElement('canvas'),y=o.getContext('2d');o.width=1600;o.height=1150;y.imageSmoothingQuality='high';y.fillStyle='#e4f2fa';y.fillRect(0,0,1600,1150);
  const im=new Image();im.src='/icons/'+n+'.png';await im.decode();const k=Math.min(760/im.width,720/im.height);y.drawImage(im,20+(760-im.width*k)/2,30+(720-im.height*k)/2,im.width*k,im.height*k);
  const [yaw,pitch,lean,still=2.7]=LOOKS[n]||LOOKS[''],m=v.list[n].rarity==='Mythic';v.plain=true;v.still=still;
  cut(y,820,30,760,720,()=>drawClose(v,n,1.3,yaw,pitch,lean),m);
  [[0,0],[1.25,0],[.5,.9]].forEach(([a,b],i)=>cut(y,20+530*i,790,500,340,()=>drawClose(v,n,1.3,a,b,0),false));
  y.fillStyle='#000';y.font='20px sans-serif';y.fillText('ICON (target)  '+n,20,22);y.fillText('MODEL at icon angle',820,22);['MODEL side','MODEL front','MODEL from above'].forEach((t,i)=>y.fillText(t,20+530*i,782));
  return o.toDataURL('image/jpeg',.92);
};</script>`;
(async () => {
  fs.mkdirSync(out, { recursive: true });
  const s = http.createServer((q, r) => { const [, kind, name] = q.url.split('/'); if (!name) { r.setHeader('content-type', 'text/html'); return r.end(page); } r.end(fs.readFileSync(path.join(kind === 'icons' ? icons : data, path.basename(name)))); }).listen(0);
  await new Promise((r) => s.once('listening', r));
  const b = await chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader'] }), p = await b.newPage({ viewport: { width: 1600, height: 900 } });
  p.on('pageerror', (e) => console.log('Error', e));
  await p.goto(`http://127.0.0.1:${s.address().port}/`);
  const list = await p.evaluate('start()'), save = (name, url) => fs.writeFileSync(`${out}/${name}.webp`, Buffer.from(url.split(',')[1], 'base64'));
  const N=Object.keys(list).filter((_,i)=>i%3===+process.argv[5]);for(const n of N)fs.writeFileSync(`${out}/${n}.jpg`,Buffer.from((await p.evaluate((n)=>pair(n),n)).split(',')[1],'base64'));
  await b.close(); s.close();
})();
