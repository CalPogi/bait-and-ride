// Draws the fish in WebGL for the design board. pose() is the motion the game will copy: every bone only turns and slides.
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
// eyelids: 0 open, 1 shut. One blink per `gap` seconds at an uneven moment, sometimes two, sometimes a long happy squint
function lids(t, gap, seed) {
  const n = Math.floor(t / gap), at = (n + .15 + .5 * dice(n + seed)) * gap, kind = dice(n * 3.7 + seed), long = kind > .8 ? .75 : .05;
  const shut = (a, l) => smooth(a, a + .07, t) * (1 - smooth(a + .07 + l, a + .2 + l, t));
  return Math.max(shut(at, long), kind < .3 ? shut(at + .28, .03) : 0);
}
// where the eyes look: they jump to a new spot, then rest there
function gaze(t, seed) {
  const n = Math.floor(t / 1.15), k = smooth(0, .12, t - n * 1.15), spot = (i) => dice(i + seed) < .3 ? [0, 0] : [(dice(i * 1.3 + seed) - .5) * 28, (dice(i * 2.1 + seed) - .5) * 22];
  const a = spot(n - 1), b = spot(n);
  return [a[0] + (b[0] - a[0]) * k, a[1] + (b[1] - a[1]) * k];
}
// how wide the mouth is: it breathes, and now and then takes a big gulp
function gulp(t, [open, by, speed], seed) {
  const n = Math.floor(t / 5), a = (n + .2 + .5 * dice(n * 1.9 + seed)) * 5, big = smooth(a, a + .25, t) * (1 - smooth(a + .55, a + .9, t));
  return Math.min(1, Math.max(0, open + by * Math.sin(t * speed + seed)) * (1 - big) + big);
}
// every bone's matrix at time t. bend: how sharply the path turns (radians a stud), so the body follows round corners
function pose(f, t, bend = 0) {
  const m = f.move, seed = f.seed, beats = 2 * Math.PI * m.beat * (t + m.glide / .8 * Math.sin(.8 * t)), power = .8 + .45 * m.glide * Math.cos(.8 * t);
  const wave = ([axis, deg, kb, kt, lag, rest = 0]) => axis.map((q) => q * (rest + deg * (kb ? power : 1) * Math.sin(kb * beats + kt * t - lag)));
  const shut = lids(t, m.blink, seed), [gx, gy] = gaze(t, seed), wide = gulp(t, m.mouth, seed), at = {};
  return f.bones.map((b) => {
    const up = b.parent && at[b.parent], v = [0, 0, 0], p = b.pivot.map((q, i) => q - (up ? up.pivot[i] : 0));
    for (const s of b.swing) wave(s).forEach((q, i) => { v[i] += q * RAD; });
    for (const s of b.slide) wave([...s, 0]).forEach((q, i) => { p[i] += q; });
    if (b.bend) v[2] -= bend * b.bend;
    if (b.open) for (let i = 0; i < 3; i++) { v[i] += b.axis[i] * b.open * RAD * (1 - shut); p[i] += b.tuck[i] * (1 - shut); }
    if (b.name.startsWith('Eye')) { v[2] += gx * RAD; v[1] += gy * RAD; }
    if (b.shut) b.shut.forEach((q, i) => { p[i] += q * (1 - wide); });
    const M = turn(v, p), W = up ? mul(up.W, M) : M;
    at[b.name] = { W, pivot: b.pivot };
    return mul(W, move(...b.pivot.map((q) => -q)));
  });
}
class FishView {
  constructor(canvas) {
    this.c = canvas;
    const g = this.g = canvas.getContext('webgl', { antialias: true, alpha: true, preserveDrawingBuffer: true });
    if (!g) throw new Error('no webgl');
    const sh = (type, src) => { const s = g.createShader(type); g.shaderSource(s, src); g.compileShader(s); if (!g.getShaderParameter(s, g.COMPILE_STATUS)) throw new Error(g.getShaderInfoLog(s)); return s; };
    const p = this.p = g.createProgram();
    g.attachShader(p, sh(g.VERTEX_SHADER, 'attribute vec3 p;attribute vec3 n;attribute vec2 t;attribute vec4 b,w;uniform mat4 V,M;uniform float k,S;uniform vec2 u;uniform vec3 E;uniform sampler2D B;varying vec3 N,L;varying vec2 T;vec4 r(float i,float j){return texture2D(B,vec2((j+.5)/4.,(i+.5)/128.));}void main(){vec4 q=vec4(p*k,1.);vec3 o=n;if(S>.5){vec4 x=vec4(0.),y=x,z=x;for(int i=0;i<4;i++){x+=w[i]*r(b[i],0.);y+=w[i]*r(b[i],1.);z+=w[i]*r(b[i],2.);}q=vec4(dot(x,q),dot(y,q),dot(z,q),1.);o=vec3(dot(x.xyz,n),dot(y.xyz,n),dot(z.xyz,n));}q=M*q;gl_Position=V*q;L=E-q.xyz;N=mat3(M)*o;T=t*u.y+u.x;T.y=1.-T.y;}'));
    g.attachShader(p, sh(g.FRAGMENT_SHADER, 'precision highp float;uniform sampler2D s;uniform vec4 c;uniform float f;varying vec3 N,L;varying vec2 T;void main(){if(f>1.5){gl_FragColor=texture2D(s,T)*c;return;}if(f>.5){gl_FragColor=vec4(c.rgb*c.a,c.a);return;}vec3 n=normalize(N),e=normalize(L),d=normalize(vec3(.35,-.55,.75));float l=.72+.16*n.z+.36*max(0.,dot(n,d)),h=pow(max(0.,dot(n,normalize(d+e))),40.)*.16;gl_FragColor=vec4(min(texture2D(s,T).rgb*c.rgb*l+h,1.),1.);}'));
    ['p', 'n', 't', 'b', 'w'].forEach((n, i) => g.bindAttribLocation(p, i, n));
    g.linkProgram(p);
    g.useProgram(p);
    this.u = {};
    for (const n of ['V', 'M', 'k', 'u', 's', 'c', 'f', 'S', 'E', 'B']) this.u[n] = g.getUniformLocation(p, n);
    g.enable(g.DEPTH_TEST);
    g.blendFunc(g.ONE, g.ONE_MINUS_SRC_ALPHA);
    [0, 1, 2].forEach((i) => g.enableVertexAttribArray(i));
    this.quad = g.createBuffer();
    // the bones travel to the graphics card in a small texture, 128 rows of 4
    if (!g.getExtension('OES_texture_float') || !g.getParameter(g.MAX_VERTEX_TEXTURE_IMAGE_UNITS)) throw new Error('no float textures');
    this.rows = new Float32Array(128 * 16);
    this.bones = g.createTexture();
    g.activeTexture(g.TEXTURE1);
    g.bindTexture(g.TEXTURE_2D, this.bones);
    for (const [k, q] of [[g.TEXTURE_MIN_FILTER, g.NEAREST], [g.TEXTURE_MAG_FILTER, g.NEAREST], [g.TEXTURE_WRAP_S, g.CLAMP_TO_EDGE], [g.TEXTURE_WRAP_T, g.CLAMP_TO_EDGE]]) g.texParameteri(g.TEXTURE_2D, k, q);
    g.uniform1i(this.u.B, 1);
    g.activeTexture(g.TEXTURE0);
    this.sprite = this.sprites();
  }
  // left: a soft glow, right: a four-point sparkle
  sprites() {
    const g = this.g, c = document.createElement('canvas'), x = c.getContext('2d'), tex = g.createTexture();
    c.width = 256; c.height = 128;
    const soft = (cx, r, stops) => { const k = x.createRadialGradient(cx, 64, 0, cx, 64, r); stops.forEach(([a, q]) => k.addColorStop(a, `rgba(255,255,255,${q})`)); x.fillStyle = k; x.fillRect(cx - 64, 0, 128, 128); };
    soft(64, 62, [[0, 1], [.35, .45], [.7, .1], [1, 0]]);
    soft(192, 40, [[0, .5], [1, 0]]);
    x.fillStyle = '#fff'; x.beginPath(); x.moveTo(192, 6);
    for (const [a, b] of [[250, 64], [192, 122], [134, 64], [192, 6]]) x.quadraticCurveTo(192, 64, a, b);
    x.fill();
    g.bindTexture(g.TEXTURE_2D, tex);
    g.pixelStorei(g.UNPACK_PREMULTIPLY_ALPHA_WEBGL, true);
    g.texImage2D(g.TEXTURE_2D, 0, g.RGBA, g.RGBA, g.UNSIGNED_BYTE, c);
    g.pixelStorei(g.UNPACK_PREMULTIPLY_ALPHA_WEBGL, false);
    g.texParameteri(g.TEXTURE_2D, g.TEXTURE_MIN_FILTER, g.LINEAR);
    return tex;
  }
  bytes(s) { const b = atob(s), o = new Uint8Array(b.length); for (let i = 0; i < b.length; i++) o[i] = b.charCodeAt(i); return o; }
  mesh(m) { const g = this.g, b = g.createBuffer(); g.bindBuffer(g.ARRAY_BUFFER, b); g.bufferData(g.ARRAY_BUFFER, this.bytes(m.d), g.STATIC_DRAW); return { ...m, d: null, b }; }
  async texture(s, type) {
    const g = this.g, bmp = await createImageBitmap(new Blob([this.bytes(s)], { type })), x = g.createTexture();
    g.bindTexture(g.TEXTURE_2D, x);
    g.texImage2D(g.TEXTURE_2D, 0, g.RGBA, g.RGBA, g.UNSIGNED_BYTE, bmp);
    g.generateMipmap(g.TEXTURE_2D);
    g.texParameteri(g.TEXTURE_2D, g.TEXTURE_MIN_FILTER, g.LINEAR_MIPMAP_LINEAR);
    const a = g.getExtension('EXT_texture_filter_anisotropic');
    if (a) g.texParameterf(g.TEXTURE_2D, a.TEXTURE_MAX_ANISOTROPY_EXT, 4);
    return x;
  }
  async load(url) {
    const d = await (await fetch(url)).json();
    this.sheet = await this.texture(d.sheet, 'image/png');
    this.wood = await this.texture(d.wood, 'image/jpeg');
    this.fish = Object.fromEntries(Object.entries(d.fish).map(([n, m], i) => [n, { ...this.mesh(m), seed: i * 7.3 + 1 }]));
    this.tank = Object.entries(d.tank).map(([n, m]) => ({ ...this.mesh(m), glow: n.endsWith('_L') }));
  }
  begin(eye, at, fov) {
    this.eye = eye; this.at = at;
    const g = this.g, r = Math.min(2, window.devicePixelRatio || 1), w = Math.round(this.c.clientWidth * r), h = Math.round(this.c.clientHeight * r);
    if (this.c.width !== w || this.c.height !== h) { this.c.width = w; this.c.height = h; }
    g.viewport(0, 0, w, h);
    g.clearColor(0, 0, 0, 0);
    g.clear(g.COLOR_BUFFER_BIT | g.DEPTH_BUFFER_BIT);
    g.uniform3fv(this.u.E, eye);
    g.uniformMatrix4fv(this.u.V, false, mul(lens(fov * RAD, w / h, 1, 200), look(eye, at)));
  }
  draw(m, M, tex, c = [1, 1, 1, 1], flat = 0) {
    const g = this.g;
    g.bindBuffer(g.ARRAY_BUFFER, m.b);
    g.uniform1f(this.u.S, m.bones ? 1 : 0);
    if (m.bones) { g.vertexAttribPointer(3, 4, g.UNSIGNED_BYTE, false, 24, 16); g.vertexAttribPointer(4, 4, g.UNSIGNED_BYTE, true, 24, 20); }
    for (const i of [3, 4]) m.bones ? g.enableVertexAttribArray(i) : g.disableVertexAttribArray(i);
    g.vertexAttribPointer(0, 3, g.SHORT, true, 24, 0);
    g.vertexAttribPointer(1, 3, g.BYTE, true, 24, 8);
    g.vertexAttribPointer(2, 2, g.UNSIGNED_SHORT, true, 24, 12);
    g.bindTexture(g.TEXTURE_2D, tex);
    g.uniformMatrix4fv(this.u.M, false, M);
    g.uniform1f(this.u.k, m.k);
    g.uniform2f(this.u.u, m.uv[0], m.uv[1]);
    g.uniform4fv(this.u.c, c);
    g.uniform1f(this.u.f, flat);
    g.drawArrays(g.TRIANGLES, 0, m.n);
  }
  pane(a, b, c, d, color) {
    const g = this.g, v = [a, b, c, a, c, d], i = new Int16Array(72);
    v.forEach((q, j) => { for (let e = 0; e < 3; e++) i[j * 12 + e] = q[e] / 20 * 32767; });
    g.bindBuffer(g.ARRAY_BUFFER, this.quad);
    g.bufferData(g.ARRAY_BUFFER, i, g.STREAM_DRAW);
    g.enable(g.BLEND); g.depthMask(color[3] === 1);
    this.draw({ b: this.quad, k: 20, uv: [0, 1], n: 6 }, move(0, 0, 0), this.sheet, color, 1);
    g.disable(g.BLEND); g.depthMask(true);
  }
  drawFish(name, M, t, bend = 0) {
    const g = this.g, f = this.fish[name];
    pose(f, t, bend).forEach((m, i) => { for (let r = 0; r < 3; r++) for (let c = 0; c < 4; c++) this.rows[i * 16 + r * 4 + c] = m[c * 4 + r]; });
    g.activeTexture(g.TEXTURE1);
    g.texImage2D(g.TEXTURE_2D, 0, g.RGBA, 4, 128, 0, g.RGBA, g.FLOAT, this.rows);
    g.activeTexture(g.TEXTURE0);
    this.draw(f, M, this.sheet);
  }
  // glowing dots that always face the viewer: [x, y, z, size, r, g, b, strength, sparkle?]
  lights(list) {
    const g = this.g, z = this.eye.map((q, i) => q - this.at[i]), l = Math.hypot(z[0], z[1]) || 1, right = [-z[1] / l, z[0] / l, 0], n = Math.hypot(...z), up = [-z[0] * z[2] / l / n, -z[1] * z[2] / l / n, l / n];
    g.enable(g.BLEND); g.depthMask(false);
    for (const [x, y, h, s, r, gr, b, a, star] of list) {
      const i = new Int16Array(72), t = new Uint16Array(i.buffer);
      [[-1, -1], [1, -1], [1, 1], [-1, -1], [1, 1], [-1, 1]].forEach(([p, q], j) => {
        [x, y, h].forEach((c, e) => { i[j * 12 + e] = (c + (right[e] * p + up[e] * q) * s) / 40 * 32767; });
        t[j * 12 + 6] = (star ? .5 : 0) * 65535 + (p + 1) / 4 * 65535; t[j * 12 + 7] = (q + 1) / 2 * 65535;
      });
      g.bindBuffer(g.ARRAY_BUFFER, this.quad);
      g.bufferData(g.ARRAY_BUFFER, i, g.STREAM_DRAW);
      this.draw({ b: this.quad, k: 40, uv: [0, 1], n: 6 }, move(0, 0, 0), this.sprite, [r * a, gr * a, b * a, a], 2);
    }
    g.disable(g.BLEND); g.depthMask(true);
  }
  // a warm light behind the Phoenix; in the game this is a PointLight and a soft particle
  glow(p, s) { const z = this.eye.map((q, i) => q - this.at[i]), l = Math.hypot(...z); this.lights([[...p.map((q, i) => q - z[i] / l * 4), s, 1, .74, .34, .6, false]]); }
  // the Phoenix sheds embers from its tail and wings; in the game this is one particle emitter
  embers(M, k, t, count = 26) {
    const out = [];
    for (let i = 0; i < count; i++) {
      const life = 1.6 + dice(i) * 1.4, c = t / life + dice(i + 50), n = Math.floor(c), q = c - n, r = (j) => dice(n * 13.7 + i * 3.1 + j);
      const p = [-.6 - 4.2 * r(1) - 1.5 * q, (r(2) - .5) * (1.6 + q), (r(3) - .4) * 2.6 + 1.3 * q + .15 * Math.sin(t * 3 + i)], a = Math.sin(Math.PI * Math.min(1, q * 1.15)) * (.75 + .25 * Math.sin(t * 11 + i * 2)), star = i % 3 === 0;
      const w = [0, 1, 2].map((e) => M[e] * p[0] + M[4 + e] * p[1] + M[8 + e] * p[2] + M[12 + e]);
      out.push([...w, (star ? .20 + .20 * r(4) : .12 + .10 * r(4)) * k, 1, star ? .82 : .52, star ? .25 : .10, Math.max(0, a), star]);
    }
    this.lights(out);
  }
}
// the six fish in the island tank: three heights, two fish at each on opposite sides of a loop
const LANES = [['hammerhead', 1.35, 13.0, 0], ['clownfish', .8, 13.1, Math.PI], ['phoenix-fish', .8, 9.3, 1.9], ['bluefin-tuna', 1.15, 9.6, 1.9 + Math.PI], ['moray-eel', .92, 5.9, 3.6], ['octopus', .8, 6.6, 3.6 + Math.PI]];
function drawTank(v, t, yaw, pitch) {
  const at = [0, 0, 9.3], r = 40;
  v.begin([at[0] + r * Math.sin(yaw) * Math.cos(pitch), -r * Math.cos(yaw) * Math.cos(pitch), at[2] + r * Math.sin(pitch)], at, 32);
  for (const m of v.tank) v.draw(m, move(0, 0, 0), m.glow ? v.sheet : v.wood, m.glow ? [1, .82, .45, 1] : [1, 1, 1, 1], m.glow ? 1 : 0);
  const X = 12.4, Y = 6.6, a = 3.75, b = 15.6, s = Math.sin(yaw) > 0 ? 1 : -1;
  v.pane([-X, -Y, a], [X, -Y, a], [X, Y, a], [-X, Y, a], [.94, .87, .70, 1]);
  const blue = [.30, .74, .93];
  v.pane([-X, Y, a], [X, Y, a], [X, Y, b], [-X, Y, b], [...blue, .5]);
  v.pane([-s * X, -Y, a], [-s * X, Y, a], [-s * X, Y, b], [-s * X, -Y, b], [...blue, .4]);
  let embers;
  for (const [n, k, z, ph] of LANES) {
    const w = t * .27 + ph, A = 7.6, B = 2.9, x = A * Math.cos(w), y = B * Math.sin(w), dir = Math.atan2(B * Math.cos(w), -A * Math.sin(w));
    const speed = Math.hypot(A * Math.sin(w), B * Math.cos(w)), bend = Math.min(.3, A * B / speed ** 3 * k);
    const M = mul(mul(mul(mul(move(x, y, z + .3 * Math.sin(t * .7 + ph)), turnZ(dir)), turnY(.10 * Math.sin(t * .7 + ph + 2))), turn([-bend * .9, 0, 0], [0, 0, 0])), size(k));
    v.drawFish(n, M, t + ph, bend);
    if (n === 'phoenix-fish') embers = M;
  }
  v.embers(embers, .8, t, 18);
  v.pane([-X, -Y, b], [X, -Y, b], [X, Y, b], [-X, Y, b], [.8, .96, 1, .4]);
  v.pane([s * X, -Y, a], [s * X, Y, a], [s * X, Y, b], [s * X, -Y, b], [...blue, .12]);
  v.pane([-X, -Y, a], [X, -Y, a], [X, -Y, b], [-X, -Y, b], [...blue, .12]);
}
const CLOSE = { 'clownfish': [-.35, 0, -.05, 4.9], 'bluefin-tuna': [-.4, 0, .05, 5.2], 'hammerhead': [-.4, 0, .15, 5.6], 'moray-eel': [-1.6, 0, .2, 7.2], 'octopus': [0, 0, -.6, 7.9], 'phoenix-fish': [-2.0, 0, .75, 8.6] };
function drawClose(v, name, t, yaw, pitch) {
  const [x, y, z, r] = CLOSE[name], d = r * 1.55;
  v.begin([x + d * Math.sin(yaw) * Math.cos(pitch), y - d * Math.cos(yaw) * Math.cos(pitch), z + d * Math.sin(pitch)], [x, y, z], 32);
  const M = move(0, 0, 0);
  if (name === 'phoenix-fish') v.glow([-1.6, 0, .5], 5.6);
  v.drawFish(name, M, t);
  if (name === 'phoenix-fish') v.embers(M, 1, t);
}
