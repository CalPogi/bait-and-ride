// Sea kit: corals, mangroves, wrecks, whale bones, crystals, kraken arms, whirlpool, far peaks, buoy, ramp, rowboat, fish shadow, sea rock, gate.
// z = 0 is the water line unless a piece says otherwise. Sheets: W wood, N nature, S sea, L plain colour.
import {Mesh,rock,turf,tuft,blade,tube,post,slat,board,box,lathe,lantern,sag,rng,add,sub,mul,cross,dot,norm,uvBand as V,uvTile} from './forge.js';
import {piece} from './pieces.js';
const TAU=Math.PI*2, lerp=(a,b,t)=>a+(b-a)*t, cl=(x,a,b)=>Math.max(a,Math.min(b,x));
const bez=(p0,p1,p2,p3,n)=>Array.from({length:n+1},(_,i)=>{ const t=i/n,u=1-t; return [0,1,2].map(k=>u*u*u*p0[k]+3*u*u*t*p1[k]+3*u*t*t*p2[k]+t*t*t*p3[k]); });
const rotZ=(p,a)=>[p[0]*Math.cos(a)-p[1]*Math.sin(a),p[0]*Math.sin(a)+p[1]*Math.cos(a),p[2]];
const pick=(q,a)=>a[Math.floor(q()*a.length)];

// ---------- generic shapes
// lumpy closed ellipsoid, flat-ish bottom. band picks the sheet row
function blob(M,{at,r,band='grass',seed=1,rings=4,sides=9,lump=.14,under=.6,t0=.08,t1=.92,reps=2}){
  const q=rng(seed), [rx,ry,rz]=Array.isArray(r)?r:[r,r,r], u0=q(), v=[],f=[],uv=[];
  v.push([at[0],at[1],at[2]-rz*under]);
  for(let i=1;i<=rings;i++){ const ph=-Math.PI/2+Math.PI*i/(rings+1), c=Math.cos(ph), s=Math.sin(ph);
    for(let k=0;k<sides;k++){ const a=k/sides*TAU+(i%2)*.3, j=1+(q()-.5)*2*lump;
      v.push([at[0]+Math.cos(a)*rx*c*j,at[1]+Math.sin(a)*ry*c*j,at[2]+rz*(s<0?s*under:s)*(1+(q()-.5)*lump)]); } }
  v.push([at[0],at[1],at[2]+rz]);
  const top=v.length-1, id=(i,k)=>1+(i-1)*sides+(k%sides), tt=i=>t0+(t1-t0)*(1-i/(rings+1)), U=k=>u0+k/sides*reps;
  for(let k=0;k<sides;k++){
    f.push([0,id(1,k+1),id(1,k)]); uv.push([[U(k+.5),V(band,tt(0))],[U(k+1),V(band,tt(1))],[U(k),V(band,tt(1))]]);
    for(let i=1;i<rings;i++){ f.push([id(i,k),id(i,k+1),id(i+1,k+1),id(i+1,k)]); uv.push([[U(k),V(band,tt(i))],[U(k+1),V(band,tt(i))],[U(k+1),V(band,tt(i+1))],[U(k),V(band,tt(i+1))]]); }
    f.push([id(rings,k),id(rings,k+1),top]); uv.push([[U(k),V(band,tt(rings))],[U(k+1),V(band,tt(rings))],[U(k+.5),V(band,tt(rings+1))]]); }
  return M.solid(v,f,uv); }
// wavy plate (table coral): closed, planar texture
function plate(M,{at,R,th=.4,seed=1,band='coralorange',sides=16,ruffle=.25,rise=.9}){
  const q=rng(seed), v=[],f=[],uv=[], rr=[.3,.7,1], u0=q(), per=[...Array(sides)].map(()=>1+(q()-.5)*.22), wz=[...Array(sides)].map(()=>(q()-.5)*ruffle*2);
  const P=(s,k,z,dz=0)=>{ const a=k/sides*TAU; return [at[0]+Math.cos(a)*R*s*per[k],at[1]+Math.sin(a)*R*s*per[k],at[2]+z+dz+(s>.8?wz[k]:0)]; };
  v.push([at[0],at[1],at[2]+rise*.02]); rr.forEach((s,i)=>{ for(let k=0;k<sides;k++) v.push(P(s,k,rise*s*s)); });
  for(let k=0;k<sides;k++) v.push(P(1,k,rise-th)); for(let k=0;k<sides;k++) v.push(P(.6,k,rise*.36-th*1.2));
  v.push([at[0],at[1],at[2]-th*1.3]);
  const A=(i,k)=>1+i*sides+(k%sides), E=2*sides*0+3*sides+1, Bm=(k)=>E+sides+(k%sides), Ed=(k)=>E+(k%sides), cen=v.length-1;
  const T=p=>[u0+(p[0]-at[0])/(R*2.4)*.12,V(band,cl(.5+(p[1]-at[1])/(R*2.4),.03,.97))];
  const F=(...a)=>{ f.push(a); uv.push(a.map(i=>T(v[i]))); };
  for(let k=0;k<sides;k++){ F(0,A(0,k),A(0,k+1)); F(A(0,k),A(1,k),A(1,k+1),A(0,k+1)); F(A(1,k),A(2,k),A(2,k+1),A(1,k+1)); F(A(2,k),Ed(k),Ed(k+1),A(2,k+1)); F(Ed(k),Bm(k),Bm(k+1),Ed(k+1)); F(Bm(k),cen,Bm(k+1)); }
  // flip into proper orientation is handled by solid()
  return M.solid(v,f,uv); }
// hexagonal crystal: prism with pointed head, leaning, base buried at `at`
function crystal(M,{at,h,r,lean=[0,0],seed=1,tip=.3,band='crystal',sink=.8,skew=.25}){
  const q=rng(seed), a0=q()*TAU, v=[],f=[],uv=[], pr=[...Array(6)].map(()=>1+(q()-.5)*.16), u0=q();
  const C=z=>[at[0]+lean[0]*z,at[1]+lean[1]*z,at[2]+z], z0=-sink, z1=h*(1-tip);
  const ring=(z,s)=>{ for(let k=0;k<6;k++){ const a=a0+k/6*TAU, c=C(z); v.push([c[0]+Math.cos(a)*r*s*pr[k],c[1]+Math.sin(a)*r*s*pr[k],c[2]]); } };
  ring(z0,1); ring(z1*.5,1.04); ring(z1,.96);
  const ap=C(h), sk=(q()-.5)*skew*r; v.push([ap[0]+sk*2,ap[1]+sk,ap[2]]);
  for(let k=0;k<6;k++){ const k1=(k+1)%6, ua=u0+k*.17, ub=ua+.17;
    for(let i=0;i<2;i++){ f.push([i*6+k,i*6+k1,(i+1)*6+k1,(i+1)*6+k]); const va=V(band,.96-i*.4),vb=V(band,.96-(i+1)*.4); uv.push([[ua,va],[ub,va],[ub,vb],[ua,vb]]); }
    f.push([12+k,12+k1,18]); uv.push([[ua,V(band,.55)],[ub,V(band,.55)],[(ua+ub)/2,V(band,.04)]]); }
  f.push([5,4,3,2,1,0]); uv.push([5,4,3,2,1,0].map(k=>[u0+k*.1,V(band,.9)]));
  return M.solid(v,f,uv); }
// small closed sucker cup: axis n, centre c, outer radius R, drawn in the sucker circle of the kraken row
function cup(M,{c,n,R,h,sides=7}){
  const e=norm(cross(n,Math.abs(n[2])>.9?[1,0,0]:[0,0,1])), g=cross(n,e);
  const pr=[[0,-.35],[.95,-.35],[1,.55],[.7,1],[.5,.5],[0,.3]], rho=[0,.97,1,.62,.4,0], v=[],f=[],uv=[];
  const cx=490/1024, cy=.76;
  pr.forEach(([rr,hh],i)=>{ if(rr===0){ v.push(add(c,mul(n,hh*h))); } else for(let k=0;k<sides;k++){ const a=k/sides*TAU; v.push(add(add(c,mul(n,hh*h)),add(mul(e,Math.cos(a)*rr*R),mul(g,Math.sin(a)*rr*R)))); } });
  const ring=i=>i===0?0:1+(i-1)*sides, last=pr.length-1, sid=(i,k)=>i===0?0:(i===last?1+(last-1)*sides:1+(i-1)*sides+(k%sides));
  const T=(i,k)=>{ const a=k/sides*TAU; return [cx+Math.cos(a)*rho[i]*38/1024,V('kraken',cy+Math.sin(a)*rho[i]*.3)]; };
  for(let k=0;k<sides;k++){ f.push([0,sid(1,k+1),sid(1,k)]); uv.push([T(0,k),T(1,k+1),T(1,k)]);
    for(let i=1;i<last-1;i++){ f.push([sid(i,k),sid(i,k+1),sid(i+1,k+1),sid(i+1,k)]); uv.push([T(i,k),T(i,k+1),T(i+1,k+1),T(i+1,k)]); }
    f.push([sid(last-1,k),sid(last-1,k+1),last===0?0:v.length-1]); uv.push([T(last-1,k),T(last-1,k+1),T(last,k)]); }
  return M.solid(v,f,uv); }
// thin flat ribbon along a polyline, width fn(t); open
function ribbon(M,{pts,w,band,z0=0,v0=.05,v1=.95,uAlong=false,u0=0,uw=.12,up=[0,0,1]}){
  const n=pts.length, v=[],f=[],uv=[];
  for(let i=0;i<n;i++){ const t=pts[Math.min(n-1,i+1)], s=pts[Math.max(0,i-1)], d=norm(sub(t,s)), sd=norm(cross(d,up)), ww=(typeof w==='function'?w(i/(n-1)):w)/2;
    v.push(add(pts[i],mul(sd,-ww)),add(pts[i],mul(sd,ww))); }
  for(let i=0;i+1<n;i++){ f.push([i*2,i*2+1,i*2+3,i*2+2]); const a=i/(n-1),b=(i+1)/(n-1);
    uv.push(uAlong?[[u0+a*uw,V(band,v0)],[u0+a*uw,V(band,v1)],[u0+b*uw,V(band,v1)],[u0+b*uw,V(band,v0)]]:[[u0,V(band,v0+(v1-v0)*a)],[u0+uw,V(band,v0+(v1-v0)*a)],[u0+uw,V(band,v0+(v1-v0)*b)],[u0,V(band,v0+(v1-v0)*b)]]); }
  return M.open(v,f,uv); }
// custom sweep: like tube but v only uses [va,vb] of the band (mirrored round the tube), rings stay round, ends pinch closed
function sweep(M,{path,r,sides=10,band='kraken',va=.02,vb=.45,dens=60,seed=1,side0=[1,0,0]}){
  const R=rng(seed), n=path.length, v=[],f=[],uv=[], u0=R(); let L=[0]; for(let i=1;i<n;i++) L.push(L[i-1]+Math.hypot(...sub(path[i],path[i-1])));
  let sd=side0; const frames=[];
  for(let i=0;i<n;i++){ const t=norm(sub(path[Math.min(n-1,i+1)],path[Math.max(0,i-1)])); sd=norm(sub(sd,mul(t,dot(sd,t)))); const b=cross(t,sd); frames.push([sd,b]);
    for(let k=0;k<sides;k++){ const a=k/sides*TAU, q=r(i/(n-1),i)*(1+(R()-.5)*.05); v.push(add(path[i],add(mul(sd,Math.cos(a)*q),mul(b,Math.sin(a)*q)))); } }
  const tri=x=>{ x=((x%1)+1)%1; return x<.5?x*2:2-x*2; };
  for(let i=0;i+1<n;i++) for(let k=0;k<sides;k++){ const a=i*sides+k,b=i*sides+(k+1)%sides, ua=u0+L[i]*dens/1024, ub=u0+L[i+1]*dens/1024, v0=V(band,va+(vb-va)*tri(k/sides)), v1=V(band,va+(vb-va)*tri((k+1)/sides));
    f.push([a,b,b+sides,a+sides]); uv.push([[ua,v0],[ua,v1],[ub,v1],[ub,v0]]); }
  const ks=[...Array(sides).keys()]; f.push(ks.slice().reverse()); uv.push(ks.map(()=>[u0,V(band,(va+vb)/2)])); f.push(ks.map(k=>(n-1)*sides+k)); uv.push(ks.map(()=>[u0,V(band,(va+vb)/2)]));
  return {mesh:M.solid(v,f,uv),frames}; }
// flat-ish closed rock cluster base: just use forge rock
const rockAt=(N,size,at,seed,o={})=>rock(N,{size,at,seed,cuts:o.cuts??7,bevel:o.bevel??.35,rot:o.rot??0,band:o.band??'rock',taper:o.taper??.12,v0:o.v0??0,v1:o.v1??1});

// ---------- 1. corals
function branchCoral(M,{at=[0,0,0],band,seed,stems=4,len=2.4,r0=.55,spread=.62,levels=2,sides=5,cap=1}){
  const q=rng(seed); const grow=(p,d,l,r,lv)=>{ const m=add(p,add(mul(d,l*.5),[(q()-.5)*.25*l,(q()-.5)*.25*l,0])), e=add(p,mul(d,l));
    tube(M,{path:[p,m,e],r:t=>r*(1-.3*t-(t>.99?.45:0)),sides,band,around:1,seed:Math.floor(q()*999),dens:40});
    if(lv>0){ const k=2; for(let i=0;i<k;i++){ const a=q()*TAU, pe=[Math.cos(a),Math.sin(a),0], nd=norm(add(add(mul(d,Math.cos(spread)),mul(pe,Math.sin(spread))),[0,0,.22])); grow(e,nd,l*.74,r*.72,lv-1); } } };
  for(let i=0;i<stems;i++){ const a=i/stems*TAU+q()*.6, d=norm([Math.cos(a)*.42,Math.sin(a)*.42,1]); grow([at[0]+Math.cos(a)*.7,at[1]+Math.sin(a)*.7,at[2]-.3],d,len*(.85+q()*.3),r0,levels); }
  blob(M,{at:[at[0],at[1],at[2]],r:[1.8,1.8,.9],band,seed:seed+1,rings:2,sides:8,lump:.18,under:.3}); }
piece('CoralPink',(W,N,L,S)=>branchCoral(S,{band:'coralpink',seed:5,stems:4,len:2.6,levels:2,spread:1,r0:.85}));
piece('CoralOrange',(W,N,L,S)=>{ // one fan / table coral on a short stem
  tube(S,{path:[[0,0,-.3],[.1,0,1.2],[0,.05,2.6]],r:t=>1.5-.8*t,sides:9,band:'coralorange',around:1,dens:60,seed:2});
  plate(S,{at:[0,0,2.7],R:4.1,th:.55,seed:4,band:'coralorange',rise:1.9,sides:22,ruffle:.4}); });
piece('CoralViolet',(W,N,L,S)=>{ const q=rng(11);
  blob(S,{at:[-1.4,-.4,0],r:[2.6,2.4,2.2],band:'coralviolet',seed:2,rings:4,sides:12,lump:.07,under:.2,reps:.5});
  blob(S,{at:[2.2,1.2,0],r:[1.8,1.7,1.6],band:'coralviolet',seed:6,rings:3,sides:10,lump:.08,under:.2,reps:.4});
  for(const [x,y,h,r] of [[.6,-1.8,4.6,.6],[1.5,-1,5.8,.55],[2.3,-1.9,3.6,.5],[-.2,1.6,4.2,.55],[3.6,-.2,2.8,.5],[-3,1.8,3.1,.5]]) tube(S,{path:[[x,y,-.3],[x+(q()-.5)*.5,y+(q()-.5)*.5,h*.55],[x+(q()-.5)*.4,y,h]],r:t=>r*(1+.28*t),sides:8,band:'coralviolet',around:1,dens:100,seed:Math.floor(q()*99)});
  branchCoral(S,{at:[3,-2.6,0],band:'coralviolet',seed:21,stems:2,len:1.4,levels:1,r0:.35}); });

// ---------- fish shadow, sea rock, buoy
piece('FishShadow',(W,N,L)=>{ const o=[[0,-5],[.9,-3.8],[1.5,-1.8],[1.35,.5],[.65,2.4],[.5,3.2],[1.7,5],[0,4.2],[-1.7,5],[-.5,3.2],[-.65,2.4],[-1.35,.5],[-1.5,-1.8],[-.9,-3.8]];
  const v=[[0,0,0],...o.map(([x,y])=>[x,y,0])], f=[], uv=[]; for(let i=0;i<o.length;i++){ f.push([0,1+(i+1)%o.length,1+i]); uv.push([[0,0],[0,0],[0,0]]); } L.open(v,f,uv);
  },{L:[.05,.16,.28],glow:false});
piece('SeaRock',(W,N)=>{ rockAt(N,[8.4,7.2,6.4],[-2.2,0,-1.6],3,{cuts:4}); rockAt(N,[5.2,4.8,9.6],[3.4,.9,-1.6],8,{cuts:4,rot:.5}); rockAt(N,[4.2,3.6,3.6],[4.9,-2.7,-1.2],12,{cuts:4,rot:1});
  turf(N,{rx:3.2,ry:2.9,h:.5,seed:2,at:[-2.1,.1,4.3],drop:1.6,sides:10}); turf(N,{rx:1.9,ry:1.8,h:.4,seed:5,at:[3.4,.9,7.8],drop:1.2,sides:8}); tuft(N,{at:[-3.5,.3,4.6],n:4,len:1.8,seed:3}); tuft(N,{at:[4,-2.6,2.3],n:3,len:1.4,seed:4}); },
  {solids:[{at:[-2.2,0,-1.4],size:[7,6,6.5]},{at:[3.4,.9,-1.4],size:[4.2,4,9.2]}]});
piece('Buoy',(W,N,L)=>{
  lathe(L,{profile:[[0,-.6],[1,-.5],[1.62,.1],[1.66,.8],[1.3,1.6],[.75,2.0],[.3,2.1]],sides:14,band:'white'});
  lathe(W,{profile:[[1.54,.3],[1.69,.42],[1.71,.9],[1.54,1.05]],sides:14,band:'white',reps:3,at:[0,0,0]});
  tube(W,{path:[[0,0,1.9],[0,0,2.5],[0,0,3.1]],r:.24,sides:7,band:'dark',around:2,pong:true,caps:'iron',seed:2});
  box(W,{size:[1,1,.22],at:[0,0,3],tile:'iron'}); box(W,{size:[.78,.78,.9],at:[0,0,3.2],tile:'brass'}); box(W,{size:[1.05,1.05,.3],at:[0,0,4.05],tile:'iron',taper:.35}); box(W,{size:[.2,.2,.22],at:[0,0,4.35],tile:'iron'}); },{L:[1,1,1],glow:false});

// ---------- 2. mangroves: stilt roots, bark trunks, balls of leaf blades
function leafBall(N,{at,r:[rx,ry,rz],n=24,len=3,seed=1,bands=['grass','leaf','grass','palm','grass']}){
  const q=rng(seed);
  blob(N,{at,r:[rx*.86,ry*.86,rz*.86],band:'grass',seed:seed+3,rings:4,sides:10,lump:.08,under:.9,reps:1.5});
  for(let i=0;i<n;i++){ const th=q()*TAU, zz=-.8+q()*1.8, ph=Math.asin(Math.min(1,zz)), c=Math.cos(ph), low=ph<0;
    blade(N,{from:[at[0]+Math.cos(th)*rx*c*.9,at[1]+Math.sin(th)*ry*c*.9,at[2]+Math.sin(ph)*rz*.92],dir:[Math.cos(th),Math.sin(th)],len:len*(.8+q()*.45),w:len*1.1,curl:low?1.3:.8+q()*.5,band:pick(q,bands),n:2,lift:low?-.1:.3+q()*.35,seed:seed*31+i}); } }
function mangrove(W,N,{seed,trunks,canopies,links,roots=4,dmin=6,dmax=12,blades=24,len=3.2,hz=11}){
  const q=rng(seed);
  trunks.forEach(([x,y],i)=>{ const out=Math.atan2(y,x+.01), lx=x*.06, ly=y*.06;
    tube(W,{path:[[x,y,-1.5],[x+lx*.3,y+ly*.3,3],[x+lx,y+ly,6.5],[x+lx*1.5,y+ly*1.5,hz*.8],[x+lx*2,y+ly*2,hz]],r:t=>1.45-.65*t,sides:8,band:'bark',around:3,pong:true,jitter:.1,seed:seed+i,dens:70});
    for(let j=0;j<roots;j++){ const a=out+(j/roots-.5)*TAU*.82+(q()-.5)*.5, D=dmin+q()*(dmax-dmin), d=[Math.cos(a),Math.sin(a),0], z0=4+q()*2.6;
      const p=bez([x+d[0]*.5,y+d[1]*.5,z0],[x+d[0]*D*.42,y+d[1]*D*.42,z0+3.2+q()*1.5],[x+d[0]*D*.92,y+d[1]*D*.92,2.6+q()*1.6],[x+d[0]*D,y+d[1]*D,-2.6],7);
      tube(W,{path:p,r:t=>.78-.34*t,sides:5,band:'bark',around:2,pong:true,jitter:.08,seed:seed*7+i*5+j,dens:70}); } });
  // a few thin prop roots dropping from under the canopy
  for(let i=0;i<trunks.length;i++){ const [x,y]=trunks[i%trunks.length], a=q()*TAU, D=2.5+q()*4, z0=8+q()*3; tube(W,{path:bez([x,y,z0],[x+Math.cos(a)*D*.3,y+Math.sin(a)*D*.3,z0-1],[x+Math.cos(a)*D*.8,y+Math.sin(a)*D*.8,z0*.4],[x+Math.cos(a)*D,y+Math.sin(a)*D,-2.4],3),r:t=>.34-.12*t,sides:5,band:'bark',around:1,seed:i+3}); }
  links.forEach(([ti,ci],k)=>{ const [x,y]=trunks[ti], c=canopies[ci], lx=x*.12, ly=y*.12; tube(W,{path:bez([x+lx,y+ly,hz-.5],[x+lx*1.4,y+ly*1.4,hz+3],[c[0]-(c[0]-x)*.3,c[1]-(c[1]-y)*.3,c[2]-c[4]*.9-2],[c[0],c[1],c[2]-c[4]*.4],4),r:t=>.72-.4*t,sides:6,band:'bark',around:2,pong:true,seed:k+9}); });
  canopies.forEach(([x,y,z,rx,rz],i)=>leafBall(N,{at:[x,y,z],r:[rx,rx*.92,rz],n:blades,len,seed:seed*13+i})); }
piece('Mangrove1',(W,N)=>mangrove(W,N,{seed:3,trunks:[[-7,1.5],[-1.5,-2.5],[4.5,.5],[9.5,-1.5]],canopies:[[-11,0,14.5,7,5.6],[-3.7,-1,20,7.9,6],[4.6,1,18,7.7,5.8],[12,-1.5,14,6.6,5.2],[0,-3.5,12.8,6.4,4.8]],links:[[0,0],[0,1],[1,1],[1,4],[2,2],[2,1],[3,3],[3,2]],roots:3,dmin:5.5,dmax:8.6,blades:54,len:3.6}));
piece('Mangrove2',(W,N)=>mangrove(W,N,{seed:8,trunks:[[-5,-1],[1.5,2],[6.5,-1.5]],canopies:[[-8,-1,12.8,6.8,4.8],[0,1.5,16,7.4,5.2],[8,-1.5,12.2,6.4,4.6],[0,-4,11,5.6,4]],links:[[0,0],[1,1],[1,0],[2,2],[0,3]],roots:3,dmin:4.5,dmax:7.6,blades:44,len:3.4,hz:9.6}));

// ---------- loft: closed solid through rings of equal point count, rings ordered along x
const tri=x=>{ x=((x%1)+1)%1; return x<.5?x*2:2-x*2; };
function loftSolid(M,{rows,band,dens=40,t0=.06,t1=.94,seed=1}){
  const n=rows[0].length, u0=rng(seed)(), v=rows.flat(), f=[], uv=[];
  for(let i=0;i+1<rows.length;i++) for(let k=0;k<n;k++){ const a=i*n+k,b=i*n+(k+1)%n, ua=u0+rows[i][0][0]*dens/1024, ub=u0+rows[i+1][0][0]*dens/1024, va=V(band,t0+(t1-t0)*tri(k/n)), vb=V(band,t0+(t1-t0)*tri((k+1)/n));
    f.push([a,b,b+n,a+n]); uv.push([[ua,va],[ua,vb],[ub,vb],[ub,va]]); }
  const ks=[...Array(n).keys()], cap=(r,o)=>[ks.map(k=>o+k),ks.map(k=>[u0+(rows[r][k][1])*.03,V(band,t0+(t1-t0)*(.5+rows[r][k][2]*.02))])];
  const c0=cap(0,0), c1=cap(rows.length-1,(rows.length-1)*n); f.push(c0[0].slice().reverse(),c1[0]); uv.push(c0[1].slice().reverse(),c1[1]);
  return M.solid(v,f,uv); }
const ellRing=(x,w,top,bot,n=14,zshift=0)=>{ const zm=bot+(top-bot)*.4; return [...Array(n).keys()].map(k=>{ const a=k/n*TAU+.2, c=Math.cos(a), s=Math.sin(a); return [x,w*c,zm+(s>=0?(top-zm)*s:(zm-bot)*s)+zshift]; }); };
// Catmull-Rom through [x,z] pairs, evaluated at x
function curveAt(c,x){ let i=0; while(i<c.length-2&&x>c[i+1][0]) i++; const p0=c[Math.max(0,i-1)],p1=c[i],p2=c[i+1],p3=c[Math.min(c.length-1,i+2)], t=cl((x-p1[0])/(p2[0]-p1[0]),0,1), t2=t*t,t3=t2*t;
  return .5*((2*p1[1])+(-p0[1]+p2[1])*t+(2*p0[1]-5*p1[1]+4*p2[1]-p3[1])*t2+(-p0[1]+3*p1[1]-3*p2[1]+p3[1])*t3); }

// ---------- 4. whale bones: ribs arch over a channel down the middle (rib bases at y=+-14.4), spine above it, skull at +x
const ribX=[-33,-26,-19,-12,-5,2,9,16];
piece('WhaleBones',(W,N,L,S)=>{ const q=rng(21), band='bone';
  const ctl=[[-60,-3],[-54,1],[-48,6],[-42,10.5],[-38,13.5],[-33,18],[-26,23.5],[-19,27.5],[-12,29.5],[-5,29],[2,27],[9,23],[16,18.5],[23,14],[29,9.5],[34,6]];
  const spZ=x=>curveAt(ctl,x);
  // ribs: from the spine out and down to the water
  for(const x of ribX) for(const s of [-1,1]){ const zs=spZ(x)-.4, j=(q()-.5)*1.6, d=x>10?1.4:2.4;
    tube(S,{path:bez([x,s*1.1,zs],[x+.3,s*11.5,zs+1.2],[x+d*.5,s*(17.4+j*.3),zs*.55],[x+d,s*(14.4+j*.2),-2.6],12),r:t=>.7+1.5*Math.pow(t,1.4),sides:8,band,around:2,pong:true,jitter:.05,seed:Math.floor(q()*999),dens:50,caps:null}); }
  // spine: waisted vertebrae following the arch, each with a neural spine; a few small ones into the tail
  for(let x=-56,i=0;x<=31;i++){ const step=x<-40?2.6:3.15, a=[x-1.15,0,spZ(x-1.15)], b=[x+1.15,0,spZ(x+1.15)], m=[x,0,spZ(x)], sc=x<-40?.6+.4*(x+60)/20:1;
    tube(S,{path:[a,m,b],r:t=>sc*(1.7+.55*Math.pow(Math.abs(t-.5)*2,1.6)),sides:8,band,around:1,seed:i+3,dens:40});
    tube(S,{path:[add(m,[0,0,sc*1.4]),add(m,[.4,0,sc*3.3])],r:t=>sc*(.55-.25*t),sides:5,band,around:1,seed:i,dens:40});
    if(i%2===0) for(const s of [-1,1]) tube(S,{path:[add(m,[0,s*sc*1.3,0]),add(m,[.5,s*sc*3.4,-.5*sc])],r:t=>sc*(.5-.2*t),sides:5,band,around:1,seed:i+50,dens:40});
    x+=step; }
  // skull
  const st=[[29.5,3.5,8.5,-2.5],[31.5,6.3,12.2,-2.5],[33.5,7.5,13.5,-2.2],[37.5,7.8,13.8,-1.5],[41.5,7,12,-.6],[45.5,5.8,9.4,.4],[49.5,4.4,7.1,1],[53.5,3.1,5.3,1.5],[57,1.8,3.9,1.9]];
  loftSolid(S,{rows:st.map(([x,w,t,b])=>ellRing(x,w,t,b)),band,dens:45,seed:4});
  loftSolid(S,{rows:[[33,4.5,1.9,-3.6],[39,5.8,1.8,-3.4],[45,5,1.7,-3.1],[51,3.6,1.6,-2.7],[56.2,2.1,1.5,-2.2]].map(([x,w,t,b])=>ellRing(x,w,t,b,12)),band,dens:45,seed:6});
  for(let i=0;i<8;i++){ const x=40+i*2.2, y=(5.7-i*.5)*1; for(const s of [-1,1]) tube(S,{path:[[x,s*y*.8,2.1],[x,s*y*.8,3.6]],r:t=>.45*(1-t*.9),sides:4,band,around:1,seed:i,dens:40}); }
  for(const s of [-1,1]){ blob(L,{at:[38.8,s*7.1,7.6],r:[2.5,.7,2],rings:3,sides:12,lump:.03,under:1,seed:1}); blob(S,{at:[38.4,s*6.4,10.3],r:[3.6,1.6,1.3],rings:3,sides:10,lump:.08,under:1,seed:3+s,band:'bone',reps:.6}); blob(S,{at:[50,s*3.3,5.1],r:[2.4,1.5,1.2],rings:2,sides:8,lump:.1,under:1,seed:5+s,band:'bone',reps:.5}); }
  blob(L,{at:[46.2,0,8.9],r:[1.8,1.4,.8],rings:2,sides:10,lump:.04,under:1,seed:2});
  tube(S,{path:bez([31.5,0,11.2],[35,0,14.4],[40,0,14.2],[45,0,9.8],7),r:t=>.9-.4*t,sides:6,band,around:2,pong:true,seed:8,dens:40});
  },{L:[.06,.22,.34],glow:false,solids:[...ribX.flatMap(x=>[-1,1].map(s=>({at:[x+1.2,s*15.4,-1],size:[3.4,3.4,5]}))),{at:[44,0,-1],size:[26,14,10]}]});

// ---------- 5. crystals
function cluster(S,N,{cr,rocks,seed=1}){ cr.forEach(([x,y,h,r,lx,ly],i)=>crystal(S,{at:[x,y,0],h,r,lean:[lx||0,ly||0],seed:seed+i,sink:Math.min(1.6,h*.1)}));
  rocks.forEach(([x,y,sx,sy,sz,z],i)=>rockAt(N,[sx,sy,sz*2.5],[x,y,z-2],seed*3+i,{cuts:9,bevel:.3,rot:i,v0:.62,v1:1})); }
piece('Crystals1',(W,N,L,S)=>cluster(S,N,{seed:11,
  cr:[[0,0,48,7,.03,-.02],[-12,3,29,4.2,-.2,.05],[11,-3,33,4.6,.2,0],[-6.5,-8.5,19,3.4,-.12,-.2],[7.5,7.5,23,3.6,.16,.2],[16.5,4,12,2.5,.3,.1],[-17,-2,11.5,2.4,-.3,0],[3,-12,8,2,.1,-.5],[-3,10.5,9,2.1,-.1,.4],[-19,5,6,1.5,-.3,.2],[19,-6,5.6,1.4,.3,-.1],[13,-9.5,4.5,1.3,.2,-.3]],
  rocks:[[0,-1,17,12,4.6,-1.8],[-11,1.5,10,8,4,-1.6],[11,-2,10,8.5,4.4,-1.8],[-17,-3,6,5,3,-1.4],[17,3,6,5.5,3.2,-1.4],[-5,-9,7,5.5,3.2,-1.4],[6,9,7,5,3.2,-1.4],[2,-13,5,4,2.4,-1.2],[-3,12,5,4,2.6,-1.2],[-20,5,4,3.4,2.2,-1.2],[20,-5,4,3.4,2.2,-1.2]]}),
  {solids:[{at:[0,0,-1],size:[12,12,30]},{at:[0,0,-2],size:[36,18,4]}]});
piece('Crystals2',(W,N,L,S)=>cluster(S,N,{seed:23,
  cr:[[0,0,30,4.7,.05,.02],[-8,2,19,3.3,-.2,.05],[7.5,-2.5,21,3.4,.18,-.03],[-4,-6.5,12,2.6,-.1,-.2],[4,6.5,14.5,2.7,.12,.2],[11,3,8,1.8,.3,.1],[-12,-1,6.5,1.7,-.3,0],[-2,9,5,1.5,0,.4]],
  rocks:[[0,-.5,12,8.5,3.6,-1.6],[-7,1,7.5,6,3.2,-1.5],[7,-1,7.5,6,3.4,-1.5],[-11,-1,4.5,4,2.4,-1.2],[11.5,2,4.5,4,2.4,-1.2],[-3,-7,5,4,2.6,-1.2],[4,8,5,4,2.6,-1.2]]}),
  {solids:[{at:[0,0,-1],size:[8,8,20]},{at:[0,0,-2],size:[24,14,4]}]});
piece('CrystalSmall',(W,N,L,S)=>{ for(const [x,y,h,r,lx,ly] of [[0,0,7,1.5,.03,-.02],[-1.7,.7,4.4,1,-.22,.1],[1.6,-.8,5.2,1.1,.2,-.05],[.5,1.8,3.2,.8,.05,.3],[-.8,-1.8,2.6,.7,-.1,-.3]]) crystal(S,{at:[x,y,.3],h,r,lean:[lx,ly],seed:Math.round(x*7+y*3+9),sink:.5});
  for(const [x,y,sx,sy,sz,z] of [[0,0,4.4,3.8,1.1,-.5],[-2,.8,2.4,2.1,1.4,-.5],[1.9,-1.1,2.3,2,1.3,-.5]]) rockAt(N,[sx,sy,sz],[x,y,z],Math.round(x*3+7),{cuts:5,bevel:.35}); });

// ---------- 6. kraken arms
function arm(S,{len=36,steps=26,r0=3.2,az=0,curl=.5,wob=.025,sucks=15,seed=1,z0=-4,wob2=0}){
  const R=rng(seed), pts=[], th=[], ds=len/steps, ph=R()*6; let u=0,z=z0,w=0,a=Math.PI/2;
  const ss=(a,b,x)=>{ const t=cl((x-a)/(b-a),0,1); return t*t*(3-2*t); };
  for(let i=0;i<=steps;i++){ const s=i/steps; pts.push([u,w,z]); th.push(a);
    const k=wob*Math.sin(TAU*(s*1.2+ph))+ (s>.55?curl*(.35+.65*ss(.55,1,s)):0)*ss(.5,.75,s) ;
    a+=Math.min(.95,k+(s>.55?0:wob2*Math.cos(s*9+ph)))*ds; u+=Math.cos(a)*ds; z+=Math.sin(a)*ds; w+=(.16*Math.sin(s*7+ph)+(s>.6?.22:0)*ss(.6,.9,s))*ds*.7; }
  const ca=Math.cos(az), sa=Math.sin(az), X=p=>[p[0]*ca-p[1]*sa,p[0]*sa+p[1]*ca,p[2]];
  const rad=(s)=>r0*Math.pow(1-s,.85)+.16+(s<.12?r0*.3*(1-s/.12):0), path=pts.map(X);
  sweep(S,{path,r:t=>rad(t),sides:10,band:'kraken',va:.02,vb:.45,dens:50,seed,side0:[1,0,0]});
  for(let k=0;k<sucks;k++){ const s=.1+.84*(k/(sucks-1)), fi=s*steps, i=Math.floor(fi), f=fi-i, i1=Math.min(steps,i+1), r=rad(s); if(r*.5<.13) continue; const t=th[i]*(1-f)+th[i1]*f, n2=[-Math.sin(t),0,Math.cos(t)], n=norm(X(n2)), c=add(add(mul(path[i],1-f),mul(path[i1],f)),mul(n,r*.86));
    cup(S,{c,n,R:r*.52,h:r*.34,sides:7}); } }
piece('Tentacle1',(W,N,L,S)=>arm(S,{len:39.5,steps:30,r0:3.4,az:.4,curl:.62,seed:3,sucks:16}),{solids:[{at:[0,0,-2],size:[5.5,5.5,12]}]});
piece('Tentacle2',(W,N,L,S)=>arm(S,{len:28,steps:24,r0:2.8,az:2.2,curl:.7,seed:7,sucks:13,wob:.045,wob2:.04}),{solids:[{at:[0,0,-2],size:[4.6,4.6,10]}]});

// ---------- 7. whirlpool: broken foam streaks winding in, dipping to the middle
piece('Whirlpool',(W,N,L,S)=>{ const q=rng(9), RR=60, zAt=r=>.4-1.9*Math.pow(Math.max(0,1-r/RR),2.2), arms=15;
  for(let a=0;a<arms;a++){ const ph=a/arms*TAU+q()*.3, turns=1.05+q()*.3; let s=q()*.06;
    while(s<.97){ const d=.075+q()*.12, s1=Math.min(.99,s+d), n=9, pts=[];
      for(let i=0;i<=n;i++){ const t=s+(s1-s)*i/n, r=RR*Math.pow(1-t,1.15)+4.5, th=ph+turns*TAU*Math.pow(t,.85); pts.push([Math.cos(th)*r,Math.sin(th)*r,zAt(r)+.02]); }
      const rm=Math.hypot(pts[4][0],pts[4][1]), mw=1.5+rm*.075;
      ribbon(S,{pts,w:t=>mw*Math.pow(Math.sin(Math.PI*(.04+.92*t)),.6),band:'falls',u0:q()*.8,uw:.07,v0:.04,v1:.96});
      s=s1+.02+q()*.09; } } });

// ---------- 8. far snowy peaks: rock row below, snow row above
function peak(N,S,{at,h,R,seed,sides=8,line=.52,off=0}){
  const q=rng(seed), a0=q()*TAU, pr=k=>1+(q()-.5)*.42, apx=[at[0]+(q()-.5)*R*.35,at[1]+(q()-.5)*R*.35,at[2]+h];
  const ring=(z,s,jag=0)=>[...Array(sides).keys()].map(k=>{ const a=a0+k/sides*TAU+(q()-.5)*.25, r=R*1.15*s*pr(k); return [at[0]+Math.cos(a)*r,at[1]+Math.sin(a)*r,at[2]+z+(k%2?jag:-jag)*h]; });
  const r0=ring(-h*.04,1), r1=ring(h*.2,.9), r1b=ring(h*.42,.76), r2=ring(h*line,.62,.07), sn=r2.map(p=>[at[0]+(p[0]-at[0])*1.1,at[1]+(p[1]-at[1])*1.1,p[2]-.08*h]), r3=ring(h*(line+.2),.36,.04), r4=ring(h*.93,.16);
  const solid=(M,rows,band,t,ap,reps,bot=true)=>{ const n=sides, v=rows.flat(), f=[], uv=[]; v.push(ap); const top=v.length-1, U=k=>k/n*reps+seed*.07, T=i=>t[0]+(t[1]-t[0])*(1-i/(rows.length)); 
    for(let i=0;i+1<rows.length;i++) for(let k=0;k<n;k++){ f.push([i*n+k,i*n+(k+1)%n,(i+1)*n+(k+1)%n,(i+1)*n+k]); uv.push([[U(k),V(band,T(i))],[U(k+1),V(band,T(i))],[U(k+1),V(band,T(i+1))],[U(k),V(band,T(i+1))]]); }
    const lr=rows.length-1; for(let k=0;k<n;k++){ f.push([lr*n+k,lr*n+(k+1)%n,top]); uv.push([[U(k),V(band,T(lr))],[U(k+1),V(band,T(lr))],[U(k+.5),V(band,T(lr+1))]]); }
    if(bot){ const ks=[...Array(n).keys()]; f.push(ks.slice().reverse()); uv.push(ks.map(k=>[U(k),V(band,t[1])])); } return M.solid(v,f,uv); };
  solid(N,[r0,r1,r1b,r2],'rock',[.12,.95],[at[0],at[1],at[2]+h*line-.02*h],2.4);
  solid(S,[sn,r3,r4],'snow',[.05,.95],apx,2.4); }
const peaks=(N,S,list,seed)=>list.forEach(([x,y,h,R],i)=>peak(N,S,{at:[x,y,0],h,R,seed:seed+i*5,sides:i%3?8:7,line:.64-(h>100?0:.02)}));
piece('IcePeak1',(W,N,L)=>peaks(N,L,[[0,0,150,66],[-46,6,108,56],[47,4,122,58],[-80,-2,76,46],[78,-3,86,48],[-23,22,96,44],[26,20,100,46],[-64,16,62,34],[66,14,66,36],[6,-18,80,40]],40),{L:[.97,.98,1],glow:false});
piece('IcePeak2',(W,N,L)=>peaks(N,L,[[0,0,110,56],[-36,4,78,44],[38,5,92,46],[-62,-2,54,34],[60,-3,62,36],[-18,16,70,36],[20,14,74,38],[4,-15,58,32]],70),{L:[.97,.98,1],glow:false});

// ---------- 3. wrecks: old wooden sailing ship, lofted from strakes, tilted and half sunk.
// Built in ship space (x beam, y length, bow +y, z up, deck at z=0), then X() tilts/turns it so the bow faces -y.
function ship(W,{len=60,B=15,D=9,roll=-16,pitch=8,dz=2.5,s0=0,N=34,J=11,seed=1,hole,gap,cabin=true,masts,sprit=12,ragged=false,ribsAt=[-14,8],hullBands}){
  const q=rng(seed), DEG=Math.PI/180, cr=Math.cos(roll*DEG), sr=Math.sin(roll*DEG), cp=Math.cos(pitch*DEG), sp=Math.sin(pitch*DEG);
  const XD=p=>{ const y=p[1]*cp-p[2]*sp, z=p[1]*sp+p[2]*cp, x2=p[0]*cr+z*sr, z2=-p[0]*sr+z*cr; return [-x2,-y,z2]; };
  const X=p=>{ const d=XD(p); return [d[0],d[1],d[2]+dz]; };
  const hb=s=>B/2*(s<.42?1-.3*Math.pow((.42-s)/.42,2):Math.pow(Math.max(0,1-Math.pow((s-.42)/.58,1.7)),.75));
  const gz=s=>1.5+2.8*Math.pow(s,4)+1.4*Math.pow(1-s,3), dep=s=>D*(1-.35*Math.pow(Math.abs(s-.42)/.58,2));
  const xs=(s,j)=>hb(s)*Math.sqrt(Math.max(0,1-Math.pow(j/J,2.2))), zs=(s,j)=>gz(s)-(gz(s)+dep(s))*Math.pow(j/J,.9), Y=s=>(s-.5)*len;
  const sts=[]; for(let i=0;i<N;i++){ const s=i/(N-1); if(s>=s0-1e-6) sts.push(s); }
  const NS=sts.length, bandSet=hullBands||['dark','brown','dark','grey','brown','dark','grey'];
  // --- hull shell: one open strip per strake and side, two-sided
  const v=[],f=[],uv=[], idx=(i,sg,j)=>(i*2+(sg>0?1:0))*(J+1)+j;
  for(let i=0;i<NS;i++) for(const sg of [-1,1]) for(let j=0;j<=J;j++) v.push(X([sg*xs(sts[i],j),Y(sts[i]),zs(sts[i],j)]));
  const noise=[...Array(NS*(J+1)*2)].map(()=>(q()-.5)*.55), rag=[...Array(2*(J+1))].map(()=>ragged?Math.floor(q()*3):0);
  const hs=hole?(hole.s-s0)/(1-s0)*(NS-1):0, missing=(i,j,sg)=>{ if(ragged&&i<rag[(sg>0?1:0)*(J+1)+j]) return true; if(!hole||sg!==hole.side) return false;
    const a=(i+.5-hs)/hole.ri, b=(j+.5-hole.j)/hole.rj; return a*a+b*b<1+noise[(i*(J+1)+j)*2%noise.length]; };
  const secOff={}, off=(i,sg,j)=>{ const k=Math.floor((i+(j*7)%4+(sg>0?2:0))/3)+'_'+sg+'_'+j; return secOff[k]??(secOff[k]=[bandSet[Math.floor(q()*bandSet.length)],q()]); };
  const stubs=[];
  for(let i=0;i+1<NS;i++) for(const sg of [-1,1]) for(let j=0;j<J;j++){ if(missing(i,j,sg)) continue; const [band,u0]=off(i,sg,j), U=y=>u0+y*92/1024, y0=Y(sts[i]), y1=Y(sts[i+1]);
    f.push([idx(i,sg,j),idx(i,sg,j+1),idx(i+1,sg,j+1),idx(i+1,sg,j)]); uv.push([[U(y0),V(band,.04)],[U(y0),V(band,.96)],[U(y1),V(band,.96)],[U(y1),V(band,.04)]]);
    if(hole&&sg===hole.side&&i+2<NS&&missing(i+1,j,sg)&&q()<.7) stubs.push([i,j,sg,band]); }
  // transom closing the stern
  if(s0<=0&&NS>1) for(let j=0;j<J;j++){ const band=bandSet[(j*2)%bandSet.length], u0=q(); f.push([idx(0,-1,j),idx(0,1,j),idx(0,1,j+1),idx(0,-1,j+1)]); uv.push([[u0,V(band,.04)],[u0+.15,V(band,.04)],[u0+.15,V(band,.96)],[u0,V(band,.96)]]); }
  W.open(v,f,uv);
  // broken plank ends poking into the hole
  for(const [i,j,sg,band] of stubs){ const a=X([sg*xs(sts[i+1],j+.5),Y(sts[i+1]),zs(sts[i+1],j+.5)]), nrm=XD([sg*.9,0,.4]), l=.9+q()*1.5, ang=(q()-.5)*.5;
    const b=add(a,[0,-l*(1),(q()-.5)*.4]); slat(W,a,add(a,mul(norm(sub(X([sg*xs(sts[i+2],j+.5),Y(sts[i+2]),zs(sts[i+2],j+.5)]),a)),l)),(dep(.5)+1.5)/J*.82,{th:.3,band,seed:i*13+j,up:nrm}); }
  // gunwale rails in runs where the planking is whole
  for(const sg of [-1,1]){ let run=[]; const flush=()=>{ if(run.length>=3) tube(W,{path:run,r:.3,sides:5,band:'dark',around:2,pong:true,seed:sg+5}); run=[]; };
    for(let i=0;i<NS;i++){ if(missing(i,0,sg)||(i+1<NS&&missing(i,0,sg))) flush(); else run.push(X([sg*(xs(sts[i],0)+.05),Y(sts[i]),zs(sts[i],0)+.18])); } flush(); }
  // ribs seen through the hole and the open deck, plus bare ones past a broken end
  const rib=(y,jTop,sgTop)=>{ const s=y/len+.5, p=[]; for(let j=jTop[1];j<=J;j++) p.push(X([xs(s,j)*.95,y,zs(s,j)+.12])); for(let j=J-1;j>=jTop[0];j--) p.push(X([-xs(s,j)*.95,y,zs(s,j)+.12]));
    if(p.length>3) tube(W,{path:p,r:.36,sides:5,band:'tan',around:2,pong:true,seed:Math.floor(y*7+9),dens:60}); };
  for(let y=Math.ceil(Math.max(ribsAt[0],Y(sts[0]))/5.5)*5.5;y<=ribsAt[1];y+=5.5){ const s=y/len+.5; rib(y,[1+Math.floor(q()*3),(hole&&y>Y(sts[Math.round(hs)])-6&&y<Y(sts[Math.round(hs)])+6)?0:0+Math.floor(q()*3)]); }
  if(ragged) for(let k=0;k<4;k++){ const y=Y(sts[0])-(k+.9)*2.2; if(y/len+.5>0) rib(y,[1+k,1+Math.min(k+1,4)]); }
  // --- deck slats: rows along y, shorter runs, torn open where gap says so
  const hw=y=>hb(y/len+.5), th=.42;
  for(let xc=-Math.floor(B/2/1.9)*1.9;xc<=B/2;xc+=1.9){ let y=Y(sts[0])+(ragged?q()*2:0), start=null; const yEnd=Y(1);
    const ok=yy=>{ if(hw(yy)-.35<Math.abs(xc)+.9) return false; if(gap&&yy>gap[0]&&yy<gap[1]&&xc>gap[2]) return false; return true; };
    const runs=[]; for(let yy=y;yy<=yEnd;yy+=.5){ const o=ok(yy); if(o&&start===null) start=yy; if((!o||yy+.5>yEnd)&&start!==null){ runs.push([start,Math.min(yy,yEnd)]); start=null; } }
    for(const [a,b] of runs){ let yy=a; while(b-yy>1.2){ let l=Math.min(7+q()*4,b-yy); if(b-yy-l<2.5) l=b-yy; if(q()<.12){ yy+=l; continue; }
      slat(W,X([xc,yy+.05,0]),X([xc,yy+l-.05,0]),1.8,{th,band:pick(q,['tan','brown','tan','grey','brown']),seed:Math.floor(q()*1e6),end:'saw'+Math.floor(q()*3),up:XD([0,0,1])}); yy+=l; } } }
  if(gap) for(const y of [gap[0]+.8,(gap[0]+gap[1])/2,gap[1]-.8]) if(y/len+.5>=s0+.02) slat(W,X([-hw(y)+.5,y,-.45]),X([hw(y)-.5,y,-.45]),1.3,{th:.8,band:'dark',seed:Math.floor(y*5+80),up:XD([0,0,1])});
  // --- aft cabin
  const post_=(a,b,w,band,nrm,seed)=>slat(W,X(a),X(b),w,{th:.3,band,seed,up:XD(nrm),end:'saw1'});
  if(cabin){ const c0=-26, c1=-15, cx=4.7, hz=6.4;
    const wall=(ax,ay,bx,by,nx,ny,z0,z1,skip)=>{ const l=Math.hypot(bx-ax,by-ay), n=Math.round(l/1.5); for(let i=0;i<n;i++){ const t=(i+.5)/n, px=ax+(bx-ax)*t, py=ay+(by-ay)*t; if(skip&&skip(px,py)) continue; const top=z1-(q()<.2?q()*2.2:0);
      post_([px,py,z0],[px,py,top],l/n-.06,pick(q,['brown','dark','tan','brown','grey']),[nx,ny,0],i*7+Math.floor(px*3)+500); } };
    wall(-cx,c0,-cx,c1,-1,0,0,hz); wall(cx,c0,cx,c1,1,0,0,hz,(x,y)=>y>-19.5); wall(-cx,c0,cx,c0,0,-1,0,hz); wall(-cx,c1,cx,c1,0,1,0,hz,(x)=>Math.abs(x)<1.4);
    for(const [wx,wy,nx,ny] of [[-cx,-23,-1,0],[-cx,-18.2,-1,0],[cx,-23,1,0],[-2.8,c0,0,-1],[0,c0,0,-1],[2.8,c0,0,-1]]){ const fr=(w,h,o,band)=>post_([wx+nx*o,wy+ny*o,2.9-h/2],[wx+nx*o,wy+ny*o,2.9+h/2],w,band,[nx,ny,0],Math.floor(wx*9+wy));
      fr(1.9,2.3,.07,'tan'); fr(1.4,1.8,.13,'dark'); }
    for(let x=-cx+.9;x<cx;x+=1.9){ if(x>2.5&&q()<.6) continue; slat(W,X([x,c0-.3,hz+.1]),X([x,c1+.6,hz+.1]),1.8,{th:.4,band:pick(q,['dark','brown','tan']),seed:Math.floor(q()*1e5),up:XD([0,0,1])}); }
    for(const x of [-cx,cx]) slat(W,X([x,c0,hz+.4]),X([x,c1,hz+.4]),.8,{th:.7,band:'dark',seed:3,up:XD([0,0,1])}); }
  // --- bowsprit, rudder post
  tube(W,{path:[X([0,Y(1)-3,gz(1)-.6]),X([0,Y(1)+sprit*.5,gz(1)+2.6]),X([0,Y(1)+sprit,gz(1)+5.6])],r:t=>.75-.4*t,sides:7,band:'bark',around:3,pong:true,seed:9});
  // --- masts, yards, torn sails, rigging
  const rope=(a,b,drop=.6,r=.11)=>{ const m=[(a[0]+b[0])/2,(a[1]+b[1])/2,(a[2]+b[2])/2-drop]; tube(W,{path:[X(a),X([a[0]*.66+b[0]*.34,a[1]*.66+b[1]*.34,a[2]*.66+b[2]*.34-drop*.8]),X(m),X([a[0]*.34+b[0]*.66,a[1]*.34+b[1]*.66,a[2]*.34+b[2]*.66-drop*.8]),X(b)],r,sides:4,band:'rope',around:1,dens:100,seed:Math.floor(a[2]*3+b[0])}); };
  const sail=(mx,my,z,half,drop,band,tear)=>{ const nc=6,nr=3, vv=[],ff=[],uu=[], u0=q(); for(let j=0;j<=nr;j++) for(let i=0;i<=nc;i++){ const t=i/nc, bil=1.6*Math.sin(Math.PI*t)*(1-.3*j/nr), rg=j===nr?-(q()*drop*.35):0;
      vv.push(X([mx-half*.9+half*1.8*t+(q()-.5)*.3,my+1.3+bil,z-.5-drop*j/nr-rg])); }
    for(let j=0;j<nr;j++) for(let i=0;i<nc;i++){ if(j>=1&&q()<tear*j/nr) continue; ff.push([j*(nc+1)+i,j*(nc+1)+i+1,(j+1)*(nc+1)+i+1,(j+1)*(nc+1)+i]); uu.push([[u0+i*.3,V(band,.3+.35*j/nr)],[u0+(i+1)*.3,V(band,.3+.35*j/nr)],[u0+(i+1)*.3,V(band,.3+.35*(j+1)/nr)],[u0+i*.3,V(band,.3+.35*(j+1)/nr)]]); }
    W.open(vv,ff,uu); };
  const yard=(mx,my,z,half,tilt=0,r=.38)=>{ const c=Math.cos(tilt), s=Math.sin(tilt); tube(W,{path:[X([mx-half*c,my+.9,z-half*s]),X([mx,my+.9,z]),X([mx+half*c,my+.9,z+half*s])],r:t=>r*(1.15-.5*Math.abs(t-.5)*2*.0)*(1-.3*Math.abs(t-.5)*2),sides:6,band:'bark',around:2,pong:true,seed:Math.floor(z*3+mx)}); };
  for(const m of masts){ const [my,top,r0,snap]=[m.y,m.top,m.r??1.3,m.snap];
    tube(W,{path:[X([0,my,-D]),X([0,my,(top-D)*.35-D*.3]),X([0,my,(top-D)*.65-D*.3]),X([0,my,top])],r:t=>r0*(1-.62*t),sides:8,band:'bark',around:4,pong:true,jitter:.08,seed:Math.floor(my+50),dens:70});
    if(snap) for(let k=0;k<4;k++){ const a=k/4*TAU+.5, h=1.6+q()*2.4; slat(W,X([Math.cos(a)*r0*.3,my+Math.sin(a)*r0*.3,top-.4]),X([Math.cos(a)*r0*.8+.4*(q()-.5),my+Math.sin(a)*r0*.8,top+h]),.5,{th:.35,band:'bark',seed:k+my,up:XD([Math.cos(a),Math.sin(a),0])}); }
    for(const y of m.yards??[]){ yard(0,my,y[0],y[1],y[2]??0); if(y[3]) sail(0,my,y[0],y[1],y[3],y[4]??'white',y[5]??.5);
      if(y[6]) for(let k=0;k<y[6];k++){ const x=(q()*2-1)*y[1]*.8, l=2.5+q()*5, w=.6+q()*.5, z=y[0]-.3; W.open([X([x-w,my+1.2,z]),X([x+w,my+1.2,z]),X([x+(q()-.5)*.8,my+1.6,z-l])],[[0,1,2]],[[[.1,V('white',.05)],[.14,V('white',.05)],[.12,V('white',.95)]]]); } }
    for(const [z,side,off] of m.shrouds??[]) for(const sgn of [-1,1]) for(const dy of [-2.8,0,2.8]){ const yy=my+dy*1.2, s=yy/len+.5; if(s<s0||s>1) continue; if(hole&&sgn===hole.side&&Math.abs(s-hole.s)<.12) continue; rope([sgn*.5,my,z],[sgn*(hb(s)-.3),yy+dy*.5,gz(s)],.5); }
    if(m.nest){ const z=m.nest, R=2.6; for(let k=0;k<10;k++){ const a=k/10*TAU+.3, ca=Math.cos(a), sa=Math.sin(a); slat(W,X([ca*R,my+sa*R,z]),X([ca*R,my+sa*R,z+2.1]),1.6,{th:.3,band:pick(q,['brown','dark','tan']),seed:k+90,up:XD([ca,sa,0])}); }
      tube(W,{path:[...Array(13).keys()].map(k=>{ const a=k/12*TAU; return X([Math.cos(a)*(R+.1),my+Math.sin(a)*(R+.1),z+2.2]); }),r:.2,sides:4,band:'dark',around:1,seed:4});
      for(const y of [-1.5,0,1.5]) slat(W,X([-Math.sqrt(R*R-y*y)+.2,my+y,z+.05]),X([Math.sqrt(R*R-y*y)-.2,my+y,z+.05]),1.6,{th:.35,band:'tan',seed:Math.floor(y*9)+7,up:XD([0,0,1])}); } }
  return {X,XD,hb,gz,Y,rope}; }
piece('Wreck1',(W,N)=>ship(W,{len:60,B:15,D:9,roll:-16,pitch:8,dz:4.2,seed:5,N:34,J:11,hole:{side:1,s:.46,j:3.7,ri:3.6,rj:2.4},gap:[-6,3.5,-2.2],cabin:true,sprit:12,ribsAt:[-16,10],
  masts:[{y:3,top:50,r:1.4,nest:31,yards:[[24,12.5,0,11,'white',.5,3],[39,8.5,.05,8,'grey',.6,3]],shrouds:[[22],[33]]},{y:17,top:42,r:1.2,yards:[[20,10.5,-.04,10,'grey',.55,2],[32,7,.1,0,'white',0,4]],shrouds:[[18]]},{y:-12,top:23,r:1.15,snap:true,yards:[[16,8.5,.55,0,'white',0,4]],shrouds:[[14]]}]}),
  {solids:[{at:[0,-16,-6],size:[11,26,8],rot:0},{at:[0,20,-6],size:[9,22,9]}]});
piece('Wreck2',(W,N)=>ship(W,{len:72,B:18,D:11,roll:-10,pitch:24,dz:6,s0:.45,seed:9,N:38,J:12,ragged:true,cabin:false,sprit:10,ribsAt:[-4,10],
  masts:[{y:19,top:26,r:1.3,yards:[[13,11,.06,8,'grey',.6,3],[21,7.5,-.08,5,'white',.7,2]],shrouds:[[12]]},{y:6,top:11,r:1.4,snap:true}]}),
  {solids:[{at:[0,-4,-6],size:[13,24,8]}]});

// ---------- 10. water-ski ramp on posts, two barrel floats, painted wave
piece('Ramp',(W,N,L,S)=>{ const q=rng(4), y0=-10, y1=10, z0=-.4, z1=7, ang=Math.atan2(z1-z0,y1-y0), ca=Math.cos(ang), sa=Math.sin(ang), n=[0,-sa,ca], zs=y=>z0+(y-y0)*(z1-z0)/(y1-y0);
  const on=(x,y,o=0)=>[x,y-sa*o,zs(y)+ca*o];
  // surface boards, joints staggered
  for(let i=0;i<6;i++){ const x=-5+i*2, cut=-1+((i*37)%7)-3, bands=['tan','brown','tan','grey','brown','tan'];
    slat(W,on(x,y0-.4),on(x,cut),1.94,{th:.5,band:bands[i],seed:i+1,up:n}); slat(W,on(x,cut),on(x,y1+.3),1.94,{th:.5,band:bands[(i+3)%6],seed:i+9,up:n,end:'saw'+i%3}); }
  // side skirts and lip beam
  for(const sg of [-1,1]) slat(W,[sg*6.05,y0-.4,z0-.9],[sg*6.05,y1+.3,z1-.9],1.7,{th:.4,band:'dark',seed:sg+3,up:[sg,0,0]});
  slat(W,[-6.2,y1+.45,z1-1.6],[6.2,y1+.45,z1-1.6],1.9,{th:.5,band:'dark',seed:7,up:[0,1,0]});
  // posts under the slope, braces
  for(const y of [-6.5,-1.5,3.5,8.6]) for(const sg of [-1,1]) tube(W,{path:[[sg*5,y,-3.4],[sg*5,y,zs(y)-.9]],r:.6,sides:7,band:'bark',around:3,pong:true,caps:'log0',seed:Math.floor(y*3+sg+20),dens:70});
  for(const [ya,yb] of [[-6.5,-1.5],[3.5,8.6]]) for(const sg of [-1,1]) slat(W,[sg*5.65,ya,-2.4+(zs(ya)>2?2:0)],[sg*5.65,yb,zs(yb)-2.4],.9,{th:.3,band:'dark',seed:ya+sg,up:[sg,0,0]});
  slat(W,[-5,3.5,zs(3.5)-2.2],[5,3.5,zs(3.5)-2.2],1,{th:.4,band:'dark',seed:5,up:[0,-1,0]});
  // barrel floats lying along y at the low end
  for(const sg of [-1,1]){ const x=sg*4.6; tube(W,{path:[[x,-10.6,-.2],[x,-7.6,-.2],[x,-4.6,-.2]],r:t=>1.1+.26*Math.sin(Math.PI*t),sides:10,band:'brown',around:5,pong:true,caps:'log'+(sg>0?1:2),seed:6+sg,dens:70});
    for(const y of [-9.8,-5.4]) tube(W,{path:[...Array(11).keys()].map(k=>{const a=k/10*TAU; return [x+Math.cos(a)*1.3,y,-.2+Math.sin(a)*1.3];}),r:.1,sides:4,band:'rope',around:1,dens:100,seed:3});
    slat(W,[sg*2.2,-7.6,-.2],[sg*4.6,-7.6,-.2],.9,{th:.5,band:'dark',seed:sg+14,up:[0,0,1]}); }
  // painted wave: blue panel, white curling crests
  const bl=(x,y)=>on(x,y,.07); L.open([bl(-4.6,-6),bl(4.6,-6),bl(4.6,2.8),bl(-4.6,2.8)],[[0,1,2,3]],[[[0,0],[0,0],[0,0],[0,0]]]);
  for(const [yc,amp,wd] of [[-3.6,.9,1.15],[-.2,.8,1.4],[2.2,.5,.9]]){ const pts=[...Array(18).keys()].map(k=>{ const t=k/17, x=-4.4+8.8*t; return on(x,yc+amp*Math.sin(t*TAU*1.25+yc)+t*.9,.12+.02*Math.sin(k)); });
    ribbon(W,{pts,w:t=>wd*(.3+.7*Math.sin(Math.PI*t)),band:'white',u0:q()*.5,uw:.2,v0:.1,v1:.9,uAlong:true,up:n}); } },
  {L:[.07,.38,.8],glow:false,solids:[{a:[0,-10,-.4],b:[0,10,7],w:12,th:1}]});

// ---------- 11. rowboat, oars and bench
piece('Rowboat',(W,N,L,S)=>{ const q=rng(6), NS=13, J=4, len=12, B=2.5;
  const b=s=>B*(s<.5?Math.pow(Math.sin(s*Math.PI),.7):1-.4*Math.pow((s-.5)/.5,2)), gz=s=>1.3+.55*Math.pow(1-s,2.2)+.1*s, dp=s=>.95-.2*s, Y=s=>-len/2+s*len;
  const xs=(s,j)=>b(s)*Math.sqrt(Math.max(0,1-Math.pow(j/J,2.4))), zs=(s,j)=>gz(s)-(gz(s)+dp(s))*Math.pow(j/J,.95);
  const v=[],f=[],uv=[], id=(i,sg,j)=>(i*2+(sg>0?1:0))*(J+1)+j;
  for(let i=0;i<NS;i++) for(const sg of [-1,1]) for(let j=0;j<=J;j++){ const s=i/(NS-1); v.push([sg*xs(s,j),Y(s),zs(s,j)]); }
  const bands=['tan','brown','tan','brown'];
  for(let i=0;i+1<NS;i++) for(const sg of [-1,1]) for(let j=0;j<J;j++){ const band=bands[(j+(i>5?1:0))%4], u0=(j*.37+(i>5?.4:0)), U=y=>u0+y*92/1024; f.push([id(i,sg,j),id(i,sg,j+1),id(i+1,sg,j+1),id(i+1,sg,j)]); uv.push([[U(Y(i/(NS-1))),V(band,.04)],[U(Y(i/(NS-1))),V(band,.96)],[U(Y((i+1)/(NS-1))),V(band,.96)],[U(Y((i+1)/(NS-1))),V(band,.04)]]); }
  for(let j=0;j<J;j++){ f.push([id(NS-1,-1,j),id(NS-1,1,j),id(NS-1,1,j+1),id(NS-1,-1,j+1)]); uv.push([[0,V('dark',.04)],[.15,V('dark',.04)],[.15,V('dark',.96)],[0,V('dark',.96)]]); }
  W.open(v,f,uv);
  for(const sg of [-1,1]) tube(W,{path:[...Array(NS).keys()].map(i=>{ const s=i/(NS-1); return [sg*(xs(s,0)+.08),Y(s),zs(s,0)+.15]; }),r:.22,sides:5,band:'dark',around:2,pong:true,seed:sg+3});
  tube(W,{path:[[0,Y(0)-.1,-.9],[0,Y(0)+.05,.6],[0,Y(0)-.1,gz(0)+.3]],r:t=>.28-.06*t,sides:5,band:'dark',around:1,seed:3});
  for(let i=2;i<NS-1;i+=2){ const s=i/(NS-1), p=[]; for(let j=0;j<=J;j++) p.push([xs(s,j)*.93,Y(s),zs(s,j)+.1]); for(let j=J-1;j>=0;j--) p.push([-xs(s,j)*.93,Y(s),zs(s,j)+.1]); tube(W,{path:p,r:.16,sides:4,band:'dark',around:1,seed:i}); }
  for(let k=0;k<5;k++){ const y=-3.2+k*1.5, s=(y+len/2)/len, w=Math.min(b(s)*2-.9,3.6); slat(W,[-w/2,y,-.55],[w/2,y,-.55],1.4,{th:.2,band:k%2?'brown':'tan',seed:k+30,up:[0,0,1]}); }
  for(const y of [-.2,3.6]){ const s=(y+len/2)/len; slat(W,[-b(s)+.25,y,.55],[b(s)-.25,y,.55],1.15,{th:.28,band:'tan',seed:Math.round(y*3)+40,up:[0,0,1]});
    for(const sg of [-1,1]) tube(W,{path:[[sg*(b(s)-.55),y,-.3],[sg*(b(s)-.55),y,.35]],r:.15,sides:4,band:'dark',around:1,seed:3}); }
  // two oars: handle inside, shaft over the rowlock, flat blade out in the water
  for(const sg of [-1,1]){ const x=sg*.8, yh=-sg*1.9, d=sg, yb=sg*2.3; tube(W,{path:[[x,yh,1.02],[x,(yh+yb)/2,.98],[x,yb,.94]],r:t=>.15+.04*Math.sin(Math.PI*t),sides:6,band:'bark',around:2,pong:true,caps:'log0',seed:sg+12}); slat(W,[x,yb,.94],[x,yb+d*2.1,.94],1,{th:.16,band:'tan',seed:sg+17,up:[0,0,1]}); tube(W,{path:[[x+.6,yh,1.02],[x-.6,yh,1.02]],r:.1,sides:4,band:'bark',around:1,seed:4}); } });

// ---------- 12. harbour gate: two rock pillars, log gate, rope of lanterns
piece('Gate',(W,N,L,S)=>{ const q=rng(12);
  for(const sg of [-1,1]){ const cx=sg*33;
    rock(N,{size:[21,18,15],at:[cx,0,-2.5],seed:31+sg,cuts:5,bevel:.5,rot:sg*.2,v0:.5,v1:1}); rock(N,{size:[19,16,14],at:[cx-sg*1.5,.5,11],seed:41+sg,cuts:6,bevel:.5,rot:-sg*.3,v0:.2,v1:.8}); rock(N,{size:[15.5,13,12.5],at:[cx-sg*3.2,-.3,23.5],seed:51+sg,cuts:5,bevel:.5,rot:sg*.25,v0:0,v1:.6});
    turf(N,{rx:7.6,ry:6.4,h:.8,seed:7+sg,at:[cx-sg*3.2,-.3,35.8],drop:1.9,sides:14}); tuft(N,{at:[cx-sg*3,-1,36.2],n:8,len:3,seed:4+sg,lift:.9}); tuft(N,{at:[cx-sg*5.5,1.2,36],n:6,len:2.2,seed:9+sg});
    rock(N,{size:[8,7,5],at:[cx+sg*6,-11,-2],seed:61+sg,cuts:5,bevel:.3}); rock(N,{size:[6,5.5,4],at:[cx-sg*7,-10.5,-1.8],seed:71+sg,cuts:5,bevel:.3});
    box(W,{size:[1.2,1.2,1.1],at:[cx-sg*10.9,-.3,35.4],tile:'iron'}); }
  // log gate between the pillars
  const nl=20; for(let i=0;i<nl;i++){ const x=-21.4+i*(42.8/(nl-1)), h=21.5+(i%3)*.6+(q()-.5)*.8; tube(W,{path:[[x,0,-3],[x+(q()-.5)*.1,0,h],[x,0,h+2.6]],r:t=>t<.9?1.12:.3,sides:7,band:'bark',around:3,pong:true,caps:'log'+(i%3),jitter:.1,seed:i+3,dens:70}); }
  for(const z of [4.5,13.5]) tube(W,{path:[[-23,-1.4,z],[0,-1.5,z+.2],[23,-1.4,z]],r:.75,sides:6,band:'dark',around:2,pong:true,caps:'log1',seed:z});
  for(const x of [-22,22]) tube(W,{path:[[x,-.4,-3],[x,-.4,26]],r:.95,sides:7,band:'dark',around:3,pong:true,caps:'log2',seed:x});
  slat(W,[-21,-1.6,1.5],[19,-1.6,17.8],1.3,{th:.4,band:'dark',seed:3,up:[0,-1,0]});
  for(const x of [-12,0,12]) for(const z of [4.5,13.5]) box(W,{size:[1.5,.5,1.5],at:[x,-2.05,z-.75],tile:'iron'});
  // rope of lanterns across the top
  const za=36, A=[-24.2,-.6,za], B=[24.2,-.6,za], dropM=5.2, zr=t=>za-dropM*4*t*(1-t);
  const rp=[...Array(15).keys()].map(k=>{ const t=k/14; return [A[0]+(B[0]-A[0])*t,A[1],zr(t)]; }); tube(W,{path:rp,r:.28,sides:5,band:'rope',around:1,dens:100,seed:5});
  for(const x of [-24.2,24.2]) box(W,{size:[1,1,1],at:[x,-.6,za-.5],tile:'iron'});
  for(let k=1;k<=7;k++){ const t=k/8, x=A[0]+(B[0]-A[0])*t, z=zr(t); tube(W,{path:[[x,-.6,z],[x,-.6,z-1.4]],r:.14,sides:4,band:'rope',around:1,dens:100,seed:k}); lantern(W,L,{at:[x,-.6,z-1.4-1.4*2.2-.3],s:2.2}); } },
  {solids:[{at:[-33,0,-3],size:[19,16,39]},{at:[33,0,-3],size:[19,16,39]},{at:[0,-.2,-3],size:[44,2.6,25]}]});
