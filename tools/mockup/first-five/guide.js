// The first five minutes, as directed shots in the gameplay film's own world. gdraw(s) shows real second s.
LEVELS.first = LEVELS.second = { ...LEVELS.easy, blocks: { ...LEVELS.easy.blocks, gap: [54, 46], kinds: ['rock', 'crates', 'rock'] } };
TIERS.first = { ...TIERS.easy, chase: [7, .85], wait: 1.0, flight: 1.2, power: .92, kg: 14, worth: 4e4, purse: 0, hop: 1.7, zone: 'Reef', rest: .42 };
TIERS.second = { ...TIERS.first, rarity: 'Uncommon', fish: 'pufferfish', name: 'Pufferfish', kg: 21, worth: 2e5, color: '#8fe36b', show: [.62, .42], home: .62 };
window.HELDYAW = .95; const P0 = { rider, poseAt, shoot, lay_blocks, screen, mood };
const at3 = (list, x) => { let i = 0; while (i < list.length - 2 && x > list[i + 1][0]) i++; const [a, ...p] = list[i], [b, ...q] = list[i + 1], k = ease(a, b, x); return p.map((v, n) => mix(v, q[n], k)); };
let S = null, u = 0, tt = 0; // the shot now showing, seconds into it, and the film's own time
const WALK = 3.3;
// a gold light standing on the end of the dock
const beam = new T3.Group(); scene.add(beam);
{ const g = new T3.CylinderGeometry(1.75, 1.75, 9, 40, 1, true); const m = new T3.ShaderMaterial({ transparent: true, depthWrite: false, side: T3.DoubleSide, uniforms: { a: { value: 1 } }, vertexShader: 'varying float y;void main(){y=position.y/9.+.5;gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.);}', fragmentShader: 'varying float y;uniform float a;void main(){gl_FragColor=vec4(1.,.80,.22,pow(1.-y,1.5)*a*.85);}' }); const c = new T3.Mesh(g, m); c.position.y = 4.5; beam.add(c); beam.m = m;
  const ringM = new T3.MeshBasicMaterial({ color: '#ffc928', transparent: true, depthWrite: false }); const r = new T3.Mesh(new T3.RingGeometry(1.45, 1.85, 56).rotateX(-Math.PI / 2), ringM); r.position.y = .10; r.renderOrder = 3; beam.add(r); const f = new T3.Mesh(new T3.CircleGeometry(1.45, 48).rotateX(-Math.PI / 2), new T3.MeshBasicMaterial({ color: '#ffe27a', transparent: true, opacity: .45, depthWrite: false })); f.position.y = .08; beam.add(f); beam.r = r; beam.position.set(0, DOCK_Y, -DOCK); }

// where the player walks: off the island, down the path, along the dock
const PATH = [[0, -.6, 3.05, -208], [.10, 0, 3.2, -211], [.26, 0, 4, -217], [1, 0, 4, -DOCK]];
const walkAt = (k) => { const n = k * (PATH.length - 1); let i = 0; while (i < PATH.length - 2 && k > PATH[i + 1][0]) i++; const a = PATH[i], b = PATH[i + 1], q = clamp((k - a[0]) / (b[0] - a[0])); return V(mix(a[1], b[1], q), mix(a[2], b[2], q), mix(a[3], b[3], q)); };
rider = (t) => {
  if (S?.rider) { const r = S.rider(u); return { r: -r.p.z, yaw: 0, pitch: 0, roll: 0, air: 0, on: 0, head: 0, ...r }; }
  return P0.rider(t);
};
const stride = (a, k) => { // k: 0 standing, 1 running
  const s = Math.sin(a), c = Math.cos(a), w = POSE.wait, up = Math.abs(c) * .16 * k;
  return { ...w, hip: [w.hip[0], w.hip[1] + up - .08 * k, w.hip[2]], lean: mix(0, -.20, k), twist: mix(-.12, .16 * s, k), free: k, handL: [-1.15, 2.35 + .25 * Math.abs(s), 1.05 * s * k - .1], handR: [.95, 2.75, -1.05 - .35 * s * k],
    footL: [-.45, Math.max(0, c) * .75 * k, mix(-.1, -1.15 * s, k)], footR: [.45, Math.max(0, -c) * .75 * k, mix(.25, 1.15 * s, k)], rodE: 1.05, rodS: .12 };
};
poseAt = (t) => S?.pose ? S.pose(u, t) : P0.poseAt(t);
shoot = (t, R, F) => { P0.shoot(t, R, F); if (S?.cam) { const [a, b, c, d, e, f, g, h = 0] = S.cam(u, R); from.set(a, b, c); to.set(d, e, f); fov = g; tilt = h; } };
lay_blocks = (t, r) => { P0.lay_blocks(t, r); S?.fx?.(u, t); };
mood = (n) => P0.mood(S?.mood?.(u) || n);

// ---------- the reel: pull it in while it rests, give it line while it fights ----------
const REEL_T = 6.6, FIGHTS = [[1.9, 3.3], [4.5, 5.4]], WRONG = [2.15, 2.75];
const wild = (x) => FIGHTS.reduce((s, [a, b]) => s + ease(a - .10, a + .12, x) * (1 - ease(b - .25, b, x)), 0), warn = (x) => FIGHTS.reduce((s, [a]) => s + ease(a - .5, a - .3, x) * (1 - ease(a, a + .1, x)), 0);
const holding = (x) => (x > .55 && x < WRONG[1]) || (x > 3.55 && x < 4.45) || x > 5.65;
const away = (() => { const L = []; let d = 84; for (let i = 0; i < REEL_T * 60 + 2; i++) { const x = i / 60, w = wild(x), v = w > .5 ? (holding(x) ? 1 : 13) : holding(x) ? -30 : 0; d = Math.max(17, d + v / 60); L.push(d); } return L; })();
const far_at = (x) => { const i = clamp(x * 60, 0, away.length - 1), n = Math.floor(i); return mix(away[n], away[Math.min(n + 1, away.length - 1)], i - n); };
const side_at = (x) => 5 * Math.sin(x * 1.15 + .4) + 3.2 * wild(x) * Math.sin(x * 7);
const fishAt = (x) => V(side_at(x), .1, -DOCK - far_at(x));

const say = (s, a, over = .22) => { text('say', s); put('say', clamp(a / .1), `scale(${pop(a, over)})`); };
const quiet = () => { for (const e of $('hud').children) { e.style.visibility = 'hidden'; e.style.opacity = 0; } $('fade').style.visibility = 'hidden'; for (const q of ['skip', 'menu', 'back']) $(q).style.display = 'none'; };
// a finger: x, y on the 1600 x 720 screen, down 0..1, a: seconds since it went down
const hand = (x, y, down, a = 9, on = 1) => { put('ghand', on, `translate(${x - 30}px,${y - 14}px) rotate(-14deg) scale(${1 - .14 * down})`); const k = clamp(a / .5); put('gring', down > .5 && k < 1 ? on * (1 - k) : 0, `translate(${x - 60}px,${y - 60}px) scale(${.35 + 1.0 * k})`); };
const bar = (v, on, kind = 'cast') => { $('gbar').dataset.k = kind; $('gfill').style.clipPath = `inset(0 ${100 - v * 100}% 0 0)`; $('gmark').style.left = `${v * 100}%`; put('gbar', on); };
const wallet = (n) => { text('coins', K(Math.round(n))); put('wallet', 1); };
const money = (from, a, n = 12) => [...document.querySelectorAll('.fly')].forEach((e, i) => { const d = i * .045, k = clamp((a - d) / .62), q = k * k * (3 - 2 * k); e.style.visibility = i < n && k > 0 && k < 1 ? 'visible' : 'hidden'; e.style.opacity = 1; const sx = from[0] + (rand(i * 3) - .5) * 220 * Math.sin(Math.min(1, k * 1.6) * 1.57), sy = from[1] + (rand(i * 7) - .5) * 120; e.style.transform = `translate(${mix(sx, 36, q)}px,${mix(sy, 26, q) - 120 * Math.sin(q * Math.PI)}px) scale(${1.15 - .15 * q})`; });
function deal(c, which, press) { // the catch card, with the button that matters lit
  put('dim', ease(0, .3, c)); put('card', ease(0, .1, c), `translate(-50%,-50%) translateY(${-900 * (1 - pop(c, .5))}px) scale(.8)`); $('shine').style.transform = `translate(-50%,-50%) rotate(${tt * 9}deg)`;
  text('cardName', C.name); text('cardKind', `${C.rarity.toUpperCase()} · ${C.zone}`); $('cardFish').src = `${C.fish}.webp`; $('huge').style.visibility = 'hidden'; const kg = C.kg * ease(.4, 1.1, c); text('kg', `${Math.round(kg)} kg`); text('worth', K(Math.round(C.worth * ease(.5, 1.2, c) / 1e3) * 1e3)); $('new').style.scale = pop(c - .4, .3) * (c > .4 ? 1 : 0);
  const [x, y, w, h] = which === 'sell' ? [705, 685, 277, 95] : [392, 685, 288, 95], g = $('gglow'), on = ease(1.2, 1.5, c); g.style.cssText += `;left:${x + 8}px;top:${y + 8}px;width:${w - 16}px;height:${h - 16}px;opacity:${on * (.65 + .35 * Math.sin(c * 7))}`;
  const dn = c > press && c < press + .22 ? 1 : 0; hand(which === 'sell' ? 812 : 560, mix(690, 562, ease(1.3, 1.9, c)), dn, c - press, ease(1.3, 1.6, c)); $('hand').style.visibility = 'hidden'; $('gglow').style.visibility = 'inherit'; const btn = $(which === 'sell' ? 'gsell' : 'place'); btn.style.scale = dn ? .92 : 1 + .03 * on * Math.sin(c * 7); btn.style.filter = `brightness(${1 + .12 * on}) drop-shadow(0 0 ${5 * on}px #fff) drop-shadow(0 0 ${(16 + 6 * Math.sin(c * 7)) * on}px #ffd23a)`; const other = $(which === 'sell' ? 'place' : 'gsell'); other.style.filter = ''; other.style.scale = 1;
}


// ---------- the shots ----------
const ISLE = (x) => ({ p: V(-1.5, 3.05, -204), yaw: 2.95 });
let run_of = '';
const load = (level) => { if (run_of !== level) { run_of = level; start_run(level, 4, bot({ late: .16, sure: .68, seed: 7 })); } };

const SHOTS = [];
const shot = (name, len, o) => SHOTS.push({ name, len, level: 'first', ...o });
shot('Claim', 4.4, { time: (x) => .05 + x * .3 * 0 + 0.0001 * x, sea: 1, rider: (x) => ({ p: V(-1.5, 3.05 + (x > 2.95 ? 1.7 * Math.abs(Math.sin((x - 2.95) * 5.2)) * Math.exp(-(x - 2.95) * .9) : 0), -206), yaw: .12 }), pose: (x, t) => x > 2.9 ? mixPose(POSE.wait, { ...POSE.cheer, handR: [1.55, 4.9, -.1], handL: [-1.65, 4.9, .1], footL: [-.5, 0, -.1], footR: [.5, 0, .1], toes: 0 }, ease(2.9, 3.1, x)) : { ...POSE.wait, hip: [0, 2.32 + .02 * Math.sin(x * 2.4), 0] }, mood: () => 'calm',
  cam: (x) => { const k = x / 4.4; const j = ease(2.85, 3.5, x); return [mix(mix(-27, -20, k), .6, j), mix(mix(13, 10.5, k), 6.0, j), mix(mix(-256, -248, k), -219.5, j), mix(mix(4, 1.5, k), -.2, j), mix(8.6, 7.3, j), mix(-198, -206, j), mix(50, 52, j)]; },
  after: (x) => { const a = x - 2.9; if (a < 0) return; stars.forEach((q, i) => { const life = .9, k = ((a + rand(i) * .25) / life) % 1.15, w = rand(i * 3) * 6.28, d = 2 + 6 * k; q.visible = k < 1; q.position.set(-1.5 + Math.cos(w) * d, 6.4 + Math.sin(w) * d * .7 - k * k * 2, -205.2); q.scale.setScalar((.7 + 1.1 * rand(i * 7)) * Math.sin(clamp(k) * Math.PI)); }); },
  ui: (x) => { const pr = x > 2.7 && x < 2.9, gone = x > 2.9; if (!gone) { say('This island is yours', x - .5); put('gclaim', ease(.8, .95, x), `translate(-50%,0) scale(${pop(x - .8, .35) * (pr ? .92 : 1 + .025 * Math.sin(x * 7))})`); hand(mix(1060, 836, ease(1.5, 2.3, x)), mix(690, 560, ease(1.5, 2.3, x)), pr ? 1 : 0, x - 2.7, ease(1.4, 1.7, x)); } else { say('', 0); text('gname', 'Welcome home!'); put('gname', 1, `translateY(-22px) rotate(-3deg) scale(${pop(x - 2.9, .35)})`); } wallet(0); } });
shot('Walk', WALK + .7, { rider: (x) => ({ p: walkAt(clamp(x / WALK)) }), pose: (x) => stride(x * 9.2, 1 - ease(WALK - .25, WALK + .05, x)), time: (x) => .05, mood: () => 'calm', light: (x) => 1 - ease(WALK, WALK + .5, x),
  cam: (x, R) => { const k = ease(0, WALK + .5, x); return [R.p.x + mix(.2, 4.6, k), R.p.y + mix(7.6, 8.2, k), R.p.z + mix(12.5, 15.5, k), mix(R.p.x, 0, .6), R.p.y + mix(3.2, 3.6, k), R.p.z - 14, 60]; },
  ui: (x) => { if (x < WALK - .1) say('Go to the light', x - .15); wallet(0); } });
const nearCam = (x, R, t) => { const c = ease(LETGO, FLY + .5, t), z = ease(PLOP, BITE + .15, t); return [mix(5.2, 4.6, z), DOCK_Y + mix(mix(6.6, 7.2, c), 6.2, z), -DOCK + mix(13.2, 10.5, z), mix(-.4, -.6, c), DOCK_Y + mix(mix(4.6, 5.4, c), 1.5, z), -DOCK - mix(14, 24, z), mix(57, 40, z)]; };
const near = () => { window.NEAR = 1; LAND = DOCK + 84; };
shot('Cast', 0, { before: near, cam: (x, R) => nearCam(x, R, CHARGE - .35 + x), from: () => CHARGE - .35, to: () => PLOP + .75, ui: (x, t) => { const d = t > CHARGE && t < LETGO; if (t < FLY + .1) bar(t < LETGO ? power_at(t) : POWER, t < LETGO ? ease(CHARGE - .3, CHARGE - .1, t) : 1 - ease(FLY - .1, FLY + .1, t), t < LETGO ? 'cast' : 'flash'); if (t < LETGO) { say(t < CHARGE + .75 ? 'Hold to cast' : 'Let go in the gold', t < CHARGE + .75 ? x : t - CHARGE - .75); hand(1290, 520, d ? 1 : 0, t - CHARGE); } else { hand(1290, 520, 0, 9, 1 - ease(LETGO + .1, LETGO + .3, t)); if (t < FLY + .75) { text('gname', 'Perfect!'); put('gname', 1, `rotate(-4deg) scale(${pop(t - LETGO)})`); } } wallet(0); } });
const bangAt = () => { const p = V(0, 4.6, -LAND).project(theCam); $('bang').style.left = `${50 + 50 * p.x}%`; $('bang').style.top = `${Math.max(20, 50 - 50 * p.y - 13)}%`; $('bang').style.fontSize = '190px'; };
shot('Bite', 0, { before: near, cam: (x, R) => nearCam(x, R, BITE - .25 + x), from: () => BITE - .25, to: () => HOOK + .10, ui: (x, t) => { if (t > BITE) { bangAt(); put('bang', 1, `translate(-50%,-50%) rotate(${Math.sin(t * 30) * 5}deg) scale(${pop(t - BITE)})`); hand(1290, 520, t > HOOK - .12 ? 1 : 0, t - HOOK + .12); say('Tap!', t - BITE - .05); $('say').style.top = '590px'; } wallet(0); } });
const reelCam = (x) => { const f = fishAt(x), near = ease(70, 20, f.z * -1 - DOCK), w = wild(x), s = shake(x, .02 + .07 * w); return [mix(4.8, 5.4, near) + s.x, DOCK_Y + mix(6.9, 8.6, near) + s.y, -DOCK + mix(11.5, 12.5, near), f.x * .28 - 1.0, DOCK_Y + mix(3.2, .6, near), -DOCK - 16, 54 + 4 * w]; };
shot('Reel', REEL_T, { from: () => HOOK + .14, mood: (x) => wild(x) > .5 ? 'awe' : 'grit', before: (x) => { const f = fishAt(x); LAND = -f.z; window.FX = f.x; const w = wild(x), bad = x > WRONG[0] && x < WRONG[1]; window.STRAIN = (holding(x) ? .55 : .22) + .42 * w + (bad ? .08 * Math.sin(x * 60) : .03 * Math.sin(x * 33)) + .05 * warn(x) * Math.sin(x * 50); },
  pose: (x) => { const w = wild(x), h = holding(x) ? 1 : 0, crank = Math.sin(x * 15) * .16 * h * (1 - w); let p = mixPose(POSE.yank, POSE.haul, .5 + .3 * Math.sin(x * 2.2)); p = mixPose(p, POSE.tug, w * .75); return { ...p, footL: [-.6, 0, -.85], footR: [.6, 0, .55], toes: 0, twist: .1 + .06 * Math.sin(x * 3), free: 1, handL: [p.handR[0] - .5 + crank * .6, p.handR[1] - .35 + crank, p.handR[2] + .25], hip: [p.hip[0], p.hip[1] + .05 * Math.sin(x * 15) * h, p.hip[2]] }; },
  cam: (x, R) => { const z0 = [4.6, DOCK_Y + 6.2, -DOCK + 10.5, -.6, DOCK_Y + 1.5, -DOCK - 24, 40], z1 = reelCam(x), k = ease(0, .7, x); return z0.map((v, i) => mix(v, z1[i], k)); }, 
  fx: (x, t) => { const f = fishAt(x), w = wild(x), b = fishAt(Math.max(0, x - .02)); seaRun(x, w, t);
    for (let i = 0; i < 90 * w; i++) { const life = .6, n = Math.floor(x / life + i / 90), born = (n - i / 90) * life, a = x - born; if (a < 0) continue; const q = fishAt(Math.max(0, born)), g = rand(i + n * 3) * 6.28, y = (6 + 13 * rand(i * 7 + n)) * a - 19 * a * a; if (y > 0) puff(q.x + Math.cos(g) * (.5 + 7 * a), y, q.z + Math.sin(g) * (.5 + 7 * a), (.16 + .5 * rand(i * 5 + n)) * (1 - a / life) * 1.5 * w); }
    for (const [s] of FIGHTS) { splash(fishAt(s), x - s, 2.6, 7, 70); for (const o of [0, .16]) { const a = x - s - o; if (a > 0 && a < 1) ring(fishAt(s), 2 + a * 12, .85 * (1 - a)); } }
    for (let i = 0; i < 26 * warn(x); i++) { const k = (x * 2.2 + rand(i)) % 1, g = rand(i * 5) * 6.28, d = 2.4 * rand(i * 7); puff(f.x + Math.cos(g) * d, .1 + .5 * k, f.z + Math.sin(g) * d, .42 * Math.sin(k * Math.PI)); }
    if (w < .5) for (const o of [0, .5]) { const k = (x * 1.3 + o) % 1; ring(f, .8 + 3.2 * k, .7 * (1 - k)); } },
  after: (x) => { const f = fishAt(x), w = wild(x), near = ease(75, 20, -f.z - DOCK); seaU.fish.value.set(f.x, f.z - 1.5, mix(5.0, 3.4, near), .85); seaU.way.value = .4 * Math.cos(x * 1.15) + .5 * w * Math.sin(x * 7); const bad = x > WRONG[0] && x < WRONG[1] + .1; line.mesh.material.uniforms.c.value.set(bad ? '#ff3b2a' : '#ffffff'); },
  ui: (x) => { const h = holding(x), since = (list) => x - list.filter((s) => s <= x).at(-1); const bad = x > WRONG[0] && x < WRONG[1] + .5; if (bad) bar(1 - .62 * ease(WRONG[0], WRONG[1], x), 1 - ease(WRONG[1] + .25, WRONG[1] + .5, x), 'line'); const lines = [[.12, 'Hold to reel it in'], [2.0, 'Let go when it fights!'], [3.4, 'Now hold again'], [4.55, 'Let go'], [5.5, 'Hold!']], L = lines.filter((q) => q[0] <= x).at(-1); if (L) say(L[1], x - L[0]); hand(1290, 520, h ? 1 : 0, since([-9, .55, 3.55, 5.65])); wallet(0); } });
shot('Yank', 0, { from: () => TURN + .12, to: () => ON, before: () => { window.FX = window.STRAIN = undefined; }, ui: () => wallet(0) });
shot('Steer', 0, { from: () => ON, to: () => Math.min(DONE, ON + 5.6), ui: (x, t) => { const e = now(t), L = e.steer < -.2, R = e.steer > .2, glow = (k) => { let a = 0; for (let i = 0; i < 12; i++) { const q = now(t - i * .015); a += (k < 0 ? q.steer < -.2 : q.steer > .2) ? 1 : 0; } return a / 12; }; const l = glow(-1), r = glow(1); put('edgeL', l); put('edgeR', r); if (x < 3.4) say('Press left or right to steer', x - .15); const side = r > l ? 1 : l > r ? -1 : (window.lastSide || 1); window.lastSide = side; hand(side > 0 ? 1400 : 170, 480, l || r ? 1 : 0, 9); const got = run.coins.filter((c) => c.hit !== null && ON + c.hit <= t).length; wallet(0); } });
shot('Catch', 0, { mood: (x) => x * 1.7 - .45 > 2.9 ? 'calm' : '', from: () => LEAP - .45, to: () => LEAP + 4.9, pace: 1.7, before: () => { window.FX = window.STRAIN = undefined; }, ui: (x, t) => { const s = t - LEAP; if (s > 0) put('white', .5 * (1 - ease(0, .16, s))); if (s > 1.35) { text('gname', C.name); $('gname').style.color = C.color; put('gname', 1, `rotate(-3deg) scale(${pop((s - 1.35) / 1.7, .3)})`); } wallet(0); } });
shot('Sell', 3.6, { mood: () => 'calm', after: (x) => { if (x > 2.72) { fishes[C.fish].mesh.visible = halo.visible = rays.visible = false; } }, pose: (x, t) => mixPose(P0.poseAt(t), { ...POSE.cheer, footL: [-.62, .22, .1], footR: [.62, .22, .1], toes: 0 }, ease(2.72, 2.95, x)), from: () => LEAP + 4.9, hold: 1, before: () => { window.FX = window.STRAIN = undefined; }, ui: (x) => { deal(x, 'sell', 2.5); if (x > 2.72) { const out = ease(2.72, 2.95, x); put('card', 1 - out, `translate(-50%,-50%) scale(${.8 - .1 * out})`); put('dim', 1 - out); put('ghand', 0); money([800, 560], x - 2.72); } wallet(4e4 * ease(2.95, 3.5, x)); $('wallet').style.transform = `scale(${1 + .10 * Math.sin(clamp((x - 2.95) / .6) * Math.PI)})`; } });
shot('Cast2', 0, { level: 'second', before: near, cam: (x, R) => nearCam(x, R, CHARGE + .35 + x), from: () => CHARGE + .35, to: () => PLOP + .3, ui: (x, t) => { say('Now one on your own', x - .05); if (t < FLY) bar(power_at(t), 1); wallet(4e4); } });
shot('Bite2', .85, { level: 'second', before: near, cam: (x, R) => nearCam(x, R, BITE - .1 + x), from: () => BITE - .1, ui: (x, t) => { if (t > BITE) bangAt(), put('bang', 1, `translate(-50%,-50%) rotate(${Math.sin(t * 30) * 5}deg) scale(${pop(t - BITE)})`); wallet(4e4); } });
shot('Ride2', 1.5, { level: 'second', from: () => ON + .9, ui: () => wallet(4e4) });
shot('Catch2', 0, { mood: (x) => x * 1.8 - .3 > 2.9 ? 'calm' : '', level: 'second', from: () => LEAP - .3, to: () => LEAP + 4.9, pace: 1.8, ui: (x, t) => { SHOTS.find((s) => s.name === 'Catch').ui(x, t); wallet(4e4); } });
shot('Place', 3.0, { level: 'second', from: () => LEAP + 4.9, hold: 1, ui: (x) => { deal(x, 'place', 2.5); wallet(4e4); } });
shot('Tank', 4.6, { level: 'second', from: () => TANK + .02, cam: (x) => { const M = spots.TankReef.find((e) => e.g === 'Plot2').M, k = ease(0, 4.6, x), a = V(mix(7, 3, k), mix(9.6, 8.8, k), -mix(26, 20.5, k)).applyMatrix4(M), b = V(0, 7.6, 0).applyMatrix4(M); return [a.x, a.y, a.z, b.x, b.y, b.z, 36]; },
  after: (x) => { const e = spots.TankReef.find((q) => q.g === 'Plot2'), f = fishes.pufferfish, Q = new T3.Quaternion().setFromRotationMatrix(new T3.Matrix4().extractRotation(e.M)), face = new T3.Euler().setFromQuaternion(Q, 'YXZ').y, k = ease(.1, .75, x), y = mix(17, 7.6, k) - 1.1 * Math.sin(clamp((x - .55) / .9) * Math.PI) * (x < 1.45 ? 1 : 0), a = Math.max(0, x - .9) * .75, w = Math.sin(a) * 4.2; fishes['blue-tang'].mesh.visible = false; fishes.clownfish.mesh.visible = false; f.mesh.visible = true; f.put(V(-w, y + .25 * Math.sin(x * 2), -2.6 - .8 * Math.cos(a)).applyMatrix4(e.M), face + (Math.cos(a) >= 0 ? 1 : -1) * 1.05 * ease(0, .25, Math.abs(Math.cos(a))) + (Math.cos(a) < 0 ? 0 : 0), 0, 0, 1.15, tt + x, [x * 1.6, 1.2], 0); halo.position.setFromMatrixPosition(f.mesh.matrix); halo.scale.setScalar(9); halo.material.opacity = .34; },
  fx: (x) => { const M = spots.TankReef.find((e) => e.g === 'Plot2').M; for (let i = 0; i < 70; i++) { const a = x - .42 - rand(i) * .1; if (a < 0 || a > 1.1) continue; const g = rand(i * 3) * 6.28, v = 2 + 3 * rand(i * 5), p = V(Math.cos(g) * v * a, 13 + (6 + 6 * rand(i * 7)) * a - 14 * a * a, -2.6 + Math.sin(g) * v * a).applyMatrix4(M); if (a < .95) puff(p.x, p.y, p.z, (.08 + .2 * rand(i * 9)) * (1 - a / 1.1) * 1.4); } for (let i = 0; i < 22; i++) { const a = x - .6 - i * .05; if (a < 0 || a > 1.4) continue; const p = V((rand(i) - .5) * 2.4 + .2 * Math.sin(x * 6 + i), 6.5 + 4.2 * a, -2.6 + (rand(i * 3) - .5) * 2).applyMatrix4(M); puff(p.x, p.y, p.z, .16 * (1 - a / 1.5)); } },
  ui: (x) => { const n = Math.max(0, Math.floor(x - .9)); if (x > 1.1) put('rate', 1, `translate(-50%,0) scale(${pop(x - 1.1, .35) * (1 + .05 * Math.exp(-((x - .9) % 1) * 6))})`); if (x < 1.05) say('It earns coins here', x - .1); wallet(4e4 + 11 * n); text('coins', (40000 + 11 * n).toLocaleString('en-US')); $('wallet').style.transform = `scale(${1 + .10 * Math.exp(-((x - .9) % 1) * 6) * (x > 1.9 ? 1 : 0)})`; } });
shot('Goal', 3.6, { level: 'second', time: () => .05, mood: () => 'calm', pose: (x) => ({ ...POSE.wait, hip: [0, 2.32 + .02 * Math.sin(x * 2.4), 0] }), cam: (x) => { const k = ease(0, 4.2, x); return [mix(7.5, 5.8, k), DOCK_Y + mix(9.6, 8, k), -DOCK + mix(18, 14.5, k), -.6, DOCK_Y + 3.4, -DOCK - 14, 60]; },
  ui: (x) => { wallet(4e4 + 44); put('goal', ease(.3, .4, x), `translate(-50%,${-160 * (1 - pop(x - .3, .5))}px)`); if (x > 1.2) say('Fish for your next rod', x - 1.2); $('say').style.top = '170px'; } });

// the wake behind the fish while it is reeled in
function seaRun(x, w) { const G = []; for (let i = 0; i < 46; i++) { const a = i * .03, b = x - a; if (b < 0) break; const p = fishAt(b); G.push({ p: V(p.x, .09, p.z), w: (.5 + a * 2.4) * (1 + w), a: (1 - a / 1.4) * (.55 + .6 * w) }); } window.WAKE = G; }
screen = (t) => { quiet(); if (!S) return; $('say').style.top = ''; $('gname').style.color = ''; $('wallet').style.transform = ''; S?.after?.(u); if (S?.name === 'Reel' && window.WAKE) wakeF.set(window.WAKE); else window.WAKE = null; const g = S?.light?.(u) ?? 0; beam.visible = g > .01; beam.m.uniforms.a.value = g * (.9 + .15 * Math.sin(u * 5)); beam.r.scale.setScalar(1 + .06 * Math.sin(u * 5)); beam.r.material.opacity = g; S?.ui?.(u, t); put('fade', S.dip ?? 0); };
// each shot's length and place in the film
let CUT = [], theCam;
function plan() { let a = 0; CUT = SHOTS.map((s) => { load(s.level); if (!s.len) { s.a = s.from(); s.b = s.to(); s.len = (s.b - s.a) / (s.pace || 1); if (s.name === 'Yank') s.len = (s.b - s.a) / 1.45, s.pace = 1.45; } const q = { s, at: a, end: a + s.len }; a += s.len; return q; }); return a; }
function gdraw(renderer, cam, sec) {
  const q = CUT.find((c) => sec < c.end - 1e-6) || CUT.at(-1); S = q.s; u = Math.min(sec - q.at, S.len); load(S.level); tt = sec;
  S.dip = q.at > 0 && ['Walk', 'Tank', 'Goal', 'Cast2'].includes(S.name) ? 1 - ease(0, .16, u) : 0;
  let t = S.time ? S.time(u) : S.from() + (S.hold ? Math.min(u * .35, .8) : u * (S.pace || 1));
  theCam = cam; window.NEAR = 0; if (S.name !== 'Reel') { window.FX = window.STRAIN = undefined; aim(C.power); } S.before?.(u);
  draw(renderer, cam, t);
}
