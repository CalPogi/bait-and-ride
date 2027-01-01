# preview-side.py OUTPREFIX texdir T1,T2.. : like preview-ride.py, but seen from the side, to judge how the wave rises and breaks
import re,subprocess,json,sys,os
r='/home/user/bait-and-ride/';o=sys.argv[1];tx=sys.argv[2];Ts=sys.argv[3]
s=open(r+'game/src/client/Sea/Wave.luau').read();s=s[:s.index('-- ---------- spray')]
sh=open(r+'game/src/client/Sea/Sheet.luau').read();a=sh.index('-- The near part of the sheet');b=sh.index('function Sheet.send')
pre='local Pictures:any={GREENS="abcdefghijklmn",CLEAN=5,light='+('true' if os.environ.get('SEA_LIGHT') else 'false')+'}\nlocal cross,unit,dot=vector.cross,vector.normalize,vector.dot local SUN=unit(vector.create(0.62,0.25,-1)) local min,max,exp=math.min,math.max,math.exp\n'+re.search(r'local SHINE, GOLD =.*',sh)[0]+'\nlocal Color3={new=function(a,b,c) return {a,b,c} end}\nlocal Sheet:any={TILE=40,WRAP=160,drift=0,ahead=0,saving=0} Sheet.__index=Sheet\nfunction Sheet.new(a,b,l) local n=a*b return setmetatable({rows=a,across=b,box={1,a,1,b},turn=1,tints=3,tint=0,rest=false,whole=true,blind=0,slow=false,round=0,at={},uv={},base=table.create(n,vector.zero),shine=table.create(n,1),sky=table.create(n,1),color={},top=table.create(n,4),lit={},phase=0,level=l},Sheet) end\n'
px=open(r+'game/src/client/Sea/Pictures.luau').read();pre+=px[px.index('local SUNWARD'):px.index('local small: buffer')]
extra2=sh[sh.index('local HAZE, WARM'):sh.index('local WIDEST')]
pre+=extra2+sh[a:b].replace('self: Sheet','self: any')
s=re.sub(r'local ReplicatedStorage.*?\n','',s,count=1).replace('require(ReplicatedStorage.Shared.SeaShape)','require("../../game/src/shared/SeaShape") '+("SeaShape.use(true)" if os.environ.get("SEA_LIGHT") else "")).replace('require(ReplicatedStorage.Shared.Data.WaveSkin)','require("../../game/src/shared/Data/WaveSkin")').replace('local Pictures = require(script.Parent.Pictures)\n','')
s=s.replace('local Sheet = require(script.Parent.Sheet)\n','').replace('local create = vector.create\n','local create=vector.create\n'+pre)
s=s.replace('eye: Vector3','eye: any').replace('Vector2.new','(function(a,b) return {a,b} end)')
d=open(r+'tools/studio-tests/sea_drive.client.luau').read()
s+='\nlocal Vector3={new=function(x,y,z) return {X=x,Y=y,Z=z} end}\nlocal function smooth(a,b,x) return ease(a,b,x) end\n'+d[d.index('local function at(T, t0)'):d.index('local clock, began')]
s+='''
for _,T in {%s} do local w,p,n=at(T,40) local _,_,_,sb=at(max(0,T-0.25),40)
 local ex,ey,ez,mx,my=SeaShape.face(w,p.Z+24-w.z,sb); local e={X=ex+mx*11,Y=ey+my*11+1,Z=ez}
 Wave.fill(w,e :: any,true)
 local o={} for k=1,NQ*NK do local a,u,c=sheet.at[k],sheet.uv[k],sheet.color[k] o[k]=string.format("%%.2f,%%.2f,%%.2f,%%.4f,%%.4f,%%.3f,%%.3f,%%.3f",a.x,a.y,a.z+w.z,u[1],u[2],c[1],c[2],c[3]) end
 local l={} for j=1,NQ-1 do for i=1,NK-1 do local c=levelOf(j,i) table.insert(l,if c=='O' then (if w.size>.9 then 'E' else '0') elseif c=='o' then (if w.size>.9 then 'e' else '0') else Pictures.pick(c)) end end
 e={X=ex+150,Y=70,Z=p.Z-120} mx,my=0,0 p=Vector3.new(ex-10,25,p.Z+110) n=Vector3.new(0,0,0)
 print(NK.."|"..table.concat(o,",").."|"..table.concat(l).."|"..table.concat(lit,",").."|"..table.concat({e.X,e.Y,e.Z,p.X+n.X*3,p.Y+n.Y*3+1,p.Z,70},",")) end
'''%Ts
p=r+'tools/studio-tests/_c.luau';open(p,'w').write(s);q=subprocess.run(['/tmp/luau/luau',p],capture_output=True,text=True);os.remove(p)
S=[]
for l in q.stdout.strip().split('\n'):
    if l.count('|')<4: sys.exit(l[-500:]+q.stderr[-1500:])
    nk,v,lev,lit,cam=l.split('|');S.append(dict(nk=int(nk),v=[float(x) for x in v.split(',')],lev=lev,lit=[float(x) for x in lit.split(',')],cam=[float(x) for x in cam.split(',')]))
sys.path.insert(0,r+'tools/studio-tests/water');from draw import draw;draw(S,o,tx)
