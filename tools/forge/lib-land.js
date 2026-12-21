// Land kit: cliff blocks, grass caps and plants that the layout repeats. Every cliff block is convex, so a hull collision is exact.
import {rock,tuft,palmTree,blade,tube,lathe,rng,uvBand} from './forge.js';
import {piece} from './pieces.js';

// Soft, tufted, uneven grass mat (replaces forge turf, which was a radially mapped dome and looked like a glossy pinched lily pad).
// Flat-mapped sheet (no radial stretch, no pinch), ragged edge that drapes over a rim, blades on top and along the edge.
// Centre top at about at.z+h, the edge hangs down by up to `drop`.
export function grassMat(N,{rx,ry,h=1,seed=1,at=[0,0,0],drop=1.2,sides=16,tufts}){
  const r=rng(seed), S=sides, p1=r()*6,p2=r()*6,p3=r()*6, u0=r(), Hh=h*.35, nt=tufts??Math.round(3+rx*ry*.08);
  const per=[...Array(S)].map((_,k)=>{ const a=k/S*6.283; return 1+Math.sin(a*2+p1)*.07+Math.sin(a*3+p2)*.06+Math.sin(a*5+p3)*.04+(r()-.5)*.1; });
  const fl=[...Array(S)].map((_,k)=>{ const a=k/S*6.283; return Math.max(.12,.55+.45*Math.sin(a*3+p1)*Math.sin(a*2+p3)+(r()-.5)*.7); }); // flap length 0..1 per angle
  const SR=[0,.5,.85,.97], ZR=[1,.97,.88,.45];
  const lump=(x,y)=>(Math.sin(x*.9+p1)*Math.sin(y*.8+p2)+Math.sin(x*.37+y*.5+p3)*.8)*.27*Hh;
  const pt=(k,s)=>{ const a=k/S*6.283; return [Math.cos(a)*rx*s*per[k],Math.sin(a)*ry*s*per[k]]; };
  const v=[[0,0,Hh+lump(0,0)]], f=[], uv=[];
  const ph=r()*2, pong=(y,d)=>{ const t=Math.abs(((y+ph)%2+2)%2-1); return d?uvBand("leaf",.05+.2*t):uvBand("grass",.06+.5*t); };
  const dk=(x,y)=>Math.sin(x*.55+p2)+Math.sin(y*.7+p3)+Math.sin((x+y)*.3+p1)>.3;
  const UV=(x,y,z,d)=>[u0+x*.03,pong(y*.19+Math.min(z,0)*.22,d)];
  const rowsS=[...SR.slice(1),1.03,1.05], rows=rowsS.length;
  const zOf=(i,k,x,y)=>{ if(i<SR.length-1) return ZR[i+1]*Hh+lump(x,y); if(i===SR.length-1) return -.12-drop*fl[k]*.45; return -.2-drop*fl[k]; };
  rowsS.forEach((s,i)=>{ for(let k=0;k<S;k++){ const j=i>=SR.length-1&&(k%2)?.9+r()*.12:1, [x,y]=pt(k,s*j); v.push([x,y,zOf(i,k,x,y)]); } });
  const id=(i,k)=>1+i*S+(k%S);
  for(let k=0;k<S;k++){ f.push([0,id(0,k),id(0,k+1)]); for(let i=0;i+1<rows;i++) f.push([id(i,k),id(i+1,k),id(i+1,k+1),id(i,k+1)]); }
  const bot=v.length; v.push([0,0,-.3]); for(let k=0;k<S;k++) f.push([bot,id(rows-1,k+1),id(rows-1,k)]);
  f.forEach(q=>{ const c=q.filter(x=>x!==bot).map(x=>v[x]), d=dk(c.reduce((a,p)=>a+p[0],0)/c.length,c.reduce((a,p)=>a+p[1],0)/c.length); uv.push(q.map(x=>x===bot?[u0,pong(0,d)]:UV(v[x][0],v[x][1],v[x][2],d))); });
  N.solid(v,f,uv,p=>[p[0]+at[0],p[1]+at[1],p[2]+at[2]]);
  // surface height under (x,y), to seat the blades
  const place=(x,y)=>{ const a=Math.atan2(y/ry,x/rx), k=((Math.round(a/6.283*S)%S)+S)%S, s=Math.hypot(x/rx,y/ry)/per[k]; let si=SR.findIndex(q=>q>=s); if(si<0) si=SR.length-1; const i0=Math.max(0,si-1); const za=ZR[i0]*Hh, zb=ZR[si]*Hh, sa=SR[i0], sb=SR[si]; return (si===0?ZR[0]*Hh:za+(zb-za)*Math.min(1,Math.max(0,(s-sa)/(sb-sa||1))))+lump(x,y); };
  const bands=['grass','leaf','palm','leaf'];
  // fringe: blades spill outward and down over the edge
  for(let k=0;k<S;k+=2){ const a=k/S*6.283+(r()-.5)*.1, s=.9+r()*.06, x=Math.cos(a)*rx*s*per[k], y=Math.sin(a)*ry*s*per[k], l=1.3+r()*1.1+drop*fl[k]*.4;
    blade(N,{from:[x+at[0],y+at[1],at[2]+place(x,y)-.1],dir:[Math.cos(a)+(r()-.5)*.4,Math.sin(a)+(r()-.5)*.4],len:l,w:l*.34,curl:1.1+r()*.6,band:bands[k%4],n:2,lift:.15+r()*.3,seed:seed*13+k}); }
  // small tufts of upright blades on top
  for(let t=0;t<nt;t++){ const a=r()*6.283, s=Math.sqrt(r())*.86, x=Math.cos(a)*rx*s, y=Math.sin(a)*ry*s, z=place(x,y)-.12, nb=3+Math.floor(r()*2), Ln=.8+r()*.9, b0=r()*6.283;
    for(let i=0;i<nb;i++){ const b=b0+i/nb*6.283+(r()-.5)*.5; blade(N,{from:[x+at[0],y+at[1],z+at[2]],dir:[Math.cos(b),Math.sin(b)],len:Ln*(.8+r()*.4),w:Ln*.26,curl:.5+r()*.5,band:bands[(t+i)%4],n:2,lift:.8+r()*.5,seed:seed*7+t*5+i}); } }
  return N; }

// A small 3D plant: grass pad, leaf clump, several bending stems, petal cups with a pale centre.
// Stands flat on z=0 (pad radius 1.95, about 3.6 high). Place only on grass or sand, never on decks, ropes or rock.
export function flowerPlant(N,L,{seed=3,stems=4}={}){
  const r=rng(seed);
  lathe(N,{profile:[[0,.34],[1.0,.3],[1.65,.14],[1.95,0]],sides:8,band:'grass',reps:2,seed});
  for(let i=0;i<6;i++){ const b=i/6*6.283+r()*.4; blade(N,{from:[Math.cos(b)*.25,Math.sin(b)*.25,.2],dir:[Math.cos(b),Math.sin(b)],len:1.9+r()*.9,w:1.0,curl:.7+r()*.5,band:i%2?'palm':'leaf',n:2,lift:.9+r()*.5,seed:seed*9+i}); }
  const H=[3.3,2.7,2.1,2.9,2.4,3.0].slice(0,stems);
  H.forEach((hh,i)=>{ const a=i/H.length*6.283+.4, d=.35+r()*.35, tx=Math.cos(a)*(.4+d*1.6), ty=Math.sin(a)*(.4+d*1.6), path=[];
    for(let q=0;q<=5;q++){ const t=q/5; path.push([tx*t*t+Math.cos(a)*.15*t,ty*t*t+Math.sin(a)*.15*t,.2+hh*t]); }
    for(let q=0;q<=3;q++){ const t=q/3; path.push([tx*t*t+Math.cos(a)*.15*t,ty*t*t+Math.sin(a)*.15*t,.2+hh*t]); }
    tube(N,{path,r:t=>.09*(1-.3*t)+.01,sides:4,band:'palm',around:1,seed:seed+i});
    const top=path[3], np=5, pc=.85+r()*.3;
    for(let q=0;q<np;q++){ const b=q/np*6.283+i; blade(L,{from:[top[0],top[1],top[2]-.05],dir:[Math.cos(b),Math.sin(b)],len:1.1*pc,w:.7*pc,curl:.55,band:'leaf',n:2,lift:.75,seed:i*10+q,fold:.15}); }
    lathe(N,{profile:[[.28,0],[.18,.2],[0,.24]],at:[top[0],top[1],top[2]-.02],sides:5,band:'sand',reps:1,seed:i+1}); });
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
piece('Flower',(W,N,L)=>flowerPlant(N,L),{L:[.9,.12,.16],glow:false});
piece('Vines',(W,N)=>{ const r=rng(8); for(let i=0;i<8;i++){ const x=-3.4+i*.95+r()*.4,l=3+r()*5, sw=(r()-.5)*.8, path=[]; for(let q=0;q<=6;q++){ const t=q/6; path.push([x+Math.sin(t*4+i)*.22+sw*t*t,-.15-t*.15,.15-l*t]); }
  tube(N,{path,r:t=>.07*(1-.3*t),sides:5,band:'palm',around:1,seed:i});
  for(let k=.3,s=1;k<l;k+=.62,s=-s){ const t=k/l, px=x+Math.sin(t*4+i)*.22+sw*t*t; blade(N,{from:[px,-.18-t*.15,.1-k],dir:[s*(.9+r()*.5),-.35+(r()-.5)*.5],len:1.05+r()*.45,w:1.05,curl:1.1,band:'leaf',n:2,lift:.25,seed:i*20+k*7}); } } });
