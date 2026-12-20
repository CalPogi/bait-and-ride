// Isle kit: eight home islands, hut, fish tank bowl, dock, rope bridge, bridge posts and a sign.
// z = 0 is the water line; islands face the open sea towards -y. Pieces are placed by the layout.
import {Mesh,rock,turf,tuft,blade,tube,rng,mound,post,coil,sag,board,slat,deck,box,lantern,awning,lathe,palmTree,uvBand,uvTile,add,sub,mul,norm} from './forge.js';
import {piece} from './pieces.js';
import {grassMat} from './lib-land.js';
const PI=Math.PI, V=uvBand, TL=uvTile, cl=(x,a,b)=>Math.max(a,Math.min(b,x));

// ---------------------------------------------------------------- helpers
// build something into a scratch mesh, move every vertex with `place`, append (keeps winding for pure rotations)
function into(M,build,place){ const m=new Mesh(); build(m); const o=M.v.length; for(const p of m.v) M.v.push(place(p)); m.f.forEach((q,i)=>{ M.f.push(q.map(x=>x+o)); M.uv.push(m.uv[i]); }); }
// a cliff block tilted in the xz plane (phi) or the yz plane (plane:'yz'), centred on `at`
function tb(N,{at,size,phi=0,seed=1,cuts=5,bevel=.35,taper=.1,band='rock',plane='xz',rot=0}){ const c=Math.cos(phi),s=Math.sin(phi);
  const pl=plane==='xz'?p=>[at[0]+p[0]*c-p[2]*s,at[1]+p[1],at[2]+p[0]*s+p[2]*c]:p=>[at[0]+p[0],at[1]+p[1]*c-p[2]*s,at[2]+p[1]*s+p[2]*c];
  into(N,m=>rock(m,{size,seed,at:[0,0,-size[2]/2],cuts,bevel,taper,band,rot}),pl); }
// chain of tilted blocks along a polyline of [x,z] points (an arch, a claw). th(t), dp(t) give thickness and depth along 0..1
function sweep(N,{pts,th,dp,y,seed=1,over=1.35,cuts=5,bevel=.4,jit=.12}){ const r=rng(seed), n=pts.length-1;
  for(let i=0;i<n;i++){ const [a,b]=[pts[i],pts[i+1]], dx=b[0]-a[0], dz=b[1]-a[1], len=Math.hypot(dx,dz), phi=Math.atan2(dz,dx), t=(i+.5)/n, T=th(t), off=(r()-.5)*jit*T;
    tb(N,{at:[(a[0]+b[0])/2-Math.sin(phi)*off,y+(r()-.5)*.6,(a[1]+b[1])/2+Math.cos(phi)*off],size:[len*over,dp(t),T],phi:phi+(r()-.5)*.07,seed:seed*13+i,cuts,bevel}); } }
// cliff block standing from z0 up to `top`
const blk=(N,x,y,top,w,d,seed,o={})=>{ const z0=o.z0??0; return rock(N,{size:[w,d,top-z0],at:[x,y,z0],seed,cuts:o.cuts??8,bevel:o.bevel??.45,taper:o.taper??.12,rot:o.rot??0}); };
const cap=(N,x,y,top,rx,ry,seed,drop=1.3)=>grassMat(N,{rx,ry,h:.6,seed,at:[x,y,top-.25],drop,sides:16,tufts:Math.round(3+rx*ry*.08)});
// open ribbon through list of [x,y,z] centres with widths; uv along v (falls row) or flat
function ribbon(M,{pts,w,band,uw=9,vt=[0,1],cross=[1,0,0]}){ const v=[],f=[],uv=[], n=pts.length;
  pts.forEach((p,i)=>{ const ww=typeof w==='function'?w(i/(n-1)):w; v.push(add(p,mul(cross,-ww/2)),add(p,mul(cross,ww/2))); });
  for(let i=0;i+1<n;i++){ f.push([i*2,i*2+1,i*2+3,i*2+2]); const a=V(band,vt[0]+(vt[1]-vt[0])*i/(n-1)), b=V(band,vt[0]+(vt[1]-vt[0])*(i+1)/(n-1)); uv.push([[0,a],[uw/9,a],[uw/9,b],[0,b]]); }
  return M.open(v,f,uv); }
// filled flat polygon (water, lava) at z
function disc(M,{at,rx,ry,sides=14,band,seed=1,jit=.08}){ const r=rng(seed), v=[[at[0],at[1],at[2]]], f=[], uv=[];
  for(let k=0;k<sides;k++){ const a=k/sides*PI*2, q=1+(r()-.5)*jit*2; v.push([at[0]+Math.cos(a)*rx*q,at[1]+Math.sin(a)*ry*q,at[2]]); }
  for(let k=0;k<sides;k++){ const a0=k/sides*PI*2, a1=(k+1)/sides*PI*2; f.push([0,1+k,1+(k+1)%sides]); uv.push([[.5,V(band,.5)],[.5+Math.cos(a0)*.4,V(band,.5+Math.sin(a0)*.4)],[.5+Math.cos(a1)*.4,V(band,.5+Math.sin(a1)*.4)]]); }
  return M.open(v,f,uv); }
// pointed rock spire: few sides, kinked profile, lean
function spire(N,{at,r,h,sides=6,seed=1,lean=[0,0],band='rock'}){ const q=rng(seed), pr=[[0,1],[.22,.84],[.44,.64],[.64,.42],[.84,.2]], v=[],f=[],uv=[], ph=q()*6;
  pr.forEach(([t,s],i)=>{ for(let k=0;k<sides;k++){ const a=k/sides*PI*2+i*.3+ph+(q()-.5)*.25, rr=r*s*(1+(q()-.5)*.45), L=Math.pow(t,1.5), kx=(q()-.5)*r*.18*(i>0), ky=(q()-.5)*r*.18*(i>0); v.push([at[0]+lean[0]*L+kx+Math.cos(a)*rr,at[1]+lean[1]*L+ky+Math.sin(a)*rr,at[2]+t*h+(q()-.5)*h*.03]); } });
  v.push([at[0]+lean[0],at[1]+lean[1],at[2]+h]); const top=v.length-1, u0=q();
  for(let i=0;i<4;i++) for(let k=0;k<sides;k++){ const a=i*sides+k,b=i*sides+(k+1)%sides; f.push([a,b,b+sides,a+sides]); const du=r*pr[i][1]*PI*2/sides/24, uu=q()*3, pg=t=>Math.abs(((t*h/9)%2+2)%2-1)*.8+.1, v0=V(band,pg(pr[i][0])), v1=V(band,pg(pr[i+1][0])); uv.push([[uu,v0],[uu+du,v0],[uu+du,v1],[uu,v1]]); }
  for(let k=0;k<sides;k++){ f.push([4*sides+k,4*sides+(k+1)%sides,top]); uv.push([[u0+k*.2,V(band,.3)],[u0+k*.2+.2,V(band,.3)],[u0+k*.2+.1,V(band,.1)]]); }
  f.push([...Array(sides).keys()].reverse()); uv.push([...Array(sides).keys()].map(()=>[u0,V(band,.5)]));
  return N.solid(v,f,uv); }

// ---------------------------------------------------------------- island ground
const IR=34, IFLAT=.82, TAU=PI*2;
// per island: outline wobble (strength of the 2, 3 and 5 lobed waves), stretch, headlands [angle deg, height, width rad] that carry a feature,
// need = points that must stay on flat sand (the feature's footprint), zone = [x,y,radius] where no loose rocks or tufts are dropped
const OUTL={
  1:{amp:[.12,.05,.04],sx:1.2,sy:1.13,bump:[[221,.2,.3]],need:[[-23,-22],[-19,-21],[-29.5,-10]],zone:[[-24,-18,9]]},
  2:{amp:[.07,.07,.03],sx:1.17,sy:1.16,bump:[[333,.36,.2]],need:[],zone:[[38,-18,12]]},
  3:{amp:[.06,.04,.06],sx:1.22,sy:1.11,bump:[[340,.16,.3]],need:[[28,-11],[32,-13],[27,-17]],zone:[[30,-13,8]]},
  4:{amp:[.05,.1,.03],sx:1.18,sy:1.15,bump:[[222,.2,.3]],need:[[-24,-18],[-29,-14],[-27,-23]],zone:[[-27,-19,10]]},
  5:{amp:[.09,.06,.05],sx:1.2,sy:1.13,bump:[[196,.16,.35]],need:[[-30,-9],[-32,-14],[-28,-5]],zone:[[-30,-10,6]]},
  6:{amp:[.1,.04,.03],sx:1.2,sy:1.13,bump:[[232,.18,.3]],need:[[-25,-19],[-29,-22],[-22,-24]],zone:[[-26,-21,8]]},
  7:{amp:[.05,.08,.04],sx:1.23,sy:1.1,bump:[[345,.15,.3]],need:[[28,-11],[32,-12],[30,-18]],zone:[[29,-13,8]]},
  8:{amp:[.08,.05,.05],sx:1.18,sy:1.15,bump:[[190,.16,.3]],need:[[-29,-8],[-32,-5],[-28,-13]],zone:[[-29,-8,8]]}};
const BASE=[[22,14],[-22,14],[22,-22],[-22,-22],[0,-22],[0,14],[22,-4],[-22,-4],[0,26],[-14,26]];
function shape(n){ const o=OUTL[n], ISX=o.sx, ISY=o.sy;
  for(let sd=n*37+1;sd<n*37+5000;sd++){ const q=rng(sd), p1=q()*6, p2=q()*6;
    const rad=a=>{ let s=1+Math.sin(a*2+p1)*o.amp[0]+Math.sin(a*3+p2)*o.amp[1]+Math.sin(a*5+p1)*o.amp[2]; for(const [d,h,w] of o.bump){ const t=Math.atan2(Math.sin(a-d*PI/180),Math.cos(a-d*PI/180)); s+=h*Math.exp(-t*t/(w*w)); } return s; };
    const S=(x,y)=>Math.hypot(x/ISX,y/ISY)/(IR*rad(Math.atan2(y/ISY,x/ISX)));
    if(Math.max(...BASE.concat(o.need).map(p=>S(...p)))<=IFLAT-.03) return {sd,rad,S,ISX,ISY}; } throw new Error('no island seed '+n); }
// sand mound with the island's own outline: slopes under the water so players can walk out
function moundV(M,{sh,h=3,sides=36,deep=-12}){ const rows=[[IFLAT*.5,h],[IFLAT,h*.96],[IFLAT+.12,h*.6],[1,0],[1.12,-2.2],[1.34,deep]], v=[[0,0,h]],f=[],uv=[];
  for(const [s,z] of rows) for(let k=0;k<sides;k++){ const a=k/sides*TAU, rr=IR*s*sh.rad(a); v.push([Math.cos(a)*rr*sh.ISX,Math.sin(a)*rr*sh.ISY,z]); }
  const id=(i,k)=>1+i*sides+(k%sides);
  for(let k=0;k<sides;k++){ f.push([0,id(0,k),id(0,k+1)]); uv.push([[0,0],[0,0],[0,0]]); for(let i=0;i<5;i++){ f.push([id(i,k),id(i+1,k),id(i+1,k+1),id(i,k+1)]); uv.push([[0,0],[0,0],[0,0],[0,0]]); } }
  return M.open(v,f,uv); }
// keep the dock, the way up to the hut, the hut, the tank and the bridge landing free of loose dressing
const lane=(x,y)=>{ const dx=11, dy=19, t=cl(((x)*dx+(y+24)*dy)/(dx*dx+dy*dy),0,1); return Math.hypot(x-dx*t,y+24-dy*t); };
const FREE=(x,y)=>!((x>4&&x<22&&y>-5&&y<11)||Math.hypot(x+9,y+6)<10.5||(Math.abs(x)<7.5&&y<-18)||(x>5&&x<21&&y>17)||lane(x,y)<5.5);
function ground(N,S,n,sol){ const sh=shape(n), o=OUTL[n], r=rng(n*91+5), {ISX,ISY}=sh, nearZ=(x,y,m=0)=>o.zone.some(([a,b,rr])=>Math.hypot(x-a,y-b)<rr+m);
  const mpos=(t,s)=>{ const k=IR*s*sh.rad(t); return [k*ISX*Math.cos(t),k*ISY*Math.sin(t)]; };
  const f0=N.f.length; moundV(N,{sh});
  // the mound maps sand round like a sunburst: lay it flat instead (waves along x, ripples mirrored along y)
  for(let i=f0;i<N.f.length;i++) N.uv[i]=N.f[i].map(x=>{ const p=N.v[x]; return [.43+.17*Math.sin(p[0]/9+n*1.3+p[1]/23),V('sand',.5+.4*Math.sin(p[1]/4.3+p[0]/15+n*2))]; });
  // collision: rows of flat boxes across the flat zone (3 studs tall rows, so spits and bays are followed), then radial strips down into the sea
  const edge=(y,sg)=>{ let x=0; while(x<70&&sh.S(sg*(x+.5),y)<=IFLAT-.02) x+=.5; return x; };
  for(let y0=-42;y0<42;y0+=3){ const xr=Math.min(edge(y0,1),edge(y0+1.5,1),edge(y0+3,1))-.3, xl=Math.min(edge(y0,-1),edge(y0+1.5,-1),edge(y0+3,-1))-.3; if(xr+xl<6) continue; sol.push({at:[(xr-xl)/2,y0+1.5,-1],size:[xr+xl,3.3,4]}); }
  const ts=[]; for(let k=0;k<12;k++) ts.push(k/12*TAU+.2); for(const [d,h] of o.bump) if(h>=.3) ts.push(d*PI/180-.17,d*PI/180,d*PI/180+.17);
  for(const t of ts){ const p0=mpos(t,.74), p1=mpos(t,1), p2=mpos(t,1.34), pf0=mpos(t,.45), pf1=mpos(t,.8); sol.push({a:[pf0[0],pf0[1],3],b:[pf1[0],pf1[1],2.9],w:22,th:1.5},{a:[p0[0],p0[1],3],b:[p1[0],p1[1],0],w:26,th:1.5},{a:[p1[0],p1[1],0],b:[p2[0],p2[1],-12],w:30,th:1.5}); }
  // dressing: boulders at the water line (never on the dock lane), flat stones, shells, tufts
  const nb=o.boulders??8;
  for(let i=0;i<nb;i++){ const t=i/nb*TAU+r()*.4+.3; if(Math.abs(Math.sin(t)+1)<.22&&Math.cos(t)<.5&&Math.cos(t)>-.5) continue; const p=mpos(t,.98+r()*.1); if(p[0]>5&&p[1]>16&&p[0]<22) continue; if(Math.abs(p[0])<15&&p[1]<-14) continue; if(nearZ(p[0],p[1],-2)) continue;
    rock(N,{size:[3.6+r()*3,3.2+r()*2.4,2.6+r()*2.2],seed:n*50+i,at:[p[0],p[1],-1.8],rot:r()*3,cuts:4,bevel:.3}); }
  for(let i=0,c=0;c<5&&i<60;i++){ const x=(r()-.5)*54,y=(r()-.5)*54; if(sh.S(x,y)>.78||!FREE(x,y)||nearZ(x,y,2)||(x<-3&&y>5&&x>-27&&y<30)) continue; c++; rock(N,{size:[2.4+r()*1.6,2+r()*1.4,.5+r()*.3],seed:n*70+c,at:[x,y,2.85],rot:r()*3,cuts:2,bevel:.14}); }
  for(let i=0,c=0;c<4&&i<60;i++){ const t=r()*PI*2, p=mpos(t,.88+r()*.08); if(!FREE(p[0],p[1])||nearZ(p[0],p[1])||Math.abs(p[0])<9&&p[1]<0) continue; c++; shell(S,[p[0],p[1],2.2],n*30+c); }
  for(let i=0,c=0;c<7&&i<80;i++){ const x=(r()-.5)*58,y=(r()-.5)*58; if(sh.S(x,y)>.74||!FREE(x,y)||nearZ(x,y)) continue; c++; tuft(N,{at:[x,y,2.9],n:4,len:2+r()*1.3,seed:n*11+c,band:c%3?'leaf':'palm',lift:.5}); }
  return sh; }
function shell(S,at,seed){ const q=rng(seed), s=.8+q()*.5; lathe(S,{profile:[[0,0],[.9*s,.25*s],[.7*s,.7*s],[0,.9*s]],at,sides:6,band:q()<.5?'coralpink':'bone',reps:1,seed}); }
const EXTRA={};
const isle=(n,theme)=>{ const sol=[], o={solids:sol}; if(n===5){ o.L=[.95,.2,.03]; } if(n===8){ o.L=[.05,.05,.07]; o.glow=false; } piece('Isle'+n,(W,N,L,S)=>{ ground(N,S,n,sol); theme(N,S,L,sol,W); if(EXTRA[n]) EXTRA[n](N,S,L,sol,W); },o); };
// shorthand for the boxes that make a theme collide
const bx=(sol,x,y,w,d,top,z0=0,rot=0)=>sol.push({at:[x,y,z0],size:[w,d,top-z0],rot});

// ---------------------------------------------------------------- one extra feature for each island (front and side zones, clear of hut, tank, dock lane and bridge landing)
// hex crystal or basalt column: prism with a pointed head, base buried at `at`
function crystal(M,{at,h,r,lean=[0,0],seed=1,tip=.3,band='crystal',sink=.6,skew=.25,tile=null}){
  const q=rng(seed), a0=q()*TAU, v=[],f=[],uv=[], pr=[...Array(6)].map(()=>1+(q()-.5)*.16), u0=q();
  const Cc=z=>[at[0]+lean[0]*z,at[1]+lean[1]*z,at[2]+z], z0=-sink, z1=h*(1-tip);
  const ring=(z,s)=>{ for(let k=0;k<6;k++){ const a=a0+k/6*TAU, c=Cc(z); v.push([c[0]+Math.cos(a)*r*s*pr[k],c[1]+Math.sin(a)*r*s*pr[k],c[2]]); } };
  ring(z0,1); ring(z1*.5,1.04); ring(z1,.96);
  const ap=Cc(h), sk=(q()-.5)*skew*r; v.push([ap[0]+sk*2,ap[1]+sk,ap[2]]);
  for(let k=0;k<6;k++){ const k1=(k+1)%6, ua=u0+k*.17, ub=ua+.17;
    for(let i=0;i<2;i++){ f.push([i*6+k,i*6+k1,(i+1)*6+k1,(i+1)*6+k]); const va=V(band,.96-i*.4),vb=V(band,.96-(i+1)*.4); uv.push([[ua,va],[ub,va],[ub,vb],[ua,vb]]); }
    f.push([12+k,12+k1,18]); uv.push([[ua,V(band,.55)],[ub,V(band,.55)],[(ua+ub)/2,V(band,.04)]]); }
  f.push([5,4,3,2,1,0]); uv.push([5,4,3,2,1,0].map(k=>[u0+k*.1,V(band,.9)]));
  if(tile) uv.forEach((q,i)=>q.forEach((_,j)=>{ q[j]=TL(tile,Math.cos(j*2.1+i)*.6,Math.sin(j*2.1+i)*.6); }));
  return M.solid(v,f,uv); }
// tide pool: ring of low rocks round a patch of clear water
function tidePool(N,S,{at:[x,y],rx,ry,seed}){ const q=rng(seed), n=9; disc(S,{at:[x,y,3.08],rx:rx*1.05,ry:ry*1.05,sides:14,band:'falls',seed,jit:.12});
  for(let i=0;i<n;i++){ const a=i/n*TAU+q()*.3; rock(N,{size:[2+q()*1.2,1.8+q()*.8,1.2+q()*.8],seed:seed*7+i,at:[x+Math.cos(a)*rx*1.15,y+Math.sin(a)*ry*1.15,2.4],rot:a,cuts:4,bevel:.25}); }
  tuft(N,{at:[x+rx*.7,y-ry*.6,3],n:4,len:1.8,seed,band:'leaf'}); }
// weathered log lying on the sand
function driftwood(W,{a,b,r=.7,seed=1}){ const p=[]; for(let i=0;i<=6;i++){ const t=i/6; p.push([a[0]+(b[0]-a[0])*t+Math.sin(t*5+seed)*.25,a[1]+(b[1]-a[1])*t+Math.sin(t*3+seed)*.3,a[2]+(b[2]-a[2])*t+Math.sin(t*4)*.1]); }
  tube(W,{path:p,r:t=>r*(1-.3*t),sides:8,band:'bark',around:2,pong:true,caps:'log0',jitter:.1,seed}); }
// 1: two tide pools on the front left
EXTRA[1]=(N,S,L,sol)=>{ tidePool(N,S,{at:[-23,-19],rx:4.2,ry:3,seed:11}); tidePool(N,S,{at:[-28,-10],rx:2.6,ry:2.1,seed:12}); rock(N,{size:[3.4,2.6,1.8],seed:13,at:[-19,-23,2.6],cuts:4,bevel:.25,rot:.7}); };
// 2: sand spit with driftwood, shells and two flat stones (the spit itself is the island outline)
EXTRA[2]=(N,S,L,sol,W)=>{ driftwood(W,{a:[31,-16,3.5],b:[39,-20.5,3.7],r:.75,seed:3}); driftwood(W,{a:[35,-13,3.3],b:[38.5,-11,3.4],r:.45,seed:4});
  for(const [x,y,s] of [[36,-22.5,1],[42,-22,2],[40,-17,3],[33,-19,4]]) shell(S,[x,y,2.75],s); rock(N,{size:[3.2,2.6,.7],seed:21,at:[44,-23,2.5],cuts:3,bevel:.18,rot:.5}); rock(N,{size:[2.8,2.2,.6],seed:22,at:[30,-12,2.85],cuts:3,bevel:.18,rot:1.2});
  tuft(N,{at:[34,-14,2.9],n:5,len:2.2,seed:23,band:'palm',lift:.7}); };
// 3: broken pillars and fallen drums of the same ruin
EXTRA[3]=(N,S,L,sol)=>{ blk(N,31,-9,5.4,3.8,3.8,560,{z0:1,cuts:3,bevel:.3,taper:.04,rot:.2}); cap(N,31,-9,5.4,1.5,1.5,561,.7); bx(sol,31,-9,3.6,3.6,5.4,0);
  blk(N,27,-16,3.6,3.4,3.4,562,{z0:1,cuts:3,bevel:.3,taper:.04,rot:-.3}); bx(sol,27,-16,3.2,3.2,3.6,0);
  for(let i=0;i<3;i++){ const x=30+i*2.7, y=-13.5-i*.7; tube(N,{path:[[x,y,4.4],[x+.2,y-1.2,4.45],[x+.3,y-2.5,4.4]].map(p=>[p[0]-.0,p[1],p[2]]),r:1.55-.1*i,sides:10,band:'rock',around:1,jitter:.06,seed:570+i}); }
  rock(N,{size:[3,2.6,1.2],seed:566,at:[34,-10,2.8],cuts:3,bevel:.25,rot:.4}); bx(sol,31.8,-14.4,6,2.8,3.4,2.8,0.1);
  tuft(N,{at:[28,-11.5,2.9],n:5,len:2.4,seed:9}); };
// 4: ribs and keel of a beached ship
EXTRA[4]=(N,S,L,sol,W)=>{ const x=-27, r=rng(41); board(W,[x,-12,3.3],[x,-29,3.3],1,{th:.8,band:'dark',seed:42,wear:1.4}); board(W,[x,-12.5,3.2],[x+.2,-14,4.4],.9,{th:.7,band:'dark',seed:43});
  for(let j=0;j<7;j++){ const y=-13.8-j*2.3, hw=3.6*(.62+.38*Math.sin(Math.PI*(j+.6)/7.4)), ht=4.8*(.55+.45*Math.sin(Math.PI*(j+.6)/7.4)); for(const s of [-1,1]){ if(r()<.22) continue; const hh=ht*(.55+.45*r()), p=[]; for(let i=0;i<=7;i++){ const t=i/7; p.push([x+s*(.4+hw*Math.sin(t*PI/2)),y,3.05+hh*(1-Math.cos(t*PI/2))*(.4+.6*t)]); } tube(W,{path:p,r:.3,sides:6,band:j%2?'dark':'brown',around:1,seed:j*2+s+44}); } }
  for(const [y,z,s] of [[-16,6.4,1],[-20.5,6.9,2],[-24,6]]) board(W,[x-3.3,y,z],[x-.6,y+.6,z+.8],.7,{th:.3,band:'tan',seed:50+(s||3)});
  board(W,[-31,-19,3.1],[-28.6,-16.5,3.3],1,{th:.3,band:'brown',seed:55}); board(W,[-23.5,-22.5,3],[-21.3,-24.6,3.1],.9,{th:.3,band:'tan',seed:56});
  bx(sol,x,-20.5,1.4,17,4.2,0); tuft(N,{at:[-24.5,-17,2.9],n:5,len:2.2,seed:46}); };
// 5: basalt columns
EXTRA[5]=(N,S,L,sol,W)=>{ for(const [x,y,h,rr,s] of [[-30,-10,5.2,1.35,61],[-28.2,-12.3,3.6,1.2,62],[-31.6,-12.8,2.5,1.1,63],[-29.2,-7.6,2.8,1.15,64],[-32.2,-9.2,3.9,1.2,65],[-27.6,-9,1.9,1,66]]) crystal(W,{at:[x,y,2.9],h,r:rr,seed:s,tile:'iron',tip:.05,skew:.1,lean:[(x+30)*.01,(y+10)*.01],sink:.9});
  bx(sol,-30,-10,5,5,5,0); tuft(N,{at:[-26.5,-12,2.9],n:4,len:2,seed:67}); };
// 6: purple crystal cluster
EXTRA[6]=(N,S,L,sol)=>{ for(const [x,y,h,rr,lx,ly,s] of [[-26,-21,8,1.5,.03,-.04,71],[-28.3,-19.6,5,1.1,-.22,.12,72],[-23.7,-22.3,5.8,1.2,.2,-.05,73],[-25.6,-24,3.4,.9,.05,-.3,74],[-27.7,-23.1,2.7,.8,-.2,-.2,75],[-23.9,-19.4,3,.85,.28,.15,76]]) crystal(S,{at:[x,y,2.8],h,r:rr,lean:[lx,ly],seed:s,sink:.9});
  rock(N,{size:[3.4,3,1.5],seed:77,at:[-26,-21.5,2.5],cuts:4,bevel:.3}); bx(sol,-26,-21.5,5,5,6,0); tuft(N,{at:[-22,-19,2.9],n:4,len:2,seed:78}); };
// 7: palm grove
EXTRA[7]=(N,S,L,sol,W)=>{ for(const [x,y,h,s,l] of [[28,-9.5,12.4,81,2.6],[31,-14.5,10.2,82,2.1],[26.3,-14.5,9.2,83,1.7],[32.6,-9.6,8.2,84,1.4]]){ palmTree(W,N,{at:[x,y,2.9],h,seed:s,leaves:8,lean:l,len:5.4}); bx(sol,x,y,1.3,1.3,8,0); }
  tuft(N,{at:[29.5,-12,2.9],n:5,len:2.4,seed:85}); tuft(N,{at:[27.5,-17,2.9],n:4,len:2,seed:86,band:'palm'}); };
// 8: nest of stone-white eggs beside the turtle
EXTRA[8]=(N,S,L,sol)=>{ const cx=-29, cy=-8; lathe(N,{profile:[[5.4,-.4],[4.9,.5],[3.4,.9],[2.5,.5]],at:[cx,cy,2.7],sides:16,band:'sand',reps:3,seed:5});
  for(const [x,y,s] of [[-1,-.5,1.1],[1.3,.6,1],[-.3,1.6,.95],[.7,-1.7,1.05],[-2.1,1.1,.85]]) lathe(S,{profile:[[0,0],[.9*s,.15],[1.25*s,.9*s],[1.1*s,1.8*s],[.6*s,2.4*s],[0,2.6*s]],at:[cx+x*1.45,cy+y*1.45,3.1],sides:10,band:'bone',reps:1,seed:Math.round(x*9+y*5+20)});
  tuft(N,{at:[cx+3.8,cy-2,3],n:4,len:2,seed:91}); tuft(N,{at:[cx-3.6,cy+2.4,3],n:4,len:2,seed:92,band:'palm'}); bx(sol,cx,cy,4.6,4.6,2.8,0); };

// ---------------------------------------------------------------- the eight themes
const patch=(N,x,y,rx,ry,seed)=>grassMat(N,{rx,ry,h:.5,seed,at:[x,y,2.5],drop:.4,sides:14,tufts:Math.round(2+rx*ry*.06)});
// 1: boulder steps rising to the back left, each with a grass ledge
isle(1,(N,S,L,sol)=>{ const st=[[-5,9.5,9,11,8],[-10.5,12.5,14.5,12,9.5],[-16,15.5,20,12.5,10],[-21.5,19,25.5,12,10.5],[-17,25,30.5,11.5,9]];
  st.forEach(([x,y,top,w,d],i)=>{ blk(N,x,y,top,w,d,200+i*7,{z0:-1,cuts:6}); cap(N,x,y,top,w*.5,d*.5,300+i,1.5); tuft(N,{at:[x+w*.2,y-d*.2,top+.1],n:5,len:2.6,seed:i+4,band:'leaf',lift:.8}); bx(sol,x,y,w*.85,d*.85,top-.6,0); });
  blk(N,-26,12.5,10,7,7,260,{z0:-1,bevel:.35,cuts:5}); cap(N,-26,12.5,10,3.4,3.4,320,1.2); bx(sol,-26,12.5,6,6,9.4,0);
  blk(N,-9,6.6,5.6,5.4,4.6,262,{z0:1,bevel:.3,cuts:4}); blk(N,-1.5,12,6.5,4.8,4.4,266,{z0:1,bevel:.3,cuts:4});
  patch(N,-17,9,7,3.6,330); patch(N,-25,6.5,4.4,3,331); tuft(N,{at:[-15,8.5,3.1],n:5,len:2.6,seed:8}); });
// 2: tall rock arch with hanging vines
isle(2,(N,S,L,sol)=>{ const cx=-14, cy=19, cz=15, rm=9;
  for(let j=0;j<9;j++){ const th=PI-(j+.5)*PI/9; tb(N,{at:[cx+rm*Math.cos(th),cy+((j*37)%5-2)*.2,cz+rm*Math.sin(th)],size:[4.8,8.6+(j%3)*.5,6.6],phi:th+PI/2,seed:410+j,cuts:5,bevel:.45}); }
  for(const s of [-1,1]){ blk(N,cx+s*9,cy,8.5,8.4,9,430+s,{z0:-1,cuts:6}); blk(N,cx+s*9.2,cy,cz+.4,6.6,8,440+s,{z0:7,cuts:6}); }
  blk(N,-25,14,4.5,4.6,4.2,450,{z0:-1,bevel:.3,cuts:4}); blk(N,-3.5,14.5,3.8,4,4,452,{z0:-1,bevel:.3,cuts:4});
  cap(N,cx,cy,cz+rm+3.3,4.6,3.8,460,2.2); cap(N,cx-6.6,cy,cz+rm*.8+2.2,3,3,461,1.5); cap(N,cx+6.6,cy,cz+rm*.8+2.2,3,3,462,1.5);
  tuft(N,{at:[cx,cy,cz+rm+3.4],n:5,len:3,seed:5,band:'palm',lift:1}); tuft(N,{at:[cx-8.5,cy,cz+rm*.5+3.5],n:4,len:2.4,seed:6});
  const r=rng(8); for(let i=0;i<7;i++){ const th=PI*(.14+.72*i/6), x=cx+(rm-3.5)*Math.cos(th)+.4, z=cz+(rm-3.5)*Math.sin(th)-.3, l=3.5+r()*5, y=cy-4.3, p=[]; for(let k=0;k<=4;k++) p.push([x+Math.sin(k*1.1+i)*.25,y-.2-k*.02,z-l*k/4]);
    tube(N,{path:p,r:t=>.13*(1-.5*t),sides:4,band:'leaf',around:1,seed:i+1}); for(let k=0;k<4;k++) blade(N,{from:[p[k][0],y-.3,z-l*k/4],dir:[(k%2?1:-1)*.8,-.5],len:1.5,w:1.2,curl:1.4,band:'leaf',n:2,lift:.2,seed:i*9+k}); }
  patch(N,-22,10,5,3,470); patch(N,-8,9,4,3,471); tuft(N,{at:[-14,9.5,3.1],n:5,len:2.6,seed:8});
  bx(sol,cx-9,cy,8.4,8.4,cz+.4,0); bx(sol,cx+9,cy,8.4,8.4,cz+.4,0); bx(sol,cx,cy,12,8.4,cz+rm+3.3,cz+rm-4); });
// 3: square stone pillar ruin, two tiers, mossy
isle(3,(N,S,L,sol)=>{ const x=-14,y=18.5, r=rng(33), A=[[-1,6.6],[6.6,10.8],[10.8,15.4]], B=[[15,19.4],[19.1,23.4],[23.2,27.6],[27.4,31.4]];
  A.forEach(([a,b],i)=>blk(N,x+(r()-.5)*.5,y+(r()-.5)*.5,b,12+r()*.8,12+r()*.8,500+i,{z0:a,cuts:3,bevel:.3,taper:.04,rot:(r()-.5)*.25}));
  B.forEach(([a,b],i)=>blk(N,x+(r()-.5)*.5,y+(r()-.5)*.5,b,8.4+r()*.8,8.4+r()*.8,510+i,{z0:a,cuts:3,bevel:.3,taper:.04,rot:(r()-.5)*.25}));
  cap(N,x,y,15.4,6.8,6.8,520,2.6); cap(N,x,y,31.4,5.2,5.2,521,2.8); tuft(N,{at:[x+.5,y,31.6],n:6,len:3,seed:3,band:'palm',lift:1}); tuft(N,{at:[x+5.4,y-5,15.9],n:4,len:2.4,seed:4});
  blk(N,x-9.5,y-5,5.2,5,4.4,530,{z0:1,cuts:3,bevel:.25,rot:.3}); blk(N,x+9,y-4.5,7,4.6,4.4,531,{z0:1,cuts:3,bevel:.25,rot:-.2}); cap(N,x+9,y-4.5,7,2.1,2.1,532,.8);
  blk(N,x+9,y+5,3.2,4,3.4,533,{z0:1,cuts:3,bevel:.25,rot:.6}); blk(N,x-2,y-8.4,2.8,3.4,3.2,534,{z0:1,cuts:3,bevel:.25,rot:.1}); blk(N,x-10,y+4,9.5,3.2,3.2,535,{z0:1,cuts:3,bevel:.25,rot:.8}); cap(N,x-10,y+4,9.5,1.5,1.5,536,.6);
  patch(N,-22,10,4.6,3,537); patch(N,-6,10,4,3,538); bx(sol,x,y,11.8,11.8,15.4,0); bx(sol,x,y,8,8,31,15); bx(sol,x-9.5,y-5,4.6,4.4,5.2,0); bx(sol,x+9,y-4.5,4.2,4.2,7,0); });
// 4: sea-claw rock curling over, tip hooked down
isle(4,(N,S,L,sol)=>{ const cx=-14, cz=17.5, rr=9.3, pts=[]; for(let z=-1;z<cz;z+=4.8) pts.push([cx-rr,z]); for(let a=180;a>=-62;a-=17) pts.push([cx+rr*Math.cos(a*PI/180),cz+rr*Math.sin(a*PI/180)]);
  sweep(N,{pts,th:t=>9-6.6*t,dp:t=>12.5-7*t,y:19,seed:600,over:1.4,bevel:.5});
  blk(N,-21.5,19,7,13,11,610,{z0:-1,bevel:.5,cuts:5}); blk(N,-10,12.5,5.4,5.6,4.8,611,{z0:0,bevel:.3,cuts:4}); blk(N,-25,12,4.6,4.6,4.2,612,{z0:0,bevel:.3,cuts:4});
  cap(N,cx,19,cz+rr+4.3,5.2,4,620,2.2); cap(N,-21.5,19,6.9,5.4,4.4,621,1.5); cap(N,cx-rr-2.6,19,cz+.5,3.2,3.2,622,1.3);
  tuft(N,{at:[cx,19,cz+rr+4.4],n:5,len:3.2,seed:3,band:'palm',lift:1}); tuft(N,{at:[-21.5,16,7],n:5,len:2.8,seed:4}); tuft(N,{at:[-10,12.5,5.6],n:4,len:2,seed:5});
  patch(N,-16,9,6,3,630); patch(N,-4,10,3.6,2.8,631);
  bx(sol,-21.5,19,12,10,6.9,0); bx(sol,cx-rr,19,7.4,9,cz+1,0); bx(sol,cx-4,19,9,7,cz+rr+3,cz+rr-3); });
// 5: volcano cone with a glowing crater rim and thick lava flows with dark crust edges. It stands in the back left, clear of tank (front), hut and bridge landing.
isle(5,(N,S,L,sol,W)=>{ const cx=-17, cy=22, r=rng(55), ph=[r()*6,r()*6,r()*6], sides=36, TOP=11;
  const prof=[[0,13.5],[1.5,12.6],[3.5,11.2],[5.5,9.7],[7.5,8.3],[9.5,7.1],[11.5,6.1],[13.5,5.3],[15.5,4.7],[17.2,4.3],[18.4,4],[19,3.7],[18.2,3.1],[17,2.4]].map(([z,r])=>[z*1.55,r]);
  const G=prof.map(([z,rr])=>{ const row=[]; for(let k=0;k<sides;k++){ const a=k/sides*TAU, f=1+(.13*Math.sin(3*a+ph[0])+.08*Math.sin(5*a+ph[1])+.05*Math.sin(7*a+ph[2]))*cl(z/4,0,1)+(r()-.5)*.08*cl(z/4,0,1)*(z<28?1:.3); row.push([cx+Math.cos(a)*rr*f,cy+Math.sin(a)*rr*f,z+(z>1&&z<28?(r()-.5)*.35:0)]); } return row; });
  const v=G.flat(), f=[], uv=[], n=prof.length, U=k=>k/sides*TAU*9/24, pg=z=>Math.abs(((z/9)%2+2)%2-1)*.8+.1; v.push([cx,cy,25.7]); const ctr=v.length-1;
  for(let i=0;i+1<n;i++) for(let k=0;k<sides;k++){ const a=i*sides+k,b=i*sides+(k+1)%sides; f.push([a,b,b+sides,a+sides]); const v0=V('rock',pg(prof[i][0])), v1=V('rock',pg(prof[i+1][0])); uv.push([[U(k),v0],[U(k+1),v0],[U(k+1),v1],[U(k),v1]]); }
  for(let k=0;k<sides;k++){ f.push([(n-1)*sides+k,(n-1)*sides+(k+1)%sides,ctr]); uv.push([[U(k),V('rock',.2)],[U(k+1),V('rock',.2)],[U(k+.5),V('rock',.3)]]); }
  f.push([...Array(sides).keys()].reverse()); uv.push([...Array(sides).keys()].map(()=>[0,V('rock',.8)])); N.solid(v,f,uv);
  // the real cone surface, so lava can lie on it: z picks the row, u the column (36 per turn)
  const lp=(a,b,t)=>[a[0]+(b[0]-a[0])*t,a[1]+(b[1]-a[1])*t,a[2]+(b[2]-a[2])*t];
  const surf=(z,u)=>{ let i=0; while(i<TOP-1&&prof[i+1][0]<z) i++; const t=cl((z-prof[i][0])/(prof[i+1][0]-prof[i][0]),0,1), uu=((u%sides)+sides)%sides, k=Math.floor(uu), k1=(k+1)%sides, fu=uu-k; return lp(lp(G[i][k],G[i][k1],fu),lp(G[i+1][k],G[i+1][k1],fu),t); };
  const dir=u=>{ const a=((u%sides)+sides)%sides/sides*TAU; return [Math.cos(a),Math.sin(a),0]; };
  // a strip through rows of equal length points; uv runs along it, v across (v0..v1 of the band), or from the dark slate tile when tile is set
  const strip=(M,rows,band,v0,v1,flip,us=.12,tile)=>{ const w=rows[0].length, vs=[], vu=[], f2=[], u2=[]; let L2=0;
    rows.forEach((row,i)=>{ if(i){ const a=row[w>>1], b=rows[i-1][w>>1]; L2+=Math.hypot(a[0]-b[0],a[1]-b[1],a[2]-b[2]); } row.forEach((p,j)=>{ vs.push(p); vu.push(tile?TL(tile,Math.sin(L2*.9)*.5,(j/(w-1)-.5)):[L2*us,V(band,v0+(v1-v0)*j/(w-1))]); }); });
    for(let i=0;i+1<rows.length;i++) for(let j=0;j+1<w;j++){ const a=i*w+j, q=flip?[a,a+1,a+w+1,a+w]:[a,a+w,a+w+1,a+1]; f2.push(q); u2.push(q.map(x=>vu[x])); } return M.open(vs,f2,u2); };
  const flows=[];
  const flow=(deg,z0,z1,w0,seed)=>{ const q=rng(seed), m=22, u0=((deg+360)%360)/360*sides, wob=1+q()*.8, ph2=q()*6, base=[], core=[], cl_=[], cr_=[]; flows.push(deg*PI/180);
    for(let i=0;i<=m;i++){ const t=i/m, z=z0+(z1-z0)*t, u=u0+wob*Math.sin(t*5+ph2)*(.25+t), ps=surf(z,u), per=TAU*Math.hypot(ps[0]-cx,ps[1]-cy)/sides;
      const w=w0*(.8+.6*t+.3*Math.sin(t*9+ph2))*(t>.9?1-Math.pow((t-.9)/.1,2)*.8:1), th=t>.9?.35:1, off=(c,lift)=>{ const uu=u+c*w/2/per, p=surf(z,uu), d=dir(uu); return [p[0]+d[0]*lift,p[1]+d[1]*lift,p[2]+lift*.4]; };
      base.push([-1,-.5,0,.5,1].map(c=>off(c,.14+th*.4*(1-c*c)))); core.push([-.5,0,.5].map(c=>off(c*.85,.3+th*.5*(1-c*c*.9))));
      cl_.push([1,1.12,1.34].map((c,j)=>off(-c*(1+.15*Math.sin(t*7+ph2)),[.22,.26,.08][j]))); cr_.push([1,1.12,1.34].map((c,j)=>off(c*(1+.15*Math.sin(t*7+ph2+2)),[.22,.26,.08][j]))); }
    strip(S,base,'coralorange',.1,.9,false,.1); strip(L,core,'rock',.3,.7,false); strip(W,cl_,'dark',.1,.9,true,.2,'iron'); strip(W,cr_,'dark',.1,.9,false,.2,'iron');
    for(let i=0;i<3;i++){ const t=.12+i*.3+q()*.1, z=z0+(z1-z0)*t, u=u0+wob*Math.sin(t*5+ph2)*(.25+t)+(q()-.5)*.5, p=surf(z,u), d=dir(u); box(W,{size:[1.1+q()*.6,.9+q()*.4,.45],at:[p[0]+d[0]*.5,p[1]+d[1]*.5,p[2]+.25],tile:"iron",taper:.5,rot:q()*3}); } };
  flow(-80,29,4.4,3.2,1); flow(-28,29,10,2.6,2); flow(-132,29,6.5,2.8,3); flow(172,29,4.8,2.4,4); flow(52,29,12,2,5);
  // glowing rim and lava lake
  const rim=[]; for(let k=0;k<=sides;k++){ const p=G[TOP][k%sides], a=k/sides*TAU; rim.push([p[0]+Math.cos(a)*.08,p[1]+Math.sin(a)*.08,p[2]+.4]); }
  tube(L,{path:rim,r:.55,sides:6,band:'rock'}); disc(L,{at:[cx,cy,27],rx:2.35,ry:2.35,sides:14,band:'rock',seed:3});
  // heaped rocks round the base, a few on the flanks, and a ragged lip on the crater
  const away=a=>Math.min(...flows.map(fa=>Math.abs(Math.atan2(Math.sin(a-fa),Math.cos(a-fa)))));
  for(let i=0;i<9;i++){ const a=i/9*TAU+.4; if(away(a)<.38) continue; const z=.6+r()*3.5, u=a/TAU*sides, p=surf(z,u), dd=dir(u);
    rock(N,{size:[4+r()*2,3.6+r()*1.8,3+r()*1.6],seed:700+i,at:[p[0]-dd[0]*.5,p[1]-dd[1]*.5,z],rot:a,cuts:5,bevel:.3}); }
  for(let i=0;i<5;i++){ const a=i/5*TAU+1.1; if(away(a)<.4) continue; const z=7+r()*11, u=a/TAU*sides, p=surf(z,u), dd=dir(u); rock(N,{size:[3+r()*1.5,2.8+r(),2.6+r()*1.2],seed:740+i,at:[p[0]-dd[0]*.9,p[1]-dd[1]*.9,z],rot:a,cuts:5,bevel:.3}); }
  for(let k=0;k<sides;k+=4){ const a=k/sides*TAU; if(away(a)<.3) continue; const p=G[TOP][k], dd=dir(k);
    rock(N,{size:[1.7+r()*.8,1.5+r()*.6,2+r()],seed:730+k,at:[p[0]+dd[0]*.1,p[1]+dd[1]*.1,p[2]-.8],rot:a,cuts:4,bevel:.25}); }
  tuft(N,{at:[-4,12,3],n:5,len:2.6,seed:6}); tuft(N,{at:[-28,3,3],n:5,len:2.6,seed:7}); patch(N,-27,6,5,2.4,720); patch(N,0,14,3,3.4,721);
  for(const [top,w] of [[6.5,21],[13,15],[20,11],[27,8.4]]) bx(sol,cx,cy,w,w,top,0); });
// 6: sharp spires with an opening between them
isle(6,(N,S,L,sol)=>{ spire(N,{at:[-24.5,19.5,-1],r:7.6,h:36,sides:5,seed:800,lean:[1.8,.6]}); spire(N,{at:[-4.5,18,-1],r:6.2,h:28,sides:5,seed:801,lean:[-1.2,.4]}); spire(N,{at:[-14.5,27.5,-1],r:5.6,h:29,sides:5,seed:802,lean:[.4,0]});
  spire(N,{at:[-28,13.5,-1],r:3.8,h:16,sides:5,seed:803,lean:[-.8,-.4]}); spire(N,{at:[-2,13,-1],r:3.4,h:14,sides:5,seed:804,lean:[.5,-.5]}); spire(N,{at:[-19,11,-1],r:3,h:11,sides:5,seed:805}); spire(N,{at:[-10,12,-1],r:2.6,h:9,sides:5,seed:806});
  const pts=[[-19,5],[-18.8,10],[-17.6,14.6],[-14.6,18.2],[-11.6,14.6],[-10.4,10],[-10.2,5]]; sweep(N,{pts,th:t=>4,dp:t=>8,y:18.5,seed:810,over:1.5,bevel:.35});
  blk(N,-23,16,6.5,10,9,820,{z0:-1,bevel:.4,cuts:5}); blk(N,-6.8,15,5.5,8,7.6,821,{z0:-1,bevel:.4,cuts:5}); blk(N,-14,11.5,2,3.4,3.2,822,{z0:1.3,bevel:.2,cuts:3});
  cap(N,-23,13,6.4,4,2.8,830,1.2); tuft(N,{at:[-23,13,6.6],n:5,len:2.4,seed:2}); tuft(N,{at:[-9,10.5,3],n:5,len:2.5,seed:3}); patch(N,-16,8.4,6,2.6,831);
  bx(sol,-23.5,19.5,10,10,10,0); bx(sol,-23.5,19.5,7,7,26,10); bx(sol,-6,18,8.4,8.4,9,0); bx(sol,-6,18,5.6,5.6,20,9); bx(sol,-14.5,27.5,7,7,17,0); });
// 7: layered terraces with a waterfall into a small pool
isle(7,(N,S,L,sol)=>{ const T=[[-14,21,11,24,17],[-14.5,22.4,19.5,17,12.4],[-15,23.8,28.5,11,9]];
  T.forEach(([x,y,top,w,d],i)=>{ blk(N,x,y,top,w,d,900+i*9,{z0:-1,cuts:6,bevel:.55,taper:.06}); });
  cap(N,-17,26,11.2,7,3.8,910,1.6); cap(N,-23,21,11.2,3,5,913,1.5); cap(N,-6.5,22,11.2,3,4.4,914,1.4); cap(N,-17,27.4,19.7,5,2.8,911,1.4); cap(N,-21,23,19.7,2.4,4.6,915,1.3); cap(N,-15.5,26,28.7,4.4,3.4,912,1.5);
  tuft(N,{at:[-16,25.4,28.8],n:5,len:2.8,seed:3,band:'palm',lift:1}); tuft(N,{at:[-23,21,11.3],n:5,len:2.4,seed:4}); tuft(N,{at:[-19,27,19.8],n:4,len:2.2,seed:5}); tuft(N,{at:[-6.5,22,11.3],n:4,len:2.2,seed:6});
  const fx=-12.5, fy=[12.7,16.6,19.9], top=[11,19.5,28.5];
  for(let i=0;i<3;i++){ const f=fy[i], z=top[i], zb=i?top[i-1]+.2:3.3, pts=[[fx,f+2.6,z+.25],[fx,f+.2,z+.25],[fx,f-.7,z-1],[fx,f-1.2,z-3.4]]; for(let k=1;k<=4;k++) pts.push([fx,f-1.2-.9*k/4,z-3.4-(z-3.4-zb)*k/4]); ribbon(S,{pts,w:t=>3.4-.3*t,band:'falls',uw:9,vt:[.05,.95]}); }
  disc(S,{at:[-12.5,9.2,3.3],rx:5.2,ry:3.4,sides:14,band:'falls',seed:3,jit:.12}); disc(S,{at:[-12.5,17.3,19.7],rx:2.4,ry:1.3,sides:10,band:'falls',seed:4}); disc(S,{at:[-12.5,13.6,11.2],rx:2.6,ry:1.4,sides:10,band:'falls',seed:5});
  const r=rng(77); for(let i=0;i<8;i++){ const a=i/8*PI*2+.3, x=-12.5+Math.cos(a)*5.8, y=9.2+Math.sin(a)*4.2; if(y<6.2||(a>1.2&&a<2.1)) continue; rock(N,{size:[2.2+r()*1.2,2+r()*1,1.4+r()],seed:920+i,at:[x,y,2.4],rot:a,cuts:4,bevel:.25}); }
  patch(N,-24,9,4,2.6,916);
  bx(sol,-14,21,23,16,11,0); bx(sol,-14.5,22.4,16,11.4,19.5,0); bx(sol,-15,23.8,10,8,28.5,0); });
// 8: giant stone turtle lying down, head up, grass on the shell
isle(8,(N,S,L,sol)=>{ const cx=-14, cy=22.5, r=rng(88), sides=18, rx=12.2, ry=11, v=[],f=[],uv=[];
  const rows=[[1,-1],[1,2.2],[.98,5.6],[.84,9.4],[.55,12],[.28,13.2]], ph=r()*6, U=k=>k/sides*PI*2*10/24, pg=z=>Math.abs(((z/9)%2+2)%2-1)*.8+.1;
  rows.forEach(([s,z])=>{ for(let k=0;k<sides;k++){ const a=k/sides*PI*2, bump=1+.06*Math.sin(a*6+ph)+(r()-.5)*.05; v.push([cx+Math.cos(a)*rx*s*bump,cy+Math.sin(a)*ry*s*bump,z]); } }); v.push([cx,cy,13.7]);
  const tp=v.length-1, m=rows.length-1; for(let i=0;i<m;i++) for(let k=0;k<sides;k++){ const a=i*sides+k,b=i*sides+(k+1)%sides, z0=rows[i][1], z1=rows[i+1][1]; f.push([a,b,b+sides,a+sides]); uv.push([[U(k),V('rock',pg(z0))],[U(k+1),V('rock',pg(z0))],[U(k+1),V('rock',pg(z1))],[U(k),V('rock',pg(z1))]]); }
  for(let k=0;k<sides;k++){ f.push([m*sides+k,m*sides+(k+1)%sides,tp]); uv.push([[U(k),V('rock',.7)],[U(k+1),V('rock',.7)],[U(k+.5),V('rock',.8)]]); }
  f.push([...Array(sides).keys()].reverse()); uv.push([...Array(sides).keys()].map(()=>[0,V('rock',.5)])); N.solid(v,f,uv);
  // chunky plates round the rim, flippers, then neck and head looking out to sea
  for(let i=0;i<10;i++){ const a=i/10*PI*2+.2; if(Math.sin(a)<-.7&&Math.abs(Math.cos(a))<.5) continue; rock(N,{size:[5.6,3.8,3.8],seed:950+i,at:[cx+Math.cos(a)*rx*.95,cy+Math.sin(a)*ry*.95,1+((i*7)%3)*.5],rot:a+PI/2,cuts:4,bevel:.4}); }
  for(const s of [-1,1]){ rock(N,{size:[5.4,7.6,3.2],seed:970+s,at:[cx+s*12.4,cy-6.4,0],rot:-s*.55,cuts:4,bevel:.4}); rock(N,{size:[4.6,5.6,3.4],seed:972+s,at:[cx+s*10,cy+8,0],rot:s*.6,cuts:4,bevel:.4}); }
  tb(N,{at:[cx,cy-10.4,11.6],size:[7.6,6.4,9.6],phi:.1,plane:'yz',seed:980,cuts:5,bevel:.6}); tb(N,{at:[cx,cy-12.2,17.2],size:[8.6,7.2,7],phi:-.05,plane:'yz',seed:981,cuts:5,bevel:.7});
  rock(N,{size:[5.8,3.8,3.2],seed:982,at:[cx,cy-14.6,14.2],cuts:4,bevel:.5}); rock(N,{size:[8,2.6,1.4],seed:983,at:[cx,cy-14.6,19.6],cuts:3,bevel:.4}); rock(N,{size:[5,3,2.4],seed:984,at:[cx,cy-9.6,15],cuts:4,bevel:.3});
  for(const s of [-1,1]) lathe(L,{profile:[[0,-1.1],[.8,-.7],[1.1,0],[.8,.7],[0,1.1]],at:[cx+s*4.1,cy-13.4,18.4],sides:8,band:'white',reps:1});
  cap(N,cx,cy+1.5,13.7,7.6,6.8,990,2.8); tuft(N,{at:[cx+1,cy+2.5,13.9],n:6,len:3.2,seed:3,band:'palm',lift:1}); tuft(N,{at:[cx-4,cy,13.5],n:4,len:2.4,seed:4}); cap(N,cx+9,cy+4,6.4,2.8,2.8,991,1.2); tuft(N,{at:[cx+9,cy+4,6.6],n:4,len:2.2,seed:5});
  patch(N,-24,10,4,2.6,992); patch(N,-4,10,3.4,2.4,993);
  bx(sol,cx,cy,20,18,8,0); bx(sol,cx,cy-11.5,7,7,21,0); bx(sol,cx-12.4,cy-6.4,5,7,3.4,0); bx(sol,cx+12.4,cy-6.4,5,7,3.4,0); });

// ---------------------------------------------------------------- the small pieces
// sign: two posts and an empty cream panel
piece('SignPlot',(W)=>{ for(const s of [-1,1]) post(W,{r:.27,h:6.2,at:[s*1.55,0,-.6],seed:12+s,sides:8,lean:.02});
  slat(W,[-1.9,-.22,3.6],[1.9,-.22,3.6],3,{up:[0,-1,0],th:.3,band:'white',seed:3}); for(const z of [5.2,2.0]) slat(W,[-2,-.3,z],[2,-.3,z],.5,{up:[0,-1,0],th:.4,band:'brown',seed:z});  slat(W,[-2,-.3,5.95],[2,-.3,5.95],.6,{up:[0,-1,0],th:.5,band:'dark',seed:9}); },{spots:{face:[0,-.45,3.6]}});

// rope bridge span: along -y from 0 to -24, ends at z=4, sags 1.2
const bz=y=>4-1.2*4*(-y/24)*(1-(-y/24));
const span=(name,up)=>piece(name,(W)=>{ const r=rng(21), h=y=>bz(y)+up*(1+y/24);  // up: extra height at the hub end (y=0), none at y=-24
  for(let j=0;j<20;j++){ const y=-.6-j*1.2, m=(h(y+.5)-h(y-.5))/1; slat(W,[-2.8+(r()-.5)*.1,y,h(y)],[2.8+(r()-.5)*.1,y,h(y)],1.02,{th:.34,up:norm([0,-m,1]),band:['brown','brown','tan','brown','brown'][j%5],seed:j+1,end:'saw'+j%3}); }
  for(const s of [-1,1]){ sag(W,{a:[s*2.95,0,7+up],b:[s*2.95,-24,7],drop:1.2,r:.16,seed:s+3,n:12}); sag(W,{a:[s*2.9,0,3.8+up],b:[s*2.9,-24,3.8],drop:1.2,r:.17,seed:s+9,n:12});
    for(let k=1;k<10;k++){ const y=-k*2.4; tube(W,{path:[[s*2.95,y,h(y)+3.6],[s*2.95,y,h(y)+.1]],r:.06,sides:4,band:'rope',around:1,seed:k}); } } },{solids:[0,1,2,3].map(i=>{ const y0=-i*6,y1=-(i+1)*6, h2=y=>bz(y)+up*(1+y/24)+.17; return {a:[0,y0,h2(y0)],b:[0,y1,h2(y1)],w:5.6,th:.6}; })});
span('BridgeSpan',0); span('BridgeRamp',1);
piece('BridgePost',(W)=>{ for(const s of [-1,1]){ post(W,{r:.8,h:21,at:[s*3.5,0,-12],seed:30+s,sides:8,lean:.03,caps:'log0'}); coil(W,{R:.8,r:.22,turns:2,at:[s*3.5,0,6.3],seed:s+4,step:8}); coil(W,{R:.8,r:.22,turns:2,at:[s*3.5,0,3.2],seed:s+7,step:8}); }
 });

// dock: 10 wide, 36 long (y 0 to -36), deck top at z=4, wider 16 x 8 end platform
piece('Dock',(W)=>{ const r=rng(5), bands=['brown','brown','tan','brown'], Z=4, pick=a=>a[Math.floor(r()*a.length)];
  for(let i=0;i<5;i++) slat(W,[-4+i*2,0,3],[-4+i*2,-2.3,Z],1.92,{th:.45,band:pick(bands),seed:90+i}); // ramp from the beach (z=3) up to the deck
  const plank=(x0,x1,y)=>{ const mid=x0+(x1-x0)*(.35+r()*.3), cut=(x1-x0)>9.5&&r()<.5; const seg=cut?[[x0,mid-.02],[mid+.02,x1]]:[[x0,x1]]; for(const [a,b] of seg) slat(W,[a+(r()-.5)*.5,y,Z+(r()-.5)*.05],[b+(r()-.5)*.5,y,Z+(r()-.5)*.05],1.86,{th:.45,band:pick(bands),seed:Math.floor(r()*1e5),end:'saw'+Math.floor(r()*3)}); };
  for(let y=-3.25;y>-28;y-=1.9) plank(-5,5,y); for(let y=-28.9;y>-36;y-=1.9) plank(-8,8,y);
  for(const x of [-3.8,0,3.8]) slat(W,[x,-.5,3.5],[x,-27.8,3.5],.8,{th:.7,band:'dark',seed:x+30}); for(const x of [-6,6]) slat(W,[x,-28.4,3.5],[x,-35.6,3.5],.8,{th:.7,band:'dark',seed:x+31});
  slat(W,[-8,-30,3.5],[8,-30,3.5],.8,{th:.7,band:'dark',seed:32}); slat(W,[-8,-34,3.5],[8,-34,3.5],.8,{th:.7,band:'dark',seed:33});
  for(const s of [-1,1]){ slat(W,[s*5.12,-2.3,3.65],[s*5.12,-28,3.65],.95,{up:[s,0,0],th:.4,band:'dark',seed:40+s}); slat(W,[s*8.12,-28.5,3.65],[s*8.12,-36,3.65],.95,{up:[s,0,0],th:.4,band:'dark',seed:42+s}); }
  slat(W,[-8.1,-36.12,3.65],[8.1,-36.12,3.65],.95,{up:[0,-1,0],th:.4,band:'dark',seed:44}); slat(W,[-8.1,-28.1,3.65],[-5.2,-28.1,3.65],.95,{up:[0,1,0],th:.4,band:'dark',seed:45}); slat(W,[5.2,-28.1,3.65],[8.1,-28.1,3.65],.95,{up:[0,1,0],th:.4,band:'dark',seed:46});
  const P=[]; for(const s of [-1,1]){ for(const y of [-2.8,-11.5,-20.2]) P.push([s*5.3,y]); P.push([s*5.3,-28.3]); P.push([s*8.3,-28.3],[s*8.3,-32],[s*8.3,-35.5]); }
  P.forEach(([x,y],i)=>{ post(W,{r:.62,h:17.9,at:[x,y,-12],seed:i+3,sides:7,lean:.03,caps:'log'+i%3}); });
  for(const [x,y] of [[-8.3,-28.3],[8.3,-28.3],[-8.3,-35.5],[8.3,-35.5]]) coil(W,{R:.62,r:.19,turns:2,at:[x,y,3.7],seed:x+y,step:8});
  const S=(a,b,d=.7)=>sag(W,{a:[a[0],a[1],5.3],b:[b[0],b[1],5.3],drop:d,r:.15,n:5,seed:a[0]+a[1]});
  for(const s of [-1,1]){ const q=[[s*5.3,-2.8],[s*5.3,-11.5],[s*5.3,-20.2],[s*5.3,-28.3]]; for(let i=0;i<3;i++) S(q[i],q[i+1]); S([s*5.3,-28.3],[s*8.3,-28.3],.3); S([s*8.3,-28.3],[s*8.3,-32],.4); S([s*8.3,-32],[s*8.3,-35.5],.4); } },
  {solids:[{a:[0,0,3],b:[0,-2.3,4],w:10,th:1},{a:[0,-2.3,4],b:[0,-28.5,4],w:10,th:1},{a:[0,-28.5,4],b:[0,-36,4],w:16,th:1}],spots:{line:[0,-36,4]}});

// wooden hut on short stilts: red plank roof, porch with striped awning, door, two shuttered windows
const Zf=2.2;
piece('Hut',(W,N,L)=>{ const Hr=12.8, E=9, run=5.4, rise=Hr-E, rz=y=>Hr-rise*Math.abs(y)/run, r=rng(11), pick=a=>a[Math.floor(r()*a.length)], P=(x,y,z)=>[x,y,z];
  for(const [x,y] of [[-5.1,-4.5],[5.1,-4.5],[-5.1,4.3],[5.1,4.3],[-5.1,0],[5.1,0]]) post(W,{r:.5,h:2.1,at:[x,y,-.2],seed:Math.floor(x*3+y),lean:.01,sides:8});
  for(const x of [-5.3,5.3]) post(W,{r:.36,h:9.4,at:[x,-4.85,Zf-.2],seed:x+40,lean:.01,sides:8});
  deck(W,[[[-5.4,-4.8],[5.4,-4.8],[5.4,4.8],[-5.4,4.8]]],Zf,{w:1.9,th:.45,seed:6}); for(const y of [-3.6,0,3.6]) slat(W,[-5.3,y,Zf-.46],[5.3,y,Zf-.46],.8,{th:.6,band:'dark',seed:y+20});
  slat(W,[-5.5,-4.9,Zf-.1],[5.5,-4.9,Zf-.1],.9,{up:[0,-1,0],th:.35,band:'dark',seed:21}); for(const s of [-1,1]) slat(W,[s*5.5,-4.9,Zf-.1],[s*5.5,4.9,Zf-.1],.9,{up:[s,0,0],th:.35,band:'dark',seed:22+s});
  // walls: front (boards, up close), sides and back (slats); tops follow the roof underside
  const top=y=>rz(y)-.2, Wb=['brown','tan','brown','dark','tan'];
  const col=(x0,x1,zlo,zhi,i)=>{ const n=Math.max(1,Math.round((x1-x0)/1.1)), w=(x1-x0)/n; for(let k=0;k<n;k++){ const x=x0+w*(k+.5); board(W,P(x,-2,zlo),P(x,-2,Math.min(zhi,top(-2))),w-.03,{up:[0,-1,0],th:.26,band:pick(Wb),seed:i*9+k+Math.floor(zlo*3)}); } };
  col(-5,-4.1,Zf,99,1); col(-2.5,-1.6,Zf,99,2); col(1.6,2.5,Zf,99,3); col(4.1,5,Zf,99,4); col(-1.6,1.6,10.2,99,5);
  for(const s of [-1,1]){ const a=s>0?2.5:-4.1, b=s>0?4.1:-2.5; col(a,b,Zf,5.5,6+s); col(a,b,8.4,99,8+s); }
  for(let i=0;i<9;i++){ const x=-4.45+i*1.11; slat(W,P(x,4.6,Zf),P(x,4.6,top(4.6)),1.08,{up:[0,1,0],th:.3,band:pick(Wb),seed:60+i}); }
  for(const s of [-1,1]) for(let i=0;i<6;i++){ const y=-1.45+i*1.1; slat(W,P(s*5,y,Zf),P(s*5,y,top(y)),1.08,{up:[s,0,0],th:.3,band:pick(Wb),seed:80+i+s*9}); }
  // door and window frames, sill, shutters
  for(const s of [-1,1]){ board(W,P(s*1.5,-2.1,Zf),P(s*1.5,-2.1,10.3),.34,{up:[0,-1,0],th:.4,band:'dark',seed:90+s}); }
  board(W,P(-1.7,-2.1,10.35),P(1.7,-2.1,10.35),.55,{up:[0,-1,0],th:.4,band:'dark',seed:93});
  for(const s of [-1,1]){ const a=s>0?2.5:-4.1, b=s>0?4.1:-2.5, cx=(a+b)/2;
    for(const x of [a+.1,b-.1]) board(W,P(x,-2.1,5.4),P(x,-2.1,8.5),.24,{up:[0,-1,0],th:.4,band:'dark',seed:100+x}); board(W,P(a,-2.1,8.6),P(b,-2.1,8.6),.45,{up:[0,-1,0],th:.4,band:'dark',seed:105+s});
    board(W,P(a-.15,-2.45,5.4),P(b+.15,-2.45,5.4),.7,{th:.3,band:'tan',seed:107+s});
    for(const x of [s>0?b+.37:a-.37,s>0?a-.37:b+.37]) slat(W,P(x,-2.12,5.45),P(x,-2.12,8.4),.66,{up:[0,-1,0],th:.2,band:'tan',seed:110+x}); }
  // porch rails (3 high), steps
  const rail=(a,b,up,z,w=.45,th=.3)=>board(W,P(a[0],a[1],z),P(b[0],b[1],z),w,{up,th,band:'tan',seed:Math.floor(a[0]*7+a[1]*3+z*5)});
  for(const [x0,x1] of [[-5.3,-1.7],[1.7,5.3]]){ rail([x0,-4.85],[x1,-4.85],[0,-1,0],Zf+3,.5); rail([x0,-4.85],[x1,-4.85],[0,-1,0],Zf+1.5,.3,.25); for(let x=x0+.7;x<x1-.3;x+=1.15) slat(W,P(x,-4.85,Zf),P(x,-4.85,Zf+3),.3,{up:[0,-1,0],th:.25,band:'brown',seed:x*9}); }
  for(const s of [-1,1]){ rail([s*5.3,-4.85],[s*5.3,-2.1],[s,0,0],Zf+3,.5); rail([s*5.3,-4.85],[s*5.3,-2.1],[s,0,0],Zf+1.5,.3,.25); for(const y of [-3.9,-3,-2.4]) slat(W,P(s*5.3,y,Zf),P(s*5.3,y,Zf+3),.3,{up:[s,0,0],th:.25,band:'brown',seed:y*9+s}); }
  slat(W,[-1.6,-5.6,1.5],[1.6,-5.6,1.5],1.5,{th:.5,band:'tan',seed:120}); slat(W,[-1.6,-6.8,.8],[1.6,-6.8,.8],1.5,{th:.5,band:'brown',seed:121}); for(const s of [-1,1]) slat(W,[s*1.75,-4.9,Zf-.1],[s*1.75,-7.3,.45],.5,{up:[s,0,0],th:.4,band:'dark',seed:122+s});
  // roof: layered boards from eave to ridge like the shop
  for(const s of [-1,1]){ const n=norm([0,s*rise/run,1]), rows=6;
    for(let i=0;i<rows;i++){ const t0=i/rows,t1=(i+1.3)/rows, y=s*4.95*(1-(t0+t1)/2), z=rz(y)+.28+.04*(i%2); let x=-6.3;
      while(x<6.1){ const l=Math.min(2.4+r()*2.4,6.2-x+(r()*.2)); if(l<.7) break; slat(W,[x,y,z],[x+l-.04,y,z],1.5,{up:norm(add(n,[0,s*.16,0])),th:.22,band:pick(['red','red','red','red','red','dark']),seed:300+i*13+Math.round(x*3)+s,end:'saw'+i%3}); x+=l; } }
    for(const sx of [-1,1]) board(W,P(sx*6.3,s*5.7,rz(5.7)+.02),P(sx*6.3,0,Hr+.3),.8,{up:[sx,0,0],th:.34,band:'tan',seed:330+sx+s}); }
  board(W,P(-6.4,0,Hr+.55),P(6.4,0,Hr+.55),.9,{th:.5,band:'dark',seed:340});
  awning(W,{x0:-5,x1:5,y:-2.18,z:10.05,out:2.55,fall:1.1,lip:.7});
  board(W,P(-5.3,-5.0,8.3),P(-5.3,-6.2,8.3),.3,{th:.3,band:'dark',seed:350}); lantern(W,L,{at:[-5.3,-6.1,6.4],s:.95});
  },{solids:[{at:[0,0,Zf-.6],size:[10.8,9.6,.6]},{at:[0,4.6,Zf],size:[10,.5,8]},{at:[-5,1.3,Zf],size:[.5,6.6,8]},{at:[5,1.3,Zf],size:[.5,6.6,8]},{at:[-3.3,-2,Zf],size:[3.4,.5,8]},{at:[3.3,-2,Zf],size:[3.4,.5,8]},{at:[0,-2,Zf+8],size:[3.2,.5,1.2]},{a:[0,-7.4,0],b:[0,-4.9,Zf],w:3.2,th:.8}],spots:{door:[0,-4,Zf]}});

// fish tank bowl: wooden rope-wrapped base, brass collar and lid ring. The glass (radius 5.2, centre spots.glass) is NOT modelled.
const brass=(M,{profile,at=[0,0,0],sides=20})=>{ const v=[],f=[],uv=[],n=profile.length; for(const [rr,h] of profile) for(let k=0;k<sides;k++){ const a=k/sides*PI*2; v.push([at[0]+Math.cos(a)*rr,at[1]+Math.sin(a)*rr,at[2]+h]); }
  for(let i=0;i+1<n;i++) for(let k=0;k<sides;k++){ const a=i*sides+k,b=i*sides+(k+1)%sides; f.push([a,b,b+sides,a+sides]); uv.push([0,0,0,0].map((_,j)=>TL('brass',Math.cos(k*.6+j)*.6,Math.sin(i+j)*.6))); }
  const ks=[...Array(sides).keys()]; f.push(ks.slice().reverse()); uv.push(ks.map(()=>TL('brass',0,0))); f.push(ks.map(k=>(n-1)*sides+k)); uv.push(ks.map(()=>TL('brass',0,0))); return M.solid(v,f,uv); };
piece('TankBowl',(W,N,L,S)=>{ const cz=7.1, ring=(rr,z,th,seed)=>{ const p=[]; for(let i=0;i<=22;i++){ const a=i/22*PI*2; p.push([Math.cos(a)*rr,Math.sin(a)*rr,z]); } tube(W,{path:p,r:th,sides:5,band:'rope',around:2,dens:100,seed}); };
  lathe(W,{profile:[[4.3,0],[5.85,.22],[6,1],[5.9,2],[4.9,2.5],[2.4,2.5]],sides:22,band:'brown',reps:5,seed:3}); ring(6.02,.62,.2,1); ring(5.98,1.4,.2,2); ring(5.92,2.05,.18,3);
  brass(W,{profile:[[3,2.5],[3.95,2.52],[4.1,2.9],[3.8,3.35],[3.35,3.5],[3.2,3.0]],sides:22}); brass(W,{profile:[[2.6,11.3],[3.15,11.45],[3.2,11.9],[2.85,12.3],[1.8,12.5],[0,12.55]],sides:20});
  const q=[]; for(let i=0;i<=10;i++){ const a=i/10*PI*2; q.push([Math.cos(a)*.38,0,12.62+Math.sin(a)*.38]); } tube(W,{path:q,r:.09,sides:5,band:'dark',around:1,seed:4});
  // inside the glass: sand, small corals, green weeds, tiny rock arch (everything within 4.6 of the centre)
  lathe(N,{profile:[[2.6,3],[3.2,3.4],[3.4,3.9],[2.8,4.2],[1.6,4.3],[0,4.25]],sides:16,band:'sand',reps:3,seed:5});
  const co=(x,y,h,band,seed)=>{ const rr=rng(seed); for(let b=0;b<3;b++){ const a=b/3*PI*2+rr(), p=[[x,y,4.1],[x+Math.cos(a)*.15,y+Math.sin(a)*.15,4.1+h*.45],[x+Math.cos(a)*.55,y+Math.sin(a)*.55,4.1+h*.8],[x+Math.cos(a)*.8,y+Math.sin(a)*.8,4.1+h]]; tube(S,{path:p,r:t=>.2*(1-.45*t),sides:5,band,around:1,seed:seed+b}); } };
  co(-1.6,-1,1.9,'coralpink',1); co(1.9,.6,1.6,'coralorange',2); co(-.7,1.9,2.1,'coralviolet',3); co(.3,-2.3,1.5,'coralpink',4); lathe(S,{profile:[[0,0],[.95,.05],[1.15,.5],[.8,.95],[0,1.1]],at:[-2.5,.6,4],sides:8,band:'coralviolet',reps:1}); lathe(S,{profile:[[0,0],[.7,.05],[.85,.4],[.5,.7],[0,.8]],at:[2.5,-1.4,3.95],sides:8,band:'coralorange',reps:1});
  tuft(N,{at:[-1.9,1.4,4.1],n:5,len:3,seed:7,band:'leaf',lift:1.6}); tuft(N,{at:[2.1,1.7,4],n:5,len:2.6,seed:8,band:'palm',lift:1.5}); tuft(N,{at:[.4,.2,4.2],n:4,len:2.2,seed:9,band:'leaf',lift:1.4});
  rock(N,{size:[.9,.9,2],seed:11,at:[.4,-1.4,3.95],cuts:3,bevel:.12}); rock(N,{size:[.9,.9,2],seed:12,at:[2.3,-1.1,3.95],cuts:3,bevel:.12}); rock(N,{size:[3.3,1,.8],seed:13,at:[1.35,-1.25,5.55],cuts:3,bevel:.12});
  },{spots:{glass:[0,0,7.1]}});
