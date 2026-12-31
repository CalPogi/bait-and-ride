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
  for(let k=0;k<n;k++) put(k?'BridgeSpan':'BridgeRamp',[B[0]+ux*L*k/n,B[1]+uy*L*k/n,0],yaw,[1,L/n/24,1]); for(let k=0;k<=n;k++) put('BridgePost',[B[0]+ux*L*k/n,B[1]+uy*L*k/n,0],yaw); put('BridgeEnd',[A[0],A[1],0],yaw); }
// the ring walkway round the back: 13 straight boards from 80 to 292 degrees; ringPt follows the straight edge of the nearest board
const D=Math.PI/180, RA=80, RB=292, RN=13, cen=i=>RA+(RB-RA)*(i+.5)/RN;
const ringPt=(a,R)=>{ const i=Math.min(RN-1,Math.max(0,Math.round((a-RA)/(RB-RA)*RN-.5))); return polar(a*D,R/Math.cos((a-cen(i))*D)); };
const arc=(a0,a1,R)=>{ const st=(RB-RA)/RN, /* whole boards: corners only at the joints */ s=Math.sign(a1-a0), p=[ringPt(a0,R)]; for(let a=RA+st*Math.floor((a0-RA)/st+(s>0?1:0)+1e-6*s);s*(a1-a)>1e-6;a+=s*st) if(s*(a-a0)>1e-6) p.push(ringPt(a,R)); p.push(ringPt(a1,R)); return p; };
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
rail([[8.6,-67.4],[18.6,-67.4],[18.6,-97.4],[77.40,-97.4],[85.4,-86.51],[85.4,-68.6],[63.4,-68.6],[63.4,18]],5,{lampEvery:4,open:[[81.37,-92.0,3.5,'none'],[63.4,-18,3.8,'lamp']]});
rail([[-27.6,17],[-27.6,-30.6],[27.6,-30.6],[27.6,11]],5,{open:[[0,-30.6,4.6,'lamp']]});
// rope rails along the cave pier and its landing; the cave plank side stays open
rail([[-4.1,-30],[-4.1,13.4],[7.4,13.4]],5,{gap:9}); rail([[4.1,-30],[4.1,4.6],[21.4,4.6],[21.4,13.6]],5,{gap:9});
rail([[-30.6,43],[-30.6,16.6],[-55.5,16.6]],22,{kind:'RailPost',gap:11}); rail([[-64.5,16.6],[-69.6,16.6],[-69.6,43]],22,{kind:'RailPost',gap:11}); rail([[25.6,45],[25.6,20.6]],22,{kind:'RailPost',gap:11}); rail([[35.5,20.6],[71.4,20.6],[71.4,45]],22,{kind:'RailPost',gap:11});
rail([[10.6,81],[10.6,54.6],[45.4,54.6],[45.4,69]],48,{kind:'RailPost',gap:11,open:[[45.4,69,3.6,'none'],[10.6,68,5.5,'lamp']]}); rail([[45.4,69],[45.4,81.4],[10.6,81]],48,{kind:'RailPost',gap:11,open:[[45.4,69,3.6,'none']]}); /* both end at the StairsC mouth, on the stair's own posts */
rail([[57.6,73],[68.4,73],[68.4,64.6]],37,{kind:'RailPost',gap:11}); rail([[60.1,62.6],[57.6,62.6],[57.6,64.61]],37 /* .01 more than 2, or the post merges away */,{kind:'RailPost',gap:11}); // the landing; StairsB arrives and StairsC leaves through the gaps
// walkway round the back
area='Ring'; for(let i=0;i<RN;i++){ const th=cen(i)*D; put('Walk24',polar(th,104,i?0:-1.47,(i%2)*.06-.03),th+Math.PI/2,[1,i?1.253:1.372,1]); } /* board 0 reaches back to the right walkway */
// one railing: right walkway's south side, round the outside, across the far end, back round the inside, right walkway's north side
rail([[63.4,-21.8],[103,-21.8],...arc(80.5,RB,107.6),...arc(RB,82,100.4),[99.2,-14.2],[63.4,-14.2]],5,{lampEvery:5,open:[...[2,3,4,5,6,7].map(i=>[...HUBEND[i],3.5,'none']),[...ringPt(280.2,100.4).slice(0,2),3.8,'lamp']]});
put('Walk40',[83.5,-18,0],Math.PI/2,[1,1.02,1]); put('Walk40',[-83.5,-18,0],Math.PI/2,[1,1.02,1]); rail([[-63.4,-21.8],[-99,-21.8]],5); rail([[-63.4,-14.2],[-99.6,-14.2]],5);

// ---- hub places
area='Hub';
put('RodShop',[-42,-9,5]); spot('Shop',[-42,-22,5],{screen:'Shop',label:'Rods and bait',spot:'Shop',talk:true});
put('FishMarket',[48.5,-8,5]); spot('Bag',[48,-19,5],{screen:'Bag',label:'Sell fish',spot:'Sell',talk:true});
put('SurfShack',[50,34,22]); spot('Surf',[50,24,22],{screen:'Surf',label:'Rides',spot:'Surf',talk:true});
put('GiftHut',[-46,33,22]); spot('Daily',[-50,24,22],{screen:'Daily',label:'Daily gift and bounties',talk:true}); spot('Rewards',[-41,24,22],{screen:'Rewards',label:'Rewards and codes',talk:true});
put('Lighthouse',[28,68.7,48]); /* the same room in front and behind */ spot('Rebirth',[41.9,69.1,48],{screen:'Rebirth',label:'Rebirth',talk:true});
// stall keepers (user ask 2026-12-21: every stall has someone to talk to, standing inside it, on a Roblox character).
// build.luau dresses a Roblox R15 rig from shared/Data/Npcs.luau at each Npc spot; `at` is the floor under their feet, yaw 0 faces the stall front (-y).
// The lighthouse and the cave have no stall, so each gets a small kiosk with the keeper inside.
put('KioskLight',[38.5,75.2,48],.5); put('KioskCave',[15,33.4,5]);
// each stands on a hidden step about a stud up, so they show from the waist up over the counter
for(const [k,p,yaw] of [['Rod',[-36.8,-13.7,6.1]],['Sell',[48.5,-3.8,6.3]],['Surf',[49.8,29.8,22.6]],['Gift',[-46,30.4,23.1]],['Rebirth',[38.21,75.73,48.9],.5],['Cave',[15,34,5.9]]]) spot('Npc',p,{npc:k,yaw:yaw||0});
// walkability (user ask 2026-12-26): furniture stands along the rails, the middle of every deck stays open
put('TikiBar',[-76,-78,5]); put('TableSet',[-25,-79,5]); put('TableSet',[-25,-92,5],1); put('TableSet',[25,-77,5],2);
// positive r turns the board's front (-y) toward +x; each prompt spot is 6 studs out along that front
// 2.4 times the first size (user, 2026-12-26: "too small", twice). Two flank the cave pier, in front of the lagoon, so both shops and the walkways stay open (Kiel, 2026-12-26: "almost covered the way"); the third stands on the right front deck with its back to the sea.
[[[-18.5,-34.4,5],.22,[-17.2,-40.3,5],'heaviest','Heaviest Catch','#f5b02e'],[[18.5,-34.4,5],-.22,[17.2,-40.3,5],'robux','Robux Spent','#f06fb0'],[[44,-90,5],-2.62,[41,-84.8,5],'tank','Richest Tank','#35b6b4']].forEach(([at,r,sp,id,title,color])=>{ put('BoardFrame',at,r,2.4,{board:{id,title,color}}); spot('Leaderboards',sp,{screen:'Leaderboards',label:'Top 100'}); });
put('Ferry',[74.5,-46,0]); put('Rowboat',[14,-18,.35],.8); put('Rowboat',[-101,-84,.35],.3); put('Rowboat',[-74,-50,.35],.15); /* was (42,-111): right in front of the fishing spot */
for(const s of [-1,1]) put('BannerPost',[s*7.2,-125.2,5],s<0?Math.PI:0); /* the cloth hangs outside the pier */
for(const p of [[-33,20,22],[69,23,22],[37.4,20.8,22],[13,57,48]]) put('LampTall',p);
for(const [k,x,y,z,r] of [['NetCrate',-6,-147,5,.3],['LifeRing',-8.4,-139,6,1.57],['LifeRing',8.4,-96,6,1.57],/* a fish crate at (30,-24) stood in front of the right staircase */ ['CratesStack',-66,40,22,.2]]) put(k,[x,y,z],r);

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
// the lookout (Kiel, 2026-12-27: "a better view here so players can hang out"): a deck west of the lighthouse, flush with the Summit, with a nose over the waterfall.
// The hill under and round it is cut down to LOOKH and dressed by its own loop below; the old loop still draws its random numbers there, so the rest of the map stays where it was.
const inLook=(x,y)=>x>-43&&x<(y>80?12:10)&&y>(x<-29?49:29)&&y<87&&!inr(x,y,-18,28,-3,49), LOOKC=[], LOOKH=(x,y)=>y<52?(x>-19&&x<-2?41.5:43.3):x<-31?42.5:y>82?40:45, byDeck=(x,y,m)=>inr(x,y,-33-m,54-m,46+m,82+m)||inr(x,y,-20-m,34-m,-1+m,54); /* byDeck: a plant this close would lean over the planks */
const G=10.5; let gk=0; const R2=rng(1505); /* the extra lower blocks (H15) draw from their own stream */ const nearTop=(px,py)=>Math.hypot(Math.max(10-px,0,px-46),Math.max(54-py,0,py-82))<=4; /* within 4 of the Summit deck */ for(let gy=19;gy<96;gy+=G) for(let gx=-84;gx<=84;gx+=G){ const x=gx+jit(1.3)+(Math.round(gy/G)%2)*G/2, y=gy+jit(1.3); let h=Math.min(H(x,y),stairCap(x,y)); if(h<=0) continue; const look=inLook(x,y); if(look) LOOKC.push([x,y]); const mute=look||Math.hypot(x,y*1.02)>86, P2=(p,at,...a)=>{ if(!mute&&!(p.startsWith('Palm')&&at[0]<14&&at[1]>44&&at[2]>27)) put(p,at,...a); }; /* palms round the lookout that would stand in its view are left out */ /* mute: the outermost columns would press on the back walkway (rail at 100); drawn but not placed, so the random stream stays the same */ const flat=inr(x,y,-70,16,-30,44)||inr(x,y,25,20,72,46)||inr(x,y,10,54,46,82)||inr(x,y,55,58,73,78)||inr(x,y,-17,24,-4,54); if(flat) h-=2.1;
  const nb=[[G,0],[-G,0],[0,G],[0,-G]].map(([a,b])=>{ const nx=x+a, ny=y+b, v=H(nx,ny); return [v,Math.hypot(nx,ny*1.02)>86?0:Math.min(v,stairCap(nx,ny))]; }), low0=Math.min(...nb.map(q=>q[0])), low=Math.min(...nb.map(q=>q[1])), /* low0: the old reach; low: a muted or stair-cut neighbour really is lower */ z0=-11, n=Math.max(1,Math.round((h-z0)/17)), hh=(h-z0)/n; for(let k=n-1;k>=0;k--){ if(z0+(k+1)*hh<low-15&&low>0) break; const r=z0+(k+1)*hh<low0-15&&low0>0?R2:R, pk=a=>a[Math.floor(r()*a.length)], jt=q=>(r()-.5)*2*q, c=pk(CK),s=CL[c],w=(14.5+r()*2.5); P2(c,[x+jt(.5),y+jt(.5),z0+k*hh],pk([0,1,2,3])*Math.PI/2+jt(.14),[w/s[0],w/s[1],hh*1.05/s[2]]); }
   if(!flat){ const fr=gy===19?.8:1; P2('Grass'+(1+gk++%3),[x,y,h+1.1],jit(3),[(.88+R()*.1)*fr,(.88+R()*.1)*fr,1.5]); if(R()<.42){ const p='Palm'+pick([1,2,3]), at=[x+jit(2),y+jit(2),h], rot=R()*6.28, sc=.95+R()*.3; if(stairCap(x,y)===Infinity&&!nearTop(at[0],at[1])) P2(p,at,rot,sc); }
     // flowers only on the middle of a grass cap (cap top is about h+2), never at its rim
     for(let q=0;q<3;q++) if(R()<.8){ const k=pick(['Bush1','Bush2','Bush1','Flower']), jx=jit(6), jy=jit(6), rot=R()*6.28, sc=1.2+R()*.8, fl=k==='Flower'; if(fl&&gk%3!==1) continue; /* thin: one grass cap in three keeps its flowers */ { const f=fl?.5:1, qx=x+jx*f, qy=y+jy*f; if(nearTop(qx,qy)||!fl&&qx>30&&qx<74&&qy>20&&qy<50) continue; } /* nothing grows up through the summit or right terrace deck */ P2(k,[x+jx*(fl?.5:1),y+jy*(fl?.5:1),fl?h+1.9:h+.9],rot,sc); } } }
{ const PALMA={Palm1:rng(4)()*6.28,Palm2:rng(9)()*6.28,Palm3:rng(15)()*6.28}; /* the way each palm model leans, so these can lean off the deck */ const r=rng(2712), pk=a=>a[Math.floor(r()*a.length)], jt=q=>(r()-.5)*2*q; let g=0; // the hill round the lookout
  for(const [x,y] of LOOKC){ const h=LOOKH(x,y), under=inr(x,y,-31,52,10,82), edge=x<-30||y>76||y<42, n=3, z0=-11, hh=(h-z0)/n; for(let k=n-1;k>=(edge?0:n-1);k--){ const c=pk(CK), q=CL[c], w=14.8+r()*2; put(c,[x+jt(.5),y+jt(.5),z0+k*hh],pk([0,1,2,3])*Math.PI/2+jt(.14),[w/q[0],w/q[1],hh*1.05/q[2]]); }
    if(under) continue; put('Grass'+(1+g++%3),[x,y,h+1.1],jt(3),[.9+r()*.1,.9+r()*.1,1.3]); for(let k=0;k<2;k++) if(y<52||x<-34||y>84){ const fl=k===1, name=fl?'Flower':pk(['Bush1','Bush2']), at=[x+jt(fl?2.5:5),y+jt(fl?2.5:4),fl?h+1.9:h+.9], rot=r()*6, sc=fl?1.1:.85+r()*.3; if(!byDeck(at[0],at[1],fl?2.6:h>41?3.4:0)) put(name,at,rot,sc); } }
  for(const [k,x,y,z,s,to] of [['Palm1',-28,44,43.5,1.05,2.6],['Palm3',-39,60,42.7,.95,3.1],['Palm2',-39,79,42.7,1.15,2.8],['Palm2',8.6,41,43.5,1,0]]) put(k,[x,y,z],to-PALMA[k],s); }
put('Lookout',[0,0,0]);
rail([[10.6,81.4],[-26.2,81.4],[-32.4,74.8],[-32.4,60.2],[-26.8,54.6],[-19.4,54.6],[-19.4,39.2],[-15.3,34.6],[-5.7,34.6],[-1.6,39.2],[-1.6,54.6],[10.6,54.6]],48,{kind:'RailPost',gap:10});
// spacing (Kiel, 2026-12-27): the lights hang 13 studs up on footings, over the fire; the benches stand inside the ropes; at least 2 studs between any two things
{ const X=-14, Y=67.5; put('FestoonLights',[X,Y+.5,51.9],0,[1,1,1.2]); for(const i of [-1,1]) for(const j of [-1,1]) put('PierPostPlain',[X+i*11,Y+.5+j*10.5,48],i+j); // footings: each pole stands on a post
  put('FirePit',[X,Y,48]); for(const a of [0,115,-115]){ const t=a*D; put('LogBench',[X-Math.sin(t)*7.5,Y+Math.cos(t)*7.5,48],t); } }
put('SwingBench',[4,75,48],Math.PI); put('Hammock',[-29,67.5,48],-Math.PI/2);
put('Telescope',[-10.5,37.6,48]); for(const s of [-1,1]) put('DeckBench',[-10.5+s*6,46.6,48],-s*Math.PI/2);
for(const [x,y,k,q,r] of [[6.4,58.7,'Bush1',1,0],[-27.2,76.1,'Bush1',.6,-.817]]){ put('Planter',[x,y,48],r,q); /* the planter has its own bush */ }
// blocks over and beside the cave
for(const [c,x,y,z,s] of [['Cliff5',15,25,19,[1.15,1.1,1.35]],['Cliff5',15,39,19,[1.15,1.2,1.4]],['Cliff3',1.5,27,-8,[.6,.8,1.8]],['Cliff3',15,31,32,[1.6,1.3,.85]],['Cliff6',-21,27,-9,[1,1,2.45]],['Cliff6',-29.5,24,-9,[.9,1,1.32]]]) put(c,[x,y,z],0,s);
put('Cliff3',[60,65,-9],0,[1,1,2.42]); put('Grass3',[15,28,46.4],0,[1.1,1.2,1]); put('Grass2',[16,21.5,32],0,[1.3,.5,1]); put('CaveShell',[15,18,5]); put('CaveSpring',[19.6,22.5,5]); /* the Spirit Spring pool, right of the walk to the kiosk (x 15) */
for(const [x,y,s] of [[15,41,1.5],[8.8,23.5,.45],[22,29.5,.45]]) put('CrystalSmall',[x,y,5],x,s); spot('Draws',[12,28,5],{screen:'Draws',label:'Draws',talk:true}); spot('Spirits',[18,28,5],{screen:'Spirits',label:'Spirits',talk:true}); spot('CaveGlow',[15,34,11]);
// vines, bushes and stones on the cliff fronts
for(const [at,sc] of [[[9.6,22.5,44.5],[1.45,1.5,1.3]],[[19.6,22.5,44.5],[1.45,1.5,1.3]],[[-21.3,22.1,43.5],[1,1.2,1.3]],[[12.3,17.2,31.5],[1.2,1.2,.7]],[[20.2,17.2,31.5],[1.1,1.2,.7]],[[22,52.3,45.6],[1.35,1.4,1.1]],[[42,51.6,39.5],[1.35,1.4,1.1]],[[39.5,22.7,20.2],[1,1.2,1.2]]]) put('VinesHang',at,0,sc);
for(let i=0;i<26;i++){ const th=(95+170*i/25)*Math.PI/180; put('Boulder'+(1+i%3),polar(th,83+jit(3),0,-5),R()*6,[2.2,3.2,1.7][i%3]*(.92+R()*.16)); } // ring pulled in from 91 so no stone touches the back walkway
for(const [x,y,keep] of [[-31,10,0],[-34,13,0],[-70,10,1],[-74,2,1],[-75,-8,1],[73,8,1],[74,-2,1],[-25,22,1],[1,16,0],[-22,14,1]]){ const k='Boulder'+pick([1,3]), rot=R()*6, sc=1.3+R()*.4; if(keep) put(k,[x,y,-3],rot,sc); } /* audit 2026-12-26: they poked through the deck and the planters */
for(const [x,y,k] of [[-32.5,6,'Bush1'],[-52,8,'Flower'],[-33,-32,'Flower'],[34,-31,null],[58,7,'Bush1'],[-57,-32,'Bush2'],[38,10,null],[54,12,'Flower'],[-24.5,-62,null],[20,-66,'Flower'],[-32,12,'Flower'],[-40,13,null],[-47,13,null],[50,15,null],[46,11,'Flower'],[33,23,null]]) { const rot=R()*6; /* null: entry dropped, its draw kept */ if(k&&k!=='Flower'){ put('Planter',[x,y,5],rot,1.6); } } /* flowers lay on the deck: dropped. Deck plants stand in planters (look-check 2026-12-21) */ for(let i=0;i<4;i++) R(); // four palms in planters stood here (one grew through a staircase): their draws are kept
for(const [x,y,z] of [[-66,24,22],[-33,40,22],[34,42,22],[68,30,22],[14,78,null],[42.5,57.5,null]]) (z===null?()=>{}:put)('Palm'+pick([1,2]),[x,y,z],R()*6,.9); /* null: dropped, its fronds hung over the stair top in front of the rebirth kiosk; draws kept */
// fish under the clear water
for(let i=0;i<12;i++) put('FishShadow',[jit(18),-6+jit(15),-2.4-R()*2],R()*6,.45+R()*.4); for(let i=0;i<16;i++){ const th=jit(.9); put('FishShadow',polar(th,125+R()*60,0,-1.6),R()*6,.6+R()*.8); }

// ---- eight home islands (redesign 2026-12-27, Kiel: tanks higher, better placed, not cluttered)
// The tank stands on the sand along the left side, sideways to the dock and twice as high as before; its long glass looks at the one plank path, which runs straight from the dock to the bridge. The rest is open sand.
// Every plot is the same island (user rule 2026-12-21).
export const TANK={at:[-15,3],r:1.31,z:3}; // place and turn of the aquarium on the plot, height of the sand
// Sizes for the bigger islands proposed on 2026-12-31 (vault: Home island). [stretch across, stretch along, path piece, extras]; 'now' is the island in the game.
// The bridge end stays where it is, so an island grows sideways and out to sea, and its dock moves out with it. globalThis.ISLES picks a size for each plot (node-export.mjs --isles).
export const SIZES={now:[1,1,'IslePath',[]],s1:[1.15,1.15,'IslePath1',[]],s2:[1.25,1.3,'IslePath2',['fire']],s3:[1.33,1.45,'IslePath3',['fire','hammock']],s4:[1.4,1.6,'IslePath4',['fire','hammock','lights']],big:[1.4,1.6,'IslePath4',['fire']]};
const SIZE=i=>SIZES[globalThis.ISLES?.[i-1]??'now'], MID=i=>163+27*SIZE(i)[1]; // MID: from the middle of the map to the middle of plot i
const NR0=NR;
for(let i=1;i<=8;i++){ area='Plot'+i;
  const [sx,sy,path,extra]=SIZE(i), th=i*SLOT, yaw=th, at=(x,y,z=0)=>polar(th,MID(i)-y,x,z), wide=(x,y,z)=>at(x*sx,y*sy,z), hc=Math.cos(TANK.r), hs=Math.sin(TANK.r), on=(x,y,z=0)=>at(TANK.at[0]*sx+x*hc-y*hs,TANK.at[1]*sy+x*hs+y*hc,z), hy=yaw+TANK.r, dock=-24*sy, back=27*sy;
  put('Isle',at(0,0),yaw,sx===1?1:[sx,sy,1]); put('Dock',at(0,dock),yaw); put(path,at(0,0,TANK.z),yaw);
  put('TankReef',on(0,0,TANK.z),hy,1,{glass:true});
  put('SignPlot',at(8.6,dock+2.5,3),yaw+.15,1,{plot:i}); put('SignPlot',at(19.6,back-3.5,2.9),yaw+Math.PI+.15,1,{plot:i});
  for(const x of [-10.5,10.5]) put('LampPost',on(x,-13,2.8),hy);
  put('TableSet',wide(22,-13.5,2.8),yaw+.5); // a place to sit, on the open sand
  // three palms, each with one group of plants at its foot
  for(const [k,x,y,r,s] of [['Palm3',28,8,.9,1],['Palm2',25.5,12.5,3.4,1],['Palm1',-24.5,-21,2.4,1]]) put(k,wide(x,y,2.4),yaw+r,s);
  for(const [k,x,y,r,s] of [['Bush1',29.5,4.5,1,1.05],['Flower',24.6,7.6,2,1.05],['Bush2',-20.6,-22.8,3,1.05],['Flower',-27.4,-17.6,.5,1.05],['Bush1',-1.2,18.4,4,.9]]) put(k,wide(x,y,2.7),yaw+r,s);
  for(const [k,x,y,r,s] of [['Boulder3',35.5,1,1.2,1.15],['Boulder1',33.6,-5.2,2.6,1.1],['Boulder3',-31,-19,.4,1.1],['Boulder2',-34.6,-12.4,2,1.2]]) put(k,wide(x,y,-1),yaw+r,s);
  // what a grown island adds: pieces the game already has
  const fire=[17.6*sx,-1.5]; if(extra.includes('fire')){ put('FirePit',at(...fire,2.9),yaw); for(const a of [0,115,-115]){ const t=a*D+.35; put('LogBench',at(fire[0]-Math.sin(t)*7.2,fire[1]+Math.cos(t)*7.2,2.9),yaw+t); } }
  if(extra.includes('hammock')) put('Hammock',at(-13.5*sx,-17.6*sy,2.9),yaw+.2);
  if(extra.includes('lights')) put('FestoonLights',at(fire[0],fire[1],2.9),yaw,[1,1,1.2]);
  spot('Home',at(3,dock+7,3),{plot:i,yaw}); spot('Tank',on(0,-13.2,TANK.z),{plot:i,yaw:hy,screen:'Tank',label:'Your tank'}); spot('Line',at(0,dock-35,4),{plot:i,yaw,size:[16,3]}); spot('Fish',on(0,0,TANK.z),{plot:i,yaw:hy,box:true});
  // bridge from the hub to the back of the island
  bridge(ISLE(i),HUBEND[i]);
}
while(NR<NR0+1020) R(); // the old per-plot loop drew 1020 numbers: keep the rest of the map where it was
// ---- reef near the front, buoys and ramps in every lane, landmarks between lanes
area='Reef'; const CORAL={CoralPink:6,CoralOrange:5.6,CoralViolet:6.6}; /* piece heights from the meshes (5.7, 5.4, 6.3) plus a little; the top of every coral stays 1.2 studs under the water. The open reef keeps the -10 clamp: the sand there is -11.6 or lower, so unclamped corals float */ for(let i=0;i<120;i++){ const s=R()<.5?-1:1, th=s*(.14+R()*.5), d=165+R()*125; if(Math.abs(Math.abs(th)-SLOT)<.22&&d<262) continue; { const k=pick(['CoralPink','CoralOrange','CoralViolet']), rot=R()*6, sc=1+R()*1.1; put(k,polar(th,d,0,Math.min(-10,-1.2-CORAL[k]*sc)),rot,sc); } } for(let i=1;i<=8;i++) for(let k=0;k<9;k++){ const a=R()*6.28,[x,y]=[Math.cos(a)*(44+R()*7),Math.sin(a)*(44+R()*7)]; if(y<-20&&Math.abs(x)<14||y>26) continue; { const k=pick(['CoralPink','CoralOrange','CoralViolet']), rot=R()*6, sc=.8+R()*.3; put(k,polar(i*SLOT,190-y,x,-1.2-CORAL[k]*sc),rot,sc); } }
area='Lanes'; const RAR=[[360,'#6fd06a'],[510,'#4aa8ff'],[660,'#b565f2'],[810,'#ffb02e'],[1010,'#ff4d6d']]; for(let i=0;i<9;i++){ for(const [d,c] of RAR) for(const s of [-1,1]) put('Buoy',polar(i*SLOT,d,s*17,-1),R()*6,1.35,{tint:c}); put('Ramp',polar(i*SLOT,435,i%2?8:-8),i*SLOT+Math.PI,1.15); put('Ramp',polar(i*SLOT,[2,5,8].includes(i)?600:740,i%2?-8:8), /* 600 in the whale-bone lanes */i*SLOT+Math.PI,1.3); }
area='Far'; const deg=Math.PI/180, far=(p,a,d,r=0,s=1,z=0)=>put(p,polar(a*deg,d,0,z),r,s);
for(const [a,d,k] of [[262,400,3],[256,440,2],[98,400,2],[104,445,3],[218,470,2],[142,470,1],[58,430,1],[302,430,4],[20,440,3],[340,440,4]]) far('Mangrove'+k,a,d,a,1.25);
for(const [a,d,k,r] of [[222,600,1,2.2],[216,690,3,.7],[260,620,2,1],[100,620,1,4],[340,600,3,.5],[60,610,2,2.6]]) far('Wreck'+k,a,d,r,1.35,{3:-6,2:-4}[k]??0);
for(const a of [200,80,320]) far(a===80?'WhaleBones2':'WhaleBones',a,745,(a+90)*deg,a===80?1.6:1.35);
for(const [a,d,k] of [[141,860,1],[137,925,2],[146,935,2],[100,900,2],[188,960,1],[300,890,1],[20,900,1],[260,930,2]]) far('Crystals'+k,a,d,a,1.8);
for(const [a,d] of [[138,1110],[248,1120],[20,1110]]){ far('Whirlpool',a,d,0,1.5,.3); const c=polar(a*deg,d); for(let k=0;k<5;k++){ const q=k/5*TAU+a; put('Tentacle'+(1+k%2),[c[0]+Math.cos(q)*(34+k*5),c[1]+Math.sin(q)*(34+k*5),-3],q+Math.PI/2,2+k%3*.35); } }
for(let i=0;i<9;i++) far('IcePeak'+(1+i%2),i*40+20,1420+jit(60),(i*40+20)*deg+i*1.7,1.35*(.7+((i*53)%10)*.09),-6); /* look-check 2026-12-21: the two peak models read as copies, so sizes and turns differ */ far('Gate',180,1150,0,1.5);
for(let i=0;i<26;i++){ const a=(i*13.85+7)%360; if(Math.abs(((a+20)%40)-20)<6) continue; far(i===3||i===11||i===19?'SeaArch':i%2?'SeaRock2':'SeaRock',i===1?a-7:a,330+((i*97)%620),i,1+R()); }

// greenery between the stones at the water line, all round the mountain
area='Hub'; for(const [x,y,z,k] of [[-24,18,1.5,'Bush1'],[-21,12,2,'Bush2'],[2,13,2.5,null],[5,17,5,null],[25,22,5,null],[-27,15,3,'Bush1'],[8,20,14,null],[23,21,15,null],[-20,23,20,null],[1,22,26,null],[10,20,32,'Bush1'],[21,20,32,'Bush1'],[-27,20,27.7,null],[-68,15,12,'Bush2'],[70,18,12,'Bush2'],[40,19,12,'Bush1'],[57,19,12,'Bush2'],[-45,15,12,'Bush1'],[-35,15,12,'Bush2']]) (k?put:()=>{})(k,[x,y,z],R()*6,1.5); /* null: dropped, draw kept */ for(let i=0;i<30;i++){ const th=(92+176*i/29)*Math.PI/180; ([0,1,6,9,11,20,22,27,28,29].includes(i)?()=>{}:put)(pick(['Bush1','Bush2','Bush1']),polar(th,88+jit(3),0,2+R()*7),R()*6,1.5+R()*.7); }
// throwing lines on the two public docks
// short, and away from the corners, so every cast goes out over open water
/* no throwing line on the hub: its decks are railed (Kiel, 2026-12-26), so casting is only from the open end of each island dock */ spot('Spawn',[0,-134,5]);

// dress the plaza: stalls of goods along the edges, planters and benches, so it reads busy like the painting
area='Hub'; for(const [k,x,y,r] of [['CratesStack',-59.5,-52,.3],['BarrelSet',-60,-59,0],['FishCrate',-60,-38,.2],['TableSet',-57.5,-45,0],['BarrelSet',60,-58,0],['NetCrate',-5.5,-116,0],['NetCrate',82,-76,1]]) put(k,[x,y,5],r);
for(const [x,y] of [[-40,-62],[-28,-52],[28,-52],[40,-62],[-8,-62],[8,-62],[-52,-44],[52,-44],[0,-46]]) { const k=pick(['Bush1','Flower','Bush2']), rot=R()*6; if(k!=='Flower'&&!(x===0&&y===-46)&&!(y===-62&&(x===-8||x===40))){ const px=Math.sign(x)*14.5, py=-63.6; if(Math.abs(x)===28){ put('Planter',[px,py,5],rot,1.5); } } } /* 2026-12-26: only the pair beside the pier mouth stays; the others stood in the middle of the plaza */ /* flowers on the deck dropped; none right in front of the leaderboards */


// stand every coral on the sand, its top 1.2 studs under the water. Roblox snaps the terrain to 4-stud steps, so the sand is higher than the fills in build.luau say
// (measured in Studio, 2026-12-27): -6 on the whole shelf (within 305 of the middle), but -2 on the bank round a home island, too shallow for coral: those move out past it
{ const SAND=-6, BANK=67+42*(Math.max(...[1,2,3,4,5,6,7,8].map(i=>SIZE(i)[1]))-1), isles=out.filter(e=>e.p==='Isle').map(e=>e.at), TOP={CoralPink:3.05,CoralOrange:3.05,CoralViolet:4.2}, q=rng(77), done=[];
  const isle=(x,y)=>isles.map(c=>[Math.hypot(x-c[0],y-c[1]),c]).sort((a,b)=>a[0]-b[0])[0];
  // clear of every bank, of the bridge and the dock (the line from the middle through the island) and of other coral
  const free=(x,y)=>{ const [d,c]=isle(x,y), l=Math.hypot(c[0],c[1]); return d>=BANK&&Math.hypot(x,y)<300&&!(d<110&&Math.abs(x*c[1]-y*c[0])/l<18)&&done.every(p=>Math.hypot(x-p[0],y-p[1])>7); };
  const coral=out.filter(e=>TOP[e.p]), near=coral.filter(e=>isle(...e.at)[0]<BANK); coral.filter(e=>!near.includes(e)).forEach(e=>done.push(e.at));
  for(const e of near){ const c=isle(...e.at)[1], a0=Math.atan2(e.at[1]-c[1],e.at[0]-c[0]); let at=null;
    for(let i=0;i<400&&!at;i++){ const a=a0+(i%2?1:-1)*i*.02, d=BANK+1+q()*(12+i*.05), x=c[0]+Math.cos(a)*d, y=c[1]+Math.sin(a)*d; if(free(x,y)) at=[x,y]; }
    if(!at) throw Error('no room for a coral'); e.at=at; done.push(at); }
  for(const e of coral){ const k=Math.min(e.s[0],(-1.2-SAND)/TOP[e.p]); e.at=[e.at[0],e.at[1],SAND-.1]; e.s=[k,k,k]; } }
