local function vec(x,y,z) return {X=x,Y=y,Z=z} end Vector3={new=vec,zero=vec(0,0,0),one=vec(1,1,1)}
NumberRange={new=function(a,b) return {Min=a,Max=b or a} end}
CACHE["client/Actions"]={send=function(r,...) print("SEND",r,...) end}
workspace={CurrentCamera={ViewportSize=Vector2.new(VW,VH)},GetServerTimeNow=function() return 1000 end}
local RS={BaitStock="bait-spinner:6,bait-fly:3,bait-jig:2,bait-bread:1",BaitRestockAt=1270}
services.ReplicatedStorage=setmetatable({GetAttribute=function(_,k) return RS[k] end},{__index=function() return path("shared") end})
local fish={} for i,f in require(path("shared/Data/Fish")).list do if i%3>0 then fish[f.id]={count=1,bestKg=3} end end
local prof={coins=113e6,pearls=1420,passes={},bought={},rebirths=0,ownedRods={["rod-bamboo"]=true,["rod-driftwood"]=true},ownedRides={["ride-bodyboard"]=true},bait={["bait-fly"]=12},bag={1,2},index=fish}
local function click(root,text) local hit local function f(o) for i,k in o._k do if k._c=="TextLabel" and k.Text==text then for j=i+1,#o._k do if o._k[j]._c=="TextButton" then hit=o._k[j] break end end end f(k) end end f(root) hit.Activated:Fire() end
local function page(name,args,shot,after) local Screen=require(path("client/Screens/"..name))
 local b=Instance.new("Frame") b.Size=UDim2.fromOffset(1672,941) b.BackgroundTransparency=1
 local s=Screen.build({body=b,args=args,close=function() end,open=function() end}) s.render(prof) if s.tick then s.tick() end if after then after(b) end print("SHOT",shot,dump(b)) end
page("Shop",{tab="Rods"},"rods") page("Shop",{tab="Bait"},"bait") page("Surf",nil,"boards") page("Rebirth",nil,"rebirth")
prof.coins=2e9 prof.ownedRods["rod-trident"]=true page("Rebirth",nil,"rebirth-ask",function(b) click(b,"Rebirth") end)
local Daily=require(path("shared/Data/Daily")) local list=Daily.bountiesFor(1) list[1].progress=1 list[2].progress=1 list[2].target=4
prof.daily={lastDay=Daily.today()-1,streak=2} prof.bounties={list=list,chest=false}
page("Daily",nil,"daily") page("Daily",{tab="Bounties"},"bounties") page("Index",nil,"index")
