// The film: what happens when, where the camera is and what the screen shows. draw(t) shows the moment t, in seconds.
const $ = (id) => document.getElementById(id);
const DOCK = 247, DOCK_Y = 4, LAND = 900;
const CHARGE = .9, LETGO = 2.35, FLY = 2.55, PLOP = 5.0, BITE = 7.9, HOOK = 8.75, LEAVE = 9.75, ON = 12.10; // the fight starts at ON
// getting on the board: crouch, jump, a flip in slow motion while the board leaps up to meet the feet, slam, and off
const JUMP = LEAVE + .42, SLAM = LEAVE + 1.68, MEET = LEAVE + 1.36, BURST = LEAVE + .30;
const STEP = 1 / 120, NEVER = 1e6;
// set by a run: when the fish is worn out, the three heaves, the leap, the card and the tank
let LEAP, CARD, TANK, END, DONE, FAIL, HEAVES = [], hop = [], run = null, live = false;

// ---------- the ride ----------
const leapU = (t) => curve([[JUMP, 0], [JUMP + .32, .40], [JUMP + .86, .64], [SLAM, 1]], t);
function lay_out() {
  hop = []; for (let t = LEAVE; t < ON; t += STEP) hop.push(DOCK + 11.5 * leapU(t) + (FIGHT.start - DOCK - 11.5) * Math.pow(clamp((t - SLAM) / (ON - SLAM)), 2.2));
}
// rocks and barrels: a few loose copies, moved to whatever is close
const ROCKS = [], BARRELS = [];
function lay_blocks(t, r) {
  if (!ROCKS.length) { for (let i = 0; i < 12; i++) ROCKS.push(piece(i % 2 ? 'SeaRock' : 'SeaRock2', .60)); for (let i = 0; i < 7; i++) BARRELS.push(piece('BarrelSet', 1.45)); }
  const used = { rock: 0, barrel: 0 }; for (const m of [...ROCKS, ...BARRELS]) m.visible = false;
  if (t < ON || t > DONE + .6 || t > LEAP) return;
  const T = t - ON, near = run.blocks.filter((o) => o.r > r - 22 && o.r < r + 330);
  for (const o of near) {
    const list = o.kind === 'rock' ? ROCKS : BARRELS, m = list[used[o.kind]++]; if (!m) continue; const since = o.hit === null ? -1 : T - o.hit;
    if (o.kind === 'barrel' && since > .02) { splash(V(o.at, 0, -o.r), since, 1.8, 41, 50); continue; }
    m.visible = true; const up = 1 - ease(260, 330, o.r - r); m.position.set(blockX(o, T), (o.kind === 'rock' ? -.4 : -.8 + .3 * Math.sin(T * 3 + o.ph)) - 9 * (1 - up), -o.r); m.rotation.set(o.kind === 'barrel' ? .10 * Math.sin(T * 2.2 + o.ph) : 0, o.r % 6.28, o.kind === 'barrel' ? .14 * Math.sin(T * 2.7 + o.ph) : 0);
    if (since > 0) splash(V(o.at + (now(t).x > o.at ? 3 : -3), 0, -o.r), since, 1.3, 43, 40);
    if (o.r - r < 130) for (const k of [0, .5]) { const a = (T * .7 + k + o.r) % 1; ring(V(m.position.x, 0, -o.r), o.half * (1 + a * .55), .5 * (1 - a) * up); }
  }
}
// Starts a catch. With a bot the whole of it is worked out at once; without one, advance() plays it as buttons are pressed.
function start_run(level, seed, play) {
  run = new Fight(level, seed); run.play = play; live = !play; LEAP = CARD = TANK = END = DONE = FAIL = NEVER; HEAVES = [];
  if (play) { while (END === NEVER && FAIL === NEVER) advance(ON + (run.log.length + 1.5) * STEP, 0, false); advance(LEAP, 0, false); if (FAIL < NEVER) END = FAIL + 3; }
}
const OPEN = [2.95, .85, .85], TUG = 2.5; // how long before each pull is asked for, and when the line suddenly jerks
const FAKE = 1.0, SWELL = 2.0, OUT = 2.6; // after the last pull: the light goes out, the sea lifts, the fish is out
const askAt = () => (HEAVES.length ? HEAVES[HEAVES.length - 1] : DONE) + OPEN[HEAVES.length];
function heave(t) { if (DONE === NEVER || HEAVES.length > 2 || t < askAt()) return; HEAVES.push(t); if (HEAVES.length === 3) { LEAP = t + OUT; CARD = LEAP + 5.7; TANK = CARD + 4.0; END = TANK + 5; } }
function advance(to, steer, reel) {
  while (ON + run.log.length * STEP < Math.min(to, LEAP)) {
    const t = ON + run.log.length * STEP;
    if (!run.over) { run.step(STEP, ...(run.play ? run.play(run) : [steer, reel])); if (run.over === 'tired') DONE = t; else if (run.over) FAIL = t; continue; }
    // after the fight the board glides to a stop and the fish sinks under it, or swims off if the line broke
    const p = run.log[run.log.length - 1], lost = FAIL < NEVER, v = mix(p.v, lost ? 4 : 1.2, STEP * (lost ? .9 : 2.4));
    run.log.push({ ...p, v, r: p.r + v * STEP, vx: p.vx * .97, x: p.x + p.vx * STEP * .6, lean: p.lean * .97, y: .14 + .06 * Math.sin(t * 2.2), fx: lost ? p.fx + 14 * STEP * Math.sign(p.fx - p.x || 1) : mix(p.fx, p.x + 1, STEP * 1.6), fvx: 0, ahead: lost ? p.ahead + 46 * STEP : mix(p.ahead, 11, STEP * 1.9), T: lost ? 0 : mix(p.T, .05, STEP * 5), reel: false, steer: 0, f: null, dash: null });
    if (!lost && HEAVES.length < 3 && t > askAt() + (run.play ? .42 : 2.2)) heave(t);
  }
}
const now = (t) => run.log[Math.max(0, Math.min(run.log.length - 1, Math.floor((t - ON) / STEP)))];
const ran = (t) => t < LEAVE ? DOCK : t < ON ? hop[Math.min(hop.length - 1, Math.floor((t - LEAVE) / STEP))] : now(t)?.r ?? FIGHT.start;
function rider(t) {
  if (t < LEAVE) return { p: V(0, DOCK_Y, -DOCK), r: DOCK, yaw: 0, pitch: 0, roll: 0, air: 0, on: 0, head: 0 };
  const e = now(t); if (t < ON || !e) {
    const u = leapU(t), y = DOCK_Y * (1 - u) + 4 * 6.4 * u * (1 - u) + .14 * u, dip = t > SLAM ? -.35 * Math.exp((SLAM - t) * 5) * Math.cos((t - SLAM) * 13) : 0;
    return { p: V(0, y + dip, -ran(t)), r: ran(t), yaw: 0, head: 0, pitch: t > SLAM ? .22 * Math.sin((t - SLAM) * 12) * Math.exp((SLAM - t) * 4) + .25 * ease(ON - .35, ON, t) : 0, roll: 0, air: 0, f: null, on: clamp((t - LEAVE) / (ON - LEAVE)), flip: -Math.PI * 2 * ease(.06, .70, u) };
  }
  const b = now(t - .06), f = e.f, head = -Math.atan(e.vx / Math.max(12, e.v)), rise = clamp((e.y - b.y) / Math.max(1, e.r - b.r), -.5, .6) * (f ? .8 : 1), spin = f && f.n % 2 ? ease(.10, .84, f.u) * Math.PI * 2 : 0;
  if (t > DONE) { // the board answers every pull, spins with the water, is lifted, thrown up and pushed under by the weight
    const a = t - DONE, jerk = a > TUG ? Math.exp((TUG - a) * 3.2) : 0, n = lift(t), b = beat(t), q = t - LEAP, whirl = (n > 1 ? n - 1 : 0) * (1 - gone(t)), up = swell(t), fly = q > 0 && q < 1.5 ? Math.sin(Math.PI * Math.pow(q / 1.5, .7)) : 0, sunk = q > HELD ? Math.exp((HELD - q) * 1.7) * Math.cos((q - HELD) * 9) : 0;
    const taut = ease(TUG, TUG + .1, a) * (1 - gone(t)) * (q < 0 ? 1 : 0);
    return { p: V(e.x + .5 * whirl * Math.sin(t * 2.6), e.y + (q < 0 ? 1.5 * up * up : 1.5 * (1 - ease(0, .8, q))) + 3.4 * fly - .75 * sunk - .12 * taut, -e.r - 1.6 * jerk + .5 * b), r: e.r, yaw: head * (1 - ease(0, .8, a)) + .22 * whirl * Math.sin(t * 2.1), head: head * (1 - ease(0, .8, a)), pitch: -.10 * taut - .22 * jerk + .16 * b + .20 * up * (q < 0 ? 1 : 0) + .35 * fly * Math.cos(q * 5), roll: .14 * whirl * Math.sin(t * 3.3) + .02 * Math.sin(t * 1.7), air: 0, f: null, on: 1, spin: 0, e };
  }
  const hurt = e.bump !== null && e.bump < .8 ? Math.exp(-e.bump * 4) : 0;
  return { p: V(e.x, e.y + 1.1 * hurt * Math.abs(Math.sin(e.bump * 9)), -e.r), r: e.r, yaw: head * 1.1 + spin + .5 * hurt * Math.sin(e.bump * 16), head, pitch: rise * .8 - .25 * hurt, roll: .35 * hurt * Math.sin(e.bump * 13) - e.lean * (f ? .12 : .40), air: f ? Math.sin(Math.PI * f.u) : 0, f, on: 1, spin, e };
}
// the fish under water, ahead of the rider
function pull(t) {
  if (t < LEAVE) { // circling the bobber
    const a = t * 1.5 + 1.2, close = ease(BITE - 1.6, BITE - .1, t), rad = mix(mix(15, 8.5, ease(PLOP, BITE - 1.6, t)), 1.2, close);
    return { p: V(Math.cos(a) * rad, -1, -LAND + Math.sin(a) * rad), yaw: -a + Math.PI, pace: 1 };
  }
  const e = now(t); if (t < ON || !e) return { p: V(0, -1, -ran(t) - 28), yaw: 0, pace: 2.2 };
  if (t > DONE) { // it sinks out of sight, then something far bigger than it looked slides in from behind, right under the board
    const a = t - DONE; if (a < .45) return { p: V(e.fx, -1, -e.r - e.ahead), yaw: 0, pace: 1 };
    const u = (a - .45) / 1.75; return u < 1 ? { p: V(e.x + 2.2 * Math.sin(u * 5), -1, -e.r + mix(27, -27, u)), yaw: -.35 * Math.cos(u * 5), pace: 1.4 } : { p: V(e.x + 1, -1, -e.r - 11), yaw: t * 1.3, pace: 1.2 };
  }
  return { p: V(e.fx, -1, -e.r - e.ahead), yaw: -Math.atan(e.fvx / 34), pace: e.dash?.run ? 3.4 : DONE < t ? .8 : 2.2 };
}
const flyAt = (t) => { const u = clamp((t - FLY) / (PLOP - FLY)), w = 1 - Math.pow(1 - u, 1.25); return V(0, mix(12, 0, u) + 4 * 62 * w * (1 - w), -mix(DOCK + 8, LAND, w)); };

// ---------- the catch ----------
// each heave is a hard pull that dies away; lift() counts how far the fish has come up
const beat = (t) => HEAVES.reduce((s, h) => t > h ? Math.max(s, ease(0, .10, t - h) * Math.exp(-(t - h) * 3.4)) : s, 0), lift = (t) => HEAVES.reduce((s, h) => s + ease(h, h + .35, t), 0);
const curve = (P, x) => { let i = 0; while (i < P.length - 2 && x > P[i + 1][0]) i++; return mix(P[i][1], P[i + 1][1], clamp((x - P[i][0]) / (P[i + 1][0] - P[i][0]))); };
// the leap starts fast, freezes, then runs slow; everything that flies uses this clock
const FREEZE = [.26, .84], HELD = 3.05, HOIST = 4.0;
const warp = (a) => curve([[0, 0], [FREEZE[0], .32], [FREEZE[1], .36], [2.4, 1.0], [2.9, 1.5], [9, 7.6]], a);
const third = () => HEAVES[2] ?? NEVER, gone = (t) => ease(third() + FAKE, third() + FAKE + .12, t), swell = (t) => LEAP < NEVER ? ease(third() + SWELL, LEAP, t) : 0;
const GLOWS = ['#ffffff', '#2f7bff', '#b34dff', '#ffb80f']; // the water shows a better rarity with every heave

// ---------- poses ----------
const POSE = {
  wait: { hip: [0, 2.32, 0], lean: 0, side: 0, twist: -.12, look: 0, nod: 0, handR: [.75, 2.75, -1.35], handL: [0, 0, 0], free: 0, footL: [-.52, 0, -.1], footR: [.55, 0, .25], rodE: .75, rodS: -.05, toes: 0 },
  wind: { hip: [.1, 2.2, .15], lean: .22, side: -.05, twist: -.55, look: 0, nod: .12, handR: [1.25, 4.35, .35], handL: [0, 0, 0], free: 0, footL: [-.55, 0, -.7], footR: [.6, 0, .7], rodE: 2.35, rodS: .1, toes: 0 },
  cast: { hip: [0, 2.15, -.25], lean: -.32, side: 0, twist: .3, look: 0, nod: .1, handR: [.55, 3.15, -2.05], handL: [0, 0, 0], free: 0, footL: [-.55, 0, -.8], footR: [.6, 0, .75], rodE: .22, rodS: 0, toes: 0 },
  yank: { hip: [0, 1.75, .55], lean: .5, side: 0, twist: 0, look: 0, nod: -.05, handR: [.35, 2.6, -1.25], handL: [0, 0, 0], free: 0, footL: [-.6, 0, -.95], footR: [.6, 0, -.7], rodE: .95, rodS: 0, toes: 0 },
  hop: { hip: [0, 2.35, 0], lean: -.05, side: 0, twist: 0, look: 0, nod: .1, handR: [.7, 3.6, -1.5], handL: [-2.0, 4.0, .1], free: 1, footL: [-.45, .95, -.75], footR: [.5, .45, .7], rodE: .35, rodS: 0, toes: 0 },
  coil: { hip: [0, 1.25, .35], lean: -.45, side: 0, twist: 0, look: 0, nod: .35, handR: [.6, 2.2, -1.5], handL: [-1.5, 1.4, .9], free: 1, footL: [-.6, 0, -.55], footR: [.6, 0, .55], rodE: .5, rodS: 0, toes: 0 },
  tuck: { hip: [0, 2.3, 0], lean: -.55, side: 0, twist: 0, look: 0, nod: -.1, handR: [.75, 2.9, -1.35], handL: [-.7, 1.9, -1.0], free: 1, footL: [-.45, 1.15, -.75], footR: [.45, 1.15, -.55], rodE: .5, rodS: 0, toes: 0 },
  open: { hip: [0, 2.35, 0], lean: .1, side: 0, twist: .5, look: 0, nod: -.25, handR: [1.5, 4.0, -.7], handL: [-2.0, 3.8, .2], free: 1, footL: [-.1, .22, 1.05], footR: [.1, .22, -.95], rodE: 1.0, rodS: .3, toes: .9 },
  slam: { hip: [.05, 1.05, .1], lean: -.35, side: 0, twist: .65, look: 0, nod: .3, handR: [1.2, 2.3, -1.2], handL: [-1.7, 2.6, .8], free: 1, footL: [-.1, .22, 1.15], footR: [.1, .22, -1.05], rodE: .35, rodS: .15, toes: .9 },
  ride: { hip: [.05, 1.72, .15], lean: .22, side: 0, twist: .62, look: 0, nod: .02, handR: [.72, 2.75, -1.35], handL: [0, 0, 0], free: 0, footL: [-.1, .22, 1.05], footR: [.1, .22, -.95], rodE: .55, rodS: .05, toes: .9 },
  grab: { hip: [.05, 1.42, .05], lean: -.25, side: 0, twist: .7, look: .1, nod: .15, handR: [1.35, 3.3, -.75], handL: [-.75, .55, -.35], free: 1, footL: [-.1, .22, 1.05], footR: [.1, .22, -.95], rodE: .9, rodS: .5, toes: .9 },
  star: { hip: [.05, 1.95, 0], lean: .1, side: 0, twist: .4, look: 0, nod: .1, handR: [1.6, 4.1, -.6], handL: [-1.9, 4.2, .3], free: 1, footL: [-.1, .22, 1.05], footR: [.1, .22, -.95], rodE: 1.0, rodS: .4, toes: .9 },
  haul: { hip: [.05, 1.6, .5], lean: .55, side: 0, twist: .3, look: 0, nod: .1, handR: [.55, 3.2, -.75], handL: [0, 0, 0], free: 0, footL: [-.1, .22, 1.05], footR: [.1, .22, -.95], rodE: 1.25, rodS: 0, toes: .9 },
  heave: { hip: [.05, 1.32, 1.0], lean: .95, side: -.08, twist: .22, look: 0, nod: .3, handR: [.6, 3.0, .15], handL: [0, 0, 0], free: 0, footL: [-.1, .22, 1.05], footR: [.1, .22, -.95], rodE: 1.55, rodS: 0, toes: .9 },
  rest: { hip: [.05, 1.95, .05], lean: -.12, side: 0, twist: .35, look: 0, nod: -.32, handR: [.7, 2.7, -1.4], handL: [0, 0, 0], free: 0, footL: [-.1, .22, 1.0], footR: [.1, .22, -.9], rodE: .35, rodS: 0, toes: .9 },
  lurch: { hip: [.05, 1.45, -.75], lean: -.95, side: 0, twist: .15, look: 0, nod: .75, handR: [.45, 1.9, -2.6], handL: [0, 0, 0], free: 0, footL: [-.1, .22, 1.15], footR: [.1, .22, -1.05], rodE: -.12, rodS: 0, toes: .9 },
  brace: { hip: [.05, 1.15, .25], lean: .1, side: 0, twist: .2, look: 0, nod: -.2, handR: [1.7, 2.4, -.7], handL: [-1.8, 2.6, -.3], free: 1, footL: [-.35, .22, 1.2], footR: [.35, .22, -1.1], rodE: .7, rodS: .5, toes: .9 },
  thrown: { hip: [0, 2.1, .1], lean: .35, side: .1, twist: 0, look: 0, nod: .45, handR: [2.0, 4.4, .2], handL: [-2.0, 4.6, .1], free: 1, footL: [-.8, .5, -.3], footR: [.8, .35, .2], rodE: 1.2, rodS: .5, toes: 0 },
  awe: { hip: [0, 2.1, .1], lean: .22, side: 0, twist: 0, look: 0, nod: .5, handR: [1.6, 2.0, -.2], handL: [-1.6, 2.0, -.2], free: 1, footL: [-.6, .22, .1], footR: [.6, .22, .1], rodE: 1.2, rodS: .5, toes: 0 },
  reach: { hip: [0, 1.7, .1], lean: .12, side: 0, twist: 0, look: 0, nod: .55, handR: [1.2, 4.6, -.5], handL: [-1.2, 4.6, -.5], free: 1, footL: [-.75, .22, .1], footR: [.75, .22, .1], rodE: 1.2, rodS: .5, toes: 0 },
  crush: { hip: [0, .95, .1], lean: -.12, side: 0, twist: 0, look: 0, nod: -.05, handR: [1.25, 3.35, -.35], handL: [-1.25, 3.35, -.35], free: 1, footL: [-.95, .22, .1], footR: [.95, .22, .1], rodE: 1.2, rodS: .5, toes: 0 },
  hoist: { hip: [0, 2.05, 0], lean: .10, side: 0, twist: 0, look: 0, nod: .22, handR: [1.35, 5.0, -.35], handL: [-1.35, 5.0, -.35], free: 1, footL: [-.62, .22, .1], footR: [.62, .22, .1], rodE: 1.3, rodS: .3, toes: 0 },
  cheer: { hip: [.05, 2.15, .05], lean: .15, side: 0, twist: .15, look: 0, nod: .3, handR: [1.2, 4.75, -.4], handL: [-1.35, 4.85, -.2], free: 1, footL: [-.1, .22, 1.0], footR: [.1, .22, -.9], rodE: 1.3, rodS: .3, toes: .9 },
};
function poseAt(t) {
  const at = (list) => { let p = POSE[list[0][1]]; for (const [when, name, over] of list) p = mixPose(p, POSE[name], ease(when, when + over, t)); return p; };
  const list = [[0, 'wait', .01], [CHARGE, 'wind', 1.0], [LETGO, 'cast', .2], [LETGO + .9, 'wait', .7], [HOOK, 'yank', .22], [LEAVE - .10, 'coil', .32], [JUMP - .02, 'hop', .14], [JUMP + .10, 'tuck', .16], [JUMP + .62, 'open', .3], [SLAM - .03, 'slam', .10], [SLAM + .28, 'ride', .30]];
  run.jumps.forEach((j, n) => { list.push([ON + j.t + .08, n % 2 ? 'star' : 'grab', .35]); if (j.down) list.push([ON + j.down - .4, 'ride', .4]); });
  if (DONE < NEVER) list.push([DONE + .4, 'rest', .5], [DONE + TUG, 'lurch', .09], [DONE + TUG + .32, 'haul', .3]);
  if (LEAP < NEVER) list.push([third() + FAKE, 'rest', .35], [third() + SWELL, 'brace', .3], [LEAP, 'thrown', .15], [LEAP + 1.15, 'awe', .35], [LEAP + HELD - .7, 'reach', .35], [LEAP + HELD - .02, 'crush', .10], [LEAP + HOIST - .12, 'hoist', .16]);
  let p = at(list); const e = t > ON && t < DONE ? now(t) : null;
  if (e && !e.f) p = mixPose(p, POSE.haul, clamp(e.T * 1.1) * .85); // leaning back shows how tight the line is
  p = mixPose(p, POSE.heave, beat(t));
  const breath = Math.sin(t * 2.4) * .02, idle = t > third() + FAKE + .2 && t < third() + SWELL ? Math.sin((t - third() - FAKE - .2) * 7) * .7 : 0, shaky = t > LEAP + HELD && t < LEAP + HOIST ? .07 * Math.sin(t * 44) : 0;
  if (shaky) p = { ...p, handL: [p.handL[0], p.handL[1] + shaky, p.handL[2]], handR: [p.handR[0], p.handR[1] - shaky, p.handR[2]] };
  return { ...p, look: p.look + idle, hip: [p.hip[0], p.hip[1] + breath, p.hip[2]] };
}

// ---------- camera ----------
const from = V(), to = V(); let fov = 60, tilt = 0;
const shake = (t, big) => V(Math.sin(t * 61) * big, Math.sin(t * 73 + 1) * big, Math.sin(t * 53 + 2) * big * .5);
function shoot(t, R, F) {
  tilt = 0;
  if (t < FLY + .25) { const k = ease(0, 2.2, t); from.set(mix(4.6, 3.6, k), DOCK_Y + mix(8.2, 7.2, k), -DOCK + mix(15.5, 12.5, k)); to.set(0, DOCK_Y + 3.6, -DOCK - 14); fov = 62; return; }
  if (t < PLOP + .45) { const b = flyAt(Math.min(t, PLOP)), u = ease(FLY + .25, PLOP, t); from.copy(b).add(V(mix(5, 9, u), mix(3, 10, u), mix(15, 19, u))); from.y = Math.max(from.y, 7); to.copy(b).add(V(0, -1 - 2 * u, -9 * (1 - u))); fov = 66; return; }
  if (t < HOOK + .12) { const u = ease(PLOP, HOOK, t), a = .35 + u * .28, d = mix(24, 14.5, u); from.set(Math.sin(a) * d, mix(16, 10.5, u), -LAND + Math.cos(a) * d); to.set(0, 0, -LAND - 1); if (t > BITE) from.add(shake(t, .07)); fov = 52; return; }
  if (t < JUMP - .02) { const u = ease(HOOK, JUMP, t), c = ease(LEAVE - .05, JUMP, t); from.set(mix(-10.5, -8.4, u), DOCK_Y + mix(3.8, 2.2, u), -DOCK - mix(7.5, 8.6, u)); to.copy(R.p).add(V(0, 2.7 - .7 * c, -.6)); fov = 50 - 7 * c; from.add(shake(t, .03 * c)); return; }
  if (t < SLAM + .22) { // low on the water, looking up at the jump
    const u = leapU(t), slowly = ease(JUMP + .3, JUMP + .6, t) * (1 - ease(SLAM - .25, SLAM, t)), hit = t > SLAM ? Math.exp((SLAM - t) * 7) : 0; from.set(mix(9.5, 8.2, u), mix(1.3, 2.3, u), -DOCK - mix(20, 23.5, u)); to.copy(R.p).add(V(0, mix(1.6, 2.1, u), -1)); fov = 51 - 10 * slowly; tilt = .05 * slowly; from.add(shake(t, .45 * hit)); return;
  }
  if (t < Math.min(DONE, LEAP)) {
    const r = R.r, f = R.f, T = R.e?.T || 0, dash = R.e?.dash?.run ? Math.sin(clamp(R.e.dash.a / FIGHT.run) * Math.PI) : 0;
    from.set(R.p.x * .72, Math.max(R.p.y * .72, 0) + 10.2, -r + 16); to.set(R.p.x * .8 + F.p.x * .16, R.p.y * .8 + 1.4, -r - 16); fov = 68 + 4 * R.air + 7 * dash; tilt = R.roll * .10; from.add(shake(t, .018 + ((R.e?.bump ?? 9) < .5 ? .6 * Math.exp(-R.e.bump * 7) : 0) + .16 * ease(.84, 1, T) + .05 * dash));
    if (t < ON + .30) { // swing round behind as the line goes tight
      const u = ease(SLAM + .22, ON + .30, t), side = V(8.2, 2.3, -DOCK - 23.5), look = R.p.clone().add(V(0, 2.1, -1)); from.copy(side.lerp(from.clone(), u)); from.x += 5 * Math.sin(u * Math.PI); from.y += 1.5 * Math.sin(u * Math.PI); to.copy(look.lerp(to.clone(), u * u)); fov = mix(60, fov + 9 * ease(ON - .25, ON + .05, t), u); return;
    }
    fov += 9 * Math.exp((ON + .3 - t) * 2.5);
    if (live) return;
    // jump 1 from the side and a little ahead, jump 2 from the front inside the turn
    if (f?.n === 0 && f.u < .86) { const u = f.u / .86; from.set(R.p.x + mix(21, 16, u), mix(9, 15, u), -r - mix(17, 9, u)); to.set(R.p.x, R.p.y * .8 + 1.2, -r + 1); fov = 58; tilt = 0; }
    if (f?.n === 1 && f.u > .02 && f.u < .74) { const u = f.u; from.set(R.p.x - mix(8.5, 6, u), R.p.y + mix(-3.5, -2.2, u), -r - 13.5); from.y = Math.max(from.y, 1.6); to.copy(R.p).add(V(0, 2.4, 0)); fov = 58; tilt = .10; }
    return;
  }
  if (t < LEAP) {
    const a = t - DONE, n = lift(t), b = beat(t), x = now(t).x, k = -now(t).r, [h1, h2, h3] = [0, 1, 2].map((i) => HEAVES[i] ?? NEVER);
    if (a < 1.95) { // straight up: a small board on a big sea, and the shadow passing under it
      const u = ease(.05, 1.0, a), s = R.p; from.lerpVectors(V(s.x * .72, 10.2, k + 16), V(x + 2, 31 - 4 * ease(.9, 2, a), k + 7), u); to.lerpVectors(V(s.x * .8, 1.4, k - 16), V(x, 0, k - 2.5), u); fov = mix(68, 50, u); tilt = .10 * u * (1 - a / 1.95); return;
    }
    if (a < TUG) { const u = (a - 1.95) / (TUG - 1.95); from.set(x - 2.6 + .5 * u, 3.0, k - 7.4 + 1.2 * u); to.set(x + .1, 3.7, k); fov = 40; return; } // the face, a moment before it happens
    if (t < h1 + .6) { // from the side: the whole length of the rod
      const u = ease(TUG, TUG + 1.2, a), j = Math.exp((TUG - a) * 4); from.set(x + 12.5 - u, 2.4, k - 5.6); to.set(x, 3.0, k - 4.6); fov = 50 - 4 * b; tilt = -.05 * j - .06 * b; from.add(shake(t, .30 * j + .25 * b)); return;
    }
    if (t < h2 + .6) { // from the water, over the light, at the player leaning back
      const u = ease(h1 + .6, h1 + 1.8, t); from.set(x - 4.6 + .9 * u, 1.5, k - 12.6 + 1.0 * u); to.set(x + .5, 3.0, k); fov = 46 - 5 * b; tilt = -.06 - .05 * b; from.add(shake(t, .05 + .28 * b)); return;
    }
    if (t < h3 + FAKE + .12) { // circling the whirlpool
      const w = .55 + (t - h2) * .42, d = 17 - 1.5 * b; from.set(x + Math.sin(w) * d, 8.6 - 1.2 * b, k - 6.5 + Math.cos(w) * d); to.set(x + .4, 1.0, k - 6.0); fov = 50 - 4 * b; tilt = .05; from.add(shake(t, .06 + .34 * b)); return;
    }
    const u = (t - h3 - FAKE) / (OUT - FAKE), up = swell(t); from.set(x + 6.6 - 1.0 * u, 2.7 - .6 * up, k + 10.5 - 1.8 * u); to.set(x + .8, 2.4 + 1.2 * up, k - 9); fov = 54 + 6 * up; from.add(shake(t, .26 * up * up)); return; // nothing at all, then the sea lifts
  }
  if (t < TANK) {
    const a = t - LEAP, k = -LEAPAT.r, x = LEAPAT.x;
    if (a < FREEZE[0]) { from.set(x + 5.6, 2.1, k + 8.7); to.set(x + 1.2, mix(3.6, 7.2, ease(0, .2, a)), k - 8); fov = mix(60, 66, a / FREEZE[0]); tilt = .05; from.add(shake(t, .7 * Math.exp(-a * 5))); return; }
    // from the front for the whole reveal: the fish comes at you, then into the player's arms
    const f = ease(FREEZE[1], 2.6, a), g = ease(2.3, HELD + .1, a), z = ease(HOIST - .1, HOIST + .25, a), o = ease(HOIST, 5.7, a);
    from.set(x + mix(mix(-5.2, -1.2, f), 1.2, g) + 2.4 * o, mix(mix(8.4, 7.4, f), 2.8, g), k - mix(mix(23.5, 21.5, f), 13.4 - 1.4 * z, g)); to.set(x + .4 * (1 - g), mix(mix(8.0, 6.9, f), 4.4 + .9 * z, g), k - mix(6, 0, g)); fov = mix(58, 54, g); tilt = mix(-.06, .03, f) * (1 - g);
    from.add(shake(t, a < FREEZE[1] ? .03 : a > HELD ? .5 * Math.exp((HELD - a) * 6) + (a > HOIST ? .2 * Math.exp((HOIST - a) * 8) : 0) : .35 * Math.exp((FREEZE[1] - a) * 7))); return;
  }
  const u = ease(TANK, END, t), M = spots.TankReef.find((e) => e.g === 'Plot2').M; from.set(mix(9, 3, u), mix(11.5, 9.5, u), -mix(35, 26.5, u)).applyMatrix4(M); to.set(0, 6.6, 0).applyMatrix4(M); fov = 46;
}
const LEAPAT = { r: 0, x: 0 };

// ---------- one moment ----------
const LINES = [[360, 'Uncommon', '#8fd77f'], [510, 'Rare', '#6cbcf2'], [660, 'Epic', '#be98f2'], [810, 'Legendary', '#f7cc5a']];
const RED = new T3.Color('#ff3b2a'), lampC = new T3.Color();
function draw(renderer, cam, t) {
  const ride = t >= LEAVE, R = rider(Math.min(t, LEAP + 3)), F = pull(Math.min(t, LEAP));
  LEAPAT.r = ran(Math.min(t, LEAP)); LEAPAT.x = t > ON ? now(Math.min(t, LEAP))?.x || 0 : 0;
  const inTank = t >= TANK, onBob = t > FLY + .25 && t < HOOK + .12, seaU_t = seaU.t.value = t;
  shoot(t, R, F);
  if (window.__look) window.__look(from, to, me);
  const e = R.e, since = t - LEAP, hero = since > FREEZE[0] && t < TANK, W = warp(Math.max(0, since)), n = lift(t), pulse = beat(t), lampAt = V((t > ON ? now(t)?.x || 0 : 0) + 1, 0, -LEAPAT.r - 11);
  lay_blocks(t, R.r); mood(t < DONE ? 'calm' : t < DONE + TUG ? 'uneasy' : t < third() + FAKE ? 'grit' : t < LEAP + HELD - .5 ? 'awe' : t < LEAP + HOIST ? 'grit' : 'calm');
  cam.position.copy(from); cam.up.set(0, 1, 0); cam.lookAt(to); cam.rotateZ(tilt); cam.fov = fov; cam.updateProjectionMatrix();
  sky.position.set(from.x, 0, from.z); clouds.position.set(from.x * .8, 0, from.z * .8); clouds.rotation.y = .16 + t * .003; sea.position.set(from.x, 0, from.z);
  puffN = ringN = 0; rings.forEach((m) => { m.visible = false; });
  // the shelter of the island is only drawn when it can be seen
  const home = t < FLY + .3 || t > HOOK && t < ON + 3 || inTank || R.f || hero;
  for (const g of ['Hub', 'Next', 'Plot2', 'Reef']) if (groups[g]) groups[g].visible = !!(home || t < PLOP);
  if (groups.Lanes) { const up = ease(LEAVE - .2, ON + .5, t) * (1 - ease(LEAP + 60, LEAP + 61, t)); groups.Lanes.visible = up > .01 && !inTank && t < LEAP + FREEZE[0]; groups.Lanes.position.y = -14 * (1 - up * (1 - ease(DONE + .1, DONE + 1.1, t))); }

  // player, board, rod and line
  const show = !onBob && !inTank, P = poseAt(t), way = V(Math.sin(P.rodS) * Math.cos(P.rodE), Math.sin(P.rodE), -Math.cos(P.rodS) * Math.cos(P.rodE));
  me.visible = show; board.visible = show && t > BURST; [...rod, reel, reelCap].forEach((m) => { m.visible = show && !hero; });
  const hr = V(...P.handR), auto = hr.clone().addScaledVector(way, -.62); P.handL = [0, 1, 2].map((i) => mix(auto.getComponent(i), P.handL[i], P.free));
  me.position.copy(R.p);
  if (hero) R.yaw = R.head = R.roll = 0;
  me.rotation.set(R.pitch * .75, R.yaw, R.roll * .8, 'YXZ'); me.updateMatrixWorld();
  // the flip turns round the hips, not the feet
  if (R.flip) { const c = V(0, 2.3, 0); me.rotation.x += R.flip; me.position.add(c).sub(c.clone().applyEuler(me.rotation)); }
  board.position.copy(R.p); board.rotation.set(R.pitch, R.yaw, R.roll, 'YXZ'); if (hero) board.rotation.set(0, 1.35, 0);
  if (t < MEET) { // it shoots out of the water, turns over once and meets the feet in the air
    const u = clamp((leapU(t) - leapU(BURST)) / (leapU(MEET) - leapU(BURST))), k = (t - BURST) / (MEET - BURST), v = mix(k, u, .6), end = rider(MEET).p; board.position.set(mix(2.2, 0, ease(0, 1, v)), mix(-1.6, end.y, v) + 4 * 2.6 * v * (1 - v), mix(-DOCK - 13, end.z, v)); board.rotation.set((1 - v) * 1.25, (1 - ease(0, 1, v)) * Math.PI * 2, (1 - ease(.1, 1, v)) * Math.PI * 2, 'YXZ');
  }
  stand(P); me.updateMatrixWorld(true);
  const grip = me.localToWorld(body.palmR.clone()), wayW = way.clone().transformDirection(me.matrixWorld);
  // up out of the water, over, and down into the player's hands
  const over = curve([[0, 0], [FREEZE[0], .36], [FREEZE[1], .39], [2.35, .70], [HELD, 1], [9, 1]], since), push = ease(HOIST - .12, HOIST + .06, since), sit = since > HOIST ? Math.exp((HOIST - since) * 5) * Math.sin((since - HOIST) * 15) * .5 : 0;
  const leapP = V(mix(lampAt.x, R.p.x, over), mix(-2.6, 4.9 + 1.85 * push + Math.max(0, R.p.y - .15) * .6 + Math.min(0, R.p.y - .15), over) + 4 * 8.2 * over * (1 - over) + sit * .5, mix(lampAt.z, R.p.z - .3, Math.pow(over, 3)));
  let hold = t < LEAVE ? V(0, .6, -LAND) : F.p.clone().setY(.1);
  if (t > LEAP) hold = leapP; else if (t > DONE) hold = V(lampAt.x, .1, lampAt.z);
  const charge = ease(CHARGE, LETGO, t), whip = t > LETGO && t < LETGO + .4 ? Math.sin((t - LETGO) / .4 * Math.PI) : 0, strain = t < HOOK ? .10 : t < JUMP ? .85 + .08 * Math.sin(t * 40) : t > FAIL ? .25 * Math.exp((FAIL - t) * 3) * Math.cos((t - FAIL) * 24) : t > LEAP ? .55 : t > DONE ? .08 + (1 - gone(t)) * (.60 * ease(DONE + TUG, DONE + TUG + .06, t) + .30 * (t > DONE + TUG ? Math.exp((DONE + TUG - t) * 4) : 0) + .24 * pulse + (t > DONE + TUG ? (.02 + .02 * n) * Math.sin(t * 38) : 0)) : e ? .30 + .62 * e.T + .03 * Math.sin(t * 9) + (e.T > .84 ? .03 * Math.sin(t * 47) : 0) : .7;
  const tip = drawRod(grip, wayW, hold.clone().sub(grip).normalize(), whip ? -.35 * whip : strain);
  bobber.visible = t < HOOK + .12; bobTrail.mesh.visible = false;
  if (t < FLY) { const a = V(0, -1.1 - .2 * Math.sin(t * 3), 0); bobber.position.copy(tip).add(a.applyAxisAngle(V(1, 0, 0), -charge * .5 + whip)); bobber.scale.setScalar(.42); bobber.rotation.set(0, 0, 0); drawLine(tip, bobber.position, 0, from); }
  else if (t < PLOP) { bobber.position.copy(flyAt(t)); bobber.scale.setScalar(.95); bobber.rotation.set(t * 9, 0, t * 4); drawLine(tip, bobber.position, 3, from, t < FLY + .25 ? 1 : 1.3); const q = []; for (let i = 0; i < 18; i++) { const a = i * .016; if (t - a > FLY) q.push({ p: flyAt(t - a), w: .55 * (1 - i / 18), a: .55 * (1 - i / 18) }); } bobTrail.set(q, from); }
  else if (bobber.visible) {
    const nib = [6.7, 7.2].reduce((s, a) => s + Math.exp(-Math.pow((t - a) * 9, 2)) * .55, 0), gone = ease(BITE - .05, BITE + .1, t) * (1.35 + .25 * Math.sin(t * 34));
    bobber.position.set(Math.sin(t * 20) * .12 * (t > BITE ? 1 : 0), .28 + .12 * Math.sin(t * 2.6) - nib - gone, -LAND); bobber.scale.setScalar(1.15); bobber.rotation.set(.12 * Math.sin(t * 2), 0, .15 * Math.sin(t * 1.7) + nib * .5);
    drawLine(V(4.5, 24, -LAND + 48), bobber.position.clone().add(V(0, 1.55, 0)), t > BITE ? .2 : 2.6, from);
    for (const s of [PLOP, PLOP + .5, 6.7, 7.2, BITE, BITE + .35, BITE + .7, PLOP + 1.2]) { const a = t - s; if (a > 0 && a < 1.6) ring(bobber.position, 1 + a * 5.5, .75 * (1 - a / 1.6)); }
    splash(bobber.position, t - PLOP, 1.0, 3); splash(bobber.position, t - BITE, 1.1, 9); splash(bobber.position, t - BITE - .4, .8, 5);
  } else if (show && t < FAIL && !(since > FREEZE[0]) && !(!live && R.f?.n === 1 && R.f.u < .74)) { // the line turns red and shivers when it is about to break
    const T = e?.T ?? .8, slack = t > LEAP ? .3 : t > DONE ? 2.2 * (1 - ease(DONE + TUG - .02, DONE + TUG + .05, t) * (1 - gone(t))) : 1.5 * (1 - T) * (1 - T), hot = ease(.8, 1, T);
    line.mesh.material.uniforms.c.value.set('#ffffff').lerp(RED, hot); drawLine(tip, hold.clone().add(V(Math.sin(t * 70) * .10 * hot, 0, 0)), slack, from, 1 + .5 * hot);
  } else line.mesh.visible = false;
  if (t < ON) line.mesh.material.uniforms.c.value.set('#ffffff');
  line.mesh.visible = line.mesh.visible && !inTank;

  // the unknown fish: a dark shape under the water, white water above it while it pulls
  const T = fishes['golden-turtle'], big = 1.4; let dark = 0;
  if (t > PLOP + .3 && t < LEAP + .1 && T) {
    dark = ease(PLOP + .3, PLOP + 1.4, t) * .92 * (t > HOOK && t < ON ? 0 : 1); if (t > DONE) { const a = t - DONE; dark = a < .45 ? dark * (1 - ease(.05, .42, a)) : Math.max(.95 * ease(.45, .8, a) * (1 - ease(1.95, 2.3, a)), .25 * n * (1 - gone(t)) + .85 * ease(.1, 1, swell(t))); } if (t > FAIL) dark *= 1 - ease(FAIL + .4, FAIL + 1.8, t);
    const large = t > DONE + .45 ? (t < DONE + 2.2 ? 3.7 : 1.4 + .5 * n + 1.4 * swell(t)) : ride ? 2.1 : big, wide = 6.4 * large;
    T.put(F.p, F.yaw, 0, 0, large, t, [t * F.pace, F.pace], 0); T.mesh.updateMatrixWorld(true); seaU.fish.value.set(F.p.x, F.p.z, wide * .55, dark); seaU.way.value = F.yaw;
  } else seaU.fish.value.w = 0;
  const wet = ride && t < LEAP + FREEZE[0] && !inTank;
  if (wet) {
    const S = [[], []], G = [];
    for (let i = 0; i < 50; i++) {
      const a = i * .03, q = rider(Math.max(ON, t - a)); if (t - a < ON) break;
      const s = V(Math.cos(q.head), 0, -Math.sin(q.head)), low = q.p.y < 1.0 ? 1 : 0, tail = V(q.p.x, .10, q.p.z + 2.0), v = clamp((q.e ? q.e.v : 24) / 46 - .06);
      for (const k of [0, 1]) S[k].push({ p: tail.clone().addScaledVector(s, (k ? 1 : -1) * (.5 + a * 3.4)), w: .55 + a * 1.35, a: low * v * (1 - a / 1.5) * 1.25, at: q.r });
      const h = pull(Math.min(LEAP, t - a)); if (t - a < Math.min(DONE, FAIL) && a > .06) G.push({ p: V(h.p.x, .09, h.p.z + 2.5), w: (.5 + a * 2.6) * (now(t - a)?.dash?.run ? 1.5 : 1), a: (1 - a / 1.5) * .95 * v });
    }
    wakeA.set(S[0]); wakeB.set(S[1]); wakeF.set(G);
    // spray off the board and round the line
    for (let i = 0; i < 150; i++) {
      const life = .62, n = Math.floor(t / life * 1 + i / 150), born = (n - i / 150) * life, a = t - born; if (born < ON || a < 0) continue;
      const q = rider(born), sd = i % 2 ? 1 : -1, d = rand(i + n * 7), v = clamp((q.e?.v || 24) / 46 - .1); if (q.p.y > 1.0 || v < .12) continue;
      const hard = 1 + Math.max(0, sd * q.roll) * 2.4, y = .1 + (3.2 + 5 * d) * hard * v * a - 13 * a * a; if (y > 0) puff(q.p.x + sd * (.8 + (3 + 5 * rand(i * 3 + n)) * a * hard), y, q.p.z + 1.4 - rand(i * 5 + n) * 2.2 - 5 * a, (.10 + .20 * rand(i * 9 + n)) * (1 - a / life) * 1.5);
    }
    if (t < LEAP) for (let i = 0; i < 70; i++) { const life = .55, n = Math.floor(t / life + i / 70), born = (n - i / 70) * life, a = t - born; if (born < LEAVE || born > Math.min(DONE, FAIL)) continue; const h = pull(born), wild = now(born)?.dash?.run ? 1.6 : 1, w = rand(i + n * 3) * 6.28, y = (5 + 7 * rand(i * 7 + n)) * Math.sqrt(wild) * a - 15 * a * a; if (y > 0) puff(h.p.x + Math.cos(w) * (.4 + 5 * a), y, h.p.z - 3 + Math.sin(w) * (.4 + 5 * a), (.12 + .30 * rand(i * 5 + n)) * (1 - a / life) * 1.4 * wild); }
  } else for (const s of [wakeA, wakeB, wakeF]) s.mesh.visible = false;
  if (!inTank && !onBob && ride) {
    const down = V(0, 0, -ran(SLAM)); splash(V(2.2, 0, -DOCK - 13), t - BURST, 1.5, 17, 46); splash(down, t - SLAM, 3.4, 21, 110); splash(V(0, 0, -ran(ON) + 2), t - ON + .1, 1.6, 25, 50);
    for (const o of [0, .1, .24]) { const a = t - SLAM - o; if (a > 0 && a < 1.2) ring(down, 2 + a * 12, .85 * (1 - a / 1.2)); } const b = t - BURST; if (b > 0 && b < 1) ring(V(2.2, 0, -DOCK - 13), 1 + b * 7, .7 * (1 - b));
    for (let i = 0; i < 60; i++) { const born = BURST + i * .017, a = t - born; if (a < 0 || a > .8 || born > MEET) continue; const u = (born - BURST) / (MEET - BURST), y = 1 + 8 * u - 9 * a * a; if (y > 0) puff(mix(2.2, 0, u) + (rand(i) - .5) * 2.4, y, -DOCK - 13 + (rand(i * 3) - .5) * 4, (.10 + .16 * rand(i * 5)) * (1 - a / .8)); } // water off the board
    run.jumps.forEach((j, i) => { if (!j.down) return; const p = V(j.at.x, 0, -j.at.r), k = ON + j.down; splash(p, t - k, 2.2, 31 + i, 70); for (const o of [0, .18]) { const a = t - k - o; if (a > 0 && a < 1) ring(p, 2 + a * 10, .8 * (1 - a)); } });
    if (t > FAIL && run.over === 'snap') splash(V(R.p.x, 1, -R.r - 8), t - FAIL, 1.0, 15, 30);
  }
  // the water gives the rarity away: light from below, a better colour with every heave, boiling before the leap
  const calm = t > DONE && t < LEAP, near = swell(t), glowing = calm ? (.25 * ease(DONE + TUG, DONE + TUG + .2, t) + .36 * n + .5 * pulse) * (1 - gone(t)) + 1.5 * near : since > 0 && !inTank ? 1.2 * (1 - ease(1.6, 2.7, since)) : 0, stir = n * (1 - gone(t)), tint = lampC.set(GLOWS[0]);
  HEAVES.forEach((h, i) => tint.lerp(new T3.Color(GLOWS[i + 1]), ease(h, h + .18, t)));
  seaU.lamp.value.set(lampAt.x, lampAt.z, 4.2 + 2.6 * n + 2.4 * pulse + 3 * near, glowing); seaU.lampC.value.set(tint.r, tint.g, tint.b); seaU.swirl.value = calm ? Math.max(0, stir - .6) / 2.4 : 0;
  under.color.copy(tint); under.intensity = calm ? 520 * glowing : 0; under.position.set(lampAt.x, 1.2, lampAt.z + 2);
  shafts.visible = glowing > .02 && since < 1.8; shafts.position.set(lampAt.x, 0, lampAt.z);
  shafts.children.forEach((m, i) => { m.rotation.set(0, Math.atan2(from.x - lampAt.x, from.z - lampAt.z), (i - 3) * .17 + .05 * Math.sin(t * 1.3 + i)); m.scale.set(.7 + .35 * n, (3 + 3.4 * n + 5 * pulse + 6 * near) * (.7 + .5 * rand(i * 3)), 1); m.material.color.copy(tint); m.material.opacity = clamp(glowing * .5 * (.6 + .4 * Math.sin(t * (3 + i * .7) + i * 2))); });
  if (calm) {
    for (const h of [DONE + TUG, DONE + TUG + .14, third() + FAKE + .45, ...HEAVES, ...HEAVES.map((x) => x + .16)]) { const a = t - h; if (a > 0 && a < 1.3) ring(lampAt, 1 + a * 7, .8 * (1 - a / 1.3)); }
    HEAVES.forEach((h, i) => splash(lampAt, t - h, .7 + .5 * i, 71 + i, 30 + 14 * i));
    splash(lampAt, t - DONE - TUG, 1.5, 81, 50);
    for (let i = 0; i < (t > DONE + TUG ? 6 : 0) * (1 - gone(t)) + 40 * stir + 60 * near; i++) { const life = .5 + .3 * rand(i), k = Math.floor(t / life + rand(i * 5)), born = (k - rand(i * 5)) * life, a = t - born; if (born < DONE + TUG) continue; const w = rand(i * 3 + k * 7) * 6.28 - 2.4 * stir * a, d = Math.sqrt(rand(i * 7 + k * 3)) * (1.4 + 1.3 * n), y = (2 + 2.6 * n * rand(i + k)) * a - 9 * a * a; if (y > -.1) puff(lampAt.x + Math.cos(w) * d, y, lampAt.z + Math.sin(w) * d, (.10 + .22 * rand(i * 9)) * Math.sin(clamp(a / life) * Math.PI) * (1 + .3 * n)); }
  }
  dome.visible = calm && near > .01; dome.position.set(lampAt.x, -.4, lampAt.z); dome.scale.set(2 + 3.4 * near, .2 + 3.0 * near * near, 2 + 3.4 * near); dome.material.color.set('#17b4d8').lerp(tint, .35);

  // coins
  let shown = 0; const got = { sea: 0 }, m4 = new T3.Matrix4(), q4 = new T3.Quaternion();
  for (const c of run.coins) {
    const past = R.r - c.r, hit = c.hit !== null && ON + c.hit <= t ? t - ON - c.hit : -1; if (hit >= 0) got.sea++;
    if (!live && R.f?.n === 1 && R.f.u < .74 && past < -1 && past > -22) continue; // these would hide the player's face in the front view
    if (!ride || inTank || past > 12 || t > DONE + 1 || groups.Lanes.position.y < -10 || hit > .22 || shown > 89) continue;
    const s = hit >= 0 ? 1 - hit / .22 : 1, p = V(c.x, c.y, -c.r); if (hit >= 0) p.lerp(R.p.clone().add(V(0, 3, 0)), hit / .22);
    q4.setFromAxisAngle(UP, t * 3.2 + c.i * .45); m4.compose(p.add(V(0, Math.sin(t * 3 + c.i) * .18 + groups.Lanes.position.y, 0)), q4, V(s, s, s));
    coins.setMatrixAt(shown, m4); coinInk.setMatrixAt(shown++, m4);
  }
  coins.count = coinInk.count = shown; coins.instanceMatrix.needsUpdate = coinInk.instanceMatrix.needsUpdate = true;

  // the catch leaps out of the water
  const glow = t > LEAP && !inTank; halo.visible = rays.visible = glow; stars.forEach((s) => { s.visible = false; });
  for (const f of Object.values(fishes)) f.mesh.visible = false;
  if (glow && T) {
    const frozen = since > FREEZE[0] - .02 && since < FREEZE[1], sight = leapP.clone().sub(from).normalize(), back = sight.clone().multiplyScalar(5).add(leapP), g = ease(0, .3, since), arms = ease(2.2, HELD, since);
    // the freeze: a dark burst of water in front of a wall of gold. Something big is inside, but not which fish
    inkSpray.value = frozen ? 1 : 0; puffs.material.transparent = frozen; puffs.material.depthTest = !frozen; puffs.renderOrder = frozen ? 13 : 0;
    if (frozen) { puffN = 0; $('what').at = leapP.clone().add(V(0, -.4, 0)).project(cam); for (let i = 0; i < 150; i++) { const w = i * 2.4, k = rand(i * 3), far = i < 60 ? 2.6 * Math.sqrt(k) : 2.5 + 2.6 * k * k + .5 * (since - FREEZE[0]), up = 1 + .25 * Math.sin(w * 3 + 1); puff(leapP.x + Math.cos(w) * far * up, leapP.y - .4 + Math.sin(w) * far * .95, leapP.z, i < 60 ? 1.15 + .5 * rand(i) : (.12 + .42 * rand(i * 7) * rand(i * 11)) * (1.3 - .7 * k)); } for (let i = 0; i < 40; i++) puff(leapP.x + (rand(i) - .5) * (1.2 + i * .07), leapP.y - 2 - i * .16, leapP.z, .35 + .5 * rand(i * 5)); }
    veil.visible = frozen; veil.position.copy(from).addScaledVector(sight, 3);
    T.mesh.visible = since >= FREEZE[1]; T.mat.uniforms.glow.value = .16; T.put(leapP, mix(.45 - .3 * ease(FREEZE[1], 2, since), 0, arms), mix(-.30, -.42, arms), Math.PI * 2 * ease(1.45, 2.25, since) + .16 * Math.sin((since - FREEZE[1]) * 4) * (1 - arms) + sit * .3, mix(1.75, 1.28, arms) * (since < 1.2 ? .35 + .65 * pop(since - FREEZE[1], .30) : 1), t, [t * (since > HELD ? 1.2 : 2.4), since > HELD ? 1 : 2.0], 0);
    halo.position.copy(back); halo.scale.setScalar(mix(17, 14, arms) * g * (1 + .05 * Math.sin(t * 6))); halo.material.opacity = frozen ? 0 : .85 * g;
    rays.position.copy(back); rays.renderOrder = frozen ? 11 : 2; rays.material.depthTest = !frozen; rays.scale.setScalar(frozen ? 40 + 20 * (since - FREEZE[0]) : 27 * g); rays.material.rotation = t * (frozen ? 1.2 : .25); rays.material.opacity = frozen ? 1 : .55 * g;
    stars.forEach((s, i) => { const life = 1.1, a = ((t + rand(i) * life) % life) / life, w = rand(i * 3) * 6.28 + i, d = 2.6 + 4 * a * rand(i * 5 + 1) + 1; s.visible = !frozen; s.position.copy(leapP).add(V(Math.cos(w) * d, Math.sin(w) * d - a * 1.2, .6)); s.scale.setScalar((.35 + .75 * rand(i * 7)) * Math.sin(a * Math.PI) * g); });
    splash(lampAt, W + .02, 4.4, 51, 130); splash(lampAt, W * .8, 2.2, 91, 60);
    for (let i = 0; i < 70; i++) { const b = .02 + i * .013, a = (W - b) * .9; if (a < 0 || a > 1.1) continue; const y = 9.5 * ease(0, .32, b) - 9 * a * a - rand(i * 3) * 1.4; if (y > 0) puff(lampAt.x + (rand(i) - .5) * 4 + a * 2 * (rand(i * 11) - .5), y, lampAt.z + (rand(i * 7) - .5) * 4, (.10 + .2 * rand(i * 5)) * (1 - a / 1.1)); }
    for (const o of [0, .10, .22]) { const a = W - o; if (a > 0 && a < 1.6) ring(lampAt, 2 + a * 14, .9 * (1 - a / 1.6)); }
    if (since > HELD) { splash(V(R.p.x, 0, R.p.z), since - HELD, 2.4, 63, 80); for (const o of [0, .15]) { const a = clamp((since - HELD - o) / 1.1); ring(R.p, 2.4 + 8 * a, .8 * (1 - a)); } }
  } else { veil.visible = false; inkSpray.value = 0; puffs.material.transparent = false; puffs.material.depthTest = true; puffs.renderOrder = 0; }

  // home: the catch swims in the tank
  water.visible = inTank; if (inTank && T) T.mat.uniforms.glow.value = .06;
  if (inTank) {
    const e = spots.TankReef.find((q) => q.g === 'Plot2'), Q = new T3.Quaternion().setFromRotationMatrix(new T3.Matrix4().extractRotation(e.M)), face = new T3.Euler().setFromQuaternion(Q, 'YXZ').y;
    water.quaternion.copy(Q); water.position.set(0, 7.6, 0).applyMatrix4(e.M); water.scale.set(27, 11, 16);
    const go = (name, s, c, w, h, sp, ph) => { const f = fishes[name]; if (!f) return; const a = t * sp + ph, x = Math.sin(a) * w, z = Math.cos(a) * h, dx = Math.cos(a) * w, dz = -Math.sin(a) * h; f.mesh.visible = true; f.put(V(x + c[0], c[1] + .4 * Math.sin(t + ph), z + c[2]).applyMatrix4(e.M), face + Math.atan2(-dx, -dz), 0, 0, s, t, swim(t, .5), 0); };
    go('golden-turtle', 1.75, [0, 8.4, 0], 7, 2.6, .55, TANK * -.55 - 1.25); go('clownfish', 1.0, [-1, 5.4, 1.5], 8, 2.2, -.6, 2); go('blue-tang', 1.0, [1, 10.6, -1], 8, 2.4, .7, 3.4);
    const g = fishes['golden-turtle']; if (g) { const p = V().setFromMatrixPosition(g.mesh.matrix); halo.visible = true; halo.position.copy(p); halo.scale.setScalar(12); halo.material.opacity = .38; }
  }
  for (let i = puffN; i < PUFFS; i++) { pm.makeScale(0, 0, 0); puffs.setMatrixAt(i, pm); } puffs.count = Math.max(1, puffN);  puffs.instanceMatrix.needsUpdate = true;
  const focus = inTank ? to : t < PLOP ? V(0, 4, -DOCK) : me.position; sun.target.position.copy(focus); sun.position.copy(focus).addScaledVector(sunWay, 130); seaShade.position.set(focus.x, .04, focus.z);
  screen(t, R, got, cam);
  renderer.setClearColor('#bfe6f7', 1); renderer.render(scene, cam);
}

// ---------- what the game's screen shows ----------
const K = (n) => n >= 1e6 ? `${+(n / 1e6).toFixed(n < 1e8 ? 2 : 1)}M` : n >= 1e3 ? `${Math.round(n / 1e3)}K` : `${n}`;
const START = 33.74e6, SEA_COIN = 2e5, WORTH = 50e6, INCOME = 375e3;
const put = (id, on, css) => { const e = $(id); e.style.opacity = on; e.style.visibility = on > .01 ? 'visible' : 'hidden'; if (css) e.style.transform = css; };
const pop = (a, over = .28) => { const u = clamp(a / over); return u >= 1 ? 1 : 1 + 2.7 * Math.pow(u - 1, 3) + 1.7 * Math.pow(u - 1, 2); };
const text = (id, s) => { const e = $(id); if (e.textContent !== s) e.textContent = s; };
function screen(t, R, got, cam) {
  const J = run.jumps.map((j) => ON + j.t), pay = (n) => 3e6 * Math.min(run.jumps[n].combo, 3), e = R.e, since = t - LEAP;
  const extra = t >= LEAVE ? got.sea * SEA_COIN + J.reduce((s, x, n) => s + (t > x + .3 ? pay(n) : 0), 0) : 0, inc = t > TANK + .8 ? Math.floor((t - TANK - .8) * 2) / 2 * INCOME : 0;
  text('coins', K(START + extra + inc)); put('wallet', t < CARD ? 1 - ease(DONE, DONE + .4, t) : 1);
  // cast
  put('hint', t < CHARGE ? 1 : t < LETGO ? 1 : 0); text('hint', t < CHARGE ? 'Hold left click, then let go to cast' : 'Let go to cast');
  const pw = clamp((t - CHARGE) / (LETGO - CHARGE)) * .92; put('power', ease(CHARGE - .05, CHARGE + .1, t) * (1 - ease(LETGO + .5, LETGO + .7, t))); $('fill').style.width = `${pw * 100}%`; $('mark').style.left = `${pw * 100}%`;
  put('perfect', t > LETGO && t < LETGO + 1.1 ? 1 : 0, `translate(-50%,0) rotate(-4deg) scale(${pop(t - LETGO)})`);
  // distance, and which water it landed in
  const far = t < PLOP ? clamp((-flyAt(t).z - DOCK - 8) / (LAND - DOCK - 8)) * 6400 : 6400; put('far', ease(FLY + .3, FLY + .5, t) * (1 - ease(BITE - .5, BITE - .2, t))); text('km', far < 1000 ? `${Math.round(far)} m` : `${(far / 1000).toFixed(1)} km`);
  put('band', t > PLOP ? 1 : 0, `scale(${pop(t - PLOP)})`); $('far').style.transform = `translate(-50%,0) scale(${1 + .12 * Math.exp(-Math.max(0, t - PLOP) * 7) * (t > PLOP ? 1 : 0)})`;
  put('waiting', ease(PLOP + .6, PLOP + .8, t) * (t < BITE ? 1 : 0));
  // bite
  const bit = t > BITE && t < HOOK + .12; put('bang', bit ? 1 : 0, `translate(-50%,-50%) rotate(${Math.sin(t * 30) * 5}deg) scale(${pop(t - BITE)})`); put('click', bit ? 1 : 0, `translate(-50%,0) scale(${1 + .06 * Math.sin(t * 16)})`);
  // ride
  const riding = t > ON - .1 ? ease(ON - .1, ON + .2, t) * (1 - ease(DONE, DONE + .35, t)) * (1 - ease(FAIL + .1, FAIL + .4, t)) : 0;
  for (const id of ['steerL', 'steerR', 'reelKey', 'tensionBox']) put(id, riding); put('fight', riding, `translate(-50%,${-30 * (1 - riding)}px)`);
  const dash = e?.dash;
  if (e) {
    const T = e.T, [a, b] = e.gold, zone = T > FIGHT.red ? 'red' : T > b ? 'over' : T >= a ? 'gold' : 'low'; $('sweet').style.left = `${a * 100}%`; $('sweet').style.width = `${(b - a) * 100}%`;
    $('tired').style.width = `${e.left * 100}%`; $('needle').style.left = $('pullFill').style.width = `${T * 100}%`; $('tensionBox').dataset.zone = zone;
    $('tensionBox').style.translate = zone === 'red' ? `${Math.sin(t * 67) * 5}px ${Math.sin(t * 83) * 4}px` : '0 0';
    text('fightNote', dash ? `It is dashing ${dash.dir < 0 ? 'left' : 'right'}! Steer with it` : e.left < .4 ? 'It is getting angry!' : 'Keep the line in the gold to tire it out');
    text('tensionNote', zone === 'red' ? 'Let go!' : zone === 'gold' ? (e.f ? 'Air reel ×1.5!' : 'Tiring it out!') : zone === 'over' ? 'Ease off' : e.reel ? 'Keep reeling' : 'Hold to reel');
    $('steerL').classList.toggle('on', e.steer < -.2); $('steerR').classList.toggle('on', e.steer > .2); $('reelKey').classList.toggle('on', !!e.reel);
    $('spot').style.left = `${clamp((R.r - FIGHT.start) / (run.L.end - FIGHT.start)) * 100}%`;
  }
  for (const [id, k] of [['dashL', -1], ['dashR', 1]]) put(id, dash?.dir === k ? riding * (dash.run ? 1 : .6 + .4 * Math.sin(dash.a * 27)) : 0, dash ? `translate(${k * (dash.run ? 16 * Math.abs(Math.sin(t * 14)) : 0)}px,-50%) scale(${k * (dash.run ? 1.1 : pop(dash.a))},1)` : '');
  put('danger', e ? riding * ease(FIGHT.red - .02, 1, e.T) * (.75 + .25 * Math.sin(t * 22)) : 0);
  let ri = -1; J.forEach((x, n) => { if (t > x + .3 && t < x + 1.9) ri = n; }); if (ri >= 0) text('gainN', `+${K(pay(ri))}`), text('gainT', `${ri % 2 ? 'Full spin! ' : ''}${run.jumps[ri].combo > 1 ? `Combo ×${Math.min(run.jumps[ri].combo, 3)}` : ri % 2 ? '' : 'Nice jump!'}`);
  const ga = ri < 0 ? 0 : t - J[ri] - .3; put('gain', ri < 0 ? 0 : 1 - ease(1.1, 1.4, ga), `rotate(-5deg) scale(${pop(ga)}) translateY(${-14 * ga}px)`);
  // the quiet water and the three pulls
  const film = t > DONE && t < CARD ? ease(DONE, DONE + .6, t) * (1 - ease(LEAP + HOIST - .1, LEAP + HOIST + .2, t)) : 0; for (const [id, k] of [['barT', -1], ['barB', 1]]) put(id, film ? 1 : 0, `translateY(${k * 100 * (1 - film)}%)`); put('vignette', film * (t < LEAP ? .35 + .12 * lift(t) + .30 * gone(t) * (1 - swell(t)) : 0));
  const n = HEAVES.filter((h) => h <= t).length, ask = t - ((n ? HEAVES[n - 1] : DONE) + (OPEN[n] ?? 99)), asking = t > DONE && n < 3 && ask > 0, wait = t - DONE;
  put('hushNote', wait > .5 && wait < TUG ? ease(.5, .8, wait) : 0);
  const e2 = t > ON && t < DONE ? now(t) : null; put('ouch', e2 && e2.bump !== null && e2.bump < .9 ? 1 - ease(.6, .9, e2.bump) : 0, `translate(-50%,0) rotate(-5deg) scale(${pop(e2?.bump || 0)})`);
  put('pullAsk', asking ? 1 : 0, `translate(-50%,-50%) scale(${pop(ask, .16)})`); if (asking) $('pullRing').style.transform = `scale(${1 + 1.1 * Math.max(0, 1 - ask / .42)})`;
  const hit = n ? t - HEAVES[n - 1] : 9; $('pullHit').style.borderColor = GLOWS[n]; put('pullHit', hit < .45 && t < LEAP ? 1 - hit / .45 : 0, `translate(-50%,-50%) scale(${1 + hit * 3})`);
  if (since > 0 && since < FREEZE[1]) { const p = $('what').at || V(); $('what').style.left = `${50 + 50 * p.x}%`; $('what').style.top = `${50 - 50 * p.y}%`; }
  put('what', since > FREEZE[0] && since < FREEZE[1] ? 1 : 0, `translate(-50%,-50%) rotate(${6 * Math.sin(t * 26)}deg) scale(${pop(since - FREEZE[0], .22) * (1 + .25 * (since - FREEZE[0]))})`);
  put('white', since > 0 && t < CARD ? Math.max(1 - ease(0, .16, since), since > FREEZE[1] ? .9 * (1 - ease(FREEZE[1], FREEZE[1] + .28, since)) : 0) : 0);
  put('lost', t > FAIL + .15 ? 1 : 0, `translate(-50%,0) rotate(-3deg) scale(${pop(t - FAIL - .15)})`); text('lostT', run.over === 'snap' ? 'The line snapped!' : 'It got away!'); text('lostS', run.over === 'snap' ? 'Let go of the reel before the bar fills up' : 'It reached deep water before it was tired');
  // a sign each time a buoy line is crossed
  let sign = null, when = 0; for (const [r, name, c] of LINES) if (R.r > r && t < DONE && t > ON) { sign = [name, c]; when = (R.r - r) / 46; }
  if (sign) { text('zone', `${sign[0]} water`); $('zone').style.background = sign[1]; } put('zone', sign && riding ? ease(0, .15, when) * (1 - ease(1.2, 1.5, when)) : 0, `translate(-50%,0) scale(${pop(when)})`);
  // the catch
  put('rare', since > 1.35 && t < CARD ? 1 - ease(CARD - .3, CARD, t) : 0, `translate(-50%,0) rotate(-3deg) scale(${since < 1.52 ? mix(1.9, 1, ease(1.35, 1.52, since)) : 1 + .05 * Math.exp((1.52 - since) * 8) * Math.cos((since - 1.52) * 40)})`);
  put('caught', since > HOIST + .1 && t < CARD ? 1 - ease(CARD - .3, CARD, t) : 0, `translate(-50%,0) scale(${pop(since - HOIST - .1, .3)})`);
  const c = t - CARD, open = c > 0 && t < TANK; put('dim', open ? ease(0, .3, c) : 0); put('card', open ? ease(0, .1, c) : 0, `translate(-50%,-50%) translateY(${-900 * (1 - pop(c, .5))}px)`); $('shine').style.transform = `translate(-50%,-50%) rotate(${t * 9}deg)`;
  text('kg', `${Math.round(7160 * ease(.5, 1.5, c)).toLocaleString('en-US')} kg`); text('worth', K(Math.round(WORTH * ease(.9, 1.9, c) / 1e5) * 1e5)); for (const [k, id] of [[.25, 'huge'], [.4, 'new']]) $(id).style.scale = pop(c - k, .3) * (c > k ? 1 : 0);
  const press = c > 3.2 && c < 3.5; $('place').style.scale = press ? .92 : c > 2.7 ? 1 + .035 * Math.sin(c * 9) : 1; put('hand', open ? ease(2.4, 2.9, c) : 0, `translate(${mix(260, 0, ease(2.4, 3.1, c))}px,${mix(140, 0, ease(2.4, 3.1, c)) + (press ? 0 : -8)}px)`);
  // tank
  const home = t > TANK ? ease(TANK + .3, TANK + .6, t) : 0; put('income', home, `translate(-50%,0) scale(${pop(t - TANK - .3)})`);
  const cut = Math.max(1 - ease(0, .35, t), ease(END - .4, END, t) * (live ? 0 : 1), ease(TANK - .22, TANK, t) * (t < TANK ? 1 : 0), t >= TANK ? 1 - ease(TANK, TANK + .25, t) : 0); put('fade', cut);
}
const STEPS = () => [['Cast', 0], ['Bite', PLOP], ['Hook', HOOK - .35], ['Board', LEAVE - .1], ['Ride', ON], ['Jump', ON + (run.jumps[0]?.t || 0) - .6], ['Build-up', DONE - .6], ['Catch', LEAP - .3], ['Card', CARD], ['Tank', TANK]].filter((s) => s[1] < NEVER / 2);
