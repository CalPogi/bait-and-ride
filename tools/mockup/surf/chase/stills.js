// node stills.js [names...]  (serve /tmp/chase on port 8131 first)
const { chromium } = require('playwright');
const SHOTS = {
  count: { at: (s) => s.t > -1.4 },
  hero: { at: (s) => s.t >= 13 },
  whirlpool: { at: (s) => s.t > 6 && s.riders[0].stun <= 0 && s.hazards.some((h) => h.type === 'pool' && h.z > -26 && h.z < -15 && s.riders.filter((r) => Math.abs(r.x - h.x) < 7).length <= 2) },
  rocks: { at: (s) => s.t > 14 && s.hazards.some((h) => h.type === 'rock' && h.landed && h.z > -22 && h.z < -8 && Math.abs(h.x - s.riders[0].x) > 8) },
  bigwave: { at: (s) => s.t > 6 && s.hazards.some((h) => h.type === 'swell' && h.age > h.wait && h.z > -12) && s.riders.filter((r) => r.h > 2).length >= 2 },
  lightning: { at: (s) => s.t > 7.7 },
  rear: { at: (s) => s.phase === 'won' && s.t - s.wonAt > 1.1 },
  beaten: { at: (s) => s.phase === 'won' && s.t - s.wonAt > 2.2 },
  eggs: { at: (s) => s.done && s.t - s.wonAt > 4 },
};
(async () => {
  const b = await chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader'] });
  const names = process.argv.slice(2).length ? process.argv.slice(2) : ['hero', 'whirlpool', 'rocks', 'bigwave', 'beaten', 'eggs'];
  for (const n of names) {
    const p = await b.newPage({ viewport: { width: 1600, height: 900 } });
    p.on('console', (m) => console.log(n, m.text().slice(0, 600))); p.on('pageerror', (e) => console.log('ERR', e.message));
    await p.goto('http://localhost:8131/chase.html'); await p.waitForFunction('window.game');
    const info = await p.evaluate(async ([at, seed]) => {
      const g = window.game.api; g.manual(); await g.ready; await document.fonts.ready; g.restart(seed); g.auto();
      const test = eval(at), s = g.sim; let i = 0;
      while (!test(s) && i < 6000) { s.step({ steer: 0, jump: false }, true); i++; }
      // settle the camera
      g.draw(); for (let k = 0; k < 2; k++) g.draw();
      return { t: s.t.toFixed(2), bar: s.bar.toFixed(2), inside: s.inside, ...g.info() };
    }, [SHOTS[n].at.toString(), +process.env.SEED || 3]);
    console.log(n, JSON.stringify(info));
    await p.screenshot({ path: `/tmp/chase/dist/chase-${n}.jpg`, type: 'jpeg', quality: 92 }); await p.close();
  }
  await b.close();
})();
