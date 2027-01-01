// node test-rules.js [seeds]: bots play the rules and the table says how they did.
const { Game, blockX, luck, lim, NUM, YANK } = require('./rules.js');
const DT = 1 / 120;

// late: reaction in seconds; miss: warnings not noticed; lapse: moments of not looking; dodge: share of dangers answered
const SKILL = {
  beginner: { late: .40, miss: .35, lapse: .08, dodge: .60 },
  average: { late: .28, miss: .15, lapse: .04, dodge: .85 },
  good: { late: .20, miss: .03, lapse: .01, dodge: .97 },
  holder: { late: .28, mode: 'hold' }, masher: { late: .28, mode: 'mash' }, idler: { late: .28, mode: 'idle' },
};

function bot(kind, seed) {
  const S = SKILL[kind], any = luck(seed * 977 + 5), queue = [];
  let seen = 'rest', last = null, lastPhase = '', since = 0, hold = false, side = 0, think = 0, aim = 0, counter = null, sideWas = 0;
  const react = () => S.late * (.7 + .8 * any());
  const known = new Map();
  return (g) => {
    const t = g.clock, m = g.me;
    if (g.phase !== lastPhase) { lastPhase = g.phase; since = t + react(); queue.length = 0; seen = g.phase === 'reel' ? 'rest' : null; last = null; counter = null; hold = g.phase === 'reel'; known.clear(); }
    side = 0;
    if (g.phase === 'idle') hold = t > since;
    else if (g.phase === 'power') hold = g.t < .9 + .5 * ((seed % 7) / 7);
    else if (g.phase === 'bite') hold = t > since;
    else if (g.phase === 'fly' || g.phase === 'wait') hold = false;
    else if (S.mode === 'hold') hold = true;
    else if (S.mode === 'mash') { hold = (t * 6) % 1 < .5; side = (t * 6) % 2 < .5 ? -1 : (t * 6) % 2 >= 1 && (t * 6) % 2 < 1.5 ? 1 : 0; }
    else if (S.mode === 'idle') hold = false;
    else {
      const mood = g.fish.mood;
      if (mood !== last) {
        last = mood;
        if (!(mood === 'warn' && any() < S.miss)) { const at = Math.max(queue.length ? queue[queue.length - 1].at : 0, t + react() + (any() < S.lapse ? .35 : 0)); queue.push({ at, mood, dir: m.jerkDir }); }
      }
      while (queue.length && queue[0].at <= t) {
        const q = queue.shift(); seen = q.mood;
        if (g.phase === 'drag' && q.mood !== 'rest' && any() < S.dodge) counter = { dir: q.dir };
      }
      if (g.phase === 'reel') hold = seen === 'rest';
      if (g.phase === 'drag') {
        if (t > think) {
          think = t + .03 + S.late * .2;
          const q = g.course.ramps.find((k) => k.base > m.r && k.base - m.r < 70); aim = q ? q.x : aim * .8;
          if (!g.fly) for (const o of g.course.blocks) {
            if (!known.has(o)) { if ((o.r - m.r) / m.v > 1.3 - S.late * .5) continue; known.set(o, any() < S.dodge); }
            const dt = (o.r - m.r) / m.v; if (dt < 0 || !known.get(o)) continue;
            const ox = blockX(o, g.ride + dt), w = o.half + 2.2;
            if (Math.abs(aim - ox) < w || Math.abs(m.x - ox) < w) {
              const ways = [ox - w, ox + w, 0, -15, 15].filter((x) => Math.abs(x) <= 18 && g.course.blocks.every((p) => Math.abs(p.r - o.r) > 12 || Math.abs(x - blockX(p, g.ride + dt)) >= p.half + 1.5));
              if (ways.length) aim = ways.sort((a, b) => Math.abs(a - m.x) - Math.abs(b - m.x))[0];
              break;
            }
          }
        }
        const d = aim - m.x - m.vx * .12; side = Math.abs(d) < 1.2 ? 0 : Math.sign(d);
        if (counter && m.jerk < .4 && m.jerk > S.late - .3) side = -counter.dir; // braced since the warning
      }
    }
    const tap = side && side !== sideWas ? side : 0; sideWas = side;
    return { hold, side, tap };
  };
}

// one fish
function play(g, b) {
  const out = { reel: 0, drag: 0, rests: 0, hearts: 0, hard: g.hard };
  let seen = g.events.length, going = true, n = 0;
  while (going && n++ < 120 * 90) {
    const phase = g.phase, rb = g.fishNo; g.step(DT, b(g));
    if (phase === 'reel') out.reel += DT; if (phase === 'drag') out.drag += DT;
    for (; seen < g.events.length; seen++) {
      const e = g.events[seen]; if (e.name === 'rest' && g.phase === 'reel') out.rests++; if (e.name === 'bump') out.hearts++;
      if (e.name === 'caught') { out.won = true; going = false; } if (e.name === 'lost') { out.why = e.why; going = false; }
    }
  }
  while (going === false && g.phase !== 'idle') g.step(DT, {});
  return out;
}

const mean = (a) => a.length ? a.reduce((s, x) => s + x, 0) / a.length : 0;
function row(kind, streak, seeds, temper) {
  const all = [];
  for (let s = 1; s <= seeds; s++) {
    const g = new Game({ seed: s * 13 + streak, streak }); g.next();
    if (temper) { g.temper = temper; g.hard = lim(NUM.base + NUM.per * streak + NUM.temper[temper], 0, 1); }
    all.push(play(g, bot(kind, s)));
  }
  const pc = (f) => (100 * all.filter(f).length / all.length).toFixed(0).padStart(3);
  const won = all.filter((o) => o.won);
  return `${kind.padEnd(9)}${String(streak).padStart(2)}  caught ${pc((o) => o.won)}%  reel ${mean(won.map((o) => o.reel)).toFixed(1).padStart(4)}s  rests ${mean(won.map((o) => o.rests + 0)).toFixed(1)}  drag ${mean(won.map((o) => o.drag)).toFixed(1).padStart(4)}s  lost: snap ${pc((o) => o.why === 'snap')}% away ${pc((o) => o.why === 'away')}% hearts ${pc((o) => o.why === 'hearts')}%  stuck ${pc((o) => !o.won && !o.why)}%`;
}
function session(kind, fish) {
  const g = new Game({ seed: 99 }), b = bot(kind, 7); let runs = 0, run = 0, total = 0, best = 0;
  for (let i = 0; i < fish; i++) { if (play(g, b).won) { run++; best = Math.max(best, run); } else { runs++; total += run; run = 0; } }
  return `${kind.padEnd(9)} average streak ${((total + run) / (runs + 1)).toFixed(2)}, best ${best} (${fish} fish)`;
}
// how far one quick tap and a held side move
function steering() {
  const go = (secs) => { const g = new Game({ seed: 1 }); g.next(); g.toYank(); for (let i = 0; i < (YANK + .05) * 120; i++) g.step(DT, {}); g.course = { ramps: [], coins: [], blocks: [] }; g.moodFor = 99; let top = 0; for (let i = 0; i < 120; i++) { const side = i * DT < secs ? 1 : 0; g.step(DT, { side, tap: i === 0 ? side : 0 }); top = Math.max(top, g.me.vx); if (i === 59 && secs > 1) break; } return { x: g.me.x, top }; };
  return `tap .08s moves ${go(.08).x.toFixed(1)}, tap .11s ${go(.11).x.toFixed(1)}, held .5s ${go(2).x.toFixed(1)} top speed ${go(2).top.toFixed(0)}`;
}

if (require.main === module) {
  const seeds = +process.argv[2] || 400;
  console.log(steering());
  for (const streak of [0, 3, 6]) for (const kind of Object.keys(SKILL)) console.log(row(kind, streak, seeds));
  for (const kind of ['beginner', 'average', 'good']) console.log(session(kind, 1000));
}
module.exports = { bot, play, row, SKILL };
