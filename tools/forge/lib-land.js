// Land kit: cliff blocks, grass caps and plants that the layout repeats. Every cliff block is convex, so a hull collision is exact.
import {rock,tuft,palmTree,blade,tube,lathe,rng,uvBand,uvTile} from './forge.js';
import {piece} from './pieces.js';

// Soft, tufted, uneven grass mat: one lush cap with a rounded edge that drapes over a rim, a dark hem, leaves along the edge and tufts on top.
// Centre top at about at.z+h, the edge hangs down by up to `drop`.
// The grass row does not tile upwards, but pixel lines 412 and 546 match once shifted by 128 px. So the cap is cut along lines 134 px apart
// and every strip shifts by 128 px: one continuous leaf pattern, no mirrored lines and no patches.
const GR={den:56,y0:412,h:134,shift:.125};
function leafCut(N,v,f,P,u0,place){ const uv=[], out=[], mid=new Map(), PP=P.map(p=>[p[0]*GR.den/1024,p[1]*GR.den/GR.h]);
  const cut=(a,b,k)=>{ const [i,j]=a<b?[a,b]:[b,a], key=i+','+j+','+k; if(!mid.has(key)){ const t=(k-PP[i][1])/(PP[j][1]-PP[i][1]), mix=(p,q)=>p.map((x,n)=>x+(q[n]-x)*t); mid.set(key,v.length); v.push(mix(v[i],v[j])); PP.push(mix(PP[i],PP[j])); PP[PP.length-1][1]=k; } return mid.get(key); };
  for(const q of f){ const w=q.map(x=>PP[x][1]), lo=Math.floor(Math.min(...w)+1e-6), hi=Math.ceil(Math.max(...w)-1e-6); let rest=q;
    for(let k=lo+1;k<=hi;k++){ const a=[],b=[]; if(k<hi) rest.forEach((x,i)=>{ const y=rest[(i+1)%rest.length], p=PP[x][1]-k, r=PP[y][1]-k; if(p<=1e-6) a.push(x); if(p>=-1e-6) b.push(x); if(p*r<0&&Math.abs(p)>1e-6&&Math.abs(r)>1e-6){ const m=cut(x,y,k); a.push(m); b.push(m); } }); else a.push(...rest);
      if(a.length>2){ out.push(a); uv.push(a.map(x=>[u0+PP[x][0]+(k-1)*GR.shift,1-(GR.y0+(PP[x][1]-k+1)*GR.h)/1024])); } rest=b; } }
  return [out,uv]; }
export function grassMat(N,{rx,ry,h=1,seed=1,at=[0,0,0],drop=1.2,sides=16,tufts}){
  const r=rng(seed), S=sides, p1=r()*6,p2=r()*6,p3=r()*6, u0=r(), Hh=h*.35, nt=Math.ceil((tufts??Math.round(3+rx*ry*.08))*.5);
  const per=[...Array(S)].map((_,k)=>{ const a=k/S*6.283; return 1+Math.sin(a*2+p1)*.07+Math.sin(a*3+p2)*.06+Math.sin(a*5+p3)*.04+(r()-.5)*.06; });
  const fl=[...Array(S)].map((_,k)=>{ const a=k/S*6.283; return Math.max(.12,.55+.45*Math.sin(a*3+p1)*Math.sin(a*2+p3)+(r()-.5)*.45); }); // flap length 0..1 per angle
  const SR=[0,.5,.8,.93], ZR=[1,.97,.84,.4], RIM=[[1,.16],[1.045,.4],[1.04,1]], rows=SR.length-1+RIM.length; // RIM: radius, share of the hang; small turns, so the edge shades round
  const lump=(x,y)=>(Math.sin(x*.9+p1)*Math.sin(y*.8+p2)+Math.sin(x*.37+y*.5+p3)*.8)*.27*Hh;
  const v=[[0,0,Hh+lump(0,0)]], P=[[0,0]], f=[], hem=[], id=(i,k)=>1+i*S+(k%S), run=Array(S).fill(0); // P: the cap rolled out flat, so leaves keep their size where it bends down
  for(let i=0;i<rows;i++) for(let k=0;k<S;k++){ const a=k/S*6.283, m=RIM[i-SR.length+1], s=(m?m[0]:SR[i+1])*per[k], x=Math.cos(a)*rx*s, y=Math.sin(a)*ry*s, z=m?-m[1]*(.2+drop*fl[k]):ZR[i+1]*Hh+lump(x,y), o=v[i?id(i-1,k):0];
    run[k]+=Math.hypot(x-o[0],y-o[1],z-o[2]); const d=Math.hypot(x,y); P.push([x/d*run[k],-y/d*run[k]]); v.push([x,y,z]); }
  for(let k=0;k<S;k++){ f.push([0,id(0,k),id(0,k+1)]); for(let i=0;i+1<rows;i++) (i+2<rows?f:hem).push([id(i,k),id(i+1,k),id(i+1,k+1),id(i,k+1)]); }
  const [g,uv]=leafCut(N,v,f,P,u0), turn=Math.max(1,Math.round((rx+ry)*3.14/24)), hu=(k,t)=>[u0+k/S*turn,uvBand('leaf',t)];
  hem.forEach((q,k)=>{ g.push(q); uv.push([hu(k,.6),hu(k,.99),hu(k+1,.99),hu(k+1,.6)]); }); // the hem: dark leaf green that ends in the row's dark line
  const bot=v.length; v.push([0,0,-.3]); for(let k=0;k<S;k++){ g.push([bot,id(rows-1,k+1),id(rows-1,k)]); uv.push([hu(k,.97),hu(k,.99),hu(k,.99)]); }
  N.solid(v,g,uv,p=>[p[0]+at[0],p[1]+at[1],p[2]+at[2]]);
  // surface height under (x,y), to seat the blades
  const place=(x,y)=>{ const a=Math.atan2(y/ry,x/rx), k=((Math.round(a/6.283*S)%S)+S)%S, s=Math.hypot(x/rx,y/ry)/per[k]; let si=SR.findIndex(q=>q>=s); if(si<0) si=SR.length-1; const i0=Math.max(0,si-1); const za=ZR[i0]*Hh, zb=ZR[si]*Hh, sa=SR[i0], sb=SR[si]; return (si===0?ZR[0]*Hh:za+(zb-za)*Math.min(1,Math.max(0,(s-sa)/(sb-sa||1))))+lump(x,y); };
  // fringe: broad leaves spill outward and down over the edge, every second one shorter. Only leaf and palm rows: the grass row on a thin blade reads as fish scales
  for(let k=0;k<S;k++){ const a=k/S*6.283+(r()-.5)*.1, s=.885+r()*.05, x=Math.cos(a)*rx*s*per[k], y=Math.sin(a)*ry*s*per[k], arc=(rx+ry)*3.14/S, l=(1.3+r()*1.1+drop*fl[k]*.4)*(k%2?.8:1);
    blade(N,{from:[x+at[0],y+at[1],at[2]+place(x,y)+.02],dir:[Math.cos(a)+(r()-.5)*.4,Math.sin(a)+(r()-.5)*.4],len:l,w:Math.min(l*.85,Math.max(l*.5,arc*.95)),curl:1.3+r()*.3,band:k%4===2?'palm':'leaf',n:k%2?2:3,lift:.45+r()*.2,seed:seed*13+k}); }
  // small tufts of upright blades on top
  for(let t=0;t<nt;t++){ const a=r()*6.283, s=Math.sqrt(r())*.86, x=Math.cos(a)*rx*s, y=Math.sin(a)*ry*s, z=place(x,y)-.12, nb=3+Math.floor(r()*2), Ln=1.1+r()*.9, b0=r()*6.283;
    for(let i=0;i<nb;i++){ const b=b0+i/nb*6.283+(r()-.5)*.5; blade(N,{from:[x+at[0],y+at[1],z+at[2]],dir:[Math.cos(b),Math.sin(b)],len:Ln*(.8+r()*.4),w:Ln*.55,curl:.5+r()*.5,band:t%2?'palm':'leaf',n:2,lift:.8+r()*.5,seed:seed*7+t*5+i}); } }
  return N; }

// One rounded, cupped petal in the wood sheet's red row (the clean stretch at px 760..830): deep at the heart, light towards the tip,
// each a little tilted so it lies over the next, and a rim that runs through the row's shine into its dark edge line, so every petal is outlined.
function petal(M,{at,a,len,w,lift=.5}){ const c=Math.cos(a), s=Math.sin(a), H=[[0,.1],[.42,.42],[.8,.4],[1,.13]], v=[], uv0=[], rim=.13;
  const P=(x,y,t)=>{ const q=x/len; v.push([at[0]+c*x-s*y,at[1]+s*x+c*y,at[2]+len*(lift*q-.5*q*q)+(Math.abs(y)*.24+y*.2)/w]); uv0.push([(795+y/w*60)/1024,uvBand('red',t)]); };
  for(const [x,h] of H) for(const g of [-1,1]) P(x*len,g*h*w,0); // outer edge
  for(const [x,h] of H) for(const g of [-1,1]) P(x*len-(x===1?rim:0),g*Math.max(.03,h*w-rim*(x===0?.3:1)),.95-.77*x); // inner edge
  const f=[]; for(let i=0;i<3;i++){ const o=i*2, n=o+8; f.push([n,n+2,n+3,n+1],[o,o+2,n+2,n],[n+1,n+3,o+3,o+1]); } f.push([14,6,7,15]);
  M.open(v,f,f.map(q=>q.map(i=>uv0[i]))); }
// A small 3D plant: grass pad, leaf clump, several bending stems, each ending in a bloom of outlined petals with a golden heart.
// Stands flat on z=0 (pad radius 1.95, about 3.6 high). Place only on grass or sand, never on decks, ropes or rock.
export function flowerPlant(N,W,{seed=3,stems=4}={}){
  const r=rng(seed);
  lathe(N,{profile:[[0,.34],[1.0,.3],[1.65,.14],[1.95,0]],sides:8,band:'grass',reps:2,seed});
  for(let i=0;i<6;i++){ const b=i/6*6.283+r()*.4; blade(N,{from:[Math.cos(b)*.25,Math.sin(b)*.25,.2],dir:[Math.cos(b),Math.sin(b)],len:1.9+r()*.9,w:1.0,curl:.7+r()*.5,band:i%2?'palm':'leaf',n:2,lift:.9+r()*.5,seed:seed*9+i}); }
  const H=[3.3,2.7,2.1,2.9,2.4,3.0].slice(0,stems);
  H.forEach((hh,i)=>{ const a=i/H.length*6.283+.4, d=.35+r()*.35, R=.5+d*1.1, h=hh*.89, path=[0,.35,.7,1].map(t=>[Math.cos(a)*R*t*t,Math.sin(a)*R*t*t,.2+h*t]), top=path[3];
    tube(N,{path,r:t=>.1*(1-.3*t)+.01,sides:4,band:'palm',around:1,seed:seed+i});
    const np=5, pc=.95+r()*.2;
    for(let q=0;q<np;q++) petal(W,{at:[top[0],top[1],top[2]+.02],a:q/np*6.283+i,len:1.02*pc,w:1.0*pc});
    const v=[[top[0],top[1],top[2]+.36]], f=[], uv=[uvTile('brass',-.1,.5)]; // heart: a golden button, its light spot up
    for(const [q,z,m] of [[.2,.29,.55],[.28,.1,.9]]) for(let k=0;k<6;k++){ const b=k/6*6.283; v.push([top[0]+Math.cos(b)*q,top[1]+Math.sin(b)*q,top[2]+z]); uv.push(uvTile('brass',Math.cos(b)*m*.8,Math.sin(b)*m*.8)); }
    for(let k=0;k<6;k++){ const n=(k+1)%6; f.push([0,1+k,1+n],[1+k,7+k,7+n,1+n]); } W.open(v,f,f.map(q=>q.map(x=>uv[x]))); });
}
// Rounded leafy clump: a low dome core hidden under three rings of broad, arching, overlapping leaves.
export function bushClump(N,{R=1,seed=1,band='leaf',alt='palm',counts=[9,7,5],h=1}){
  const r=rng(seed);
  lathe(N,{profile:[[1.9*R,0],[2.0*R,.4*R*h],[1.7*R,1.1*R*h],[1.0*R,1.7*R*h],[0,1.95*R*h]],sides:8,band:alt,reps:2,seed});
  const ring=[[.2,1.65,2.6,.3,1.3],[.8,1.25,2.4,.55,1.25],[1.45,.65,2.0,.95,1.05]];
  ring.forEach(([z0,rr,len,lift,curl],i)=>{ const n=counts[i]; for(let k=0;k<n;k++){ const a=k/n*6.283+i*.5+(r()-.5)*.35, L=len*R*(.85+r()*.3);
    blade(N,{from:[Math.cos(a)*rr*R*.8,Math.sin(a)*rr*R*.8,z0*R*h],dir:[Math.cos(a),Math.sin(a)],len:L,w:L*.8,curl:curl+r()*.2,band:(k+i)%3?band:alt,n:3,lift:lift+r()*.15,seed:seed*17+i*9+k,fold:.2}); } });
}
[[14,12,14],[12,14,10],[16,13,18],[10,10,12],[18,14,10],[13,11,22]].forEach((s,i)=>piece('Cliff'+(i+1),(W,N)=>rock(N,{size:s,seed:31+i*7,cuts:8,bevel:.45}),{collide:{N:'hull'}}));
[[5,4,3.6],[3.4,3,2.4],[7,5.6,4.6]].forEach((s,i)=>piece('Boulder'+(i+1),(W,N)=>rock(N,{size:s,seed:71+i*5,cuts:10,bevel:.22}),{collide:{N:'hull'}}));
[[7.8,6.8],[6.6,7.6],[10,8]].forEach(([rx,ry],i)=>piece('Grass'+(i+1),(W,N)=>grassMat(N,{rx,ry,h:1,seed:40+i,drop:2.4,tufts:20})));
piece('Palm1',(W,N)=>palmTree(W,N,{at:[0,0,0],h:14,seed:4,lean:3,len:8}));
piece('Palm2',(W,N)=>palmTree(W,N,{at:[0,0,0],h:11,seed:9,lean:4.4,len:7.4}));
piece('Palm3',(W,N)=>palmTree(W,N,{at:[0,0,0],h:17,seed:15,lean:2,len:8.6,leaves:10}));
piece('Bush1',(W,N)=>bushClump(N,{R:1.15,seed:4}));
piece('Bush2',(W,N)=>bushClump(N,{R:1.3,seed:24,band:'palm',alt:'leaf',counts:[10,8,5],h:.7}));
piece('Flower',(W,N)=>flowerPlant(N,W));
piece('Vines',(W,N)=>{ const r=rng(8); for(let i=0;i<8;i++){ const x=-3.4+i*.95+r()*.4,l=3+r()*5, sw=(r()-.5)*.8, path=[]; for(let q=0;q<=6;q++){ const t=q/6; path.push([x+Math.sin(t*4+i)*.22+sw*t*t,-.15-t*.15,.15-l*t]); }
  tube(N,{path,r:t=>.07*(1-.3*t),sides:5,band:'palm',around:1,seed:i});
  for(let k=.3,s=1;k<l;k+=.62,s=-s){ const t=k/l, px=x+Math.sin(t*4+i)*.22+sw*t*t; blade(N,{from:[px,-.18-t*.15,.1-k],dir:[s*(.9+r()*.5),-.35+(r()-.5)*.5],len:1.05+r()*.45,w:1.05,curl:1.1,band:'leaf',n:2,lift:.25,seed:i*20+k*7}); } } });
