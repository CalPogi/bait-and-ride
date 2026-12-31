// Export pieces and the map data without Baku: node node-export.mjs OUT.json [--isles=now,s1,…] [piece ...]
// Writes every named piece's meshes (or all) plus the map data; tools/world/pieces.py turns the meshes into a GLB.
import {registerHooks} from 'node:module'; import fs from 'node:fs';
registerHooks({resolve:(s,c,n)=>s==='bpy'?{url:'data:text/javascript,export default {data:{},context:{}}',shortCircuit:true}:n(s,c)});
const [file,...want]=process.argv.slice(2);
if(want[0]?.startsWith('--isles=')) globalThis.ISLES=want.shift().slice(8).split(','); // sizes from layout.js, one for each plot
const {pieces,manifest,KINDS}=await import('./pieces.js'), {out,spots}=await import('./layout.js');
for(const l of ['hub','isle','land','sea','yard','deco','tank','plot','look','chill']) await import(`./lib-${l}.js`);
const used=[...new Set(out.map(e=>e.p))]; for(const n of used) if(!pieces.has(n)) throw new Error('no such piece: '+n);
const names=used.flatMap(n=>KINDS.filter(k=>pieces.get(n)[k].f.length).map(k=>`${n}_${k}`)), man=manifest(names);
const R=x=>typeof x==='number'?+x.toFixed(3):Array.isArray(x)?x.map(R):x&&typeof x==='object'?Object.fromEntries(Object.entries(x).map(([a,b])=>[a,R(b)])):x, at=p=>[p[0],p[2],-p[1]];
const list=out.map(e=>({p:e.p,a:at(e.at),r:e.r,...(e.s.some(q=>q!==1)&&{s:[e.s[0],e.s[2],e.s[1]]}),g:e.area,...(e.tint&&{tint:e.tint}),...(e.glass&&{glass:1}),...(e.board&&{board:e.board}),...(e.plot&&{plot:e.plot})}));
const meshes={}; for(const n of want.length?want:used) for(const k of KINDS){ const m=pieces.get(n)[k]; if(!m.f.length) continue; if(m.tris>19500) throw new Error(`${n}_${k} has ${m.tris} triangles, the limit is 19500`); meshes[`${n}_${k}`]={v:m.v,f:m.f,uv:m.uv}; }
fs.writeFileSync(file,JSON.stringify({map:R({pieces:man,list,spots:spots.map(s=>({...s,at:at(s.at)}))}),meshes}));
const plot=list.filter(e=>e.g==='Plot1'); console.log('placed',list.length,'| one plot:',plot.length,'pieces,',plot.reduce((n,e)=>n+Object.values(man[e.p].meshes).reduce((a,q)=>a+q.tris,0),0),'triangles');
