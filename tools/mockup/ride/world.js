// The sea, the map, the fish, the player and the effects. Everything here is drawn from the film's time alone, so any
// moment can be shown again. World axes: -z is straight out to sea from the dock, +x is right, y is up, 1 unit = 1 stud.
const T3 = THREE, V = (x, y, z) => new T3.Vector3(x, y, z);
const clamp = (x, a = 0, b = 1) => Math.max(a, Math.min(b, x)), mix = (a, b, t) => a + (b - a) * t;
const ease = (a, b, x) => { const t = clamp((x - a) / (b - a)); return t * t * (3 - 2 * t); };
const rand = (n) => { const s = Math.sin(n * 127.1 + 311.7) * 43758.5453; return s - Math.floor(s); };
const bytes = (s) => Uint8Array.from(atob(s), (c) => c.charCodeAt(0));

const scene = new T3.Scene();
const SKY = { top: '#3f9be8', low: '#bfe9fb' };
scene.fog = new T3.Fog('#bfe6f7', 500, 1900);
const sunWay = V(.45, .8, .42).normalize();
const sun = new T3.DirectionalLight('#fff3dc', 2.1);
sun.castShadow = true; sun.shadow.mapSize.set(2048, 2048);
Object.assign(sun.shadow.camera, { left: -45, right: 45, top: 45, bottom: -45, near: 1, far: 260 });
sun.shadow.bias = -.0006; sun.shadow.normalBias = .06;
scene.add(sun, sun.target, new T3.HemisphereLight('#e2f4ff', '#c9b79a', 2.0));

// ---------- sky ----------
const sky = new T3.Mesh(new T3.SphereGeometry(2600, 32, 20), new T3.ShaderMaterial({
  side: T3.BackSide, depthWrite: false, fog: false, uniforms: { a: { value: new T3.Color(SKY.top) }, b: { value: new T3.Color(SKY.low) } },
  vertexShader: 'varying vec3 d;void main(){d=normalize(position);gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.);}',
  fragmentShader: 'varying vec3 d;uniform vec3 a,b;void main(){float h=clamp(d.y*2.1,0.,1.);gl_FragColor=vec4(mix(b,a,pow(h,.7)),1.);\n#include <colorspace_fragment>\n}',
}));
sky.renderOrder = -10; scene.add(sky);
function paint(w, h, draw) { const c = document.createElement('canvas'); c.width = w; c.height = h; draw(c.getContext('2d'), w, h); const t = new T3.CanvasTexture(c); t.colorSpace = T3.SRGBColorSpace; t.anisotropy = 4; return t; }
const clouds = new T3.Group();
for (let k = 0; k < 3; k++) {
  const map = paint(512, 256, (g) => {
    const puffs = Array.from({ length: 9 }, (_, i) => { const u = (i + .5) / 9, h = Math.sin(u * Math.PI); return [70 + u * 372, 190 - h * (40 + 60 * rand(i + k * 20)), 30 + h * (34 + 26 * rand(i * 3 + k * 9))]; });
    for (const [dy, c] of [[0, '#c4e2f6'], [-9, '#ffffff']]) { g.fillStyle = c; for (const [x, y, r] of puffs) { g.beginPath(); g.arc(x, y + dy, r, 0, 7); g.fill(); } }
    g.globalCompositeOperation = 'destination-out'; g.fillRect(0, 204, 512, 60);
  });
  for (let i = 0; i < 6; i++) {
    const a = (i * 3 + k) / 18 * Math.PI * 2 + rand(i + k * 7) * .2, s = 380 + 420 * rand(i * 5 + k), y = 170 + 380 * rand(i * 7 + k * 3);
    const m = new T3.Mesh(new T3.PlaneGeometry(s, s / 2), new T3.MeshBasicMaterial({ map, transparent: true, depthWrite: false, fog: false, opacity: .95 }));
    m.position.set(Math.sin(a) * 2100, y, Math.cos(a) * 2100); m.lookAt(0, y * .8, 0); m.renderOrder = -9; clouds.add(m);
  }
}
scene.add(clouds);

// ---------- sea ----------
const seaU = { t: { value: 0 }, way: { value: 0 }, fish: { value: new T3.Vector4(0, 0, 20, 0) }, lamp: { value: new T3.Vector4(0, 0, 1, 0) }, lampC: { value: new T3.Vector3(1, 1, 1) }, swirl: { value: 0 }, holes: { value: [0, 1, 2].map(() => new T3.Vector4(0, 0, 1, 0)) }, fogC: { value: scene.fog.color } };
const sea = new T3.Mesh(new T3.PlaneGeometry(6000, 6000).rotateX(-Math.PI / 2), new T3.ShaderMaterial({
  uniforms: seaU,
  vertexShader: 'varying vec3 w;void main(){vec4 q=modelMatrix*vec4(position,1.);w=q.xyz;gl_Position=projectionMatrix*viewMatrix*q;}',
  fragmentShader: `varying vec3 w;uniform float t;uniform float way;uniform float swirl;uniform vec4 fish,lamp,holes[3];uniform vec3 fogC,lampC;
vec2 h2(vec2 p){p=vec2(dot(p,vec2(127.1,311.7)),dot(p,vec2(269.5,183.3)));return fract(sin(p)*43758.5453);}
float n1(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(h2(i).x,h2(i+vec2(1,0)).x,f.x),mix(h2(i+vec2(0,1)).x,h2(i+vec2(1,1)).x,f.x),f.y);}
float web(vec2 p){vec2 i=floor(p),f=fract(p);float a=9.,b=9.;for(int y=-1;y<=1;y++)for(int x=-1;x<=1;x++){vec2 g=vec2(x,y),o=h2(i+g);o=.5+.42*sin(t*.8+6.28*o);float d=length(g+o-f);if(d<a){b=a;a=d;}else if(d<b)b=d;}return b-a;}
void main(){vec3 v=cameraPosition-w;float d=length(v),up=v.y/d;
 vec2 p=w.xz+vec2(n1(w.xz*.09+t*.12),n1(w.xz*.09-t*.1+9.))*9.;
 vec3 c=mix(vec3(.035,.52,.78),vec3(.06,.74,.85),smoothstep(.02,.55,up));
 c=mix(c,vec3(.03,.62,.80),.55*smoothstep(.35,.75,n1(w.xz*.018+t*.03)));
 float near=exp(-d*.012),e=web(p*.27);
 float lit=smoothstep(.30,.75,n1(w.xz*.055+vec2(t*.10,-t*.07)));c+=vec3(.13,.20,.17)*(1.-smoothstep(.01,.10,e))*near*.8*lit;
 c+=vec3(.05,.10,.10)*(1.-smoothstep(.0,.40,e))*near*.45*(.35+.65*lit);
 float band=n1(vec2(w.x*.05,w.z*.22+t*.5));c+=vec3(.05,.08,.08)*smoothstep(.62,.72,band)*exp(-d*.0045);
 vec2 g=floor(w.xz*.9),r=h2(g);float tw=step(.985,r.x)*pow(max(0.,sin(t*2.2+r.y*40.)),6.);vec2 gf=fract(w.xz*.9)-.5;c+=tw*smoothstep(.42,.0,length(gf*vec2(.8,2.6)))*exp(-d*.010);
 // the fish: a long dark smudge with ragged edges, so it gives away the size and the way it swims but never the kind
 if(fish.w>0.){vec2 q=w.xz-fish.xy;float cs=cos(way),sn=sin(way);q=vec2(q.x*cs-q.y*sn,q.x*sn+q.y*cs)/fish.z;q.x+=.10*sin(q.y*4.+t*7.)*smoothstep(-.4,1.,q.y);q+=(vec2(n1(w.xz*.55+t*1.1),n1(w.xz*.55-t*.9+5.))-.5)*2.3/fish.z;
  float bw=mix(.40,.13,smoothstep(-.3,1.1,q.y)),dd=length(vec2(q.x/bw,q.y/.98));c=mix(c,vec3(.0,.21,.37),(1.-smoothstep(.45,1.12,dd))*fish.w*.9);}
 for(int i=0;i<3;i++){vec4 H=holes[i];if(H.w<=0.)continue;vec2 lp=w.xz-H.xy;float d2=length(lp)/H.z;if(d2<1.25){float an=atan(lp.y,lp.x),arm=sin(an*3.+log(d2+.08)*6.5+t*7.);c=mix(c,vec3(.0,.20,.38),smoothstep(1.1,.05,d2)*.85*H.w);c=mix(c,vec3(.93,.99,1.),smoothstep(.45,.85,arm)*smoothstep(1.2,.75,d2)*smoothstep(.10,.30,d2)*.95*H.w);c=mix(c,vec3(.0,.07,.18),smoothstep(.22,.10,d2)*H.w);}}
 if(swirl>0.){vec2 lp=w.xz-lamp.xy;float d2=length(lp),an=atan(lp.y,lp.x),arm=sin(an*4.+log(d2+.6)*7.+t*(4.+5.*swirl))+.5*n1(lp*.9+t)-.25;float edge=smoothstep(12.+6.*swirl,3.,d2);c=mix(c,vec3(.0,.24,.42),smoothstep(5.5,.5,d2)*swirl*.7);c=mix(c,vec3(.93,.99,1.),smoothstep(.62,.95,arm)*edge*smoothstep(1.,2.6,d2)*min(1.,swirl*1.5)*.85);}
 if(lamp.w>0.){vec2 lp=w.xz-lamp.xy;lp+=(vec2(n1(w.xz*.6+t*1.4),n1(w.xz*.6-t*1.2+4.))-.5)*1.6;float ld=length(lp)/lamp.z,lk=exp(-ld*ld*1.5)*lamp.w;c=mix(c,sqrt(lampC),clamp(lk*1.15,0.,.94));c+=lampC*lk*.55*(1.-smoothstep(.0,.16,e));}
 c=pow(min(c,vec3(1.)),vec3(2.2));c=mix(c,fogC,smoothstep(420.,2100.,d)*.92);gl_FragColor=vec4(c,1.);
 #include <colorspace_fragment>
}`,
}));
scene.add(sea);
const seaShade = new T3.Mesh(new T3.PlaneGeometry(120, 120).rotateX(-Math.PI / 2), new T3.ShadowMaterial({ color: '#02406a', opacity: .34, depthWrite: false }));
seaShade.position.y = .04; seaShade.receiveShadow = true; scene.add(seaShade);

// ---------- the map ----------
const INKS = { W: '#381d12', N: '#22294a', S: '#2c2040', L: '#503019' };
const world = new T3.Group(), groups = {}, spots = {};
scene.add(world);
const TINT = { };
let piece; // piece(name, scale): a loose copy of one map model
async function loadMap(d, tex) {
  const turn = Math.PI - d.lane * Math.PI / 180, spin = new T3.Matrix4().makeRotationY(turn);
  const mats = { W: 'wood', N: 'nature', S: 'sea' };
  for (const k in mats) mats[k] = new T3.MeshLambertMaterial({ map: tex[mats[k]], side: k === 'N' ? T3.DoubleSide : T3.FrontSide });
  const inks = Object.fromEntries(Object.entries(INKS).map(([k, c]) => [k, new T3.MeshBasicMaterial({ color: c })]));
  const geo = {};
  for (const [n, m] of Object.entries(d.meshes)) {
    const g = geo[n] = new T3.BufferGeometry(), p = new Int16Array(bytes(m.p).buffer), u = new Uint16Array(bytes(m.u).buffer);
    const P = new Float32Array(p.length), U = new Float32Array(u.length);
    for (let i = 0; i < p.length; i++) P[i] = p[i] / 32767 * m.k;
    for (let i = 0; i < u.length; i++) U[i] = u[i] / 65535 * m.span[i & 1] + m.lo[i & 1];
    g.setAttribute('position', new T3.BufferAttribute(P, 3)); g.setAttribute('uv', new T3.BufferAttribute(U, 2));
    g.setAttribute('normal', new T3.BufferAttribute(new Int8Array(bytes(m.n).buffer), 3, true));
    const ix = bytes(m.i).buffer; g.setIndex(new T3.BufferAttribute(m.wide ? new Uint32Array(ix) : new Uint16Array(ix), 1));
  }
  // the ramps past the map's own two, so a longer ride has something to aim for
  const ramp = d.list.find((e) => e.p === 'Ramp'), out = spin.clone().invert();
  for (const [r, x, s] of RAMP_AT.slice(2)) d.list.push({ ...ramp, s: [s, s, s], a: V(x, ramp.a[1], -r).applyMatrix4(out).toArray() });
  piece = (name, scale) => { const G = new T3.Group(); for (const k of 'WNSL') for (const dark of [0, 1]) { const g = geo[`${name}_${k}${dark ? 'i' : ''}`]; if (!g) continue; const m = new T3.Mesh(g, dark ? inks[k] : mats[k] || inks[k]); m.castShadow = !dark; G.add(m); } G.scale.setScalar(scale); G.visible = false; scene.add(G); return G; };
  const sets = {};
  for (const e of d.list) {
    const g = e.g === 'Plot1' || e.g === 'Plot3' ? 'Next' : e.g === 'Ring' ? 'Hub' : e.g;
    ((sets[g] ||= {})[e.p] ||= []).push(e);
    const s = e.s || [1, 1, 1], M = new T3.Matrix4().compose(V(...e.a), new T3.Quaternion().setFromAxisAngle(V(0, 1, 0), e.r), V(...s)).premultiply(spin);
    e.M = M; (spots[e.p] ||= []).push(e);
  }
  for (const [g, set] of Object.entries(sets)) {
    const G = groups[g] = new T3.Group(); world.add(G);
    for (const [p, list] of Object.entries(set)) for (const k of 'WNSL') for (const dark of [0, 1]) {
      const n = `${p}_${k}${dark ? 'i' : ''}`;
      if (!geo[n]) continue;
      const lit = k === 'L' && !dark, mat = dark ? inks[k] : lit ? new T3.MeshBasicMaterial({ color: list[0].tint ? '#fff' : new T3.Color(...d.lights[p]) }) : mats[k];
      const im = new T3.InstancedMesh(geo[n], mat, list.length);
      list.forEach((e, i) => { im.setMatrixAt(i, e.M); if (lit && e.tint) im.setColorAt(i, new T3.Color(e.tint)); });
      im.frustumCulled = false;
      if (!dark && (g === 'Plot2' || g === 'Lanes')) { im.castShadow = true; im.receiveShadow = g === 'Plot2'; }
      G.add(im);
    }
  }
}

// ---------- the fish ----------
const fishes = {};
class Fish {
  constructor(name, m, sheet, seed) {
    const raw = bytes(m.d), v = new DataView(raw.buffer), n = raw.length / 24, g = new T3.BufferGeometry();
    const P = new Float32Array(n * 3), N = new Float32Array(n * 3), U = new Float32Array(n * 2), B = new Float32Array(n * 4), W = new Float32Array(n * 4);
    for (let i = 0; i < n; i++) {
      const o = i * 24;
      for (let e = 0; e < 3; e++) { P[i * 3 + e] = v.getInt16(o + e * 2, true) / 32767 * m.k; N[i * 3 + e] = v.getInt8(o + 8 + e) / 127; }
      for (let e = 0; e < 2; e++) U[i * 2 + e] = v.getUint16(o + 12 + e * 2, true) / 65535;
      for (let e = 0; e < 4; e++) { B[i * 4 + e] = raw[o + 16 + e]; W[i * 4 + e] = raw[o + 20 + e] / 255; }
    }
    for (const [k, a, s] of [['position', P, 3], ['normal', N, 3], ['uv', U, 2], ['bone', B, 4], ['load', W, 4]]) g.setAttribute(k, new T3.BufferAttribute(a, s));
    g.setIndex(new T3.BufferAttribute(new Uint16Array(bytes(m.i).buffer), 1));
    this.rows = new Float32Array(64 * 16);
    this.tex = new T3.DataTexture(this.rows, 4, 64, T3.RGBAFormat, T3.FloatType); this.tex.needsUpdate = true;
    const head = `attribute vec4 bone,load;uniform sampler2D B;uniform vec2 u;varying vec3 N;varying vec2 T;varying vec3 L;
vec4 r(float i,float j){return texture2D(B,vec2((j+.5)/4.,(i+.5)/64.));}
void main(){vec4 x=vec4(0.),y=x,z=x,q=vec4(position,1.);for(int i=0;i<4;i++){x+=load[i]*r(bone[i],0.);y+=load[i]*r(bone[i],1.);z+=load[i]*r(bone[i],2.);}
q=vec4(dot(x,q),dot(y,q),dot(z,q),1.);vec3 o=vec3(dot(x.xyz,normal),dot(y.xyz,normal),dot(z.xyz,normal));q=modelMatrix*q;N=mat3(modelMatrix)*o;L=cameraPosition-q.xyz;T=uv*u.y+u.x;T.y=1.-T.y;gl_Position=projectionMatrix*viewMatrix*q;}`;
    const U0 = { B: { value: this.tex }, u: { value: new T3.Vector2(...m.uv) }, s: { value: sheet }, glow: { value: 0 } };
    this.mat = new T3.ShaderMaterial({ uniforms: U0, vertexShader: head, fragmentShader: 'uniform sampler2D s;uniform float glow;varying vec3 N,L;varying vec2 T;void main(){vec3 n=normalize(N),e=normalize(L),d=normalize(vec3(.45,.8,.42));float l=.87+.09*n.y+.20*max(0.,dot(n,d)),h=pow(max(0.,dot(n,normalize(d+e))),40.)*.16;gl_FragColor=vec4(min(texture2D(s,T).rgb*(l+glow)+h,1.),1.);}' });
    this.flat = new T3.ShaderMaterial({ uniforms: U0, vertexShader: head, fragmentShader: 'void main(){gl_FragColor=vec4(1.);}', side: T3.DoubleSide });
    this.mesh = new T3.Mesh(g, this.mat); this.mesh.frustumCulled = false; this.mesh.matrixAutoUpdate = false;
    this.data = { move: m.move, bones: m.bones, seed, name };
    this.mesh.visible = false; scene.add(this.mesh); fishes[name] = this;
  }
  // the fish's nose is +x and its back +z in its own axes; here its nose is -z and its back +y
  put(at, yaw, pitch, roll, size, t, going, bend = 0) {
    pose(this.data, t, going, bend).forEach((m, i) => { for (let r = 0; r < 3; r++) for (let c = 0; c < 4; c++) this.rows[i * 16 + r * 4 + c] = m[c * 4 + r]; });
    this.tex.needsUpdate = true;
    const own = new T3.Matrix4().set(0, -1, 0, 0, 0, 0, 1, 0, -1, 0, 0, 0, 0, 0, 0, 1);
    this.mesh.matrix.compose(at, new T3.Quaternion().setFromEuler(new T3.Euler(pitch, yaw, roll, 'YXZ')), V(size, size, size)).multiply(own);
    this.mesh.matrixWorldNeedsUpdate = true;
  }
}
// ---------- strips: the line, the wake, trails ----------
class Strip {
  constructor(max, mat, order = 0) { this.max = max; const g = this.g = new T3.BufferGeometry(); this.p = new Float32Array(max * 6); this.u = new Float32Array(max * 6);
    const ix = []; for (let i = 0; i < max - 1; i++) ix.push(i * 2, i * 2 + 1, i * 2 + 2, i * 2 + 1, i * 2 + 3, i * 2 + 2);
    g.setIndex(ix); g.setAttribute('position', new T3.BufferAttribute(this.p, 3)); g.setAttribute('uvw', new T3.BufferAttribute(this.u, 3));
    this.mesh = new T3.Mesh(g, mat); this.mesh.frustumCulled = false; this.mesh.renderOrder = order; scene.add(this.mesh); }
  // pts: [{ p, w, a }]: place, half width, strength. eye: face the camera, or lie flat on the sea without it
  set(pts, eye) {
    const n = Math.min(pts.length, this.max); this.mesh.visible = n > 1; if (n < 2) return;
    let along = 0;
    for (let i = 0; i < n; i++) {
      const a = pts[Math.max(0, i - 1)].p, b = pts[Math.min(n - 1, i + 1)].p, d = b.clone().sub(a), s = d.clone().cross(eye ? eye.clone().sub(pts[i].p) : V(0, 1, 0)); if (s.lengthSq() < 1e-9) s.set(1, 0, 0); s.normalize().multiplyScalar(pts[i].w);
      if (i) along += pts[i].p.distanceTo(pts[i - 1].p);
      for (const k of [0, 1]) { const o = (i * 2 + k) * 3, q = k ? 1 : -1; this.p[o] = pts[i].p.x + s.x * q; this.p[o + 1] = pts[i].p.y + s.y * q; this.p[o + 2] = pts[i].p.z + s.z * q; this.u[o] = pts[i].at ?? along; this.u[o + 1] = k; this.u[o + 2] = pts[i].a ?? 1; }
    }
    this.g.setDrawRange(0, (n - 1) * 6); this.g.attributes.position.needsUpdate = this.g.attributes.uvw.needsUpdate = true;
  }
}
const plainStrip = (c, extra = {}) => new T3.ShaderMaterial({ side: T3.DoubleSide, transparent: true, depthWrite: false, uniforms: { c: { value: new T3.Color(c) } }, vertexShader: 'attribute vec3 uvw;varying vec3 q;void main(){q=uvw;gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.);}', fragmentShader: 'varying vec3 q;uniform vec3 c;void main(){gl_FragColor=vec4(c,q.z);\n#include <colorspace_fragment>\n}', ...extra });
// foam breaks up into round holes as it gets old
const foamMat = new T3.ShaderMaterial({ side: T3.DoubleSide, transparent: true, depthWrite: false, uniforms: {}, vertexShader: 'attribute vec3 uvw;varying vec3 q;varying vec3 w;void main(){q=uvw;w=(modelMatrix*vec4(position,1.)).xyz;gl_Position=projectionMatrix*viewMatrix*vec4(w,1.);}',
  fragmentShader: `varying vec3 q,w;vec2 h2(vec2 p){p=vec2(dot(p,vec2(127.1,311.7)),dot(p,vec2(269.5,183.3)));return fract(sin(p)*43758.5453);}
void main(){vec2 p=w.xz*.75,i=floor(p),f=fract(p);float a=9.;for(int y=-1;y<=1;y++)for(int x=-1;x<=1;x++){vec2 g=vec2(x,y);a=min(a,length(g+h2(i+g)-f));}
float side=1.-abs(q.y*2.-1.),k=smoothstep(.0,.5,side)*q.z;float s=smoothstep(.0,.10,k-(.92-a*1.25));gl_FragColor=vec4(mix(vec3(.72,.93,1.),vec3(1.),smoothstep(.1,.4,k)),s*min(1.,q.z*2.2)*.95);}` });

// ---------- puffs of spray ----------
const PUFFS = 900, puffs = new T3.InstancedMesh(new T3.IcosahedronGeometry(1, 2), new T3.ShaderMaterial({
  vertexShader: 'varying vec3 n;void main(){n=normalize(mat3(instanceMatrix)*normal);gl_Position=projectionMatrix*viewMatrix*instanceMatrix*vec4(position,1.);}',
  fragmentShader: 'varying vec3 n;void main(){float l=.5+.5*dot(normalize(n),normalize(vec3(.45,.8,.42)));gl_FragColor=vec4(mix(vec3(.62,.86,.97),vec3(1.),smoothstep(.25,.6,l)),1.);}' }), PUFFS);
puffs.frustumCulled = false; scene.add(puffs);
let puffN = 0; const pm = new T3.Matrix4();
// long: drops stretch along the way they fly
const puff = (x, y, z, s, long = 1) => { s *= ease(7, 15, Math.hypot(x - from.x, y - from.y, z - from.z)); if (puffN < PUFFS && s > .01) { pm.makeScale(s, s * long, s).setPosition(x, y, z); puffs.setMatrixAt(puffN++, pm); } };
// a crown of water thrown up at `at`, `a` seconds ago
function splash(at, a, big, seed = 0, n = 46) {
  n = Math.round(n * 1.6);
  if (a < 0 || a > 1.7) return;
  for (let i = 0; i < n; i++) {
    const w = rand(i + seed) * 6.28, out = (2 + 7 * rand(i * 3 + seed)) * Math.sqrt(big), up = (7 + 13 * rand(i * 7 + seed)) * Math.sqrt(big) * (i % 3 ? 1 : 1.35), y = up * a - 15 * a * a;
    if (y > -.4) puff(at.x + Math.cos(w) * (out * a + .5 * big), at.y + y, at.z + Math.sin(w) * (out * a + .5 * big), Math.pow(big, .55) * (.07 + .22 * Math.pow(rand(i * 5 + seed), 2.2)) * Math.min(1, a * 9) * (1 - ease(.6, 1.6, a)), 1 + Math.min(.8, Math.abs(up - 30 * a) * .05));
  }
}
const ringMat = new T3.MeshBasicMaterial({ color: '#ffffff', transparent: true, depthWrite: false });
const rings = Array.from({ length: 16 }, () => { const m = new T3.Mesh(new T3.RingGeometry(.9, 1, 64).rotateX(-Math.PI / 2), ringMat.clone()); m.visible = false; m.renderOrder = 2; scene.add(m); return m; });
let ringN = 0;
const ring = (at, r, a) => { if (ringN < rings.length && a > .01) { const m = rings[ringN++]; m.visible = true; m.position.set(at.x, .07, at.z); m.scale.set(r, 1, r); m.material.opacity = a; } };

// ---------- coins, bobber, board, player ----------
// a dark line round a model, the same way as on the fish: a bigger inside-out copy
const inkMat = (w, c = '#3a2013') => new T3.ShaderMaterial({ side: T3.BackSide, uniforms: { c: { value: new T3.Color(c) }, w: { value: w } }, vertexShader: `uniform float w;
#include <common>
void main(){vec3 q=position+normal*w;
#ifdef USE_INSTANCING
gl_Position=projectionMatrix*modelViewMatrix*instanceMatrix*vec4(q,1.);
#else
gl_Position=projectionMatrix*modelViewMatrix*vec4(q,1.);
#endif
}`, fragmentShader: 'uniform vec3 c;void main(){gl_FragColor=vec4(c,1.);\n#include <colorspace_fragment>\n}' });
const INK = inkMat(.055);
const toon = (c, map) => new T3.MeshLambertMaterial(map ? { map, emissive: '#ffffff', emissiveMap: map, emissiveIntensity: .30 } : { color: c, emissive: c, emissiveIntensity: .30 });
function solid(geo, mat, parent, ink = INK) { const m = new T3.Mesh(geo, mat); m.castShadow = true; if (ink) m.add(new T3.Mesh(geo, ink)); parent?.add(m); return m; }
function box(w, h, d, r = .16) {
  const g = new T3.BoxGeometry(w, h, d, 6, 6, 6), p = g.attributes.position, n = g.attributes.normal, q = V(), c = V();
  // the box's own corners get shared round normals, so the outline stays closed
  for (let i = 0; i < p.count; i++) { q.fromBufferAttribute(p, i); const snap = (x, s) => { const a = s / 2 - r; return Math.abs(x) >= s / 2 - 1e-5 ? Math.sign(x) * s / 2 : clamp(x / (s / 2) * 1.5, -1, 1) * a; }; q.set(snap(q.x, w), snap(q.y, h), snap(q.z, d)); c.set(clamp(q.x, r - w / 2, w / 2 - r), clamp(q.y, r - h / 2, h / 2 - r), clamp(q.z, r - d / 2, d / 2 - r)); q.sub(c); if (q.lengthSq() < 1e-9) q.fromBufferAttribute(n, i); q.normalize(); n.setXYZ(i, q.x, q.y, q.z); q.multiplyScalar(r).add(c); p.setXYZ(i, q.x, q.y, q.z); }
  return g;
}
const coinGeo = new T3.CylinderGeometry(1, 1, .28, 28).rotateX(Math.PI / 2);
const coinFace = paint(128, 128, (g) => { g.fillStyle = '#f7a81b'; g.fillRect(0, 0, 128, 128); g.fillStyle = '#ffd23c'; g.beginPath(); g.arc(64, 64, 50, 0, 7); g.fill(); g.fillStyle = '#f49a12'; g.beginPath(); for (let i = 0; i < 10; i++) { const r = i % 2 ? 14 : 32, a = i / 10 * 6.283 - 1.571; g.lineTo(64 + Math.cos(a) * r, 64 + Math.sin(a) * r); } g.fill(); });
const coinMats = [new T3.MeshBasicMaterial({ color: '#f09a1a' }), new T3.MeshBasicMaterial({ map: coinFace }), new T3.MeshBasicMaterial({ map: coinFace })];
const coins = new T3.InstancedMesh(coinGeo, coinMats, 90), coinInk = new T3.InstancedMesh(new T3.CylinderGeometry(1.12, 1.12, .42, 28).rotateX(Math.PI / 2), new T3.MeshBasicMaterial({ color: '#7a3d08', side: T3.BackSide }), 90);
coins.frustumCulled = coinInk.frustumCulled = false; scene.add(coins, coinInk);

const bobber = new T3.Group(); scene.add(bobber);
{ const s = new T3.SphereGeometry(.8, 28, 18); solid(s, toon(0, paint(8, 64, (g) => { g.fillStyle = '#fffaf0'; g.fillRect(0, 0, 8, 32); g.fillStyle = '#f0392f'; g.fillRect(0, 32, 8, 32); g.fillStyle = '#4a2416'; g.fillRect(0, 30, 8, 3); })), bobber); const p = solid(new T3.CylinderGeometry(.11, .14, .8, 10), toon('#ffb52e'), bobber); p.position.y = 1.05; }

const board = new T3.Group(); scene.add(board);
{ const half = (u) => .98 * Math.pow(Math.sin(Math.PI * clamp(u * .9 + .055)), .62), s = new T3.Shape(); s.moveTo(-half(0), -3.1); for (let i = 0; i <= 40; i++) { const u = i / 40; s.lineTo(half(u), mix(-3.1, 3.1, u)); } for (let i = 40; i >= 0; i--) { const u = i / 40; s.lineTo(-half(u), mix(-3.1, 3.1, u)); }
  const g = new T3.ExtrudeGeometry(s, { depth: .12, bevelSize: .1, bevelThickness: .1, bevelSegments: 4 }).rotateX(-Math.PI / 2); // the shape's +y is now -z: the nose
  const p = g.attributes.position, u = g.attributes.uv; for (let i = 0; i < p.count; i++) { const f = clamp((-p.getZ(i) - 1.4) / 1.8); p.setY(i, p.getY(i) + f * f * .55); u.setXY(i, p.getX(i) / 2.3 + .5, -p.getZ(i) / 6.5 + .5); }
  const top = paint(256, 720, (c) => { c.fillStyle = '#ffc42e'; c.fillRect(0, 0, 256, 720); c.strokeStyle = '#fff6da'; c.lineWidth = 9; c.beginPath(); for (let i = 0; i <= 40; i++) { const v = .07 + .86 * i / 40; c.lineTo(128 + half(v) * 86, 720 * (1 - v)); } for (let i = 40; i >= 0; i--) { const v = .07 + .86 * i / 40; c.lineTo(128 - half(v) * 86, 720 * (1 - v)); } c.closePath(); c.stroke();
    c.fillStyle = '#fff6da'; c.save(); c.translate(128, 575); c.rotate(-Math.PI / 2); c.beginPath(); c.ellipse(8, 0, 52, 25, 0, 0, 7); c.fill(); c.beginPath(); c.moveTo(-34, 0); c.lineTo(-74, -30); c.lineTo(-62, 0); c.lineTo(-74, 30); c.fill(); c.fillStyle = '#ffc42e'; c.beginPath(); c.arc(38, -6, 6, 0, 7); c.fill(); c.restore(); c.fillStyle = '#f2822a'; c.fillRect(0, 120, 256, 26); c.fillRect(0, 158, 256, 10); });
  g.computeVertexNormals(); const m = solid(g, toon(0, top), board, null), rim = new T3.Mesh(g, new T3.MeshBasicMaterial({ color: '#3a2013', side: T3.BackSide })); rim.scale.set(1.10, 1.7, 1.03); rim.position.y = -.10; m.add(rim); m.position.y = .02;
  for (const x of [-.45, 0, .45]) { const f = solid(new T3.ConeGeometry(.22, .6, 4).rotateX(Math.PI).scale(.25, 1, 1), toon('#f2822a'), board, null); f.position.set(x, -.25, x ? 2.1 : 2.5); } }

// The player: a blocky figure. A pose is where the hips, hands and feet are; elbows and knees follow.
const SKIN = '#f3bf8d', me = new T3.Group(), body = {}; scene.add(me);
{ const shirt = paint(256, 256, (g) => { g.fillStyle = '#1f6fe0'; g.fillRect(0, 0, 256, 256); const f = (x, y, r) => { for (let i = 0; i < 5; i++) { const a = i / 5 * 6.283 + x; g.fillStyle = '#fff'; g.beginPath(); g.ellipse(x + Math.cos(a) * r * .62, y + Math.sin(a) * r * .62, r * .55, r * .42, a, 0, 7); g.fill(); } g.fillStyle = '#ffd23c'; g.beginPath(); g.arc(x, y, r * .24, 0, 7); g.fill(); }; for (const [x, y, r] of [[50, 54, 34], [150, 36, 24], [208, 100, 34], [110, 128, 30], [38, 176, 28], [170, 190, 36], [96, 226, 22], [240, 230, 20]]) f(x, y, r); });
  // one face for each mood
  const eyes = (g, h, look = 0) => { for (const x of [84, 172]) { g.fillStyle = '#2b1a14'; g.beginPath(); g.ellipse(x, 128, 15, h, 0, 0, 7); g.fill(); g.fillStyle = '#fff'; g.beginPath(); g.arc(x + 5, 118 + look, 6, 0, 7); g.fill(); } }, blush = (g) => { g.fillStyle = '#ff9d86'; for (const x of [58, 198]) { g.beginPath(); g.ellipse(x, 160, 14, 8, 0, 0, 7); g.fill(); } };
  const brow = (g, d) => { g.strokeStyle = '#5b3320'; g.lineWidth = 10; g.lineCap = 'round'; for (const k of [-1, 1]) { g.beginPath(); g.moveTo(128 + k * 66, 92 - d); g.lineTo(128 + k * 26, 92 + d); g.stroke(); } }, blank = (g) => { g.fillStyle = SKIN; g.fillRect(0, 0, 256, 256); };
  const FACES = {
    calm: (g) => { eyes(g, 23); blush(g); g.fillStyle = '#7d2320'; g.beginPath(); g.arc(128, 158, 26, 0, Math.PI); g.fill(); g.fillStyle = '#ff7a70'; g.beginPath(); g.ellipse(128, 178, 13, 6, 0, 0, 7); g.fill(); },
    uneasy: (g) => { eyes(g, 25, 18); brow(g, -9); g.strokeStyle = '#7d2320'; g.lineWidth = 9; g.lineCap = 'round'; g.beginPath(); g.moveTo(104, 178); g.quadraticCurveTo(116, 166, 128, 176); g.quadraticCurveTo(140, 186, 152, 174); g.stroke(); g.fillStyle = '#7fd3ff'; g.beginPath(); g.ellipse(222, 96, 8, 14, 0, 0, 7); g.fill(); },
    grit: (g) => { eyes(g, 15); brow(g, 11); blush(g); g.fillStyle = '#7d2320'; g.beginPath(); g.roundRect(92, 158, 72, 34, 12); g.fill(); g.fillStyle = '#fff'; g.beginPath(); g.roundRect(98, 163, 60, 24, 7); g.fill(); g.strokeStyle = '#c9a99a'; g.lineWidth = 3; g.beginPath(); for (const x of [113, 128, 143]) { g.moveTo(x, 163); g.lineTo(x, 187); } g.moveTo(98, 175); g.lineTo(158, 175); g.stroke(); },
    awe: (g) => { for (const x of [84, 172]) { g.fillStyle = '#fff'; g.beginPath(); g.arc(x, 124, 27, 0, 7); g.fill(); g.strokeStyle = '#2b1a14'; g.lineWidth = 4; g.stroke(); g.fillStyle = '#2b1a14'; g.beginPath(); g.arc(x, 120, 12, 0, 7); g.fill(); } brow(g, -7); g.fillStyle = '#7d2320'; g.beginPath(); g.ellipse(128, 184, 17, 24, 0, 0, 7); g.fill(); g.fillStyle = '#ff7a70'; g.beginPath(); g.ellipse(128, 198, 10, 7, 0, 0, 7); g.fill(); },
  };
  const looks = Object.fromEntries(Object.entries(FACES).map(([k, f]) => [k, toon(0, paint(256, 256, (g) => { blank(g); f(g); }))])); body.looks = looks;
  const skin = toon(SKIN), khaki = toon('#c9a56b'), cream = toon('#fff4e2');
  body.torso = solid(box(1.9, 1.75, 1.05, .2), toon(0, shirt), me); body.belt = solid(box(1.92, .5, 1.08, .16), khaki, me);
  body.head = new T3.Group(); me.add(body.head);
  body.skull = solid(box(1.3, 1.25, 1.2, .3), [skin, skin, skin, skin, skin, looks.calm], body.head);
  const hair = toon('#5b3320'); solid(box(1.46, .75, .7, .24), hair, body.head).position.set(0, .22, .42); for (const [x, y, z] of [[-.62, -.12, .4], [.62, -.12, .4], [-.3, -.2, .72], [.12, -.26, .74], [.48, -.18, .68]]) solid(box(.42, .55, .4, .16), hair, body.head).position.set(x, y, z); for (const x of [-.4, .05, .45]) { const q = solid(box(.45, .34, .3, .13), hair, body.head); q.position.set(x, .4, -.56); }
  const tan = toon('#e2c08d'), hat = new T3.Group(); hat.position.y = .5; body.head.add(hat);
  solid(new T3.LatheGeometry([[0, .86], [.55, .86], [.74, .76], [.84, .3], [.88, .16], [1.38, -.12], [1.42, -.2], [1.34, -.22], [.86, .02], [0, .02]].reverse().map((q) => new T3.Vector2(...q)), 32), tan, hat); solid(new T3.CylinderGeometry(.875, .9, .16, 32, 1, true), toon('#a8743e'), hat, null).position.y = .24;
  hat.rotation.x = .06;
  const seg = (a, len, mats) => { const m = solid(box(a, len, a, .17), mats, me); return m; }, blue = toon(0, shirt);
  for (const s of ['L', 'R']) { body['ua' + s] = seg(.8, 1.12, blue); body['la' + s] = seg(.7, 1.12, skin); body['ul' + s] = seg(.92, 1.2, khaki); body['ll' + s] = seg(.78, 1.1, skin); const shoe = body['ft' + s] = solid(box(.86, .42, 1.25, .17), cream, me); shoe.userData.off = 1; } }
const mood = (name) => { body.skull.material[5] = body.looks[name]; };
const UP = V(0, 1, 0);
function lay(m, a, b, front) { const y = a.clone().sub(b).normalize(), x = y.clone().cross(front).normalize(), z = x.clone().cross(y); m.quaternion.setFromRotationMatrix(new T3.Matrix4().makeBasis(x, y, z)); m.position.copy(a).add(b).multiplyScalar(.5); }
function bendAt(a, b, l1, l2, way) { const d = b.clone().sub(a), len = Math.min(d.length(), (l1 + l2) * .999); d.normalize(); const x = (l1 * l1 - l2 * l2 + len * len) / (2 * len), h = Math.sqrt(Math.max(0, l1 * l1 - x * x)), w = way.clone().addScaledVector(d, -way.dot(d)).normalize(); return [a.clone().addScaledVector(d, x).addScaledVector(w, h), a.clone().addScaledVector(d, len)]; }
// p: hip [x,y,z], lean/side/twist of the chest, look (head turn), hands and feet, all in the player's own space
function stand(p) {
  const hip = V(...p.hip), q = new T3.Quaternion().setFromEuler(new T3.Euler(p.lean, p.twist, p.side, 'YXZ')), on = (x, y, z) => V(x, y, z).applyQuaternion(q).add(hip);
  body.belt.position.copy(on(0, .18, 0)); body.torso.position.copy(on(0, 1.2, 0)); body.belt.quaternion.copy(q); body.torso.quaternion.copy(q);
  body.head.position.copy(on(0, 2.72, -.02)); body.head.quaternion.setFromEuler(new T3.Euler(p.nod, p.look, p.side * .4, 'YXZ'));
  const fwd = V(0, 0, -1).applyQuaternion(q);
  for (const [s, k] of [['L', -1], ['R', 1]]) {
    const sh = on(k * 1.2, 1.72, 0), [el, ha] = bendAt(sh, V(...p['hand' + s]), .95, 1.0, V(k * .7, -1, .5).applyQuaternion(q));
    lay(body['ua' + s], sh, el, fwd); lay(body['la' + s], el, ha, fwd); body['palm' + s] = ha;
    const h = on(k * .48, .05, 0), foot = V(...p['foot' + s]).add(V(0, .35, 0)), [kn, an] = bendAt(h, foot, 1.05, 1.0, V(k * .5, .25, -1).applyQuaternion(q));
    lay(body['ul' + s], h, kn, fwd); lay(body['ll' + s], kn, an, fwd); body['ft' + s].position.copy(an).add(V(0, -.14, -.16)); body['ft' + s].rotation.set(0, p.toes || 0, 0);
  }
}
const mixPose = (a, b, t) => Object.fromEntries(Object.keys(a).map((k) => [k, Array.isArray(a[k]) ? a[k].map((x, i) => mix(x, b[k][i], t)) : mix(a[k], b[k], t)]));

// The rod bends towards whatever pulls it
const rod = [], rodMat = toon('#b5652b'), rodInk = inkMat(.045), RODS = 14;
for (let i = 0; i < RODS; i++) { const a = mix(.15, .05, i / RODS), g = new T3.CylinderGeometry(mix(.15, .05, (i + 1) / RODS), a, 1, 8); rod.push(solid(g, i < 3 ? toon('#6b3a1e') : i % 4 === 3 ? toon('#ffd166') : rodMat, scene, rodInk)); }
const reel = solid(new T3.CylinderGeometry(.34, .34, .3, 18).rotateZ(Math.PI / 2), toon('#5c6b78'), scene); const reelCap = solid(new T3.CylinderGeometry(.2, .2, .36, 14).rotateZ(Math.PI / 2), toon('#ffb52e'), scene, null);
function drawRod(from, way, pull, bend, len = 7.2) {
  let p = from.clone().addScaledVector(way, -.7); const L = (len + .7) / RODS;
  rod.forEach((m, i) => { const s = (i + .5) / RODS, d = way.clone().lerp(pull, bend * Math.pow(s, 1.6)).normalize(), q = p.clone().addScaledVector(d, L); m.position.copy(p).add(q).multiplyScalar(.5); m.quaternion.setFromUnitVectors(UP, d); m.scale.set(1, L * 1.04, 1); p = q; });
  reel.position.copy(from).addScaledVector(way, .55).add(V(0, -.38, 0)); reel.quaternion.copy(me.quaternion); reelCap.position.copy(reel.position); reelCap.quaternion.copy(reel.quaternion);
  return p;
}
// a shark's fin, a string of floats between two buoys, and the planks of a broken crate
function fin() {
  const s = new T3.Shape(); s.moveTo(-1.5, 0); s.bezierCurveTo(-1.0, 1.6, -.2, 2.9, 1.5, 3.5); s.bezierCurveTo(.95, 2.3, .95, 1.1, 1.45, 0); s.closePath();
  const g = new T3.ExtrudeGeometry(s, { depth: .16, bevelSize: .14, bevelThickness: .16, bevelSegments: 4, curveSegments: 14 }).translate(0, 0, -.08).rotateY(-Math.PI / 2), G = new T3.Group(); solid(g, toon('#5d7391'), G, inkMat(.09, '#1b2440')); G.scale.setScalar(1.15); return G;
}
function floats() {
  const G = new T3.Group(), ball = new T3.SphereGeometry(.78, 18, 12), red = toon('#f0392f'), white = toon('#fffaf0'); for (const x of [-8.6, 8.6]) { const b = piece('Buoy', .95); scene.remove(b); b.visible = true; b.position.set(x, 0, 0); G.add(b); }
  for (let i = 0; i < 9; i++) { const m = solid(ball, i % 2 ? white : red, G); m.position.x = -6.6 + i * 1.65; m.userData.float = true; } const c = solid(new T3.CylinderGeometry(.13, .13, 16.6, 6).rotateZ(Math.PI / 2), toon('#e9c98a'), G); c.position.y = .15; return G;
}
const PLANKS = Array.from({ length: 16 }, (_, i) => { const m = solid(box(.42, 1.9, .16, .05), toon(i % 2 ? '#c98544' : '#a9652f'), scene); m.visible = false; return m; });
function planks(at, a) { PLANKS.forEach((m, i) => { const w = rand(i) * 6.28, v = 6 + 9 * rand(i * 3), y = at.y + (9 + 9 * rand(i * 5)) * a - 17 * a * a; m.visible = a < 1.4 && y > -1; m.position.set(at.x + Math.cos(w) * v * a, y, at.z + Math.sin(w) * v * a - 14 * a); m.rotation.set(a * 9 * rand(i * 7), w, a * 11 * rand(i * 9)); }); }
const line = new Strip(40, plainStrip('#ffffff'), 5);
function drawLine(a, b, sag, eye, wide = 1) { const pts = []; for (let i = 0; i <= 32; i++) { const u = i / 32, p = a.clone().lerp(b, u); p.y = Math.max(p.y - sag * 4 * u * (1 - u), .1); pts.push({ p, w: Math.max(.035, p.distanceTo(eye) * .0011) * wide, a: .95 }); } line.set(pts, eye); }

// ---------- glow for the leap ----------
const soft = paint(256, 256, (g) => { const r = g.createRadialGradient(128, 128, 0, 128, 128, 128); r.addColorStop(0, 'rgba(255,244,190,1)'); r.addColorStop(.3, 'rgba(255,214,90,.6)'); r.addColorStop(1, 'rgba(255,190,40,0)'); g.fillStyle = r; g.fillRect(0, 0, 256, 256); });
const beams = paint(512, 512, (g) => { g.translate(256, 256); for (let i = 0; i < 14; i++) { g.rotate(6.283 / 14); const r = g.createLinearGradient(0, 0, 250, 0); r.addColorStop(0, 'rgba(255,236,150,.9)'); r.addColorStop(1, 'rgba(255,214,80,0)'); g.fillStyle = r; g.beginPath(); g.moveTo(0, 0); g.lineTo(250, -26); g.lineTo(250, 26); g.fill(); } });
const star = paint(64, 64, (g) => { g.fillStyle = '#fff6c8'; g.beginPath(); for (let i = 0; i < 8; i++) { const r = i % 2 ? 7 : 31, a = i / 8 * 6.283; g.lineTo(32 + Math.cos(a) * r, 32 + Math.sin(a) * r); } g.fill(); });
const card = (map, order, blending = T3.NormalBlending) => { const s = new T3.Sprite(new T3.SpriteMaterial({ map, transparent: true, depthWrite: false, blending, fog: false })); s.renderOrder = order; s.visible = false; scene.add(s); return s; };
const halo = card(soft, 3), rays = card(beams, 2), stars = Array.from({ length: 26 }, () => card(star, 6));
const water = new T3.Mesh(new T3.BoxGeometry(1, 1, 1), new T3.MeshBasicMaterial({ color: '#7fdcff', transparent: true, opacity: .20, depthWrite: false })); water.visible = false; scene.add(water);
const wakeA = new Strip(60, foamMat, 1), wakeB = new Strip(60, foamMat, 1), wakeF = new Strip(60, foamMat, 1), bobTrail = new Strip(30, plainStrip('#ffffff'), 4);

// ---------- the build-up: light under the water, the swell before the leap, and the wall of gold when it freezes ----------
const pale = paint(64, 256, (g) => { const u = g.createLinearGradient(0, 256, 0, 0); u.addColorStop(0, 'rgba(255,255,255,1)'); u.addColorStop(1, 'rgba(255,255,255,0)'); g.fillStyle = u; g.beginPath(); g.moveTo(20, 256); g.lineTo(44, 256); g.lineTo(64, 0); g.lineTo(0, 0); g.fill(); });
const shafts = new T3.Group(); scene.add(shafts); shafts.visible = false;
for (let i = 0; i < 7; i++) { const m = new T3.Mesh(new T3.PlaneGeometry(1, 1).translate(0, .5, 0), new T3.MeshBasicMaterial({ map: pale, transparent: true, depthWrite: false, side: T3.DoubleSide, fog: false, blending: T3.AdditiveBlending })); m.renderOrder = 4; shafts.add(m); }
const dome = new T3.Mesh(new T3.SphereGeometry(1, 32, 16, 0, Math.PI * 2, 0, Math.PI / 2), new T3.MeshLambertMaterial({ transparent: true, opacity: .85, emissive: '#1583a5', emissiveIntensity: .35 })); dome.visible = false; scene.add(dome);
// time stands still: a ball of water on a twisting spout, ribbons of water round it, drops hanging in the air
const still = new T3.Group(); scene.add(still); still.visible = false;
const orbU = { t: { value: 0 }, u: { value: 0 }, glow: { value: new T3.Color() } };
const WOBBLE = 'uniform float t,u;varying vec3 n,e,q;vec3 wob(vec3 p){float k=1.+.7*smoothstep(.72,1.,u);return p+normalize(p*vec3(1.,.25,1.))*(.10*sin(p.y*2.3+t*7.+p.x*1.7)+.05*sin(p.x*3.1-t*6.+p.z*2.2)+.03*sin(p.z*4.3+t*9.))*k;}';
const orbMat = new T3.ShaderMaterial({ uniforms: orbU, vertexShader: WOBBLE + 'void main(){q=position;vec3 p=wob(position);vec4 w=modelMatrix*vec4(p,1.);n=normalize(mat3(modelMatrix)*normal);e=cameraPosition-w.xyz;gl_Position=projectionMatrix*viewMatrix*w;}',
  fragmentShader: `uniform float t,u;uniform vec3 glow;varying vec3 n,e,q;
vec3 h3(vec3 p){p=vec3(dot(p,vec3(127.1,311.7,74.7)),dot(p,vec3(269.5,183.3,246.1)),dot(p,vec3(113.5,271.9,124.6)));return fract(sin(p)*43758.5453);}
float cracks(vec3 p){vec3 i=floor(p),f=fract(p);float a=9.,b=9.;for(int z=-1;z<=1;z++)for(int y=-1;y<=1;y++)for(int x=-1;x<=1;x++){vec3 g=vec3(x,y,z);float d=length(g+h3(i+g)-f);if(d<a){b=a;a=d;}else if(d<b)b=d;}return b-a;}
void main(){vec3 N=normalize(n),E=normalize(e),S=normalize(vec3(-.45,.75,-.5));float l=dot(N,S),v=max(0.,dot(N,E)),r=1.-v;
 vec3 c=mix(vec3(.03,.36,.72),vec3(.10,.60,.93),smoothstep(-.28,-.22,l));c=mix(c,vec3(.36,.82,.99),smoothstep(.40,.46,l));
 float an=atan(q.z,q.x),band=sin(an*2.+q.y*2.6-t*5.+.9*sin(q.y*3.1+an*3.+t*2.));c=mix(c,vec3(.80,.97,1.),smoothstep(.86,.93,band)*.85);c=mix(c,vec3(.02,.28,.60),smoothstep(-.88,-.95,band)*.55);
 c=mix(c,glow,pow(v,1.6)*smoothstep(.05,.7,u)*.85);
 c=mix(c,vec3(.93,.995,1.),smoothstep(.66,.72,r)*(.55+.45*smoothstep(-.3,.4,l)));
 c=mix(c,vec3(1.),smoothstep(.955,.965,dot(N,normalize(S+E*.9))));
 float k=smoothstep(.62,1.,u);if(k>0.){float d=cracks(q*.62+3.7);c=mix(c,mix(glow,vec3(1.),.35),smoothstep(.30*k,.14*k,d));}
 gl_FragColor=vec4(mix(c,mix(glow,vec3(1.),.6),smoothstep(.93,1.,u)*.8),1.);}` });
const orbInk = new T3.ShaderMaterial({ uniforms: orbU, side: T3.BackSide, vertexShader: WOBBLE + 'void main(){vec3 p=wob(position)+normal*.13;gl_Position=projectionMatrix*modelViewMatrix*vec4(p,1.);}', fragmentShader: 'void main(){gl_FragColor=vec4(.03,.13,.33,1.);}' });
const orbBall = new T3.SphereGeometry(3.3, 72, 48), spoutGeo = new T3.LatheGeometry(Array.from({ length: 40 }, (_, i) => { const k = i / 39; return new T3.Vector2(mix(4.2, .95, Math.pow(k, .5)) + 1.0 * Math.pow(k, 9), mix(-15, -2.2, k)); }), 56);
for (const g of [orbBall, spoutGeo]) { still.add(new T3.Mesh(g, orbInk), new T3.Mesh(g, orbMat)); }
still.children.forEach((m) => { m.frustumCulled = false; });
const twirlMat = plainStrip('#ffffff', { fragmentShader: 'varying vec3 q;uniform vec3 c;void main(){float s=abs(q.y*2.-1.);if(q.z<.02)discard;gl_FragColor=vec4(s>.80?vec3(.03,.13,.33):q.y>.55?vec3(.93,.995,1.):vec3(.36,.82,.99),1.);}', depthWrite: true, transparent: false }), twirls = [0, 1, 2].map(() => new Strip(40, twirlMat, 0));
const night = new T3.Mesh(new T3.PlaneGeometry(1, 1), new T3.ShaderMaterial({ depthWrite: false, uniforms: orbU, vertexShader: 'varying vec2 p;void main(){p=uv*2.-1.;gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.);}',
  fragmentShader: 'varying vec2 p;uniform float t,u;uniform vec3 glow;void main(){float d=length(p)*2.6,a=atan(p.y,p.x);vec3 c=mix(vec3(.10,.42,.80),vec3(.02,.08,.27),smoothstep(.1,1.1,d));float r=smoothstep(.25,.75,sin(a*9.+t*1.6)*.5+.5)*smoothstep(1.5,.1,d);c+=glow*r*(.12+.6*u*u);c=mix(c,glow,exp(-d*d*5.)*(.25+.6*u));gl_FragColor=vec4(min(c,1.),1.);}' })); night.renderOrder = -20; night.visible = false; scene.add(night);
const ORB_LIGHT = { '#ffffff': '#8fe3ff', '#2f7bff': '#4c8dff', '#b34dff': '#c05cff', '#ffb80f': '#ffae00' };
let lights = [];
function show_orb(on, at, glows, u, t) {
  still.visible = night.visible = on; for (const o of [sky, clouds, sea, seaShade, world]) o.visible = !on; if (!on) { twirls.forEach((s) => { s.mesh.visible = false; }); return; }
  for (const o of [me, board, bobber, line.mesh, dome, shafts, ...rod, reel, reelCap, ...rings]) o.visible = false;
  // the light inside climbs through the rarities, one beat each
  lights = glows.map((c) => new T3.Color().setStyle(ORB_LIGHT[c] || c, T3.LinearSRGBColorSpace)); const top = lights.length - 1, k = clamp(u * 1.25) * top, i = Math.min(top - 1, Math.floor(k)); orbU.t.value = u * 1.6; orbU.u.value = u; orbU.glow.value.copy(lights[i]).lerp(lights[i + 1], ease(.55, 1, k - i));
  const beat = Math.pow(Math.abs(Math.sin(u * Math.PI * 3)), 6), size = (.55 + .45 * pop(u, .12)) * (1 + .05 * beat - .10 * ease(.62, .82, u) + .30 * ease(.86, 1, u)); still.position.copy(at); still.scale.setScalar(size);
  const sight = at.clone().sub(from).normalize(); night.position.copy(at).addScaledVector(sight, 60); night.scale.setScalar(260); night.lookAt(from);
  twirls.forEach((s, n) => { const pts = []; for (let j = 0; j < 40; j++) { const v = j / 39, w = n * 2.1 + v * 4.6 + u * 2.4, d = (4.2 + .5 * n + 1.2 * v) * size; pts.push({ p: V(at.x + Math.cos(w) * d, at.y + (mix(-4.2, 2.6, v) + .7 * n - .4) * size, at.z + Math.sin(w) * d), w: .42 * Math.sin(Math.PI * Math.pow(v, .8)) + .02, a: 1 }); } s.set(pts, from); });
  // drops hang where they were thrown, drifting outward very slowly
  puffN = 0; for (let j = 0; j < 120; j++) { const y = 1 - 2 * rand(j * 3 + 1), w = rand(j * 7) * 6.28, c = Math.sqrt(1 - y * y), d = 4.6 + 9 * Math.pow(rand(j * 11), 1.5) + 1.2 * u; puff(at.x + Math.cos(w) * c * d, at.y + y * d * .9, at.z + Math.sin(w) * c * d, .07 + .36 * Math.pow(rand(j * 5), 3), 1 + .35 * rand(j)); }
}
const under = new T3.PointLight('#ffffff', 0, 60, 1.6); scene.add(under); // the glow falls on the player too
