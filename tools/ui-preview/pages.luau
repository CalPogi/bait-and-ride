local function vec(x,y,z) return {X=x,Y=y,Z=z} end Vector3={new=vec,zero=vec(0,0,0),one=vec(1,1,1)}
NumberRange={new=function(a,b) return {Min=a,Max=b or a} end}
CACHE["client/Actions"]={send=function(r,...) print("SEND",r,...) end}
workspace={CurrentCamera={ViewportSize=Vector2.new(VW,VH)},GetServerTimeNow=function() return 1000 end}
local LB='x'
services.ReplicatedStorage=setmetatable({GetAttribute=function(_,k) return if k=="Leaderboards" then LB else nil end},{__index=function() return path("shared") end})
local names={"RodMaster_Lina","kraken_kid","BigReelRob","You","splashy22","TunaTuesday","Coral_Cass","deepwaterdan","NetProfit","fishstix"}
local rows={} for i=1,40 do rows[i]={name=names[(i-1)%10+1],userId=i==4 and 1 or 100+i,score=150000/i} end
services.HttpService={JSONDecode=function() return {heaviest=rows,tank=rows,robux={}} end}
services.Players=services.Players or {} 
pcall(function() services.Players.LocalPlayer.UserId=1 end)
local F=require(path("shared/Data/Fish")) local S={"Small","Normal","Big","Huge","Colossal"}
local function fish(n,step) local t={} for i=1,n do local f=F.list[(i*step)%#F.list+1] t[i]={uid=tostring(100-i),speciesId=f.id,sizeId=S[i%5+1],weightKg=f.minKg+(f.maxKg-f.minKg)*.4,mutation=i%4==1 and "Gold" or nil} end return t end
local prof={coins=113e6,pearls=1420,passes={},bought={},boosts={},rebirths=0,ownedRods={["rod-bamboo"]=true,["rod-driftwood"]=true},ownedRides={["ride-bodyboard"]=true},rodId="rod-bamboo",rideId="ride-bodyboard",baitId="bait-bread",
 bait={["bait-fly"]=12,["bait-jig"]=30},bag=fish(23,7),tank=fish(4,11),tankSlots=5,tankBank=45200,tankSettledAt=990,index={},pets={fox=true,duck=true},petsOut={"fox"},freeEggs={},event={start=0,points=0,claimed=0},styles={["rodskin-clownfish"]=true},wears={rod="rodskin-clownfish"},social={discord=true}}
for i,r in require(path("shared/Data/Gear")).rods do if i<7 then prof.ownedRods[r.id]=true end end
local function page(name,args,shot,p) local b=Instance.new("Frame") b.Size=UDim2.fromOffset(1672,941) b.BackgroundTransparency=1
 local s=require(path("client/Screens/"..name)).build({body=b,args=args,close=function() end,open=function() end}) s.render(p or prof) if s.tick then s.tick() end print("SHOT",shot,dump(b)) end
page("Bag",nil,"a-fish") page("Bag",{bulk=true},"b-bulk") page("Bag",{tab="Rods"},"c-rods") page("Bag",{tab="Pets"},"d-pets")
page("Tank",nil,"e-tank") page("Rewards",nil,"f-rewards") page("Leaderboards",nil,"g-top")
