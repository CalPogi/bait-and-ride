/*SIM*/
// The chase itself: fixed 1/60 steps, seeded, no drawing. x is across (+ right), z is studs relative to the pack (- is ahead).
const CH = {
  step: 1 / 60, speed: 42, limit: 75, count: 3,
  crest: -22, xmin: -16.5, xmax: 27, half: 7, mid: 4,
  bossZ: -78, headZ: -112, tailZ: -44,
  steer: 23, jump: 27, wallJump: 38, gravity: 66, wall: -9,
  fill: .0034, fillMin: .5, mine: 7, fastest: 50, stun: 2.5, back: 10,
  big: 28, gold: 40,
  rock: { flight: 1.0, land: -36, speed: 42, r: 3.3 },
  pool: { from: -46, speed: 24, r: 11.7, core: 4.2, pull: 17 },
  swell: { wait: 1.0, from: -54, speed: 30, tall: 5.4 },
};
const NAMES = ['You', 'Mia', 'Leo', 'Zuri', 'Kai', 'Noor', 'Finn', 'Ava'];
const SLOTS = [0, -7, -12, -18, -23, -29, -35, -1];
const SKILL = [.82, .9, .75, .85, .6, .8, .7, .65];
const OFF = [0, -5.8, 5.8, -5.8, 5.8, -5.8, 5.8, 9];
const NEED = { up: 8 };

class ChaseSim {
  constructor(seed = 1) { this.reset(seed); }
  rnd() { let t = this.s = (this.s + 0x6D2B79F5) | 0; t = Math.imul(t ^ t >>> 15, t | 1); t ^= t + Math.imul(t ^ t >>> 7, t | 61); return ((t ^ t >>> 14) >>> 0) / 4294967296; }
  reset(seed) {
    this.seed = seed; this.s = (seed * 2654435761) | 0; this.n = 0; this.t = -CH.count; this.dist = 0; this.bar = 0; this.phase = 'count'; this.wonAt = null; this.lostAt = null;
    this.p1 = this.rnd() * 6.28; this.p2 = this.rnd() * 6.28;
    this.hazards = []; this.events = []; this.next = 3.5; this.hid = 0; this.bag = []; this.say = null;
    this.riders = NAMES.map((name, i) => ({ i, name, x: clampN(CH.mid - 3 + OFF[i] * 1.5, CH.xmin, CH.xmax), vx: 0, z: SLOTS[i] * .3 + 1, h: 0, vy: 0, stun: 0, wake: 0, hits: 0, inWake: false, near: 0, skill: SKILL[i], off: OFF[i], done: {}, air: false, trail: [] }));
  }
  // where the middle of the boss's wake is, at z, at time t: the boss was there a moment ago
  lane(z, t = this.t) { const u = Math.max(-3, t - (z - CH.headZ) / CH.speed); return CH.mid + 10.4 * Math.sin(u * .78 + this.p1) + 4 * Math.sin(u * 1.63 + this.p2); }
  packZ(d = this.dist) { return -d; }
  // a simple rider: follows the wake a little late, steps round what is coming and jumps the swell
  think(r, lag = .22) {
    let want = this.lane(r.z, this.t - lag) + r.off, jump = false;
    for (const h of this.hazards) {
      if (h.done[r.i]) continue;
      let k = r.done[h.id]; if (k === undefined) k = r.done[h.id] = { sees: this.rnd() < r.skill, when: .2 + this.rnd() * .22, side: this.rnd() < .5 ? -1 : 1 };
      if (!k.sees) continue;
      if (h.type === 'swell') { const eta = (r.z - h.z) / CH.swell.speed; if (h.age > h.wait && eta > 0 && eta < k.when) jump = true; continue; }
      const sp = h.type === 'rock' ? CH.rock.speed : CH.pool.speed, eta = (r.z - h.z) / sp;
      if (eta < -.15 || eta > 1.3) continue;
      const clear = h.type === 'rock' ? CH.rock.r + 1.6 : CH.pool.r * .85, d = want - h.x;
      if (Math.abs(d) < clear) { let s = Math.abs(r.x - h.x) > 1 ? Math.sign(r.x - h.x) : k.side; if (h.x + s * clear > CH.xmax || h.x + s * clear < CH.xmin) s = -s; want = h.x + s * clear; }
    }
    const d = want - r.x; return { steer: d > 1.1 ? 1 : d < -1.1 ? -1 : 0, jump };
  }
  attack() {
    if (!this.bag.length) { this.bag = ['rock', 'swell', 'pool', 'rock']; for (let i = this.bag.length - 1; i > 0; i--) { const j = Math.floor(this.rnd() * (i + 1)); [this.bag[i], this.bag[j]] = [this.bag[j], this.bag[i]]; } if (this.hid === 0) this.bag = ['pool', 'swell', 'rock']; }
    const type = this.bag.pop(), me = this.riders[0], base = { id: ++this.hid, type, age: 0, done: {} };
    if (type === 'rock') {
      const aim = (x) => clampN(x, CH.xmin + 6, CH.xmax - 2), who = this.riders[1 + Math.floor(this.rnd() * 7)];
      const xs = [aim(this.rnd() < .6 ? me.x * .6 + this.lane(0, this.t + 1.5) * .4 : who.x)];
      if (this.t > 16) { let x2 = aim(xs[0] + (this.rnd() < .5 ? -1 : 1) * (11 + this.rnd() * 6)); if (Math.abs(x2 - xs[0]) > 7) xs.push(x2); }
      xs.forEach((x, i) => this.hazards.push({ ...base, id: i ? ++this.hid : base.id, done: {}, x, z: CH.rock.land - i * 7, fromX: this.lane(CH.tailZ), wait: CH.rock.flight + i * .15, kind: Math.floor(this.rnd() * 3) }));
    } else if (type === 'pool') {
      this.hazards.push({ ...base, x: clampN(this.lane(0, this.t + 1.9) + (this.rnd() < .5 ? -1 : 1) * (2 + this.rnd() * 4), CH.xmin + 13, CH.xmax - 5), z: CH.pool.from, wait: 0 });
    } else this.hazards.push({ ...base, x: this.lane(CH.tailZ), z: CH.swell.from, wait: CH.swell.wait });
    this.say = { type, at: this.t };
  }
  hit(r, h) {
    h.done[r.i] = true; if (r.stun > 0) return;
    r.stun = CH.stun; r.hits++; r.vx *= -.3; this.events.push({ type: 'hit', who: r.i, x: r.x, z: r.z, t: this.t, d: this.dist, by: h.type });
  }
  step(input, auto) {
    const dt = CH.step; this.n++; this.t += dt;
    if (this.phase === 'count' && this.t >= 0) { this.phase = 'chase'; this.events.push({ type: 'go', t: this.t, d: this.dist }); }
    const go = this.phase !== 'count';
    this.dist += CH.speed * dt * (go ? Math.min(1, .35 + this.t) : .35);
    if (this.phase === 'chase') { this.next -= dt; if (this.next <= 0) { this.attack(); this.next = 3.0 + this.rnd() * 1.1; } }
    for (const h of this.hazards) {
      h.age += dt;
      if (h.type === 'rock') { if (h.age >= h.wait) { if (!h.landed) { h.landed = true; this.events.push({ type: 'splash', x: h.x, z: h.z, t: this.t, d: this.dist, big: 1.3 }); } h.z += CH.rock.speed * dt; } }
      else if (h.type === 'pool') h.z += CH.pool.speed * dt;
      else if (h.age >= h.wait) h.z += CH.swell.speed * dt;
    }
    this.hazards = this.hazards.filter((h) => h.z < 48);
    const calm = this.phase === 'won' || this.phase === 'lost';
    let inside = 0, gain = 0;
    for (const r of this.riders) {
      let inp = r.i === 0 && !auto ? input : go ? this.think(r, r.i ? .12 + (1 - r.skill) * .7 : .2) : { steer: 0, jump: false };
      if (!go) inp = { steer: 0, jump: false };
      const stunned = r.stun > 0; r.stun = Math.max(0, r.stun - dt);
      const top = CH.steer * (stunned ? .6 : 1), aim = inp.steer * top;
      r.vx += clampN(aim - r.vx, -130 * dt, 130 * dt);
      if (!calm) for (const h of this.hazards) {
        if (h.done[r.i]) continue;
        const dz = h.z - r.z, dx = h.x - r.x;
        if (h.type === 'rock') { if (h.landed && Math.abs(dz) < 2.2 && Math.abs(dx) < CH.rock.r && r.h < 4) this.hit(r, h); }
        else if (h.type === 'pool') {
          const d = Math.hypot(dx, dz * .8);
          if (d < CH.pool.r * 1.6 && r.h < 2 && !stunned) { r.x += Math.sign(dx) * Math.min(Math.abs(dx), CH.pool.pull * dt * (1 - d / (CH.pool.r * 1.6)) * 1.5); r.z += 5 * dt * (1 - d / (CH.pool.r * 1.6)); }
          if (d < CH.pool.core && r.h < 2) this.hit(r, h);
        } else if (h.age >= h.wait && Math.abs(dz) < 1.6) { if (r.h < 1.8) this.hit(r, h); else { h.done[r.i] = true; } }
      }
      r.x += r.vx * dt;
      if (r.x < CH.xmin) { r.x = CH.xmin; r.vx = 0; } if (r.x > CH.xmax) { r.x = CH.xmax; r.vx = 0; }
      if (inp.jump && r.h <= 0 && go) { r.vy = r.x < CH.wall ? CH.wallJump : CH.jump; r.h = .01; this.events.push({ type: 'jump', who: r.i, t: this.t, d: this.dist }); }
      if (r.h > 0) { r.vy -= CH.gravity * dt; r.h += r.vy * dt; if (r.h <= 0) { r.h = 0; r.vy = 0; this.events.push({ type: 'land', who: r.i, x: r.x, z: r.z, t: this.t, d: this.dist }); } }
      const home = r.stun > .5 ? (r.i ? SLOTS[r.i] + 7 : CH.back) : SLOTS[r.i];
      r.z += (home - r.z) * Math.min(1, dt * (r.stun > .5 ? 4 : go ? 1.8 : 0));
      const off = Math.abs(r.x - this.lane(r.z));
      r.inWake = go && !calm && r.stun <= 0 && off < CH.half; r.near = r.inWake ? 1 - off / CH.half : 0;
      if (r.inWake) { inside++; r.wake += dt; if (this.phase === 'chase') gain += CH.fill * (r.i ? 1 : CH.mine) * (CH.fillMin + (1 - CH.fillMin) * r.near) * dt; }
    }
    // riders keep room: about 5 studs from each other, and no bot sits right in front of you (you are never moved)
    const me = this.riders[0];
    for (let i = 1; i < 8; i++) { const b = this.riders[i], dx = b.x - me.x, dz = b.z - me.z; if (dz < 4 && dz > -38 && Math.abs(dx) < 6.6) { let way = dx < 0 ? -1 : 1; if (me.x + way * 6.6 > CH.xmax || me.x + way * 6.6 < CH.xmin) way = -way; b.x = clampN(b.x + way * 16 * dt, CH.xmin, CH.xmax); } }
    for (let i = 0; i < 8; i++) for (let j = i + 1; j < 8; j++) { const a = this.riders[i], b = this.riders[j]; if (Math.abs(a.z - b.z) < 6 && Math.abs(a.x - b.x) < 5.4) { const way = a.x < b.x || a.x === b.x && i % 2 ? -1 : 1, p = way * 11 * dt; if (a.i) a.x = clampN(a.x + p, CH.xmin, CH.xmax); b.x = clampN(b.x - p, CH.xmin, CH.xmax); } }
    // however good the riders are, the serpent cannot be beaten in less than `fastest` seconds, so there is time to earn the Golden egg
    this.bar = Math.min(this.bar + gain, Math.max(this.bar, this.t / CH.fastest));
    this.inside = inside;
    if (this.n % 2 === 0) for (const r of this.riders) { r.trail.unshift({ x: r.x, z: r.z - this.dist, h: r.h, rz: r.z, d: this.dist }); if (r.trail.length > 24) r.trail.pop(); }
    if (this.phase === 'chase') {
      if (this.bar >= 1) { this.bar = 1; this.phase = 'won'; this.wonAt = this.t; this.hazards = []; this.say = null; this.events.push({ type: 'won', t: this.t, d: this.dist }); }
      else if (this.t >= CH.limit) { this.phase = 'lost'; this.lostAt = this.t; this.hazards = []; this.say = null; }
    }
    if (this.events.length > 60) this.events.splice(0, this.events.length - 60);
  }
  get done() { return this.phase === 'won' && this.t - this.wonAt > 3.6 || this.phase === 'lost' && this.t - this.lostAt > 2; }
  egg(r = this.riders[0]) { return this.phase === 'lost' ? 0 : r.wake >= CH.gold ? 3 : r.wake >= CH.big ? 2 : 1; }
}
function clampN(x, a, b) { return x < a ? a : x > b ? b : x; }
/*END SIM*/
/*VIEW*/
// Everything below runs inside mount, after world.js and wave.js, so their names (scene, me, stand, puff, Wave, Track, Fish...) are in scope.
const from = V(), to = V();
function startChase(root, urls) {
  const reduce = !!(window.matchMedia && matchMedia('(prefers-reduced-motion: reduce)').matches);
  const WAVE_X = CH.crest, OFF_Z = 25;
  RUN.splice(0, RUN.length, [-230, 'swell'], [-175, 'wall'], [-30, 'wall'], [-4, 'pitch'], [15, 'barrel'], [50, 'barrel'], [70, 'close'], [90, 'foam'], [150, 'swell'], [230, 'flat']);
  let sim = new ChaseSim(1), auto = false, manual = false, alive = true, raf = 0;

  // ---------- page ----------
  const el = document.createElement('div'); el.className = 'brc'; el.innerHTML = HUD_HTML; const style = document.createElement('style'); style.textContent = HUD_CSS; root.appendChild(style); root.appendChild(el);
  const q = (s) => el.querySelector(s), hud = q('.hud'), canvas = q('canvas');
  const R = new T3.WebGLRenderer({ canvas, antialias: true, preserveDrawingBuffer: true, powerPreference: 'high-performance' });
  R.setPixelRatio(Math.min(1.5, window.devicePixelRatio || 1));
  const cam = new T3.PerspectiveCamera(60, 16 / 9, .5, 5200);
  let HW = 1600, HH = 900, scale = 1;
  const fit = () => { const w = root.clientWidth || 1600, h = root.clientHeight || 900; scale = w < h ? Math.min(w / 800, h / 900) : Math.min(w / 1600, h / 900); HW = w / scale; HH = h / scale; hud.style.width = HW + 'px'; hud.style.height = HH + 'px'; hud.style.transform = `scale(${scale})`;
    R.setSize(w, h, false); cam.aspect = w / h; cam.fov = w / h >= 16 / 9 ? 60 : 2 * Math.atan(Math.tan(Math.PI / 6) * Math.min(1.9, (16 / 9) / (w / h))) * 180 / Math.PI; cam.updateProjectionMatrix(); };
  const ro = new ResizeObserver(() => { fit(); if (ready) draw(); }); ro.observe(root);

  // hide what the fishing film needs and the chase does not
  for (const o of [bobber, line.mesh, still, night, dome, shafts, ...rod, reel, reelCap, coins, coinInk, seaShade, water, halo, rays, ...stars, wakeA.mesh, wakeB.mesh, wakeF.mesh, bobTrail.mesh, ...twirls.map((s) => s.mesh), ...PLANKS]) o.visible = false;

  // ---------- storm sky ----------
  const pal = { storm: { top: '#171a4a', mid: '#3b3f8e', low: '#a9bbe8', fog: '#7f93c4' }, clear: { top: '#2f8fe6', mid: '#62b4f2', low: '#e4f8ff', fog: '#bfe6f7' } };
  const skyU = { a: { value: new T3.Color() }, m: { value: new T3.Color() }, b: { value: new T3.Color() }, flash: { value: 0 } };
  sky.material = new T3.ShaderMaterial({ side: T3.BackSide, depthWrite: false, fog: false, uniforms: skyU,
    vertexShader: 'varying vec3 d;void main(){d=normalize(position);gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.);}',
    fragmentShader: 'varying vec3 d;uniform vec3 a,m,b;uniform float flash;void main(){float h=clamp(d.y,0.,1.);vec3 c=mix(b,m,smoothstep(.015,.11,h));c=mix(c,a,smoothstep(.10,.42,h));c+=flash*vec3(.30,.32,.48)*(1.-.5*smoothstep(.0,.5,h));gl_FragColor=vec4(c,1.);\n#include <colorspace_fragment>\n}' });
  // heavy flat clouds: three flat tones each
  const cloudTex = (k) => paint(1024, 420, (g) => {
    const lobes = Array.from({ length: 13 }, (_, i) => { const u = (i + .5) / 13, h = Math.sin(u * Math.PI); return [110 + u * 804 + 30 * (rand(i + k * 9) - .5), 300 - h * (50 + 110 * rand(i * 2 + k * 31)), 44 + h * (40 + 50 * rand(i * 3 + k * 17))]; });
    const blob = (dy, c, s = 1) => { g.fillStyle = c; g.beginPath(); for (const [x, y, r] of lobes) { g.moveTo(x + r * s, y + dy); g.arc(x, y + dy, r * s, 0, 7); } g.rect(120, 270 + dy, 784, 56); g.fill(); };
    blob(0, '#ffffff'); g.globalCompositeOperation = 'source-atop'; g.fillStyle = '#9a9a9a'; g.fillRect(0, 0, 1024, 420); blob(26, '#6e6e6e'); blob(92, '#565656', .96); g.fillStyle = '#d8d8d8'; g.fillRect(0, 318, 1024, 12);
    g.globalCompositeOperation = 'destination-out'; g.fillStyle = '#000'; g.fillRect(0, 330, 1024, 100);
  });
  const storm = new T3.Group(); scene.add(storm);
  const cloudMats = [0, 1, 2].map((k) => new T3.MeshBasicMaterial({ map: cloudTex(k), transparent: true, depthWrite: false, fog: false }));
  for (let i = 0; i < 34; i++) {
    const hi = i % 3, a = Math.PI + (rand(i * 3.3) - .5) * (i < 24 ? 2.6 : 6.28), s = 560 + 640 * rand(i * 5.1), y = [130, 290, 480][hi] + 90 * rand(i * 7.7), d = 1900 - hi * 90;
    const m = new T3.Mesh(new T3.PlaneGeometry(s, s * .41), cloudMats[i % 3]); m.position.set(Math.sin(a) * d, y, Math.cos(a) * d); m.lookAt(0, y * .75, 0); m.renderOrder = -9 + (2 - hi) * .1; storm.add(m);
  }
  // lightning bolts
  const boltMat = new T3.MeshBasicMaterial({ color: '#fdf7ff', transparent: true, depthWrite: false, fog: false }), boltGlow = new T3.MeshBasicMaterial({ color: '#b9a4ff', transparent: true, depthWrite: false, fog: false, blending: T3.AdditiveBlending });
  const boltGeo = (seed, wide) => { const P = [], ix = []; const run = (x, y, n, w, dx, s) => { for (let i = 0; i < n; i++) { const nx = x + dx + (rand(s + i * 3.1) - .5) * 70, ny = y - 40 - 26 * rand(s + i * 1.7), a = P.length / 3, w0 = w * (1 - i / n * .7), w1 = w * (1 - (i + 1) / n * .7); P.push(x - w0, y, 0, x + w0, y, 0, nx - w1, ny, 0, nx + w1, ny, 0); ix.push(a, a + 2, a + 1, a + 1, a + 2, a + 3); if (i === 2 && s === seed) run(nx, ny, 3, w * .55, 24, s + 50); x = nx; y = ny; } }; run(0, 460, 9, wide, -6, seed); const g = new T3.BufferGeometry(); g.setAttribute('position', new T3.Float32BufferAttribute(P, 3)); g.setIndex(ix); return g; };
  const bolts = [3, 41, 77].map((s) => { const G = new T3.Group(); const a = new T3.Mesh(boltGeo(s, 16), boltGlow), b = new T3.Mesh(boltGeo(s, 5), boltMat); a.renderOrder = -8; b.renderOrder = -7; a.frustumCulled = b.frustumCulled = false; G.add(a, b); G.visible = false; scene.add(G); return G; });

  // rain: thin slanted quads in a box that goes with the camera
  const rainU = { t: { value: 0 }, at: { value: V() }, a: { value: .5 } };
  { const N = 900, g = new T3.InstancedBufferGeometry(); g.setAttribute('position', new T3.Float32BufferAttribute([-.5, 0, 0, .5, 0, 0, -.5, 1, 0, .5, 1, 0], 3)); g.setIndex([0, 1, 2, 1, 3, 2]); const o = new Float32Array(N * 3); for (let i = 0; i < N * 3; i++) o[i] = rand(i * 1.37 + 5); g.setAttribute('seed', new T3.InstancedBufferAttribute(o, 3)); g.instanceCount = N;
    const m = new T3.Mesh(g, new T3.ShaderMaterial({ uniforms: rainU, transparent: true, depthWrite: false, side: T3.DoubleSide, vertexShader: `attribute vec3 seed;uniform float t;uniform vec3 at;varying float v;
void main(){vec3 box=vec3(90.,48.,80.);vec3 p=seed*box;p.y-=t*(55.+20.*seed.x);p.x-=t*16.;vec3 c=at+vec3(-45.,-18.,-78.);p=c+mod(p-c,box);
float len=2.2+2.2*seed.z;vec3 way=normalize(vec3(.28,1.,0.));vec3 q=p+way*position.y*len;vec3 side=normalize(cross(way,cameraPosition-q));q+=side*position.x*.055;v=position.y*smoothstep(8.,18.,length(cameraPosition-q));gl_Position=projectionMatrix*viewMatrix*vec4(q,1.);}`,
      fragmentShader: 'varying float v;uniform float a;void main(){gl_FragColor=vec4(.78,.86,1.,a*v);}' })); m.frustumCulled = false; m.renderOrder = 8; scene.add(m); var rain = m; }

  // sea: deep and darker in the storm
  seaU.deepC.value = 1; seaU.dark = { value: 1 };
  sea.material.fragmentShader = sea.material.fragmentShader.replace('uniform float swirl,deepC;', 'uniform float swirl,deepC,dark;').replace('c=pow(min(c,vec3(1.)),vec3(2.2));', 'c=min(c,vec3(1.));c=mix(c,c*vec3(.46,.50,.80),dark);c=pow(c,vec3(2.2));'); sea.material.needsUpdate = true;

  // the wave
  const wave = new Wave({ h: 26 });
  // the foam lace in the trough is very bright next to the boss in a storm: thinner here
  wave.mesh.material.fragmentShader = wave.mesh.material.fragmentShader.replace('lace*(1.-smoothstep(.05,.34,lc.y))*1.25', 'lace*(1.-smoothstep(.04,.22,lc.y))*.68');
  // its height under the riders, kept in a table: the wave travels with the pack, so the table never changes
  const GX0 = WAVE_X - 4, GZ0 = -170, GS = 1, GW = 100, GH = 241, table = new Float32Array(GW * GH);
  wave.set(WAVE_X, OFF_Z, 0);
  for (let j = 0; j < GH; j++) for (let i = 0; i < GW; i++) table[j * GW + i] = wave.ground(GX0 + i * GS, GZ0 + j * GS).y;
  const ground = (x, z) => { const u = clamp((x - GX0) / GS, 0, GW - 1.001), v = clamp((z - GZ0) / GS, 0, GH - 1.001), i = u | 0, j = v | 0, a = u - i, b = v - j, o = j * GW + i; return mix(mix(table[o], table[o + 1], a), mix(table[o + GW], table[o + GW + 1], a), b); };
  const normal = (x, z, out) => out.set(ground(x - .8, z) - ground(x + .8, z), 1.6, ground(x, z - .8) - ground(x, z + .8)).normalize();

  puffs.geometry.dispose(); puffs.geometry = new T3.IcosahedronGeometry(1, 0);

  // ---------- the wake lane ----------
  const laneU = { t: { value: 0 }, on: { value: 0 }, run: { value: 0 }, a: { value: 1 } };
  const LR = 70, LC = 11, laneGeo = new T3.BufferGeometry(), lp = new Float32Array(LR * LC * 3), lu = new Float32Array(LR * LC * 2);
  { const ix = []; for (let j = 0; j < LR - 1; j++) for (let i = 0; i < LC - 1; i++) { const a = j * LC + i; ix.push(a, a + LC, a + 1, a + 1, a + LC, a + LC + 1); } laneGeo.setIndex(ix); laneGeo.setAttribute('position', new T3.BufferAttribute(lp, 3)); laneGeo.setAttribute('uv', new T3.BufferAttribute(lu, 2)); }
  const lane = new T3.Mesh(laneGeo, new T3.ShaderMaterial({ uniforms: laneU, transparent: true, depthWrite: false, side: T3.DoubleSide, polygonOffset: true, polygonOffsetFactor: -1,
    vertexShader: 'varying vec2 q;void main(){q=uv;gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.);}',
    fragmentShader: `varying vec2 q;uniform float t,on,run,a;
vec2 h2(vec2 p){p=vec2(dot(p,vec2(127.1,311.7)),dot(p,vec2(269.5,183.3)));return fract(sin(p)*43758.5453);}
float cell(vec2 p){vec2 i=floor(p),f=fract(p);float m=9.;for(int y=-1;y<=1;y++)for(int x=-1;x<=1;x++){vec2 g=vec2(x,y);m=min(m,length(g+h2(i+g)-f));}return m;}
float n1(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(h2(i).x,h2(i+vec2(1,0)).x,f.x),mix(h2(i+vec2(0,1)).x,h2(i+vec2(1,1)).x,f.x),f.y);}
void main(){float s=q.x*2.-1.,z=q.y-run;
 float d=abs(s)+(n1(vec2(z*.16,s*2.))-.5)*.22+(n1(vec2(z*.55,s*5.+7.))-.5)*.10;
 float body=1.-smoothstep(.55,1.04,d);
 float c1=cell(vec2(s*4.2,z*.20)),c2=cell(vec2(s*8.+3.,z*.42));
 float foam=smoothstep(.55,.20,c1+d*.35)+.6*smoothstep(.34,.10,c2);
 float rim=smoothstep(.45,.76,d)*(1.-smoothstep(.80,1.06,d));
 float lace=rim*smoothstep(.62,.20,c2+.25*n1(vec2(z*.3,s*9.)));
 float mid=1.-smoothstep(.0,.30,abs(s));
 float run_=fract((q.y-t*22.-abs(s)*7.)*.06),wash=smoothstep(.25,.75,run_)*(1.-smoothstep(.75,.98,run_))*(1.-smoothstep(.2,.8,d));
 vec3 col=mix(vec3(.08,.66,.88),vec3(.38,.98,.96),body*(.7+.3*on));
 col=mix(col,vec3(.95,1.,1.),clamp(foam*body+lace*1.6+mid*.3+wash*.45,0.,1.));
 float al=body*(.30+.16*mid+.20*wash)+.55*clamp(foam,0.,1.)*body+rim*.34+lace*.75;
 al*=.80+.34*on;
 gl_FragColor=vec4(col,clamp(al*a,0.,.92));}` }));
  lane.frustumCulled = false; lane.renderOrder = 2; scene.add(lane);
  const tailAt = V();
  function drawLane(t, Z) {
    const z0 = tailAt.z - Z - 2;
    for (let j = 0; j < LR; j++) {
      const z = mix(z0, 46, j / (LR - 1)), join = 1 - ease(z0, z0 + 16, z), x = mix(sim.lane(z, t), tailAt.x, join), taper = .25 + .75 * ease(z0, z0 + 20, z);
      for (let i = 0; i < LC; i++) { const u = i / (LC - 1), xx = x + (u * 2 - 1) * CH.half * 1.08 * taper, o = j * LC + i; lp[o * 3] = xx; lp[o * 3 + 1] = ground(xx, z) + .28; lp[o * 3 + 2] = Z + z; lu[o * 2] = u; lu[o * 2 + 1] = -(Z + z); }
    }
    laneGeo.attributes.position.needsUpdate = laneGeo.attributes.uv.needsUpdate = true;
    laneU.run.value = 0;
  }

  // ---------- riders ----------
  const BIG = 1.08;
  const SHIRTS = [null, '#ff5a5f', '#44c767', '#a25ddc', '#ff9f1c', '#ff6fb5', '#f4f1de', '#19c3c9'];
  const DECKS = [null, '#ff8fa3', '#8ce99a', '#c8a2ff', '#ffd43b', '#ffa8d8', '#7cd4fd', '#ff922b'];
  const TRAILS = ['#2ff3ff', '#ff4d6d', '#5dff7a', '#c46bff', '#ffa52e', '#ff6ad5', '#fff06a', '#3fd0ff'];
  const RIDE = { hip: [.05, 1.72, .15], lean: -.18, side: 0, twist: .5, look: 0, nod: .02, handR: [2.0, 3.3, -.8], handL: [-2.0, 3.1, .5], footL: [-.25, .22, 1.05], footR: [.25, .22, -.95], toes: .7 };
  const AIR = { hip: [0, 2.35, .2], lean: -.42, side: .12, twist: .3, look: 0, nod: -.12, handR: [2.0, 5.3, -.6], handL: [-2.2, 4.6, .6], footL: [-.45, .95, .9], footR: [.45, 1.05, -.8], toes: .5 };
  const HURT = { hip: [.1, 1.45, .35], lean: .35, side: -.3, twist: .4, look: .5, nod: .2, handR: [2.3, 4.0, .3], handL: [-2.1, 2.2, 1.1], footL: [-.4, .22, 1.0], footR: [.4, .22, -.9], toes: .7 };
  const POSES = [RIDE, AIR, HURT];
  const dollU = { dim: { value: new T3.Color(1, 1, 1) } };
  const dollMat = new T3.ShaderMaterial({ uniforms: dollU, vertexShader: 'attribute vec3 color;varying vec3 c,n;void main(){c=color;n=normalize(mat3(modelMatrix)*normal);gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.);}', fragmentShader: 'varying vec3 c,n;uniform vec3 dim;void main(){float l=.80+.14*n.y+.24*max(0.,dot(normalize(n),normalize(vec3(.45,.8,.42))));gl_FragColor=vec4(c*l*dim,1.);\n#include <colorspace_fragment>\n}' });
  const ink = inkMat(.085);
  // the same rounded box as the player's (world.js box), with a quarter of the triangles, for the other riders
  const lowBoxes = {};
  function lowBox(w, h, d, r = .17) {
    const key = [w, h, d].join(); if (lowBoxes[key]) return lowBoxes[key];
    const g = new T3.BoxGeometry(w, h, d, 3, 3, 3), p = g.attributes.position, n = g.attributes.normal, q = V(), c = V();
    for (let i = 0; i < p.count; i++) { q.fromBufferAttribute(p, i); const snap = (x, s) => Math.abs(x) >= s / 2 - 1e-5 ? Math.sign(x) * s / 2 : Math.sign(x) * (s / 2 - r); q.set(snap(q.x, w), snap(q.y, h), snap(q.z, d)); c.set(clamp(q.x, r - w / 2, w / 2 - r), clamp(q.y, r - h / 2, h / 2 - r), clamp(q.z, r - d / 2, d / 2 - r)); q.sub(c); if (q.lengthSq() < 1e-9) q.fromBufferAttribute(n, i); q.normalize(); n.setXYZ(i, q.x, q.y, q.z); q.multiplyScalar(r).add(c); p.setXYZ(i, q.x, q.y, q.z); }
    return (lowBoxes[key] = g);
  }
  me.scale.setScalar(1); me.position.set(0, 0, 0); me.quaternion.identity();
  function bake(shirt, pose) {
    stand(pose); me.updateMatrixWorld(true);
    const P = [], N = [], C = [], v = V(), nm = new T3.Matrix3(), col = new T3.Color();
    me.traverse((m) => {
      if (!m.isMesh || !Array.isArray(m.material) && m.material.side === T3.BackSide) return;
      const src = m.geometry.type === 'BoxGeometry' ? lowBox(m.geometry.parameters.width, m.geometry.parameters.height, m.geometry.parameters.depth) : m.geometry, g = src.index ? src.toNonIndexed() : src, pos = g.attributes.position, nor = g.attributes.normal; nm.getNormalMatrix(m.matrixWorld);
      const mat = Array.isArray(m.material) ? null : m.material;
      col.set(!mat ? SKIN : mat.map ? shirt : mat.color);
      for (let i = 0; i < pos.count; i++) { v.fromBufferAttribute(pos, i).applyMatrix4(m.matrixWorld); P.push(v.x, v.y, v.z); v.fromBufferAttribute(nor, i).applyMatrix3(nm).normalize(); N.push(v.x, v.y, v.z); C.push(col.r, col.g, col.b); }
    });
    const g = new T3.BufferGeometry(); g.setAttribute('position', new T3.Float32BufferAttribute(P, 3)); g.setAttribute('normal', new T3.Float32BufferAttribute(N, 3)); g.setAttribute('color', new T3.Float32BufferAttribute(C, 3)); return g;
  }
  const deckGeo = board.children[0].geometry;
  const blobTex = paint(64, 64, (g) => { const r = g.createRadialGradient(32, 32, 4, 32, 32, 31); r.addColorStop(0, 'rgba(6,10,40,.65)'); r.addColorStop(1, 'rgba(6,10,40,0)'); g.fillStyle = r; g.fillRect(0, 0, 64, 64); });
  const riders = sim.riders.map((r, i) => {
    const G = new T3.Group(); G.scale.setScalar(BIG); scene.add(G);
    const lean = new T3.Group(); G.add(lean);
    let dolls = null, deck;
    if (i === 0) { board.position.set(0, 0, 0); board.quaternion.identity(); lean.add(board, me); board.visible = me.visible = true; deck = board; }
    else {
      dolls = POSES.map((p) => { const g = bake(SHIRTS[i], p), d = new T3.Group(); d.add(new T3.Mesh(g, dollMat), new T3.Mesh(g, ink)); lean.add(d); return d; });
      deck = new T3.Group(); const m = new T3.Mesh(deckGeo, new T3.MeshBasicMaterial({ color: DECKS[i] })), rim = new T3.Mesh(deckGeo, new T3.MeshBasicMaterial({ color: '#3a2013', side: T3.BackSide })); rim.scale.set(1.12, 1.8, 1.04); rim.position.y = -.1; const stripe = new T3.Mesh(new T3.BoxGeometry(.28, .06, 4.6), new T3.MeshBasicMaterial({ color: '#fff6da' })); stripe.position.y = .27; deck.add(m, rim, stripe); lean.add(deck);
    }
    const shadow = new T3.Mesh(new T3.PlaneGeometry(6, 8).rotateX(-Math.PI / 2), new T3.MeshBasicMaterial({ map: blobTex, transparent: true, depthWrite: false })); shadow.renderOrder = 3; scene.add(shadow);
    const track = new Track(TRAILS[i], 25);
    const tag = document.createElement('div'); tag.className = i ? 'tag' : 'tag you'; tag.textContent = i ? r.name : 'You'; tag.style.setProperty('--c', TRAILS[i]); q('.tags').appendChild(tag);
    // a gold ring on the water marks your own board
    if (i === 0) { const ringMe = new T3.Mesh(new T3.RingGeometry(3.5, 3.8, 56).rotateX(-Math.PI / 2), new T3.MeshBasicMaterial({ color: '#ffe27a', transparent: true, opacity: .55, depthWrite: false })); ringMe.renderOrder = 4; shadow.add(ringMe); ringMe.position.y = .1; ringMe.scale.z = 1.15; }
    return { G, lean, dolls, deck, shadow, track, tag };
  });

  // ---------- the boss ----------
  let boss = null, ready = false;
  const bossGroup = [];
  const glowTex = (rgb) => paint(128, 128, (g) => { const r = g.createRadialGradient(64, 64, 0, 64, 64, 64); r.addColorStop(0, `rgba(${rgb},.9)`); r.addColorStop(.4, `rgba(${rgb},.35)`); r.addColorStop(1, `rgba(${rgb},0)`); g.fillStyle = r; g.fillRect(0, 0, 128, 128); });
  const glows = [['90,240,255', 30], ['255,225,80', 14], ['90,240,255', 22]].map(([c, s]) => { const m = card(glowTex(c), 3, T3.AdditiveBlending); m.visible = true; m.scale.setScalar(s); return m; });
  const DEG = 180 / Math.PI, BOSS_SIZE = 7.0, FAT = new T3.Matrix4().makeScale(1, 1.55, 1.55);
  function makeBoss(data, sheet) {
    for (const b of data.bones) if (/^(Body|Spine)/.test(b.name)) for (const s of b.swing) { const [ax, deg] = s; if (ax[1]) s[1] = deg * .1; else if (ax[2]) s[1] = deg * .15; }
    boss = new Fish('sea-serpent', data, sheet, 453.6); boss.mesh.visible = true;
    boss.mat.fragmentShader = `uniform sampler2D s;uniform float glow;varying vec3 N,L;varying vec2 T;void main(){vec3 n=normalize(N),e=normalize(L),d=normalize(vec3(.45,.8,.42));vec3 t=texture2D(s,T).rgb;
float l=.88+.12*n.y+.22*max(0.,dot(n,d));vec3 c=t*l*mix(vec3(.62,.62,.95),vec3(1.),glow*.35);float lum=dot(t,vec3(.3,.6,.1));float lit=smoothstep(.12,.3,lum);
float gold=smoothstep(.20,.42,t.r-t.b)*smoothstep(.55,.75,t.r);c=mix(c,vec3(1.,.95,.35),gold*(.55+.45*glow));
float rim=pow(1.-abs(dot(n,e)),3.);c+=vec3(.35,.95,1.)*rim*lit*(.7+.5*glow);c+=vec3(.05,.22,.28)*smoothstep(.45,.85,lum)*glow;gl_FragColor=vec4(min(c,vec3(1.)),1.);}`;
    boss.mat.needsUpdate = true;
    boss.index = Object.fromEntries(data.bones.map((b, i) => [b.name, i]));
    boss.pivots = data.bones.map((b) => b.pivot);
  }
  // where a bone is in the world, from the rows the fish was last posed with
  function boneAt(name, out = V()) { const i = boss.index[name], p = boss.pivots[i], r = boss.rows, o = i * 16; return out.set(r[o] * p[0] + r[o + 1] * p[1] + r[o + 2] * p[2] + r[o + 3], r[o + 4] * p[0] + r[o + 5] * p[1] + r[o + 6] * p[2] + r[o + 7], r[o + 8] * p[0] + r[o + 9] * p[1] + r[o + 10] * p[2] + r[o + 11]).applyMatrix4(boss.mesh.matrix); }
  const bossAt = V();
  function drawBoss(t, Z) {
    const won = sim.phase === 'won' ? t - sim.wonAt : -1, z = CH.bossZ + (won >= 0 ? 14 * ease(0, 1.2, won) : 0);
    // it flees up the course, never more than about 35 degrees off straight ahead, and always slanted across your line of sight
    // so its arches show side by side: head to the right (the open sea), or to the left when you are well off to that side
    const tailX = sim.lane(CH.tailZ, t), left = ease(1, 5, tailX - camX) * ease(1, 7, tailX), yaw = .50 * (2 * left - 1), x = tailX - 30 * Math.sin(yaw);
    // before it throws it looks back over its shoulder
    const say = sim.say ? t - sim.say.at : 9, soon = sim.phase === 'chase' ? 1 - ease(.25, 1.0, sim.next) : 0;
    const turning = Math.max(soon, say < 9 ? 1 - ease(.5, 1.1, say) : 0, sim.phase === 'count' ? 1 - ease(-1.0, -.2, t) : 0);
    const side = yaw > 0 ? 1 : -1, turn = turning * side * 2.3 * DEG;
    // only the head turns: the first joint behind it turns all the way back, so the long body keeps its course
    // three arches run back along the body, and it bends a little from side to side
    const slope = (i) => .85 * Math.cos(i * .74 - t * 3.0) * ease(1, 4, i), neck = (i) => -.60 * ease(1, 3, i) * (1 - ease(4, 8, i));
    const snake = (i) => .24 * Math.sin(i * .40 - t * 1.8) * ease(2, 6, i);
    for (const b of boss.data.bones) { const m = /^Spine(\d+)$/.exec(b.name); if (b.name === 'Body') b.live = [0, 0, turn]; else if (m) { const i = +m[1]; b.live = [0, (slope(i) + neck(i) - slope(i - 1) - neck(i - 1)) * DEG, (snake(i) - snake(i - 1)) * DEG - (i === 1 ? turn : 0)]; } }
    let y = 4.4 + .6 * Math.sin(t * 2.3), pitch = .03 * Math.sin(t * 2.3 + 1.2), roll = .10 * Math.sin(t * 1.1);
    if (won >= 0) { const up = ease(0, 1.0, won) * (1 - ease(1.5, 2.2, won)); y += 11 * up - 14 * ease(1.7, 3.2, won); pitch = .80 * up - .3 * ease(1.7, 2.6, won); roll = .5 * Math.sin(won * 9) * up; }
    bossAt.set(x, y, Z + z);
    boss.mat.uniforms.glow.value = .35 + .3 * Math.sin(t * 5) + (turning > .5 ? .4 : 0);
    boss.put(bossAt, yaw, pitch, roll, BOSS_SIZE, t + 10, [(t + 10) * 2.6, 2.4], 0);
    boss.mesh.matrix.multiply(FAT); boss.mesh.matrixWorldNeedsUpdate = true; boss.mesh.updateMatrixWorld(true);
    // however it coils, the middle of it rides at the waterline: arches show above, the rest is under
    { let sum = 0; const v = V(), e = boss.mesh.matrix.elements; for (let i = 2; i <= 20; i += 2) sum += boneAt('Spine' + i, v).y; e[13] += 3.6 + (won < 0 ? 0 : y - 4.4) - sum / 10; boss.mesh.matrixWorldNeedsUpdate = true; boss.mesh.updateMatrixWorld(true);
      // the tail is the near end, and the wake starts right at it
      boneAt('Spine20', v); if (won < 0) { e[12] += tailX - v.x; e[14] += Z + CH.tailZ - v.z; boss.mesh.matrixWorldNeedsUpdate = true; boss.mesh.updateMatrixWorld(true); } boneAt('Spine20', tailAt); }
    const head = boneAt('Body'), tail = boneAt('Spine20');
    glows[0].position.set(head.x, Math.max(2, head.y), head.z - 3); glows[1].position.copy(head).add(V(0, 2, 1.5)); glows[2].position.set(tail.x, Math.max(1, tail.y), tail.z);
    glows.forEach((g, i) => { g.material.opacity = (won > 1.7 ? 1 - ease(1.7, 2.4, won) : 1) * (i === 1 ? .1 + .4 * turning : .24); });
    // water breaks where the body goes through it
    const p = V(); let n = 0;
    for (let i = 1; i <= 20; i += 1) {
      boneAt('Spine' + i, p); if (p.y > 3.6 || p.y < -4) continue; n++;
      for (let k = 0; k < 9; k++) { const s = i * 31 + k, life = .45 + .3 * rand(s), a = (t / life + rand(s + 2)) % 1, out = (k % 2 ? 1 : -1) * (2.2 + 4.5 * a * rand(s + 3)); puff(p.x + out, Math.max(.1, (2 + 5 * rand(s + 4)) * a * (1 - a) * 2.4), p.z + (rand(s + 5) - .5) * 4 + 7 * a, (.2 + .75 * Math.pow(rand(s + 6), 2)) * Math.sin(Math.PI * a)); }
    }
    for (let k = 0; k < 70; k++) { const life = .5 + .4 * rand(k), a = (t / life + rand(k + 7)) % 1, s = k % 2 ? 1 : -1; puff(sim.lane(z - 18 + 40 * a, t) + s * (2.5 + 7 * a * rand(k + 3)), Math.sin(Math.PI * a) * 2.4 * rand(k + 1), Z + z - 16 + 42 * a * rand(k + 11), (.15 + .5 * rand(k + 2)) * (1 - a)); }
    if (won >= 1.9) { const a = won - 1.9; for (let k = 0; k < 4; k++) splash(V(x + (k - 1.5) * 5, 0, Z + z + (k % 2) * 8 - 4), a - k * .07, 7, k * 19, 50); ring(V(x, 0, Z + z), 8 + a * 30, 1 - a / 1.4); }
    if (won >= 0 && won < 1.7) splash(V(x, 0, Z + z + 6), won, 4, 5, 40);
  }

  // ---------- hazards ----------
  const rockPool = [], markPool = [];
  const markTex = paint(256, 256, (g) => { const r = g.createRadialGradient(128, 128, 0, 128, 128, 126); r.addColorStop(0, 'rgba(20,6,30,.85)'); r.addColorStop(.62, 'rgba(20,6,30,.6)'); r.addColorStop(.66, 'rgba(255,90,60,1)'); r.addColorStop(.8, 'rgba(255,190,60,1)'); r.addColorStop(.84, 'rgba(255,90,60,0)'); g.fillStyle = r; g.fillRect(0, 0, 256, 256); });
  function makeRocks() {
    for (let i = 0; i < 6; i++) {
      const G = piece(['SeaRock', 'Boulder3', 'SeaRock2'][i % 3], [.66, 1.5, .58][i % 3]); G.visible = false; G.traverse((m) => { if (m.isMesh) { m.castShadow = false; m.frustumCulled = false; } }); rockPool.push(G);
      const m = new T3.Mesh(new T3.PlaneGeometry(11, 11).rotateX(-Math.PI / 2), new T3.MeshBasicMaterial({ map: markTex, transparent: true, depthWrite: false })); m.renderOrder = 4; m.visible = false; scene.add(m); markPool.push(m);
    }
  }
  // the whirlpool's own bright arms on top of the dark water
  const swirlU = { t: { value: 0 }, a: { value: 1 } };
  const swirls = [0, 1].map(() => { const m = new T3.Mesh(new T3.CircleGeometry(1, 48).rotateX(-Math.PI / 2), new T3.ShaderMaterial({ uniforms: { t: swirlU.t, a: { value: 1 } }, transparent: true, depthWrite: false, vertexShader: 'varying vec2 p;void main(){p=position.xz;gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.);}',
    fragmentShader: 'varying vec2 p;uniform float t,a;void main(){float d=length(p),an=atan(p.y,p.x),arm=sin(an*3.+log(d+.06)*7.+t*9.);float s=smoothstep(.35,.85,arm)*smoothstep(1.,.6,d)*smoothstep(.12,.34,d);float rim=smoothstep(.07,.0,abs(d-.93));vec3 c=mix(vec3(.004,.006,.05),vec3(.80,.62,1.),s);c=mix(c,vec3(1.),smoothstep(.8,1.,arm)*s);c=mix(c,vec3(.75,.55,1.),rim);float al=max(max(s,rim*.9),smoothstep(.62,.1,d)*.92);gl_FragColor=vec4(c,al*a);\n#include <colorspace_fragment>\n}' })); m.renderOrder = 4; m.visible = false; scene.add(m); return m; });
  // the big wave: a low breaking ridge right across the lane
  const swellU = { t: { value: 0 }, a: { value: 1 } };
  const SWX0 = WAVE_X + 3, SWX1 = CH.xmax + 30, swellGeo = new T3.PlaneGeometry(1, 1, 80, 16);
  { const p = swellGeo.attributes.position, u = swellGeo.attributes.uv;
    for (let i = 0; i < p.count; i++) { const a = u.getX(i), s = u.getY(i), x = mix(SWX0, SWX1, a), C = .34;
      const h = s < C ? Math.pow(Math.sin(s / C * Math.PI / 2), 1.3) : Math.pow(1 - (s - C) / (1 - C), 1.9), z = s < C ? mix(-6, 0, s / C) : mix(0, 9, (s - C) / (1 - C));
      const lip = Math.exp(-Math.pow((s - C - .05) / .09, 2)), lump = 1 + .14 * Math.sin(x * .42) + .07 * Math.sin(x * 1.13 + 2), end = 1 - ease(.82, 1, a);
      p.setXYZ(i, x, CH.swell.tall * 1.18 * h * lump * end, z + 2.4 * lip * end + 1.2 * Math.sin(x * .19)); }
    swellGeo.computeVertexNormals(); }
  const swell = new T3.Mesh(swellGeo, new T3.ShaderMaterial({ uniforms: swellU, transparent: true, side: T3.DoubleSide, vertexShader: 'varying vec2 q;varying float y;void main(){q=uv;y=position.y;gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.);}',
    fragmentShader: `varying vec2 q;varying float y;uniform float t,a;float h(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}float n(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+1.),f.x),f.y);}
void main(){float s=q.y,x=q.x*90.,face=smoothstep(.34,1.,s);
 vec3 c=mix(vec3(.01,.20,.46),vec3(.02,.60,.70),smoothstep(.3,3.6,y));c=mix(c,vec3(.30,.94,.88),smoothstep(3.0,6.2,y));
 float st=n(vec2(x*.8+n(vec2(x*.2,s*4.))*2.,s*4.-t*3.));c=mix(c,vec3(.66,1.,.96),smoothstep(.70,.78,st)*.65*step(.45,s));c=mix(c,c*.72,smoothstep(.62,.70,n(vec2(x*.5+9.,s*3.)))*step(.5,s));
 float edge=n(vec2(x*.35,t*2.5))*.07+n(vec2(x*1.1,t*4.))*.04;
 float crest=smoothstep(.0,.015,s-(.27+edge*.5))*(1.-smoothstep(.0,.015,s-(.37+edge*.8)));
 float claw=smoothstep(.62,.72,n(vec2(x*.9,s*9.-t*5.)))*smoothstep(.38,.42,s)*(1.-smoothstep(.44,.56,s));
 float foot=smoothstep(.55,.66,n(vec2(x*.6,s*30.-t*7.)))*smoothstep(.90,.95,s);
 c=mix(c,vec3(1.),clamp(crest+claw+foot*.8,0.,1.));
 float al=smoothstep(.0,.2,s)*(1.-smoothstep(.96,1.,s))*a;gl_FragColor=vec4(c,max(al,crest*a));}` }));
  swell.frustumCulled = false; swell.renderOrder = 3; swell.visible = false; scene.add(swell);
  function drawHazards(t, Z) {
    for (const m of [...rockPool, ...markPool, ...swirls, swell]) m.visible = false;
    for (const v of seaU.holes.value) v.set(0, 0, 1, 0);
    let ri = 0, pi = 0;
    for (const h of sim.hazards) {
      if (h.type === 'rock' && ri < 6 && rockPool.length) {
        const G = rockPool[(h.id % 6)], M = markPool[ri++]; const u = clamp(h.age / h.wait);
        G.visible = true;
        const tz = h.landed ? h.z : mix(CH.tailZ, h.z, u), tx = h.landed ? h.x : mix(h.fromX, h.x, u);
        G.position.set(tx, ground(h.x, h.z) * u + (h.landed ? -.3 : 20 * 4 * u * (1 - u) - 2 * (1 - u)), Z + tz); G.rotation.set(h.landed ? 0 : u * 6.28, h.id * 2.1, h.landed ? .06 : u * 3.1);
        M.visible = true; M.position.set(h.x, ground(h.x, h.z) + .35, Z + h.z); const s = h.landed ? 1.05 : .55 + .5 * u + .08 * Math.sin(t * 22); M.scale.set(s, 1, s); M.material.opacity = h.landed ? .45 : 1;
        if (!h.landed) for (let k = 1; k < 14; k++) { const v = u - k * .025; if (v > 0) puff(mix(h.fromX, h.x, v) + (rand(k) - .5) * 1.6, 80 * v * (1 - v) - 1, Z + mix(CH.tailZ, h.z, v), .75 * (1 - k / 14)); }
        else for (let k = 0; k < 28; k++) { const a = k / 28 * 6.28, pulse = .5 + .5 * Math.sin(t * 7 + k * 2.2); puff(h.x + Math.cos(a) * 4.2, ground(h.x, h.z) + .2 + pulse * .5, Z + h.z + Math.sin(a) * 3.4, .35 + .4 * rand(k) * pulse); }
      } else if (h.type === 'pool' && pi < 2) {
        const s = ease(0, .5, h.age) * (1 - ease(26, 44, h.z)), m = swirls[pi]; seaU.holes.value[pi].set(h.x, Z + h.z, CH.pool.r * 1.45, s); pi++;
        m.visible = true; m.position.set(h.x, ground(h.x, h.z) + .7, Z + h.z); const r = CH.pool.r * (.4 + .6 * s); m.scale.set(r, 1, r); m.material.uniforms.a.value = s;
        for (let k = 0; k < 46; k++) { const a = k / 46 * 6.28 + t * 5.5 + rand(k), rr = CH.pool.r * (.55 + .55 * rand(k + 9)) * (1 - .35 * ((t * .9 + rand(k)) % 1)); puff(h.x + Math.cos(a) * rr * s, ground(h.x, h.z) + .2 + 1.6 * rand(k + 2) * s, Z + h.z + Math.sin(a) * rr * s, (.2 + .45 * rand(k + 4)) * s); }
      } else if (h.type === 'swell') {
        if (h.age < h.wait) { const a = h.age / h.wait; for (let k = 0; k < 3; k++) splash(V(sim.lane(CH.tailZ, t) + (k - 1) * 9, 0, Z + CH.tailZ + 4), h.age - k * .1, 3 + 2 * a, k * 13 + h.id, 30); continue; }
        const g = ease(0, .45, h.age - h.wait) * (1 - ease(30, 46, h.z)); swell.visible = true; swell.position.set(0, 0, Z + h.z); swell.scale.set(1, .25 + .75 * g, 1); swellU.a.value = g;
        for (let k = 0; k < 110; k++) { const x = mix(SWX0 + 6, SWX1 - 12, rand(k)), a = (t * (1.3 + rand(k + 1)) + rand(k + 2)) % 1; puff(x + (rand(k + 6) - .5), (CH.swell.tall * (1 + .16 * Math.sin(x * .55)) + .2 + 2.4 * a * (1 - a) * rand(k + 3) * 2 - a * a * 2.5) * g, Z + h.z + 1.8 + 1.2 * Math.sin(x * .19) + a * 2.6 * rand(k + 4), (.10 + .45 * Math.pow(rand(k + 5), 2)) * g * (1 - a * .6)); }
      }
    }
  }

  // ---------- one frame ----------
  const UPV = V(0, 1, 0), tmpN = V(), qa = new T3.Quaternion(), qb = new T3.Quaternion(), proj = V();
  const colA = new T3.Color(), colB = new T3.Color();
  const lerpC = (target, a, b, k) => { colA.set(a); colB.set(b); target.copy(colA).lerp(colB, k); };
  let shake = 0, camX = 4, camPZ = 0, lastDraw = null;
  function flashAt(t) { if (reduce || sim.phase === 'won') return { f: 0, n: 0 }; let f = 0, n = 0; for (let k = 0; k < 16; k++) { const at = 1.6 + k * 6 + 1.6 * rand(k + sim.seed), a = t - at; if (a >= 0 && a < .7) { f = ease(0, .09, a) * (1 - ease(.12, .7, a)); n = k; } } return { f, n }; }
  function draw() {
    if (!ready) return;
    const t = sim.t, Z = -sim.dist, won = sim.phase === 'won' ? t - sim.wonAt : -1, clear = won < 0 ? 0 : ease(.15, 2.1, won), me0 = sim.riders[0];
    const dt = lastDraw === null || t < lastDraw ? 1 : t - lastDraw; lastDraw = t;
    // camera behind the player, over the lane
    const want = mix(me0.x, sim.lane(0, t), .3) * .86 + 1.2;
    camX += (want - camX) * Math.min(1, dt * 3.2); camPZ += (Math.min(1.5, me0.z) - camPZ) * Math.min(1, dt * 2.5);
    shake = sim.events.reduce((s, e) => e.type === 'hit' && e.who === 0 ? Math.max(s, 1 - (t - e.t) / .5) : e.type === 'won' ? Math.max(s, .6 * (1 - Math.abs(t - e.t - 1.9) / .5)) : s, 0);
    if (reduce) shake = 0;
    const up = won < 0 ? 0 : ease(0, 1, won) * (1 - ease(2.6, 3.6, won));
    from.set(Math.max(WAVE_X + 24, camX), 28.5 + 1 * up, Z + 30 + camPZ * .55);
    to.set(from.x * .66 + sim.lane(CH.bossZ, t) * .3 - .8, 11.4 + 2.6 * up, Z - 30 + camPZ * .3);
    cam.position.copy(from); if (shake > 0) cam.position.add(V(Math.sin(t * 71) * .6 * shake, Math.cos(t * 57) * .45 * shake, 0)); cam.lookAt(to);
    puffN = 0; ringN = 0; for (const r of rings) r.visible = false;

    // sky, light and water
    const fl = flashAt(t), f = fl.f * (1 - clear);
    lerpC(skyU.a.value, pal.storm.top, pal.clear.top, clear); lerpC(skyU.m.value, pal.storm.mid, pal.clear.mid, clear); lerpC(skyU.b.value, pal.storm.low, pal.clear.low, clear); skyU.flash.value = f;
    lerpC(scene.fog.color, pal.storm.fog, pal.clear.fog, clear); wave.u.fogC.value.copy(scene.fog.color); wave.u.fogD.value.set(mix(150, 420, clear), mix(900, 1700, clear));
    wave.u.dark.value = .30 * (1 - clear); wave.u.flash.value = f * .45; seaU.dark.value = 1 - clear - f * .5; seaU.deepC.value = 1 - .7 * clear;
    cloudMats.forEach((m, k) => { lerpC(m.color, ['#5b5aa8', '#4a4a94', '#6c6fbc'][k], '#ffffff', clear); m.color.multiplyScalar(1 + f * 1.4); m.opacity = 1 - clear; });
    clouds.visible = clear > .01; for (const c of clouds.children) c.material.opacity = .95 * clear;
    lerpC(dollU.dim.value, '#e6e9ff', '#ffffff', clear);
    sun.intensity = 1.7 + .5 * clear + f * 1.5; lerpC(sun.color, '#cfd8ff', '#fff3dc', clear);
    for (const l of scene.children) if (l.isHemisphereLight) { l.intensity = 1.75 + .25 * clear; lerpC(l.color, '#c4ccff', '#e2f4ff', clear); lerpC(l.groundColor, '#6c6488', '#c9b79a', clear); }
    sun.position.set(0, 0, Z).addScaledVector(sunWay, 120); sun.target.position.set(0, 0, Z);
    sky.position.set(from.x, 0, from.z); storm.position.set(from.x, 0, from.z);
    bolts.forEach((b, i) => { b.visible = f > .02 && i === fl.n % 3; if (b.visible) b.position.set(from.x + [-160, 330, 560][(fl.n * 2 + 1) % 3], 40, from.z - 1100); }); boltMat.opacity = f; boltGlow.opacity = f * .5;
    rainU.t.value = t + 100; rainU.at.value.copy(from); rainU.a.value = .42 * (1 - clear); rain.visible = clear < .98;
    sea.position.set(0, 0, Math.round(Z / 200) * 200);
    seaU.t.value = t + 20; wave.set(WAVE_X, Z + OFF_Z, t + 20); wave.spray(.55);
    // the soft mist, tinted for the storm; the lip that throws it is behind the camera, so it hangs along the foot of the wall ahead
    colA.set('#8f9fd6').lerp(colB.set('#ffffff'), clear); wave.mist(.7, colA);
    wave.fog.forEach((m, i) => { const a = (rand(i * 9.7) + t * .22) % 1, z = -175 + 150 * a; m.position.set(WAVE_X + 1 + 9 * rand(i * 2.9), 2 + 7 * rand(i * 4.3), Z + z); const w = 9 + 12 * rand(i * 6.1); m.scale.set(w, w * .6, 1); m.material.opacity = .5 * Math.sin(Math.PI * a); });

    laneU.t.value = t; laneU.on.value += ((me0.inWake ? 1 : 0) - laneU.on.value) * Math.min(1, dt * 8); laneU.a.value = sim.phase === 'count' ? .5 : 1 - (won < 0 ? 0 : ease(0, 1.2, won));
    drawBoss(t, Z);
    drawLane(t, Z); lane.visible = laneU.a.value > .01;
    drawHazards(t, Z);
    swirlU.t.value = t;

    // riders, their boards and their glowing tracks
    sim.riders.forEach((r, i) => {
      const o = riders[i], gy = ground(r.x, r.z), air = r.h > .25, hurt = r.stun > 1.4;
      normal(r.x, r.z, tmpN);
      const bob = air ? 0 : .12 * Math.sin(t * 7 + i * 2.3);
      o.G.position.set(r.x, gy + r.h + .55 + bob, Z + r.z); qa.setFromUnitVectors(UPV, tmpN); if (air) qa.slerp(qb.identity(), ease(0, 3, r.h));
      o.G.quaternion.copy(qa).multiply(qb.setFromAxisAngle(UPV, -r.vx * .016));
      o.lean.rotation.set(air ? .16 * clamp(r.vy / CH.jump, -1, 1) : 0, hurt ? Math.sin((CH.stun - r.stun) * 7) * 1.3 * ease(1.4, 2.2, r.stun) : 0, -r.vx * .011 + (hurt ? Math.sin(t * 17) * .25 : 0));
      const pose = hurt ? 2 : air ? 1 : 0;
      if (i === 0) { const p = mixPose(RIDE, pose ? POSES[pose] : RIDE, 1); if (!pose) { p.hip[1] += .08 * Math.sin(t * 7); p.lean -= r.vx * .002; p.handR[1] += .25 * Math.sin(t * 5); p.handL[1] -= .25 * Math.sin(t * 5); } stand(p); mood(hurt ? 'awe' : air ? 'grit' : 'calm'); me.position.set(0, .12, 0); }
      else o.dolls.forEach((d, k) => { d.visible = k === pose; d.position.y = .12; });
      o.deck.position.set(0, air ? .7 : 0, 0);
      o.shadow.position.set(r.x, gy + .4, Z + r.z); o.shadow.quaternion.setFromUnitVectors(UPV, tmpN); o.shadow.material.opacity = 1 - r.h / 10;
      // track
      const rows = [], pts = [{ x: r.x, z: Z + r.z + 2.4, h: r.h, rz: r.z + 2.4, d: sim.dist }, ...r.trail.filter((p) => p.z > Z + r.z + 2.8)];
      pts.forEach((p, k) => { const rz = p.z - Z, age = k / 24, y = ground(p.x, rz) + p.h + .5, a = pts[Math.max(0, k - 1)], b = pts[Math.min(pts.length - 1, k + 1)], dx = b.x - a.x, dz = b.z - a.z || 1, len = Math.hypot(dx, dz) || 1; normal(p.x, rz, tmpN); const side = V(-dz / len, 0, dx / len); side.addScaledVector(tmpN, -side.dot(tmpN)).normalize(); rows.push({ p: V(p.x, y, p.z), side, a: Math.max(0, 1 - age) * (1 - .75 * ease(3, 15, rz)) }); });
      o.track.draw(rows, i ? 1.05 : 1.25);
      // spray at the tail of the board
      if (!air) for (let k = 0; k < (i ? 7 : 12); k++) { const a = (t * 3 + rand(i * 9 + k)) % 1, s = k % 2 ? 1 : -1; puff(r.x + s * (.8 + 2.4 * a * rand(k + i)) - r.vx * .06 * a, gy + .4 + 3 * a * (1 - a) * (1 + Math.abs(r.vx) * .03), Z + r.z + 3 + 4 * a, (.12 + .22 * rand(k * 3 + i)) * (1 - a)); }
    });
    for (const e of sim.events) {
      const a = t - e.t; if (a > 1.2) continue; const z = e.z - sim.dist + CH.speed * 0 + (sim.dist - e.d) * 0;
      if (e.type === 'hit') { splash(V(e.x, ground(e.x, e.z), Z + e.z + 4 * a), a, 1.8, e.who * 7, 30); ring(V(e.x, 0, Z + e.z), 2 + a * 9, 1 - a / .9); }
      else if (e.type === 'land') { splash(V(e.x, ground(e.x, e.z), Z + e.z + 1), a, .5, e.who * 3, 14); }
      else if (e.type === 'splash') { const wz = -e.d + e.z + CH.rock.speed * 0; splash(V(e.x, ground(e.x, e.z), wz), a, e.big * 2.2, 11, 34); ring(V(e.x, 0, wz), 3 + a * 12, 1 - a / 1.1); }
    }
    puffs.count = puffN; puffs.instanceMatrix.needsUpdate = true;
    R.render(scene, cam);
    drawHud(t, won);
  }

  // ---------- words on the screen ----------
  const bar = q('.fill'), count = q('.count'), inEl = q('.inwake'), chip = q('.chip'), timeEl = q('.time'), sayEl = q('.say'), cd = q('.cd'), card2 = q('.card'), mine = q('.mine'), eggs = [...el.querySelectorAll('.eggs .egg')], steps = [...el.querySelectorAll('.eggs b')], panel = q('.top'), bottom = q('.me');
  const text = (e, s) => { if (e.textContent !== s) e.textContent = s; };
  const EGG_NAMES = ['Storm Egg shard', 'Storm Egg', 'Big Storm Egg', 'Golden Storm Egg'];
  function drawHud(t, won) {
    const r = sim.riders[0], live = sim.phase === 'chase', shown = sim.done;
    bar.style.width = (sim.bar * 100).toFixed(1) + '%';
    text(count, `${sim.inside} of 8 in the wake`);
    text(chip, r.inWake ? 'In the wake' : r.stun > 0 ? 'Knocked back!' : 'Out of the wake'); chip.dataset.in = r.inWake ? 1 : 0; chip.style.visibility = live ? 'visible' : 'hidden'; panel.dataset.in = r.inWake ? 1 : 0;
    const left = Math.max(0, Math.ceil(CH.limit - Math.max(0, sim.phase === 'won' ? sim.wonAt : t))); text(timeEl, `${Math.floor(left / 60)}:${String(left % 60).padStart(2, '0')}`);
    const need = [0, CH.big, CH.gold]; need[0] = 5;
    eggs.forEach((e, i) => { const on = r.wake >= need[i]; e.dataset.on = on ? 1 : 0; const prev = i ? need[i - 1] : 0; e.style.setProperty('--p', clamp((r.wake - prev) / (need[i] - prev))); });
    text(mine, `${Math.floor(r.wake)} s in the wake`);
    const s = sim.say && t - sim.say.at < (sim.say.type === 'swell' ? 2.6 : 1.6) && live ? sim.say.type : '';
    text(sayEl, s === 'rock' ? 'Rocks!' : s === 'pool' ? 'Whirlpool!' : s === 'swell' ? 'Big wave! Jump!' : ''); sayEl.style.display = s ? '' : 'none'; sayEl.dataset.k = s;
    const c = sim.phase === 'count' ? String(Math.ceil(-t)) : t < .9 && live ? 'Chase it!' : won >= 0 && won < 3.2 ? 'You beat it!' : sim.phase === 'lost' && !shown ? 'It got away!' : '';
    text(cd, c); cd.style.display = c ? '' : 'none'; cd.dataset.k = sim.phase === 'count' ? 'n' : 'w';
    bottom.style.display = shown ? 'none' : ''; panel.style.display = shown || won >= 0 ? 'none' : ''; q('.jump').style.display = shown ? 'none' : ''; if (shown) letGo();
    if (shown && card2.hidden) { const k = sim.egg(); card2.hidden = false; card2.dataset.egg = k; text(q('.card h2'), sim.phase === 'won' ? 'You beat the Storm Serpent!' : 'It got away!'); text(q('.card h3'), sim.phase === 'won' ? `You got a ${EGG_NAMES[k]}!` : 'Everyone keeps a Storm Egg shard.'); text(q('.card p'), `You stayed in the wake for ${Math.floor(r.wake)} seconds.`); if (!manual) q('.again').focus({ preventScroll: true }); }
    if (!shown) card2.hidden = true;
    // names over heads
    const taken = [];
    sim.riders.forEach((rd, i) => {
      const o = riders[i]; proj.copy(o.G.position); proj.y += (i ? 6.6 : 6.9) + (rd.h > .25 ? 1.4 : 0); proj.project(cam);
      const x = (proj.x + 1) / 2 * HW, y = (1 - proj.y) / 2 * HH, vis = !shown && won < .3 && proj.z < 1 && x > 20 && x < HW - 20 && y > 160 && y < HH - 20;
      o.tag.style.display = vis ? '' : 'none'; let ty = y; if (vis) { for (let k = 0; k < 8; k++) { const hit = taken.find((b) => Math.abs(b[0] - x) < 56 && Math.abs(b[1] - ty) < 27); if (!hit) break; ty = hit[1] - 28; } taken.push([x, ty]); o.tag.style.transform = `translate(${x}px,${ty}px) translate(-50%,-100%)`; }
    });
  }

  // ---------- controls, the same as the normal ride ----------
  // Hold the left or right half to lean that way; a quick tap is a nudge of about 4 studs; the last finger or key pressed wins.
  const NUDGE = 11; // a press counts for at least this many steps: about 4 studs across
  const held = new Map(), swipes = new Map(); let nudge = { way: 0, left: 0 }, jumpNext = false;
  const press = (id, way) => { held.delete(id); held.set(id, way); nudge = { way, left: NUDGE }; lit(); };
  const release = (id) => { swipes.delete(id); if (held.delete(id)) lit(); };
  const steer = () => (nudge.left > 0 ? nudge.way : [...held.values()].pop() || 0);
  const lit = () => { const s = steer(); q('.edge.l').dataset.on = s < 0 ? 1 : 0; q('.edge.r').dataset.on = s > 0 ? 1 : 0; };
  const letGo = () => { held.clear(); swipes.clear(); nudge.left = 0; lit(); };
  const down = (e) => {
    if (e.target.closest('.card')) return; e.preventDefault(); root.focus({ preventScroll: true }); auto = false;
    if (e.target.closest('.jump')) { jumpNext = true; return; }
    const rc = root.getBoundingClientRect();
    swipes.set(e.pointerId, { x: e.clientX, y: e.clientY, at: e.timeStamp }); try { root.setPointerCapture(e.pointerId); } catch (x) {}
    press(e.pointerId, e.clientX - rc.left < rc.width / 2 ? -1 : 1);
  };
  // a quick swipe up jumps, and that finger then stops steering
  const move = (e) => { const s = swipes.get(e.pointerId); if (!s) return; const up = s.y - e.clientY; if (up > 44 && up > 1.4 * Math.abs(e.clientX - s.x) && e.timeStamp - s.at < 500) { jumpNext = true; nudge.left = 0; release(e.pointerId); lit(); } };
  const upp = (e) => release(e.pointerId);
  const KEYS = ['a', 'd', 'arrowleft', 'arrowright', ' '];
  const kd = (e) => { const k = e.key.toLowerCase(); if (!KEYS.includes(k) || (e.target !== root && e.target.closest && e.target.closest('.card'))) return; e.preventDefault(); auto = false; if (e.repeat) return; if (k === ' ') jumpNext = true; else press(k, k === 'a' || k === 'arrowleft' ? -1 : 1); };
  const ku = (e) => release(e.key.toLowerCase());
  const blur = (e) => { if (!e.relatedTarget || !root.contains(e.relatedTarget)) letGo(); };
  const menu = (e) => e.preventDefault();
  const hadTab = root.getAttribute('tabindex'); if (hadTab === null) root.tabIndex = 0;
  const LISTEN = [['pointerdown', down], ['pointermove', move], ['pointerup', upp], ['pointercancel', upp], ['lostpointercapture', upp], ['keydown', kd], ['keyup', ku], ['focusout', blur], ['contextmenu', menu]];
  for (const [n, f] of LISTEN) root.addEventListener(n, f);
  const restart = (seed) => { sim.reset(seed); jumpNext = false; letGo(); camX = 4; camPZ = 0; lastDraw = null; card2.hidden = true; };
  q('.again').addEventListener('click', () => { restart(sim.seed + 1); root.focus({ preventScroll: true }); });

  const tick = () => { sim.step({ steer: steer(), jump: jumpNext }, auto); jumpNext = false; if (nudge.left > 0 && --nudge.left === 0) lit(); };
  let last = 0, acc = 0;
  const loop = (now) => {
    if (!alive) return; raf = requestAnimationFrame(loop);
    if (document.hidden || manual) { last = 0; return; }
    acc += last ? Math.min(.1, (now - last) / 1000) : 0; last = now;
    let n = 0; while (acc >= CH.step) { tick(); acc -= CH.step; n++; }
    // the last picture stays up once the result has had time to settle
    if (n && !(sim.done && lastDraw !== null && sim.t - (sim.wonAt ?? sim.lostAt) > 8)) draw();
  };

  const load = async () => {
    const json = async (n) => { const r = await fetch(urls[n]); if (!r.ok) throw new Error(n); return r.json(); };
    const tex = (n, srgb) => new Promise((ok, no) => new T3.TextureLoader().load(urls[n], (x) => { x.flipY = false; x.anisotropy = 4; if (srgb) { x.colorSpace = T3.SRGBColorSpace; x.wrapS = x.wrapT = T3.RepeatWrapping; } ok(x); }, undefined, () => no(new Error(n))));
    const [map, data, nature, sheet] = await Promise.all([json('map.json'), json('serpent.json'), tex('trim-nature.webp', 1), tex('sheet-sea-serpent.webp')]);
    if (!alive) return;
    await loadMap(map, { wood: nature, nature, sea: nature }); makeRocks(); makeBoss(data, sheet);
    fit(); ready = true; q('.load').remove(); draw(); raf = requestAnimationFrame(loop);
  };
  fit();
  const done = load().catch((e) => { console.error(e); const l = q('.load'); if (l) l.textContent = 'The game could not load here.'; });

  const api = {
    ready: done, get sim() { return sim; }, draw, restart, hideRiders() { riders.forEach((o) => { o.G.visible = o.track.core.mesh.visible = o.shadow.visible = false; o.G.position.y = -99; }); R.render(scene, cam); }, get boss() { return boss; }, boneAt: (n) => boneAt(n).toArray().map((v) => +v.toFixed(1)),
    manual(on = true) { manual = on; }, auto(on = true) { auto = on; },
    // run the chase forward without waiting, for stills and tests
    run(seconds, until) { const n = Math.round(seconds / CH.step); for (let i = 0; i < n; i++) { tick(); if (i % 6 === 5) { if (until && until(sim)) break; draw(); } } draw(); return sim.t; },
    step(input, seconds) { for (let i = 0; i < Math.round(seconds / CH.step); i++) sim.step(input, false); draw(); },
    info: () => ({ calls: R.info.render.calls, triangles: R.info.render.triangles, puffs: puffN }),
  };
  return {
    api,
    stop() {
      if (!alive) return; alive = false; cancelAnimationFrame(raf); ro.disconnect(); for (const [n, f] of LISTEN) root.removeEventListener(n, f); if (hadTab === null) root.removeAttribute('tabindex');
      scene.traverse((o) => { o.geometry?.dispose(); for (const m of [].concat(o.material || [])) { for (const k in m.uniforms || {}) m.uniforms[k].value?.isTexture && m.uniforms[k].value.dispose(); m.map?.dispose(); m.dispose(); } });
      R.dispose(); R.forceContextLoss(); el.remove(); style.remove();
    },
  };
}

const EGG = (a, b, c) => `<svg viewBox="0 0 60 72" aria-hidden="true"><path class="shell" d="M30 3C15 3 5 27 5 44c0 16 11 25 25 25s25-9 25-25C55 27 45 3 30 3Z" fill="${a}" stroke="#4a2d1a" stroke-width="4"/><path d="M8 45l9-7 8 8 9-9 8 8 11-7v9l-11 8-8-8-9 9-8-8-9 6Z" fill="${b}"/><path d="M33 9l-9 17h7l-4 13 14-19h-8l5-11Z" fill="${c}" stroke="#4a2d1a" stroke-width="1.5"/><ellipse cx="18" cy="25" rx="4" ry="8" transform="rotate(28 18 25)" fill="#fff" opacity=".7"/></svg>`;
const EGGS = [EGG('#7fb8ff', '#3a5bd9', '#ffe45c'), EGG('#b98cff', '#5f36c9', '#8ff6ff'), EGG('#ffd34d', '#f08a1d', '#fff8d6')];
const HUD_HTML = `<canvas></canvas>
<div class="hud">
<div class="edge l"></div><div class="edge r"></div>
<div class="tags"></div>
<div class="panel top"><div class="row"><h1>Storm Serpent</h1><span class="chip">Out of the wake</span><span class="time">1:15</span></div><div class="bar"><div class="fill"></div></div><div class="count">0 of 8 in the wake</div></div>
<div class="say" style="display:none"></div>
<div class="cd"></div>
<div class="panel me"><div class="eggs">${['Storm Egg', 'Big Storm Egg', 'Golden Storm Egg'].map((n, i) => `<div class="egg" data-on="0"><i>${EGGS[i]}</i><u></u><b>${n.replace(' Storm', '<br>Storm').replace('Storm Egg', i ? 'Storm Egg' : 'Storm<br>Egg')}</b></div>`).join('')}</div><div class="mine">0 s in the wake</div></div>
<button type="button" class="btn jump" aria-label="Jump"><svg viewBox="0 0 40 40"><path d="M6 24 20 9l14 15" /></svg><span>Jump</span></button>
<div class="card panel" hidden><h2></h2><div class="prize">${EGGS.map((e, i) => `<i class="e${i + 1}">${e}</i>`).join('')}<i class="e0">${EGG('#c9d4e8', '#8a97b8', '#fff')}</i></div><h3></h3><p></p><button type="button" class="again">Play again</button></div>
<div class="load">Loading the storm...</div>
</div>`;
const HUD_CSS = `.brc{position:absolute;inset:0;overflow:hidden;background:#23275c;touch-action:none;user-select:none;-webkit-user-select:none;-webkit-tap-highlight-color:transparent;font-family:Fredoka,'Fredoka One',system-ui,sans-serif;font-weight:600}
.brc canvas{position:absolute;inset:0;width:100%;height:100%;display:block}
.brc .hud{position:absolute;left:0;top:0;transform-origin:0 0;color:#422a1a}
.brc .panel{background:rgba(255,250,238,.80);border:3px solid #4a2d1a;border-radius:22px;box-sizing:border-box;box-shadow:0 6px 0 rgba(30,15,50,.35)}
.brc .top{position:absolute;left:50%;top:18px;width:660px;margin-left:-330px;padding:10px 26px 10px}
.brc .row{display:flex;align-items:center;gap:14px}
.brc h1{margin:0;font-size:40px;line-height:46px;white-space:nowrap;flex:1}
.brc .chip{font-size:24px;line-height:36px;padding:0 16px;border-radius:20px;background:#8d879c;color:#fff;white-space:nowrap;border:3px solid #4a2d1a}
.brc .chip[data-in="1"]{background:#12c7d8;color:#07323f;box-shadow:0 0 22px #6ff4ff}
.brc .time{font-size:32px;min-width:74px;text-align:right;font-variant-numeric:tabular-nums}
.brc .bar{height:36px;margin:6px 0 4px;border:3px solid #4a2d1a;border-radius:20px;background:#4b3a63;overflow:hidden}
.brc .fill{height:100%;width:0;border-radius:16px;background:linear-gradient(#fff6b0,#ffd23c 45%,#f7971b)}
.brc .top[data-in="1"] .fill{background:linear-gradient(#e6fffd,#4ff0f0 45%,#12b8d8)}
.brc .count{font-size:26px;line-height:30px;text-align:center}
.brc .say{position:absolute;left:50%;top:180px;transform:translateX(-50%);white-space:nowrap;font-size:36px;line-height:46px;padding:0 26px;border-radius:40px;border:4px solid #4a2d1a;background:#ffcf3a;color:#422a1a;box-shadow:0 6px 0 rgba(30,15,50,.35)}
.brc .say[data-k="pool"]{background:#d5bcff}.brc .say[data-k="swell"]{background:#aef7f6}
.brc .cd{position:absolute;left:0;right:0;top:250px;text-align:center;font-size:190px;line-height:220px;color:#fff6d6;-webkit-text-stroke:14px #3a2013;paint-order:stroke fill;text-shadow:0 10px 0 rgba(20,10,40,.45);pointer-events:none}
.brc .cd[data-k="w"]{font-size:118px;top:30px}
.brc .me{position:absolute;left:24px;bottom:22px;width:372px;padding:10px 10px 8px}
.brc .eggs{display:flex;gap:6px}
.brc .egg{flex:1;display:flex;flex-direction:column;align-items:center}
.brc .egg i{width:58px;height:70px;filter:grayscale(1) brightness(.85);opacity:.55}
.brc .egg i svg,.brc .prize svg{width:100%;height:100%;display:block}
.brc .egg[data-on="1"] i{filter:drop-shadow(0 0 9px #fff19a);opacity:1;transform:scale(1.08)}
.brc .egg u{width:78px;height:10px;border:2px solid #4a2d1a;border-radius:8px;margin:4px 0 3px;background:linear-gradient(90deg,#17c3d4 calc(var(--p,0)*100%),#d9d0c4 0)}
.brc .egg b{font-size:19px;line-height:21px;text-align:center;font-weight:600}
.brc .mine{font-size:25px;line-height:32px;text-align:center;margin-top:4px}
.brc .btn{position:absolute;width:150px;height:150px;border-radius:50%;border:4px solid #4a2d1a;background:rgba(255,250,238,.66);color:#422a1a;font:inherit;font-size:28px;display:flex;flex-direction:column;align-items:center;justify-content:center;padding:0;cursor:pointer;box-shadow:0 7px 0 rgba(30,15,50,.35),inset 0 6px 14px rgba(255,255,255,.7);touch-action:none}
.brc .btn svg{width:56px;height:56px;fill:none;stroke:#422a1a;stroke-width:7;stroke-linecap:round;stroke-linejoin:round}
.brc .btn:active{background:rgba(255,213,70,.92);transform:translateY(4px)}
.brc .edge{position:absolute;top:0;bottom:0;width:150px;opacity:0;transition:opacity .12s;pointer-events:none}
.brc .edge[data-on="1"]{opacity:1}
.brc .edge.l{left:0;background:linear-gradient(90deg,rgba(255,246,200,.34),rgba(255,246,200,0))}
.brc .edge.r{right:0;background:linear-gradient(270deg,rgba(255,246,200,.34),rgba(255,246,200,0))}
.brc .jump{right:30px;bottom:30px;width:176px;height:176px;font-size:34px;background:rgba(255,214,80,.82)}
.brc .tag{position:absolute;left:0;top:0;font-size:17px;line-height:21px;padding:0 8px;white-space:nowrap;color:#fff;background:rgba(36,20,44,.72);border-radius:12px;border-bottom:4px solid var(--c);pointer-events:none}
.brc .tag.you{font-size:23px;line-height:27px;background:#ffd23c;color:#422a1a;border:3px solid #4a2d1a}
.brc .card{position:absolute;left:50%;top:50%;width:700px;transform:translate(-50%,-50%);padding:26px 30px 30px;text-align:center}
.brc .card[hidden]{display:none}
.brc .card h2{margin:0;font-size:46px;line-height:54px}.brc .card h3{margin:0;font-size:33px;line-height:44px}.brc .card p{margin:6px 0 20px;font-size:28px}
.brc .prize{height:216px;margin:12px 0;display:flex;justify-content:center;filter:drop-shadow(0 0 26px #ffe680)}
.brc .prize i{display:none;width:180px;height:216px}
.brc .card[data-egg="0"] .e0,.brc .card[data-egg="1"] .e1,.brc .card[data-egg="2"] .e2,.brc .card[data-egg="3"] .e3{display:block}
.brc .again{font:inherit;font-size:36px;min-height:88px;padding:0 54px;border-radius:44px;border:4px solid #4a2d1a;background:#5ed65a;color:#173a12;cursor:pointer;box-shadow:0 7px 0 #2f7a2c}
.brc .load{position:absolute;left:0;right:0;top:45%;text-align:center;font-size:44px;color:#fff}`;
