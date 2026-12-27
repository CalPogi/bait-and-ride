// The hub's floors, stairs, waterfall and cave. Positions are hub positions (origin = middle of the hub, spawn towards -y).
import {Mesh,deck,slat,board,tube,sag,blade,rock,turf,tuft,rng,uvBand,post,lathe} from './forge.js';
import {piece} from './pieces.js';
const rect=(x0,y0,x1,y1)=>[[x0,y0],[x1,y0],[x1,y1],[x0,y1]];
const floor=(x0,y0,x1,y1,z)=>({at:[(x0+x1)/2,(y0+y1)/2,z-1.5],size:[x1-x0,y1-y0,1.5]});
// a floor of planks with edge beams; holes are rectangles left open
// sheet: polygons (counter-clockwise) for the dark sheet under the planks; solids: collision where the rects would reach past a cut corner
// edges: cut corners [a,b] (counter-clockwise) that get one wide board over the plank ends; stubs: short posts [x,y,z0] up to the deck
export function plat(name,rects,z,{outline,holes=[],seed=1,w=2.3,max=15,cross=false,piles=[],stubs=[],sheet,solids,edges=[],braces=[]}={}){ piece(name,W=>{ braces.forEach(([a,b])=>{ const v=[]; for(const p of [a,b]) for(const [i,j] of [[-1,-1],[1,-1],[1,1],[-1,1]]) v.push([p[0]+i*.4,p[1]+j*.4,p[2]]); const f=[[3,2,1,0],[4,5,6,7],[0,1,5,4],[1,2,6,5],[2,3,7,6],[3,0,4,7]]; W.solid(v,f,f.map(()=>[[0,uvBand('dark',.2)],[.9,uvBand('dark',.2)],[.9,uvBand('dark',.8)],[0,uvBand('dark',.8)]])); }); for(const [x,y,z0] of stubs) tube(W,{path:[[x,y,z0],[x,y,z-.4]],r:.6,sides:8,around:2,pong:true,caps:'log0',seed:Math.round(x*3+y)});
  if(!holes.length) for(const o of sheet??rects.map(r=>rect(...r))) W.open(o.map(([x,y])=>[x,y,z-.53]),[o.map((_,i)=>i)],[o.map(([x,y])=>[x/9,uvBand('dark',.3+.2*((y/9%2+2)%2))])]); // no water shows through the slots
  for(const [a,b] of edges){ const L=Math.hypot(b[0]-a[0],b[1]-a[1]), u=[(b[0]-a[0])/L,(b[1]-a[1])/L], at=(t)=>[a[0]+u[0]*t-u[1]*.2,a[1]+u[1]*t+u[0]*.2,z+.07]; slat(W,at(.35),at(L-.35),2.2,{th:.5,band:'dark',seed:seed+77}); }
  for(const [x,y] of piles) post(W,{r:.6,h:z+11.4,at:[x,y,-12],seed:Math.round(x*3+y),sides:8,lean:.02});for(const o of outline?[outline]:rects.map(r=>rect(...r))) { const T=cross?new Mesh():W; deck(T,[cross?o.map(([x,y])=>[y,-x]):o],z,{w,max,seed,th:.5,gap:.02,bands:['brown']}); if(cross) W.open(T.v.map(([x,y,q])=>[-y,x,q]),T.f,T.uv); for(let i=0;i<o.length;i++){ const a=o[i],b=o[(i+1)%o.length]; const L=Math.hypot(b[0]-a[0],b[1]-a[1]),n=Math.ceil(L/18); for(let k=0;k<n;k++){ const p=t=>[a[0]+(b[0]-a[0])*t,a[1]+(b[1]-a[1])*t,z-1]; const out=[(b[1]-a[1])/L,-(b[0]-a[0])/L,0]; slat(W,p(k/n),p((k+1)/n),1.1,{th:.5,band:'dark',seed:seed+i*9+k,up:out}); } } } },{solids:solids??rects.map(r=>floor(...r,z))}); }
// plaza: front strip and two arms round the lagoon
plat('Plaza',[[-64,-68,64,-30],[-64,-30,-27,18],[27,-30,64,20]],5,{outline:[[-64,-68],[64,-68],[64,20],[27,20],[27,-30],[-27,-30],[-27,18],[-64,18]],seed:3});
plat('MainPier',[[-9,-152,9,-68]],5,{seed:5,max:60,w:2.1,cross:true}); // outer corners cut square to the bridges. Their floor is two boxes plus a slanted strip along the cut, so nobody stands on air past the planks
const PARTY=[[-86,-98.04],[-73.33,-104],[-18,-104],[-18,-68],[-86,-68]], FERRY=[[18,-98],[77.71,-98],[86,-86.72],[86,-68],[18,-68]], strip=(a,b)=>({a,b,w:14,th:1.5});
plat('PartyDeck',[[-86,-104,-18,-68]],5,{seed:7,outline:PARTY,sheet:[PARTY],edges:[[PARTY[0],PARTY[1]]],solids:[floor(-73.33,-104,-18,-68,5),floor(-86,-98.04,-73.33,-68,5),strip([-79.67,-101.02,5],[-76.7,-94.7,5])]}); plat('FerryDock',[[18,-98,86,-68]],5,{seed:9,outline:FERRY,sheet:[FERRY],edges:[[FERRY[1],FERRY[2]]],solids:[floor(18,-98,77.7,-68,5),floor(77.7,-86.7,86,-68,5),strip([81.86,-92.36,5],[74.6,-87,5])]});
plat('TerraceL',[[-70,16,-30,44]],22,{seed:11}); plat('TerraceR',[[25,20,72,46]],22,{seed:13}); plat('Summit',[[10,54,46,82]],48,{seed:15,stubs:[[45,55.5,40],[36,55.5,40],[45,63,40]]}); plat('Landing',[[57,62,69,73.5]],37,{seed:17,braces:[[[68.5,63,36],[62,65,30]],[[68.5,72.5,36],[62,67,30]]]});
plat('CavePath',[[8,14,32,22]],5,{seed:19,piles:[[9.6,14.6],[15.6,14.6],[21.6,14.6],[9.6,21.4],[15.6,21.4],[21.6,21.4]]}); // posts down into the lagoon under the cave plank
// the way to the cave (user ask 2026-12-21: "add a way to the cave"): a pier straight across the lagoon from the plaza's lamp gap, then a landing in front of the cave mouth
plat('CavePier',[[-4,-30.4,4,4],[-4,4,22,14]],5,{outline:[[-4,-30.4],[4,-30.4],[4,4],[22,4],[22,14],[-4,14]],seed:25,w:2.1,max:26,cross:true,piles:[[-4.1,-22],[4.1,-22],[-4.1,-13],[4.1,-13],[-4.1,-4],[4.1,-4],[-3.4,5],[-3.4,13.4],[6,4.6],[13,4.6],[21.4,4.6],[21.4,13.4]]});
plat('Walk24',[[-4.4,-12.4,4.4,12.4]],5,{seed:21,w:2.06,max:26,cross:true}); plat('Walk40',[[-4.4,-20,4.4,20]],5,{seed:23,w:2.1,max:26,cross:true});
// stairs: from the foot (0,0,0) going +y, rise and run given
function stairs(name,rise,run,w){ piece(name,W=>{ const n=Math.round(rise/1.05); for(let i=0;i<n;i++){ const z=(i+1)*rise/n,y=(i+.5)*run/n; slat(W,[-w/2,y,z],[w/2,y,z],run/n+.35,{th:.4,band:['brown','brown','tan','brown'][i%4],seed:i+rise}); }
  for(const s of [-1,1]){ board(W,[s*(w/2+.1),-.6,.1],[s*(w/2+.1),run+.4,rise+.2],1.5,{up:[s,0,0],th:.5,band:'dark',seed:3+s}); const m=Math.ceil(run/9); let last; for(let k=0;k<=m;k++){ const y=run*k/m,z=rise*k/m; tube(W,{path:[[s*(w/2+.1),y,z-1.5],[s*(w/2+.1),y,z+3.6]],r:.34,sides:8,around:2,pong:true,caps:'log'+k%3,seed:k+s}); const p=[s*(w/2+.1),y,z+3.1]; if(last) sag(W,{a:last,b:p,drop:.6,r:.15,n:6}); last=p; } } },{solids:[{a:[0,-.6,0],b:[0,run,rise],w:w,th:1.5}]}); }
stairs('StairsA',17,25,7); stairs('StairsB',15,20,7); stairs('StairsC',11,13,7);
piece('Rope12',W=>sag(W,{a:[-6,0,0],b:[6,0,0],drop:1.1,r:.2,n:8}));
piece('RailPost',W=>post(W,{r:.5,h:4.6,at:[0,0,-.8],seed:4,sides:9}),{solids:[{at:[0,0,-.8],size:[1,1,4.6]}]});
// waterfall: overlapping torn curtains, plus the stream that feeds it. Top lip at (0,0,0), falls towards -y down to z=-44
piece('Waterfall',(W,N,L,S)=>{ const q=rng(6); const sheet=(x0,x1,z0,z1,y,seed)=>{ const r=rng(seed),n=10,m=6,v=[],f=[],uv=[],u0=r(),end=[...Array(n+1)].map(()=>r()*3.4); for(let i=0;i<=m;i++) for(let k=0;k<=n;k++){ const t=i/m,x=x0+(x1-x0)*k/n; v.push([x+(x<0?-1:1)*t*.9,y-Math.sqrt(t)*1.6-Math.sin(k*1.7+seed)*.35,z0+(z1-z0)*t-(i===m?end[k]:0)]); }
    for(let i=0;i<m;i++) for(let k=0;k<n;k++){ const a=i*(n+1)+k,c=(x,y)=>[u0+x/n*.34,uvBand('falls',.02+.96*y/m)]; f.push([a,a+n+1,a+n+2,a+1]); uv.push([c(k,i),c(k,i+1),c(k+1,i+1),c(k+1,i)]); } S.open(v,f,uv); };
  sheet(-7.5,7.5,.4,-18,0,1); sheet(-8.6,8.2,-13,-33,-1.2,2); sheet(-9,9,-28,-45,-2.6,3); sheet(-3,4,-6,-26,-1.9,4); sheet(-7,-2,-20,-44,-3.1,5); sheet(2,7.4,-22,-44,-3.4,6);
  const v=[],f=[],uv=[]; for(let i=0;i<=5;i++) for(const s of [-1,1]) v.push([s*(6.8+Math.sin(i)*.8)+Math.sin(i*.8)*2*(i/5),i*5.2-.3,.5+i*.12]); for(let i=0;i<5;i++){ f.push([i*2,i*2+1,i*2+3,i*2+2]); uv.push([[.1,uvBand('falls',.9-i*.17)],[.45,uvBand('falls',.9-i*.17)],[.45,uvBand('falls',.75-i*.17)],[.1,uvBand('falls',.75-i*.17)]]); } S.open(v,f,uv);
  for(let i=0;i<11;i++){ const a=i/11*6.28; rock(N,{size:[3+q()*3,2.6+q()*2,2.6+q()*2],seed:50+i,at:[Math.cos(a)*11,-6+Math.sin(a)*3.4-(Math.sin(a)<0?1.5:0),-45.5],cuts:9,bevel:.2}); } });
piece('Foam',(W,N,L,S)=>{ const r=rng(3); for(let i=0;i<22;i++){ const a=i/22*6.283+r()*.3,d=8+r()*5; blade(S,{from:[Math.cos(a)*3,Math.sin(a)*2,.25],dir:[Math.cos(a),Math.sin(a)*.6],len:d,w:2.6,curl:.02,band:'snow',n:3,lift:.0,fold:0,seed:i}); } });
// cave shell: inner walls and roof that close the gap between the cliff blocks. Opening faces -y, floor z=0, 15 wide, 13 high, 22 deep
// Walls, back and roof are stacks of stones about 6 studs each: one 17-stud block per column stretched the rock row into long streaks (audit 2026-12-21).
piece('CaveShell',(W,N)=>{ const r=rng(12);
  for(const s of [-1,1]) for(let i=0;i<5;i++){ let z=-5; for(let k=0;k<3;k++){ const h=5.6+r()*1.6; rock(N,{size:[5.4+r()*1.4,5.8+r()*1.2,h],seed:80+i*7+k*3+s,at:[s*(10.4+r()*.8-k*.25),1.6+i*5.2+(r()-.5)*.8,z],rot:(r()-.5)*.6,cuts:10,bevel:.6,taper:.2}); z+=h*.86; } }
  for(let i=0;i<4;i++){ let z=-5; for(let k=0;k<3;k++){ const h=5.6+r()*1.6; rock(N,{size:[6.6+r()*1.2,5.6,h],seed:140+i*5+k,at:[-9+i*6+(r()-.5),27+(r()-.5)*.8,z],rot:(r()-.5)*.6,cuts:10,bevel:.6,taper:.2}); z+=h*.86; } }
  for(let i=0;i<5;i++) for(let j=0;j<3;j++) rock(N,{size:[9+r()*2,6.6+r()*1,6+r()],seed:160+i*3+j,at:[-8.5+j*8.5,1.8+i*6.2,12.2+r()*.8],rot:(r()-.5)*.5,cuts:9,bevel:.6});
  // cobbled floor: flat stones with their tops at the floor height, so the floor reads as stone, not one stretched slab
  for(let i=0;i<6;i++) for(let j=0;j<4;j++){ const o={size:[5.6+r()*.8,5+r()*.6,1.6],seed:190+i*4+j,at:[-8.4+j*5.6+(r()-.5)*.6,.4+i*4.6+(r()-.5)*.5,-1.55+r()*.1],rot:(r()-.5)*.4,cuts:6,bevel:.35,taper:.05}; if(i) rock(N,o); } // the row at the mouth (i=0) lay over the plank walk: left out, its draws kept
  rock(N,{size:[24,30,4],seed:120,at:[0,13,-6],cuts:4,bevel:.3}); for(let i=0;i<9;i++){ const x=-7+r()*14,y=1+r()*22,l=1.6+r()*2.6; tube(N,{path:[[x,y,13.4],[x,y,13.4-l]],r:t=>.8*(1-t)+.06,sides:6,band:'rock',around:1,jitter:.2,seed:i}); } },
 {solids:[{at:[0,13,-2],size:[22,28,2]},{at:[-10.4,12,-3],size:[5,28,17]},{at:[10.4,12,-3],size:[5,28,17]},{at:[0,27,-3],size:[26,5,17]},{at:[0,12,13],size:[26,28,3]}]});
// the Spirit Spring inside the cave: a glowing pool in a ring of stones, beside the walk to the keeper's kiosk. Origin = middle of the pool, floor z=0.
piece('CaveSpring',(W,N,L)=>{ const r=rng(31); for(let i=0;i<11;i++){ const a=i/11*Math.PI*2+r()*.2, d=2.7+r()*.3; rock(N,{size:[1.7+r()*.5,1.3+r()*.4,.9+r()*.5],seed:300+i,at:[Math.cos(a)*d,Math.sin(a)*d,-.15],rot:a+(r()-.5)*.4,cuts:8,bevel:.3,taper:.25}); }
  lathe(L,{profile:[[0,.45],[2.75,.45],[2.85,.2],[0,.2]],at:[0,0,0],sides:18});
  for(const [x,y,h] of [[-1.9,1.9,1.4],[2.2,1.4,1],[.9,2.6,.8]]) lathe(L,{profile:[[0,0],[.28,.1],[.24,h*.75],[0,h]],at:[x,y,.3],sides:6}); },
 {L:[.45,.9,1],solids:[{at:[0,0,0],size:[6.4,6.4,1.2]}],lights:[{at:[0,0,1.6],range:9,color:[.5,.85,1]}]});
