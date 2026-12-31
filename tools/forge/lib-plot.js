// Home island (2026-12-27): the plank path from the dock past the aquarium to the bridge.
import {rng,slat} from './forge.js';
import {piece} from './pieces.js';

// ---------------------------------------------------------------- plank path on the sand. Origin = plot middle at sand height.
const curve=(P,n)=>{ const o=[]; for(let i=0;i+1<P.length;i++) for(let k=0;k<n;k++){ const t=k/n,[a,b,c,d]=[P[Math.max(0,i-1)],P[i],P[i+1],P[Math.min(P.length-1,i+2)]]; o.push([0,1].map(q=>.5*(2*b[q]+(c[q]-a[q])*t+(2*a[q]-5*b[q]+4*c[q]-d[q])*t*t+(3*b[q]-a[q]-3*c[q]+d[q])*t*t*t))); } o.push(P.at(-1)); return o; };
// dock to bridge, past the glass. IslePath1 to 4 are the same path for the larger islands of layout.js SIZES: k is their stretch along
for(const [name,k] of [['IslePath',1],['IslePath1',1.15],['IslePath2',1.3],['IslePath3',1.45],['IslePath4',1.6]]){
const WAY=[[0,-24*k-.4],[2,-14*k],[5.4,0],[9.8,13*k],[13,27*k-2.8]];
piece(name,(W)=>{ const r=rng(12); let j=0;
  const lay=(P,w)=>{ const c=curve(P,40), G=1.95; let acc=G*.5; for(let i=1;i<c.length;i++){ const d=Math.hypot(c[i][0]-c[i-1][0],c[i][1]-c[i-1][1]); acc+=d; if(acc<G) continue; acc-=G; const [x,y]=c[i]; j++; const a=Math.atan2(c[i][1]-c[i-1][1],c[i][0]-c[i-1][0])+(r()-.5)*.07, h=w/2*(.94+r()*.12), nx=-Math.sin(a), ny=Math.cos(a);
    slat(W,[x-nx*h,y-ny*h,.2+r()*.06],[x+nx*h,y+ny*h,.2+r()*.06],1.72,{th:.4,band:['brown','tan','brown','brown','tan'][j%5],seed:400+j,end:'saw'+j%3}); } };
  lay(WAY,7);
},{solids:curve(WAY,3).slice(1).map((q,i)=>{ const p=curve(WAY,3)[i]; return {a:[p[0],p[1],.24],b:[q[0],q[1],.24],w:6.8,th:.4}; })}); // so feet stand on the planks, not in them
}
