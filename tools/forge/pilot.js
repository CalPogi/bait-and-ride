import {Mesh,rock,turf,palmTree,shop,rng} from './forge.js';
import {piece,build,manifest} from './pieces.js';
await ba.session.reset({width:800,height:600,fps:24});
piece('Shop',(W,G,L)=>shop(W,G,L,{at:[0,0,0],seed:7}));
piece('Cliff',(W,G)=>{ rock(G,{size:[8,7,6],seed:3,at:[0,0,0]}); rock(G,{size:[7.4,6.4,6],seed:4,at:[.3,0,5.6],rot:.2}); turf(G,{rx:4,ry:3.5,h:.6,seed:5,at:[.3,0,11.4],drop:1.3}); },{N:'hull'});
piece('Palm',(W,G)=>palmTree(W,G,{at:[0,0,0],h:9,seed:4}),{N:'none'});
const names=await build(params.tex); const ex=await ba.asset.export({path:params.out,format:'GLB',objects:names,export_animations:false});
return {names,manifest:manifest(names),bytes:ex.bytes,w:ex.warnings};
