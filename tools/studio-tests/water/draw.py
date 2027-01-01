# draw.py: draws scenes of the game's sea outside Studio, for preview-*.py. scenes: list of dict(nk= columns, v=[x,y,z,u,v,r,g,b ...],
# lev= a level for each cell, cam=[eye, target, field of view]). The pictures are put together as client/Sea/Pictures.luau does, and like
# Roblox's they are not smoothed with distance, so grain shows here too.
import base64,io,json,os,subprocess,tempfile,numpy as np
from PIL import Image
D=os.path.dirname(os.path.abspath(__file__));G='abcdefghijklmn';CLEAN=5;FAR=dict(x=128,w=64,y=32,z=4)
SUNNY=dict(p=.05,q=.18,r=.42,v=.6);BLOTS=.55
def pictures(tx):
    light=bool(os.environ.get('SEA_LIGHT'));N=256 if light else 512 # the light sea's pictures are half as wide
    def L(n):i=Image.open(f'{tx}/look{n}.png');return np.asarray(i.resize((i.width//2,)*2,Image.BOX) if light else i).astype(float)
    half=np.asarray(Image.open(f'{tx}/look0.png').resize((N,N),Image.BOX)).astype(float);R=L('R');out={}
    y,x=np.mgrid[0:N,0:N]*np.pi*2/N;S=np.sin
    patch=S(x*2+1.3*S(y*3))*S(y*2+1.1*S(x*3+2))+.5*S(x*7+2*S(y*5))*S(y*6+x);k=((patch+1.2)/2.4).clip(0,1)
    dk=S(x+1.5*S(y*3+1)+.6*S(x*2+y*4))*S(y*4+1.4*S(x*2)+.5*S(x*3-y*3))+.35*S(x*3+2*S(y*5+1))*S(y*7+2*S(x*3));dk=((dk+1.2)/2.4).clip(0,1)
    for l in '0123T'+G+G.upper()+'xwyzpqrv':
        st=CLEAN if l in FAR or l in SUNNY else G.find(l.lower())+1;u=max(0,st-CLEAN)/(len(G)-CLEAN);much=1-.88*u;lace=1-min(1,st/CLEAN);dark=np.array([3+8*u,11+84*u,40+58*u]);g=0
        if l in FAR:
            n=FAR[l];w=N//n;sh=np.zeros((n,n));al=R.reshape(n,w,n,w).mean((1,3))*(.3 if l in 'yz' else 1)
        elif st:
            turned=l!=l.lower();low=R.T if turned and lace==0 else R
            if lace==0:
                cover=((.24 if light and l=='q' else SUNNY.get(l,.03+.06*(1-u) if turned else 0))*(2.6*k*k if turned else .5+k)).clip(0,.9)
                i2=np.arange(N)*2%N;fine=R[np.ix_(i2,i2)];fine=fine.T if turned else fine
                g=((1-fine/230-(1-cover)**3.2)/.3).clip(0,1)*(cover>.004)
            low=low*much;o=np.where(half[...,0]<60,0,half[...,1]*lace);al=o+low*(1-o/255);sh=half[...,0]*o/np.maximum(al,1);al=np.maximum(al,255*g)
        else:t=L(l);sh,al=t[...,0],t[...,1]
        c=dark+(np.array([243,242,238])-dark)*(sh[...,None]/255);b=io.BytesIO()
        if st and lace==0 and l not in FAR:c=c+(np.array([255,248,232])-c)*np.asarray(g)[...,None]
        if st and lace==0 and l!=l.lower() and u>0:
            bl=BLOTS*min(1,u*4)*(1-.45*u);d=((dk-.45+R.T/255*.05)/.5).clip(0,1);d=(d*d*(3-2*d)*bl*(np.asarray(g)<.5));q=.3*u
            al=al+(np.maximum(al,150+R.T*.35)-al)*d;c=c+(np.array([3+8*q,11+84*q,40+58*q])-c)*d[...,None]
        Image.fromarray(np.concatenate([c,al[...,None]],-1).round().clip(0,255).astype('uint8'),'RGBA').save(b,'png');out[l]='data:image/png;base64,'+base64.b64encode(b.getvalue()).decode()
    for f in('Rt','Lf','Up','Bk','Ft'):out['s'+f]='data:image/png;base64,'+base64.b64encode(open(f'{D}/data/sky-{f}.png','rb').read()).decode()
    return out
JS=r"""const{chromium}=require('playwright'),fs=require('fs');(async()=>{const[im,S0,out]=JSON.parse(fs.readFileSync(process.argv[2]));const b=await chromium.launch({args:['--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader','--ignore-gpu-blocklist']}),p=await b.newPage({viewport:{width:1280,height:720}});p.on('pageerror',e=>console.log(e.message));
await p.setContent('<body style="margin:0">');await p.addScriptTag({path:'/mnt/project-files/surf-and-boss/approved-sea/three.min.js'});
await p.evaluate(async im=>{const T=window.THREE,R=window.R=new T.WebGLRenderer({preserveDrawingBuffer:true,antialias:true});R.setSize(1280,720);document.body.append(R.domElement);R.outputColorSpace=T.LinearSRGBColorSpace;const X=window.X={};
for(const k in im){const i=new Image();i.src=im[k];await i.decode();const t=X[k]=new T.Texture(i);t.wrapS=t.wrapT=k[0]=='s'?1001:1000;t.flipY=false;t.premultiplyAlpha=false;if(k[0]!='s'){t.generateMipmaps=false;t.minFilter=T.LinearFilter}t.needsUpdate=true}},im);
let k=0;for(const s of S0){await p.evaluate(s=>{const tint=(u,q)=>[3+8*u,11+84*u,40+58*u].map(x=>x*q/255),even=(C,lit,k,th)=>{const q0=(1-.88*k)*.685*th,d0=tint(k,q0);return C.map((c,i)=>{const u=lit?lit[Math.floor(i/3)]:0,q=(1-.88*u)*.685;return Math.min(1,Math.max(0,(c*(1-q)+tint(u,q)[i%3]-d0[i%3])/(1-q0)))})};
const T=window.THREE,X=window.X,S=new T.Scene(),P=[],U=[],C=[];for(let i=0;i<s.v.length;i+=8){P.push(s.v[i],s.v[i+1],s.v[i+2]);U.push(s.v[i+3],s.v[i+4]);C.push(s.v[i+5],s.v[i+6],s.v[i+7])}
const c=s.cam,cam=new T.PerspectiveCamera(c[6],1280/720,.5,9000),e=new T.Vector3(c[0],c[1],c[2]);cam.position.copy(e);cam.lookAt(c[3],c[4],c[5]);
const sky={Rt:[[1,0,0],[0,0,1],[0,1,0]],Lf:[[-1,0,0],[0,0,-1],[0,1,0]],Bk:[[0,0,1],[-1,0,0],[0,1,0]],Ft:[[0,0,-1],[1,0,0],[0,1,0]],Up:[[0,1,0],[1,0,0],[0,0,1]]};for(const f in sky){const[d,r,u]=sky[f].map(a=>new T.Vector3(...a)),g=new T.BufferGeometry(),q=[[-1,1],[1,1],[1,-1],[-1,-1]],ps=[];for(const[a,b]of q){const w=d.clone().addScaledVector(r,a*(f=='Up'?-1:1)).addScaledVector(u,b).multiplyScalar(4000).add(e);ps.push(w.x,w.y,w.z)}g.setAttribute('position',new T.Float32BufferAttribute(ps,3));g.setAttribute('uv',new T.Float32BufferAttribute([0,0,1,0,1,1,0,1],2));g.setIndex([0,1,2,0,2,3]);S.add(new T.Mesh(g,new T.MeshBasicMaterial({map:X['s'+f],side:2,depthWrite:false})))}
for(const l of new Set(s.lev)){const ix=[],nk=s.nk;for(let c=0;c<s.lev.length;c++)if(s.lev[c]==l){const j=Math.floor(c/(nk-1)),i=c%(nk-1),a=j*nk+i;ix.push(a,a+nk,a+1,a+1,a+nk,a+nk+1)}const g=new T.BufferGeometry();g.setAttribute('position',new T.Float32BufferAttribute(P,3));g.setAttribute('uv',new T.Float32BufferAttribute(U,2));g.setAttribute('color',new T.Float32BufferAttribute('yz'.includes(l)?even(C,s.lit,0,.3):s.lit&&'ABCDEFGHIJKLMN'.includes(l)?even(C,s.lit,Math.max(0,'ABCDEFGHIJKLMN'.indexOf(l)+1-5)/9,1):C.map(c=>Math.min(1,c)),3));g.setIndex(ix);
S.add(new T.Mesh(g,new T.ShaderMaterial({side:2,uniforms:{m:{value:X[l]},e:{value:e},fog:{value:new T.Vector3(...s.fog)}},vertexShader:'attribute vec3 color;varying vec3 c,w;varying vec2 u;void main(){c=color;u=uv;w=position;gl_Position=projectionMatrix*viewMatrix*vec4(position,1.);}',fragmentShader:'varying vec3 c,w;varying vec2 u;uniform sampler2D m;uniform vec3 e,fog;void main(){vec4 t=texture2D(m,u);gl_FragColor=vec4(mix(min(vec3(1.),mix(c,t.rgb,t.a)*vec3(.72,.74,.80)+.27*t.rgb*t.a),fog,clamp((distance(w,e)-40.)/1560.,0.,1.)),1.);}'})))}
window.R.render(S,cam)},s);await p.screenshot({path:out+(k++)+'.png'})}await b.close()})()"""
def horizon(cam): # the haze's colour, as in client/Sea/Sky.luau
    x,z=cam[3]-cam[0],cam[5]-cam[2];front=abs(z)>=abs(x);m=max(abs(x),abs(z))
    f=('Ft' if z<0 else 'Bk') if front else ('Rt' if x>0 else 'Lf');u=((x if z<0 else -x) if front else (z if x>0 else -z))/m
    a=np.asarray(Image.open(f'{D}/data/sky-{f}.png').convert('RGB'));n=a.shape[0]
    return [float(c)/255 for c in a[min(n-1,int((1-.02/(1 if m else 1))/2*n)),min(n-1,int((u+1)/2*n))]]
def draw(scenes,out,tx):
    for s in scenes:s['fog']=horizon(s['cam'])
    d=tempfile.mkdtemp();json.dump([pictures(tx),scenes,out],open(d+'/in.json','w'));open(d+'/d.js','w').write(JS)
    q=subprocess.run(['node',d+'/d.js',d+'/in.json'],capture_output=True,text=True);print(q.stdout[-500:],q.stderr[-900:])
