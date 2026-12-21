// Stall keepers: one chibi shopkeeper per stall, made from the same painted sheets. Each stands at the origin,
// faces -y (the stall's front), about 6.2 studs tall. Skin is the plain (L) mesh, so its colour is set per keeper.
import {rng,tube,lathe} from './forge.js';
import {piece} from './pieces.js';

const PI=Math.PI, TAU=PI*2;
const ball=(M,at,r,band,{sq=1,sides=14,rings=7}={})=>{ const p=[]; for(let i=0;i<=rings;i++){ const a=-PI/2+i/rings*PI; p.push([Math.cos(a)*r,Math.sin(a)*r*sq]); } p[0][0]=.001; p[rings][0]=.001; return lathe(M,{profile:p,at,sides,band,reps:1}); };
const limb=(M,a,b,r,band,seed)=>tube(M,{path:[a,[(a[0]+b[0])/2,(a[1]+b[1])/2,(a[2]+b[2])/2],b],r:()=>r,sides:8,band,around:1,seed});
// head centre, body top and so on, shared by every keeper
const HZ=4.55, HR=1.55, FY=-HR*.93;
function body(W,S,L,{shirt,shirtSheet='W',pants='dark',apron=null,seed=1}){ const SH=shirtSheet==='S'?S:W;
  for(const s of [-1,1]){ limb(W,[s*.45,0,.25],[s*.45,0,1.25],.36,pants,seed+s); ball(W,[s*.45,-.18,.22],.42,'dark',{sq:.55}); } // legs and shoes
  lathe(SH,{profile:[[.001,.95],[.95,1],[1.2,1.5],[1.25,2.3],[1.05,3.05],[.55,3.35],[.001,3.4]],sides:16,band:shirt,reps:2,seed}); // round body
  if(apron) lathe(W,{profile:[[1.2,1.15],[1.28,1.6],[1.3,2.3],[1.12,2.95]],at:[0,-.08,0],sides:16,band:apron,reps:1,seed:seed+5}); // apron band round the belly
  for(const s of [-1,1]){ limb(SH,[s*1.05,0,2.95],[s*1.55,-.35,2.05],.3,shirt,seed+4+s); ball(L,[s*1.62,-.45,1.85],.36); } // arms and hands
  ball(L,[0,0,HZ],HR,'white',{sq:.95,sides:18,rings:9}); // head
  for(const s of [-1,1]){ ball(W,[s*.55,FY+.12,HZ+.05],.2,'dark',{sq:1.45,sides:8,rings:4}); ball(S,[s*.95,FY+.38,HZ-.42],.24,'coralpink',{sq:.5,sides:8,rings:3}); } // eyes and blush
  const sm=[]; for(let i=0;i<=6;i++){ const t=-1+i/3, x=t*.32; sm.push([x,FY-.02+Math.abs(t)*.06,HZ-.42+t*t*.12]); } tube(W,{path:sm,r:()=>.06,sides:5,band:'dark',around:1,seed}); // smile
  ball(L,[0,FY-.08,HZ-.15],.17); // nose
}
const keeper=(name,skin,fn)=>piece(name,(W,N,L,S)=>fn(W,N,L,S),{L:skin,glow:false,collide:{W:'none',S:'none',N:'none',L:'none'},solids:[{at:[0,0,0],size:[2.6,2,6]}]});

const SKIN=[1,.8,.62], TAN=[.86,.6,.42], DEEP=[.6,.4,.27];
// Rod & Bait: an old sea dog in a yellow sou'wester, white beard, red shirt
keeper('KeeperRod',SKIN,(W,N,L,S)=>{ body(W,S,L,{shirt:'red',seed:3});
  lathe(S,{profile:[[2.35,HZ+.55],[2.1,HZ+.85],[1.55,HZ+.95],[1.5,HZ+1.6],[1.05,HZ+2.05],[.001,HZ+2.1]],sides:18,band:'coralorange',reps:2}); // sou'wester
  lathe(W,{profile:[[.001,HZ-1.95],[.75,HZ-1.75],[1.2,HZ-1.2],[1.4,HZ-.75]],at:[0,-.3,0],sides:16,band:'white',reps:1}); }); // beard, under the smile
// Fish market: a cheerful fishmonger in a blue bandana and a white apron
keeper('KeeperSell',TAN,(W,N,L,S)=>{ body(W,S,L,{shirt:'falls',shirtSheet:'S',apron:'white',seed:5});
  lathe(S,{profile:[[1.62,HZ+.35],[1.6,HZ+.8],[1.3,HZ+1.35],[.7,HZ+1.65],[.001,HZ+1.72]],sides:18,band:'falls',reps:2}); // bandana cap
  tube(S,{path:[[.6,1.45,HZ+.7],[.75,1.9,HZ+.2],[.9,2.1,HZ-.4]],r:t=>.22-.1*t,sides:6,band:'falls',around:1}); }); // knot tail
// Surf shack: a surfer with a flower in the hair, shades and a coral shirt
keeper('KeeperSurf',DEEP,(W,N,L,S)=>{ body(W,S,L,{shirt:'coralorange',shirtSheet:'S',pants:'falls',seed:7});
  ball(W,[0,.5,HZ+.4],1.5,'dark',{sq:.95,sides:16,rings:6}); // hair, pushed back so the face shows
  for(const s of [-1,1]) ball(W,[s*.55,FY-.05,HZ+.05],.38,'dark',{sq:.7,sides:10,rings:4}); tube(W,{path:[[-.2,FY-.1,HZ+.12],[.2,FY-.1,HZ+.12]],r:()=>.07,sides:4,band:'dark',around:1}); // shades
  ball(S,[1.2,-.6,HZ+1.15],.38,'coralpink',{sq:.6,sides:8,rings:3}); }); // flower
// Gift hut: a party host in a striped cone hat with a pom-pom
keeper('KeeperGift',SKIN,(W,N,L,S)=>{ body(W,S,L,{shirt:'coralviolet',shirtSheet:'S',seed:9});
  ball(W,[0,.5,HZ+.35],1.5,'brown',{sq:.9,sides:16,rings:6}); // hair
  lathe(S,{profile:[[.95,HZ+1.05],[.6,HZ+2.1],[.001,HZ+3.05]],at:[.2,.2,0],sides:14,band:'coralpink',reps:3}); ball(W,[.2,.2,HZ+3.1],.32,'white'); }); // cone hat and pom-pom
// Lighthouse: the keeper in a captain's cap and a navy coat, grey beard
keeper('KeeperRebirth',SKIN,(W,N,L,S)=>{ body(W,S,L,{shirt:'dark',seed:11});
  lathe(W,{profile:[[1.5,HZ+.75],[1.55,HZ+1.25],[1.75,HZ+1.55],[1.45,HZ+1.75],[.001,HZ+1.8]],sides:18,band:'white',reps:2}); lathe(W,{profile:[[1.52,HZ+.7],[1.58,HZ+1.02]],sides:18,band:'dark',reps:2}); // cap and band
  lathe(W,{profile:[[.001,HZ+.62],[1.15,HZ+.68],[1.2,HZ+.78],[.001,HZ+.8]],at:[0,-1.05,0],sides:10,band:'dark',reps:1}); // peak
  lathe(S,{profile:[[.001,HZ-1.9],[.8,HZ-1.7],[1.2,HZ-1.2],[1.4,HZ-.75]],at:[0,-.3,0],sides:16,band:'bone',reps:1}); }); // beard, under the smile
// Cave: a seer in a violet hood with a glowing crystal
keeper('KeeperCave',[.95,.85,.95],(W,N,L,S)=>{ body(W,S,L,{shirt:'coralviolet',shirtSheet:'S',seed:13});
  lathe(S,{profile:[[1.45,HZ-1.2],[1.6,HZ+.2],[1.45,HZ+1.1],[.85,HZ+1.8],[.001,HZ+2.15]],at:[0,.75,0],sides:18,band:'coralviolet',reps:2}); // hood
  lathe(S,{profile:[[.001,0],[.32,.35],[.001,1.15]],at:[1.65,-.6,1.95],sides:6,band:'crystal',reps:1}); });
