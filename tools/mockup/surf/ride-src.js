// The surfing demo for the design board: ride along the wall of one endless wave.
const RD = { step: 1 / 60, h: 24, speed: 46, home: -15, tubeQ: 21, low: 14.7, high: 11.1 };
class SurfSim {
  constructor(seed = 1) { this.reset(seed); }
  reset(seed) { this.seed = seed; this.t = 0; this.r = 0; this.s = .55; this.v = 0; this.lean = 0; this.pull = 0; this.tube = 0; this.best = 0; this.last = 0; this.coins = 0; this.air = null; this.fall = -9; this.next = 7; this.phase = 'open'; this.n = 0; this.taken = {}; this.say = null; this.pop = []; this.hist = []; }
 
  coinAt(i) { const g = Math.floor(i / 8); return { r: 60 + i * 9 + g * 46, s: .50 + .34 * Math.sin(g * 2.4 + (i % 8) * .33 + this.seed) }; }
  get inTube() { return this.pull > 24 && this.s > .24 && !this.air && this.t - this.fall > 1.2; }
  step(input, auto) {
    const d = RD.step; this.t += d; const t = this.t; let steer = input.steer;
    if (auto) { let want = .55; if (this.pull > 5 || this.phase === 'warn') want = .42 + .10 * Math.sin(t * 1.3); else { for (let i = 0; i < 4000; i++) { const c = this.coinAt(i); if (c.r > this.r + 6) { want = c.r < this.r + 60 ? c.s : .6; break; } } if (this.phase === 'open' && this.next - t < 3.4 && this.next - t > 1.4 ) { want = 1.1; } } steer = this.s < want - .05 ? -1 : this.s > want + .05 ? 1 : 0; }
    const down = t - this.fall < 1.2, sp = RD.speed * (down ? .55 : 1); this.r += sp * d;
    // left climbs the wall, right drops down it
    if (this.air) {
      const a = this.air; a.t += d; a.y += a.vy * d; a.vy -= 46 * d; a.x += a.vx * d; this.lean += (0 - this.lean) * .1;
      if (a.t >= a.T) { this.s = a.to; this.v = .5; this.air = null; if (a.big) { this.coins += 25; this.pop.push({ t, n: 25, text: 'Big air!' }); } this.landed = t; }
    } else {
      this.v += ((down ? 0 : -steer * 1.15) - this.v) * Math.min(1, d * 7); this.v -= .12 * d * (steer ? 0 : 1); this.s += this.v * d; this.steer = steer; this.lean += (steer - this.lean) * Math.min(1, d * 9);
      if (this.s < .02) { this.s = .02; this.v = Math.max(0, this.v); }
      const lip = this.s; if (this.s > .97) this.s = .97;
      if (lip > .93 && this.v > .3 && !down && this.pull < 4) this.air = { t: 0, T: 1.35, y: 0, vy: 31, x: 0, vx: 5, from: this.s, to: .55, big: true };
    }
    // every so often the lip races ahead over the rider
    if (this.phase === 'open' && t > this.next && !this.air) { this.phase = 'warn'; this.at = t; }
    if (this.phase === 'warn' && t - this.at > 1.3) { this.phase = 'tube'; this.at = t; }
    if (this.phase === 'tube' && t - this.at > 6.4) { this.phase = 'open'; this.next = t + 9; this.n++; this.last = this.tube; this.best = Math.max(this.best, this.tube); if (this.tube > 1) { const n = Math.round(this.tube * 10); this.coins += n; this.pop.push({ t, n, text: 'Out of the tube!' }); } this.tube = 0; }
    const goal = this.phase === 'tube' ? RD.tubeQ - RD.home : 0; this.pull += (goal - this.pull) * Math.min(1, d * (goal ? 1.7 : 1.5));
    if (this.inTube) this.tube += d;
    if (this.phase === 'tube' && this.pull > 20 && this.pull < 33 && this.s < .16 && !down && !this.hitN) { this.fall = t; this.hitN = 1; } if (this.phase === 'open') this.hitN = 0;
    for (let i = this.ci || 0; i < 9e3; i++) { const c = this.coinAt(i); if (c.r > this.r + 3) { this.ci = Math.max(0, i - 8); break; } if (Math.abs(c.r - this.r) < 2.4 && !this.taken[i] && !(this.air && this.air.y > 6) && Math.abs(c.s - this.s) < .17) { this.taken[i] = t; this.coins++; } }
    this.hist.push([this.r, this.s, this.air ? 0 : 1]); if (this.hist.length > 200) this.hist.shift();
  }
}
/*END SIM*/
/*VIEW*/
const from = V(), to = V();
function startSurf(root) {
  const reduce = !!(window.matchMedia && matchMedia('(prefers-reduced-motion: reduce)').matches);
  const style = document.createElement('style'); style.textContent = SURF_CSS; const el = document.createElement('div'); el.className = 'brs'; el.innerHTML = SURF_HTML; root.append(style, el);
  const q = (s) => el.querySelector(s), canvas = q('canvas'), R = new T3.WebGLRenderer({ canvas, antialias: true, preserveDrawingBuffer: true }); R.setPixelRatio(Math.min(1.5, window.devicePixelRatio || 1)); R.shadowMap.enabled = true;
  const cam = new T3.PerspectiveCamera(64, 16 / 9, .3, 4200), wave = new Wave({ h: RD.h }), track = new Track('#12dcff', 110), foamWake = new Strip(70, foamMat, 2), sim = new SurfSim(3);
  for (const o of [bobber, line.mesh, still, night, dome, shafts, bobTrail.mesh, wakeA.mesh, wakeB.mesh, wakeF.mesh, water, halo, rays]) o.visible = false; wave.u.fogC.value.set('#a9dcf5');
  // the board glows in the air
  const glowMat = new T3.MeshBasicMaterial({ color: '#4ff0ff', transparent: true, opacity: 0, side: T3.BackSide, depthWrite: false }), shell = new T3.Mesh(board.children[0].geometry, glowMat); shell.scale.set(1.45, 3.4, 1.1); shell.position.y = -.25; board.add(shell);
  // the hooked fish: only a soft dark shape under the wall, so it never tells which fish it is
  const FN = 10, fishGeo = new T3.PlaneGeometry(1, 1, FN, FN), fishShade = new T3.Mesh(fishGeo, new T3.MeshBasicMaterial({ map: paint(128, 128, (g) => { const c = g.createRadialGradient(64, 64, 4, 64, 64, 62); c.addColorStop(0, 'rgba(4,20,58,.86)'); c.addColorStop(.62, 'rgba(4,20,58,.74)'); c.addColorStop(1, 'rgba(4,20,58,0)'); g.fillStyle = c; g.fillRect(0, 0, 128, 128); }), transparent: true, depthWrite: false, side: T3.DoubleSide })); fishShade.frustumCulled = false; fishShade.renderOrder = 3; scene.add(fishShade);
  let lineEnds = null;
  const fishAt = (t) => ({ ahead: 30 + 3.5 * Math.sin(t * .9) + 1.5 * Math.sin(t * 2.3), s: clamp(.62 + .13 * Math.sin(t * 1.15 + .6) + .06 * Math.sin(t * 2.7), .16, .86) });
  const kOf = (s) => mix(RD.low, RD.high, s), POSES = {
    ride: { hip: [.05, 1.62, .15], lean: -.18, side: 0, twist: .72, look: 0, nod: .05, handR: [.75, 2.75, -1.75], handL: [-1.75, 3.2, .5], footL: [-.1, .22, 1.05], footR: [.1, .22, -.95], toes: .9 },
    tuck: { hip: [.05, 1.15, .2], lean: -.42, side: 0, twist: .7, look: 0, nod: .25, handR: [.7, 2.15, -1.75], handL: [-2.1, 2.5, .3], footL: [-.1, .22, 1.05], footR: [.1, .22, -.95], toes: .9 },
    grab: { hip: [.05, 1.32, .05], lean: -.35, side: 0, twist: .7, look: .1, nod: .15, handR: [.9, 3.0, -1.6], handL: [-.75, .5, -.35], footL: [-.1, .22, 1.05], footR: [.1, .22, -.95], toes: .9 },
    fall: { hip: [0, 1.5, .1], lean: .35, side: .2, twist: .2, look: 0, nod: .4, handR: [1.2, 3.3, -1.5], handL: [-2.0, 4.4, .1], footL: [-.5, .4, .7], footR: [.6, .3, -.5], toes: .4 } };
  let pose = POSES.ride, camP = null, camT = null, W = 0, H = 0, alive = true, manual = false, auto = false, raf = 0;
  const fit = () => { const w = root.clientWidth || 1600, h = root.clientHeight || 900; if (w === W && h === H) return; W = w; H = h; R.setSize(w, h, false); cam.aspect = w / h; cam.updateProjectionMatrix(); const k = Math.max(h / 900, .42); q('.hud').style.cssText = `width:${w / k}px;height:${h / k}px;transform:scale(${k})`; };
  const ro = new ResizeObserver(() => { fit(); if (!manual) draw(); }); ro.observe(root);
  const at = (z, s) => wave.surf(z, kOf(s)), txt = (n, v) => { if (n.textContent !== v) n.textContent = v; };
  // other cameras, for the film: from the open sea, from ahead looking back into the wave, and low beside the rider
  let shot = null, film = false; const SHOTS = {
    sea: (P, z, t, w) => [V(70 - 3 * Math.sin(t * .4), 15, z - 34), V(2, 9, z + 2), 52],
    ahead: (P, z, t, w) => [V(P.x * .5 + 9, P.y * .5 + 5.5, z - 21), V(P.x * .8 + 1, P.y * .8 + 2.5, z + 12), 64],
    low: (P, z, t, w) => [V(P.x + 21, 5.5, z - 9), V(P.x + 1, P.y + 3.5, z + 4), 56],
    air: (P, z, t, w) => [V(46, 15, z - 20), V(1, 16, z - 9), 60],
  };
  function draw() {
    const t = sim.t, z = -sim.r, down = t - sim.fall, A = sim.air; puffN = 0; ringN = 0; rings.forEach((r) => { r.visible = false; });
    wave.set(0, z - RD.home - sim.pull, t); seaU.t.value = t;
    const b = at(z, A ? mix(A.from, A.to, ease(0, 1, A.t / A.T)) : sim.s), n = b.n, P = b.p.clone(), fwd = V(0, 0, -1);
    if (A) { P.y += A.y * (A.big ? 1 : .9); P.x += (A.big ? 13 : 0) * Math.sin(Math.PI * Math.pow(A.t / A.T, .8)); const land = 1 - ease(.8, 1, A.t / A.T); n.lerp(V(0, 1, 0), .8 * land * ease(0, .25, A.t / A.T)).normalize(); }
    const x = n.clone().cross(fwd).negate().normalize(), zz = x.clone().cross(n), m = new T3.Matrix4().makeBasis(x, n, zz), Q = new T3.Quaternion().setFromRotationMatrix(m);
    const head = sim.lean * -.42 + clamp(sim.v, -1, 1) * -.0, spin = A && A.big ? ease(.08, .82, A.t / A.T) * Math.PI * 2 : 0, wipe = down < 1.2 ? Math.sin(down * 14) * .5 * (1 - down / 1.2) : 0;
    Q.multiply(new T3.Quaternion().setFromEuler(new T3.Euler(A ? .28 * Math.cos(A.t / A.T * 3) : .05, head + spin, -sim.lean * .22 + wipe, 'YXZ')));
    me.visible = board.visible = true; me.position.copy(P).addScaledVector(n, .18 + (A ? 0 : .05 * Math.sin(t * 9))); me.quaternion.copy(Q); board.position.copy(me.position); board.quaternion.copy(Q);
    const goal = down < 1.2 ? POSES.fall : A ? POSES.grab : sim.pull > 12 ? POSES.tuck : POSES.ride; pose = mixPose(pose, goal, manual && !film ? 1 : film ? .3 : .16); stand({ ...pose, hip: [pose.hip[0], pose.hip[1] + .05 * Math.sin(t * 5), pose.hip[2]], side: pose.side + sim.lean * .16 }); mood(down < 1.2 ? 'uneasy' : A ? 'awe' : 'calm');
    glowMat.opacity = .10 + (A ? .5 : 0) + (sim.inTube ? .25 : 0);
    // the fish drags the rider: rod, line, the dark shape and the water it pushes up
    { const f = fishAt(t), zf = z - f.ahead, c = at(zf, f.s), px = fishGeo.attributes.position, half = 6.2, ds = .05 * half / Math.max(.05, at(zf, f.s + .05).p.distanceTo(c.p)), beat = .5 * Math.sin(t * 8);
      for (let i = 0; i <= FN; i++) for (let j = 0; j <= FN; j++) { const u = j / FN * 2 - 1, v = i / FN * 2 - 1, o = at(zf + u * half * 1.2, clamp(f.s + v * ds + ds * .12 * beat * u, 0, 1.06)), k = i * (FN + 1) + j; px.setXYZ(k, o.p.x + o.n.x * .3, o.p.y + o.n.y * .3, o.p.z + o.n.z * .3); } px.needsUpdate = true;
      const hold = c.p.clone().addScaledVector(c.n, .3); me.updateMatrixWorld(true); const hand = me.localToWorld(V(pose.handR[0], pose.handR[1], pose.handR[2])), pull = hold.clone().sub(hand).normalize(), way = pull.clone().addScaledVector(n, .55).addScaledVector(UP, .35).normalize(), tip = drawRod(hand, way, pull, .75, 5.6);
      lineEnds = [tip, hold];
      for (let i = 0; i < 60; i++) { const l = .4 + .35 * rand(i + 90), a = (t / l + rand(i * 5)) % 1, k = Math.floor(t / l + rand(i * 5)), g = (e) => rand(i * 4.1 + k * 6.3 + e), sd = g(1) < .5 ? -1 : 1, q = c.p.clone().addScaledVector(c.down, sd * (2.2 + 5.5 * a)).addScaledVector(c.n, .3 + 5 * a * (1 - a) * g(2) * 2); q.z += -4.6 + 14 * a; puff(q.x, q.y, q.z, (.2 + .55 * g(3)) * (1 - a)); } }
    // the glowing track and the white wake stay on the water and ride up the wall with it
    const rows = [], wake = [], L = sim.hist.length; for (let i = 0; i < L; i += 2) { const h = sim.hist[L - 1 - i], zb = -h[0] + 2.4, age = i / L; if (zb - wave.at.z > 66) break; const c = at(zb, h[1]); rows.push({ p: c.p.clone().addScaledVector(c.n, .16), side: c.down, a: h[2] ? Math.pow(1 - age, .8) : 0 }); }
    track.draw(rows, 1.7); const wr = rows.slice(0, 60); foamStrip(foamWake, wr);
    if (!A) for (let i = 0; i < 46; i++) { const l = .34 + .3 * rand(i), a = (t / l + rand(i * 3)) % 1, k = Math.floor(t / l + rand(i * 3)), g = (e) => rand(i * 3.3 + k * 7.7 + e), side = g(1) - .5, pw = 1 + 1.6 * Math.abs(sim.lean); const c = P.clone().addScaledVector(zz, 2.4 + 9 * a).addScaledVector(b.down, side * 1.6 + (side * 4 + sim.lean * -3) * a * pw).addScaledVector(n, (3.6 * a - 4.2 * a * a) * pw * (.4 + g(2))); puff(c.x, c.y, c.z, (.08 + .26 * g(3) * g(3)) * (1 - a) * pw); }
    if (sim.landed && t - sim.landed < 1.2) splash(at(z + (t - sim.landed) * RD.speed, .55).p, t - sim.landed, 1.6, 5); if (down < 1.6) splash(at(z + down * RD.speed * .5, .1).p, down, 3.2, 11, 60);
    wave.spray(reduce ? .5 : 1); wave.mist(1);
    // coins along the wall
    let c0 = 0; for (let i = Math.max(0, (sim.ci || 0) - 2); i < (sim.ci || 0) + 60 && c0 < 60; i++) { const c = sim.coinAt(i), ahead = c.r - sim.r; if (ahead < -6 || ahead > 210) continue; const got = sim.taken[i]; if (got && t - got > .3) continue; const p = at(-c.r, c.s), y = p.p.addScaledVector(p.n, 1.9 + (got ? (t - got) * 22 : 0)), sc = 1.15 * ease(210, 150, ahead) * (got ? 1 - (t - got) / .3 : 1); const M = new T3.Matrix4().compose(y, new T3.Quaternion().setFromEuler(new T3.Euler(0, t * 3 + i * .3, 0)), V(sc, sc, sc)); coins.setMatrixAt(c0, M); coinInk.setMatrixAt(c0++, M); }
    coins.count = coinInk.count = c0; coins.instanceMatrix.needsUpdate = coinInk.instanceMatrix.needsUpdate = true;
    puffs.count = puffN; puffs.instanceMatrix.needsUpdate = true;
    // camera: outside and behind, sliding into the tube with the rider
    const k = ease(4, 24, sim.pull), up = A ? A.y * .55 : 0, wantP = V(mix(P.x * .55 + 9.5, P.x * .5 + 2.4, k), mix(P.y * .72 + 7.6, Math.min(12.5, P.y * .6 + 4.2), k) + up, z + mix(15.5, 12.5, k)), wantT = V(mix(P.x * .7 - 1.5, P.x * .6 + .8, k), mix(P.y * .75 + 2.6, P.y * .6 + 3.2, k) + up * .9, z - 17);
    const rel = V(0, 0, z); wantP.sub(rel); wantT.sub(rel); if (!camP || manual && !film) { camP = wantP.clone(); camT = wantT.clone(); } else { camP.lerp(wantP, film ? .19 : .10); camT.lerp(wantT, film ? .23 : .12); } from.copy(camP).add(rel); to.copy(camT).add(rel);
    if (!reduce) { const sh = .03 + .10 * k + (down < .6 ? .5 * (1 - down / .6) : 0); from.x += Math.sin(t * 47) * sh; from.y += Math.sin(t * 59) * sh; } cam.fov = mix(66, 76, k) + (A && A.big ? 4 : 0); if (shot) { const c = SHOTS[shot](P, z, t, wave.at.z); from.copy(c[0]); to.copy(c[1]); cam.fov = c[2]; } cam.updateProjectionMatrix(); cam.position.copy(from); cam.up.set(-.05 * sim.lean * (reduce ? 0 : 1), 1, 0); cam.lookAt(to);
    sky.position.set(from.x, 0, from.z); clouds.position.copy(sky.position); sea.position.set(0, 0, 0); sea.position.z = Math.round(z / 50) * 50; sun.position.copy(me.position).addScaledVector(sunWay, 120); sun.target.position.copy(me.position); seaShade.position.set(P.x, .04, z);
    drawLine(lineEnds[0], lineEnds[1], 0, from, 2.6); R.render(scene, cam); if (auto) { q('.edge.l').dataset.on = sim.steer < 0 && !A ? 1 : 0; q('.edge.r').dataset.on = sim.steer > 0 && !A ? 1 : 0; }
    const tb = q('.tube'), on = sim.inTube && sim.tube > .15, ended = !on && sim.phase === 'open' && sim.last > 1 && t - (sim.next - 9) < 1.8; tb.style.visibility = on || ended ? 'visible' : 'hidden'; tb.dataset.done = ended ? 1 : 0; txt(tb.querySelector('h2'), ended ? 'Out of the tube!' : 'In the tube'); txt(tb.querySelector('b'), (ended ? sim.last : sim.tube).toFixed(1) + ' s');
    const p = sim.pop[sim.pop.length - 1], pOn = p && t - p.t < 1.4; q('.gain').style.visibility = pOn ? 'visible' : 'hidden'; if (pOn) { txt(q('.gain'), (p.text === 'Big air!' ? 'Big air! ' : '') + '+' + p.n); q('.gain').style.transform = `translate(-50%,${-34 * (t - p.t)}px)`; } q('.hint').style.visibility = t < 6 && !auto ? 'visible' : 'hidden';
  }
  function foamStrip(s, rows) { const n = Math.min(rows.length, s.max); s.mesh.visible = n > 1; if (n < 2) return; let al = 0; for (let i = 0; i < n; i++) { const r = rows[i], u = i / n; if (i) al += rows[i].p.distanceTo(rows[i - 1].p); const w = .9 + 2.2 * Math.sqrt(u); for (const k of [0, 1]) { const o = (i * 2 + k) * 3, g = (k ? 1 : -1) * w; s.p[o] = r.p.x + r.side.x * g; s.p[o + 1] = r.p.y + r.side.y * g; s.p[o + 2] = r.p.z + r.side.z * g; s.u[o] = al; s.u[o + 1] = k; s.u[o + 2] = r.a > 0 ? (1 - u) * .42 : 0; } } s.g.setDrawRange(0, (n - 1) * 6); s.g.attributes.position.needsUpdate = s.g.attributes.uvw.needsUpdate = true; }
  // hold a side to lean that way, a quick tap is a nudge, the last finger wins (the same as the normal ride)
  const held = new Map(); let nudge = { way: 0, left: 0 };
  const steer = () => (nudge.left > 0 ? nudge.way : [...held.values()].pop() || 0), lit = () => { const s = steer(); q('.edge.l').dataset.on = s < 0 ? 1 : 0; q('.edge.r').dataset.on = s > 0 ? 1 : 0; };
  const press = (id, way) => { held.delete(id); held.set(id, way); nudge = { way, left: 11 }; lit(); }, release = (id) => { if (held.delete(id)) lit(); }, letGo = () => { held.clear(); nudge.left = 0; lit(); };
  const takeOver = () => { if (auto) { auto = false; sim.reset(sim.seed + 1); camP = null; } };
  const downE = (e) => { e.preventDefault(); root.focus({ preventScroll: true }); takeOver(); const rc = root.getBoundingClientRect(); try { root.setPointerCapture(e.pointerId); } catch (x) {} press(e.pointerId, e.clientX - rc.left < rc.width / 2 ? -1 : 1); };
  const upE = (e) => release(e.pointerId), KEYS = ['a', 'd', 'arrowleft', 'arrowright'];
  const kd = (e) => { const k = e.key.toLowerCase(); if (!KEYS.includes(k)) return; e.preventDefault(); takeOver(); if (e.repeat) return; press(k, k === 'a' || k === 'arrowleft' ? -1 : 1); }, ku = (e) => release(e.key.toLowerCase());
  const had = root.getAttribute('tabindex'); if (had === null) root.tabIndex = 0; const LISTEN = [['pointerdown', downE], ['pointerup', upE], ['pointercancel', upE], ['lostpointercapture', upE], ['keydown', kd], ['keyup', ku], ['focusout', letGo], ['contextmenu', (e) => e.preventDefault()]]; for (const [n, f] of LISTEN) root.addEventListener(n, f);
  const tick = () => { sim.step({ steer: steer(), }, auto); if (nudge.left > 0 && --nudge.left === 0) lit(); };
  let last = 0, acc = 0; const loop = (now) => { if (!alive) return; raf = requestAnimationFrame(loop); if (document.hidden || manual) { last = 0; return; } acc += last ? Math.min(.1, (now - last) / 1000) : 0; last = now; let n = 0; while (acc >= RD.step) { tick(); acc -= RD.step; n++; } if (n) draw(); };
  fit(); draw(); raf = requestAnimationFrame(loop);
  return { api: { sim, draw, tick, shot(n) { shot = n; }, film() { film = manual = auto = true; camP = null; }, hud(v) { q('.hint').style.display = v ? '' : 'hidden'; }, manual(v = true) { manual = v; }, auto(v = true) { auto = v; }, run(s, until) { for (let i = 0; i < s * 60; i++) { sim.step({ steer: 0, jump: false }, true); if (until && until(sim)) break; } draw(); return { t: sim.t, s: sim.s, tube: sim.tube, coins: sim.coins, tri: R.info.render.triangles, calls: R.info.render.calls, puffs: puffN }; } },
    stop() { if (!alive) return; alive = false; cancelAnimationFrame(raf); ro.disconnect(); for (const [n, f] of LISTEN) root.removeEventListener(n, f); if (had === null) root.removeAttribute('tabindex'); scene.traverse((o) => { o.geometry?.dispose(); for (const m of [].concat(o.material || [])) { m.map?.dispose(); m.dispose(); } }); R.dispose(); R.forceContextLoss(); el.remove(); style.remove(); } };
}
const SURF_HTML = `<canvas></canvas><div class="hud"><div class="edge l"></div><div class="edge r"></div>
<div class="tube"><h2>In the tube</h2><b>0.0 s</b></div><div class="gain"></div><div class="hint"><span>Hold left: climb</span><span>Hold right: drop</span></div></div>`;
const SURF_CSS = `.brs{position:absolute;inset:0;overflow:hidden;background:#2f8fdc;touch-action:none;user-select:none;-webkit-user-select:none;-webkit-tap-highlight-color:transparent;font-family:Fredoka,system-ui,sans-serif;font-weight:600}
.brs canvas{position:absolute;inset:0;width:100%;height:100%;display:block}.brs .hud{position:absolute;left:0;top:0;transform-origin:0 0;color:#422a1a}
.brs .edge{position:absolute;top:0;bottom:0;width:150px;opacity:0;transition:opacity .12s;pointer-events:none}.brs .edge[data-on="1"]{opacity:.55}.brs .edge.l{left:0;background:linear-gradient(90deg,rgba(255,255,255,.75),transparent)}.brs .edge.r{right:0;background:linear-gradient(-90deg,rgba(255,255,255,.75),transparent)}
.brs .tube b,.brs .tube h2,.brs .gain,.brs .hint span{color:#fff8e4;-webkit-text-stroke:10px #4a2d1a;paint-order:stroke fill}
.brs .tube{position:absolute;left:50%;top:30px;transform:translateX(-50%);text-align:center;visibility:hidden;white-space:nowrap}.brs .tube h2{margin:0;font:inherit;font-size:50px;line-height:56px;color:#8ffbff}.brs .tube b{font-weight:700;font-size:108px;line-height:112px;-webkit-text-stroke-width:14px}.brs .tube[data-done="1"] h2,.brs .tube[data-done="1"] b{color:#ffd23a}
.brs .gain{position:absolute;left:50%;top:250px;visibility:hidden;font-size:74px;line-height:80px;color:#ffd23a;white-space:nowrap;-webkit-text-stroke-width:13px}
.brs .hint span{position:absolute;bottom:60px;font-size:44px;line-height:50px}.brs .hint span:first-child{left:60px}.brs .hint span:last-child{right:260px}`;
