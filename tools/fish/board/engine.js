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
function gulp(t, [open, by, speed], seed) {
  const n = Math.floor(t / 5), a = (n + .2 + .5 * dice(n * 1.9 + seed)) * 5, big = smooth(a, a + .25, t) * (1 - smooth(a + .55, a + .9, t));
  return Math.min(1, Math.max(0, open + by * Math.sin(t * speed + seed)) * (1 - big) + big);
}
// how a fish swims in bursts and glides: [seconds of cruising done by time t, speed now]
const swim = (t, glide) => [t + glide / .8 * Math.sin(.8 * t), 1 + glide * Math.cos(.8 * t)];
// every bone's matrix at time t. gone: how far it has swum, in seconds of cruising, and pace: its speed (1 = cruising); the fins and
// tail follow these two, so they beat faster and wider when it speeds up and slow down when it coasts. bend: how sharply the path turns (radians a stud), so the body follows round corners
function pose(f, t, [gone, pace], bend = 0) {
  const m = f.move, seed = f.seed, beats = 2 * Math.PI * m.beat * gone, power = Math.min(1.2, .6 + .4 * pace);
  const wave = ([axis, deg, kb, kt, lag, rest = 0]) => axis.map((q) => q * (rest + deg * (kb ? power : 1) * Math.sin(kb * beats + kt * gone - lag)));
  const shut = lids(t, m.blink, seed), [gx, gy] = gaze(t, seed), wide = gulp(t, m.mouth, seed), at = {};
  return f.bones.map((b) => {
    const up = b.parent && at[b.parent], v = [0, 0, 0], p = b.pivot.map((q, i) => q - (up ? up.pivot[i] : 0));
    for (const s of b.swing) wave(s).forEach((q, i) => { v[i] += q * RAD; });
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
// each fin's fire: half width, seconds it lasts, strength
const STREAMS = { Tail: [.72, 1.4, .85], Fin: [.68, 1.25, .75], Plume: [.46, 1.7, 1], Wing: [.44, .9, .75], Crown: [.26, .7, .7] };
// the last bone of each fin, and a point near its tip: where the fire comes out
function ends(bones) {
  const index = Object.fromEntries(bones.map((b, i) => [b.name, i])), parents = new Set(bones.map((b) => b.parent)), tips = [];
  for (const b of bones) if (/^(Tail|Fin|Plume|Wing|Crown)/.test(b.name) && !parents.has(b.name)) { const a = bones[index[b.parent]].pivot; tips.push([b.name, b.pivot.map((q, i) => q + (q - a[i]) * .5)]); }
  return { index, tips };
}
const place = (M, p) => [0, 1, 2].map((e) => M[e] * p[0] + M[4 + e] * p[1] + M[8 + e] * p[2] + M[12 + e]);
// the Mythic's fire breathes: every seven seconds it swells for about two
const surge = (t) => { const a = (((t - 1.5) % 7) + 7) % 7; return smooth(0, .7, a) * (1 - smooth(1.7, 3, a)); };
const heat = (t) => { const f = surge(t); return [1.05 + .15 * f, 1 + .08 * f, .95, 1]; };
// a smooth line through a few points
const curve = (P, n) => Array.from({ length: n + 1 }, (_, k) => {
  const x = k / n * (P.length - 1), i = Math.min(P.length - 2, Math.floor(x)), q = x - i, a = P[Math.max(0, i - 1)], b = P[i], c = P[i + 1], d = P[Math.min(P.length - 1, i + 2)];
  return b.map((_, e) => .5 * (2 * b[e] + (c[e] - a[e]) * q + (2 * a[e] - 5 * b[e] + 4 * c[e] - d[e]) * q * q + (3 * b[e] - a[e] - 3 * c[e] + d[e]) * q * q * q));
});
// Fire is flat strips that face the viewer, with a noise that streams along them. kind: 0 strip, 1 soft glow, 2 ember, 3 deep water
const FIRE_V = 'attribute vec3 p;attribute vec2 a;attribute vec4 b;uniform mat4 V;varying vec2 q;varying vec4 m;void main(){q=a;m=b;gl_Position=V*vec4(p,1.);}';
const FIRE_F = `precision highp float;varying vec2 q;varying vec4 m;uniform float t;
float h(vec2 p){p=fract(p*vec2(123.34,456.21));p+=dot(p,p+45.32);return fract(p.x*p.y);}
float n(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+vec2(1,1)),f.x),f.y);}
vec3 ramp(float x){vec3 c=mix(vec3(.62,.02,.05),vec3(1.,.17,.02),smoothstep(.0,.3,x));c=mix(c,vec3(1.,.52,.05),smoothstep(.25,.55,x));c=mix(c,vec3(1.,.83,.32),smoothstep(.5,.8,x));return mix(c,vec3(1.,.97,.82),smoothstep(.8,1.1,x));}
void main(){
  float v=q.y*2.-1.;
  if(m.w<.5){
    float u=q.x,L=u*m.y,s=m.x*17.3;
    float o=t-L;
    float a=n(vec2(o*3.2+s,v*1.1+s+L*.7)),b=n(vec2(o*6.5+s,v*2.8-s+L*1.6)),c=n(vec2(o*13.+s,v*6.5+s+L*2.6));
    float w=1.-abs(v+(a-.5)*1.5*smoothstep(.1,.8,u));
    float e=w*1.35-u*.95+(a*.6+b*.5+c*.22-.72);
    float k=smoothstep(0.,.42,e)*smoothstep(0.,.05,u)*(1.-smoothstep(.8,1.,u))*smoothstep(0.,.45,1.-abs(v))*m.z;
    gl_FragColor=vec4(ramp(e*.72)*k,k*.72);
  }else if(m.w<1.5){float d=max(0.,1.-length(vec2(q.x*2.-1.,v)));float k=d*d*m.z;gl_FragColor=vec4(vec3(1.,.42,.08)*k,k*.55);}
  else if(m.w<2.5){float d=length(vec2(q.x*2.-1.,v)),k=(smoothstep(.45,.1,d)+pow(max(0.,1.-d),2.)*.5)*m.z;gl_FragColor=vec4(mix(vec3(1.,.4,.05),vec3(1.,.93,.65),smoothstep(.45,.0,d))*k,k*.6);}
  else{float d=length(vec2(q.x*2.-1.,v)*vec2(1.,.9));gl_FragColor=vec4(mix(vec3(.07,.30,.44),vec3(.016,.075,.15),smoothstep(.0,.95,d)),1.);}
}`;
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
    const q = this.fire = g.createProgram();
    g.attachShader(q, sh(g.VERTEX_SHADER, FIRE_V)); g.attachShader(q, sh(g.FRAGMENT_SHADER, FIRE_F));
    ['p', 'a', 'b'].forEach((n, i) => g.bindAttribLocation(q, i, n));
    g.linkProgram(q);
    this.fu = { V: g.getUniformLocation(q, 'V'), t: g.getUniformLocation(q, 't') };
  }
  bytes(s) { const b = atob(s), o = new Uint8Array(b.length); for (let i = 0; i < b.length; i++) o[i] = b.charCodeAt(i); return o; }
  mesh(m) { const g = this.g, b = g.createBuffer(); g.bindBuffer(g.ARRAY_BUFFER, b); g.bufferData(g.ARRAY_BUFFER, this.bytes(m.d), g.STATIC_DRAW); const i = g.createBuffer(); g.bindBuffer(g.ELEMENT_ARRAY_BUFFER, i); g.bufferData(g.ELEMENT_ARRAY_BUFFER, this.bytes(m.i), g.STATIC_DRAW); return { ...m, d: null, i, b }; }
  async texture(blob) {
    const g = this.g, bmp = await createImageBitmap(blob), x = g.createTexture();
    g.bindTexture(g.TEXTURE_2D, x);
    g.texImage2D(g.TEXTURE_2D, 0, g.RGBA, g.RGBA, g.UNSIGNED_BYTE, bmp);
    g.generateMipmap(g.TEXTURE_2D);
    g.texParameteri(g.TEXTURE_2D, g.TEXTURE_MIN_FILTER, g.LINEAR_MIPMAP_LINEAR);
    const a = g.getExtension('EXT_texture_filter_anisotropic');
    if (a) g.texParameterf(g.TEXTURE_2D, a.TEXTURE_MAX_ANISOTROPY_EXT, 4);
    return x;
  }
  // url(name) gives the address of each file. The tank and the list of fish come first; a fish loads when it is first asked for
  async load(url) {
    const d = await (await fetch(url('fish-core.json'))).json();
    this.url = url; this.list = d.fish; this.fish = {}; this.files = {};
    this.wood = await this.texture(new Blob([this.bytes(d.wood)], { type: 'image/jpeg' }));
    this.tank = Object.entries(d.tank).map(([n, m]) => ({ ...this.mesh(m), glow: n.endsWith('_L') }));
  }
  once(file, job) { return this.files[file] ||= fetch(this.url(file)).then((r) => { if (!r.ok) throw new Error(file); return job(r); }).catch((e) => { delete this.files[file]; throw e; }); }
  // makes sure these fish are ready to draw
  async need(...names) {
    await Promise.all(names.filter((n) => !this.fish[n]).map(async (n) => {
      const { file, sheet } = this.list[n];
      const [group, tex] = await Promise.all([this.once(file, (r) => r.json()), this.once(sheet, async (r) => this.texture(await r.blob()))]), m = group[n];
      if (m) this.fish[n] ||= { ...this.mesh(m), ...ends(m.bones), tex, seed: Object.keys(this.list).indexOf(n) * 7.3 + 1 };
    }));
  }
  begin(eye, at, fov) {
    this.eye = eye; this.at = at;
    const g = this.g, r = Math.min(2, window.devicePixelRatio || 1), w = Math.round(this.c.clientWidth * r), h = Math.round(this.c.clientHeight * r);
    if (this.c.width !== w || this.c.height !== h) { this.c.width = w; this.c.height = h; }
    g.viewport(0, 0, w, h);
    g.clearColor(0, 0, 0, 0);
    g.clear(g.COLOR_BUFFER_BIT | g.DEPTH_BUFFER_BIT);
    g.uniform3fv(this.u.E, eye);
    this.V = mul(lens(fov * RAD, w / h, 1, 200), look(eye, at));
    g.uniformMatrix4fv(this.u.V, false, this.V);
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
    if (m.i) { g.bindBuffer(g.ELEMENT_ARRAY_BUFFER, m.i); g.drawElements(g.TRIANGLES, m.n, g.UNSIGNED_SHORT, 0); } else g.drawArrays(g.TRIANGLES, 0, m.n);
  }
  pane(a, b, c, d, color) {
    const g = this.g, v = [a, b, c, a, c, d], i = new Int16Array(72);
    v.forEach((q, j) => { for (let e = 0; e < 3; e++) i[j * 12 + e] = q[e] / 20 * 32767; });
    g.bindBuffer(g.ARRAY_BUFFER, this.quad);
    g.bufferData(g.ARRAY_BUFFER, i, g.STREAM_DRAW);
    g.enable(g.BLEND); g.depthMask(color[3] === 1);
    this.draw({ b: this.quad, k: 20, uv: [0, 1], n: 6 }, move(0, 0, 0), this.wood, color, 1);
    g.disable(g.BLEND); g.depthMask(true);
  }
  drawFish(name, M, t, going, bend = 0, color) {
    const g = this.g, f = this.fish[name], bones = pose(f, t, going, bend);
    bones.forEach((m, i) => { for (let r = 0; r < 3; r++) for (let c = 0; c < 4; c++) this.rows[i * 16 + r * 4 + c] = m[c * 4 + r]; });
    g.activeTexture(g.TEXTURE1);
    g.texImage2D(g.TEXTURE_2D, 0, g.RGBA, 4, 128, 0, g.RGBA, g.FLOAT, this.rows);
    g.activeTexture(g.TEXTURE0);
    this.draw(f, M, f.tex, color);
  }
  // draws a batch of fire: seven numbers more than its place for every corner (across, along, seed, length, strength, kind)
  burn(list, t) {
    const g = this.g, d = new Float32Array(list);
    g.useProgram(this.fire);
    g.uniformMatrix4fv(this.fu.V, false, this.V);
    g.uniform1f(this.fu.t, t);
    g.bindBuffer(g.ARRAY_BUFFER, this.quad);
    g.bufferData(g.ARRAY_BUFFER, d, g.STREAM_DRAW);
    [3, 4].forEach((i) => g.disableVertexAttribArray(i));
    g.vertexAttribPointer(0, 3, g.FLOAT, false, 36, 0); g.vertexAttribPointer(1, 2, g.FLOAT, false, 36, 12); g.vertexAttribPointer(2, 4, g.FLOAT, false, 36, 20);
    g.enable(g.BLEND); g.depthMask(false);
    g.drawArrays(g.TRIANGLES, 0, d.length / 9);
    g.disable(g.BLEND); g.depthMask(true);
    g.useProgram(this.p);
  }
  card(out, at, s, strength, kind, seed = 0) {
    const z = this.eye.map((q, i) => q - this.at[i]), l = Math.hypot(z[0], z[1]) || 1, n = Math.hypot(...z), R = [-z[1] / l, z[0] / l, 0], U = [-z[0] * z[2] / l / n, -z[1] * z[2] / l / n, l / n];
    for (const [p, q] of [[-1, -1], [1, -1], [1, 1], [-1, -1], [1, 1], [-1, 1]]) out.push(...at.map((o, i) => o + (R[i] * p + U[i] * q) * s), (p + 1) / 2, (q + 1) / 2, seed, 1, strength, kind);
  }
  // life: how many seconds of fire the strip holds; its pattern stays with the water, not with the fin
  ribbon(out, line, wide, seed, life, strength) {
    const N = line.length - 1, side = [];
    for (let i = 0; i <= N; i++) {
      const a = line[Math.max(0, i - 1)], b = line[Math.min(N, i + 1)], d = b.map((q, e) => q - a[e]), v = this.eye.map((q, e) => q - line[i][e]), x = [d[1] * v[2] - d[2] * v[1], d[2] * v[0] - d[0] * v[2], d[0] * v[1] - d[1] * v[0]], l = Math.hypot(...x) || 1;
      const seen = Math.min(1, 1.6 * l / (Math.hypot(...d) * Math.hypot(...v) || 1));  // narrow where it points at the viewer, or its edge shows
      side.push(x.map((q) => q / l * seen * wide(i / N)));
    }
    const put = (i, s) => out.push(...line[i].map((q, e) => q + side[i][e] * s), i / N, (s + 1) / 2, seed, life, strength, 0);
    for (let i = 0; i < N; i++) { put(i, -1); put(i + 1, -1); put(i + 1, 1); put(i, -1); put(i + 1, 1); put(i, 1); }
  }
  // Behind the Mythic: one soft warm light.
  mythicBack(M, t) {
    const z = this.eye.map((q, i) => q - this.at[i]), n = Math.hypot(...z), k = Math.hypot(M[0], M[1], M[2]), out = [];
    this.card(out, place(M, [-1.6, 0, .4]).map((q, i) => q - z[i] / n * 3 * k), (6.4 + 1.2 * surge(t)) * k, .75 + .25 * surge(t), 1);
    this.burn(out, t);
  }
  // Fire that every fin leaves behind. where(age) is the fish's place that many seconds ago and bones(age) its pose then, so a
  // trail hangs in the water where the fin was and does not swing along with it. In the game each one is a Trail between two
  // attachments on the fin's last bone, with a scrolling fire picture; the sparks are one particle emitter.
  mythicFire(f, bones, where, t) {
    const M = where(0), k = Math.hypot(M[0], M[1], M[2]), out = [], more = surge(t), STEP = .1, past = [];
    for (let j = 0; j <= 17; j++) past.push([bones(j * STEP), where(j * STEP)]);
    for (const [name, tip] of f.tips) {
      const kind = name.match(/^[A-Z][a-z]+/)[0], [w, time, power] = STREAMS[kind], i = f.index[name], b = f.bones[i], up = f.bones[f.index[b.parent]], half = b.pivot.map((q, e) => (q + up.pivot[e]) / 2);
      // one trail from the tip, and more from further down the big fins
      for (const [at, seed, size] of [[tip, dice(i), 1], ...(w > .5 ? [[b.pivot, dice(i + 40), .9], [half, dice(i + 80), .75]] : [])]) {
        const n = Math.round(time * size / STEP), line = [];
        for (let j = 0; j <= n; j++) {
          const a = j * STEP, p = place(past[j][1], place(past[j][0][i], at)), o = t - a, drift = .16 * a * k;
          line.push([p[0], p[1] + Math.sin(o * 3.1 + seed * 40) * drift, p[2] + (.12 * a + .10 * a * a) * k + Math.sin(o * 2.3 + seed * 70) * drift]);
        }
        // a fast flick would fold the strip; the water smooths older fire
        for (let e = 0; e < 9; e++) for (let j = 1; j < n; j++) line[j] = line[j].map((q, c) => q * .5 + (line[j - 1][c] + line[j + 1][c]) * .25);
        this.ribbon(out, curve(line, 30), (u) => w * size * k * (.5 + .7 * Math.sin(Math.PI * Math.min(1, u * 1.1 + .05)) ** .8) * (1 + .2 * more), seed, n * STEP, power * (1 + .15 * more));
      }
    }
    // two great wings of light that open from its shoulders when the fire swells
    const open = more;
    if (open > .01) for (const s of [1, -1]) for (let j = 0; j < 7; j++) {
      const q = j / 6, g = 1.95 - 1.35 * q - .4 * (1 - open), L = (6.2 - 2.6 * q ** 1.3) * (.35 + .65 * open);
      const line = [0, .2, .45, .7, 1].map((u) => {
        const late = t - .45 * u, lean = .42 + .12 * Math.sin(late * 2.4) + .2 * surge(late), a = g - .6 * u * u, up = Math.sin(a) * u * L, back = -Math.cos(a) * u * L - .5 * u * u;
        return place(M, [-.1 - .35 * q + back, s * (.25 + up * Math.sin(lean)), .45 + up * Math.cos(lean)]);
      });
      this.ribbon(out, curve(line, 18), (u) => .5 * k * (.3 + Math.sin(Math.PI * Math.min(1, u * 1.1 + .1))), j * .37 + s, 1.3, .95 * more);
    }
    for (let i = 0; i < 46; i++) {
      const life = 1.3 + dice(i) * 1.6, c = t / life + dice(i + 50), n = Math.floor(c), q = c - n, r = (j) => dice(n * 13.7 + i * 3.1 + j), age = q * life;
      const p = place(where(age), [.2 - 4.6 * r(1), (r(2) - .5) * 1.5, (r(3) - .35) * 2.4]);
      const at = [p[0] + .25 * k * Math.sin(age * 3 + i), p[1] + .25 * k * Math.cos(age * 2.3 + i * 2), p[2] + (.7 * age + .3 * age * age) * k];
      this.card(out, at, (.07 + .11 * r(4) ** 2) * k * (1 - .5 * q), Math.min(1, q * 8) * (1 - q) * (.7 + .3 * Math.sin(t * 13 + i * 2)) * 1.3, 2);
    }
    this.burn(out, t);
  }
}
// the six fish in the island tank: three heights, two fish at each on opposite sides of a loop. Name, size, height, studs a second, place on the loop
const LANES = [['hammerhead', 1.35, 13.0, 2.4, 0], ['clownfish', .8, 13.1, 2.4, .5], ['phoenix-fish', .92, 9.5, 3.4, .3], ['bluefin-tuna', 1.15, 9.6, 3.4, .8], ['moray-eel', .92, 5.9, 1.7, .57], ['octopus', .8, 6.6, 1.7, .07]];
// the loop, walked once in small steps: seconds and studs so far at a speed of 1, slower round the two tight ends
const LOOP = (() => {
  const A = 7.6, B = 2.9, N = 720, time = [0], way = [0], pace = (w) => .62 + .38 * Math.sin(w) ** 2;
  for (let i = 0; i < N; i++) { const w = (i + .5) / N * 2 * Math.PI, ds = Math.hypot(A * Math.sin(w), B * Math.cos(w)) * 2 * Math.PI / N; way.push(way[i] + ds); time.push(time[i] + ds / pace(w)); }
  const find = (T) => {
    const laps = Math.floor(T / time[N]), q = T - laps * time[N];
    let a = 0, b = N;
    while (b - a > 1) { const c = (a + b) >> 1; if (time[c] <= q) a = c; else b = c; }
    const e = (q - time[a]) / (time[b] - time[a]), w = (a + e) / N * 2 * Math.PI;
    return { w, way: laps * way[N] + way[a] + (way[b] - way[a]) * e, pace: pace(w) };
  };
  return { A, B, time: time[N], find };
})();
function drawTank(v, t, yaw, pitch) {
  const at = [0, 0, 9.3], r = 40;
  v.begin([at[0] + r * Math.sin(yaw) * Math.cos(pitch), -r * Math.cos(yaw) * Math.cos(pitch), at[2] + r * Math.sin(pitch)], at, 32);
  for (const m of v.tank) v.draw(m, move(0, 0, 0), v.wood, m.glow ? [1, .82, .45, 1] : [1, 1, 1, 1], m.glow ? 1 : 0);
  const X = 12.4, Y = 6.6, a = 3.75, b = 15.6, s = Math.sin(yaw) > 0 ? 1 : -1;
  v.pane([-X, -Y, a], [X, -Y, a], [X, Y, a], [-X, Y, a], [.94, .87, .70, 1]);
  const blue = [.30, .74, .93];
  v.pane([-X, Y, a], [X, Y, a], [X, Y, b], [-X, Y, b], [...blue, .5]);
  v.pane([-s * X, -Y, a], [-s * X, Y, a], [-s * X, Y, b], [-s * X, -Y, b], [...blue, .4]);
  // where a fish is, how sharply it turns, and how far and fast it swims, all from the same path
  const spot = ([name, k, z, speed, from], t) => {
    const { A, B } = LOOP, { cruise } = v.fish[name].move, [gone, burst] = swim(t, .3), at = LOOP.find(speed * gone + from * LOOP.time), ph = from * 2 * Math.PI, w = at.w;
    const x = A * Math.cos(w), y = B * Math.sin(w), dir = Math.atan2(B * Math.cos(w), -A * Math.sin(w)), bend = Math.min(.3, A * B / Math.hypot(A * Math.sin(w), B * Math.cos(w)) ** 3 * k);
    const M = mul(mul(mul(mul(move(x, y, z + .3 * Math.sin(t * .7 + ph)), turnZ(dir)), turnY(.10 * Math.sin(t * .7 + ph + 2))), turn([-bend * .9, 0, 0], [0, 0, 0])), size(k));
    return { M, bend, going: [at.way / (k * cruise), at.pace * speed * burst / (k * cruise)] };
  };
  const mythic = LANES.find(([n]) => n === 'phoenix-fish'), f = v.fish['phoenix-fish'];
  v.mythicBack(spot(mythic, t).M, t);
  for (const lane of LANES) {
    const { M, bend, going } = spot(lane, t);
    v.drawFish(lane[0], M, t, going, bend, lane === mythic ? heat(t) : undefined);
  }
  v.mythicFire(f, (age) => { const { bend, going } = spot(mythic, t - age); return pose(f, t - age, going, bend); }, (age) => spot(mythic, t - age).M, t);
  v.pane([-X, -Y, b], [X, -Y, b], [X, Y, b], [-X, Y, b], [.8, .96, 1, .4]);
  v.pane([s * X, -Y, a], [s * X, Y, a], [s * X, Y, b], [s * X, -Y, b], [...blue, .12]);
  v.pane([-X, -Y, a], [X, -Y, a], [X, -Y, b], [-X, -Y, b], [...blue, .12]);
}
// up close: where to look and from how far. The rest are framed by their own size
const CLOSE = { 'phoenix-fish': [-2.1, 0, 1.0, 17.4] };
function framing(f, name, aspect) {
  if (CLOSE[name]) return CLOSE[name];
  const [a, b] = f.box, [l, w, h] = a.map((q, i) => b[i] - q), k = Math.tan(16 * RAD);
  return [(a[0] + b[0]) / 2, 0, (a[2] + b[2]) / 2, Math.max(h, Math.max(l, w) / aspect) / 2 / k * 1.32 + Math.min(l, w) / 2];
}
function drawClose(v, name, t, yaw, pitch) {
  const [x, y, z, d] = framing(v.fish[name], name, v.c.clientWidth / v.c.clientHeight);
  v.begin([x + d * Math.sin(yaw) * Math.cos(pitch), y - d * Math.cos(yaw) * Math.cos(pitch), z + d * Math.sin(pitch)], [x, y, z], 32);
  const M = move(0, 0, 0), f = v.fish[name], { glide, cruise } = f.move, going = swim(t, glide);
  if (name !== 'phoenix-fish') { v.drawFish(name, M, t, going); return; }
  // the fish swims in place here, so the water carries its fire away instead, at the speed its fins beat for
  const where = (age) => move(cruise * (swim(t - age, glide)[0] - going[0]), 0, 0);
  // deep water, so its light shows; plain is for pictures on a light card
  if (!v.plain) { const o = []; v.card(o, [x, y, z].map((q, i) => q - (v.eye[i] - v.at[i])), 21, 1, 3); v.burn(o, t); v.mythicBack(M, t); }
  v.drawFish(name, M, t, going, 0, heat(t));
  v.mythicFire(f, (age) => pose(f, t - age, swim(t - age, glide)), where, t);
}
