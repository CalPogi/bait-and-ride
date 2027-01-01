# python preview-calm.py OUTPREFIX TEXDIR : Calm as the code draws it, from the dock view of sea_drive.
import re,subprocess,json,sys,os
r='/home/user/bait-and-ride/';o=sys.argv[1];look=sys.argv[2] if len(sys.argv)>2 else r+'tools/studio-tests/water/data/look0.png'
cam=json.loads(sys.argv[3]) if len(sys.argv)>3 else [6,11,-226,0,3,-330,62]
s=open(r+'game/src/client/Sea/Calm.luau').read()
s=s.replace('local Pictures = require(script.Parent.Pictures)\n','')
s=re.sub(r'local ReplicatedStorage.*?\n','',s,count=1)
sh=open(r+'game/src/client/Sea/Sheet.luau').read()
sky=open(r+'game/src/client/Sea/Sky.luau').read()
sun=re.search(r'Sky\.SUN\s*=\s*(.*)',sky)[1];print(sun)
a=sh.index('-- The near part of the sheet');b=sh.index('function Sheet.send')
con=re.search(r'local SHINE, GOLD =.*',sh)[0]; 
pre='local create,dot,cross,unit=vector.create,vector.dot,vector.cross,vector.normalize local min,max,exp=math.min,math.max,math.exp local V=create(0.62,0.25,-1) local SUN=unit(V)\n'+con+'\nlocal Color3={new=function(a,b,c) return {a or 0,b or 0,c or 0} end}\n'
extra=re.findall(r'^local (?:BODY|WARM|MIST)[^\n]*',sh,re.M);pre+='\n'.join(extra)+'\n'
pre+='local Pictures:any={GREENS="abcdefghijklmn",CLEAN=5,light='+('true' if os.environ.get('SEA_LIGHT') else 'false')+'}\n'
px=open(r+'game/src/client/Sea/Pictures.luau').read();pre+=px[px.index('local SUNWARD'):px.index('local small: buffer')]
tile=re.search(r'Sheet.TILE = (\d+)',sh)[1]
pre+='local Sheet:any={TILE=%s,WRAP=160,drift=0,ahead=0,saving=0} Sheet.__index=Sheet\nfunction Sheet.new(a,b,l) local n=a*b return setmetatable({rows=a,across=b,box={1,a,1,b},turn=1,tints=3,tint=0,rest=false,whole=true,blind=0,slow=false,round=0,at={},uv={},base=table.create(n,create(0.02,0.09,0.26)),shine=table.create(n,1),sky=table.create(n,1),color={},top=table.create(n,4),phase=0,level=l},Sheet) end\n'%tile
extra2=sh[sh.index('local HAZE, WARM'):sh.index('local WIDEST')]
pre+=extra2+re.sub(r': Sheet\b','',sh[a:b]).replace('self: Sheet','self: any')
s=s.replace('require(ReplicatedStorage.Shared.SeaShape)','require("../../game/src/shared/SeaShape") '+("SeaShape.use(true)" if os.environ.get("SEA_LIGHT") else "")).replace('local Sheet = require(script.Parent.Sheet)',pre)
s=s.replace('--!strict','').replace('eye: Vector3','eye: any').replace('Vector2.new','(function(a,b) return {a,b} end)')
s=s.replace('\nreturn Calm','''
Calm.fill({X=%f,Y=%f,Z=%f} :: any,47.3,true)
local o={} for n=1,N*N do local p,u,c=sheet.at[n],sheet.uv[n],sheet.color[n] table.insert(o,string.format("%%.2f,%%.2f,%%.2f,%%.4f,%%.4f,%%.3f,%%.3f,%%.3f",p.x+midX,p.y,p.z+midZ,u[1],u[2],c[1],c[2],c[3])) end
local l={} for j=1,N-1 do for i=1,N-1 do table.insert(l,Pictures.pick(sheet.level(j,i))) end end print(N.."|"..table.concat(o,",").."|"..table.concat(l))'''%tuple(cam[:3]))
s=s.replace('create(eye.X - cx, eye.Y, eye.Z - cz)','create(eye.X - cx, eye.Y, eye.Z - cz)')
p=r+'tools/studio-tests/_c.luau';open(p,'w').write(s)
q=subprocess.run(['/tmp/luau/luau',p],capture_output=True,text=True);import os;os.remove(p)
if '|' not in q.stdout:sys.exit(q.stdout[-600:]+q.stderr[-1500:])
n,v,l=q.stdout.strip().split('\n')[-1].split('|')
sys.path.insert(0,r+'tools/studio-tests/water');from draw import draw;draw([dict(nk=int(n),v=[float(x) for x in v.split(',')],lev=l,cam=cam)],o,sys.argv[2])
