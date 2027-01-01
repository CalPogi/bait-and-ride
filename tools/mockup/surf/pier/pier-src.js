// Bait & Ride: the storm pier mockup. Needs three.min.js, fight.js, fish-motion.js, world.js (the shared film scene).
// Everything is laid out in the game's WORLD coordinates (studs, +x, y up, +z = out of the front slot at 0 degrees).
// The film scene looks out to -z, so the whole map is turned half a circle: render = (-x, y, -z). One global: PIER.
const PIER = (() => {
  const T = THREE, v3 = (x, y, z) => new T.Vector3(x, y, z), D = Math.PI / 180;
  const R2R = (a) => v3(-a[0], a[1], -a[2]); // world -> render
  const root = new T.Group(); root.rotation.y = Math.PI; scene.add(root);

  // ================= layout (world studs) =================
  const Y = 5; // walking surface, same as today's pier
  const WALK = { x0: -13, x1: 13, z0: 67.4, z1: 149.6 };
  const DECK = { x: 0, z: 181, r: 34 };
  const TOWER = { x: 0, z: 178, hx: 7, hz: 6 };
  const ARCH = { z: 82, x: 13.4, beam: 23 };
  const LOUNGE = { x0: -31, x1: -13, z0: 108, z1: 139 };
  const STAND = { x0: 13, x1: 29, z0: 127, z1: 143 };
  const JETTY = { x0: 13, x1: 33, z0: 104, z1: 120, y: 1.3, stepsTo: 21 };
  const COLORS = ['#f0433a', '#ff8f1f', '#ffd21f', '#55c84a', '#22c3bd', '#3a86f0', '#9a5cf0', '#f45fb0'];
  const NAMES = ['red', 'orange', 'yellow', 'green', 'teal', 'blue', 'purple', 'pink'];
  const SLIPS = COLORS.map((c, i) => ({ n: i + 1, th: (52.5 - 15 * i) * D, color: c, r0: 34.3, r1: 48.2, y1: -0.7, w: 6.6 }));
  const polar = (r, th, y = Y) => v3(DECK.x + Math.sin(th) * r, y, DECK.z + Math.cos(th) * r);

  // ================= the forge's board and log builders (copied from tools/forge/forge.js, y up here) =================
  const BAND = { tan: [0, 128], brown: [128, 256], dark: [256, 384], grey: [384, 512], rope: [512, 576], bark: [576, 704], red: [704, 768], white: [768, 832], cloth: [960, 1024], bone: [288, 384], kraken: [512, 640] };
  const TILE = { log0: 0, log1: 1, log2: 2, saw0: 3, saw1: 4, saw2: 5, brass: 6, iron: 7 };
  const PX = 1024, DENS = 92;
  const rng = (seed) => { let s = seed >>> 0 || 1; return () => { s = (s + 0x6D2B79F5) | 0; let t = Math.imul(s ^ (s >>> 15), 1 | s); t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t; return ((t ^ (t >>> 14)) >>> 0) / 4294967296; }; };
  const add = (a, b) => [a[0] + b[0], a[1] + b[1], a[2] + b[2]], sub = (a, b) => [a[0] - b[0], a[1] - b[1], a[2] - b[2]], mul = (a, k) => [a[0] * k, a[1] * k, a[2] * k];
  const cross = (a, b) => [a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0]], dot = (a, b) => a[0] * b[0] + a[1] * b[1] + a[2] * b[2];
  const norm = (a) => mul(a, 1 / (Math.hypot(...a) || 1));
  const V = (band, t) => { const [a, b] = BAND[band]; return (a + 2 + (b - a - 4) * t) / PX; }; // glTF v: down the sheet
  const tileUV = (k, x, y) => [(TILE[k] * 128 + 64 + x * 60) / PX, (832 + 64 - y * 60) / PX];

  class Bin {
    constructor(sheet, ink) { this.sheet = sheet; this.ink = ink; this.p = []; this.u = []; this.k = []; this.tris = 0; }
    solid(v, f, uv) {
      let vol = 0; for (const q of f) for (let i = 1; i + 1 < q.length; i++) vol += dot(v[q[0]], cross(v[q[i]], v[q[i + 1]]));
      // volume about a point of the solid itself, so far-away solids are judged right
      const o = v[0], w = v.map((p) => sub(p, o)); vol = 0; for (const q of f) for (let i = 1; i + 1 < q.length; i++) vol += dot(w[q[0]], cross(w[q[i]], w[q[i + 1]]));
      const sm = v.map(() => [0, 0, 0]), faces = f.map((q, i) => { const a = q.slice(), b = uv[i].slice(); if (vol < 0) { a.reverse(); b.reverse(); } return [a, b]; });
      for (const [q] of faces) { const n = cross(sub(v[q[1]], v[q[0]]), sub(v[q[2]], v[q[0]])), m = norm(n); for (const i of q) sm[i] = add(sm[i], m); }
      // weld normals of points that share a place, so the outline has no cracks
      const key = (p) => p.map((c) => Math.round(c * 200)).join(), at = {}; v.forEach((p, i) => { const k = key(p); at[k] = add(at[k] || [0, 0, 0], sm[i]); });
      for (const [q, b] of faces) for (let i = 1; i + 1 < q.length; i++) { for (const [j, t] of [[0, q[0]], [i, q[i]], [i + 1, q[i + 1]]]) { this.p.push(...v[t]); this.u.push(...b[j]); this.k.push(...norm(at[key(v[t])])); } this.tris++; }
    }
    mesh(mats) {
      const g = new T.BufferGeometry();
      g.setAttribute('position', new T.Float32BufferAttribute(this.p, 3)); g.setAttribute('uv', new T.Float32BufferAttribute(this.u, 2)); g.setAttribute('inkN', new T.Float32BufferAttribute(this.k, 3));
      g.computeVertexNormals();
      const m = new T.Mesh(g, mats[this.sheet]); m.castShadow = m.receiveShadow = true; root.add(m);
      if (this.ink) { const o = new T.Mesh(g, inkSmooth(this.ink)); root.add(o); }
      return m;
    }
  }
  const inkSmooth = (w) => new T.ShaderMaterial({ side: T.BackSide, fog: false, vertexShader: `attribute vec3 inkN;void main(){gl_Position=projectionMatrix*modelViewMatrix*vec4(position+inkN*${w.toFixed(3)},1.);}`, fragmentShader: 'void main(){gl_FragColor=vec4(.22,.114,.07,1.);}' });
  const frame = (o, along, up = [0, 1, 0]) => { const a = norm(along), s = norm(cross(a, up)), u = cross(s, a); return (p) => add(o, add(mul(s, p[0]), add(mul(a, p[1]), mul(u, p[2])))); };

  function plank(M, { len, w, th = 0.4, band = 'tan', seed = 1, place, c = 0.09, wear = 1, end = 'saw0', step = 6 }) {
    const r = rng(seed), n = Math.max(1, Math.round(len / step)), u0 = r(), k1 = r() * 6, k2 = r() * 6;
    const ring = (y, s, j) => { const hw = w / 2 * s, t = th / 2 * s, cc = c; const bx = Math.sin(y * 0.55 + k1) * 0.035 * wear, bz = Math.sin(y * 0.8 + k2) * 0.02 * wear;
      const P = [[-hw, t - cc], [-hw + cc, t], [hw - cc, t], [hw, t - cc], [hw, -t + cc], [hw - cc, -t], [-hw + cc, -t], [-hw, -t + cc]];
      return P.map(([x, z], i) => { const nick = (j && (i < 4) && r() < 0.18 * wear) ? r() * 0.08 + 0.02 : 0, sx = Math.sign(x), top = i < 4 ? 1 : 0; return [x - sx * nick + bx, y, z - top * nick * 0.6 + bz - th / 2]; }); };
    const rows = [], ys = [], e0 = (r() - .5) * 0.16 * wear, e1 = (r() - .5) * 0.16 * wear;
    const yy = [0, c * 1.2]; for (let i = 1; i < n; i++) yy.push(len * i / n + (r() - .5) * 0.4); yy.push(len - c * 1.2, len);
    yy.forEach((y, i) => { const endr = i === 0 || i === yy.length - 1, row = ring(y, 1, !endr && i > 1 && i < yy.length - 2);
      if (endr) row.forEach((p) => { p[0] += -Math.sign(p[0]) * c * 0.9; p[2] = -th / 2 + (p[2] + th / 2) * 0.62; });
      row.forEach((p) => { p[1] += y < len / 2 ? e0 : e1; }); rows.push(row); ys.push(y); });
    const v = rows.flat(), f = [], uv = [], seg = [[0, .1], [.1, .9], [.9, 1], [.62, .38], [1, .9], [.9, .1], [.1, 0], [.38, .62]], U = (y) => u0 + y * DENS / PX;
    for (let i = 0; i + 1 < rows.length; i++) for (let k = 0; k < 8; k++) { const a = i * 8 + k, b = i * 8 + (k + 1) % 8; f.push([a, b, b + 8, a + 8]); uv.push([[U(ys[i]), V(band, seg[k][0])], [U(ys[i]), V(band, seg[k][1])], [U(ys[i + 1]), V(band, seg[k][1])], [U(ys[i + 1]), V(band, seg[k][0])]]); }
    const capUV = (row) => row.map((p) => tileUV(end, Math.max(-1, Math.min(1, p[0] / (w / 2))), Math.max(-1, Math.min(1, (p[2] + th / 2) / (w / 2)))));
    f.push([...Array(8).keys()].reverse()); uv.push(capUV([...rows[0]].reverse()));
    const o = (rows.length - 1) * 8; f.push([...Array(8).keys()].map((k) => o + k)); uv.push(capUV(rows[rows.length - 1]));
    M.solid(v.map(place), f, uv);
  }
  function tube(M, { path, r, sides = 8, band = 'bark', around = 1, pong = false, caps = null, dens = DENS, jitter = 0, seed = 1, up = [0, 1, 0] }) {
    const R = rng(seed), n = path.length, rad = typeof r === 'function' ? r : () => r, v = [], f = [], uv = [], L = [0], u0 = R();
    for (let i = 1; i < n; i++) L.push(L[i - 1] + Math.hypot(...sub(path[i], path[i - 1])));
    let side = null; const per = Array.from({ length: sides }, () => 1 + (R() - .5) * jitter);
    for (let i = 0; i < n; i++) { const t = norm(sub(path[Math.min(n - 1, i + 1)], path[Math.max(0, i - 1)]));
      if (!side) side = cross(t, Math.abs(dot(t, up)) > .95 ? [1, 0, 0] : up); side = norm(sub(side, mul(t, dot(side, t)))); const b = cross(t, side);
      for (let k = 0; k < sides; k++) { const a = k / sides * Math.PI * 2, q = rad(i / (n - 1), i) * per[k]; v.push(add(path[i], add(mul(side, Math.cos(a) * q), mul(b, Math.sin(a) * q)))); } }
    const vv = (x) => { x *= around; if (pong) { x = x % 2; return V(band, x > 1 ? 2 - x : x); } return V(band, x - Math.floor(x - 1e-6 * (x > 0))); };
    const span = (k) => { if (pong || around === 1) return [vv(k / sides), around === 1 && !pong ? V(band, (k + 1) / sides) : vv((k + 1) / sides)]; const a = k / sides * around, fl = Math.floor(a + 1e-6); return [V(band, a - fl), V(band, (k + 1) / sides * around - fl)]; };
    for (let i = 0; i + 1 < n; i++) for (let k = 0; k < sides; k++) { const a = i * sides + k, b = i * sides + (k + 1) % sides, [v0, v1] = span(k), ua = u0 + L[i] * dens / PX, ub = u0 + L[i + 1] * dens / PX; f.push([a, b, b + sides, a + sides]); uv.push([[ua, v0], [ua, v1], [ub, v1], [ub, v0]]); }
    const ks = [...Array(sides).keys()], o = (n - 1) * sides;
    const disc = (k) => caps ? tileUV(caps, Math.cos(k / sides * Math.PI * 2), Math.sin(k / sides * Math.PI * 2)) : [u0, V(band, .5)];
    f.push(ks.slice().reverse()); uv.push(ks.slice().reverse().map(disc)); f.push(ks.map((k) => o + k)); uv.push(ks.map(disc));
    M.solid(v, f, uv);
  }
  const log = (M, a, b, r, o = {}) => tube(M, { path: [a, a.map((c, i) => (c + b[i]) / 2), b], r, sides: 10, around: 4, pong: true, caps: 'log0', ...o });

  // ================= reused game pieces: entries in map-data form =================
  const put = (list, p, x, y, z, r = 0, s = 1, extra = {}) => list.push({ p, a: [x, y, z], r, s: Array.isArray(s) ? s : [s, s, s], g: 'Hub', added: true, ...extra });
  // today's pier things that the new one replaces
  function removed(e) {
    const [x, y, z] = e.a;
    if (e.p === 'MainPier') return true;
    if (e.g !== 'Hub' && e.g !== 'Ring') return false;
    if (['PierPost', 'LampPost', 'Rope12'].includes(e.p)) return z >= 67 && Math.abs(x) <= 19 && (Math.abs(x) <= 9 || (z < 68 && Math.abs(x) < 15));
    if (['BannerPost', 'LifeRing', 'NetCrate', 'Planter'].includes(e.p)) return z > 60 && Math.abs(x) < 16;
    return false;
  }
  function posts(list, pts, { ropes = true, lampEvery = 0, start = 0, skipFirst = false, skipLast = false } = {}) {
    // rail posts along a line of [x,z], about 10 studs apart, rope between them
    const P = [];
    for (let i = 0; i + 1 < pts.length; i++) { const [ax, az] = pts[i], [bx, bz] = pts[i + 1], L = Math.hypot(bx - ax, bz - az), n = Math.max(1, Math.round(L / 14)); for (let k = i ? 1 : 0; k <= n; k++) P.push([ax + (bx - ax) * k / n, az + (bz - az) * k / n]); }
    P.forEach(([x, z], i) => {
      if ((skipFirst && i === 0) || (skipLast && i === P.length - 1)) {} else { const lamp = lampEvery && (i + start) % lampEvery === 0; put(list, lamp ? 'LampPost' : 'PierPost', x, Y, z, i * 1.7); }
      if (ropes && i) { const [px, pz] = P[i - 1], len = Math.hypot(x - px, z - pz); put(list, 'Rope12', (x + px) / 2, Y + 3, (z + pz) / 2, Math.atan2(-(z - pz), x - px), [len / 12, 1, 1]); }
    });
  }
  function pieces() {
    const L = [];
    // legs into the water under every new floor
    const legs = (x0, x1, z0, z1, gap = 19, top = 0.4) => { const nx = Math.max(1, Math.round((x1 - x0) / gap)), nz = Math.max(1, Math.round((z1 - z0) / gap)); for (let i = 0; i <= nx; i++) for (let j = 0; j <= nz; j++) if (i === 0 || i === nx || j === 0 || j === nz) put(L, 'Leg', x0 + (x1 - x0) * i / nx, top, z0 + (z1 - z0) * j / nz, i + j); };
    legs(-12, 12, 69, 147); legs(LOUNGE.x0 + 1, LOUNGE.x1 - 1, LOUNGE.z0 + 1, LOUNGE.z1 - 1, 24); legs(STAND.x0 + 1, STAND.x1 - 1, STAND.z0 + 1, STAND.z1 - 1, 24);
    for (let i = 0; i < 11; i++) { const p = polar(32.4, i / 11 * Math.PI * 2 + .1); put(L, 'Leg', p.x, .4, p.z, i); }
    for (let i = 0; i < 4; i++) { const p = polar(17, (i + .5) / 4 * Math.PI * 2); put(L, 'Leg', p.x, .4, p.z, i); }
    for (const s of SLIPS) { const p = polar(43, s.th); put(L, 'Leg', p.x, -2.9, p.z, s.n, [.8, .8, .8]); }
    // boardwalk rails: openings for the lounge deck, the jetty and the stand
    posts(L, [[-18.6, 67.4], [-13, 67.4]], { ropes: true, skipFirst: true, skipLast: true }); posts(L, [[13, 67.4], [18.6, 67.4]], { skipFirst: true, skipLast: true });
    posts(L, [[-13, 67.4], [-13, LOUNGE.z0]], { lampEvery: 3 });
    posts(L, [[-13, LOUNGE.z0], [LOUNGE.x0, LOUNGE.z0], [LOUNGE.x0, LOUNGE.z1], [-13, LOUNGE.z1]], { lampEvery: 4, start: 2, skipFirst: true });
    posts(L, [[-13, LOUNGE.z1], [-13, WALK.z1]], { skipFirst: true });
    posts(L, [[13, 67.4], [13, JETTY.z0 + 2]], { lampEvery: 3 });
    posts(L, [[13, JETTY.z1 - 2], [13, STAND.z0]], {});
    posts(L, [[13, STAND.z0], [STAND.x1, STAND.z0], [STAND.x1, STAND.z1], [13, STAND.z1]], { lampEvery: 3, start: 2, skipFirst: true });
    posts(L, [[13, STAND.z1], [13, WALK.z1]], { skipFirst: true });
    // round deck: roped on the hub side, open to the sea across the slipways (the flag poles stand between them)
    const join = Math.atan2(13, WALK.z1 - DECK.z), sea = 62 * D;
    for (const k of [-1, 1]) { const arc = []; for (let i = 0; i <= 5; i++) { const a = k * (join + (sea - join) * i / 5); arc.push(polar(33.3, a)); } posts(L, arc.map((p) => [p.x, p.z]), { lampEvery: 4, start: 1, skipFirst: true }); }
    // dressing
    for (const [x, z, r] of [[-28.4, 110.6, 1.9], [26.6, 141, 4.4]]) { put(L, 'Planter', x, Y, z, r, 1.1); put(L, 'Palm2', x, Y + 1.1, z, r, .9); }
    for (const [x, z, n, r] of [[-10.4, 73, 'BarrelSet', .4], [10.3, 73, 'CratesStack', 1.57], [-10.4, 143, 'CratesStack', 1.57], [10.6, 143, 'BarrelSet', 2]]) put(L, n, x, Y, z, r, .9);
    // lounge deck: umbrellas behind, loungers (new) in front
    for (const [x, z, r] of [[-21, 114, .3], [-23, 125, 2.1]]) put(L, 'TableSet', x, Y, z, r, .92);
    // jetty
    put(L, 'Rowboat', 38.6, .35, 112, .12); put(L, 'LifeRing', 32.4, 2.2, 108, Math.PI / 2); 
    for (const [x, z] of [[JETTY.x1 - .5, JETTY.z0 + .5], [JETTY.x1 - .5, JETTY.z1 - .5], [22, JETTY.z0 + .5], [22, JETTY.z1 - .5]]) put(L, 'PierPost', x, JETTY.y - 1.6, z, x, [1, .7, 1]);
    for (const p of [polar(55, 68 * D), polar(55, -68 * D), polar(56, 15 * D), polar(56, -15 * D)]) put(L, 'Buoy', p.x, -.7, p.z, p.x, 1.2);
    return L;
  }

  // ================= text =================
  const font = (px) => `${px}px Fredoka, "Fredoka One", sans-serif`;
  const tex = (w, h, draw) => { const t = paint(w, h, draw); t.anisotropy = 8; return t; };
  const write = (g, s, x, y, px, fill, line = '#3a2013', lw = px * .16) => { g.font = font(px); g.textAlign = 'center'; g.textBaseline = 'middle'; g.lineJoin = 'round'; if (lw) { g.strokeStyle = line; g.lineWidth = lw; g.strokeText(s, x, y); } g.fillStyle = fill; g.fillText(s, x, y); };
  const rr = (g, x, y, w, h, r, fill, line, lw) => { g.beginPath(); g.roundRect(x, y, w, h, r); g.fillStyle = fill; g.fill(); if (line) { g.strokeStyle = line; g.lineWidth = lw; g.stroke(); } };
  function sign(w, h, t, x, y, z, ry = 0, lit = .8) { const m = new T.Mesh(new T.PlaneGeometry(w, h), new T.MeshBasicMaterial({ map: t, transparent: true, color: new T.Color(lit, lit, lit).convertLinearToSRGB?.() || '#fff' })); m.material.color.set('#ffffff'); m.material.toneMapped = false; m.position.set(x, y, z); m.rotation.y = ry; root.add(m); m.userData.sign = true; extra.signTris += 2; return m; }
  const extra = { signTris: 0, inked: [], custom: 0 };

  // ================= new geometry =================
  const bins = {};
  const bin = (name, sheet = 'W', ink = 0) => bins[name] ||= new Bin(sheet, ink);
  function floors() {
    const deck = bin('floor', 'W', 0), under = bin('beams', 'W', .13);
    const bands = ['tan', 'tan', 'tan', 'tan', 'tan', 'brown'];
    const boards = (B, x0, x1, z0, z1, y, seed, band) => { const n = Math.round((z1 - z0) / 2.45), d = (z1 - z0) / n; for (let i = 0; i < n; i++) plank(B, { len: x1 - x0, w: d - .1, band: band || bands[(i * 5 + seed) % 6], seed: seed + i, place: frame([x0, y, z0 + d * (i + .5)], [1, 0, 0]), step: 40 }); };
    boards(deck, WALK.x0, WALK.x1, WALK.z0, WALK.z1, Y, 11);
    // the round end: boards across, each cut to the circle
    const z0 = WALK.z1, z1 = DECK.z + DECK.r - .6, n = Math.round((z1 - z0) / 2.45), d = (z1 - z0) / n;
    for (let i = 0; i < n; i++) { const z = z0 + d * (i + .5), h = Math.sqrt(Math.max(1, DECK.r ** 2 - (z - DECK.z) ** 2)), cuts = [-h, ...(h > 17 ? [(i % 2 ? 1 : -1) * h * .28] : []), h];
      for (let k = 0; k + 1 < cuts.length; k++) plank(deck, { len: cuts[k + 1] - cuts[k] - .08, w: d - .1, band: bands[(i * 5 + k * 2) % 6], seed: 200 + i * 3 + k, place: frame([cuts[k], Y, z], [1, 0, 0]), step: 40 }); }
    // kerb all round the deck
    const join = Math.atan2(13, WALK.z1 - DECK.z), N = 28;
    for (let i = 0; i < N; i++) { const a = -join + 2 * join * i / N, b = -join + 2 * join * (i + 1) / N, p = polar(DECK.r - .2, a), q = polar(DECK.r - .2, b); plank(under, { len: p.distanceTo(q) + .12, w: 1.5, th: 1.1, band: 'brown', seed: 400 + i, place: frame([p.x, Y + .16, p.z], sub(q.toArray(), p.toArray())), step: 40, wear: .4 }); }
    for (const x of [-12.6, 12.6]) plank(under, { len: WALK.z1 - WALK.z0, w: 1, th: 1.2, band: 'brown', seed: 77 + x, place: frame([x, Y - .35, WALK.z0], [0, 0, 1]), step: 28 });
    // painted ring round the bell: flat, no outline
    const ringB = bin('paint', 'W', 0);
    for (let i = 0; i < 24; i++) { const a = i / 24 * Math.PI * 2, b = (i + 1) / 24 * Math.PI * 2, P = (t) => [TOWER.x + Math.sin(t) * 13, Y + .06, TOWER.z + Math.cos(t) * 13], p = P(a), q = P(b); plank(ringB, { len: Math.hypot(...sub(q, p)), w: 1.5, th: .1, c: .02, wear: 0, band: i % 2 ? 'red' : 'white', seed: i + 1, place: frame(p, sub(q, p)), step: 20 }); }
    // side decks
    boards(deck, LOUNGE.x0, LOUNGE.x1 - .1, LOUNGE.z0, LOUNGE.z1, Y - .03, 31, 'tan');
    boards(deck, STAND.x0 + .1, STAND.x1, STAND.z0, STAND.z1, Y - .03, 41);
    for (const S of [LOUNGE, STAND]) for (const z of [S.z0 + .3, S.z1 - .3]) plank(under, { len: S.x1 - S.x0, w: .9, th: 1.1, band: 'brown', seed: z | 0, place: frame([S.x0, Y - .4, z], [1, 0, 0]), step: 20 });
    // jetty: steps down from the boardwalk to a low float
    const steps = 6;
    for (let i = 0; i < steps; i++) { const x = 13 + (i + .5) * (JETTY.stepsTo - 13) / steps, y = Y - (i + 1) * (Y - JETTY.y) / (steps + 1); plank(under, { len: 12, w: 1.3, th: .5, band: i % 2 ? 'tan' : 'brown', seed: 500 + i, place: frame([x, y, 106], [0, 0, 1]), step: 6 }); }
    for (const z of [105.8, 118.2]) log(under, [13, Y - .7, z], [JETTY.stepsTo + .3, JETTY.y - .6, z], .45);
    boards(deck, JETTY.stepsTo, JETTY.x1, JETTY.z0, JETTY.z1, JETTY.y, 61);
    for (const [a, b] of [[[21, JETTY.z0], [33, JETTY.z0]], [[33, JETTY.z0], [33, JETTY.z1]], [[21, JETTY.z1], [33, JETTY.z1]]]) log(under, [a[0], JETTY.y - .55, a[1]], [b[0], JETTY.y - .55, b[1]], .6);
  }
  function slipways() {
    const wood = bin('slip', 'W', 0), rails = bin('rails', 'W', .11), mats = [];
    for (const s of SLIPS) {
      const out = [Math.sin(s.th), 0, Math.cos(s.th)], e = [Math.cos(s.th), 0, -Math.sin(s.th)], a = polar(s.r0, s.th, Y + .02).toArray(), b = polar(s.r1, s.th, s.y1).toArray(), dir = norm(sub(b, a)), up = norm(cross(e, dir)), L = Math.hypot(...sub(b, a));
      const nUp = up[1] < 0 ? mul(up, -1) : up, n = 5;
      for (let i = 0; i < n; i++) { const c = add(a, mul(dir, L * (i + .5) / n)); plank(wood, { len: s.w, w: L / n - .14, th: .45, band: i % 2 ? 'tan' : 'brown', seed: 700 + s.n * 10 + i, place: frame(add(c, mul(e, -s.w / 2)), e, nUp), step: 40, wear: .6 }); }
      for (const k of [-1, 1]) log(rails, add(add(a, mul(e, k * (s.w / 2 + .2))), mul(nUp, .05)), add(add(b, mul(e, k * (s.w / 2 + .2))), mul(nUp, .05)), .42, { sides: 6, around: 2 });
      s.a = a; s.dir = dir; s.up = nUp; s.len = L; s.e = e;
      // painted number mat on the deck, where the rider waits: flat, no outline
      const m = sign(4.6, 4.6, tex(256, 256, (g) => { g.beginPath(); g.arc(128, 128, 120, 0, 7); g.fillStyle = s.color; g.fill(); g.lineWidth = 14; g.strokeStyle = '#fff6da'; g.stroke(); write(g, String(s.n), 128, 136, 150, '#fff', '#3a2013', 22); }), 0, 0, 0);
      const p = polar(28.6, s.th, Y + .08); m.position.copy(p); m.rotation.set(-Math.PI / 2, 0, 0); m.rotateZ(s.th + Math.PI);
      // the board waiting at the top of the slipway
      s.boardAt = add(add(a, mul(dir, 3.8)), mul(nUp, .42));
      // matching flag on the left corner
      const f = polar(33.2, s.th + 7.5 * D);
      log(rails, [f.x, Y - .5, f.z], [f.x, Y + 14, f.z], .28, { sides: 6, around: 1, pong: false });
      flag(f.x, Y + 12.3, f.z, 4.6, 2.9, tex(256, 160, (g) => { g.fillStyle = s.color; g.fillRect(0, 0, 256, 160); g.fillStyle = '#fff6da'; g.fillRect(0, 0, 256, 14); g.fillRect(0, 146, 256, 14); write(g, String(s.n), 128, 86, 110, '#fff', '#3a2013', 18); }), 0);
      mats.push(m);
    }
  }
  // a waving cloth, flying toward +x from its pole, readable from both sides (the back gets its own copy)
  function flag(x, y, z, w, h, map, turn = 0) {
    const both = [];
    for (const back of [0, 1]) {
      const g = new T.PlaneGeometry(w, h, 10, 1), p = g.attributes.position, u = g.attributes.uv;
      for (let i = 0; i < p.count; i++) { const k = p.getX(i) / w + .5; let lx = k * w, lz = Math.sin(k * 6 + x) * .35 * k; p.setXYZ(i, lx, p.getY(i), lz); if (back) u.setX(i, 1 - u.getX(i)); }
      g.computeVertexNormals();
      const m = new T.Mesh(g, new T.MeshLambertMaterial({ map, side: back ? T.BackSide : T.FrontSide, emissive: '#ffffff', emissiveMap: map, emissiveIntensity: .28 }));
      m.position.set(x, y, z); m.rotation.y = turn; m.castShadow = true; root.add(m); both.push(m);
    }
    extra.signTris += 20; return both;
  }
  function bunting(a, b, drop, n) {
    const rope = bin('ropes', 'W', 0); const P = (t) => [a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t - drop * 4 * t * (1 - t), a[2] + (b[2] - a[2]) * t];
    tube(rope, { path: Array.from({ length: 13 }, (_, i) => P(i / 12)), r: .14, sides: 4, band: 'rope', around: 1 });
    for (let i = 1; i < n; i++) { const p = P(i / n), q = P(i / n + .5 / n), g = new T.BufferGeometry(); g.setAttribute('position', new T.Float32BufferAttribute([...p, ...q, (p[0] + q[0]) / 2, (p[1] + q[1]) / 2 - 1.5, (p[2] + q[2]) / 2], 3)); g.computeVertexNormals(); const c = COLORS[i % 8]; const m = new T.Mesh(g, new T.MeshLambertMaterial({ color: c, emissive: c, emissiveIntensity: .3, side: T.DoubleSide })); root.add(m); extra.signTris += 1; }
  }
  const gold = () => toon('#ffbe2b');
  let bellGroup, stormFlag, countdownMats = [];
  function tower() {
    const wood = bin('tower', 'W', .2), { x, z, hx, hz } = TOWER;
    for (const sx of [-1, 1]) for (const sz of [-1, 1]) { log(wood, [x + sx * hx, Y - 3, z + sz * hz], [x + sx * hx, 41, z + sz * hz], 1.05, { jitter: .08, seed: sx * 3 + sz + 9 }); for (const y of [Y + 1.4, 24.6, 37.2]) tube(wood, { path: [[x + sx * hx, y, z + sz * hz], [x + sx * hx, y + 1.1, z + sz * hz]], r: 1.35, sides: 10, band: 'rope', around: 3 }); }
    for (const sz of [-1, 1]) for (const [y, th] of [[37.6, 1.5], [27.4, 1]]) plank(wood, { len: hx * 2 + 3, w: 1.4, th, band: 'brown', seed: y + sz, place: frame([x - hx - 1.5, y + th / 2, z + sz * hz], [1, 0, 0]), step: 8 });
    for (const sx of [-1, 1]) plank(wood, { len: hz * 2 + 2, w: 1.3, th: 1.4, band: 'brown', seed: 5 + sx, place: frame([x + sx * hx, 39.4, z - hz - 1], [0, 0, 1]), step: 8 });
    // roof: four boarded faces, red and cream, to a point
    const roof = bin('roof', 'W', .22), e = 10.4, ey = 40.4, top = [x, 50.5, z];
    const corners = [[x - e, ey, z - e * .92], [x + e, ey, z - e * .92], [x + e, ey, z + e * .92], [x - e, ey, z + e * .92]];
    for (let f = 0; f < 4; f++) { const a = corners[f], b = corners[(f + 1) % 4], n = 6; for (let i = 0; i < n; i++) { const P = (t) => [a[0] + (b[0] - a[0]) * t, a[1], a[2] + (b[2] - a[2]) * t], p = P(i / n), q = P((i + 1) / n), t = [top[0], top[1], top[2]], band = i % 2 ? 'white' : 'red', down = (s) => [s[0], s[1] - .9, s[2]]; const v = [p, q, t, down(p), down(q), down(t)], U = [[0, V(band, .1)], [0, V(band, .9)], [1.1, V(band, .5)]]; roof.solid(v, [[0, 1, 2], [3, 5, 4], [0, 3, 4, 1], [1, 4, 5, 2], [2, 5, 3, 0]], [U, [U[0], U[2], U[1]], [U[0], U[0], U[1], U[1]], [U[1], U[1], U[2], U[2]], [U[2], U[2], U[0], U[0]]]); } }
    log(wood, [x, 50, z], [x, 64, z], .42);
    // the bell, hung from a cross beam
    plank(wood, { len: hx * 2, w: 1.6, th: 1.6, band: 'dark', seed: 3, place: frame([x - hx, 39.4, z], [1, 0, 0]), step: 8 });
    bellGroup = new T.Group(); bellGroup.position.set(x, 37.6, z); bellGroup.scale.setScalar(1.12); root.add(bellGroup);
    const prof = [[0, -.2], [.9, -.35], [2.0, -1.2], [2.5, -2.6], [2.75, -4.6], [3.2, -6.4], [4.1, -7.6], [4.55, -8.5], [4.2, -9.1], [3.6, -8.8], [0, -8.4]].map((q) => new T.Vector2(q[0], q[1] - .6));
    const bm = solid(new T.LatheGeometry(prof.slice().reverse(), 18), gold(), bellGroup, inkMat(.2));
    const lip = solid(new T.TorusGeometry(4.4, .42, 6, 20).rotateX(Math.PI / 2), toon('#e8920f'), bellGroup, inkMat(.14)); lip.position.y = -9.1;
    const band = solid(new T.TorusGeometry(2.72, .24, 4, 18).rotateX(Math.PI / 2), toon('#e8920f'), bellGroup, null); band.position.y = -4.9;
    const cl = solid(new T.SphereGeometry(1.0, 10, 6), toon('#8a5a2a'), bellGroup, inkMat(.14)); cl.position.y = -10.1;
    const loop = solid(new T.TorusGeometry(.8, .28, 5, 10), toon('#e8920f'), bellGroup, inkMat(.12)); loop.position.y = -.2;
    extra.custom += 11 * 28 * 2 * 2 + 1500;
    // countdown boards, facing the plaza and the sea
    for (const [dz, ry, k] of [[-hz - 1.05, Math.PI, 0], [hz + 1.05, 0, 1]]) {
      plank(wood, { len: 17.4, w: 9.8, th: .7, band: 'dark', seed: 60 + k, place: frame([x - 8.7, 22.4, z + dz], [1, 0, 0], [0, 0, Math.sign(dz)]), step: 8, wear: .2 });
      const m = sign(16.4, 8.9, countdown(false), x, 22.4, z + dz + Math.sign(dz) * .1, ry); countdownMats.push(m);
    }
    stormFlag = flag(x + .3, 61, z, 10.5, 6.2, tex(384, 224, (g) => { g.fillStyle = '#2d3a78'; g.fillRect(0, 0, 384, 224); g.fillStyle = '#ffd23c'; g.beginPath(); for (const [px, py] of [[210, 22], [132, 122], [182, 122], [156, 204], [262, 90], [208, 90], [248, 22]]) g.lineTo(px, py); g.closePath(); g.fill(); g.lineWidth = 10; g.strokeStyle = '#3a2013'; g.stroke(); g.strokeRect(5, 5, 374, 214); }), 0);
    const ball = solid(new T.SphereGeometry(.85, 8, 6), gold(), root, inkMat(.12)); ball.position.set(x, 64.4, z);
    for (const sx of [-1, 1]) for (const k of [-1, 1]) { const q = polar(33.3, sx * (k < 0 ? 126 : 63) * D); bunting([x + sx * hx, 38, z + k * hz], [q.x, Y + 7.5, q.z], 3.4, 16); }
  }
  function countdown(storm) {
    return tex(1024, 556, (g) => { rr(g, 8, 8, 1008, 540, 54, storm ? '#33204f' : '#fff6e2', '#4a2d1a', 16); write(g, storm ? 'STORM BELL!' : 'Storm in', 512, 150, storm ? 130 : 150, storm ? '#ffd23c' : '#422a1a', '#3a2013', storm ? 22 : 0); write(g, storm ? 'RIDE OUT!' : '4:30', 512, 385, storm ? 190 : 290, storm ? '#fff' : '#e8582c', '#3a2013', storm ? 30 : 26); });
  }
  function arch() {
    const wood = bin('arch', 'W', .18), { z, x, beam } = ARCH;
    for (const k of [-1, 1]) { log(wood, [k * x, -4, z], [k * x, beam + 2.6, z], 1.25, { jitter: .08, seed: k + 5 }); for (const y of [Y + 1.5, beam - 2.4]) tube(wood, { path: [[k * x, y, z], [k * x, y + 1.5, z]], r: 1.55, sides: 10, band: 'rope', around: 4 }); log(wood, [k * x, beam - 5.5, z], [k * (x - 5.5), beam + .2, z], .65); }
    plank(wood, { len: x * 2 + 5, w: 2.4, th: 2, band: 'brown', seed: 91, place: frame([-x - 2.5, beam + 2, z], [1, 0, 0]), step: 6 });
    trophy(beam + 2);
    // the three best riders of the last chase, on a board beside the left post (seen from the plaza)
    const bx = 20.6, by = 16.8;
    plank(wood, { len: 12.4, w: 10.6, th: .8, band: 'dark', seed: 93, place: frame([bx - 6.2, by, z + .1], [1, 0, 0], [0, 0, -1]), step: 8, wear: .2 });
    const bestMap = tex(760, 640, (g) => { rr(g, 8, 8, 744, 624, 46, '#fff6e2', '#4a2d1a', 16); write(g, 'Last chase:', 380, 78, 76, '#422a1a', 0, 0); write(g, 'best rider', 380, 164, 92, '#e8582c', '#3a2013', 14);
      [['1', 'Mia', '#ffc21f'], ['2', 'Leo', '#c3cede'], ['3', 'Sam', '#e39a5a']].forEach(([n, name, c], i) => { const y = 286 + i * 128; rr(g, 46, y - 54, 668, 108, 30, i ? '#f3e4c4' : '#ffe59a', '#4a2d1a', 7); g.beginPath(); g.arc(116, y, 42, 0, 7); g.fillStyle = c; g.fill(); g.lineWidth = 7; g.stroke(); write(g, n, 116, y + 3, 58, '#fff', '#3a2013', 10); write(g, name, 390, y + 3, 72, '#422a1a', 0, 0); }); });
    sign(11.4, 9.6, bestMap, bx, by, z + .04, Math.PI); sign(11.4, 9.6, bestMap, bx, by, z + .96, 0);
    log(wood, [x, beam - .4, z], [bx + 6.4, beam - .4, z], .45);
    for (const dx of [-4.5, 4.5]) tube(bin('ropes', 'W', 0), { path: [[bx + dx, beam - .4, z], [bx + dx, by + 5.1, z]], r: .18, sides: 5, band: 'rope' });
    log(wood, [bx + 6.6, -4, z], [bx + 6.6, beam + .2, z], .7);
  }
  // the chase's serpent: its blue look and its outline
  const BLUE = `uniform sampler2D s;uniform float glow;varying vec3 N,L;varying vec2 T;void main(){vec3 n=normalize(N),e=normalize(L),d=normalize(vec3(.45,.8,.42));vec3 t=texture2D(s,T).rgb;
float l=.88+.12*n.y+.22*max(0.,dot(n,d));vec3 c=t*l*mix(vec3(.62,.62,.95),vec3(1.),glow*.35);float lum=dot(t,vec3(.3,.6,.1));float lit=smoothstep(.12,.3,lum);
float gold=smoothstep(.20,.42,t.r-t.b)*smoothstep(.55,.75,t.r);c=mix(c,vec3(1.,.95,.35),gold*(.55+.45*glow));
float rim=pow(1.-abs(dot(n,e)),3.);c+=vec3(.35,.95,1.)*rim*lit*(.7+.5*glow);c+=vec3(.05,.22,.28)*smoothstep(.45,.85,lum)*glow;gl_FragColor=vec4(min(c,vec3(1.)),1.);}`;
  const FAT = new T.Matrix4().makeScale(1, 1.6, 1.6);
  function serpentFish(seed, glow, still) {
    const data = JSON.parse(JSON.stringify(SERPENT.data));
    for (const b of data.bones) { if (still) { b.swing = []; b.slide = []; delete b.trail; delete b.fold; } else if (/^(Body|Spine)/.test(b.name)) for (const s of b.swing) { if (s[0][1]) s[1] *= .1; else if (s[0][2]) s[1] *= .15; } }
    const f = new Fish('sea-serpent', data, SERPENT.sheet, seed);
    f.mat.fragmentShader = BLUE; f.mat.uniforms.glow.value = glow; f.mat.needsUpdate = true; f.mesh.visible = true;
    return f;
  }
  function seat(f) { f.mesh.matrix.multiply(FAT); f.mesh.matrixWorldNeedsUpdate = true; }
  function trophy(y) {
    const f = serpentFish(7, .25, true), size = 3.7;
    // keep the head only: face, jaws, horns and frills
    const g = f.mesh.geometry, P = g.attributes.position, B = g.attributes.bone, W = g.attributes.load, ix = Array.from(g.index.array), keep = [];
    const head = new Set(SERPENT.data.bones.map((b, i) => (/^(Body|Jaw|Horn|Side|Back|FinC|Beard|Eye|Lid)/.test(b.name) ? i : -1)));
    const is = (v) => { let best = 0; for (let e = 1; e < 4; e++) if (W.getComponent(v, e) > W.getComponent(v, best)) best = e; return head.has(B.getComponent(v, best)) && (B.getComponent(v, best) > 0 || P.getX(v) > 3.45); };
    for (let i = 0; i < ix.length; i += 3) if (is(ix[i]) && is(ix[i + 1]) && is(ix[i + 2])) keep.push(ix[i], ix[i + 1], ix[i + 2]);
    g.setIndex(keep); SERPENT.headTris = keep.length / 3;
    // nose toward world +x, turned a little to the plaza
    const yaw = 112 * D, nose = v3(-Math.sin(yaw), 0, -Math.cos(yaw)), at = R2R([0, y + 3.6, ARCH.z]).addScaledVector(nose, -3.9 * size);
    f.put(at, yaw, 0, 0, size, 2.2, [0, 0], 0); seat(f);
    // a wooden collar closes the neck and a block holds it on the beam
    const wood = bin('arch', 'W', .18), neck = at.clone().addScaledVector(nose, 3.5 * size), n = v3(-nose.x, nose.y, -nose.z), mid = R2R(neck.toArray()); // render -> world
    log(wood, [mid.x - n.x * .2, mid.y, mid.z - n.z * .2], [mid.x + n.x * 1.3, mid.y, mid.z + n.z * 1.3], 3.4, { sides: 14, around: 6, caps: 'log1' });
    plank(wood, { len: 9, w: 2.6, th: 1.5, band: 'dark', seed: 95, place: frame([-5.5, y + 1.4, ARCH.z], [1, 0, 0]), step: 40 });
  }
  function furniture() {
    const wood = bin('furn', 'W', 0), { z0 } = LOUNGE;
    // sun loungers facing the sea side of the lounge deck: flat boards, no outline
    for (let i = 0; i < 3; i++) {
      const cx = -27.5 + i * 5.4, cz = 135.3;
      plank(wood, { len: 5, w: 2.6, th: .45, band: 'brown', seed: 800 + i, place: frame([cx, Y + 1.15, cz - 3.2], [0, 0, 1]), step: 40 });
      plank(wood, { len: 3.2, w: 2.3, th: .4, band: i % 2 ? 'white' : 'red', seed: 820 + i, place: frame([cx, Y + 1.55, cz - 2.2], [0, .75, -.66]), step: 40, wear: .2 });
      for (const dz of [-2.6, 1.3]) plank(wood, { len: 2.2, w: 1, th: .4, band: 'dark', seed: 830 + i, place: frame([cx - 1.1, Y + .5, cz + dz], [1, 0, 0], [0, 0, 1]), step: 40 });
    }
    // a three step stand, watching the sea
    for (let i = 0; i < 3; i++) {
      const z = STAND.z0 + 9.6 - i * 3.9, y = Y + 1.5 + i * 1.7;
      plank(wood, { len: 13, w: 3.4, th: .6, band: i % 2 ? 'brown' : 'tan', seed: 850 + i, place: frame([14.6, y, z], [1, 0, 0]), step: 40 });
      for (const x of [15.6, 26.6]) plank(wood, { len: y - Y, w: 1.4, th: .9, band: 'dark', seed: 860 + i, place: frame([x, Y - .1, z], [0, 1, 0], [0, 0, 1]), step: 40 });
    }
  }
  function boardsOnHub(map) {
    // what the game draws on the three leaderboards
    for (const e of map.list) if (e.p === 'BoardFrame') {
      const t = Math.abs(e.a[0]) > 30 ? ['Richest Tank', '#35b6b4'] : e.a[0] < 0 ? ['Heaviest Catch', '#f5b02e'] : ['Robux Spent', '#f06fb0'];
      const G = new T.Group(); G.position.set(...e.a); G.rotation.y = e.r; root.add(G);
      const s = e.s[0], m = new T.Mesh(new T.PlaneGeometry(7.4 * s, 8.4 * s), new T.MeshBasicMaterial({ map: tex(512, 580, (g) => { rr(g, 4, 4, 504, 572, 34, '#fff6e2', '#4a2d1a', 10); rr(g, 22, 22, 468, 84, 26, t[1], '#4a2d1a', 7); write(g, t[0], 256, 67, 54, '#fff', '#3a2013', 9); for (let i = 0; i < 5; i++) { const y = 160 + i * 84; rr(g, 30, y - 34, 452, 68, 20, i % 2 ? '#f3e4c4' : '#fbeed2'); write(g, String(i + 1), 68, y + 2, 40, '#422a1a', 0, 0); rr(g, 110, y - 14, 190 - i * 18, 28, 14, '#c9ab80'); rr(g, 370, y - 14, 90, 28, 14, t[1]); } }) }));
      m.position.set(0, 5.9 * s, .75 * s); m.userData.panel = true; G.add(m);
    }
  }

  // ================= dolls, boards, pets =================
  const HAIR = ['#5b3320', '#2b1a14', '#c9742e', '#f0c654', '#7a3b22', '#3b2a20', '#e0662a', '#8a5a2a'];
  const POSES = {
    idle: { hip: [0, 2.3, 0], lean: 0, side: 0, twist: 0, look: 0, nod: 0, handR: [1.55, 2.3, -.1], handL: [-1.55, 2.3, -.1], footR: [.55, 0, 0], footL: [-.55, 0, 0] },
    wave: { hip: [0, 2.3, 0], lean: -.03, side: .04, twist: .2, look: .25, nod: -.05, handR: [2.3, 5.6, -.2], handL: [-1.55, 2.3, -.1], footR: [.6, 0, .1], footL: [-.6, 0, -.1] },
    point: { hip: [0, 2.25, 0], lean: -.06, side: 0, twist: -.15, look: 0, nod: -.1, handR: [1.55, 2.3, 0], handL: [-1.5, 4.6, -1.6], footR: [.6, 0, .3], footL: [-.6, 0, -.3] },
    surf: { hip: [0, 1.75, 0], lean: -.2, side: 0, twist: .5, look: -.45, nod: .05, handR: [1.9, 3.1, -.8], handL: [-1.8, 3.0, .6], footR: [.15, 0, -1.1], footL: [-.15, 0, 1.1], toes: .9 },
  };
  function doll(shirtColor, hair, pose, pos, face, mood_ = 'calm') {
    mood(mood_); stand(POSES[pose]);
    const g = me.clone(true); g.visible = true;
    let shirtMat = body.torso.material, hairHex = new T.Color('#5b3320').getHex();
    const own = shirtColor && toon(shirtColor), ownHair = toon(hair);
    g.traverse((o) => { if (!o.isMesh) return; if (Array.isArray(o.material)) o.material = o.material.slice(); else if (own && (o.material === shirtMat || o.material.map === shirtMat.map && shirtMat.map)) o.material = own; else if (o.material.color && o.material.color.getHex() === hairHex) o.material = ownHair; });
    g.position.copy(R2R(pos)); g.quaternion.setFromAxisAngle(v3(0, 1, 0), Math.atan2(face[0], face[2])); g.userData.doll = true; scene.add(g);
    return g;
  }
  // a flat board: a 16 point outline, one step thick, with one dark rim (about 120 triangles with the rim)
  function boardGeo() {
    const s = new T.Shape(), half = [[0, -3.1], [.62, -2.7], [.92, -1.6], [1, 0], [.9, 1.5], [.55, 2.6], [0, 3.15]];
    half.forEach(([x, y], i) => (i ? s.lineTo(x, y) : s.moveTo(x, y))); for (const [x, y] of half.slice(1, -1).reverse()) s.lineTo(-x, y);
    const g = new T.ExtrudeGeometry(s, { depth: .22, bevelEnabled: false }).rotateX(-Math.PI / 2), p = g.attributes.position, u = g.attributes.uv;
    for (let i = 0; i < p.count; i++) u.setXY(i, p.getX(i) / 2.2 + .5, -p.getZ(i) / 6.5 + .5);
    return g;
  }
  let oneBoard;
  function surfboard(color, at, dir, up) {
    // at/dir/up in world
    oneBoard ||= boardGeo();
    const g = new T.Group(), art = tex(128, 360, (c) => { c.fillStyle = color; c.fillRect(0, 0, 128, 360); c.fillStyle = '#fff6da'; c.fillRect(56, 0, 16, 360); c.fillRect(0, 70, 128, 20); c.fillRect(0, 102, 128, 8); });
    const m = new T.Mesh(oneBoard, new T.MeshLambertMaterial({ map: art, emissive: '#ffffff', emissiveMap: art, emissiveIntensity: .3 })); m.castShadow = true; g.add(m);
    const rim = new T.Mesh(oneBoard, new T.MeshBasicMaterial({ color: '#3a2013', side: T.BackSide })); rim.scale.set(1.13, 1.7, 1.04); rim.position.y = -.08; g.add(rim);
    const f = R2R(dir).normalize(), u = R2R(up).normalize(), x = f.clone().cross(u).normalize(), z = f.clone().negate();
    g.quaternion.setFromRotationMatrix(new T.Matrix4().makeBasis(x, u, z)); g.position.copy(R2R(at)); g.scale.set(1.15, 1.15, 1.15); scene.add(g); return g;
  }
  function pet(color, x, y, z, face) {
    const g = new T.Group(); solid(new T.SphereGeometry(.95, 18, 12), toon(color), g, inkMat(.09)); const eye = new T.SphereGeometry(.17, 8, 6);
    for (const k of [-1, 1]) { const e = solid(eye, toon('#2b1a14'), g, null); e.position.set(k * .34, .2, -.88); const f = solid(new T.ConeGeometry(.3, .7, 8), toon(color), g, inkMat(.07)); f.position.set(k * .55, .95, 0); f.rotation.z = -k * .4; }
    g.position.copy(R2R([x, y, z])); g.rotation.y = Math.atan2(face[0], face[2]); scene.add(g);
  }

  // ================= storm: the chase's sky, clouds, sea and serpent =================
  const SERPENT = {};
  const ASIDE = 30 * D; // where the serpent sits, measured from straight out (+z) toward world +x
  function farSerpent() {
    const f = serpentFish(453.6, .55, false), DEG = 180 / Math.PI, t = 2.0;
    const slope = (i) => .7 * Math.cos(i * .5 - 2.6) * ease(0, 3, i), snake = (i) => .1 * Math.sin(i * .34) * ease(0, 4, i);
    for (const b of f.data.bones) { const m = /^Spine(\d+)$/.exec(b.name); if (b.name === 'Body') b.live = [0, -16, 0]; else if (m) { const i = +m[1]; b.live = [0, (slope(i) - slope(i - 1)) * DEG, (snake(i) - snake(i - 1)) * DEG]; } }
    // side on to the camera, the head toward the pier side
    const at = R2R([Math.sin(ASIDE) * 300 - 40, 34, 180 + Math.cos(ASIDE) * 300]);
    f.put(at, -(Math.PI / 2 - ASIDE) - .45, .12, 0, 17, t, [t * 2.6, 2.4], 0); seat(f);
    puffN = 0; const P = [], v = v3(0, 0, 0);
    for (let i = 0; i < 700; i++) { const a = rand(i * 3) * 6.28, r = 90 * Math.sqrt(rand(i * 7)); puff(at.x + Math.cos(a) * r, rand(i * 5) * 2, at.z + Math.sin(a) * r * .25, .5 + 2.2 * Math.pow(rand(i * 11), 3)); }
  }
  function swell() {
    // a long wall of water standing up on the horizon
    const W = 3000, g = new T.PlaneGeometry(W, 1, 200, 10), p = g.attributes.position, col = [];
    for (let i = 0; i < p.count; i++) { const x = p.getX(i), k = .5 - p.getY(i), h = 22 + 8 * Math.sin(x * .011) + 4 * Math.sin(x * .029), y = -1 + h * Math.sin(k * Math.PI * .55); p.setXYZ(i, x, y, -(720 - 60 * Math.pow(k, 2.2))); const c = k > .9 ? new T.Color('#d6f4ff') : new T.Color('#0a3579').lerp(new T.Color('#2aa9c4'), k * k); col.push(c.r, c.g, c.b); }
    g.setAttribute('color', new T.Float32BufferAttribute(col, 3)); const m = new T.Mesh(g, new T.MeshBasicMaterial({ vertexColors: true, side: T.DoubleSide }));
    const turn = new T.Group(); turn.rotation.y = ASIDE; turn.add(m); scene.add(turn);
    for (let i = 0; i < 900; i++) { const x = -900 + rand(i) * 1800, h = 22 + 8 * Math.sin(x * .011) + 4 * Math.sin(x * .029), q = v3(x, h - 1.4 + Math.pow(rand(i * 3), 4) * 5, -661).applyAxisAngle(v3(0, 1, 0), ASIDE); puff(q.x, q.y, q.z, .8 + 2.6 * Math.pow(rand(i * 7), 4)); }
    puffs.count = puffN; puffs.instanceMatrix.needsUpdate = true;
  }
  const glowTex = () => tex(128, 128, (g) => { const r = g.createRadialGradient(64, 64, 0, 64, 64, 64); r.addColorStop(0, 'rgba(255,236,170,1)'); r.addColorStop(.25, 'rgba(255,190,80,.65)'); r.addColorStop(1, 'rgba(255,150,40,0)'); g.fillStyle = r; g.fillRect(0, 0, 128, 128); });
  function storm(map) {
    // the sky and light of the chase (/tmp/chase/chase-src.js): dark blue violet, pale along the horizon
    sky.material = new T.ShaderMaterial({ side: T.BackSide, depthWrite: false, fog: false, uniforms: { a: { value: new T.Color('#171a4a') }, m: { value: new T.Color('#3b3f8e') }, b: { value: new T.Color('#a9bbe8') } },
      vertexShader: 'varying vec3 d;void main(){d=normalize(position);gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.);}',
      fragmentShader: 'varying vec3 d;uniform vec3 a,m,b;void main(){float h=clamp(d.y,0.,1.);vec3 c=mix(b,m,smoothstep(.015,.11,h));c=mix(c,a,smoothstep(.10,.42,h));gl_FragColor=vec4(c,1.);\n#include <colorspace_fragment>\n}' });
    scene.fog.color.set('#7f93c4'); scene.fog.near = 420; scene.fog.far = 2200; clouds.visible = false;
    const cloudTex = (k) => paint(1024, 420, (g) => {
      const lobes = Array.from({ length: 13 }, (_, i) => { const u = (i + .5) / 13, h = Math.sin(u * Math.PI); return [110 + u * 804 + 30 * (rand(i + k * 9) - .5), 300 - h * (50 + 110 * rand(i * 2 + k * 31)), 44 + h * (40 + 50 * rand(i * 3 + k * 17))]; });
      const blob = (dy, c, s = 1) => { g.fillStyle = c; g.beginPath(); for (const [x, y, r] of lobes) { g.moveTo(x + r * s, y + dy); g.arc(x, y + dy, r * s, 0, 7); } g.rect(120, 270 + dy, 784, 56); g.fill(); };
      blob(0, '#ffffff'); g.globalCompositeOperation = 'source-atop'; g.fillStyle = '#9a9a9a'; g.fillRect(0, 0, 1024, 420); blob(26, '#6e6e6e'); blob(92, '#565656', .96); g.fillStyle = '#d8d8d8'; g.fillRect(0, 318, 1024, 12);
      g.globalCompositeOperation = 'destination-out'; g.fillStyle = '#000'; g.fillRect(0, 330, 1024, 100);
    });
    const cm = ['#5b5aa8', '#4a4a94', '#6c6fbc'].map((c, k) => new T.MeshBasicMaterial({ map: cloudTex(k), color: c, transparent: true, depthWrite: false, fog: false }));
    for (let i = 0; i < 40; i++) { const hi = i % 3, a = rand(i * 3.3) * 6.28, s = 520 + 620 * rand(i * 5.1), y = [120, 270, 460][hi] + 80 * rand(i * 7.7), d = 1900 - hi * 90; const m = new T.Mesh(new T.PlaneGeometry(s, s * .41), cm[hi]); m.position.set(Math.sin(a) * d, y, Math.cos(a) * d); m.lookAt(0, y * .75, 0); m.renderOrder = -9 + (2 - hi) * .1; scene.add(m); }
    seaU.deepC.value = 1; seaU.dark = { value: 1 };
    sea.material.fragmentShader = sea.material.fragmentShader.replace('uniform float swirl,deepC;', 'uniform float swirl,deepC,dark;').replace('c=pow(min(c,vec3(1.)),vec3(2.2));', 'c=min(c,vec3(1.));c=mix(c,c*vec3(.46,.50,.80),dark);c=pow(c,vec3(2.2));'); sea.material.uniforms.dark = seaU.dark; sea.material.needsUpdate = true;
    scene.traverse((o) => { if (o.isHemisphereLight) { o.color.set('#c4ccff'); o.groundColor.set('#6c6488'); o.intensity = 1.6; } });
    sun.color.set('#cfd8ff'); sun.intensity = 1.6;
    // lanterns: glow cards on every lamp, with real light on the planks near the arena
    const gl = glowTex(), card2 = (p, s, o = .9, c = '#ffffff') => { const m = new T.Sprite(new T.SpriteMaterial({ map: gl, color: c, transparent: true, depthWrite: false, blending: T.AdditiveBlending, opacity: o, fog: false })); m.position.copy(R2R(p)); m.scale.set(s, s, 1); scene.add(m); };
    const lamps = map.list.filter((e) => e.p === 'LampPost' && (e.g === 'Hub' || e.g === 'Ring'));
    lamps.forEach((e) => card2([e.a[0], e.a[1] + 7.1, e.a[2]], 7.5, .85));
    lamps.filter((e) => e.added && (e.a[2] > 140 || Math.abs(e.a[0]) === 13 && e.a[2] < 120)).forEach((e) => { const l = new T.PointLight('#ffb04a', 130, 34, 1.7); l.position.copy(R2R([e.a[0], e.a[1] + 7.2, e.a[2]])); scene.add(l); });
    const bellLight = new T.PointLight('#ffd27a', 700, 60, 1.7); bellLight.position.copy(R2R([0, 24, 165])); scene.add(bellLight);
    // the bell swings and rings
    bellGroup.rotation.z = .42; const rm = new T.MeshBasicMaterial({ color: '#ffe680', transparent: true, depthWrite: false, fog: false });
    const rings2 = new T.Group(); rings2.position.set(TOWER.x, 31, TOWER.z); rings2.rotation.y = -80 * D; root.add(rings2);
    for (const k of [-1, 1]) [9.5, 13, 16.5].forEach((r, i) => { const m = new T.Mesh(new T.TorusGeometry(r, .6 - i * .1, 6, 30, .9), rm.clone()); m.material.opacity = .95 - i * .24; m.rotation.z = k > 0 ? -.45 : Math.PI - .45; rings2.add(m); });
    countdownMats.forEach((m) => { m.material.map = countdown(true); m.material.needsUpdate = true; });
    stormFlag.forEach((m) => { m.rotation.y = 68 * D; }); // streaming in the storm wind
    farSerpent(); swell();
    // lightning
    const bolt = (x, y, z, seed) => { const pts = [[x, y, z]]; for (let i = 1; i <= 7; i++) pts.push([x + (rand(seed + i) - .5) * 60, y - i * y / 7, z]); for (let i = 0; i < 7; i++) { const a = R2R(pts[i]), b = R2R(pts[i + 1]), d = b.clone().sub(a); const m = new T.Mesh(new T.CylinderGeometry(1.3 - i * .12, 1.4 - i * .12, d.length(), 5), new T.MeshBasicMaterial({ color: '#fdf7ff', fog: false })); m.position.copy(a).addScaledVector(d, .5); m.quaternion.setFromUnitVectors(v3(0, 1, 0), d.normalize()); scene.add(m); } card2(pts[2], 110, .5, '#c9b0ff'); };
    bolt(Math.sin(ASIDE + .5) * 700, 260, Math.cos(ASIDE + .5) * 700, 3); bolt(Math.sin(ASIDE - .35) * 800, 250, Math.cos(ASIDE - .35) * 800, 21);
    // rain
    const N = 2600, rp = new Float32Array(N * 6); for (let i = 0; i < N; i++) { const x = -170 + rand(i) * 340, y = 4 + rand(i * 3) * 100, z = 20 + rand(i * 7) * 330, p = R2R([x, y, z]); rp.set([p.x, p.y, p.z, p.x + .8, p.y + 4.2, p.z], i * 6); }
    const rg = new T.BufferGeometry(); rg.setAttribute('position', new T.BufferAttribute(rp, 3)); scene.add(new T.LineSegments(rg, new T.LineBasicMaterial({ color: '#cfe0ff', transparent: true, opacity: .22 })));
  }

  // ================= build =================
  let cam, renderer, mapData, stats;
  async function build(mode, kit, textures) {
    const map = mapData = kit; RAMP_AT.length = 2;
    delete map.meshes.TableSet_Wi;
    map.meshes.Leg_W = map.meshes.PierPostPlain_W; map.pieces = null;
    SERPENT.data = await (await fetch('serpent.json')).json(); SERPENT.sheet = await new T.TextureLoader().loadAsync('sheet-sea-serpent.webp'); SERPENT.sheet.flipY = false; SERPENT.sheet.anisotropy = 4;
    const gone = mode === 'before' ? [] : map.list.filter(removed);
    map.list = map.list.filter((e) => !gone.includes(e));
    const fresh = mode === 'before' ? [] : pieces(); map.list.push(...fresh);
    const triOf = (e) => Object.entries(map.meshes).filter(([n]) => new RegExp(`^${e.p}_[WNSL]i?$`).test(n)).reduce((a, [, m]) => a + atob(m.i).length / (m.wide ? 4 : 2) / 3, 0);
    stats = { removed: gone.reduce((a, e) => a + triOf(e), 0), removedList: count(gone), reusedAdded: fresh.reduce((a, e) => a + triOf(e), 0), reusedList: count(fresh) };
    await loadMap(map, textures);
    for (const o of [me, board, bobber, line.mesh, still, night, dome, shafts, ...rod, reel, reelCap, coins, coinInk, sea]) o.visible = false;
    sea.visible = true; puffs.count = 0;
    world.traverse((o) => { if (o.isMesh && !(o.material.type === 'MeshBasicMaterial' && !o.material.map)) { o.castShadow = o.receiveShadow = true; } });
    boardsOnHub(map);
    world.traverse((o) => { if (o.isMesh && o.material.map === textures.wood) o.material.side = T.DoubleSide; });
    if (mode !== 'before') {
      const wood = new T.MeshLambertMaterial({ map: textures.wood, emissive: '#ffffff', emissiveMap: textures.wood, emissiveIntensity: .02 });
      floors(); slipways(); tower(); arch(); furniture();
      const mats = { W: wood };
      for (const b of Object.values(bins)) b.mesh(mats);
      for (const s of SLIPS) if (mode !== 'storm') surfboard(s.color, s.boardAt, s.dir, s.up);
      const tri = (o) => { let n = 0; o.traverse((m) => { if (m.isMesh && !m.userData.panel) n += (m.geometry.index ? m.geometry.index.count : m.geometry.attributes.position.count) / 3; }); return n; };
      stats.custom = Object.fromEntries(Object.entries(bins).map(([n, b]) => [n, b.tris * (b.ink ? 2 : 1)]));
      oneBoard ||= boardGeo(); stats.newGeometry = tri(root); stats.waitingBoards = 8 * 2 * (oneBoard.attributes.position.count / 3); stats.trophyHead = SERPENT.headTris; // the model carries its own outline
      stats.added = stats.reusedAdded + stats.newGeometry + stats.waitingBoards + stats.trophyHead;
      stats.net = stats.added - stats.removed;
    }
    if (mode === 'storm') storm(map);
    seaShade.scale.set(4, 1, 4); seaShade.position.set(0, .04, -150);
    sun.shadow.mapSize.set(4096, 4096); sun.shadow.normalBias = .25; sun.shadow.bias = -.0004;
    return stats;
  }
  const count = (L) => L.reduce((a, e) => ((a[e.p] = (a[e.p] || 0) + 1), a), {});

  // ================= cameras and people per picture =================
  function people(name) {
    if (name === 'players') {
      doll(null, HAIR[0], 'idle', [-3.2, Y, 66], [.06, 0, 1]); pet('#ffd23c', -6.2, Y + 2.3, 67.5, [.3, 0, 1]);
      doll('#f0433a', HAIR[3], 'point', [5.5, Y, 108], [-.1, 0, 1]); doll('#55c84a', HAIR[1], 'wave', [-6, Y, 134], [.5, 0, -1]); doll('#9a5cf0', HAIR[2], 'idle', [7.5, Y, 160], [0, 0, 1]); pet('#22c3bd', 10, Y + 2.2, 159, [0, 0, 1]);
      doll('#ff8f1f', HAIR[4], 'idle', [-11, Y, 172], [.4, 0, 1]);
    }
    if (name === 'after') for (let i = 0; i < 8; i++) { const s = SLIPS[i], p = polar(23 + (i % 3) * 1.5, s.th); doll(COLORS[i], HAIR[i], i % 3 === 1 ? 'wave' : 'idle', [p.x, Y, p.z], [Math.sin(s.th), 0, Math.cos(s.th)]); }
    if (name === 'storm') SLIPS.forEach((s, i) => {
      surfboard(s.color, s.boardAt, s.dir, s.up);
      const feet = add(s.boardAt, mul(s.up, .3));
      doll(COLORS[i], HAIR[i], 'surf', feet, [s.dir[0], 0, s.dir[2]], i % 3 === 0 ? 'awe' : 'grit');
    });
  }
  const layout = () => ({
    islands: 'bigger islands of branch origin/claude/project-thread-tnxsg9 (Brain/Design/Bigger islands.md)',
    units: 'studs, game world coordinates (x, y up, z); front slot at 0 degrees is +z; deck surface y = 5, water y = 0',
    replaces: 'MainPier piece and its rails, lamps, ropes, banner posts, life rings and net crates',
    boardwalk: { x: [WALK.x0, WALK.x1], z: [WALK.z0, WALK.z1], topY: Y, width: WALK.x1 - WALK.x0 },
    endDeck: { center: [DECK.x, Y, DECK.z], radius: DECK.r },
    stormBellTower: { center: [TOWER.x, Y, TOWER.z], postsAt: [[-7, 172], [7, 172], [-7, 184], [7, 184]], bellMouthY: 27.4, countdownBoards: { size: [16.4, 8.9], y: 22.4, z: [171, 185] }, roofY: [40.4, 50.5], flagTopY: 64.4 },
    trophyArch: { z: ARCH.z, postsX: [-ARCH.x, ARCH.x], beamUndersideY: ARCH.beam, head: { model: 'sea-serpent (chase), head triangles only', size: 3.7, yawTowardPlazaDeg: 22 }, headTopY: 36, bestRiderBoard: { center: [20.6, 16.8, ARCH.z], size: [11.4, 9.6] } },
    slipways: SLIPS.map((s) => ({ player: s.n, color: NAMES[s.n - 1], angleDeg: +(s.th / D).toFixed(1), top: polar(s.r0, s.th, Y).toArray().map((v) => +v.toFixed(1)), bottom: polar(s.r1, s.th, s.y1).toArray().map((v) => +v.toFixed(1)), width: s.w, flag: polar(33.2, s.th + 7.5 * D, Y).toArray().map((v) => +v.toFixed(1)) })),
    loungeDeck: { x: [LOUNGE.x0, LOUNGE.x1], z: [LOUNGE.z0, LOUNGE.z1], topY: Y },
    watchingStand: { x: [STAND.x0, STAND.x1], z: [STAND.z0, STAND.z1], topY: Y, steps: 3 },
    jetty: { steps: { x: [13, JETTY.stepsTo], z: [106, 118], fromY: Y, toY: JETTY.y }, float: { x: [JETTY.stepsTo, JETTY.x1], z: [JETTY.z0, JETTY.z1], topY: JETTY.y } },
    reusedPieces: pieces().map((e) => ({ p: e.p, a: e.a.map((v) => +v.toFixed(2)), r: +e.r.toFixed(3), s: e.s.map((v) => +v.toFixed(3)) })),
  });
  return { build, people, layout, SLIPS, DECK, TOWER, Y, R2R, polar };
})();
