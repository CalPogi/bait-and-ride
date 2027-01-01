# preview-side.py OUTPREFIX texdir T1,T2.. : like preview-ride.py, but seen from the side, to judge how the wave rises and breaks
import re,subprocess,json,sys,os
r='/home/user/bait-and-ride/';o=sys.argv[1];tx=sys.argv[2];Ts=sys.argv[3]
s=open(r+'game/src/client/Sea/Wave.luau').read();s=s[:s.index('-- ---------- spray')]
sh=open(r+'game/src/client/Sea/Sheet.luau').read();a=sh.index('-- The colours of a third');b=sh.index('function Sheet.send')
pre='local Pictures={GREENS="abcdefghijklmn",CLEAN=5}\nlocal cross,unit,dot=vector.cross,vector.normalize,vector.dot local SUN=unit(vector.create(0.62,0.25,-1)) local min,exp=math.min,math.exp\n'+re.search(r'local SHINE, GOLD =.*',sh)[0]+'\nlocal Color3={new=function(a,b,c) return {a,b,c} end}\nlocal Sheet:any={TILE=80,WRAP=160,drift=0} Sheet.__index=Sheet\nfunction Sheet.new(a,b,l) local n=a*b return setmetatable({rows=a,across=b,at={},uv={},base=table.create(n,vector.zero),shine=table.create(n,1),sky=table.create(n,1),color={},phase=0,level=l},Sheet) end\n'
extra2=sh[sh.index('local HAZE, WARM'):sh.index('local WIDEST')]
pre+=extra2+sh[a:b].replace('self: Sheet','self: any')
s=re.sub(r'local ReplicatedStorage.*?\n','',s,count=1).replace('require(ReplicatedStorage.Shared.SeaShape)','require("../../game/src/shared/SeaShape")').replace('require(ReplicatedStorage.Shared.Data.WaveSkin)','require("../../game/src/shared/Data/WaveSkin")').replace('local Pictures = require(script.Parent.Pictures)\n','')
s=s.replace('local Sheet = require(script.Parent.Sheet)\n','').replace('local create = vector.create\n','local create=vector.create\n'+pre)
s=s.replace('eye: Vector3','eye: any').replace('Vector2.new','(function(a,b) return {a,b} end)')
d=open(r+'tools/studio-tests/sea_drive.client.luau').read()
s+='\nlocal Vector3={new=function(x,y,z) return {X=x,Y=y,Z=z} end}\nlocal function smooth(a,b,x) return ease(a,b,x) end\n'+d[d.index('local function at(T, t0)'):d.index('local clock, began')]
s+='''
for _,T in {%s} do local w,p,n=at(T,40) local _,_,_,sb=at(max(0,T-0.25),40)
 local ex,ey,ez,mx,my=SeaShape.face(w,p.Z+24-w.z,sb); local e={X=ex+mx*11,Y=ey+my*11+1,Z=ez}
 Wave.fill(w,e :: any,true)
 local o={} for k=1,NQ*NK do local a,u,c=sheet.at[k],sheet.uv[k],sheet.color[k] o[k]=string.format("%%.2f,%%.2f,%%.2f,%%.4f,%%.4f,%%.3f,%%.3f,%%.3f",a.x,a.y,a.z+w.z,u[1],u[2],c[1],c[2],c[3]) end
 local l={} for j=1,NQ-1 do for i=1,NK-1 do local c=levelOf(j,i) table.insert(l,if c=='O' then (if w.size>.9 then 'e' else '0') else c) end end
 e={X=ex+150,Y=70,Z=p.Z-120} mx,my=0,0 p=Vector3.new(ex-10,25,p.Z+110) n=Vector3.new(0,0,0)
 print(NK.."|"..table.concat(o,",").."|"..table.concat(l).."|"..table.concat({e.X,e.Y,e.Z,p.X+n.X*3,p.Y+n.Y*3+1,p.Z,70},",")) end
'''%Ts
p=r+'tools/studio-tests/_c.luau';open(p,'w').write(s);q=subprocess.run(['/tmp/luau/luau',p],capture_output=True,text=True);os.remove(p)
S=[]
for l in q.stdout.strip().split('\n'):
    if l.count('|')<3: sys.exit(l[-500:]+q.stderr[-1500:])
    nk,v,lev,cam=l.split('|');S.append(dict(nk=int(nk),v=[float(x) for x in v.split(',')],lev=lev,cam=[float(x) for x in cam.split(',')]))
json.dump(S,open('/tmp/side.json','w'))
js=open('/tmp/calm2.js').read()
a=js.index("const im={w:");b=js.index("for(const f of ['Rt'")
js=js[:a]+"const im={};for(const l of '0123TR')im[l]='data:image/png;base64,'+fs.readFileSync(process.argv[3]+'/look'+l+'.png','base64');"+js[b:]
js=js.replace("await p.evaluate(async([im,s])=>","let k=0;for(const s of JSON.parse(fs.readFileSync('/tmp/side.json')))  {await p.evaluate(async([im,s])=>").replace("document.body.append","document.body.innerHTML='';document.body.append")
a=js.index("const ix=[],n=s.n");b=js.index("R.render(S,cam)")
body=js[a:b];shader=body[body.index("new T.ShaderMaterial"):]
shader=shader.replace("X.w}","X[st?'0':l]},h:{value:'0abcdefghijklmn'.includes(l)?1.:1.},g:{value:1-.15*Math.min(1,st/5)-.35*u},lace:{value:1-Math.min(1,st/5)},rt:{value:X.R},k0:{value:new T.Vector3((3+u)/255,(11+54*u)/255,(40+42*u)/255)}").replace("uniform sampler2D m;","uniform sampler2D m;uniform float h;uniform vec3 k0;uniform float g;uniform float lace;uniform sampler2D rt;").replace('t.r),t.a)','t.r*(lace<1.?o/max(a,.004):1.)),a)').replace('vec3(.012,.045,.155)','k0').replace("u*.5","u*h").replace("t=texture2D(m,u*h);","t=texture2D(m,u*h);float o=(t.r<.24?0.:t.a*lace),a=lace<1.?o+texture2D(rt,u*h).r*g*(1.-o):t.a;")
js=js[:a]+"for(const l of '0abcdefghijklmn123T'){const st='abcdefghijklmn'.indexOf(l)+1,u=Math.max(0,st-5)/9;const ix=[],nk=s.nk;for(let c=0;c<s.lev.length;c++)if(s.lev[c]==l){const j=Math.floor(c/(nk-1)),i=c%(nk-1),a=j*nk+i;ix.push(a,a+nk,a+1,a+1,a+nk,a+nk+1)}const g=new T.BufferGeometry();g.setAttribute('position',new T.Float32BufferAttribute(P,3));g.setAttribute('uv',new T.Float32BufferAttribute(U,2));g.setAttribute('color',new T.Float32BufferAttribute(C,3));g.setIndex(ix);S.add(new T.Mesh(g,"+shader+"}"+js[b:]
js=js.replace("JSON.parse(fs.readFileSync('/tmp/calm2.json'))","s").replace("await p.screenshot({path:process.argv[2]});","await p.screenshot({path:process.argv[2]+(k++)+'.png'})};")
open('/tmp/side.js','w').write(js);q=subprocess.run(['node','/tmp/side.js',o,tx],capture_output=True,text=True);print(q.stdout[-500:],q.stderr[-900:])
