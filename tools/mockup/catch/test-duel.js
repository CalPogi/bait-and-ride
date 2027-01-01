// how often players of different speed win the duel, and how long it takes: node test-duel.js
const { Duel, duellist } = require('./duel.js');
const luck = (s) => () => { s = (s + 0x6D2B79F5) >>> 0; let t = Math.imul(s ^ (s >>> 15), 1 | s); t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t; return ((t ^ (t >>> 14)) >>> 0) / 4294967296; };
const go = (h, make) => { const o = { won: 0, snap: 0, away: 0 }; let T = 0; for (let s = 0; s < 200; s++) { const g = new Duel(luck(s), h), p = make(); while (!g.over && g.t < 90) g.step(1 / 60, p(g)); o[g.over]++; T += g.t; } return `won ${o.won / 2}% snapped ${o.snap / 2}% away ${o.away / 2}% ${(T / 200).toFixed(1)} s`; };
for (const h of [0, .4, .8, 1]) for (const [n, l] of [['good', .22], ['average', .34], ['beginner', .46]]) console.log('hard', h, n, go(h, () => duellist(l)));
for (const [n, f] of [['holds one side', () => 1], ['does nothing', () => 0], ['mashes', (g) => Math.floor(g.t * 5) % 2 * 2 - 1]]) console.log(n, go(.4, () => f));
