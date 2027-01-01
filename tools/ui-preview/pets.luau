workspace={CurrentCamera={ViewportSize=Vector2.new(VW,VH)},GetServerTimeNow=function() return 1000 end}
CACHE["client/Actions"]={send=function(r,...) print("SEND",r,...) end}
local Screen=require(path("client/Screens/Pets")) local D=require(path("shared/Data/Pets"))
local have={} for _,i in {"duck","frog","pup","hermit","otter","cat","redpanda","dragon"} do have[i]=true end
local mine={pearls=340,pets=have,equipped="dragon",since=12}
local function body() local b=Instance.new("Frame") b.Size=UDim2.fromOffset(1672,941) b.BackgroundTransparency=1 return b end
local function nop() end
for _,t in {"Reef","Frost","Mine"} do local b=body()
 Screen.build({body=b,args={tab=t},close=nop,open=nop,hatch=nop,equip=nop}).render(mine) advance(clock+2) print("SHOT",t,dump(b)) end
local egg=D.eggs[1]
local b=body() Screen.egg(b,egg,2) advance(clock+2) print("SHOT","egg",dump(b))
b=body() Screen.one(b,egg,{pet="fox",new=true},nop,nop) advance(clock+2) print("SHOT","one",dump(b))
b=body() local g={} for i,p in {"gull","duck","axolotl","frog","pup","parrot","hermit","cat","capybara","duck"} do g[i]={pet=p,new=not have[p]} if i==10 then g[i].new=false end end
Screen.ten(b,g,nop) advance(clock+2) print("SHOT","ten",dump(b))
