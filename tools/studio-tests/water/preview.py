# python preview.py OUTDIR t1,t2,.. : flat preview of the lighter water (vertex colours + painted pictures, no lighting), to tune it without Studio. Needs bench.py run first, LUAU, node with playwright.
import json,gzip,subprocess,os,sys,re,base64
out=sys.argv[1];os.makedirs(out,exist_ok=True);A=json.load(gzip.open('data/probe.json.gz','rt'));L=os.environ.get('LUAU','luau')
src=open('/tmp/b_light.luau').read();T=[float(x) for x in sys.argv[2].split(',')];S=[]
a=src.index('local a=os.clock()')
body=src[:a];body=re.sub(r'local ST=.*?\}\}\s*\n','\n',body,flags=re.S)
body=body.split('local sea:any=water("G")')[0]+'local sea:any=water("G")\n'
# levels again, from the source
lv=src[src.index('	local function levelOf'):src.index('	-- a mesh may be 2048')]
body=body.replace('	function S.raw()','	function S.level(j,i) return levelOf(j,i) end\n	function S.raw()')
for t in T:
    r=A[round(t*30)-1];body+='do local s={z=%f,t=%f,ox=%f,lock=%f,r0=%f,zc=0,hh=8} sea.fill(s,vc(%f,%f,%f),true) local P,N,U,C,nq,nk=sea.raw() local o={} for n=1,nq*nk do table.insert(o,string.format("%%.2f,%%.2f,%%.2f,%%.4f,%%.4f,%%.3f,%%.3f,%%.3f",P[n].x,P[n].y,P[n].z,U[n].x,U[n].y,C[n].x,C[n].y,C[n].z)) end local l={} for j=1,nq-1 do for i=1,nk-1 do table.insert(l,sea.level(j,i)) end end print(nk.."|"..table.concat(o,",").."|"..table.concat(l)) end\n'%(r['G']['z'],r['G']['t'],r['G']['ox'],r['big']['lock'],r['big']['r0'],*r['cam'][12:15])
open('/tmp/pv.luau','w').write(body);o=subprocess.run([L,'-O2','/tmp/pv.luau'],capture_output=True,text=True);lines=o.stdout.strip().split('\n')
if len(lines)!=len(T):sys.exit(o.stdout[-500:]+o.stderr[-800:])
for t,l in zip(T,lines):
    nk,v,lev=l.split('|');r=A[round(t*30)-1];S.append(dict(t=t,nk=int(nk),v=[float(x) for x in v.split(',')],lev=lev,cam=r['cam'],fov=r['fov'],z=r['G']['z']))
json.dump(S,open('/tmp/pv.json','w'))
js='''const{chromium}=require('playwright'),fs=require('fs');(async()=>{const b=await chromium.launch({args:['--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader','--ignore-gpu-blocklist']}),p=await b.newPage({viewport:{width:960,height:444}});p.on('pageerror',e=>console.log(e.message));
await p.setContent('<body style="margin:0">');await p.addScriptTag({path:'/mnt/project-files/surf-and-boss/approved-sea/three.min.js'});const im={};for(const l of '0C123T')im[l]='data:image/png;base64,'+fs.readFileSync('data/look'+l+'.png','base64');for(const f of ['Rt','Lf','Up','Dn','Bk','Ft'])im['s'+f]='data:image/png;base64,'+fs.readFileSync('data/sky-'+f+'.png','base64');
await p.evaluate(async im=>{const T=window.THREE;window.R=new T.WebGLRenderer({preserveDrawingBuffer:true,antialias:true});R.setSize(960,444);document.body.append(R.domElement);R.outputColorSpace=T.LinearSRGBColorSpace;const ld=s=>new Promise(r=>new T.TextureLoader().load(s,r));window.X={};for(const k in im){const t=X[k]=await ld(im[k]);t.wrapS=t.wrapT=1000;t.anisotropy=8;t.flipY=false;t.needsUpdate=true}},im);
for(const s of JSON.parse(fs.readFileSync('/tmp/pv.json'))){await p.evaluate(s=>{const T=THREE,S=new T.Scene(),n=s.v.length/8,P=[],U=[],C=[];for(let i=0;i<n;i++){const o=i*8;P.push(s.v[o],s.v[o+1],s.v[o+2]+s.z);U.push(s.v[o+3],s.v[o+4]);C.push(s.v[o+5],s.v[o+6],s.v[o+7])}
const cam=new T.PerspectiveCamera(s.fov,960/444,.5,9000);cam.matrixAutoUpdate=false;cam.matrix.fromArray(s.cam);cam.matrixWorldNeedsUpdate=true;const e=new T.Vector3(...s.cam.slice(12,15));
const sky={Rt:[[1,0,0],[0,0,1],[0,1,0]],Lf:[[-1,0,0],[0,0,-1],[0,1,0]],Bk:[[0,0,1],[-1,0,0],[0,1,0]],Ft:[[0,0,-1],[1,0,0],[0,1,0]],Up:[[0,1,0],[1,0,0],[0,0,1]]};for(const f in sky){const[d,r,u]=sky[f].map(a=>new T.Vector3(...a)),g=new T.BufferGeometry(),q=[[-1,1],[1,1],[1,-1],[-1,-1]],ps=[];for(const[a,b]of q){const w=d.clone().addScaledVector(r,a*(f=='Up'?-1:1)).addScaledVector(u,b).multiplyScalar(4000).add(e);ps.push(w.x,w.y,w.z)}g.setAttribute('position',new T.Float32BufferAttribute(ps,3));g.setAttribute('uv',new T.Float32BufferAttribute([0,0,1,0,1,1,0,1],2));g.setIndex([0,1,2,0,2,3]);S.add(new T.Mesh(g,new T.MeshBasicMaterial({map:X['s'+f],side:2,depthWrite:false})))}
for(const l of '0C123T'){const ix=[],nk=s.nk;for(let c=0;c<s.lev.length;c++)if(s.lev[c]==l){const j=Math.floor(c/(nk-1)),i=c%(nk-1),a=j*nk+i;ix.push(a,a+nk,a+1,a+1,a+nk,a+nk+1)}const g=new T.BufferGeometry();g.setAttribute('position',new T.Float32BufferAttribute(P,3));g.setAttribute('uv',new T.Float32BufferAttribute(U,2));g.setAttribute('color',new T.Float32BufferAttribute(C,3));g.setIndex(ix);
S.add(new T.Mesh(g,new T.ShaderMaterial({side:2,uniforms:{m:{value:X[l]},e:{value:e}},vertexShader:'attribute vec3 color;varying vec3 c,w;varying vec2 u;void main(){c=color;u=uv;w=position;gl_Position=projectionMatrix*viewMatrix*vec4(position,1.);}',fragmentShader:'varying vec3 c,w;varying vec2 u;uniform sampler2D m;uniform vec3 e;void main(){vec4 t=texture2D(m,u);vec3 k=mix(c,mix(vec3(.012,.045,.155),vec3(.95,.95,.935),t.r),t.a);gl_FragColor=vec4(mix(k,vec3(.66,.64,.64),clamp((distance(w,e)-60.)/2140.,0.,1.)),1.);}'})))}
R.render(S,cam)},s);await p.screenshot({path:process.argv[2]+'/'+s.t+'.png'})}await b.close()})()'''
open('/tmp/pv.js','w').write(js);print(subprocess.run(['node','/tmp/pv.js',out],capture_output=True,text=True))
