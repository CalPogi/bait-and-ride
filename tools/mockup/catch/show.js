// One whole catch, cast to landing, as one film stepped 30 times a second: __show.step() then __show.draw().
// Cast, hook and the leap onto the board are the approved film's (film.js, its own clock); reeling is duel.js; the wave is the wave kit; the catch off the lip is here.
RD.tube = 4.3;
const DT = 1 / 30, el = (id) => document.getElementById(id), vis = (id, on, tf) => { const e = el(id); e.style.opacity = on; e.style.visibility = on > .01 ? 'visible' : 'hidden'; if (tf !== undefined) e.style.transform = tf; };
const W0 = -.62; // the finger's usual place is on the right; -1..1 across the screen
const S = { part: 'cast', t: 0, film: 0, s: 0, finger: null, ride: null };
let R3, cam, ride, duel, bot2, hist = [], F0, F1, rocks = [];
const luck2 = (s) => () => { s = (s + 0x6D2B79F5) >>> 0; let t = Math.imul(s ^ (s >>> 15), 1 | s); t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t; return ((t ^ (t >>> 14)) >>> 0) / 4294967296; };
screen = () => {}; // the old film's own screen stays off

// ---------- the throw: beside the hook the whole way, then low on the water where it comes down ----------
const shoot0 = shoot;
shoot = (t, R, F) => {
  if (t >= FLY + SIDE && t < PLOP - .16) {
    const b = flyAt(t), u = clamp((t - FLY - SIDE) / (PLOP - .16 - FLY - SIDE)), in_ = ease(0, .22, u), out = ease(.62, 1, u);
    from.set(b.x + mix(mix(12.5, 21, in_), 10, out), Math.max(3, b.y + mix(mix(-1, 2.5, in_), 5, out)), b.z + mix(mix(-6, 1.5, in_), 15, out)); to.copy(b).add(V(mix(0, 0, out), mix(.4, -1.5, out), mix(-3.5, -10, out))); fov = mix(56, 62, Math.sin(u * Math.PI)); tilt = mix(-.07, .05, u); from.add(shake(t, .05)); return;
  }
  shoot0(t, R, F);
  if (t > RUSH && t < TURN) tilt = 0;
};

// ---------- what every hand-made scene needs first ----------
function base(t) {
  puffN = ringN = 0; rings.forEach((m) => { m.visible = false; }); seaU.t.value = t; seaU.fish.value.w = 0; seaU.lamp.value.w = 0; seaU.swirl.value = 0; for (const h of seaU.holes.value) h.w = 0;
  for (const f of Object.values(fishes)) f.mesh.visible = false; for (const s of [wakeA, wakeB, wakeF]) s.mesh.visible = false;
  halo.visible = rays.visible = shafts.visible = dome.visible = water.visible = bobber.visible = bobTrail.mesh.visible = false; stars.forEach((s) => { s.visible = false; }); under.intensity = 0; coins.count = coinInk.count = 0; show_orb(false);
}
function finish(focus) {
  cam.position.copy(from); cam.up.set(0, 1, 0); cam.lookAt(to); cam.rotateZ(tilt); cam.fov = fov; cam.updateProjectionMatrix();
  sky.position.set(from.x, 0, from.z); clouds.position.set(from.x * .8, 0, from.z * .8); sea.position.set(from.x, 0, from.z); sun.target.position.copy(focus); sun.position.copy(focus).addScaledVector(sunWay, 130); seaShade.position.set(focus.x, .04, focus.z);
}
function flush() { for (let i = puffN; i < PUFFS; i++) { pm.makeScale(0, 0, 0); puffs.setMatrixAt(i, pm); } puffs.count = Math.max(1, puffN); puffs.instanceMatrix.needsUpdate = true; R3.setClearColor('#bfe6f7', 1); R3.render(scene, cam); }
// drops with a life of their own
const DROPS = []; const drop = (p, v, size, life) => DROPS.push({ p: p.clone(), v, size, life, a: 0 }), rr = () => Math.random();
function fall(dt) { for (let i = DROPS.length - 1; i >= 0; i--) { const d = DROPS[i]; d.a += dt; if (d.a > d.life || d.p.y < -1) { DROPS.splice(i, 1); continue; } d.v.y -= 30 * dt; d.p.addScaledVector(d.v, dt); } }
const show_drops = () => { for (const d of DROPS) puff(d.p.x, d.p.y, d.p.z, d.size * Math.min(1, d.a * 14 + .3) * (1 - .8 * d.a / d.life), 1 + Math.min(.9, Math.abs(d.v.y) * .035)); };
const burst = (p, big, n) => { for (let i = 0; i < n; i++) { const w = rr() * 6.28, o = (2 + 9 * rr()) * big; drop(V(p.x + Math.cos(w) * big * rr() * 2, .1 + p.y, p.z + Math.sin(w) * big * rr() * 2), V(Math.cos(w) * o, (9 + 17 * rr()) * Math.sqrt(big), Math.sin(w) * o), (.14 + .5 * Math.pow(rr(), 2.5)) * Math.sqrt(big), .7 + .6 * rr()); } };

// ---------- reeling: the duel ----------
const D = { lean: 0, bend: .5, hot: 0, cx: 0, cz: 0, kick: 0, slide: 0, thr: 0, yaw: Math.PI, steer: 0, hx: 0, crank: 0, tx: 0 };
const dPose = {
  set: { ...POSE.yank, hip: [0, 1.95, .4], lean: .32, footL: [-.75, 0, -.85], footR: [.75, 0, .35], handR: [.35, 2.75, -1.35], nod: -.1 },
  haul: { ...POSE.yank, hip: [0, 1.78, .85], lean: .58, footL: [-.8, 0, -1.0], footR: [.8, 0, .1], handR: [.4, 3.0, -.7], nod: .05 },
  give: { ...POSE.tug, hip: [0, 1.7, -.4], lean: -.55, footL: [-.7, 0, -.9], footR: [.7, 0, .7], nod: .35 },
};
let duelPose = POSE.yank;
const fishAtD = () => V(duel.x + D.tx, 0, -DOCK - duel.d);
function step_duel(dt) {
  const n0 = duel.events.length; for (let i = 0; i < 2; i++) duel.step(dt / 2, D.steer = bot2(duel));
  const p = fishAtD(), k = follow2(10, dt); D.lean = mix(D.lean, D.steer * (.45 + .55 * duel.pull), k); D.thr = mix(D.thr, duel.mood === 'thrash' ? 1 : 0, follow2(12, dt)); D.hot = mix(D.hot, duel.wrong ? 1 : 0, follow2(12, dt));
  D.bend = mix(D.bend, duel.mood === 'thrash' ? (D.steer ? .95 : .22) : .55 + .45 * duel.pull, follow2(12, dt)); D.tx = duel.mood === 'thrash' ? 1.6 * Math.sin(S.s * 31) : mix(D.tx, 0, k); D.kick = Math.max(0, D.kick - dt * 3); D.crank += dt * 12 * duel.pull;
  for (const e of duel.events.slice(n0)) { if (e.n === 'run') { D.kick = .8; burst(p, 2.1, 70); } if (e.n === 'thrash') { D.kick = 1; burst(p, 2.2, 70); } }
  const q = hist[0] || p, v = p.clone().sub(q), sp = v.length() / dt; if (sp > 3) D.yaw = Math.atan2(-v.x, -v.z); hist.unshift(p.clone()); if (hist.length > 46) hist.pop();
  const big = duel.mood === 'thrash' ? 5 : 3 + Math.round(4 * duel.pull); for (let i = 0; i < big; i++) { const w = rr() * 6.28, o = duel.mood === 'thrash' ? 11 : 5; drop(V(p.x + Math.cos(w) * 2.6, .1, p.z + Math.sin(w) * 2.6), V(Math.cos(w) * o * rr() - v.x * 6, (7 + 13 * rr()) * (duel.mood === 'thrash' ? 1.35 : .8), Math.sin(w) * o * rr() + 3), .20 + .75 * rr() * rr() * rr(), .6 + .5 * rr()); }
  D.cx = mix(D.cx, p.x, follow2(3.2, dt)); D.cz = mix(D.cz || p.z, p.z, follow2(4, dt));
}
const follow2 = (r, dt) => 1 - Math.exp(-r * dt);
let cutT = 0; // seconds in the present shot from the water
function draw_duel() {
  const t = S.s, p = fishAtD(), g = duel, T = g.t; base(t); world.visible = true;
  // the body leans against the fish, the rod laid over to the side that is pressed
  const w = g.pull, th = D.thr, L = D.lean, m0 = mixPose(mixPose(dPose.set, dPose.haul, w), dPose.give, th), pump = Math.sin(D.crank) * w;
  duelPose = mixPose(duelPose, m0, .45); const P = { ...duelPose, side: duelPose.side - .42 * L, twist: duelPose.twist - .5 * L, look: -.35 * L + .02 * p.x, hip: [duelPose.hip[0] + .55 * L, duelPose.hip[1] + .06 * Math.sin(t * 9) * w - .08 * pump, duelPose.hip[2] + .1 * pump], lean: duelPose.lean + .1 * pump + .04 * Math.sin(t * 31) * (w + th) };
  P.handR = [P.handR[0] + 1.0 * L, P.handR[1] - .1 * Math.abs(L), P.handR[2]]; P.rodS = 1.02 * L; P.rodE = mix(.72, .42, Math.abs(L)) + .35 * th * (D.steer ? 1 : -.8);
  const slide = -.55 * (1 - w) * (g.mood === 'run' ? 1 : .3); D.slide = mix(D.slide, slide, .12); me.visible = true; board.visible = false; [...rod, reel, reelCap].forEach((m) => { m.visible = true; });
  me.position.set(0, DOCK_Y, -DOCK + D.slide); me.rotation.set(0, -Math.atan2(p.x, g.d) * .55, 0, 'YXZ');
  const way = V(Math.sin(P.rodS) * Math.cos(P.rodE), Math.sin(P.rodE), -Math.cos(P.rodS) * Math.cos(P.rodE)), hr = V(...P.handR); P.handL = hr.clone().addScaledVector(way, -.62).add(V(-.25, .05 + .2 * Math.sin(D.crank * 1.0) * w, .2 * Math.cos(D.crank) * w)).toArray();
  stand(P); me.updateMatrixWorld(true); mood(th > .5 ? 'awe' : g.wrong ? 'uneasy' : 'grit');
  const grip = me.localToWorld(body.palmR.clone()), wayW = way.clone().transformDirection(me.matrixWorld), hold = p.clone().setY(.2), tip = drawRod(grip, wayW, hold.clone().sub(grip).normalize(), clamp(D.bend + .03 * Math.sin(t * 43)));
  // the line says it all: white, gold while you win ground, red and shivering while it wears
  const strain = clamp((1 - g.line) * 1.2) * .6 + .7 * D.hot; line.mesh.material.uniforms.c.value.set('#ffffff').lerp(new T3.Color('#ffc21a'), clamp(w * 1.2) * (1 - D.hot)).lerp(RED, clamp(strain));
  // the fish: a dark shape, two long arms of white water, and a boil when it thrashes
  const f = fishes.orca, large = 2.7; f.put(p.clone().setY(-1), D.yaw, 0, 0, large, t, [t * 3, 3], 0); f.mesh.visible = false; seaU.fish.value.set(p.x, p.z, 6.4 * large * .5, .92); seaU.way.value = D.yaw;
  const G = [], A = [[], []]; for (let i = 0; i < hist.length - 1; i++) { const a = i / 30, q = hist[i], d = hist[i].clone().sub(hist[i + 1]); if (d.lengthSq() < 1e-4) continue; d.normalize(); const side = V(-d.z, 0, d.x), k = clamp(1 - a / 1.4); G.push({ p: q.clone().setY(.10), w: 1.3 + a * 5.5, a: k * 1.15 }); for (const j of [0, 1]) A[j].push({ p: q.clone().setY(.09).addScaledVector(side, (j ? 1 : -1) * (1 + a * 11)), w: .6 + a * 2, a: k * .9 }); } wakeF.set(G); wakeA.set(A[0]); wakeB.set(A[1]);
  for (const o of [0, .33, .66]) { const a = (t * 1.5 + o) % 1; ring(p, 3 + a * (th > .4 ? 15 : 7), (.35 + .5 * th) * (1 - a)); } if (th > .05) seaU.holes.value[0].set(p.x, p.z, 9, .9 * th);
  // behind the shoulder, swinging with the fish; when it thrashes, down on the water beside it with the player hanging on beyond
  const thr = g.mood === 'thrash' && g.m > .06; tilt = 0; const sh = .03 + .10 * w + .3 * D.hot + .22 * D.kick;
  if (thr) { cutT += DT; const sg = p.x > 0 ? 1 : -1; from.set(p.x + sg * (13 - cutT * 3), 5.6, p.z - 13 + cutT * 3); to.set(mix(p.x, 0, .4), 3.4, mix(p.z, -DOCK, .4)); fov = 44; tilt = .07 * sg; from.add(shake(t, .16 + .3 * D.kick)); }
  else { cutT = 0; const near = clamp((56 - g.d) / 37); from.set(3.6 - D.cx * .20, DOCK_Y + mix(6.6, 7.6, near), -DOCK + mix(10.5, 11.5, near)); to.set(D.cx * .42, DOCK_Y + mix(2.2, .4, near), -DOCK - 14); fov = mix(47, 60, near) - 4 * w; tilt = -.05 * L + .02 * D.hot * Math.sin(t * 40); from.add(shake(t, sh)); }
  if (S.t < .5) { const k = ease(0, .5, S.t); from.lerpVectors(S.cam[0], from, k); to.lerpVectors(S.cam[1], to, k); fov = mix(S.cam[2], fov, k); }
  finish(me.position); drawLine(tip, hold.clone().add(V(Math.sin(t * 70) * .14 * clamp(strain), 0, 0)), th > .5 && !D.steer ? 1.6 : 0, from, 1.5 + 1.1 * w + .8 * D.hot); show_drops(); flush();
}

// ---------- it stops: one quiet moment before it takes the player away ----------
const LULL = 1.15;
function draw_lull() {
  const t = S.s, u = S.t / LULL; base(t); const p = mixPose({ ...POSE.slack, handL: [-1.5, 2.0, -.3] }, { ...POSE.wait, handL: [-1.7, 1.7, -.2], free: 1, nod: .12 }, ease(.1, .4, u)); me.visible = true; board.visible = false; me.position.set(0, DOCK_Y, -DOCK); me.rotation.set(0, 0, 0); const P = mixPose(p, POSE.flinch, ease(.78, .95, u));
  const way = V(Math.sin(P.rodS) * Math.cos(P.rodE), Math.sin(P.rodE), -Math.cos(P.rodS) * Math.cos(P.rodE)); stand({ ...P, look: .55 * Math.sin(S.t * 6.5) * (1 - ease(.7, .8, u)) }); me.updateMatrixWorld(true); mood(u > .78 ? 'awe' : 'uneasy');
  const grip = me.localToWorld(body.palmR.clone()), q = charge_in(TURN - .02).setY(.1), tip = drawRod(grip, way, q.clone().sub(grip).normalize(), .06);
  for (const o of [0, .5]) { const a = (S.t * .9 + o) % 1; ring(q, 2 + 7 * a, .6 * (1 - a)); } if (u > .45) for (let i = 0; i < 12; i++) { const a = (t * 1.9 + rand(i)) % 1, w = rand(i * 5) * 6.28; puff(q.x + Math.cos(w) * 3 * rand(i * 3), .1 + 1.6 * a, q.z + Math.sin(w) * 3 * rand(i * 7), .5 * Math.sin(a * Math.PI) * ease(.45, .8, u)); }
  seaU.fish.value.set(q.x, q.z, 6.4 * mix(2.1, 3.4, u) * .5, .92 * ease(.35, .8, u)); seaU.way.value = 1.2; // it comes back under the dock, far bigger than it looked
  from.set(-3.6 + 1.0 * u, DOCK_Y + 3.7, -DOCK - 8.4 + 1.4 * u); to.set(.1, DOCK_Y + 3.6, -DOCK); fov = 46; tilt = .03; finish(me.position); line.mesh.material.uniforms.c.value.set('#ffffff'); drawLine(tip, q, 4 * (1 - ease(.8, .97, u)), from, 1.3); show_drops(); flush();
}

// ---------- the wave ----------
// rocks and crates that stand in the wall: [seconds into the ride, place on the wall 0..1, kind]
const IN_WAY = [[3.1, .56, 'crystal'], [6.6, .44, 'rock'], [7.4, .05, 'crystal'], [12.8, .74, 'rock']];
const shotAt = (t) => t > 1.0 && t < 2.5 ? 'rise' : S.air1 && t < S.air1 + 1.15 && t > S.air1 + .12 ? 'air' : t > S.tube0 + 1.9 && t < S.tube0 + 3.5 ? 'ahead' : undefined;
function draw_ride() {
  const t = ride.sim.t; base(S.s); const wet = ease(1.0, 2.5, t); world.visible = t < 1.0; [...rod, reel, reelCap].forEach((m) => { m.visible = true; }); line.mesh.material.uniforms.c.value.set('#ffffff');
  const shot = shotAt(t), now = ride.draw(Math.max(.021, wet), shot === 'rise' ? undefined : shot); S.now = now; tilt = 0; fov = cam.fov; ride.wave.mesh.visible = t >= 1.0;
  const z = -ride.sim.r;
  if (shot === 'rise') { const u = clamp((t - 1) / 1.5); from.set(now.pos.x + mix(15, 21, u), mix(2.6, 4.5, u), z - mix(17, 24, u)); to.set(now.pos.x - mix(1, 9, u), mix(3.2, 9.5, u), z + mix(1, 6, u)); fov = mix(50, 66, u); from.add(shake(t, .06 + .16 * u)); }
  else if (shot === 'air') { from.set(47, 17, z - 21); to.set(now.pos.x - 1, now.pos.y + 1.5, z - 4); fov = 54; }
  for (const o of rocks) { const a = o.r - ride.sim.r; o.g.visible = t > 1 && a > -30 && a < 230; if (!o.g.visible) continue; const c = ride.wave.surf(-o.r, mix(RD.low, RD.high, o.s)), up = ease(230, 170, a); o.g.position.copy(c.p).addScaledVector(c.n, -.6 - 7 * (1 - up)); o.g.quaternion.setFromUnitVectors(UP, c.n); for (let i = 0; i < 16; i++) { const k = (t * 1.7 + rand(i + o.r)) % 1, w = rand(i * 3) * 6.28; const q = c.p.clone().addScaledVector(c.n, .3 + 2.2 * k * (1 - k) * 2); puff(q.x, q.y + Math.sin(w) * 2.6, q.z + Math.cos(w) * 2.8 + 5 * k, .5 * (1 - k)); } }
  if (shot === 'rise' || shot === 'air') { finish(me.position); }
  S.tilt = tilt; show_drops(); flush();
}

// ---------- the catch: thrown off the lip together ----------
// real seconds -> story seconds: full speed off the lip, almost still for the "?", slow for the reveal, then real time again for the hands and the landing
const KEY = { out: .55, hush: 1.0, open: 2.75, hands: 4.55, down: 5.15, up: 5.75, end: 8.6 };
const story = (e) => curve([[0, 0], [KEY.out, .55], [KEY.hush, .95], [KEY.open, .97], [4.05, 1.42], [KEY.hands, 1.95], [KEY.down, 2.5], [9, 6.35]], e);
const HELDSIZE = 1.75, LANDX = 60, YAW = -Math.PI / 2;
function rise_of(c) { const T = 2.5, g = 27, y0 = S.p0.y, v = (g * T / 2) - y0 / T; return c < T ? Math.max(.16, y0 + v * c - g * c * c / 2) : .16 + .10 * Math.sin(c * 3) - .9 * Math.exp(-(c - T) * 5) * Math.sin((c - T) * 9); }
const riderC = (c) => V(mix(S.p0.x + 9 * ease(0, .16, c), LANDX, ease(0, 2.6, c)), rise_of(c), S.p0.z - 40 * (1 - Math.exp(-c * .62)) / .62 * .8);
function fishC(c) { const h = riderC(1.95), a = V(4, 16, S.p0.z - 30), k = clamp((c - .42) / (1.95 - .42)); return V(mix(a.x, h.x, k), mix(a.y, h.y + 5.5, k) + 4 * 13 * k * (1 - k), mix(a.z, h.z, k)); }
function draw_catch() {
  const e = S.t, c = story(e), t = S.s, R = riderC(c), held = c > 1.95, inair = c < 2.5; base(t); world.visible = false; seaU.deepC.value = 1;
  ride.wave.mesh.visible = true; ride.wave.mesh.scale.y = RISE = 1; ride.wave.set(0, mix(S.wz, R.z - 26, ease(.9, 2.6, c)), t * 1 + 0 * e); ride.wave.spray(1); ride.wave.mist(1);
  const hero = e > KEY.open - .02; const F = held ? null : fishC(c);
  // the player: arms up on the rod, then open hands, then the weight comes down on them
  let P = mixPose(POSE.star, POSE.hop, .4); P = mixPose(P, POSE.haul, ease(.1, .5, c)); if (hero) { P = mixPose(P, POSE.awe, ease(KEY.open, KEY.open + .3, e)); P = mixPose(P, POSE.reach, ease(1.35, 1.8, c)); P = mixPose(P, POSE.crush, ease(2.44, 2.56, c)); P = mixPose(P, POSE.hoist, ease(KEY.up - .15, KEY.up + .05, e)); }
  const turn = ease(.5, 1.5, c), sway = inair ? .16 * Math.sin(c * 5) : 0; me.visible = board.visible = true; me.position.copy(R); me.rotation.set(inair ? .22 * Math.cos(c * 2.2) : 0, YAW * turn, sway * .6, 'YXZ'); board.position.copy(R); board.rotation.set(sway * .7, YAW * turn + (hero ? 1.35 : .4) * turn, sway, 'YXZ');
  const way = V(Math.sin(P.rodS) * Math.cos(P.rodE), Math.sin(P.rodE), -Math.cos(P.rodS) * Math.cos(P.rodE)), hr = V(...P.handR), auto = hr.clone().addScaledVector(way, -.62); P.handL = [0, 1, 2].map((i) => mix(auto.getComponent(i), P.handL[i], P.free)); if (e > KEY.down && e < KEY.up) { const s = .07 * Math.sin(e * 44); P.handL[1] += s; P.handR[1] -= s; } stand(P); me.updateMatrixWorld(true); mood(!hero ? 'grit' : e < KEY.down - .3 ? 'awe' : e < KEY.up ? 'grit' : 'calm');
  [...rod, reel, reelCap].forEach((m) => { m.visible = !hero; });
  // where the fish is
  const push = ease(KEY.up - .12, KEY.up + .06, e), jolt = e > KEY.up ? Math.exp((KEY.up - e) * 5) * Math.sin((e - KEY.up) * 15) * .25 : 0, at = held ? R.clone().add(V(.1, 5.5 + 1.75 * push - .55 * ease(2.45, 2.55, c) * (1 - push) + jolt, 0)) : F;
  const f = fishes.orca, out = e - KEY.open;
  // ---- camera
  tilt = 0;
  if (e < KEY.out) { const u = e / KEY.out; from.set(R.x + 17, R.y - 8 + 5 * u, R.z - 12); to.copy(R).add(V(-1, 2.8, -2.5)); fov = 60; tilt = .06; from.add(shake(t, .12)); }
  else if (e < KEY.hush) { const u = clamp((e - KEY.out) / (KEY.hush - KEY.out)), q = fishC(.8); from.set(35, 13 + 3 * u, q.z - 11); to.set(at.x, at.y + 1.2 - 2 * (1 - u), mix(at.z, R.z, .32)); fov = 66 - 8 * u; tilt = -.05; from.add(shake(t, .45 * (1 - u) + .1)); }
  else if (e < KEY.open) { const u = (e - KEY.hush) / (KEY.open - KEY.hush); from.set(at.x + 13.5 - 2.5 * u, at.y - 1.6, at.z - 5 * (1 - u)); to.copy(at); fov = 54 - 5 * u; from.add(shake(t, .02 + .25 * ease(.7, 1, u))); }
  else if (e < KEY.hands) { const u = clamp(out / (KEY.hands - KEY.open)); from.set(mix(at.x + 17, R.x + 20, u), mix(at.y - 5, R.y + 2, u), mix(at.z - 6, R.z - 6, u)); to.set(mix(at.x, R.x, .15 + .4 * u), mix(at.y, R.y + 4, .15 + .5 * u), mix(at.z, R.z, .2 + .4 * u)); fov = 64; tilt = .05 * (1 - u); from.add(shake(t, .4 * Math.exp(-out * 6))); }
  else { const u = ease(KEY.hands, KEY.down + .15, e), z = ease(KEY.up - .1, KEY.up + .25, e), o = ease(KEY.up, KEY.end, e); from.set(R.x + mix(20, 18 - 1.4 * z, u), mix(R.y + 2, 3.0, u), R.z - mix(6, 2.2, u) + 4.4 * o); to.set(R.x, mix(R.y + 4, 4.9 + .9 * z, u), R.z + .2); fov = mix(62, 56, u); const h = e > KEY.down ? .6 * Math.exp((KEY.down - e) * 6) : 0; from.add(shake(t, .03 + h + (e > KEY.up ? .2 * Math.exp((KEY.up - e) * 8) : 0))); }
  finish(R);
  // ---- the fish and its light
  const frozen = e >= KEY.hush && e < KEY.open;
  if (frozen) { cam.updateMatrixWorld(); S.what = at.clone().project(cam); show_orb(true, at, ['#ffffff', '#2f7bff', '#b34dff'], (e - KEY.hush) / (KEY.open - KEY.hush), t); ride.wave.mesh.visible = false; (ride.wave.fog || []).forEach((m) => { m.visible = false; }); line.mesh.visible = false; }
  else if (!hero && c > .40) { // it comes out through the lip inside a ball of white water: nobody can tell what it is yet
    const k = clamp((c - .42) / .5); for (let i = 0; i < 260; i++) { const y = 1 - 2 * rand(i * 3 + 5), s = Math.sqrt(1 - y * y), w = rand(i * 7 + 2) * 6.28 + t * 2, far = i % 3 === 0, d = far ? 3.6 + 4.5 * rand(i * 11) * k : 1 + 2.7 * Math.pow(rand(i * 11), .5); puff(at.x + Math.cos(w) * s * d, at.y + y * d * 1.25, at.z + Math.sin(w) * s * d, far ? .12 + .35 * Math.pow(rand(i * 5), 2) : .45 + .75 * rand(i * 5)); }
    for (let i = 0; i < 300; i++) { const b = rand(i) * k, q = fishC(.42 + b * .5), a = k - b; puff(q.x + (rand(i * 3) - .5) * (4 + 9 * a), q.y - 16 * a * a + (rand(i * 9) - .5) * 4, q.z + (rand(i * 7) - .5) * (4 + 9 * a), (.2 + .9 * Math.pow(rand(i * 5), 2)) * (1 - .6 * a)); }
  }
  if (hero) {
    if (out < DT * 1.5) burstBall(at); const g = ease(0, .25, out), size = mix(3.0, HELDSIZE, ease(1.35, 1.95, c)) * (out < .3 ? .55 + .45 * pop(out, .3) : 1), spin = Math.PI * 2 * ease(KEY.open + .7, KEY.hands - .1, e);
    f.mesh.visible = true; f.mat.uniforms.glow.value = .16; f.put(at, YAW - 1.15 + spin + (held ? .10 * Math.sin(t * 3) : 0), mix(.55 * Math.cos(out * 1.6), 0, ease(1.6, 1.95, c)), .2 * Math.sin(out * 3) * (held ? .3 : 1), size, t, [t * 2.4, held ? 1 : 2.2], 0);
    const back = at.clone().sub(from).normalize().multiplyScalar(5).add(at); halo.visible = rays.visible = true; halo.position.copy(back); halo.scale.setScalar(17 * g); halo.material.opacity = .8 * g; rays.position.copy(back); rays.scale.setScalar(30 * g); rays.material.rotation = t * .3; rays.material.opacity = .55 * g;
    stars.forEach((s, i) => { const a = ((t + rand(i) * 1.1) % 1.1) / 1.1, w = rand(i * 3) * 6.28 + i, d = 3.6 + 4 * a * rand(i * 5 + 1); s.visible = true; s.position.copy(at).add(V(.6, Math.sin(w) * d - a * 1.2, Math.cos(w) * d)); s.scale.setScalar((.35 + .75 * rand(i * 7)) * Math.sin(a * Math.PI) * g); });
  }
  const dn = e - KEY.down; if (dn >= 0) { const q = V(R.x, 0, riderC(2.5).z); splash(q, dn, 5.2, 21, 150); splash(q, dn - .12, 2.4, 63, 70); for (const o of [0, .12, .3]) { const a = dn - o; if (a > 0 && a < 1.3) ring(q, 2 + a * 15, .85 * (1 - a / 1.3)); } }
  if (!hero) { const g = me.localToWorld(body.palmR.clone()), wayW = way.clone().transformDirection(me.matrixWorld), end = c > .42 ? at : S.fish0.clone().lerp(fishC(.42), clamp(c / .42)), tip = drawRod(g, wayW, end.clone().sub(g).normalize(), .8); if (!frozen) drawLine(tip, end, 0, from, 2.4); } else line.mesh.visible = false;
  if (frozen) for (const m of [...rod, reel, reelCap]) m.visible = false;
  show_drops(); flush();
}
const burstBall = (p) => { for (let i = 0; i < 260; i++) { const y = 1 - 2 * rr(), s = Math.sqrt(1 - y * y), w = rr() * 6.28, v = 22 + 40 * rr(); drop(V(p.x + Math.cos(w) * s * 2.4, p.y + y * 2.4, p.z + Math.sin(w) * s * 2.4), V(Math.cos(w) * s * v, y * v + 6, Math.sin(w) * s * v), .15 + .8 * Math.pow(rr(), 2.4), .9 + .5 * rr()); } };

// ---------- the clock ----------
const go = (part) => { S.part = part; S.t = 0; };
function step() {
  S.s += DT; S.t += DT; fall(S.part === 'catch' ? DT * (S.t > KEY.open && S.t < KEY.hands ? .45 : 1) : DT);
  if (S.part === 'cast') { S.film += DT; if (S.film >= F0) { S.cam = [from.clone(), to.clone(), fov]; go('duel'); duel = new Duel(luck2(S.seed), .4); const p = charge_in(F0); duel.x = p.x; duel.d = -p.z - DOCK; D.cx = 0; D.cz = p.z; duel.side = p.x > 0 ? -1 : 1; bot2 = duellist(.24); hist = []; for (let i = 0; i < 40; i++) hist.push(charge_in(Math.max(RUSH, F0 - i * DT))); } }
  else if (S.part === 'duel') { step_duel(DT); if (duel.over) { S.over = duel.over; go('lull'); hist = []; } }
  else if (S.part === 'lull') { if (S.t >= LULL) { go('drag'); S.film = TURN + .12; } }
  else if (S.part === 'drag') { S.film += DT * (S.film > LEAVE && S.film < ON - .25 ? 1.55 : 1); if (S.film >= ON - .04) { go('ride'); ride.begin({ r: ran(ON - .04), T: S.s, x: 0, y: .14, cam: { from: from.clone(), to: to.clone(), fov }, tubeAt: 6.6 }); rocks.forEach((o) => { o.r = ride.sim.r0 + RD.speed * o.at; }); } }
  else if (S.part === 'ride') {
    const s = ride.sim, done = s.last > 0 && s.phase === 'open' && s.pull < 3.6, was = s.air; ride.step(done ? -1 : 0, !done); ride.step(done ? -1 : 0, !done);
    if (s.air && !was) { S.air1 ??= s.t; S.jumps = (S.jumps || 0) + 1; } if (s.phase === 'tube' && !S.tube0) S.tube0 = s.t; S.steer = s.air ? 0 : s.steer;
    for (const o of rocks) if (Math.abs(o.r - s.r) < 1.2 && !s.air) (S.near ||= []).push([+s.t.toFixed(2), o.s, +s.s.toFixed(2)]);
    if (done && s.air) { S.p0 = me.position.clone(); S.fish0 = S.now.fish.clone(); S.wz = ride.wave.at.z; go('catch'); rocks.forEach((o) => { o.g.visible = false; }); ride.hide(); }
  }
}
const finger = () => { // where the thumb is: -1..1 across, or null
  if (S.part === 'cast') return S.film > CHARGE && S.film < LETGO || S.film > HOOK - .05 && S.film < HOOK + .22 ? .3 : null;
  if (S.part === 'duel') return D.steer ? D.steer * .74 : null; if (S.part === 'ride') return S.steer ? S.steer * .74 : null;
  if (S.part === 'catch') return S.t > KEY.open - .16 && S.t < KEY.open + .08 ? .3 : null; return null;
};
function hud() {
  const p = S.part, f = S.film, e = S.t, x = finger(), side = p === 'duel' || p === 'ride'; vis('dot', x === null ? 0 : 1); if (x !== null) { el('dot').style.left = `${50 + 50 * x}%`; el('dot').style.top = '72%'; } vis('eL', side && x < 0 && x !== null ? 1 : 0); vis('eR', side && x > 0 ? 1 : 0);
  const pw = p === 'cast' ? power_at(f) : 0; vis('bar', p === 'cast' ? ease(CHARGE - .05, CHARGE + .1, f) * (1 - ease(LETGO + .1, LETGO + .25, f)) : 0); el('fill').style.width = `${pw * 100}%`;
  vis('bang', p === 'cast' && f > BITE && f < HOOK + .1 ? 1 : 0, `translate(-50%,-50%) rotate(${Math.sin(f * 30) * 5}deg) scale(${pop(f - BITE)})`);
  vis('red', p === 'duel' ? clamp((1 - duel.line) * 1.3 - .25) * .8 * (.75 + .25 * Math.sin(S.s * 22)) : 0);
  const n = p === 'ride' ? S.now : null, end = n && !n.tube && n.lastTube > 1; vis('tube', n && (n.tube > .15 || end) ? 1 : 0, 'translateX(-50%)'); if (n) { el('tube').textContent = (end ? n.lastTube : n.tube).toFixed(1) + ' s'; el('tube').style.color = end ? '#ffd23a' : '#fff8e4'; }
  const q = n?.pop, on = q && n.t - q.t < 1.2; vis('plus', on ? 1 : 0, `translate(-50%,${on ? -20 * (n.t - q.t) : 0}px) scale(${on ? pop(n.t - q.t) : 1})`); if (on) el('plus').textContent = `+${q.n}`;
  const c = p === 'catch', st = clamp((e - KEY.hush) / (KEY.open - KEY.hush)), beat = Math.pow(Math.abs(Math.sin(st * Math.PI * 3)), 6), fz = c && e >= KEY.hush && e < KEY.open; if (S.what) { el('what').style.left = `${50 + 50 * S.what.x}%`; el('what').style.top = `${50 - 50 * S.what.y}%`; }
  vis('what', fz ? ease(.08, .14, st) : 0, `translate(-50%,-50%) rotate(${7 * Math.sin(st * 60) * ease(.6, 1, st)}deg) scale(${.72 * pop(st - .08, .14) * (1 + .16 * beat + .35 * ease(.72, 1, st))})`);
  vis('white', c ? Math.max(e > KEY.open - .001 ? .95 * (1 - ease(KEY.open, KEY.open + .2, e)) : 0, e > KEY.hush && e < KEY.hush + .12 ? .6 * (1 - (e - KEY.hush) / .12) : 0) : 0);
  const r = e - KEY.open - .28; vis('rare', c && r > 0 ? 1 : 0, `translateX(-50%) rotate(-3deg) scale(${r < .17 ? mix(1.9, 1, ease(0, .17, r)) : 1 + .05 * Math.exp((.17 - r) * 8) * Math.cos((r - .17) * 40)})`); vis('name', c && e > KEY.up + .1 ? 1 : 0, `translateX(-50%) scale(${pop(e - KEY.up - .1, .3)})`);
  vis('fade', Math.max(1 - ease(0, .3, S.s), c ? ease(KEY.end - .3, KEY.end, e) : 0));
}
function show() {
  if (S.part === 'cast' || S.part === 'drag') { world.visible = true; draw(R3, cam, S.film); } else if (S.part === 'duel') draw_duel(); else if (S.part === 'lull') draw_lull(); else if (S.part === 'ride') draw_ride(); else draw_catch(); hud();
}
(async () => {
  const tex = (url, srgb) => new Promise((ok, no) => new T3.TextureLoader().load(url, (x) => { x.flipY = false; x.anisotropy = 4; if (srgb) { x.colorSpace = T3.SRGBColorSpace; x.wrapS = x.wrapT = T3.RepeatWrapping; } ok(x); }, undefined, no)), json = async (u) => (await fetch(u)).json();
  R3 = new T3.WebGLRenderer({ canvas: el('gl'), antialias: true, preserveDrawingBuffer: true }); R3.setPixelRatio(devicePixelRatio); R3.shadowMap.enabled = true; R3.shadowMap.type = T3.PCFSoftShadowMap; cam = new T3.PerspectiveCamera(60, 2, .3, 5200); const fit = () => { R3.setSize(innerWidth, innerHeight, false); el('gl').style.cssText = 'width:100vw;height:100vh'; cam.aspect = innerWidth / innerHeight; }; fit(); addEventListener('resize', fit);
  const [map, fish, wood, nature, seaT, sheet] = await Promise.all([json('map.json'), json('fish.json'), tex('trim-wood.webp', 1), tex('trim-nature.webp', 1), tex('trim-sea.webp', 1), tex('sheet-orca.webp')]); await loadMap(map, { wood, nature, sea: seaT }); new Fish('orca', fish.orca, sheet, 8.3); world.remove(groups.Lanes); delete groups.Lanes;
  C = { ...TIERS.medium, power: .92, flight: 2.3, wait: 1.5, chase: [.55, 1.1], hop: 1.55 }; set_clock(); run = { jumps: [], coins: [], blocks: [], log: [], over: null, L: { end: 1 } }; LEAP = CARD = TANK = END = DONE = FAIL = NEVER; HEAVES = []; mine = null; lay_out();
  F0 = RUSH + .80 * (TURN - RUSH); ride = WaveRide(cam); rocks = IN_WAY.map(([at, s, k]) => { const g = piece(k === 'rock' ? 'SeaRock' : 'CrystalSmall', k === 'rock' ? .55 : 1.0); return { at, s, g, r: 0 }; }); S.seed = 5; await document.fonts.ready; window.__show = { S, step, draw: show, D, get duel() { return duel; }, get ride() { return ride; }, info: () => R3.info.render };
})().catch((e) => { console.error(e.stack); });
