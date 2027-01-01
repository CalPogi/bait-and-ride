const src = require('fs').readFileSync(__dirname + '/chase-src.js', 'utf8');
const { ChaseSim, CH } = new Function(src.split('/*END SIM*/')[0] + ';return {ChaseSim, CH}')();
const run = (seed, mode) => { const s = new ChaseSim(seed); if (mode === 'ordinary') s.riders[0].skill = .5; while (s.phase === 'count' || s.phase === 'chase') s.step(mode === 'ordinary' ? s.think(s.riders[0], .55) : { steer: 0, jump: false }, mode === 'auto'); const r = s.riders[0]; return { phase: s.phase, time: s.phase === 'won' ? s.wonAt : CH.limit, wake: r.wake, egg: s.egg(), hits: r.hits, bar: s.bar, inwake: s.riders.slice(1).reduce((a, b) => a + b.wake, 0) / 7 }; };
for (const mode of ['ordinary', 'auto', 'never steers']) {
  const all = Array.from({ length: 20 }, (_, i) => run(i + 1, mode)), st = (k) => { const v = all.map((a) => a[k]).sort((a, b) => a - b); return `${v[0].toFixed(1)} / ${((v[9] + v[10]) / 2).toFixed(1)} / ${v[19].toFixed(1)}`; };
  console.log(mode, 'wins', all.filter((a) => a.phase === 'won').length, '/20 | win time', st('time'), '| player wake s', st('wake'), '| hits', st('hits'), '| bots wake s', st('inwake'), '| eggs', [0, 1, 2, 3].map((e) => all.filter((a) => a.egg === e).length).join(','));
}
const a = run(7, 'auto'), b = run(7, 'auto'); console.log('deterministic', JSON.stringify(a) === JSON.stringify(b));
