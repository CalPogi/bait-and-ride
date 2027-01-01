local function vec(x,y,z) return {X=x,Y=y,Z=z} end Vector3={new=vec,zero=vec(0,0,0),one=vec(1,1,1)}
NumberRange={new=function(a,b) return {Min=a,Max=b or a} end}
services.ReplicatedStorage=setmetatable({GetAttribute=function(_,k) return if k=="Weather" then "aurora" else nil end},{__index=function() return path("shared") end})
workspace={CurrentCamera={ViewportSize=Vector2.new(VW,VH)},GetServerTimeNow=function() return 1798845000 end}
CACHE["client/Actions"]={send=function(r,...) print("SEND",r,...) end}
CACHE["client/State"]={DrawResult=signal()} services.Players.LocalPlayer.GetAttribute=function() return false end
local Screen=require(path("client/Screens/Draws")) local D=require(path("shared/Data/Pets"))
local have={} for _,i in {"duck","frog","pup","hermit","otter","cat","redpanda","dragon"} do have[i]=true end
local mine={pearls=340,pets=have,petsOut={"dragon"},drawPity={["egg-reef"]=12},freeEggs={},rebirths=0,passes={},bought={},boosts={},bag={},index={},event={start=0,points=0,claimed=0}}
local free={} for k,v in mine do free[k]=v end free.freeEggs={["egg-reef"]=1,["egg-storm"]=2}

local function body() local b=Instance.new("Frame") b.Size=UDim2.fromOffset(1672,941) b.BackgroundTransparency=1 return b end
local function nop() end
for _,t in {"Reef","Storm","Storm-won","Reef-free","Frost"} do local b=body()
 Screen.build({body=b,args={tab=t:match("^%a+")},close=nop,open=nop}).render(if t:find("-") then free else mine) advance(clock+2) print("SHOT",t,dump(b)) end
local egg=D.eggs[1]
local b=body() Screen.egg(b,egg,2) advance(clock+2) print("SHOT","egg",dump(b))
b=body() Screen.one(b,egg,{pet="fox",new=true},nop,nop) advance(clock+2) print("SHOT","one",dump(b))
b=body() local g={} for i,p in {"gull","duck","axolotl","frog","pup","parrot","hermit","cat","capybara","duck"} do g[i]={pet=p,new=not have[p]} if i==10 then g[i].new=false end end
Screen.ten(b,g,nop) advance(clock+2) print("SHOT","ten",dump(b))

b=body() require(path("client/Screens/Pets")).build({body=b,close=nop,open=nop}).render(mine) print("SHOT","Pets",dump(b))
for _,n in {"","coin-rush","giant-tide","pearl-dive","rare-skies"} do local T=workspace.GetServerTimeNow if n=="" then workspace.GetServerTimeNow=function() return 1798845000+14*86400+36000 end end
 b=body() b.ClipsDescendants=true require(path("client/Screens/Events")).build({body=b,args={tab=n},close=nop,open=nop,}).render({event={start=({require(path("shared/Data/Events")).at(workspace.GetServerTimeNow())})[2],points=17,claimed=1}}) advance(clock+1) print("SHOT","ev-"..n,dump(b)) workspace.GetServerTimeNow=T end
b=body() require(path("client/Screens/Bag")).build({body=b,args={tab="Pets"},close=nop,open=nop}).render(mine) print("SHOT","bag",dump(b))
