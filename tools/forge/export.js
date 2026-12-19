// Write the model files Roblox imports and the data the Studio builder needs. params {tex, libs, groups:{name:[piece names or prefixes ending in *]}}; run with --root = assets/art/models/painted
import {pieces,build,manifest} from './pieces.js'; import {out,spots} from './layout.js';
await ba.session.reset({width:800,height:600,fps:24}); for(const l of params.libs) await import('./'+l);
const used=new Set(out.map(e=>e.p)), man={}, files={}; for(const n of used) if(!pieces.has(n)) throw new Error('no such piece: '+n);
for(const [g,list] of Object.entries(params.groups)){ const want=[...used].filter(n=>!(n in man)&&list.some(q=>q.endsWith('*')?n.startsWith(q.slice(0,-1)):n===q)); files[g]={want:want.length}; if(!want.length) continue; const names=await build(params.tex,want), m=manifest(names); Object.assign(man,m);
  const ex=await ba.asset.export({path:params.out+'/'+g+'.glb',format:'GLB',objects:names,export_animations:false}); files[g]={bytes:ex.bytes,pieces:want.length,meshes:names.length}; }
const left=[...used].filter(n=>!(n in man)); if(left.length) throw new Error('in no group: '+left.join(', '));
const R=(x,d=3)=>typeof x==='number'?+x.toFixed(d):Array.isArray(x)?x.map(q=>R(q,d)):x&&typeof x==='object'?Object.fromEntries(Object.entries(x).map(([a,b])=>[a,R(b,d)])):x;
const at=p=>[p[0],p[2],-p[1]]; const list=out.map(e=>({p:e.p,a:at(e.at),r:e.r,...(e.s.some(q=>q!==1)&&{s:[e.s[0],e.s[2],e.s[1]]}),g:e.area,...(e.tint&&{tint:e.tint}),...(e.glass&&{glass:1}),...(e.board&&{board:e.board}),...(e.plot&&{plot:e.plot})}));
fs.write(params.out+'/map-data.json',JSON.stringify(R({pieces:man,list,spots:spots.map(s=>({...s,at:at(s.at)}))})));
return {files,placed:list.length,tris:out.reduce((n,e)=>n+Object.values(man[e.p].meshes).reduce((a,q)=>a+q.tris,0),0),far:out.filter(e=>e.area==='Far').reduce((n,e)=>n+Object.values(man[e.p].meshes).reduce((a,q)=>a+q.tris,0),0)};
