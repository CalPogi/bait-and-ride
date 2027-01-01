# python bench.py : runs both versions' wave maths outside Roblox (needs the luau program, path in LUAU), plain and compiled, on real film moments
import json,gzip,subprocess,os,re
L=os.environ.get('LUAU','luau')
A=json.load(gzip.open('data/probe.json.gz','rt'))
shim='''
local sin, cos, sqrt, max, min, exp, abs, clamp, floor = math.sin, math.cos, math.sqrt, math.max, math.min, math.exp, math.abs, math.clamp, math.floor
local function ease(a: number, b: number, x: number): number local t = clamp((x - a) / (b - a), 0, 1) return t * t * (3 - 2 * t) end
local function mix(a: number, b: number, t: number): number return a + (b - a) * t end
local V={} local vc=vector.create
local Vector3={new=vc,zero=vc(0,0,0),yAxis=vc(0,1,0)} local Vector2={new=function(x,y) return vc(x,y,0) end,zero=vc(0,0,0)} local Color3={new=function(a,b,c) return vc(a,b,c) end}
local Workspace={GetAttribute=function() end}
local CF={} CF.__index=CF function CF.PointToObjectSpace(s,p) return p-vc(0,0,s.z) end function CF.VectorToObjectSpace(s,p) return p end
local CFrame={new=function(x,y,z) return setmetatable({z=z},CF) end}
local DATA={} local function raw(n) return DATA.b end
'''
def sheet(f,k):
    s=json.load(gzip.open(f,'rt'))[k];v=s['V'];n=[len(s['QS']),len(s['KS'])]+s['QS']+[a[0] for a in s['KS']]+[1e9 if a[1] is None else a[1] for a in s['KS']]
    for c in range(3):n+=[p[c] for p in v]
    return n
for name,src,f in (('first','water.client.luau','data/sheets.json.gz'),('light','water-light.client.luau','data/sheets-light.json.gz')):
    s=open(src).read();core=s[s.index('-- ---------- the numbers the sea obeys'):s.index('-- ---------- light and sky')]
    i=core.index('	function S.send');j=core.index('	-- local space to the world') if name=='first' else core.index('	function S.place');core=core[:i]+core[j:]
    core=core.replace('	-- local space to the world: the dock\'s sheet lies across the view\n','');core=re.sub(r'	function S\.(place|show)\(.*\n','',core)
    core=core.replace('Vector3.new(0.62, 0.25, -1).Unit','vector.normalize(Vector3.new(0.62, 0.25, -1))').replace('NOR[n] = Vector3.new(vy * uz - vz * uy, vz * ux - vx * uz, vx * uy - vy * ux).Unit','NOR[n] = vector.normalize(Vector3.new(vy * uz - vz * uy, vz * ux - vx * uz, vx * uy - vy * ux))')
    d=sheet(f,'G');st='{'+','.join('{z=%f,t=%f,ox=%f,lock=%f,r0=%f,zc=%f,hh=%f,e=vc(%f,%f,%f)}'%(a['G']['z'],a['G']['t'],a['G']['ox'],a['big']['lock'],a['big']['r0'],a['O']['zc'],a['O']['h'],*a['cam'][12:15]) for a in A[779:1139:12])+'}'
    t=shim+'local nums={'+','.join('%.5g'%x for x in d)+'}\nDATA.b=buffer.create(#nums*4) for i,v in nums do buffer.writef32(DATA.b,i*4-4,v) end\n'.replace('\\n','\n')+core+f'''
local sea:any=water("G") local ST={st}
for _,s in ST do sea.fill(s,s.e) end
local a=os.clock() for _=1,4 do for _,s in ST do sea.fill(s,s.e) end end
print("{name}",string.format("%.2f ms a frame",(os.clock()-a)*1000/4/#ST))
if "{name}"=="light" then local P,N,U,C,nq,nk=sea.raw() local bad,big=0,0 for n=1,nq*nk do for _,v in {{P[n],N[n],U[n],C[n]}} do if v.x~=v.x or v.y~=v.y or v.z~=v.z then bad+=1 end end if C[n].x>.8 then big+=1 end if n%nk~=0 and abs(U[n+1].x-U[n].x)*80>3*vector.magnitude(P[n+1]-P[n])+1 then bad+=1 end end print("bad numbers",bad,"sunny points",big,"points",nq*nk) end
'''
    open('/tmp/b_%s.luau'%name,'w').write(t)
    for fl in ([],['--codegen']): print('compiled' if fl else 'plain   ',subprocess.run([L,'-O2']+fl+['/tmp/b_%s.luau'%name],capture_output=True,text=True).stdout.strip() or 'FAILED')
