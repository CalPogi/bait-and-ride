// TANK_SIZE=26,18.5,37 (half length, half depth, height of the water) and TANK_AT=x,y,turn try another size in node-export.mjs; see Brain/Design/Tanks that grow.md
// Island aquarium: one tall tank on the sand of each home island (no hut, no hill: Kiel, 2026-12-27). Built at full size (place at scale 1).
// The water is NOT modelled: the Studio builder adds a see-through block from spots.water (centre) to spots.waterCorner.
import {tube,rng,board,slat,box,lantern} from './forge.js';
import {piece} from './pieces.js';
import {bb,beam} from './lib-hub.js';
const PI=Math.PI, SIZE=(process.env.TANK_SIZE||'12.4,6.6,25').split(',').map(Number);

// ---------------------------------------------------------------- big glass box on a plank plinth (like the Tank page)
// 24.8 x 13.2 studs inside with 25 of water, twice as high as the first one on the same ground: fish swim in layers, the longest is 10.6.
piece('TankReef',(W,N,L)=>{ const [GX,GY,HI]=SIZE, Z0=2.8, Z1=HI+3.2, NP=Math.round((2*GY+3.2)/1.82), BB=HI>30?1.5:1, PX=GX+1.9, PY=GY+1.9, r=rng(5);
  // plinth: plank walls between chunky posts, a deck on top, rope around the rim
  for(const [y,dir] of [[-PY,-1],[PY,1]]){ let x=-PX+.9; let i=0; while(x<PX-.9){ const w=1.7+r()*.3, x1=Math.min(x+w,PX-.9); board(W,[x+(x1-x)/2,y,-.1],[x+(x1-x)/2,y,Z0-.5],x1-x-.06,{up:[0,dir,0],th:.34,band:['brown','tan','brown','dark','brown'][i++%5],seed:10+i}); x=x1; } }
  for(const [x,dir] of [[-PX,-1],[PX,1]]){ let y=-PY+.9, i=0; while(y<PY-.9){ const w=1.7+r()*.3, y1=Math.min(y+w,PY-.9); board(W,[x,y+(y1-y)/2,-.1],[x,y+(y1-y)/2,Z0-.5],y1-y-.06,{up:[dir,0,0],th:.34,band:['brown','tan','brown','dark'][i++%4],seed:30+i}); y=y1; } }
  for(let i=0;i<NP;i++){ const y=-PY+.3+(i+.5)*(2*PY-.6)/NP; slat(W,[-PX-.2,y,Z0-.45],[PX+.2,y,Z0-.45],(2*PY-.6)/NP-.08,{th:.38,band:['tan','brown','tan','grey','tan','brown','tan','brown','tan'][i%9],seed:50+i}); }
  for(const s of [-1,1]){ beam(W,[-PX-.3,s*(PY+.25),Z0-.2],[PX+.3,s*(PY+.25),Z0-.2],.55,.55,{band:'dark',seed:60+s}); beam(W,[s*(PX+.25),-PY-.3,Z0-.2],[s*(PX+.25),PY+.3,Z0-.2],.55,.55,{band:'dark',seed:62+s});
    beam(W,[-PX,s*(PY+.15),.35],[PX,s*(PY+.15),.35],.7,.7,{band:'dark',seed:64+s}); beam(W,[s*(PX+.15),-PY,.35],[s*(PX+.15),PY,.35],.7,.7,{band:'dark',seed:66+s}); }
  const rim=[[-PX-.5,-PY-.5],[PX+.5,-PY-.5],[PX+.5,PY+.5],[-PX-.5,PY+.5],[-PX-.5,-PY-.5]].map(([x,y])=>[x,y,Z0-1.05]);
  tube(W,{path:rim,r:.2,sides:5,band:'rope',around:2,dens:100,seed:70});
  // posts at the plinth corners, from the ground to above the lid, brass caps and lanterns on top
  for(const sx of [-1,1]) for(const sy of [-1,1]){ const x=sx*PX, y=sy*PY; bb(W,{at:[x,y,-.1],size:[2*BB,2*BB,Z1+1.4],band:'dark',seed:80+sx*3+sy,taper:.94});
    box(W,{size:[2.3*BB,2.3*BB,.5],at:[x,y,Z1+1.3],tile:'brass'}); lantern(W,L,{at:[x,y,Z1+1.8],s:1.3*BB});
    for(const z of [Z0-1.1,(Z0+Z1)/2,Z1-.1]) box(W,{size:[2.35*BB,2.35*BB,.45],at:[x,y,z],tile:'brass'}); } // square collars: round rope loops stood off the square posts
  // glass frame: dark beams on the glass edges (bottom, top and the 4 upright corners)
  for(const s of [-1,1]){ for(const z of [Z0+.25,Z1-.2]){ beam(W,[-GX-.4,s*(GY+.2),z],[GX+.4,s*(GY+.2),z],.75,.6,{band:z<5?'brown':'dark',seed:100+s+z}); beam(W,[s*(GX+.2),-GY-.4,z],[s*(GX+.2),GY+.4,z],.75,.6,{band:z<5?'brown':'dark',seed:102+s+z}); } }
  for(const sx of [-1,1]) for(const sy of [-1,1]) bb(W,{at:[sx*(GX+.2),sy*(GY+.2),Z0],size:[.8,.8,Z1-Z0],band:'brown',seed:110+sx*2+sy});
  // lid: an open plank frame round the top, so the water and fish show from above too
  for(const s of [-1,1]){ for(let i=0;i<2;i++){ const y=s*(PY-.55-i*1.15); slat(W,[-PX+.9,y,Z1+.45],[PX-.9,y,Z1+.45],1.08,{th:.42,band:i?'tan':'brown',seed:120+i+s*3}); }
    for(let i=0;i<2;i++){ const x=s*(PX-.55-i*1.15); slat(W,[x,-PY+2.75,Z1+.45],[x,PY-2.75,Z1+.45],1.08,{th:.42,band:i?'tan':'brown',seed:126+i+s*3}); } }
  for(const s of [-1,1]){ beam(W,[-PX+.9,s*(PY-.15),Z1+.6],[PX-.9,s*(PY-.15),Z1+.6],.5,.5,{band:'dark',seed:130+s}); beam(W,[s*(PX-.15),-PY+.9,Z1+.6],[s*(PX-.15),PY-.9,Z1+.6],.5,.5,{band:'dark',seed:132+s});
    beam(W,[-GX+.6,s*(GY-.1),Z1+.6],[GX-.6,s*(GY-.1),Z1+.6],.45,.45,{band:'tan',seed:134+s}); beam(W,[s*(GX-.1),-GY+.6,Z1+.6],[s*(GX-.1),GY-.6,Z1+.6],.45,.45,{band:'tan',seed:136+s}); }
  // front sign on the plinth: the tank icon on a tan board
  board(W,[0,-PY-.45,.3],[0,-PY-.45,2.4],3.2,{up:[0,-1,0],th:.25,band:'tan',seed:150});
  // the inside stays empty (Kiel, 2026-12-26: a clear aquarium); build.luau adds the water and a flat pale floor
},{L:[1,.78,.4],solids:[{at:[0,0,0],size:[2*SIZE[0]+4.8,2*SIZE[1]+4.8,SIZE[2]+5.6]}],pics:[{icon:'bw-ico-tank',at:[0,-SIZE[1]-2.54,1.35],face:[0,-1,0],h:1.8}],spots:{water:[0,0,2.9+SIZE[2]/2],waterCorner:[SIZE[0],SIZE[1],2.9+SIZE[2]]}});
