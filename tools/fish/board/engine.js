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
// the last bone of each fin, and the point just past it: where the fire comes out
function ends(bones) {
  const index = Object.fromEntries(bones.map((b, i) => [b.name, i])), parents = new Set(bones.map((b) => b.parent)), tips = [];
  for (const b of bones) if (/^(Tail|Fin|Plume|Wing|Crown)/.test(b.name) && !parents.has(b.name)) { const a = bones[index[b.parent]].pivot; tips.push([b.name, b.pivot.map((q, i) => q + (q - a[i]) * .9)]); }
  return { index, tips };
}
const place = (M, p) => [0, 1, 2].map((e) => M[e] * p[0] + M[4 + e] * p[1] + M[8 + e] * p[2] + M[12 + e]);
// where each picture sits in the effects sheet: left, bottom, right, top
const CELLS = Object.fromEntries(Object.entries({ glow: [0, 0, 256, 256], star: [256, 0, 512, 256], flame: [16, 268, 240, 492], ribbon: [268, 262, 500, 378], ring: [260, 388, 380, 508], sun: [514, 2, 1022, 510] }).map(([n, [a, b, c, d]]) => [n, [a / 1024, 1 - d / 512, c / 1024, 1 - b / 512]]));
// the Mythic flares up every six seconds
const flareAge = (t) => (((t - 1.2) % 6) + 6) % 6;
const flare = (t) => { const a = flareAge(t); return smooth(0, .18, a) * (1 - smooth(.3, 1.5, a)) + smooth(5.4, 6, a) * .35 * (a > 5.4 ? 1 : 0); };
const heat = (t) => { const q = .5 + .5 * Math.sin(t * 2.6), f = flare(t); return [1.05 + .05 * q + .2 * f, 1 + .03 * q + .1 * f, .96 + .1 * f, 1]; };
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
  // one 1024 x 512 picture with every effect: glow, sparkle, flame, ribbon, shock ring, and the sun wheel on the right half
  sprites() {
    const g = this.g, c = document.createElement('canvas'), x = c.getContext('2d'), tex = g.createTexture();
    c.width = 1024; c.height = 512;
    const soft = (cx, cy, r, stops) => { const k = x.createRadialGradient(cx, cy, 0, cx, cy, r); stops.forEach(([a, q]) => k.addColorStop(a, q)); x.fillStyle = k; x.fillRect(cx - r, cy - r, 2 * r, 2 * r); };
    const white = (q) => `rgba(255,255,255,${q})`;
    soft(128, 128, 124, [[0, white(1)], [.35, white(.45)], [.7, white(.1)], [1, white(0)]]);
    soft(384, 128, 80, [[0, white(.5)], [1, white(0)]]);
    x.fillStyle = '#fff'; x.beginPath(); x.moveTo(384, 12);
    for (const [a, b] of [[500, 128], [384, 244], [268, 128], [384, 12]]) x.quadraticCurveTo(384, 128, a, b);
    x.fill();
    // a painted flame: red, orange, gold, cream, each inside the last
    const tongue = (k, color, blur) => {
      x.save(); x.translate(128, 484); x.scale(k, k); x.filter = `blur(${blur}px)`; x.fillStyle = color; x.beginPath(); x.moveTo(0, 0);
      x.bezierCurveTo(-92, -4, -88, -92, -44, -128); x.bezierCurveTo(-46, -100, -30, -92, -22, -102); x.bezierCurveTo(-30, -150, -4, -180, 22, -206);
      x.bezierCurveTo(16, -168, 40, -150, 46, -118); x.bezierCurveTo(56, -122, 60, -134, 58, -148); x.bezierCurveTo(98, -90, 88, -4, 0, 0); x.fill(); x.restore();
    };
    tongue(1, '#f0340a', 3); tongue(.82, '#ff7a12', 3); tongue(.62, '#ffc02a', 4); tongue(.38, '#fff2b0', 5);
    // a ribbon of fire: bright at the left where it leaves the fish, gone at the right
    for (let i = 0; i < 232; i++) {
      const a = i / 231, w = 52 * (1 - a) ** .8 * (1 + .18 * Math.sin(a * 26)), k = x.createLinearGradient(0, 320 - w, 0, 320 + w), q = (1 - a) ** 1.1;
      [[0, '255,70,10', 0], [.2, '255,90,14', .8], [.38, '255,176,36', .95], [.5, '255,240,170', 1], [.62, '255,176,36', .95], [.8, '255,90,14', .8], [1, '255,70,10', 0]].forEach(([at, col, al]) => k.addColorStop(at, `rgba(${col},${al * q})`));
      x.fillStyle = k; x.fillRect(268 + i, 320 - w, 1.2, 2 * w);
    }
    x.strokeStyle = white(.9); x.lineWidth = 5; x.filter = 'blur(1.5px)'; x.beginPath(); x.arc(320, 448, 54, 0, 7); x.stroke(); x.filter = 'none';
    // the sun wheel: curved flames round a ring
    x.translate(768, 256);
    soft(0, 0, 250, [[0, 'rgba(255,190,60,.55)'], [.5, 'rgba(255,150,30,.42)'], [1, 'rgba(255,120,20,0)']]);
    for (const [n, r0, r1, wide, color] of [[12, 150, 250, .17, '#ff5a10'], [12, 150, 226, .115, '#ffb021'], [12, 150, 196, .06, '#fff0a8']]) {
      x.fillStyle = color;
      for (let i = 0; i < n; i++) {
        const long = i % 2 ? .82 : 1, e = r0 + (r1 - r0) * long; x.save(); x.rotate(i / n * 2 * Math.PI); x.beginPath();
        x.moveTo(r0 * Math.cos(wide), r0 * Math.sin(wide)); x.quadraticCurveTo(e * .86, r0 * wide * 1.3, e * Math.cos(.2), e * Math.sin(.2)); x.quadraticCurveTo(e * .84, -r0 * wide * .35, r0 * Math.cos(wide), -r0 * Math.sin(wide)); x.fill(); x.restore();
      }
    }
    for (const [r, w, color] of [[146, 13, '#ff7a12'], [146, 6, '#ffe07a'], [122, 3, '#ffc23a']]) { x.strokeStyle = color; x.lineWidth = w; x.beginPath(); x.arc(0, 0, r, 0, 7); x.stroke(); }
    x.fillStyle = '#ffe07a';
    for (let i = 0; i < 24; i++) { x.save(); x.rotate(i / 24 * 2 * Math.PI); x.beginPath(); x.arc(134, 0, i % 2 ? 2.5 : 4.5, 0, 7); x.fill(); x.restore(); }
    g.bindTexture(g.TEXTURE_2D, tex);
    g.pixelStorei(g.UNPACK_PREMULTIPLY_ALPHA_WEBGL, true);
    g.texImage2D(g.TEXTURE_2D, 0, g.RGBA, g.RGBA, g.UNSIGNED_BYTE, c);
    g.pixelStorei(g.UNPACK_PREMULTIPLY_ALPHA_WEBGL, false);
    g.generateMipmap(g.TEXTURE_2D);
    g.texParameteri(g.TEXTURE_2D, g.TEXTURE_MIN_FILTER, g.LINEAR_MIPMAP_LINEAR);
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
    this.fish = Object.fromEntries(Object.entries(d.fish).map(([n, m], i) => [n, { ...this.mesh(m), ...ends(m.bones), seed: i * 7.3 + 1 }]));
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
  drawFish(name, M, t, bend = 0, color) {
    const g = this.g, f = this.fish[name], bones = pose(f, t, bend);
    bones.forEach((m, i) => { for (let r = 0; r < 3; r++) for (let c = 0; c < 4; c++) this.rows[i * 16 + r * 4 + c] = m[c * 4 + r]; });
    g.activeTexture(g.TEXTURE1);
    g.texImage2D(g.TEXTURE_2D, 0, g.RGBA, 4, 128, 0, g.RGBA, g.FLOAT, this.rows);
    g.activeTexture(g.TEXTURE0);
    this.draw(f, M, this.sheet, color);
    return bones;
  }
  // pictures that always face the viewer. Each: at, size, cell, color, alpha, and along (the way its top points) or spin
  cards(list) {
    const g = this.g, z = this.eye.map((q, i) => q - this.at[i]), l = Math.hypot(z[0], z[1]) || 1, right = [-z[1] / l, z[0] / l, 0], n = Math.hypot(...z), up = [-z[0] * z[2] / l / n, -z[1] * z[2] / l / n, l / n];
    const dot = (a, b) => a[0] * b[0] + a[1] * b[1] + a[2] * b[2];
    g.enable(g.BLEND); g.depthMask(false);
    for (const { at, size: s, cell, color = [1, 1, 1], alpha, along, spin = 0, wide = 1 } of list) {
      const a = along ? Math.atan2(dot(along, right), dot(along, up)) : spin, c = Math.cos(a), k = Math.sin(a), [u0, v0, u1, v1] = CELLS[cell];
      this.strip([[-1, -1], [1, -1], [1, 1], [-1, -1], [1, 1], [-1, 1]].map(([p, q]) => {
        const e = p * wide * c + q * k, f = q * c - p * wide * k;
        return [...at.map((o, i) => o + (right[i] * e + up[i] * f) * s), p < 0 ? u0 : u1, q < 0 ? v0 : v1];
      }), [...color.map((q) => q * alpha), alpha]);
    }
    g.disable(g.BLEND); g.depthMask(true);
  }
  strip(points, color) {
    const g = this.g, i = new Int16Array(points.length * 12), t = new Uint16Array(i.buffer);
    points.forEach((q, j) => { for (let e = 0; e < 3; e++) i[j * 12 + e] = q[e] / 40 * 32767; t[j * 12 + 6] = q[3] * 65535; t[j * 12 + 7] = q[4] * 65535; });
    g.bindBuffer(g.ARRAY_BUFFER, this.quad);
    g.bufferData(g.ARRAY_BUFFER, i, g.STREAM_DRAW);
    this.draw({ b: this.quad, k: 40, uv: [0, 1], n: points.length }, move(0, 0, 0), this.sprite, color, 2);
  }
  // The Mythic's fire. where(age) is the fish's place that many seconds ago, so flames stay behind in the water.
  // In the game: the sun wheel, flames and sparks are particle emitters, the ribbons are Trails, the light is a PointLight.
  mythicBack(M, t) {
    const f = flare(t), z = this.eye.map((q, i) => q - this.at[i]), n = Math.hypot(...z), k = Math.hypot(M[0], M[1], M[2]), at = place(M, [-.9, 0, .35]).map((q, i) => q - z[i] / n * 2.6 * k);
    const beat = 1 + .035 * Math.sin(t * 2.6) + .16 * f;
    this.cards([
      { at, size: 6.6 * k * beat, cell: 'glow', color: [1, .55, .12], alpha: .62 + .3 * f },
      { at, size: 4.3 * k * beat, cell: 'sun', alpha: .85 + .15 * f, spin: t * .32 },
    ]);
  }
  mythicFire(f, bones, where, t, many = 7) {
    const M = where(0), k = Math.hypot(M[0], M[1], M[2]), list = [], hot = flare(t);
    for (const [name, tip] of f.tips) {
      const local = place(bones[f.index[name]], tip), plume = name.startsWith('Plume'), small = name.startsWith('Crown');
      for (let i = 0; i < many; i++) {
        const id = f.index[name] * 9.1 + i * 3.7, life = .65 + .5 * dice(id), c = t / life + dice(id + 5), n = Math.floor(c), q = c - n, age = q * life, r = (j) => dice(n * 7.3 + id + j) - .5;
        const from = place(where(age), local.map((v, e) => v * (1 - .16 * dice(n * 3.1 + id)) + r(e) * .3)), rise = (1.5 * age + .5 * age * age) * k;
        const at = [from[0] + r(4) * age * k, from[1] + r(5) * age * k, from[2] + rise], size = (small ? .34 : plume ? .4 : .52) * (1 + .5 * r(6) + .35 * hot) * k * Math.sin(Math.PI * Math.min(1, .25 + q * .8)) ** .8;
        list.push({ at, size, cell: 'flame', along: [where.drift * .55 + r(7), r(8), 1.2], alpha: .92 * (1 - q ** 3), wide: .8 + .3 * r(9) });
      }
    }
    // embers and gold sparkles
    for (let i = 0; i < many * 6; i++) {
      const life = 1.5 + dice(i) * 1.5, c = t / life + dice(i + 50), n = Math.floor(c), q = c - n, r = (j) => dice(n * 13.7 + i * 3.1 + j), star = i % 3 === 0;
      const at = place(where(q * life), [.8 - 5.4 * r(1), (r(2) - .5) * (2.2 + q), (r(3) - .4) * 3 + 2 * q + .2 * Math.sin(t * 3 + i)]);
      list.push({ at, size: (star ? .26 + .26 * r(4) : .12 + .12 * r(4)) * k, cell: star ? 'star' : 'glow', color: star ? [1, .86, .32] : [1, .42, .06], alpha: Math.sin(Math.PI * q) * (.75 + .25 * Math.sin(t * 11 + i * 2)), spin: star ? t + i : 0 });
    }
    // the flare: every few seconds a ring and a burst of fire leave the body
    const age = flareAge(t);
    if (age < 1.3) {
      const q = age / 1.3, mid = place(M, [-.6, 0, .3]);
      list.push({ at: mid, size: (1 + 8 * (1 - (1 - q) ** 3)) * k, cell: 'ring', color: [1, .8, .3], alpha: (1 - q) ** 1.4 });
      for (let i = 0; i < 26; i++) {
        const a = i / 26 * 2 * Math.PI + dice(i), h = (dice(i + 9) - .5) * 2.2, d = (2.3 + (2.8 + 2 * dice(i + 3)) * (1 - (1 - q) ** 2.4)) * k, way = [Math.cos(a), h * .5, Math.sin(a)], w = place(M, way).map((v, e) => (v - M[12 + e]) / k);
        list.push({ at: mid.map((v, e) => v + w[e] * d), size: (.5 + .4 * dice(i + 7)) * (1 - q) * k, cell: i % 3 ? 'flame' : 'star', color: i % 3 ? [1, 1, 1] : [1, .9, .4], along: w, alpha: 1 - q ** 2 });
      }
    }
    // ribbons of fire behind the two plumes and the tail
    const g = this.g;
    g.enable(g.BLEND); g.depthMask(false);
    for (const [name, w] of [['PlumeL', .5], ['PlumeR', .5], ['Tail2', .75]]) {
      const [bone, tip] = f.tips.find(([b]) => b.startsWith(name)), local = place(bones[f.index[bone]], tip), N = 22, line = [], [u0, v0, u1, v1] = CELLS.ribbon;
      for (let i = 0; i <= N; i++) { const a = i / N * 1.9, p = place(where(a), local); p[2] += (.16 * Math.sin(a * 5 - t * 5 + w * 9) * a + .22 * a) * k; line.push(p); }
      const side = line.map((p, i) => { const a = line[Math.max(0, i - 1)], b = line[Math.min(N, i + 1)], d = b.map((q, e) => q - a[e]), v = this.eye.map((q, e) => q - p[e]), x = [d[1] * v[2] - d[2] * v[1], d[2] * v[0] - d[0] * v[2], d[0] * v[1] - d[1] * v[0]], l = Math.hypot(...x) || 1; return x.map((q) => q / l * w * k); });
      const pts = [], at = (i, s) => [...line[i].map((q, e) => q + side[i][e] * s), u0 + (u1 - u0) * i / N, s < 0 ? v0 : v1];
      for (let i = 0; i < N; i++) pts.push(at(i, -1), at(i + 1, -1), at(i + 1, 1), at(i, -1), at(i + 1, 1), at(i, 1));
      this.strip(pts, [.9, .9, .9, .9]);
    }
    this.cards(list);
  }
}
// the six fish in the island tank: three heights, two fish at each on opposite sides of a loop
const LANES = [['hammerhead', 1.35, 13.0, 0], ['clownfish', .8, 13.1, Math.PI], ['phoenix-fish', .92, 9.5, 1.9], ['bluefin-tuna', 1.15, 9.6, 1.9 + Math.PI], ['moray-eel', .92, 5.9, 3.6], ['octopus', .8, 6.6, 3.6 + Math.PI]];
function drawTank(v, t, yaw, pitch) {
  const at = [0, 0, 9.3], r = 40;
  v.begin([at[0] + r * Math.sin(yaw) * Math.cos(pitch), -r * Math.cos(yaw) * Math.cos(pitch), at[2] + r * Math.sin(pitch)], at, 32);
  for (const m of v.tank) v.draw(m, move(0, 0, 0), m.glow ? v.sheet : v.wood, m.glow ? [1, .82, .45, 1] : [1, 1, 1, 1], m.glow ? 1 : 0);
  const X = 12.4, Y = 6.6, a = 3.75, b = 15.6, s = Math.sin(yaw) > 0 ? 1 : -1;
  v.pane([-X, -Y, a], [X, -Y, a], [X, Y, a], [-X, Y, a], [.94, .87, .70, 1]);
  const blue = [.30, .74, .93];
  v.pane([-X, Y, a], [X, Y, a], [X, Y, b], [-X, Y, b], [...blue, .5]);
  v.pane([-s * X, -Y, a], [-s * X, Y, a], [-s * X, Y, b], [-s * X, -Y, b], [...blue, .4]);
  const spot = (z, k, ph, t) => {
    const w = t * .27 + ph, A = 7.6, B = 2.9, x = A * Math.cos(w), y = B * Math.sin(w), dir = Math.atan2(B * Math.cos(w), -A * Math.sin(w));
    const speed = Math.hypot(A * Math.sin(w), B * Math.cos(w)), bend = Math.min(.3, A * B / speed ** 3 * k);
    return [mul(mul(mul(mul(move(x, y, z + .3 * Math.sin(t * .7 + ph)), turnZ(dir)), turnY(.10 * Math.sin(t * .7 + ph + 2))), turn([-bend * .9, 0, 0], [0, 0, 0])), size(k)), bend];
  };
  const mythic = LANES.find(([n]) => n === 'phoenix-fish');
  v.mythicBack(spot(mythic[2], mythic[1], mythic[3], t)[0], t);
  let bones;
  for (const [n, k, z, ph] of LANES) {
    const [M, bend] = spot(z, k, ph, t), own = v.drawFish(n, M, t + ph, bend, n === 'phoenix-fish' ? heat(t) : undefined);
    if (n === 'phoenix-fish') bones = own;
  }
  const where = (age) => spot(mythic[2], mythic[1], mythic[3], t - age)[0];
  where.drift = 0;
  v.mythicFire(v.fish['phoenix-fish'], bones, where, t, 3);
  v.pane([-X, -Y, b], [X, -Y, b], [X, Y, b], [-X, Y, b], [.8, .96, 1, .4]);
  v.pane([s * X, -Y, a], [s * X, Y, a], [s * X, Y, b], [s * X, -Y, b], [...blue, .12]);
  v.pane([-X, -Y, a], [X, -Y, a], [X, -Y, b], [-X, -Y, b], [...blue, .12]);
}
const CLOSE = { 'clownfish': [-.35, 0, -.05, 4.9], 'bluefin-tuna': [-.4, 0, .05, 5.2], 'hammerhead': [-.4, 0, .15, 5.6], 'moray-eel': [-1.6, 0, .2, 7.2], 'octopus': [0, 0, -.6, 7.9], 'phoenix-fish': [-1.7, 0, .6, 10] };
function drawClose(v, name, t, yaw, pitch) {
  const [x, y, z, r] = CLOSE[name], d = r * 1.55;
  v.begin([x + d * Math.sin(yaw) * Math.cos(pitch), y - d * Math.cos(yaw) * Math.cos(pitch), z + d * Math.sin(pitch)], [x, y, z], 32);
  const M = move(0, 0, 0);
  if (name !== 'phoenix-fish') { v.drawFish(name, M, t); return; }
  // the fish swims in place here, so the water carries its fire away instead
  const where = (age) => move(-2.6 * age, 0, 0);
  where.drift = -2.6;
  v.mythicBack(M, t);
  v.mythicFire(v.fish[name], v.drawFish(name, M, t, 0, heat(t)), where, t);
}
