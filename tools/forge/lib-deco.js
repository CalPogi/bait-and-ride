// Look fixes (2026-12-21 look-check): rounded rim rocks for the plots, hanging vines that are not a grid, deck planters.
import {rock,tuft,blade,tube,rng,board,lathe} from './forge.js';
import {piece} from './pieces.js';
import {grassMat} from './lib-land.js';
import {bb} from './lib-hub.js';
const PI=Math.PI;

// ---- rim rock: two or three rounded rocks stacked and turned, narrowing upward, a ragged mossy cap and a plant or two.
// Stands from z=-6 (under water) to about z=h. Front faces -y. Placed at scale 1 (no stretching: stretched blocks read as boxes).
function rimRock(N,{h,w,seed,plants=2}){ const r=rng(seed), n=h>8?3:2, S=1.15+(n-2), tall=(.92*S+1)/(.72*S+1); /* stones sit deeper in each other; taller blocks keep the height */ let z=-6, x=0, y=0, zt=0, tw=w, td=w;
  for(let k=0;k<n;k++){ const hh=((h+6)/n*(k?1:1.15)+(r()-.5)*.8)*tall, s=1-k*.22, sx=w*s*(.9+r()*.2), sy=w*.82*s*(.9+r()*.2);
    rock(N,{size:[sx,sy,hh+.6],seed:seed*11+k,at:[x,y,z],rot:(r()-.5)*.9,cuts:9,bevel:.6,taper:.24,v0:.15+k*.1,v1:.95});
    zt=z+hh+.6; tw=sx*.76; td=sy*.76; if(k<n-1){ z+=hh*.72; x+=(r()-.5)*w*.09; y+=(r()-.5)*w*.07; } }
  // mossy cap sits on the top rock, a little narrower than it, and spills over the edge
  grassMat(N,{rx:tw*.42,ry:td*.42,h:.6,seed:seed+5,at:[x,y,zt-.55],drop:.5,tufts:3});
  for(let p=0;p<plants;p++){ const a=r()*PI*2, d=r()*tw*.2; tuft(N,{at:[x+Math.cos(a)*d,y+Math.sin(a)*d,zt-.2],n:6,len:1.6+r()*1.2,seed:seed*3+p,band:p%2?'palm':'leaf',lift:.9}); }
  // a loose stone at the foot, half in the water
  rock(N,{size:[w*.38,w*.32,w*.26],seed:seed*7,at:[w*(r()<.5?-.46:.46),-w*.3,-1.2],rot:r()*3,cuts:9,bevel:.3,taper:.2}); }
[[10,10,3,2],[7,8.5,7,2],[12,10.5,13,3],[8.5,9,19,1]].forEach(([h,w,seed,plants],i)=>piece('RimRock'+(i+1),(W,N)=>rimRock(N,{h,w,seed,plants}),{collide:{N:'hull'}}));

// ---- hanging vines: uneven strands, uneven leaves, a leafy fringe along the top. About 9 wide, hangs from z=0 down to about -8.
piece('VinesHang',(W,N)=>{ const r=rng(31); let x=-4.4; let i=0;
  while(x<4.4){ const l=2.2+r()*r()*7, sw=(r()-.5)*1.2, path=[], wob=r()*6;
    for(let q=0;q<=7;q++){ const t=q/7; path.push([x+Math.sin(t*3.4+wob)*.25+sw*t*t,-.2-t*.25,.1-l*t]); }
    tube(N,{path,r:t=>.075*(1-.35*t),sides:5,band:'palm',around:1,seed:40+i});
    let k=.35+r()*.5, s=r()<.5?1:-1;
    while(k<l-.2){ const t=k/l, px=x+Math.sin(t*3.4+wob)*.25+sw*t*t;
      if(r()>.22){ const big=.6+r()*.75; blade(N,{from:[px,-.24-t*.25,.1-k],dir:[s*(.6+r()*.8),-.5+(r()-.5)*.8],len:big*1.15,w:big*.95,curl:.7+r()*.9,band:r()<.75?'leaf':'palm',n:2,lift:.1+r()*.35,seed:i*31+Math.round(k*13)}); }
      k+=.45+r()*.7; s=r()<.7?-s:s; }
    x+=.55+r()*1.25; i++; }
  for(let j=0;j<5;j++){ const fx=-4+j*2+(r()-.5)*.8; tuft(N,{at:[fx,-.1,.2],n:5,len:1.3+r()*.8,seed:90+j,band:j%2?'palm':'leaf',lift:.25}); } });

// ---- planter: a plank box with soil for bushes and palms that stand on the boardwalk. 3.8 square, top at z=1.3.
piece('Planter',(W,N)=>{ const s=1.9, h=1.3, r=rng(7);
  for(const [a,b,up] of [[[-s,-s],[s,-s],[0,-1]],[[s,-s],[s,s],[1,0]],[[s,s],[-s,s],[0,1]],[[-s,s],[-s,-s],[-1,0]]]) for(let i=0;i<2;i++){ const z=.33+i*.62, o=[up[0]*.02,up[1]*.02];
    board(W,[a[0]+o[0],a[1]+o[1],z],[b[0]+o[0],b[1]+o[1],z],.6,{up:[up[0],up[1],0],th:.22,band:['brown','tan','brown','dark'][(i+Math.round(a[0]+b[1]))&3],seed:11+i*4+Math.round(a[0]*3+a[1]),end:'saw'+i}); }
  for(const [x,y] of [[-s,-s],[s,-s],[s,s],[-s,s]]) bb(W,{at:[x,y,0],size:[.42,.42,h+.12],band:'dark',seed:20+x+y});
  bb(W,{at:[0,0,h-.35],size:[2*s-.3,2*s-.3,.25],band:'dark',seed:30});
  // a full bush: a hidden core under three rings of broad leaves and a leaf in each corner. No leaf reaches past the box (r 1.95) or hangs over its side.
  const z=h-.12; lathe(N,{profile:[[1.05,0],[1.1,.35],[.85,.75],[.45,1],[0,1.08]],at:[0,0,z],sides:8,band:'grass',reps:1,seed:33});
  [[8,.1,.62,1.5,.55,.75],[6,.45,.45,1.25,.85,.95],[4,.85,.15,1.05,1.15,.95]].forEach(([n,z0,rr,len,lift,curl],i)=>{ for(let k=0;k<n;k++){ const a=k/n*PI*2+i*.4+(r()-.5)*.25, L=len*(.92+r()*.1);
    blade(N,{from:[Math.cos(a)*rr,Math.sin(a)*rr,z+z0],dir:[Math.cos(a),Math.sin(a)],len:L,w:L*.85,curl:curl+r()*.15,band:(k+i)%3?'leaf':'palm',n:3,lift:lift+r()*.12,seed:330+i*9+k,fold:.2}); } });
  for(let k=0;k<4;k++){ const a=PI/4+k*PI/2; blade(N,{from:[Math.cos(a)*.9,Math.sin(a)*.9,z+.02],dir:[Math.cos(a),Math.sin(a)],len:1.5,w:1.1,curl:.8,band:'palm',n:2,lift:.6,seed:370+k}); } },{solids:[{at:[0,0,0],size:[3.9,3.9,1.3]}]});
