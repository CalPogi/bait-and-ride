// The fish's own motion, copied from tools/fish/board/engine.js, so the film shows exactly what the fish board shows.
const RAD = Math.PI / 180;
const mul = (a, b) => { const o = new Float32Array(16); for (let c = 0; c < 4; c++) for (let r = 0; r < 4; r++) o[c * 4 + r] = a[r] * b[c * 4] + a[4 + r] * b[c * 4 + 1] + a[8 + r] * b[c * 4 + 2] + a[12 + r] * b[c * 4 + 3]; return o; };
const move = (x, y, z) => new Float32Array([1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, x, y, z, 1]);
const size = (s) => new Float32Array([s, 0, 0, 0, 0, s, 0, 0, 0, 0, s, 0, 0, 0, 0, 1]);
const turnZ = (a) => { const c = Math.cos(a), s = Math.sin(a); return new Float32Array([c, s, 0, 0, -s, c, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1]); };
const turnY = (a) => { const c = Math.cos(a), s = Math.sin(a); return new Float32Array([c, 0, -s, 0, 0, 1, 0, 0, s, 0, c, 0, 0, 0, 0, 1]); };
const lens = (fov, asp, n, f) => { const k = 1 / Math.tan(fov / 2); return new Float32Array([k / asp, 0, 0, 0, 0, k, 0, 0, 0, 0, (f + n) / (n - f), -1, 0, 0, 2 * f * n / (n - f), 0]); };
function look(eye, at) {
  const n = (v) => { const l = Math.hypot(...v); return v.map((q) => q / l); }, x = (a, b) => [a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0]], d = (a, b) => a[0] * b[0] + a[1] * b[1] + a[2] * b[2];
  const z = n(eye.map((q, i) => q - at[i])), r = n(x([0, 0, 1], z)), u = x(z, r);
  return new Float32Array([r[0], u[0], z[0], 0, r[1], u[1], z[1], 0, r[2], u[2], z[2], 0, -d(r, eye), -d(u, eye), -d(z, eye), 1]);
}
const smooth = (a, b, x) => { const t = Math.max(0, Math.min(1, (x - a) / (b - a))); return t * t * (3 - 2 * t); };
const dice = (n) => { const s = Math.sin(n * 127.1 + 311.7) * 43758.5453; return s - Math.floor(s); };
// a turn given as axis times angle, at a place
function turn(v, p) {
  const a = Math.hypot(...v), [x, y, z] = a > 1e-6 ? v.map((q) => q / a) : [0, 0, 1], c = Math.cos(a), s = Math.sin(a), k = 1 - c;
  return new Float32Array([c + x * x * k, y * x * k + z * s, z * x * k - y * s, 0, x * y * k - z * s, c + y * y * k, z * y * k + x * s, 0, x * z * k + y * s, y * z * k - x * s, c + z * z * k, 0, ...p, 1]);
}
// a blink: 0 open, 1 shut. It snaps shut and opens softer, about every `gap` seconds at an uneven moment, now and then twice
function lids(t, gap, seed) {
  const n = Math.floor(t / gap), at = (n + .15 + .5 * dice(n + seed)) * gap;
  const shut = (a) => smooth(a, a + .08, t) * (1 - smooth(a + .12, a + .30, t));
  return Math.max(shut(at), dice(n * 3.7 + seed) < .2 ? shut(at + .36) : 0);
}
// where the eyes look: they jump to a new spot, then rest there
function gaze(t, seed) {
  const n = Math.floor(t / 1.15), k = smooth(0, .12, t - n * 1.15), spot = (i) => dice(i + seed) < .3 ? [0, 0] : [(dice(i * 1.3 + seed) - .5) * 28, (dice(i * 2.1 + seed) - .5) * 22];
  const a = spot(n - 1), b = spot(n);
  return [a[0] + (b[0] - a[0]) * k, a[1] + (b[1] - a[1]) * k];
}
// how wide the mouth is: it breathes, and now and then takes a big gulp
function gulp(t, [open, by, speed], seed, rest) {
  if (rest) {  // a sculpted fish keeps it shut in a smile, and once in about `rest` seconds it opens softly for a moment
    const s = t + rest * dice(seed + 5), n = Math.floor(s / rest), a = (n + .1 + .7 * dice(n * 1.9 + seed)) * rest;
    return open * smooth(a, a + .45, s) * (1 - smooth(a + .9, a + 1.5, s));
  }
  const n = Math.floor(t / 5), a = (n + .2 + .5 * dice(n * 1.9 + seed)) * 5, big = smooth(a, a + .25, t) * (1 - smooth(a + .55, a + .9, t));
  // and every few seconds it shuts all the way and rests like that for a moment
  const c = Math.floor(t / 2.9), s = (c + .1 + .35 * dice(c * 2.3 + seed + 7)) * 2.9, shut = smooth(s, s + .3, t) * (1 - smooth(s + .95, s + 1.35, t));
  return Math.min(1, Math.max(0, open + by * Math.sin(t * speed + seed)) * (1 - big) + big) * (1 - shut);
}
// how a fish swims in bursts and glides: [seconds of cruising done by time t, speed now]
const swim = (t, glide) => [t + glide / .8 * Math.sin(.8 * t), 1 + glide * Math.cos(.8 * t)];
// every bone's matrix at time t. gone: how far it has swum, in seconds of cruising, and pace: its speed (1 = cruising); the fins and
// tail follow these two, so they beat faster and wider when it speeds up and slow down when it coasts. bend: how sharply the path turns (radians a stud), so the body follows round corners
function pose(f, t, [gone, pace], bend = 0) {
  const m = f.move, seed = f.seed, beats = 2 * Math.PI * m.beat * gone, easy = m.burst ? smooth(.65, 1.4, pace) : 0, power = m.burst ? m.burst[0] + (m.burst[1] - m.burst[0]) * easy : Math.min(1.2, .6 + .4 * pace);  // burst: how wide it beats when it glides and when it pushes
  const wave = ([axis, deg, kb, kt, lag, rest = 0]) => axis.map((q) => q * (rest + deg * (kb ? power : 1) * Math.sin(kb * beats + kt * gone - lag)));
  const shut = lids(t, m.blink, seed), [gx, gy] = gaze(t, seed), wide = gulp(t, m.mouth, seed, m.rest), at = {};
  return f.bones.map((b) => {
    const up = b.parent && at[b.parent], v = [0, 0, 0], p = b.pivot.map((q, i) => q - (up ? up.pivot[i] : 0));
    const calm = f.posed && f.pose ? .12 : 1;  // coiled up as on its icon, it hardly moves
    for (const s of b.swing) wave(s).forEach((q, i) => { v[i] += q * RAD * calm; });
    const held = f.posed ? b.still : b.live;  // degrees it is turned on its picture, or while it swims
    if (held) held.forEach((q, i) => { v[i] += q * RAD; });
    if (b.trail && !f.posed) b.trail.forEach((q, i) => { v[i] += q * RAD * (1 - easy); });  // folds back in a glide
    for (const s of b.slide) wave([...s, 0]).forEach((q, i) => { p[i] += q; });
    if (b.bend) v[2] -= bend * b.bend;
    if (b.fold) b.fold.forEach((q, i) => { p[i] += q * shut; });
    if (b.name.startsWith('Eye')) { v[2] += gx * RAD; v[1] += gy * RAD; }
    if (b.shut) b.shut.forEach((q, i) => { p[i] += q * (1 - wide); });
    const M = turn(v, p), W = up ? mul(up.W, M) : M;
    at[b.name] = { W, pivot: b.pivot };
    return mul(W, move(...b.pivot.map((q) => -q)));
  });
}
