// The rules of the phone mockup: numbers only, so node can run them (test-rules.js). See CONTRACT.md.
const DOCK = 247, YANK = 2.1, LAND_FOR = 3.2, LOST_FOR = 2.2, LANE = 18, IN = DOCK + 16, AWAY = 60;
const lim = (x, a, b) => Math.max(a, Math.min(b, x));
const lerp = (a, b, k) => a + (b - a) * k;
function luck(seed) { let s = seed >>> 0; return () => { s = (s + 0x6D2B79F5) >>> 0; let t = Math.imul(s ^ (s >>> 15), 1 | s); t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t; return ((t ^ (t >>> 14)) >>> 0) / 4294967296; }; }

// What stands on the water. half: how wide it is to each side; drift and pace: how far and how fast it moves.
const KINDS = {
  rock: { half: 4.3 }, crystal: { half: 3.5 }, ice: { half: 4.4, drift: 3, pace: .5 },
  crates: { half: 2.9, soft: true }, barrel: { half: 2.7, drift: 5, pace: 1.5 },
  rope: { half: 8, off: 7 }, boat: { half: 4.4, drift: 7, pace: .8 }, shark: { half: 2.3, drift: 12, pace: 1.15 },
};
const blockX = (o, t) => o.x + (o.drift ? o.drift * Math.sin(t * o.pace + o.ph) : 0);

const NUM = {
  temper: { calm: -.15, feisty: 0, wild: .18 }, odds: { calm: .4, feisty: .4 }, base: .36, per: .07, // how hard
  // reel. A pair is [at hard 0, at hard 1] unless it says otherwise
  need: [5.2, 5.2], // seconds of reeling in rests to bring it all the way
  rest: [1.75, 1.05], spread: [.15, .45], warn: [.44, .23], fight: [1.0, 1.15], snap: [1.2, .55],
  trick: [.10, .32], // chance of a very short rest after a fight
  back: [.018, .060], // share of the way the fish takes back each second of a fight
  drift: 3.5, // how fast it swims off in a rest when nobody reels
  jab: .05, heal: .045, mend: .5, // a press in a fight; the line heals this fast, and only this much of the damage
  heave: .30, haul: .065,
  // drag
  long: [9.6, 12.2], speed: [46, 62, 12], // gap between obstacles: [start, end of the drag] at hard 0, then at hard 1; every: [from, to] seconds between wrenches at hard 0, then 1
  gap: [[31, 25], [21, 17]], pair: [.3, .8], every: [[3.0, 2.2], [2.4, 1.9]], warnJ: [.45, .30],
  push: [36, 50], aimed: [.2, .9], steer: 28,
};
const span = (p, h) => lerp(p[0], p[1], h);

// The course of one drag: from `start`, `len` long
function course(hard, seed, start = 280, len = 620) {
  const any = luck(seed * 31 + 17), ramps = [], coins = [], blocks = [], end = start + len;
  const coin = (r, x, y, i) => coins.push({ r, x, y, i, hit: null });
  const two = len > 600 && any() < .5, spots = two ? [.22, .60] : [.28 + .3 * any()];
  let side = any() < .5 ? 1 : -1;
  for (const k of spots) {
    const s = 1.1, r = start + len * k, q = { r, x: side * (6 + 3 * any()), s, base: r - 10 * s, top: r + 10 * s, h: 6.9 * s, half: 6 * s, len: 56, high: 11 };
    ramps.push(q); side = -side;
    for (let i = 0; i < 5; i++) coin(q.base - 40 + i * 8, q.x * lim((i + 1) / 4, 0, 1), 2.4, i);
    for (let i = 1; i < 8; i++) { const u = i / 8; coin(q.top + q.len * u, q.x, q.h * (1 - u) + 4 * q.high * u * (1 - u) + 2.6, i); }
  }
  const [g0, g1] = [0, 1].map((i) => lerp(NUM.gap[0][i], NUM.gap[1][i], hard));
  const kinds = ['rock', 'crates', 'barrel', 'rock', 'boat', 'shark', 'rope']; let bag = [];
  const next = () => { if (!bag.length) { bag = [...kinds]; for (let i = bag.length - 1; i > 0; i--) { const j = Math.floor(any() * (i + 1)); [bag[i], bag[j]] = [bag[j], bag[i]]; } } return bag.pop(); };
  const add = (kind, r, x) => { const K = KINDS[kind]; blocks.push({ kind, r, x, half: K.half, drift: K.drift || 0, pace: K.pace || 0, ph: any() * 6, hit: null }); };
  for (let r = start + 70; r < end - 100;) {
    // never at the foot of a ramp or where a jump comes down
    if (ramps.some((q) => (r > q.base - 28 && r < q.top + 8) || (r > q.top + q.len - 14 && r < q.top + q.len + 30))) { r += 3; continue; }
    side = -side; const x = side * (1 + 8 * any()); let kind = next(); if (kind === 'rock') kind = ['rock', 'crystal', 'ice'][Math.floor(any() * 3)];
    if (KINDS[kind].half > 3.4 && kind !== 'rope' && kind !== 'boat' && any() < span(NUM.pair, hard)) { add(kind, r, x * .5 - 11); add(kind, r + 4, x * .5 + 11); } // a gap to aim for
    else add(kind, r, kind === 'rope' ? side * KINDS.rope.off : kind === 'shark' ? 0 : x);
    r += lerp(g0, g1, (r - start) / len) * (.85 + .3 * any());
  }
  return { ramps, coins, blocks };
}

class Game {
  constructor({ seed = 1, streak = 0 } = {}) {
    this.rnd = luck(seed); this.seed = seed; this.streak = streak; this.fishNo = 0; this.clock = 0; this.events = []; this.was = false;
    this.gold = [.88, .96]; this.YANK = YANK; this.LAND_FOR = LAND_FOR; this.LOST_FOR = LOST_FOR; this.next();
  }
  say(name, more) { this.events.push({ name, at: this.clock, ...more }); }
  go(phase) { this.phase = phase; this.t = 0; }
  between(a, b) { return a + (b - a) * this.rnd(); }
  next() {
    this.fishNo++; const u = this.rnd();
    this.temper = this.fishNo === 1 && this.streak === 0 ? 'calm' : u < NUM.odds.calm ? 'calm' : u < NUM.odds.calm + NUM.odds.feisty ? 'feisty' : 'wild';
    this.hard = lim(NUM.base + NUM.per * this.streak + NUM.temper[this.temper], 0, 1);
    this.go('idle'); this.power = 0; this.perfect = false; this.LAND = DOCK + 120; this.flight = 1.1;
    this.fish = { r: this.LAND, x: 0, vx: 0, mood: 'rest' }; this.moodT = 0; this.moodFor = 1; this.pulling = false; this.line = 1; this.heave = 99;
    this.me = { r: DOCK, x: 0, y: 0, v: 0, vx: 0, lean: 0, air: 0, bump: 99, jerk: 99, jerkDir: 0 };
    this.hearts = 3; this.left = 1; this.why = null; this.ride = 0; this.course = { ramps: [], coins: [], blocks: [] };
  }
  mood(mood, secs) { this.fish.mood = mood; this.moodT = 0; this.moodFor = secs; this.say(mood, this.phase === 'drag' ? { dir: this.me.jerkDir } : {}); }
  lose(why) { this.why = why; this.streak = 0; this.pulling = false; this.go('lost'); if (why !== 'hearts') this.say(why); this.say('lost', { why }); }
  step(dt, { hold = false, side = 0, tap = 0 } = {}) {
    const press = hold && !this.was; this.was = hold;
    this.clock += dt; this.t += dt; this.moodT += dt; this.heave += dt; this.me.bump += dt; this.me.jerk += dt;
    this['_' + this.phase](dt, hold, press, side, tap);
  }
  _idle(dt, hold, press) { if (press) this.go('power'); }
  _power(dt, hold) {
    if (hold) { const u = (this.t / 1.35) % 2; this.power = u < 1 ? u : 2 - u; return; }
    this.perfect = this.power >= this.gold[0] && this.power <= this.gold[1];
    this.LAND = DOCK + 60 + 120 * (this.perfect ? 1 : this.power * .97); this.flight = .9 + .4 * (this.LAND - DOCK - 60) / 120;
    this.go('fly'); this.say('cast', { power: this.power, perfect: this.perfect });
  }
  _fly() { this.fish.r = this.LAND; if (this.t >= this.flight) { this.say('plop'); this.toWait(); } }
  toWait() { this.go('wait'); this.waitFor = this.between(.8, 1.8); this.nib = false; }
  _wait() {
    if (!this.nib && this.t > this.waitFor * .45) { this.nib = true; this.say('nibble'); }
    if (this.t >= this.waitFor) { this.go('bite'); this.say('bite'); }
  }
  _bite(dt, hold, press) {
    if (press) { this.go('reel'); this.d0 = this.LAND - IN; this.mend = 1; this.tricked = false; this.say('hook'); this.mood('rest', this.restFor() * 1.1); }
    else if (this.t > 1.6) this.toWait();
  }
  restFor() { return span(NUM.rest, this.hard) * (1 + span(NUM.spread, this.hard) * this.between(-1, 1)); }
  wear(d) {
    const was = this.line; this.line = Math.max(0, this.line - d); this.mend = Math.max(this.line, this.mend - d * (1 - NUM.mend));
    if (was >= .5 && this.line < .5) this.say('strain');
  }
  _reel(dt, hold, press) {
    const h = this.hard, f = this.fish, fighting = f.mood === 'fight';
    if (this.moodT >= this.moodFor) {
      if (f.mood === 'rest') this.mood('warn', span(NUM.warn, h));
      else if (f.mood === 'warn') { this.side = this.rnd() < .5 ? -1 : 1; this.mood('fight', span(NUM.fight, h) * this.between(.8, 1.2)); }
      else { const trick = !this.tricked && this.rnd() < span(NUM.trick, h); this.tricked = trick; this.mood('rest', trick ? this.between(.22, .45) : this.restFor()); this.ended = this.clock; }
    }
    this.pulling = hold && f.mood !== 'fight';
    if (f.mood === 'fight') {
      f.r += this.d0 * span(NUM.back, h) * (hold ? .5 : 1) * dt;
      if (hold) this.wear(dt / span(NUM.snap, h) + (press ? NUM.jab : 0));
    } else {
      if (hold) f.r -= this.d0 / span(NUM.need, h) * dt; else f.r += NUM.drift * (1 + h) * dt;
      if (press && this.ended != null && this.clock - this.ended <= NUM.heave) { f.r -= this.d0 * NUM.haul; this.heave = 0; this.ended = null; this.say('heave'); }
    }
    if (!(fighting && hold)) this.line = Math.max(this.line, Math.min(this.mend, this.line + NUM.heal * dt));
    const want = f.mood === 'fight' ? this.side * 11 : f.mood === 'warn' ? Math.sin(this.clock * 30) * 2 : Math.sin(this.clock * .9) * 4;
    f.vx += (lim((want - f.x) * 3, -24, 24) - f.vx) * Math.min(1, dt * 5); f.x += f.vx * dt;
    if (this.line <= 0) this.lose('snap');
    else if (f.r > this.LAND + AWAY) this.lose('away');
    else if (f.r <= IN) this.toYank();
  }
  toYank() {
    this.go('yank'); this.pulling = false; this.fromR = this.fish.r; this.say('yank');
    const h = this.hard; this.long = span(NUM.long, h) + this.between(-.4, .6); this.len = this.long * (NUM.speed[0] + NUM.speed[1] + NUM.speed[2] * h * 2) / 2;
    this.fish.mood = 'fight'; this.moodT = 0; this.moodFor = YANK;
    this.course = course(h, Math.floor(this.rnd() * 1e9), DOCK + 30, this.len);
  }
  _yank(dt) {
    const k = lim(this.t / YANK, 0, 1), m = this.me, f = this.fish;
    m.r = DOCK + 30 * Math.pow(k, 3.2); m.v = 30 * 3.2 * Math.pow(k, 2.2) / YANK; m.y = .15 * k;
    f.r = lerp(this.fromR, DOCK + 58, k * (2 - k)); f.vx = -f.x * 2; f.x += f.vx * dt;
    if (this.t >= YANK) { this.go('drag'); this.start = m.r; this.ramp = null; this.fly = null; this.safe = 0; this.tug = 0; this.mood('rest', this.between(.9, 1.6)); }
  }
  // the next thing in the way that a jerk can throw the rider into
  jerkWay() {
    const m = this.me, h = this.hard, warn = span(NUM.warnJ, h), free = this.rnd() < .5 ? -1 : 1;
    let dir = free;
    if (this.rnd() < span(NUM.aimed, h)) {
      const o = this.course.blocks.find((b) => { const t = (b.r - m.r) / m.v - warn; return t > .5 && t < 1.5; });
      if (o) dir = Math.sign(blockX(o, this.ride + (o.r - m.r) / m.v) - m.x) || free;
    }
    return Math.abs(m.x) > 9 && dir === Math.sign(m.x) ? -dir : dir;
  }
  _drag(dt, hold, press, side, tap) {
    const m = this.me, f = this.fish, h = this.hard, C = this.course, t = this.ride += dt;
    const onAir = !!this.fly || this.ramp !== null;
    // the fish: calm, then a warning, then the wrench
    if (f.mood === 'rest' && this.moodT >= this.moodFor && !onAir && this.left > .08) { m.jerkDir = this.jerkWay(); this.mood('warn', span(NUM.warnJ, h)); }
    else if (f.mood === 'warn' && this.moodT >= this.moodFor) {
      this.mood('fight', .6); if (!onAir) { m.jerk = 0; this.tug = m.jerkDir * span(NUM.push, h); m.vx += m.jerkDir * 10; this.say('jerk', { dir: m.jerkDir }); }
    } else if (f.mood === 'fight' && this.moodT >= this.moodFor) this.mood('rest', lerp(this.between(...NUM.every[0]), this.between(...NUM.every[1]), h) - .9);
    // steering: a press leans that way, a tap is a nudge
    if (tap) m.vx += tap * 8;
    m.vx += (side * NUM.steer - m.vx) * Math.min(1, dt * (onAir ? 2 : side ? 8 : 7));
    this.tug *= Math.exp(-dt * (side && side === -Math.sign(this.tug) ? 7 : 2.2));
    m.x += (m.vx + this.tug) * dt; if (Math.abs(m.x) > LANE) { m.x = Math.sign(m.x) * LANE; m.vx = 0; this.tug = 0; }
    m.lean += (lim(side + this.tug / 40, -1, 1) - m.lean) * Math.min(1, dt * 8);
    const done = 1 - this.left;
    m.v += (lerp(NUM.speed[0], NUM.speed[1], done) + NUM.speed[2] * h - m.v) * Math.min(1, dt * 2.2);
    const from = m.r; m.r += m.v * dt; this.left = lim(1 - (m.r - this.start) / this.len, 0, 1);
    // ramps and jumps
    for (const q of C.ramps) if (from < q.base && m.r >= q.base && Math.abs(m.x - q.x) < q.half) { this.ramp = q; this.tug = 0; this.say('ramp'); }
    if (this.ramp) {
      const q = this.ramp, w = q.half - 2; m.x += (lim(m.x, q.x - w, q.x + w) - m.x) * Math.min(1, dt * 9); m.y = .15 + (m.r - q.base) / (q.top - q.base) * q.h;
      if (m.r >= q.top) { this.ramp = null; this.fly = q; this.say('jump'); }
    } else if (this.fly) {
      const q = this.fly, u = (m.r - q.top) / q.len;
      if (u >= 1) { this.fly = null; m.air = 0; m.y = .15; this.say('landed'); } else { m.air = Math.max(.001, u); m.y = q.h * (1 - u) + 4 * q.high * u * (1 - u) + .15; }
    } else m.y = .14 + .10 * Math.sin(t * 5.1) + .06 * Math.sin(t * 8.3);
    for (const o of C.blocks) if (o.hit === null && from < o.r && m.r >= o.r && m.y < 3.6 && !this.ramp && t > this.safe) {
      const ox = blockX(o, t), d = m.x - ox; if (Math.abs(d) > o.half + .8) continue;
      o.hit = t; o.at = ox; this.hearts--; this.safe = t + 1.1; m.bump = 0; m.v *= .7; m.vx = Math.sign(d || 1) * 14; this.tug = 0; this.say('bump', { kind: o.kind, hearts: this.hearts });
    }
    for (const c of C.coins) if (c.hit === null && from < c.r && m.r >= c.r && Math.abs(m.x - c.x) < 3.4 && Math.abs(m.y + 2.4 - c.y) < 4.5) { c.hit = t; this.say('coin'); }
    // the fish runs ahead, and darts to the side it is about to wrench to
    const want = f.mood === 'rest' ? m.x * .5 + Math.sin(t * 1.7) * 4 : lim(m.x + m.jerkDir * 11, -19, 19);
    f.vx += (lim((want - f.x) * 4, -30, 30) - f.vx) * Math.min(1, dt * 7); f.x += f.vx * dt;
    f.r += (m.r + (f.mood === 'fight' ? 33 : 28) - f.r) * Math.min(1, dt * 3) + m.v * dt;
    if (this.hearts <= 0) this.lose('hearts');
    else if (this.left <= 0 && !this.fly && !this.ramp) { this.streak++; this.go('land'); this.say('caught'); }
  }
  slow(dt) {
    const m = this.me, k = Math.exp(-dt * 2); m.v *= k; m.vx *= k; m.lean *= k; m.r += m.v * dt; m.x = lim(m.x + m.vx * dt, -LANE, LANE); m.air = 0; m.y += (0.15 * (m.r > DOCK) - m.y) * Math.min(1, dt * 5);
  }
  _land(dt) { this.slow(dt); this.fish.r += (this.me.r + 10 - this.fish.r) * Math.min(1, dt * 2); if (this.t >= LAND_FOR) this.next(); }
  _lost(dt) { this.slow(dt); this.fish.r += 30 * dt; if (this.t >= LOST_FOR) this.next(); }
}
if (typeof module !== 'undefined') module.exports = { Game, KINDS, NUM, course, blockX, luck, lim, DOCK, YANK, LAND_FOR, LOST_FOR };
