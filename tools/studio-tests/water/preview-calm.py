# Draws the game's own Calm.luau outside Studio (needs luau at /tmp/luau, playwright). preview-ride.py does the same for Wave.luau and needs this one run first.
# python calm.py OUT.png [look0.png]  : Calm as the code draws it, from the dock view of sea_drive
import re,subprocess,json,sys
r='/home/user/bait-and-ride/';o=sys.argv[1];look=sys.argv[2] if len(sys.argv)>2 else r+'tools/studio-tests/water/data/look0.png'
cam=json.loads(sys.argv[3]) if len(sys.argv)>3 else [6,11,-226,0,3,-330,62]
s=open(r+'game/src/client/Sea/Calm.luau').read()
s=re.sub(r'local ReplicatedStorage.*?\n','',s,count=1)
sh=open(r+'game/src/client/Sea/Sheet.luau').read()
sky=open(r+'game/src/client/Sea/Sky.luau').read()
sun=re.search(r'Sky\.SUN\s*=\s*(.*)',sky)[1];print(sun)
a=sh.index('-- The colours of a third');b=sh.index('function Sheet.send')
con=re.search(r'local SHINE, GOLD =.*',sh)[0]; 
pre='local create,dot,cross,unit=vector.create,vector.dot,vector.cross,vector.normalize local min,exp=math.min,math.exp local V=create(0.62,0.25,-1) local SUN=unit(V)\n'+con+'\nlocal Color3={new=function(a,b,c) return {a or 0,b or 0,c or 0} end}\n'
extra=re.findall(r'^local (?:BODY|WARM|MIST)[^\n]*',sh,re.M);pre+='\n'.join(extra)+'\n'
tile=re.search(r'Sheet.TILE = (\d+)',sh)[1]
pre+='local Sheet:any={TILE=%s,WRAP=160,drift=0} Sheet.__index=Sheet\nfunction Sheet.new(a,b,l) local n=a*b return setmetatable({rows=a,across=b,at={},uv={},base=table.create(n,create(0.02,0.09,0.26)),shine=table.create(n,1),sky=table.create(n,1),color={},phase=0},Sheet) end\n'%tile
extra2=sh[sh.index('local HAZE, WARM'):sh.index('local WIDEST')]
pre+=extra2+re.sub(r': Sheet\b','',sh[a:b]).replace('self: Sheet','self: any')
s=s.replace('require(ReplicatedStorage.Shared.SeaShape)','require("../../game/src/shared/SeaShape")').replace('local Sheet = require(script.Parent.Sheet)',pre)
s=s.replace('--!strict','').replace('eye: Vector3','eye: any').replace('Vector2.new','(function(a,b) return {a,b} end)')
s=s.replace('\nreturn Calm','''
Calm.fill({X=%f,Y=%f,Z=%f} :: any,47.3,true)
local o={} for n=1,N*N do local p,u,c=sheet.at[n],sheet.uv[n],sheet.color[n] table.insert(o,string.format("%%.2f,%%.2f,%%.2f,%%.4f,%%.4f,%%.3f,%%.3f,%%.3f",p.x+midX,p.y,p.z+midZ,u[1],u[2],c[1],c[2],c[3])) end
print(N.."|"..table.concat(o,","))'''%tuple(cam[:3]))
s=s.replace('create(eye.X - cx, eye.Y, eye.Z - cz)','create(eye.X - cx, eye.Y, eye.Z - cz)')
p=r+'tools/studio-tests/_c.luau';open(p,'w').write(s)
q=subprocess.run(['/tmp/luau/luau',p],capture_output=True,text=True);import os;os.remove(p)
if '|' not in q.stdout:sys.exit(q.stdout[-600:]+q.stderr[-1500:])
n,v=q.stdout.strip().split('\n')[-1].split('|')
json.dump(dict(n=int(n),v=[float(x) for x in v.split(',')],cam=cam),open('/tmp/calm2.json','w'))
js=r'''const{chromium}=require('playwright'),fs=require('fs');(async()=>{const b=await chromium.launch({args:['--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader','--ignore-gpu-blocklist']}),p=await b.newPage({viewport:{width:1280,height:720}});p.on('pageerror',e=>console.log(e.message));
await p.setContent('<body style="margin:0">');await p.addScriptTag({path:'/mnt/project-files/surf-and-boss/approved-sea/three.min.js'});const im={w:'data:image/png;base64,'+fs.readFileSync(process.argv[3],'base64')};for(const f of ['Rt','Lf','Up','Bk','Ft'])im['s'+f]='data:image/png;base64,'+fs.readFileSync('SKY/sky-'+f+'.png','base64');
await p.evaluate(async([im,s])=>{const T=window.THREE,R=new T.WebGLRenderer({preserveDrawingBuffer:true,antialias:true});R.setSize(1280,720);document.body.append(R.domElement);R.outputColorSpace=T.LinearSRGBColorSpace;const X={};for(const k in im){const t=X[k]=await new Promise(r=>new T.TextureLoader().load(im[k],r));t.wrapS=t.wrapT=1000;t.anisotropy=4;t.flipY=false;t.needsUpdate=true}
const S=new T.Scene(),P=[],U=[],C=[];for(let i=0;i<s.v.length;i+=8){P.push(s.v[i],s.v[i+1],s.v[i+2]);U.push(s.v[i+3],s.v[i+4]);C.push(s.v[i+5],s.v[i+6],s.v[i+7])}
const c=s.cam,cam=new T.PerspectiveCamera(c[6],1280/720,.5,9000),e=new T.Vector3(c[0],c[1],c[2]);cam.position.copy(e);cam.lookAt(c[3],c[4],c[5]);
const sky={Rt:[[1,0,0],[0,0,1],[0,1,0]],Lf:[[-1,0,0],[0,0,-1],[0,1,0]],Bk:[[0,0,1],[-1,0,0],[0,1,0]],Ft:[[0,0,-1],[1,0,0],[0,1,0]],Up:[[0,1,0],[1,0,0],[0,0,1]]};for(const f in sky){const[d,r,u]=sky[f].map(a=>new T.Vector3(...a)),g=new T.BufferGeometry(),q=[[-1,1],[1,1],[1,-1],[-1,-1]],ps=[];for(const[a,b]of q){const w=d.clone().addScaledVector(r,a*(f=='Up'?-1:1)).addScaledVector(u,b).multiplyScalar(4000).add(e);ps.push(w.x,w.y,w.z)}g.setAttribute('position',new T.Float32BufferAttribute(ps,3));g.setAttribute('uv',new T.Float32BufferAttribute([0,0,1,0,1,1,0,1],2));g.setIndex([0,1,2,0,2,3]);S.add(new T.Mesh(g,new T.MeshBasicMaterial({map:X['s'+f],side:2,depthWrite:false})))}
const ix=[],n=s.n;for(let j=0;j<n-1;j++)for(let i=0;i<n-1;i++){const a=j*n+i;ix.push(a,a+n,a+1,a+1,a+n,a+n+1)}const g=new T.BufferGeometry();g.setAttribute('position',new T.Float32BufferAttribute(P,3));g.setAttribute('uv',new T.Float32BufferAttribute(U,2));g.setAttribute('color',new T.Float32BufferAttribute(C,3));g.setIndex(ix);
S.add(new T.Mesh(g,new T.ShaderMaterial({side:2,uniforms:{m:{value:X.w},e:{value:e}},vertexShader:'attribute vec3 color;varying vec3 c,w;varying vec2 u;void main(){c=color;u=uv;w=position;gl_Position=projectionMatrix*viewMatrix*vec4(position,1.);}',fragmentShader:'varying vec3 c,w;varying vec2 u;uniform sampler2D m;uniform vec3 e;void main(){vec4 t=texture2D(m,u*.5);vec3 k=mix(c,mix(vec3(.012,.045,.155),vec3(.95,.95,.935),t.r),t.a);gl_FragColor=vec4(mix(k,vec3(.66,.64,.64),clamp((distance(w,e)-40.)/1560.,0.,1.)),1.);}'})));R.render(S,cam)},[im,JSON.parse(fs.readFileSync('/tmp/calm2.json'))]);await p.screenshot({path:process.argv[2]});await b.close()})()'''.replace('SKY',r+'tools/studio-tests/water/data')
open('/tmp/calm2.js','w').write(js);q=subprocess.run(['node','/tmp/calm2.js',o,look],capture_output=True,text=True);print(q.stdout[-500:],q.stderr[-500:])
