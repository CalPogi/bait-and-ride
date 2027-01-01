// Checks that the fight is fair: node test-fight.js. Each kind of player rides 300 times on every level.
const { Fight, bot } = require('./fight.js');
const kinds = {
  'does nothing': () => () => [0, false], 'holds reel all the time': () => () => [0, true],
  'taps blindly': () => { let k = 0; return () => { k++; return [0, k % 120 < 66]; }; },
  'reels well, never steers': (seed) => { const b = bot({ seed, late: .2, sure: .6, ramps: false, answer: false, dodge: 0 }); return (s) => [0, b(s)[1]]; },
  'beginner': (seed) => bot({ seed, late: .36, sure: .45, dodge: .55 }), 'average': (seed) => bot({ seed, late: .25, sure: .55, dodge: .8 }), 'good': (seed) => bot({ seed, late: .16, sure: .65, dodge: .95 }),
};
for (const [name, make] of Object.entries(kinds)) for (const level of ['easy', 'medium', 'hard']) {
  const n = { tired: 0, snap: 0, away: 0 }; let time = 0, jumps = 0, bumps = 0;
  for (let i = 0; i < 300; i++) { const f = new Fight(level, i * 77 + 5), play = make(i + 1); while (!f.over) f.step(1 / 120, ...play(f)); n[f.over]++; time += f.t; jumps += f.jumps.length; bumps += f.events.filter((e) => e.name === 'bump').length; }
  console.log(name.padEnd(26), level.padEnd(7), `caught ${Math.round(n.tired / 3)}%`.padEnd(13), `snapped ${Math.round(n.snap / 3)}%`.padEnd(14), `got away ${Math.round(n.away / 3)}%`.padEnd(15), `${(time / 300).toFixed(1)} s, ${(jumps / 300).toFixed(1)} jumps, ${(bumps / 300).toFixed(1)} hits`);
}
