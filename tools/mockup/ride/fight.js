// The fight on the ride: steer, reel, and keep the line in the gold. Plain numbers only, so node can test it (test-fight.js).
// One run is stepped 120 times a second and every step is kept, so the drawing code can show any moment again.
const FIGHT = {
  gold: [.62, .86], red: .90, // tension that tires the fish fastest, and where the line starts to give
  air: 1.5, // reeling during a jump tires it this much faster
  reel: .38, rest: .55, // how fast tension rises while reeling and falls when you let go, per second
  warn: .70, run: 1.25, // a dash is shown this long before it starts, and lasts this long
  snap: .40, // seconds at full tension before the line breaks
  start: 262, // where the ride starts
  jump: [70, 78], high: [11, 14], rampHit: .09, // a jump goes further at speed
  rush: .22, // how much faster the fish runs by the time it is worn out
  smash: { line: .10, slow: .8, coins: 3 }, // breaking crates
  bump: { line: .20, slow: .5, heal: .04, safe: 1.1 }, // hitting something: a jolt on the line, lost speed, and the fish gets some strength back
};
// What can stand in the way. half: how wide it is to each side; clear: how far a careful player stays from its middle;
// drift and pace: how far and how fast it moves from side to side.
const KINDS = {
  rock: { half: 4.3 }, // stands still
  crates: { half: 2.9, soft: true }, // breaks: costs a little speed and a jolt on the line, and pays a few coins
  barrel: { half: 2.7, drift: 5, pace: 1.5 },
  rope: { half: 8, off: 7 }, // a string of floats across one side: go round the open end
  boat: { half: 4.4, drift: 9, pace: .8 }, // an empty rowing boat drifting across
  crystal: { half: 3.5 }, // grows in Epic water
  shark: { half: 2.3, drift: 15, pace: 1.15 }, // a fin that patrols the whole lane
  whirl: { half: 2.4, clear: 7.5, pull: 34, reach: 13 }, // drags the board in; only the middle hurts
  ice: { half: 4.4, drift: 3, pace: .5 }, // floats in Legendary water
  tentacle: { half: 2.6, wakes: 2.4 }, // bubbles first, then it bursts up
};
// One level for each kind of catch: easy is a Common, medium an Epic, hard a Legendary. In the game these come from the
// fish's rarity; a better rod makes the gold wider and a better ride steers faster.
// move: from Medium up the gold zone slides along the bar to a new place every few seconds.
const LEVELS = {
  easy: { speed: 44, end: 860, tire: .23, pull: .42, quick: 1, every: [3.2, 4.4], move: null, blocks: { gap: [96, 70], pair: 0, drift: 0, kinds: ['rock', 'crates', 'barrel'] } },
  medium: { speed: 55, end: 1300, tire: .110, pull: .85, quick: 1.15, every: [3.0, 4.2], move: { wide: .23, to: [.46, .76], wait: [2.3, 3.4], pace: .18 }, blocks: { gap: [78, 46], pair: .6, drift: 1, kinds: ['rock', 'crates', 'barrel', 'rope', 'boat', 'shark', 'whirl'] } },
  hard: { speed: 66, end: 1700, tire: .058, pull: 1.18, quick: 1.35, every: [2.4, 3.4], move: { wide: .19, to: [.40, .78], wait: [1.3, 2.2], pace: .30 }, blocks: { gap: [66, 34], pair: .8, drift: 1.35, kinds: ['rock', 'barrel', 'rope', 'boat', 'shark', 'whirl', 'tentacle', 'crates'] } },
};
const lim = (x, a, b) => Math.max(a, Math.min(b, x));
function luck(seed) { let s = seed >>> 0; return () => { s = (s + 0x6D2B79F5) >>> 0; let t = Math.imul(s ^ (s >>> 15), 1 | s); t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t; return ((t ^ (t >>> 14)) >>> 0) / 4294967296; }; }

// how far to the side there is room: the giant bones stand at 745
const room = (r) => 20 - 9 * lim((r - 670) / 50, 0, 1) * lim((800 - r) / 30, 0, 1);

// ramps on the way out: distance, side and size
const RAMP_AT = [[435, 8, 1.15], [600, -8, 1.3], [860, 9, 1.3], [1000, -7, 1.3], [1180, 8, 1.3], [1360, -8, 1.3], [1540, 7, 1.3]];
// What stands on the water, closer together further out. Every kind comes by once before any comes again.
function course(level, seed = 1) {
  const L = LEVELS[level], any = luck(seed * 31 + 17), far = L.speed / 46, coins = [], blocks = [];
  const ramps = RAMP_AT.map(([r, x, s]) => ({ r, x, s, base: r - 10 * s, top: r + 10 * s, h: 6.9 * s, half: 6 * s }));
  const coin = (r, x, y, i) => coins.push({ r, x, y, i }); for (let i = 0; i < 7; i++) coin(292 + i * 7, Math.sin((292 + i * 7) * .013) * 6, 2.4, i);
  ramps.forEach((q, n) => { for (let i = 0; i < 6; i++) coin(q.base - 58 + i * 8, q.x * lim((i + 1) / 5, 0, 1), 2.4, i); for (let i = 1; i < 8; i++) { const u = i / 8, k = n % 2; coin(q.top + FIGHT.jump[k] * far * u, q.x, q.h * (1 - u) + 4 * FIGHT.high[k] * u * (1 - u) + 2.6, i); } });
  const [wide, tight] = L.blocks.gap; let side = any() < .5 ? 1 : -1, bag = [];
  const next = () => { if (!bag.length) { bag = [...L.blocks.kinds]; for (let i = bag.length - 1; i > 0; i--) { const j = Math.floor(any() * (i + 1)); [bag[i], bag[j]] = [bag[j], bag[i]]; } } return bag.pop(); };
  const add = (kind, r, x) => { if (kind === 'rock') kind = r > 880 ? 'ice' : r > 520 ? 'crystal' : 'rock'; const K = KINDS[kind]; blocks.push({ kind, r, x, half: K.half, clear: K.clear || K.half, drift: (K.drift || 0) * L.blocks.drift, pace: K.pace || 0, ph: any() * 6 }); };
  for (let r = 345; r < L.end;) {
    // never where a ramp starts, where a jump comes down, or between the giant bones
    if (ramps.some((q) => (r > q.base - 34 && r < q.top + 8) || (r > q.top + 58 * far && r < q.top + 78 * far + 34)) || (r > 700 && r < 790)) { r += 4; continue; }
    side = -side; const x = side * (1 + 8 * any()), kind = next();
    if (kind === 'rock' && any() < L.blocks.pair) { add('rock', r, x - 11); add('rock', r + 4, x + 11); } // a gap to aim for
    else add(kind, r, kind === 'rope' ? side * KINDS.rope.off : kind === 'shark' ? 0 : x);
    r += (wide + (tight - wide) * (r - 345) / (L.end - 345)) * (.85 + .3 * any());
  }
  return { ramps, coins, blocks };
}
const blockX = (o, t) => o.x + (o.drift ? o.drift * Math.sin(t * o.pace + o.ph) : 0);

class Fight {
  constructor(level, seed) {
    this.L = LEVELS[level]; this.rnd = luck(seed); const c = course(level, seed); this.ramps = c.ramps; this.coins = c.coins.map((k) => ({ ...k, hit: null })); this.blocks = c.blocks.map((k) => ({ ...k, hit: null, woke: null }));
    this.t = 0; this.over = null; this.events = []; this.jumps = []; this.log = []; this.combo = 0; this.safe = 0;
    Object.assign(this, { r: FIGHT.start, v: 24, x: 0, vx: 0, lean: 0, y: .15, fx: 0, fvx: 0, ahead: 28, T: .3, left: 1, hot: 0, f: null, up: null, dash: null, next: 1.6 + this.rnd(), chain: 0, mid: .74, goal: .74, slide: 0, shift: 1.6, wob: 1, ph: this.rnd() * 6 });
  }
  say(name, p) { this.events.push({ t: this.t, name, p }); }
  step(dt, steer, reel) {
    if (this.over) return;
    const { L } = this, t = this.t += dt, F = FIGHT, air = !!this.f;
    // the fish: it wanders, and now and then dashes to one side
    if (!this.dash && t > this.next) { const dir = Math.abs(this.fx) > 9 ? -Math.sign(this.fx) : this.rnd() < .5 ? -1 : 1; this.dash = { dir, at: t + F.warn, to: t + F.warn + F.run }; this.say('warn', dir); }
    if (this.dash && t > this.dash.to) { const angry = this.left < .4; this.chain = angry && !this.chain ? 1 : 0; this.next = t + (this.chain ? .25 : L.every[0] + (L.every[1] - L.every[0]) * this.rnd()) * (angry ? .8 : 1); this.dash = null; }
    const run = this.dash && t >= this.dash.at;
    if (run && !this.dash.said) { this.dash.said = true; this.say('dash', this.dash.dir); }
    const want = run ? lim(this.fx + this.dash.dir * 12, -19, 19) : Math.sin(this.r * .013) * 6;
    this.fvx += (lim((want - this.fx) * 2.4, run ? -30 : -9, run ? 30 : 9) - this.fvx) * Math.min(1, dt * 5); this.fx = lim(this.fx + this.fvx * dt, -room(this.r + this.ahead), room(this.r + this.ahead));
    // the rider: steering, plus a little pull from the line
    this.lean += (steer - this.lean) * Math.min(1, dt * 7);
    this.vx += (steer * 25 * Math.pow(L.speed / 46, .6) + lim((this.fx - this.x) * .45, -6, 6) - this.vx) * Math.min(1, dt * (air ? 1.2 : 6)); this.x = lim(this.x + this.vx * dt, -room(this.r), room(this.r));
    this.v += (L.speed * (1 + F.rush * (1 - this.left)) + (run ? 17 : 0) - (reel ? 4 : 0) + (air ? 6 : 0) - this.v) * Math.min(1, dt * 2.2);
    const from = this.r; this.r += this.v * dt; this.ahead += ((run ? 32 : reel ? 25 : 28) - this.ahead) * Math.min(1, dt * 2);
    // ramps
    this.ramps.forEach((q, i) => {
      if (from < q.base && this.r >= q.base && Math.abs(this.x - q.x) < q.half) { this.up = i; this.say('ramp', i); }
      if (this.up === i && this.r >= q.top) { this.up = null; this.f = { i, n: this.jumps.length, len: F.jump[this.jumps.length % 2] * L.speed / 46, high: F.high[this.jumps.length % 2], u: 0 }; this.combo++; this.jumps.push({ i, t, x: this.x, combo: this.combo }); this.left = Math.max(0, this.left - F.rampHit); this.say('jump', this.jumps.length); }
    });
    if (this.up !== null) { const q = this.ramps[this.up]; const w = q.half - 2; this.x += (lim(this.x, q.x - w, q.x + w) - this.x) * Math.min(1, dt * 9); this.y = .15 + (this.r - q.base) / (q.top - q.base) * q.h; }
    else if (this.f) {
      const f = this.f = { ...this.f }, q = this.ramps[f.i]; f.u = (this.r - q.top) / f.len;
      if (f.u >= 1) { this.f = null; this.jumps[f.n].down = t; this.jumps[f.n].at = { r: this.r, x: this.x }; this.say('land', 1); } else this.y = q.h * (1 - f.u) + 4 * f.high * f.u * (1 - f.u) + .15;
    } else this.y = .14 + .10 * Math.sin(t * 5.1) + .06 * Math.sin(t * 8.3);
    let jolt = 0;
    for (const o of this.blocks) { if (o.kind === 'tentacle' && o.woke === null && o.r - this.r < this.v * KINDS.tentacle.wakes) o.woke = t; if (o.kind === 'whirl' && !air && this.up === null && Math.abs(o.r - this.r) < KINDS.whirl.reach) { const d = o.x - this.x; if (Math.abs(d) < KINDS.whirl.reach) { this.vx += Math.sign(d) * KINDS.whirl.pull * dt; this.v -= 10 * dt; } } }
    for (const o of this.blocks) if (o.hit === null && from < o.r && this.r >= o.r && this.y < 3.6 && t > this.safe && this.up === null) {
      const d = this.x - blockX(o, t); if (Math.abs(d) > o.half + .8) continue;
      o.hit = t; o.at = blockX(o, t);
      if (KINDS[o.kind].soft) { jolt = F.smash.line; this.v *= F.smash.slow; this.say('smash'); continue; }
      jolt = F.bump.line; this.v *= F.bump.slow; this.vx = Math.sign(d || 1) * 16; this.left = Math.min(1, this.left + F.bump.heal); this.safe = t + F.bump.safe; this.combo = 0; this.say('bump', o.kind);
    }
    for (const c of this.coins) if (c.hit === null && from < c.r && this.r >= c.r && Math.abs(this.x - c.x) < 3.4 && Math.abs(this.y + 2.4 - c.y) < 4.5) { c.hit = t; this.say('coin'); }
    // the gold zone slides to a new place now and then
    const M = L.move, half = M ? M.wide / 2 : .12;
    if (M) { if (t > this.shift) { const [a, b] = M.to; do this.goal = a + (b - a) * this.rnd(); while (Math.abs(this.goal - this.mid) < .12); this.shift = t + M.wait[0] + (M.wait[1] - M.wait[0]) * this.rnd(); } this.slide += (lim((this.goal - this.mid) * 5, -M.pace, M.pace) - this.slide) * Math.min(1, dt * 6); this.mid += this.slide * dt; }
    // the line: a dash pulls hardest when the fish is far off to one side
    const side = Math.min(1, Math.abs(this.fx - this.x) / 13), pull = run && !air ? (.22 + .78 * side) * L.pull : 0;
    const going = (reel ? F.reel : -F.rest) * L.quick + pull + this.wob * (.13 * Math.sin(t * 2.3 + this.ph) + .08 * Math.sin(t * 5.7));
    this.T = lim(this.T + going * dt + jolt, 0, 1); this.hot = this.T >= .999 ? this.hot + dt : 0;
    // the fish tires
    const a = this.mid - half, b = this.mid + half, T = this.T, tire = T >= a && T <= b ? L.tire : T > b ? L.tire * .45 : reel ? L.tire * .30 : T < .2 ? -.022 : 0;
    this.left = lim(this.left - tire * (air && tire > 0 ? F.air : 1) * dt, 0, 1);
    if (this.hot > F.snap) { this.over = 'snap'; this.say('snap'); } else if (this.left <= 0 && !air && !this.f && this.up === null) { this.over = 'tired'; this.say('tired'); } else if (this.r > L.end) { this.over = 'away'; this.say('away'); }
    this.log.push({ r: this.r, v: this.v, x: this.x, vx: this.vx, lean: this.lean, y: this.y, fx: this.fx, fvx: this.fvx, ahead: this.ahead, T, gold: [a, b], left: this.left, reel, combo: this.combo, bump: t < this.safe ? F.bump.safe - (this.safe - t) : null, steer, f: this.f, dash: this.dash && { dir: this.dash.dir, run: !!run, a: t - (run ? this.dash.at : this.dash.at - F.warn) } });
  }
}
// A player made of rules. late: seconds behind; sure: how high in the gold it lets the tension go, 0 to 1; answer: whether it reacts to a dash; dodge: how many of the rocks it goes round
function bot({ late = .12, sure = .70, ramps = true, answer = true, dodge = 1, seed = 1 } = {}) {
  let on = false, was = null, back = late; const any = luck(seed);
  return (s) => {
    if (s.dash !== was) { was = s.dash; back = late * (.7 + .9 * any()); }
    const seen = s.log[Math.max(0, s.log.length - 1 - Math.round(back * 120))] || { T: .3, dash: null, fx: 0, gold: FIGHT.gold }, top = seen.gold[0] + (seen.gold[1] - seen.gold[0]) * sure;
    if (seen.T > top || (answer && seen.dash?.run && !s.f && seen.T > .5)) on = false; else if (seen.T < top - .11) on = true;
    const q = ramps && s.ramps.find((k) => k.base > s.r && k.base - s.r < 105); let aim = q ? q.x : answer && seen.dash ? seen.fx + seen.dash.dir * 9 : seen.fx * .6;
    // go round what is in the way, on the nearer side
    if (!s.f) for (const o of s.blocks) { if ((o.seen ??= any()) > dodge) continue; const dt = (o.r - s.r) / s.v; if (dt < .05 || dt > 1.25 - late) continue; const ox = blockX(o, s.t + dt), w = o.clear + 1.9; if (Math.abs(aim - ox) < w || Math.abs(s.x - ox) < w) { let to = ox + (s.x + aim * .3 > ox ? w : -w); if (Math.abs(to) > 18) to = 2 * ox - to; const o2 = s.blocks.find((p) => p !== o && Math.abs(p.r - o.r) < 12); if (o2) to = (ox + blockX(o2, s.t + dt)) / 2; aim = to; break; } }
    const d = aim - s.x - s.vx * .12;
    return [Math.abs(d) < .9 ? 0 : lim(d / 3, -1, 1), on];
  };
}
if (typeof module !== 'undefined') module.exports = { KINDS, Fight, LEVELS, FIGHT, bot, course };
