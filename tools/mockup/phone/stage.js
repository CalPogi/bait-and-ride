// The 3D picture of the phone mockup, driven by the live `game` object. It keeps its own smoothed values and never changes `game`.
// Needs three.min.js, world.js, fish-motion.js. World: -z is out to sea, +x right, y up.
if (typeof RAMP_AT === 'undefined') globalThis.RAMP_AT = []; // world.js wants this; the ramps here come from game.course
const from = V(); // the camera's place: world.js reads it for the puffs
const { buildStage, drawStage, headAt } = (() => {
const DK = 247, DY = 4;
let STAND = DK - 4, EDGE = DK + 1.5; // where the player stands on the dock, and where the planks end (measured after loading)
const to = V(), tmp = V(), tmp2 = V();
const FISH = ['clownfish', 'blue-tang', 'orca', 'golden-turtle'];
const nz = (t, s = 0) => { const i = Math.floor(t), f = t - i, k = f * f * (3 - 2 * f); return mix(rand(i + s * 57), rand(i + 1 + s * 57), k) * 2 - 1; };
const hump = (a, b, x) => Math.sin(Math.PI * clamp((x - a) / (b - a)));
const follow = (rate, dt) => 1 - Math.exp(-rate * dt);
const spring = () => ({ x: 0, v: 0 });
function swingTo(s, goal, k, d, dt) { for (let n = Math.ceil(dt / .008), h = dt / n; n > 0; n--) { s.v += (k * (goal - s.x) - d * s.v) * h; s.x += s.v * h; } return s.x; }

// ---------- spray, splashes, rings ----------
const DROPS = Array.from({ length: 520 }, () => ({ x: 0, y: -9, z: 0, vx: 0, vy: 0, vz: 0, a: 1, l: 0, s: 0 })); let dropN = 0;
function drop(x, y, z, vx, vy, vz, size, life) { const d = DROPS[dropN++ % DROPS.length]; d.x = x; d.y = y; d.z = z; d.vx = vx; d.vy = vy; d.vz = vz; d.s = size; d.l = life; d.a = 0; }
function drops(dt) { for (const d of DROPS) { if (d.a >= d.l) continue; d.a += dt; d.vy -= 28 * dt; d.x += d.vx * dt; d.y += d.vy * dt; d.z += d.vz * dt; if (d.y > -.3) puff(d.x, d.y, d.z, d.s * (1 - .7 * d.a / d.l), 1 + Math.min(.8, Math.abs(d.vy) * .04)); } }
const rnd = (a = 1) => (Math.random() * 2 - 1) * a;
let SPLASH = [], RING = [];
const boom = (x, y, z, big, n = 46, wait = 0) => { SPLASH.push({ p: V(x, y, z), a: -wait, big, n, seed: Math.random() * 99 | 0 }); if (SPLASH.length > 14) SPLASH.shift(); };
const ripple = (x, z, r0, grow, life, op = .8) => { RING.push({ p: V(x, 0, z), a: 0, r0, grow, life, op }); if (RING.length > 16) RING.shift(); };
let beatN = {}; // true once every `gap` seconds
const every = (key, gap, t) => { const n = Math.floor(t / gap); if (beatN[key] === n) return false; beatN[key] = n; return true; };

// ---------- things made here ----------
let shade, shadeHard, shadeSoft, skip, fishLine2, sparkle = [], halo2;
const ramps = [], POOL = {};
function makeThings() {
  const map = paint(128, 128, (g) => { const r = g.createRadialGradient(64, 64, 4, 64, 64, 63); r.addColorStop(0, 'rgba(0,30,62,1)'); r.addColorStop(.6, 'rgba(0,38,74,.92)'); r.addColorStop(1, 'rgba(0,50,90,0)'); g.fillStyle = r; g.fillRect(0, 0, 128, 128); });
  shade = new T3.Mesh(new T3.PlaneGeometry(2, 2).rotateX(-Math.PI / 2), new T3.MeshBasicMaterial({ map, transparent: true, depthWrite: false, fog: false, polygonOffset: true, polygonOffsetFactor: -4, polygonOffsetUnits: -16 })); shade.renderOrder = 1; shade.visible = false; scene.add(shade);
  shadeHard = map; shadeSoft = paint(128, 128, (g) => { const r = g.createRadialGradient(64, 64, 2, 64, 64, 63); r.addColorStop(0, 'rgba(0,45,85,1)'); r.addColorStop(.35, 'rgba(0,50,92,.7)'); r.addColorStop(1, 'rgba(0,60,100,0)'); g.fillStyle = r; g.fillRect(0, 0, 128, 128); });
  skip = new T3.Mesh(new T3.SphereGeometry(1, 20, 14), new T3.MeshBasicMaterial({ color: '#123f68', fog: false })); skip.visible = false; scene.add(skip);
  fishLine2 = new Strip(12, plainStrip('#ffffff'), 5);
  halo2 = card(soft, 3); sparkle = Array.from({ length: 16 }, () => card(star, 6));
}
const MAKE = {
  rock: (i) => piece(i % 2 ? 'SeaRock' : 'SeaRock2', .60), crates: () => piece('CratesStack', 1.0), barrel: () => piece('BarrelSet', 1.45), boat: () => piece('Rowboat', .82), crystal: () => piece('CrystalSmall', 1.12),
  ice: () => piece('IcePeak1', .036), tentacle: (i) => piece(i % 2 ? 'Tentacle1' : 'Tentacle2', i % 2 ? .46 : .62), shark: () => fin(), rope: () => floats(), whirl: () => new T3.Group(),
};
const SINK = { rock: -.4, crates: -.5, barrel: -.8, boat: .1, crystal: -.2, ice: -.3, tentacle: -.5, shark: -.2, rope: 0, whirl: 0 }, BOB = { crates: .2, barrel: .3, boat: .22, ice: .25, rope: .12 };

// ---------- loading ----------
const texture = (url, srgb) => new Promise((ok, no) => new T3.TextureLoader().load(url, (x) => { x.flipY = false; x.anisotropy = 4; if (srgb) { x.colorSpace = T3.SRGBColorSpace; x.wrapS = x.wrapT = T3.RepeatWrapping; } ok(x); }, undefined, () => no(new Error(url))));
const json = async (url) => { const r = await fetch(url); if (!r.ok) throw new Error(url); return r.json(); };
async function buildStage() {
  const [map, fish, wood, nature, seaT, ...sheets] = await Promise.all([json('map.json'), json('fish.json'), texture('trim-wood.webp', 1), texture('trim-nature.webp', 1), texture('trim-sea.webp', 1), ...FISH.map((n) => texture(`sheet-${n}.webp`))]);
  // the map's own ramps stay out: one loose copy of the model stands wherever the course wants it
  const r0 = map.list.find((e) => e.p === 'Ramp'), turn = Math.PI - map.lane * Math.PI / 180; map.list = map.list.filter((e) => e.p !== 'Ramp');
  await loadMap(map, { wood, nature, sea: seaT });
  for (let i = 0; i < 2; i++) { const g = piece('Ramp', 1); g.rotation.y = turn + r0.r; ramps.push({ g, k: (r0.s ? r0.s[0] : 1) / 1.15, y: r0.a[1] }); } FISH.forEach((n, i) => new Fish(n, fish[n], sheets[i], i * 7.3 + 1));
  for (const k in MAKE) POOL[k] = Array.from({ length: k === 'rock' ? 8 : 4 }, (_, i) => { const g = MAKE[k](i); g.visible = false; if (!g.parent) scene.add(g); return g; });
  makeThings(); measureDock();
}
// walk out along the dock until there is nothing underfoot
function measureDock() {
  scene.updateMatrixWorld(true); const ray = new T3.Raycaster(), down = V(0, -1, 0); let last = DK;
  for (let r = DK - 8; r < DK + 14; r += .5) { ray.set(V(0, DY + 2, -r), down); ray.far = 3.2; const hit = ray.intersectObjects(world.children, true).length; if (hit) last = r; else if (r > DK) break; }
  EDGE = clamp(last, DK, DK + 8); STAND = EDGE - 6;
}

// ---------- poses, in the player's space; hands are in the chest's own space (straight ahead is -z) ----------
const P = (hip, lean, hR, hL, fL, fR, o = {}) => ({ hip, lean, side: 0, twist: 0, look: 0, nod: 0, handR: hR, handL: hL, footL: fL, footR: fR, toes: 0, ...o });
const FRONT_R = [.3, 1.72, -1.8], FRONT_L = [-.25, 1.55, -1.55];
const POSE = {
  wait: P([0, 2.32, 0], 0, [.7, .8, -1.3], [.15, .5, -1.25], [-.52, 0, -.1], [.55, 0, .25], { twist: -.12 }),
  aim: P([.15, 1.95, .45], .28, [1.3, 2.4, .9], [-.3, 2.3, -.6], [-.55, 0, -.9], [.7, 0, 1.0], { twist: -.8, nod: .08 }),
  whip: P([0, 1.75, -.55], -.5, [.6, 2.0, -1.9], [-1.6, .9, .8], [-.55, 0, -1.2], [.6, .3, 1.0], { twist: .4, nod: .25 }),
  brace: P([0, 1.55, .5], .35, [.4, 1.5, -1.6], [-.2, 1.2, -1.45], [-.7, 0, -.8], [.7, 0, .5], { nod: -.2 }),
  crank: P([0, 2.0, .1], .08, [.5, 1.2, -1.5], [-.1, .7, -1.3], [-.6, 0, -.5], [.6, 0, .5]),
  heave: P([0, 1.45, .9], .75, [.45, 2.4, -.9], [-.2, 2.0, -.9], [-.65, 0, -1.0], [.65, 0, -.2], { nod: .3 }),
  jolt: P([0, 1.95, .1], -.2, [.25, 1.9, -1.9], [-.25, 1.7, -1.7], [-.6, 0, -.3], [.6, 0, .4], { nod: .25 }),
  skid: P([0, 1.45, 1.05], .62, [.28, 1.15, -1.85], [-.22, .95, -1.65], [-.6, 0, -1.0], [.6, 0, -.7], { nod: -.45 }),
  tip: P([0, 2.0, -.4], -.55, FRONT_R, FRONT_L, [-.6, 0, .5], [.6, .7, 1.2], { nod: .4 }),
  fly: P([0, 2.3, 0], 0, [.45, 3.55, -.15], [-.45, 3.4, -.1], [-.7, .55, .6], [.7, .05, .2], { nod: .75 }),
  crouch: P([0, 1.0, .7], -.4, FRONT_R, FRONT_L, [-.6, .2, -.45], [.6, .2, .15], { nod: .45 }),
  // the drag: flat on the belly (belly), then up on one knee with the other foot sliding (scramble),
  // then hanging back on straight arms (hang) until the next wrench
  scramble: P([0, 1.1, .5], -.55, [.22, 1.9, -1.7], [-.22, 1.9, -1.7], [-.45, .22, 1.35], [.8, .22, -.55], { nod: .75 }),
  hang: P([0, 1.2, 1.1], .5, [.22, 1.0, -1.7], [-.22, 1.0, -1.7], [-1.25, .22, -.35], [1.3, .22, -.1], { nod: -.05 }),
  belly: P([0, 2.3, 0], 0, [.4, 3.55, -.1], [-.4, 3.4, -.1], [-.55, .2, .2], [.65, .5, .55], { nod: .95 }),
  sit: P([0, .6, .5], .65, [1.9, 2.2, -.5], [-1.9, 2.5, -.3], [-.75, 1.25, -1.6], [.75, 2.0, -1.2], { nod: -.35 }),
  float: P([0, 2.1, 0], .12, [1.9, 1.9, -.4], [-1.9, 1.9, -.4], [-.7, .2, -.2], [.7, .2, .3], { nod: .3 }),
  catchS: P([0, 2.05, 0], .12, [.75, 1.15, -1.45], [-.75, 1.15, -1.45], [-.65, .2, .1], [.65, .2, .1], { nod: -.12 }),
  catchL: P([0, 1.85, 0], .12, [1.15, 3.35, -.3], [-1.15, 3.35, -.3], [-.85, .2, .1], [.85, .2, .1], { nod: .1 }),
};
const copy = (p) => mixPose(p, p, 0);
const toPose = (a, name, k) => k <= 0 ? a : mixPose(a, POSE[name], clamp(k));
// both arms dead straight, pointing wherever the hands were heading
function straight(p) { for (const [h, k] of [['handR', 1], ['handL', -1]]) { const x = p[h][0] - k * 1.2, y = p[h][1] - 1.72, z = p[h][2], n = 1.97 / Math.hypot(x, y, z); p[h] = [k * 1.2 + x * n, 1.72 + y * n, z * n]; } return p; }
// puts the figure in that pose; hipY etc. turn the whole body round its hips
function place(p, at, pitch, yaw, roll) {
  const q = new T3.Quaternion().setFromEuler(new T3.Euler(p.lean, p.twist, p.side, 'YXZ')), hand = (h) => V(...h).applyQuaternion(q).add(V(...p.hip)).toArray();
  stand({ ...p, handR: hand(p.handR), handL: hand(p.handL) });
  me.rotation.set(pitch, yaw, roll, 'YXZ'); const c = V(0, 2.3, 0); me.position.copy(at).add(c).sub(c.clone().applyEuler(me.rotation)); me.updateMatrixWorld(true);
}

// ---------- state ----------
const S = { phase: '', T: 0, r: STAND, x: 0, y: DY, water: false, rOff: 0, xOff: 0, j1: spring(), j2: spring(), j3: spring(), head: spring(), bob: spring(), kick: spring(), kickX: spring(), jerkWas: 99, bumpWas: 99, dir: 1, lineWas: 1, strain: 0, heaveWas: 99, fight: 0, warn: 0, rest: 0, pull: 0, crank: 0, fx: 0, fr: DK + 90, landFrom: V(), rip: 0, flat: 0, scr: 0, airWas: 0, slapN: 0, camX: 0, skip: null, rideT: 0, hitAt: new Map(), lostAt: V() };
const hist = Array.from({ length: 48 }, () => ({ x: 0, z: 0, fx: 0, fz: 0, ok: false })); let histN = 0, histT = 0;
const cur = { rel: V(), relTo: V(), h: 50, anchor: V(), ready: false, fov: 60 };
const shot = { from: V(), to: V(), anchor: V(), hmin: 40, base: 50, rate: 6, cut: false, tilt: 0 };
const aim = (f, t, anchor, hmin, base, rate, cut = false) => { shot.from.copy(f); shot.to.copy(t); shot.anchor.copy(anchor); shot.hmin = hmin; shot.base = base; shot.rate = rate; shot.cut = cut; shot.tilt = 0; };

function enter(phase, game) {
  const was = S.phase; S.phase = phase;
  if (phase === 'idle' || phase === 'power') { if (was === 'land' || was === 'lost' || was === '' || S.water) { S.water = false; S.r = STAND; S.x = 0; S.y = DY; cur.ready = false; for (const h of hist) h.ok = false; S.hitAt.clear(); SPLASH = []; RING = []; for (const d of DROPS) d.a = d.l = 0; } }
  if (phase === 'reel') { S.skip = null; S.fx = game.fish.x; S.fr = game.fish.r; boom(game.fish.x, 0, -game.fish.r, 1.1); }
  if (phase === 'yank') { S.water = false; S.r0 = STAND; boom(game.fish.x, 0, -Math.max(game.fish.r, EDGE + 20), 2.4, 60); S.lineWas = 1; }
  if (phase === 'drag') { S.rOff = S.water ? S.r - game.me.r : 0; S.xOff = S.water ? S.x - game.me.x : 0; S.water = true; for (const s of [S.j1, S.j2, S.j3]) s.x = s.v = 0; S.jerkWas = 99; S.bumpWas = 99; S.rip = .2; S.flat = 1; S.scr = 0; S.airWas = 0; S.camX = S.x; }
  if (phase === 'land') { cur.ready = false; S.landFrom.set(S.x - 8, -2, -S.r - 6); boom(S.x - 8, 0, -S.r - 6, 2.6, 80); ripple(S.x - 8, -S.r - 6, 2, 13, 1.1); }
  if (phase === 'lost') { S.lostAt.set(S.fx, 0, -S.fr); if (game.why !== 'snap') boom(S.fx, 0, -S.fr, 1.8); S.fell = false; }
}

// ---------- one frame ----------
const out = V(), hold = V(), at = V(), grip = V(), way = V(), bobAt = V();
function drawStage(game, renderer, cam, dt) {
  dt = Math.min(.05, Math.max(0, dt || 0)); S.T += dt; const T = S.T;
  if (!renderer.shadowMap.enabled) { renderer.shadowMap.enabled = true; renderer.shadowMap.type = T3.PCFSoftShadowMap; }
  if (game.phase !== S.phase) enter(game.phase, game);
  const ph = S.phase, t = game.t, asp = cam.aspect || 2.16, fish = game.fish || { r: S.fr, x: 0, mood: 'rest' };
  const onWater = ph === 'yank' || ph === 'drag' || S.water;
  puffN = ringN = 0; for (const m of rings) m.visible = false; for (const f of Object.values(fishes)) f.mesh.visible = false;
  for (const k in POOL) for (const g of POOL[k]) g.visible = false; for (const h of seaU.holes.value) h.w = 0;
  for (const s of [halo2, ...sparkle]) s.visible = false; halo.visible = rays.visible = false; for (const s of stars) s.visible = false;
  seaU.t.value = T; seaU.fish.value.w = 0; seaU.lamp.value.w = 0; seaU.swirl.value = 0;

  let p = copy(POSE.wait), pitch = 0, yaw = 0, roll = 0, face = 'calm', showBoard = false, showRod = true, rodE = .7, rodPull = null, bend = .2, lineOn = false, sag = 0, lineRed = 0, lineWide = 1.5, shadeR = 0, shadeA = .9, bobOn = false, boardAt = null;
  const boardRot = [0, 0, 0];
  hold.set(S.fx, .1, -S.fr);

  if (ph === 'idle' || ph === 'power') {
    const pw = ph === 'power' ? game.power : 0;
    p = toPose(p, 'aim', ease(0, .55, pw) * (ph === 'power' ? ease(0, .15, t) : 0)); if (ph === 'idle') p.hip[1] += .03 * Math.sin(T * 2.4);
    rodE = mix(.75, 2.3, pw); bend = .12 + .12 * pw; rodPull = V(0, -.7, .7).normalize(); face = pw > .8 ? 'grit' : 'calm';
    S.r = STAND; S.x = 0; S.y = DY; bobOn = 'hang';
    const k = ease(0, 1, pw);
    aim(tmp.set(mix(5, 6.2, k), DY + 8, -STAND + mix(14, 15, k)), tmp2.set(-.5, DY + 1.9, -STAND - 14), V(0, DY, -STAND), 40, 52, 5);
  } else if (ph === 'fly' || ph === 'wait' || ph === 'bite' || ph === 'reel') {
    S.r = STAND; S.x = 0; S.y = DY;
    const LAND = game.LAND || DK + 120;
    if (ph === 'fly') {
      const u = clamp(t / Math.max(.3, game.flight || 1));
      p = copy(POSE.aim); p = mixPose(p, POSE.whip, ease(0, .18, t)); p = toPose(p, 'wait', ease(.35, .9, t)); rodE = mix(2.3, .2, ease(0, .2, t)); rodE = mix(rodE, .65, ease(.35, .9, t)); bend = .25; rodPull = V(0, -.6, -.8).normalize();
      bobOn = 'fly'; bobAt.set(0, mix(12, 0, u) + 26 * u * (1 - u), -mix(STAND + 8, LAND, 1 - Math.pow(1 - u, 1.25))); sag = 2.5 * u; lineOn = true; face = 'awe';
      if (u > .985 && every('plop' + Math.floor(game.clock / 5), 1e9, 1)) { boom(0, 0, -LAND, 1.8, 60); ripple(0, -LAND, 2, 10, 1.2); }
    } else if (ph === 'wait' || ph === 'bite') {
      bobOn = 'sea'; lineOn = true; sag = 3.5; rodE = .7; face = ph === 'bite' ? 'awe' : 'calm';
      const sink = ph === 'bite' ? ease(0, .1, t) * (1.6 + .5 * Math.sin(t * 30)) : 0;
      bobAt.set(ph === 'bite' ? .5 * Math.sin(t * 27) : 0, .35 + .16 * Math.sin(T * 2.6) - sink, -LAND);
      if (every('bobr', 1.1, T)) ripple(0, -LAND, 3, 11, 1.4, .7);
      // the shadow circles in closer and closer
      const near = ph === 'bite' ? 1 : ease(.3, 3, t), rad = ph === 'bite' ? 1 : mix(34, 14, near), a = T * .9;
      S.fx = Math.cos(a) * rad; S.fr = LAND + Math.sin(a) * rad * .8; shadeR = 6 * Math.max(1, (LAND - STAND) / 70) * (ph === 'bite' ? 1.15 : 1); shadeA = .9 * ease(0, 1.2, ph === 'wait' ? t : 9);
      if (ph === 'bite') { sag = .2; p = toPose(p, 'brace', ease(0, .15, t)); rodE = .55; bend = .6; if (every('bite' + Math.floor(game.clock), .35, t)) { boom(0, 0, -LAND, 5, 36); ripple(0, -LAND, 3, 28, .8, 1); } } else bend = .2;
    } else {
      // reel: the fish itself says what to do
      const M = fish.mood, f = S.fight = mix(S.fight, M === 'fight' ? 1 : 0, follow(12, dt)), w = S.warn = mix(S.warn, M === 'warn' ? 1 : 0, follow(10, dt));
      S.pull = mix(S.pull, game.pulling ? 1 : 0, follow(10, dt));
      const losing = dt > 0 && game.line < S.lineWas - 1e-5; S.lineWas = game.line; S.strain = mix(S.strain, losing ? 1 : 0, follow(losing ? 14 : 4, dt));
      if (game.heave < S.heaveWas && game.heave < .5) { const b = Math.max(1, (S.fr - STAND) / 70); S.skip = { x: S.fx, r: S.fr, t: 0, b, down: false }; boom(S.fx, 0, -S.fr, 1.5 * b * b, 46); ripple(S.fx, -S.fr, 2 * b, 16 * b, .8); } S.heaveWas = game.heave;
      const hv = game.heave < .7 ? ease(0, .09, game.heave) * (1 - ease(.3, .7, game.heave)) : 0;
      const big = Math.max(1.1, (S.fr - STAND) / 58), q = Math.sqrt(big); // far off, the fish and its water are drawn bigger to read
      const sway = big * (f * 6 * Math.sin(T * 4.6) + f * 2 * nz(T * 7, 3) + (1 - f) * 2.2 * Math.sin(T * .9));
      S.fx = mix(S.fx, fish.x, follow(6, dt)); S.fr = mix(S.fr, fish.r, follow(hv > .1 ? 12 : 6, dt));
      const sx = S.fx + sway + 1.6 * big * w * Math.sin(T * 47), sr = S.fr + (1 - f) * 1.5 * Math.sin(T * .7);
      shadeR = 6.5 * big * (1 + .24 * w * Math.sin(T * 31) + .18 * f * Math.sin(T * 17)); shadeA = .92;
      hold.set(sx, .1, -sr);
      if (M === 'rest' && every('rr', .9, T)) ripple(sx, -sr, 2 * big, 5 * big, 1.5, .55);
      if (w > .5) { // it shudders: bubbles boil up in a column and quick little rings run off it
        if (every('bub', .03, T)) for (let i = 0; i < 2; i++) drop(sx + rnd(3.5 * big), .1, -sr + rnd(3.5 * big), 0, (8 + rnd(4)) * q, 0, (.95 + rnd(.4)) * big, .5);
        if (every('wr', .12, T)) ripple(sx, -sr, 3 * big, 17 * big, .45, 1);
      }
      if (M === 'fight') {
        if (every('fs', .12, T)) boom(sx + rnd(4 * big), 0, -sr + rnd(3 * big), 1.6 * big * big, 30);
        if (every('fr', .18, T)) ripple(sx, -sr, 2 * big, 16 * big, .7, 1);
        for (let i = 0; i < 5; i++) drop(sx + rnd(5 * big), .2, -sr + rnd(4 * big), rnd(9 * q), (9 + rnd(6)) * q, rnd(9 * q), (.6 + rnd(.3)) * big, .8);
        seaU.holes.value[0].set(sx, -sr, 11 * big, .8 * f);
      }
      if (S.pull > .15 && f < .5) { // it ploughs towards the dock: a V of white water opening out behind it
        const A = [], B = [], C = [];
        for (let i = 0; i < 16; i++) { const u = i / 15, z = -(sr - 5 * big + 34 * big * u), x = 15 * big * u + .5, o = { w: (.8 + 2.4 * u) * big, a: (1 - u * .8) * S.pull * 1.3 }; A.push({ p: V(sx - x, .12, z), ...o }); B.push({ p: V(sx + x, .12, z), ...o }); C.push({ p: V(sx, .11, -(sr + 24 * big * u)), w: (1.5 - u) * big, a: (1 - u) * S.pull }); }
        wakeA.set(A); wakeB.set(B); wakeF.set(C); S.vee = true;
        if (every('pw', .05, T)) for (const k of [-1, 1]) drop(sx + k * 3 * big, .2, -sr + 4 * big, k * (6 + rnd(2)) * q, (7 + rnd(3)) * q, 3, (.5 + rnd(.2)) * big, .45);
      }
      // the player: easy, cranking, braced or hauling
      const c = S.pull; S.crank += dt * 11 * c;
      p = copy(POSE.wait); p = toPose(p, 'crank', Math.max(c, 1 - f) * .9); p = toPose(p, 'brace', Math.max(f, w * .6)); p = toPose(p, 'heave', hv);
      const pump = Math.sin(S.crank * .5) * c; // big round turns of the reel, the whole body pumping the rod
      if (c > .05) { p.handL = [p.handL[0] - .5 * c + 1.0 * Math.cos(S.crank) * c, p.handL[1] + 1.0 * Math.sin(S.crank) * c, p.handL[2]]; p.lean += .38 * pump; p.hip[1] += .22 * pump; p.hip[2] += .35 * pump; p.twist += .3 * pump; p.nod -= .2 * pump; }
      p.twist += .12 * f * Math.sin(T * 4.6); p.side -= .14 * f * Math.sin(T * 4.6); p.hip[2] += .25 * f * Math.max(0, S.strain); p.lean += .25 * f * S.strain + .06 * f * nz(T * 11, 1);
      face = f > .4 ? 'grit' : w > .4 ? 'uneasy' : hv > .2 ? 'grit' : 'calm';
      rodE = .55 + .45 * f + .6 * hv + .45 * pump + .15 * c; bend = .22 + .12 * c + .5 * f + .2 * S.strain + .3 * hv + .03 * w * Math.sin(T * 40);
      lineOn = true; sag = (1 - f) * (1 - c) * (1 - w) * 3.2 + .5 * w * Math.abs(Math.sin(T * 38)); lineRed = f * Math.max(S.strain, clamp((1 - game.line) * 1.4)); lineWide = 1.5 + 1.4 * lineRed;
    }
    // one shot from the dock behind: the fish a quarter of the way down, the player's feet clear of the bar,
    // and the lens only as wide as that needs, so both are as large as they can be
    const fz = ph === 'fly' ? -bobAt.z : ph === 'reel' ? S.fr : LAND, fx = ph === 'reel' ? S.fx : 0, port = clamp((1.2 - asp) / .7), D = fz - STAND;
    const fp = V(mix(6, 3, port), DY + mix(15, 10, clamp((D - 30) / 100)), -STAND + 22), deg = 180 / Math.PI;
    const low = Math.atan2(fp.y - (ph === 'fly' ? bobAt.y : .5), Math.hypot(fz + fp.z, fx - fp.x)) * deg, feet = Math.atan2(fp.y - DY, Math.hypot(22, fp.x)) * deg;
    const v = clamp((feet - low) / .55, mix(24, 46, port), ph === 'fly' ? 52 : 44), pit = Math.max(low + .25 * v, feet - .31 * v) / deg;
    const yw = .55 * Math.atan2(fx - fp.x, fz + fp.z) + .45 * Math.atan2(-fp.x, 22);
    const look = V(Math.sin(yw) * Math.cos(pit), -Math.sin(pit), -Math.cos(yw) * Math.cos(pit)).multiplyScalar(40).add(fp);
    aim(fp, look, V(0, DY, -STAND), 6, v, ph === 'fly' ? 3.5 : 2.5);
  } else if (ph === 'yank') {
    // taut, ripped forward, heels skidding, and then off the dock belly first
    const e = EDGE, r0 = STAND; face = t < .3 ? 'awe' : t < 1.0 ? 'grit' : 'awe';
    S.r = t < .22 ? r0 + .8 * ease(.05, .22, t) : t < 1.05 ? mix(r0 + .8, e - .3, Math.pow(clamp((t - .22) / .83), 1.35)) : t < 1.18 ? mix(e - .3, e + 1.5, (t - 1.05) / .13) : t < 1.62 ? mix(e + 1.5, e + 17, (t - 1.18) / .44) : e + 17 + 26 * (t - 1.62);
    S.x = .25 * nz(t * 9, 2) * ease(.3, .6, t);
    const u = clamp((t - 1.18) / .44);
    S.y = t < 1.1 ? DY : t < 1.62 ? mix(DY, -1.75, u * u) + 3.6 * Math.sin(Math.PI * u) : -1.55 + .45 * Math.abs(Math.sin((t - 1.62) * 9));
    p = copy(POSE.wait); p = toPose(p, 'jolt', ease(0, .14, t)); p = toPose(p, 'skid', ease(.2, .45, t)); p = toPose(p, 'tip', ease(.98, 1.14, t)); p = toPose(p, 'fly', ease(1.13, 1.3, t)); p = toPose(p, 'belly', ease(1.56, 1.64, t)); if (t > 1.3) straight(p);
    // the skid: heels judder, the body fights and loses
    const sk = ease(.3, .45, t) * (1 - ease(.95, 1.05, t));
    p.footL[1] += sk * Math.max(0, nz(t * 17, 4)) * .25; p.footR[1] += sk * Math.max(0, nz(t * 15, 5)) * .25; p.hip[1] += sk * .1 * nz(t * 19, 6); p.lean += sk * (.16 * nz(t * 6, 7) - .25 * ease(.7, 1.0, t)); p.nod += sk * .25 * nz(t * 8, 8);
    const kick = hump(1.15, 1.75, t); p.footL[1] += kick * .5 * Math.sin(t * 24); p.footR[1] -= kick * .4 * Math.sin(t * 24); p.footR[2] += kick * .4 * Math.sin(t * 19);
    pitch = -1.45 * ease(1.1, 1.45, t); roll = .12 * hump(1.15, 1.6, t);
    if (sk > .3) { if (every('sk', .04, T)) for (const k of [-.6, .6]) drop(S.x + k + rnd(.2), DY + .15, -S.r - .9, rnd(3), 4 + rnd(2), 7 + rnd(3), .2 + rnd(.08), .4); }
    if (t >= 1.6 && every('slap' + Math.floor(game.clock), 1e9, 1)) { boom(S.x, 0, -S.r - 2, 4.2, 110); boom(S.x, 0, -S.r + 1, 2.2, 60, .1); ripple(S.x, -S.r, 2, 15, 1); ripple(S.x, -S.r, 1, 11, 1.1); }
    if (t > 1.64) for (let i = 0; i < 4; i++) drop(S.x + rnd(1.5), .2, -S.r - 2.5 + rnd(1), rnd(9), 7 + rnd(4), 8 + rnd(5), .5 + rnd(.25), .6);
    if (t > 1.72) { showBoard = true; const up = ease(1.72, 2.0, t); boardAt = V(S.x + .8, mix(-2, 0, up) + 1.2 * hump(1.75, 2.05, t), -S.r - 1); boardRot[0] = .7 * (1 - up); boardRot[2] = .5 * (1 - up); if (every('bp' + Math.floor(game.clock), 1e9, 1)) boom(S.x, 0, -S.r, 1.4); }
    S.fx = mix(S.fx, fish.x, follow(5, dt)); S.fr = Math.max(fish.r, S.r + 22);
    hold.set(S.fx, .1, -S.fr); lineOn = true; sag = 0; lineWide = 2.4; rodE = t < 1.1 ? .5 - .2 * ease(.2, 1, t) : .25; bend = .6; shadeR = 6;
    S.water = t > 1.6;
    // side on, low, running with them
    const c = ease(1.55, 2.1, t), tall = clamp((1.2 - asp) / .7), look = V(S.x, Math.max(S.y, 0) + 2.6, -S.r - mix(3.5, .8, tall));
    aim(V(mix(19, 9, c), mix(DY + 8.5, 8, c), -S.r - mix(3, -13, c)), look, V(S.x, 0, -S.r), mix(38, 46, c), 42, t < .1 ? 8 : 9);
    fishWake(T, dt, S.fx, -S.fr, true);
  } else if (ph === 'drag') {
    showBoard = true;
    const m = game.me; S.rOff *= Math.exp(-dt * 1.3); S.xOff *= Math.exp(-dt * 2.5);
    S.r = m.r + S.rOff; S.x = m.x + S.xOff;
    const baseY = m.y, b = m.bump ?? 99, air = clamp(m.air || 0), a = air > 0 ? ease(0, .12, air) * (1 - ease(.86, 1, air)) : 0;
    // what rips them flat: a wrench, a hit, coming down from a jump, or just losing it again after too long
    S.rip += dt;
    if (m.jerk < S.jerkWas) { S.dir = Math.sign(m.jerkDir || 1); S.kick.v += 9; S.kickX.v += 7 * S.dir; S.head.v -= 5 * S.dir; S.rip = 0; }
    S.jerkWas = m.jerk;
    if (b < S.bumpWas && b < .3) { boom(S.x, 0, -S.r, 2.2, 60); S.kick.v += 12; S.rip = -.45; } S.bumpWas = b;
    if ((S.airWas > 0 && air === 0) || S.rip > 2.8) S.rip = 0; S.airWas = air;
    const rt = S.rip, flat = S.flat = mix(S.flat, rt >= 0 && rt < 1.4 ? 1 : 0, follow(14, dt)), scr = S.scr = mix(S.scr, rt >= 1.4 && rt < 2.2 ? 1 : 0, follow(10, dt));
    const env = m.jerk < .9 ? (m.jerk < .16 ? 1 : Math.exp(-(m.jerk - .16) * 4.2)) : 0, J1 = swingTo(S.j1, env * S.dir, 230, 17, dt), J2 = swingTo(S.j2, J1, 85, 10, dt), J3 = swingTo(S.j3, J2, 55, 9, dt);
    const up = hump(0, .5, b), stumble = nz(T * 5, 11), st2 = nz(T * 3.3, 12);
    S.warn = mix(S.warn, fish.mood === 'warn' ? 1 : 0, follow(9, dt)); const w = S.warn;
    // hanging back: one foot always slipping off, turn and turn about
    const swing = Math.sin(T * 6.3 + nz(T, 39)), hanging = (1 - flat) * (1 - scr) * (1 - a), beatF = T / .5, slip = hump(0, 1, beatF % 1), foot = Math.floor(beatF) % 2 ? 'footL' : 'footR';
    p = copy(POSE.hang);
    const flung = foot === 'footL' ? -1 : 1;
    p[foot][1] += 1.3 * slip; p[foot][2] += 1.5 * slip; p[foot][0] += 1.0 * flung * slip; p.side += .42 * swing; p.twist += .35 * swing; p.hip[0] -= .35 * swing;
    p.hip[0] += .3 * nz(T * 2.3, 13); p.hip[1] += .2 * st2; p.lean += .5 * nz(T * 3.1, 14) - .7 * slip * Math.max(0, stumble) - .2 * w; p.side += .16 * nz(T * 3.7, 15); p.nod += .25 * nz(T * 6.5, 16);
    // scrambling up: a knee on the board, the other foot skating about
    if (scr > .001) { const k = copy(POSE.scramble); k.footR[0] += .55 * Math.sin(T * 13); k.footR[2] += .5 * Math.sin(T * 9); k.footL[0] += .2 * Math.sin(T * 7); k.lean += .2 * nz(T * 7, 35); k.side += .22 * nz(T * 5, 36); k.hip[1] += .15 * nz(T * 9, 37); p = mixPose(p, k, clamp(scr)); }
    // flat: stretched out by the arms, legs trailing and kicking, chin up
    if (flat > .001) { const k = copy(POSE.belly), kick = Math.sin(T * 12); k.footL = [-1.05 - .35 * Math.max(0, kick), -.1, .1 + 1.5 * Math.max(0, kick)]; k.footR = [1.1 + .35 * Math.max(0, -kick), .05, .1 + 1.5 * Math.max(0, -kick)]; k.nod += .15 * w + .12 * stumble; k.side += .12 * nz(T * 4, 38); p = mixPose(p, k, clamp(flat)); }
    // jumps and hits throw them clear, still holding on
    if (a > 0) { p = toPose(p, 'fly', a); p.footL[1] += a * .5 * Math.sin(T * 13); p.footR[1] -= a * .4 * Math.sin(T * 13); }
    if (up > 0) { p = toPose(p, 'fly', up * .9); p.footL[1] += up * 1.3; p.footR[1] += up * .6; p.footL[2] += up * .5; }
    p.handR[0] += .9 * J1; p.handL[0] += .9 * J1; p.side -= .45 * J1 * (1 - flat); p.look += .5 * S.head.x; swingTo(S.head, 0, 60, 5, dt);
    straight(p);
    // skimming flat: it bounces over the chop and slaps down
    const gait = T / .5, bounce = Math.abs(Math.sin(gait * Math.PI));
    if (flat > .7 && Math.floor(gait) !== S.slapN) { S.slapN = Math.floor(gait); boom(S.x, 0, -S.r - 2.2, .9, 22); boom(S.x, 0, -S.r + 2.6, .7, 20); ripple(S.x, -S.r, 2, 9, .5, .7); }
    pitch = -1.42 * flat - .2 * scr * (1 - flat); pitch = mix(pitch, -1.0, a); pitch = mix(pitch, -.8, up);
    roll = -.2 * J2 * (1 - flat) + .25 * swing * hanging + .12 * flat * nz(T * 6, 24);
    yaw = -.38 * J1 - .2 * J2 + .6 * swing * hanging + .34 * flat * Math.sin(T * 5) + .08 * nz(T * 1.7, 25) - .12 * m.vx / 30;
    S.x += 1.1 * J2 - .8 * swing * hanging;
    const slope = (game.course.ramps || []).some((q) => S.r > q.base - 2 && S.r < q.top) ? 1 : 0;
    pitch += .32 * slope; S.y = baseY + (-1.5 + .75 * bounce) * flat * (1 - a) - .1 * scr + 2.6 * up + .9 * slope;
    const chop = Math.pow(Math.max(0, Math.sin(T * 9.5 + nz(T * 2, 9) * 2)), 3);
    boardAt = V(S.x + .9 * flat + .9 * J3 - .5 * J2 + .25 * nz(T * 2.1, 26), baseY + .35 * chop * (1 - flat) - .1 * flat + 1.0 * up - 1.2 * a, -S.r - 1.3 * flat);
    boardRot[0] = .15 * chop - .05 + .3 * up - .25 * a; boardRot[1] = -.75 * J3 + .5 * nz(T * 1.9, 27) + .45 * flat - .1 * m.vx / 30 + .5 * up; boardRot[2] = -.3 * J3 + .35 * swing * hanging + .2 * nz(T * 4.6, 28) * (1 + flat) + .5 * up * Math.sin(T * 12);
    face = w > .5 || up > .2 || m.jerk < .25 ? 'awe' : flat > .5 || a > 0 || scr > .5 ? 'grit' : (T * .7) % 2 < 1 ? 'uneasy' : 'grit';
    S.fx = mix(S.fx, fish.x, follow(8, dt)); S.fr = Math.max(fish.r, S.r + 24);
    hold.set(S.fx + (w ? .7 * Math.sin(T * 43) : 0), .1, -S.fr); lineOn = true; sag = 2.6 * w + .3 * w * Math.sin(T * 37); lineWide = 3 - 1.4 * w; shadeR = 3.4; shadeA = .42;
    rodE = mix(.34, .2, flat) + .05 * nz(T * 6, 30) + .12 * w; bend = .62 + .08 * nz(T * 9, 31) - .45 * w;
    // white water off the board and the trailing legs
    if (a < .2) for (let i = 0; i < 2; i++) { const sd = Math.random() < .5 ? -1 : 1, hard = 1 + 1.5 * Math.max(0, sd * -J3); drop(S.x + sd * 1.1, .15, -S.r + 1 + 1.8 * flat + rnd(1), sd * (4 + rnd(2)) * hard, (3.5 + rnd(2)) * hard, -m.v * .5, .24 + rnd(.1) + .1 * flat, .45); }
    fishWake(T, dt, S.fx, -S.fr, true, .5); playerWake(T, dt, air > 0 || up > .3);
    drop(S.fx + rnd(1.5), .2, -S.fr - 1, rnd(9), 6 + rnd(4), -m.v * .6, .35 + rnd(.15), .6);
    if (every('fb', .5, T)) boom(S.fx, 0, -S.fr - 3, .8, 14);
    course(game, T, dt);
    // right behind and high, so the lane runs straight up the screen and left is left; a little late
    swingTo(S.kick, 0, 110, 9, dt); swingTo(S.kickX, 0, 80, 9, dt);
    S.camX = mix(S.camX, S.x, follow(3.5, dt));
    const port = clamp((1.2 - asp) / .7), k = S.kick.x, cx = S.camX + 1 + S.kickX.x * .35, hi = Math.max(0, baseY + 2.6 * up - .5) * .85;
    aim(V(cx, 9.4 + hi + .25 * k * nz(T * 40, 32), -S.r + 15 + k * .9), V(cx, -1.9 + hi, -S.r - 18), V(S.camX, hi, -S.r), mix(20, 33, port), 39, 3.2);
  } else if (ph === 'land') {
    // the fish bursts out and comes to hand
    const big = game.show === 'orca' || game.show === 'golden-turtle', name = fishes[game.show] ? game.show : 'clownfish', wet = S.water;
    const slow = ease(0, .5, t); if (wet) { S.r += dt * 9 * (1 - slow); S.y = .15; showBoard = true; boardAt = V(S.x, .12 + .06 * Math.sin(T * 3), -S.r); } else { S.y = DY; }
    const got = ease(.55, .85, t), sit = t > .85 ? Math.exp(-(t - .85) * 7) * Math.sin((t - .85) * 22) : 0;
    p = copy(POSE.brace); p = toPose(p, big ? 'catchL' : 'catchS', ease(.2, .7, t)); p.hip[1] -= .5 * sit + (big ? .25 * got : -.05); if (!big) p.hip[1] += .18 * Math.abs(Math.sin(t * 7)) * ease(1.2, 1.5, t);
    face = t < .85 ? 'awe' : big && t < 1.5 ? 'grit' : 'calm'; showRod = false;
    at.set(S.x, S.y, -S.r);
    const f = fishes[name], size = { clownfish: .72, 'blue-tang': .68, orca: 1.75, 'golden-turtle': 2.0 }[name], hand = V(S.x, S.y + (big ? 8.1 - .4 * Math.abs(sit) : 3.25), -S.r - (big ? .4 : 2.0));
    const u = ease(.02, .85, t), q = S.landFrom.clone().lerp(hand, u); q.y += (big ? 11 : 9) * Math.sin(Math.PI * u) * (1 - u * .35);
    f.mesh.visible = true; f.mat.uniforms.glow.value = .16;
    f.put(q, Math.PI / 2 * (t < .85 ? 1 : 1 - .18 * Math.sin(t * 3)) + (1 - u) * 1.6, (1 - u) * -.7, (1 - u) * 4 + .12 * Math.sin(t * 9) * got, size * (.55 + .45 * ease(0, .5, t)), T, [T * 2.2, t < 1.4 ? 2 : 1], 0);
    for (let i = 0; i < 3 && t < .7; i++) drop(q.x + rnd(1), q.y + rnd(1), q.z + rnd(1), rnd(3), rnd(3), rnd(3), .3, .5);
    if (got > .5) { halo2.visible = true; halo2.position.copy(hand).add(V(0, 0, 2.5)); halo2.scale.setScalar((big ? 17 : 8) * ease(.8, 1.1, t)); halo2.material.opacity = .65;
      sparkle.forEach((s, i) => { const l = (t * 1.3 + rand(i)) % 1, a = rand(i * 3) * 6.28, d = (big ? 5.5 : 2.6) * (.5 + .6 * l); s.visible = true; s.position.set(hand.x + Math.cos(a) * d, hand.y + Math.sin(a) * d * .8, hand.z - 1.2); s.scale.setScalar((big ? 1.2 : .75) * Math.sin(l * Math.PI)); }); }
    // everything from the board to the top of the fish goes between 29% and 90% of the way down
    const tall = big ? 11.6 : 6.8, wide = big ? 12.6 : 5.5, tn = Math.tan(17 * Math.PI / 180), far = Math.max(tall / (.61 * 2 * tn), wide / (.9 * 2 * tn * asp)), mid = S.y + tall / 2 + .095 * 2 * far * tn;
    aim(V(S.x + far * .12, mid + far * .06, -S.r - far), V(S.x, mid, -S.r), V(S.x, 0, -S.r), 6, 34, 4);
  } else if (ph === 'lost') {
    const snap = game.why === 'snap', wet = S.water; face = 'awe'; showRod = true;
    S.fr += dt * 75; if (every('away', .05, T) && t < 1.7) { ripple(S.fx, -S.fr, 1.5, 7, .9, .6); drop(S.fx + rnd(1), .2, -S.fr, rnd(5), 9 + rnd(4), -20, .9, .7); }
    fishWake(T, dt, S.fx, -S.fr, false); shadeR = 6; shadeA = 1 - ease(.8, 1.8, t); hold.set(S.fx, .1, -S.fr);
    if (snap) {
      const k = ease(0, .35, t); p = copy(POSE.brace); p = toPose(p, 'sit', ease(.05, .4, t)); S.y = (wet ? .15 : DY) + 1.3 * hump(0, .4, t); S.r -= dt * 8 * (1 - k); rodE = mix(.8, 1.9, k); bend = .3 * Math.cos(t * 22) * Math.exp(-t * 3); rodPull = V(0, -.2, 1).normalize();
      if (t > .38 && !S.fell) { S.fell = true; if (wet) { boom(S.x, 0, -S.r, 2.6, 70); ripple(S.x, -S.r, 2, 12, 1); } else S.kick.v += 6; }
      if (wet) { showBoard = true; boardAt = V(S.x, .12, -S.r - 2.5 * ease(0, .8, t)); boardRot[1] = 1.2 * ease(0, 1, t); }
      // the line whips back over their head
      lineOn = 'whip';
    } else {
      const u = clamp(t / .55), base = wet ? .15 : DY, end = -2.45, drop0 = wet ? 4 : EDGE - STAND + 4;
      if (u < 1) { p = copy(POSE.tip); p = toPose(p, 'fly', ease(.1, .5, u)); pitch = -u * u * 3.4; S.y = mix(base, end, u * u) + 4 * Math.sin(Math.PI * u); S.r = (wet ? S.lostAt.x * 0 + S.r + dt * 14 : STAND + drop0 * u); }
      else { p = copy(POSE.float); const rise = ease(.75, 1.15, t); S.y = mix(-7, end, rise) + .18 * Math.sin(T * 3); face = 'awe'; p.look = .25 * Math.sin(t * 2.4); if (t > .75 && !S.up) { S.up = true; boom(S.x, 0, -S.r, 1.2, 30); } if (every('fl', .5, T)) ripple(S.x, -S.r, 1.6, 4, 1.1, .8); }
      if (t > .55 && !S.fell) { S.fell = true; S.up = false; boom(S.x, 0, -S.r, 3.6, 100); ripple(S.x, -S.r, 2, 13, 1.1); }
      if (wet) { showBoard = true; boardAt = V(S.x + 3 * ease(0, .8, t), .12 + 2 * hump(0, .7, t), -S.r + 3); boardRot[1] = 2 * ease(0, 1, t); boardRot[2] = 6.28 * ease(0, .7, t); }
      showRod = t < .4; rodE = .2; bend = .4;
    }
    const c = ease(0, .8, t);
    aim(V(S.x + mix(19, 18, c), DY + mix(5, 8, c), -S.r + mix(3, 5, c)), V(S.x - 1, (snap ? (wet ? 1.5 : DY + 2) : 1), -S.r - mix(4, 6, c)), V(S.x, 0, -S.r), 46, 42, 3);
  }

  // ---------- the player, board, rod and line ----------
  at.set(S.x, S.y, -S.r); mood(face); me.visible = true; place(p, at, pitch, yaw, roll);
  board.visible = showBoard; if (showBoard) { board.position.copy(boardAt); board.rotation.set(boardRot[0], boardRot[1], boardRot[2], 'YXZ'); }
  grip.copy(body.palmR).lerp(body.palmL, .5).applyMatrix4(me.matrixWorld);
  out.copy(hold).sub(grip).setY(0).normalize(); if (ph === 'idle' || ph === 'power') out.set(0, 0, -1);
  way.copy(out).multiplyScalar(Math.cos(rodE)).setY(Math.sin(rodE)).normalize();
  // the camera, smoothed round whatever it follows
  const port = shot.hmin * Math.PI / 180, vf = Math.min(96, Math.max(shot.base, 2 * Math.atan(Math.tan(port / 2) / asp) * 57.3));
  if (!cur.ready) { cur.ready = true; cur.rel.copy(shot.from).sub(shot.anchor); cur.relTo.copy(shot.to).sub(shot.anchor); cur.fov = vf; cur.tilt = 0; }
  const k = shot.cut ? 1 : follow(shot.rate, dt);
  cur.rel.lerp(tmp.copy(shot.from).sub(shot.anchor), k); cur.relTo.lerp(tmp.copy(shot.to).sub(shot.anchor), k); cur.fov = mix(cur.fov, vf, k); cur.anchor.copy(shot.anchor);
  from.copy(cur.anchor).add(cur.rel); to.copy(cur.anchor).add(cur.relTo); from.y = Math.max(from.y, 2.2);
  cam.position.copy(from); cam.up.set(0, 1, 0); cam.lookAt(to); cam.rotateZ(shot.tilt); cam.fov = cur.fov; cam.near = .3; cam.far = 5200; cam.updateProjectionMatrix(); cam.updateMatrixWorld();

  rod.forEach((m) => { m.visible = showRod; }); reel.visible = reelCap.visible = showRod;
  const pull = rodPull || tmp.copy(hold).sub(grip).normalize();
  const tip = showRod ? drawRod(grip, way, pull, clamp(bend, -1, 1)) : grip;

  // bobber
  bobber.visible = !!bobOn; line.mesh.visible = false; fishLine2.mesh.visible = false;
  const lineC = line.mesh.material.uniforms.c.value.set('#ffffff');
  if (bobOn === 'hang') { bobber.position.copy(tip).add(V(.15 * Math.sin(T * 3), -1.2, .3)); bobber.scale.setScalar(.42); bobber.rotation.set(0, 0, 0); drawLine(tip, bobber.position, 0, from); }
  else if (bobOn) {
    bobber.position.copy(bobAt); bobber.scale.setScalar(Math.max(.8, bobAt.distanceTo(from) * .016)); bobber.rotation.set(ph === 'fly' ? T * 9 : .15 * Math.sin(T * 2), 0, ph === 'fly' ? T * 4 : .15 * Math.sin(T * 1.7));
    drawLine(tip, tmp.copy(bobAt).setY(bobAt.y + .8), sag, from, 1.4);
  } else if (lineOn === 'whip' && t < 1.1) {
    const u = clamp(t / .7), end = tmp.set(S.x + 3 * Math.sin(t * 14) * (1 - u), mix(.2, 9, ease(0, .25, t)) - 8 * ease(.35, 1.1, t), -S.r + mix(-30, 9, ease(0, .4, t)));
    const pts = []; for (let i = 0; i <= 11; i++) { const v = i / 11, q = tip.clone().lerp(end, v); q.y += 2.5 * Math.sin(v * 9 - t * 25) * v * (1 - u); q.x += 2 * Math.cos(v * 7 - t * 19) * v * (1 - u); q.y = Math.max(q.y, .1); pts.push({ p: q, w: Math.max(.05, q.distanceTo(from) * .0016), a: 1 }); }
    fishLine2.set(pts, from);
  } else if (lineOn) {
    if (lineRed > .01) lineC.lerp(RED, lineRed);
    const end = tmp.copy(hold); end.x += lineRed * .9 * Math.sin(T * 71);
    const shake = ph === 'reel' ? Math.max(S.warn, lineRed) : 0;
    if (shake < .1) drawLine(tip, end, sag, from, lineWide); else {
      const pts = [], far = tip.distanceTo(end); for (let i = 0; i <= 32; i++) { const u = i / 32, q = tip.clone().lerp(end, u), a = shake * far * .014 * Math.sin(Math.PI * u) * Math.sin(u * 22 - T * 55); q.x += a; q.y = Math.max(.1, q.y - sag * 4 * u * (1 - u) + a * .5); pts.push({ p: q, w: Math.max(.035, q.distanceTo(from) * .0011) * lineWide, a: .95 }); }
      line.set(pts, from);
    }
    if (lineRed > .4) for (let i = 0; i < 3; i++) { const v = Math.random() * .8, q = tmp2.copy(tip).lerp(end, v); drop(q.x, q.y - sag * 4 * v * (1 - v), q.z, rnd(10), 2 + rnd(6), rnd(4), .22 + rnd(.1), .3); }
  }
  // the skip after a perfect pull: the dark shape jumps out of the water towards the dock
  skip.visible = false;
  if (ph === 'reel' && S.skip) { const k = S.skip, u = (k.t += dt) / .6, q = Math.sqrt(k.b), r = k.r - 22 * q * clamp(u); if (u < 1) { skip.visible = true; skip.position.set(k.x, 4.2 * q * Math.sin(Math.PI * u), -r); skip.rotation.set(mix(.8, -.8, u), 0, .25 * Math.sin(u * 9)); skip.scale.set(1.7 * k.b, 1.1 * k.b, 3.4 * k.b); for (let i = 0; i < 2; i++) drop(k.x + rnd(2 * k.b), skip.position.y - k.b, -r - 3, rnd(5), rnd(4), 6, .4 * k.b, .45); } else if (!k.down) { k.down = true; boom(k.x, 0, -r, 2 * k.b * k.b, 60); ripple(k.x, -r, 2 * k.b, 15 * k.b, .8); } else if (u > 2) S.skip = null; }
  // the unknown fish: a round dark shadow
  shade.visible = shadeR > 0; shade.material.map = ph === 'drag' || ph === 'yank' ? shadeSoft : shadeHard; if (shadeR > 0) { shade.position.set(hold.x, .35, hold.z); if (ph === 'wait' || ph === 'bite') shade.position.set(S.fx, .35, -S.fr); const sq = 1 + .06 * Math.sin(T * 5.3); shade.scale.set(shadeR * sq, 1, shadeR * (ph === 'drag' ? 2.8 : ph === 'wait' || ph === 'bite' || ph === 'reel' ? 1.7 : 1.25) / sq); if (ph === 'drag') shade.position.z += 3; shade.material.opacity = shadeA; }

  // effects
  SPLASH = SPLASH.filter((s) => (s.a += dt) < 1.7); for (const s of SPLASH) if (s.a >= 0) splash(s.p, s.a, s.big, s.seed, s.n);
  RING = RING.filter((r) => (r.a += dt) < r.life); for (const r of RING) ring(r.p, r.r0 + r.a * r.grow, r.op * (1 - r.a / r.life));
  drops(dt);
  for (let i = puffN; i < PUFFS; i++) { pm.makeScale(0, 0, 0); puffs.setMatrixAt(i, pm); } puffs.count = Math.max(1, puffN); puffs.instanceMatrix.needsUpdate = true;
  if (ph !== 'yank' && ph !== 'drag' && ph !== 'lost' && !S.vee) wakeA.mesh.visible = wakeB.mesh.visible = wakeF.mesh.visible = bobTrail.mesh.visible = false;
  if (ph !== 'drag') for (const q of ramps) q.g.visible = false;
  if (ph !== 'drag') { coins.count = coinInk.count = 0; if (ph !== 'lost' && !S.vee) wakeA.mesh.visible = wakeB.mesh.visible = false; }
  S.vee = false;
  dome.visible = shafts.visible = water.visible = false; under.intensity = 0;

  // only what can be seen
  const home = S.r < DK + 260;
  for (const g of ['Hub', 'Next', 'Plot2', 'Reef']) if (groups[g]) groups[g].visible = home;
  if (groups.Lanes) { groups.Lanes.visible = ph === 'drag' || (ph === 'land' && S.water) || (ph === 'lost' && S.water); groups.Lanes.position.y = 0; }
  sky.position.set(from.x, 0, from.z); clouds.position.set(from.x * .8, 0, from.z * .8); clouds.rotation.y = .16 + T * .003; sea.position.set(from.x, 0, from.z);
  const focus = me.position; sun.target.position.copy(focus); sun.position.copy(focus).addScaledVector(sunWay, 130); seaShade.position.set(focus.x, .04, focus.z);
  renderer.setClearColor('#bfe6f7', 1); renderer.render(scene, cam);
}
const RED = new T3.Color('#ff2a18');

// ---------- wakes ----------
function sample(T, dt, fx, fz) { histT += dt; if (histT < .035) return; histT = 0; const h = hist[histN++ % hist.length]; h.x = S.x; h.z = -S.r; h.fx = fx; h.fz = fz; h.ok = true; }
const back = (i) => hist[(histN - 1 - i + hist.length * 1000) % hist.length];
// the fish ploughs ahead: white water trailing back from it
function fishWake(T, dt, fx, fz, on, wide = 1) {
  sample(T, dt, fx, fz);
  const G = [{ p: V(fx, .11, fz - 1), w: .4, a: 1 }];
  for (let i = 1; i < 36 && i < histN; i++) { const h = back(i); if (!h.ok) break; const a = i * .037; G.push({ p: V(h.fx, .1, h.fz), w: (.9 + a * 4.2) * wide, a: clamp(1.3 - a) * (on ? 1 : .9) }); }
  wakeF.set(G);
}
function playerWake(T, dt, off) {
  const A = [], B = [];
  for (let i = 0; i < 40 && i < histN; i++) { const h = back(i); if (!h.ok) break; const a = i * .037, x = i ? h.x : S.x, z = (i ? h.z : -S.r) + 2.4, al = clamp(1.2 - a) * (off && i < 4 ? 0 : 1); A.push({ p: V(x - .5 - a * 3.6, .1, z), w: .45 + a * 1.3, a: al }); B.push({ p: V(x + .5 + a * 3.6, .1, z), w: .45 + a * 1.3, a: al }); }
  wakeA.set(A); wakeB.set(B);
}

// ---------- the course: what stands in the way, and coins ----------
const M4 = new T3.Matrix4(), Q4 = new T3.Quaternion(), S3 = V(), CP = V();
const sideAt = (o, t) => o.x + (o.drift ? o.drift * Math.sin(t * o.pace + o.ph) : 0);
function course(game, T, dt) {
  const C = game.course, r = S.r, t = game.ride ?? T, used = {}; let holes = 0, shown = 0; if (!C) return;
  const Q = (C.ramps || []).filter((q) => q.r > r - 30 && q.r < r + 300);
  ramps.forEach((m, i) => { const q = Q[i]; m.g.visible = !!q; if (q) { m.g.position.set(q.x, m.y, -q.r); m.g.scale.setScalar(m.k * q.s); } });
  for (const o of C.blocks || []) {
    if (o.r < r - 7 || o.r > r + 260 || !POOL[o.kind]) continue;
    const g = POOL[o.kind][used[o.kind] || 0]; if (!g) continue; used[o.kind] = (used[o.kind] || 0) + 1;
    let since = -1; if (o.hit != null) { if (!S.hitAt.has(o)) { S.hitAt.set(o, T); boom(sideAt(o, t), 0, -o.r, 2.2, 50); } since = T - S.hitAt.get(o); }
    if ((o.kind === 'barrel' || o.kind === 'crates') && since > .02) continue;
    const x = sideAt(o, t), up = 1 - ease(200, 260, o.r - r);
    g.visible = true; g.position.set(x, SINK[o.kind] + (BOB[o.kind] || 0) * Math.sin(t * 3 + o.ph) - 9 * (1 - up), -o.r); const sway = BOB[o.kind] ? .10 * Math.sin(t * 2.2 + o.ph) : 0; g.rotation.set(sway, o.r % 6.28, sway * 1.3);
    if (o.r < r - 2) g.position.y -= (r - 2 - o.r) * 2.5;
    if (since > 0) g.position.y -= since * 22; // whatever was hit goes under, out of the way of the picture
    if (o.kind === 'rope') g.rotation.set(0, 0, 0);
    if (o.kind === 'boat') g.rotation.set(sway, Math.PI / 2 + .35 * Math.sin(t * .5 + o.ph), .13 * Math.sin(t * 1.9 + o.ph));
    if (o.kind === 'shark') { g.rotation.set(0, Math.cos(t * o.pace + o.ph) > 0 ? -Math.PI / 2 : Math.PI / 2, 0); if (every('sh' + o.r, .06, T)) drop(x, .1, -o.r + rnd(.6), rnd(2), 3, rnd(2), .22, .4); }
    if (o.kind === 'whirl') { g.visible = false; if (holes < 3) seaU.holes.value[holes++].set(x, -o.r, 9.5, up); }
    if (o.kind === 'tentacle') { const near = o.r - r, rise = ease(85, 55, near); g.visible = rise > 0; g.position.y = mix(-13, SINK.tentacle, rise); g.rotation.set(.16 * Math.sin(t * 2.6 + o.ph), o.ph, .2 * Math.sin(t * 2.1 + o.ph)); if (near < 130 && near > 40 && every('tn' + o.r, .2, T)) ripple(x, -o.r, 1, 6, .7, .8); }
    if (o.r - r < 110 && !['whirl', 'rope', 'tentacle', 'shark'].includes(o.kind)) { const a = (t * .7 + o.r) % 1; ring(CP.set(x, 0, -o.r), (o.half || 3) * (1 + a * .55), .5 * (1 - a) * up); }
  }
  for (const c of C.coins || []) {
    if (c.r < r - 12 || c.r > r + 220 || shown > 89) continue;
    let s = 1; CP.set(c.x, c.y, -c.r);
    if (c.hit != null) { if (!S.hitAt.has(c)) S.hitAt.set(c, T); const h = (T - S.hitAt.get(c)) / .22; if (h >= 1) continue; s = 1 - h; CP.lerp(tmp2.set(S.x, S.y + 3, -S.r), h); }
    Q4.setFromAxisAngle(UP, T * 3.2 + (c.i || 0) * .45); CP.y += Math.sin(T * 3 + (c.i || 0)) * .18; M4.compose(CP, Q4, S3.setScalar(s)); coins.setMatrixAt(shown, M4); coinInk.setMatrixAt(shown++, M4);
  }
  coins.count = coinInk.count = shown; coins.instanceMatrix.needsUpdate = coinInk.instanceMatrix.needsUpdate = true;
}
function headAt(cam) { const v = body.head.getWorldPosition(V()).add(V(0, .9, 0)).project(cam); return { x: (v.x + 1) / 2, y: (1 - v.y) / 2 }; }
return { buildStage, drawStage, headAt };
})();
