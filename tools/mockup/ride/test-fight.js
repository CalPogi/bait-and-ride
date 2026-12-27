// Checks that the fight is fair: node test-fight.js. Each kind of player rides 300 times on every level.
const { Fight, bot } = require('./fight.js'), S = [1.15, 1.3, 1.3, 1.3], R = [435, 600, 860, 1000], X = [8, -8, 9, -7];
const ramps = R.map((r, i) => ({ base: r - 10 * S[i], top: r + 10 * S[i], x: X[i], h: 6.9 * S[i], half: 6 * S[i] }));
const kinds = {
  'does nothing': () => () => [0, false], 'holds reel all the time': () => () => [0, true],
  'taps blindly': () => { let k = 0; return () => { k++; return [0, k % 120 < 66]; }; },
  'slow, no steering': (seed) => { const b = bot({ seed, late: .38, sure: .74, ramps: false, answer: false }); return (s) => [0, b(s)[1]]; },
  'beginner': (seed) => bot({ seed, late: .36, sure: .72 }), 'average': (seed) => bot({ seed, late: .25, sure: .76 }), 'good': (seed) => bot({ seed, late: .16, sure: .80 }),
};
for (const [name, make] of Object.entries(kinds)) for (const level of ['easy', 'medium', 'hard']) {
  const n = { tired: 0, snap: 0, away: 0 }; let time = 0, jumps = 0;
  for (let i = 0; i < 300; i++) { const f = new Fight(level, i * 77 + 5, ramps), play = make(i + 1); while (!f.over) f.step(1 / 120, ...play(f)); n[f.over]++; time += f.t; jumps += f.jumps.length; }
  console.log(name.padEnd(25), level.padEnd(7), `caught ${Math.round(n.tired / 3)}%`.padEnd(13), `snapped ${Math.round(n.snap / 3)}%`.padEnd(14), `got away ${Math.round(n.away / 3)}%`.padEnd(15), `${(time / 300).toFixed(1)} s, ${(jumps / 300).toFixed(1)} jumps`);
}
