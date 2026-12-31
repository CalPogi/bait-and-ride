// The surfing wave. One fixed shape that travels with the rider: far ahead a low swell, then a wall, a lip that throws over,
// a barrel, and foam behind. Only the pattern on it moves, so in Roblox it is one ready-made mesh and no per-frame shaping.
// Its own axes: the crest runs along z, the open face looks to +x, q = studs behind the point where the lip starts to throw.
const WAVE_H = 17;
let RISE = 1; // 0 flat sea, 1 the whole wave: WaveRide sets it
// keyframes of the cross section, in wave heights: back of the wave, over the crest, out to the lip's tip (index 8), back in under the lip, down the wall, out along the trough
const SHAPES = {
  flat:   [[-3.6,0],[-2.8,0],[-2,0],[-1.3,0],[-.7,0],[-.3,0],[0,0],[.15,0],[.3,0],[.45,0],[.6,0],[.8,0],[1,0],[1.25,0],[1.6,0],[2.1,0],[2.8,0]],
  swell:  [[-3.6,0],[-2.8,.07],[-2,.20],[-1.3,.34],[-.7,.43],[-.35,.46],[-.1,.465],[.05,.45],[.2,.42],[.34,.375],[.5,.32],[.7,.245],[.92,.17],[1.2,.095],[1.6,.03],[2.1,.005],[2.8,0]],
  wall:   [[-3.6,0],[-2.7,.12],[-1.9,.33],[-1.25,.58],[-.75,.76],[-.45,.84],[-.25,.865],[-.12,.855],[-.04,.82],[-.01,.74],[.0,.62],[.04,.48],[.13,.33],[.32,.18],[.70,.06],[1.4,.01],[2.8,0]],
  pitch:  [[-3.6,0],[-2.6,.14],[-1.8,.40],[-1.2,.68],[-.75,.88],[-.38,.98],[-.05,1.02],[.22,.99],[.42,.88],[.20,.90],[-.06,.84],[-.22,.68],[-.24,.46],[-.08,.22],[.42,.05],[1.3,.005],[2.8,0]],
  barrel: [[-3.6,0],[-2.6,.15],[-1.8,.42],[-1.2,.72],[-.72,.93],[-.22,1.03],[.38,1.02],[.88,.80],[1.16,.30],[.94,.62],[.52,.87],[.02,.91],[-.38,.72],[-.46,.40],[-.12,.12],[.55,.015],[2.8,0]],
  close:  [[-3.6,0],[-2.6,.13],[-1.8,.35],[-1.2,.58],[-.7,.72],[-.2,.78],[.35,.74],[.85,.52],[1.22,.0],[1.0,.33],[.62,.52],[.2,.58],[-.12,.48],[-.18,.28],[.05,.08],[.6,.01],[2.8,0]],
  foam:   [[-3.6,0],[-2.6,.10],[-1.8,.23],[-1.2,.34],[-.7,.42],[-.2,.46],[.35,.46],[.9,.40],[1.35,.24],[1.52,.14],[1.62,.08],[1.7,.045],[1.8,.02],[1.95,.01],[2.1,.0],[2.4,0],[2.8,0]],
};
const RUN = [[-230,'flat'],[-120,'swell'],[-26,'wall'],[-2,'pitch'],[16,'barrel'],[50,'barrel'],[70,'close'],[90,'foam'],[150,'swell'],[230,'flat']];
const TIP = 8, KEYS = 17;
const cr = (a, b, c, d, t) => .5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t * t * t);
function shapeAt(q) {
  let i = 0; while (i < RUN.length - 2 && q > RUN[i + 1][0]) i++;
  const t = ease(RUN[i][0], RUN[i + 1][0], q), a = SHAPES[RUN[i][1]], b = SHAPES[RUN[i + 1][1]], lump = q > 60 ? .05 * Math.sin(q * .55) * ease(60, 90, q) * (1 - ease(150, 230, q)) : 0;
  return a.map((p, k) => [mix(p[0], b[k][0], t), RISE * mix(p[1], b[k][1], t) * (1 + lump * Math.sin(k * 1.9 + q * .3))]);
}
// a point of the section: k runs 0..16; the tip stays a sharp edge
function onShape(S, k) {
  const i = Math.min(KEYS - 2, Math.floor(k)), t = k - i, lo = i < TIP ? 0 : TIP, hi = i < TIP ? TIP : KEYS - 1, g = (n) => S[Math.max(lo, Math.min(hi, n))];
  return [0, 1].map((e) => cr(g(i - 1)[e], g(i)[e], g(i + 1)[e], g(i + 2)[e], t));
}
class Wave {
  constructor(o = {}) {
    this.h = o.h || WAVE_H; this.at = V(0, 0, 0); this.pull = 0; // pull: how far the barrel has run ahead over the rider
    const QS = []; for (let q = -230; q < -40; q += 8) QS.push(q); for (let q = -40; q < 96; q += 2.6) QS.push(q); for (let q = 96; q <= 230; q += 8) QS.push(q);
    const KS = []; for (let i = 0; i <= 44; i++) KS.push(i <= 20 ? i / 20 * TIP : TIP + (i - 20) / 24 * (KEYS - 1 - TIP));
    const N = KS.length, P = [], A = [], ix = [], sc = this.h / WAVE_H;
    for (const q of QS) { const S = shapeAt(q); let arc = 0, last = null; for (const k of KS) { const [x, y] = onShape(S, k); if (last) arc += Math.hypot(x - last[0], y - last[1]) * WAVE_H; last = [x, y]; P.push(x * this.h, Math.max(0, y) * this.h, q * sc); A.push(k, arc, q); } }
    for (let j = 0; j < QS.length - 1; j++) for (let i = 0; i < N - 1; i++) { const a = j * N + i, b = a + N; ix.push(a, b, a + 1, a + 1, b, b + 1); }
    const g = new T3.BufferGeometry(); g.setAttribute('position', new T3.Float32BufferAttribute(P, 3)); g.setAttribute('kaq', new T3.Float32BufferAttribute(A, 3)); g.setIndex(ix); g.computeVertexNormals();
    this.triangles = ix.length / 3;
    this.u = { t: { value: 0 }, h: { value: this.h }, dark: { value: 0 }, fogC: { value: new T3.Color('#bfe6f7') }, fogD: { value: new T3.Vector2(420, 1700) }, flash: { value: 0 } };
    this.mesh = new T3.Mesh(g, new T3.ShaderMaterial({ side: T3.DoubleSide, transparent: true, uniforms: this.u,
      vertexShader: 'attribute vec3 kaq;varying vec3 w,n,q;varying float y;void main(){vec4 p=modelMatrix*vec4(position,1.);w=p.xyz;y=position.y;q=kaq;n=normalize(mat3(modelMatrix)*normal);gl_Position=projectionMatrix*viewMatrix*p;}',
      fragmentShader: `varying vec3 w,n,q;varying float y;uniform float t,h,dark,flash;uniform vec3 fogC;uniform vec2 fogD;
vec2 h2(vec2 p){p=vec2(dot(p,vec2(127.1,311.7)),dot(p,vec2(269.5,183.3)));return fract(sin(p)*43758.5453);}
float n1(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(h2(i).x,h2(i+vec2(1,0)).x,f.x),mix(h2(i+vec2(0,1)).x,h2(i+vec2(1,1)).x,f.x),f.y);}
vec2 cell(vec2 p){vec2 i=floor(p),f=fract(p);float a=9.,b=9.;for(int j=-1;j<=1;j++)for(int k=-1;k<=1;k++){vec2 g=vec2(k,j),o=h2(i+g);o=.5+.4*sin(t*.7+6.28*o);float d=length(g+o-f);if(d<a){b=a;a=d;}else if(d<b)b=d;}return vec2(a,b-a);}
void main(){
 float k=q.x,Q=q.z,inner=step(8.,k),up=clamp(y/h,0.,1.05);vec3 e=normalize(cameraPosition-w),N=normalize(n);if(dot(N,e)<0.)N=-N;
 float steep=smoothstep(-60.,-8.,Q)*(1.-smoothstep(66.,92.,Q)),broke=smoothstep(56.,84.,Q)*(1.-smoothstep(150.,225.,Q));
 // the wall: deep blue in the trough, teal on the wall, light shining through where the lip is thin
 vec3 deep=vec3(.01,.17,.42),teal=vec3(.02,.50,.66),lit=vec3(.26,.93,.78);
 vec3 c=mix(deep,teal,smoothstep(.0,.42,up));c=mix(c,lit,smoothstep(.45,1.,up)*mix(.45,1.,inner)*(.35+.65*steep));
 float ceil_=inner*smoothstep(12.2,9.,k)*steep;c=mix(c,vec3(.05,.62,.72),ceil_*.55);
 // water drawn up the wall in long streaks, on top of the web of light the sea has everywhere
 float arc=q.y+t*mix(1.2,9.,steep*inner);
 vec2 p=vec2(arc*mix(.16,.055,steep*inner),w.z*.20);p+=n1(vec2(arc*.05,w.z*.07))*1.6;vec2 v=cell(p);
 c+=vec3(.14,.24,.20)*(1.-smoothstep(.015,.11,v.y))*mix(.45,.95,up)*(1.-.4*ceil_);
 float st=n1(vec2(arc*.045,w.z*.75+3.*n1(vec2(arc*.03,w.z*.1))));c=mix(c,c*.74,smoothstep(.55,.62,st)*steep*inner*.55);c=mix(c,vec3(.60,.98,.95),smoothstep(.73,.78,st)*steep*inner*.6);
 float l=dot(N,normalize(vec3(.45,.8,.42)));c*=.86+.22*smoothstep(-.2,.7,l);
 // foam: the lip's edge, veins that run up into it, the broken part, and a line where the wall meets the trough
 vec2 fc=cell(vec2(q.y*.34-t*.5*(1.-inner),w.z*.42));float fz=fc.x+.25*n1(w.zy*.9);
 float tip=abs(k-8.);float on=smoothstep(-16.,2.,Q)*(1.-smoothstep(70.,90.,Q));
 // the falling curtain: clear teal with white threads, solid white only at its edge
 float thr=n1(vec2(w.z*1.5+n1(vec2(q.y*.2,w.z*.3))*2.,q.y*.10-t*2.2)),edge=smoothstep(mix(.75,.55,inner),.0,tip),veil=smoothstep(3.6,.4,tip)*(1.-inner);
 float lip=on*(edge*1.5+veil*(.25+.75*smoothstep(.42,.75,thr)));c=mix(c,vec3(.55,.97,.95),on*veil*.35);
 float foam=max(lip,broke*1.5*smoothstep(.015,.08,up)*smoothstep(1.,4.,k)*(1.-smoothstep(12.,15.,k))*(.62+.5*n1(w.zy*vec2(.35,.5)+t*.3)));
 foam=max(foam,.72*steep*inner*smoothstep(13.2,14.,k)*(1.-smoothstep(14.2,15.4,k))*smoothstep(10.,30.,Q));
 foam=max(foam,.50*smoothstep(6.,30.,Q)*(1.-smoothstep(60.,80.,Q))*inner*smoothstep(12.8,9.,k));
 // torn sheets of foam that the wave drags up out of the trough
 float lace=smoothstep(.50,.78,n1(vec2(q.y*.07+t*.35,w.z*.055)))*inner*smoothstep(10.6,12.6,k)*(1.-smoothstep(15.2,15.9,k))*smoothstep(-90.,-30.,Q)*(1.-smoothstep(2.,16.,Q)*.9);
 vec2 lc=cell(vec2(q.y*.30+t*.9,w.z*.30));foam=max(foam,lace*(1.-smoothstep(.05,.34,lc.y))*1.25);
 float f=smoothstep(.0,.07,foam-fz*.92);vec3 white=mix(vec3(.66,.90,.97),vec3(1.),smoothstep(.05,.35,foam-fz*.8));white*=.90+.10*smoothstep(-.1,.5,l);
 c=mix(c,white,f);
 c=pow(clamp(c,0.,1.),vec3(2.2));c=mix(c,c*vec3(.34,.42,.60),dark);c+=flash*vec3(.35,.42,.6)*(.2+.8*f);
 float d=length(cameraPosition-w);c=mix(c,fogC,smoothstep(fogD.x,fogD.y,d)*.92);
 float a=max(smoothstep(.004,.05,up),f*smoothstep(.0,.02,up));a*=smoothstep(.0,.5,k)*(1.-smoothstep(228.,230.,abs(Q)));
 gl_FragColor=vec4(c,a);
 #include <colorspace_fragment>
}` }));
    this.mesh.frustumCulled = false; this.mesh.renderOrder = 1; scene.add(this.mesh);
  }
  // big soft clouds of mist where the lip lands (in Roblox: one ParticleEmitter)
  mist(dens = 1, tint = '#ffffff') {
    if (!this.fog) { const map = paint(256, 256, (g) => { for (let i = 0; i < 26; i++) { const a = rand(i * 3) * 6.28, d = 62 * Math.sqrt(rand(i * 5)), x = 128 + Math.cos(a) * d, y = 128 + Math.sin(a) * d * .8, r = 30 + 34 * rand(i * 7), k = g.createRadialGradient(x, y, 0, x, y, r); k.addColorStop(0, 'rgba(255,255,255,.55)'); k.addColorStop(.55, 'rgba(250,254,255,.30)'); k.addColorStop(1, 'rgba(240,250,255,0)'); g.fillStyle = k; g.fillRect(0, 0, 256, 256); } });
      this.fog = Array.from({ length: 34 }, () => { const m = new T3.Sprite(new T3.SpriteMaterial({ map, transparent: true, depthWrite: false, fog: false })); m.renderOrder = 5; scene.add(m); return m; }); }
    const t = this.t, h = this.h, s = h / WAVE_H;
    this.fog.forEach((m, i) => { const life = 1.5 + rand(i * 3.3), n = Math.floor(t / life + rand(i)), a = (t / life + rand(i)) % 1, r = (e) => rand(i * 5.1 + n * 3.3 + e), q = mix(30, 100, r(1)), S = onShape(shapeAt(q), TIP);
      m.visible = i < 34 * dens; m.material.color.set(tint); m.material.opacity = .85 * Math.sin(Math.PI * Math.pow(a, .7)) * ease(26, 44, q); m.material.rotation = r(4) * 6.28; const w = (9 + 13 * a + 5 * r(2)) * s; m.scale.set(w, w * .85, 1); m.position.set(this.at.x + S[0] * h + (2 + 9 * a + 5 * r(3)) * s, (2.5 + 8 * a * (.4 + r(5))) * s, this.at.z + q * s + 3 * a); });
  }
  // put the lip's throwing point at world z, with the crest at world x
  set(x, z, t) { this.at.set(x, 0, z); this.mesh.position.copy(this.at); this.u.t.value = t; this.t = t; }
  // the place on the wave at world z and section place k (9.. just under the lip, 16 far out in the trough), and its up direction
  surf(z, k) {
    const sc = this.h / WAVE_H, f = (zz, kk) => { const [x, y] = onShape(shapeAt((zz - this.at.z) / sc), kk); return V(this.at.x + x * this.h, Math.max(0, y) * this.h, zz); };
    const p = f(z, k), a = f(z, k + .08).sub(f(z, k - .08)), b = f(z + .5, k).sub(f(z - .5, k)), n = a.clone().cross(b).normalize(); if (k < TIP) n.y < 0 && n.negate(); else if (n.x < 0 && Math.abs(n.x) > Math.abs(n.y) || n.y < 0 && k > 12.5) n.negate();
    return { p, n, down: a.normalize() };
  }
  // how high the water is under a board at world x, z: the open side only (the trough and the wall, never the roof). k: section place for surf()
  ground(x, z) {
    const sc = this.h / WAVE_H, S = shapeAt((z - this.at.z) / sc), X = (x - this.at.x) / this.h; if (X >= 2.8) return { y: 0, k: 16 };
    let k = 16; while (k > 11 && onShape(S, k)[0] > X) k -= .1; return { y: Math.max(0, onShape(S, k)[1]) * this.h, k };
  }
  // spray and foam in the air. dens 0..1
  spray(dens = 1) {
    const t = this.t, h = this.h, s = h / WAVE_H, X = this.at.x, Z = this.at.z, N = Math.round(420 * dens);
    for (let i = 0; i < N; i++) { // where the lip lands it throws the water up again
      const life = .55 + .5 * rand(i * 3.1), n = Math.floor(t / life + rand(i)), a = (t / life + rand(i)) % 1, r = (e) => rand(i * 7.3 + n * 13.7 + e), q = mix(8, 74, Math.pow(r(1), .8)), S = onShape(shapeAt(q), TIP), big = ease(4, 24, q), up = (3 + 8 * r(2)) * big;
      puff(X + S[0] * h + (r(3) - .25) * 7 * a * s, Math.max(.1, S[1] * h * .15) + (up * a - up * 1.05 * a * a) * 1.6 * s, Z + q * s + (r(4) - .5) * 4 * a, (.14 + .95 * Math.pow(r(5), 3)) * s * Math.sin(Math.PI * Math.min(1, a * 1.15 + .08)) * big);
    }
    for (let i = 0; i < 90 * dens; i++) { // wind blows drops back off the crest
      const life = .7 + .5 * rand(i * 5.3), n = Math.floor(t / life + rand(i + 9)), a = (t / life + rand(i + 9)) % 1, r = (e) => rand(i * 3.7 + n * 9.1 + e), q = mix(-26, 60, r(1)), S = onShape(shapeAt(q), 6.4 + r(2));
      puff(X + S[0] * h - (4 + 9 * r(3)) * a * s, S[1] * h + (3.4 * r(4) + 1) * a * 1.6 * s - 2 * a * a, Z + q * s + 2 * a, (.10 + .22 * r(5) * r(5)) * s * (1 - a) * ease(-30, -6, q));
    }
    for (let i = 0; i < 90 * dens; i++) { // the boiling foam behind
      const life = .8 + .5 * rand(i * 2.3), n = Math.floor(t / life + rand(i + 5)), a = (t / life + rand(i + 5)) % 1, r = (e) => rand(i * 4.7 + n * 5.1 + e), q = mix(70, 140, r(1)), S = onShape(shapeAt(q), mix(5, 9, r(2)));
      puff(X + S[0] * h, S[1] * h + 3 * a * (1 - a) * 2, Z + q * s, (.3 + .8 * r(3) * r(3)) * s * Math.sin(Math.PI * a) * (1 - ease(110, 145, q)));
    }
  }
}
// the board's glowing track: drawn on the wave, so it is carried up the wall and over
class Track {
  constructor(color, max = 90) { this.pts = []; this.max = max;
    const m = (frag, blend) => new T3.ShaderMaterial({ side: T3.DoubleSide, transparent: true, depthWrite: false, blending: blend || T3.NormalBlending, polygonOffset: true, polygonOffsetFactor: -2, uniforms: { c: { value: new T3.Color().setStyle(color, T3.LinearSRGBColorSpace) }, t: { value: 0 } }, vertexShader: 'attribute vec3 uvw;varying vec3 q;void main(){q=uvw;gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.);}', fragmentShader: 'varying vec3 q;uniform vec3 c;uniform float t;' + frag });
    this.glow = new Strip(max, m('void main(){float s=1.-abs(q.y*2.-1.);gl_FragColor=vec4(pow(c,vec3(2.2)),pow(s,1.7)*q.z*.85);\n#include <colorspace_fragment>\n}'), 3);
    this.core = new Strip(max, m('void main(){float s=1.-abs(q.y*2.-1.);gl_FragColor=vec4(mix(c,vec3(1.),.75),smoothstep(.0,.3,s)*smoothstep(.05,.4,q.z));}'), 4); }
  // rows: [{p, side (unit, across the track), a}] newest first
  draw(rows, wide = 1.7) { for (const [s, w] of [[this.glow, wide], [this.core, wide * .26]]) { const n = Math.min(rows.length, this.max); s.mesh.visible = n > 1; if (n < 2) continue; for (let i = 0; i < n; i++) { const r = rows[i], ww = w * (.35 + .65 * r.a) * (r.wide || 1); for (const k of [0, 1]) { const o = (i * 2 + k) * 3, q = (k ? 1 : -1) * ww; s.p[o] = r.p.x + r.side.x * q; s.p[o + 1] = r.p.y + r.side.y * q; s.p[o + 2] = r.p.z + r.side.z * q; s.u[o] = i; s.u[o + 1] = k; s.u[o + 2] = r.a; } } s.g.setDrawRange(0, (n - 1) * 6); s.g.attributes.position.needsUpdate = s.g.attributes.uvw.needsUpdate = true; } }
}
