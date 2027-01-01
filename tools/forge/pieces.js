// Piece library: each piece is up to four meshes (W wood sheet, N nature sheet, S sea sheet, L plain colour), exported to one GLB.
// forge is z-up: forge (x,y,z) -> glTF and Roblox (x,z,-y). A front that faces -y here faces +z in Roblox.
import bpy from 'bpy';
import {Mesh,paint,D,C} from './forge.js';
export const pieces=new Map(), KINDS=['W','N','L','S'];
// fn(W,N,L,S) fills the meshes. o (all optional):
//  collide {W:'precise'|'hull'|'box'|'none',...}  default: none. Use solids for anything people walk on.
//  solids  invisible collision: {a,b,w,th=1} = walkable strip whose top runs a->b (ramps for stairs), or {at,size,rot=0} = upright box, `at` is the middle of its bottom
//  pics    pictures on signs: {icon,at,face:[x,y,z],h} icon = file name in assets/art/icons without .png
//  L       colour of the plain mesh as [r,g,b] 0..1, default lamp yellow; glow:false makes it matte paint instead of light
//  lights  [{at,range,color}] warm point lights, at most 2 per piece
//  seats   places to sit: [{at,yaw}], at = top of the seat, yaw 0 faces -y
//  spots   named points the builder uses, e.g. {door:[x,y,z]}
export function piece(name,fn,o={}){ if(pieces.has(name)) throw new Error('piece name used twice: '+name); const m={W:new Mesh(),N:new Mesh(),L:new Mesh(),S:new Mesh()}; fn(m.W,m.N,m.L,m.S); pieces.set(name,{...m,o}); }
export function materials(texDir){ return {W:paint('wood',texDir+'/trim-wood.png'),N:paint('nature',texDir+'/trim-nature.png'),S:paint('sea',texDir+'/trim-sea.png')}; }
function plain(name,o){ const c=o.L??[1,.78,.4], g=o.glow!==false, m=paint('plain_'+name,'',[...c,1]); if(g){ const b=[...m.node_tree.nodes].find(n=>n.type==='BSDF_PRINCIPLED'); b.inputs.get('Emission Color').default_value=[...c,1]; b.inputs.get('Emission Strength').default_value=1.2; } return m; }
export async function build(texDir,names){ const mats=materials(texDir), out=[];
  for(const [n,p] of pieces){ if(names&&!names.includes(n)) continue; for(const k of KINDS){ const m=p[k]; if(!m.f.length) continue; if(m.tris>19500) throw new Error(`${n}_${k} has ${m.tris} triangles, the limit is 19500: split the piece`);
    const o=await m.object(`${n}_${k}`,mats[k]??plain(n,p.o)); C.view_layer.objects.active=o; bpy.ops.object.select_all({action:'DESELECT'}); o.select_set(true); bpy.ops.object.shade_smooth_by_angle({angle:.6}); out.push(o.name); } }
  return out; }
const R=p=>[p[0],p[2],-p[1]];
export function manifest(names){ const r={}; for(const full of names){ const k=full.slice(-1), n=full.slice(0,-2), p=pieces.get(n), v=p[k].v, mn=[1e9,1e9,1e9],mx=[-1e9,-1e9,-1e9]; for(const i of new Set(p[k].f.flat())){ const q=R(v[i]); for(let a=0;a<3;a++){mn[a]=Math.min(mn[a],q[a]);mx[a]=Math.max(mx[a],q[a]);} }
    const e=r[n]??={meshes:{},...(p.o.solids&&{solids:p.o.solids.map(s=>s.a?{a:R(s.a),b:R(s.b),w:s.w,th:s.th??1}:{at:R(s.at),size:[s.size[0],s.size[2],s.size[1]],rot:s.rot??0})}),...(p.o.pics&&{pics:p.o.pics.map(q=>({icon:q.icon,at:R(q.at),face:R(q.face),h:q.h}))}),...(p.o.lights&&{lights:p.o.lights.map(q=>({...q,at:R(q.at)}))}),...(p.o.spots&&{spots:Object.fromEntries(Object.entries(p.o.spots).map(([a,b])=>[a,R(b)]))}),...(p.o.seats&&{seats:p.o.seats.map(q=>({at:R(q.at),yaw:q.yaw??0}))}),...(p.o.L&&{L:p.o.L}),...(p.o.glow===false&&{matte:true})};
    e.meshes[k]={size:mx.map((x,a)=>x-mn[a]),center:mx.map((x,a)=>(x+mn[a])/2),tris:p[k].tris,collide:p.o.collide?.[k]??'none'}; } return r; }
