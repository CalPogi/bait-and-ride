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
// what each Mythic leaves in the water. A Legendary glows gold and sheds a little gold dust
const EFFECTS = { 'phoenix-fish': 'fire', 'sakura-bream': 'petals', 'storm-swordfish': 'storm', 'sea-serpent': 'tide' };
const effect = (f) => EFFECTS[f.name] || (f.rarity === 'Legendary' ? 'gold' : '');
// the last bone of each fin, and a point near its tip: where the fire comes out
function ends(bones) {
  const index = Object.fromEntries(bones.map((b, i) => [b.name, i])), parents = new Set(bones.map((b) => b.parent)), tips = [];
  for (const b of bones) if (/^(Tail|Fin|Plume|Wing|Crown)/.test(b.name) && !parents.has(b.name)) { const a = bones[index[b.parent]].pivot; tips.push([b.name, b.pivot.map((q, i) => q + (q - a[i]) * .5)]); }
  return { index, tips };
}
const place = (M, p) => [0, 1, 2].map((e) => M[e] * p[0] + M[4 + e] * p[1] + M[8 + e] * p[2] + M[12 + e]);
// the Mythic's fire breathes: every seven seconds it swells for about two
const surge = (t) => { const a = (((t - 1.5) % 7) + 7) % 7; return smooth(0, .7, a) * (1 - smooth(1.7, 3, a)); };
const wrap = (a, b) => ((a % b) + b) % b;
const heat = (t) => { const f = surge(t); return [1.05 + .15 * f, 1 + .08 * f, .95, 1]; };
// how bright a Mythic is, from inside: the phoenix breathes, the bream's petals glow a little so their cream tips never look grey
const within = (name, t) => (name === 'phoenix-fish' ? heat(t) : name === 'sakura-bream' ? [1.13, 1.10, 1.11, 1] : undefined);
// a smooth line through a few points
const curve = (P, n) => Array.from({ length: n + 1 }, (_, k) => {
  const x = k / n * (P.length - 1), i = Math.min(P.length - 2, Math.floor(x)), q = x - i, a = P[Math.max(0, i - 1)], b = P[i], c = P[i + 1], d = P[Math.min(P.length - 1, i + 2)];
  return b.map((_, e) => .5 * (2 * b[e] + (c[e] - a[e]) * q + (2 * a[e] - 5 * b[e] + 4 * c[e] - d[e]) * q * q + (3 * b[e] - a[e] - 3 * c[e] + d[e]) * q * q * q));
});
// Fire is flat strips that face the viewer, with a noise that streams along them. kind: 0 fire strip, 1 soft glow, 2 ember,
// 3 deep water, 4 silk strip, 5 petal, 6 gold star, 7 lightning strip, 8 glint, 9 coloured glow, 10 gold mote, 11 bubble,
// 12 water strip (its crest of foam is on the + side), 13 fleck of foam. From 4 on the whole part of the seed
// picks a colour: 0 pink, 1 violet, 2 ice, 3 gold, 4 cyan
// The glow of a Legendary (gold) or a Mythic (its own colour), made from the fish's own outline: `S` is its shape at half size. First two passes blur it (go is the step
// in x or y), then the last one puts a thin bright rim round it and a soft halo behind, with a light running along both.
// In the game the rim is one more inside-out copy of the fish in Neon, and Bloom makes the halo
const GLOWS = {  // the halo far out and close to the fish, the rim, the light that runs along it, and how strong
  gold: [[1, .84, .42], [1, .94, .70], [1, .89, .52], [1, 1, .90], .74],
  'phoenix-fish': [[1, .24, .04], [1, .58, .16], [1, .70, .22], [1, .95, .66], .85],
  'sakura-bream': [[1, .36, .66], [1, .68, .85], [1, .74, .88], [1, .95, .98], .85],
  'storm-swordfish': [[.36, .26, 1], [.34, .66, 1], [.48, .84, 1], [.90, 1, 1], .85],
  'sea-serpent': [[.04, .62, .62], [.26, .95, .80], [.52, 1, .86], [.92, 1, .97], .85],
};
const glowOf = (f) => GLOWS[f.name] || (f.rarity === 'Legendary' ? GLOWS.gold : null);
const GLOW_V = 'attribute vec3 p;uniform float z;varying vec2 q;void main(){q=p.xy*.5+.5;gl_Position=vec4(p.xy,z,1.);}';
const BLUR_F = 'precision highp float;varying vec2 q;uniform sampler2D S;uniform vec2 go;void main(){float a=0.,b=0.;for(int i=-12;i<=12;i++){float x=float(i)/12.,w=exp(-x*x*3.5);a+=w*texture2D(S,q+go*x).a;b+=w;}gl_FragColor=vec4(a/b);}';
const GLOW_F = `precision highp float;varying vec2 q;uniform sampler2D S,H;uniform vec2 px;uniform float t,rim,power;uniform vec3 far,near,edge,shine;
void main(){
  float a=0.;for(int i=0;i<20;i++){float g=float(i)*.31416;a=max(a,texture2D(S,q+vec2(cos(g),sin(g))*px*rim).a);}
  vec2 c=q/px;float run=fract((c.x*.8+c.y*.6)/(rim*230.)-t*.22),lit=exp(-pow((run-.5)*7.,2.));
  float h=texture2D(H,q).a,k=pow(smoothstep(.0,.55,h),.8)*(.84+.08*sin(t*1.7)+.16*lit);
  vec3 soft=mix(far,near,smoothstep(.2,.7,h)),line=mix(edge,shine,lit);
  k*=power;vec4 o=vec4(soft*k,k);gl_FragColor=mix(o,vec4(line,1.),a);
}`;
const FIRE_V = 'attribute vec3 p;attribute vec2 a;attribute vec4 b;uniform mat4 V;varying vec2 q;varying vec4 m;void main(){q=a;m=b;gl_Position=V*vec4(p,1.);}';
const FIRE_F = `precision highp float;varying vec2 q;varying vec4 m;uniform float t;
float h(vec2 p){p=fract(p*vec2(123.34,456.21));p+=dot(p,p+45.32);return fract(p.x*p.y);}
float n(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+vec2(1,1)),f.x),f.y);}
vec3 ramp(float x){vec3 c=mix(vec3(.62,.02,.05),vec3(1.,.17,.02),smoothstep(.0,.3,x));c=mix(c,vec3(1.,.52,.05),smoothstep(.25,.55,x));c=mix(c,vec3(1.,.83,.32),smoothstep(.5,.8,x));return mix(c,vec3(1.,.97,.82),smoothstep(.8,1.1,x));}
vec3 tint(float i){return i<.5?vec3(1.,.52,.76):i<1.5?vec3(.50,.27,1.):i<2.5?vec3(.70,.86,1.):i<3.5?vec3(1.,.76,.26):vec3(.30,.93,1.);}
void light(vec2 p){
  float c=floor(m.x+.001),s=fract(m.x)*17.3;vec3 col=tint(c);
  if(m.w<4.5){
    float o=t-q.x*m.y,a=n(vec2(o*1.6+s,p.y*1.4+s)),b=n(vec2(o*3.+s,p.y*5.-s));
    if(c>1.5&&c<2.5)col=.72+.28*cos(6.283*(o*.35+p.y*.35+vec3(0.,.33,.67)+s));
    float e=(1.-abs(p.y+(a-.5)*.7*q.x))*(1.15-q.x)-.12,k=smoothstep(0.,.55,e)*(.45+.75*b)*smoothstep(0.,.08,q.x)*(1.-smoothstep(.55,1.,q.x))*m.z;
    gl_FragColor=vec4(mix(col,vec3(1.),smoothstep(.55,1.,e+b*.4)*.7)*k,k*.7);
  }else if(m.w<5.5){
    float y=p.y,w=.66*sqrt(max(0.,1.-y*y))*(1.+.28*y),d=abs(p.x)/max(w,.001),cut=smoothstep(.0,.07,1.-y-.34*(1.-smoothstep(0.,.30,abs(p.x))));
    float k=(1.-smoothstep(.88,1.,d))*cut*step(abs(y),.995)*min(1.,m.z);
    vec3 h=mix(vec3(1.,.46,.70),vec3(1.,.88,.94),smoothstep(-.9,.5,y+.25*abs(p.x)));
    gl_FragColor=vec4(mix(h,vec3(1.,.60,.78),(1.-smoothstep(.0,.07,abs(p.x)))*(1.-smoothstep(-.2,.7,y))*.6)*k,k);
  }else if(m.w<6.5){
    vec2 a=abs(p);float e=1.-pow(pow(a.x*1.12,.62)+pow(a.y,.62),1.613),k=smoothstep(0.,.05,e)*min(1.,m.z),g=pow(max(0.,1.-length(p)),2.5)*.55*m.z;
    vec3 h=mix(vec3(.93,.55,.04),mix(vec3(1.,.82,.24),vec3(1.,.99,.86),smoothstep(.16,.42,e)),smoothstep(.03,.12,e));
    gl_FragColor=vec4(mix(vec3(1.,.80,.30)*g,h,k),mix(g,1.,k));
  }else if(m.w>12.5){float d=length(p),k=(1.-smoothstep(.25,.9,d))*m.z;gl_FragColor=vec4(mix(vec3(.55,.96,1.),vec3(1.),1.-smoothstep(.0,.5,d))*k,k);}
  else if(m.w>11.5){
    float L=q.x*m.y,o=t-L,u=q.x,y=p.y,a=n(vec2(o*1.5+s,y*.9+s)),b=n(vec2(o*3.4+s+a,y*3.2-s)),d=n(vec2(o*7.+y*2.+b*1.6+s,y*5.+a*3.+s+L*1.5));
    float w=y+(a-.5)*.75*smoothstep(.05,.6,u),lip=1.-abs(w),e=lip*1.5+(b*.55+d*.35-.45)-u*u*.75;
    float body=smoothstep(.02,.50,e)*smoothstep(0.,.16,u)*(1.-smoothstep(.62,1.,u))*smoothstep(0.,.22,1.-abs(y));
    float lines=smoothstep(.50,.72,n(vec2(o*1.1+s,w*6.+a*2.+s*3.))),crest=smoothstep(.18,.62,w+(d-.5)*.5)*smoothstep(.02,.3,e)*(.55+.6*b),froth=smoothstep(.55,.80,d*.6+b*.45+u*.22)*smoothstep(.25,.8,u);
    float f=clamp(crest+froth*.8+lines*.28,0.,1.);
    vec3 h=mix(mix(vec3(.02,.34,.52),vec3(.05,.66,.80),smoothstep(-.8,.2,w)),vec3(.36,.95,.95),smoothstep(-.1,.7,w)*.8+lines*.25);
    h=mix(h,vec3(.93,1.,1.),f);float k=body*min(1.,m.z)*mix(.66,.96,f);gl_FragColor=vec4(h*k,k*mix(.80,.92,f));
  }
  else if(m.w>10.5){float d=length(p),e=smoothstep(.55,.88,d)*(1.-smoothstep(.90,1.,d)),w=1.-smoothstep(.10,.24,length(p-vec2(-.35,.38))),k=(.16*(1.-smoothstep(.92,1.,d))+.75*e+w)*m.z;gl_FragColor=vec4(mix(vec3(.45,.92,1.),vec3(1.),max(w,e*.5))*min(1.,k),min(1.,k)*.85);}
  else if(m.w>9.5){float d=length(p),k=(1.-smoothstep(.30,.52,d))*m.z,g=pow(max(0.,1.-d),2.)*.55*m.z;gl_FragColor=vec4(vec3(1.,.72+.08*m.z,.14)*min(1.,k+g),min(1.,k+g));
  }else if(m.w<7.5){float a=abs(p.y),k=m.z*(1.-smoothstep(.9,1.,q.x)*.6),g=exp(-a*a*7.)*(1.-smoothstep(.7,1.,a)),w=1.-smoothstep(.14,.26,a);gl_FragColor=vec4((mix(col,vec3(.25,.55,1.),.4)*g*.8+vec3(1.)*w)*k,min(1.,g*.6+w)*k);}
  else if(m.w<8.5){float r=length(p),e=max(0.,1.-sqrt(abs(p.x))-sqrt(abs(p.y))),k=(smoothstep(0.,.12,e)+pow(max(0.,1.-r),3.)*.5)*m.z;gl_FragColor=vec4(mix(col,vec3(1.),smoothstep(.05,.4,e))*k,k*.8);}
  else{float d=max(0.,1.-length(p)),k=d*d*m.z;gl_FragColor=vec4(mix(col,vec3(1.),d*d*d*.5)*k,k*.5);}
}
void main(){
  float v=q.y*2.-1.;
  if(m.w>3.5){light(m.w<4.5||(m.w>6.5&&m.w<7.5)||(m.w>11.5&&m.w<12.5)?vec2(q.x,v):vec2(q.x*2.-1.,v));return;}
  if(m.w<.5){
    float u=q.x,L=u*m.y,s=m.x*17.3;
    float o=t-L;
    float a=n(vec2(o*3.2+s,v*1.1+s+L*.7)),b=n(vec2(o*6.5+s,v*2.8-s+L*1.6)),c=n(vec2(o*13.+s,v*6.5+s+L*2.6));
    float w=1.-abs(v+(a-.5)*1.5*smoothstep(.1,.8,u));
    float e=w*1.35-u*.95+(a*.6+b*.5+c*.16-.70)-(1.-min(1.,m.z))*.7;
    float k=smoothstep(0.,.50,e)*smoothstep(0.,.16,u)*(1.-smoothstep(.62,1.,u))*smoothstep(0.,.45,1.-abs(v));
    // it only turns yellow where it is thick, and a weak flame is thinner and redder, not more see-through: thin yellow over blue water looks green
    gl_FragColor=vec4(ramp(e*.90*mix(.30,1.,k)*max(1.,m.z))*k,k*.94);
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
    g.attachShader(p, sh(g.FRAGMENT_SHADER, 'precision highp float;uniform sampler2D s;uniform vec4 c;uniform float f;varying vec3 N,L;varying vec2 T;void main(){if(f>1.5){gl_FragColor=texture2D(s,T)*c;return;}if(f>.5){gl_FragColor=vec4(c.rgb*c.a,c.a);return;}vec3 n=normalize(N),e=normalize(L),d=normalize(vec3(.35,-.55,.75));float l=.87+.09*n.z+.20*max(0.,dot(n,d)),h=pow(max(0.,dot(n,normalize(d+e))),40.)*.16;gl_FragColor=vec4(min(texture2D(s,T).rgb*c.rgb*l+h,1.),1.);}'));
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
    this.glow = [BLUR_F, GLOW_F].map((src) => {
      const w = g.createProgram(); g.attachShader(w, sh(g.VERTEX_SHADER, GLOW_V)); g.attachShader(w, sh(g.FRAGMENT_SHADER, src));
      g.bindAttribLocation(w, 0, 'p'); g.linkProgram(w);
      return { w, u: Object.fromEntries(['z', 'S', 'H', 'go', 'px', 't', 'rim', 'power', 'far', 'near', 'edge', 'shine'].map((n) => [n, g.getUniformLocation(w, n)])) };
    });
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
    this.tank = Object.entries(d.tank).map(([n, m]) => ({ ...this.mesh(m), glow: n.endsWith('_L'), ink: n.endsWith('i') }));
  }
  once(file, job) { return this.files[file] ||= fetch(this.url(file)).then((r) => { if (!r.ok) throw new Error(file); return job(r); }).catch((e) => { delete this.files[file]; throw e; }); }
  // makes sure these fish are ready to draw
  async need(...names) {
    await Promise.all(names.filter((n) => !this.fish[n]).map(async (n) => {
      const { file, sheet } = this.list[n];
      const [group, tex] = await Promise.all([this.once(file, (r) => r.json()), this.once(sheet, async (r) => this.texture(await r.blob()))]), m = group[n];
      if (m) this.fish[n] ||= { ...this.mesh(m), ...ends(m.bones), tex, name: n, rarity: this.list[n].rarity, kg: this.list[n].kg, seed: Object.keys(this.list).indexOf(n) * 7.3 + 1 };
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
    v.forEach((q, j) => { for (let e = 0; e < 3; e++) i[j * 12 + e] = q[e] / 30 * 32767; });
    g.bindBuffer(g.ARRAY_BUFFER, this.quad);
    g.bufferData(g.ARRAY_BUFFER, i, g.STREAM_DRAW);
    g.enable(g.BLEND); g.depthMask(color[3] === 1);
    this.draw({ b: this.quad, k: 30, uv: [0, 1], n: 6 }, move(0, 0, 0), this.wood, color, 1);
    g.disable(g.BLEND); g.depthMask(true);
  }
  drawFish(name, M, t, going, bend = 0, color) {
    const g = this.g, f = this.fish[name], bones = pose(f, t, going, bend);
    bones.forEach((m, i) => { for (let r = 0; r < 3; r++) for (let c = 0; c < 4; c++) this.rows[i * 16 + r * 4 + c] = m[c * 4 + r]; });
    g.activeTexture(g.TEXTURE1);
    g.texImage2D(g.TEXTURE_2D, 0, g.RGBA, 4, 128, 0, g.RGBA, g.FLOAT, this.rows);
    g.activeTexture(g.TEXTURE0);
    g.enable(g.CULL_FACE);  // like Roblox: only faces turned this way show, which makes the inside-out copy a dark outline
    this.draw(f, M, f.tex, color || (effect(f) === 'fire' ? [1.18, 1.07, 1, 1] : undefined));  // lit from inside by its fire, so its yellow never turns muddy in the shade
    g.disable(g.CULL_FACE);
  }
  // a picture to draw into, a part of the canvas's size
  canvas(i, part) {
    const g = this.g, w = Math.ceil(this.c.width / part), h = Math.ceil(this.c.height / part), o = (this.pads ||= [])[i] ||= { x: g.createTexture(), f: g.createFramebuffer() };
    g.bindTexture(g.TEXTURE_2D, o.x); g.bindFramebuffer(g.FRAMEBUFFER, o.f);
    if (o.w !== w || o.h !== h) {
      g.texImage2D(g.TEXTURE_2D, 0, g.RGBA, w, h, 0, g.RGBA, g.UNSIGNED_BYTE, null);
      for (const [k, q] of [[g.TEXTURE_MIN_FILTER, g.LINEAR], [g.TEXTURE_MAG_FILTER, g.LINEAR], [g.TEXTURE_WRAP_S, g.CLAMP_TO_EDGE], [g.TEXTURE_WRAP_T, g.CLAMP_TO_EDGE]]) g.texParameteri(g.TEXTURE_2D, k, q);
      g.framebufferTexture2D(g.FRAMEBUFFER, g.COLOR_ATTACHMENT0, g.TEXTURE_2D, o.x, 0); o.w = w; o.h = h;
    }
    g.viewport(0, 0, w, h); g.clear(g.COLOR_BUFFER_BIT);
    return o;
  }
  // the glow of every Legendary and Mythic in the picture, drawn before the fish. each: what drawFish needs; size: how long the fish is on the canvas, in pixels
  halo(each, t, size) {
    if (this.bare) return;
    const groups = new Map();
    for (const a of each) { const c = glowOf(this.fish[a[0]]); if (c) groups.set(c, [...(groups.get(c) || []), a]); }
    for (const [colour, some] of groups) this.aura(some, t, size, colour);
  }
  aura(each, t, size, [far, near, edge, shine, power]) {
    const g = this.g, rim = Math.max(2.2, size * .0075), wide = size * .15, at = [0, 1, 2, 3].map((r) => this.V[r] * this.at[0] + this.V[4 + r] * this.at[1] + this.V[8 + r] * this.at[2] + this.V[12 + r]);
    const S = this.canvas(0, 2);
    g.disable(g.DEPTH_TEST);
    for (const a of each) this.drawFish(...a);
    const full = (n, set) => {
      const { w, u } = this.glow[n]; g.useProgram(w); g.uniform1i(u.S, 0); g.uniform1f(u.z, n ? at[2] / at[3] : 0); set(u);
      g.bindBuffer(g.ARRAY_BUFFER, this.quad); g.bufferData(g.ARRAY_BUFFER, new Float32Array([-1, -1, 0, 1, -1, 0, 1, 1, 0, -1, -1, 0, 1, 1, 0, -1, 1, 0]), g.STREAM_DRAW);
      [1, 2, 3, 4].forEach((i) => g.disableVertexAttribArray(i)); g.vertexAttribPointer(0, 3, g.FLOAT, false, 12, 0); g.drawArrays(g.TRIANGLES, 0, 6);
      [1, 2].forEach((i) => g.enableVertexAttribArray(i));
    };
    const w = this.c.width, h = this.c.height, A = this.canvas(1, 4); g.bindTexture(g.TEXTURE_2D, S.x); full(0, (u) => g.uniform2f(u.go, wide / w, 0));
    const B = this.canvas(2, 4); g.bindTexture(g.TEXTURE_2D, A.x); full(0, (u) => g.uniform2f(u.go, 0, wide / h));
    g.bindFramebuffer(g.FRAMEBUFFER, null); g.viewport(0, 0, w, h);
    g.enable(g.DEPTH_TEST); g.enable(g.BLEND); g.depthMask(false);
    g.activeTexture(g.TEXTURE2); g.bindTexture(g.TEXTURE_2D, B.x); g.activeTexture(g.TEXTURE0); g.bindTexture(g.TEXTURE_2D, S.x);
    full(1, (u) => { g.uniform1i(u.H, 2); g.uniform2f(u.px, 1 / w, 1 / h); g.uniform1f(u.t, t); g.uniform1f(u.rim, rim); g.uniform1f(u.power, power); Object.entries({ far, near, edge, shine }).forEach(([n, q]) => g.uniform3fv(u[n], q)); });
    g.disable(g.BLEND); g.depthMask(true); g.useProgram(this.p);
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
  // a card turned by `spin` and seen from the side by `flip`, for things that tumble
  flake(out, at, s, spin, flip, strength, kind, seed = 0) {
    const z = this.eye.map((q, i) => q - this.at[i]), l = Math.hypot(z[0], z[1]) || 1, n = Math.hypot(...z), R = [-z[1] / l, z[0] / l, 0], U = [-z[0] * z[2] / l / n, -z[1] * z[2] / l / n, l / n], c = Math.cos(spin), d = Math.sin(spin), w = .3 + .7 * Math.abs(Math.cos(flip));
    for (const [p, q] of [[-1, -1], [1, -1], [1, 1], [-1, -1], [1, 1], [-1, 1]]) { const x = p * w * c - q * d, y = p * w * d + q * c; out.push(...at.map((o, i) => o + (R[i] * x + U[i] * y) * s), (p + 1) / 2, (q + 1) / 2, seed, 1, strength, kind); }
  }
  // life: how many seconds of fire the strip holds; its pattern stays with the water, not with the fin
  ribbon(out, line, wide, seed, life, strength, kind = 0) {
    const N = line.length - 1, side = [];
    for (let i = 0; i <= N; i++) {
      const a = line[Math.max(0, i - 1)], b = line[Math.min(N, i + 1)], d = b.map((q, e) => q - a[e]), v = this.eye.map((q, e) => q - line[i][e]), x = [d[1] * v[2] - d[2] * v[1], d[2] * v[0] - d[0] * v[2], d[0] * v[1] - d[1] * v[0]], l = Math.hypot(...x) || 1;
      const seen = Math.min(1, 1.6 * l / (Math.hypot(...d) * Math.hypot(...v) || 1));  // narrow where it points at the viewer, or its edge shows
      side.push(x.map((q) => q / l * seen * wide(i / N)));
    }
    const put = (i, s) => out.push(...line[i].map((q, e) => q + side[i][e] * s), i / N, (s + 1) / 2, seed, life, strength, kind);
    for (let i = 0; i < N; i++) { put(i, -1); put(i + 1, -1); put(i + 1, 1); put(i, -1); put(i + 1, 1); put(i, 1); }
  }
  // Behind the Mythic: one soft light in its own colour.
  behind(f, M, t) {
    const kind = effect(f), n = { fire: 0, petals: 0, storm: 1, tide: 4 }[kind];
    if (n === undefined) return;
    const z = this.eye.map((q, i) => q - this.at[i]), l = Math.hypot(...z), k = Math.hypot(M[0], M[1], M[2]), out = [], at = place(M, [kind === 'fire' ? -1.6 : -.6, 0, .4]).map((q, i) => q - z[i] / l * 3 * k), big = (kind === 'fire' ? 6.4 : 5) + 1.2 * surge(t);
    this.card(out, at, big * k, (.75 + .25 * surge(t)) * (kind === 'fire' ? 1 : .7), kind === 'fire' ? 1 : 9, n);
    this.burn(out, t);
  }
  // Everything a fish gives off, drawn after all the fish. where(age) and bones(age) say where it was and how it held itself
  effects(f, bones, where, t) {
    const kind = effect(f), out = [];
    if (this.bare) return;
    if (kind) this[kind === 'fire' ? 'embers' : kind](out, f, bones, where, t);
    if (f.glow) { const now = bones(0), M = where(0), k = Math.hypot(M[0], M[1], M[2]); for (const [bone, at, big, colour, power] of f.glow) this.card(out, place(M, place(now[f.index[bone]], at)), big * k, power * (.85 + .15 * Math.sin(t * 2.3)), 9, colour); }
    if (out.length) this.burn(out, t);
  }
  // soft coloured trails from the fin tips that hang in the water. sizes: half width, seconds and strength for each kind of fin.
  // back: how far from the tip to the last joint they start, for forked fins with nothing in the middle
  silk(out, f, bones, where, t, sizes, colour, back = 0) {
    const M = where(0), k = Math.hypot(M[0], M[1], M[2]), STEP = .1, past = [];
    for (let j = 0; j <= 16; j++) past.push([bones(j * STEP), where(j * STEP)]);
    for (const [name, tip] of f.tips) {
      const s = sizes[name.match(/^[A-Z][a-z]+/)[0]], i = f.index[name];
      if (!s || /b$/.test(name)) continue;
      const n = Math.round(s[1] / STEP), line = [];
      for (let j = 0; j <= n; j++) { const p = place(past[j][1], place(past[j][0][i], tip.map((q, e) => q + (f.bones[i].pivot[e] - q) * back))), a = j * STEP, o = t - a; line.push([p[0], p[1] + Math.sin(o * 2.2 + i) * .10 * a * k, p[2] + Math.sin(o * 1.7 + i * 2) * .10 * a * k]); }
      for (let e = 0; e < 26; e++) for (let j = 1; j < n; j++) line[j] = line[j].map((q, c) => q * .5 + (line[j - 1][c] + line[j + 1][c]) * .25);
      this.ribbon(out, curve(line, 24), (u) => s[0] * k * (.45 + .75 * Math.sin(Math.PI * Math.min(1, u * 1.05 + .05)) ** .8), colour + dice(i) * .9, s[1], s[2] * (1 + .2 * surge(t)), 4);
    }
    return k;
  }
  // things let go in the water, one after another. put(place, age 0..1, dice, seconds since) draws each
  shed(count, t, where, life, from, put) {
    for (let i = 0; i < count; i++) {
      const T = life[0] + dice(i) * (life[1] - life[0]), c = t / T + dice(i + 50), n = Math.floor(c), q = c - n, r = (j) => dice(n * 13.7 + i * 3.1 + j), [a, b] = from;
      put(place(where(q * T), a.map((o, e) => o + (b[e] - o) * r(e + 1))), q, r, q * T, i);
    }
  }
  // Sakura Bream: blossom petals slip off its fins and flutter down; now and then a whole swirl of them opens round it
  petals(out, f, bones, where, t) {
    const k = this.silk(out, f, bones, where, t, { Tail: [.42, 1.6, .8], Fin: [.30, 1.2, .6], Wing: [.24, .9, .5] }, 0), M = where(0), more = surge(t);
    this.shed(44, t, where, [1.8, 3.6], [[-3.4, -.6, -1.4], [.2, .6, 2.0]], (p, q, r, a, i) => {
      const at = [p[0] + .35 * k * Math.sin(a * 2.1 + i), p[1] + .35 * k * Math.cos(a * 1.7 + i * 2), p[2] + (.25 * Math.sin(a * 2.6 + i) - .32 * a) * k];
      this.flake(out, at, (.13 + .12 * r(5)) * k * Math.min(1, q * 7), r(6) * 6.3 + a * (r(7) - .5) * 3, a * 2.4 + i, Math.min(1, (1 - q) * 4), 5);
    });
    if (more > .01) for (let i = 0; i < 34; i++) {
      const a = i / 34 * 2 * Math.PI * 2 + t * 1.6, up = i / 33 * 2 - 1, wide = (1.5 + 1.5 * more) * Math.sqrt(1.15 - up * up * .7);
      this.flake(out, place(M, [-.6 + up * 3.0, Math.cos(a) * wide, .1 + Math.sin(a) * wide]), (.15 + .10 * dice(i)) * k * more, a + i, t * 2 + i, Math.min(1, more * 1.4), 5);
    }
    this.shed(16, t, where, [1, 2], [[-3, -.8, -1], [1, .8, 1.6]], (p, q, r, a) => this.card(out, [p[0], p[1], p[2] + .2 * a * k], .13 * k, Math.sin(Math.PI * q) * .9, 9, 0));
  }
  // Storm Swordfish: lightning. Forked bolts jump off its fins, arcs crawl from fin to fin, and when it surges long strikes shoot out all round.
  // In the game each bolt is a Beam between two attachments that jumps to a new crooked picture twice, then fades
  storm(out, f, bones, where, t) {
    const k = this.silk(out, f, bones, where, t, { Tail: [.30, 1.2, .6], Fin: [.24, .9, .45], Wing: [.2, .7, .4] }, 1, .6), M = where(0), more = surge(t), now = bones(0), tips = f.tips.map(([name, tip]) => place(now[f.index[name]], tip));
    const mix = (a, b, u) => a.map((o, e) => o + (b[e] - o) * u), off = (p, r, j, w) => p.map((o, e) => o + (r(j + e) - .5) * 2 * w);
    // a crooked line from a to b, with side branches; fork: how many. The white hot part is thin, and a soft light sits where it starts
    const bolt = (a, b, r, wide, power, fork) => {
      const L = Math.hypot(...a.map((o, e) => b[e] - o)), n = Math.max(4, Math.min(9, Math.round(L / .34))), line = [];
      for (let j = 0; j <= n; j++) line.push(off(mix(a, b, j / n), r, 20 + j * 3, j && j < n ? .09 * L + .06 : 0));
      const put = (l, w, p) => this.ribbon(out, l.map((q) => place(M, q)), (u) => w * k * (1.1 - .7 * u), 4, 1, p, 7);
      put(line, wide, power);
      for (let q = 0; q < fork; q++) {
        const s = 1 + Math.floor(r(90 + q) * (n - 2)), way = b.map((o, e) => (o - a[e]) / L + (r(100 + q * 3 + e) - .5) * 1.7), side = [line[s]];
        for (let j = 1; j <= 3; j++) side.push(off(line[s].map((o, e) => o + way[e] * L * .13 * j), r, 120 + q * 12 + j * 3, .07 * L));
        put(side, wide * .62, power * .9);
      }
      this.card(out, place(M, a), wide * 3.2 * k, power * .75, 9, 4);
    };
    // each strike has its own clock: gap seconds apart, `live` seconds long, and it jumps to a new shape half way
    const strike = (i, gap, live, draw) => {
      const c = t / (gap * (.8 + .4 * dice(i + 9))) + dice(i) * 7, n = Math.floor(c), a = (c - n) * gap;
      if (a < live) draw((j) => dice(n * 7.3 + i * 5.1 + j + (j > 19 && a > live / 2 ? 300 : 0)), 1 - smooth(live * .6, live, a));
    };
    for (let i = 0; i < 9 + Math.round(4 * more); i++) strike(i, .75, .30, (r, power) => {  // off a fin into the water
      const a = tips[Math.floor(r(1) * tips.length)], g = Math.atan2(a[2] - .1, a[0] + .6) + (r(3) - .5) * 1.5, L = (1.3 + 1.3 * r(2)) * (1 + .4 * more);
      bolt(a, a.map((o, e) => o + [Math.cos(g), (r(4) - .5) * .9, Math.sin(g)][e] * L), r, .15, power, 2);
    });
    for (let i = 20; i < 27; i++) strike(i, .55, .34, (r, power) => {  // from one fin to the next
      const p = tips[Math.floor(r(1) * tips.length)], near = tips.filter((q) => { const d = Math.hypot(...q.map((o, e) => o - p[e])); return d > .5 && d < 2.8; });
      if (near.length) bolt(p, near[Math.floor(r(2) * near.length)], r, .11, power, 1);
    });
    if (more > .05) for (let i = 40; i < 46; i++) strike(i, .5, .32, (r, power) => {  // the big strikes, never forward over its face
      const a = tips[Math.floor(r(1) * tips.length)], g = (.35 + 1.3 * r(3)) * Math.PI * (r(5) < .72 ? 1 : -1), L = 3 + 1.6 * r(2);
      bolt(a, a.map((o, e) => o + [Math.cos(g), (r(4) - .5) * .8, Math.sin(g)][e] * L), r, .23, power * Math.min(1, more * 1.6), 4);
    });
    this.shed(34, t, where, [.4, 1.1], [[-2.8, -.7, -1], [.8, .7, 1.8]], (p, q, r, a, i) => this.card(out, [p[0] + .3 * k * Math.sin(a * 9 + i), p[1], p[2] + .3 * k * Math.cos(a * 8 + i)], .10 * k, (1 - q) * 1.2, 9, 4));
  }
  // Sea Serpent: it pulls the sea along. Broad streams of water peel off its tail, its back and its fins and hang in the water where
  // they left it, so the wake snakes the way the body did; their crests break into foam. Every seven seconds a current swells:
  // four waves rise from behind the crest, close round the body and roll back past the tail. In the game each stream is a Trail between two attachments across a bone (FaceCamera on), with
  // one scrolling water picture whose foam is on one side; the four waves are Beams with a moving curve and the same picture. The spray and the bubbles are two particle emitters on the tail.
  tide(out, f, bones, where, t) {
    const M = where(0), k = Math.hypot(M[0], M[1], M[2]), more = surge(t), STEP = .1, past = [];
    for (let j = 0; j <= 28; j++) past.push([bones(j * STEP), where(j * STEP)]);
    // a stream starts at a place on the fish and gets wider, slower and wavier as it grows old
    const stream = (bone, at, time, wide, power, seed, roll) => {
      const i = f.index[bone], n = Math.round(time / STEP), line = [];
      for (let j = 0; j <= n; j++) {
        const a = j * STEP, o = t - a, sway = roll * a / (.6 + a) * k, p = place(past[j][1], place(past[j][0][i], at));
        line.push([p[0], p[1] + Math.sin(o * 2.0 + seed * 9) * sway * .7, p[2] + Math.sin(o * 2.2 + seed * 5) * sway + .05 * a * a * k]);
      }
      for (let e = 0; e < 16; e++) for (let j = 1; j < n; j++) line[j] = line[j].map((q, c) => q * .5 + (line[j - 1][c] + line[j + 1][c]) * .25);
      this.ribbon(out, curve(line, 40), (u) => wide * k * (.14 + 1.25 * Math.min(1, u * 1.6) ** .8 * (1 - .45 * u)) * (1 + .3 * more), seed, time, power, 12);
    };
    const at = (bone, by = [0, 0, 0]) => f.bones[f.index[bone]].pivot.map((q, e) => q + by[e]), tip = (bone) => f.tips.find(([n]) => n === bone)[1];
    stream('Spine20', at('Spine20', [-.5, 0, 0]), 2.8, 1.10, 1, .13, .60);
    stream('TailTop1', tip('TailTop1'), 2.2, .62, .9, .47, .40);
    stream('Spine15', at('Spine15', [0, 0, .1]), 2.4, .80, .45, .71, .45);
    stream('FinB1', tip('FinB1'), 2.3, .62, .85, .29, .40);
    stream('BackL2', at('BackL2', [-.6, .2, .1]), 2.1, .48, .7, .83, .35);
    stream('BackR2', at('BackR2', [-.6, -.2, .1]), 2.1, .48, .7, .59, .35);
    // the current: four broad waves rise from behind the crest, two above the back and two under the belly, and roll back past the tail
    if (more > .01) for (let i = 0; i < 4; i++) {
      const g = [1.15, 1.99, -1.05, -2.09][i] + .22 * Math.sin(t * 1.3 + i), up = i < 2, L = (up ? 9.2 : 7.6) * (.35 + .65 * more), x = up ? 2.0 : 1.2;
      const line = Array.from({ length: 9 }, (_, j) => {
        const u = j / 8, late = t - .9 * u, far = (.30 + (up ? 1.45 : 1.25) * Math.sin(Math.PI * Math.min(1, u * 1.15 + .04)) ** .8 * more) + .22 * Math.sin(late * 3.1 + i * 1.7) * u;
        return place(M, [x - L * u, Math.cos(g) * far, .05 + Math.sin(g) * far + .28 * Math.sin(late * 3.1 - u * 3)]);
      });
      this.ribbon(out, curve(line, 40), (u) => (up ? .82 : .66) * k * more * (.10 + 1.1 * Math.min(1, u * 1.9) * (1 - .35 * u)), .17 + i * .21, 2.6, .78 * more, 12);
    }
    // spray thrown off the tail and the fins, and a few bubbles, most of them tiny
    const from = [[-5.4, -.35, -.5], [-3, .35, .6]];
    this.shed(46, t, where, [.7, 1.7], from, (p, q, r, u, i) => this.flake(out, [p[0], p[1] + (r(6) - .5) * 1.1 * u * k, p[2] + ((r(7) - .35) * 1.5 * u - .45 * u * u) * k], (.03 + .07 * r(5) ** 2) * k, 0, 0, Math.min(1, q * 8) * (1 - q) ** .6, 13));
    this.shed(15, t, where, [1.5, 3], from, (p, q, r, u, i) => this.flake(out, [p[0] + .10 * k * Math.sin(u * 3 + i), p[1] + (r(6) - .5) * .5 * u * k, p[2] + (.35 * u + .18 * u * u) * k], (.05 + .20 * r(5) ** 4) * k * Math.min(1, q * 5), 0, 0, Math.min(1, (1 - q) * 4), 11));
  }
  // Legendary: fine gold dust lifts off it and hangs where it swam, and small glints open and close along its outline
  gold(out, f, bones, where, t) {
    const M = where(0), k = Math.hypot(M[0], M[1], M[2]), [a, b] = f.box, L = b[0] - a[0], s = Math.min(1.6, Math.max(.8, L / 5));
    this.shed(34, t, where, [1.6, 3.2], [[a[0], a[1] * .8, a[2] * .9], [b[0] - L * .12, b[1] * .8, b[2]]], (p, q, r, u, i) => this.flake(out, [p[0] + .10 * k * Math.sin(u * 2 + i), p[1], p[2] + (.12 * u + .10 * u * u) * k], (.05 + .07 * r(5) ** 2) * s * k, 0, 0, Math.sin(Math.PI * q) ** .7 * (.75 + .35 * Math.sin(t * 6 + i * 2)), 10, 3));
    // It glistens: gold stars open, turn a little and close again. Most sit along its outline, some on the body itself, on the side turned to the viewer
    const now = bones(0), z = this.eye.map((q, i) => q - this.at[i]), n = Math.hypot(...z), size = [0, 1, 2].map((e) => b[e] - a[e]), skin = f.bones.filter((q) => !/^(Eye|Lid|Jaw|Body)/.test(q.name));
    for (let i = 0; i < 13; i++) {
      const T = 1.3 + .8 * dice(i + 3), c = t / T + dice(i + 20) * 9, q = wrap(c, 1), d = (j) => dice(Math.floor(c) * 5.7 + i * 2.9 + j), open = Math.sin(Math.PI * Math.min(1, q / .8)) ** 1.5;
      if (open < .02) continue;
      const body = i % 3 === 0, g = (i * 5 % 13 + d(1)) / 13 * 2 * Math.PI, bone = skin[Math.floor(d(2) * skin.length)];
      let at = body ? place(M, place(now[f.index[bone.name]], bone.pivot)) : place(M, [(a[0] + b[0]) / 2 + Math.cos(g) * size[0] * .52, (d(3) - .5) * size[1] * .8, (a[2] + b[2]) / 2 + Math.sin(g) * size[2] * .56]);
      if (body) at = at.map((o, e) => o + z[e] / n * Math.max(size[1], size[2]) * .8 * k);
      this.flake(out, at, (body ? .12 : .12 + .12 * d(4)) * s * k * open, (q - .5) * .5, 0, 1, 6);
    }
  }
  // Fire that every fin leaves behind. where(age) is the fish's place that many seconds ago and bones(age) its pose then, so a
  // trail hangs in the water where the fin was and does not swing along with it. In the game each one is a Trail between two
  // attachments on the fin's last bone, with a scrolling fire picture; the sparks are one particle emitter.
  // The fire is drawn before the fish, so its fins and face always stand clear in front of it; `embers` come after.
  mythicFire(f, bones, where, t) {
    if (this.bare) return;
    const M = where(0), k = Math.hypot(M[0], M[1], M[2]), out = [], more = surge(t), STEP = .1, past = [];
    for (let j = 0; j <= 18; j++) past.push([bones(j * STEP), where(j * STEP)]);
    // The path of a place on the fish through the water, as it was then; older fire drifts, rises and smooths out. A flame is as long as the
    // way it was drawn, up to `far`, so it never piles up when the fish slows down. Gives the line, its age at the end and how full it is
    const trail = (i, at, time, far, seed) => {
      const n = Math.round(time / STEP), line = [], way = [0];
      for (let j = 0; j <= n; j++) {
        const a = j * STEP, p = place(past[j][1], place(past[j][0][i], at)), o = t - a, drift = .20 * a * k;
        line.push([p[0], p[1] + Math.sin(o * 2.6 + seed * 40) * drift, p[2] + (.10 * a + .16 * a * a) * k + Math.sin(o * 2.1 + seed * 70) * drift]);
      }
      for (let e = 0; e < 6; e++) for (let j = 1; j < n; j++) line[j] = line[j].map((q, c) => q * .5 + (line[j - 1][c] + line[j + 1][c]) * .25);
      for (let j = 1; j <= n; j++) way.push(way[j - 1] + Math.hypot(...line[j].map((q, c) => q - line[j - 1][c])));
      let end = n;
      if (way[n] > far * k) { const j = way.findIndex((w) => w > far * k); end = j - 1 + (far * k - way[j - 1]) / (way[j] - way[j - 1]); }
      const some = Array.from({ length: 13 }, (_, j) => { const x = j / 12 * end, a = Math.min(n - 1, Math.floor(x)); return line[a].map((q, c) => q + (line[a + 1][c] - q) * (x - a)); });
      return [curve(some, 34), end * STEP, Math.min(1, way[n] / (far * k))];
    };
    // it leaves the tip as a thin flame, swells behind it and thins out to a wisp
    const flame = (w) => (u) => w * k * (.13 + 1.5 * u ** .55 * (1 - u) ** .75);
    const lit = (i, at, time, far, wide, seed, power) => { const [line, life, full] = trail(i, at, time, far, seed); this.ribbon(out, line, flame(wide * (.45 + .55 * full)), seed, life, power * (.6 + .4 * full)); };
    lit(f.index.Spine4, f.bones[f.index.Spine4].pivot, 1.7, 5.5 + 1.5 * more, 1.05, .3, .85 + .15 * more);
    f.flames.forEach(([bone, at], n) => {
      const seed = dice(n * 1.7 + 3), big = /^(Tail|Plume)/.test(bone);
      lit(f.index[bone], at, big ? 1.7 : 1.2, ((big ? 3.4 : 2.2) + 1.8 * seed) * (1 + .35 * more), (big ? .56 : .40) * (.7 + .6 * dice(n + 20)) * (1 + .25 * more), seed, 1 + .14 * more);
    });
    // two great wings of light that open from its shoulders when the fire swells
    const open = more;
    if (open > .01) for (const s of [1, -1]) for (let j = 0; j < 7; j++) {
      const q = j / 6, g = 1.72 - 1.15 * q - .4 * (1 - open), L = (4.5 - 1.5 * q ** 1.3) * (.35 + .65 * open);
      const line = [0, .2, .45, .7, 1].map((u) => {
        const late = t - .45 * u, lean = .42 + .12 * Math.sin(late * 2.4) + .2 * surge(late), a = g - .6 * u * u, up = Math.sin(a) * u * L, back = -Math.cos(a) * u * L - .5 * u * u;
        return place(M, [-.1 - .35 * q + back, s * (.25 + up * Math.sin(lean)), .45 + up * Math.cos(lean)]);
      });
      this.ribbon(out, curve(line, 18), (u) => .74 * k * (.2 + Math.sin(Math.PI * Math.min(1, u * .92 + .05)) ** .8), j * .37 + s, .55, Math.min(1.1, 1.4 * more));
    }
    this.burn(out, t);
  }
  embers(out, f, bones, where, t) {
    const M = where(0), k = Math.hypot(M[0], M[1], M[2]);
    for (let i = 0; i < 46; i++) {
      const life = 1.3 + dice(i) * 1.6, c = t / life + dice(i + 50), n = Math.floor(c), q = c - n, r = (j) => dice(n * 13.7 + i * 3.1 + j), age = q * life;
      const p = place(where(age), [.2 - 4.6 * r(1), (r(2) - .5) * 1.5, (r(3) - .35) * 2.4]);
      const at = [p[0] + .25 * k * Math.sin(age * 3 + i), p[1] + .25 * k * Math.cos(age * 2.3 + i * 2), p[2] + (.7 * age + .3 * age * age) * k];
      this.card(out, at, (.07 + .11 * r(4) ** 2) * k * (1 - .5 * q), Math.min(1, q * 8) * (1 - q) * (.7 + .3 * Math.sin(t * 13 + i * 2)) * 1.3, 2);
    }
  }
}
// How large a fish is, as in the game: only its weight decides, so a heavier fish is always longer, whatever its kind. Up to a tonne, twice
// the weight is a sixth more in length; over it size grows slower, or a whale would not fit in a tank where the smallest can still be seen.
const usual = ([least, most]) => least + .4 * (most - least);  // the middle of a Normal catch
const studs = (range, kg = usual(range)) => 1.65 * Math.min(kg, 1000) ** .21 * Math.max(kg / 1000, 1) ** .085;  // only the weight decides
// how much to scale its model: its longest side follows the weight, a long thin fish runs only a little longer than a round one
function grown(f, kg) {
  const [a, b] = f.box, d = a.map((q, i) => b[i] - q), long = Math.max(...d);
  return studs(f.kg, kg) / (long ** .9 * (1.45 * Math.cbrt(d[0] * d[1] * d[2])) ** .1);
}
// the tank shows this group first; the other fish swim in groups of six at most, each a mix of plain and rare ones
const FIRST = ['hammerhead', 'clownfish', 'phoenix-fish', 'bluefin-tuna', 'moray-eel', 'octopus'];
function groups(list) {
  const rank = ['Mythic', 'Legendary', 'Epic', 'Rare', 'Uncommon', 'Common'], rest = Object.keys(list).filter((n) => !FIRST.includes(n)).sort((a, b) => rank.indexOf(list[a].rarity) - rank.indexOf(list[b].rarity)), n = Math.ceil(rest.length / 6);
  return [FIRST, ...Array.from({ length: n }, (_, i) => rest.filter((_, j) => j % n === i))];
}
// Places for a group, once its fish are loaded: name, size, height, studs a second, place on the loop. One or two fish swim at each height,
// on opposite sides; the tallest take the middle. A fish too large for the glass is made to fit
function lanes(v, names) {
  const FLOOR = 3.35, TOP = 27.25, GAP = .7;
  const all = names.map((n) => { const f = v.fish[n], [a, b] = f.box, [l, w, h] = a.map((q, i) => b[i] - q), k = grown(f), long = l * k / 2, c = Math.min(1, 11 / (l * k), 8.6 / (w * k), behindGlass(long, w * k)); return { n, f, k, h: h * k, long, half: w * k / 2, studs: studs(f.kg), c }; }).sort((a, b) => b.studs - a.studs);
  // a fish the glass holds back (a whale) also holds back the lighter ones, so none looks larger than it
  let most = Infinity;
  for (const o of all) { most = Math.min(most, o.studs * o.c); o.c = most / o.studs; for (const q of ['k', 'h', 'long', 'half']) o[q] *= o.c; }
  all.sort((a, b) => b.h - a.h);
  // when it gets full all shrink, the largest most: 0 leaves them as they are
  const high = (q) => Math.max(...q.map((o) => o.h)), press = (p) => all.map((o) => { const m = Math.min(1, 1 / (1 + p * o.studs) / o.c); return { ...o, k: o.k * m, h: o.h * m, long: o.long * m, half: o.half * m }; });
  // in `r` rows, tallest first: that row takes the middle, the next goes under it, then over it, and so on
  const N = all.length, least = Math.ceil(N / 2), stack = (list, r) => {
    const counts = Array.from({ length: r }, (_, i) => r === least ? Math.min(2, N - 2 * i) : Math.floor(N / r) + (i >= r - N % r ? 1 : 0)), out = [];
    let at = 0;
    counts.forEach((c, i) => { const row = list.slice(at, at += c); i % 2 ? out.unshift(row) : out.push(row); });
    return out;
  };
  const room = TOP - FLOOR, fits = (q) => q.reduce((s, r) => s + high(r) + GAP, 0) <= room && q.every((r) => !r[1] || apart(r));
  // the number of rows that lets the fish be largest
  let best = Infinity, pairs = stack(press(4), least);
  for (let r = least; r <= N; r++) {
    if (fits(stack(press(0), r))) { pairs = stack(press(0), r); break; }
    let lo = 0, hi = Math.min(best, 4);
    if (!fits(stack(press(hi), r))) continue;
    for (let i = 0; i < 14; i++) { const mid = (lo + hi) / 2; if (fits(stack(press(mid), r))) hi = mid; else lo = mid; }
    best = hi; pairs = stack(press(hi), r);
  }
  const spare = (room - pairs.reduce((s, q) => s + high(q), 0)) / pairs.length;
  let z = FLOOR;
  return pairs.flatMap((q, row) => {
    const mid = z + (high(q) + spare) / 2, pace = q.reduce((s, { f, k }) => s + f.move.cruise * k / q.length, 0);
    z += high(q) + spare;
    return q.map(({ n, f, k }, i) => [n, k, mid - (f.box[0][2] + f.box[1][2]) / 2 * k, Math.min(3.6, Math.max(1, pace)), [.57, .3, 0, .42, .15, .72][row] + i / q.length]);
  });
}
// where the loop is at a share of the lap, and which way it heads there
function spotAt(share) {
  const { A, B } = LOOP, { w } = LOOP.find(share * LOOP.time), x = -A * Math.sin(w), y = B * Math.cos(w), d = Math.hypot(x, y);
  return [A * Math.cos(w), B * Math.sin(w), x / d, y / d];
}
// how large (1 = as it is) a fish may be to stay behind the glass all the way round, as an oval seen from above
function behindGlass(long, wide) {
  let least = 1;
  for (let i = 0; i < 8; i++) { const [x, y, c, s] = spotAt(i / 28); least = Math.min(least, (12.4 - .45 - Math.abs(x)) / Math.hypot(long * c, wide / 2 * s), (6.6 - .45 - Math.abs(y)) / Math.hypot(long * s, wide / 2 * c)); }
  return least;
}
// do the two fish of a pair never touch? They are opposite each other, so they always head opposite ways
function apart([a, b]) {
  for (let i = 0; i < 24; i++) { const [x, y, c, s] = spotAt(i / 24); if (Math.max((2 * Math.abs(x * c + y * s) - .4) / (a.long + b.long), (2 * Math.abs(y * c - x * s) - .4) / (a.half + b.half)) < 1) return false; }
  return true;
}
// the loop, walked once in small steps: seconds and studs so far at a speed of 1, slower round the two tight ends
const LOOP = (() => {
  const A = 7, B = 2.4, N = 720, time = [0], way = [0], pace = (w) => .62 + .38 * Math.sin(w) ** 2;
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
function drawTank(v, t, yaw, pitch, group = lanes(v, FIRST)) {
  for (const [n] of group) v.fish[n].posed = false;
  const at = [0, 0, 14], r = 75;
  v.begin([at[0] + r * Math.sin(yaw) * Math.cos(pitch), -r * Math.cos(yaw) * Math.cos(pitch), at[2] + r * Math.sin(pitch)], at, 32);
  v.g.enable(v.g.CULL_FACE);
  for (const m of v.tank) v.draw(m, move(0, 0, 0), v.wood, m.ink ? [.24, .13, .10, 1] : m.glow ? [1, .82, .45, 1] : [1, 1, 1, 1], m.glow ? 1 : 0);
  v.g.disable(v.g.CULL_FACE);
  const X = 12.4, Y = 6.6, a = 3.05, b = 27.9, s = Math.sin(yaw) > 0 ? 1 : -1;
  v.pane([-X, -Y, a], [X, -Y, a], [X, Y, a], [-X, Y, a], [.94, .87, .70, 1]);
  const blue = [.30, .74, .93];
  v.pane([-X, Y, a], [X, Y, a], [X, Y, b], [-X, Y, b], [...blue, .5]);
  v.pane([-s * X, -Y, a], [-s * X, Y, a], [-s * X, Y, b], [-s * X, -Y, b], [...blue, .4]);
  // where a fish is, how sharply it turns, and how far and fast it swims, all from the same path
  const spot = ([name, k, z, speed, from], t) => {
    const { A, B } = LOOP, { cruise } = v.fish[name].move, [gone, burst] = swim(t, .3), at = LOOP.find(speed * gone + from * LOOP.time), ph = from * 2 * Math.PI, w = at.w;
    const x = A * Math.cos(w), y = B * Math.sin(w), dir = Math.atan2(B * Math.cos(w), -A * Math.sin(w)), bend = Math.min(.3, A * B / Math.hypot(A * Math.sin(w), B * Math.cos(w)) ** 3 * k);
    const [p, q] = v.fish[name].box, ahead = (p[0] + q[0]) / 2 * k;  // its middle is on the loop, not its origin
    const M = mul(mul(mul(mul(mul(move(x, y, z + .3 * Math.sin(t * .7 + ph)), turnZ(dir)), turnY(.10 * Math.sin(t * .7 + ph + 2))), turn([-bend * .9, 0, 0], [0, 0, 0])), move(-ahead, 0, 0)), size(k));
    return { M, bend, going: [at.way / (k * cruise), at.pace * speed * burst / (k * cruise)] };
  };
  for (const lane of group) v.behind(v.fish[lane[0]], spot(lane, t).M, t);
  v.halo(group.map((lane) => { const { M, bend, going } = spot(lane, t); return [lane[0], M, t, going, bend]; }), t, v.c.height * .30);
  // a fish on fire comes last: its fire lies over the fish behind it, but never over itself
  const burning = ([name]) => effect(v.fish[name]) === 'fire', held = (lane) => (age) => { const { bend, going } = spot(lane, t - age); return pose(v.fish[lane[0]], t - age, going, bend); }, where = (lane) => (age) => spot(lane, t - age).M;
  for (const lane of [...group].sort((a, b) => burning(a) - burning(b))) {
    const { M, bend, going } = spot(lane, t);
    if (burning(lane)) v.mythicFire(v.fish[lane[0]], held(lane), where(lane), t);
    v.drawFish(lane[0], M, t, going, bend, within(lane[0], t));
  }
  for (const lane of group) v.effects(v.fish[lane[0]], held(lane), where(lane), t);
  v.pane([-X, -Y, b], [X, -Y, b], [X, Y, b], [-X, Y, b], [.8, .96, 1, .4]);
  v.pane([s * X, -Y, a], [s * X, Y, a], [s * X, Y, b], [s * X, -Y, b], [...blue, .12]);
  v.pane([-X, -Y, a], [X, -Y, a], [X, -Y, b], [-X, -Y, b], [...blue, .12]);
}
// up close: where to look and from how far. The rest are framed by their own size, Mythics with room for what trails behind
function framing(f, name, aspect) {
  const [a, b] = f.posed && f.pose || f.box, [l, w, h] = a.map((q, i) => b[i] - q), k = Math.tan(16 * RAD);
  if (f.rarity === 'Mythic') return [(a[0] + b[0]) / 2 - 1.0, 0, (a[2] + b[2]) / 2, Math.max(h, (l + ({ 'sea-serpent': 2.4, 'storm-swordfish': 2.2 }[name] || 0)) / aspect) / 2 / k * 1.3 + 2];
  const reach = { octopus: 1.2, 'moray-eel': f.posed ? 1 : .85 }[name] || 1;  // its arms swing out lower than they rest
  return [(a[0] + b[0]) / 2, 0, (a[2] + b[2]) / 2 - Math.max(0, reach - 1) * h * .3, Math.max(h, Math.max(l, w) / aspect) / 2 / k * 1.4 * reach + Math.min(l, w) / 2];
}
function drawClose(v, name, t, yaw, pitch, lean = 0) {
  v.fish[name].posed = !!v.plain;
  const [x, y, z, near] = framing(v.fish[name], name, v.c.clientWidth / v.c.clientHeight), fov = v.plain ? 12 : 32, d = near * Math.tan(16 * RAD) / Math.tan(fov / 2 * RAD);  // a picture beside the icon is taken from far away, so the head doesn't look too big
  v.begin([x + d * Math.sin(yaw) * Math.cos(pitch), y - d * Math.cos(yaw) * Math.cos(pitch), z + d * Math.sin(pitch)], [x, y, z], fov);
  if (v.plain && v.still) { const beat = v.fish[name].move, off = (q) => Math.abs(wrap(2 * Math.PI * beat.beat * swim(q, beat.glide)[0] - v.still + Math.PI, 2 * Math.PI) - Math.PI); for (t = 3; off(t) > .06 && t < 20;) t += .01; }  // the moment of the stroke that shows the tail best
  const M = lean ? turnY(-lean) : move(0, 0, 0), f = v.fish[name], { glide, cruise } = f.move, going = swim(t, glide);
  // the fish swims in place here, so the water carries what it leaves behind away instead, at the speed its fins beat for
  const where = (age) => mul(move(cruise * (swim(t - age, glide)[0] - going[0]), 0, 0), M);
  // deep water, so a Mythic's light shows; plain is for pictures on a light card
  if (!v.plain && f.rarity === 'Mythic') { const o = []; v.card(o, [x, y, z].map((q, i) => q - (v.eye[i] - v.at[i])), near * 1.5, 1, 3); v.burn(o, t); v.behind(f, M, t); }
  v.halo([[name, M, t, going]], t, (f.box[1][0] - f.box[0][0]) / d / Math.tan(fov / 2 * RAD) / 2 * v.c.height);
  const held = (age) => pose(f, t - age, swim(t - age, glide));
  if (effect(f) === 'fire') v.mythicFire(f, held, where, t);
  v.drawFish(name, M, t, going, 0, within(name, t));
  v.effects(f, held, where, t);
}
