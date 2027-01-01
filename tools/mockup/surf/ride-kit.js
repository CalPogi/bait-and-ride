// The ride on the big wave, a drop-in for any stage that uses world.js. See README.md
const RD = { step: 1 / 60, h: 60, speed: 78, home: -15, tubeQ: 21, low: 13.8, high: 8.5 };
class SurfSim {
  constructor(seed = 1) { this.reset(seed); }
  reset(seed) { this.seed = seed; this.t = 0; this.r = 0; this.s = .55; this.v = 0; this.lean = 0; this.pull = 0; this.tube = 0; this.best = 0; this.last = 0; this.coins = 0; this.air = null; this.fall = -9; this.next = 7; this.phase = 'open'; this.n = 0; this.taken = {}; this.say = null; this.pop = []; this.hist = []; }
 
  coinAt(i) { const g = Math.floor(i / 8); return { r: (this.r0 || 0) + 90 + i * 13 + g * 70, s: .50 + .34 * Math.sin(g * 2.4 + (i % 8) * .33 + this.seed) }; }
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
    if (this.phase === 'tube' && t - this.at > (RD.tube || 6.4)) { this.phase = 'open'; this.next = t + 9; this.n++; this.last = this.tube; this.best = Math.max(this.best, this.tube); if (this.tube > 1) { const n = Math.round(this.tube * 10); this.coins += n; this.pop.push({ t, n, text: 'Out of the tube!' }); } this.tube = 0; }
    const goal = this.phase === 'tube' ? RD.tubeQ - RD.home : 0; this.pull += (goal - this.pull) * Math.min(1, d * (goal ? 1.7 : 1.5));
    if (this.inTube) this.tube += d;
    if (this.phase === 'tube' && this.pull > 20 && this.pull < 33 && this.s < .16 && !down && !this.hitN) { this.fall = t; this.hitN = 1; } if (this.phase === 'open') this.hitN = 0;
    for (let i = this.ci || 0; i < 9e3; i++) { const c = this.coinAt(i); if (c.r > this.r + 3) { this.ci = Math.max(0, i - 8); break; } if (Math.abs(c.r - this.r) < 3.4 && !this.taken[i] && !(this.air && this.air.y > 6) && Math.abs(c.s - this.s) < .17) { this.taken[i] = t; this.coins++; } }
    this.hist.push([this.r, this.s, this.air ? 0 : 1]); if (this.hist.length > 220) this.hist.shift();
  }
}
function WaveRide(cam, o = {}) {
  const K = WAVEKIT, GW = K.GW, PO = K.PO, reduce = !!o.reduce, kAt = (q, s) => { const i = ease(-55, 5, q) * (1 - ease(150, 220, q)); return mix(mix(RD.low, 14.0, i), mix(RD.high, 11.7, i), s); }, at = (z, s) => GW.at(z, kAt(z - GW.z, s)); // inside the tube the ride stays on the wall, under the roof
  let T0 = 0, start = null, camP = null, camT = null, camU = null, camF = 66, pose = PO.carve;
  const sim = new SurfSim(o.seed ?? 3);
  // the same calls the first wave had
  const wave = { mesh: GW.mesh, at: V(), fog: [K.sky2, K.SP.mesh, K.WK.mesh, ...K.glows], u: K.seaW,
    set(x, z, t) { GW.ox = x; this.at.set(x, 0, z); K.seaW.t.value = t; GW.update(z, t); K.SP.n = 0; K.dress(); clouds.visible = false; K.look(1); K.SP.mesh.visible = true; K.sky2.position.copy(cam.position); },
    surf(z, k) { return GW.at(z, k); }, spray(a) { if (a > .02) K.breakSpray(K.seaW.t.value, a); K.SP.done(); }, mist() {} };
  // where on the wave the rider is, 0 open face .. 36 deep in the tube, as studs behind the throwing lip
  const qOf = (pull) => mix(-92, 42, ease(0, 36, pull));
  const FN = 10, fishGeo = new T3.PlaneGeometry(1, 1, FN, FN), fishShade = new T3.Mesh(fishGeo, new T3.MeshBasicMaterial({ map: paint(128, 128, (g) => { const c = g.createRadialGradient(64, 64, 4, 64, 64, 62); c.addColorStop(0, 'rgba(4,20,58,.86)'); c.addColorStop(.62, 'rgba(4,20,58,.74)'); c.addColorStop(1, 'rgba(4,20,58,0)'); g.fillStyle = c; g.fillRect(0, 0, 128, 128); }), transparent: true, depthWrite: false, side: T3.DoubleSide })); fishShade.frustumCulled = false; fishShade.renderOrder = 3; scene.add(fishShade);
  let lineEnds = null;
  const fishAt = (t) => ({ ahead: 30 + 3.5 * Math.sin(t * .9) + 1.5 * Math.sin(t * 2.3), s: clamp(.62 + .13 * Math.sin(t * 1.15 + .6) + .06 * Math.sin(t * 2.7), .16, .86) });
  // other cameras for a film: [from, to, field of view]
  const SHOTS = {
    sea: (P, z) => [V(P.x + 105, 20, z - 60), V(P.x - 8, P.y + 8, z + 8), 52],
    ahead: (P, z) => [V(P.x + 7, P.y + 4, z - 20), V(P.x + 1, P.y + 3.5, z + 12), 62],
    low: (P, z) => [V(P.x + 20, P.y * .6 + 3, z - 10), V(P.x - 1, P.y + 4, z + 4), 58],
    air: (P, z) => [V(P.x + 30, P.y - 4, z - 22), V(P.x - 2, P.y + 2.5, z - 2), 58] };
  function draw(rise, shot) {
    RISE = Math.max(.02, rise); const t = sim.t, T = T0 + t, z = -sim.r, A = sim.air, down = t - sim.fall, join = ease(0, .9, t), q = qOf(sim.pull);
    wave.set(-26 * (1 - rise), z - q, T);
    const u = A ? A.t / A.T : 0, g = A ? ease(0, .18, u) * (1 - ease(.8, .98, u)) : 0, s = A ? mix(A.from, A.to, ease(.1, 1, u)) : sim.s, k = kAt(q, s), up = A ? 1.75 * Math.max(0, A.y) : 0, outw = A ? 20 * Math.sin(Math.PI * Math.pow(u, .8)) : 0;
    const P0 = GW.at(z, k).p, off = V(); if (start && join < 1) off.set(start.x, Math.max(start.y, P0.y * .3), z).sub(P0).multiplyScalar(1 - join);
    const H = [], L = sim.hist.length; for (let i = 1; i < L; i += 1) { const h = sim.hist[L - 1 - i], c = at(-h[0], h[1]).p; H.push({ z: c.z, x: c.x, y: c.y, d: -h[0], on: h[2] }); if (i > 110) break; }
    const S = { t: T, z, q, k, yaw: A ? 0 : clamp(sim.v, -1, 1) * .75, lean: sim.lean * -.3 + (down < 1.2 ? Math.sin(down * 14) * .5 * (1 - down / 1.2) : 0), sun: V(.62, .25, -1), sunA: .85, mist: ease(6, 22, sim.pull) * rise, hist: H, spray: rise * (reduce ? .5 : 1), cam: {} };
    pose = mixPose(pose, down < 1.2 || A ? PO.grab : sim.pull > 12 ? PO.tuck : PO.carve, t < .02 ? 1 : .2); S.pose = { ...pose, side: pose.side + sim.lean * .12 };
    if (A || off.lengthSq() > 1e-4) S.air = { up: up + off.y, out: outw + off.x, keep: A ? 1 - ease(0, .2, u) * (1 - ease(.8, 1, u)) : 1, me: A ? [-.25 * g, ease(.08, .86, u) * Math.PI * 2, .35 * g] : null, bd: A ? [-.35 * g, ease(.05, .88, u) * Math.PI * 2, -.5 * g] : null, meOff: [0, .25 * g, 0] };
    if (!A) S.air && (S.air.me = S.air.bd = [0, -S.yaw * 0, -S.lean]);
    S.burst = []; if (sim.landed && t - sim.landed < 1.3) S.burst.push({ p: at(z + (t - sim.landed) * RD.speed, .55).p, age: t - sim.landed }); if (down < 1.3) S.burst.push({ p: at(z + down * RD.speed * .5, .1).p, age: down }); if (A) S.burst.push({ p: at(z + A.t * RD.speed, .97).p, age: A.t });
    // camera: behind the rider, tilting with the wall, close in the tube, pulled back in the air
    const n = GW.at(z, k).n, air = A ? Math.sin(Math.PI * u) : 0, tk = ease(4, 24, sim.pull), P = P0.clone().add(off).add(V(outw, up, 0)), cup = V(0, 1, 0).lerp(n, .32 * (1 - air)).normalize(), fw = V(clamp(-sim.v, -1, 1) * .22 + .1 * tk, .12 * clamp(sim.v, -1, 1) - .16 * air, -1).normalize(), mid = P.clone().addScaledVector(cup, 2.6);
    const wantP = mid.clone().addScaledVector(fw, -mix(21, 20, tk) - 5 * air).addScaledVector(cup, 4.6 + 2 * air), wantT = mid.clone().addScaledVector(fw, 14).addScaledVector(cup, 1.2), rel = V(0, 0, z); wantP.sub(rel); wantT.sub(rel); if (!camP) { camP = wantP.clone(); camT = wantT.clone(); camU = cup.clone(); } else { camP.lerp(wantP, .14); camT.lerp(wantT, .17); camU.lerp(cup, .12); }
    const F = camP.clone().add(rel), G = camT.clone().add(rel); { const gr = GW.at(F.z, GW.near(F.z, F.x, F.y, 8.6 + 1.9 * tk)), d = F.clone().sub(gr.p).dot(gr.n), need = 5.5 * rise; if (air < .05 && d < need) F.addScaledVector(gr.n, need - d); }
    if (!reduce) { const sh = .05 + .10 * tk + (down < .6 ? .5 * (1 - down / .6) : 0) + (sim.landed && t - sim.landed < .5 ? .5 * (1 - (t - sim.landed) / .5) : 0); F.x += Math.sin(t * 47) * sh; F.y += Math.sin(t * 59) * sh; }
    let U = V(0, 1, 0).lerp(camU, .6); camF = mix(66, 76, tk); if (shot) { const c = SHOTS[shot](P, z); F.copy(c[0]); G.copy(c[1]); camF = c[2]; U = V(0, 1, 0); }
    if (start?.cam && join < 1) { const b = sim.r - start.r, v = (w) => V(w.x, w.y, w.z - b); F.lerp(v(start.cam.from), 1 - join); G.lerp(v(start.cam.to), 1 - join); camF = mix(start.cam.fov, camF, join); U.lerp(UP, 1 - join); }
    S.cam = { fov: camF, fixed: { from: F, to: G, up: U.normalize() } };
    K.show(S, cam); K.look(ease(.03, .35, rise)); from.copy(F); to.copy(G);
    fishShade.visible = true;
    { const f = fishAt(t), zf = z - f.ahead, c = at(zf, f.s), px = fishGeo.attributes.position, half = 6.2, ds = .05 * half / Math.max(.05, at(zf, f.s + .05).p.distanceTo(c.p)), beat = .5 * Math.sin(t * 8);
      for (let i = 0; i <= FN; i++) for (let j = 0; j <= FN; j++) { const u = j / FN * 2 - 1, v = i / FN * 2 - 1, o = at(zf + u * half * 1.2, clamp(f.s + v * ds + ds * .12 * beat * u, 0, 1.06)), k = i * (FN + 1) + j; px.setXYZ(k, o.p.x + o.n.x * .3, o.p.y + o.n.y * .3, o.p.z + o.n.z * .3); } px.needsUpdate = true;
      const hold = c.p.clone().addScaledVector(c.n, .3); me.updateMatrixWorld(true); const hand = me.localToWorld(V(pose.handR[0], pose.handR[1], pose.handR[2])), pull = hold.clone().sub(hand).normalize(), way = pull.clone().addScaledVector(n, .55).addScaledVector(UP, .35).normalize(), tip = drawRod(hand, way, pull, .75, 5.6);
      lineEnds = [tip, hold];
      for (let i = 0; i < 70; i++) { const l = .4 + .35 * rand(i + 90), a = (t / l + rand(i * 5)) % 1, k = Math.floor(t / l + rand(i * 5)), g = (e) => rand(i * 4.1 + k * 6.3 + e), sd = g(1) < .5 ? -1 : 1, q = c.p.clone().addScaledVector(c.down, sd * (2.2 + 5.5 * a)).addScaledVector(c.n, .3 + 6 * a * (1 - a) * g(2) * 2); q.z += -4.6 + 18 * a; K.SP.add(q.x, q.y, q.z, (.7 + 2.1 * g(3)) * (.5 + a), .85 * (1 - a), g(4) * 6.28); } }
    K.SP.done();
    // coins along the wall
    let c0 = 0; for (let i = Math.max(0, (sim.ci || 0) - 2); i < (sim.ci || 0) + 60 && c0 < 60; i++) { const c = sim.coinAt(i), ahead = c.r - sim.r; if (ahead < -6 || ahead > 260) continue; const got = sim.taken[i]; if (got && t - got > .3) continue; const p = at(-c.r, c.s), y = p.p.addScaledVector(p.n, 1.9 + (got ? (t - got) * 22 : 0)), sc = 1.15 * ease(260, 190, ahead) * (got ? 1 - (t - got) / .3 : 1); const M = new T3.Matrix4().compose(y, new T3.Quaternion().setFromEuler(new T3.Euler(0, t * 3 + i * .3, 0)), V(sc, sc, sc)); coins.setMatrixAt(c0, M); coinInk.setMatrixAt(c0++, M); }
    coins.count = coinInk.count = c0; coins.instanceMatrix.needsUpdate = coinInk.instanceMatrix.needsUpdate = true;
    sky.position.set(F.x, 0, F.z); clouds.position.copy(sky.position); sea.position.set(0, 0, Math.round(z / 50) * 50); seaShade.visible = false;
    drawLine(lineEnds[0], lineEnds[1], 0, from, 2.6);
    return { t, pos: P, fish: lineEnds[1], air: !!A, tube: sim.inTube ? sim.tube : 0, lastTube: sim.last, coins: sim.coins, pop: sim.pop[sim.pop.length - 1], phase: sim.phase, down: down < 1.2 };
  }
  const hide = () => { K.undress(); K.look(0); wave.fog.forEach((m) => { m.visible = false; }); fishShade.visible = line.mesh.visible = false; seaShade.visible = true; };
  hide();
  return { sim, wave, draw, hide,
    begin(s) { start = s; T0 = s.T || 0; sim.reset(sim.seed); sim.r = sim.r0 = s.r; sim.next = s.tubeAt ?? 5.2; camP = camT = null; pose = PO.carve; },
    step(steer, auto) { sim.step({ steer: steer || 0 }, !!auto); } };
}
