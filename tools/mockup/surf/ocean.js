// The sea and the giant wave, made to match the reference clip. Colours here are written straight as they show on screen.
// The crest runs along z, the rider travels to -z, the open face looks to +x. q = studs behind the point where the lip starts to throw.
const H0 = 60;
const SH = {
  swell:  [[-3.4,0],[-2.5,.07],[-1.75,.22],[-1.12,.46],[-.66,.71],[-.3,.9],[-.1,.975],[0,.99],[.09,.975],[.2,.92],[.34,.81],[.52,.64],[.76,.44],[1.1,.25],[1.6,.1],[2.3,.025],[3.3,0]],
  wall:   [[-3.4,0],[-2.5,.08],[-1.75,.25],[-1.12,.5],[-.66,.75],[-.28,.93],[-.08,.995],[.01,1.0],[.055,.975],[.07,.87],[.09,.7],[.15,.5],[.28,.31],[.54,.15],[1.0,.05],[1.8,.01],[3.3,0]],
  pitch:  [[-3.4,0],[-2.5,.08],[-1.75,.26],[-1.12,.52],[-.66,.78],[-.25,.96],[.1,1.02],[.36,.97],[.52,.85],[.36,.88],[.12,.84],[-.05,.68],[-.06,.44],[.10,.21],[.52,.06],[1.5,.008],[3.3,0]],
  barrel: [[-3.4,0],[-2.5,.09],[-1.75,.27],[-1.12,.54],[-.62,.81],[-.1,1.0],[.42,1.0],[.88,.76],[1.14,.22],[.95,.58],[.58,.84],[.12,.9],[-.24,.7],[-.3,.38],[-.02,.12],[.8,.012],[3.3,0]],
  close:  [[-3.4,0],[-2.5,.08],[-1.75,.24],[-1.12,.46],[-.65,.65],[-.1,.77],[.4,.72],[.9,.5],[1.25,.02],[1.02,.33],[.62,.52],[.2,.55],[-.1,.44],[-.12,.25],[.12,.08],[.9,.01],[3.3,0]],
  foam:   [[-3.4,0],[-2.5,.07],[-1.75,.17],[-1.12,.28],[-.6,.38],[-.1,.43],[.4,.42],[.95,.34],[1.38,.2],[1.5,.15],[1.6,.1],[1.7,.06],[1.82,.035],[2.0,.02],[2.2,.01],[2.6,.004],[3.3,0]],
  low:    [[-3.4,0],[-2.5,.05],[-1.75,.13],[-1.12,.24],[-.66,.34],[-.3,.4],[-.1,.425],[0,.43],[.12,.425],[.28,.40],[.46,.35],[.68,.27],[.95,.18],[1.3,.1],[1.8,.04],[2.4,.01],[3.3,0]],
};
const RUNQ = [[-420,'swell'],[-150,'swell'],[-62,'wall'],[-8,'pitch'],[42,'barrel'],[120,'barrel'],[175,'close'],[240,'foam'],[420,'low'],[900,'low']];
const TIPK = 8, NK = 17, crm = (a, b, c, d, t) => .5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t * t * t);
function sect(q) { let i = 0; while (i < RUNQ.length - 2 && q > RUNQ[i + 1][0]) i++; const t = ease(RUNQ[i][0], RUNQ[i + 1][0], q), a = SH[RUNQ[i][1]], b = SH[RUNQ[i + 1][1]]; return a.map((p, k) => [mix(p[0], b[k][0], t), mix(p[1], b[k][1], t)]); }
function onSect(S, k) { const i = Math.min(NK - 2, Math.max(0, Math.floor(k))), t = k - i, lo = i < TIPK ? 0 : TIPK, hi = i < TIPK ? TIPK : NK - 1, g = (n) => S[Math.max(lo, Math.min(hi, n))]; return [0, 1].map((e) => crm(g(i - 1)[e], g(i)[e], g(i + 1)[e], g(i + 2)[e], t)); }

// ---------- tiling pictures, made once ----------
function tileNoise(N, cells, seed) { const g = new Float32Array(cells * cells); for (let i = 0; i < g.length; i++) g[i] = rand(i * 1.37 + seed * 91.7); return (x, y) => { const u = x / N * cells, v = y / N * cells, i = Math.floor(u), j = Math.floor(v), f = u - i, h = v - j, s = f * f * (3 - 2 * f), w = h * h * (3 - 2 * h), G = (a, b) => g[((b % cells + cells) % cells) * cells + ((a % cells + cells) % cells)]; return mix(mix(G(i, j), G(i + 1, j), s), mix(G(i, j + 1), G(i + 1, j + 1), s), w); }; }
const fbmT = (N, c, oct, seed) => { const o = Array.from({ length: oct }, (_, i) => tileNoise(N, c << i, seed + i)); return (x, y) => { let s = 0, a = .5, m = 0; for (const f of o) { s += a * f(x, y); m += a; a *= .5; } return s / m; }; };
function worley(N, cells, seed) { const P = []; for (let j = 0; j < cells; j++) for (let i = 0; i < cells; i++) P.push([i + .1 + .8 * rand(i * 7.1 + j * 13.3 + seed), j + .1 + .8 * rand(i * 3.7 + j * 9.9 + seed + 50)]);
  return (x, y) => { const u = x / N * cells, v = y / N * cells, i = Math.floor(u), j = Math.floor(v); let a = 9, b = 9; for (let dj = -1; dj <= 1; dj++) for (let di = -1; di <= 1; di++) { const ci = ((i + di) % cells + cells) % cells, cj = ((j + dj) % cells + cells) % cells, p = P[cj * cells + ci], d = Math.hypot(p[0] - ci + i + di - u, p[1] - cj + j + dj - v); if (d < a) { b = a; a = d; } else if (d < b) b = d; } return b - a; }; }
function dataTex(N, f) { const d = new Uint8Array(N * N * 4); for (let y = 0; y < N; y++) for (let x = 0; x < N; x++) { const v = f(x, y), o = (y * N + x) * 4; for (let e = 0; e < 4; e++) d[o + e] = Math.max(0, Math.min(255, Math.round(v[e] * 255))); } const t = new T3.DataTexture(d, N, N, T3.RGBAFormat); t.wrapS = t.wrapT = T3.RepeatWrapping; t.magFilter = T3.LinearFilter; t.minFilter = T3.LinearMipmapLinearFilter; t.generateMipmaps = true; t.anisotropy = 8; t.needsUpdate = true; return t; }
const FOAMT = (() => { const N = 512, w1 = fbmT(N, 6, 4, 3), w2 = fbmT(N, 6, 4, 23), A = worley(N, 11, 5), B = worley(N, 29, 9), g = fbmT(N, 4, 5, 41), h = fbmT(N, 9, 5, 77); return dataTex(N, (x, y) => { const u = x + (w1(x, y) - .5) * 34, v = y + (w2(x, y) - .5) * 34; return [clamp(A(u, v) * 1.15), clamp((g(x, y) - .2) * 1.6), clamp(B(u, v) * 1.1), clamp((h(x, y) - .2) * 1.6)]; }); })();
const NORT = (() => { const N = 512, f = [6, 13, 27].map((c, i) => fbmT(N, c, 4, 11 + i * 7)), hh = (x, y) => { let s = 0; f.forEach((q, i) => { s += (1 - Math.abs(q(x, y) * 2 - 1) * 1.7) / (1 + i * .9); }); return s; }; const A = new Float32Array(N * N); for (let y = 0; y < N; y++) for (let x = 0; x < N; x++) A[y * N + x] = hh(x, y); const at = (x, y) => A[((y + N) % N) * N + (x + N) % N]; return dataTex(N, (x, y) => [.5 + 1.6 * (at(x + 1, y) - at(x - 1, y)), .5 + 1.6 * (at(x, y + 1) - at(x, y - 1)), clamp(at(x, y) / 2), 1]); })();

const SKYGL = `
uniform vec3 sunD;uniform sampler2D fT;uniform float t;uniform float sunA;
vec3 skyC(vec3 d,float cl){
 float h=max(d.y,0.);float s=max(dot(d,sunD),0.);float az=max(dot(normalize(d.xz+1e-4),normalize(sunD.xz)),0.);
 vec3 c=mix(vec3(.52,.61,.74),vec3(.56,.69,.84),smoothstep(.0,.07,h));c=mix(c,vec3(.25,.53,.80),smoothstep(.05,.42,h));c=mix(c,vec3(.10,.34,.68),smoothstep(.35,1.,h));
 float warm=sunA*(pow(az,5.)*(1.-smoothstep(.05,.55,h))*.85+pow(s,5.)*.5);
 c=mix(c,vec3(.91,.82,.69),clamp(warm,0.,.92));
 if(cl>0.){vec2 p=d.xz/(h+.16);vec2 w=texture2D(fT,p*.05).ga-.5;
  vec2 q=mat2(.82,.57,-.57,.82)*p+w*.5;float a=texture2D(fT,vec2(q.x*.045,q.y*.24)+t*.0006).g,b=texture2D(fT,vec2(q.x*.11,q.y*.42)+.37).a,e=texture2D(fT,p*.035+.11).g;
  float k=smoothstep(.50,.92,a*.62+b*.30+e*.30)*smoothstep(.0,.10,h)*.85;
  float low=smoothstep(.48,.78,texture2D(fT,vec2(dot(d.xz,vec2(.6,.8))*.5,h*1.5+dot(d.xz,vec2(.8,-.6))*.15)).g)*smoothstep(.0,.06,h)*(1.-smoothstep(.16,.4,h))*.5;
  c=mix(c,mix(vec3(.80,.85,.93),vec3(.98,.90,.80),clamp(warm*1.4+.12,0.,1.)),max(k,low));}
 c+=sunA*(vec3(1.,.93,.78)*pow(s,70.)*.5+vec3(1.)*smoothstep(.9965,.9985,s)*1.);
 return c;}
vec3 hazeC(vec3 d){float s=max(dot(normalize(d.xz+1e-4),normalize(sunD.xz)),0.);return mix(vec3(.47,.56,.69),vec3(.80,.72,.62),sunA*pow(s,4.)*.85);}`;
const seaW = { t: { value: 0 }, fT: { value: FOAMT }, nT: { value: NORT }, sunD: { value: V(.3, .3, -1).normalize() }, sunA: { value: 1 }, H: { value: H0 }, eye: { value: V() }, far: { value: 1 }, mist: { value: 0 } };
const sky2 = new T3.Mesh(new T3.SphereGeometry(5000, 32, 24), new T3.ShaderMaterial({ side: T3.BackSide, depthWrite: false, uniforms: seaW, vertexShader: 'varying vec3 d;void main(){d=position;gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.);}', fragmentShader: 'varying vec3 d;' + SKYGL + 'void main(){vec3 e=normalize(d);vec3 c=skyC(e,1.);c=mix(hazeC(e),c,smoothstep(-.02,.13,e.y));gl_FragColor=vec4(c,1.);}' }));
sky2.renderOrder = -20; sky2.frustumCulled = false; scene.add(sky2);

class Giant {
  constructor() {
    this.z = 0; this.t = 0; this.grow = 1; this.turnx = 0;
    const QS = [], KS = []; let q = -4200; while (q < 3000) { QS.push(q); const a = q < -90 ? -90 - q : q > 230 ? q - 230 : 0; q += Math.min(320, 3.2 + a * .085); }
    for (const x of [-4300, -2600, -1600, -1000, -640, -430, -320]) KS.push([0, x]); for (let i = 0; i <= 26; i++) KS.push([i / 26 * TIPK, null]); for (let i = 1; i <= 46; i++) KS.push([TIPK + i / 46 * (NK - 1 - TIPK), null]); for (const x of [220, 245, 275, 305, 335, 365, 400, 440, 490, 560, 660, 800, 1000, 1400, 2200, 4300]) KS.push([16, x]);
    this.QS = QS; this.KS = KS; const n = KS.length, m = QS.length, g = this.g = new T3.BufferGeometry(); this.P = new Float32Array(n * m * 3); this.A = new Float32Array(n * m * 4);
    g.setAttribute('position', new T3.BufferAttribute(this.P, 3)); g.setAttribute('kaq', new T3.BufferAttribute(this.A, 4)); const ix = []; for (let j = 0; j < m - 1; j++) for (let i = 0; i < n - 1; i++) { const a = j * n + i, b = a + n; ix.push(a, b, a + 1, a + 1, b, b + 1); } g.setIndex(ix);
    this.sects = QS.map((v) => sect(v)); this.triangles = ix.length / 3;
    this.mesh = new T3.Mesh(g, new T3.ShaderMaterial({ side: T3.DoubleSide, uniforms: seaW,
      vertexShader: 'attribute vec4 kaq;varying vec3 w,n;varying vec4 q;void main(){w=position;n=normal;q=kaq;gl_Position=projectionMatrix*viewMatrix*vec4(position,1.);}',
      fragmentShader: `varying vec3 w,n;varying vec4 q;uniform sampler2D nT;uniform float H,mist;` + SKYGL + `
float net(vec2 p,float a,float sc){vec4 f=texture2D(fT,p*sc);float e=f.r+(f.b-.35)*.10;float th=a*(.42+.72*f.g);float w=.045+fwidth(f.r)*.8;return smoothstep(-w,w,th-e)*smoothstep(.02,.12,a);}
void main(){
 vec3 V=cameraPosition-w;float D=length(V);V/=D;vec3 N=normalize(n);if(dot(N,V)<0.)N=-N;
 float k=q.x,Q=q.z,arc=q.y,up=w.y/H;
 vec3 T1=normalize(cross(N,vec3(0.,0.,1.))+vec3(1e-4,0.,0.)),T2=cross(N,T1);
 vec2 p=vec2(arc,w.z);
 float face=step(8.,k)*smoothstep(-130.,-40.,Q)*(1.-smoothstep(190.,260.,Q)),wallish=smoothstep(.18,.55,length(N.xz))*face;
 vec2 fl=vec2(t*6.,t*1.2);float tube=face*smoothstep(-45.,10.,Q)*(1.-smoothstep(150.,200.,Q));
 // ripples: long crests lying along the wave, finer ones on top
 vec3 a=texture2D(nT,vec2(p.x+fl.x,p.y*.42+fl.y)/58.).rgb,b=texture2D(nT,vec2(p.x*.9+fl.x*1.3,p.y*.5-fl.y)/17.+.31).rgb,c0=texture2D(nT,vec2(p.x+p.y*.3,p.y*.8-p.x*.2+t*3.)/7.).rgb;
 float nf=1./(1.+D*.0035);vec2 dn=(a.rg-.5)*1.5+(b.rg-.5)*1.15*nf+(c0.rg-.5)*.8*nf*nf;float bk=1.-smoothstep(7.2,8.7,k),calm=mix(1.,.38,max(smoothstep(.5,.9,up),bk*smoothstep(.15,.5,up)));dn*=calm*mix(.62,.16,smoothstep(150.,1100.,D));
 vec3 M=normalize(N+T1*dn.x+T2*dn.y);
 float nv=max(dot(M,V),0.),fr=.02+.75*pow(1.-nv,5.);
 vec3 R=reflect(-V,M);R.y=abs(R.y)+.02;vec3 rc=skyC(normalize(R),0.);
 // body: navy in the trough, green light coming through where the wave is thin
 vec3 navy=vec3(.012,.045,.155);navy=mix(navy,vec3(.03,.13,.27),smoothstep(.1,.5,up)*.8);
 float broad=texture2D(fT,vec2(arc*.0055,w.z*.0035)).g-.5,thin=up+broad*.34+(a.b-.5)*.12;
 float lit=sunD.x>0.?clamp(dot(N,sunD),0.,1.)*(1.-bk)*step(0.,sunD.z):0.;float gl=max(smoothstep(.56,.90,thin),smoothstep(-.12,.45,thin)*smoothstep(.15,.5,lit)*.85);gl=max(gl,smoothstep(.10,.42,thin)*bk);gl*=smoothstep(.12,.42,up+.25*bk+.45*lit);
 vec3 teal=mix(vec3(.025,.34,.40),vec3(.07,.60,.50),smoothstep(.35,.95,thin+.15*bk));teal=mix(teal,vec3(.20,.70,.60),smoothstep(.86,1.02,up)*.7);
 float back=.5+.5*max(dot(-V,sunD),0.);teal*=.86+.28*back;teal*=.90+.25*a.b;
 vec3 c=mix(navy,teal,gl);c*=mix(.72+.56*a.b,.90+.22*a.b,gl);
 c=mix(c,rc,fr*mix(.85,.45,gl));
 // the sky's shine on the ripples and the sun's path
 vec3 Hh=normalize(V+sunD);float sp=pow(max(dot(M,Hh),0.),140.);float gsp=pow(max(dot(normalize(N+T1*dn.x*1.9+T2*dn.y*1.9),Hh),0.),60.);
 c+=sunA*vec3(1.,.86,.62)*(sp*1.1+gsp*.34)*(1.-.9*max(wallish,tube))*(1.-.6*gl);
 // foam: white with dark holes, torn into patches
 float pat=texture2D(fT,vec2(w.x*.0042+arc*.001,w.z*.0042)+.17).g,pat2=texture2D(fT,vec2(arc*.0075+t*.004,w.z*.0085)+.6).g;
 float open=smoothstep(.66,.86,pat)*.50;
 float fa=q.w;float am=max(open*(1.-face)*(1.-bk*.6),fa*(.16+1.12*smoothstep(.32,.74,pat2)));
 vec2 fp=vec2(arc+fl.x*.9,w.z*.72)+(a.rg-.5)*5.;
 vec2 op=mat2(.88,.47,-.47,.88)*fp*vec2(1.25,.72);
 float big=net(op,am*1.0,1./80.);big=max(big,net(op*1.3+17.,am*.55*smoothstep(.3,.6,am),1./46.)*.8);float strk=net(vec2(fp.x*1.25+w.z*.10,w.z*.15),am*.62,1./60.);big=mix(big,max(strk*.8,big*.25),tube*.9);
 float fine=net(fp*1.1,am*.80,1./46.);
 float near=1.-smoothstep(140.,760.,D);
 float f=mix(fine,big,clamp(face*1.2+smoothstep(.5,.9,am),0.,1.));f*=mix(.0,1.,near)*smoothstep(.04,.2,am);
 f=max(f,smoothstep(.9,1.25,fa)*(.82+.18*c0.b));
 vec3 wh=mix(vec3(.56,.69,.82),vec3(.93,.95,.96),clamp(dot(M,normalize(sunD+vec3(0.,1.1,0.)))*.9+.12,0.,1.));wh=mix(wh,vec3(.95,.90,.82),sunA*.45*back);wh*=.80+.36*c0.b;
 float shade=mix(1.,.70,smoothstep(.0,.35,1.-texture2D(fT,fp/30.).b)*.45);
 c=mix(c,wh*shade,f*.92);
 // milk under the foam
 c=mix(c,mix(vec3(.12,.28,.42),vec3(.25,.66,.62),gl),clamp(am*.55,0.,.45)*(1.-f)*near*smoothstep(.15,.6,am)*.5);
 vec3 hz=hazeC(-V);c=mix(c,hz,(1.-exp(-max(D-50.,0.)*.0015))*mix(1.,.72,gl));
 c=mix(c,vec3(.95,.91,.83),mist*step(4.,k)*(1.-smoothstep(10.2,11.6,k))*smoothstep(-90.,-40.,Q)*(1.-smoothstep(4.,62.,Q+30.*(texture2D(fT,p*.012+t*.01).g-.5)))*.96);
 gl_FragColor=vec4(c,1.);}` }));
    this.mesh.frustumCulled = false; scene.add(this.mesh);
  }
  // slow rise and fall of the crest along its length, and the other ridges of the swell
  crest(q) { const a = 1 - ease(-70, 120, Math.abs(q - 60) - 190); return { h: H0 * this.grow * mix(.96 + .26 * Math.sin(q * .0125 + 1.0) + .07 * Math.sin(q * .029), 1, a), x: mix(26 * Math.sin(q * .0062 + .6), 0, a) }; }
  swell(x, z) { let y = 0; for (const [c, w, h, s] of [[520, 95, 26, 1], [-480, 90, 38, 2], [900, 120, 44, 3]]) { const d = (x - c - 34 * Math.sin(z * .0042 + s)) / w; if (Math.abs(d) < 4) y += h * Math.exp(-d * d) * (.62 + .38 * Math.sin(z * .0075 + s * 2.1)); } return y + .9 * Math.sin(x * .05 + z * .021 + this.t * .8) + .6 * Math.sin(z * .06 - x * .018 - this.t); }
  amt(q, k) { const inner = k > TIPK ? 1 : 0, steep = ease(-150, -50, q) * (1 - ease(200, 260, q)); let f = 0; if (inner) f = steep * mix(.10, .66, ease(8.8, 10.8, k)) * (1 - ease(12.2, 14.6, k) * .72); f = Math.max(f, ease(1.3, .0, Math.abs(k - TIPK)) * ease(-34, 8, q) * (1 - ease(180, 230, q)) * 1.3); f = Math.max(f, ease(135, 215, q) * (1 - ease(260, 800, q) * .75) * ease(3.2, 6, k) * (1 - ease(14.5, 16, k)) * 1.25); if (!inner) f = Math.max(f, .12 * ease(4.5, 6.6, k) * (1 - ease(7, 8, k)) * steep); return f; }
  update(z, t) { this.z = z; this.t = t; const { QS, KS, P, A } = this, n = KS.length; let o = 0, e = 0;
    for (let j = 0; j < QS.length; j++) { const q = QS[j], S = this.sects[j], C = this.crest(q), Z = z + q; let arc = 0, lx = 0, ly = 0; for (let i = 0; i < n; i++) { const [k, fx] = KS[i], s = onSect(S, k); let x = C.x + s[0] * C.h, y = Math.max(0, s[1]) * C.h; if (fx !== null) { x = fx; y = 0; } y += this.swell(x, Z); if (i) arc += Math.hypot(x - lx, y - ly); else arc = x; lx = x; ly = y; P[o++] = x; P[o++] = y; P[o++] = Z; A[e++] = k; A[e++] = arc; A[e++] = q; A[e++] = this.amt(q, k); }
      // measure the arc from the trough so the foam stays put on the open face
      const end = A[e - 4 * n + 4 * 79 + 1]; for (let i = 0; i < n; i++) A[e - 4 * n + 4 * i + 1] -= end; }
    this.g.attributes.position.needsUpdate = this.g.attributes.kaq.needsUpdate = true; this.g.computeVertexNormals(); }
  // the place on the open face nearest to a point that was surfed earlier, so the wake stays where the board went
  near(z, x, y, lo = 0) { const q = z - this.z, C = this.crest(q), S = sect(q); let b = 1e9, bk = 12; for (let k = lo ? lo : y > C.h * .8 && x < C.x + 2 ? 5 : 8.6; k < 16; k += .11) { const s = onSect(S, k), d = Math.hypot(C.x + s[0] * C.h - x, s[1] * C.h - y); if (d < b) { b = d; bk = k; } } return x > C.x + 3.3 * C.h ? 16 + (x - C.x) / C.h - 3.3 : bk; }
  at(z, k) { const f = (zz, kk) => { const q = zz - this.z, C = this.crest(q), s = kk > 16 ? [3.3 + (kk - 16), 0] : onSect(sect(q), kk), x = C.x + s[0] * C.h; return V(x, Math.max(0, s[1]) * C.h + this.swell(x, zz), zz); };
    const p = f(z, k), a = f(z, k + .06).sub(f(z, k - .06)), b = f(z + 1, k).sub(f(z - 1, k)), n = b.cross(a).normalize(); if (k > TIPK ? n.x < -.2 && n.y < .3 : n.y < 0) n.negate(); return { p, n, down: a.normalize() }; }
}

// ---------- spray: soft lit clouds and drops ----------
const SOFT = paint(128, 128, (g) => { for (let i = 0; i < 22; i++) { const a = rand(i * 3) * 6.28, d = 26 * Math.sqrt(rand(i * 5)), x = 64 + Math.cos(a) * d, y = 64 + Math.sin(a) * d, r = 11 + 22 * rand(i * 7), k = g.createRadialGradient(x, y, 0, x, y, r); k.addColorStop(0, 'rgba(255,255,255,.5)'); k.addColorStop(.6, 'rgba(255,255,255,.22)'); k.addColorStop(1, 'rgba(255,255,255,0)'); g.fillStyle = k; g.fillRect(0, 0, 128, 128); } });
class Spray { constructor(max) { this.max = max; this.n = 0; const g = new T3.InstancedBufferGeometry(); g.setAttribute('position', new T3.Float32BufferAttribute([-1, -1, 0, 1, -1, 0, 1, 1, 0, -1, 1, 0], 3)); g.setIndex([0, 1, 2, 0, 2, 3]); this.a = new Float32Array(max * 4); this.b = new Float32Array(max * 4); g.setAttribute('a', new T3.InstancedBufferAttribute(this.a, 4)); g.setAttribute('b', new T3.InstancedBufferAttribute(this.b, 4)); this.g = g;
  this.mesh = new T3.Mesh(g, new T3.ShaderMaterial({ transparent: true, depthWrite: false, uniforms: { ...seaW, m: { value: SOFT } }, vertexShader: 'attribute vec4 a,b;varying vec2 u;varying vec4 c;varying vec3 d;varying float D;void main(){float s=sin(b.y),e=cos(b.y);vec2 p=mat2(e,s,-s,e)*position.xy*a.w;vec4 v=viewMatrix*vec4(a.xyz,1.);D=-v.z;v.xy+=p*vec2(1.,b.w);u=position.xy*.5+.5;c=b;d=a.xyz-cameraPosition;gl_Position=projectionMatrix*v;}', fragmentShader: 'varying vec2 u;varying vec4 c;varying vec3 d;varying float D;uniform sampler2D m;' + SKYGL + 'void main(){vec4 x=texture2D(m,u);float al=x.a*c.x*smoothstep(1.5,7.,D);if(al<.004)discard;vec3 e=normalize(d);float s=max(dot(e,sunD),0.);vec3 w=mix(vec3(.72,.78,.86),vec3(.97,.92,.84),clamp(.35+.5*u.y+.5*s*sunA,0.,1.));w=mix(w,hazeC(e),1.-exp(-max(D-60.,0.)*.0008));gl_FragColor=vec4(w,al);}' })); this.mesh.frustumCulled = false; this.mesh.renderOrder = 6; scene.add(this.mesh); }
  add(x, y, z, s, al, rot = 0, tall = 1) { if (this.n >= this.max) return; const i = this.n++ * 4; this.a[i] = x; this.a[i + 1] = y; this.a[i + 2] = z; this.a[i + 3] = s; this.b[i] = al; this.b[i + 1] = rot; this.b[i + 2] = 0; this.b[i + 3] = tall; }
  done() { this.g.instanceCount = this.n; this.g.attributes.a.needsUpdate = this.g.attributes.b.needsUpdate = true; } }

// ---------- the board's wake: a thick torn ribbon of foam lying on the water ----------
class Wake { constructor(max = 150) { this.max = max; this.C = 5; const g = this.g = new T3.BufferGeometry(), n = max * this.C; this.p = new Float32Array(n * 3); this.u = new Float32Array(n * 4); g.setAttribute('position', new T3.BufferAttribute(this.p, 3)); g.setAttribute('uu', new T3.BufferAttribute(this.u, 4)); const ix = []; for (let j = 0; j < max - 1; j++) for (let i = 0; i < this.C - 1; i++) { const a = j * this.C + i, b = a + this.C; ix.push(a, b, a + 1, a + 1, b, b + 1); } g.setIndex(ix);
  this.mesh = new T3.Mesh(g, new T3.ShaderMaterial({ side: T3.DoubleSide, transparent: true, depthWrite: false, polygonOffset: true, polygonOffsetFactor: -3, polygonOffsetUnits: -3, uniforms: seaW, vertexShader: 'attribute vec4 uu;varying vec4 q;varying vec3 w;void main(){q=uu;w=position;gl_Position=projectionMatrix*viewMatrix*vec4(position,1.);}', fragmentShader: 'varying vec4 q;varying vec3 w;' + SKYGL + `void main(){float s=abs(q.y),ag=q.z;vec4 g3=texture2D(fT,vec2(q.x*.37,q.y*q.w*.4)+.13);vec4 f=texture2D(fT,vec2(q.x*.030,q.y*q.w*.045)),g=texture2D(fT,vec2(q.x*.085,q.y*q.w*.11)+.3);
 float edge=1.05-s-.62*g.a-.5*f.g*(.4+ag)-.34*(g3.a-.4);float solid=smoothstep(.0,.16,edge+.12);float hole=smoothstep(-.02,.12,(1.-g.r)-(.30+.5*ag)+.5*(f.g-.5)+.10*(1.-s));
 float a=solid*mix(1.,hole,smoothstep(.0,.12,ag+.12*s))*(1.-smoothstep(.72,1.,ag));vec4 g2=texture2D(fT,vec2(q.x*.19,q.y*q.w*.2)+.7);vec3 c=mix(vec3(.47,.55,.66),vec3(.97,.95,.90),clamp(.05+.8*g.a+.55*(1.-g2.r)*(.6+.4*g2.g)+.15*(1.-s)-.34*(g3.g-.35)-.25*smoothstep(.1,.5,g3.b)*(1.-g3.a),0.,1.));a*=mix(1.,smoothstep(.0,.14,(1.-g2.r)-.22-.2*ag+.35*g.g),.75);gl_FragColor=vec4(c,a*.97);}` })); this.mesh.frustumCulled = false; this.mesh.renderOrder = 3; scene.add(this.mesh); }
  // rows newest first: { p, n, side, d (studs along), age 0..1, w }
  draw(rows, lift) { const n = Math.min(rows.length, this.max); for (let j = 0; j < n; j++) { const r = rows[j]; for (let i = 0; i < this.C; i++) { const s = i / (this.C - 1) * 2 - 1, o = (j * this.C + i) * 3, e = (j * this.C + i) * 4, h = .12 + .5 * (1 - s * s) * (1 - r.age); this.p[o] = r.p.x + r.side.x * s * r.w + r.n.x * h; this.p[o + 1] = r.p.y + r.side.y * s * r.w + r.n.y * h; this.p[o + 2] = r.p.z + r.side.z * s * r.w + r.n.z * h; this.u[e] = r.d; this.u[e + 1] = s; this.u[e + 2] = r.age; this.u[e + 3] = r.w; } } this.mesh.visible = n > 1; this.g.setDrawRange(0, Math.max(0, n - 1) * (this.C - 1) * 6); this.g.attributes.position.needsUpdate = this.g.attributes.uu.needsUpdate = true; } }
