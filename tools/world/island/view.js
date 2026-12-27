// Draws one home island in WebGL for the design board (section 8): sun with shadows, clear tank water, fish that bend along their path.
const VS = `#version 300 es
in vec3 p; in vec4 n; in vec2 t; uniform mat4 cam, sun; uniform vec4 path, tank; uniform float d, sway, way; uniform vec3 half_; uniform bool fish;
out vec3 P, N; out vec2 T; out vec4 S;
// a loop of two straights and two half circles: x = half the straight, y = radius. Gives the place and the direction at distance s
vec4 lane(float s) { float L = 2. * path.x, A = 3.14159265 * path.y, C = 2. * (L + A); s = mod(s, C);
  if (s < L) return vec4(-path.x + s, -path.y, 1, 0); s -= L;
  if (s < A) { float a = s / path.y - 1.5707963; return vec4(path.x + cos(a) * path.y, sin(a) * path.y, -sin(a), cos(a)); } s -= A;
  if (s < L) return vec4(path.x - s, path.y, -1, 0); s -= L;
  float a = s / path.y + 1.5707963; return vec4(-path.x + cos(a) * path.y, sin(a) * path.y, -sin(a), cos(a)); }
void main() { vec3 q = p, m = n.xyz;
  if (fish) { float back = clamp((half_.y - p.y) / (2. * half_.y), 0., 1.); // the nose looks to +y: 0 at the nose, 1 at the tail
    vec4 l = lane((d + p.y) * way); vec2 f = l.zw * way, r = vec2(f.y, -f.x);
    float x = p.x + sin(d * 1.9 / max(1., half_.y * .55) + back * 4.) * sway * half_.y * back * back;
    vec2 g = l.xy + r * x, k = r * n.x + f * n.y; float c = cos(tank.w), s = sin(tank.w);
    q = tank.xyz + vec3(g.x * c - g.y * s, g.x * s + g.y * c, path.z + p.z); m = vec3(k.x * c - k.y * s, k.x * s + k.y * c, n.z); }
  P = q; N = m; T = t; S = sun * vec4(q, 1); gl_Position = cam * vec4(q, 1); }`;
const FS = `#version 300 es
precision highp float; precision highp sampler2DShadow; in vec3 P, N; in vec2 T; in vec4 S; out vec4 o;
uniform sampler2D tex; uniform sampler2DShadow dark; uniform vec4 flat_; uniform vec3 eye, light; uniform int kind; uniform float time;
vec3 lin(vec3 c) { return pow(c, vec3(2.2)); }
float lit() { vec3 q = S.xyz * .5 + .5; if (any(greaterThan(abs(q - .5), vec3(.5)))) return 1.; float a = 0.; for (int i = -1; i < 2; i++) for (int j = -1; j < 2; j++) a += texture(dark, q + vec3(vec2(i, j) / 2048., -.0012)); return a / 9.; }
void main() { vec3 n = normalize(N), c; float a = 1.;
  if (kind == 1) { c = lin(flat_.rgb) * 1.25; o = vec4(pow(c, vec3(.4545)), 1); return; }              // lamps
  c = kind == 2 || kind == 3 || kind == 4 ? lin(flat_.rgb) : lin(texture(tex, T).rgb); vec3 v = normalize(eye - P);
  if (kind == 3) { float w = sin(P.x * .35 + time) * sin(P.y * .3 - time * .8) + sin(P.x * .13 - P.y * .21 + time * .6); c *= 1. + w * .035; c = mix(c, vec3(.42, .68, .92), pow(1. - max(v.z, 0.), 4.) * .75); float far = length(P.xy); c = mix(c, vec3(.30, .62, .90), smoothstep(150., 900., far)); n = vec3(0, 0, 1); }
  if (kind == 4) { a = flat_.a; o = vec4(pow(c, vec3(.4545)) * a, a); return; }                          // tank water
  if (kind == 0 && dot(n, v) < 0. && !gl_FrontFacing) n = -n;
  float s = max(dot(n, light), 0.) * lit(); vec3 up = mix(vec3(.30, .28, .26), vec3(.44, .55, .70), n.z * .5 + .5);
  if (flat_.a > 1.5) { s = .45 + .55 * s; up *= 1.15; }  // fish: the water spreads the light, so no dark side
  c *= up + vec3(1.02, .95, .82) * s * .86; o = vec4(pow(min(c, 1.), vec3(.4545)), 1); }`;
const vec = { sub: (a, b) => a.map((q, i) => q - b[i]), dot: (a, b) => a.reduce((s, q, i) => s + q * b[i], 0), cross: (a, b) => [a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0]], unit: (a) => { const l = Math.hypot(...a); return a.map((q) => q / l); } };
const times = (a, b) => { const o = new Float32Array(16); for (let c = 0; c < 4; c++) for (let r = 0; r < 4; r++) for (let k = 0; k < 4; k++) o[c * 4 + r] += a[k * 4 + r] * b[c * 4 + k]; return o; };
const look = (eye, at, up) => { const z = vec.unit(vec.sub(eye, at)), x = vec.unit(vec.cross(up, z)), y = vec.cross(z, x); return new Float32Array([x[0], y[0], z[0], 0, x[1], y[1], z[1], 0, x[2], y[2], z[2], 0, -vec.dot(x, eye), -vec.dot(y, eye), -vec.dot(z, eye), 1]); };
const lens = (fov, wide, n, f) => { const s = 1 / Math.tan(fov / 2); return new Float32Array([s / wide, 0, 0, 0, 0, s, 0, 0, 0, 0, (f + n) / (n - f), -1, 0, 0, 2 * f * n / (n - f), 0]); };
const bytes = (s) => Uint8Array.from(atob(s), (c) => c.charCodeAt(0));
const LIGHT = vec.unit([-.46, -.62, .82]);  // from the front left, so the glass side is bright
class IslandView {
  constructor(canvas) {
    const g = this.g = canvas.getContext('webgl2', { antialias: true, alpha: false });
    if (!g) throw new Error('no WebGL');
    this.canvas = canvas; this.tex = {}; this.parts = []; this.fish = [];
    const p = this.p = g.createProgram();
    for (const [k, s] of [[g.VERTEX_SHADER, VS], [g.FRAGMENT_SHADER, FS]]) { const q = g.createShader(k); g.shaderSource(q, s); g.compileShader(q); if (!g.getShaderParameter(q, g.COMPILE_STATUS)) throw new Error(g.getShaderInfoLog(q)); g.attachShader(p, q); }
    ['p', 'n', 't'].forEach((a, i) => g.bindAttribLocation(p, i, a)); g.linkProgram(p); g.useProgram(p);
    this.u = new Proxy({}, { get: (o, k) => o[k] ??= g.getUniformLocation(p, k) });
    const d = this.depth = g.createTexture(); g.activeTexture(g.TEXTURE1); g.bindTexture(g.TEXTURE_2D, d); g.texStorage2D(g.TEXTURE_2D, 1, g.DEPTH_COMPONENT24, 2048, 2048);
    for (const [k, q] of [[g.TEXTURE_MIN_FILTER, g.LINEAR], [g.TEXTURE_MAG_FILTER, g.LINEAR], [g.TEXTURE_COMPARE_MODE, g.COMPARE_REF_TO_TEXTURE], [g.TEXTURE_COMPARE_FUNC, g.LEQUAL], [g.TEXTURE_WRAP_S, g.CLAMP_TO_EDGE], [g.TEXTURE_WRAP_T, g.CLAMP_TO_EDGE]]) g.texParameteri(g.TEXTURE_2D, k, q);
    this.fb = g.createFramebuffer(); g.bindFramebuffer(g.FRAMEBUFFER, this.fb); g.framebufferTexture2D(g.FRAMEBUFFER, g.DEPTH_ATTACHMENT, g.TEXTURE_2D, d, 0); g.bindFramebuffer(g.FRAMEBUFFER, null);
    g.activeTexture(g.TEXTURE0); g.uniform1i(this.u.tex, 0); g.uniform1i(this.u.dark, 1); g.uniform3fv(this.u.light, LIGHT);
    const R = 62, box = new Float32Array([1 / R, 0, 0, 0, 0, 1 / R, 0, 0, 0, 0, -1 / 90, 0, 0, 0, -1, 1]); this.sun = times(box, look(LIGHT.map((q) => q * 90), [0, 0, 4], [0, 0, 1]));
  }
  mesh({ v, i }) { return this.raw(bytes(v), bytes(i)); }
  raw(v, i) { const g = this.g, a = g.createVertexArray(); g.bindVertexArray(a); g.bindBuffer(g.ARRAY_BUFFER, g.createBuffer()); g.bufferData(g.ARRAY_BUFFER, v, g.STATIC_DRAW); g.bindBuffer(g.ELEMENT_ARRAY_BUFFER, g.createBuffer()); g.bufferData(g.ELEMENT_ARRAY_BUFFER, i, g.STATIC_DRAW);
    [[3, g.FLOAT, false, 0], [4, g.BYTE, true, 12], [2, g.FLOAT, false, 16]].forEach(([n, t, z, o], k) => { g.enableVertexAttribArray(k); g.vertexAttribPointer(k, n, t, z, 24, o); }); return { a, n: i.byteLength / 4 }; }
  quads(list) { const v = new ArrayBuffer(list.length * 96), f = new Float32Array(v), b = new Int8Array(v), i = []; list.forEach((q, k) => { const n = vec.unit(vec.cross(vec.sub(q[1], q[0]), vec.sub(q[3], q[0]))); q.forEach((p, j) => { const o = (k * 4 + j) * 6; f.set(p, o); n.forEach((x, a) => { b[(o + 3) * 4 + a] = x * 127; }); }); i.push(...[0, 1, 2, 0, 2, 3].map((x) => x + k * 4)); }); return this.raw(new Uint8Array(v), new Uint8Array(new Uint32Array(i).buffer)); }
  async image(name, url) { const im = new Image(); im.crossOrigin = 'anonymous'; im.src = url; await im.decode(); const g = this.g, t = this.tex[name] = g.createTexture(); g.bindTexture(g.TEXTURE_2D, t); g.texImage2D(g.TEXTURE_2D, 0, g.RGBA, g.RGBA, g.UNSIGNED_BYTE, im); g.generateMipmap(g.TEXTURE_2D); g.texParameteri(g.TEXTURE_2D, g.TEXTURE_MIN_FILTER, g.LINEAR_MIPMAP_LINEAR); const e = g.getExtension('EXT_texture_filter_anisotropic'); if (e) g.texParameterf(g.TEXTURE_2D, e.TEXTURE_MAX_ANISOTROPY_EXT, 8); }
  load(d) {
    for (const [k, q] of Object.entries(d.groups)) { const [kind, c] = k.split(':'); this.parts.push({ ...this.mesh(q), kind: { glow: 1, plain: 2 }[kind] ?? 0, tex: kind, c: c ? [...c.split(',').map(Number), 1] : [1, 1, 1, 1] }); }
    const S = 4000; this.sea = { ...this.quads([[[-S, -S, 0], [S, -S, 0], [S, S, 0], [-S, S, 0]]]), kind: 3, c: [.09, .66, .79, 1] };
    const { at, turn, water: m, corner: k } = d.tank, h = k.map((q, i) => Math.abs(q - m[i])), c = Math.cos(turn), s = Math.sin(turn), P = (x, y, z) => [at[0] + x * c - y * s, at[1] + x * s + y * c, at[2] + m[2] + z], [X, Y, Z] = h;
    this.floor = { ...this.quads([[P(-X, -Y, .3 - Z), P(X, -Y, .3 - Z), P(X, Y, .3 - Z), P(-X, Y, .3 - Z)]]), kind: 2, c: [.94, .87, .70, 1] }; this.parts.push(this.floor);
    this.walls = [[[-X, Y], [X, Y]], [[-X, -Y], [-X, Y]], [[X, -Y], [X, Y]], [[X, -Y], [-X, -Y]]].map(([a, b]) => ({ ...this.quads([[P(...a, -Z), P(...b, -Z), P(...b, Z), P(...a, Z)]]), kind: 4, c: [.62, .88, .98, .13], mid: P((a[0] + b[0]) / 2, (a[1] + b[1]) / 2, 0) }));
    this.walls.push({ ...this.quads([[P(-X, -Y, Z), P(X, -Y, Z), P(X, Y, Z), P(-X, Y, Z)]]), kind: 4, c: [.80, .96, 1, .32], mid: P(0, 0, Z) });
    this.tank = [...at, turn];
    for (const [n, q] of Object.entries(d.fish)) for (const [x, r, z, start, speed, way, sway] of q.lanes) this.fish.push({ ...this.mesh(q), kind: 0, tex: n, half: q.size.map((a) => a / 2), path: [x, r, z, 0], start, speed, way, sway, c: [1, 1, 1, 2] });
  }
  draw(eye, at, t, fov = .75) {
    const { g, u, canvas } = this, w = canvas.width, h = canvas.height; g.useProgram(this.p); g.enable(g.DEPTH_TEST); g.uniformMatrix4fv(u.sun, false, this.sun); g.uniform3fv(u.eye, eye); g.uniform1f(u.time, t); g.uniform4fv(u.tank, this.tank);
    const one = (q) => { g.uniform1i(u.kind, q.kind); g.uniform4fv(u.flat_, q.c); if (q.kind === 0) { g.activeTexture(g.TEXTURE0); g.bindTexture(g.TEXTURE_2D, this.tex[q.tex]); } g.bindVertexArray(q.a); g.drawElements(g.TRIANGLES, q.n, g.UNSIGNED_INT, 0); };
    const swim = () => { g.uniform1i(u.fish, 1); g.enable(g.CULL_FACE); for (const f of this.fish) { g.uniform4fv(u.path, f.path); g.uniform1f(u.d, f.start + t * f.speed); g.uniform1f(u.sway, f.sway); g.uniform1f(u.way, f.way); g.uniform3fv(u.half_, f.half); one(f); } g.disable(g.CULL_FACE); g.uniform1i(u.fish, 0); };
    if (!this.shaded) { g.activeTexture(g.TEXTURE1); g.bindTexture(g.TEXTURE_2D, null); g.bindFramebuffer(g.FRAMEBUFFER, this.fb); g.viewport(0, 0, 2048, 2048); g.clear(g.DEPTH_BUFFER_BIT); g.colorMask(false, false, false, false); g.uniformMatrix4fv(u.cam, false, this.sun); this.parts.forEach(one); g.colorMask(true, true, true, true); g.bindFramebuffer(g.FRAMEBUFFER, null); this.shaded = true; }
    g.activeTexture(g.TEXTURE1); g.bindTexture(g.TEXTURE_2D, this.depth); g.viewport(0, 0, w, h); g.clearColor(.60, .80, .95, 1); g.clear(g.COLOR_BUFFER_BIT | g.DEPTH_BUFFER_BIT);
    g.uniformMatrix4fv(u.cam, false, times(lens(fov, w / h, .5, 3000), look(eye, at, [0, 0, 1])));
    this.parts.forEach(one); one(this.sea); swim();
    g.enable(g.BLEND); g.blendFunc(g.ONE, g.ONE_MINUS_SRC_ALPHA); g.depthMask(false); const far = (q) => Math.hypot(...vec.sub(q.mid, eye)); [...this.walls].sort((a, b) => far(b) - far(a)).forEach(one); g.depthMask(true); g.disable(g.BLEND);
  }
}
