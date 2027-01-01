// Hub buildings: shops, market, surf shack, gift hut, tiki bar, boards, posts, lighthouse, ferry and loose dressing.
import {rng,add,sub,mul,norm,cross,dot,tube,post,coil,slat,deck,lantern,board,awning,uvBand,uvTile,plank,box,BAND} from './forge.js';
import {piece} from './pieces.js';

const TAU=Math.PI*2, K=92/1024, E4=[[-1,-1],[1,-1],[1,1],[-1,1]];
const len3=a=>Math.hypot(a[0],a[1],a[2]), cl=(x,a,b)=>Math.max(a,Math.min(b,x));
const rz=(x,y,a)=>[x*Math.cos(a)-y*Math.sin(a),x*Math.sin(a)+y*Math.cos(a)];

// ---------- cheap solids ----------
const FACES=[[3,2,1,0],[4,5,6,7],[0,1,5,4],[1,2,6,5],[2,3,7,6],[3,0,4,7]];
function quv(p,q,band,u0,vr=[.06,.94]){ const [a,b,,d]=q.map(i=>p[i]), e1=len3(sub(b,a)), e2=len3(sub(d,a)), v0=uvBand(band,vr[0]), v1=uvBand(band,vr[1]);
  if(e1>=e2){ const u=e1*K; return [[u0,v0],[u0+u,v0],[u0+u,v1],[u0,v1]]; } const u=e2*K; return [[u0,v0],[u0,v1],[u0+u,v1],[u0+u,v0]]; }
// 8 corners: bottom 4 then top 4
function hexa(M,p,band='brown',seed=1,vr){ const r=rng(seed*13+5); return M.solid(p,FACES,FACES.map(q=>quv(p,q,band,r(),vr))); }
function bb(M,{at,size:[sx,sy,sz],band='brown',rot=0,seed=1,taper=1,tx=0,vr}){ const c=Math.cos(rot),s=Math.sin(rot),p=[]; for(const k of [0,1]) for(const [i,j] of E4){ const q=k?taper:1,a=i*sx/2*q+(k?tx:0),b=j*sy/2*q; p.push([at[0]+a*c-b*s,at[1]+a*s+b*c,at[2]+k*sz]); } return hexa(M,p,band,seed,vr); }
// square beam from a to b: w wide (across `up`), t thick
function beam(M,a,b,w,t,{band='dark',up=[0,0,1],seed=1}={}){ const y=norm(sub(b,a)); if(Math.abs(dot(y,up))>.97) up=[1,0,0]; const x=norm(cross(y,up)), z=cross(x,y), p=[];
  for(const e of [a,b]) for(const [i,j] of E4) p.push(add(e,add(mul(x,i*w/2),mul(z,j*t/2)))); return hexa(M,p,band,seed); }
// round log from a to b
function pole(M,{a,b,r=.5,sides=8,band='bark',caps='log0',seed=1,taper=1,jit=.05}){ return tube(M,{path:[a,b],r:t=>r*(1-(1-taper)*t),sides,band,around:2,pong:true,caps,jitter:jit,seed}); }
function rope(M,pts,r=.12,sides=5,seed=1){ return tube(M,{path:pts,r,sides,band:'rope',around:1,dens:100,seed}); }
// extruded convex polygon in the xz plane, front face at y0, thickness th backwards (+y). pts counter clockwise seen from the front
function prismY(M,{pts,y=0,th=.4,band='tan',seed=1,dir=1,place}){ const n=pts.length, v=[],f=[],uv=[], r=rng(seed), u0=r(), zs=pts.map(p=>p[1]), z0=Math.min(...zs), z1=Math.max(...zs);
  for(const k of [0,1]) for(const [x,z] of pts) v.push([x,y+k*th*dir,z]);
  const T=(x,z)=>[u0+x*K,uvBand(band,.3+.4*(z-z0)/Math.max(.01,z1-z0))];
  f.push([...Array(n).keys()]); uv.push(pts.map(([x,z])=>T(x,z))); f.push([...Array(n).keys()].map(i=>n+i).reverse()); uv.push(pts.map(([x,z])=>T(x,z)).reverse());
  for(let i=0;i<n;i++){ const j=(i+1)%n; f.push([i,j,n+j,n+i]); const a=pts[i],b=pts[j],l=Math.hypot(b[0]-a[0],b[1]-a[1])*K; uv.push([[u0,uvBand(band,.3)],[u0+l,uvBand(band,.3)],[u0+l,uvBand(band,.7)],[u0,uvBand(band,.7)]]); }
  return M.solid(v,f,uv,place); }
// rectangle with an arched top, centre x, from z0 up to z1 (spring) and zp (peak)
const arch=(cx,w,z0,zs,zp,n=7)=>{ const p=[[cx-w/2,z0],[cx+w/2,z0]]; for(let i=0;i<=n;i++){ const a=i/n*Math.PI; p.push([cx+w/2*Math.cos(a),zs+(zp-zs)*Math.sin(a)]); } return p; };
// surface of revolution from [radius,height] points. caps closes both ends into a solid
function rev(M,{profile,at=[0,0,0],sides=12,band='tan',reps=1,u0=0,caps=false,seed=1,rot=0,kx=1,ky=1,ay=false}){ const n=profile.length,v=[],f=[],uv=[],ix=[]; let L=[0]; for(let i=1;i<n;i++) L.push(L[i-1]+Math.hypot(profile[i][0]-profile[i-1][0],profile[i][1]-profile[i-1][1])); const T=L[n-1]||1;
  profile.forEach(([r,h],i)=>{ if(r<1e-4){ ix.push([v.length]); v.push(ay?[at[0],at[1]+h,at[2]]:[at[0],at[1],at[2]+h]); } else { const row=[]; for(let k=0;k<sides;k++){ const a=k/sides*TAU+rot, px=Math.cos(a)*r*kx, py=Math.sin(a)*r*ky; row.push(v.length); v.push(ay?[at[0]+px,at[1]+h,at[2]+py]:[at[0]+px,at[1]+py,at[2]+h]); } ix.push(row); } });
  const at_=(i,k)=>ix[i].length===1?ix[i][0]:ix[i][k%sides];
  for(let i=0;i+1<n;i++) for(let k=0;k<sides;k++){ const q=[at_(i,k),at_(i,k+1),at_(i+1,k+1),at_(i+1,k)], ua=u0+k/sides*reps, ub=u0+(k+1)/sides*reps, va=uvBand(band,cl(1-L[i]/T,.02,.98)), vb=uvBand(band,cl(1-L[i+1]/T,.02,.98)), u=[[ua,va],[ub,va],[ub,vb],[ua,vb]];
    const keep=q.map((x,j)=>x!==q[(j+1)%4]); f.push(q.filter((x,j)=>keep[j])); uv.push(u.filter((x,j)=>keep[j])); }
  if(caps){ for(const i of [0,n-1]){ if(ix[i].length<2) continue; const ks=ix[i].slice(); f.push(i?ks:ks.slice().reverse()); uv.push(ks.map((_,k)=>[u0+.02*Math.cos(k/sides*TAU),uvBand(band,.5)+.001*Math.sin(k/sides*TAU)])); } return M.solid(v,f,uv); }
  return M.open(v,f,uv); }
// thatch tuft: anchored at p, hangs along d (unit, mostly down), width across s; ragged end of three tips
function tuftAt(M,{p,d,s,w=1.8,l=2.8,droop=.5,seed=1,band='thatch'}){ const R=rng(seed), u0=R()*4, hw=w/2, dz=[0,0,-1];
  const at=(t,x,sag)=>add(add(add(p,mul(d,l*t)),mul(dz,droop*sag)),mul(s,x*hw));
  const v=[at(0,-.9,0),at(0,.9,0),at(.45,-1,.12),at(.45,1,.12),at(.8,-1,.45),at(-.0+.8,-.34,.5),at(.8,.34,.5),at(.8,1,.45)];
  const tips=[at(.97+R()*.12,-.67,.9+R()*.4),at(.88+R()*.12,0,.8+R()*.5),at(.97+R()*.12,.67,.9+R()*.4)]; v.push(...tips);
  const U=x=>u0+(x+hw)*K, V=t=>uvBand(band,t), X=[-.9,.9,-1,1,-1,-.34,.34,1,-.67,0,.67].map(x=>x*hw), T=[1,1,.55,.55,.2,.2,.2,.2,0,0,0];
  const uv=i=>[U(X[i]),V(T[i])];
  return M.open(v,[[0,1,3,2],[2,3,7,4],[4,5,8],[5,6,9],[6,7,10]],[[0,1,3,2].map(uv),[2,3,7,4].map(uv),[4,5,8].map(uv),[5,6,9].map(uv),[6,7,10].map(uv)]); }
const lamp=(W,L,x,y,z,s=1)=>lantern(W,L,{at:[x,y,z],s});
// open-top slat crate, rotated about z. About 240 triangles.
function crt(M,{at,sx=2.4,sy=2,h=1.6,rot=0,seed=1,band}){ const r=rng(seed), c=Math.cos(rot), s=Math.sin(rot), P=(x,y,z)=>[at[0]+x*c-y*s,at[1]+x*s+y*c,at[2]+z], hx=sx/2, hy=sy/2;
  for(const [x0,y0,x1,y1] of [[-1,-1,1,-1],[1,-1,1,1],[1,1,-1,1],[-1,1,-1,-1]]){ const a=[x0*hx,y0*hy], b=[x1*hx,y1*hy], d=norm([b[0]-a[0],b[1]-a[1],0]), o=P(d[1],-d[0],0), up=[o[0]-at[0],o[1]-at[1],0];
    for(let i=0;i<2;i++){ const z=h*(.27+.5*i); slat(M,P(a[0]+d[0]*.15,a[1]+d[1]*.15,z),P(b[0]-d[0]*.15,b[1]-d[1]*.15,z),h*.46,{th:.13,band:band||(r()<.5?'tan':'brown'),seed:seed*9+i+((x0+2)*3|0),up,end:'saw'+i,c:.05}); } }
  for(const [i,j] of E4) bb(M,{at:P(i*(hx-.08),j*(hy-.08),0),size:[.3,.3,h+.05],band:'dark',rot,seed:seed+i*3+j+9}); bb(M,{at:P(0,0,0),size:[sx-.2,sy-.2,.14],band:'dark',rot,seed}); }
// clean columns of the sheets for fish bodies: [row, sheet x of a spot-free column, t of the pale side, t of the dark side, belly row, its x, its t range]
const FISHC={falls:['falls',685,.03,.7,'bone',730,.02,.3],snow:['bone',730,.3,.97,'bone',730,.02,.2],coralorange:['coralorange',268,.03,.97,'bone',730,.02,.3],coralpink:['coralpink',203,.03,.97,'bone',730,.02,.3],coralviolet:['coralviolet',782,.03,.97,'bone',730,.02,.3],
  grey:['grey',78,.14,.93,'white',500,.15,.8],red:['red',30,.2,.95,'white',500,.15,.8]};
// one little fish, about 70 triangles, made to be seen from its flank n: o = middle, f = towards the nose, d = towards the back fin. Full length len, so nothing sticks
// out past len/2. The flank is domed in steps under 34 degrees (the smoothing limit of pieces.py), the far side is only a shallow keel. Eye in E (wood sheet)
function fishy(M,E,{o,f,d,n,len=1.6,band='snow',fat=1}){ const [B,ux,tl,td,B2,ux2,b0,b1]=FISHC[band]||FISHC.snow, D=len*.235, T=D*.64*fat, P=(x,y,z)=>add(o,add(mul(f,x*len),add(mul(d,y*D),mul(n,z*T))));
  const ST=[[.415,.58],[.2,.97],[-.04,.9],[-.29,.34]], SE=[[1,0],[.58,.72],[0,1],[-.58,.72],[-1,0],[0,-.5]], m=6, U=(x,t)=>[(ux+x*10)/1024,uvBand(B,t)], G=(x,y)=>U(x,tl+(td-tl)*(y+1)/2), W2=(x,y)=>[(ux2+x*8)/1024,uvBand(B2,b0+(b1-b0)*cl((-y-.3)/.7,0,1))];
  const v=[P(.5,-.04,.1)], F=[], UV=[], q=[[.5,-.04]]; for(const [x,k] of ST) for(const [y,z] of SE){ v.push(P(x,y*k,z*k)); q.push([x,y*k]); }
  const face=(a,k)=>{ F.push(a); UV.push(a.map(i=>(k===3?W2:G)(...q[i]))); }; // strip 3 is the pale belly
  for(let k=0;k<m;k++){ const k2=(k+1)%m; face([0,1+k,1+k2],k); for(let i=0;i<3;i++) face([1+i*m+k,1+i*m+m+k,1+i*m+m+k2,1+i*m+k2],k); } face([0,1,2,3,4,5].map(k=>1+3*m+k),0); M.solid(v,F,UV);
  // forked tail with round tips, and a back fin: thin solids, darker towards the rim
  const R=[[-.27,.3],[-.44,.92],[-.5,.72],[-.43,0],[-.5,-.72],[-.44,-.92],[-.27,-.3]], c=R.length, tf=[], tu=[]; for(let i=0;i<c;i++){ const j=(i+1)%c; tf.push([c,i,j]); tu.push([U(-.3,tl+.35*(td-tl)),U(-.4,td),U(-.4,td)]); } tf.push([...R.keys()].reverse()); tu.push(R.map(()=>U(-.4,td))); M.solid([...R.map(([x,y])=>P(x,y,0)),P(-.34,0,.34)],tf,tu);
  M.solid([P(.2,.9,.05),P(-.14,.78,.05),P(-.12,1.32,0),P(.02,.9,.24)],[[0,2,3],[2,1,3],[0,1,2],[0,3,1]],[...Array(4)].map(()=>[U(.1,td),U(0,td),U(0,tl+.6*(td-tl))]));
  // eye: dark disc on the plane that touches the flank there, white shine up front
  const ip=(a,x)=>{ for(let i=1;i<a.length;i++) if(x>=a[i][0]) return a[i][1]+(a[i-1][1]-a[i][1])*(x-a[i][0])/(a[i-1][0]-a[i][0]); return a[a.length-1][1]; }, H=(x,y)=>{ const k=ip(ST,x); return k*ip(SE.slice(0,5),y/k); }, ex=.27, ey=.04, e=.01, h0=H(ex,ey), hx=(H(ex+e,ey)-H(ex-e,ey))/2/e, hy=(H(ex,ey+e)-H(ex,ey-e))/2/e;
  const disc=(cx,cy,r,sides,up,uv)=>{ const a=[...Array(sides).keys()].map(k=>{ const w=(k+.5)/sides*TAU, x=cx+Math.cos(w)*r, y=cy+Math.sin(w)*r*len/D*1.12; return add(P(x,y,h0+hx*(x-ex)+hy*(y-ey)),mul(n,up)); }), i=[...a.keys()]; if(dot(cross(sub(a[1],a[0]),sub(a[2],a[0])),n)<0) i.reverse(); E.open(a,[i],[i.map(k=>[uv[0]+k*.0002,uv[1]])]); };
  disc(ex,ey,.078,8,.018,[.004,1-260/1024]); disc(ex+.022,ey+.15,.03,4,.03,[.5,uvBand('white',.2)]); }
// fish by angles: at = middle of the body, side lays it on its flank, E = wood mesh for the eye
function fish(M,{at,len=2.2,yaw=0,band='snow',side=false,pitch=0,flip=1,E=M}){ const c=Math.cos(yaw), s=Math.sin(yaw), cp=Math.cos(pitch), sp=Math.sin(pitch), f=[c*cp,s*cp,sp], l=[-s*flip,c*flip,0], u=[-c*sp,-s*sp,cp]; fishy(M,E,{o:at,f,d:side?l:u,n:side?u:l,len,band}); }
// layer of fish on the ice of a crate, noses turn about, one fewer on top. P maps crate axes to the piece, z = top of the ice
function heap(W,S,P,{sx,sy,z,rot=0,seed=1,bands=['snow','falls','coralorange','coralpink']}){ const r=rng(seed), len=Math.min(1.9,sy-.42), n=Math.min(3,Math.floor((sx-.35)/(len*.43))), st=(sx-.42-len*.5)/Math.max(1,n-1);
  for(const [k,m] of [[0,n],[1,n-1]]) for(let i=0;i<m;i++){ const up=(i+k+seed)%2; fish(S,{E:W,at:P((i-(m-1)/2)*st,(r()-.5)*.08,z+len*(.13+k*.13)),len:len*(k?.97:1),yaw:rot+(up?1:-1)*Math.PI/2+(r()-.5)*(k?.3:.12),flip:up?1:-1,band:bands[(i+k*2+seed)%bands.length],side:true}); } }
// three fish standing in a basket, noses out over the rim, looking outwards
function basketFish(W,S,{at:[x,y,z],h=1.1,bands}){ bands.forEach((band,i)=>{ const a=-Math.PI/2+(i-1)*1.75+.12, o=[Math.cos(a),Math.sin(a),0], f=norm(add([0,0,1],mul(o,.3))), n=norm(sub(o,mul(f,dot(o,f)))); fishy(S,W,{o:[x+o[0]*.36,y+o[1]*.36,z+h+.02+(i%2)*.14],f,n,d:cross(n,f),len:1.55,band}); }); }
// vertical-axis torus (ring plane = xz) with red/white stripes
function ring(M,{at,R=1.6,r=.42,n=20,sides=6,band='cloth',stripes=8,axis='y'}){ const v=[],f=[],uv=[];
  for(let i=0;i<n;i++){ const a=i/n*TAU; for(let k=0;k<sides;k++){ const b=k/sides*TAU+.4, rr=R+Math.cos(b)*r, zz=Math.sin(b)*r; v.push(axis==='y'?[at[0]+Math.cos(a)*rr,at[1]+zz,at[2]+Math.sin(a)*rr]:axis==='x'?[at[0]+zz,at[1]+Math.cos(a)*rr,at[2]+Math.sin(a)*rr]:[at[0]+Math.cos(a)*rr,at[1]+Math.sin(a)*rr,at[2]+zz]); } }
  for(let i=0;i<n;i++) for(let k=0;k<sides;k++){ const i2=(i+1)%n,k2=(k+1)%sides; f.push([i*sides+k,i*sides+k2,i2*sides+k2,i2*sides+k]); const u0=i/n*stripes*64/1024,u1=(i+1)/n*stripes*64/1024; uv.push([[u0,uvBand(band,.4)],[u0,uvBand(band,.6)],[u1,uvBand(band,.6)],[u1,uvBand(band,.4)]]); }
  return M.solid(v,f,uv); }
// round woven basket, open top
const basket=(M,{at,r=1.1,h=1.2,band='tan',sides=10})=>rev(M,{profile:[[0,0],[r*.78,0],[r,h],[r*.9,h],[r*.7,.18],[0,.18]],at,sides,band,reps:3});
// barrel of 11 upright staves, each one strip of the brown row (its dark edge lines are the gaps, its shading rounds the stave), two iron hoops (lower edge flush with the wood, so the outline has no loose ends), a plank lid sunk below the rim
const barrelB=(M,{at,r=.85,h=2.1,seed=1})=>{ const N=11, R=rng(seed*31+7), PR=[[.8,0],[.95,.25],[1,.5],[.95,.75],[.8,1]].map(([a,b])=>[a*r,b*h]), v=[],f=[],uv=[], P=(q,k,z)=>{ const a=(k+.5)/N*TAU; return [at[0]+Math.cos(a)*q,at[1]+Math.sin(a)*q,at[2]+z]; }, D=150/1024;
  const band=(q0,z0,q1,z1,u)=>{ for(let k=0;k<N;k++){ const o=v.length; v.push(P(q0,k,z0),P(q0,k+1,z0),P(q1,k+1,z1),P(q1,k,z1)); f.push([o,o+1,o+2,o+3]); uv.push(u(k)); } };
  const u0=[...Array(N)].map(()=>(330+R()*(660-h*150))/1024); for(let i=0;i<4;i++){ const [a,z0]=PR[i],[b,z1]=PR[i+1]; band(a,z0,b,z1,k=>[[u0[k]+z0*D,uvBand('brown',.985)],[u0[k]+z0*D,uvBand('brown',.015)],[u0[k]+z1*D,uvBand('brown',.015)],[u0[k]+z1*D,uvBand('brown',.985)]]); }
  const rad=z=>{ for(let i=1;i<5;i++) if(z<=PR[i][1]+1e-6){ const [a,b]=[PR[i-1],PR[i]]; return a[0]+(b[0]-a[0])*(z-a[1])/(b[1]-a[1]); } return PR[4][0]; };
  const iron=(y0,y1)=>()=>[[-.05,y0],[.05,y0],[.05,y1],[-.05,y1]].map(([x,y])=>uvTile('iron',x,y));
  for(const t of [.2,.8]){ const z=h*t, q=rad(z)+.075; band(rad(z-.14)-.005,z-.14,q,z+.1,iron(-.95,.1)); band(q,z+.1,q-.15,z+.14,iron(.1,.6)); }
  // rim, then the lid: an 11-gon cut along its own corners into three boards
  const q=r*.7, zl=h-.07; band(r*.8,h,q,zl,k=>[[u0[k],uvBand('brown',.3)],[u0[k]+.03,uvBand('brown',.3)],[u0[k]+.03,uvBand('brown',.97)],[u0[k],uvBand('brown',.97)]]);
  const lid=[...Array(N).keys()].map(k=>P(q,k,zl)), xs=lid.map(p=>(p[0]-at[0])/q);
  for(const [ks,x0,x1] of [[[0,1,2,8,9,10],.142,.959],[[2,3,7,8],-.415,.142],[[3,4,5,6,7],-1,-.415]]) M.open(ks.map(k=>lid[k]),[[...ks.keys()]],[ks.map(k=>[(330+seed*70+(lid[k][1]-at[1])*92)/1024,uvBand('tan',cl((xs[k]-x0)/(x1-x0),.02,.98))])]);
  const o=v.length; for(let k=N;k--;) v.push(P(r*.8,k,0)); f.push([...Array(N).keys()].map(k=>o+k)); uv.push(f[f.length-1].map(()=>[.4,uvBand('brown',.97)])); // bottom: without it the outline stops at the lower hoop
  M.open(v,f,uv); };
export {hexa,bb,beam,pole,rope,prismY,arch,rev,tuftAt,lamp,crt,fish,ring,basket};

// ================= small pieces =================
const WARM=[1,.72,.4];
piece('LampPost',(W,N,L)=>{ post(W,{r:.8,h:6.2,seed:3,sides:10,lean:.02}); coil(W,{R:.78,r:.2,turns:2,at:[0,0,4.5],seed:1,step:8}); coil(W,{R:.8,r:.2,turns:2,at:[0,0,2.7],seed:2,step:8}); lamp(W,L,0,0,6.2,1.3); },{lights:[{at:[0,0,7.2],range:20,color:WARM}],collide:{W:'none'},solids:[{at:[0,0,0],size:[1.6,1.6,7]}]});
piece('LampTall',(W,N,L)=>{ post(W,{r:.62,h:12.6,seed:5,sides:10,lean:.02}); coil(W,{R:.6,r:.17,turns:2,at:[0,0,3],seed:3,step:8}); bb(W,{at:[0,0,12.6],size:[1.2,1.2,.45],band:'dark',taper:.6});
  beam(W,[0,0,11.9],[3.4,0,11.9],.5,.55,{band:'dark',seed:2}); beam(W,[.4,0,9.6],[3,0,11.65],.34,.4,{band:'brown',seed:3}); bb(W,{at:[3.4,0,11.5],size:[.6,.6,.9],band:'dark'});
  rope(W,[[3.1,0,11.9],[3.1,0,11.2],[3.1,0,10.6]],.07,4); lamp(W,L,3.1,0,8.9,1.15); },{lights:[{at:[3.1,0,9.9],range:22,color:WARM}],solids:[{at:[0,0,0],size:[1.3,1.3,12]}]});
// hanging cloth: stripes run down, a gentle wave (strongest at the swallow-tail hem), hemmed edges. Open two-sided mesh in the wood sheet.
function cloth(M,{x0,x1,ztop,zb,stripes=5,cols=24,rows=12,hem=.24,top=.3}){ const sw=(x1-x0)/stripes, sm=(a,b,v)=>{ const t=cl((v-a)/(b-a),0,1); return t*t*(3-2*t); };
  const wave=(x,z)=>(.03+.07*sm(5.9,4.5,z))*Math.sin((x-x0)*1.5+(ztop-z)*.28)*(.35+.65*sm(0,2.5,ztop-z)), P=(x,t,o=0)=>{ const z=ztop+(zb(x)-ztop)*t; return [x,wave(x,z)+o,z]; };
  const V5=uvBand('cloth',.5), VT=uvBand('tan',.5);
  const grid=(xs,ts,o,band)=>{ const v=[],f=[],uv=[]; const nx=xs.length, nt=ts.length;
    for(let i=0;i<nx;i++) for(let j=0;j<nt;j++){ const [x,t]=[xs[i],ts[j]]; v.push(P(x,t,o)); }
    for(let i=0;i+1<nx;i++) for(let j=0;j+1<nt;j++){ const a=i*nt+j, b=(i+1)*nt+j; f.push([a,b,b+1,a+1]); const ua=band==='cloth'?(xs[i]-x0)/sw*64/1024:xs[i]*K*1.2, ub=band==='cloth'?(xs[i+1]-x0)/sw*64/1024:xs[i+1]*K*1.2, vv=band==='cloth'?V5:VT; uv.push([[ua,vv],[ub,vv],[ub,vv],[ua,vv]]); }
    M.open(v,f,uv); };
  const xsAll=[...Array(cols+1).keys()].map(i=>x0+(x1-x0)*i/cols), tsAll=[...Array(rows+1).keys()].map(j=>j/rows);
  grid(xsAll,tsAll,0,'cloth');
  for(const o of [-.03,.03]){ // hems on both faces
    const xl=[x0,x0+hem*.5,x0+hem], xr=[x1-hem,x1-hem*.5,x1];
    grid(xl,tsAll,o,'tan'); grid(xr,tsAll,o,'tan');
    // bottom hem: t from 1-hem/height up to 1, per column
    const v=[],f=[],uv=[]; const N=xsAll.length; for(let i=0;i<N;i++){ const x=xsAll[i], h=hem/(ztop-zb(x)); for(const t of [1-h,1]) v.push(P(x,t,o)); }
    for(let i=0;i+1<N;i++){ f.push([i*2,(i+1)*2,(i+1)*2+1,i*2+1]); const ua=xsAll[i]*K*1.2, ub=xsAll[i+1]*K*1.2; uv.push([[ua,VT],[ub,VT],[ub,VT],[ua,VT]]); } M.open(v,f,uv);
    // top hem
    const v2=[],f2=[],uv2=[]; for(let i=0;i<N;i++){ const x=xsAll[i], h=top/(ztop-zb(x)); for(const t of [0,h]) v2.push(P(x,t,o)); }
    for(let i=0;i+1<N;i++){ f2.push([i*2,(i+1)*2,(i+1)*2+1,i*2+1]); const ua=xsAll[i]*K*1.2, ub=xsAll[i+1]*K*1.2; uv2.push([[ua,VT],[ub,VT],[ub,VT],[ua,VT]]); } M.open(v2,f2,uv2); } }
piece('BannerPost',(W)=>{ post(W,{r:.55,h:10.6,seed:7,sides:10,lean:.02}); bb(W,{at:[0,0,10.6],size:[1.1,1.1,.4],band:'dark',taper:.6}); beam(W,[0,0,10.15],[6.0,0,10.15],.5,.5,{band:'dark',seed:4}); beam(W,[.3,0,8.6],[1.5,0,9.95],.3,.32,{band:'brown',seed:5}); bb(W,{at:[6.0,0,10.15],size:[.6,.6,.7],band:'dark',taper:.7});
  // rod with finials, tied to the arm; cloth hangs from it
  pole(W,{a:[1.55,0,9.58],b:[5.95,0,9.58],r:.13,sides:6,band:'dark',caps:'log0',seed:2}); for(const x of [1.5,6.0]) bb(W,{at:[x,0,9.58-.17],size:[.32,.32,.34],band:'tan',taper:.8,seed:x}); for(const x of [2.2,5.3]) rope(W,[[x,0,9.95],[x,0,9.55]],.06,4,x);
  cloth(W,{x0:1.7,x1:5.9,ztop:9.5,zb:x=>4.7-1.35*(1-Math.abs(x-3.8)/2.1),stripes:5});
  coil(W,{R:.55,r:.15,turns:2,at:[0,0,6.2],seed:4,step:8}); },{pics:[{icon:'mackerel',at:[3.8,-.09,7.0],face:[0,-1,0],h:3.3},{icon:'mackerel',at:[3.8,.09,7.0],face:[0,1,0],h:3.3}],solids:[{at:[0,0,0],size:[1.2,1.2,10]}]});
piece('PierPost',(W)=>{ post(W,{r:.75,h:16.2,at:[0,0,-12],seed:5,sides:10,lean:.02}); coil(W,{R:.74,r:.2,turns:2,at:[0,0,2.7],seed:5,step:8}); },{solids:[{at:[0,0,0],size:[1.5,1.5,4.2]}]});
piece('PierPostPlain',(W)=>{ post(W,{r:.75,h:16.2,at:[0,0,-12],seed:9,sides:8,lean:.02}); },{solids:[{at:[0,0,0],size:[1.5,1.5,4.2]}]});
// life ring on a post: real size (outer diameter 2.6), hung on a peg, grab line round the outside
piece('LifeRing',(W)=>{ const cy=-.86, cz=2.85, R=.98, r=.32; pole(W,{a:[0,0,0],b:[0,0,4.5],r:.45,sides:8,seed:2}); beam(W,[0,-.35,cz+.56],[0,-1.12,cz+.56],.26,.26,{band:'dark',seed:3}); bb(W,{at:[0,-1.12,cz+.56-.15],size:[.4,.22,.3],band:'dark',seed:5});
  ring(W,{at:[0,cy,cz],R,r,n:24,sides:8,stripes:8});
  // grab line: four loose loops round the rim, tied at the four bands
  const pts=[]; for(let i=0;i<=48;i++){ const a=i/48*TAU, ph=(i%12)/12, sw=Math.sin(ph*Math.PI), rad=R+r+.04+.05*sw; pts.push([Math.cos(a)*rad,cy+.13*sw*(Math.floor(i/12)%2?-1:1),cz+Math.sin(a)*rad]); } pts[48]=pts[0]; rope(W,pts.slice(0,48).concat([pts[0]]),.05,4,2);
  for(let k=0;k<4;k++){ const a=Math.PI/4+k*Math.PI/2; bb(W,{at:[Math.cos(a)*(R+r+.04),cy,cz+Math.sin(a)*(R+r+.04)-.09],size:[.2,.2,.18],band:'tan',seed:k}); } });
function fishCrate(W,S,x,y,rot,seed,sx=3.2,sy=2.4,zb=0){ const c=Math.cos(rot),s=Math.sin(rot), P=(a,b,z)=>[x+a*c-b*s,y+a*s+b*c,z+zb]; crt(W,{at:[x,y,zb],sx,sy,h:1.7,rot,seed}); bb(S,{at:[x,y,1.0+zb],size:[sx-.3,sy-.3,.3],band:'snow',rot,seed});
  heap(W,S,P,{sx,sy,z:1.3,rot,seed}); }
piece('FishCrate',(W,N,L,S)=>fishCrate(W,S,0,0,0,3),{solids:[{at:[0,-.07,0],size:[3.34,2.68,2.18]}]});
// thin rope net thrown over an open crate (half sizes hx, hy, rim height h): a diamond mesh that sags onto the heap inside, rolls over the rim
// and hangs down the front (-y) and right (+x) sides, with a hem rope and a few floats. The sheet is laid out in (u,v) and folded over the box.
function netOver(W,S,{hx,hy,h,seed=1,heap=.14}){ const R=rng(seed), U0=-hx-.05, U1=hx+1.0, V0=-hy-1.0, V1=hy+.05, top=h+.12, rr=.035;
  const map=(u,v)=>{ const dx=Math.max(0,u-hx), dy=Math.max(0,-hy-v), sw=.03*Math.sin(u*5.3+v*3.1);
    if(!dx&&!dy) return [u,v,top-.02+(heap+.07*Math.sin(u*3.4+1)*Math.cos(v*2.7))*(1-(u/hx)**2)*(1-(v/hy)**2)+sw];
    return [dx?hx+.12+.05*Math.min(dx,.5)+sw:u,dy?-hy-.12-.05*Math.min(dy,.5)+sw:v,top-Math.max(dx,dy)-.25*Math.min(dx,dy)-.04*Math.sin(u*4+v*6)]; };
  const line=(p,d)=>{ let t0=-1e9,t1=1e9; for(const [a,lo,hi] of [[0,U0,U1],[1,V0,V1]]){ if(Math.abs(d[a])<1e-6) continue; const ta=(lo-p[a])/d[a], tb=(hi-p[a])/d[a]; t0=Math.max(t0,Math.min(ta,tb)); t1=Math.min(t1,Math.max(ta,tb)); }
    if(t1-t0<.3) return; const n=Math.max(2,Math.ceil((t1-t0)/.3)), pts=[]; for(let i=0;i<=n;i++){ const t=t0+(t1-t0)*i/n; pts.push(map(p[0]+d[0]*t,p[1]+d[1]*t)); } rope(W,pts,rr,3,R()*99|0); };
  const k=Math.SQRT1_2, step=.62; for(let c=U0-V1;c<=U1-V0;c+=step) line([c,0],[k,k]); for(let c=U0+V0;c<=U1+V1;c+=step) line([c,0],[k,-k]);
  // hem rope round the sheet's edge
  const hem=[]; const edge=(a,b,n)=>{ for(let i=0;i<n;i++){ const t=i/n; hem.push(map(a[0]+(b[0]-a[0])*t,a[1]+(b[1]-a[1])*t)); } };
  edge([U0,V0],[U1,V0],10); edge([U1,V0],[U1,V1],9); edge([U1,V1],[U0,V1],8); edge([U0,V1],[U0,V0],9); hem.push(hem[0]); rope(W,hem,.055,4,seed+11);
  // cork floats tied along the hanging hem
  for(const [u,v,b] of [[U1,-.55,'red'],[U1,.55,'coralorange'],[-.6,V0,'coralorange'],[.55,V0,'red'],[U1,V0,'red']]){ const p=map(u,v), o=u>=U1?[.14,0,0]:[0,-.14,0]; ball(b==='red'?W:S,p[0]+o[0],p[1]+o[1],p[2]-.12,.2,b); } }
// crate with a rope net thrown over it: lies on the rim, sags a little in the middle, hangs down the outside
piece('NetCrate',(W,N,L,S)=>{ crt(W,{at:[0,0,0],sx:2.8,sy:2.4,h:1.7,seed:5}); iceBed(S,{x0:-1.22,x1:1.22,y0:-1.02,y1:1.02,h:()=>1.3,nx:5,ny:4,seed:4,amp:.1,skirt:.4});
  for(const [x,y,yw,b,fl] of [[-.78,-.05,.25,'falls',1],[.05,.08,-.2,'red',-1],[.8,-.08,.15,'coralorange',1]]) pfish(b==='red'?W:S,W,{at:[x,y,1.38],len:1.55,yaw:Math.PI/2+yw,band:b,flip:fl});
  netOver(W,S,{hx:1.4,hy:1.2,h:1.7,seed:3}); },{solids:[{at:[.2,-.19,0],size:[3.41,2.97,2.04]}]});
piece('BarrelSet',(W)=>{ barrelB(W,{at:[-1,0,0],seed:1}); barrelB(W,{at:[.95,.25,0],h:2.4,seed:2}); barrelB(W,{at:[-.1,-1.75,0],h:1.9,r:.8,seed:3}); },{solids:[{at:[-.02,-.72,0],size:[3.65,3.57,2.4]}]});
piece('CratesStack',(W)=>{ crt(W,{at:[-1.3,0,0],sx:2.5,sy:2.4,h:1.9,seed:2,rot:.05}); crt(W,{at:[1.3,.1,0],sx:2.4,sy:2.4,h:1.9,seed:4,rot:-.08}); crt(W,{at:[-.2,.05,1.9],sx:2.4,sy:2.2,h:1.7,seed:6,rot:.25}); crt(W,{at:[3.4,-.7,0],sx:1.9,sy:1.9,h:1.5,seed:8,rot:.3}); },{solids:[{at:[1,-.24,0],size:[7.36,3.48,3.65]}]});
piece('TableSet',(W)=>{ rev(W,{profile:[[0,3.5],[2.6,3.5],[2.72,3.35],[2.72,3.12],[2.6,3.05],[0,3.05]],at:[0,0,0],sides:16,band:'brown',reps:4,caps:true}); pole(W,{a:[0,0,0],b:[0,0,3.1],r:.42,sides:8,band:'dark',seed:3}); beam(W,[-1.5,0,.12],[1.5,0,.12],.5,.24,{band:'dark'}); beam(W,[0,-1.5,.12],[0,1.5,.12],.5,.24,{band:'dark',seed:2});
  pole(W,{a:[0,0,3.4],b:[0,0,9],r:.17,sides:6,band:'tan',caps:'saw0',seed:4}); rev(W,{profile:[[0,9.0],[1.1,8.75],[2.3,8.1],[3.5,7.4],[4.4,6.9],[4.45,6.6]],at:[0,0,0],sides:16,band:'cloth',reps:1,u0:0}); bb(W,{at:[0,0,8.95],size:[.5,.5,.4],band:'dark',taper:.5});
  for(let i=0;i<3;i++){ const a=Math.PI/2+i*TAU/3+.3, x=Math.cos(a)*3.9, y=Math.sin(a)*3.9; rev(W,{profile:[[0,2.3],[.95,2.3],[1,2.15],[.95,2.0],[0,2.0]],at:[x,y,0],sides:10,band:i%2?'tan':'brown',reps:3,caps:true}); for(let k=0;k<3;k++){ const b=k*TAU/3+i; beam(W,[x+Math.cos(b)*.55,y+Math.sin(b)*.55,2.0],[x+Math.cos(b)*.85,y+Math.sin(b)*.85,0],.22,.22,{band:'dark',seed:k}); } } });
piece('BoardFrame',(W,N,L)=>{ for(const s of [-1,1]) pole(W,{a:[s*4.1,0,0],b:[s*4.1,0,9.9],r:.52,sides:8,seed:s+3,taper:.92}); bb(W,{at:[0,-.325,2.7],size:[7,.25,7],band:'white',seed:2,vr:[.42,.58]}); bb(W,{at:[0,.02,2.2],size:[8.0,.2,8],band:'dark',seed:3});
  // finished back: vertical planks, framed by rails, an X of cross braces, battens down the sides
  vwallX(W,{x0:-4.05,x1:4.05,y:.42,z0:2.2,z1:10.2,dir:1,w:1.62,th:.34,bands:['brown','tan','brown','dark','brown','tan'],seed:31});
  for(const z of [2.45,10.0]) beam(W,[-4.3,.62,z],[4.3,.62,z],.34,.7,{band:'dark',seed:z});
  for(const s of [-1,1]) beam(W,[s*3.85,.62,2.4],[s*3.85,.62,10.1],.7,.34,{band:'brown',up:[0,1,0],seed:s+40});
  beam(W,[-3.6,.66,2.8],[3.6,.66,9.7],.55,.26,{band:'dark',up:[0,1,0],seed:51}); beam(W,[3.6,.7,2.8],[-3.6,.7,9.7],.55,.26,{band:'brown',up:[0,1,0],seed:52});
  for(const s of [-1,1]) for(const z of [3.4,6.2,9.0]) bb(W,{at:[s*3.85,.82,z-.15],size:[.3,.2,.3],band:'tan',seed:z+s});
  beam(W,[-4.6,-.55,9.95],[4.6,-.55,9.95],.9,.5,{band:'dark',seed:2}); beam(W,[-3.7,-.55,2.3],[3.7,-.55,2.3],.8,.5,{band:'brown',seed:4}); for(const s of [-1,1]) beam(W,[s*3.55,-.55,2.5],[s*3.55,-.55,9.7],.5,.4,{band:'brown',seed:s+6});
  for(const s of [-1,1]){ beam(W,[s*4.7,0,9.5],[0,0,11.15],1.9,.34,{band:'dark',seed:s+9}); beam(W,[s*4.7,-.9,9.35],[s*.1,-.9,11.05],.5,.5,{band:'tan',up:[0,-1,0],seed:s+3}); beam(W,[s*4.7,.9,9.35],[s*.1,.9,11.05],.5,.5,{band:'tan',up:[0,1,0],seed:s+5}); }
  beam(W,[0,-.9,11.0],[0,.9,11.0],.5,.45,{band:'dark',seed:7}); lamp(W,L,0,0,11.15,.62); },{lights:[{at:[0,-.6,12.1],range:12,color:WARM}],spots:{face:[0,-.45,6.2]},solids:[{at:[0,0,0],size:[9,1.2,10]}]});

// ================= shared building helpers =================
const BW=['brown','dark','brown','tan','brown'], ROOFB=['brown','brown','bark','brown','brown','bark','dark','brown'];
// vertical boards across x on a wall facing +-y (dir)
function vwallX(M,{x0,x1,y,z0,z1,dir=-1,w=1.8,th=.32,bands=BW,seed=1,top=null}){ const r=rng(seed), n=Math.max(1,Math.round((x1-x0)/w)), bw=(x1-x0)/n;
  for(let i=0;i<n;i++){ const x=x0+bw*(i+.5), zt=top?top(x,bw):z1; slat(M,[x,y,z0+(r()-.5)*.08],[x,y,zt],bw-.07,{th,band:bands[Math.floor(r()*bands.length)],seed:seed*100+i,end:'saw'+(i%3),up:[0,dir,0]}); } }
// vertical boards on a wall facing +-x
function vwallY(M,{y0,y1,x,z0,z1,dir=1,w=1.8,th=.32,bands=BW,seed=1}){ const r=rng(seed), n=Math.max(1,Math.round((y1-y0)/w)), bw=(y1-y0)/n;
  for(let i=0;i<n;i++){ const y=y0+bw*(i+.5); slat(M,[x,y,z0+(r()-.5)*.08],[x,y,z1],bw-.07,{th,band:bands[Math.floor(r()*bands.length)],seed:seed*100+i,end:'saw'+(i%3),up:[dir,0,0]}); } }
// tin of bait
const tin=(M,x,y,z,band='red',r=.5,h=.45)=>rev(M,{profile:[[0,z],[r,z],[r*1.04,z+h*.5],[r,z+h],[0,z+h]],at:[x,y,0],sides:8,band,reps:2,caps:true});
// shelf stock: a row of jars, boxes and tins along x on a shelf top at z
function stock(W,S,{x0,x1,y,z,seed=1,dy=0}){ const r=rng(seed); let x=x0+.5; while(x<x1-.4){ const k=Math.floor(r()*5), w=.55+r()*.5; if(k===0){ const h=.8+r()*.5; bb(S,{at:[x,y,z],size:[w,w,h],band:['falls','coralorange','coralviolet','coralpink'][Math.floor(r()*4)],seed:seed+x}); bb(W,{at:[x,y,z+h],size:[w*.7,w*.7,.18],band:'tan'}); }
    else if(k===1){ tin(W,x,y,z,['red','grey','white'][Math.floor(r()*3)],.5,.4); tin(W,x,y,z+.4,['grey','red','tan'][Math.floor(r()*3)],.5,.4); }
    else if(k===2) bb(W,{at:[x,y,z],size:[w+.3,w+.2,.7+r()*.4],band:['tan','red','brown'][Math.floor(r()*3)],seed:seed+x,rot:(r()-.5)*.3});
    else if(k===3){ tin(W,x,y,z,'red',.55,.4); tin(W,x,y,z+.4,'white',.5,.4); tin(W,x,y,z+.8,'red',.45,.35); }
    else { bb(S,{at:[x,y,z],size:[w,w*.8,.5],band:['kraken','falls','brickred'][Math.floor(r()*3)],seed:seed+x}); }
    x+=w+.35; } }
// rod: handle, reel and a thin tip, from base to top
function rod(W,{base,top,seed=1}){ const d=sub(top,base), l=len3(d), u=norm(d), hand=add(base,mul(u,l*.24)), rp=add(base,mul(u,l*.3));
  pole(W,{a:base,b:hand,r:.24,sides:6,band:seed%2?'brown':'dark',caps:null,taper:.9,seed}); pole(W,{a:add(base,mul(u,l*.01)),b:add(base,mul(u,l*.05)),r:.3,sides:6,band:'dark',caps:null,seed});
  pole(W,{a:hand,b:top,r:.15,sides:4,band:seed%3?'tan':'white',caps:null,taper:.4,seed}); rev(W,{profile:[[0,-.2],[.42,-.2],[.46,0],[.42,.2],[0,.2]],at:add(rp,[-.05,-.6,.1]),sides:8,band:'grey',reps:2,caps:true,ay:true}); bb(W,{at:add(rp,[-.05,-.4,-.05]),size:[.14,.35,.14],band:'dark',seed}); }
export {vwallX,vwallY,tin,stock,rod};

// ================= RodShop =================
piece('RodShop',(W,N,L,S)=>{ const bx=9.5, by=6.5, E=10.4, H=20.2, hx=11, hy=8.1, m=(H-E)/bx, rzf=x=>H-m*Math.abs(x), r=rng(7), th=Math.atan(m), sn=Math.sin(th), cs=Math.cos(th);
  // floor
  deck(W,[[[-bx+.1,-by+.1],[bx-.1,-by+.1],[bx-.1,by-.1],[-bx+.1,by-.1]]],.14,{w:1.9,max:13,seed:3,th:.4});
  // corner posts and plates
  for(const sx of [-1,1]) for(const sy of [-1,1]) beam(W,[sx*bx,sy*by,-.1],[sx*bx,sy*by,E+.2],1.15,1.15,{band:'dark',seed:sx*3+sy+9});
  // side and back walls
  vwallY(W,{y0:-by+.55,y1:by-.55,x:-bx,z0:0,z1:E,dir:-1,seed:11}); vwallY(W,{y0:-by+.55,y1:by-.55,x:bx,z0:0,z1:E,dir:1,seed:12});
  vwallX(W,{x0:-bx+.55,x1:bx-.55,y:by,z0:0,z1:E,dir:1,seed:13});
  // front wall: left of the door, between door and counter, under and over the counter window
  const FY=-by; vwallX(W,{x0:-bx+.55,x1:-6.1,y:FY,z0:0,z1:E,seed:21}); vwallX(W,{x0:-6.1,x1:-1.1,y:FY,z0:8.5,z1:E,seed:22}); vwallX(W,{x0:-1.1,x1:.7,y:FY,z0:0,z1:E,seed:23});
  vwallX(W,{x0:.7,x1:bx-.55,y:FY,z0:0,z1:3.2,seed:24,w:1.8}); vwallX(W,{x0:.7,x1:bx-.55,y:FY,z0:8.0,z1:E,seed:25});
  for(const x of [-6.1,-1.1]) beam(W,[x,FY-.12,-.1],[x,FY-.12,8.6],.95,.8,{band:'dark',seed:x+30}); beam(W,[-6.6,FY-.12,8.3],[-.6,FY-.12,8.3],1.0,.8,{band:'dark',seed:31});
  beam(W,[.7,FY-.12,-.1],[.7,FY-.12,8.1],.9,.8,{band:'dark',seed:32}); beam(W,[.4,FY-.1,7.9],[bx,FY-.1,7.9],.9,.7,{band:'dark',seed:34});
  beam(W,[-bx,FY-.12,E-.3],[bx,FY-.12,E-.3],1.0,.8,{band:'dark',up:[0,-1,0],seed:35});
  // gable fill under the roof
  prismY(W,{pts:[[-bx,E-.5],[bx,E-.5],[bx,rzf(bx)-.7],[0,H-.7],[-bx,rzf(bx)-.7]],y:-by+.5,th:.3,band:'dark',seed:5}); prismY(W,{pts:[[-bx,E-.5],[bx,E-.5],[bx,rzf(bx)-.7],[0,H-.7],[-bx,rzf(bx)-.7]],y:by-.8,th:.3,band:'dark',seed:6});
  for(const [y,dir,seed] of [[FY,-1,41],[by,1,42]]) vwallX(W,{x0:-bx+.55,x1:bx-.55,y,z0:E-.2,dir,seed,w:1.3,top:(x,w)=>rzf(Math.abs(x)-w*.1)-.95,bands:['tan','brown','tan','dark']});
  // roof: slabs, shingles, trims
  for(const s of [-1,1]){ const n=[s*sn,0,cs], d=[s*cs,0,-sn], P=x=>add([s*x,0,rzf(x)],mul(n,-.4)); beam(W,P(hx),P(0),hy*2,.5,{band:'dark',seed:s+50});
    const up=norm(sub(n,mul(d,.17))); for(let i=0;i<11;i++){ const x=10.37-i*1.0; let y=-hy-.12, first=true; while(y<hy-.2){ const l=first?.8+r()*1.9:1.7+r()*1.5, y1=Math.min(hy+.12,y+l); first=false;
      slat(W,[s*x,y,rzf(x)+.05+(i%2)*.05],[s*x,y1-.09,rzf(x)+.05+(i%2)*.05],1.8,{th:.24,band:(r()<.16?'dark':i%2?'brown':'bark'),seed:s*1000+i*50+Math.round(y*4)+7,end:'log'+i%3,up}); y=y1; } }
    // eave fascia and gable trims
    beam(W,[s*hx,-hy,rzf(hx)-.55],[s*hx,hy,rzf(hx)-.55],.9,.45,{band:'tan',up:[s,0,0],seed:s+60});
    for(const y of [-hy-.05,hy+.05]) beam(W,add([s*(hx+.35),y,rzf(hx)-.2],mul(n,-.45)),add([s*.2,y,H+.25],mul(n,-.45)),1.55,.5,{band:'tan',up:[0,Math.sign(y),0],seed:s*7+y}); }
  beam(W,[0,-hy-.05,H-.05],[0,hy+.05,H-.05],1.5,.75,{band:'dark',up:[1,0,0],seed:70}); beam(W,[0,-hy,H-.4],[0,hy,H-.4],.75,1.3,{band:'tan',seed:71});
  // roof underside: tie beams and ridge beam inside
  for(const y of [-4.4,0,4.4]) beam(W,[-bx,y,E-.55],[bx,y,E-.55],.7,.7,{band:'dark',seed:y+80}); beam(W,[0,-by,H-1.8],[0,by,H-1.8],.7,.7,{band:'dark',seed:81});
  // sign under the gable
  prismY(W,{pts:arch(0,10.8,10.7,13.4,16.9,8),y:FY-.05,th:.6,dir:-1,band:'dark',seed:3}); prismY(W,{pts:arch(0,9.6,11.4,13.4,16.2,8),y:FY-.5,th:.25,dir:-1,band:'white',seed:4});
  for(const x of [-4.3,4.3]) bb(W,{at:[x,FY-.75,11.75],size:[.45,.3,.45],band:'dark'}); for(const x of [-2.2,2.2]) bb(W,{at:[x,FY-.75,15.0],size:[.45,.3,.45],band:'dark'});
  // awning, poles, lanterns
  awning(W,{x0:-6.6,x1:9.4,y:FY-.55,z:9.5,out:2.9,fall:1.45,lip:.8}); for(const x of [-6.4,9.2]) pole(W,{a:[x,FY-3.4,0],b:[x,FY-3.4,7.9],r:.28,sides:7,seed:x+2,caps:'log1'}); beam(W,[-6.6,FY-3.4,7.75],[9.4,FY-3.4,7.75],.5,.5,{band:'dark',seed:8});
  for(const x of [-bx-.7,bx+.7]){ beam(W,[x,FY-.1,5.2],[x,FY-1.5,5.2],.5,.35,{band:'dark',seed:x}); lamp(W,L,x,FY-1.3,5.35,1.05); }
  // counter
  beam(W,[.2,FY-1.05,3.05],[9.9,FY-1.05,3.05],2.35,.36,{band:'tan',seed:40}); vwallX(W,{x0:.5,x1:9.6,y:FY-1.9,z0:0,z1:2.9,seed:44,w:1.5,bands:['brown','dark','brown']}); vwallY(W,{y0:FY-1.9,y1:FY-.2,x:.35,z0:0,z1:2.9,dir:-1,seed:45,w:1.7}); vwallY(W,{y0:FY-1.9,y1:FY-.2,x:9.75,z0:0,z1:2.9,dir:1,seed:46,w:1.7});
  beam(W,[.3,FY-2.0,2.95],[9.8,FY-2.0,2.95],.5,.4,{band:'dark',up:[0,-1,0],seed:47}); beam(W,[.3,FY-2.0,.25],[9.8,FY-2.0,.25],.5,.4,{band:'dark',up:[0,-1,0],seed:48});
  // counter stock: fish crate, baskets, tins
  crt(W,{at:[2.0,FY-1.1,3.4],sx:2.4,sy:1.5,h:1.1,seed:3}); bb(S,{at:[2.0,FY-1.1,4.0],size:[2.1,1.2,.2],band:'snow'}); heap(W,S,(a,b,z)=>[2.0+a,FY-1.1+b,z],{sx:2.4,sy:1.5,z:4.2,seed:20});
  // the middle of the counter stays clear: the keeper stands inside the window (layout.js)
  for(const [x,y,n] of [[8.4,-1.25,3],[8.9,-.5,2],[7.9,-.6,1]]) for(let k=0;k<n;k++) tin(W,x,FY+y-.1,3.4+k*.42,['red','grey','white','tan'][(k+Math.round(x))%4],.55,.4);
  // back-room shelves with stock, left and right of the middle
  for(const [x0,x1] of [[-8.6,-1.2],[1.3,8.6]]) for(const [k,z] of [[0,3.6],[1,5.9],[2,8.0]]){ beam(W,[x0,by-.95,z-.14],[x1,by-.95,z-.14],.9,.3,{band:'tan',seed:k+x0}); stock(W,S,{x0,x1,y:by-.95,z,seed:k*7+Math.round(x0)+3}); }
  for(const [x0,x1] of [[-8.7,-1.2],[1.2,8.7]]) for(const x of [x0,x1]) beam(W,[x,by-.95,0],[x,by-.95,8.4],.4,.5,{band:'dark',seed:x});
  // inside: counter table, crate stack, hanging lantern
  bb(W,{at:[-4.2,2.0,0],size:[4.6,2,2.6],band:'brown',seed:3}); beam(W,[-6.7,2,2.7],[-1.7,2,2.7],2.4,.3,{band:'tan',seed:4}); crt(W,{at:[-7.7,-3.8,0],sx:2,sy:2,h:1.8,seed:8,rot:.2}); crt(W,{at:[-7.9,-3.6,1.8],sx:1.7,sy:1.7,h:1.5,seed:9,rot:-.2});
  rope(W,[[-3.4,-1,E-.5],[-3.4,-1,9.9]],.07,4); lamp(W,L,-3.4,-1,8.1,1.1); for(const x of [-6.2,-1.6]) tin(W,x+3,.6,2.7,'red',.5,.4);
  // rod rack on the front left
  for(const x of [-9.7,-6.6]) beam(W,[x,FY-1.55,0],[x,FY-1.55,5.4],.45,.45,{band:'dark',seed:x+2}); beam(W,[-9.8,FY-1.3,5.2],[-6.5,FY-1.3,5.2],.5,.5,{band:'dark',seed:5}); beam(W,[-9.8,FY-1.85,1.1],[-6.5,FY-1.85,1.1],.5,.5,{band:'dark',seed:6});
  for(let i=0;i<7;i++){ const xb=-9.3+i*.46, yb=FY-2.45+(i%2)*.15; rod(W,{base:[xb,yb,.2],top:[xb+(i%3-1)*.12,FY-.35,10.5-(i%2)*.8],seed:i+3}); }
  crt(W,{at:[-4.6,FY-1.55,0],sx:2.5,sy:2,h:1.5,seed:12,rot:.1}); bb(S,{at:[-4.6,FY-1.55,.9],size:[2.2,1.7,.25],band:'snow',rot:.1}); heap(W,S,(a,b,z)=>add([-4.6,FY-1.55,0],[...rz(a,b,.1),z]),{sx:2.5,sy:2,z:1.15,rot:.1,seed:50});
  basket(W,{at:[-10.5,FY-2.2,0],r:.95,h:1.1}); basketFish(W,S,{at:[-10.5,FY-2.2,0],bands:['snow','falls','coralorange']});
  barrelB(W,{at:[10.6,FY-1.2,0],seed:1}); barrelB(W,{at:[10.9,FY+.9,0],h:2.4,seed:2}); crt(W,{at:[10.6,FY-3.6,0],sx:2.3,sy:2.1,h:1.7,seed:14,rot:-.2}); bb(S,{at:[10.6,FY-3.6,1.0],size:[2,1.8,.25],band:'snow',rot:-.2}); heap(W,S,(a,b,z)=>add([10.6,FY-3.6,0],[...rz(a,b,-.2),z]),{sx:2.3,sy:2.1,z:1.25,rot:-.2,seed:71});
 },{collide:{},solids:[{at:[-9.5,0,0],size:[.9,13,11]},{at:[9.5,0,0],size:[.9,13,11]},{at:[0,6.5,0],size:[19,.9,11]},{at:[-7.8,-6.5,0],size:[3.4,.9,11]},{at:[-.2,-6.5,0],size:[1.8,.9,11]},{at:[5.1,-6.5-.9,0],size:[9.8,2.4,3.2]},{at:[-9.1,-6.5-1.6,0],size:[3,1.8,3]}],pics:[{icon:'bw-ico-rod',at:[-2.4,-7.31,13.4],face:[0,-1,0],h:3.3},{icon:'bluefin-tuna',at:[2.5,-7.31,13.4],face:[0,-1,0],h:3.3}],lights:[{at:[-10.2,-7.8,6.5],range:20,color:WARM},{at:[-3.4,-1,8.5],range:16,color:WARM}],spots:{door:[5,-10.6,0]}});

// ================= FishMarket =================
// sloped tray with a bed of ice and rows of fish
// fish lying on its flank: at = point on the bed under its middle, tilt = slope of the bed about x, flip = which way the back points. Body in M (its band), eye in E (wood sheet)
function pfish(M,E,{at,len=1.6,yaw=0,tilt=0,band='falls',flip=1}){ const t=p=>[p[0],p[1]*Math.cos(tilt)-p[2]*Math.sin(tilt),p[1]*Math.sin(tilt)+p[2]*Math.cos(tilt)], c=Math.cos(yaw), s=Math.sin(yaw), n=t([0,0,1]);
  fishy(M,E,{o:add(at,mul(n,len*.075)),f:t([c,s,0]),d:t([-s*flip,c*flip,0]),n,len,band}); }
// lumpy crushed ice: a bumpy sheet over a rectangle with its edges tucked down; h(x,y) = height of the bed under it
function iceBed(S,{x0,x1,y0,y1,h,nx=8,ny=6,amp=.14,seed=1,skirt=.3}){ const r=rng(seed), v=[], vu=[], f=[];
  for(let j=0;j<=ny;j++) for(let i=0;i<=nx;i++){ const ed=i===0||j===0||i===nx||j===ny, x=x0+(x1-x0)*i/nx+(ed?0:(r()-.5)*.18), y=y0+(y1-y0)*j/ny+(ed?0:(r()-.5)*.18); v.push([x,y,h(x,y)+(ed?.03:.1+r()*amp)]); vu.push([x*K*1.4+r()*.03,uvBand('snow',.12+.76*r())]); }
  const id=(i,j)=>j*(nx+1)+i; for(let j=0;j<ny;j++) for(let i=0;i<nx;i++) f.push([id(i,j),id(i+1,j),id(i+1,j+1),id(i,j+1)]);
  const rim=[]; for(let i=0;i<nx;i++) rim.push(id(i,0)); for(let j=0;j<ny;j++) rim.push(id(nx,j)); for(let i=nx;i>0;i--) rim.push(id(i,ny)); for(let j=ny;j>0;j--) rim.push(id(0,j));
  const o=v.length; rim.forEach(i=>{ v.push([v[i][0],v[i][1],v[i][2]-skirt]); vu.push([vu[i][0],uvBand('snow',.9)]); }); rim.forEach((a,k)=>{ const b=rim[(k+1)%rim.length]; f.push([b,a,o+k,o+(k+1)%rim.length]); });
  S.open(v,f,f.map(q=>q.map(i=>vu[i]))); }
function fishTray(W,S,{cx,y0=-2.9,y1=2.5,z0=2.9,z1=4.3,w=7.4,seed=1,rows=4,per=4}){ const r=rng(seed), zt=y=>z0+(z1-z0)*(y-y0)/(y1-y0);
  beam(W,[cx,y0,z0-.2],[cx,y1,z1-.2],w,.45,{band:'brown',seed}); for(const s of [-1,1]) beam(W,[cx+s*(w/2-.15),y0-.1,z0+.2],[cx+s*(w/2-.15),y1,z1+.2],.4,.7,{band:'dark',seed:seed+s,up:[s,0,0]});
  beam(W,[cx,y0+.1,z0+.1],[cx,y1-.1,z1+.1],w-.8,.3,{band:'dark',seed:seed+3}); // crushed ice and rows of puffed fish lying on it (W bands go in the wood mesh)
  const tl=Math.atan((z1-z0)/(y1-y0)); iceBed(S,{x0:cx-w/2+.42,x1:cx+w/2-.42,y0:y0+.15,y1:y1-.15,h:(x,y)=>zt(y)+.24,seed,amp:.16});
  for(let k=0;k<rows;k++){ const y=y0+.85+k*(y1-y0-1.6)/(rows-1); for(let i=0;i<per;i++){ const fl=(i+k)%2, x=cx-(per-1)/2*1.7+i*1.7+(r()-.5)*.15, b=['falls','coralorange','grey','red','coralpink','falls','grey','coralviolet'][Math.floor(r()*8)]; pfish(['grey','red'].includes(b)?W:S,W,{at:[x,y+(r()-.5)*.15,zt(y)+.4],len:1.6,yaw:(fl?Math.PI:0)+(r()-.5)*.2,tilt:tl,band:b,flip:fl?-1:1}); r(); r(); } } } // backs uphill, bellies to the buyer; the two spare draws keep the old mix of colours
piece('FishMarket',(W,N,L,S)=>{ const r=rng(5), hy=6.4, cxs=[-8.6,0,8.6], zA=[8.3,11.2,7.9], fall=2.0;
  // back wall and top beam
  vwallX(W,{x0:-12.9,x1:12.9,y:hy,z0:0,z1:7.4,dir:-1,w:1.85,seed:3}); beam(W,[-13.2,hy-.2,7.5],[13.2,hy-.2,7.5],.9,.7,{band:'dark',up:[0,-1,0],seed:2}); beam(W,[-13.1,hy-.25,.45],[13.1,hy-.25,.45],.7,.5,{band:'dark',up:[0,-1,0],seed:4});
  for(const x of [-12.9,-4.3,4.3,12.9]){ beam(W,[x,hy-.2,-.1],[x,hy-.2,Math.abs(x)<5?11.5:10.4],.9,.9,{band:'dark',seed:x+9}); }
  // front posts, side rails
  for(const [x,h] of [[-12.9,zA[0]-fall-.15],[-4.3,Math.max(zA[0],zA[1])-fall-.15],[4.3,Math.max(zA[1],zA[2])-fall-.15],[12.9,zA[2]-fall-.15]]){ pole(W,{a:[x,-5.5,0],b:[x,-5.5,h],r:.36,sides:8,seed:x+3,caps:'log1'}); }
  for(let k=0;k<3;k++){ const cx=cxs[k], z=zA[k];
    awning(W,{x0:cx-4.2,x1:cx+4.2,y:hy-.55,z,out:11.4,fall,lip:k===1?.4:.8}); beam(W,[cx-4.2,hy-.55,z+.05],[cx+4.2,hy-.55,z+.05],.55,.5,{band:'dark',seed:k+2});
    beam(W,[cx-4.2,-5.5,z-fall-.1],[cx+4.2,-5.5,z-fall-.1],.5,.5,{band:'dark',up:[0,-1,0],seed:k+12});
    fishTray(W,S,{cx,seed:k*11+3,per:4,rows:4,...(k===1&&{z1:3.3})});
    vwallX(W,{x0:cx-3.7,x1:cx+3.7,y:-2.95,z0:0,z1:3.0,dir:-1,w:1.85,seed:k*5+30,bands:['brown','dark','brown']}); beam(W,[cx-3.8,-3.1,3.05],[cx+3.8,-3.1,3.05],.45,.4,{band:'dark',up:[0,-1,0],seed:k}); for(const s of [-1,1]) beam(W,[cx+s*3.75,-2.8,0],[cx+s*3.75,2.4,0],.5,2.7,{band:'dark',up:[s,0,0],seed:k+s+20}); }
  // hanging fish on cords against the back wall
  for(let k=0;k<3;k++){ const cx=cxs[k]; rope(W,[[cx-3.9,hy-.6,6.5],[cx,hy-.6,6.05],[cx+3.9,hy-.6,6.5]],.07,4,k+3); for(let i=0;i<4;i++){ if(k===1&&(i===1||i===2)) continue; const x=cx-2.7+i*1.8, zz=6.5-.45*(1-Math.pow((x-cx)/3.9,2))*1+0; rope(W,[[x,hy-.62,zz+.1],[x,hy-.62,zz-.4]],.05,3,i+k); fish(S,{E:W,at:[x,hy-.95,zz-1.3],len:1.9,pitch:Math.PI/2,flip:-1,band:['snow','falls','coralorange','coralpink'][(i+k)%4]}); } }
  // hanging scale on the middle stall
  rope(W,[[0,-.6,zA[1]-fall*.55+.05],[0,-.6,8.0]],.08,4); bb(W,{at:[0,-.6,7.85],size:[.5,.5,.4],band:'dark'}); beam(W,[-1.9,-.6,7.7],[1.9,-.6,7.7],.28,.28,{band:'dark',seed:3}); bb(W,{at:[0,-.6,7.4],size:[.35,.35,.5],band:'dark'});
  for(const s of [-1,1]){ const x=s*1.8; bb(W,{at:[x,-.6,7.5],size:[.3,.3,.3],band:'dark'}); for(const dy of [-.45,.45]) rope(W,[[x,-.6,7.5],[x+s*.15,-.6+dy,6.0]],.04,3); rev(W,{profile:[[0,5.6],[1.0,5.6],[1.05,5.9],[.95,5.95],[0,5.75]],at:[x+s*.15,-.6,0],sides:10,band:s<0?'grey':'tan',reps:2}); rev(W,{profile:[[0,5.6],[.95,5.6]],at:[x+s*.15,-.6,0],sides:10,band:'dark',reps:2}); }
  // sign above the middle stall
  for(const s of [-1,1]) pole(W,{a:[s*2.9,hy-.4,7],b:[s*2.9,hy-.4,13.7],r:.26,sides:6,seed:s+9,caps:'log2'}); prismY(W,{pts:arch(0,6.6,11.75,12.9,14.1,8),y:hy-.1,th:.45,dir:-1,band:'dark',seed:3}); prismY(W,{pts:arch(0,5.8,12.05,12.9,13.7,8),y:hy-.5,th:.2,dir:-1,band:'white',seed:4});
  // crates, barrels and baskets at the ends
  fishCrate(W,S,-12.1,-1.5,.1,4,2.6,2.2); crt(W,{at:[-12.0,-4.2,0],sx:2.2,sy:2.2,h:1.7,seed:6,rot:-.2}); crt(W,{at:[-12.0,-4.2,1.7],sx:1.9,sy:1.9,h:1.4,seed:7,rot:.2}); barrelB(W,{at:[12.1,-2,0],seed:1}); barrelB(W,{at:[12,-.1,0],h:2.4,seed:2}); fishCrate(W,S,12.1,-4.2,-.2,9,2.6,2.2);
  basket(W,{at:[-4.3,-4.6,0],r:1,h:1.1}); basketFish(W,S,{at:[-4.3,-4.6,0],bands:['falls','snow','coralorange']}); basket(W,{at:[4.3,-4.6,0],r:1,h:1.1,band:'brown'}); basketFish(W,S,{at:[4.3,-4.6,0],bands:['coralpink','snow','falls']});
  barrelB(W,{at:[-12.2,3.9,0],seed:4}); barrelB(W,{at:[12.2,3.7,0],seed:5,h:2.3}); crt(W,{at:[-11.6,5.2,0],sx:2.2,sy:2,h:1.7,seed:15}); crt(W,{at:[11.6,5.2,0],sx:2.2,sy:2,h:1.7,seed:16});
 },{solids:[{at:[0,6.4,0],size:[26,.9,8]},{at:[-8.6,-.2,0],size:[7.6,5.8,3.2]},{at:[0,-.2,0],size:[7.6,5.8,3.2]},{at:[8.6,-.2,0],size:[7.6,5.8,3.2]},{at:[-12.9,-5.5,0],size:[.8,.8,6]},{at:[-4.3,-5.5,0],size:[.8,.8,6]},{at:[4.3,-5.5,0],size:[.8,.8,6]},{at:[12.9,-5.5,0],size:[.8,.8,6]}],pics:[{icon:'bw-ico-sell',at:[0,5.4,12.85],face:[0,-1,0],h:1.7}],spots:{door:[0,-6.8,0]}});

// ================= SurfShack =================
// surfboard standing on its tail and leaning (lean about x, then yaw about z)
function surf(M,St,{at,len=6.4,w=2.1,lean=.17,yaw=0,band='red',stripe='white',seed=1}){ const pts=[], n=12, hw=u=>w/2*Math.sqrt(Math.max(0,1-Math.pow(Math.abs(u-.42)/(u<.42?.46:.6),u<.42?2:1.7)));
  for(let i=0;i<=n;i++){ const u=i/n; pts.push([hw(u),u*len]); } for(let i=n;i>=0;i--){ const u=i/n; pts.push([-hw(u),u*len]); }
  const ca=Math.cos(lean), sa=Math.sin(lean), cy=Math.cos(yaw), sy=Math.sin(yaw), place=p=>{ const y1=p[1]*ca+p[2]*sa, z1=-p[1]*sa+p[2]*ca; return [at[0]+p[0]*cy-y1*sy,at[1]+p[0]*sy+y1*cy,at[2]+z1]; };
  prismY(M,{pts:pts.slice(0,-1).filter((_,i)=>i!==n+1||true),y:0,th:.42,dir:1,band,seed,place}); for(const sx of [-.26,.26]) prismY(St,{pts:[[sx-.13,.8],[sx+.13,.8],[sx+.13,len-1.2],[sx-.13,len-1.2]],y:-.01,th:.06,dir:-1,band:stripe,seed:seed+1,place}); }
// string of small flags from a to b
function bunting(W,{a,b,drop=1,n=9,seed=1,bands=['red','white','tan','red','white','brown']}){ const f=t=>[a[0]+(b[0]-a[0])*t,a[1]+(b[1]-a[1])*t,a[2]+(b[2]-a[2])*t-drop*4*t*(1-t)], pts=[...Array(9).keys()].map(i=>f(i/8)); rope(W,pts,.07,4,seed);
  const d=norm(sub(b,a)); for(let i=1;i<=n;i++){ const t=i/(n+1), p=f(t), fl=bands[i%bands.length], h=1.25; const v=[add(p,mul(d,-.55)),add(p,mul(d,.55)),add(p,[0,0,-h])], V=q=>uvBand(fl,q); W.open(v,[[0,1,2]],[[[0,V(.2)],[1.1*K*4,V(.2)],[.55*K*4,V(.85)]]]); } }
piece('SurfShack',(W,N,L,S)=>{ const E=7.2, H=14.6, bx=9, hx=10.5, hy=7.3, yf=-5.4, yb=5.4, m=(H-E)/bx, rzf=x=>H-m*Math.abs(x), th=Math.atan(m), sn=Math.sin(th), cs=Math.cos(th), r=rng(11);
  deck(W,[[[-bx+.1,yf+.1],[bx-.1,yf+.1],[bx-.1,hy-.1],[-bx+.1,hy-.1]]],.14,{w:1.9,max:13,seed:4,th:.4});
  // walls: back, sides, front-left, gables
  vwallX(W,{x0:-bx,x1:bx,y:yb,z0:0,z1:E,dir:1,seed:21}); vwallY(W,{y0:yf,y1:yb,x:-bx,z0:0,z1:E,dir:-1,seed:22}); vwallY(W,{y0:yf,y1:yb,x:bx,z0:0,z1:E,dir:1,seed:23});
  vwallX(W,{x0:-bx,x1:-3.4,y:yf,z0:0,z1:E,dir:-1,seed:24}); for(const [y,dir,sd] of [[yf,-1,25],[yb,1,26]]) vwallX(W,{x0:-bx,x1:bx,y,z0:E-.1,dir,seed:sd,w:1.3,top:(x,w)=>rzf(Math.abs(x)-w*.1)-1.15,bands:['tan','brown','dark','tan']});
  for(const sx of [-1,1]) for(const y of [yf,yb]) beam(W,[sx*bx,y,-.1],[sx*bx,y,E],1.1,1.1,{band:'dark',seed:sx+y});
  beam(W,[-3.4,yf,-.1],[-3.4,yf,E],1.0,1.0,{band:'dark',seed:5}); beam(W,[-3.5,yf-.05,7.0],[bx,yf-.05,7.0],.7,.8,{band:'dark',up:[0,-1,0],seed:6});
  // front porch posts and header
  for(const x of [-3.3,2.9,9.1]) pole(W,{a:[x,-7,0],b:[x,-7,7.4],r:.5,sides:8,seed:x+4,taper:.92}); beam(W,[-3.6,-7,7.1],[9.4,-7,7.1],.7,.9,{band:'dark',up:[0,-1,0],seed:3}); for(const x of [-3.3,2.9,9.1]) coil(W,{R:.5,r:.14,turns:2,at:[x,-7,5.3],seed:x+9,step:8});
  // counter
  beam(W,[-3.4,-6.3,3.25],[6.4,-6.3,3.25],2.2,.36,{band:'tan',seed:3}); vwallX(W,{x0:-3.2,x1:6.3,y:-7.35,z0:0,z1:3.1,dir:-1,seed:31,w:1.6,bands:['brown','dark','tan']}); beam(W,[-3.3,-7.45,3.1],[6.4,-7.45,3.1],.45,.4,{band:'dark',up:[0,-1,0],seed:2}); beam(W,[-3.3,-7.45,.25],[6.4,-7.45,.25],.45,.4,{band:'dark',up:[0,-1,0],seed:3});
  beam(W,[6.35,-7.2,0],[6.35,-5.5,0],.5,2.9,{band:'dark',up:[1,0,0],seed:4}); beam(W,[-3.3,-7.2,0],[-3.3,-5.5,0],.5,2.9,{band:'dark',up:[-1,0,0],seed:5});
  // counter stock: towels, wax tins, a rack of small things
  // the counter left of the middle porch post stays clear for the keeper; towels, wax and tins sit right of it
  for(let i=0;i<2;i++) bb(S,{at:[3.7+i*.95,-6.4,3.45],size:[.85,.7,.35+i%2*.2],band:['falls','coralpink'][i],seed:i+3}); for(let k=0;k<2;k++) tin(W,6.0,-6.5,3.45+k*.4,k%2?'white':'red',.5,.4);
  bb(S,{at:[5.55,-6.25,3.45],size:[.6,.9,.5],band:'coralviolet'});
  // back wall shelves
  for(const [x0,x1] of [[-8.4,-3.8],[-3.2,8.4]]) for(const [k,z] of [[0,3.5],[1,5.5]]){ beam(W,[x0,yb-.95,z-.14],[x1,yb-.95,z-.14],.9,.3,{band:'tan',seed:k+x0}); stock(W,S,{x0,x1,y:yb-.95,z,seed:k*5+Math.round(x0)+8}); }
  bb(W,{at:[-6,2.2,0],size:[4.2,2,2.6],band:'brown',seed:3}); beam(W,[-8.2,2.2,2.7],[-3.8,2.2,2.7],2.3,.3,{band:'tan',seed:4});
  // roof: thatch slabs, tufts, fringe
  for(const s of [-1,1]){ const n=[s*sn,0,cs], d=[s*cs,0,-sn], P=x=>add([s*x,0,rzf(x)],mul(n,-.55)); hexa(N,(()=>{ const a=P(hx+.3), b=P(0), q=[]; for(const e of [a,b]) for(const [i,j] of E4) q.push(add(e,add([0,i*hy,0],mul(n,j*.4)))); return q; })(),'thatch',s+3);
    // tuft rows from the eave up; second layer offset; ragged drooping rim at the eave
    for(let lay=0;lay<1;lay++) for(let i=0;i<11;i++){ const x=8.7-i*.85-lay*.45; if(x<.1) continue; const cnt=Math.round(2*hy/.95); for(let k=0;k<=cnt;k++){ const y=-hy+.2+k*((2*hy-.4)/cnt)+(lay?.55:0)+(i%2)*.4; if(Math.abs(y)>hy-.1) continue; const low=i===0&&lay===0; tuftAt(N,{p:add([s*x,y,rzf(x)],mul(n,.12+lay*.08)),d:norm(add(d,[0,0,low?-.2:-.03])),s:[0,1,0],w:1.45,l:low?3.4+r()*.9:3.0+r()*.8,droop:low?1.3+r()*.7:.5+r()*.5,seed:s*500+lay*200+i*30+k,band:'thatch'}); } }
    for(let k=0;k<=18;k++){ const y=-hy+.3+k*(2*hy-.6)/18; tuftAt(N,{p:[s*9.7,y,rzf(9.7)-.1],d:norm([s*.62,0,-.78]),s:[0,1,0],w:1.0,l:1.6+r()*1.0,droop:1.0+r()*.9,seed:s*900+k,band:'thatch'}); } }
  for(const y of [-1,1]) for(let i=0;i<10;i++){ for(const s of [-1,1]){ const x=9.6-i*.95; tuftAt(N,{p:[s*x,y*(hy-.15),rzf(x)+.05],d:norm([s*.45,y*.6,-.55]),s:[1,0,0],w:1.1,l:1.0+r()*.8,droop:.5+r()*.5,seed:y*s*300+i+2000,band:'thatch'}); } }
  tube(N,{path:[...Array(9).keys()].map(i=>[0,-hy-.3+i*(2*hy+.6)/8,H+.15]),r:1.0,sides:8,band:'thatch',around:3,pong:true,seed:3}); for(const y of [-hy-.3,hy+.3]) tuftAt(N,{p:[0,y,H+.1],d:norm([0,Math.sign(y)*.8,-.5]),s:[1,0,0],w:2.0,l:1.8,droop:.7,seed:y+400,band:'thatch'});
  // rafters inside
  for(const y of [-4.2,0,4.2]) beam(W,[-bx,y,E-.5],[bx,y,E-.5],.7,.7,{band:'dark',seed:y+9}); beam(W,[0,yf,H-2.3],[0,yb,H-2.3],.7,.7,{band:'dark',seed:3});
  // sign
  prismY(W,{pts:arch(0,8.4,7.5,9.6,11.7,8),y:yf-.05,th:.6,dir:-1,band:'dark',seed:3}); prismY(W,{pts:arch(0,7.4,7.9,9.6,11.2,8),y:yf-.5,th:.22,dir:-1,band:'white',seed:4});
  // surfboards on the left, one on the right
  surf(W,W,{at:[-7.9,-6.6,0],len:6.6,w:2.2,band:'red',stripe:'white',seed:3,lean:.17,yaw:.04}); surf(W,W,{at:[-5.85,-6.45,0],len:6.2,w:2.1,band:'white',stripe:'red',seed:5,lean:.15,yaw:-.03}); surf(S,W,{at:[-4.0,-6.4,0],len:5.8,w:2.0,band:'falls',stripe:'white',seed:7,lean:.14,yaw:.02});
  surf(W,W,{at:[9.55,-2.0,0],len:5.2,w:1.9,band:'cloth',stripe:'dark',seed:9,lean:.17,yaw:Math.PI/2});
  // bunting only over the right bay: the keeper serves through the left one
  bunting(W,{a:[2.9,-7.15,7.0],b:[9.1,-7.15,7.0],drop:.9,n:6,seed:3});
  barrelB(W,{at:[10.6,2.5,0],seed:2});
 },{solids:[{at:[-9,0,0],size:[.9,11,7.5]},{at:[9,0,0],size:[.9,11,7.5]},{at:[0,5.4,0],size:[18,.9,7.5]},{at:[-6.2,-5.4,0],size:[5.6,.9,7.5]},{at:[1.5,-6.6,0],size:[9.9,1.8,3.2]},{at:[-7.0,-6.3,0],size:[4.6,1.6,4]}],pics:[{icon:'ride-surfboard',at:[0,-6.2,9.5],face:[0,-1,0],h:3.0}],spots:{door:[1.5,-9.2,0]}});

// ================= GiftHut =================
// wrapped gift box: body in W or S, ribbon cross and bow in W
function gift(W,S,{at,size:[sx,sy,sz],band='coralpink',rib='white',rot=0,seed=1}){ const M=['red','white','tan','brown','dark'].includes(band)?W:S, c=Math.cos(rot), s=Math.sin(rot), P=(x,y,z)=>[at[0]+x*c-y*s,at[1]+x*s+y*c,at[2]+z];
  bb(M,{at,size:[sx,sy,sz],band,rot,seed}); bb(W,{at:at,size:[.24,sy+.08,sz+.08],band:rib,rot,seed:seed+1}); bb(W,{at:at,size:[sx+.08,.24,sz+.08],band:rib,rot,seed:seed+2});
  bb(W,{at:P(-.3,0,sz+.06),size:[.55,.3,.35],band:rib,rot:rot+.5,seed:seed+3}); bb(W,{at:P(.3,0,sz+.06),size:[.55,.3,.35],band:rib,rot:rot-.5,seed:seed+4}); }
// courses of rough grey stone blocks along a straight wall from a to b (same z base), seen from the side `n` (unit, outward)
function stoneWall(N,{a,b,h=4.6,rows=4,th=1.0,seed=1}){ const r=rng(seed), L=Math.hypot(b[0]-a[0],b[1]-a[1]), d=[(b[0]-a[0])/L,(b[1]-a[1])/L], rot=Math.atan2(d[1],d[0]), rh=h/rows;
  for(let k=0;k<rows;k++){ let t=(k%2?r()*.9:0)-.0; let pos=0; while(pos<L-.05){ let l=1.5+r()*1.2; if(L-pos-l<.9) l=L-pos; const c=pos+l/2, z=k*rh, t0=r()*.7; bb(N,{at:[a[0]+d[0]*c,a[1]+d[1]*c,z],size:[l-.06,th*(.9+r()*.12),rh-.04+(r()-.5)*.1],band:'rock',rot:rot+(r()-.5)*.03,seed:seed*50+k*9+Math.round(pos*3),vr:[t0,t0+.25]}); pos+=l; } } }
piece('GiftHut',(W,N,L,S)=>{ const bx=6.8, by=4.2, zs=4.4, E=9.2, r=rng(4);
  deck(W,[[[-bx+.2,-by+.2],[bx-.2,-by+.2],[bx-.2,by-.2],[-bx+.2,by-.2]]],.14,{w:1.9,max:13,seed:5,th:.4});
  // stone lower walls: back, sides and the front corners
  stoneWall(N,{a:[-bx,by],b:[bx,by],seed:1,th:1.0}); stoneWall(N,{a:[-bx,-by],b:[-bx,by],seed:2,th:1.0}); stoneWall(N,{a:[bx,-by],b:[bx,by],seed:3,th:1.0}); stoneWall(N,{a:[-bx,-by],b:[-4.3,-by],seed:4,th:1.0}); stoneWall(N,{a:[4.3,-by],b:[bx,-by],seed:5,th:1.0});
  // upper wood walls
  vwallX(W,{x0:-bx,x1:bx,y:by+.5,z0:zs,z1:E,dir:1,seed:11}); vwallY(W,{y0:-by,y1:by,x:-bx-.5,z0:zs,z1:E,dir:-1,seed:12}); vwallY(W,{y0:-by,y1:by,x:bx+.5,z0:zs,z1:E,dir:1,seed:13}); vwallX(W,{x0:-bx,x1:-4.3,y:-by-.5,z0:zs,z1:E,dir:-1,seed:14}); vwallX(W,{x0:4.3,x1:bx,y:-by-.5,z0:zs,z1:E,dir:-1,seed:15});
  vwallX(W,{x0:-4.3,x1:4.3,y:-by-.5,z0:7.7,z1:E,dir:-1,seed:16}); for(const [x0,x1] of [[-bx-.5,-4.3],[4.3,bx+.5]]) beam(W,[x0,-by-.55,zs],[x1,-by-.55,zs],.6,.7,{band:'dark',up:[0,-1,0],seed:2});
  // posts
  for(const sx of [-1,1]) for(const sy of [-1,1]) pole(W,{a:[sx*(bx+.4),sy*(by+.4),-.1],b:[sx*(bx+.4),sy*(by+.4),E+.5],r:.55,sides:8,seed:sx*3+sy+9,taper:.94}); for(const x of [-4.3,4.3]) pole(W,{a:[x,-by-.6,-.1],b:[x,-by-.6,E],r:.5,sides:8,seed:x+3,taper:.94});
  beam(W,[-4.6,-by-.62,7.7],[4.6,-by-.62,7.7],.9,.8,{band:'dark',up:[0,-1,0],seed:3}); for(const x of [-4.3,4.3]) coil(W,{R:.5,r:.14,turns:2,at:[x,-by-.6,3.7],seed:x+9,step:8});
  // counter
  beam(W,[-4.4,-by-1.15,3.15],[4.4,-by-1.15,3.15],2.2,.36,{band:'tan',seed:3}); vwallX(W,{x0:-4.2,x1:4.2,y:-by-2.25,z0:0,z1:3.0,dir:-1,seed:21,w:1.7,bands:['brown','dark','tan']}); beam(W,[-4.3,-by-2.3,3.0],[4.3,-by-2.3,3.0],.45,.4,{band:'dark',up:[0,-1,0],seed:2}); beam(W,[-4.3,-by-2.3,.25],[4.3,-by-2.3,.25],.45,.4,{band:'dark',up:[0,-1,0],seed:3});
  for(const sx of [-1,1]) beam(W,[sx*4.25,-by-2.3,0],[sx*4.25,-by-.1,0],.5,2.9,{band:'dark',up:[sx,0,0],seed:sx+8});
  // gifts on the counter and shelves
  const cols=[['coralpink','white'],['falls','red'],['coralviolet','white'],['coralorange','red'],['brickred','white'],['red','white'],['falls','white']];
  [[-3.4,-by-1.2,.2],[-2.1,-by-1.15,.4],[2.2,-by-1.15,.45],[3.4,-by-1.2,.2]].forEach(([x,y,rr],i)=>{ gift(W,S,{at:[x,y,3.5],size:[1.1,1.1,1.0+i%2*.5],band:cols[i+(i>1)][0],rib:cols[i+(i>1)][1],rot:rr,seed:i*3+1}); }); gift(W,S,{at:[-3.3,-by-1.2,4.5],size:[.9,.9,.8],band:'falls',rib:'white',rot:.5,seed:70}); gift(W,S,{at:[3.3,-by-1.15,4.5],size:[.85,.85,.8],band:'coralpink',rib:'red',rot:-.3,seed:71});
  for(const [k,z] of [[0,3.6],[1,5.7]]){ beam(W,[-bx+.7,by-.6,z-.14],[bx-.7,by-.6,z-.14],1.0,.3,{band:'tan',seed:k+3}); let x=-bx+1.3; let i=0; while(x<bx-1){ const w=.9+r()*.5, h=.8+r()*.7, c=cols[(i+k*3)%cols.length]; gift(W,S,{at:[x,by-.6,z],size:[w,.9,h],band:c[0],rib:c[1],rot:(r()-.5)*.2,seed:k*40+i+5}); x+=w+.4; i++; } }
  // awning
  awning(W,{x0:-4.6,x1:4.6,y:-by-.72,z:9.0,out:2.2,fall:.6,lip:.5}); for(const x of [-4.4,4.4]) pole(W,{a:[x,-by-2.9,0],b:[x,-by-2.9,8.4],r:.26,sides:7,seed:x+2,caps:'log1'}); beam(W,[-4.6,-by-2.9,8.2],[4.6,-by-2.9,8.2],.5,.5,{band:'dark',seed:3});
  // flat roof: slab, planks, fascia, railing
  bb(W,{at:[0,0,E-.1],size:[2*bx+1.8,2*by+2.0,.8],band:'dark',seed:3}); deck(W,[[[-bx-.8,-by-.9],[bx+.8,-by-.9],[bx+.8,by+.9],[-bx-.8,by+.9]]],E+.9,{w:1.8,max:13,seed:6,th:.4});
  for(const sy of [-1,1]) beam(W,[-bx-.9,sy*(by+1.0),E-.1],[bx+.9,sy*(by+1.0),E-.1],.9,.55,{band:'tan',up:[0,sy,0],seed:sy+5}); for(const sx of [-1,1]) beam(W,[sx*(bx+.9),-by-1.0,E-.1],[sx*(bx+.9),by+1.0,E-.1],.9,.55,{band:'tan',up:[sx,0,0],seed:sx+7});
  const rp=[]; for(let i=0;i<=4;i++) rp.push([-bx-.45+i*(2*bx+.9)/4,-by-.55]); for(let i=0;i<=4;i++) rp.push([-bx-.45+i*(2*bx+.9)/4,by+.55]); for(const y of [-by*.3,by*.3]) { rp.push([-bx-.45,y]); rp.push([bx+.45,y]); }
  for(const [x,y] of rp) if(!(y<0&&Math.abs(x)<3.6)) pole(W,{a:[x,y,E+.9],b:[x,y,E+3.7],r:.22,sides:6,seed:x*3+y,caps:'log2'});
  for(const sy of [-1,1]) for(const z of [E+3.3,E+2.0]) if(sy>0) beam(W,[-bx-.45,sy*(by+.55),z],[bx+.45,sy*(by+.55),z],.3,.3,{band:'dark',seed:z});
  for(const z of [E+3.3,E+2.0]){ for(const sx of [-1,1]) beam(W,[sx*(bx+.45),-by-.55,z],[sx*(bx+.45),by+.55,z],.3,.3,{band:'dark',seed:z+sx}); for(const sx of [-1,1]) beam(W,[sx*(bx+.45),-by-.55,z],[sx*3.6,-by-.55,z],.3,.3,{band:'dark',seed:z+sx+2}); }
  // sign on the roof front
  for(const x of [-2.8,2.8]) pole(W,{a:[x,-by-.55,E+.9],b:[x,-by-.55,E+4.6],r:.26,sides:6,seed:x+9,caps:'log2'}); prismY(W,{pts:arch(0,6.6,E+1.1,E+3.1,E+4.8,8),y:-by-.5,th:.45,dir:-1,band:'dark',seed:3}); prismY(W,{pts:arch(0,5.8,E+1.45,E+3.1,E+4.3,8),y:-by-.95,th:.2,dir:-1,band:'white',seed:4});
  // crates with ribbons at the sides
  crt(W,{at:[-6.2,-by-1.8,0],sx:2.4,sy:2.2,h:1.8,seed:3,rot:.15}); gift(W,S,{at:[-6.2,-by-1.8,1.4],size:[1.5,1.3,1.1],band:'falls',rib:'red',rot:.4,seed:40}); gift(W,S,{at:[-6.2,-by-1.8,2.5],size:[1.0,.9,.8],band:'coralpink',rib:'white',rot:.1,seed:41});
  crt(W,{at:[6.3,-by-1.9,0],sx:2.4,sy:2.2,h:1.8,seed:5,rot:-.2}); gift(W,S,{at:[6.1,-by-1.9,1.4],size:[1.4,1.3,1.0],band:'coralviolet',rib:'white',rot:-.2,seed:42}); gift(W,S,{at:[6.6,-by-1.7,2.4],size:[.9,.9,.9],band:'coralorange',rib:'red',rot:.5,seed:43});
 },{solids:[{at:[-7.3,0,0],size:[.9,9.6,9]},{at:[7.3,0,0],size:[.9,9.6,9]},{at:[0,4.7,0],size:[15,.9,9]},{at:[-5.55,-4.7,0],size:[3.4,.9,9]},{at:[5.55,-4.7,0],size:[3.4,.9,9]},{at:[0,-5.9,0],size:[8.8,2.4,3.2]}],pics:[{icon:'ui-gift',at:[0,-5.42,12.7],face:[0,-1,0],h:3.0}],spots:{door:[0,-8.4,0]}});

// ================= TikiBar =================
const polar=(r,a,z=0)=>[Math.cos(a)*r,Math.sin(a)*r,z];
function mug(W,x,y,z){ rev(W,{profile:[[0,z],[.3,z],[.36,z+.5],[.31,z+.5],[.26,z+.08],[0,z+.08]],at:[x,y,0],sides:7,band:'tan',reps:2}); }
function ball(M,x,y,z,r,band){ rev(M,{profile:[[0,z-r],[r*.7,z-r*.7],[r,z],[r*.7,z+r*.7],[0,z+r]],at:[x,y,0],sides:8,band,reps:1,caps:false}); }
piece('TikiBar',(W,N,L,S)=>{ const r=rng(9), ri=3.0, ro=4.0, post=5.3, D=1.6, E=6.0+D; /* nothing overhead hangs below 6.5 */ const gapA=Math.PI/2, gapW=.5;
  // floor disc of slats
  // posts, ring beam
  const pa=[...Array(6).keys()].map(i=>i*Math.PI/3); for(const a of pa){ const [x,y]=polar(post,a); pole(W,{a:[x,y,-.1],b:[x,y,E],r:.52,sides:8,seed:a*7+3,taper:.92}); coil(W,{R:.52,r:.14,turns:2,at:[x,y,5.1+D],seed:a*9+2,step:8}); }
  for(let i=0;i<6;i++){ const a=polar(post,pa[i],E-.5), b=polar(post,pa[(i+1)%6],E-.5); beam(W,a,b,.8,.7,{band:'dark',seed:i+3}); beam(W,polar(post,pa[i],E-.4),[0,0,E+2.4],.5,.5,{band:'brown',seed:i+9}); }
  // round counter: boards around the outside except at the back
  const nseg=22; for(let i=0;i<nseg;i++){ const a0=i/nseg*TAU, a1=(i+1)/nseg*TAU, am=(a0+a1)/2; if(Math.abs(Math.atan2(Math.sin(am-gapA),Math.cos(am-gapA)))<gapW) continue; const R0=ro, p=polar(R0+.02,am), chord=2*R0*Math.sin(Math.PI/nseg);
    slat(W,[p[0],p[1],0],[p[0],p[1],3.1],chord-.05,{th:.32,band:['brown','dark','tan','brown'][i%4],seed:i*3+4,end:'saw'+i%3,up:[Math.cos(am),Math.sin(am),0]});
    hexa(W,[polar(ri,a0,3.05),polar(ro+.4,a0,3.05),polar(ro+.4,a1,3.05),polar(ri,a1,3.05),polar(ri,a0,3.45),polar(ro+.4,a0,3.45),polar(ro+.4,a1,3.45),polar(ri,a1,3.45)],'tan',i+2);
  }
  // counter end caps at the gap
  for(const s of [-1,1]){ const a=gapA+s*gapW; for(const rr of [ro]) beam(W,polar(ri,a,0),polar(ro+.45,a,0),.6,.001,{band:'dark',seed:3}); }
  // stock on the counter and a barrel inside
  for(let i=0;i<5;i++){ const a=-Math.PI/2+(i-2)*.28, [x,y]=polar(3.5,a); mug(W,x,y,3.45); } for(const [a,c] of [[-1.9,'coralorange'],[-1.3,'coralpink'],[-.75,'coralorange'],[.1,'falls']]){ const [x,y]=polar(3.45,a); ball(S,x,y,3.45+.55,.55,c); }
  for(const [a,b] of [[3.4,'falls'],[3.7,'coralviolet'],[4.0,'coralorange']]){ const [x,y]=polar(3.35,a); bb(S,{at:[x,y,3.45],size:[.45,.45,1.25],band:b,seed:a}); bb(W,{at:[x,y,4.7],size:[.2,.2,.3],band:'tan'}); }
  barrelB(W,{at:[-.6,1.5,0],seed:3}); crt(W,{at:[1.3,2.0,0],sx:1.8,sy:1.8,h:1.4,seed:5,rot:.3}); for(const [x,y] of [[.2,-.4],[-1.4,.6]]) bb(W,{at:[x,y,0],size:[1.2,1.2,.2],band:'dark'});
  // stools outside the counter
  for(const a of [Math.PI*7/6,Math.PI*3/2,Math.PI*11/6,Math.PI*5/6]){ const [x,y]=polar(4.85,a); rev(W,{profile:[[0,2.25],[.85,2.25],[.9,2.1],[.85,1.95],[0,1.95]],at:[x,y,0],sides:10,band:'brown',reps:3,caps:true}); for(let k=0;k<3;k++){ const b=k*TAU/3+a; beam(W,[x+Math.cos(b)*.5,y+Math.sin(b)*.5,1.95],[x+Math.cos(b)*.78,y+Math.sin(b)*.78,0],.2,.2,{band:'dark',seed:k+3}); } }
  // thatched cone roof in two tiers
  const tilt=(z,ang,rows,l,seedb,w,dr=.4,dv=.5)=>{ for(let i=0;i<rows.length;i++){ const rr=rows[i], n=Math.max(5,Math.round(TAU*rr/(w*.8))); for(let k=0;k<n;k++){ const a=k/n*TAU+(i%2)*(.5*TAU/n)+r()*.05, c=Math.cos(a), s=Math.sin(a), ca=Math.cos(ang), sa=Math.sin(ang); tuftAt(N,{p:[c*rr,s*rr,z(rr)+.1],d:[c*ca,s*ca,-sa],s:[-s,c,0],w,l:l+r()*.5,droop:dr+r()*dv,seed:seedb+i*100+k,band:'thatch'}); } } };
  const rim=(rr,z,ang,n,w,l,seedb)=>{ for(let k=0;k<n;k++){ const a=k/n*TAU+r()*.05, ca=Math.cos(ang), sa=Math.sin(ang); tuftAt(N,{p:[Math.cos(a)*rr,Math.sin(a)*rr,z(rr)-.1],d:[Math.cos(a)*ca,Math.sin(a)*ca,-sa],s:[-Math.sin(a),Math.cos(a),0],w,l:l+r()*.3,droop:.2+r()*.25,seed:seedb+k,band:'thatch'}); } };
  const z1=rr=>E+(5.9-rr)*(2.4/3.5), a1=Math.atan(2.4/3.5), z2=rr=>9.0+D+(3.7-rr)*(3.0/3.7), a2=Math.atan(3/3.7);
  rev(N,{profile:[[5.9,E],[2.4,8.4+D]],at:[0,0,0],sides:20,band:'thatch',reps:3}); tilt(z1,a1,[3.9,3.2,2.6],2.7,100,1.3,.15,.3); rim(5.0,z1,a1,40,1.0,.9,500);
  rev(W,{profile:[[2.5,8.2+D],[2.5,9.5+D]],at:[0,0,0],sides:12,band:'dark',reps:3}); rev(N,{profile:[[3.7,9.0+D],[0,12.0+D]],at:[0,0,0],sides:16,band:'thatch',reps:3}); tilt(z2,a2,[2.3,1.7,1.1,.5],2.4,900,1.15); rim(3.1,z2,a2,26,.9,1.0,1500);
  pole(W,{a:[0,0,11.8+D],b:[0,0,12.6+D],r:.2,sides:6,band:'tan',caps:'saw0',seed:3}); rev(W,{profile:[[0,12.4+D],[.38,12.6+D],[.2,12.95+D],[0,13.2+D]],at:[0,0,0],sides:8,band:'red',reps:2});
 },{solids:[{at:[0,0,0],size:[8.4,8.4,3.4]}],spots:{door:[0,-7.4,0]}});

// ================= Lighthouse =================
piece('Lighthouse',(W,N,L,S)=>{ const rT=z=>5.05-(z-1.2)*(1.35/22.1), SD=24, bands=[[1.2,6.2,'brickwhite'],[6.2,12,'brickred'],[12,17.6,'brickwhite'],[17.6,23.4,'brickred']];
  // plinth
  rev(N,{profile:[[0,0],[5.9,0],[5.9,.9],[5.5,1.25],[0,1.25]],at:[0,0,0],sides:20,band:'rock',reps:3,caps:true});
  // brick tower in rings: 3 per colour band
  for(const [z0,z1,b] of bands){ const n=3; for(let k=0;k<n;k++){ const a=z0+(z1-z0)*k/n, c=z0+(z1-z0)*(k+1)/n; rev(S,{profile:[[rT(a)+(k===0?.04:0),a],[rT(c),c]],at:[0,0,0],sides:SD,band:b,reps:3,u0:k*.17}); } }
  rev(S,{profile:[[rT(23.4),23.4],[rT(23.4)+.2,23.4],[rT(23.4)+.2,23.0]],at:[0,0,0],sides:SD,band:'brickred',reps:3}); for(const z of [6.2,12,17.6]) rev(W,{profile:[[rT(z)+.22,z-.18],[rT(z)+.22,z+.18]],at:[0,0,0],sides:SD,band:'tan',reps:4});
  // gallery floor, corbels, railing
  rev(W,{profile:[[0,23.0],[6.1,23.0],[6.55,23.5],[6.55,24.0],[6.2,24.25],[0,24.25]],at:[0,0,0],sides:20,band:'brown',reps:4,caps:true}); rev(W,{profile:[[3.5,24.2],[6.35,24.26]],at:[0,0,0],sides:20,band:'tan',reps:4});
  for(let i=0;i<10;i++){ const a=i/10*TAU+.15; beam(W,polar(4.4,a,21.6),polar(6.0,a,22.9),.6,.5,{band:'dark',up:[0,0,1],seed:i+2}); }
  const nr=18; for(let i=0;i<nr;i++){ const a0=i/nr*TAU, a1=(i+1)/nr*TAU, p=polar(6.15,a0); bb(W,{at:[p[0],p[1],24.2],size:[.42,.42,3.0],band:'dark',seed:i+4}); for(const z of [27.0,25.7]) beam(W,polar(6.15,a0,z),polar(6.15,a1,z),.35,.28,{band:z>26?'brown':'dark',seed:i+z}); }
  // lamp room: glowing lamp behind iron bars
  rev(L,{profile:[[0,24.6],[1.5,24.6],[2.15,25.6],[2.15,28.2],[1.5,29.3],[0,29.3]],at:[0,0,0],sides:12,band:'tan',reps:1,caps:true}); rev(W,{profile:[[0,24.25],[2.6,24.25],[2.6,24.8],[0,24.8]],at:[0,0,0],sides:12,band:'dark',reps:2,caps:true});
  const nb=14; for(let i=0;i<nb;i++){ const a=i/nb*TAU, p=polar(3.0,a); box(W,{size:[.3,.3,5.0],at:[p[0],p[1],24.4],tile:'iron',rot:a}); }
  for(const z of [24.3,29.2]) for(let i=0;i<nb;i++){ const a0=i/nb*TAU,a1=(i+1)/nb*TAU; beam(W,polar(3.0,a0,z),polar(3.0,a1,z),.5,.45,{band:'dark',seed:i+z}); }
  for(const z of [26.2]) for(let i=0;i<nb;i++){ const a0=i/nb*TAU,a1=(i+1)/nb*TAU; beam(W,polar(3.0,a0,z),polar(3.0,a1,z),.22,.22,{band:'dark',seed:i+9}); }
  // red domed roof, finial
  rev(W,{profile:[[0,29.35],[4.0,29.35],[4.15,29.7],[3.95,30.0],[3.5,31.2],[2.7,32.4],[1.5,33.5],[.5,34.2],[0,34.4]],at:[0,0,0],sides:16,band:'red',reps:4,caps:true}); rev(W,{profile:[[3.95,29.45],[3.95,29.95]],at:[0,0,0],sides:16,band:'dark',reps:4});
  pole(W,{a:[0,0,34.2],b:[0,0,36.0],r:.2,sides:6,band:'dark',caps:null,seed:3}); rev(W,{profile:[[0,35.8],[.5,36.1],[.7,36.7],[.5,37.3],[0,37.6]],at:[0,0,0],sides:10,band:'red',reps:2,caps:true});
  // door with steps, windows
  const fy=-rT(1.5); prismY(W,{pts:arch(0,3.5,1.2,4.8,6.0,8),y:-rT(3)+.3,th:.7,dir:-1,band:'tan',seed:3}); prismY(W,{pts:arch(0,2.6,1.2,4.7,5.3,8),y:-rT(3)-.35,th:.25,dir:-1,band:'dark',seed:5}); for(const x of [-.8,0,.8]) bb(W,{at:[x,-rT(3)-.5,1.2],size:[.14,.18,3.6],band:'tan',seed:x+9}); bb(W,{at:[.9,-rT(3)-.6,3.1],size:[.3,.3,.3],band:'brown'});
  bb(N,{at:[0,-6.55,0],size:[4.6,1.5,.45],band:'rock',vr:[.1,.35]}); bb(N,{at:[0,-5.95,.45],size:[4.2,1.0,.4],band:'rock',vr:[.4,.65]}); bb(N,{at:[0,-5.6,.85],size:[3.9,.7,.4],band:'rock',vr:[.1,.35]});
  // glass windows: warm glass pane (plain mesh) in a pale frame with mullions and a sill, following the tower's taper
  for(const [ang,z,sd] of [[-.22,9.4,1],[.22,15.4,2]]){ const a=-Math.PI/2+ang, p=polar(rT(z)+.1,a,z), rot=a+Math.PI/2, c=Math.cos(rot), s=Math.sin(rot), TP=.061, PL=(x,y,zz)=>[p[0]+x*c-(y+TP*zz)*s,p[1]+x*s+(y+TP*zz)*c,z+zz], out=[s,-c,0];
    const fb=(A,B,w,t,band,sdv)=>beam(W,PL(...A),PL(...B),w,t,{band,up:out,seed:sd*20+sdv}), zs=.5, hw=.8;
    // glass
    prismY(L,{pts:arch(0,1.5,-1.35,zs,1.45,8),y:.3,th:.42,dir:-1,band:'tan',seed:sd,place:q=>PL(q[0],q[1],q[2])});
    // frame: two posts, arched head following the glass, sill, mullions
    for(const sx of [-1,1]) fb([sx*(hw+.1),-.1,-1.45],[sx*(hw+.1),-.1,zs],.3,.5,'dark',sx+3);
    for(let i=0;i<8;i++){ const a0=i/8*Math.PI, a1=(i+1)/8*Math.PI; fb([Math.cos(a0)*(hw+.1),-.1,zs+(.95+.1)*Math.sin(a0)],[Math.cos(a1)*(hw+.1),-.1,zs+(.95+.1)*Math.sin(a1)],.3,.5,'dark',i+9); }
    fb([-hw-.3,-.18,-1.55],[hw+.3,-.18,-1.55],.55,.75,'brown',5); fb([0,-.1,-1.4],[0,-.1,1.5],.16,.42,'dark',6); fb([-hw,-.1,-.3],[hw,-.1,-.3],.16,.42,'dark',7); fb([-hw,-.1,.55],[hw,-.1,.55],.14,.4,'dark',8); }
 },{solids:[{at:[0,0,0],size:[8.8,8.8,24]},{a:[0,-9,0],b:[0,-5.7,1.25],w:4.2}],lights:[{at:[0,0,27],range:45,color:[1,.9,.6]}],L:[1,.78,.4],spots:{door:[0,-9.5,0]}});

// ================= Ferry =================
const stay=(W,a,b,drop,seed)=>{ const pts=[...Array(6).keys()].map(i=>{ const t=i/5; return [a[0]+(b[0]-a[0])*t,a[1]+(b[1]-a[1])*t,a[2]+(b[2]-a[2])*t-drop*4*t*(1-t)]; }); rope(W,pts,.09,4,seed); };
// clean paint: u windows of each row that are free of chips and blotches (measured on the sheet)
const CLEAN={white:[[.11,.23],[.42,.58],[.8,.95]],red:[[.18,.39],[.46,.77]]};
// board from a to b, w across, t thick along `up`; chamfered on the `up` face (c=0: plain box). uv stays inside a clean window of its row
function pboard(M,a,b,w,t,{band='white',up=[0,0,1],seed=1,c=.1,vr=[.22,.78]}={}){ const y=norm(sub(b,a)); if(Math.abs(dot(y,up))>.97) up=[1,0,0]; const x=norm(cross(y,up)), z=cross(x,y), L=len3(sub(b,a)), r=rng(seed*7+3), wins=CLEAN[band]||[[0,1]], [w0,w1]=wins[Math.floor(r()*wins.length)], span=Math.min(w1-w0,Math.max(.02,L*K*.5)), u0=w0+r()*(w1-w0-span), hw=w/2, ht=t/2, cc=Math.min(c,hw*.45,ht*.9);
  const S=cc>0?[[-hw,-ht],[-hw,ht-cc],[-hw+cc,ht],[hw-cc,ht],[hw,ht-cc],[hw,-ht]]:[[-hw,-ht],[-hw,ht],[hw,ht],[hw,-ht]], n=S.length, per=[0]; for(let i=0;i<n;i++){ const p=S[i],q=S[(i+1)%n]; per.push(per[i]+Math.hypot(q[0]-p[0],q[1]-p[1])); }
  const P=per[n], Vv=s=>{ const tt=(s/P*2)%2; return uvBand(band,vr[0]+(vr[1]-vr[0])*(tt>1?2-tt:tt)); }, v=[],f=[],uv=[];
  for(const e of [a,b]) for(const [p,q] of S) v.push(add(e,add(mul(x,p),mul(z,q))));
  for(let k=0;k<n;k++){ const k2=(k+1)%n; f.push([k,k2,n+k2,n+k]); uv.push([[u0,Vv(per[k])],[u0,Vv(per[k+1])],[u0+span,Vv(per[k+1])],[u0+span,Vv(per[k])]]); }
  const cap=k=>[u0+(S[k][0]/hw+1)*.01,uvBand(band,(vr[0]+vr[1])/2+S[k][1]/ht*(vr[1]-vr[0])*.3)];
  f.push([...Array(n).keys()].reverse()); uv.push([...Array(n).keys()].reverse().map(cap)); f.push([...Array(n).keys()].map(k=>n+k)); uv.push([...Array(n).keys()].map(cap));
  return M.solid(v,f,uv); }
// window: glass pane (sea sheet, painted water reads as glass) in a chunky bevelled wooden frame. c = centre on the wall face, n = outward normal
function fwin(W,S,{c,n,w,h,f=.34,d=.32,sill=false,cross:cr=false,band='tan',seed=1}){ const s=norm(cross([0,0,1],n)), P=(a,b,o)=>add(c,add(mul(s,a),add([0,0,b],mul(n,o)))), r=rng(seed), u0=r(), v=[],F=[],uv=[];
  const rect=(hx,hz,o)=>E4.map(([i,j])=>P(i*hx,j*hz,o)); v.push(...rect(w/2+f,h/2+f,0),...rect(w/2+f,h/2+f,d),...rect(w/2,h/2,d),...rect(w/2,h/2,.06));
  const ring=[[0,4,.1,.3],[4,8,.3,.75],[8,12,.75,.9]]; for(const [A,B,va,vb] of ring) for(let k=0;k<4;k++){ const k2=(k+1)%4, l=len3(sub(v[A+k2],v[A+k]))*K; F.push([A+k,A+k2,B+k2,B+k]); uv.push([[u0,uvBand(band,va)],[u0+l,uvBand(band,va)],[u0+l,uvBand(band,vb)],[u0,uvBand(band,vb)]]); }
  W.open(v,F,uv); const g=rect(w/2,h/2,.07), gu=r()*.5; S.open(g,[[0,1,2,3]],[[[gu,uvBand('falls',.5)],[gu+w*K*1.4,uvBand('falls',.5)],[gu+w*K*1.4,uvBand('falls',.08)],[gu,uvBand('falls',.08)]]]);
  if(cr){ pboard(W,P(0,-h/2,.12),P(0,h/2,.12),.16,.14,{band,up:n,c:0,seed:seed+1}); pboard(W,P(-w/2,0,.12),P(w/2,0,.12),.16,.14,{band,up:n,c:0,seed:seed+2}); }
  if(sill) pboard(W,P(-w/2-f-.15,-h/2-f-.1,.3),P(w/2+f+.15,-h/2-f-.1,.3),.6,.24,{band:'brown',c:0,seed:seed+3}); }
// wall of clean painted vertical boards across x (outer face at y, facing dir) or across y (outer face at x)
function cwall(W,{ax='x',a0,a1,at,z0,z1,dir,w=1.5,t=.34,band='white',seed=1}){ const n=Math.max(1,Math.round((a1-a0)/w)), bw=(a1-a0)/n;
  for(let i=0;i<n;i++){ const q=a0+bw*(i+.5), o=at-dir*t/2, A=ax==='x'?[q,o,z0]:[o,q,z0], B=ax==='x'?[q,o,z1]:[o,q,z1]; pboard(W,A,B,bw-.08,t,{band,up:ax==='x'?[0,dir,0]:[dir,0,0],seed:seed*50+i}); } }
piece('Ferry',(W,N,L,S)=>{ const ts=[0,.08,.2,.34,.46,.55,.63,.7,.76,.81,.86,.9,.94,.97,1], zs=[-3,-1.4,0,3.6,5.6,6.2], fw=[.32,.8,.95,1,1.04,1.04], Y0=20, Y1=[-15.5,-16.8,-18.2,-19.4,-20.4,-20.6], DK=5.0, r=rng(6);
  const Bw=t=>7*(t<.12?.8+.2*(t/.12):t<.55?1:Math.pow(Math.max(0,1-Math.pow((t-.55)/.45,2)),.85)), sheer=(t,j)=>j>=4?1.5*Math.pow(t,3.2):0;
  const Y=(t,j)=>Y0+(Y1[j]-Y0)*t, X=(t,j,sd)=>sd*Bw(t)*fw[j], Zl=(t,j)=>zs[j]+sheer(t,j), V=(t,j,sd)=>[X(t,j,sd),Y(t,j),Zl(t,j)];
  const seg=(M,j,band,sdv,vr=[.3,.7])=>{ for(const sd of [-1,1]) for(let i=0;i+1<ts.length;i++){ const a=V(ts[i],j,sd), b=V(ts[i+1],j,sd), c=V(ts[i+1],j+1,sd), d=V(ts[i],j+1,sd), u0=HU(band,a[1]), u1=HU(band,b[1]); M.open([a,b,c,d],[[0,1,2,3]],[[[u0,uvBand(band,vr[0])],[u1,uvBand(band,vr[0])],[u1,uvBand(band,vr[1])],[u0,uvBand(band,vr[1])]]]); } };
  // painted hull: red below the rubbing strake, clean white above; u stretched along the hull inside the clean stretch of each row
  const HU=(band,y)=>band==='red'?.47+(y+21)/42*.28:band==='white'?.43+(y+21)/42*.14:Math.abs(y)*K;
  seg(W,0,'red'); seg(W,1,'red'); seg(W,2,'red',0,[.22,.78]); seg(W,3,'white',0,[.25,.75]); seg(W,4,'brown');
  for(const sd of [-1,1]) tube(W,{path:ts.map(t=>{ const p=V(t,3,sd); return [p[0]+sd*.12*Math.min(1,(1-t)*8),p[1]-(t>.99?.12:0),p[2]]; }),r:.24,sides:5,band:'brown',around:1,seed:sd+20});
  for(let i=0;i+1<ts.length;i++){ const a=V(ts[i],0,-1), b=V(ts[i+1],0,-1), c=V(ts[i+1],0,1), d=V(ts[i],0,1); W.open([a,b,c,d],[[0,1,2,3]],[[[0,uvBand('red',.3)],[.3,uvBand('red',.3)],[.3,uvBand('red',.7)],[0,uvBand('red',.7)]]]); }
  for(let j=0;j<5;j++){ const bd=j<3?'red':j===3?'white':'brown'; W.open([V(0,j,-1),V(0,j,1),V(0,j+1,1),V(0,j+1,-1)],[[0,1,2,3]],[[[.48,uvBand(bd,.3)],[.57,uvBand(bd,.3)],[.57,uvBand(bd,.7)],[.48,uvBand(bd,.7)]]]); }
  // inner bulwark and gunwale cap
  const IN=.55, inner=(t,sd,z)=>[sd*(Bw(t)*fw[4]-IN),Y(t,4),z+sheer(t,4)];
  for(const sd of [-1,1]) for(let i=0;i+1<ts.length;i++){ const a=inner(ts[i],sd,DK), b=inner(ts[i+1],sd,DK), c=inner(ts[i+1],sd,6.2), d=inner(ts[i],sd,6.2), u0=Math.abs(a[1])*K,u1=Math.abs(b[1])*K; W.open([a,b,c,d],[[0,1,2,3]],[[[u0,uvBand('brown',.3)],[u1,uvBand('brown',.3)],[u1,uvBand('brown',.7)],[u0,uvBand('brown',.7)]]]);
    const e=V(ts[i],5,sd), f=V(ts[i+1],5,sd); W.open([e,f,c,d],[[0,1,2,3]],[[[u0,uvBand('tan',.3)],[u1,uvBand('tan',.3)],[u1,uvBand('tan',.7)],[u0,uvBand('tan',.7)]]]); }
  W.open([inner(0,-1,DK),inner(0,1,DK),inner(0,1,6.2),inner(0,-1,6.2)],[[0,1,2,3]],[[[0,uvBand('brown',.3)],[1,uvBand('brown',.3)],[1,uvBand('brown',.7)],[0,uvBand('brown',.7)]]]);
  tube(W,{path:[2,3,4,5].map(j=>[0,Y1[j]-.1,Zl(1,j)]).concat([[0,Y1[5]-.15,Zl(1,5)+.7]]),r:.38,sides:6,band:'dark',around:2,seed:3});
  // deck
  // deck: a plank margin under the whole deck, slats inset so no plank end pokes through the narrowing bow
  const B3=y=>Bw(cl((Y0-y)/(Y0-Y1[3]),0,1)); // hull half width at deck height: the waterline row is the narrower one
  for(let i=0;i+1<ts.length;i++){ const p=t=>[B3(Y(t,4))*.97-.04,Y(t,4)], [ax,ay]=p(ts[i]), [bx2,by2]=p(ts[i+1]), u0=.1+i*.07, u1=u0+Math.abs(by2-ay)*K; W.open([[-ax,ay,DK],[ax,ay,DK],[bx2,by2,DK],[-bx2,by2,DK]],[[0,1,2,3]],[[[u0,uvBand('brown',.2)],[u0,uvBand('brown',.8)],[u1,uvBand('brown',.8)],[u1,uvBand('brown',.2)]]]); }
  const dl=ts.slice(0,14).map(t=>[-(B3(Y(t,4))-1.1),Y(t,4)]), dr=ts.slice(0,14).map(t=>[(B3(Y(t,4))-1.1),Y(t,4)]).reverse(); deck(W,[[...dl,...dr]],DK+.02,{w:1.9,max:12,seed:3,th:.4});
  // deckhouse: clean white painted boards, brown corner posts, glass windows in wooden frames
  const hx=4.4, y0=-1.5, y1=9.5, zc=11.2, win=(x,y,z,w,h,n,o={})=>fwin(W,S,{c:[x,y,z+h/2],n,w,h,seed:Math.round(x*7+y*3+z),...o});
  const house=(X,Y0,Y1,z0,z1,w,sd)=>{ cwall(W,{ax:'x',a0:-X,a1:X,at:Y0,z0,z1,dir:-1,w,seed:sd}); cwall(W,{ax:'x',a0:-X,a1:X,at:Y1,z0,z1,dir:1,w,seed:sd+1}); cwall(W,{ax:'y',a0:Y0,a1:Y1,at:-X,z0,z1,dir:-1,w,seed:sd+2}); cwall(W,{ax:'y',a0:Y0,a1:Y1,at:X,z0,z1,dir:1,w,seed:sd+3});
    for(const [x,y] of [[-X,Y0],[X,Y0],[-X,Y1],[X,Y1]]) pboard(W,[x,y,z0],[x,y,z1],.62,.62,{band:'brown',c:.12,up:[Math.sign(x),0,0],seed:sd+x+y}); };
  house(hx,y0,y1,DK,zc,1.5,61);
  for(const x of [-2.75,0,2.75]) win(x,y0,7.1,1.7,2.4,[0,-1,0],{sill:true,cross:true}); for(const y of [.2,2.8,5.4,8.0]) for(const sx of [-1,1]) win(sx*hx,y,7.0,1.5,2.4,[sx,0,0],{sill:true}); for(const x of [-2.2,2.2]) win(x,y1,7.1,1.9,2.4,[0,1,0],{sill:true});
  pboard(W,[-hx-.6,(y0+y1)/2,zc+.25],[hx+.6,(y0+y1)/2,zc+.25],y1-y0+1.2,.7,{band:'white',c:.18,seed:3}); for(const sy of [-1,1]) pboard(W,[-hx-.65,sy>0?y1+.6:y0-.6,zc+.1],[hx+.65,sy>0?y1+.6:y0-.6,zc+.1],.55,.4,{band:'red',up:[0,sy,0],c:0,seed:sy+5}); for(const sx of [-1,1]) pboard(W,[sx*(hx+.6),y0-.6,zc+.1],[sx*(hx+.6),y1+.6,zc+.1],.55,.4,{band:'red',up:[sx,0,0],c:0,seed:sx+7});
  for(const sx of [-1,1]) lamp(W,L,sx*(hx-.1),y0-.2,zc+.6,.75);
  // bridge
  const bxh=3.3, by0=1.0, by1=8.0, bz0=zc+.6, bz1=bz0+4.6;
  house(bxh,by0,by1,bz0,bz1,1.65,71);
  for(const x of [-2.05,0,2.05]) win(x,by0,bz0+1.9,1.2,1.9,[0,-1,0],{f:.3,cross:true}); for(const y of [2.4,4.5,6.6]) for(const sx of [-1,1]) win(sx*bxh,y,bz0+1.9,1.3,1.9,[sx,0,0],{f:.3}); pboard(W,[-bxh-.6,(by0+by1)/2,bz1+.2],[bxh+.6,(by0+by1)/2,bz1+.2],by1-by0+1.2,.6,{band:'white',c:.16,seed:5});
  for(const sy of [-1,1]) pboard(W,[-bxh-.65,sy>0?by1+.6:by0-.6,bz1+.1],[bxh+.65,sy>0?by1+.6:by0-.6,bz1+.1],.55,.4,{band:'red',up:[0,sy,0],c:0,seed:sy+9}); for(const sx of [-1,1]) pboard(W,[sx*(bxh+.6),by0-.6,bz1+.1],[sx*(bxh+.6),by1+.6,bz1+.1],.55,.4,{band:'red',up:[sx,0,0],c:0,seed:sx+11});
  pole(W,{a:[0,5,bz1+.2],b:[0,5,bz1+3.2],r:.2,sides:6,band:'grey',caps:null,seed:3}); beam(W,[-1.3,5,bz1+2.5],[1.3,5,bz1+2.5],.3,.3,{band:'dark'}); bb(W,{at:[0,5,bz1+3.1],size:[.5,.5,.5],band:'dark'});
  for(const x of [-2.6,2.6]){ pole(W,{a:[x,8.9,zc+.3],b:[x,8.9,zc+3.4],r:.5,sides:8,band:'grey',caps:'iron',seed:x+3}); rev(W,{profile:[[.62,zc+3.2],[.55,zc+3.7],[0,zc+3.7]],at:[x,8.9,0],sides:8,band:'red',reps:2}); }
  // mast with stays
  pole(W,{a:[0,-7,DK],b:[0,-7,23.4],r:.42,sides:8,seed:5,taper:.62}); beam(W,[-2.7,-7,19],[2.7,-7,19],.35,.35,{band:'dark'}); bb(W,{at:[0,-7,23.3],size:[.5,.5,.5],band:'red',taper:.4}); bb(W,{at:[0,-7,DK],size:[1.5,1.5,.5],band:'dark'}); coil(W,{R:.43,r:.12,turns:2,at:[0,-7,6.0],seed:5,step:8});
  stay(W,[0,-7,23.0],[0,-20.2,7.6],.5,1); for(const sx of [-1,1]){ stay(W,[0,-7,22.6],[sx*6.6,-9.5,6.4],.4,2+sx); stay(W,[0,-7,22.6],[sx*3.3,2.0,bz1+.3],.4,5+sx); stay(W,[sx*2.7,-7,19],[sx*6.6,-6.5,6.4],.3,8+sx); }
  // life rings and rope fenders on the hull
  for(const [sx,y] of [[1,-3.5],[1,5.5],[-1,2.5]]) ring(W,{at:[sx*(7.1+.5),y,3.9],R:1.45,r:.43,n:18,sides:6,stripes:8,axis:'x'});
  // deck gear: hatch, windlass, crates, barrels, rope coil
  bb(W,{at:[0,-10.5,DK],size:[4.4,3.6,.6],band:'brown',seed:3}); beam(W,[-2.4,-10.5,DK+.65],[2.4,-10.5,DK+.65],.5,.3,{band:'dark'}); bb(W,{at:[0,-13.8,DK],size:[2.4,1.6,1.1],band:'dark'}); rev(W,{profile:[[.55,DK+1.1],[.55,DK+2.1]],at:[0,-13.8,0],sides:8,band:'rope',reps:2}); rev(W,{profile:[[.55,DK+1.1],[.7,DK+1.15]],at:[0,-13.8,0],sides:8,band:'dark',reps:2});
  for(const x of [-1.5,1.5]) pole(W,{a:[x,-16.5,DK],b:[x,-16.5,DK+1.5],r:.45,sides:7,seed:x+3,caps:'log1'});
  crt(W,{at:[-3.75,-9.2,DK],sx:2.4,sy:2.2,h:1.8,seed:3,rot:.12}); crt(W,{at:[-3.8,-9.1,DK+1.8],sx:2,sy:2,h:1.5,seed:4,rot:-.15}); fishCrate(W,S,3.8,-9.0,.1,6,2.6,2.2,5.0); fishCrate(W,S,3.9,15.5,-.1,8,2.6,2.2,5.0);
  barrelB(W,{at:[-4.6,15.2,DK],seed:1}); barrelB(W,{at:[-3.2,16.5,DK],seed:2,h:2.4}); barrelB(W,{at:[-5.0,13.4,DK],seed:3,h:1.9}); coil(W,{R:1.1,r:.24,turns:3,at:[0,14.8,DK],seed:7,step:8});
  // railing around the deck with gangway gaps amidships
  const gap=t=>t>.5&&t<.72;
  for(const sd of [-1,1]) for(let i=0;i<ts.length;i++){ const t=ts[i]; if(t>.5&&t<.7) continue; const q=[sd*(Bw(t)*fw[5]-.28),Y(t,5),6.2+sheer(t,5)]; if(t<.99) bb(W,{at:q,size:[.4,.4,2.7],band:'tan',seed:i+sd}); if(i+1<ts.length&&!gap(ts[i])&&!(ts[i]>.45&&ts[i]<.72&&ts[i+1]>.5)&&ts[i+1]<=1){ const t2=ts[i+1], q2=[sd*(Bw(t2)*fw[5]-.28),Y(t2,5),6.2+sheer(t2,5)]; if(t2<=.97||true) for(const z of [2.3,1.15]) beam(W,add(q,[0,0,z]),add(q2,[0,0,z]),.3,.3,{band:z>2?'tan':'brown',seed:i+z}); } }
  { const a=[-(Bw(0)*fw[5]-.28),Y0,6.2],b=[Bw(0)*fw[5]-.28,Y0,6.2]; for(const z of [2.3,1.15]) beam(W,add(a,[0,0,z]),add(b,[0,0,z]),.3,.3,{band:'tan',seed:z}); for(const x of [-3.5,0,3.5]) bb(W,{at:[x,Y0-.28,6.2],size:[.4,.4,2.7],band:'tan',seed:x+3}); }
 },{L:[1,.78,.4],solids:[{a:[0,19.5,5.0],b:[0,-11.5,5.0],w:12.4},{a:[0,-11.5,5.0],b:[0,-17.5,5.0],w:7},{at:[0,4,5.0],size:[9.2,11.4,7]},{at:[-6.9,3.5,5.0],size:[.6,30,3.4]},{at:[6.9,3.5,5.0],size:[.6,30,3.4]},{at:[-4.6,-15.5,5.0],size:[.6,8,3.4],rot:.67},{at:[4.6,-15.5,5.0],size:[.6,8,3.4],rot:-.67}],spots:{deck:[0,-9,5]}});

// ================= Keeper kiosks =================
// small booth for the keepers that have no stall of their own (lighthouse, crystal cave): back and side walls, a front counter,
// a striped awning and a plank roof. The keeper stands inside at about (0,.6) (layout.js). Front faces -y.
function kiosk(W,S,L,{bx=3.6,by=2.6,E=8.2,seed=1,stockFn}){ const FY=-by;
  deck(W,[[[-bx+.1,-by+.1],[bx-.1,-by+.1],[bx-.1,by-.1],[-bx+.1,by-.1]]],.14,{w:1.9,max:13,seed,th:.4});
  for(const sx of [-1,1]) for(const sy of [-1,1]) beam(W,[sx*bx,sy*by,-.1],[sx*bx,sy*by,E+.2],.95,.95,{band:'dark',seed:seed+sx*3+sy});
  vwallX(W,{x0:-bx+.45,x1:bx-.45,y:by,z0:0,z1:E,dir:1,seed:seed+11}); for(const sx of [-1,1]) vwallY(W,{y0:-by+.45,y1:by-.45,x:sx*bx,z0:0,z1:E,dir:sx,seed:seed+12+sx});
  // front counter: top, panel, end posts
  beam(W,[-bx,FY-.55,3.05],[bx,FY-.55,3.05],1.7,.36,{band:'tan',seed:seed+20}); vwallX(W,{x0:-bx+.3,x1:bx-.3,y:FY-1.2,z0:0,z1:2.9,seed:seed+21,w:1.5,bands:['brown','dark','brown']});
  for(const sx of [-1,1]) vwallY(W,{y0:FY-1.25,y1:FY+.2,x:sx*(bx-.15),z0:0,z1:2.9,dir:sx,seed:seed+22+sx,w:1.6}); beam(W,[-bx,FY-1.3,2.95],[bx,FY-1.3,2.95],.45,.4,{band:'dark',up:[0,-1,0],seed:seed+24});
  // header, awning, roof slab and planks
  beam(W,[-bx-.3,FY-.1,E-.3],[bx+.3,FY-.1,E-.3],1.0,.8,{band:'dark',up:[0,-1,0],seed:seed+25}); awning(W,{x0:-bx,x1:bx,y:FY-.5,z:E-.6,out:2.0,fall:1.2,lip:.7});
  bb(W,{at:[0,0,E],size:[2*bx+1.4,2*by+1.4,.6],band:'dark',seed:seed+26}); deck(W,[[[-bx-.6,-by-.6],[bx+.6,-by-.6],[bx+.6,by+.6],[-bx-.6,by+.6]]],E+.6,{w:1.8,max:13,seed:seed+27,th:.35});
  // back shelf and a lantern inside
  beam(W,[-bx+.6,by-.7,4.6],[bx-.6,by-.7,4.6],.8,.3,{band:'tan',seed:seed+28}); lamp(W,L,bx-.9,FY+.2,3.3,.8);
  stockFn&&stockFn(FY); }
const KS={solids:[{at:[0,2.6,0],size:[7.2,.8,8.2]},{at:[-3.6,0,0],size:[.8,5.2,8.2]},{at:[3.6,0,0],size:[.8,5.2,8.2]},{at:[0,-3.4,0],size:[7.2,1.6,3.2]}],lights:[{at:[2.7,-2.4,4],range:12,color:WARM}]};
// rebirth kiosk by the lighthouse: open front over a 3.2 counter so the keeper (standing at (0,.6) on a step, layout.js) shows from the waist up,
// a red shingled gable roof with overhang, a picture sign in the front gable and a striped awning facing the front (-y)
piece('KioskLight',(W,N,L,S)=>{ const bx=3.6, by=2.6, FY=-by, E=7.6, H=11.2, ex=4.5, yf=-by-1.3, yb=by+.8, m=(H-E)/bx, rz=x=>H-m*Math.abs(x), th=Math.atan(m), sn=Math.sin(th), cs=Math.cos(th), r=rng(13);
  deck(W,[[[-bx+.1,-by+.1],[bx-.1,-by+.1],[bx-.1,by-.1],[-bx+.1,by-.1]]],.14,{w:1.9,max:13,seed:3,th:.4});
  bb(W,{at:[0,.95,0],size:[3.6,2.7,.9],band:'brown',seed:5}); beam(W,[-1.8,-.42,.8],[1.8,-.42,.8],.3,.24,{band:'tan',seed:6});
  // posts and walls
  for(const sx of [-1,1]){ pole(W,{a:[sx*bx,FY,-.1],b:[sx*bx,FY,E+.1],r:.45,sides:8,seed:sx+3,taper:.93,caps:'log1'}); beam(W,[sx*bx,by,-.1],[sx*bx,by,E+.1],.9,.9,{band:'dark',seed:sx+5}); }
  vwallX(W,{x0:-bx+.45,x1:bx-.45,y:by,z0:0,z1:E,dir:1,seed:14}); for(const sx of [-1,1]) vwallY(W,{y0:FY+.45,y1:by-.45,x:sx*bx,z0:0,z1:E,dir:sx,seed:15+sx});
  for(const [y,dir,sd] of [[FY,-1,31],[by,1,32]]) vwallX(W,{x0:-bx+.4,x1:bx-.4,y,z0:E-.45,dir,seed:sd,w:1.4,top:(x,w)=>rz(Math.abs(x)+w*.45)-.75,bands:['tan','brown','tan','dark']});
  for(const [y,dir] of [[FY+.3,1],[by-.3,-1]]) prismY(W,{pts:[[-bx,E-.5],[bx,E-.5],[0,H-.75]],y,th:.25,dir,band:'dark',seed:y}); for(const z of [1.6,5.6]) beam(W,[-bx+.4,by+.42,z],[bx-.4,by+.42,z],.5,.3,{band:'dark',up:[0,1,0],seed:z+11});
  beam(W,[-bx,FY-.2,7.4],[bx,FY-.2,7.4],.7,.6,{band:'dark',up:[0,-1,0],seed:7});
  // roof: slabs, red shingles, tan rake boards, ridge
  for(const s of [-1,1]){ const n=[s*sn,0,cs], d=[s*cs,0,-sn], P=x=>add([s*x,(yf+yb)/2,rz(x)],mul(n,-.3)); beam(W,P(ex),P(0),yb-yf,.35,{band:'dark',seed:s+20});
    const up=norm(sub(n,mul(d,.17))); for(let i=0;i<5;i++){ const x=ex-.3-i*1.0; let y=yf-.05; while(y<yb){ const l=Math.min(3.2+r()*1.4,yb+.05-y); if(l<.5) break; slat(W,[s*x,y,rz(x)+.04+(i%2)*.04],[s*x,y+l-.07,rz(x)+.04+(i%2)*.04],1.32,{th:.22,band:r()<.2?'brown':'red',seed:s*100+i*9+Math.round(y*3)+40,end:'saw'+i%3,up}); y+=l; } }
    for(const y of [yf-.08,yb+.08]) beam(W,add([s*(ex+.2),y,rz(ex+.2)-.1],mul(n,-.15)),add([s*.1,y,H+.2],mul(n,-.15)),.95,.42,{band:'tan',up:[0,Math.sign(y),0],seed:s*7+y}); }
  beam(W,[0,yf-.15,H+.12],[0,yb+.15,H+.12],1.05,.55,{band:'dark',up:[1,0,0],seed:8});
  // sign in the front gable
  prismY(W,{pts:arch(0,3.4,7.6,8.2,9.2,8),y:FY-.3,th:.35,dir:-1,band:'dark',seed:3}); prismY(W,{pts:arch(0,2.9,7.85,8.2,8.95,8),y:FY-.62,th:.15,dir:-1,band:'white',seed:4});
  awning(W,{x0:-3.2,x1:3.2,y:FY-.5,z:7.85,out:1.1,fall:.35,lip:.25});
  // counter: top at 3.2, front panel, end panels
  beam(W,[-bx,FY-.35,3.02],[bx,FY-.35,3.02],1.5,.36,{band:'tan',seed:9}); vwallX(W,{x0:-bx+.45,x1:bx-.45,y:FY-.95,z0:0,z1:2.85,seed:33,w:1.5,bands:['brown','dark','brown']});
  for(const z of [2.75,.25]) beam(W,[-bx+.3,FY-1.0,z],[bx-.3,FY-1.0,z],.4,.3,{band:'dark',up:[0,-1,0],seed:z*4}); for(const sx of [-1,1]) bb(W,{at:[sx*3.42,FY-.75,0],size:[.36,1.05,2.85],band:'brown',seed:sx+9});
  // lantern hung from the header, stock on the counter (the middle stays clear for the keeper), floats on the back shelf
  beam(W,[bx,FY-.2,6.5],[bx,FY-1.05,6.5],.3,.3,{band:'dark',seed:12}); rope(W,[[bx,FY-.9,6.4],[bx,FY-.9,5.95]],.06,4); lamp(W,L,bx,FY-.9,4.9,.7);
  bb(W,{at:[-1.9,FY-.4,3.2],size:[1.2,.9,.24],band:'red',seed:3,rot:.12}); bb(W,{at:[-1.9,FY-.4,3.44],size:[1.1,.8,.06],band:'white',seed:4,rot:.12});
  for(let i=0;i<2;i++) pole(W,{a:[2.0+i*.4,FY-.95,3.36+i*.04],b:[2.0+i*.4,FY+.1,3.36+i*.04],r:.16,sides:6,band:'white',caps:'saw0',seed:i+6});
  box(W,{size:[.6,.6,.22],at:[-2.95,FY-.4,3.2],tile:'iron'}); box(W,{size:[.18,.18,.32],at:[-2.95,FY-.4,3.42],tile:'brass'}); box(W,{size:[.42,.42,.5],at:[-2.95,FY-.4,3.72],tile:'brass',taper:1.55});
  beam(W,[-bx+.5,by-.7,4.55],[bx-.5,by-.7,4.55],.8,.3,{band:'tan',seed:10}); for(const x of [-2.4,-1.2,1.2,2.4]) ball(S,x,by-.7,5.12,.42,['coralorange','snow'][Math.round(x*2.5+9)%2]);
 },{solids:[{at:[0,2.6,0],size:[7.2,.8,7.6]},{at:[-3.6,0,0],size:[.8,5.2,7.6]},{at:[3.6,0,0],size:[.8,5.2,7.6]},{at:[0,-2.95,0],size:[7.2,1.5,3.2]}],pics:[{icon:'bw-ico-rebirth',at:[0,-2.6-.8,8.45],face:[0,-1,0],h:1.35}],lights:[{at:[3.6,-3.5,5.4],range:12,color:WARM}]});
piece('KioskCave',(W,N,L,S)=>{ kiosk(W,S,L,{seed:7,stockFn:FY=>{
  // a few glowing crystals on the counter and the back shelf
  const cry=(x,y,z,h,r)=>rev(S,{profile:[[0,z],[r,z+.15],[r,z+h*.7],[0,z+h]],at:[x,y,0],sides:6,band:'crystal',reps:1,caps:false});
  cry(-2.6,FY-.55,3.24,1.5,.35); cry(-2.05,FY-.4,3.24,1.0,.25); cry(2.5,FY-.55,3.24,1.3,.32); cry(2.95,FY-.7,3.24,.8,.22);
  for(const [x,h] of [[-2.3,1.3],[-1.0,.9],[.4,1.5],[1.8,1.1]]) cry(x,2.6-.7,4.75,h,.3); } }); },KS);
