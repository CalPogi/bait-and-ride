// Home island (2026-12-27): the hill the aquarium stands on, with its steps and viewing deck, and the plank path.
import {rock,rng,board,slat,box,lantern,tube,sag,blade,tuft,norm,uvBand} from './forge.js';
import {piece} from './pieces.js';
import {bb,beam} from './lib-hub.js';
import {grassMat} from './lib-land.js';
const PI=Math.PI, TAU=PI*2;

// ---------------------------------------------------------------- the hill. Origin = middle of the tank, z = 0 is the sand, front faces -y.
const TOP=5.7, AX=21.5, AY=15.4, CY=-1.6, FRONT=-17.4, STEP=5.4; // deck height, half sizes and middle of the hill, front edge of the deck, half width of the steps
const sq=a=>Math.pow(Math.pow(Math.abs(Math.cos(a)),4)+Math.pow(Math.abs(Math.sin(a)),4),-1/4); // round-cornered rectangle
const rim=(a,k=1)=>[Math.cos(a)*sq(a)*AX*k,CY+Math.sin(a)*sq(a)*AY*k];
piece('IsleHill',(W,N,L)=>{ const r=rng(77);
  // wall: chunky stones side by side, uneven heights, a second lower row at the foot
  const n=25; for(let i=0;i<n;i++){ const a=(i+.5)/n*TAU, [x,y]=rim(a,.95), [x2,y2]=rim(a+.02,.95), t=Math.atan2(y2-y,x2-x), front=y<-13.5, h=TOP-(front?1.5:.95)-r()*.7, w=6.6+r()*1.8;
    if(front&&Math.abs(x)<STEP-1) continue;
    rock(N,{size:[w,front?4.6:6.4,h+9],seed:700+i,at:[x,y,-9],rot:t+(r()-.5)*.35,cuts:11,bevel:.6,taper:.22,v0:.08+(i%3)*.05,v1:.95}); }
  for(let i=0;i<15;i++){ const a=(i+.3+r()*.4)/15*TAU, [x,y]=rim(a,1.09); if(y<-12&&Math.abs(x)<STEP+5) { r(); r(); r(); continue; } const s=3.2+r()*2.6;
    rock(N,{size:[s*1.15,s,s*.72+3],seed:760+i,at:[x,y,-3.4],rot:r()*3,cuts:9,bevel:.35,taper:.2}); }
  // grass top: a grass mat drawn round, then pushed out to the round-cornered rectangle
  const o=N.v.length; grassMat(N,{rx:AX+.9,ry:AY+.9,h:.7,seed:61,at:[0,CY,TOP-.5],drop:2.1,sides:44,tufts:0});
  for(let i=o;i<N.v.length;i++){ const p=N.v[i], a=Math.atan2((p[1]-CY)/AY,p[0]/AX), k=1+(sq(a)-1)*Math.min(1,Math.hypot(p[0]/AX,(p[1]-CY)/AY)); p[0]*=k; p[1]=CY+(p[1]-CY)*k; }
  // plants only at the two back corners
  for(const [x,y,s] of [[-18.6,7.5,2],[-17.6,10.2,1.6],[18.8,6.4,1.7]]) tuft(N,{at:[x,y,TOP-.3],n:8,len:2.6*s/1.6,seed:20+Math.round(x),band:'leaf',lift:.8});
  // viewing deck in front of the glass
  for(let i=0;i<4;i++){ const y=FRONT+.95+i*1.9; for(const [x0,x1] of i%2?[[-16.6,-4.2],[-4.1,7.9],[8,16.6]]:[[-16.6,-8],[-7.9,4.1],[4.2,16.6]]) slat(W,[x0,y,TOP],[x1,y,TOP],1.82,{th:.45,band:['brown','tan','brown','brown'][(i+Math.round(x1))&3],seed:200+i*7+Math.round(x0)}); }
  beam(W,[-16.8,FRONT-.1,TOP-.45],[16.8,FRONT-.1,TOP-.45],.55,.9,{band:'dark',seed:230}); for(const s of [-1,1]) beam(W,[s*16.75,FRONT,TOP-.45],[s*16.75,FRONT+7.6,TOP-.45],.55,.9,{band:'dark',seed:231+s});
  for(const x of [-16.2,16.2]) bb(W,{at:[x,FRONT+.1,-1],size:[1,1,TOP+.4],band:'dark',seed:240+x});
  // rail along the deck, open at the steps
  const Pz=TOP+3.3, post=(x,y)=>{ bb(W,{at:[x,y,TOP-.9],size:[.95,.95,3.9],band:'brown',seed:260+x}); box(W,{size:[1.25,1.25,.3],at:[x,y,Pz-.32],tile:'brass'}); };
  for(const s of [-1,1]){ const xs=[5.9,11,16.2]; xs.forEach(x=>post(s*x,FRONT+.25)); post(s*16.2,FRONT+6.6);
    for(const [z,d] of [[TOP+2.5,.45],[TOP+1.3,.35]]){ for(let i=0;i<2;i++) sag(W,{a:[s*xs[i],FRONT+.25,z],b:[s*xs[i+1],FRONT+.25,z],drop:d,r:.17,n:6,seed:i+z}); sag(W,{a:[s*16.2,FRONT+.25,z],b:[s*16.2,FRONT+6.6,z],drop:d,r:.17,n:6,seed:4+z}); } }
  // broad steps from the path up to the deck
  const K=5, RUN=1.55; for(let i=0;i<K;i++){ const z=TOP-(i+1)*TOP/(K+1), y=FRONT-.3-(i+.5)*RUN; slat(W,[-STEP+.2,y,z],[STEP-.2,y,z],RUN+.18,{th:.5,band:['tan','brown'][i%2],seed:300+i}); board(W,[-STEP+.4,y-RUN*.42,z-.62],[STEP-.4,y-RUN*.42,z-.62],.75,{up:[0,-1,0],th:.2,band:'dark',seed:310+i}); }
  const yb=FRONT-.3-K*RUN; for(const s of [-1,1]) beam(W,[s*STEP,FRONT+.1,TOP-.35],[s*STEP,yb-.5,-.1],.6,1.15,{band:'dark',seed:320+s});
  },{L:[1,.78,.4],solids:[{at:[0,-.6,-1],size:[40,26,TOP+.95]},{at:[0,-13.6,-1],size:[33.6,7.8,TOP+1]},{a:[0,FRONT-8.2,0],b:[0,FRONT,TOP],w:10.4,th:1},
    ...[-1,1].flatMap(s=>[{at:[s*11,FRONT+.25,TOP],size:[10.6,.8,3.2]},{at:[s*16.2,FRONT+3.4,TOP],size:[.8,6.6,3.2]}])]});

// ---------------------------------------------------------------- plank path on the sand. Origin = plot middle at sand height.
const curve=(P,n)=>{ const o=[]; for(let i=0;i+1<P.length;i++) for(let k=0;k<n;k++){ const t=k/n,[a,b,c,d]=[P[Math.max(0,i-1)],P[i],P[i+1],P[Math.min(P.length-1,i+2)]]; o.push([0,1].map(q=>.5*(2*b[q]+(c[q]-a[q])*t+(2*a[q]-5*b[q]+4*c[q]-d[q])*t*t+(3*b[q]-a[q]-3*c[q]+d[q])*t*t*t))); } o.push(P.at(-1)); return o; };
piece('IslePath',(W)=>{ const r=rng(12); let j=0;
  const lay=(P,w,skip=()=>false)=>{ const c=curve(P,40), G=1.95; let acc=G*.5; for(let i=1;i<c.length;i++){ const d=Math.hypot(c[i][0]-c[i-1][0],c[i][1]-c[i-1][1]); acc+=d; if(acc<G) continue; acc-=G; const [x,y]=c[i]; j++; if(skip(x,y)) continue; const a=Math.atan2(c[i][1]-c[i-1][1],c[i][0]-c[i-1][0])+(r()-.5)*.07, h=w/2*(.94+r()*.12), nx=-Math.sin(a), ny=Math.cos(a);
    slat(W,[x-nx*h,y-ny*h,.2+r()*.06],[x+nx*h,y+ny*h,.2+r()*.06],1.72,{th:.4,band:['brown','tan','brown','brown','tan'][j%5],seed:400+j,end:'saw'+j%3}); } };
  lay([[0,-24.4],[-1.4,-21],[-3.6,-17.6],[-5,-15.2]],8.4);                    // dock to the steps
  lay([[13,24.2],[17.8,15],[19.6,5],[16.6,-6.4],[9,-14.2],[3,-17.6],[-.6,-20]],5.6,(x,y)=>{ const t=Math.max(0,Math.min(1,(x*-5+(y+24.4)*9.2)/109.6)); return Math.hypot(x+5*t,y+24.4-9.2*t)<5.4; }); // stops at the edge of the first;       // bridge round the hill to the dock
});
