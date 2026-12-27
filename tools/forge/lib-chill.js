// Hangout furniture for the lookout deck: fire pit, benches, porch swing, hammock, spyglass, festoon lights.
import {rng,add,sub,mul,norm,cross,tube,rock,plank,coil,uvBand,uvTile} from './forge.js';
import {bb,beam,pole,rope,rev} from './lib-hub.js';
import {piece} from './pieces.js';

const TAU=Math.PI*2, K=92/1024, WARM=[1,.72,.4], len3=a=>Math.hypot(a[0],a[1],a[2]), mix=(a,b,t)=>add(a,mul(sub(b,a),t));

// chamfered board along a path, straight or curved. w across, t thick, `up` = direction (or function of the point) the broad face looks to.
// bevel pinches the two ends, 0 leaves them square.
function sweep(M,{path,w,t,band='tan',up=[0,0,1],c=.09,bevel=.1,end='saw0',seed=1}){
  const u0=rng(seed*31+7)(), n=path.length, U=typeof up==='function'?up:()=>up, dir=i=>norm(sub(path[Math.min(n-1,i+1)],path[Math.max(0,i-1)])), rows=[];
  const ring=(p,y,upv,q)=>{ const x=norm(cross(y,upv)), z=cross(x,y), h=w/2-q, k=t/2-q, d=Math.min(c,k*.7);
    return [[-h,k-d],[-h+d,k],[h-d,k],[h,k-d],[h,-k+d],[h-d,-k],[-h+d,-k],[-h,-k+d]].map(([a,b])=>add(p,add(mul(x,a),mul(z,b)))); };
  path.forEach((p,i)=>{ const y=dir(i), v=U(p); if(i===0&&bevel){ rows.push([ring(p,y,v,bevel*.8),p]); p=add(p,mul(y,bevel)); } if(i===n-1&&bevel){ const q=add(p,mul(y,-bevel)); rows.push([ring(q,y,v,0),q],[ring(p,y,v,bevel*.8),p]); return; } rows.push([ring(p,y,v,0),p]); });
  const v=rows.flatMap(r=>r[0]), f=[], uv=[], S=[[0,.1],[.1,.9],[.9,1],[.62,.38],[1,.9],[.9,.1],[.1,0],[.38,.62]]; let l=0;
  for(let i=0;i+1<rows.length;i++){ const l2=l+len3(sub(rows[i+1][1],rows[i][1])), a=u0+l*K, b=u0+l2*K; l=l2;
    for(let k=0;k<8;k++){ const o=i*8+k, p=i*8+(k+1)%8; f.push([o,p,p+8,o+8]); uv.push([[a,uvBand(band,S[k][0])],[a,uvBand(band,S[k][1])],[b,uvBand(band,S[k][1])],[b,uvBand(band,S[k][0])]]); } }
  const E=[[-.9,.6],[-.7,.8],[.7,.8],[.9,.6],[.9,-.6],[.7,-.8],[-.7,-.8],[-.9,-.6]].map(([a,b])=>uvTile(end,a,b)), ks=[...Array(8).keys()], o=(rows.length-1)*8;
  f.push(ks.slice().reverse(),ks.map(k=>o+k)); uv.push(E.slice().reverse(),E);
  return M.solid(v,f,uv); }
const bar=(M,a,b,w,t,o={})=>sweep(M,{path:[a,b],w,t,...o});
// closed sheet of cloth: P(s,q) with s,q in 0..1 gives the middle surface, th its thickness. Stripes run across s; `stripes` red and white bands in all.
function sheet(M,{P,nu,nv,th=.1,stripes=8,band='cloth',v=[.1,.82]}){ const p=[],f=[],uv=[], W=nv+1, N=(nu+1)*W, id=(k,i,j)=>k*N+i*W+j, e=1e-3;
  for(const k of [1,-1]) for(let i=0;i<=nu;i++) for(let j=0;j<=nv;j++){ const s=i/nu,q=j/nv, a=sub(P(Math.min(1,s+e),q),P(Math.max(0,s-e),q)), b=sub(P(s,Math.min(1,q+e)),P(s,Math.max(0,q-e))); p.push(add(P(s,q),mul(norm(cross(a,b)),k*th/2))); }
  const T=(i,j)=>[band==='cloth'?i/nu*stripes/16:i/nu*stripes*K,uvBand(band,v[0]+(v[1]-v[0])*j/nv)], put=(q,t)=>{ f.push(q); uv.push(t); };
  for(let i=0;i<nu;i++) for(let j=0;j<nv;j++){ const t=[T(i,j),T(i+1,j),T(i+1,j+1),T(i,j+1)]; put([id(0,i,j),id(0,i+1,j),id(0,i+1,j+1),id(0,i,j+1)],t); put([id(1,i,j+1),id(1,i+1,j+1),id(1,i+1,j),id(1,i,j)],t.slice().reverse()); }
  for(let i=0;i<nu;i++) for(const j of [0,nv]){ const q=[id(0,i,j),id(1,i,j),id(1,i+1,j),id(0,i+1,j)], t=[T(i,j),T(i,j),T(i+1,j),T(i+1,j)]; j?put(q.reverse(),t.reverse()):put(q,t); }
  for(let j=0;j<nv;j++) for(const i of [0,nu]){ const e2=i?-.004:.004, t0=T(i,j),t1=T(i,j+1), q=[id(0,i,j+1),id(1,i,j+1),id(1,i,j),id(0,i,j)], t=[t1,t1,t0,t0].map(z=>[z[0]+e2,z[1]]); i?put(q.reverse(),t.reverse()):put(q,t); }
  return M.solid(p,f,uv); }
// stuffed cushion, half sizes hx hy, middle height h; place maps its own axes (x, y, up) into the piece
function cushion(M,{hx,hy,h,rim=.14,stripes=3,band='cloth',u0=0,place}){ const g=[-1,-.72,0,.72,1], n=4, p=[],f=[],uv=[], id=(k,i,j)=>k*25+i*5+j;
  for(const k of [1,-1]) for(const s of g) for(const t of g){ const b=Math.pow((1-s*s)*(1-t*t),.38); p.push([hx*s*(.93+.07*t*t),hy*t*(.93+.07*s*s),k*(rim+(h/2-rim)*b)]); }
  const T=(i,j)=>[band==='cloth'?u0+(g[i]+1)/2*stripes/16:u0+g[i]*hx*K,uvBand(band,.46+g[j]*.32)], put=(q,t)=>{ f.push(q); uv.push(t); };
  for(let i=0;i<n;i++) for(let j=0;j<n;j++){ const t=[T(i,j),T(i+1,j),T(i+1,j+1),T(i,j+1)]; put([id(0,i,j),id(0,i+1,j),id(0,i+1,j+1),id(0,i,j+1)],t); put([id(1,i,j+1),id(1,i+1,j+1),id(1,i+1,j),id(1,i,j)],t.slice().reverse()); }
  for(let i=0;i<n;i++) for(const j of [0,n]){ const q=[id(0,i,j),id(1,i,j),id(1,i+1,j),id(0,i+1,j)], t=[T(i,j),T(i,j),T(i+1,j),T(i+1,j)]; j?put(q.reverse(),t.reverse()):put(q,t); }
  for(let j=0;j<n;j++) for(const i of [0,n]){ const e=i?-.004:.004, q=[id(0,i,j+1),id(1,i,j+1),id(1,i,j),id(0,i,j)], t=[T(i,j+1),T(i,j+1),T(i,j),T(i,j)].map(z=>[z[0]+e,z[1]]); i?put(q.reverse(),t.reverse()):put(q,t); }
  return M.solid(p,f,uv,place); }
// round thing turned about any axis: from `a` along `dir`, profile of [distance, radius]; tile = one of the metal pictures, or a wood band
function turn(M,{a,dir,profile,sides=12,tile,band='brown',cap0='brass',cap1='brass'}){ const y=norm(dir), x=norm(cross(y,Math.abs(y[2])>.95?[1,0,0]:[0,0,1])), z=cross(x,y), v=[],f=[],uv=[], n=profile.length, d0=profile[0][0], D=profile[n-1][0]-d0||1;
  for(const [d,r] of profile) for(let k=0;k<sides;k++){ const b=k/sides*TAU; v.push(add(a,add(mul(y,d),add(mul(x,Math.cos(b)*r),mul(z,Math.sin(b)*r))))); }
  const T=(i,k)=>{ const s=k/sides*4%2, w=s>1?2-s:s, d=(profile[i][0]-d0)/D; return tile?uvTile(tile,-.7+1.4*w,-.7+1.4*d):[(profile[i][0])*K+.1,uvBand(band,.12+.76*w)]; };
  for(let i=0;i+1<n;i++) for(let k=0;k<sides;k++){ const o=i*sides+k,p=i*sides+(k+1)%sides; f.push([o,p,p+sides,o+sides]); uv.push([T(i,k),T(i,k+1),T(i+1,k+1),T(i+1,k)]); }
  const ks=[...Array(sides).keys()], C=t=>ks.map(k=>uvTile(t,Math.cos(k/sides*TAU)*.72,Math.sin(k/sides*TAU)*.72)), o=(n-1)*sides; f.push(ks.slice().reverse(),ks.map(k=>o+k)); uv.push(C(cap0).reverse(),C(cap1)); return M.solid(v,f,uv); }
// rope wound round a post, cheaper than forge's coil
function wrap(M,{at,R,r=.16,turns=2,step=8,sides=5,seed=1,lean=0}){ const p=[]; for(let i=0;i<=turns*step;i++){ const a=i/step*TAU+seed; p.push([at[0]+Math.cos(a)*(R+r*.6)+lean*i/step*r*1.85,at[1]+Math.sin(a)*(R+r*.6),at[2]+i/step*r*1.85]); } return tube(M,{path:p,r,sides,band:'rope',around:1,dens:100,seed}); }
// plump flame tongue: from `at`, h high, r wide, leaning along angle a and curling back at the tip
function tongue(M,{at,h,r,a=0,lean=.4,curl=.5,sides=8,band='rope'}){ const rows=[[0,.55],[.1,.9],[.25,1],[.42,.86],[.6,.58],[.78,.3],[.91,.12],[1,.012]], path=rows.map(([t])=>{ const o=lean*Math.sin(t*2.6)-curl*t*t*t, s=.16*h*Math.sin(t*4.4)*(curl>0?1:-1)*.5; return [at[0]+Math.cos(a)*o-Math.sin(a)*s,at[1]+Math.sin(a)*o+Math.cos(a)*s,at[2]+h*t]; });
  return tube(M,{path,r:(t,i)=>r*rows[i][1],sides,band,around:1,pong:true}); }

piece('FirePit',(W,N,L)=>{ const r=rng(12), n=10;
  for(let i=0;i<n;i++){ const a=i/n*TAU+.15, big=i%3===0?1.12:i%3===1?.94:1.02; rock(N,{size:[1.36*big,1.12,1.2*(.86+r()*.26)],seed:41+i*3,at:[Math.cos(a)*2.02,Math.sin(a)*2.02,0],rot:a+Math.PI/2+(r()-.5)*.2,cuts:3,bevel:.3,taper:.3,v0:.13,v1:.42}); }
  rev(W,{profile:[[1.75,0],[1.7,.3],[1.0,.5],[0,.58]],sides:12,band:'dark',reps:2});
  for(let i=0;i<5;i++){ const a=i/5*TAU+.5, c=Math.cos(a), s=Math.sin(a); pole(W,{a:[c*1.5,s*1.5,.62],b:[-c*.25-s*.2,-s*.25+c*.2,1.75],r:.3,sides:7,band:'dark',caps:'log'+i%3,seed:i+3,taper:.8}); }
  // a tall middle tongue, five that lick outwards between the logs, small loose ones beside them
  tongue(L,{at:[0,0,.8],h:3.2,r:.7,a:.4,lean:.16,curl:.4,sides:9});
  for(let i=0;i<5;i++){ const a=i/5*TAU+.5+TAU/10; tongue(L,{at:[Math.cos(a)*.6,Math.sin(a)*.6,.6],h:[2.15,1.55,2.4,1.7,1.95][i],r:[.44,.4,.46,.4,.43][i],a,lean:.5,curl:[.2,.75,.1,.65,.3][i]}); }
  for(let i=0;i<4;i++){ const a=i/4*TAU+.9; tongue(L,{at:[Math.cos(a)*1.02,Math.sin(a)*1.02,.5],h:[1.0,1.25,.9,1.15][i],r:.25,a,lean:.2,curl:.3,sides:6}); }
 },{L:[1,.37,.05],lights:[{at:[0,0,3],range:18,color:[1,.6,.3]}],spots:{fire:[0,0,1.2]},solids:[{at:[0,0,0],size:[4.6,4.6,1.3]}]});

// a point on the bench's arc: radius from the fire, angle from its middle, height
const arcP=(R,a,z)=>[Math.sin(a)*R,-7.5+Math.cos(a)*R,z], SEAT3=[-.35,0,.35];
piece('LogBench',(W)=>{ const H=31*Math.PI/180, path=(R,z,h=H,wave=0,n=8)=>[...Array(n+1).keys()].map(i=>{ const a=-h+2*h*i/n; return arcP(R,a,z+wave*Math.cos(a/h*Math.PI/2)); }), out=p=>norm([p[0],p[1]+7.5,0]);
  // stumps, then the two seat planks and the round front log
  for(const a of [-.4,0,.4]) pole(W,{a:arcP(7.45,a,0),b:arcP(7.45,a,1.68),r:.74,sides:9,band:'bark',seed:a*10+7,taper:.9});
  sweep(W,{path:path(7.02,1.8),w:.98,t:.44,band:'tan',c:.12,seed:2}); sweep(W,{path:path(8.02,1.82,H*.985),w:.94,t:.44,band:'brown',c:.12,seed:3,end:'saw1'});
  // reclined backrest: posts, a low rail and a crowned top rail
  for(const a of [-.44,-.15,.15,.44]) bar(W,arcP(8.42,a,1.15),arcP(8.88,a,3.72),.46,.34,{band:'dark',up:mul(out(arcP(8,a,0)),1),seed:a*20+11});
  const lean=p=>norm(add(mul(out(p),-1),[0,0,.18])); sweep(W,{path:path(8.42,2.72,H*.97),w:.62,t:.26,up:lean,band:'brown',seed:5,end:'saw2'}); sweep(W,{path:path(8.56,3.42,H*.99,.22),w:.8,t:.3,up:lean,band:'tan',seed:6});
 },{seats:SEAT3.map(a=>({at:arcP(7.45,a,2.04),yaw:-a})),
  solids:SEAT3.flatMap(a=>[{at:arcP(7.5,a,0),size:[2.75,1.95,2.03],rot:-a},{at:arcP(8.66,a,1.6),size:[3,.5,2.3],rot:-a}])});

piece('SwingBench',(W)=>{
  // two A-frames, their ties, the top beam and knee braces
  for(const s of [-1,1]){ for(const f of [-1,1]) bar(W,[s*3.72,f*1.85,0],[s*3.6,f*.3,7.55],.62,.55,{band:'brown',up:[s,0,0],seed:s+f*3+9}); bar(W,[s*3.68,-1.62,1.25],[s*3.68,1.62,1.25],.5,.4,{band:'dark',up:[s,0,0],seed:s+20}); bar(W,[s*3.62,-.75,5.6],[s*3.62,.75,5.6],.45,.75,{band:'dark',up:[0,0,1],seed:s+22,bevel:0});
    bar(W,[s*3.5,0,5.7],[s*2.25,0,7.05],.42,.42,{band:'dark',up:[0,1,0],seed:s+24,bevel:0}); }
  bar(W,[-4.05,0,7.35],[4.05,0,7.35],.75,.75,{band:'dark',c:.14,seed:4});
  // canopy: bent spars on king posts, eave rods, striped cloth with a scalloped lip
  for(const s of [-1,1]){ beam(W,[s*3.55,0,7.6],[s*3.55,0,8.3],.4,.4,{band:'dark',seed:s}); for(const f of [-1,1]) beam(W,[s*3.55,f*-.1,8.22],[s*3.55,f*1.98,7.28],.32,.3,{band:'dark',seed:s*2+f}); }
  for(const f of [-1,1]) beam(W,[-3.85,f*1.92,7.24],[3.85,f*1.92,7.24],.26,.26,{band:'dark',seed:f+40});
  const nu=24, prof=[[-2.2,6.72],[-2.14,7.4],[-1.1,8.03],[0,8.46],[1.1,8.03],[2.14,7.4],[2.2,6.72]];
  sheet(W,{nu,nv:6,th:.1,stripes:8,P:(s,q)=>{ const x=q*6, i=Math.min(5,Math.floor(x)), t=x-i, y=prof[i][0]+(prof[i+1][0]-prof[i][0])*t, z=prof[i][1]+(prof[i+1][1]-prof[i][1])*t, puff=Math.sqrt(Math.abs(Math.sin(s*8*Math.PI))), edge=x<1?1-x:x>5?x-5:0; return [-4+8*s,y,z+.08*puff*(1-edge)+edge*.42*(1-puff)]; }});
  // the swing: slats on two cross bearers, stiles, back boards, arms
  for(const y of [-.82,-.2,.42]) bar(W,[-2.6,y,1.7],[2.6,y,1.7],.58,.26,{band:y===-.2?'brown':'tan',seed:y*9+20});
  for(const s of [-1,1]){ beam(W,[s*2.1,-1.0,1.44],[s*2.1,.75,1.44],.4,.28,{band:'dark',seed:s+50}); bar(W,[s*2.42,.72,1.35],[s*2.42,1.18,4.0],.4,.3,{band:'dark',up:[0,-1,0],seed:s+52});
    bar(W,[s*2.42,-.88,1.75],[s*2.42,-.88,2.92],.36,.32,{band:'dark',up:[0,-1,0],seed:s+54,bevel:0}); bar(W,[s*2.42,-1.18,3.0],[s*2.42,1.0,3.0],.5,.22,{band:'tan',seed:s+56}); }
  bar(W,[-2.6,.7,2.55],[2.6,.7,2.55],.72,.22,{band:'brown',up:[0,-1,.17],seed:61}); bar(W,[-2.6,.84,3.36],[2.6,.84,3.36],.78,.24,{band:'tan',up:[0,-1,.17],seed:62});
  for(const s of [-1,1]) cushion(W,{hx:1.02,hy:.88,h:.62,rim:.12,stripes:3,u0:s>0?1/16:0,place:p=>[p[0]+s*1.09,p[1]-.3,p[2]+2.05]});
  // four ropes, knotted under the arms and round the beam
  for(const s of [-1,1]){ for(const [y,yt,z] of [[-.9,-.32,2.75],[1.02,.32,2.78]]){ rope(W,[[s*2.42,y,z],[s*2.42,yt,7.3]],.12,6,s+y); rev(W,{profile:[[0,-.24],[.25,-.14],[.27,.1],[0,.3]],at:[s*2.42,y+(y<0?.02:-.02),3.24],sides:7,band:'rope',reps:.4}); }
    const l=[]; for(let i=0;i<=8;i++){ const a=i/8*TAU+.4; l.push([s*2.42+(i-4)*.02,Math.cos(a)*.5,7.35+Math.sin(a)*.5]); } rope(W,l,.13,5,s+7); }
 },{seats:[{at:[-1.09,-.3,2.32],yaw:0},{at:[1.09,-.3,2.32],yaw:0}],
  solids:[{at:[-3.68,0,0],size:[.75,3.9,7.6]},{at:[3.68,0,0],size:[.75,3.9,7.6]},{at:[0,-.2,1.3],size:[5.3,1.8,1]},{at:[0,.95,1.4],size:[5.3,.5,2.6]}]});

piece('Hammock',(W)=>{ const X=2.95, zc=x=>1.88+1.5*Math.pow(Math.abs(x)/X,2.1);
  for(const s of [-1,1]){ const P=t=>[s*(4.35+.75*t),0,6.1*t]; tube(W,{path:[0,.3,.7,.97,1].map(P),r:(t,i)=>[.52,.48,.44,.42,.34][i],sides:9,band:'bark',around:2,pong:true,caps:'log1',jitter:.06,seed:s+5});
    // crossed feet so the post stands on the deck by itself
    bar(W,[s*4.4,-1.25,.2],[s*4.4,1.25,.2],.62,.4,{band:'dark',seed:s+2}); bar(W,[s*3.45,0,.2],[s*5.35,0,.2],.6,.38,{band:'dark',seed:s+4}); 
    wrap(W,{at:P(.76),R:.45,r:.16,turns:3,seed:s+2,lean:s*.123}); const knot=[s*4.42,0,4.72]; rev(W,{profile:[[0,-.26],[.26,-.1],[.26,.12],[0,.28]],at:knot,sides:7,band:'rope',reps:.4});
    // spreader bar and the fan of ropes to the knot
    const z=zc(X)+.1; pole(W,{a:[s*(X+.05),-1.55,z],b:[s*(X+.05),1.55,z],r:.15,sides:6,band:'tan',caps:'log0',seed:s+8}); for(let i=0;i<5;i++) rope(W,[[s*(X+.05),-1.3+i*.65,z],knot],.065,4,i+s); }
  sheet(W,{nu:14,nv:4,th:.12,stripes:7,P:(a,q)=>{ const x=-X+2*X*a, y=(q*2-1), m=1-Math.pow(Math.abs(x)/X,4); return [x,y*(1.35+.05*m),zc(x)+.42*m*y*y]; }});
  for(const f of [-1,1]) for(let i=0;i<12;i++){ const x=-X+(i+.5)*2*X/12, m=1-Math.pow(Math.abs(x)/X,4), y=f*(1.35+.05*m), z=zc(x)+.42*m; tube(W,{path:[[x,y+f*.03,z+.1],[x,y+f*.09,z-.42]],r:t=>.1+.04*t,sides:4,band:'rope',around:1}); }
  cushion(W,{hx:.55,hy:.92,h:.62,rim:.09,band:'red',place:p=>{ const a=.62,c=Math.cos(a),s=Math.sin(a); return [1.86+p[0]*c-p[2]*s,p[1],3.0+p[0]*s+p[2]*c]; }});
 },{seats:[{at:[0,0,1.95],yaw:0}],solids:[{at:[0,0,0],size:[3.6,2.7,1.9]},{at:[-2.5,0,0],size:[1.4,2.7,2.7]},{at:[2.5,0,0],size:[1.4,2.7,2.7]},...[-1,1].map(s=>({at:[s*4.72,0,0],size:[1.4,1,6]}))]});

piece('Telescope',(W)=>{ const e=[0,1.72,4.62], d=norm([0,-1,-.13]), at=t=>add(e,mul(d,t)), hub=[0,-.25,3.45];
  for(let i=0;i<3;i++){ const a=Math.PI/2+i*TAU/3, c=Math.cos(a), s=Math.sin(a); bar(W,[c*1.45,s*1.45-.25,0],[c*.22,s*.22-.25,3.4],.42,.36,{band:'brown',up:[c,s,.3],seed:i+3}); bar(W,[c*.95,s*.95-.25,1.3],[0,-.25,1.3],.26,.24,{band:'dark',seed:i+9,bevel:0}); }
  turn(W,{a:hub,dir:[0,0,1],profile:[[-.25,.36],[-.15,.46],[.2,.46],[.3,.36]],tile:'brass',sides:10}); turn(W,{a:hub,dir:[0,0,1],profile:[[.2,.22],[.72,.22]],band:'dark',sides:6});
  // yoke
  bar(W,[0,-.25,4.02],[0,-.25,4.3],1.2,.7,{band:'dark',up:[0,-1,0],bevel:.06}); for(const s of [-1,1]) bar(W,[s*.56,-.25,4.0],[s*.56,-.25,4.72],.42,.2,{band:'dark',up:[s,0,0],seed:s+30,bevel:.06}); 
  turn(W,{a:[-.76,-.25,4.42],dir:[1,0,0],profile:[[0,.13],[.05,.18],[1.47,.18],[1.52,.13]],tile:'brass',sides:7});
  // barrel: eyepiece, thin draw tube, middle and big wooden tubes with brass bands, glass at the far end
  turn(W,{a:at(0),dir:d,profile:[[0,.2],[.05,.29],[.28,.29],[.36,.2]],tile:'brass',cap0:'iron',sides:10});
  turn(W,{a:at(.3),dir:d,profile:[[0,.2],[.75,.2]],tile:'brass',sides:10}); turn(W,{a:at(.85),dir:d,profile:[[0,.31],[1.1,.33]],band:'red',sides:9}); turn(W,{a:at(1.75),dir:d,profile:[[0,.43],[1.95,.48]],band:'brown',sides:12});
  for(const [t,r,w] of [[.78,.37,.24],[1.68,.5,.3],[2.72,.51,.22]]) turn(W,{a:at(t),dir:d,profile:[[0,r-.06],[.05,r],[w-.05,r],[w,r-.06]],tile:'brass',sides:12});
  turn(W,{a:at(3.55),dir:d,profile:[[0,.5],[.08,.58],[.42,.64],[.52,.6],[.52,.46],[.4,.45]],tile:'brass',cap1:'iron',sides:12});
 },{spots:{eye:[0,1.72,4.62]},solids:[{at:[0,-.25,0],size:[1.9,1.9,3.8]},{at:[0,-.25,3.8],size:[1.1,4.1,1.2]}]});

piece('DeckBench',(W)=>{ const B=(a,b,w,o)=>plank(W,{len:7,w,th:.34,step:4,c:.09,place:p=>[p[1]-3.5,a-p[0]*(o.k??1)+p[2]*(o.ny??0),b+p[0]*(o.kz??0)+p[2]*(o.nz??1)],...o});
  B(-.68,2.05,.68,{band:'tan',seed:3}); B(.03,2.05,.68,{band:'brown',seed:8,end:'saw1'}); B(.72,2.05,.62,{band:'tan',seed:14,end:'saw2'});
  // back boards lean 13 degrees
  const k=.225,q=.974; B(1.02,2.82,.74,{band:'brown',seed:21,k:-k,kz:q,ny:-q,nz:-k}); B(1.22,3.66,.8,{band:'tan',seed:25,k:-k,kz:q,ny:-q,nz:-k});
  for(const s of [-1,1]){ const x=s*2.65; bar(W,[x,-.68,0],[x,-.62,1.75],.62,.52,{band:'dark',up:[0,-1,0],seed:s+3}); bar(W,[x,1.0,0],[x,1.0,1.6],.62,.52,{band:'dark',up:[0,-1,0],seed:s+6,bevel:0}); bar(W,[x,1.0,1.35],[x,1.62,4.0],.62,.34,{band:'dark',up:[0,-1,.23],seed:s+9,bevel:0}); bar(W,[x,-.95,1.55],[x,1.2,1.55],.5,.36,{band:'dark',seed:s+12,bevel:0}); }
 },{seats:[-2.2,0,2.2].map(x=>({at:[x,-.2,2.05],yaw:0})),solids:[{at:[0,.05,0],size:[7,2.1,2.05]},{at:[0,1.3,2],size:[7,.6,2.1]}]});

piece('FestoonLights',(W,N,L)=>{ const X=11, Y=10.5, top=10.75, cs=[[-X,-Y],[X,-Y],[X,Y],[-X,Y]];
  cs.forEach(([x,y],i)=>{ const p=z=>[x,y,z]; tube(W,{path:[p(0),p(5.5),p(11.35),p(11.5)],r:(t,k)=>[.46,.4,.36,.27][k],sides:8,band:'bark',around:2,pong:true,caps:'log'+i%3,jitter:.06,seed:i+3}); wrap(W,{at:[x,y,.16],R:.44,r:.19,step:7,sides:4,seed:i}); wrap(W,{at:[x,y,top-.3],R:.35,r:.16,step:7,sides:4,seed:i+2}); });
  const bulb=([x,y,z],i)=>{ rev(W,{profile:[[.1,.02],[.17,-.3]],at:[x,y,z],sides:5,band:'dark',reps:.3,caps:true,rot:i}); rev(L,{profile:[[.13,-.24],[.28,-.46],[.2,-.7],[0,-.79]],at:[x,y,z],sides:6,caps:true,rot:i*.7}); };
  const line=(a,b,drop,n,bulbs,skip)=>{ const P=t=>[a[0]+(b[0]-a[0])*t,a[1]+(b[1]-a[1])*t,a[2]+(b[2]-a[2])*t-drop*4*t*(1-t)]; tube(W,{path:[...Array(n+1).keys()].map(i=>P(i/n)),r:.11,sides:4,band:'rope',around:1,dens:100}); for(let i=1;i<bulbs;i++) if(i!==skip) bulb(P(i/bulbs),i); };
  for(let i=0;i<4;i++){ const a=cs[i], b=cs[(i+1)%4]; line([...a,top],[...b,top],2.05,10,8); }
  line([...cs[0],top],[...cs[2],top],1.7,14,12); line([...cs[1],top],[...cs[3],top],1.7,14,12,6);
 },{L:[1,.78,.4],lights:[{at:[6,0,9],range:18,color:WARM},{at:[-6,0,9],range:18,color:WARM}],solids:[[-11,-10.5],[11,-10.5],[11,10.5],[-11,10.5]].map(([x,y])=>({at:[x,y,0],size:[1.1,1.1,11.5]}))});
