// Look at pieces. params: {lib:'lib-sea.js', repo, names:[...]|null, outs:[[png,{location,target,lens}],...], solids:true shows collision}
// Pieces stand in a row along x with a 5.5 stud tall person in front of each; view numbers are world studs, z up. Returns each piece's x, size and triangles.
import bpy from 'bpy';
import {Mesh,paint,D,C,picture} from './forge.js';
import {pieces,build,manifest} from './pieces.js';
const T=params.repo+'/assets/art/textures'; await ba.session.reset({width:params.w??1400,height:params.h??900,fps:24});
await import('./'+params.lib);
const all=await build(T,params.names??undefined), man=manifest(all), info={}; let x=0;
const red=paint('person','',[.9,.2,.15,1]);
for(const [n,e] of Object.entries(man)){ let lo=1e9,hi=-1e9,front=0,tris=0; for(const m of Object.values(e.meshes)){ lo=Math.min(lo,m.center[0]-m.size[0]/2); hi=Math.max(hi,m.center[0]+m.size[0]/2); front=Math.max(front,m.center[2]+m.size[2]/2); tris+=m.tris; }
  const dx=params.center?0:x-lo; for(const k of Object.keys(e.meshes)) D.objects.get(`${n}_${k}`).location=[dx,0,0]; info[n]={x:+(dx+(lo+hi)/2).toFixed(1),width:+(hi-lo).toFixed(1),tris,...Object.fromEntries(Object.entries(e.meshes).map(([k,m])=>[k,m.tris+' tris, size '+m.size.map(q=>q.toFixed(1)).join(' x ')]))};
  bpy.ops.mesh.primitive_cylinder_add({radius:.9,depth:5.5,location:[dx+(lo+hi)/2,-front-2.5,2.75]}); C.active_object.data.materials.append(red);
  let i=0; for(const q of pieces.get(n).o.pics??[]) await picture(`pic_${n}_${i++}`,params.repo+'/assets/art/icons/'+q.icon+'.png',[q.at[0]+dx,q.at[1],q.at[2]],q.h,q.h,q.face);
  if(params.solids) for(const s of pieces.get(n).o.solids??[]){ const M=new Mesh(); let c,dir=[0,1,0],w,l,h; if(s.a){ const L=Math.hypot(s.b[0]-s.a[0],s.b[1]-s.a[1],s.b[2]-s.a[2]); bpy.ops.mesh.primitive_cube_add({size:1}); const o=C.active_object; const d=[s.b[0]-s.a[0],s.b[1]-s.a[1],s.b[2]-s.a[2]]; o.rotation_euler=[Math.asin(d[2]/L),0,Math.atan2(-d[0],d[1])]; o.scale=[s.w,L,.1]; o.location=[dx+(s.a[0]+s.b[0])/2,(s.a[1]+s.b[1])/2,(s.a[2]+s.b[2])/2+.1]; o.data.materials.append(red); } else { bpy.ops.mesh.primitive_cube_add({size:1}); const o=C.active_object; o.scale=s.size; o.rotation_euler=[0,0,s.rot??0]; o.location=[dx+s.at[0],s.at[1],s.at[2]+s.size[2]/2]; o.display_type='WIRE'; o.data.materials.append(red); } }
  x+=(hi-lo)+(params.gap??4); }
bpy.ops.mesh.primitive_plane_add({size:3000,location:[0,0,params.ground??0]}); C.active_object.data.materials.append(paint('ground','',params.ground==null?[.5,.46,.36,1]:[.015,.42,.56,1]));
const sun=D.objects.new('Sun',D.lights.new('Sun','SUN')); C.scene.collection.objects.link(sun); sun.data.energy=3.1; sun.data.color=[1,.95,.85]; sun.rotation_euler=[.75,-.4,.1];
const w=C.scene.world??D.worlds.new('W'); C.scene.world=w; w.use_nodes=true; const bg=[...w.node_tree.nodes].find(n=>n.type==='BACKGROUND'); bg.inputs.get('Color').default_value=[.5,.76,1,1]; bg.inputs.get('Strength').default_value=.85;
C.scene.render.engine='BLENDER_EEVEE'; C.scene.view_settings.view_transform='Standard';
for(const [p,v] of params.outs??[]) await ba.render.frame({path:p,view:v});
return info;
