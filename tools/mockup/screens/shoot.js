// node shoot.js NAME...  ->  out/NAME.png, and lists text that runs out of its box
const { chromium } = require('playwright'), fs = require('fs'), path = require('path');
(async () => {
  const b = await chromium.launch(), d = path.join(__dirname, 'out');
  const names = process.argv.slice(2).length ? process.argv.slice(2) : fs.readdirSync(d).filter(f => f.endsWith('.dc.html')).map(f => f.slice(0, -8));
  await Promise.all(names.map(async n => {
    const m = JSON.parse(fs.readFileSync(`${d}/${n}.json`)), p = await b.newPage({ viewport: { width: m.w, height: m.h } });
    await p.goto(`file://${d}/${n}.dc.html`); await p.evaluate(() => document.fonts.ready); await p.waitForTimeout(300);
    const bad = await p.evaluate(() => { const o = [], W = innerWidth, H = innerHeight;
      if (!document.fonts.check("20px 'Fredoka One'")) o.push('font missing');
      for (const i of document.images) if (!i.naturalWidth) o.push('no picture ' + i.src);
      for (const e of document.querySelectorAll('span')) { const r = e.getBoundingClientRect(); let q = e.parentElement;
        if (r.right > W + 1 || r.bottom > H + 1 || r.left < -1 || r.top < -1) o.push('off screen: ' + e.textContent);
        if (parseFloat(getComputedStyle(e).fontSize) < 22) o.push('tiny: ' + e.textContent);
        const s = q.getBoundingClientRect(); if (r.width > s.width + 2) o.push(`too wide by ${Math.round(r.width - s.width)}: ${e.textContent}`); }
      for (const e of document.querySelectorAll('div')) if (getComputedStyle(e).overflow == 'hidden' && e.scrollHeight > e.clientHeight + 2) o.push('cut off by ' + (e.scrollHeight - e.clientHeight));
      return o; });
    console.log(n, bad.length ? bad : 'ok'); await p.screenshot({ path: `${d}/${n}.png` }); }));
  await b.close();
})();
