// One whole catch, cast to landing, as one film stepped 30 times a second: __show.step() then __show.draw().
// Cast and hook are the approved film's, cameras included (film.js, its own clock); reeling is duel.js; the pull off the dock is here; the wave is the wave kit; the catch off the lip is here.
RD.tube = 4.3;
const DT = 1 / 30, el = (id) => document.getElementById(id), vis = (id, on, tf) => { const e = el(id); e.style.opacity = on; e.style.visibility = on > .01 ? 'visible' : 'hidden'; if (tf !== undefined) e.style.transform = tf; };
const W0 = -.62; // the finger's usual place is on the right; -1..1 across the screen
const S = { part: 'cast', t: 0, film: 0, s: 0, finger: null, ride: null };
let R3, cam, ride, duel, bot2, hist = [], F0, F1;
const luck2 = (s) => () => { s = (s + 0x6D2B79F5) >>> 0; let t = Math.imul(s ^ (s >>> 15), 1 | s); t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t; return ((t ^ (t >>> 14)) >>> 0) / 4294967296; };
screen = () => {}; // the old film's own screen stays off

// ---------- what every hand-made scene needs first ----------
function base(t) {
  puffN = ringN = 0; rings.forEach((m) => { m.visible = false; }); seaU.t.value = t; seaU.fish.value.w = 0; seaU.lamp.value.w = 0; seaU.swirl.value = 0; for (const h of seaU.holes.value) h.w = 0;
  for (const f of Object.values(fishes)) f.mesh.visible = false; for (const s of [wakeA, wakeB, wakeF]) s.mesh.visible = false;
  halo.visible = rays.visible = shafts.visible = dome.visible = water.visible = bobber.visible = bobTrail.mesh.visible = false; stars.forEach((s) => { s.visible = false; }); under.intensity = 0; chipM.count = dustM.count = 0; coins.count = coinInk.count = 0; show_orb(false);
}
function finish(focus) {
  cam.position.copy(from); cam.up.set(0, 1, 0); cam.lookAt(to); cam.rotateZ(tilt); cam.fov = fov; cam.updateProjectionMatrix();
  sky.position.set(from.x, 0, from.z); clouds.position.set(from.x * .8, 0, from.z * .8); sea.position.set(from.x, 0, from.z); sun.target.position.copy(focus); sun.position.copy(focus).addScaledVector(sunWay, 130); seaShade.position.set(focus.x, .04, focus.z);
}
function flush() { if (S.part !== 'ride' && S.part !== 'catch' && !(S.part === 'drag' && !window.__pulls && S.e >= WET - .03)) REAL.flat(S.s); else REAL.off(); REAL.soften(); for (let i = puffN; i < PUFFS; i++) { pm.makeScale(0, 0, 0); puffs.setMatrixAt(i, pm); } puffs.count = Math.max(1, puffN); puffs.instanceMatrix.needsUpdate = true; R3.setClearColor('#bfe6f7', 1); R3.render(scene, cam); }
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
  else { cutT = 0; const near = clamp((56 - g.d) / 37); from.set(4.8 * Math.tanh(D.cx / 7), DOCK_Y + mix(6.6, 7.6, near), -DOCK + mix(10.5, 11.5, near)); to.set(D.cx * .42, DOCK_Y + mix(2.2, .4, near), -DOCK - 14); fov = mix(47, 60, near) - 4 * w; tilt = -.05 * L + .02 * D.hot * Math.sin(t * 40); from.add(shake(t, sh)); }
  if (S.t < .5) { const k = ease(0, .5, S.t); from.lerpVectors(S.cam[0], from, k); to.lerpVectors(S.cam[1], to, k); fov = mix(S.cam[2], fov, k); }
  finish(me.position); drawLine(tip, hold.clone().add(V(Math.sin(t * 70) * .14 * clamp(strain), 0, 0)), th > .5 && !D.steer ? 1.6 : 0, from, 1.5 + 1.1 * w + .8 * D.hot); show_drops(); flush();
}

// ---------- the line goes dead: the player falls back with it, finds their feet, creeps to the edge, and then the dock shakes ----------
const LULL = 2.0, BACK = -5.6, PEEK = -4.1;
const lPose = {
  reel: { ...POSE.yank, lean: .45 },
  flail: { ...POSE.slack, hip: [0, 1.85, .95], lean: .72, twist: .25, nod: -.25, handR: [1.5, 4.5, -.2], handL: [-2.2, 4.3, .5], rodE: 1.75, rodS: .35 },
  save: { ...POSE.slack, hip: [0, 1.45, .2], lean: -.35, twist: -.2, nod: .25, handR: [1.2, 3.1, -1.5], handL: [-2.3, 3.1, -.4], rodE: .75, rodS: .2, footL: [-.75, 0, -.7], footR: [.8, 0, .8] },
  creep: { ...POSE.wait, hip: [0, 1.85, -.2], lean: -.42, twist: -.1, nod: -.12, handR: [.6, 2.5, -1.75], rodE: .42, footL: [-.5, 0, -.5], footR: [.5, 0, .5] },
  shock: { ...POSE.flinch, hip: [0, 1.55, .5], lean: .4, nod: .1, handR: [.7, 3.1, -1.2], handL: [-2.1, 2.9, -.5], rodE: .9 },
};
const walk = (P, k, on) => { const a = Math.sin(k), lift = (x) => Math.max(0, x) * .55 * on; return { ...P, footL: [P.footL[0], lift(Math.cos(k)), mix(P.footL[2], a * .8, on)], footR: [P.footR[0], lift(-Math.cos(k)), mix(P.footR[2], -a * .8, on)] }; };
const lullAt = (s) => curve([[0, 0], [.16, -1.3], [.34, -3.1], [.52, BACK], [.95, BACK], [1.3, mix(BACK, PEEK, .55)], [1.55, PEEK], [9, PEEK]], s); // how far along the dock: + is out over the water
const fishL = (s) => V(mix(-9, -1, ease(.6, LULL, s)), 0, -DOCK - mix(21, 9, ease(.5, LULL, s)));
// stands the body by its hips, so that it can lie, tumble and be dragged
function place(P, hip, pitch, yaw = 0, roll = 0) { me.rotation.set(pitch, yaw, roll, 'YXZ'); me.position.copy(hip).sub(V(0, 2.3, 0).applyEuler(me.rotation)); stand(P); me.updateMatrixWorld(true); }
function hands(P) { const way = V(Math.sin(P.rodS) * Math.cos(P.rodE), Math.sin(P.rodE), -Math.cos(P.rodS) * Math.cos(P.rodE)), a = V(...P.handR).addScaledVector(way, -.62); P.handL = [0, 1, 2].map((i) => mix(a.getComponent(i), P.handL[i], P.free)); return way; }
function draw_lull() {
  const t = S.s, s = S.t, d = lullAt(s); base(t); me.visible = true; board.visible = false; [...rod, reel, reelCap].forEach((m) => { m.visible = true; });
  const quake = ease(1.5, 1.95, s); let P = mixPose(lPose.reel, lPose.flail, ease(0, .2, s)); P = mixPose(P, lPose.save, ease(.42, .62, s)); P = mixPose(P, lPose.creep, ease(.8, 1.1, s)); P = mixPose(P, lPose.shock, ease(1.62, 1.76, s));
  P = walk(P, s * 17, ease(.02, .1, s) * (1 - ease(.44, .56, s))); P = walk(P, s * 10, .6 * ease(.9, 1, s) * (1 - ease(1.45, 1.58, s)));
  P.look = .5 * Math.sin((s - .9) * 7) * ease(.9, 1.05, s) * (1 - ease(1.4, 1.55, s)); P.hip = [P.hip[0] + .05 * quake * Math.sin(t * 57), P.hip[1] + .04 * quake * Math.sin(t * 71), P.hip[2]]; if (s > .45 && s < .9) P.handL = [P.handL[0], P.handL[1] + .5 * Math.sin(s * 26) * (1 - ease(.6, .9, s)), P.handL[2]];
  const way = hands(P); me.position.set(0, DOCK_Y, -DOCK - d); me.rotation.set(0, 0, .12 * Math.sin(s * 13) * (1 - ease(.5, .9, s)), 'YXZ'); stand(P); me.updateMatrixWorld(true); mood(s < .6 ? 'awe' : s < 1.6 ? 'uneasy' : 'awe');
  const grip = me.localToWorld(body.palmR.clone()), q = fishL(s), tip = drawRod(grip, way, q.clone().sub(grip).normalize(), .05 + .25 * Math.exp(-s * 5) * Math.cos(s * 30) + .06 * quake * Math.sin(t * 50));
  // it comes back under the dock, far bigger than it looked
  seaU.fish.value.set(q.x, q.z, 6.4 * mix(1.6, 3.0, ease(.6, 1.8, s)) * .5, .92 * ease(.55, 1.3, s)); seaU.way.value = -.7; for (const o of [0, .5]) { const a = (s * .9 + o) % 1; ring(q, 2 + 8 * a, .55 * (1 - a)); }
  for (let i = 0; i < 26; i++) { const a = (t * 1.9 + rand(i)) % 1, w = rand(i * 5) * 6.28; puff(q.x + Math.cos(w) * 5 * rand(i * 3), .1 + 2.4 * a, q.z + Math.sin(w) * 5 * rand(i * 7), .5 * Math.sin(a * Math.PI) * quake); }
  const k = ease(0, .9, s), n = ease(1.1, LULL, s); from.set(mix(-8.5, -5.6, n), DOCK_Y + mix(3.6, 2.6, n), -DOCK - mix(11.5, 10, n)); to.set(.3, DOCK_Y + mix(2.6, 2.3, n), -DOCK - d * .75); fov = mix(44, 40, k); tilt = .03; from.add(shake(t, .03 + .16 * quake + .15 * Math.exp(-s * 6))); finish(me.position);
  line.mesh.material.uniforms.c.value.set('#ffffff'); drawLine(tip, q, 4.5 * (1 - .4 * quake), from, .7); show_drops(); flush();
}

// ---------- the pull: nobody jumps. The fish bolts, the line snaps tight, the heels plough down the planks, off the edge, one hand on the post, and gone ----------
const TAUT = .36, TUGS = [TAUT, .82], OFF = 1.28, CATCH = 1.50, SLIPS = [2.35, 2.78], EDGE = 3.1, GAP = 24;
let PULL, START, RIP, WET, SCOOP, UP_, DRAGGED, INTO; // set by set_pull: which way this player goes, and when they leave the dock, hit the water, reach the board, stand, and ride
const POST = V(-8.2, 5.75, -249.9);
const KR = { ...POSE.ride, hip: [.05, 2.05, .1], lean: -.12, twist: .72, nod: .05, handR: [.75, 3.1, -1.75], handL: [-1.75, 3.5, .5], free: 1, footL: [-.1, .22, .95], footR: [.1, .22, -.85], rodE: .7 }; // as the wave kit stands, so the ride starts where this ends
const gPose = {
  dig: { ...POSE.yank, hip: [0, 1.25, 1.55], lean: .92, nod: -.35, handR: [.3, 2.6, -.75], footL: [-.75, .05, -1.05], footR: [.75, .05, -.6], rodE: .95 },
  jerk: { ...POSE.tug, hip: [0, 1.6, -.1], lean: -.5, nod: .55, handR: [.3, 2.7, -2.4], footL: [-.7, .05, -.5], footR: [.7, .05, .35], rodE: .45 },
  fall: { ...POSE.tug, hip: [0, 2.1, -.1], lean: -.7, nod: .7, handR: [.6, 3.2, -2.6], handL: [-2.3, 4.2, 1.0], free: 1, footL: [-.5, .5, .5], footR: [.5, .1, .7], rodE: .4 },
  hang: { ...POSE.tug, hip: [0, 2.3, 0], lean: 0, side: 0, twist: 0, nod: .1, handR: [3.15, 4.15, 0], handL: [-3.15, 4.15, 0], free: 1, footL: [-.5, .2, .1], footR: [.55, .1, .1], rodE: .2, rodS: 1.5 },
  reach: { ...POSE.tug, hip: [0, 2.0, -.1], lean: -.75, side: 0, twist: .35, nod: .2, handR: [.6, 3.2, -2.6], handL: [-2.6, 3.9, 1.4], free: 1, footL: [-.5, .5, .7], footR: [.5, .1, 1.0], rodE: .3 },
  fly: { ...POSE.tug, hip: [0, 2.3, 0], lean: -.1, nod: 1.35, handR: [.45, 5.75, -.5], footL: [-.45, .25, .35], footR: [.5, .1, .1], rodE: 1.35, rodS: 0 },
  kneel: { ...POSE.coil, hip: [0, 1.05, .25], lean: -.25, nod: .3, handR: [.35, 2.6, -2.1], free: 0, handL: [0, 0, 0], rodE: .35, footL: [-.45, .22, .5], footR: [.45, .22, -.55] },
  wild: { ...POSE.slam, hip: [.05, 1.4, .5], lean: .5, twist: .3, handR: [.6, 3.2, -1.6], handL: [-2.2, 4.1, .2], rodE: .4 },
};
// where the hips are going: distance out from the dock's end
const slid = (e) => curve([[0, PEEK], [TAUT, PEEK], [TAUT + .10, PEEK + 1.5], [TUGS[1], PEEK + 2.7], [TUGS[1] + .1, PEEK + 4.2], [OFF - .12, EDGE - .9], [OFF, EDGE], [9, EDGE]], e);
const farD = (e) => { const OUT0 = -START.z - DOCK, D = PULL.fly.D; if (e < RIP) return -PULL.hip(e).z - DOCK; const a = e - RIP, W = WET - RIP; if (e < WET) return OUT0 + D * Math.pow(a / W, 1.15); const b = e - WET; return OUT0 + D + 33 * b + Math.min(1.26, Math.max(0, b - .7)) ** 2 * (RD.speed - 33) / 2.52 + Math.max(0, b - 1.96) * (RD.speed - 33); };
const FLAT = () => PULL.wet.run ? -.35 : -1.45;
const tipped = (e) => e < RIP ? PULL.pitch(e) : e < SCOOP ? mix(PULL.pitch(RIP), FLAT(), ease(RIP, RIP + .2, e)) - .12 * Math.sin((e - WET) * 16) * (e > WET ? 1 : 0) : FLAT() * (1 - ease(SCOOP, UP_, e)) + (e > UP_ - .1 ? .3 * Math.sin((e - UP_ + .1) * 11) * Math.exp((UP_ - .1 - e) * 4.5) * (1 - ease(DRAGGED - .2, DRAGGED, e)) : 0); // 0 upright, -1.5 flat on the face
const turned = (e) => e < RIP ? PULL.yaw(e) : PULL.yaw(RIP) * (1 - ease(RIP, RIP + .22, e));
const tugAt = (e) => [...PULL.tugs, RIP].reduce((m, x) => e > x ? Math.max(m, Math.exp((x - e) * 7)) : m, 0);
// The hand on the post: the body whips round it like a pendulum, then hangs stretched between post and fish while the grip goes from elbow to wrist to fingertips.
const swingA = (e) => { const a = e - CATCH; return a < 0 ? .3 * ease(OFF, CATCH, e) : .32 * ease(CATCH, CATCH + .5, e) + .1 + 1.3 * Math.exp(-a * 3.6) * Math.sin(a * 9.5 + .14) + SLIPS.reduce((m, x) => m + (e > x ? .62 * Math.exp((x - e) * 5) * Math.sin((e - x) * 13) : 0), 0) + .5 * ease(RIP - .36, RIP, e); }; // how far the legs fly out towards the fish
const postLean = (e) => { if (e < CATCH) return 0; const wob = (x, k) => e > x ? k * Math.exp((x - e) * 4.5) * Math.sin((e - x) * 24) : 0; return e < RIP ? .13 * ease(CATCH, CATCH + .1, e) + wob(CATCH, .08) + SLIPS.reduce((m, x) => m + wob(x, .07), 0) + .07 * ease(RIP - .35, RIP, e) : .2 * Math.exp((RIP - e) * 3) * Math.cos((e - RIP) * 27); };
const armOut = (e) => curve([[0, 1.25], [CATCH, 1.25], [CATCH + .12, 1.5], [SLIPS[0], 1.5], [SLIPS[0] + .08, 1.72], [SLIPS[1], 1.74], [SLIPS[1] + .08, 1.9], [9, 1.93]], e), slipped = (e) => SLIPS.reduce((m, x) => m + .3 * ease(x, x + .08, e), 0); // elbow, wrist, fingertips
const gripAt = (e) => POST.clone().add(V(-.15, -.05 - .25 * slipped(e), .42 - 1.5 * slipped(e) - postLean(e) * 2.1));
const YAW1 = 1.4, rollA = (e) => swingA(e) * ease(OFF, CATCH, e), hangAt = (e) => { const R = new T3.Euler(0, YAW1, rollA(e), 'YXZ'), sag = curve([[0, .1], [CATCH, .1], [CATCH + .5, .22], [9, .12]], e), sh = gripAt(e).add(V(.25, -sag, -1).normalize().multiplyScalar(armOut(e))); return sh.sub(V(-1.2, 1.72, 0).applyEuler(R)).add(V(0, .03 * Math.sin(e * 43), 0)); };
const hipA = (e) => { const z = -DOCK - slid(e), x0 = -6.4 * ease(.55, OFF, e), on = V(x0, DOCK_Y + 2.3, z); if (e < OFF) return on; const u = ease(OFF, CATCH, e), p = on.lerp(hangAt(e), u); p.y += 1.1 * Math.sin(u * Math.PI); return p; };
// the post itself gives: its top bends after the hand and springs back
const POSTV = []; function find_post() { const v = V(), M = new T3.Matrix4(); scene.updateMatrixWorld(true); world.traverse((m) => { if (!m.isInstancedMesh) return; const P = m.geometry.attributes.position; if (P.count * m.count > 3e6) return; for (let i = 0; i < m.count; i++) { m.getMatrixAt(i, M); M.premultiply(m.matrixWorld); const L = []; for (let j = 0; j < P.count; j++) { v.fromBufferAttribute(P, j).applyMatrix4(M); if (Math.hypot(v.x - POST.x, v.z - POST.z) < 1.3 && v.y > DOCK_Y - .2 && v.y < 9) L.push([j, P.getZ(j), v.y - DOCK_Y + .2, Math.sign(M.elements[10])]); } if (L.length) POSTV.push([P, L]); } }); if (!POSTV.length) throw new Error('no post at the corner of the dock'); }
function bend_post(a) { for (const [P, L] of POSTV) { for (const [j, z, y, sg] of L) P.setZ(j, z - sg * a * y); P.needsUpdate = true; } }
function hipD(e) {
  if (e < RIP) return PULL.hip(e); const z = -DOCK - farD(e), w = PULL.wet, low = (x) => .14 + 2.3 * Math.cos(tipped(x)) + .55 * Math.abs(Math.sin(tipped(x))), u = clamp((e - RIP) / (WET - RIP)), v = clamp((e - WET) / (SCOOP - WET));
  const skip = e > WET && e < SCOOP ? w.H * Math.abs(Math.sin(v * Math.PI * w.n)) * (1 - .55 * v) : 0, arc = PULL.fly.x || 0; return V((START.x + arc * Math.sin(clamp((e - RIP) / (UP_ + .2 - RIP)) * Math.PI * .9)) * (1 - ease(RIP, UP_ + .2, e)), e < WET ? mix(START.y, low(WET), u * u) + 4 * PULL.fly.H * u * (1 - u) : low(e) + skip, z);
}
// Near the island only low, weak waves run in, at the speed their height gives them; they grow as the water gets shallow, break, and die before the dock.
REAL.plan = () => { const drag = S.part === 'drag', d = drag ? S.e : S.s < 7.9 ? S.s : S.s - 7.9; return { z: -DOCK - (drag ? 640 : 450) + REAL.speedOf(8) * d, x: -120 + 30 * d, h: drag ? 8 : 8 * ease(-1, 2, d) * (1 - ease(8, 14, d)) + .6 }; };
// The big one stands across the way out, its crest along the line the fish pulls: it comes in from the left and lifts the player, who never changes course.
const LOCK = 2.0, leadIn = (e) => DRAGGED - e + LOCK; // seconds until the player stands on the face
const dark_board = () => board.children.forEach((o, i) => { o.visible = i === board.children.length - 1; }); // the same board from the water to the end of the ride
const fishD = (e) => { const a = clamp(e / TAUT), g = hipD(Math.max(0, e)), x = (e > TAUT ? 4.5 * Math.sin((e - TAUT) * 5.5) * (1 - ease(UP_ - .3, UP_ + .5, e)) : 0) + mix(-1, 3, a) * (1 - ease(UP_ - .5, UP_ + .5, e)) + g.x * .8 + (PULL.side ? PULL.side(e) : 0) - 7 * ease(DRAGGED - .2, DRAGGED + .7, e) + 9 * ease(DRAGGED + .7, INTO, e); return V(x, 0, e < TAUT ? -DOCK - mix(9, GAP + PEEK, a * a * .6 + a * .4) : g.z - (PULL.near ? PULL.near(e) : 0) - mix(GAP, 30, ease(RIP, UP_, e)) - 9 * ease(DRAGGED, INTO, e)); };
const skids = [-.75, .75].map(() => { const m = new T3.Mesh(new T3.PlaneGeometry(1, 1).rotateX(-Math.PI / 2), new T3.MeshBasicMaterial({ color: '#3d1d0c', transparent: true, opacity: .6, depthWrite: false })); m.visible = false; scene.add(m); return m; });
// dry wood: splinters and dust, no water up here
const WOOD = [], CHIPS = 220, chipM = new T3.InstancedMesh(new T3.BoxGeometry(.16, .07, .5), new T3.MeshBasicMaterial({ color: '#ffffff' }), CHIPS), dustM = new T3.InstancedMesh(new T3.SphereGeometry(1, 10, 8), new T3.MeshBasicMaterial({ color: '#e3c08f', transparent: true, opacity: .42, depthWrite: false }), CHIPS);
for (const m of [chipM, dustM]) { m.frustumCulled = false; m.count = 0; scene.add(m); } for (let i = 0; i < CHIPS; i++) chipM.setColorAt(i, new T3.Color(['#f0b35c', '#b5652b', '#6b3a1e', '#ffd08a'][i % 4]));
function grind(p, hard, dusty = 1) { for (let i = 0; i < (hard ? 5 : 2); i++) WOOD.push({ k: 1, p: p.clone(), v: V(7 * (rr() - .5), 2 + (hard ? 8 : 4) * rr(), -3 - 8 * rr()), a: 0, life: .5 + .4 * rr(), s: .7 + .9 * rr(), w: V(rr() * 9, rr() * 9, rr() * 9) }); for (let i = 0; i < (hard ? 2 : 1) * dusty; i++) WOOD.push({ k: 0, p: p.clone().add(V(rr() - .5, .1, rr() - .5)), v: V(3 * (rr() - .5), 1 + 1.6 * rr(), 1.5 - 4 * rr()), a: 0, life: .45 + .3 * rr(), s: .25 + .35 * rr(), w: V() }); }
function step_wood(dt) { for (let i = WOOD.length - 1; i >= 0; i--) { const d = WOOD[i]; d.a += dt; if (d.a > d.life) { WOOD.splice(i, 1); continue; } if (d.k) d.v.y -= 30 * dt; d.p.addScaledVector(d.v, dt); } }
function show_wood() { let c = 0, u = 0; const q = new T3.Quaternion(); for (const d of WOOD) { const s = d.s * (d.k ? 1 - .5 * d.a / d.life : (.5 + 1.8 * d.a / d.life) * (1 - ease(.5, 1, d.a / d.life))); q.setFromEuler(new T3.Euler(d.w.x * d.a * 2, d.w.y, d.w.z * d.a * 2)); pm.compose(d.p, q, V(s, s, s)); if (d.k && c < CHIPS) chipM.setMatrixAt(c++, pm); else if (!d.k && u < CHIPS) dustM.setMatrixAt(u++, pm); } chipM.count = c; dustM.count = u; chipM.instanceMatrix.needsUpdate = dustM.instanceMatrix.needsUpdate = true; }
const churn = (p, n) => { for (let i = 0; i < n; i++) { const w = rr() * 6.28; drop(V(p.x + Math.cos(w) * 2.6, .1, p.z + Math.sin(w) * 2.6), V(Math.cos(w) * 7 * rr(), 8 + 15 * rr(), Math.sin(w) * 7 * rr() - 8), .2 + .8 * rr() ** 3, .6 + .5 * rr()); } }, rooster = (h, n) => { for (let i = 0; i < n; i++) { const sd = rr() < .5 ? -1 : 1; drop(V(h.x + sd * .6, .1, h.z - 1.5 * rr()), V(sd * (4 + 10 * rr()), 4 + 11 * rr(), -14 + 8 * rr()), .12 + .5 * rr() ** 2, .5 + .3 * rr()); } };
// ---------- five ways off the dock ----------
const flail = (P, k, kick) => ({ ...P, footL: [P.footL[0] - .2 * k * kick, P.footL[1] + .25 * k * Math.max(0, kick), P.footL[2] + .55 * kick], footR: [P.footR[0] - .2 * k * kick, P.footR[1] + .25 * k * Math.max(0, -kick), P.footR[2] - .55 * kick] });
Object.assign(gPose, {
  sprint: { ...POSE.tug, hip: [0, 2.2, .1], lean: -.12, nod: .05, handR: [.35, 3.5, -2.9], footL: [-.45, .05, 0], footR: [.45, .05, 0], rodE: .35 },
  belly: { ...gPose.fly, nod: 1.5, handR: [.5, 5.7, -.25], footL: [-.55, .2, .35], footR: [.55, .2, .2] },
});
const stagger = (P, e, tug) => mixPose(mixPose(P, gPose.dig, ease(TAUT + .08, TAUT + .26, e)), gPose.jerk, e > TAUT ? clamp(tug * 1.1) : 0), plank = (p, e, hard) => { for (const s of [-.75, .75]) grind(V(p.x + s, DOCK_Y + .15, p.z - .95), hard); };
const sideCam = (h, t, tug, x, y, z, f) => { from.set(x, y, z); to.set(h.x * .6, h.y * .55 + 2.2, h.z - 4.5); fov = f; tilt = -.04; from.add(shake(t, .05 + .25 * tug)); return true; };
// steps of the run: when each foot lands, how far out, which foot (-1 left, 1 right)
const runD = (e) => curve([[0, PEEK], [TAUT, PEEK], [TAUT + .1, -3.1], [.62, -2.3], [.76, -1.5], [.96, -.5], [1.06, .1], [1.22, 1.6], [1.37, 3.2], [1.5, 5.0], [1.62, 7.2], [9, 7.2]], e);
const FALLS = [{ t: 0, d: PEEK - .4, s: 1 }, { t: 0, d: PEEK + .4, s: -1 }, { t: .5, d: -2.1, s: 1 }, { t: .64, d: -1.3, s: -1 }, { t: .76, d: -.3, s: 1 }, { t: .80, d: -.7, s: -1 }, { t: 1.06, d: 1.3, s: 1 }, { t: 1.21, d: 2.7, s: -1 }, { t: 1.36, d: 3.9, s: 1 }, { t: 1.5, d: 6.4, s: -1, air: 1 }, { t: 1.63, d: 8.6, s: 1, air: 1 }];
const stepBob = (e) => { const i = FALLS.findLastIndex((q) => q.t <= e), a = FALLS[i], b = FALLS[i + 1]; return i < 1 || !b || e > 1.46 ? 0 : .26 * Math.sin(Math.PI * clamp((e - a.t) / (b.t - a.t))); };
const clamp2 = (x, a, b) => Math.min(b, Math.max(a, x));
function footfall(e) { const out = []; for (const s of [-1, 1]) { const Q = FALLS.filter((q) => q.s === s), i = Q.findLastIndex((q) => q.t <= e), a = Q[i], b = Q[i + 1]; let d = a.d, y = 0, x = 0; if (b) { const go = Math.max(a.t + .02, b.t - Math.min(.24, (b.t - a.t) * .72)), u = clamp((e - go) / (b.t - go)); if (a.t > .7 && a.t < .9) d += runD(clamp2(e, .78, .97)) - runD(.78); d = mix(d, b.d, ease(0, 1, u)); y = 1.35 * Math.sin(Math.PI * Math.pow(u, .8)); x = u > 0 && u < 1 ? -.9 * (1 - u) + .35 * u : 0; } out.push([V(s * .5, DOCK_Y + y, -DOCK - d), x]); } return out; } // a planted foot stays where it is; the other swings past it, knee high; while braking both plough
const racing = (P, k, n = 1) => ({ ...P, footL: [-.45, .15 + 1.25 * n * Math.max(0, Math.sin(k)), -1.35 * n * Math.cos(k) * -1], footR: [.45, .15 + 1.25 * n * Math.max(0, -Math.sin(k)), -1.35 * n * Math.cos(k)] }); // legs running on nothing
const hatOf = () => body.hat ||= body.head.children.find((o) => o.isGroup);
const PULLS = [
  // dragged past the corner post, hooks it with one arm: dead stop, the whole body whips out, then the grip goes in three jerks and the fish has them. One shot, all from the same side.
  { name: 'Grabs the post', rip: 3.22, tugs: [...TUGS, CATCH, ...SLIPS], marks: OFF - .06, post: 1, left: 1, hip: hipA, pitch: (e) => -.5 * ease(OFF - .14, OFF + .04, e) * (1 - ease(OFF + .06, CATCH, e)), yaw: (e) => YAW1 * ease(OFF, CATCH, e), roll: rollA,
    face: (e) => e < OFF ? 'grit' : e < CATCH + .25 ? 'awe' : e < SLIPS[0] ? 'grit' : e < SLIPS[1] ? 'uneasy' : 'awe', fly: { T: .46, D: 21, H: .9 }, wet: { T: .72, n: 3, H: 2.2 },
    wood(e, h, hit) { bend_post(postLean(e)); if (e > TAUT && e < OFF) plank(h, e, TUGS.some((q) => e > q && e < q + .18)); if (hit(CATCH)) for (let i = 0; i < 4; i++) grind(POST.clone(), 1, 0); for (const x of SLIPS) if (hit(x)) for (let i = 0; i < 2; i++) grind(gripAt(e), 1, 0); if (hit(RIP)) for (let i = 0; i < 4; i++) grind(gripAt(e), 1, 0); if (e > CATCH + .4 && e < RIP && rr() < .25) grind(gripAt(e), 0, 0); },
    pose(P, e, tug, kick) { P = stagger(P, e, e < OFF ? tug : 0); P = mixPose(P, gPose.reach, ease(OFF - .2, OFF + .02, e)); P = mixPose(P, gPose.hang, ease(OFF + .08, CATCH, e)); if (e > CATCH && e < RIP + .1) { // the legs come after the body, and paddle for a foothold that is not there
        const lag = clamp(swingA(e - .07) - swingA(e), -.5, .5), pad = ease(CATCH + .5, CATCH + .7, e) * (1 - ease(RIP - .4, RIP - .25, e)), k = Math.sin(e * 15), up = ease(RIP - .32, RIP - .05, e), st = Math.exp((CATCH - e) * 7);
        P = { ...P, footL: [-.45 - 2.0 * lag + .15 * st, .15 + .45 * pad * Math.max(0, k) + .3 * up, .1 + .6 * pad * k], footR: [.55 - 2.3 * lag + .5 * st, .1 + .45 * pad * Math.max(0, -k) + .2 * up, .1 - .6 * pad * k], look: curve([[CATCH, 0], [CATCH + .3, 0], [CATCH + .42, .85], [SLIPS[0] + .1, .85], [SLIPS[0] + .22, -.8], [SLIPS[1] - .02, -.8], [SLIPS[1] + .1, .85], [RIP - .22, .85], [RIP - .12, 0], [9, 0]], e), nod: .05 - .2 * st }; } return P; },
    cam(e, h, t, tug) { if (e > RIP + .02) return false; const u = ease(OFF - .1, CATCH + .1, e), v = ease(CATCH + .1, RIP, e); from.set(mix(h.x - 11, -21.2 + 2.6 * v, u), mix(DOCK_Y + 2.6, 5.6 - .7 * v, u), mix(h.z - 14, -255.6, u)); to.set(mix(h.x, -8, u), mix(DOCK_Y + 1.9, 5.3, u), mix(h.z - 1.9, -253.2, u)); fov = mix(50, 44 - 5 * v, u); tilt = .04; from.add(shake(t, .04 + .2 * tug)); return true; } },
  // no warning: arms and rod go first, the body snaps out flat behind them, and it skips over the water like a stone
  { name: 'Ripped off at once', rip: TAUT + .17, tugs: [TAUT], marks: 0, hip: (e) => V(0, DOCK_Y + 2.3 + .5 * ease(TAUT + .05, TAUT + .17, e), -DOCK - PEEK - 1.1 * ease(TAUT + .04, TAUT + .17, e)), pitch: (e) => -.5 * ease(TAUT + .04, TAUT + .17, e), yaw: () => 0, face: () => 'awe', fly: { T: .62, D: 31, H: 1.1, side: 1 }, wet: { T: 1.15, n: 4, H: 3.4 },
    wood(e, h, hit) { if (hit(TAUT + .1)) for (let i = 0; i < 4; i++) plank(h, e, 1); }, pose: (P, e) => mixPose(P, gPose.jerk, ease(TAUT, TAUT + .07, e)),
    cam(e, h, t, tug) { if (e > WET + .1) return false; sideCam(h, t, tug, 15 + .1 * (-h.z - DOCK), DOCK_Y + 2.5 - 2 * ease(RIP, WET, e), mix(-DOCK - 8, h.z - 2, ease(RIP + .1, WET, e)), 50); to.copy(h).add(V(0, -.4, -3.5)); return true; } },
  // flat on the chest, down the planks on the belly, over the edge head first
  { name: 'Belly slide', rip: 1.62, tugs: [TAUT, .85, 1.25], marks: 0, hip: (e) => { const d = curve([[0, PEEK], [TAUT, PEEK], [TAUT + .26, PEEK + 2.2], [.85, PEEK + 2.9], [.97, PEEK + 4.6], [1.25, PEEK + 5.4], [1.4, EDGE - .4], [1.62, EDGE + 1.5]], e); return V(.25 * Math.sin(e * 9) * ease(.6, .8, e), DOCK_Y + mix(2.3, .85, Math.pow(ease(TAUT + .02, TAUT + .28, e), 2)) + .35 * Math.abs(Math.sin((e - TAUT - .28) * 13)) * (e > TAUT + .28 ? Math.exp((TAUT + .28 - e) * 5) : 0) - .7 * ease(1.45, 1.62, e), -DOCK - d); },
    pitch: (e) => -1.5 * ease(TAUT + .02, TAUT + .28, e) - .45 * ease(1.42, 1.62, e), yaw: () => 0, roll: (e) => .18 * Math.sin(e * 17) * ease(.6, .7, e), face: (e) => e < .9 ? 'awe' : 'grit', fly: { T: .3, D: 8, H: .1, side: 1 }, wet: { T: .8, n: 2, H: 1.2 },
    wood(e, h, hit) { if (hit(TAUT + .26)) for (let i = 0; i < 5; i++) plank(h, e, 1); if (e > TAUT + .26 && e < 1.45) { grind(V(h.x - .7, DOCK_Y + .15, h.z - 1.5), 1); grind(V(h.x + .7, DOCK_Y + .15, h.z - .5), 0); } }, pose: (P, e, tug, kick) => flail(mixPose(mixPose(P, gPose.jerk, ease(TAUT, TAUT + .07, e)), gPose.belly, ease(TAUT + .07, TAUT + .26, e)), ease(TAUT + .3, TAUT + .4, e) * 1.3, e > TAUT + .3 ? kick : 0),
    cam(e, h, t, tug) { if (e < .84) { from.set(h.x - 3.4, DOCK_Y + 1.1, h.z - 9.5); to.set(h.x, DOCK_Y + 1.5, h.z); fov = 50; tilt = .06; from.add(shake(t, .05 + .2 * tug)); return true; } if (e < WET + .05) return sideCam(h, t, tug, 12.5, DOCK_Y + 1.5, -DOCK - 8.5, 50); return false; } },
  // the fish races left, then right, then out: the player is swept across the planks one way, whipped back the other way on one leg, and cracked off the end like a whip
  { name: 'Whipped side to side', rip: 2.02, tugs: [TAUT, .98, 1.62], marks: 0,
    side: (e) => 30 * (-ease(TAUT, TAUT + .3, e) + 2 * ease(.86, 1.2, e) - ease(1.5, 1.85, e)), near: (e) => -15 * ease(TAUT, TAUT + .3, e) * (1 - ease(1.5, 2.1, e)),
    hip: (e) => V(curve([[0, 0], [TAUT, 0], [TAUT + .12, -1.1], [.72, -4.3], [.94, -4.9], [1.08, -3.4], [1.34, 4.2], [1.52, 5.0], [1.66, 4.2], [2.02, .6]], e), DOCK_Y + 2.3 + .55 * Math.sin(Math.PI * ease(1.0, 1.34, e)) - .25 * ease(1.55, 1.7, e), -DOCK - curve([[0, PEEK], [TAUT, PEEK], [.94, PEEK + 1.2], [1.34, PEEK + 2.8], [1.55, PEEK + 3.4], [1.82, EDGE - .4], [2.02, EDGE + 1.6]], e)),
    pitch: (e) => -.55 * ease(1.62, 1.95, e), yaw: (e) => 1.35 * ease(TAUT + .02, TAUT + .22, e) - 2.65 * ease(.98, 1.28, e) + 1.3 * ease(1.58, 1.84, e), roll: (e) => .5 * Math.sin(Math.PI * ease(.98, 1.4, e)), face: (e) => e < .98 ? 'grit' : 'awe', fly: { T: .5, D: 17, H: .7, side: 1 }, wet: { T: .8, n: 2, H: 1.6 },
    wood(e, h, hit) { if (e > TAUT && e < 1.0) for (const s of [-.75, .75]) grind(V(h.x - .95, DOCK_Y + .15, h.z + s), e < TAUT + .3); if (e > 1.24 && e < 1.6) grind(V(h.x + .8, DOCK_Y + .15, h.z), 1); if (hit(1.34) || hit(1.64)) for (let i = 0; i < 4; i++) plank(h, e, 1); },
    pose(P, e, tug, kick) { P = stagger(P, e, tug); P = mixPose(P, gPose.fall, ease(.98, 1.14, e) * (1 - ease(1.34, 1.44, e))); if (e > 1.0 && e < 1.4) P = flail(P, 1.5, kick); P = mixPose(P, gPose.jerk, ease(1.58, 1.68, e)); return P; },
    cam(e, h, t, tug) { if (e > WET - .05) return false; const u = ease(1.5, 2.3, e); from.set(mix(1.2 + h.x * .25, 12.5, u), DOCK_Y + mix(3.1, 1.4, u), mix(-DOCK - 20.5, h.z - 7, u)); to.set(mix(h.x * .55, h.x, u), mix(DOCK_Y + 1.7, h.y * .7 + 1.4, u), mix(h.z, h.z - 2.5, u)); fov = mix(39, 50, u); tilt = .04 * Math.sign(h.x || 1) * (1 - u); from.add(shake(t, .05 + .25 * tug)); return true; } },
  // the chest is torn forward and the legs have to run to stay under it: every step is planted and longer than the last, the heels brake once and lose, and the last foot comes down on nothing
  { name: 'Runs for it', rip: 1.6, tugs: [TAUT, .96], marks: 0, hip: (e) => { const d = runD(e), air = Math.max(0, e - 1.46); return V(.12 * Math.sin(e * 11) * ease(.5, .7, e), DOCK_Y + 2.12 - .35 * Math.exp(-Math.pow((e - .88) / .09, 2)) + stepBob(e) - 17.5 * air * air, -DOCK - d); },
    pitch: (e) => -curve([[0, 0], [TAUT, 0], [TAUT + .1, .5], [.6, .38], [.74, .45], [.84, -.28], [.94, -.2], [1.06, .4], [1.22, .62], [1.45, .74], [1.6, .5]], e), yaw: () => 0, roll: (e) => .1 * Math.sin(e * 15) * ease(.5, .6, e), face: (e) => e < .55 ? 'awe' : e < 1.42 ? 'grit' : 'awe', fly: { T: .44, D: 10, H: 0, side: 1 }, wet: { T: 1.0, n: 9, H: .5, run: 1 },
    wood(e, h, hit) { for (const q of FALLS) if (q.t < 1.4 && hit(q.t)) for (let i = 0; i < 2; i++) grind(V(h.x + q.s * .5, DOCK_Y + .15, -DOCK - q.d - .2), 1); if (e > .78 && e < .98) plank(V(0, 0, -DOCK - runD(e) - .9), e, 1); },
    pose(P, e, tug) { P = mixPose(P, gPose.jerk, ease(TAUT, TAUT + .07, e)); P = mixPose(P, gPose.sprint, ease(TAUT + .08, TAUT + .22, e)); const br = Math.exp(-Math.pow((e - .88) / .08, 2)), tip_ = PULL.pitch(e), k = ease(TAUT + .08, TAUT + .2, e); P = { ...P, lean: P.lean + .25 * br, nod: mix(P.nod, .05 - tip_ + .1 * br, k), rodE: mix(P.rodE, .16 - tip_ + .35 * br, k) }; return P; },
    feet: (e) => e < 1.58 ? footfall(e) : null,
    cam(e, h, t, tug) { if (e > SCOOP + .2) return false; const u = ease(1.3, WET + .25, e), a = ease(SCOOP - .5, SCOOP + .2, e), w = ease(TAUT + .16, 1.3, e); from.set(mix(mix(6.3, 7.0, w), h.x + 10.5, u), mix(DOCK_Y + 1.5, 3.0, u), h.z - mix(mix(6.4, 7.4, w), 7.5, u)); to.set(mix(h.x - .2, h.x + 1, u), mix(DOCK_Y + 2.0, mix(h.y * .6 + .9, 1.6, a), u), h.z - mix(2.2, 1.7, u)); fov = mix(61, 54, u); tilt = mix(-.04, .05, u); from.add(shake(t, .04 + .2 * tug + (e > WET ? .3 * Math.exp((WET - e) * 6) : 0))); return true; } },
];
function set_pull(i) { PULL = PULLS[i]; RIP = PULL.rip; WET = RIP + PULL.fly.T; SCOOP = WET + PULL.wet.T; UP_ = SCOOP + .58; DRAGGED = UP_ + .7; INTO = DRAGGED + 1.55; START = PULL.hip(RIP - 1e-6); }
function step_drag(dt) { // story time runs slow for a blink as the last finger goes
  const a = S.e; S.e += dt * (S.e > RIP - .03 && S.e < RIP + .18 ? .6 : 1); const e = S.e, hit = (x) => a < x && e >= x, h = hipD(e), p = fishD(e); step_wood(dt); churn(p, 9);
  if (hit(TAUT)) { const g = V(.5, DOCK_Y + 3, h.z - 7); for (let i = 0; i < 90; i++) drop(g.clone().lerp(p, .1 + .9 * rr()), V(6 * (rr() - .5), 5 + 7 * rr(), 6 * (rr() - .5)), .08 + .16 * rr(), .7); burst(p, 2.4, 80); }
  for (const x of PULL.tugs.slice(1)) if (hit(x)) burst(p, 1.8, 60); PULL.wood?.(e, h, hit);
  if (hit(WET)) burst(h.clone().setY(0), 2.3, 130); for (let i = 1; i < PULL.wet.n; i++) if (hit(WET + (SCOOP - WET) * i / PULL.wet.n)) burst(h.clone().setY(0), 1.5, PULL.wet.run ? 26 : 70); if (hit(SCOOP)) burst(h.clone().setY(0), 1.9, 110);
  if (e > WET) rooster(h, e < UP_ ? 15 : 7);
}
function wakeOf(H, k0) { const G = [], A = [[], []]; for (let i = 0; i < H.length - 1; i++) { const a = i * DT, c = H[i], dir = c.clone().sub(H[i + 1]); if (dir.lengthSq() < 1e-4) continue; dir.normalize(); const side = V(-dir.z, 0, dir.x), k = clamp(1 - a / 1.3) * k0; G.push({ p: c.clone().setY(.10), w: 1.5 + a * 6, a: k * 1.15 }); for (const j of [0, 1]) A[j].push({ p: c.clone().setY(.09).addScaledVector(side, (j ? 1 : -1) * (1 + a * 12)), w: .7 + a * 2.4, a: k * .95 }); } wakeF.set(G); wakeA.set(A[0]); wakeB.set(A[1]); }
const kitWay = (hand, hold) => hold.clone().sub(hand).normalize().addScaledVector(UP, .9).normalize();
function big_wave(t, e, z) { const b = REAL.big; if (e < DRAGGED) { b.X = hipD(DRAGGED).x; b.lock = t + leadIn(e); b.r0 = DOCK + farD(DRAGGED); const G = WAVEKIT.GW, K0 = mix(RD.low, RD.high, .55); G.ox = 0; RISE = 1; G.t = t; const zz = -b.r0 - 150; G.z = zz + 92; b.ox = b.X - G.at(zz, K0).p.x; } REAL.wave_scene(t, z); }
RD.ox = (T) => REAL.oxAt(T); const V0 = () => (farD(DRAGGED) - farD(DRAGGED - .02)) / .02 / RD.speed; RD.ramp = (t) => mix(S.v0 ?? 1, 1, ease(0, 1.4, t));
RD.lead = (z, s, k) => { const b = REAL.big, w = ease(-b.rl + 95, -b.rl, z) * ease(b.lock - 1.3, b.lock, WAVEKIT.seaW.t.value); return w >= 1 ? k : mix(REAL.kAtX(z, b.X + (.55 - s) * 14), k, w); };
function draw_drag() {
  const t = S.s, e = S.e, h = hipD(e), q = fishD(e), far = !window.__pulls && e >= WET - .03, climb = far ? (big_wave(t, e, h.z), REAL.rise_at(h.x, h.z)) : 0, pitch = tipped(e) + Math.min(.75, 0), yaw = turned(e), tug = tugAt(e), loose = e < TAUT, kick = Math.sin(e * 27), home = ease(UP_ + .1, DRAGGED - .05, e); base(t); h.y += climb; q.y = far ? REAL.rise_at(q.x, q.z) : 0; dark_board(); world.visible = true; groups.Far.position.z = e > RIP && !window.__pulls ? -1100 : 0; me.visible = true; [...rod, reel, reelCap].forEach((m) => { m.visible = true; });
  let P = lPose.shock;
  P = PULL.pose(P, e, tug, kick); P = mixPose(P, PULL.wet.run ? gPose.sprint : gPose.fly, ease(RIP - .02, RIP + .18, e)); if (e > RIP && e < SCOOP) P = PULL.wet.run ? { ...racing(P, (e < WET ? 2.4 + (e - RIP) * 24 : (e - WET) * 9 * Math.PI), e < WET ? .9 : .8), nod: e < WET ? mix(.5, -.05, ease(RIP - .02, RIP + .08, e) * (1 - ease(WET - .14, WET - .06, e))) : .4 } : flail(P, 1, kick);
  if (!PULL.wet.run) P = mixPose(P, gPose.kneel, ease(SCOOP, SCOOP + .26, e)); P = mixPose(P, gPose.wild, ease(SCOOP + (PULL.wet.run ? .02 : .34), PULL.wet.run ? SCOOP + .24 : UP_, e)); P = mixPose(P, KR, ease(UP_ + .15, DRAGGED - .1, e)); if (e > UP_ - .1 && e < UP_ + .5) P.handL = [P.handL[0], P.handL[1] + .5 * Math.sin(e * 24) * (1 - ease(UP_, UP_ + .45, e)), P.handL[2]];
  if (e > RIP) P.rodE = mix(P.rodE, mix(.08, .3, ease(WET - .1, WET, e)) - pitch, ease(RIP, RIP + .1, e) * (1 - ease(UP_ - .2, UP_ + .1, e))); // the rod points along the line, not into the water
  let way = hands(P); const roll = (e < RIP ? PULL.roll?.(e) || 0 : (PULL.fly.spin ? Math.PI * 2 * ease(RIP - .05, WET - .05, e) : 0)) + (e > RIP && e < UP_ ? .22 * Math.sin((e - RIP) * 9) : 0) + (e > UP_ ? .14 * Math.sin((e - UP_) * 10) * Math.exp((UP_ - e) * 4) * (1 - home) : 0); place(P, h, pitch, yaw, roll);
  if (PULL.post && e > OFF - .1 && e < RIP + .05) { // one hand on the post, the other out along the line, both arms straight
    P.handL = V(...P.handL).lerp(me.worldToLocal(gripAt(Math.min(e, RIP))), ease(OFF - .1, CATCH - .02, e) * (1 - ease(RIP, RIP + .05, e))).toArray();
    const to_ = q.clone().setY(1.5), sh = me.localToWorld(V(1.2, 4.02, 0)), k = ease(OFF + .08, CATCH, e) * (1 - ease(RIP, RIP + .05, e)), d = to_.sub(sh).normalize(); P.handR = V(...P.handR).lerp(me.worldToLocal(sh.clone().addScaledVector(d, 1.9)), k).toArray(); const wl = d.clone().setY(d.y + .28).normalize().transformDirection(me.matrixWorld.clone().invert()); way.lerp(wl, k).normalize(); place(P, h, pitch, yaw, roll); }
  const F = e > TAUT + .05 && PULL.feet?.(e); if (F) { const k = ease(TAUT + .05, TAUT + .14, e); P.footL = V(...P.footL).lerp(me.worldToLocal(F[0][0].clone()), k).toArray(); P.footR = V(...P.footR).lerp(me.worldToLocal(F[1][0].clone()), k).toArray(); place(P, h, pitch, yaw, roll); body.ftL.rotation.x = F[0][1] - pitch; body.ftR.rotation.x = F[1][1] - pitch; }
  { const jolt = [TAUT + .04, ...PULL.tugs.slice(1), RIP, WET, SCOOP].reduce((m, x) => e > x ? m + Math.exp((x - e) * 8) * Math.sin(Math.min(1, (e - x) * 9) * Math.PI) : m, 0), H = hatOf(); H.position.y = .5 + .28 * clamp(jolt); H.rotation.x = .06 + .4 * clamp(jolt); } // the hat comes a beat after the head
  mood(e < TAUT ? 'awe' : e < RIP ? PULL.face(e) : e < UP_ ? 'awe' : e < DRAGGED - .3 ? 'grit' : 'calm');
  // the board lies tied up in the water off the dock; the player is dragged onto it
  const wait = V(hipD(SCOOP).x, .12 + .08 * Math.sin(t * 2.2), hipD(SCOOP).z), on = ease(SCOOP - .05, SCOOP + .08, e); board.visible = true; board.position.copy(e < SCOOP ? wait : V(h.x, .14 + climb, h.z)); board.rotation.set(.30 * on * (1 - ease(UP_, UP_ + .4, e)) + .05 * home + Math.min(.75, 0), .5 * (1 - on), me.rotation.z * on, 'YXZ');
  const grip = me.localToWorld(body.palmR.clone()), hold = q.clone().setY(.15 + .15 * home + q.y), wayW = way.clone().transformDirection(me.matrixWorld).lerp(kitWay(grip, hold), home).normalize(), tip = drawRod(grip, wayW, hold.clone().sub(grip).normalize(), loose ? .08 : mix(clamp(.86 + .14 * tug + .05 * Math.sin(t * 47)), .75, home), mix(7.2, 5.6, home));
  const a0 = V(0, 0, -DOCK - PEEK - .95), a1 = hipD(Math.min(e, PULL.marks)).add(V(0, 0, -.95)), len = Math.max(.01, a0.z - a1.z); skids.forEach((m, i) => { m.visible = e > TAUT && PULL.marks > 0; m.position.set((a0.x + a1.x) / 2 + (i ? .75 : -.75), DOCK_Y + .06, (a0.z + a1.z) / 2); m.scale.set(.4, 1, Math.hypot(len, a1.x)); m.rotation.y = Math.atan2(-a1.x, len); });
  const H = []; for (let i = 0; i < 40; i++) { const x = e - i * DT; if (x < .02) break; H.push(fishD(x)); } wakeOf(H, 1); S.trail = H; for (const w of [wakeA, wakeB, wakeF]) w.mesh.position.y = climb;
  const v = q.clone().sub(fishD(e - .03)); seaU.fish.value.set(q.x, q.z, 6.4 * 3.0 * .5, .92); seaU.way.value = Math.atan2(-v.x, -v.z);
  for (const [x, at] of [[TAUT, fishD(TAUT)], ...PULL.tugs.slice(1).map((x) => [x, fishD(x)]), [WET, hipD(WET)], [WET + .34, hipD(WET + .34)], [SCOOP, hipD(SCOOP)]]) for (const o of [0, .12]) { const a = e - x - o; if (a > 0 && a < 1) ring(at, 2 + a * 13, .85 * (1 - a)); }
  // ---- camera: behind as it bolts, in front of the heels, the whole tug of war from the side, the hand on the post, under the flight, along the water and on into the ride without a cut
  tilt = 0; const hitW = e > WET ? Math.exp((WET - e) * 6) : 0;
  if (e < TAUT + .16) { from.set(4.4, DOCK_Y + 5.6, -DOCK - PEEK + 10); to.set(.6, DOCK_Y + 1.4, -DOCK - 12); fov = 54 - 6 * ease(TAUT, TAUT + .1, e); from.add(shake(t, .06 + .3 * tug)); }
  else if (PULL.cam(e, h, t, tug)) ;
  else if (e < WET - .03 && !PULL.fly.side && !PULL.left) { const u = (e - RIP) / (WET - RIP); from.set(h.x + 5.2, 1.7, START.z - 21.4 - 3 * u); to.copy(h).add(V(0, .4, -1)); fov = mix(40, 54, u); tilt = .08; from.add(shake(t, .06)); }
  else { const u = ease(SCOOP + .2, DRAGGED, e), sd = PULL.left ? -1 : 1, f0 = PULL.left ? ease(RIP, RIP + .22, e) : 1; from.set(h.x + 10.5 * sd, mix(4.9, 3.0, f0), h.z - mix(4, 7.5, f0)).lerp(V(9.5, 7.6, h.z + 15.5), u); from.x += 3 * sd * Math.sin(u * Math.PI); if (PULL.left) from.z += 7 * Math.sin(u * Math.PI); to.set(h.x + sd, mix(h.y + .6, 1.6 + .6 * ease(SCOOP, UP_, e), ease(RIP + .1, WET + .1, e)), h.z - 1.5).lerp(V(-1.5, 2.6, h.z - 17), u * u); fov = mix(52, 66, u); tilt = .05 * sd * (1 - u); from.y += climb; to.y += climb; from.add(shake(t, .03 + .4 * hitW + (e > SCOOP ? .25 * Math.exp((SCOOP - e) * 7) : 0))); }
  finish(me.position); line.mesh.material.uniforms.c.value.set('#ffffff').lerp(RED, loose ? 0 : (.62 + .38 * tug) * (1 - ease(WET, UP_ + .2, e))); drawLine(tip, hold.clone().add(V(Math.sin(t * 70) * .12 * (e > TAUT && e < RIP ? 1 : 0), 0, 0)), loose ? 4 * (1 - e / TAUT) : 0, from, loose ? 1.4 : e > RIP + .05 && e < WET - .03 ? .8 : mix(2.3, 2.6, home)); show_drops(); show_wood(); flush();
}
// ---------- the wave ----------
// The ride begins inside the white water the player was dragged into: the wave is still growing when it clears. Nothing stands in the way yet: the reference clip has no obstacles.
// One camera from the drag to the fish: behind the player the whole ride, no cuts (Kiel: "remove the sudden camera change while the player is in the ocean before the fish stops moving").
const PO0 = JSON.parse(JSON.stringify(WAVEKIT.PO));
function liven(s) { // knees give in the turns and on landing, arms balance, the trailing hand runs along the wall in the tube
  const t = s.t, v = s.v, turn = Math.abs(v), land = s.landed ? Math.exp(-(t - s.landed) * 5) * Math.cos((t - s.landed) * 11) : 0, buzz = .05 * Math.sin(t * 23) + .07 * Math.sin(t * 9.3);
  for (const k of ['carve', 'tuck']) { const A = PO0[k], P = WAVEKIT.PO[k]; P.hip = [A.hip[0] - .25 * s.lean, A.hip[1] - .55 * turn - .6 * land + buzz, A.hip[2]]; P.lean = A.lean - .35 * turn - .25 * land; P.side = .42 * s.lean; P.nod = A.nod - .25 * turn; P.look = A.look - .45 * s.lean; const sw = .35 * Math.sin(t * 5.1); P.handL = [A.handL[0] - .5 * turn, A.handL[1] + .9 * s.lean + sw + .6 * land, A.handL[2] + .4 * Math.sin(t * 3.7)]; }
  const w = WAVEKIT.PO.tuck; w.handL = [-2.5, 2.1 + .18 * Math.sin(t * 13), .5]; }
function rail_spray(s) { if (s.air) return; const hard = Math.abs(s.v), b = WAVEKIT.GW, sd = s.v > 0 ? 1 : -1; me.updateMatrixWorld(true);
  if (hard > .25) for (let i = 0; i < 40 * hard; i++) { const p = me.localToWorld(V(sd * 1.0, .2, 2.5 * rr() - .5)), q = me.localToWorld(V(sd * 6, 4 + 5 * rr(), 3)).sub(p).normalize(); drop(p, q.multiplyScalar(10 + 24 * rr() * hard).add(V(0, 5, -RD.speed * .55)), .05 + .34 * rr() ** 3, .4 + .45 * rr()); }
  if (s.pull > 14) for (let i = 0; i < 5; i++) { const p = me.localToWorld(V(-2.6, 2.1, .5)); drop(p, V(5 + 9 * rr(), 5 * rr(), -RD.speed * .4), .12 + .35 * rr(), .35 + .3 * rr()); } }
function draw_ride() {
  const t = ride.sim.t; liven(ride.sim); base(S.s); world.visible = true; groups.Far.position.z = -1100 - Math.max(0, ride.sim.r - (ride.sim.r0 || 0)) * .96; [...rod, reel, reelCap].forEach((m) => { m.visible = true; }); line.mesh.material.uniforms.c.value.set('#ffffff');
  S.now = ride.draw(1); rail_spray(ride.sim); if (t < 1 && S.trail?.length > 2) { const y = Math.max(0, REAL.rise_at(REAL.big.X, S.trail[0].z)); wakeOf(S.trail, 1 - t); for (const w of [wakeA, wakeB, wakeF]) w.mesh.position.y = y; } else for (const w of [wakeA, wakeB, wakeF]) w.mesh.position.y = 0; show_drops(); flush();
}

// ---------- the catch: thrown off the lip together ----------
// real seconds -> story seconds: full speed off the lip, almost still for the "?", slow for the reveal, then real time again for the hands and the landing
const KEY = { out: .55, hush: 1.0, open: 3.0, hands: 4.8, down: 5.4, up: 6.0, end: 8.8 };
const story = (e) => curve([[0, 0], [KEY.out, .55], [KEY.hush, .95], [KEY.open, .97], [4.3, 1.42], [KEY.hands, 1.95], [KEY.down, 2.5], [9.25, 6.35]], e);
const HELDSIZE = 1.75, LANDX = 205, YAW = -Math.PI / 2;
function rise_of(c) { const T = 2.5, g = 27, y0 = S.p0.y, v = (g * T / 2) - y0 / T; return c < T ? Math.max(.16, y0 + v * c - g * c * c / 2) : .16 + .10 * Math.sin(c * 3) - .9 * Math.exp(-(c - T) * 5) * Math.sin((c - T) * 9); }
const riderC = (c) => V(mix(S.p0.x + 9 * ease(0, .16, c), LANDX + REAL.big.ox, ease(0, 2.6, c)), rise_of(c), S.p0.z - 40 * (1 - Math.exp(-c * .62)) / .62 * .8);
function fishC(c) { const h = riderC(1.95), a = V(S.p0.x - 6, S.p0.y - 5, S.p0.z - 30), k = clamp((c - .42) / (1.95 - .42)); return V(mix(a.x, h.x, k), mix(a.y, h.y + 5.5, k) + 4 * 13 * k * (1 - k), mix(a.z, h.z, k)); }
// the real sea has swells: how high the water stands at a place
const water_at = (x, z) => { const G = WAVEKIT.GW; return G.at(z, G.near(z, x, 0)).p.y; };
let LASTP = null; { const was = stand; stand = (p) => { LASTP = p; was(p); }; } // the last pose, to go on from it
const SETTLE = 1.7; // seconds the camera takes from behind the player to the side
function draw_catch() {
  const e = S.t, c = story(e), t = S.s, R = riderC(c), held = c > 1.95, inair = c < 2.5; base(t); world.visible = true; seaU.deepC.value = 1;
  ride.wave.mesh.visible = true; ride.wave.mesh.scale.y = RISE = 1; ride.wave.set(REAL.big.ox, mix(S.wz, R.z + 90, ease(.2, 2.0, c)), (S.cs ??= t) + c); ride.wave.spray(1); sea.visible = false; const wet = water_at(R.x, R.z) * ease(1.9, 2.5, c); R.y += wet; S.wet = wet;
  const hero = e > KEY.open - .02; const F = held ? null : fishC(c);
  // the player: arms up on the rod, then open hands, then the weight comes down on them
  let P = mixPose(POSE.star, POSE.hop, .4); P = mixPose(P, POSE.haul, ease(.1, .5, c)); if (hero) { P = mixPose(P, POSE.awe, ease(KEY.open, KEY.open + .3, e)); P = mixPose(P, POSE.reach, ease(1.35, 1.8, c)); P = mixPose(P, POSE.crush, ease(2.44, 2.56, c)); P = mixPose(P, POSE.hoist, ease(KEY.up - .15, KEY.up + .05, e)); }
  if (e < .35 && S.c0.P) { const k = ease(0, .35, e); P = { ...P, ...mixPose(S.c0.P, P, k) }; }
  const turn = ease(.5, 1.5, c), sway = inair ? .16 * Math.sin(c * 5) : 0; me.visible = board.visible = true; me.position.copy(R); me.rotation.set(inair ? .22 * Math.cos(c * 2.2) : 0, YAW * turn, sway * .6, 'YXZ'); board.position.copy(R); board.rotation.set(sway * .7, YAW * turn + (hero ? 1.35 : .4) * turn, sway, 'YXZ'); if (e < .45) { const k = ease(0, .45, e); me.quaternion.copy(S.c0.me.clone().slerp(me.quaternion.clone(), k)); board.quaternion.copy(S.c0.bd.clone().slerp(board.quaternion.clone(), k)); board.position.addScaledVector(S.c0.at, 1 - k); }
  const way = V(Math.sin(P.rodS) * Math.cos(P.rodE), Math.sin(P.rodE), -Math.cos(P.rodS) * Math.cos(P.rodE)), hr = V(...P.handR), auto = hr.clone().addScaledVector(way, -.62); P.handL = [0, 1, 2].map((i) => mix(auto.getComponent(i), P.handL[i], P.free)); if (e > KEY.down && e < KEY.up) { const s = .07 * Math.sin(e * 44); P.handL[1] += s; P.handR[1] -= s; } stand(P); me.updateMatrixWorld(true); mood(!hero ? 'grit' : e < KEY.down - .3 ? 'awe' : e < KEY.up ? 'grit' : 'calm');
  [...rod, reel, reelCap].forEach((m) => { m.visible = !hero; });
  // where the fish is
  const push = ease(KEY.up - .12, KEY.up + .06, e), jolt = e > KEY.up ? Math.exp((KEY.up - e) * 5) * Math.sin((e - KEY.up) * 15) * .25 : 0, at = held ? R.clone().add(V(.1, 5.5 + 1.75 * push - .55 * ease(2.45, 2.55, c) * (1 - push) + jolt, 0)) : F;
  const f = fishes.orca, out = e - KEY.open;
  // ---- camera
  tilt = 0;
  if (e < KEY.open) { const u = clamp((e - KEY.hush) / (KEY.open - KEY.hush)), n = KICKS.reduce((a, k) => a + ease(k, k + .035, u), 0), a = mix(.62, 1.0, ease(0, 1, u)), d = mix(23, 19.5, u) - 1.7 * n - 1.6 * ease(HOLD, .97, u), hit = KICKS.reduce((m, k, i) => Math.max(m, u > k ? (.35 + .2 * i) * Math.exp((k - u) * 16) : 0), 0); from.set(at.x + Math.cos(a) * d, at.y - 3.2 + 1.2 * u, at.z - Math.sin(a) * d); to.copy(at).lerp(R.clone().add(V(0, 3, 0)), .30 * (1 - ease(.1, 1, u))); fov = 56 - 4 * u; tilt = .05 * (n % 2 ? 1 : -1) * ease(0, .1, u); if (e < SETTLE) { const k = ease(0, SETTLE, e), b = R.clone().add(S.c0.from), w = R.clone().add(S.c0.to); from.lerpVectors(b, from, k).add(V(13 * Math.sin(Math.PI * k), 2 * Math.sin(Math.PI * k), 0)); to.lerpVectors(w, to, ease(0, SETTLE * .8, e)); fov = mix(S.c0.fov, fov, k); tilt *= k; } from.add(shake(t, .03 + hit + .3 * ease(.86, 1, u))); }
  else if (e < KEY.hands) { const u = clamp(out / (KEY.hands - KEY.open)); from.set(mix(at.x + 17, R.x + 20, u), mix(at.y - 5, R.y + 2, u), mix(at.z - 6, R.z - 6, u)); to.set(mix(at.x, R.x, .15 + .4 * u), mix(at.y, R.y + 4, .15 + .5 * u), mix(at.z, R.z, .2 + .4 * u)); fov = 64; tilt = .05 * (1 - u); from.add(shake(t, .4 * Math.exp(-out * 6))); }
  else { const u = ease(KEY.hands, KEY.down + .15, e), z = ease(KEY.up - .1, KEY.up + .25, e), o = ease(KEY.up, KEY.end, e); from.set(R.x + mix(20, 18 - 1.4 * z, u), mix(R.y + 2, S.wet + 3.6, u), R.z - mix(6, 2.2, u) + 4.4 * o); to.set(R.x, mix(R.y + 4, S.wet + 4.9 + .9 * z, u), R.z + .2); fov = mix(62, 56, u); const h = e > KEY.down ? .6 * Math.exp((KEY.down - e) * 6) : 0; from.add(shake(t, .03 + h + (e > KEY.up ? .2 * Math.exp((KEY.up - e) * 8) : 0))); }
  finish(R); if (e < SETTLE) { cam.up.copy(S.c0.up).lerp(UP, ease(0, SETTLE, e)).normalize(); cam.lookAt(to); cam.rotateZ(tilt); }
  // ---- the fish and its light
  const frozen = e >= KEY.hush && e < KEY.open;
  const u = clamp((e - KEY.hush) / (KEY.open - KEY.hush)); BOIL.hide(); REAL.dim.value = frozen ? .80 * ease(0, .25, u) : hero ? .80 * (1 - ease(0, .35, out)) : 0;
  if (frozen) { cam.updateMatrixWorld(); const o = at.clone().addScaledVector(from.clone().sub(at).normalize(), 2); S.what = o.project(cam); const b = BOIL.draw(u, at, (x) => { const v = x / .34; return V(at.x + 2.5 * v + .8 * Math.sin(v * 4 + e * 5), at.y - 15 * v ** 1.2, at.z + 1.6 * Math.sin(v * 3 + e * 3)); }, t); S.kick = b.kick; under.position.copy(at); under.color.copy(b.col); under.intensity = 260 + 500 * b.kick; }
  else if (!hero && c > .40) { // it comes out through the lip inside a ball of white water: nobody can tell what it is yet
    const k = clamp((c - .42) / .5); for (let i = 0; i < 260; i++) { const y = 1 - 2 * rand(i * 3 + 5), s = Math.sqrt(1 - y * y), w = rand(i * 7 + 2) * 6.28 + t * 2, far = i % 3 === 0, d = far ? 3.6 + 4.5 * rand(i * 11) * k : 1 + 2.7 * Math.pow(rand(i * 11), .5); puff(at.x + Math.cos(w) * s * d, at.y + y * d * 1.25, at.z + Math.sin(w) * s * d, far ? .12 + .35 * Math.pow(rand(i * 5), 2) : .45 + .75 * rand(i * 5)); }
    for (let i = 0; i < 300; i++) { const b = rand(i) * k, q = fishC(.42 + b * .5), a = k - b; puff(q.x + (rand(i * 3) - .5) * (4 + 9 * a), q.y - 16 * a * a + (rand(i * 9) - .5) * 4, q.z + (rand(i * 7) - .5) * (4 + 9 * a), (.2 + .9 * Math.pow(rand(i * 5), 2)) * (1 - .6 * a)); }
  }
  if (hero) {
    if (!held) at.lerp(from, .50 * ease(0, .13, out) * (1 - ease(.16, .95, out))); if (out < DT * 1.5) burstBall(at); const g = ease(0, .25, out), size = mix(3.0, HELDSIZE, ease(1.35, 1.95, c)) * (out < .3 ? .55 + .45 * pop(out, .3) : 1), spin = Math.PI * 2 * ease(KEY.open + .7, KEY.hands - .1, e);
    f.mesh.visible = true; f.mat.uniforms.glow.value = .16; f.put(at, YAW - 1.15 + spin + (held ? .10 * Math.sin(t * 3) : 0), mix(.55 * Math.cos(out * 1.6), 0, ease(1.6, 1.95, c)), .2 * Math.sin(out * 3) * (held ? .3 : 1), size, t, [t * 2.4, held ? 1 : 2.2], 0);
    const back = at.clone().sub(from).normalize().multiplyScalar(5).add(at); halo.visible = rays.visible = true; halo.position.copy(back); halo.scale.setScalar(17 * g); halo.material.opacity = .8 * g; rays.position.copy(back); rays.scale.setScalar(30 * g); rays.material.rotation = t * .3; rays.material.opacity = .55 * g;
    stars.forEach((s, i) => { const a = ((t + rand(i) * 1.1) % 1.1) / 1.1, w = rand(i * 3) * 6.28 + i, d = 3.6 + 4 * a * rand(i * 5 + 1); s.visible = true; s.position.copy(at).add(V(.6, Math.sin(w) * d - a * 1.2, Math.cos(w) * d)); s.scale.setScalar((.35 + .75 * rand(i * 7)) * Math.sin(a * Math.PI) * g); });
  }
  const dn = e - KEY.down; S.dropped = V(R.x, S.wet, R.z); if (dn >= 0) { const q = V(R.x, S.wet, riderC(2.5).z); splash(q, dn, 5.2, 21, 150); splash(q, dn - .12, 2.4, 63, 70); for (const o of [0, .12, .3]) { const a = dn - o; } }
  if (!hero) { const g = me.localToWorld(body.palmR.clone()), wayW = way.clone().transformDirection(me.matrixWorld), end = c > .42 ? at : S.fish0.clone().lerp(fishC(.42), clamp(c / .42)), tip = drawRod(g, wayW, end.clone().sub(g).normalize(), .8); drawLine(tip, end, 0, from, 2.4); line.mesh.material.depthTest = c > .6; } else line.mesh.visible = false;
  show_drops(); flush();
}
const burstBall = (p) => { for (let i = 0; i < 260; i++) { const y = 1 - 2 * rr(), s = Math.sqrt(1 - y * y), w = rr() * 6.28, v = 22 + 40 * rr(); drop(V(p.x + Math.cos(w) * s * 2.4, p.y + y * 2.4, p.z + Math.sin(w) * s * 2.4), V(Math.cos(w) * s * v, y * v + 6, Math.sin(w) * s * v), .15 + .8 * Math.pow(rr(), 2.4), .9 + .5 * rr()); } };

// ---------- the clock ----------
const go = (part) => { S.part = part; S.t = 0; };
function step() {
  S.s += DT; S.t += DT; fall(S.part === 'catch' ? DT * (S.t > KEY.open && S.t < KEY.hands ? .45 : 1) : DT);
  if (window.__pulls) { if (S.part !== 'drag' || S.e > DRAGGED + .45) { S.n = (S.n ?? window.__pulls - 2) + 1; if (S.n >= PULLS.length) { S.n = PULLS.length - 1; S.over = 1; return; } set_pull(S.n); go('drag'); S.e = 0; DROPS.length = WOOD.length = 0; (S.cuts ||= []).push([PULL.name, +S.s.toFixed(2)]); } step_drag(DT); return; }
  if (S.part === 'cast') { S.film += DT; if (S.film >= F0) { S.cam = [from.clone(), to.clone(), fov]; go('duel'); duel = new Duel(luck2(S.seed), .4); const p = charge_in(F0); duel.x = p.x; duel.d = -p.z - DOCK; D.cx = 0; D.cz = p.z; duel.side = p.x > 0 ? -1 : 1; bot2 = duellist(.24); hist = []; for (let i = 0; i < 40; i++) hist.push(charge_in(Math.max(RUSH, F0 - i * DT))); } }
  else if (S.part === 'duel') { step_duel(DT); if (duel.over) { S.over = duel.over; go('lull'); hist = []; } }
  else if (S.part === 'lull') { if (S.t >= LULL) { go('drag'); S.e = 0; } }
  else if (S.part === 'drag') { step_drag(DT); if (S.e >= DRAGGED) { skids.forEach((m) => { m.visible = false; }); const h = hipD(DRAGGED), dz = -h.z; S.v0 = V0(); go('ride'); ride.begin({ r: dz, T: S.s, x: h.x, y: 0, flat: 1, join: 1.9, pose: { ...KR }, tubeAt: 9.0, cam: { from: from.clone(), to: to.clone(), fov } }); let x = dz; for (let i = 0; i < LOCK * 60; i++) x += RD.speed * RD.ramp(i / 60) / 60; REAL.big.rl = x; REAL.big.lock = S.s + LOCK; } }
  else if (S.part === 'ride') {
    const s = ride.sim, done = s.last > 0 && s.phase === 'open' && s.pull < 3.6, was = s.air; const own = !done && s.t > LOCK + .3; ride.step(done ? -1 : 0, own); ride.step(done ? -1 : 0, own);
    if (s.air && !was) { S.air1 ??= s.t; S.jumps = (S.jumps || 0) + 1; } if (s.phase === 'tube' && !S.tube0) S.tube0 = s.t; S.steer = s.air ? 0 : s.steer;
    if (done && s.air) { S.p0 = me.position.clone(); S.fish0 = S.now.fish.clone(); S.wz = ride.wave.at.z; S.c0 = { from: from.clone().sub(S.p0), to: to.clone().sub(S.p0), up: cam.up.clone(), fov: cam.fov, me: me.quaternion.clone(), bd: board.quaternion.clone(), at: board.position.clone().sub(S.p0), P: LASTP }; go('catch'); ride.hide(); }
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
  { // the throw: how far the hook is, counting up, and whose water it is over; it stays until the bite
    const on = p === 'cast' ? ease(FLY, FLY + .12, f) * (1 - ease(BITE - .25, BITE - .05, f)) : 0, k = f > PLOP ? 1 + .16 * Math.exp((PLOP - f) * 7) : 1; vis('far', on, `translateX(-50%) scale(${k})`);
    if (on) { const out = -flyAt(Math.min(f, PLOP)).z, z = zone_at(out); el('km').textContent = `${Math.round(Math.max(0, out - DOCK - 8) * 10).toLocaleString('en-US')} m`; el('band').textContent = `${z[1]} water`; el('band').style.background = z[2]; el('band').style.transform = `scale(${z[0] ? .55 + .45 * pop(f - cross_at(z[0]), .2) : 1})`; } }
  vis('bang', p === 'cast' && f > BITE && f < HOOK + .1 ? 1 : 0, `translate(-50%,-50%) rotate(${Math.sin(f * 30) * 5}deg) scale(${pop(f - BITE)})`);
  vis('red', p === 'duel' ? clamp((1 - duel.line) * 1.3 - .25) * .8 * (.75 + .25 * Math.sin(S.s * 22)) : 0);
  const n = p === 'ride' ? S.now : null, end = n && n.lastTube > 1 && n.phase === 'open'; vis('tube', n && (n.tube > .15 || end) ? 1 : 0, 'translateX(-50%)'); if (n) { el('tube').textContent = (end ? n.lastTube : n.tube).toFixed(1) + ' s'; el('tube').style.color = end ? '#ffd23a' : '#fff8e4'; }
  const q = n?.pop, on = q && n.t - q.t < 1.2; vis('plus', on ? 1 : 0, `translate(-50%,${on ? -20 * (n.t - q.t) : 0}px) scale(${on ? pop(n.t - q.t) : 1})`); if (on) el('plus').textContent = `+${q.n}`;
  const c = p === 'catch', st = clamp((e - KEY.hush) / (KEY.open - KEY.hush)), beat = S.kick || 0, fz = c && e >= KEY.hush && e < KEY.open; if (S.what) { el('what').style.left = `${50 + 50 * S.what.x}%`; el('what').style.top = `${50 - 50 * S.what.y}%`; }
  vis('what', fz ? ease(.05, .08, st) : 0, `translate(-50%,-50%) rotate(${16 * beat * Math.sin(st * 70)}deg) scale(${.62 * pop(st - .05, .1) * (1 + .55 * beat) * (1 - .45 * ease(HOLD, .95, st))})`);
  vis('white', c && e > KEY.open - .001 ? .95 * (1 - ease(KEY.open, KEY.open + .2, e)) : 0);
  const r = e - KEY.open - .28; vis('rare', c && r > 0 ? 1 : 0, `translateX(-50%) rotate(-3deg) scale(${r < .17 ? mix(1.9, 1, ease(0, .17, r)) : 1 + .05 * Math.exp((.17 - r) * 8) * Math.cos((r - .17) * 40)})`); vis('name', c && e > KEY.up + .1 ? 1 : 0, `translateX(-50%) scale(${pop(e - KEY.up - .1, .3)})`);
  if (window.__pulls) { vis('pull', 1); el('pull').textContent = `${(S.n ?? 0) + 1}. ${PULL.name}`; }
  vis('fade', window.__pulls ? Math.max(1 - ease(0, .12, S.e), ease(DRAGGED + .3, DRAGGED + .45, S.e)) : Math.max(1 - ease(0, .3, S.s), c ? ease(KEY.end - .3, KEY.end, e) : 0));
}
// where the hook will come down: rings on the water in that water's colour, waiting for it
const SPOT = [0, 1].map((n) => { const m = new T3.Mesh(new T3.RingGeometry(n ? .86 : .76, 1, 64).rotateX(-Math.PI / 2), new T3.MeshBasicMaterial({ transparent: true, depthWrite: false, depthTest: false, side: T3.DoubleSide })); m.renderOrder = 4; m.visible = false; scene.add(m); return m; });
const SHINE = new T3.Mesh(new T3.CylinderGeometry(.9, .9, 1, 40, 8, true).translate(0, .5, 0), new T3.ShaderMaterial({ uniforms: { c: { value: new T3.Color() }, a: { value: 0 } }, transparent: true, depthWrite: false, side: T3.DoubleSide, vertexShader: 'varying float h;void main(){h=position.y;gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.);}', fragmentShader: 'uniform vec3 c;uniform float a;varying float h;void main(){gl_FragColor=vec4(c,a*.5*(1.-h)*(1.-h));\n#include <colorspace_fragment>\n}' })); SHINE.visible = false; scene.add(SHINE); // soft light standing on the spot, so it can be seen from far away
function landing_mark() { const f = S.film, a = S.part === 'cast' ? ease(FLY + .2, FLY + .5, f) * (1 - ease(PLOP - .08, PLOP + .08, f)) : 0, at = flyAt(PLOP), far = cam.position.distanceTo(at), size = Math.max(3.2, far * .07), c = zone_at(-at.z)[2]; SPOT.forEach((m, i) => { const u = i ? (f * 1.6) % 1 : 0; m.visible = a > .01; m.position.set(at.x, .7, at.z); m.scale.setScalar(size * (i ? 1 - .75 * u : 1)); m.material.color.set(c); m.material.opacity = a * (i ? .9 * Math.sin(u * Math.PI) : .95); }); SHINE.visible = a > .01; SHINE.position.copy(SPOT[0].position); SHINE.scale.set(size, size * 2.6, size); SHINE.material.uniforms.c.value.set(c); SHINE.material.uniforms.a.value = a * ease(15, 110, far); }
function show() {
  if (S.part === 'cast') { world.visible = true; draw(R3, cam, S.film); } else if (S.part === 'duel') draw_duel(); else if (S.part === 'lull') draw_lull(); else if (S.part === 'drag') draw_drag(); else if (S.part === 'ride') draw_ride(); else draw_catch(); hud();
}
(async () => {
  const tex = (url, srgb) => new Promise((ok, no) => new T3.TextureLoader().load(url, (x) => { x.flipY = false; x.anisotropy = 4; if (srgb) { x.colorSpace = T3.SRGBColorSpace; x.wrapS = x.wrapT = T3.RepeatWrapping; } ok(x); }, undefined, no)), json = async (u) => (await fetch(u)).json();
  R3 = new T3.WebGLRenderer({ canvas: el('gl'), antialias: true, preserveDrawingBuffer: true }); R3.setPixelRatio(devicePixelRatio); R3.shadowMap.enabled = true; R3.shadowMap.type = T3.PCFSoftShadowMap; cam = new T3.PerspectiveCamera(60, 2, .3, 5200); const fit = () => { R3.setSize(innerWidth, innerHeight, false); el('gl').style.cssText = 'width:100vw;height:100vh'; cam.aspect = innerWidth / innerHeight; }; fit(); addEventListener('resize', fit);
  const [map, fish, wood, nature, seaT, sheet] = await Promise.all([json('map.json'), json('fish.json'), tex('trim-wood.webp', 1), tex('trim-nature.webp', 1), tex('trim-sea.webp', 1), tex('sheet-orca.webp')]); await loadMap(map, { wood, nature, sea: seaT }); new Fish('orca', fish.orca, sheet, 8.3); world.remove(groups.Lanes); delete groups.Lanes;
  C = { ...TIERS.medium, power: .92, flight: 2.3, wait: 1.5, chase: [.55, 1.1], hop: 1.55 }; set_clock(); run = { jumps: [], coins: [], blocks: [], log: [], over: null, L: { end: 1 } }; LEAP = CARD = TANK = END = DONE = FAIL = NEVER; HEAVES = []; mine = null; lay_out();
  sea.geometry = new T3.PlaneGeometry(6000, 6000, 60, 60).rotateX(-Math.PI / 2); // as two huge triangles it blinked through the foam from low cameras
  find_post(); set_pull(0); F0 = RUSH + .80 * (TURN - RUSH); ride = WaveRide(cam); S.seed = 5; await document.fonts.ready; window.__show = { S, step, draw: show, D, get duel() { return duel; }, get ride() { return ride; }, info: () => R3.info.render };
})().catch((e) => { console.error(e.stack); });
