import bpy from 'bpy';
import {Mesh,rock,blade,palmTree,plank,post,coil,sag,paint,D,C,rng} from './forge.js';
import {grassMat} from './lib-land.js';
const {root,A,B,out,view}=params;
await ba.session.reset({width:1200,height:800,fps:24});
const W=new Mesh(), G=new Mesh(), r=rng(11);
// cliff: chunky columns, tallest in the middle, each with blocks stacked and slightly turned
const cols=[[0,1,6.5,6,13],[-5.6,.2,5.6,5.4,9],[5.4,.6,5.6,5.6,7.5],[-2.6,-3.8,5.2,4.4,6],[2.8,-3.6,5,4.2,4.2],[-8.8,-2.4,4.4,4.6,4.4],[8.6,-1.8,4.4,4.4,3.4],[0,5,10,5,9]];
cols.forEach(([x,y,sx,sy,h],i)=>{ let z=-1; const n=Math.max(1,Math.round(h/4.6)); for(let k=0;k<n;k++){ const hh=(h+1)/n, s=1+(r()-.5)*.16-(k*.04); rock(G,{size:[sx*s,sy*s,hh*1.06],seed:i*17+k+2,at:[x+(r()-.5)*.6,y+(r()-.5)*.6,z],rot:(r()-.5)*.35,v0:(n-1-k)/n*.6,v1:1-k/n*.6}); z+=hh; }
  grassMat(G,{rx:sx*.54,ry:sy*.54,h:.6,seed:i+40,at:[x,y,h-.12],drop:1.2}); });
for(const [x,y,s,q] of [[-6.8,-6,2.6,3],[5.6,-6,2.2,5],[7.6,-5.2,1.5,8],[-10.6,-5,1.8,9],[.4,-6.8,1.7,12]]) rock(G,{size:[s*1.25,s,s*.95],seed:q,at:[x,y,-.5],rot:q,cuts:9,bevel:.12});
grassMat(G,{rx:.1,ry:.1,h:.01,seed:1,at:[0,0,-5],tufts:0});
palmTree(W,G,{at:[-5.6,.5,9],h:8.5,seed:4}); palmTree(W,G,{at:[5.6,1.2,7.3],h:7.5,seed:9,lean:3}); palmTree(W,G,{at:[-9,-2,4.2],h:6,seed:15,leaves:8,len:5});
const bush=(x,y,z,n,l,s)=>{ const q=rng(s); for(let i=0;i<n;i++){ const b=i/n*6.283+q()*.5; blade(G,{from:[x,y,z],dir:[Math.cos(b),Math.sin(b)],len:l*(.75+q()*.5),w:l*.42,curl:.7+q()*.6,band:'leaf',seed:s+i,lift:.6+q()*.5,n:5}); } };
bush(-3.2,-5.2,5.8,9,2.6,3); bush(2.9,-4.4,4,8,2.2,7); bush(7.9,-2.6,3.2,9,2.4,8); bush(-7.8,-4.4,4.2,8,2.2,5); bush(1.4,-1.4,12.8,8,2,6); bush(-6.4,-6.6,1,7,1.8,2);
let x=-1.5; for(let i=0;i<7;i++){ plank(W,{len:5,w:1.25,band:['tan','brown','tan','grey','brown'][i%5],seed:90+i,end:'saw1',place:p=>[p[1]-.8,-7-i*1.32+p[0]-.6,p[2]+1.1]}); }
for(const [px,py] of [[-1.2,-8],[4.6,-8],[-1.2,-15.4],[4.6,-15.4]]){ post(W,{r:.6,h:5,seed:px+py+30,at:[px,py,-2.2]}); coil(W,{R:.6,r:.16,turns:3,at:[px,py,1.75],seed:3}); }
sag(W,{a:[-1.2,-8.4,2],b:[-1.2,-15,2],drop:.7,r:.14}); sag(W,{a:[4.6,-8.4,2],b:[4.6,-15,2],drop:.7,r:.14});
const ob=[await W.object('Wood',paint('A',A)), await G.object('Nature',paint('B',B))];
for(const o of ob){ C.view_layer.objects.active=o; bpy.ops.object.select_all({action:'DESELECT'}); o.select_set(true); bpy.ops.object.shade_smooth_by_angle({angle:.6}); }
for(const s of D.materials) if(s.name==='B') s.use_backface_culling=false;
bpy.ops.mesh.primitive_plane_add({size:400,location:[0,0,0]}); const sea=C.active_object; sea.data.materials.append(paint('sea','',[.02,.48,.62,1])); 
const sun=D.objects.new('Sun',D.lights.new('Sun','SUN')); C.scene.collection.objects.link(sun); sun.data.energy=3.1; sun.data.color=[1,.95,.85]; sun.rotation_euler=[.7,-.35,.2];
const w=C.scene.world??D.worlds.new('W'); C.scene.world=w; w.use_nodes=true; const bg=[...w.node_tree.nodes].find(n=>n.type==='BACKGROUND'); bg.inputs.get('Color').default_value=[.62,.82,1,1]; bg.inputs.get('Strength').default_value=.8;
C.scene.render.engine='BLENDER_EEVEE'; C.scene.view_settings.view_transform='Standard';
await ba.render.frame({path:out,view:view??{location:[-10,-42,19],target:[0,-2,7.2],lens:40}});
return {wood:W.tris,nature:G.tris};
