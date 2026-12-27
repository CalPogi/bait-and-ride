// The fight on the ride: steer, reel, and keep the line in the gold. Plain numbers only, so node can test it (test-fight.js).
// One run is stepped 120 times a second and every step is kept, so the drawing code can show any moment again.
const FIGHT = {
  gold: [.62, .86], // tension that tires the fish fastest; above it the line is close to snapping
  reel: .38, rest: .55, // how fast tension rises while reeling and falls when you let go, per second
  warn: .70, run: 1.25, // a dash is shown this long before it starts, and lasts this long
  snap: .40, // seconds at full tension before the line breaks
  start: 262, end: 1150, // where the ride starts, and the deep water where the fish gets away
  jump: [70, 78], high: [11, 14], rampHit: .09,
};
// In the game these come from the fish's rarity; a better rod makes the gold wider and a better ride steers faster.
const LEVELS = {
  easy: { tire: .125, pull: .42, every: [4.2, 5.4], speed: 40 },
  medium: { tire: .102, pull: .60, every: [3.3, 4.4], speed: 43 },
  hard: { tire: .092, pull: .78, every: [2.5, 3.5], speed: 46 },
};
const lim = (x, a, b) => Math.max(a, Math.min(b, x));
function luck(seed) { let s = seed >>> 0; return () => { s = (s + 0x6D2B79F5) >>> 0; let t = Math.imul(s ^ (s >>> 15), 1 | s); t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t; return ((t ^ (t >>> 14)) >>> 0) / 4294967296; }; }

// how far to the side there is room: the giant bones stand at 745
const room = (r) => 20 - 9 * lim((r - 670) / 50, 0, 1) * lim((800 - r) / 30, 0, 1);

// ramps: [{ base, top, x, h, half }], coins: [{ r, x, y }]
class Fight {
  constructor(level, seed, ramps, coins = []) {
    this.L = LEVELS[level]; this.rnd = luck(seed); this.ramps = ramps; this.coins = coins.map((c) => ({ ...c, hit: null }));
    this.t = 0; this.over = null; this.events = []; this.jumps = []; this.log = [];
    Object.assign(this, { r: FIGHT.start, v: 24, x: 0, vx: 0, lean: 0, y: .15, fx: 0, fvx: 0, ahead: 28, T: .3, left: 1, hot: 0, f: null, up: null, dash: null, next: 1.6 + this.rnd(), chain: 0, wob: 1, ph: this.rnd() * 6 });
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
    this.vx += (steer * 25 + lim((this.fx - this.x) * .45, -6, 6) - this.vx) * Math.min(1, dt * (air ? 1.2 : 6)); this.x = lim(this.x + this.vx * dt, -room(this.r), room(this.r));
    this.v += (L.speed + (run ? 17 : 0) - (reel && !air ? 4 : 0) + (air ? 6 : 0) - this.v) * Math.min(1, dt * 2.2);
    const from = this.r; this.r += this.v * dt; this.ahead += ((run ? 32 : reel ? 25 : 28) - this.ahead) * Math.min(1, dt * 2);
    // ramps
    this.ramps.forEach((q, i) => {
      if (from < q.base && this.r >= q.base && Math.abs(this.x - q.x) < q.half) { this.up = i; this.say('ramp', i); }
      if (this.up === i && this.r >= q.top) { this.up = null; this.f = { i, n: this.jumps.length, len: F.jump[this.jumps.length % 2], high: F.high[this.jumps.length % 2], u: 0 }; this.jumps.push({ i, t, x: this.x }); this.left = Math.max(0, this.left - F.rampHit); this.say('jump', this.jumps.length); }
    });
    if (this.up !== null) { const q = this.ramps[this.up]; const w = q.half - 2; this.x += (lim(this.x, q.x - w, q.x + w) - this.x) * Math.min(1, dt * 9); this.y = .15 + (this.r - q.base) / (q.top - q.base) * q.h; }
    else if (this.f) {
      const f = this.f = { ...this.f }, q = this.ramps[f.i]; f.u = (this.r - q.top) / f.len;
      if (f.u >= 1) { this.f = null; this.jumps[f.n].down = t; this.jumps[f.n].at = { r: this.r, x: this.x }; this.say('land', 1); } else this.y = q.h * (1 - f.u) + 4 * f.high * f.u * (1 - f.u) + .15;
    } else this.y = .14 + .10 * Math.sin(t * 5.1) + .06 * Math.sin(t * 8.3);
    for (const c of this.coins) if (c.hit === null && from < c.r && this.r >= c.r && Math.abs(this.x - c.x) < 3.4 && Math.abs(this.y + 2.4 - c.y) < 4.5) { c.hit = t; this.say('coin'); }
    // the line: a dash pulls hardest when the fish is far off to one side
    const side = Math.min(1, Math.abs(this.fx - this.x) / 13), pull = run ? (.22 + .78 * side) * L.pull : 0;
    const going = air ? -.55 : (reel ? F.reel : -F.rest) + pull + this.wob * (.13 * Math.sin(t * 2.3 + this.ph) + .08 * Math.sin(t * 5.7));
    this.T = lim(this.T + going * dt, 0, 1); this.hot = this.T >= .999 ? this.hot + dt : 0;
    // the fish tires
    const [a, b] = F.gold, T = this.T, tire = T >= a && T <= b ? L.tire : T > b ? L.tire * .5 : reel ? L.tire * .30 : T < .2 ? -.022 : 0;
    if (!air) this.left = lim(this.left - tire * dt, 0, 1);
    if (this.hot > F.snap) { this.over = 'snap'; this.say('snap'); } else if (this.left <= 0 && !air && !this.f && this.up === null) { this.over = 'tired'; this.say('tired'); } else if (this.r > F.end) { this.over = 'away'; this.say('away'); }
    this.log.push({ r: this.r, v: this.v, x: this.x, vx: this.vx, lean: this.lean, y: this.y, fx: this.fx, fvx: this.fvx, ahead: this.ahead, T, left: this.left, reel: reel && !air, steer, f: this.f, dash: this.dash && { dir: this.dash.dir, run: !!run, a: t - (run ? this.dash.at : this.dash.at - F.warn) } });
  }
}
// A player made of rules. late: seconds behind; sure: how high it lets the tension go; answer: whether it reacts to a dash
function bot({ late = .12, sure = .80, ramps = true, answer = true, seed = 1 } = {}) {
  let on = false, was = null, back = late; const any = luck(seed);
  return (s) => {
    if (s.dash !== was) { was = s.dash; back = late * (.7 + .9 * any()); }
    const seen = s.log[Math.max(0, s.log.length - 1 - Math.round(back * 120))] || { T: .3, dash: null, fx: 0 };
    if (seen.T > sure || (answer && seen.dash?.run && seen.T > .5)) on = false; else if (seen.T < sure - .13) on = true;
    if (s.f) on = false;
    const q = ramps && s.ramps.find((k) => k.base > s.r && k.base - s.r < 105), aim = q ? q.x : answer && seen.dash ? seen.fx + seen.dash.dir * 9 : seen.fx * .6, d = aim - s.x - s.vx * .12;
    return [Math.abs(d) < .9 ? 0 : lim(d / 3, -1, 1), on];
  };
}
if (typeof module !== 'undefined') module.exports = { Fight, LEVELS, FIGHT, bot };
