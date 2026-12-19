// forge: painted-style mesh pieces mapped to a trim sheet. Z up, 1 unit = 1 stud.
import bpy from 'bpy';
export const D = bpy.data, C = bpy.context;
export function rng(seed){ let s = seed >>> 0 || 1; return () => { s = (s + 0x6D2B79F5) | 0; let t = Math.imul(s ^ (s >>> 15), 1 | s); t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t; return ((t ^ (t >>> 14)) >>> 0) / 4294967296; }; }
// trim sheet bands in pixels of a 1024 sheet
export const BAND = { tan:[0,128], brown:[128,256], dark:[256,384], grey:[384,512], rope:[512,576], bark:[576,704], red:[704,768], white:[768,832], cloth:[960,1024] };
export const TILE = { log0:0, log1:1, log2:2, saw0:3, saw1:4, saw2:5, brass:6, iron:7 };
const PX = 1024, DENS = 92; // sheet pixels per stud along the grain
export const add=(a,b)=>[a[0]+b[0],a[1]+b[1],a[2]+b[2]], sub=(a,b)=>[a[0]-b[0],a[1]-b[1],a[2]-b[2]], mul=(a,k)=>[a[0]*k,a[1]*k,a[2]*k];
export const cross=(a,b)=>[a[1]*b[2]-a[2]*b[1],a[2]*b[0]-a[0]*b[2],a[0]*b[1]-a[1]*b[0]], dot=(a,b)=>a[0]*b[0]+a[1]*b[1]+a[2]*b[2];
export const norm=a=>{const l=Math.hypot(...a)||1;return mul(a,1/l)};
export class Mesh {
  constructor(){ this.v=[]; this.f=[]; this.uv=[]; }
  // add one closed solid; flips it if it is inside out
  solid(v,f,uv,place=p=>p){
    v=v.map(place); let vol=0;
    for(const q of f) for(let i=1;i+1<q.length;i++) vol+=dot(v[q[0]],cross(v[q[i]],v[q[i+1]]));
    const o=this.v.length; this.v.push(...v);
    f.forEach((q,i)=>{ const a=q.map(x=>x+o), b=uv[i].slice(); if(vol<0){a.reverse();b.reverse();} this.f.push(a); this.uv.push(b); });
    return this;
  }
  open(v,f,uv,place=p=>p){ const o=this.v.length; this.v.push(...v.map(place)); f.forEach((q,i)=>{this.f.push(q.map(x=>x+o)); this.uv.push(uv[i]);}); return this; }
  async object(name, mat, sharp=38){
    const me=D.meshes.new(name), ob=D.objects.new(name,me); C.scene.collection.objects.link(ob);
    const pos=new Float32Array(this.v.length*3); this.v.forEach((p,i)=>pos.set(p,i*3));
    const sizes=Int32Array.from(this.f.map(q=>q.length)), idx=Int32Array.from(this.f.flat()), uvs=Float32Array.from(this.uv.flat(2));
    await globalThis.bulk.mesh_upload({object:name,positions:pos,face_vertices:idx,face_sizes:sizes,uvs});
    if(mat) D.objects.get(name).data.materials.append(mat);
    return D.objects.get(name);
  }
  get tris(){ return this.f.reduce((n,q)=>n+q.length-2,0); }
}
const V=(band,t)=>{const [a,b]=BAND[band], y=a+2+(b-a-4)*t; return 1-y/PX;};
const tileUV=(k,x,y)=>[(TILE[k]*128+64+x*60)/PX, 1-(832+64-y*60)/PX];
// one board along +Y from y=0, top at z=0. Chamfered, warped, chipped.
export function plank(M,{len,w,th=0.32,band='tan',seed=1,place,c=0.07,wear=1,end='saw0',step=2.6}){
  const r=rng(seed), n=Math.max(2,Math.round(len/step)), u0=r(), k1=r()*6, k2=r()*6;
  const ring=(y,s,j)=>{ const hw=w/2*s, t=th/2*s, cc=c;
    const bx=Math.sin(y*0.55+k1)*0.035*wear, bz=Math.sin(y*0.8+k2)*0.03*wear;
    const P=[[-hw,t-cc],[-hw+cc,t],[hw-cc,t],[hw,t-cc],[hw,-t+cc],[hw-cc,-t],[-hw+cc,-t],[-hw,-t+cc]];
    return P.map(([x,z],i)=>{ const nick=(j&&(i<4)&&r()<0.22*wear)?r()*0.09+0.03:0; const sx=Math.sign(x), top=i<4?1:0;
      return [x-sx*nick+bx, y+(r()-.5)*0.1*(j?1:0), z-top*nick*0.8+bz-th/2]; }); };
  const rows=[], ys=[]; const skew=(r()-.5)*0.14*wear, e0=(r()-.5)*0.16*wear, e1=(r()-.5)*0.16*wear;
  const yy=[0,c*1.2]; for(let i=1;i<n;i++) yy.push(len*i/n+(r()-.5)*0.4); yy.push(len-c*1.2,len);
  yy.forEach((y,i)=>{ const endr=i===0||i===yy.length-1; const row=ring(y,1,!endr&&i>1&&i<yy.length-2);
    if(endr) row.forEach((p,q)=>{ p[0]+= -Math.sign(p[0])*c*0.9; p[2]=-th/2+(p[2]+th/2)*0.62; });
    const half=y<len/2; row.forEach(p=>{ p[1]+= (half?e0:e1)+p[0]*skew*(half?1:-1); }); rows.push(row); ys.push(y); });
  const v=rows.flat(), f=[], uv=[]; const seg=[[0,.1],[.1,.9],[.9,1],[.62,.38],[1,.9],[.9,.1],[.1,0],[.38,.62]];
  const U=y=>u0+y*DENS/PX;
  for(let i=0;i+1<rows.length;i++) for(let k=0;k<8;k++){ const a=i*8+k,b=i*8+(k+1)%8; f.push([a,b,b+8,a+8]);
    uv.push([[U(ys[i]),V(band,seg[k][0])],[U(ys[i]),V(band,seg[k][1])],[U(ys[i+1]),V(band,seg[k][1])],[U(ys[i+1]),V(band,seg[k][0])]]); }
  const cap=(o)=>{ f.push([...Array(8).keys()].map(k=>o+k)); uv.push(rows[o/8].map(p=>tileUV(end,Math.max(-1,Math.min(1,p[0]/(w/2))),Math.max(-1,Math.min(1,(p[2]+th/2)/(w/2)))))); };
  f.push([...Array(8).keys()].reverse()); uv.push([...rows[0]].reverse().map(p=>tileUV(end,Math.max(-1,Math.min(1,p[0]/(w/2))),Math.max(-1,Math.min(1,(p[2]+th/2)/(w/2))))));
  cap((rows.length-1)*8);
  return M.solid(v,f,uv,place);
}
// tube along a path. v runs `around` times round it (ping-pong when pong)
export function tube(M,{path,r,sides=10,band='bark',around=1,pong=false,caps=null,dens=DENS,jitter=0,seed=1,place,up=[0,0,1]}){
  const R=rng(seed), n=path.length, rad=typeof r==='function'?r:()=>r, v=[], f=[], uv=[]; let L=[0], u0=R();
  for(let i=1;i<n;i++) L.push(L[i-1]+Math.hypot(...sub(path[i],path[i-1])));
  let side=null; const per=Array.from({length:sides},()=>1+(R()-.5)*jitter);
  for(let i=0;i<n;i++){ const t=norm(sub(path[Math.min(n-1,i+1)],path[Math.max(0,i-1)]));
    if(!side){ side=cross(t,Math.abs(dot(t,up))>.95?[1,0,0]:up); } side=norm(sub(side,mul(t,dot(side,t)))); const b=cross(t,side);
    for(let k=0;k<sides;k++){ const a=k/sides*Math.PI*2, q=rad(i/(n-1),i)*per[k]*(1+(R()-.5)*jitter*.5); v.push(add(path[i],add(mul(side,Math.cos(a)*q),mul(b,Math.sin(a)*q)))); } }
  const vv=x=>{ x*=around; if(pong){ x=x%2; return V(band,x>1?2-x:x);} return V(band,x-Math.floor(x-1e-6*(x>0))); };
  const span=(k)=>{ if(pong||around===1){ return [vv(k/sides), around===1&&!pong?V(band,(k+1)/sides):vv((k+1)/sides)]; } const a=k/sides*around, fl=Math.floor(a+1e-6); return [V(band,a-fl),V(band,(k+1)/sides*around-fl)]; };
  for(let i=0;i+1<n;i++) for(let k=0;k<sides;k++){ const a=i*sides+k,b=i*sides+(k+1)%sides,[v0,v1]=span(k),ua=u0+L[i]*dens/PX,ub=u0+L[i+1]*dens/PX;
    f.push([a,b,b+sides,a+sides]); uv.push([[ua,v0],[ua,v1],[ub,v1],[ub,v0]]); }
  const ks=[...Array(sides).keys()], disc=(k)=>tileUV(caps||'log0',Math.cos(k/sides*Math.PI*2),Math.sin(k/sides*Math.PI*2));
  if(caps){ f.push(ks.slice().reverse()); uv.push(ks.slice().reverse().map(disc)); const o=(n-1)*sides; f.push(ks.map(k=>o+k)); uv.push(ks.map(disc)); return M.solid(v,f,uv,place); }
  // closed ends without a picture: shrink to the axis is not needed for ropes, whose ends are buried
  f.push(ks.slice().reverse()); uv.push(ks.slice().reverse().map(()=>[u0,V(band,.5)])); const o=(n-1)*sides; f.push(ks.map(k=>o+k)); uv.push(ks.map(()=>[u0,V(band,.5)]));
  return M.solid(v,f,uv,place);
}
export function post(M,{r=0.75,h=6,seed=1,at=[0,0,0],lean=0.05,caps='log0',sides=12}){
  const q=rng(seed), lx=(q()-.5)*lean, ly=(q()-.5)*lean, zs=[0,.15,.35,.6,.82,1].map(t=>t*(h-.16)); zs.push(h);
  return tube(M,{path:zs.map(z=>[at[0]+lx*z,at[1]+ly*z,at[2]+z]),r:(t,i)=>i===zs.length-1?r*.84:r*(1.04-.06*t),sides,around:4,pong:true,caps,jitter:.09,seed:seed*7+1});
}
export function coil(M,{R=0.8,r=0.2,turns=3,at=[0,0,0],seed=1,step=14}){
  const q=rng(seed), p=[], n=turns*step; for(let i=0;i<=n;i++){ const a=i/step*Math.PI*2+q()*.01; p.push([at[0]+Math.cos(a)*(R+r*.75+Math.sin(a*1.3+seed)*.03),at[1]+Math.sin(a)*(R+r*.75),at[2]+i/step*r*1.9]); }
  return tube(M,{path:p,r,sides:8,band:'rope',around:2,dens:100,seed});
}
export function sag(M,{a,b,drop=.8,r=.17,seed=1,n=12}){ const p=[]; for(let i=0;i<=n;i++){ const t=i/n; p.push([a[0]+(b[0]-a[0])*t,a[1]+(b[1]-a[1])*t,a[2]+(b[2]-a[2])*t-drop*4*t*(1-t)]); } return tube(M,{path:p,r,sides:8,around:2,band:'rope',dens:100,seed}); }
export function paint(name,img,flat){ const m=D.materials.new(name); m.use_nodes=true; const nt=m.node_tree, b=[...nt.nodes].find(n=>n.type==='BSDF_PRINCIPLED');
  b.inputs.get('Roughness').default_value=.85; if(flat) b.inputs.get('Base Color').default_value=flat; else { const t=nt.nodes.new('ShaderNodeTexImage'); t.image=D.images.load(img); nt.links.new(t.outputs.get('Color'),b.inputs.get('Base Color')); } return m; }

// ---- nature sheet (second material)
Object.assign(BAND,{ rock:[0,384], grass:[384,576], sand:[576,704], palm:[704,832], thatch:[832,960], leaf:[960,1024] });
// ---- sea sheet (third material)
Object.assign(BAND,{ coralpink:[0,96], coralorange:[96,192], coralviolet:[192,288], bone:[288,384], crystal:[384,512], kraken:[512,640], brickwhite:[640,736], brickred:[736,832], falls:[832,960], snow:[960,1024] });
// chunky cliff block: a box cut by random planes, edges bevelled. Convex, so collision is exact.
export function rock(M,{size:[sx,sy,sz],seed=1,at=[0,0,0],rot=0,cuts=7,band='rock',bevel=.16,taper=.12,v0=0,v1=1}){
  const r=rng(seed), hs=[sx/2,sy/2,sz/2], P=[]; // half spaces n.p<=d
  for(const [n,d] of [[[1,0,taper*r()],hs[0]],[[-1,0,taper*r()],hs[0]],[[0,1,taper*r()],hs[1]],[[0,-1,taper*r()],hs[1]],[[(r()-.5)*.16,(r()-.5)*.16,1],hs[2]],[[0,0,-1],hs[2]]]) P.push([norm(n),d]);
  for(let i=0;i<cuts;i++){ const a=r()*Math.PI*2, n=norm([Math.cos(a)/sx,Math.sin(a)/sy,(r()*.9-.25)/sz]); const sup=Math.abs(n[0])*hs[0]+Math.abs(n[1])*hs[1]+Math.abs(n[2])*hs[2]; P.push([n,sup*(.74+r()*.14)]); }
  const base=P.length, B=[]; // bevel planes between neighbouring faces
  const poly=(planes)=>{ const pts=[],faces=planes.map(()=>[]); for(let i=0;i<planes.length;i++)for(let j=i+1;j<planes.length;j++)for(let k=j+1;k<planes.length;k++){ const [a,da]=planes[i],[b,db]=planes[j],[c,dc]=planes[k]; const bc=cross(b,c),det=dot(a,bc); if(Math.abs(det)<1e-5)continue; const p=mul(add(add(mul(bc,da),mul(cross(c,a),db)),mul(cross(a,b),dc)),1/det); if(planes.some(([n,d])=>dot(n,p)>d+1e-5))continue; let q=pts.findIndex(o=>Math.hypot(...sub(o,p))<1e-3); if(q<0){q=pts.length;pts.push(p);} for(const f of [i,j,k]) if(!faces[f].includes(q)) faces[f].push(q); } return [pts,faces]; };
  const [p0,f0]=poly(P);
  for(let i=0;i<base;i++)for(let j=i+1;j<base;j++){ const s=f0[i].filter(x=>f0[j].includes(x)); if(s.length<2||dot(P[i][0],P[j][0])>.93)continue; const n=norm(add(P[i][0],P[j][0])), d=Math.max(...s.map(x=>dot(n,p0[x]))); B.push([n,d-bevel*(.5+r()*.7)]); }
  const all=P.concat(B),[pts,fs]=poly(all), f=[],uv=[], ca=Math.cos(rot),sa=Math.sin(rot), u0=r();
  const K=1/Math.max(12,sz*1.5)*1; // one sheet width per 12 studs or more
  fs.forEach((q,i)=>{ if(q.length<3)return; const n=all[i][0], c=mul(q.reduce((a,x)=>add(a,pts[x]),[0,0,0]),1/q.length), e=norm(cross(n,Math.abs(n[2])>.9?[1,0,0]:[0,0,1])), g=cross(n,e);
    q.sort((a,b)=>Math.atan2(dot(sub(pts[a],c),g),dot(sub(pts[a],c),e))-Math.atan2(dot(sub(pts[b],c),g),dot(sub(pts[b],c),e)));
    const top=n[2]>.8, isB=i>=base; f.push(q); uv.push(q.map(x=>{ const p=pts[x]; const along=Math.abs(n[0])>Math.abs(n[1])?p[1]*Math.sign(n[0]):-p[0]*Math.sign(n[1]||1); let t=.5-p[2]/sz; if(top) t=.12+(p[1]/sy+.5)*.3; if(isB&&n[2]>.2) t*=.35; t=v0+(v1-v0)*Math.max(.02,Math.min(.98,t)); const uu=top?p[0]:along; return [u0+i*.13+uu*K,V(band,t)]; })); });
  return M.solid(pts,f,uv,p=>[p[0]*ca-p[1]*sa+at[0],p[0]*sa+p[1]*ca+at[1],p[2]+at[2]+sz/2]);
}
// soft grass cap that sits on a rock and droops over its rim
export function turf(M,{rx,ry,h=.5,seed=1,at=[0,0,0],drop=.7,sides=18}){
  // rounded, lumpy cap; leaves are mapped outward from the middle so the painted tips hang over the rim
  const r=rng(seed), v=[[at[0],at[1],at[2]+h*1.15]],f=[],uv=[], rows=[[.55,h*1.08,.74],[.88,h*.8,.5],[1.02,h*.25,.3],[.98,-.1,.04]], per=[...Array(sides)].map(()=>1+(r()-.5)*.22), dr=[...Array(sides)].map((_,k)=>k%2?r()*drop+.12:r()*.2);
  const tiles=Math.max(1,Math.round(Math.PI*(rx+ry)/40)), r0=r(), U=k=>r0+k/sides*tiles;
  rows.forEach(([S0,z],i)=>{ for(let k=0;k<sides;k++){ const a=k/sides*Math.PI*2+.1, s=S0*Math.pow(Math.max(Math.abs(Math.cos(a)),Math.abs(Math.sin(a))),-.22); v.push([at[0]+Math.cos(a)*rx*s*per[k],at[1]+Math.sin(a)*ry*s*per[k],at[2]+z-(i===3?dr[k]:i===2?dr[k]*.35:0)]); } });
  const id=(i,k)=>1+i*sides+(k%sides), T=(i,k)=>[U(k),V('grass',rows[i][2])];
  for(let k=0;k<sides;k++){ f.push([0,id(0,k),id(0,k+1)]); uv.push([[U(k+.5),V('grass',.96)],T(0,k),T(0,k+1)]); for(let i=0;i<3;i++){ f.push([id(i,k),id(i+1,k),id(i+1,k+1),id(i,k+1)]); uv.push([T(i,k),T(i+1,k),T(i+1,k+1),T(i,k+1)]); } }
  f.push([...Array(sides).keys()].map(k=>id(3,sides-1-k))); uv.push([...Array(sides).keys()].map(k=>[U(sides-1-k),V('grass',.04)]));
  return M.solid(v,f,uv);
}
// one curved leaf blade; lobes>0 cuts a palm-like comb into its edges
export function blade(M,{from,dir,len,w,curl=1,band='palm',n=7,lobes=0,seed=1,fold=.28,lift=.35}){
  const r=rng(seed), d=norm([dir[0],dir[1],0]), s=[-d[1],d[0],0], v=[],f=[],uv=[], P=t=>add(from,[d[0]*len*t*(1-.12*curl*t),d[1]*len*t*(1-.12*curl*t),len*(lift*t-curl*t*t*.75)]);
  const W=t=>w*Math.pow(Math.sin(Math.PI*Math.min(1,.1+t*.9)),.6);
  if(!lobes){ for(let i=0;i<=n;i++){ const t=i/n,p=P(t),q=i===n?.02:W(t)/2; v.push(add(p,add(mul(s,q),[0,0,-q*fold])),p,add(p,add(mul(s,-q),[0,0,-q*fold]))); } for(let i=0;i<n;i++) for(const k of [0,1]){ f.push([i*3+k,i*3+k+1,i*3+k+4,i*3+k+3]); uv.push([[i/n,V(band,k/2+.01)],[i/n,V(band,k/2+.49)],[(i+1)/n,V(band,k/2+.49)],[(i+1)/n,V(band,k/2+.01)]].map(([a,b])=>[.04+a*.9,b])); } }
  else for(const sg of [1,-1]) for(let i=0;i<lobes;i++){ const t0=.06+i/lobes*.94,t1=.06+(i+.98)/lobes*.94,tm=Math.min(1.06,t1+.11+.05*r()),a=P(t0),b=P(Math.min(1,t1)),q=W(t0+.02)/2*(.88+r()*.24),c=add(P(Math.min(1,tm)),add(mul(s,sg*q),[0,0,-q*(fold+r()*.25)])),c2=add(P(Math.min(1,(t0+tm)/2)),add(mul(s,sg*q*.66),[0,0,-q*.12]));
    const o=v.length; v.push(a,b,c,c2); f.push(sg>0?[o,o+1,o+2,o+3]:[o+3,o+2,o+1,o]); const k=sg>0?[.5,.5,.02,.16]:[.5,.5,.98,.84], uq=[[t0,k[0]],[t1,k[1]],[tm,k[2]],[(t0+tm)/2,k[3]]].map(([x,y])=>[.04+x*.85,V(band,y)]); uv.push(sg>0?uq:uq.reverse()); }
  return M.open(v,f,uv);
}
export function palmTree(W,G,{at,h=11,seed=1,leaves=9,lean=2.2,len=6.2}){ const r=rng(seed), a=r()*6.28,p=[]; for(let i=0;i<=9;i++){ const t=i/9; p.push([at[0]+Math.cos(a)*lean*t*t,at[1]+Math.sin(a)*lean*t*t,at[2]+h*t]); }
  tube(W,{path:p,r:(t,i)=>.62*(1-.42*t)*(i%2?1.1:.94)+(i===0?.25:0),sides:9,band:'bark',around:2,pong:true,jitter:.06,seed}); const top=add(p[9],[0,0,-.1]);
  for(let i=0;i<leaves;i++){ const b=i/leaves*6.283+r()*.35; blade(G,{from:top,dir:[Math.cos(b),Math.sin(b)],len:len*(.85+r()*.3),w:2.5,curl:.85+r()*.5,lobes:9,seed:seed*31+i,lift:.35+r()*.3}); }
  return top; }
// ---- buildings
const along=(a,b,up=[0,0,1])=>{ const y=norm(sub(b,a)), x=norm(cross(y,up)), z=cross(x,y); return p=>add(a,add(add(mul(x,p[0]),mul(y,p[1])),mul(z,p[2]))); };
// a board from a to b whose flat face looks towards `up`
export function board(M,a,b,w,o={}){ return plank(M,{len:Math.hypot(...sub(b,a)),w,place:along(a,b,o.up),...o}); }
export function box(M,{size:[x,y,z],at,tile='iron',taper=1,rot=0}){ const v=[],c=Math.cos(rot),s=Math.sin(rot); for(const k of [0,1]) for(const [i,j] of [[-1,-1],[1,-1],[1,1],[-1,1]]){ const q=k?taper:1,a=i*x/2*q,b=j*y/2*q; v.push([at[0]+a*c-b*s,at[1]+a*s+b*c,at[2]+k*z]); }
  const f=[[3,2,1,0],[4,5,6,7],[0,1,5,4],[1,2,6,5],[2,3,7,6],[3,0,4,7]]; return M.solid(v,f,f.map(()=>[[-.8,-.8],[.8,-.8],[.8,.8],[-.8,.8]].map(p=>tileUV(tile,...p)))); }
export function lantern(M,L,{at,s=1}){ const [x,y,z]=at; box(M,{size:[.9*s,.9*s,.16*s],at:[x,y,z]}); box(L,{size:[.6*s,.6*s,.85*s],at:[x,y,z+.16*s],tile:'brass'}); for(const [i,j] of [[-1,-1],[1,-1],[1,1],[-1,1]]) box(M,{size:[.1*s,.1*s,.9*s],at:[x+i*.34*s,y+j*.34*s,z+.14*s]}); box(M,{size:[1.1*s,1.1*s,.4*s],at:[x,y,z+1.01*s],taper:.3}); box(M,{size:[.2*s,.2*s,.22*s],at:[x,y,z+1.4*s]}); }
export function barrel(M,{at,r=.85,h=2.1,seed=1}){ const p=[0,.12,.35,.65,.88,1].map(t=>[at[0],at[1],at[2]+t*h]); tube(M,{path:p,r:t=>r*(.82+.2*Math.sin(Math.PI*t)),sides:12,band:'brown',around:6,pong:true,caps:'log'+seed%3,seed}); for(const t of [.2,.78]) tube(M,{path:[...Array(13).keys()].map(i=>{const a=i/12*Math.PI*2;return [at[0]+Math.cos(a)*r*.97,at[1]+Math.sin(a)*r*.97,at[2]+t*h]}),r:.09,sides:5,band:'rope',around:1,dens:100}); }
export function crate(M,{at,s=1.9,h=1.5,rot=0,seed=1}){ const c=Math.cos(rot),q=Math.sin(rot), P=(x,y,z)=>[at[0]+x*c-y*q,at[1]+x*q+y*c,at[2]+z], r=rng(seed); const k=s/2;
  for(const [a,b,n] of [[[-k,-k],[k,-k],[0,-1]],[[k,-k],[k,k],[1,0]],[[k,k],[-k,k],[0,1]],[[-k,k],[-k,-k],[-1,0]]]){ const N=sub(P(n[0],n[1],0),P(0,0,0)); for(let i=0;i<2;i++) board(M,P(a[0],a[1],h*(.27+i*.5)),P(b[0],b[1],h*(.27+i*.5)),h*.47,{up:N,th:.14,band:r()<.5?'tan':'brown',seed:seed*9+i+a[0]*3|0,c:.05}); board(M,P(a[0]*1.04,a[1]*1.04,0),P(a[0]*1.04,a[1]*1.04,h*1.04),.32,{up:N,th:.3,band:'dark',seed:seed+5,c:.05}); }
  board(M,P(-k+.1,0,h*.72),P(k-.1,0,h*.72),s*.95,{th:.12,band:'dark',seed}); }
// striped cloth awning: hangs from the wall at `z`, 1 stud stripes, scalloped front edge
export function awning(M,{x0,x1,y,z,out=3,fall=1.4,lip=.8}){ const n=Math.round(x1-x0), v=[],f=[],uv=[], cols=n*4, R=[[0,0,.0],[.5,.44,.3],[1,1,.62],[1.03,1,.98]];
  for(let i=0;i<=cols;i++){ const x=x0+(x1-x0)*i/cols, t=(i%4)/4, puff=Math.sin(Math.PI*(i%4)/4); R.forEach(([o,d,q],k)=>v.push([x,y-out*o,z-fall*d+(k===1?-.06:0)+puff*(k<3?.07:0)-(k===3?lip*(.45+.55*Math.sqrt(puff)):0)])); }
  for(let i=0;i<cols;i++) for(let k=0;k<3;k++){ const a=i*4+k; f.push([a,a+1,a+5,a+4]); const u=j=>(j/4*64+.0)/1024, V2=q=>V('cloth',.03+q*.94); uv.push([[u(i),V2(R[k][2])],[u(i),V2(R[k+1][2])],[u(i+1),V2(R[k+1][2])],[u(i+1),V2(R[k][2])]]); }
  return M.open(v,f,uv); }
export function picture(name,img,c,w,h,n=[0,-1,0]){ const M=new Mesh(), x=norm(cross([0,0,1],n)), z=[0,0,1], p=(a,b)=>add(c,add(mul(x,a*w/2),mul(z,b*h/2))); M.open([p(-1,-1),p(1,-1),p(1,1),p(-1,1)],[[0,1,2,3]],[[[0,0],[1,0],[1,1],[0,1]]]); const m=paint(name,img), t=[...m.node_tree.nodes].find(q=>q.type==='TEX_IMAGE'), b=[...m.node_tree.nodes].find(q=>q.type==='BSDF_PRINCIPLED'); m.node_tree.links.new(t.outputs.get('Alpha'),b.inputs.get('Alpha')); return M.object(name,m); }
export function shop(W,G,L,{at:[ox,oy,oz],seed=1}){ const r=rng(seed), P=(x,y,z)=>[ox+x,oy+y,oz+z], pick=a=>a[Math.floor(r()*a.length)], X=5.6,Y=4.2,E=7.4,H=12.4;
  const roofZ=x=>H-(H-E)*Math.abs(x)/6.9;
  for(const x of [-X,X]) for(const y of [-Y,Y]) post(W,{r:.46,h:E+.3,seed:20+x+y,at:P(x,y,-.2),lean:.01,sides:10});
  for(const x of [-X,X]) for(let i=0;i<7;i++) board(W,P(x,-Y+.75+i*1.12,-.1),P(x,-Y+.75+i*1.12,E),1.08,{up:[Math.sign(x),0,0],th:.26,band:pick(['brown','dark','brown','tan']),seed:seed+i+x});
  for(let i=0;i<10;i++){ const x=-X+.75+i*1.12; board(W,P(x,Y,-.1),P(x,Y,E),1.08,{up:[0,1,0],th:.26,band:pick(['brown','dark']),seed:seed+40+i}); }
  for(const s of [-1,1]) for(let i=0;i<11;i++){ const x=-X+.1+i*1.12; board(W,P(x,s*Y,E-.9),P(x,s*Y,roofZ(x)-.15),1.08,{up:[0,s,0],th:.26,band:pick(['tan','brown','brown']),seed:seed+60+i,wear:.5}); }
  for(let k=0;k<3;k++) board(W,P(-X,-Y,.45+k*.95),P(X,-Y,.45+k*.95),.92,{up:[0,-1,0],th:.26,band:['dark','brown','dark'][k],seed:seed+80+k});
  board(W,P(-X-.5,-Y-.35,3.1),P(X+.5,-Y-.35,3.1),1.7,{th:.34,band:'tan',seed:seed+90}); board(W,P(-X,-Y+.1,E-.9),P(X,-Y+.1,E-.9),.7,{up:[0,-1,0],th:.6,band:'dark',seed:seed+91});
  for(let k=0;k<2;k++) board(W,P(-X+.3,Y-.7,3.9+k*1.5),P(X-.3,Y-.7,3.9+k*1.5),1.2,{th:.2,band:'tan',seed:seed+95+k});
  for(const s of [-1,1]){ const rows=7; for(let i=0;i<rows;i++){ const t0=i/rows,t1=(i+1.28)/rows, x=s*(7.6*(1-(t0+t1)/2)), z=roofZ(x)+.28+.05*(i%2); const n=norm([s*(H-E),0,6.9]); let y=-Y-1.5; while(y<Y+1.2){ const l=Math.min(2.6+r()*2.6,Y+1.5-y+r()*.3); if(l<.6)break; board(W,P(x,y,z),P(x,y+l-.05,z),1.42,{up:norm(add(n,[s*.16,0,0])),th:.22,band:pick(['dark','brown','dark','grey']),seed:seed+200+i*13+Math.round(y*3)+s,end:'saw'+i%3}); y+=l; } }
    for(const y of [-Y-1.8,Y+1.8]) board(W,P(s*7.8,y,roofZ(7.8)+.1),P(s*-.25,y,roofZ(0)+.28),.85,{up:[0,Math.sign(y),0],th:.34,band:'tan',seed:seed+300+s}); }
  board(W,P(0,-Y-2.2,H+.5),P(0,Y+2.2,H+.5),.9,{th:.5,band:'dark',seed:seed+310});
  awning(W,{x0:ox-5,x1:ox+5,y:oy-Y-.2,z:oz+6.7,out:3.1,fall:1.5}); for(const x of [-4.9,4.9]){ tube(W,{path:[P(x,-Y-3.1,0),P(x,-Y-3.15,5.15)],r:.17,sides:8,band:'bark',around:1,caps:'log1'}); }
  board(W,P(-3.4,-Y-.5,8.9),P(3.4,-Y-.5,8.9),2.5,{up:[0,-1,0],th:.3,band:'white',seed:seed+320}); for(const z of [7.65,10.15]) board(W,P(-3.7,-Y-.62,z),P(3.7,-Y-.62,z),.4,{up:[0,-1,0],th:.42,band:'dark',seed:seed+330+z}); for(const x of [-3.55,3.55]) board(W,P(x,-Y-.64,7.5),P(x,-Y-.64,10.3),.42,{up:[0,-1,0],th:.44,band:'dark',seed:seed+340+x});
  for(const x of [-6.6,6.6]){ board(W,P(x*.86,-Y-.1,6.6),P(x*1.02,-Y-1,6.6),.3,{th:.3,band:'dark',seed:9}); lantern(W,L,{at:P(x*1.02,-Y-1,4.9),s:.95}); }
  crate(W,{at:P(-3.6,-Y-1.9,0),seed:3,rot:.12}); crate(W,{at:P(3.1,-Y-1.7,0),seed:5,rot:-.2,s:2.1}); barrel(W,{at:P(6.9,-Y-2,0),seed:2}); barrel(W,{at:P(7.3,-Y+.2,0),seed:4,h:2.4}); crate(W,{at:P(-7.2,-2,0),seed:8,rot:.5});
  for(let i=0;i<5;i++) tube(W,{path:[P(-X-.9+i*.28,-Y-1.1+i*.08,.1),P(-X-.35+i*.26,-Y-.55,3.4),P(-X+.2+i*.3,-Y-.38,6.1)],r:t=>.1*(1-.7*t),sides:5,band:i%2?'dark':'bark',around:1,seed:i}); }

// cheap flat board for big decks: bevelled top, sides and ends, no underside (about 22 triangles)
export function slat(M,a,b,w,{th=.4,band='tan',seed=1,c=.07,end='saw0',up=[0,0,1]}={}){ const r=rng(seed), pl=along(a,b,up), len=Math.hypot(...sub(b,a)), u0=r(), h=w/2, e=[(r()-.5)*.2,(r()-.5)*.2], dz=(r()-.5)*.06, v=[],f=[],uv=[], S=[[-h,-th],[-h,-c],[-h+c,0],[h-c,0],[h,-c],[h,-th]], T=[.3,.02,.1,.9,.98,.3];
  for(const [y,q] of [[e[0],0],[len+e[1],1]]) S.forEach(([x,z])=>v.push(pl([x,y+(z===0?(q?-c:c):0),z+dz]))); const U=y=>u0+y*DENS/PX;
  for(let k=0;k<5;k++){ f.push([k,k+1,k+7,k+6]); uv.push([[U(0),V(band,T[k])],[U(0),V(band,T[k+1])],[U(len),V(band,T[k+1])],[U(len),V(band,T[k])]]); }
  const cap=o=>S.map(([x,z],k)=>[o+k,tileUV(end,x/h*.95,(z+th/2)/h)]); const c0=cap(0),c1=cap(6); f.push(c0.map(q=>q[0]).reverse(),c1.map(q=>q[0])); uv.push(c0.map(q=>q[1]).reverse(),c1.map(q=>q[1]));
  // make faces point outwards: the top must face up
  const n=cross(sub(v[f[2][1]],v[f[2][0]]),sub(v[f[2][2]],v[f[2][0]])); if(dot(n,up)<0){ f.forEach(q=>q.reverse()); uv.forEach(q=>q.reverse()); } return M.open(v,f,uv); }
// fills any floor shape (list of outlines in x,y; inner ones are holes) with slats running along y
export function deck(M,outlines,z,{w=1.9,max=12,bands=['tan','brown','tan','brown','grey','tan','brown'],seed=1,gap=.08,th=.45}={}){ const r=rng(seed), xs=outlines.flat().map(p=>p[0]); const x0=Math.min(...xs),x1=Math.max(...xs);
  const hit=x=>{ const h=[]; for(const o of outlines) for(let i=0;i<o.length;i++){ const a=o[i],b=o[(i+1)%o.length]; if((a[0]<=x)!==(b[0]<=x)) h.push(a[1]+(b[1]-a[1])*(x-a[0])/(b[0]-a[0])); } return h.sort((p,q)=>p-q); };
  for(let x=x0+w/2;x<x1;x+=w){ const h=hit(x); for(let i=0;i+1<h.length;i+=2){ let y=h[i]; while(h[i+1]-y>.5){ let l=Math.min(max*(.55+r()*.45),h[i+1]-y); if(h[i+1]-y-l<1.5) l=h[i+1]-y; slat(M,[x,y+.04,z],[x,y+l-.04,z],w-gap,{th,band:bands[Math.floor(r()*bands.length)],seed:Math.floor(r()*1e6),end:'saw'+Math.floor(r()*3)}); y+=l; } } } }
// sand island: irregular mound that slopes under the water so players can walk out
export function mound(M,{r:R,h=3,seed=1,at=[0,0,0],sides=28,band='sand',deep=-12,flat=.72,stretch=[1,1]}){ const q=rng(seed), p1=q()*6,p2=q()*6, rad=a=>1+Math.sin(a*2+p1)*.09+Math.sin(a*3+p2)*.06+Math.sin(a*5+p1)*.03, rows=[[flat*.5,h],[flat,h*.96],[flat+.12,h*.6],[1,0],[1.12,-2.2],[1.34,deep]], v=[[at[0],at[1],at[2]+h]],f=[],uv=[];
  for(const [s,z] of rows) for(let k=0;k<sides;k++){ const a=k/sides*Math.PI*2; v.push([at[0]+Math.cos(a)*R*s*rad(a)*stretch[0],at[1]+Math.sin(a)*R*s*rad(a)*stretch[1],at[2]+z]); } const id=(i,k)=>1+i*sides+(k%sides);
  const C=(x)=>{ const p=v[x],a=Math.atan2(p[1]-at[1],p[0]-at[0]),d=Math.hypot(p[0]-at[0],p[1]-at[1])/R; return [a,d]; };
  for(let k=0;k<sides;k++){ const u0=k/sides*6,u1=(k+1)/sides*6; f.push([0,id(0,k),id(0,k+1)]); uv.push([[(u0+u1)/2,V(band,.95)],[u0,V(band,.6)],[u1,V(band,.6)]]); for(let i=0;i<5;i++){ f.push([id(i,k),id(i+1,k),id(i+1,k+1),id(i,k+1)]); const a=[.6,.2,.75,.35,.9,.5][i],b=[.6,.2,.75,.35,.9,.5][i+1]; uv.push([[u0,V(band,a)],[u0,V(band,b)],[u1,V(band,b)],[u1,V(band,a)]]); } }
  return M.open(v,f,uv); }
export const uvBand=V, uvTile=tileUV;

export function tuft(N,{at:[x,y,z],n=8,len=2.4,seed=1,band='leaf',lift=.6}){ const q=rng(seed); for(let i=0;i<n;i++){ const b=i/n*6.283+q()*.5; blade(N,{from:[x,y,z],dir:[Math.cos(b),Math.sin(b)],len:len*(.75+q()*.5),w:len*.42,curl:.7+q()*.6,band,seed:seed+i,lift:lift+q()*.5,n:4}); } }
// smooth round thing turned around z from a profile of [radius,height]; vband picks the sheet row, reps how often it repeats around
export function lathe(M,{profile,at=[0,0,0],sides=16,band='white',reps=2,seed=1,caps=null}){ const v=[],f=[],uv=[],n=profile.length,u0=rng(seed)(); let L=[0]; for(let i=1;i<n;i++) L.push(L[i-1]+Math.hypot(profile[i][0]-profile[i-1][0],profile[i][1]-profile[i-1][1])); const T=L[n-1]||1;
  for(const [r,h] of profile) for(let k=0;k<sides;k++){ const a=k/sides*Math.PI*2; v.push([at[0]+Math.cos(a)*r,at[1]+Math.sin(a)*r,at[2]+h]); }
  for(let i=0;i+1<n;i++) for(let k=0;k<sides;k++){ const a=i*sides+k,b=i*sides+(k+1)%sides,ua=u0+k/sides*reps,ub=u0+(k+1)/sides*reps,va=V(band,1-L[i]/T),vb=V(band,1-L[i+1]/T); f.push([a,b,b+sides,a+sides]); uv.push([[ua,va],[ub,va],[ub,vb],[ua,vb]]); }
  const ks=[...Array(sides).keys()], disc=k=>caps?tileUV(caps,Math.cos(k/sides*6.2832),Math.sin(k/sides*6.2832)):[u0+k/sides*.1,V(band,.5)]; f.push(ks.slice().reverse()); uv.push(ks.slice().reverse().map(disc)); f.push(ks.map(k=>(n-1)*sides+k)); uv.push(ks.map(disc)); return M.solid(v,f,uv); }
