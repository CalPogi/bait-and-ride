// Sea kit: corals, mangroves, wrecks, whale bones, crystals, kraken arms, whirlpool, far peaks, buoy, ramp, rowboat, fish shadow, sea rock, gate.
// z = 0 is the water line unless a piece says otherwise. Sheets: W wood, N nature, S sea, L plain colour.
import {Mesh,rock,turf,tuft,blade,tube,post,slat,board,box,lathe,lantern,sag,coil,rng,add,sub,mul,cross,dot,norm,uvBand as V,uvTile} from './forge.js';
import {piece} from './pieces.js';
import {grassMat} from './lib-land.js';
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

// ---------- 1. corals: smooth fat forms in one clean light-to-dark run of the row, with a few raised pale dots set on them (the row's own eye spots looked like real eyes at this size).
// Max height 4.4 above z=0 so that a placement at z=-10 with scale up to 2.1 stays under the water.
// rings of equal point count from low to high, wound outward, open below; tip closes the top. uv(p,i,k) gives the texture point
function skin(M,rings,uv,tip){ const n=rings[0].length, v=rings.flat(), f=[], u=[], m=rings.length, at=(i,k)=>uv(rings[i][k%n],i,k);
  for(let i=0;i+1<m;i++) for(let k=0;k<n;k++){ const a=i*n+k, b=i*n+(k+1)%n; f.push([a,b,b+n,a+n]); u.push([at(i,k),at(i,k+1),at(i+1,k+1),at(i+1,k)]); }
  if(tip){ const o=(m-1)*n; v.push(tip); for(let k=0;k<n;k++){ f.push([o+k,o+(k+1)%n,v.length-1]); u.push([at(m-1,k),at(m-1,k+1),uv(tip,m,k+.5)]); } }
  return M.open(v,f,u); }
// CLEAN: a column of each coral row with no spot in it, so a body gets the soft gradient alone. PALE: the middle of a pale dot in the row (px)
const CLEAN={coralpink:333.5,coralorange:590,coralviolet:397}, PALE={coralpink:[386,40],coralorange:[377,36],coralviolet:[377,38]};
// height 0..1 on the coral -> place in the row: dark foot, clean middle, light tips
const coralT=x=>x<.35?.985-.2*x/.35:x<.6?.785-.5*(x-.35)/.25:Math.max(.02,.285-.265*(x-.6)/.4);
const coralUV=(band,H)=>p=>[CLEAN[band]/1024,V(band,coralT(cl(p[2]/H,0,1)))];
// a raised dot that bends with the body under it: ax = the way the body runs, rb = its radius across that
function dab(M,{c,n,R,band,ax,rb}){ const g=norm(sub(ax,mul(n,dot(ax,n)))), e=cross(g,n), t=[PALE[band][0]/1024,V(band,(PALE[band][1]-2)/92)], v=[add(c,mul(n,R*.3))], f=[];
  for(let i=0;i<8;i++){ const a=i/8*TAU, w=Math.cos(a)*R; v.push(add(add(c,mul(n,.01-w*w/(2*rb))),add(mul(e,w),mul(g,Math.sin(a)*R)))); f.push([0,1+i,1+(i+1)%8]); }
  if(dot(cross(sub(v[1],v[0]),sub(v[2],v[0])),n)<0) f.forEach(q=>q.reverse()); return M.open(v,f,f.map(()=>[t,t,t])); }
// fat finger along a path with a round tip; 11 sides is the fewest that still shades smooth
function finger(M,{path,r,band,H,dots=[],sides=11}){ const n=path.length, rings=[], uv=coralUV(band,H), rad=t=>r*(1.12-.34*Math.sin(Math.PI*Math.min(1,t*1.1))); let sd=[1,0,0], d, b;
  for(let i=0;i<n;i++){ d=norm(sub(path[Math.min(n-1,i+1)],path[Math.max(0,i-1)])); sd=norm(sub(sd,mul(d,dot(sd,d)))); b=cross(d,sd); const q=rad(i/(n-1));
    rings.push([...Array(sides).keys()].map(k=>{ const a=k/sides*TAU; return add(path[i],add(mul(sd,Math.cos(a)*q),mul(b,Math.sin(a)*q))); })); }
  const e=path[n-1], q=rad(1); for(const ph of [.55,1.08]) rings.push([...Array(sides).keys()].map(k=>{ const a=k/sides*TAU, c=Math.cos(ph)*q; return add(add(e,mul(d,Math.sin(ph)*q)),add(mul(sd,Math.cos(a)*c),mul(b,Math.sin(a)*c))); }));
  skin(M,rings,uv,add(e,mul(d,q)));
  // dots: [t along the path, turn, radius]
  dots.forEach(([t,a,R])=>{ const i=Math.min(n-2,Math.floor(t*(n-1))), g=t*(n-1)-i, p=add(mul(path[i],1-g),mul(path[i+1],g)), dd=norm(sub(path[i+1],path[i])), o=[Math.cos(a),Math.sin(a),0], nn=norm(sub(o,mul(dd,dot(o,dd)))); const rb=lerp(rad(i/(n-1)),rad((i+1)/(n-1)),g); dab(M,{c:add(p,mul(nn,rb)),n:nn,R,band,ax:dd,rb}); }); }
const foot=(M,{rx,ry,h,band,H,sides=13,seed=1})=>{ const q=rng(seed), w=[...Array(sides)].map(()=>1+(q()-.5)*.05); skin(M,[[1.04,-.3],[.74,.56],[.38,.9]].map(([s,z])=>w.map((j,k)=>{ const a=k/sides*TAU; return [Math.cos(a)*rx*s*j,Math.sin(a)*ry*s*j,z*h]; })),coralUV(band,H),[0,0,h]); };
piece('CoralPink',(W,N,L,S)=>{ const band='coralpink', H=2.95; foot(S,{rx:2.35,ry:1.95,h:.75,band,H,seed:5});
  // [turn, foot, reach, height, thickness, dots]
  for(const [a,f,o,h,r,dots] of [[.45,.8,2.3,2.05,.42,[[.95,-.9,.15],[.7,-1.3,.11]]],[2.6,.75,2.3,1.85,.42,[[.93,-1.5,.15],[.72,-2.1,.11]]],[4.6,.9,1.75,1.25,.4,[[.95,-1.6,.15]]],[5.75,1.1,2.1,1.2,.34,[]],[1.5,.2,.3,2.4,.46,[[.93,-1.7,.17],[.72,-1,.12]]]]){ const c=Math.cos(a), s=Math.sin(a);
    finger(S,{path:h>1.8&&o>1?[[c*f,s*f*.9,.1],[c*lerp(f,o,.75),s*lerp(f,o,.75)*.85,h*.5],[c*o,s*o*.85,h]]:[[c*f,s*f*.9,.1],[c*o,s*o*.85,h]],r,band,H,dots}); } });
// brain coral: one round dome with soft wandering ridges, the grooves between them in the row's dark foot
piece('CoralOrange',(W,N,L,S)=>{ const band='coralorange', R=[3.05,2.95,3.05], LB=9, n=LB*6, ph=[-.08,.26,.6,.94,1.24], wav=k=>.5+.5*Math.cos(k/n*TAU*LB), fade=[1,1,1,.9,.6];
  const P=(a,h,q)=>[Math.cos(a)*R[0]*Math.cos(h)*q,Math.sin(a)*R[1]*Math.cos(h)*q,R[2]*Math.sin(h)*q], turn=h=>.3*Math.sin(h*2.6);
  skin(S,ph.map((h,i)=>[...Array(n).keys()].map(k=>P(k/n*TAU+turn(h),h,.915+.09*Math.sqrt(wav(k))*fade[i]))),(p,i,k)=>[CLEAN[band]/1024,V(band,i>4?.05:lerp(.985,coralT(cl(Math.sin(ph[i]),0,1)),Math.min(1,wav(k)*1.6+(1-fade[i])*.6)))],[0,0,R[2]*.985]);
  for(let l=0;l<LB;l++){ const h=[ph[1],ph[3],ph[2]][l%3], a=l/LB*TAU+turn(h), c=P(a,h,1); dab(S,{c,n:norm([c[0]/R[0]**2,c[1]/R[1]**2,c[2]/R[2]**2]),R:[.22,.15,.18][l%3],band,ax:[0,0,1],rb:.55}); } });
// fan coral: fat round fingers of uneven length spread in a fan, a web between them
piece('CoralViolet',(W,N,L,S)=>{ const band='coralviolet', H=4.1, nr=6, z0=.35, phi=.35, u=[Math.cos(phi),Math.sin(phi),0], nn=[-u[1],u[0],0]; foot(S,{rx:2.35,ry:1.9,h:1.05,band,H,seed:2}); const rib=[];
  for(let i=0;i<nr;i++){ const th=(i/(nr-1)*2-1)*1.02, L=[2.35,2.5,3.3,2.75,3.05,2.2][i], at=t=>add([0,0,z0],add(add(mul(u,Math.sin(th)*L*t),[0,0,Math.cos(th)*L*t]),mul(nn,.45*t*t*Math.cos(th)))); rib.push([at(.1),at(.8)]);
    finger(S,{path:[at(0),at(1)],r:.4,band,H,dots:[[[.95,phi-1.3,.15]],[[.8,phi-1.7,.13]],[[.95,phi-1.5,.16],[.76,phi-1.9,.11]],[[.9,phi-1.5,.13]],[[.95,phi-1.3,.15]],[]][i]}); }
  S.open(rib.flat(),[0,1,2,3,4].map(i=>[i*2,i*2+1,i*2+3,i*2+2]),rib.slice(1).map(()=>[.99,.9,.9,.99].map(q=>[CLEAN[band]/1024,V(band,q)]))); });

// ---------- fish shadow, sea rock, buoy
piece('FishShadow',(W,N,L)=>{ const half=[[.8,-4.55],[1.38,-3.2],[1.55,-1.5],[1.25,.6],[.52,2.9],[.9,4.1],[1.7,5.05]], n=half.length;
  // body is a fan from the middle up to the narrow of the tail; the two tail lobes are triangulated by themselves so nothing overlaps
  const v=[[0,0,0],[0,-5,0],...half.map(([x,y])=>[x,y,0]),[0,4.3,0],...half.map(([x,y])=>[-x,y,0])], R=i=>2+i, notch=2+n, Lf=i=>3+n+i, f=[], uv=[];
  const T=(a,b,c)=>{ f.push([a,b,c]); uv.push([[0,0],[0,0],[0,0]]); };
  const body=[1,...[0,1,2,3,4].map(R),...[4,3,2,1,0].map(Lf)]; for(let i=0;i<body.length;i++) T(0,body[(i+1)%body.length],body[i]);
  T(R(4),Lf(4),notch); T(R(4),notch,R(5)); T(R(5),notch,R(6)); T(Lf(4),Lf(5),notch); T(Lf(5),Lf(6),notch);
  L.open(v,f,uv); },{L:[.05,.16,.28],glow:false});
piece('SeaRock',(W,N)=>{ rockAt(N,[8.4,7.2,6.4],[-2.2,0,-1.6],3,{cuts:4}); rockAt(N,[5.2,4.8,9.6],[3.4,.9,-1.6],8,{cuts:4,rot:.5}); rockAt(N,[4.2,3.6,3.6],[4.9,-2.7,-1.2],12,{cuts:4,rot:1});
  grassMat(N,{rx:3.2,ry:2.9,h:.5,seed:2,at:[-2.1,.1,4.9],drop:1.6,sides:12,tufts:4}); grassMat(N,{rx:1.9,ry:1.8,h:.4,seed:5,at:[3.4,.9,8.1],drop:1.2,sides:12,tufts:4}); tuft(N,{at:[-3.5,.3,5.2],n:4,len:1.8,seed:3}); tuft(N,{at:[4,-2.6,2.3],n:3,len:1.4,seed:4}); },
  {solids:[{at:[-2.2,0,-1.4],size:[7,6,6.5]},{at:[3.4,.9,-1.4],size:[4.2,4,9.2]}]});
// second outline for the same spots: one tall middle stack between a long low shelf and a shorter shoulder
piece('SeaRock2',(W,N)=>{ rockAt(N,[5.6,5.2,11.2],[-.6,.6,-1.6],27,{cuts:5,rot:.3,taper:.2}); rockAt(N,[8.6,5.6,4.4],[3.1,-.9,-1.6],31,{cuts:4,rot:-.35}); rockAt(N,[5.4,4.8,7],[-4.3,-.7,-1.6],36,{cuts:4,rot:.8});
  grassMat(N,{rx:2,ry:1.9,h:.45,seed:7,at:[-.6,.6,9.7],drop:1.2,sides:12,tufts:4}); grassMat(N,{rx:2.9,ry:1.9,h:.4,seed:9,at:[3.3,-.9,2.9],drop:1,sides:12,tufts:3}); tuft(N,{at:[-4.4,-.7,5.5],n:4,len:1.7,seed:6}); tuft(N,{at:[6,-1.2,2.9],n:3,len:1.4,seed:8}); },
  {solids:[{at:[-.6,.6,-1.4],size:[4.6,4.4,10.8]},{at:[3.1,-.9,-1.4],size:[7.2,4.6,4],rot:-.35},{at:[-4.3,-.7,-1.4],size:[4.4,4,6.6],rot:.8}]});
piece('Buoy',(W,N,L)=>{
  // painted float: red dome (wood sheet's chipped red paint), a proud white band, a dark post on top
  lathe(W,{profile:[[0,-.6],[1,-.5],[1.62,.1],[1.66,.8],[1.3,1.6],[.75,2.0],[.3,2.1]],sides:14,band:'red',reps:3,seed:3});
  lathe(W,{profile:[[1.54,.3],[1.71,.4],[1.73,.92],[1.54,1.04]],sides:14,band:'white',reps:3,seed:5});
  // three iron legs carry the lantern
  for(let k=0;k<3;k++){ const a=k/3*TAU+.3; tube(W,{path:[[Math.cos(a)*.62,Math.sin(a)*.62,2.0],[Math.cos(a)*.46,Math.sin(a)*.46,2.5],[Math.cos(a)*.36,Math.sin(a)*.36,2.98]],r:.1,sides:4,band:'grey',around:1,seed:k}); }
  tube(W,{path:[[0,0,2.1],[0,0,2.6],[0,0,3]],r:.2,sides:6,band:'dark',around:2,pong:true,seed:2});
  // lantern: iron base, corner bars and cap on W, the glass on L glows and takes the rarity tint
  box(W,{size:[1.12,1.12,.22],at:[0,0,2.95],tile:'iron'}); box(L,{size:[.82,.82,.96],at:[0,0,3.16]});
  for(const [i,j] of [[-1,-1],[1,-1],[1,1],[-1,1]]) box(W,{size:[.13,.13,1],at:[i*.44,j*.44,3.14],tile:'iron'});
  box(W,{size:[1.24,1.24,.42],at:[0,0,4.1],tile:'iron',taper:.32}); box(W,{size:[.22,.22,.2],at:[0,0,4.5],tile:'iron'}); });

// ---------- 2. mangroves: arching prop roots down into the water, bark trunks, round puffy crowns with big overlapping leaves
// clean green light-to-dark run inside one painted leaf, the dark gap between leaves, and the outline of one whole leaf in the grass row (px, tip first, then clockwise)
const gUV=(x,y)=>[x/1024,V('grass',(y-386)/188)], GREEN=[235,494,538], GAP=gUV(297,394), LEAF=[[346.7,476],[329,489],[318.5,517],[352.5,551],[382.5,519],[365.5,492]].map(p=>gUV(...p));
// crown: a big puff with smaller ones round it. Leaves are single scales of one size lying on the puffs, tips down and outward, only where a puff can be seen
function clump(N,{at,r:[rx,ry,rz],seed,leaf=3.6}){
  const q=rng(seed), a0=q()*TAU, m=5, P=[{c:add(at,[0,0,rz*.12]),r:[rx*.86,ry*.86,rz*.9]}];
  for(let i=0;i<m;i++){ const a=a0+i/m*TAU+(q()-.5)*.3, s=.52+q()*.1; P.push({c:[at[0]+Math.cos(a)*rx*.62,at[1]+Math.sin(a)*ry*.62,at[2]-rz*(.12+q()*.14)],r:[rx*s,ry*s,rz*.66]}); }
  const lo=at[2]-rz*.55, hi=at[2]+rz, tint=(z,k=0)=>gUV(GREEN[0],lerp(GREEN[2],GREEN[1],cl((z-lo)/(hi-lo),0,1)));
  P.forEach(({c,r},j)=>{ const n=j?11:12, ring=[-.5,.02,.55,1.05].map(h=>[...Array(n).keys()].map(k=>{ const a=k/n*TAU+j; return [c[0]+Math.cos(a)*r[0]*Math.cos(h),c[1]+Math.sin(a)*r[1]*Math.cos(h),c[2]+r[2]*Math.sin(h)]; }));
    skin(N,ring,p=>tint(p[2]),[c[0],c[1],c[2]+r[2]]); N.open(ring[0],[[...Array(n).keys()].reverse()],[Array(n).fill(GAP)]);
    // leaves in staggered rows
    [.12,.62,1.08].forEach((h,ri)=>{ const cnt=Math.round(TAU*r[0]*Math.cos(h)/(leaf*1.12)); for(let k=0;k<cnt;k++){ const a=(k+(ri%2)*.5)/cnt*TAU+j*1.3+(q()-.5)*.15, o=[Math.cos(a)*Math.cos(h),Math.sin(a)*Math.cos(h),Math.sin(h)], p=[0,1,2].map(i=>c[i]+o[i]*r[i]);
      if(P.some((w,i)=>i!==j&&[0,1,2].reduce((x,y)=>x+((p[y]-w.c[y])/w.r[y])**2,0)<1.12)) continue;
      const nn=norm([o[0]/r[0],o[1]/r[1],o[2]/r[2]]), sd=[-Math.sin(a),Math.cos(a),0], dn=norm(cross(nn,sd)), D=dn[2]>0?mul(dn,-1):dn, S=(x,y,z)=>add(p,add(add(mul(sd,x*leaf),mul(D,y*leaf)),mul(nn,z)));
      N.open([S(0,.62,.5),S(-.3,.42,.42),S(-.5,-.02,.12),S(0,-.55,-.5),S(.5,-.02,.12),S(.3,.42,.42),S(0,.1,.62)],[0,1,2,3,4,5].map(i=>[6,i,(i+1)%6]),[0,1,2,3,4,5].map(i=>[gUV(348,512),LEAF[i],LEAF[(i+1)%6]])); } }); }); }
function mangrove(W,N,{seed,trunks,canopies,links,roots=7,dmin=6,dmax=12,leaf=3.6,hz=11}){
  const q=rng(seed);
  trunks.forEach(([x,y],i)=>{ const out=Math.atan2(y,x+.01), lx=x*.06, ly=y*.06;
    tube(W,{path:[[x,y,-1.5],[x+lx*.3,y+ly*.3,3],[x+lx,y+ly,6.5],[x+lx*1.5,y+ly*1.5,hz*.8],[x+lx*2,y+ly*2,hz]],r:t=>1.5-.65*t,sides:9,band:'bark',around:3,pong:true,jitter:.1,seed:seed+i,dens:70});
    blob(W,{at:[x,y,4.6],r:[2.3,2.3,2.4],band:'bark',seed:seed+i*3,rings:3,sides:9,lump:.1,under:1,reps:3});
    for(let j=0;j<roots;j++){ const a=out+(j/roots-.5)*TAU*.9+(q()-.5)*.35, D=dmin+q()*(dmax-dmin), d=[Math.cos(a),Math.sin(a),0], z0=4.2+q()*2.4;
      const p=bez([x+d[0]*.7,y+d[1]*.7,z0],[x+d[0]*D*.35,y+d[1]*D*.35,z0+3.4+q()*1.6],[x+d[0]*D*.9,y+d[1]*D*.9,3+q()*1.8],[x+d[0]*D,y+d[1]*D,-2.8],8);
      tube(W,{path:p,r:t=>1-.5*t,sides:5,band:'bark',around:2,pong:true,jitter:.08,seed:seed*7+i*5+j,dens:70}); } });
  // thin roots dropping from the canopy
  for(let i=0;i<trunks.length*2;i++){ const [x,y]=trunks[i%trunks.length], a=q()*TAU, D=2.5+q()*4, z0=8+q()*3; tube(W,{path:bez([x,y,z0],[x+Math.cos(a)*D*.3,y+Math.sin(a)*D*.3,z0-1],[x+Math.cos(a)*D*.8,y+Math.sin(a)*D*.8,z0*.4],[x+Math.cos(a)*D,y+Math.sin(a)*D,-2.4],3),r:t=>.34-.12*t,sides:5,band:'bark',around:1,seed:i+3}); }
  links.forEach(([ti,ci],k)=>{ const [x,y]=trunks[ti], c=canopies[ci], lx=x*.12, ly=y*.12; tube(W,{path:bez([x+lx,y+ly,hz-.5],[x+lx*1.4,y+ly*1.4,hz+3],[c[0]-(c[0]-x)*.3,c[1]-(c[1]-y)*.3,c[2]-c[4]*.9-2],[c[0],c[1],c[2]-c[4]*.4],4),r:t=>.8-.4*t,sides:7,band:'bark',around:2,pong:true,seed:k+9}); });
  canopies.forEach(([x,y,z,rx,rz],i)=>clump(N,{at:[x,y,z],r:[rx,rx*.92,rz],leaf,seed:seed*13+i})); }
piece('Mangrove1',(W,N)=>mangrove(W,N,{seed:3,leaf:3.95,trunks:[[-7,1.5],[-1.5,-2.5],[4.5,.5],[9.5,-1.5]],canopies:[[-11,0,14.5,7,5.6],[-3.7,-1,20,7.9,6],[4.6,1,18,7.7,5.8],[12,-1.5,14,6.6,5.2],[0,-3.5,12.8,6.4,4.8]],links:[[0,0],[0,1],[1,1],[1,4],[2,2],[2,1],[3,3],[3,2]],roots:5,dmin:5.5,dmax:8.6}));
piece('Mangrove2',(W,N)=>mangrove(W,N,{seed:8,leaf:3.75,trunks:[[-5,-1],[1.5,2],[6.5,-1.5]],canopies:[[-8,-1,12.8,6.8,4.8],[0,1.5,16,7.4,5.2],[8,-1.5,12.2,6.4,4.6],[0,-4,11,5.6,4]],links:[[0,0],[1,1],[1,0],[2,2],[0,3]],roots:6,dmin:4.5,dmax:7.6,hz:9.6}));
// variants: a tall twin tree on a bank of roots, and a low wide thicket
piece('Mangrove3',(W,N)=>mangrove(W,N,{seed:15,trunks:[[-4.5,0],[5,1.5]],canopies:[[-7.5,-.5,20.5,5.6,5.2],[7,2,24,6.2,5.8],[0,1,17,5,4]],links:[[0,0],[1,1],[0,2],[1,2]],roots:8,dmin:5,dmax:9.5,hz:14.5}));
piece('Mangrove4',(W,N)=>mangrove(W,N,{seed:21,leaf:4,trunks:[[-12,-1],[-4,2.5],[4,-2],[12,1.5],[19,-2.5]],canopies:[[-12,-1,10.5,5.6,3.6],[-3,2.5,12,6,4],[5,-2,10,5.8,3.6],[13,1.5,11,5.6,3.8],[20,-2.5,9.5,4.8,3.2]],links:[[0,0],[1,1],[2,2],[3,3],[4,4]],roots:4,dmin:4,dmax:6.8,hz:7.8}));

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
// where the skull lies: its middle (x 43 in skull space) goes to (x,y), turned by yaw, nose tipped up by pitch, sunk by dz
const SK={x:36,y:-40,yaw:-.5,pitch:.12,dz:-4};
const skullAt=p=>{ const c=Math.cos(SK.pitch), s=Math.sin(SK.pitch), u=p[0]-43, x=u*c-p[2]*s, z=u*s+p[2]*c, r=rotZ([x,p[1],z],SK.yaw); return [r[0]+SK.x,r[1]+SK.y,r[2]+SK.dz]; };
piece('WhaleBones',(W,N,L,S)=>{ const q=rng(21), band='bone';
  const ctl=[[-60,-3],[-54,1],[-48,6],[-42,10.5],[-38,13.5],[-33,18],[-26,23.5],[-19,27.5],[-12,29.5],[-5,29],[2,27],[9,23],[16,18.5],[23,14],[29,9.5],[34,6]];
  const spZ=x=>curveAt(ctl,x);
  // ribs: from the spine out and down to the water
  for(const x of ribX) for(const s of [-1,1]){ const zs=spZ(x)-.4, j=(q()-.5)*1.6, d=x>10?1.4:2.4;
    tube(S,{path:bez([x,s*1.1,zs],[x+.3,s*11.5,zs+1.2],[x+d*.5,s*(17.4+j*.3),zs*.55],[x+d,s*(14.4+j*.2),-2.6],12),r:t=>.7+1.5*Math.pow(t,1.4),sides:8,band,around:2,pong:true,jitter:.05,seed:Math.floor(q()*999),dens:50,caps:null}); }
  // spine: one continuous chain of chunky rounded vertebrae bent along the arch, each end necking down to meet the next, each with a neural spine; smaller into the tail
  // it runs only along the top of the rib arch and ends high at both ends, so nothing of it comes down to the riders
  for(let x=-34.5,i=0;x<=19;i++){ const step=3.15, hl=step/2+.12, m=[x,0,spZ(x)], sc=x<-33||x>14?.85:1;
    tube(S,{path:[-1,-.55,0,.55,1].map(o=>[x+o*hl,0,spZ(x+o*hl)]),r:t=>sc*(1.05+1.05*Math.pow(Math.sin(Math.PI*t),.55)),sides:8,band,around:1,seed:i+3,dens:40});
    tube(S,{path:[add(m,[0,0,sc*1.4]),add(m,[.4,0,sc*3.3])],r:t=>sc*(.55-.25*t),sides:5,band,around:1,seed:i,dens:40});
    if(i%2===0) for(const s of [-1,1]) tube(S,{path:[add(m,[0,s*sc*1.3,0]),add(m,[.5,s*sc*3.4,-.5*sc])],r:t=>sc*(.5-.2*t),sides:5,band,around:1,seed:i+50,dens:40});
    x+=step; }
  // skull: built where the neck would be, then set down beside the tunnel mouth (riders come in from +x), half sunk,
  // snout a little up and turned out, well clear of the lane
  const sk=new Mesh(), skL=new Mesh();
  const st=[[29.5,3.5,8.5,-2.5],[31.5,6.3,12.2,-2.5],[33.5,7.5,13.5,-2.2],[37.5,7.8,13.8,-1.5],[41.5,7,12,-.6],[45.5,5.8,9.4,.4],[49.5,4.4,7.1,1],[53.5,3.1,5.3,1.5],[57,1.8,3.9,1.9]];
  loftSolid(sk,{rows:st.map(([x,w,t,b])=>ellRing(x,w,t,b)),band,dens:45,seed:4});
  loftSolid(sk,{rows:[[33,4.5,1.9,-3.6],[39,5.8,1.8,-3.4],[45,5,1.7,-3.1],[51,3.6,1.6,-2.7],[56.2,2.1,1.5,-2.2]].map(([x,w,t,b])=>ellRing(x,w,t,b,12)),band,dens:45,seed:6});
  for(let i=0;i<8;i++){ const x=40+i*2.2, y=(5.7-i*.5)*1; for(const s of [-1,1]) tube(sk,{path:[[x,s*y*.8,2.1],[x,s*y*.8,3.6]],r:t=>.45*(1-t*.9),sides:4,band,around:1,seed:i,dens:40}); }
  // eye sockets: a thick rounded bone rim standing proud of the skull side, a dark hollow inside it, a heavy brow over it
  const lin=(k,x)=>{ let i=0; while(i<st.length-2&&x>st[i+1][0]) i++; const a=st[i],b=st[i+1],t=cl((x-a[0])/(b[0]-a[0]),0,1); return a[k]+(b[k]-a[k])*t; };
  const skY=(x,z)=>{ const w=lin(1,x),t=lin(2,x),b=lin(3,x),zm=b+(t-b)*.4, s=z>=zm?(z-zm)/(t-zm):(z-zm)/(zm-b); return w*Math.sqrt(Math.max(.05,1-s*s)); };
  for(const s of [-1,1]){ const ex=39.2, ez=7.4, rx=2.7, rz=2.2, ring=[]; for(let i=0;i<=14;i++){ const a=i/14*TAU, x=ex+Math.cos(a)*rx, z=ez+Math.sin(a)*rz; ring.push([x,s*(skY(x,z)+.1),z]); }
    tube(sk,{path:ring,r:t=>.8,sides:6,band,around:2,pong:true,seed:30+s,dens:40});
    blob(skL,{at:[ex+.1,s*(skY(ex,ez)-.15),ez],r:[rx*.82,.75,rz*.8],rings:3,sides:14,lump:.02,under:.2,seed:1});
    blob(sk,{at:[38.4,s*6.4,10.8],r:[3.6,1.6,1.3],rings:3,sides:10,lump:.08,under:1,seed:3+s,band:'bone',reps:.6}); blob(sk,{at:[50,s*3.3,5.1],r:[2.4,1.5,1.2],rings:2,sides:8,lump:.1,under:1,seed:5+s,band:'bone',reps:.5}); }
  blob(skL,{at:[46.2,0,8.9],r:[1.8,1.4,.8],rings:2,sides:10,lump:.04,under:1,seed:2});
  tube(sk,{path:[...Array(17).keys()].map(i=>{ const a=i/16*TAU; return [46.2+Math.cos(a)*2.3,Math.sin(a)*1.7,9.3]; }),r:t=>.5,sides:6,band,around:2,pong:true,seed:12,dens:40});
  tube(sk,{path:bez([31.5,0,11.2],[35,0,14.4],[40,0,14.2],[45,0,9.8],7),r:t=>.9-.4*t,sides:6,band,around:2,pong:true,seed:8,dens:40});
  S.open(sk.v.map(skullAt),sk.f,sk.uv); L.open(skL.v.map(skullAt),skL.f,skL.uv);
  },{L:[.03,.07,.12],glow:false,solids:[...ribX.flatMap(x=>[-1,1].map(s=>({at:[x+1.2,s*15.4,-1],size:[3.4,3.4,5]}))),{at:[SK.x,SK.y,-5],size:[26,14,12],rot:SK.yaw}]});

// second pose: two giant jaw bones standing as an arch, a hump-backed spine sinking into the sea behind it, a few ribs half out of the water
piece('WhaleBones2',(W,N,L,S)=>{ const q=rng(33), band='bone';
  for(const s of [-1,1]){ const p=bez([-1,s*13,-3],[-3,s*14,16],[1,s*8,29],[7,s*1.2,32],14);
    tube(S,{path:p,r:t=>2.5-1.8*t+.5*Math.sin(t*Math.PI),sides:8,band,around:2,pong:true,jitter:.05,seed:40+s,dens:45});
    for(let i=0;i<9;i++){ const t=.12+i*.085, k=Math.floor(t*14), a=p[k], b=p[k+1], f=t*14-k, c=add(mul(a,1-f),mul(b,f)); // teeth on the inside of the jaw
      tube(S,{path:[add(c,[0,-s*1.4,-.3]),add(c,[.2,-s*2.7,-1.4]),add(c,[.4,-s*3.4,-3])],r:t=>.62*(1-t*.9),sides:5,band,around:1,seed:i,dens:40}); } }
  // hump-backed spine behind the arch, vertebrae and neural spines; spine and ribs lie off to the +y side of the lane (OFF)
  const OFF=40.5, side=p=>[p[0],p[1]+OFF,p[2]];
  const hump=x=>Math.max(-3,17*Math.sin(-x/14)*Math.exp(x/45)-3);
  for(let x=-1.8,i=0;x>-68;i++,x-=3.1){ const z=hump(x); if(z<-2.2) continue; const sc=.75+.25*Math.min(1,(x+68)/30);
    tube(S,{path:[-1,-.55,0,.55,1].map(o=>[x+o*1.67,OFF,hump(x+o*1.67)]),r:t=>sc*(1+1*Math.pow(Math.sin(Math.PI*t),.55)),sides:8,band,around:1,seed:i+3,dens:40});
    tube(S,{path:[[x,OFF,z+sc*1.3],[x+.4,OFF,z+sc*3.4]],r:t=>sc*(.55-.25*t),sides:5,band,around:1,seed:i,dens:40}); }
  // ribs: lean out of the water at the spine's humps
  for(const [x,s,h] of [[-16,1,12],[-16,-1,10],[-22,1,13],[-22,-1,11],[-29,1,9],[-35,-1,8]]){ const z=Math.max(hump(x),0)+1;
    tube(S,{path:bez([x,s*1.2,z],[x+.3,s*7,z+h*.7],[x,s*13,z+h*.6],[x-1.2,s*16,-2.6],10).map(side),r:t=>.5+1.2*Math.pow(t,1.5),sides:7,band,around:2,pong:true,jitter:.05,seed:Math.floor(q()*99),dens:45}); } },
  {L:[.03,.07,.12],glow:false,solids:[{at:[-1,13,-3],size:[6,6,8]},{at:[-1,-13,-3],size:[6,6,8]}]});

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

// ---------- 8. far snowy peaks: smooth cones wrapped once in two courses of giant boulders, a round snow cap with soft drips, a dark blue line under its edge
function peak(N,S,{at,h,R,seed,line=.52,snow=true}){
  const q=rng(seed), a0=q()*TAU, p1=q()*6, p2=q()*6, u0=q(), ax=(q()-.5)*R*.3, ay=(q()-.5)*R*.3;
  const lobe=a=>1+.08*Math.sin(a*2+p1)+.03*Math.sin(a*3+p2), prof=t=>t<.25?lerp(1.14,.92,(t+.04)/.29):lerp(.92,.34,(t-.25)/.6);
  const P=(a,t,k=1)=>[at[0]+ax*Math.max(0,t)+Math.cos(a)*R*prof(t)*lobe(a)*k,at[1]+ay*Math.max(0,t)+Math.sin(a)*R*prof(t)*lobe(a)*k,at[2]+t*h];
  // rock: the row runs once from the foot to the top, whole boulders round the mountain so the wrap has no seam
  const n=snow?16:11, top=snow?line+.09:.7, reps=Math.max(1,Math.round(TAU*R*.8*384/(h*top)/1024)), T=t=>.03+.94*(1-cl(t/top,0,1));
  skin(N,(snow?[-.04,.25,top]:[-.04,top]).map(t=>[...Array(n).keys()].map(k=>P(a0+k/n*TAU,t))),(p,i,k)=>[u0+k/n*reps,V('rock',T((p[2]-at[2])/h))],snow?null:[at[0]+ax,at[1]+ay,at[2]+h*.86]);
  if(!snow) return;
  // cap in two drifts: each runs through the whole snow row, so the blue foot of the upper one draws a soft wave across the white
  const m=16, ks=[...Array(m).keys()], A=k=>a0+k/m*TAU, wave=[.06,-.015,-.045,-.02], jt=ks.map(()=>(q()-.5)*.025), edge=k=>line+wave[k%4]+jt[k], tip=[at[0]+ax,at[1]+ay,at[2]+h], rl=prof(line+.12);
  const U=k=>u0+tri(k/m)*.3, in_=(z,w,dz=0)=>ks.map(k=>{ const a=A(k), t=line+(1-line)*z+wave[(k+2)%4]*dz; return [at[0]+ax*t+Math.cos(a)*R*rl*w*lobe(a),at[1]+ay*t+Math.sin(a)*R*rl*w*lobe(a),at[2]+h*t]; });
  const cap=[ks.map(k=>P(A(k),edge(k),1.09)),ks.map(k=>P(A(k),edge(k)+.05,1.13)),in_(.6,.62,.8)];
  skin(S,cap,(p,i,k)=>[U(k),V('snow',[.98,.8,.3][i])]);
  skin(S,[in_(.5,.79,.8),in_(.84,.4)],(p,i,k)=>[U(k),V('snow',[.98,.35,.05][i])],tip);
  skin(N,[ks.map(k=>P(A(k),edge(k)-.03,1.035)),cap[0]],()=>[60/1024,V('rock',.985)]); }
const peaks=(N,S,list,seed)=>list.forEach(([x,y,h,R],i)=>peak(N,S,{at:[x,y,0],h,R,seed:seed+i*5,line:.6-(h>100?0:.02),snow:i<5}));
piece('IcePeak1',(W,N,L,S)=>peaks(N,S,[[0,0,150,66],[-46,6,108,56],[47,4,122,58],[-80,-2,76,46],[78,-3,86,48],[-23,22,96,44],[26,20,100,46],[-64,16,62,34],[66,14,66,36],[6,-18,80,40]],40));
piece('IcePeak2',(W,N,L,S)=>peaks(N,S,[[0,0,110,56],[-36,4,78,44],[38,5,92,46],[-62,-2,54,34],[60,-3,62,36],[-18,30,70,36],[20,28,74,38],[4,-33,58,32]],70));

// ---------- 3. wrecks: old wooden sailing ship, lofted from strakes, tilted and half sunk.
// Built in ship space (x beam, y length, bow +y, z up, deck at z=0), then X() tilts/turns it so the bow faces -y.
function ship(W,{len=60,B=15,D=9,roll=-16,pitch=8,dz=2.5,s0=0,N=34,J=11,seed=1,hole,gap,cabin=true,masts,sprit=12,ragged=false,ribsAt=[-14,8],hullBands,skel,lap=.42,ribStep=4.6,roll2=0,tears=2}){
  const q=rng(seed), DEG=Math.PI/180, cr=Math.cos(roll*DEG), sr=Math.sin(roll*DEG), cp=Math.cos(pitch*DEG), sp=Math.sin(pitch*DEG);
  const XD=p=>{ const y=p[1]*cp-p[2]*sp, z=p[1]*sp+p[2]*cp, x2=p[0]*cr+z*sr, z2=-p[0]*sr+z*cr; return [-x2,-y,z2]; };
  const X=p=>{ const d=XD(p); return [d[0],d[1],d[2]+dz]; };
  // lofted from station profiles: half beam tapers to a point at the bow and to a narrow transom, the sheer rises at both ends,
  // each station has upright topsides with a little tumblehome, a round bilge, and turns to a V toward the bow; the stem rakes forward
  const hb=s=>B/2*(s<.42?1-.42*Math.pow((.42-s)/.42,1.8):Math.pow(Math.max(0,1-Math.pow((s-.42)/.58,1.9)),.62));
  const gz=s=>1.4+4.2*Math.pow(s,3.2)+2.6*Math.pow(1-s,2.6), dep=s=>D*(1-.18*Math.pow(Math.max(0,(.3-s)/.3),2)-.5*Math.pow(Math.max(0,(s-.55)/.45),2.4));
  const ex=s=>.5+1.1*Math.pow(Math.max(0,(s-.55)/.45),1.4)+.35*Math.pow(Math.max(0,(.22-s)/.22),2), phi=j=>cl(j/J,0,1)*Math.PI/2;
  const xs=(s,j)=>j>=J?0:hb(s)*Math.pow(Math.max(0,Math.cos(phi(j))),ex(s))*(1-.07*Math.pow(Math.max(0,1-j/J*3.5),2)), zs=(s,j)=>gz(s)-(gz(s)+dep(s))*Math.pow(Math.sin(phi(j)),1.15), Y=s=>(s-.5)*len;
  const rake=(s,j)=>-len*.085*Math.pow(cl(j/J,0,1),1.6)*Math.pow(Math.max(0,(s-.7)/.3),2);
  const sts=[]; for(let i=0;i<N;i++){ const s=i/(N-1); if(s>=s0-1e-6) sts.push(s); }
  const NS=sts.length, bandSet=hullBands||['dark','brown','dark','brown','tan','dark'];
  // --- hull shell: one open strip per strake and side, two-sided
  const v=[],f=[],uv=[], idx=(i,sg,j)=>(i*2+(sg>0?1:0))*(J+1)+j;
  // clinker planking: every other strake edge stands proud, so each plank is a bevelled board
  const outN=(s,j,sg)=>{ const a=Math.max(0,j-1),b=Math.min(J,j+1), tx=sg*(xs(s,b)-xs(s,a)), tz=zs(s,b)-zs(s,a), l=Math.hypot(tx,tz)||1; return [-sg*tz/l,sg*tx/l]; };
  for(let i=0;i<NS;i++) for(const sg of [-1,1]) for(let j=0;j<=J;j++){ const s=sts[i], nn=outN(s,j,sg), o=(j%2===0&&j<J?lap:0); v.push(X([sg*xs(s,j)+nn[0]*o,Y(s)+rake(s,j),zs(s,j)+nn[1]*o])); }
  const noise=[...Array(NS*(J+1)*2)].map(()=>(q()-.5)*.55), rag=[...Array(2*(J+1))].map(()=>ragged?Math.floor(q()*3):0);
  // torn top edge: a few jagged dips where the upper strakes have broken away
  const notches=[]; for(const sg of [-1,1]) for(let k=0;k<tears;k++) notches.push([sg,3+q()*(NS-8),2.2+q()*3.5,1.4+q()*2]);
  const torn=(i,j,sg)=>notches.some(([g,c,w,d])=>g===sg&&j<d*(1-Math.abs(i+.5-c)/w)+((i*5)%3)*.35-.35);
  const hs=hole?(hole.s-s0)/(1-s0)*(NS-1):0, missing=(i,j,sg)=>{ if(torn(i,j,sg)) return true; if(skel&&sts[i]>=skel[0]&&sts[i]<=skel[1]&&j<skel[2]-((i*7+j*3)%3===0?1:0)) return true; if(ragged&&i<rag[(sg>0?1:0)*(J+1)+j]) return true; if(!hole||sg!==hole.side) return false;
    const a=(i+.5-hs)/hole.ri, b=(j+.5-hole.j)/hole.rj; return a*a+b*b<1+noise[(i*(J+1)+j)*2%noise.length]; };
  // each strake keeps its colour for a long run, butt joints staggered strake to strake
  const secOff={}, off=(i,sg,j)=>{ const k=Math.floor((i+(j*5)%7+(sg>0?3:0))/9)+'_'+sg+'_'+j; return secOff[k]??(secOff[k]=[q()<.8?bandSet[(j+(sg>0?1:0))%bandSet.length]:bandSet[Math.floor(q()*bandSet.length)],q()]); };
  for(let i=0;i+1<NS;i++) for(const sg of [-1,1]) for(let j=0;j<J;j++){ if(missing(i,j,sg)) continue; const [band,u0]=off(i,sg,j), U=y=>u0+y*92/1024, y0=Y(sts[i]), y1=Y(sts[i+1]);
    f.push([idx(i,sg,j),idx(i,sg,j+1),idx(i+1,sg,j+1),idx(i+1,sg,j)]); uv.push([[U(y0),V(band,.04)],[U(y0),V(band,.96)],[U(y1),V(band,.96)],[U(y1),V(band,.04)]]); }
  // transom closing the stern
  if(s0<=0&&NS>1) for(let j=0;j<J;j++){ const band=bandSet[(j*2)%bandSet.length], u0=q(); f.push([idx(0,-1,j),idx(0,1,j),idx(0,1,j+1),idx(0,-1,j+1)]); uv.push([[u0,V(band,.04)],[u0+.15,V(band,.04)],[u0+.15,V(band,.96)],[u0,V(band,.96)]]); }
  W.open(v,f,uv);
  // keel along the bottom, rising into the raked stem at the bow; sternpost at a whole stern
  { const kp=[]; for(let i=0;i<NS;i+=2) kp.push(X([0,Y(sts[i])+rake(sts[i],J),zs(sts[i],J)-.25])); for(let j=J-1;j>=0;j-=2) kp.push(X([0,Y(1)+rake(1,j)+.35,zs(1,j)])); kp.push(X([0,Y(1)+.7,gz(1)+1.1]));
    tube(W,{path:kp,r:t=>.62-.2*t,sides:6,band:'dark',around:2,pong:true,seed:seed+70,dens:60,caps:'saw2'});
    if(s0<=0) tube(W,{path:[X([0,Y(0)-.25,-dep(0)-.3]),X([0,Y(0)-.3,0]),X([0,Y(0)-.25,gz(0)+.7])],r:.5,sides:6,band:'dark',around:2,pong:true,seed:seed+71,caps:'saw1'}); }
  // gunwale rails in runs where the planking is whole
  for(const sg of [-1,1]){ let run=[]; const flush=()=>{ if(run.length>=3) tube(W,{path:run,r:.3,sides:5,band:'dark',around:2,pong:true,seed:sg+5}); run=[]; };
    for(let i=0;i<NS;i++){ if(missing(i,0,sg)||(i+1<NS&&missing(i,0,sg))) flush(); else run.push(X([sg*(xs(sts[i],0)+.05),Y(sts[i]),zs(sts[i],0)+.18])); } flush(); }
  // ribs seen through the hole and the open deck, plus bare ones past a broken end
  const rib=(y,jTop,sgTop)=>{ const s=y/len+.5, p=[]; for(let j=jTop[1];j<=J;j++) p.push(X([xs(s,j)*.95,y,zs(s,j)+.12])); for(let j=J-1;j>=jTop[0];j--) p.push(X([-xs(s,j)*.95,y,zs(s,j)+.12]));
    if(p.length>3) tube(W,{path:p,r:.5,sides:6,band:'tan',around:2,pong:true,seed:Math.floor(y*7+9),dens:60}); };
  for(let y=Math.ceil(Math.max(ribsAt[0],Y(sts[0]))/ribStep)*ribStep;y<=ribsAt[1];y+=ribStep){ const s=y/len+.5; rib(y,[1+Math.floor(q()*3),(hole&&y>Y(sts[Math.round(hs)])-6&&y<Y(sts[Math.round(hs)])+6)?0:0+Math.floor(q()*3)]); }
  // bare curved ribs: where the planking is gone they stand up past the gunwale, some snapped short
  if(skel) for(let y=Y(skel[0])+1.5;y<=Y(skel[1])-.5;y+=4.3){ const s=y/len+.5, p=[], ex=[1.2+q()*3.4,1.2+q()*3.4], w=1.02;
    p.push(X([-(xs(s,0)*w+.15),y,zs(s,0)+ex[0]]),X([-(xs(s,0)*w+.15),y,zs(s,0)+ex[0]*.5])); for(let j=0;j<=J;j++) p.push(X([-xs(s,j)*w,y,zs(s,j)+.05])); for(let j=J-1;j>=0;j--) p.push(X([xs(s,j)*w,y,zs(s,j)+.05])); p.push(X([xs(s,0)*w+.15,y,zs(s,0)+ex[1]*.5]),X([xs(s,0)*w+.15,y,zs(s,0)+ex[1]]));
    tube(W,{path:p,r:t=>.55-.12*Math.abs(t-.5),sides:6,band:q()<.5?'tan':'brown',around:3,pong:true,seed:Math.floor(y*5+3),dens:60,caps:'saw0'}); }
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
  if(sprit) tube(W,{path:[X([0,Y(1)-3,gz(1)-.6]),X([0,Y(1)+sprit*.5,gz(1)+2.6]),X([0,Y(1)+sprit,gz(1)+5.6])],r:t=>.75-.4*t,sides:7,band:'bark',around:3,pong:true,seed:9});
  // --- masts, yards, torn sails, rigging
  const rope=(a,b,drop=.6,r=.11)=>{ const m=[(a[0]+b[0])/2,(a[1]+b[1])/2,(a[2]+b[2])/2-drop]; tube(W,{path:[X(a),X([a[0]*.66+b[0]*.34,a[1]*.66+b[1]*.34,a[2]*.66+b[2]*.34-drop*.8]),X(m),X([a[0]*.34+b[0]*.66,a[1]*.34+b[1]*.66,a[2]*.34+b[2]*.66-drop*.8]),X(b)],r,sides:4,band:'rope',around:1,dens:100,seed:Math.floor(a[2]*3+b[0])}); };
  // old cloth: cream sails are sewn from cross panels (each one whole 'white' row, so its brown edge lines make the seams), the others are striped; torn foot, brown hem, one patch
  const sail=(mx,my,z,half,drop,band,tear)=>{ for(let i=0;i<48;i++) q(); // keeps the rest of the ship as it was
    const r=rng(Math.round(seed*100+z*7)), nc=12, nr=3, cream=band==='white', hem=[.03,V('white',.012)], cut=[...Array(nc+1)].map((_,i)=>.04+r()*.05+.05*Math.sin(i/nc*Math.PI));
    for(const c of [2+Math.floor(r()*3),7+Math.floor(r()*3)]){ cut[c]=(.3+r()*.35)*(.5+tear); cut[c+1]+=.1*r(); }
    const at=(t,s,o=0)=>X([mx-half*.9+half*1.8*t+.25*Math.sin(s*3+t*5),my+1.3+1.7*Math.sin(Math.PI*t)*Math.sin(Math.PI*(.18+.62*s))+o,z-.35-drop*s]), vv=[],ff=[],uu=[];
    const Q=(p,u)=>{ const o=vv.length; vv.push(...p); ff.push(p.map((_,i)=>o+i)); uu.push(u); };
    for(let i=0;i<nc;i++) for(let j=0;j<nr;j++){ const a=1-cut[i], b=1-cut[i+1], s0=j/nr, s1=(j+1)/nr; if(a<=s0&&b<=s0) continue; const w=[[i,s0],[i,Math.max(s0,Math.min(s1,a))],[i+1,Math.max(s0,Math.min(s1,b))],[i+1,s0]];
      Q(w.map(([k,s])=>at(k/nc,s)),w.map(([k,s])=>cream?[.05+k*.03,V(band,cl((s-s0)*nr,0,1))]:[k/nc*9/16,V(band,.02+.86*s)])); }
    // hem: sits outside the cloth, so the two never share a plane
    for(let i=0;i<nc;i++) Q([[i,0],[i,.4],[i+1,.4],[i+1,0]].map(([k,d])=>at(k/nc,1-cut[k]+d/drop)),Array(4).fill(hem));
    for(const [t,d] of [[0,-.4],[1,.4]]) for(let j=0;j<nr;j++){ const e=(1-cut[t*nc]+.4/drop); Q([[0,j],[d,j],[d,j+1],[0,j+1]].map(([x,k])=>at(t+x/(half*1.8),e*k/nr)),Array(4).fill(hem)); }
    // patch, a little off the cloth on both sides
    const pt=.3+r()*.3, ps=.2+r()*.1, pw=2.3/(half*1.8), ph=2.1/drop, pb='red'; if(cream) for(const o of [-.16,.16]) Q([[0,0],[.08,1],[1.08,.95],[1,-.05]].map(([x,y])=>at(pt+x*pw,ps+y*ph,o)),[[.1,V(pb,0)],[.1,V(pb,1)],[.14,V(pb,1)],[.14,V(pb,0)]]);
    W.open(vv,ff,uu); };
  const yard=(mx,my,z,half,tilt=0,r=.38)=>{ const c=Math.cos(tilt), s=Math.sin(tilt); tube(W,{path:[X([mx-half*c,my+.9,z-half*s]),X([mx,my+.9,z]),X([mx+half*c,my+.9,z+half*s])],r:t=>r*(1.15-.5*Math.abs(t-.5)*2*.0)*(1-.3*Math.abs(t-.5)*2),sides:6,band:'bark',around:2,pong:true,seed:Math.floor(z*3+mx)}); };
  for(const m of masts){ const [my,top,r0,snap]=[m.y,m.top,m.r??1.3,m.snap];
    tube(W,{path:[X([0,my,-D]),X([0,my,(top-D)*.35-D*.3]),X([0,my,(top-D)*.65-D*.3]),X([0,my,top])],r:t=>r0*(1-.62*t),sides:8,band:'bark',around:4,pong:true,jitter:.08,seed:Math.floor(my+50),dens:70});
    // snapped top: a ring of tapering splinters of uneven height, like a broken branch
    if(snap) for(let k=0;k<6;k++){ const a=k/6*TAU+.5, h=(k%2?.9:2)+q()*2.4, rr=r0*.38*.62; tube(W,{path:[X([Math.cos(a)*rr,my+Math.sin(a)*rr,top-.6]),X([Math.cos(a)*rr*1.05,my+Math.sin(a)*rr*1.05,top+h*.5]),X([Math.cos(a)*rr*1.2,my+Math.sin(a)*rr*1.2,top+h])],r:t=>r0*.24*(1-.92*t),sides:4,band:'bark',around:1,seed:k+my,dens:70}); }
    if(snap) tube(W,{path:[X([.3,my+.2,top-.5]),X([3.2,my+2.6,top-4.6]),X([6.4,my+5.6,gz(Math.min(1,(my+5.6)/len+.5))+3.4])],r:t=>r0*(.62-.12*t),sides:7,band:'bark',around:2,pong:true,caps:'saw1',seed:Math.floor(my+8),dens:70});
    for(const y of m.yards??[]){ yard(0,my,y[0],y[1],y[2]??0); if(y[3]) sail(0,my,y[0],y[1],y[3],y[4]??'white',y[5]??.5);
      if(y[6]) for(let k=0;k<y[6];k++){ const x=(q()*2-1)*y[1]*.8, l=2.5+q()*5, w=.6+q()*.5, z=y[0]-.3; W.open([X([x-w,my+1.2,z]),X([x+w,my+1.2,z]),X([x+(q()-.5)*.8,my+1.6,z-l])],[[0,1,2]],[[[.1,V('white',.05)],[.14,V('white',.05)],[.12,V('white',.95)]]]); } }
    for(const [z,side,off] of m.shrouds??[]) for(const sgn of [-1,1]) for(const dy of [-2.8,0,2.8]){ const yy=my+dy*1.2, s=yy/len+.5; if(s<s0||s>1) continue; if(hole&&sgn===hole.side&&Math.abs(s-hole.s)<.12) continue; rope([sgn*.5,my,z],[sgn*(hb(s)-.3),yy+dy*.5,gz(s)],.5); }
    if(m.nest){ const z=m.nest, R=2.6; for(let k=0;k<10;k++){ const a=k/10*TAU+.3, ca=Math.cos(a), sa=Math.sin(a); slat(W,X([ca*R,my+sa*R,z]),X([ca*R,my+sa*R,z+2.1]),1.6,{th:.3,band:pick(q,['brown','dark','tan']),seed:k+90,up:XD([ca,sa,0])}); }
      tube(W,{path:[...Array(13).keys()].map(k=>{ const a=k/12*TAU; return X([Math.cos(a)*(R+.1),my+Math.sin(a)*(R+.1),z+2.2]); }),r:.2,sides:4,band:'dark',around:1,seed:4});
      for(const y of [-1.5,0,1.5]) slat(W,X([-Math.sqrt(R*R-y*y)+.2,my+y,z+.05]),X([Math.sqrt(R*R-y*y)-.2,my+y,z+.05]),1.6,{th:.35,band:'tan',seed:Math.floor(y*9)+7,up:XD([0,0,1])}); } }
  return {X,XD,hb,gz,Y,rope}; }
piece('Wreck1',(W,N)=>ship(W,{len:60,B:15,D:9,roll:-16,pitch:8,dz:4.2,seed:5,N:30,J:11,hole:{side:1,s:.46,j:4.4,ri:3.4,rj:3.5},gap:[-6,3.5,-2.2],cabin:true,sprit:12,ribsAt:[-16,10],
  masts:[{y:3,top:50,r:1.4,nest:31,yards:[[24,12.5,0,11,'white',.5,3],[39,8.5,.05,8,'cloth',.6,3]],shrouds:[[22],[33]]},{y:17,top:42,r:1.2,yards:[[20,10.5,-.04,10,'cloth',.55,2],[32,7,.1,0,'white',0,4]],shrouds:[[18]]},{y:-12,top:23,r:1.15,snap:true,yards:[[16,8.5,.55,0,'white',0,4]],shrouds:[[14]]}]}),
  {solids:[{at:[0,-16,-6],size:[11,26,8],rot:0},{at:[0,20,-6],size:[9,22,9]}]});
piece('Wreck2',(W,N)=>ship(W,{len:72,B:18,D:11,roll:-10,pitch:24,dz:6,s0:.45,seed:9,N:38,J:12,ragged:true,cabin:false,sprit:10,ribsAt:[-4,10],
  masts:[{y:19,top:26,r:1.3,yards:[[13,11,.06,8,'cloth',.6,3],[21,7.5,-.08,5,'white',.7,2]],shrouds:[[12]]},{y:6,top:11,r:1.4,snap:true}]}),
  {solids:[{at:[0,-4,-6],size:[13,24,8]}]});
// third wreck: a ribcage wreck, stern half planked, bow half torn down to bare curved ribs, tipped stern-up, one snapped mast and no sails
piece('Wreck3',(W,N)=>ship(W,{len:58,B:15,D:8.5,roll:14,pitch:-7,dz:7.6,seed:14,N:28,J:10,cabin:false,sprit:0,ribsAt:[-20,-6],gap:[-3,16,-3.2],skel:[.52,.97,5],
  masts:[{y:-4,top:30,r:1.5,snap:true,yards:[[19,10,.18]],shrouds:[[17]]},{y:-19,top:14,r:1.25,snap:true}]}),
  {solids:[{at:[0,-12,-6],size:[11,22,8],rot:0}]});

// ---------- 10. water-ski ramp on posts, two barrel floats, painted wave
piece('Ramp',(W,N,L,S)=>{ const q=rng(4), y0=-10, y1=10, z0=-.4, z1=7, ang=Math.atan2(z1-z0,y1-y0), ca=Math.cos(ang), sa=Math.sin(ang), n=[0,-sa,ca], zs=y=>z0+(y-y0)*(z1-z0)/(y1-y0);
  const on=(x,y,o=0)=>[x,y-sa*o,zs(y)+ca*o];
  // surface boards, joints staggered
  for(let i=0;i<6;i++){ const x=-5+i*2, cut=-1+((i*37)%7)-3, bands=['tan','brown','tan','brown','tan','brown'];
    slat(W,on(x,y0-.4),on(x,cut),1.94,{th:.5,band:bands[i],seed:i+1,up:n}); slat(W,on(x,cut),on(x,y1+.3),1.94,{th:.5,band:bands[(i+3)%6],seed:i+9,up:n,end:'saw'+i%3}); }
  // side skirts and lip beam
  for(const sg of [-1,1]) slat(W,[sg*6.05,y0-.4,z0-.9],[sg*6.05,y1+.3,z1-.9],1.7,{th:.4,band:'dark',seed:sg+3,up:[sg,0,0]});
  slat(W,[-6.2,y1+.45,z1-1.6],[6.2,y1+.45,z1-1.6],1.9,{th:.5,band:'dark',seed:7,up:[0,1,0]});
  // posts under the slope, braces
  for(const y of [-6.5,-1.5,3.5,8.6]) for(const sg of [-1,1]) tube(W,{path:[[sg*5,y,-3.4],[sg*5,y,zs(y)-.9]],r:.6,sides:7,band:'bark',around:3,pong:true,caps:'log0',seed:Math.floor(y*3+sg+20),dens:70});
  for(const [ya,yb] of [[-6.5,-1.5],[3.5,8.6]]) for(const sg of [-1,1]) slat(W,[sg*5.65,ya,-2.4+(zs(ya)>2?2:0)],[sg*5.65,yb,zs(yb)-2.4],.9,{th:.3,band:'dark',seed:ya+sg,up:[sg,0,0]});
  slat(W,[-5,3.5,zs(3.5)-2.2],[5,3.5,zs(3.5)-2.2],1,{th:.4,band:'dark',seed:5,up:[0,-1,0]});
  // barrel floats lying along y
  // the floats sit under the middle of the slope, where their tops stay well below the riding surface
  for(const sg of [-1,1]){ const x=sg*3; tube(W,{path:[[x,-4,-.2],[x,-1,-.2],[x,2,-.2]],r:t=>1.1+.26*Math.sin(Math.PI*t),sides:10,band:'brown',around:5,pong:true,caps:'log'+(sg>0?1:2),seed:6+sg,dens:70});
    for(const y of [-3.2,1.2]) tube(W,{path:[...Array(11).keys()].map(k=>{const a=k/10*TAU; return [x+Math.cos(a)*1.3,y,-.2+Math.sin(a)*1.3];}),r:.1,sides:4,band:'rope',around:1,dens:100,seed:3});
    slat(W,[sg*3,-1.5,-.2],[sg*5,-1.5,-.2],.9,{th:.5,band:'dark',seed:sg+14,up:[0,0,1]}); }
  // wave sign set into the slope: a painted water panel (sea sheet, foam at the low edge) in a dark wood frame.
  // riders cross it: nothing here stands more than .12 above the solid's top
  const PX0=-4.4, PX1=4.4, PY0=-6, PY1=2.6;
  S.open([on(PX0,PY0,.06),on(PX1,PY0,.06),on(PX1,PY1,.06),on(PX0,PY1,.06)],[[0,1,2,3]],[[[0,V('falls',.97)],[.55,V('falls',.97)],[.55,V('falls',.03)],[0,V('falls',.03)]]]);
  for(const [a,b] of [[[PX0-.35,PY0-.35],[PX1+.35,PY0-.35]],[[PX0-.35,PY1+.35],[PX1+.35,PY1+.35]]]) slat(W,on(a[0],a[1],.085),on(b[0],b[1],.085),.7,{th:.34,band:'dark',seed:Math.round(a[1]*5+30),up:n,end:'saw1'});
  for(const x of [PX0-.35,PX1+.35]) slat(W,on(x,PY0,.085),on(x,PY1,.085),.7,{th:.34,band:'dark',seed:Math.round(x*5+40),up:n,end:'saw2'});
  // chunky white crests modelled on the panel, each curling over at its left end like a breaking wave
  const crest=(pts,wf,hgt)=>{ const m=pts.length, v=[], f=[], uv=[], u0=q();
    for(let i=0;i<m;i++){ const d=norm(sub(on(...pts[Math.min(m-1,i+1)]),on(...pts[Math.max(0,i-1)]))), sd=norm(cross(d,n)), w=wf(i/(m-1))/2, c=on(...pts[i]);
      for(const [s,o] of [[-1,hgt],[1,hgt],[1,.07],[-1,.07]]) v.push(add(add(c,mul(sd,s*w)),mul(n,o))); }
    const U=i=>u0+i*.05, Vv=t=>V('white',t);
    for(let i=0;i+1<m;i++) for(let k=0;k<4;k++){ const a=i*4+k, b=i*4+(k+1)%4; f.push([a,b,b+4,a+4]); const va=[.1,.9,.9,.1][k], vb=[.9,.9,.1,.1][k]; uv.push([[U(i),Vv(va)],[U(i),Vv(vb)],[U(i+1),Vv(vb)],[U(i+1),Vv(va)]]); }
    f.push([3,2,1,0],[(m-1)*4,(m-1)*4+1,(m-1)*4+2,(m-1)*4+3]); uv.push([0,1,2,3].map(k=>[u0,Vv(.5)]),[0,1,2,3].map(k=>[u0,Vv(.5)])); W.solid(v,f,uv); };
  for(const [yc,amp,wd,cr] of [[-4.2,.55,1.05,.95],[-1.3,.6,1.2,1.05],[1.3,.4,.85,.7]]){ const pts=[];
    for(let k=0;k<5;k++){ const a=Math.PI*(1.6-k*.32), r=cr*(.45+.55*k/4); pts.push([PX0+.9+cr+Math.cos(a)*r,yc+cr*.2+Math.sin(a)*r]); }
    for(let k=1;k<=10;k++){ const t=k/10, x=PX0+.9+cr*1.7+(PX1-.5-(PX0+.9+cr*1.7))*t; pts.push([x,yc+amp*Math.sin(t*TAU*.9+1)+t*.4]); }
    crest(pts,t=>wd*(.35+.65*Math.pow(Math.sin(Math.PI*Math.min(1,t*1.25)),.6)),.115); } },
  {solids:[{a:[0,-10,-.4],b:[0,10,7],w:12,th:1}]});

// ---------- 11. rowboat: closed hull (outer planking, inner lining, capped gunwale, transom), floor, thwarts, oarlocks, oars out over the side
piece('Rowboat',(W,N,L,S)=>{ const NS=13, J=4, len=12, B=2.5, T=.22;
  const b=s=>B*(s<.5?Math.pow(Math.sin(s*Math.PI),.7):1-.4*Math.pow((s-.5)/.5,2)), gz=s=>1.3+.55*Math.pow(1-s,2.2)+.1*s, dp=s=>.95-.2*s, Y=s=>-len/2+s*len;
  const xs=(s,j)=>b(s)*Math.sqrt(Math.max(0,1-Math.pow(j/J,2.4))), zs=(s,j)=>gz(s)-(gz(s)+dp(s))*Math.pow(j/J,.95);
  const v=[],f=[],uv=[], oid=(i,sg,j)=>(i*2+(sg>0?1:0))*(J+1)+j, IN=NS*2*(J+1), iid=(i,sg,j)=>IN+oid(i,sg,j);
  const nrm=(s,j,sg)=>{ const a=Math.max(0,j-1),c=Math.min(J,j+1), tx=sg*(xs(s,c)-xs(s,a)), tz=zs(s,c)-zs(s,a), l=Math.hypot(tx,tz)||1; return [-sg*tz/l,sg*tx/l]; };
  for(let i=0;i<NS;i++) for(const sg of [-1,1]) for(let j=0;j<=J;j++){ const s=i/(NS-1); v.push([sg*xs(s,j),Y(s),zs(s,j)]); }
  for(let i=0;i<NS;i++) for(const sg of [-1,1]) for(let j=0;j<=J;j++){ const s=i/(NS-1), g=Math.min(1,i/2), k=j/J, y=i===NS-1?Y(s)-T:Y(s);
    v.push([sg*Math.max(0,xs(s,j)-T*(1-k)*g),y,zs(s,j)+(k>0?T*Math.pow(k,.5)*g:0)]); }
  const sub3=(a,b)=>[a[0]-b[0],a[1]-b[1],a[2]-b[2]], crs=(a,b)=>[a[1]*b[2]-a[2]*b[1],a[2]*b[0]-a[0]*b[2],a[0]*b[1]-a[1]*b[0]];
  const F=(q,u,want)=>{ const n=crs(sub3(v[q[1]],v[q[0]]),sub3(v[q[2]],v[q[0]])); if(n[0]*want[0]+n[1]*want[1]+n[2]*want[2]<0){ q=q.slice().reverse(); u=u.slice().reverse(); } f.push(q); uv.push(u); };
  const bands=['tan','brown','tan','brown'];
  for(let i=0;i+1<NS;i++) for(const sg of [-1,1]) for(let j=0;j<J;j++){ const s0=i/(NS-1), s1=(i+1)/(NS-1), band=bands[(j+(i>5?1:0))%4], u0=(j*.37+(i>5?.4:0)), U=y=>u0+y*92/1024, nn=nrm((s0+s1)/2,j,sg), want=[nn[0],0,nn[1]];
    const uu=[[U(Y(s0)),V(band,.04)],[U(Y(s0)),V(band,.96)],[U(Y(s1)),V(band,.96)],[U(Y(s1)),V(band,.04)]];
    F([oid(i,sg,j),oid(i,sg,j+1),oid(i+1,sg,j+1),oid(i+1,sg,j)],uu,want);
    F([iid(i,sg,j),iid(i,sg,j+1),iid(i+1,sg,j+1),iid(i+1,sg,j)],uu.map(([a,c])=>[a,V('tan',.5)]),[-want[0],0,-want[2]]); }
  // gunwale cap joining the outer and inner skins, stem closed at the bow
  for(let i=0;i+1<NS;i++) for(const sg of [-1,1]) F([oid(i,sg,0),iid(i,sg,0),iid(i+1,sg,0),oid(i+1,sg,0)],[[0,V('dark',.2)],[0,V('dark',.8)],[.1,V('dark',.8)],[.1,V('dark',.2)]],[0,0,1]);
  // transom: outer face, inner face and its top cap
  for(let j=0;j<J;j++){ const k=NS-1; F([oid(k,-1,j),oid(k,1,j),oid(k,1,j+1),oid(k,-1,j+1)],[[0,V('dark',.04)],[.15,V('dark',.04)],[.15,V('dark',.96)],[0,V('dark',.96)]],[0,1,0]);
    F([iid(k,-1,j),iid(k,1,j),iid(k,1,j+1),iid(k,-1,j+1)],[[0,V('tan',.04)],[.15,V('tan',.04)],[.15,V('tan',.96)],[0,V('tan',.96)]],[0,-1,0]); }
  F([oid(NS-1,-1,0),oid(NS-1,1,0),iid(NS-1,1,0),iid(NS-1,-1,0)],[[0,V('dark',.2)],[.2,V('dark',.2)],[.2,V('dark',.8)],[0,V('dark',.8)]],[0,0,1]);
  W.solid(v,f,uv);
  // stem post and gunwale rails
  for(const sg of [-1,1]) tube(W,{path:[...Array(NS).keys()].map(i=>{ const s=i/(NS-1); return [sg*(xs(s,0)+.04),Y(s),zs(s,0)+.15]; }),r:.2,sides:6,band:'dark',around:2,pong:true,seed:sg+3});
  tube(W,{path:[[0,Y(0)-.1,-.9],[0,Y(0)+.05,.6],[0,Y(0)-.1,gz(0)+.3]],r:t=>.3-.06*t,sides:6,band:'dark',around:1,seed:3});
  // frames and knees inside
  for(let i=2;i<NS-1;i+=2){ const s=i/(NS-1), p=[]; for(let j=0;j<=J;j++) p.push([-xs(s,j)*.9+.12,Y(s),zs(s,j)+T+.1]); for(let j=J-1;j>=0;j--) p.push([xs(s,j)*.9-.12,Y(s),zs(s,j)+T+.1]); tube(W,{path:p,r:.14,sides:4,band:'dark',around:1,seed:i}); }
  // floor: five boards along the boat, top at .3 so it stays above the sea inside the hull; outer edges follow the hull's inner skin
  { const zf=.3, inX=s=>{ const j=Math.pow((gz(s)-zf)/(gz(s)+dp(s)),1/.95); return Math.max(.02,b(s)*Math.sqrt(1-Math.pow(j,2.4))-.1); }, fv=[],ff=[],fu=[], bw=.92, st=[.05,.08,.12,.17,.24,.33,.45,.6,.75,.88,.985];
    for(let k=0;k<5;k++){ const xa=(k-2.5)*bw, xb=xa+bw, band=k%2?'brown':'tan', o=k*.37+.1; for(let i=0;i+1<st.length;i++){ const s0=st[i],s1=st[i+1], C=(x,s)=>cl(x,-inX(s),inX(s)), p=[[C(xa,s0),s0],[C(xb,s0),s0],[C(xb,s1),s1],[C(xa,s1),s1]];
      if(p[1][0]-p[0][0]<.01&&p[2][0]-p[3][0]<.01) continue; const m=fv.length; fv.push(...p.map(([x,s])=>[x,Y(s),zf])); ff.push([m,m+1,m+2,m+3]); fu.push(p.map(([x,s])=>[o+Y(s)*92/1024,V(band,(xb-x)/bw)])); } }
    W.open(fv,ff,fu); }
  // two thwarts (closed boards) with knees under the ends
  for(const y of [-.2,3.6]){ const s=(y+len/2)/len, w=b(s)-.2; board(W,[-w,y,.5],[w,y,.5],1.15,{th:.3,band:'tan',seed:Math.round(y*3)+40,up:[0,0,1]});
    for(const sg of [-1,1]) tube(W,{path:[[sg*(w-.35),y,-.1],[sg*(w-.35),y,.4]],r:.16,sides:5,band:'dark',around:1,seed:3,caps:'log0'}); }
  // oarlocks on the gunwale (block + ring) and two oars lying through them, blades in the water
  for(const sg of [-1,1]){ const yl=sg*.9+.6, s=(yl+len/2)/len, gx=sg*(xs(s,0)+.1), gzv=zs(s,0)+.15;
    box(W,{size:[.5,.5,.5],at:[gx,yl,gzv-.15],tile:'iron'});
    tube(W,{path:[...Array(9).keys()].map(k=>{ const a=k/8*TAU; return [gx+Math.cos(a)*.3,yl,gzv+.55+Math.sin(a)*.3]; }),r:.075,sides:5,band:'dark',around:1,seed:6});
    const P=[gx,yl,gzv+.55], Hd=[-sg*.7,yl-sg*1.9,gzv+.2], Tp=[sg*3.4,yl+sg*1.5,-.7];
    tube(W,{path:[Hd,[ (Hd[0]+P[0])/2,(Hd[1]+P[1])/2,(Hd[2]+P[2])/2 ],P,[(P[0]+Tp[0])/2,(P[1]+Tp[1])/2,(P[2]+Tp[2])/2],Tp],r:t=>.17+.04*Math.sin(Math.PI*t),sides:6,band:'bark',around:2,pong:true,caps:'log0',seed:sg+12});
    board(W,[Tp[0]-sg*.2,Tp[1]-sg*.1,Tp[2]],[Tp[0]+sg*1.3,Tp[1]+sg*.5,Tp[2]-.3],1.1,{th:.2,band:'tan',seed:sg+17,up:[0,0,1]}); } });

// ---------- 12. sea gate: two grassy rock pillars carrying timber posts, a lantern-lit crossbeam and an upswept timber lintel, rope-wrapped, with hanging floats and a lantern. Open between the pillars.
piece('Gate',(W,N,L,S)=>{ const q=rng(12), PX=29.8, ZP=35;
  for(const sg of [-1,1]){ const cx=sg*33;
    rock(N,{size:[21,18,15],at:[cx,0,-2.5],seed:31+sg,cuts:5,bevel:.5,rot:sg*.2,v0:.5,v1:1}); rock(N,{size:[19,16,14],at:[cx-sg*1.5,.5,11],seed:41+sg,cuts:6,bevel:.5,rot:-sg*.3,v0:.2,v1:.8}); rock(N,{size:[15.5,13,12.5],at:[cx-sg*3.2,-.3,23.5],seed:51+sg,cuts:5,bevel:.5,rot:sg*.25,v0:0,v1:.6});
    grassMat(N,{rx:7.6,ry:6.4,h:.8,seed:7+sg,at:[cx-sg*3.2,-.3,35.8],drop:1.9,sides:12,tufts:4}); tuft(N,{at:[cx-sg*4.5,-3,36.2],n:8,len:3,seed:4+sg,lift:.9}); tuft(N,{at:[cx-sg*1.5,2.5,36],n:6,len:2.2,seed:9+sg});
    rock(N,{size:[8,7,5],at:[cx+sg*6,-11,-2],seed:61+sg,cuts:5,bevel:.3}); rock(N,{size:[6,5.5,4],at:[cx-sg*7,-10.5,-1.8],seed:71+sg,cuts:5,bevel:.3});
    // timber post with carved cap, rope wraps and a footing of stones
    const px=sg*PX; tube(W,{path:[[px,0,ZP-1],[px,0,ZP+6],[px,0,ZP+13.5]],r:t=>2.5-.35*t,sides:10,band:'bark',around:4,pong:true,caps:'log'+(sg>0?1:2),jitter:.06,seed:20+sg,dens:70});
    box(W,{size:[6,5,1.4],at:[px,0,ZP+13.4],tile:'iron'}); box(W,{size:[5,4,1.6],at:[px,0,ZP+14.8],tile:'iron',taper:.7});
    for(const z of [ZP+2.2,ZP+9]) coil(W,{R:2.55,r:.28,turns:2,at:[px,0,z],seed:5+z,step:9});
    // curved knee braces from post to crossbeam
    for(const k of [-1,1]) tube(W,{path:[[px,k*1.6,ZP+3.2],[px-sg*3,k*1.6,ZP+6.2],[px-sg*5.8,k*1.6,ZP+9.4]],r:.62,sides:6,band:'dark',around:2,pong:true,seed:sg+k+30});
    // rope down the outside of the pillar to the rocks, with a float
    const A=[px+sg*2.2,-2.8,ZP+10], Bp=[cx+sg*9.5,-6,12]; tube(W,{path:[...Array(11).keys()].map(i=>{ const t=i/10; return [A[0]+(Bp[0]-A[0])*t,A[1]+(Bp[1]-A[1])*t,A[2]+(Bp[2]-A[2])*t-3.5*4*t*(1-t)]; }),r:.3,sides:5,band:'rope',around:1,dens:100,seed:8+sg});
    lathe(W,{profile:[[0,0],[.9,.15],[1.5,1],[1.6,1.9],[1.2,2.8],[.5,3.3],[0,3.4]],at:[cx+sg*9.5,-6,12.2],sides:10,band:'red',reps:2}); }
  // crossbeam (low), upswept lintel (high), short king posts joining them
  board(W,[-PX-4,-.2,ZP+10.6],[PX+4,-.2,ZP+10.6],3.4,{th:2.4,band:'dark',seed:3,up:[0,0,1]});
  const kas=[...Array(17).keys()].map(i=>{ const t=i/16, x=(t*2-1)*(PX+8); return [x,0,ZP+17.2+5.2*Math.pow(Math.abs(x)/(PX+8),2.4)]; });
  tube(W,{path:kas,r:t=>2.1+.35*Math.sin(Math.PI*t),sides:8,band:'dark',around:5,pong:true,caps:'log0',seed:31,dens:70});
  tube(W,{path:kas.map(p=>[p[0],p[1],p[2]+2.5]),r:1.3,sides:6,band:'tan',around:4,pong:true,caps:'log1',seed:32,dens:70});
  for(const x of [-14,0,14]) board(W,[x,0,ZP+11.6],[x,0,ZP+16.2],1.9,{th:1.4,band:'brown',seed:Math.round(x)+40,up:[0,-1,0]});
  // two floats and a big lantern hung from the crossbeam on ropes
  for(const x of [-15.5,15.5]){ for(const k of [-.7,.7]) tube(W,{path:[[x+k,-.2,ZP+9.6],[x+k*.6,-.2,ZP+7.8]],r:.16,sides:4,band:'rope',around:1,dens:100,seed:3});
    lathe(W,{profile:[[0,0],[1.4,.4],[2.2,1.6],[2.4,3],[2,4.4],[1.2,5.4],[.5,5.8],[0,5.9]],at:[x,-.2,ZP+2],sides:14,band:'red',reps:2});
    lathe(W,{profile:[[2.26,2.2],[2.5,2.7],[2.5,3.5],[2.28,4]],at:[x,-.2,ZP+2],sides:14,band:'white',reps:2}); }
  for(const k of [-.9,.9]) tube(W,{path:[[k,-.2,ZP+9.6],[k*.5,-.2,ZP+8.2]],r:.18,sides:4,band:'rope',around:1,dens:100,seed:5});
  lantern(W,L,{at:[0,-.2,ZP+1.6],s:4.3});
  // swag of small lanterns across the front of the crossbeam
  const A2=[-PX,-3.2,ZP+8], B2=[PX,-3.2,ZP+8], zr=t=>ZP+8-5*4*t*(1-t);
  tube(W,{path:[...Array(17).keys()].map(k=>{ const t=k/16; return [A2[0]+(B2[0]-A2[0])*t,A2[1],zr(t)]; }),r:.26,sides:5,band:'rope',around:1,dens:100,seed:6});
  for(const k of [3,5,6,10,11,13]){ const t=k/16, x=A2[0]+(B2[0]-A2[0])*t; if(Math.abs(x)<5) continue; tube(W,{path:[[x,-3.2,zr(t)],[x,-3.2,zr(t)-1]],r:.12,sides:4,band:'rope',around:1,dens:100,seed:k}); lantern(W,L,{at:[x,-3.2,zr(t)-1-2.2*1.4-.3],s:1.4}); } },
  {solids:[{at:[-33,0,-3],size:[19,16,39]},{at:[33,0,-3],size:[19,16,39]}]});

// rock arch: stepped corbel arch of cliff blocks with a grassy top, open underneath
piece('SeaArch',(W,N,L,S)=>{ const R=(s,at,seed,rot=0,cuts=6,v0=.2,v1=.9)=>rock(N,{size:s,at,seed,rot,cuts,bevel:.5,v0,v1});
  for(const sg of [-1,1]){ R([14,12,20],[sg*18.5,0,-3],60+sg,sg*.2,5,.5,1); R([12,11,14],[sg*17.2,.4,15.5],70+sg,-sg*.3,6,.2,.8); R([11.5,11,8.5],[sg*13.4,.2,25.2],80+sg,sg*.2,5); R([11,10,8.5],[sg*8.3,0,30.5],90+sg,-sg*.25,5); }
  R([12,11,7],[0,0,36.2],100,.3,6,0,.6); R([8,8,5],[0,-6.5,-2.5],105,.6,5,.5,1); R([6,6,4],[-22,-8,-2],106,.2,5,.5,1); R([5,5,3.5],[24,-7,-2],107,.4,5,.5,1);
  grassMat(N,{rx:7.6,ry:6.4,h:.8,seed:7,at:[0,0,43],drop:1.9,sides:12,tufts:4}); tuft(N,{at:[-2.5,1,43.4],n:8,len:3,seed:4,lift:.9}); tuft(N,{at:[3,-1.5,43.3],n:6,len:2.4,seed:9}); },
  {solids:[{at:[-18.5,0,-3],size:[14,12,18]},{at:[18.5,0,-3],size:[14,12,18]}]});
