// Island aquarium: one big tank in the middle of each home island (no hut). Built at full size (place at scale 1).
// The water is NOT modelled: the Studio builder adds a see-through block from spots.water (centre) to spots.waterCorner.
import {rock,tuft,blade,tube,rng,board,slat,box,lantern,lathe,uvBand} from './forge.js';
import {piece} from './pieces.js';
import {bb,beam} from './lib-hub.js';
const PI=Math.PI;

// coral: a few bent branches from one foot
function coral(S,{at:[x,y,z],h,band,seed,n=3,spread=1}){ const r=rng(seed); for(let b=0;b<n;b++){ const a=b/n*PI*2+r()*.8, k=spread*(.7+r()*.5);
  const p=[[x,y,z-.2],[x+Math.cos(a)*.2*k,y+Math.sin(a)*.2*k,z+h*.4],[x+Math.cos(a)*.6*k,y+Math.sin(a)*.6*k,z+h*.75],[x+Math.cos(a)*.95*k,y+Math.sin(a)*.95*k,z+h*(.92+r()*.15)]];
  tube(S,{path:p,r:t=>.28*spread*(1-.5*t),sides:6,band,around:1,seed:seed*7+b}); } }
// round brain coral / sponge
const brain=(S,{at,r,band})=>lathe(S,{profile:[[0,-.2],[r*.9,-.1],[r,r*.35],[r*.75,r*.75],[0,r*.85]],at,sides:9,band,reps:1});
// tall kelp: long leaves standing up
const kelp=(N,{at,len,seed,band='leaf'})=>{ const q=rng(seed); for(let i=0;i<5;i++){ const b=i/5*PI*2+q(), h=len*(.65+q()*.35); blade(N,{from:at,dir:[Math.cos(b),Math.sin(b)],len:h/2.75,w:1.05,curl:.3,lift:3,band,seed:seed+i,n:6}); } }; // len = height

// everything that lives inside the glass. pts are places on the floor (x,y), floor height z0.
function reef(N,S,W,{z0,spots}){ const [bk,mid,front]=spots;
  // back rockwork: stacks of rounded stones, each smaller and nudged as it goes up (single tall blocks read as blue pillars in Studio)
  for(const [x,y,h,w,d,s] of bk){ const q=rng(s), n=Math.max(1,Math.round(h/2.7)); let z=z0-.4;
    for(let k=0;k<n;k++){ const f=1-k/(n+1.4)*.75, sh=h/n*(1.25+q()*.2); rock(N,{size:[w*f*(.9+q()*.2),d*f*(.9+q()*.2),sh],seed:s*13+k,at:[x+(q()-.5)*w*.25,y+(q()-.5)*.6,z],rot:(q()-.5)*1.2,cuts:11,bevel:.55,taper:.3}); z+=sh*.72; } }
  for(const [x,y,h,band,s] of mid) coral(S,{at:[x,y,z0],h,band,seed:s,n:4,spread:1.25});
  for(const [x,y,r,band] of front) brain(S,{at:[x,y,z0],r,band}); }

// ---------------------------------------------------------------- big glass box on a plank plinth (like the Tank page)
piece('TankReef',(W,N,L,S)=>{ const GX=12.4, GY=6.6, Z0=3.4, Z1=16, PX=14.4, PY=8.6, r=rng(5);
  // plinth: plank walls between chunky posts, a deck on top, rope around the rim
  for(const [y,dir] of [[-PY,-1],[PY,1]]){ let x=-PX+.9; let i=0; while(x<PX-.9){ const w=1.7+r()*.3, x1=Math.min(x+w,PX-.9); board(W,[x+(x1-x)/2,y,-.1],[x+(x1-x)/2,y,Z0-.5],x1-x-.06,{up:[0,dir,0],th:.34,band:['brown','tan','brown','dark','brown'][i++%5],seed:10+i}); x=x1; } }
  for(const [x,dir] of [[-PX,-1],[PX,1]]){ let y=-PY+.9, i=0; while(y<PY-.9){ const w=1.7+r()*.3, y1=Math.min(y+w,PY-.9); board(W,[x,y+(y1-y)/2,-.1],[x,y+(y1-y)/2,Z0-.5],y1-y-.06,{up:[dir,0,0],th:.34,band:['brown','tan','brown','dark'][i++%4],seed:30+i}); y=y1; } }
  for(let i=0;i<9;i++){ const y=-PY+.3+i*(2*PY-.6)/9+(2*PY-.6)/18; slat(W,[-PX-.2,y,Z0-.45],[PX+.2,y,Z0-.45],(2*PY-.6)/9-.08,{th:.38,band:['tan','brown','tan','grey','tan','brown','tan','brown','tan'][i],seed:50+i}); }
  for(const s of [-1,1]){ beam(W,[-PX-.3,s*(PY+.25),Z0-.2],[PX+.3,s*(PY+.25),Z0-.2],.55,.55,{band:'dark',seed:60+s}); beam(W,[s*(PX+.25),-PY-.3,Z0-.2],[s*(PX+.25),PY+.3,Z0-.2],.55,.55,{band:'dark',seed:62+s});
    beam(W,[-PX,s*(PY+.15),.35],[PX,s*(PY+.15),.35],.7,.7,{band:'dark',seed:64+s}); beam(W,[s*(PX+.15),-PY,.35],[s*(PX+.15),PY,.35],.7,.7,{band:'dark',seed:66+s}); }
  const rim=[[-PX-.5,-PY-.5],[PX+.5,-PY-.5],[PX+.5,PY+.5],[-PX-.5,PY+.5],[-PX-.5,-PY-.5]].map(([x,y])=>[x,y,Z0-1.05]);
  tube(W,{path:rim,r:.2,sides:5,band:'rope',around:2,dens:100,seed:70});
  // posts at the plinth corners, from the ground to above the lid, brass caps and lanterns on top
  for(const sx of [-1,1]) for(const sy of [-1,1]){ const x=sx*PX, y=sy*PY; bb(W,{at:[x,y,-.1],size:[2,2,Z1+1.4],band:'dark',seed:80+sx*3+sy,taper:.94});
    box(W,{size:[2.3,2.3,.5],at:[x,y,Z1+1.3],tile:'brass'}); lantern(W,L,{at:[x,y,Z1+1.8],s:1.3});
    for(const z of [Z0-1,Z1+.2]) tube(W,{path:[...Array(9).keys()].map(k=>{ const a=k/8*PI*2; return [x+Math.cos(a)*1.48,y+Math.sin(a)*1.48,z]; }),r:.17,sides:5,band:'rope',around:2,dens:100,seed:90+z}); }
  // glass frame: dark beams on the glass edges (bottom, top and the 4 upright corners)
  for(const s of [-1,1]){ for(const z of [Z0+.25,Z1-.2]){ beam(W,[-GX-.4,s*(GY+.2),z],[GX+.4,s*(GY+.2),z],.75,.6,{band:z<5?'brown':'dark',seed:100+s+z}); beam(W,[s*(GX+.2),-GY-.4,z],[s*(GX+.2),GY+.4,z],.75,.6,{band:z<5?'brown':'dark',seed:102+s+z}); } }
  for(const sx of [-1,1]) for(const sy of [-1,1]) bb(W,{at:[sx*(GX+.2),sy*(GY+.2),Z0],size:[.8,.8,Z1-Z0],band:'brown',seed:110+sx*2+sy});
  // lid: an open plank frame round the top, so the water and fish show from above too
  for(const s of [-1,1]){ for(let i=0;i<2;i++){ const y=s*(PY-.55-i*1.15); slat(W,[-PX+.9,y,Z1+.45],[PX-.9,y,Z1+.45],1.08,{th:.42,band:i?'tan':'brown',seed:120+i+s*3}); }
    for(let i=0;i<2;i++){ const x=s*(PX-.55-i*1.15); slat(W,[x,-PY+2.75,Z1+.45],[x,PY-2.75,Z1+.45],1.08,{th:.42,band:i?'tan':'brown',seed:126+i+s*3}); } }
  for(const s of [-1,1]){ beam(W,[-PX+.9,s*(PY-.15),Z1+.6],[PX-.9,s*(PY-.15),Z1+.6],.5,.5,{band:'dark',seed:130+s}); beam(W,[s*(PX-.15),-PY+.9,Z1+.6],[s*(PX-.15),PY-.9,Z1+.6],.5,.5,{band:'dark',seed:132+s});
    beam(W,[-GX+.6,s*(GY-.1),Z1+.6],[GX-.6,s*(GY-.1),Z1+.6],.45,.45,{band:'tan',seed:134+s}); beam(W,[s*(GX-.1),-GY+.6,Z1+.6],[s*(GX-.1),GY-.6,Z1+.6],.45,.45,{band:'tan',seed:136+s}); }
  // front sign on the plinth: the tank icon on a tan board
  board(W,[0,-PY-.45,.55],[0,-PY-.45,2.65],3.2,{up:[0,-1,0],th:.25,band:'tan',seed:150});
  // inside: sand floor that rises to the back in one smooth slope, back rockwork, corals, kelp
  // five strips along y only to mirror the ripple picture (one quad would stretch it); front edge z0+.2, back z0+1.9
  { const X=12.15, Y=6.4, n=5, y=j=>-Y+2*Y*j/n, z=j=>Z0+.2+1.7*j/n, a=uvBand('sand',.1), b=uvBand('sand',.9), quad=(p,va,vb,u=2.7)=>N.open(p,[[0,1,2,3]],[[[.1,va],[.1+u,va],[.1+u,vb],[.1,vb]]]);
    for(let j=0;j<n;j++){ quad([[-X,y(j),z(j)],[X,y(j),z(j)],[X,y(j+1),z(j+1)],[-X,y(j+1),z(j+1)]],j%2?b:a,j%2?a:b);
      for(const s of [-1,1]) quad((s>0?[[X,y(j),Z0-.1],[X,y(j+1),Z0-.1],[X,y(j+1),z(j+1)],[X,y(j),z(j)]]:[[-X,y(j+1),Z0-.1],[-X,y(j),Z0-.1],[-X,y(j),z(j)],[-X,y(j+1),z(j+1)]]),a,b,.3); }
    quad([[-X,-Y,Z0-.1],[X,-Y,Z0-.1],[X,-Y,z(0)],[-X,-Y,z(0)]],a,b); quad([[X,Y,Z0-.1],[-X,Y,Z0-.1],[-X,Y,z(n)],[X,Y,z(n)]],a,b); }
  reef(N,S,W,{z0:Z0+.4,spots:[
    [[-9.5,4.4,8.5,4.2,3,171],[-5.6,4.9,6,3.6,2.6,172],[-1.6,4.7,4.2,3.4,2.6,173],[2.4,4.65,7.4,3.8,2.8,174],[6.6,4.5,5.2,4,3,175],[10,4.8,9,3.2,2.6,176],[-10.6,1.2,3.2,2.4,2.2,177],[8.4,1.8,2.6,2.6,2,178]],
    [[-7.4,1.6,4.6,'coralpink',181],[-3,2.6,3.6,'coralviolet',182],[4.4,2.2,4.4,'coralorange',183],[9.6,-1,3.4,'coralpink',184],[-10.4,-2.6,2.8,'coralorange',185],[.8,3.6,3,'coralpink',186]],
    [[-5,-3.6,1.2,'coralviolet'],[6.4,-3.2,1,'coralpink'],[1.6,-1.2,.8,'coralorange'],[-1.4,-4.6,.7,'coralpink']]]});
  // a low wall of stones along the back glass, so the back reads as rockwork and not as the island behind
  for(let i=0;i<9;i++){ const x=-10+i*2.5, h=3.2+((i*7)%5)*.7; rock(N,{size:[3.6,2,h],seed:240+i,at:[x,GY-2,Z0+.2],rot:(i%3-1)*.25,cuts:10,bevel:.5,taper:.3}); }
  rock(N,{size:[6.4,1.6,1.4],seed:190,at:[-3.6,3.2,Z0+3.9],cuts:5,bevel:.3}); // ledge between two back rocks
  for(const [x,y,len,s] of [[-10.3,3.4,9,201],[-8,3,7,202],[-.2,4.3,8.5,203],[5,3.6,6,204],[9.5,3.2,8,205],[-3.8,-1.8,3.6,206],[8,-4.2,3.2,207]]) kelp(N,{at:[x,y,Z0+.5],len,seed:s,band:s%2?'leaf':'palm'});
  // a little sunken treasure chest, front left
  bb(W,{at:[-8.2,-3.4,Z0+.3],size:[2.2,1.5,1.3],band:'brown',seed:210,rot:.35}); box(W,{size:[2.3,1.6,.25],at:[-8.2,-3.4,Z0+1.6],tile:'brass',rot:.35});
  bb(W,{at:[-8.5,-2.7,Z0+1.8],size:[2.2,.4,1.2],band:'brown',seed:211,rot:.35,tx:0});
},{L:[1,.78,.4],solids:[{at:[0,0,0],size:[2*14.4+1,2*8.6+1,18.4]}],pics:[{icon:'bw-ico-tank',at:[0,-9.12,1.6],face:[0,-1,0],h:1.9}],spots:{water:[0,0,9.75],waterCorner:[12.4,6.6,15.95]}});
