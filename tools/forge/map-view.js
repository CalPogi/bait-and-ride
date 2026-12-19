// Draw the whole map (or one area) from the layout. params {repo, libs:[...], outs, w,h, skip:[piece prefixes]}. Returns missing pieces and counts.
import bpy from 'bpy';
import {paint,D,C,picture} from './forge.js';
import {pieces,build,manifest} from './pieces.js';
import {out,spots} from './layout.js';
const T=params.repo+'/assets/art/textures'; await ba.session.reset({width:params.w??1672,height:params.h??941,fps:24}); for(const l of params.libs) await import('./'+l);
const used=[...new Set(out.map(e=>e.p))], have=used.filter(p=>pieces.has(p)&&!(params.skip??[]).some(s=>p.startsWith(s))), names=await build(T,have), man=manifest(names);
let tris=0,parts=0; const byArea={}; for(const n of names) D.objects.get(n).location=[0,0,-9000];
for(const e of out){ const m=man[e.p]; if(!m) continue; for(const [k,q] of Object.entries(m.meshes)){ const o=D.objects.new(e.p,D.objects.get(`${e.p}_${k}`).data); C.scene.collection.objects.link(o); o.location=e.at; o.rotation_euler=[0,0,e.r]; o.scale=e.s; tris+=q.tris; parts++; byArea[e.area]=(byArea[e.area]??0)+q.tris; } if(e.glass){ bpy.ops.mesh.primitive_uv_sphere_add({radius:5.2*e.s[0],location:[e.at[0],e.at[1],e.at[2]+7*e.s[2]]}); const g=C.active_object; let gm=D.materials.get('glass')??paint('glass','',[.45,.85,.95,1]); const b=[...gm.node_tree.nodes].find(n=>n.type==='BSDF_PRINCIPLED'); b.inputs.get('Alpha').default_value=.25; g.data.materials.append(gm); } }
let i=0; for(const e of out) for(const q of pieces.get(e.p)?.o.pics??[]){ if(e.area.startsWith('Far')) continue; const c=Math.cos(e.r),s=Math.sin(e.r),p=[q.at[0]*e.s[0],q.at[1]*e.s[1],q.at[2]*e.s[2]]; await picture('pic'+i++,params.repo+'/assets/art/icons/'+q.icon+'.png',[e.at[0]+p[0]*c-p[1]*s,e.at[1]+p[0]*s+p[1]*c,e.at[2]+p[2]],q.h,q.h,[q.face[0]*c-q.face[1]*s,q.face[0]*s+q.face[1]*c,0]); }
bpy.ops.mesh.primitive_plane_add({size:8000,location:[0,0,0]}); C.active_object.data.materials.append(paint('water','',[.012,.4,.58,1]));
const sun=D.objects.new('Sun',D.lights.new('Sun','SUN')); C.scene.collection.objects.link(sun); sun.data.energy=3.1; sun.data.color=[1,.95,.85]; sun.rotation_euler=[.75,-.4,.1];
const w=C.scene.world??D.worlds.new('W'); C.scene.world=w; w.use_nodes=true; const bg=[...w.node_tree.nodes].find(n=>n.type==='BACKGROUND'); bg.inputs.get('Color').default_value=[.5,.76,1,1]; bg.inputs.get('Strength').default_value=.85;
C.scene.render.engine='BLENDER_EEVEE'; C.scene.view_settings.view_transform='Standard';
for(const [p,v] of params.outs) await ba.render.frame({path:p,view:v});
if(params.json) (await import('fs')).writeFileSync?.(params.json,JSON.stringify({layout:out,spots,manifest:man}));
return {missing:used.filter(p=>!pieces.has(p)),tris,parts,byArea};
