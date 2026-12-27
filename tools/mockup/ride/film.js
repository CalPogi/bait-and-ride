// The film: what happens when, where the camera is and what the screen shows. draw(t) shows the moment t, in seconds.
const $ = (id) => document.getElementById(id);
const DOCK = 247, DOCK_Y = 4, LAND = 900;
const CHARGE = .9, LETGO = 2.35, FLY = 2.55, PLOP = 5.0, BITE = 7.9, HOOK = 8.75, LEAVE = 9.75, ON = 10.45;
let RAMPS = [], LEAP = 22, CARD = 25, TANK = 29, END = 34, track = [];
const STEP = 1 / 120;

// ---------- the ride ----------
const JUMP = [92, 100], HIGH = [12, 16];
function plan() {
  RAMPS = spots.Ramp.map((e) => { const p = V().setFromMatrixPosition(e.M), s = e.s[0]; return { r: -p.z, x: p.x, base: -p.z - 10 * s, top: -p.z + 10 * s, h: 6.9 * s }; }).sort((a, b) => a.r - b.r);
  let r = DOCK + 1, t = LEAVE; track = [];
  const mid = (i, x) => { const u = (x - RAMPS[i].top) / JUMP[i]; return u > 0 && u < 1 ? Math.sin(u * Math.PI) : 0; };
  while (t < LEAVE + 30 && r < LAND - 3) { track.push(r); const v = mix(24, 62, ease(ON - .1, ON + 1.5, t)) * mix(1, .16, ease(862, 899, r)) * (1 - .30 * mid(0, r) - .46 * mid(1, r)); r += v * STEP; t += STEP; }
  LEAP = t + .1; CARD = LEAP + 3.15; TANK = CARD + 4.3; END = TANK + 5;
}
const ran = (t) => { const k = (t - LEAVE) / STEP; if (k <= 0) return DOCK; const i = Math.floor(k), n = track.length - 1; return i >= n ? track[n] + Math.min(2.5, (t - LEAVE - n * STEP) * 3) : mix(track[i], track[i + 1], k - i); };
const spline = (P, x) => { let i = 0; while (i < P.length - 2 && x > P[i + 1][0]) i++; return mix(P[i][1], P[i + 1][1], ease(P[i][0], P[i + 1][0], x)); };
const pathX = (r) => spline([[262, 0], [318, 9], [372, -10], [RAMPS[0].base - 14, RAMPS[0].x], [RAMPS[0].top + 20, RAMPS[0].x], [555, 0], [RAMPS[1].base - 6, RAMPS[1].x], [RAMPS[1].top + 10, RAMPS[1].x], [715, 0], [765, -7], [820, 4], [880, 0]], r);
const fishX = (r) => spline([[280, 4], [330, 13], [385, -14], [RAMPS[0].base, RAMPS[0].x > 0 ? -7 : 7], [RAMPS[0].top + 30, 2], [560, -4], [RAMPS[1].base, RAMPS[1].x > 0 ? -7 : 7], [650, 2], [735, 6], [785, -9], [840, 5], [905, 0]], r);
const flight = (r) => { for (let i = 0; i < 2; i++) { const u = (r - RAMPS[i].top) / JUMP[i]; if (u > 0 && u < 1) return { i, u }; } return null; };
function height(r, t) {
  for (let i = 0; i < 2; i++) { const q = RAMPS[i]; if (r > q.base && r <= q.top) return Math.max(.12, (r - q.base) / (q.top - q.base) * q.h + .15); }
  const f = flight(r);
  if (f) return RAMPS[f.i].h * (1 - f.u) + 4 * HIGH[f.i] * f.u * (1 - f.u) + .15;
  return .14 + .10 * Math.sin(t * 5.1) + .06 * Math.sin(t * 8.3);
}
function rider(t) {
  if (t < LEAVE) return { p: V(0, DOCK_Y, -DOCK), r: DOCK, yaw: 0, pitch: 0, roll: 0, air: 0, on: 0 };
  const r = ran(t), hop = clamp((t - LEAVE) / (ON - LEAVE)), x = r < 262 ? 0 : pathX(r);
  const y = hop < 1 ? DOCK_Y * (1 - hop) + 4 * 3.2 * hop * (1 - hop) + .14 * hop : height(r, t);
  const e = 3, dx = r < 262 ? 0 : (pathX(r + e) - pathX(r - e)) / (2 * e), curl = r < 268 ? 0 : (pathX(r + 6) - 2 * pathX(r) + pathX(r - 6)) / 36;
  const f = flight(r), rise = hop < 1 ? .3 - .5 * hop : clamp((height(r + 2.4, t) - height(r - 2.4, t)) / 4.8, -.5, .6) * (f ? .8 : 1);
  const spin = f && f.i === 1 ? ease(.10, .84, f.u) * Math.PI * 2 : 0;
  return { p: V(x, y, -r), r, yaw: -Math.atan(dx) * 1.15 + spin, head: -Math.atan(dx), pitch: rise * .8, roll: -curl * 26, air: f ? Math.sin(Math.PI * f.u) : 0, f, on: hop, spin };
}
// the fish under water, ahead of the rider
function pull(t) {
  if (t < LEAVE) { // circling the bobber
    const a = t * 1.5 + 1.2, close = ease(BITE - 1.6, BITE - .1, t), rad = mix(mix(15, 8.5, ease(PLOP, BITE - 1.6, t)), 1.2, close);
    return { p: V(Math.cos(a) * rad, -1, -LAND + Math.sin(a) * rad), yaw: -a + Math.PI, pace: 1 };
  }
  const r = ran(t) + mix(30, 24, ease(840, 890, ran(t))), x = fishX(r), dx = (fishX(r + 2) - fishX(r - 2)) / 4;
  return { p: V(x, -1, -r), yaw: -Math.atan(dx), pace: 2.2 };
}
const flyAt = (t) => { const u = clamp((t - FLY) / (PLOP - FLY)), w = 1 - Math.pow(1 - u, 1.25); return V(0, mix(12, 0, u) + 4 * 62 * w * (1 - w), -mix(DOCK + 8, LAND, w)); };

// ---------- coins on the water ----------
const COINS = [];
function lay_coins() {
  const add = (r, x, y, i) => COINS.push({ r, p: V(x, y, -r), i });
  for (let i = 0; i < 7; i++) add(286 + i * 7, pathX(286 + i * 7), 2.4, i);
  for (let i = 0; i < 7; i++) add(346 + i * 7, pathX(346 + i * 7), 2.4, i);
  for (const k of [0, 1]) for (let i = 1; i < 10; i++) { const r = RAMPS[k].top + JUMP[k] * i / 10; add(r, pathX(r), height(r, 0) + 2.6, i); }
  for (let i = 0; i < 9; i++) add(728 + i * 9, pathX(728 + i * 9), 2.4, i);
}

// ---------- poses ----------
const POSE = {
  wait: { hip: [0, 2.32, 0], lean: 0, side: 0, twist: -.12, look: 0, nod: 0, handR: [.75, 2.75, -1.35], handL: [0, 0, 0], free: 0, footL: [-.52, 0, -.1], footR: [.55, 0, .25], rodE: .75, rodS: -.05, toes: 0 },
  wind: { hip: [.1, 2.2, .15], lean: .22, side: -.05, twist: -.55, look: 0, nod: .12, handR: [1.25, 4.35, .35], handL: [0, 0, 0], free: 0, footL: [-.55, 0, -.7], footR: [.6, 0, .7], rodE: 2.35, rodS: .1, toes: 0 },
  cast: { hip: [0, 2.15, -.25], lean: -.32, side: 0, twist: .3, look: 0, nod: .1, handR: [.55, 3.15, -2.05], handL: [0, 0, 0], free: 0, footL: [-.55, 0, -.8], footR: [.6, 0, .75], rodE: .22, rodS: 0, toes: 0 },
  yank: { hip: [0, 1.75, .55], lean: .5, side: 0, twist: 0, look: 0, nod: -.05, handR: [.35, 2.6, -1.25], handL: [0, 0, 0], free: 0, footL: [-.6, 0, -.95], footR: [.6, 0, -.7], rodE: .95, rodS: 0, toes: 0 },
  hop: { hip: [0, 2.35, 0], lean: -.05, side: 0, twist: 0, look: 0, nod: .1, handR: [.7, 3.6, -1.5], handL: [-2.0, 4.0, .1], free: 1, footL: [-.45, .95, -.75], footR: [.5, .45, .7], rodE: .35, rodS: 0, toes: 0 },
  ride: { hip: [.05, 1.72, .15], lean: .22, side: 0, twist: .62, look: 0, nod: .02, handR: [.72, 2.75, -1.35], handL: [0, 0, 0], free: 0, footL: [-.1, .22, 1.05], footR: [.1, .22, -.95], rodE: .55, rodS: .05, toes: .9 },
  grab: { hip: [.05, 1.42, .05], lean: -.25, side: 0, twist: .7, look: .1, nod: .15, handR: [1.35, 3.3, -.75], handL: [-.75, .55, -.35], free: 1, footL: [-.1, .22, 1.05], footR: [.1, .22, -.95], rodE: .9, rodS: .5, toes: .9 },
  star: { hip: [.05, 1.95, 0], lean: .1, side: 0, twist: .4, look: 0, nod: .1, handR: [1.6, 4.1, -.6], handL: [-1.9, 4.2, .3], free: 1, footL: [-.1, .22, 1.05], footR: [.1, .22, -.95], rodE: 1.0, rodS: .4, toes: .9 },
  haul: { hip: [.05, 1.6, .5], lean: .55, side: 0, twist: .3, look: 0, nod: .1, handR: [.55, 3.2, -.75], handL: [0, 0, 0], free: 0, footL: [-.1, .22, 1.05], footR: [.1, .22, -.95], rodE: 1.25, rodS: 0, toes: .9 },
  cheer: { hip: [.05, 2.15, .05], lean: .15, side: 0, twist: .15, look: 0, nod: .3, handR: [1.2, 4.75, -.4], handL: [-1.35, 4.85, -.2], free: 1, footL: [-.1, .22, 1.0], footR: [.1, .22, -.9], rodE: 1.3, rodS: .3, toes: .9 },
};
function poseAt(t) {
  const at = (list) => { let p = POSE[list[0][1]]; for (const [when, name, over] of list) p = mixPose(p, POSE[name], ease(when, when + over, t)); return p; };
  const J = (i) => LEAVE + track.findIndex((r) => r > RAMPS[i].top) * STEP, K = (i) => LEAVE + track.findIndex((r) => r > RAMPS[i].top + JUMP[i]) * STEP;
  const p = at([[0, 'wait', .01], [CHARGE, 'wind', 1.0], [LETGO, 'cast', .2], [LETGO + .9, 'wait', .7], [HOOK, 'yank', .22], [LEAVE - .12, 'hop', .25], [ON - .15, 'ride', .3], [J(0) + .08, 'grab', .35], [K(0) - .4, 'ride', .4], [J(1) + .1, 'star', .4], [K(1) - .4, 'ride', .4], [LEAP - 1.9, 'haul', .8], [LEAP + 1.4, 'cheer', .5]]);
  const breath = Math.sin(t * 2.4) * .02; return { ...p, hip: [p.hip[0], p.hip[1] + breath, p.hip[2]] };
}

// ---------- camera ----------
const from = V(), to = V(); let fov = 60, tilt = 0;
const shake = (t, big) => V(Math.sin(t * 61) * big, Math.sin(t * 73 + 1) * big, Math.sin(t * 53 + 2) * big * .5);
function shoot(t, R, F) {
  tilt = 0;
  if (t < FLY + .25) { const k = ease(0, 2.2, t); from.set(mix(4.6, 3.6, k), DOCK_Y + mix(8.2, 7.2, k), -DOCK + mix(15.5, 12.5, k)); to.set(0, DOCK_Y + 3.6, -DOCK - 14); fov = 62; return; }
  if (t < PLOP + .45) { const b = flyAt(Math.min(t, PLOP)), u = ease(FLY + .25, PLOP, t); from.copy(b).add(V(mix(5, 9, u), mix(3, 10, u), mix(15, 19, u))); from.y = Math.max(from.y, 7); to.copy(b).add(V(0, -1 - 2 * u, -9 * (1 - u))); fov = 66; return; }
  if (t < HOOK + .12) { const u = ease(PLOP, HOOK, t), a = .35 + u * .28, d = mix(24, 14.5, u); from.set(Math.sin(a) * d, mix(16, 10.5, u), -LAND + Math.cos(a) * d); to.set(0, 0, -LAND - 1); if (t > BITE) from.add(shake(t, .07)); fov = 52; return; }
  if (t < LEAVE + .28) { const u = ease(HOOK, LEAVE + .3, t); from.set(mix(-10.5, -9, u), DOCK_Y + mix(3.8, 3, u), -DOCK - mix(7.5, 9.5, u)); to.copy(R.p).add(V(0, 2.7, -.6)); fov = 50; return; }
  if (t < ON + .1) { from.set(9.5, 2.6, -DOCK - 27); to.copy(R.p).add(V(0, 1.8, -1)); fov = 58; return; }
  if (t < LEAP - .05) {
    const r = R.r, f = R.f, chase = V(R.p.x * .72, Math.max(R.p.y * .72, 0) + 10.2, -r + 16), aim = V(R.p.x * .8 + F.p.x * .12, R.p.y * .8 + 1.4, -r - 16);
    from.copy(chase); to.copy(aim); fov = 68 + 4 * R.air; tilt = R.roll * .10; from.add(shake(t, .018));
    // jump 1 from the side and a little ahead, jump 2 from the front inside the turn
    const side = r > RAMPS[0].top - 6 && r < RAMPS[0].top + JUMP[0] * .86, front = r > RAMPS[1].top + 2 && r < RAMPS[1].top + JUMP[1] * .74;
    if (side) { const u = (r - RAMPS[0].top + 6) / (JUMP[0] * .86 + 6); from.set(R.p.x + mix(21, 16, u), mix(9, 15, u), -r - mix(17, 9, u)); to.set(R.p.x, R.p.y * .8 + 1.2, -r + 1); fov = 58; tilt = 0; }
    if (front) { const u = (r - RAMPS[1].top) / JUMP[1]; from.set(R.p.x - mix(8.5, 6, u), R.p.y + mix(-3.5, -2.2, u), -r - 13.5); from.y = Math.max(from.y, 1.6); to.copy(R.p).add(V(0, 2.4, 0)); fov = 58; tilt = .10; }
    return;
  }
  if (t < TANK) { const u = ease(LEAP, CARD, t), k = -LEAPAT.r; from.set(LEAPAT.x + mix(9.5, 7.5, u), mix(3.2, 3.8, u), k + mix(11.5, 9.5, u)); to.set(LEAPAT.x + 1.2, mix(3.4, 7.2, ease(LEAP, LEAP + 1.0, t)) - 2.4 * ease(LEAP + 2.0, LEAP + 3, t), k - 11); fov = 60; if (t < LEAP + .5) from.add(shake(t, .10)); return; }
  const u = ease(TANK, END, t), M = spots.TankReef.find((e) => e.g === 'Plot2').M; from.set(mix(9, 3, u), mix(11.5, 9.5, u), -mix(35, 26.5, u)).applyMatrix4(M); to.set(0, 6.6, 0).applyMatrix4(M); fov = 46;
}
const LEAPAT = { r: 0, x: 0 };

// ---------- one moment ----------
const LINES = [[360, 'Uncommon', '#8fd77f'], [510, 'Rare', '#6cbcf2'], [660, 'Epic', '#be98f2'], [810, 'Legendary', '#f7cc5a']];
let coinsNow = 0;
function draw(renderer, cam, t) {
  const ride = t >= LEAVE, R = rider(Math.min(t, LEAP + 3)), F = pull(Math.min(t, LEAP));
  LEAPAT.r = track[track.length - 1]; LEAPAT.x = pathX(LEAPAT.r);
  const inTank = t >= TANK, onBob = t > FLY + .25 && t < HOOK + .12, seaU_t = seaU.t.value = t;
  shoot(t, R, F);
  if (window.__look) window.__look(from, to, me);
  cam.position.copy(from); cam.up.set(0, 1, 0); cam.lookAt(to); cam.rotateZ(tilt); cam.fov = fov; cam.updateProjectionMatrix();
  sky.position.set(from.x, 0, from.z); clouds.position.set(from.x * .8, 0, from.z * .8); clouds.rotation.y = t * .003; sea.position.set(from.x, 0, from.z);
  puffN = ringN = 0; rings.forEach((m) => { m.visible = false; });
  // the shelter of the island is only drawn when it can be seen
  const home = t < FLY + .3 || t > HOOK && t < ON + 3 || inTank || R.f;
  for (const g of ['Hub', 'Next', 'Plot2', 'Reef']) if (groups[g]) groups[g].visible = !!(home || t < PLOP);
  if (groups.Lanes) { const up = ease(LEAVE - .2, ON + .5, t) * (1 - ease(LEAP + 60, LEAP + 61, t)); groups.Lanes.visible = up > .01 && !inTank; groups.Lanes.position.y = -14 * (1 - up); }

  // player, board, rod and line
  const show = !onBob && !inTank, P = poseAt(t), way = V(Math.sin(P.rodS) * Math.cos(P.rodE), Math.sin(P.rodE), -Math.cos(P.rodS) * Math.cos(P.rodE));
  me.visible = show; board.visible = show && t > LEAVE - .1; [...rod, reel, reelCap].forEach((m) => { m.visible = show; });
  const hr = V(...P.handR), auto = hr.clone().addScaledVector(way, -.62); P.handL = [0, 1, 2].map((i) => mix(auto.getComponent(i), P.handL[i], P.free));
  const lift = R.on >= 1 ? 0 : 0; me.position.copy(R.p); me.position.y += lift;
  me.rotation.set(R.pitch * .75, R.yaw, R.roll * .8, 'YXZ'); me.updateMatrixWorld();
  // the board slides in from under the dock and meets the feet
  const meet = ease(LEAVE, ON - .05, t); board.position.set(R.p.x, mix(.1, R.p.y, R.on >= 1 ? 1 : meet * meet), mix(-DOCK - 12, R.p.z, R.on >= 1 ? 1 : meet)); board.rotation.set(R.pitch, R.yaw, R.roll, 'YXZ');
  if (R.on < 1 && ride) board.position.z = -ran(ON) + (ran(ON) - R.r) * .55 * (1 - meet);
  stand(P); me.updateMatrixWorld(true);
  const grip = me.localToWorld(body.palmR.clone()), wayW = way.clone().transformDirection(me.matrixWorld);
  const jump = clamp((t - LEAP) / 2.9), U = jump < .5 ? ease(0, 1, jump * 2) * .0 + jump : jump, arc = slow(U), leapP = V(LEAPAT.x + mix(-5.5, 11, arc), -2.4 + 4 * 12.2 * arc * (1 - arc), -LEAPAT.r - 11);
  let hold = t < LEAVE ? V(0, .6, -LAND) : F.p.clone().setY(.1);
  if (t > LEAP) hold = leapP;
  const charge = ease(CHARGE, LETGO, t), whip = t > LETGO && t < LETGO + .4 ? Math.sin((t - LETGO) / .4 * Math.PI) : 0, strain = t < HOOK ? .10 : t < LEAVE ? .85 + .08 * Math.sin(t * 40) : t < CARD + 9 ? .62 + .10 * Math.sin(t * 9) + .2 * ease(LEAP - 2, LEAP, t) : 0;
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
  } else if (show) drawLine(tip, hold.clone().add(t > LEAP ? V(0, .3, 0) : V()), t > LEAP ? .4 : 0, from);
  line.mesh.visible = line.mesh.visible && !inTank;

  // the unknown fish: a dark shape under the water, white water above it while it pulls
  const T = fishes['golden-turtle'], big = 1.4; let dark = 0;
  if (t > PLOP + .3 && t < LEAP + .1 && T) {
    dark = ease(PLOP + .3, PLOP + 1.4, t) * .92 * (t > HOOK && t < ON ? 0 : 1); const large = ride ? 2.1 : big, wide = 6.4 * large;
    T.put(F.p, F.yaw, 0, 0, large, t, [t * F.pace, F.pace], 0); T.mesh.updateMatrixWorld(true); castShape(renderer, T, F.p, wide); seaU.fish.value.set(F.p.x, F.p.z, wide, dark);
  } else seaU.fish.value.w = 0;
  const wet = ride && t < LEAP + 3 && !inTank;
  if (wet) {
    const S = [[], []], G = [];
    for (let i = 0; i < 50; i++) {
      const a = i * .03, q = rider(Math.max(ON, t - a)); if (t - a < ON) break;
      const s = V(Math.cos(q.head), 0, -Math.sin(q.head)), low = q.p.y < 1.0 ? 1 : 0, tail = V(q.p.x, .10, q.p.z + 2.0), v = clamp((ran(t - a) - ran(t - a - .1)) / 5);
      for (const k of [0, 1]) S[k].push({ p: tail.clone().addScaledVector(s, (k ? 1 : -1) * (.5 + a * 3.4)), w: .55 + a * 1.35, a: low * v * (1 - a / 1.5) * 1.25, at: q.r });
      const h = pull(Math.min(LEAP, t - a)); if (t < LEAP && a > .06) G.push({ p: V(h.p.x, .09, h.p.z + 2.5), w: .5 + a * 2.6, a: (1 - a / 1.5) * .95 * v });
    }
    wakeA.set(S[0]); wakeB.set(S[1]); wakeF.set(G);
    // spray off the board and round the line
    for (let i = 0; i < 150; i++) {
      const life = .62, n = Math.floor(t / life * 1 + i / 150), born = (n - i / 150) * life, a = t - born; if (born < ON || a < 0) continue;
      const q = rider(born), sd = i % 2 ? 1 : -1, d = rand(i + n * 7), v = clamp((ran(born) - ran(born - .1)) / 5); if (q.p.y > 1.0 || v < .12) continue;
      const hard = 1 + Math.max(0, sd * q.roll) * 2.4, y = .1 + (3.2 + 5 * d) * hard * v * a - 13 * a * a; if (y > 0) puff(q.p.x + sd * (.8 + (3 + 5 * rand(i * 3 + n)) * a * hard), y, q.p.z + 1.4 - rand(i * 5 + n) * 2.2 - 5 * a, (.10 + .20 * rand(i * 9 + n)) * (1 - a / life) * 1.5);
    }
    if (t < LEAP) for (let i = 0; i < 70; i++) { const life = .55, n = Math.floor(t / life + i / 70), born = (n - i / 70) * life, a = t - born; if (born < LEAVE) continue; const h = pull(born), w = rand(i + n * 3) * 6.28, y = (5 + 7 * rand(i * 7 + n)) * a - 15 * a * a; if (y > 0) puff(h.p.x + Math.cos(w) * (.4 + 5 * a), y, h.p.z - 3 + Math.sin(w) * (.4 + 5 * a), (.12 + .30 * rand(i * 5 + n)) * (1 - a / life) * 1.4); }
  } else for (const s of [wakeA, wakeB, wakeF]) s.mesh.visible = false;
  if (!inTank && !onBob && ride) {
    splash(V(0, 0, -ran(ON)), t - ON, 1.7, 21, 60);
    for (const i of [0, 1]) { const r = RAMPS[i].top + JUMP[i], k = LEAVE + track.findIndex((q) => q > r) * STEP; splash(V(pathX(r), 0, -r - 2), t - k, 2.2, 31 + i, 70); for (const o of [0, .18]) { const a = t - k - o; if (a > 0 && a < 1) ring(V(pathX(r), 0, -r - 2), 2 + a * 10, .8 * (1 - a)); } }
  }
  seaU.blob.value.w = 0;

  // coins
  let n = 0; const got = { sea: 0 }; const m4 = new T3.Matrix4(), q4 = new T3.Quaternion();
  for (const c of COINS) {
    const past = R.r - c.r; if (past > 0 && ride) got.sea++;
    if (R.f && R.f.i === 1 && R.f.u < .74 && past < -1 && past > -22) continue; // these would hide the player's face in the front view
    if (!ride || inTank || past > 8 || groups.Lanes.position.y < -10) continue;
    const s = past > 0 ? Math.max(0, 1 - past / 8) : 1; q4.setFromAxisAngle(UP, t * 3.2 + c.i * .45); m4.compose(c.p.clone().add(V(0, Math.sin(t * 3 + c.i) * .18 + (past > 0 ? past * .55 : 0) + groups.Lanes.position.y, 0)), q4, V(s, s, s));
    coins.setMatrixAt(n, m4); coinInk.setMatrixAt(n++, m4);
  }
  coins.count = coinInk.count = n; coins.instanceMatrix.needsUpdate = coinInk.instanceMatrix.needsUpdate = true;

  // the catch leaps out of the water
  const glow = t > LEAP && !inTank; halo.visible = rays.visible = glow; stars.forEach((s) => { s.visible = false; });
  for (const f of Object.values(fishes)) f.mesh.visible = false;
  if (glow && T) {
    T.mesh.visible = true; T.mat.uniforms.glow.value = .16; const lean = (1 - 2 * arc) * .75; T.put(leapP, -Math.PI / 2 - .75, lean, .30 * Math.sin(arc * Math.PI), 1.55, t, [t * 2.4, 2.0], 0);
    const g = ease(LEAP + .05, LEAP + .7, t), back = leapP.clone().sub(from).normalize().multiplyScalar(5).add(leapP); halo.position.copy(back); halo.scale.setScalar(17 * g * (1 + .05 * Math.sin(t * 6))); halo.material.opacity = .85 * g; rays.position.copy(back); rays.scale.setScalar(27 * g); rays.material.rotation = t * .25; rays.material.opacity = .55 * g;
    stars.forEach((s, i) => { const life = 1.1, a = ((t + rand(i) * life) % life) / life, w = rand(i * 3) * 6.28 + i, d = 2.6 + 4 * a * rand(i * 5 + 1) + 1; s.visible = true; s.position.copy(leapP).add(V(Math.cos(w) * d, Math.sin(w) * d - a * 1.2, .6)); s.scale.setScalar((.35 + .75 * rand(i * 7)) * Math.sin(a * Math.PI) * g); });
    splash(V(LEAPAT.x - 5, 0, -LEAPAT.r - 11), t - LEAP - .08, 3.6, 51, 110); splash(V(LEAPAT.x + 10.5, 0, -LEAPAT.r - 11), t - LEAP - 2.75, 3.4, 61, 100);
    for (let i = 0; i < 60; i++) { const born = LEAP + .25 + i * .022, a = (t - born) * .8; if (a < 0 || a > 1.1) continue; const j = slow(clamp((born - LEAP) / 2.9)), y = -2.4 + 4 * 12.2 * j * (1 - j) - 9 * a * a; if (y > 0) puff(LEAPAT.x + mix(-5.5, 11, j) + (rand(i) - .5) * 3.4, y - rand(i * 3) * 1.4, -LEAPAT.r - 11 + (rand(i * 7) - .5) * 3, (.10 + .2 * rand(i * 5)) * (1 - a / 1.1)); }
    for (const o of [0, .25, .5]) { const a = t - LEAP - o; if (a > 0 && a < 1.6) ring(V(LEAPAT.x - 5, 0, -LEAPAT.r - 11), 2 + a * 8, .8 * (1 - a / 1.6)); }
  }

  // home: the catch swims in the tank
  water.visible = inTank; if (inTank && T) T.mat.uniforms.glow.value = .06;
  if (inTank) {
    const e = spots.TankReef.find((q) => q.g === 'Plot2'), Q = new T3.Quaternion().setFromRotationMatrix(new T3.Matrix4().extractRotation(e.M)), face = new T3.Euler().setFromQuaternion(Q, 'YXZ').y;
    water.quaternion.copy(Q); water.position.set(0, 7.6, 0).applyMatrix4(e.M); water.scale.set(27, 11, 16);
    const go = (name, s, c, w, h, sp, ph) => { const f = fishes[name]; if (!f) return; const a = t * sp + ph, x = Math.sin(a) * w, z = Math.cos(a) * h, dx = Math.cos(a) * w, dz = -Math.sin(a) * h; f.mesh.visible = true; f.put(V(x + c[0], c[1] + .4 * Math.sin(t + ph), z + c[2]).applyMatrix4(e.M), face + Math.atan2(-dx, -dz), 0, 0, s, t, swim(t, .5), 0); };
    go('golden-turtle', 1.75, [0, 8.4, 0], 7, 2.6, .55, TANK * -.55 - 1.25); go('clownfish', 1.0, [-1, 5.4, 1.5], 8, 2.2, -.6, 2); go('blue-tang', 1.0, [1, 10.6, -1], 8, 2.4, .7, 3.4);
    const g = fishes['golden-turtle']; if (g) { const p = V().setFromMatrixPosition(g.mesh.matrix); halo.visible = true; halo.position.copy(p); halo.scale.setScalar(12); halo.material.opacity = .38; }
  }
  for (let i = puffN; i < PUFFS; i++) { pm.makeScale(0, 0, 0); puffs.setMatrixAt(i, pm); } puffs.count = Math.max(1, puffN); puffs.instanceMatrix.needsUpdate = true;
  const focus = inTank ? to : t < PLOP ? V(0, 4, -DOCK) : me.position; sun.target.position.copy(focus); sun.position.copy(focus).addScaledVector(sunWay, 130); seaShade.position.set(focus.x, .04, focus.z);
  screen(t, R, got, cam);
  renderer.setClearColor('#bfe6f7', 1); renderer.render(scene, cam);
}
// time runs slowly at the top of the leap
const slow = (u) => u + Math.sin(u * 2 * Math.PI) / (2 * Math.PI) * .62;

// ---------- what the game's screen shows ----------
const K = (n) => n >= 1e6 ? `${+(n / 1e6).toFixed(n < 1e8 ? 2 : 1)}M` : n >= 1e3 ? `${Math.round(n / 1e3)}K` : `${n}`;
const START = 33.74e6, SEA_COIN = 2e5, RAMP = [3e6, 6e6], WORTH = 50e6, INCOME = 375e3;
const put = (id, on, css) => { const e = $(id); e.style.opacity = on; e.style.visibility = on > .01 ? 'visible' : 'hidden'; if (css) e.style.transform = css; };
const pop = (a, over = .28) => { const u = clamp(a / over); return u >= 1 ? 1 : 1 + 2.7 * Math.pow(u - 1, 3) + 1.7 * Math.pow(u - 1, 2); };
const text = (id, s) => { const e = $(id); if (e.textContent !== s) e.textContent = s; };
function screen(t, R, got, cam) {
  const J = (i) => LEAVE + track.findIndex((r) => r > RAMPS[i].top) * STEP, j = [J(0), J(1)];
  const extra = t >= LEAVE ? got.sea * SEA_COIN + RAMP.reduce((s, x, i) => s + (t > j[i] + .3 ? x : 0), 0) : 0, inc = t > TANK + .8 ? Math.floor((t - TANK - .8) * 2) / 2 * INCOME : 0;
  text('coins', K(START + extra + inc)); put('wallet', 1);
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
  const riding = ease(ON - .1, ON + .2, t) * (1 - ease(LEAP - .1, LEAP + .1, t)); put('fight', riding, `translate(-50%,${-30 * (1 - riding)}px)`); put('steerL', riding); put('steerR', riding); put('rideCard', riding);
  const left = clamp(1 - (R.r - 262) / (LEAPAT.r - 262) * .84 - (t > j[0] + .3 ? .07 : 0) - (t > j[1] + .3 ? .09 : 0)); $('tired').style.width = `${left * 100}%`; text('fightNote', left < .14 ? 'It is worn out. Reel it in!' : 'Steer into ramps to tire it out');
  const lean = R.f ? 0 : -R.head; $('steerL').classList.toggle('on', lean < -.05); $('steerR').classList.toggle('on', lean > .05);
  $('pip1').classList.toggle('on', t > j[0] + .1); $('pip2').classList.toggle('on', t > j[1] + .1); text('combo', t > j[1] ? '×2' : t > j[0] ? '×1' : '');
  let ri = -1; if (t > j[0] + .25 && t < j[0] + 1.7) ri = 0; if (t > j[1] + .35 && t < j[1] + 2.0) ri = 1; if (ri >= 0) text('gainN', `+${K(RAMP[ri])}`), text('gainT', ri ? 'Full spin! Combo ×2' : 'Nice jump!');
  const ga = ri < 0 ? 0 : t - j[ri] - (ri ? .35 : .25); put('gain', ri < 0 ? 0 : 1 - ease(1.1, 1.4, ga), `rotate(-5deg) scale(${pop(ga)}) translateY(${-14 * ga}px)`);
  // a sign each time a buoy line is crossed
  let sign = null, when = 0; for (const [r, name, c] of LINES) if (R.r > r && t < LEAP) { sign = [name, c]; when = t - LEAVE - track.findIndex((q) => q > r) * STEP; }
  if (sign) { text('zone', `${sign[0]} water`); $('zone').style.background = sign[1]; } put('zone', sign && riding ? ease(0, .15, when) * (1 - ease(1.2, 1.5, when)) : 0, `translate(-50%,0) scale(${pop(when)})`);
  // the catch
  put('rare', t > LEAP + .75 && t < CARD ? 1 - ease(CARD - .3, CARD, t) : 0, `translate(-50%,0) rotate(-3deg) scale(${pop(t - LEAP - .75, .35)})`);
  const c = t - CARD, open = c > 0 && t < TANK; put('dim', open ? ease(0, .3, c) : 0); put('card', open ? ease(0, .1, c) : 0, `translate(-50%,-50%) translateY(${-900 * (1 - pop(c, .5))}px)`); $('shine').style.transform = `translate(-50%,-50%) rotate(${t * 9}deg)`;
  text('kg', `${Math.round(7160 * ease(.5, 1.5, c)).toLocaleString('en-US')} kg`); text('worth', K(Math.round(WORTH * ease(.9, 1.9, c) / 1e5) * 1e5)); for (const [k, id] of [[.25, 'huge'], [.4, 'new']]) $(id).style.scale = pop(c - k, .3) * (c > k ? 1 : 0);
  const press = c > 3.5 && c < 3.8; $('place').style.scale = press ? .92 : c > 2.7 ? 1 + .035 * Math.sin(c * 9) : 1; put('hand', open ? ease(2.7, 3.2, c) : 0, `translate(${mix(260, 0, ease(2.7, 3.4, c))}px,${mix(140, 0, ease(2.7, 3.4, c)) + (press ? 0 : -8)}px)`);
  // tank
  const home = t > TANK ? ease(TANK + .3, TANK + .6, t) : 0; put('income', home, `translate(-50%,0) scale(${pop(t - TANK - .3)})`);
  const flash = Math.max(...[FLY + .25, HOOK + .12, TANK].map((s) => 0)), cut = Math.max(1 - ease(0, .35, t), ease(END - .4, END, t), ease(TANK - .22, TANK, t) * (t < TANK ? 1 : 0), t >= TANK ? 1 - ease(TANK, TANK + .25, t) : 0); put('fade', cut);
}
const STEPS = () => [['Cast', 0], ['Bite', PLOP], ['Hook', HOOK - .35], ['Ride', ON], ['Jump', LEAVE + track.findIndex((r) => r > RAMPS[0].base - 24) * STEP], ['Catch', LEAP - 1.2], ['Tank', TANK]];
