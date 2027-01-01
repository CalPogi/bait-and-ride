// static numbers of both water sheets + sky faces, straight from the approved page
const { chromium } = require('playwright'), fs = require('fs'), http = require('http'), path = require('path');
(async () => {
  const SITE = '/mnt/project-files/surf-and-boss/approved-sea';
  const srv = http.createServer((q, r) => { const u = q.url.split('?')[0], f = path.join(SITE, u === '/' ? 'index.html' : u); if (!fs.existsSync(f)) { r.writeHead(404); return r.end(); } let b = fs.readFileSync(f);
    if (u === '/wave.js') b = Buffer.from(b.toString().replace('return { H0,', 'return { sect, onSect, H0,'));
    if (u === '/show.js') b = Buffer.concat([b, Buffer.from(`
window.__sheet=(QS,KS,which)=>{const K=WAVEKIT,o=which==='O'?REAL.O:K.GW;const out=[];for(const q of QS){const S=K.sect(q);for(const [k,x] of KS){const s=x===null?K.onSect(S,k):[x,0];out.push([+s[0].toFixed(4),+s[1].toFixed(4),+o.amt(q,k).toFixed(3)])}}return out};
window.__sky=(N)=>{const K=WAVEKIT,r=new T3.WebGLRenderer({preserveDrawingBuffer:true});r.setSize(N,N);const s=new T3.Scene(),m=K.sky2.clone();m.visible=true;m.position.set(0,0,0);s.add(m);const d={Ft:[0,0,-1,0,1,0],Bk:[0,0,1,0,1,0],Rt:[1,0,0,0,1,0],Lf:[-1,0,0,0,1,0],Up:[0,1,0,0,0,1],Dn:[0,-1,0,0,0,-1]},o={};for(const k in d){const c=new T3.PerspectiveCamera(90,1,1,9000),v=d[k];c.up.set(v[3],v[4],v[5]);c.lookAt(v[0],v[1],v[2]);c.updateMatrixWorld();r.render(s,c);o[k]=r.domElement.toDataURL('image/png')}return o};`)]);
    r.writeHead(200, { 'content-type': u === '/' ? 'text/html' : u.endsWith('.js') ? 'text/javascript' : 'application/octet-stream' }); r.end(b); }).listen(0);
  const b = await chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] }), p = await b.newPage({ viewport: { width: 640, height: 300 } }); p.on('pageerror', (e) => console.log('ERR', e.message));
  await p.goto(`http://localhost:${srv.address().port}/`); await p.waitForFunction(() => window.__show && window.__sheet, null, { timeout: 90000 });
  await p.evaluate(() => { for (let i = 0; i < 30; i++) { __show.step(); __show.draw(); } });
  const row = (lo, hi, near) => { if (process.env.LIGHT) near *= 1.5; const a = []; let q = lo; while (q < hi) { a.push(+q.toFixed(1)); const d = q < -90 ? -90 - q : q > 130 ? q - 130 : 0; q += Math.min(420, near + d * (process.env.LIGHT ? .16 : .10)); } return a; };
  const cols = (left, right) => { const a = [], [bk, fr] = process.env.LIGHT ? [8, 24] : [12, 34]; if (process.env.LIGHT) right = right.filter((_, i) => i % 2 === 0 || i === right.length - 1); for (const x of left) a.push([0, x]); for (let i = 0; i <= bk; i++) a.push([i / bk * 8, null]); for (let i = 1; i <= fr; i++) a.push([8 + i / fr * 8, null]); for (const x of right) a.push([16, x]); return a; };
  const G = { QS: row(-3600, 2400, 5), KS: cols([-4300, -2200, -1200, -700, -430, -320], [215, 232, 250, 270, 292, 316, 342, 370, 400, 434, 472, 514, 560, 612, 680, 780, 940, 1200, 1700, 2600, 4300]) }, O = { QS: row(-3000, 2400, 9), KS: cols([-4300, -2200, -1200, -700, -430, -320, -200, -120, -70], [34, 48, 62, 77, 93, 110, 128, 147, 167, 188, 210, 233, 257, 282, 308, 335, 363, 392, 422, 453, 485, 518, 552, 590, 640, 720, 850, 1100, 1700, 2600, 4300]) };
  for (const [n, s] of [['G', G], ['O', O]]) { s.V = await p.evaluate(([a, k, w]) => __sheet(a, k, w), [s.QS, s.KS, n]); console.log(n, s.QS.length, s.KS.length, s.V.length, 'tris', (s.QS.length - 1) * (s.KS.length - 1) * 2); }
  fs.writeFileSync(process.env.LIGHT ? 'sheets-light.json' : 'sheets.json', JSON.stringify({ G, O })); if (process.env.LIGHT) { await b.close(); srv.close(); return; } const sky = await p.evaluate(() => __sky(512)); for (const k in sky) fs.writeFileSync(`sky-${k}.png`, Buffer.from(sky[k].split(',')[1], 'base64'));
  await b.close(); srv.close();
})();
