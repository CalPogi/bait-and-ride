// The "?" moment: the fish breaks out of the wave inside a ball of sea water. It fights in there: three kicks, each bigger, each one turning the light to the next rarity.
// Then the ball pulls everything in, holds its breath, and bursts. The world stays where it is and only goes dark.
const KICKS = [.17, .42, .62], HOLD = .78;
const BOIL = (() => {
  const K = WAVEKIT, src = K.sky2.material.fragmentShader, SKYGL = src.slice(src.indexOf('uniform vec3 sunD'), src.indexOf('void main'));
  const U = { ...K.seaW, u: { value: 0 }, bt: { value: 0 }, glow: { value: new T3.Color() }, gl: { value: 0 }, kd: { value: [V(), V(), V()] }, ka: { value: [0, 0, 0] }, fish: { value: new T3.Vector4() }, tall: { value: 1 } };
  const ball = new T3.Mesh(new T3.SphereGeometry(1, 120, 80), new T3.ShaderMaterial({ uniforms: U,
    vertexShader: `uniform float bt,u,tall;uniform vec3 kd[3];uniform float ka[3];varying vec3 w,o,sn;varying vec2 sp;
vec3 wob(vec3 p){vec3 q=p;float a=.085*sin(p.y*2.3+bt*6.)+.06*sin(p.x*2.9-bt*7.3+p.z*1.6)+.03*sin(p.z*4.6+bt*9.+p.y*3.)+.008*sin(p.x*11.+p.y*9.-bt*12.);q*=1.+a;
 for(int i=0;i<3;i++){float d=dot(p,kd[i]);q+=kd[i]*ka[i]*pow(max(d,0.),5.)*1.25;q-=p*ka[i]*.16*(1.-max(d,0.));}
 q.y*=tall;q.xz/=sqrt(tall);return q;}
void main(){o=position;vec3 p=wob(position);vec4 g=modelMatrix*vec4(p,1.);w=g.xyz;sn=normalize(mat3(modelMatrix)*p);sp=(viewMatrix*modelMatrix*vec4(p,0.)).xy/length(modelMatrix[0].xyz);gl_Position=projectionMatrix*viewMatrix*g;}`,
    fragmentShader: 'varying vec3 w,o,sn;varying vec2 sp;uniform sampler2D nT;uniform float bt,u,gl;uniform vec3 glow;uniform vec4 fish;' + SKYGL + `
void main(){vec3 E=normalize(cameraPosition-w),N=normalize(cross(dFdx(w),dFdy(w)));if(dot(N,E)<0.)N=-N;N=normalize(N+sn*.9);
 float an=atan(o.z,o.x)/6.2832;vec2 p=vec2(an*3.,o.y*.9);
 vec3 r1=texture2D(nT,p*.9+vec2(bt*.10,bt*.16)).rgb,r2=texture2D(nT,p*2.3-vec2(bt*.13,-bt*.1)).rgb;vec3 T=normalize(cross(N,vec3(0.,1.,.01))),B=cross(N,T);vec2 dn=(r1.rg-.5)*.8+(r2.rg-.5)*.3;vec3 M=normalize(N+T*dn.x+B*dn.y);
 float v=max(dot(M,E),0.),fr=.05+.95*pow(1.-v,3.2);
 vec3 R=reflect(-E,M);vec3 sk=skyC(normalize(vec3(R.x,abs(R.y)+.03,R.z)),0.);
 // sea water with the light shining through it
 vec3 c=mix(vec3(.02,.20,.36),vec3(.09,.66,.68),clamp(v*.9+(r1.b-.5)*.7,0.,1.));c*=.75+.5*r1.b;
 c=mix(c,glow,gl*(.25+.75*pow(v,1.4))*(.75+.5*r1.b)*.85);
 // something dark turns over in there; never clear enough to tell what
 vec2 s=sp-fish.xy;s+=(r1.rg-.5)*.45;float ca=cos(fish.z),sa=sin(fish.z);s=vec2(s.x*ca-s.y*sa,s.x*sa+s.y*ca);s.y+=.18*sin(s.x*4.+bt*9.);float bd=length(vec2(s.x/.74,s.y/mix(.36,.13,smoothstep(-.1,.7,s.x))));c=mix(c,vec3(.005,.03,.09)+glow*.06,(1.-smoothstep(.35,1.25,bd))*fish.w);
 c=mix(c,sk*1.1,fr*.9);vec3 Hh=normalize(E+sunD);c+=vec3(1.,.96,.88)*pow(max(dot(M,Hh),0.),90.)*.9;c+=glow*gl*fr*.9;
 // white water streaming round it
 vec4 f=texture2D(fT,vec2(an*2.+bt*.22+o.y*.35,o.y*.35-bt*.12)),g=texture2D(fT,vec2(an*5.+bt*.4,o.y*.9-bt*.2));float fo=smoothstep(.60,.80,f.g*.8+.35*g.a-.30*g.r+.08*abs(o.y));c=mix(c,mix(vec3(.66,.78,.88),vec3(1.),g.a)+glow*gl*.2,fo*.55);
 c=mix(c,vec3(1.),smoothstep(.9,1.,u)*.75);gl_FragColor=vec4(c,1.);}` }));
  ball.frustumCulled = false; ball.visible = false; scene.add(ball);
  // streams of water climbing into the ball
  const stream = new T3.ShaderMaterial({ side: T3.DoubleSide, transparent: true, depthWrite: false, uniforms: U, vertexShader: 'attribute vec3 uvw;varying vec3 q;void main(){q=uvw;gl_Position=projectionMatrix*viewMatrix*vec4(position,1.);}',
    fragmentShader: 'varying vec3 q;uniform sampler2D fT;uniform float bt,gl;uniform vec3 glow;void main(){float s=abs(q.y*2.-1.);vec4 f=texture2D(fT,vec2(q.x*.045-bt*.9,q.y*.22)),g=texture2D(fT,vec2(q.x*.13-bt*1.7,q.y*.5+.3));float a=smoothstep(.0,.22,(1.-s)*1.15-.55*f.g-.25*g.a+.12);vec3 c=mix(vec3(.06,.42,.52),vec3(.96,.98,1.),smoothstep(.30,.75,g.a+.45*s*f.g));c+=glow*gl*.35;gl_FragColor=vec4(c,a*q.z);}' });
  const STR = Array.from({ length: 6 }, () => new Strip(36, stream, 5));
  const glowT = paint(128, 128, (g) => { const r = g.createRadialGradient(64, 64, 0, 64, 64, 64); r.addColorStop(0, 'rgba(255,255,255,1)'); r.addColorStop(.3, 'rgba(255,255,255,.42)'); r.addColorStop(1, 'rgba(255,255,255,0)'); g.fillStyle = r; g.fillRect(0, 0, 128, 128); }), rayT = paint(512, 512, (g) => { g.translate(256, 256); for (let i = 0; i < 26; i++) { const a = rand(i * 3) * 6.28, w = .02 + .07 * rand(i * 5), l = 150 + 100 * rand(i * 7), r = g.createRadialGradient(0, 0, 20, 0, 0, l); r.addColorStop(0, 'rgba(255,255,255,.55)'); r.addColorStop(1, 'rgba(255,255,255,0)'); g.fillStyle = r; g.beginPath(); g.moveTo(0, 0); g.arc(0, 0, l, a - w, a + w); g.fill(); } });
  const sprite = (map) => { const s = new T3.Sprite(new T3.SpriteMaterial({ map, transparent: true, depthWrite: false, blending: T3.AdditiveBlending, fog: false })); s.visible = false; s.renderOrder = 4; scene.add(s); return s; }, aura = sprite(glowT), beams = sprite(rayT);
  const COL = ['#9fe9ff', '#2f7bff', '#b14dff', '#b14dff'].map((c) => new T3.Color().setStyle(c, T3.LinearSRGBColorSpace)), DIRS = [V(.55, .25, -.8), V(.75, -.15, .65), V(.62, .72, -.3)].map((d) => d.normalize());
  const punch = (u, k, n) => { const a = (u - k) * 2; return a < 0 ? 0 : Math.exp(-a * (5 - n)) * Math.min(1, a * 22) * (1 + .25 * Math.sin(a * 30)); };
  const hide = () => { ball.visible = aura.visible = beams.visible = false; STR.forEach((s) => { s.mesh.visible = false; }); };
  // u: 0..1 through the moment; at: the middle of the ball; tail(b): the way it came, b seconds ago
  function draw(u, at, tail, t) {
    const pull = ease(HOLD - .06, .95, u), amp = KICKS.map((k, i) => punch(u, k, i) * (.62 + .24 * i)), dip = KICKS.reduce((s, k) => s + .13 * ease(k - .055, k - .012, u) * (1 - ease(k - .012, k + .01, u)), 0), sz = 4.0 * (.72 + .28 * pop(u + .02, .1)) * (1 - dip) * (1 - .46 * pull) * (1 + .03 * Math.sin(u * 190) * ease(.9, 1, u));
    U.u.value = u; U.bt.value = u * 2.3 + .25 * amp[0] + .3 * amp[1] + .35 * amp[2]; U.tall.value = mix(1.28, 1, ease(0, .14, u)) * (1 + .10 * Math.sin(u * 24) * (1 - pull)); amp.forEach((a, i) => { U.ka.value[i] = a; U.kd.value[i].copy(DIRS[i]); });
    let col = COL[0].clone(); KICKS.forEach((k, i) => { if (i) col.lerp(COL[i], ease(k, k + .05, u)); }); U.glow.value.copy(col); const kick = Math.max(...amp); U.gl.value = .16 + .16 * ease(KICKS[0], KICKS[0] + .05, u) + .2 * ease(KICKS[1], KICKS[1] + .05, u) + .2 * ease(KICKS[2], KICKS[2] + .05, u) + .25 * kick + .3 * pull;
    const side = cam.position.clone().sub(at).normalize().cross(UP).normalize().negate(), k2 = (i) => [DIRS[i].dot(side), DIRS[i].y]; let fx = .12 * Math.sin(u * 19), fy = .1 * Math.sin(u * 15 + 1); KICKS.forEach((k, i) => { const w = ease(k - .05, k + .005, u) * (1 - ease(k + .03, k + .12, u)), d = k2(i); fx += .42 * w * d[0]; fy += .42 * w * d[1]; }); U.fish.value.set(fx * (1 - pull), fy * (1 - pull), u * 7 + 2.2 * (ease(.1, .2, u) + ease(.36, .45, u) + ease(.56, .66, u)), .85 * ease(0, .1, u) * (1 - ease(.9, .98, u)));
    ball.visible = true; ball.position.copy(at); ball.scale.setScalar(sz);
    aura.visible = beams.visible = true; const back = at.clone().sub(from).normalize().multiplyScalar(6).add(at); aura.position.copy(back); aura.material.color.copy(col); aura.scale.setScalar(sz * (5.2 + 3 * kick + 1.5 * pull)); aura.material.opacity = .30 + .45 * kick + .3 * pull; beams.position.copy(back); beams.material.color.copy(col); beams.scale.setScalar(sz * (8 + 5 * kick)); beams.material.rotation = u * 1.5; beams.material.opacity = .05 + .5 * kick + .55 * ease(.84, 1, u);
    // streams: up the way it came, winding in
    STR.forEach((s, n) => { const pts = [], turn = n * 1.047 + u * 9 + (n % 2) * .4, thin = 1 - .55 * pull, fade = (1 - ease(.80, .95, u)); for (let j = 0; j < 36; j++) { const v = j / 35, b = (1 - v) * .34, c = tail(b), r = (mix(1.0, 1.25, v) + .5 * Math.sin(v * 5 + n)) * (v < .8 ? mix(1.7, .9, v / .8) : .9), w = turn + v * 7; pts.push({ p: V(c.x + Math.cos(w) * r, c.y + Math.sin(w * 1.0 + .6) * r * .55 * v, c.z + Math.sin(w) * r), w: (1.0 + .7 * rand(n * 7)) * Math.sin(Math.PI * Math.pow(v, .8)) * thin + .03, a: fade * ease(0, .2, v) }); } s.set(pts, from); });
    // drops: hang, are thrown out by each kick, and are all sucked back in before the end
    const suck = 1 - .86 * ease(HOLD, .97, u) ** 1.5; for (let j = 0; j < 190; j++) { const y = 1 - 2 * rand(j * 3 + 1), w = rand(j * 7) * 6.28 + u * .8, c = Math.sqrt(1 - y * y), d = (1.25 * sz + 9 * Math.pow(rand(j * 11), 1.4) + 1.4 * u + 2.2 * kick * rand(j)) * suck; puff(at.x + Math.cos(w) * c * d, at.y + y * d * .9 - .6 * u, at.z + Math.sin(w) * c * d, .09 + .36 * Math.pow(rand(j * 5), 3), 1 + .5 * rand(j)); }
    KICKS.forEach((k, i) => { const a = (u - k) * 2; if (a <= 0) return; for (let j = 0; j < 90 + 50 * i; j++) { const r = (e) => rand(j * 4.7 + i * 91 + e), v = (7 + 24 * r(1)) * (1 + .25 * i), q = DIRS[i].clone().add(V(r(2) - .5, r(3) - .5, r(4) - .5).multiplyScalar(1.1)).normalize(), d = (sz * .95 + v * (1 - Math.exp(-a * 3.2)) / 3.2 * 1.6) * suck; puff(at.x + q.x * d, at.y + q.y * d - 1.6 * a * a, at.z + q.z * d, (.10 + .6 * r(5) ** 3) * (1 - .45 * clamp(a)), 1 + .6 * r(6)); } });
    return { kick, pull, col, sz };
  }
  return { draw, hide, KICKS };
})();
