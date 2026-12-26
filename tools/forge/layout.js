// Where everything stands. Pure data: forge axes (x right, y away from the spawn, z up), studs, yaw in radians.
import {rng} from './forge.js';
export const out=[], spots=[], TAU=Math.PI*2, SLOT=TAU/9;
let area='Hub';
export const put=(p,at,r=0,s=1,o={})=>{ out.push({p,at,r,s:Array.isArray(s)?s:[s,s,s],area,...o}); };
const spot=(name,at,o={})=>spots.push({name,at,area,...o});
let NR=0; const R0=rng(2026), R=()=>{ NR++; return R0(); }, pick=a=>a[Math.floor(R()*a.length)], jit=k=>(R()-.5)*2*k;
const polar=(th,d,side=0,z=0)=>[Math.sin(th)*d+Math.cos(th)*side,-Math.cos(th)*d+Math.sin(th)*side,z];
// rope railing along points; skip = indexes of segments left open
// rope railing: one post kind, even spacing, rope between posts; open = [x,y,halfWidth,'lamp'|'none'|0] gaps where something joins.
// 'lamp' puts lamp posts at both sides of the gap, 'none' leaves the sides to the bridge's own posts. Posts closer than 2 studs merge.
const posts=[], BP=[]; // BP: the bridges' own hub-end posts; a rail post within 2 studs of one is dropped (no doubled posts)
function rail(pts,z,{open=[],kind='PierPost',gap=10,lampEvery=0}={}){ let c=0;
  // a rope end goes to the post that stands there: a rail post within 2.2 studs, else (ring decks) the bridge's own post within 4 studs
  const snap=(x,y)=>{ let b=null,d=1e9; for(const [a,c2,pz] of posts) if(Math.abs(pz-z)<3){ const q=Math.hypot(a-x,c2-y); if(q<2.2&&q<d){ d=q; b=[a,c2]; } } if(d>.3&&Math.abs(z-5)<3) for(const [a,c2] of BP){ const q=Math.hypot(a-x,c2-y); if(q<4&&q<d){ d=q; b=[a,c2]; } } return b||[x,y]; };
  const post=(x,y,lamp)=>{ if(posts.some(([a,b,pz])=>Math.abs(pz-z)<3&&Math.hypot(a-x,b-y)<2)) return; if(Math.abs(z-5)<3&&BP.some(([a,b])=>Math.hypot(a-x,b-y)<4)){ c++; return; } posts.push([x,y,z]); c++; put(lamp||(lampEvery&&c%lampEvery===0)?'LampPost':kind,[x,y,z],c); };
  for(let i=0;i+1<pts.length;i++){ const a=pts[i],b=pts[i+1],L=Math.hypot(b[0]-a[0],b[1]-a[1]),ux=(b[0]-a[0])/L,uy=(b[1]-a[1])/L; let runs=[[0,L,0,0]];
    for(const [x,y,h,side] of open){ const s=(x-a[0])*ux+(y-a[1])*uy, d=Math.abs((x-a[0])*uy-(y-a[1])*ux); if(d>2||s<-h||s>L+h) continue;
      runs=runs.flatMap(([s0,s1,e0,e1])=>s+h<=s0||s-h>=s1?[[s0,s1,e0,e1]]:[...(s-h>s0+.5?[[s0,s-h,e0,side]]:[]),...(s+h<s1-.5?[[s+h,s1,side,e1]]:[])]); }
    for(const [s0,s1,e0,e1] of runs){ const n=Math.max(1,Math.round((s1-s0)/gap)), P=t=>[a[0]+ux*(s0+(s1-s0)*t),a[1]+uy*(s0+(s1-s0)*t)];
      for(let k=0;k<=n;k++){ const e=k===0?e0:k===n?e1:0; if(e!=='none') post(...P(k/n),e==='lamp'); }
      for(let k=0;k<n;k++){ if((s1-s0)/n<1.2) continue; const A=snap(...P(k/n)),B=snap(...P((k+1)/n)),len=Math.hypot(B[0]-A[0],B[1]-A[1]); if(len<.8) continue; put('Rope12',[(A[0]+B[0])/2,(A[1]+B[1])/2,z+(kind==='RailPost'?3.2:3)],Math.atan2(B[1]-A[1],B[0]-A[0]),[len/12,1,1]); } } } }
// rope bridge from the hub end B to the island end A: the hub span ramps up 1 stud to the deck
function bridge(A,B){ const dx=A[0]-B[0],dy=A[1]-B[1],L=Math.hypot(dx,dy),ux=dx/L,uy=dy/L,yaw=Math.atan2(ux,-uy),n=2; /* fixed: plot 8's shorter bridge rounded to one span and lost a span and a post */
  for(let k=0;k<n;k++) put(k?'BridgeSpan':'BridgeRamp',[B[0]+ux*L*k/n,B[1]+uy*L*k/n,0],yaw,[1,L/n/24,1]); for(let k=0;k<=n;k++) put('BridgePost',[B[0]+ux*L*k/n,B[1]+uy*L*k/n,0],yaw); }
// the ring walkway round the back: 13 straight boards from 80 to 292 degrees; ringPt follows the straight edge of the nearest board
const D=Math.PI/180, RA=80, RB=292, RN=13, cen=i=>RA+(RB-RA)*(i+.5)/RN;
const ringPt=(a,R)=>{ const i=Math.min(RN-1,Math.max(0,Math.round((a-RA)/(RB-RA)*RN-.5))); return polar(a*D,R/Math.cos((a-cen(i))*D)); };
const arc=(a0,a1,R)=>{ const st=(RB-RA)/RN/2, s=Math.sign(a1-a0), p=[ringPt(a0,R)]; for(let a=RA+st*Math.floor((a0-RA)/st+(s>0?1:0)+1e-6*s);s*(a1-a)>1e-6;a+=s*st) if(s*(a-a0)>1e-6) p.push(ringPt(a,R)); p.push(ringPt(a1,R)); return p; };
// where each island bridge meets the hub: the two front ones land square on the cut deck corners, the rest square on the ring
const ISLE=i=>polar(i*SLOT,163,13), angOf=([x,y])=>((Math.atan2(x,-y)/D)+360)%360;
const HUBEND={1:[81.37,-92.0],8:[-79.41,-100.48]}; for(let i=2;i<=7;i++) HUBEND[i]=ringPt(angOf(ISLE(i)),107.6).slice(0,2);
for(let i=1;i<=8;i++){ const A=ISLE(i),B=HUBEND[i],L=Math.hypot(A[0]-B[0],A[1]-B[1]),ux=(A[0]-B[0])/L,uy=(A[1]-B[1])/L; for(const q of [-3.5,3.5]) BP.push([B[0]-uy*q,B[1]+ux*q]); }
function piles(x0,y0,x1,y1,gap,z=1){ const nx=Math.max(1,Math.round((x1-x0)/gap)),ny=Math.max(1,Math.round((y1-y0)/gap)); for(let i=0;i<=nx;i++) for(let j=0;j<=ny;j++) if(i%nx===0||j%ny===0) put('PierPostPlain',[x0+(x1-x0)*i/nx,y0+(y1-y0)*j/ny,z-1.3],i+j); }

// ---- floors
for(const p of ['Plaza','MainPier','PartyDeck','FerryDock','TerraceL','TerraceR','Summit','Landing','CavePath','CavePier']) put(p,[0,0,0]);
put('StairsA',[-60,-9,5]); put('StairsA',[31,-5,5]); put('StairsB',[64.5,45.5,22],0,[1,.84,1]); put('StairsC',[58,69,37],Math.PI/2,[1,.95,1]);
piles(-62,-66,62,-32,15); piles(-62,-30,-29,16,15); piles(29,-30,62,16,15); for(const x of [9.5,18,26.5]) put('PierPostPlain',[x,15,-.3],x); /* the cave plank (y 14 to 22) hung over the lagoon: three posts under its water edge */
// one railing round the whole front: plaza sides, party deck, main pier, ferry dock; gaps for the walkways, the ferry and the two front bridges
rail([[-63.4,16],[-63.4,-68.6],[-85.4,-68.6],[-85.4,-97.66],[-73.21,-103.4],[-18.6,-103.4],[-18.6,-67.4],[-8.6,-67.4]],5,{lampEvery:4,open:[[-63.4,-18,3.8,'lamp'],[-79.41,-100.48,3.5,'none']]});
rail([[-8.6,-67.4],[-8.6,-151.4],[8.6,-151.4],[8.6,-67.4]],5,{lampEvery:3});
rail([[8.6,-67.4],[18.6,-67.4],[18.6,-97.4],[77.40,-97.4],[85.4,-86.51],[85.4,-68.6],[63.4,-68.6],[63.4,18]],5,{lampEvery:4,open:[[81.37,-92.0,3.5,'none'],[63.4,-46,4,'lamp'],[63.4,-18,3.8,'lamp']]});
rail([[-27.6,17],[-27.6,-30.6],[27.6,-30.6],[27.6,11]],5,{open:[[0,-30.6,4.6,'lamp']]});
// rope rails along the cave pier and its landing; the cave plank side stays open
rail([[-3.4,-30],[-3.4,13.4],[7.4,13.4]],5,{gap:9}); rail([[3.4,-30],[3.4,4.6],[21.4,4.6],[21.4,13.6]],5,{gap:9});
rail([[-30.6,43],[-30.6,16.6],[-55.5,16.6]],22,{kind:'RailPost',gap:11}); rail([[-64.5,16.6],[-69.6,16.6],[-69.6,43]],22,{kind:'RailPost',gap:11}); rail([[25.6,45],[25.6,20.6]],22,{kind:'RailPost',gap:11}); rail([[35.5,20.6],[71.4,20.6],[71.4,45]],22,{kind:'RailPost',gap:11});
rail([[10.6,81],[10.6,54.6],[45.4,54.6],[45.4,64.5]],48,{kind:'RailPost',gap:11}); rail([[45.4,73.5],[45.4,81.4],[10.6,81]],48,{kind:'RailPost',gap:11});
// walkway round the back
area='Ring'; for(let i=0;i<RN;i++){ const th=cen(i)*D; put('Walk24',polar(th,104,0,(i%2)*.06-.03),th+Math.PI/2,[1,1.49,1]); }
// one railing: right walkway's south side, round the outside, across the far end, back round the inside, right walkway's north side
rail([[63.4,-21.8],[103,-21.8],...arc(80.5,RB,107.6),...arc(RB,84,100.4),[99.2,-14.2],[63.4,-14.2]],5,{lampEvery:5,open:[...[2,3,4,5,6,7].map(i=>[...HUBEND[i],3.5,'none']),[...ringPt(280.2,100.4).slice(0,2),3.8,'lamp']]});
put('Walk40',[83.5,-18,0],Math.PI/2,[1,1.02,1]); put('Walk40',[-83.5,-18,0],Math.PI/2,[1,1.02,1]); rail([[-63.4,-21.8],[-99,-21.8]],5); rail([[-63.4,-14.2],[-99.6,-14.2]],5);

// ---- hub places
area='Hub';
put('RodShop',[-42,-9,5]); spot('Shop',[-42,-22,5],{screen:'Shop',label:'Rods and bait',spot:'Shop',talk:true});
put('FishMarket',[48.5,-8,5]); spot('Bag',[48,-19,5],{screen:'Bag',label:'Sell fish',spot:'Sell',talk:true});
put('SurfShack',[50,34,22]); spot('Surf',[50,24,22],{screen:'Surf',label:'Rides',spot:'Surf',talk:true});
put('GiftHut',[-46,33,22]); spot('Daily',[-50,24,22],{screen:'Daily',label:'Daily gift and bounties',talk:true}); spot('Rewards',[-41,24,22],{screen:'Rewards',label:'Rewards and codes',talk:true});
put('Lighthouse',[28,70,48]); spot('Rebirth',[28,59,48],{screen:'Rebirth',label:'Rebirth',talk:true});
// stall keepers (user ask 2026-12-21: every stall has someone to talk to, standing inside it, on a Roblox character).
// build.luau dresses a Roblox R15 rig from shared/Data/Npcs.luau at each Npc spot; `at` is the floor under their feet, yaw 0 faces the stall front (-y).
// The lighthouse and the cave have no stall, so each gets a small kiosk with the keeper inside.
put('KioskLight',[39,60,48],-Math.PI/2); put('KioskCave',[15,33.4,5]);
// each stands on a hidden step about a stud up, so they show from the waist up over the counter
for(const [k,p,yaw] of [['Rod',[-36.8,-13.7,6.1]],['Sell',[48.5,-3.8,6.3]],['Surf',[49.8,29.8,22.6]],['Gift',[-46,30.4,23.1]],['Rebirth',[39.6,60,48.9],-Math.PI/2],['Cave',[15,34,5.9]]]) spot('Npc',p,{npc:k,yaw:yaw||0});
put('TikiBar',[-60,-83,5]); put('TableSet',[-40,-80,5]); put('TableSet',[-33,-93,5],1); put('TableSet',[-60,-96,5],2); // was (-76,-95): on the island 8 bridge landing
[[-11,-.12,'Heaviest Catch','#f5b02e'],[0,0,'Robux Spent','#f06fb0'],[11,.12,'Richest Tank','#35b6b4']].forEach(([x,r,title,color])=>{ put('BoardFrame',[x,-33+Math.abs(x)*.1,5],r,1,{board:{title,color}}); spot('Leaderboards',[x,-37,5],{screen:'Leaderboards',label:'Top 100'}); });
put('Ferry',[74.5,-46,0]); put('Rowboat',[14,-18,-.3],.8); put('Rowboat',[-101,-84,-.3],.3); put('Rowboat',[42,-111,-.3],1.4);
for(const s of [-1,1]) put('BannerPost',[s*7.2,-128,5],s<0?0:Math.PI);
for(const p of [[-33,20,22],[69,23,22],[28,22,22],[13,57,48]]) put('LampTall',p);
for(const [k,x,y,z,r] of [['NetCrate',-6,-147,5,.3],['LifeRing',-8.4,-139,6,1.57],['LifeRing',8.4,-96,6,1.57],['BarrelSet',-57,-28,5,0],['FishCrate',30,-24,5,.2],['CratesStack',60,-36,5,.4],['NetCrate',24,-90,5,.8],['CratesStack',40,-76,5,0],['BarrelSet',62,-90,5,1],['FishCrate',70,-74,5,.5],['BarrelSet',-24,-72,5,2],['CratesStack',-30,-38,5,1],['FishCrate',-24,-40,5,0],['BarrelSet',66,40,22,0],['CratesStack',-66,40,22,.2],['NetCrate',56,-62,5,.2]]) put(k,[x,y,z],r);

// ---- the mountain: columns of cliff blocks under a height map, grass on every open top
const CL={Cliff1:[14,12,14],Cliff2:[12,14,10],Cliff3:[16,13,18],Cliff4:[10,10,12],Cliff5:[18,14,10],Cliff6:[13,11,22]}, CK=Object.keys(CL);
const inr=(x,y,a,b,c,d)=>x>=a&&x<=c&&y>=b&&y<=d;
function H(x,y){ const d=Math.hypot(x,y*1.02); if(d>93) return 0;
  if(Math.abs(x)<27&&y<26) return 0;
  if(inr(x,y,4,20,27,45)) return -1;                       // the cave sits here
  if(inr(x,y,-18,28,-3,52)) return 43.6;                   // stream bed
  if(inr(x,y,-70,20,-30,45)) return 21.2; if(inr(x,y,25,24,72,47)) return 21.2;
  if(inr(x,y,55,45,73,60)) return 24-3; if(inr(x,y,54,60,73,78)) return 35.6;
  if(inr(x,y,8,52,48,84)) return 46.8;
  if(inr(x,y,-30,30,8,52)) return 47+jit(2); if(inr(x,y,-34,52,8,82)) return 52+jit(4);
  if(inr(x,y,-72,45,-34,70)) return 34+jit(5); if(y>70) return 22+jit(8); if(y>44) return 26+jit(6);
  return y>14?12+jit(4):0; }
// no rock may stand above a staircase: a column within reach of a stair is cut down to the stair's lowest point under it
const STAIRS=[[-60,-9,0,1,25,7,5,17],[31,-5,0,1,25,7,5,17],[64.5,45.5,0,1,16.8,7,22,15],[58,69,-1,0,12.35,7,37,11]]; // x,y, run direction, run, width, bottom z, rise
const stairCap=(x,y)=>{ let cap=Infinity; for(const [sx,sy,dx,dy,L,w,z0,rise] of STAIRS){ const along=(x-sx)*dx+(y-sy)*dy, side=Math.abs((x-sx)*dy-(y-sy)*dx); if(side>w/2+9||along<-9||along>L+9) continue; cap=Math.min(cap,z0+rise*Math.max(0,Math.min(L,along-9))/L-1.5); } return cap; };
const G=10.5; let gk=0; for(let gy=19;gy<96;gy+=G) for(let gx=-84;gx<=84;gx+=G){ const x=gx+jit(1.3)+(Math.round(gy/G)%2)*G/2, y=gy+jit(1.3); let h=Math.min(H(x,y),stairCap(x,y)); if(h<=0) continue; const mute=Math.hypot(x,y*1.02)>86, P2=(...a)=>{ if(!mute) put(...a); }; /* mute: the outermost columns would press on the back walkway (rail at 100); drawn but not placed, so the random stream stays the same */ const flat=inr(x,y,-70,16,-30,44)||inr(x,y,25,20,72,46)||inr(x,y,10,54,46,82)||inr(x,y,55,58,73,78)||inr(x,y,-17,24,-4,54); if(flat) h-=2.1;
  const low=Math.min(...[[G,0],[-G,0],[0,G],[0,-G]].map(([a,b])=>H(x+a,y+b))), z0=-11, n=Math.max(1,Math.round((h-z0)/17)), hh=(h-z0)/n; for(let k=n-1;k>=0;k--){ if(z0+(k+1)*hh<low-15&&low>0) break; const c=pick(CK),s=CL[c],w=(14.5+R()*2.5); P2(c,[x+jit(.5),y+jit(.5),z0+k*hh],pick([0,1,2,3])*Math.PI/2+jit(.14),[w/s[0],w/s[1],hh*1.05/s[2]]); }
   if(!flat){ P2('Grass'+(1+gk++%3),[x,y,h+.35],jit(3),[1.02+R()*.12,1.02+R()*.12,1.5]); if(R()<.42) P2('Palm'+pick([1,2,3]),[x+jit(2),y+jit(2),h],R()*6.28,.95+R()*.3);
     // flowers only on the middle of a grass cap (cap top is about h+2), never at its rim
     for(let q=0;q<3;q++) if(R()<.8){ const k=pick(['Bush1','Bush2','Bush1','Flower']), jx=jit(6), jy=jit(6), rot=R()*6.28, sc=1.2+R()*.8, fl=k==='Flower'; if(fl&&gk%3!==1) continue; /* thin: one grass cap in three keeps its flowers */ P2(k,[x+jx*(fl?.5:1),y+jy*(fl?.5:1),fl?h+1.9:h+.2],rot,sc); } } }
// blocks over and beside the cave
for(const [c,x,y,z,s] of [['Cliff5',15,25,19,[1.5,1.1,1.35]],['Cliff5',15,39,19,[1.5,1.2,1.4]],['Cliff3',1.5,27,-8,[.6,.8,1.8]],['Cliff3',15,31,32,[1.6,1.3,.85]],['Cliff6',-21,27,-9,[1,1,2.45]],['Cliff6',-29.5,24,-9,[.9,1,1.5]]]) put(c,[x,y,z],0,s);
put('Cliff3',[60,65,-9],0,[1,1,2.42]); put('Grass3',[15,28,46.4],0,[1.1,1.2,1]); put('Grass2',[16,21.5,32],0,[1.3,.5,1]); put('CaveShell',[15,18,5]); put('CaveSpring',[19.6,22.5,5]); /* the Spirit Spring pool, right of the walk to the kiosk (x 15) */
for(const [x,y,s] of [[9.5,36,1],[20,38,1.25],[15,41,1.5],[10,28,.7],[21,30,.8]]) put('CrystalSmall',[x,y,5],x,s); spot('Draws',[12,28,5],{screen:'Draws',label:'Draws',talk:true}); spot('Spirits',[18,28,5],{screen:'Spirits',label:'Spirits',talk:true}); spot('CaveGlow',[15,34,11]);
// vines, bushes and stones on the cliff fronts
for(const [x,y,z] of [[-25,19,30],[-19,20.5,41],[3,20,43],[8,18.6,31],[22,18.4,30],[-52,16.4,20],[-38,16.4,20],[44,20.4,20],[62,20.4,20],[30,50,44],[18,49.6,44],[-33,19,41],[12,19.4,45],[20,19.4,45],[-60,16.2,20],[36,20.2,20],[54,20.2,20],[2,20,26]]) put('VinesHang',[x,y,z],0,[1.5,1.5,1.3]);
for(let i=0;i<26;i++){ const th=(95+170*i/25)*Math.PI/180; put('Boulder'+(1+i%3),polar(th,83+jit(3),0,-6),R()*6,1.5+R()*.6); } // ring pulled in from 91 so no stone touches the back walkway
for(const [x,y,keep] of [[-31,10,0],[-34,13,0],[-70,10,1],[-74,2,1],[-75,-8,1],[73,8,1],[74,-2,1],[-25,22,1],[1,16,0],[-22,14,1]]){ const k='Boulder'+pick([1,3]), rot=R()*6, sc=1.3+R()*.4; if(keep) put(k,[x,y,-3],rot,sc); } /* audit 2026-12-26: they poked through the deck and the planters */
for(const [x,y,k] of [[-30,8,'Bush1'],[-52,8,'Flower'],[-33,-32,'Flower'],[30,-30,'Bush1'],[60,10,'Bush1'],[-57,-32,'Bush2'],[38,10,'Bush2'],[54,12,'Flower'],[-20,-66,'Bush1'],[20,-66,'Flower'],[-32,12,'Flower'],[-40,13,'Bush1'],[-47,13,'Bush2'],[50,15,'Bush1'],[46,11,'Flower'],[33,23,'Bush1']]) { const rot=R()*6; if(k!=='Flower'){ put('Planter',[x,y,5],rot,1.6); put(k,[x,y,6.9],rot,.95); } } /* flowers lay on the deck: dropped. Deck plants stand in planters (look-check 2026-12-21) */ for(const [x,y,k] of [[-34,12,1],[-60,10,3],[60,14,2],[38,14,1]]){ const rot=R()*6; put('Planter',[x,y,5],rot,1.4); put('Palm'+k,[x,y,6.6],rot,1.1); }
for(const [x,y,z] of [[-66,24,22],[-33,40,22],[34,42,22],[68,30,22],[14,78,48],[42,78,48]]) put('Palm'+pick([1,2]),[x,y,z],R()*6,.9);
// fish under the clear water
for(let i=0;i<12;i++) put('FishShadow',[jit(18),-6+jit(15),-2.4-R()*2],R()*6,.45+R()*.4); for(let i=0;i<16;i++){ const th=jit(.9); put('FishShadow',polar(th,125+R()*60,0,-3),R()*6,.6+R()*.8); }

// ---- eight home islands
const PALMS=[[[-25,2],[24,16],[-22,24]],[[24,14],[-26,-12],[4,27]],[[24,14],[-25,-14],[0,24]],[[23,15],[5,26],[-31,-6]],[[24,15],[-26,0],[2,29]],[[24,14],[-26,-12],[4,28]],[[24,15],[-26,-13],[3,27]],[[24,14],[-27,2],[5,27]]];
// every plot is the same island (user rule 2026-12-21): one Isle piece, one dressing, the same random draws on each plot
const NR0=NR;
for(let i=1;i<=8;i++){ area='Plot'+i; const PR=rng(190), R=PR, pick=a=>a[Math.floor(PR()*a.length)], jit=k=>(PR()-.5)*2*k;
  const th=i*SLOT, at=(x,y,z=0)=>polar(th,190-y,x,z), yaw=th; put('Isle',at(0,0),yaw); const TC=[0,4]; /* no hut (user rule 2026-12-21): one big aquarium in the middle of the island (lib-tank.js, 30 x 18 studs) */ put('TankReef',at(TC[0],TC[1],3),yaw,1,{glass:true}); put('Dock',at(0,-24),yaw); put('SignPlot',at(6.5,-20,3),yaw,1,{plot:i});
  PALMS[0].forEach(([x,y],k)=>put('Palm'+(1+k%3),at(x,y,2.4),yaw+R()*6,.9+R()*.2)); for(const [x,y,k] of [[24,-7,'Bush1'],[21,9,'Flower'],[-20,-16,'Bush2'],[-18,4,'Flower'],[13,-16,'Bush1']]) put(k,at(x,y,2.8),yaw+R()*6,.9);
  // rocky rim with grass, as painted: around the back and sides, open at the front (dock) and at the bridge landing
  for(let k=0;k<26;k++){ const ang=k/26*TAU; const deg=ang*180/Math.PI; if(deg<25||deg>155) continue; if(Math.abs(deg-64)<13) continue; const rr=43+jit(2.5), x=Math.cos(ang)*rr, y=Math.sin(ang)*rr, hgt=deg>20&&deg<160?6+R()*4:3.5+R()*3, c=pick(CK), s=CL[c], w=10+R()*3, shut=Math.abs(deg-64)<21 /* the bridges to islands 1 and 8 come in at a slant and would land on the block at 83 degrees; kept open on every plot so all plots match */, PP=(...a)=>{ if(!shut) put(...a); }; const rk=1+k%4, rs=.9+R()*.35; PP('RimRock'+rk,at(x,y,0),yaw+ang+Math.PI/2+jit(.3),rs); /* look-check 2026-12-21: was a stretched Cliff block with a flat Grass lid */ if(R()<.55){ const kk=pick(['Bush1','Bush2','Flower']), rot=yaw+R()*6; if(kk!=='Flower') PP(kk,at(x*.8,y*.8,2.4),rot,1.1); } }
  for(const [x,y] of [[-28,-30],[22,-32],[-36,-20],[34,-22],[-42,-4],[44,-6],[-40,10],[42,12],[-27,-44],[27,-44]]) put('Boulder'+pick([1,2,3]),at(x+jit(2),y+jit(2),-2.5),yaw+R()*6,1.3+R()*.9);
  for(const [x,y,k] of [[-14,-12,'Bush1'],[16,-14,'Flower'],[26,4,'Bush1'],[-26,10,'Bush2'],[-24,-6,'Flower']]) put(k,at(x,y,3),yaw+R()*6,1.1);
  { const r1=R()*6, r3=R()*6; put('Boulder1',at(29,-12,-1),yaw+r1,1.4); put('Boulder3',at(-30,-8,-1.6),yaw+r3,1.2); } put('BarrelSet',at(21,-3,3),yaw,.9);
  // look-check 2026-12-21: the sand round the tank was bare. Lamps by the dock path, a crate corner, plants hugging the tank, a few stones and a palm.
  put('LampPost',at(-5,-20,2.6),yaw); put('LampPost',at(-5,-9,3),yaw); put('CratesStack',at(-12,-19,2.7),yaw+.3,.9); put('NetCrate',at(-15,-15,2.8),yaw-.4);
  for(const [x,y,k,sc] of [[-19.5,-3,'Bush2',.8],[19,-10,'Bush1',.8],[-19.5,14,'Bush1',.9],[19.5,15,'Bush2',.8],[-9,17,'Flower',1.1],[9,18,'Flower',1],[-9,-13,'Flower',1],[14,-9,'Flower',.9],[0,19,'Bush1',1.2]]) put(k,at(x,y,3),yaw+R()*6,sc);
  for(const [x,y,sc] of [[-28,18,1.1],[27,22,.9],[-20,-26,.8],[32,-4,1]]) put('Boulder'+pick([1,2,3]),at(x,y,1),yaw+R()*6,sc);
  put('Palm2',at(-29,-14,2.2),yaw+R()*6,1);
  spot('Home',at(9,-17,3),{plot:i,yaw}); spot('Tank',at(TC[0],TC[1]-17,3),{plot:i,yaw,screen:'Tank',label:'Your tank'}); spot('Line',at(0,-59,4),{plot:i,yaw,size:[16,3]}); spot('Fish',at(TC[0],TC[1],3),{plot:i,yaw,box:true});
  // bridge from the hub to the back of the island
  bridge(ISLE(i),HUBEND[i]);
}
while(NR<NR0+1020) R(); // the old per-plot loop drew 1020 numbers: keep the rest of the map where it was
// ---- reef near the front, buoys and ramps in every lane, landmarks between lanes
area='Reef'; const CORAL={CoralPink:6,CoralOrange:5.6,CoralViolet:6.6}; /* piece heights from the meshes (5.7, 5.4, 6.3) plus a little; the top of every coral stays 1.2 studs under the water */ for(let i=0;i<120;i++){ const s=R()<.5?-1:1, th=s*(.14+R()*.5), d=165+R()*125; if(Math.abs(Math.abs(th)-SLOT)<.22&&d<262) continue; { const k=pick(['CoralPink','CoralOrange','CoralViolet']), rot=R()*6, sc=1+R()*1.1; put(k,polar(th,d,0,Math.min(-10,-1.2-CORAL[k]*sc)),rot,sc); } } for(let i=1;i<=8;i++) for(let k=0;k<9;k++){ const a=R()*6.28,[x,y]=[Math.cos(a)*(44+R()*7),Math.sin(a)*(44+R()*7)]; if(y<-20&&Math.abs(x)<14||y>26) continue; { const k=pick(['CoralPink','CoralOrange','CoralViolet']), rot=R()*6, sc=.9+R()*.6; put(k,polar(i*SLOT,190-y,x,Math.min(-10.5,-1.2-CORAL[k]*sc)),rot,sc); } }
area='Lanes'; const RAR=[[360,'#6fd06a'],[510,'#4aa8ff'],[660,'#b565f2'],[810,'#ffb02e'],[1010,'#ff4d6d']]; for(let i=0;i<9;i++){ for(const [d,c] of RAR) for(const s of [-1,1]) put('Buoy',polar(i*SLOT,d,s*17),R()*6,1.35,{tint:c}); put('Ramp',polar(i*SLOT,435,i%2?30:-30),i*SLOT+Math.PI,1.15); put('Ramp',polar(i*SLOT,740,i%2?-32:32),i*SLOT+Math.PI,1.3); }
area='Far'; const deg=Math.PI/180, far=(p,a,d,r=0,s=1,z=0)=>put(p,polar(a*deg,d,0,z),r,s);
for(const [a,d,k] of [[262,400,3],[256,440,2],[98,400,2],[104,445,3],[218,470,2],[142,470,1],[58,430,1],[302,430,4],[20,440,3],[340,440,4]]) far('Mangrove'+k,a,d,a,1.25);
for(const [a,d,k,r] of [[222,600,1,2.2],[216,690,3,.7],[260,620,2,1],[100,620,1,4],[340,600,3,.5],[60,610,2,2.6]]) far('Wreck'+k,a,d,r,1.35);
for(const a of [200,80,320]) far(a===80?'WhaleBones2':'WhaleBones',a,745,(a+90)*deg,a===80?1.6:1.35);
for(const [a,d,k] of [[141,860,1],[137,925,2],[146,935,2],[100,900,2],[180,960,1],[300,890,1],[20,900,1],[260,930,2]]) far('Crystals'+k,a,d,a,1.8);
for(const [a,d] of [[138,1110],[244,1120],[20,1110]]){ far('Whirlpool',a,d,0,1.5,.3); const c=polar(a*deg,d); for(let k=0;k<5;k++){ const q=k/5*TAU+a; put('Tentacle'+(1+k%2),[c[0]+Math.cos(q)*(34+k*5),c[1]+Math.sin(q)*(34+k*5),-3],q+Math.PI/2,2+k%3*.35); } }
for(let i=0;i<9;i++) far('IcePeak'+(1+i%2),i*40+20,1420+jit(60),(i*40+20)*deg+i*1.7,1.35*(.7+((i*53)%10)*.09),-6); /* look-check 2026-12-21: the two peak models read as copies, so sizes and turns differ */ far('Gate',180,1150,0,1.5);
for(let i=0;i<26;i++){ const a=(i*13.85+7)%360; if(Math.abs(((a+20)%40)-20)<6) continue; far(i===3||i===11||i===19?'SeaArch':'SeaRock',a,330+((i*97)%620),i,1+R()); }

// greenery between the stones at the water line, all round the mountain
area='Hub'; for(const [x,y,z,k] of [[-24,18,1.5,'Bush1'],[-21,12,2,'Bush2'],[2,13,2.5,'Bush1'],[5,17,5,'Bush1'],[25,22,5,'Bush2'],[-27,15,3,'Bush1'],[8,20,14,'Bush1'],[23,21,15,'Bush2'],[-20,23,20,'Bush1'],[1,22,26,'Bush2'],[10,20,32,'Bush1'],[21,20,32,'Bush1'],[-27,20,27.7,'Bush2'],[-68,15,12,'Bush2'],[70,18,12,'Bush2'],[40,19,12,'Bush1'],[57,19,12,'Bush2'],[-45,15,12,'Bush1'],[-35,15,12,'Bush2']]) put(k,[x,y,z],R()*6,1.5); for(let i=0;i<30;i++){ const th=(92+176*i/29)*Math.PI/180; put(pick(['Bush1','Bush2','Bush1']),polar(th,88+jit(3),0,2+R()*7),R()*6,1.5+R()*.7); }
// throwing lines on the two public docks
spot('Line',[-40,-102.6,5],{yaw:0,size:[42,3]}); spot('Line',[52,-96.6,5],{yaw:0,size:[62,3]}); spot('Spawn',[0,-134,5]);

// dress the plaza: stalls of goods along the edges, planters and benches, so it reads busy like the painting
area='Hub'; for(const [k,x,y,r] of [['CratesStack',-56,-60,.3],['BarrelSet',-60,-50,0],['FishCrate',-52,-62,1],['NetCrate',-46,-64,.2],['CratesStack',56,-60,-.3],['BarrelSet',60,-48,0],['FishCrate',52,-63,.5],['NetCrate',44,-64,-.4],['FishCrate',-14,-58,.3],['FishCrate',14,-58,-.3],['BarrelSet',-24,-46,0],['CratesStack',24,-46,.2],['NetCrate',-36,-42,1],['BarrelSet',38,-40,0],['FishCrate',-60,-38,.2],['CratesStack',-48,-36,1.4],['BarrelSet',-30,4,0],['FishCrate',30,-2,.6],['TableSet',-48,-50,0],['TableSet',36,-56,1],['NetCrate',-5.5,-116,0],['BarrelSet',-60,-72,0],['CratesStack',-80,-74,.4],['FishCrate',30,-72,.2],['NetCrate',82,-76,1]]) put(k,[x,y,5],r);
for(const [x,y] of [[-40,-62],[-28,-52],[28,-52],[40,-62],[-8,-62],[8,-62],[-52,-44],[52,-44],[0,-46]]) { const k=pick(['Bush1','Flower','Bush2']), rot=R()*6; if(k!=='Flower'&&!(x===0&&y===-46)){ put('Planter',[x,y,5],rot,1.5); put(k,[x,y,6.8],rot,.9); } } /* flowers on the deck dropped; none right in front of the leaderboards */

