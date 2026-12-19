// Land kit: cliff blocks, grass caps and plants that the layout repeats. Every cliff block is convex, so a hull collision is exact.
import {rock,turf,tuft,palmTree,blade,tube,rng,mound} from './forge.js';
import {piece} from './pieces.js';
[[14,12,14],[12,14,10],[16,13,18],[10,10,12],[18,14,10],[13,11,22]].forEach((s,i)=>piece('Cliff'+(i+1),(W,N)=>rock(N,{size:s,seed:31+i*7,cuts:8,bevel:.45}),{collide:{N:'hull'}}));
[[5,4,3.6],[3.4,3,2.4],[7,5.6,4.6]].forEach((s,i)=>piece('Boulder'+(i+1),(W,N)=>rock(N,{size:s,seed:71+i*5,cuts:10,bevel:.22}),{collide:{N:'hull'}}));
[[7.8,6.8],[6.6,7.6],[10,8]].forEach(([rx,ry],i)=>piece('Grass'+(i+1),(W,N)=>turf(N,{rx,ry,h:1,seed:40+i,drop:2.4,sides:22})));
piece('Palm1',(W,N)=>palmTree(W,N,{at:[0,0,0],h:14,seed:4,lean:3,len:8}));
piece('Palm2',(W,N)=>palmTree(W,N,{at:[0,0,0],h:11,seed:9,lean:4.4,len:7.4}));
piece('Palm3',(W,N)=>palmTree(W,N,{at:[0,0,0],h:17,seed:15,lean:2,len:8.6,leaves:10}));
piece('Bush1',(W,N)=>{ tuft(N,{at:[0,0,0],n:10,len:3.4,seed:4}); tuft(N,{at:[0,0,.5],n:6,len:2.2,seed:9,lift:1.1}); });
piece('Bush2',(W,N)=>{ tuft(N,{at:[0,0,0],n:9,len:4.4,seed:24,band:'palm',lift:.7}); });
piece('Flower',(W,N,L)=>{ tuft(N,{at:[0,0,0],n:8,len:2.8,seed:14}); const r=rng(3); for(const [x,y,z] of [[.4,-.9,1.7],[-1.1,.1,1.5],[.9,.7,1.9]]) for(let i=0;i<5;i++){ const a=i/5*6.283+r(); blade(L,{from:[x,y,z],dir:[Math.cos(a),Math.sin(a)],len:1,w:.85,curl:.5,band:'leaf',n:3,lift:.5}); } },{L:[.9,.12,.16],glow:false});
piece('Vines',(W,N)=>{ const r=rng(8); for(let i=0;i<7;i++){ const x=-3+i+r()*.5,l=3+r()*5; for(let k=0;k<l;k+=.8) blade(N,{from:[x+Math.sin(k+i)*.25,-.1,-k],dir:[(r()-.5)*1.4,-1],len:1.1,w:.8,curl:1.6,band:'leaf',n:2,lift:.2,seed:i*20+k}); } });
