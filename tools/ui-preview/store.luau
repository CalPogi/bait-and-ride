workspace={CurrentCamera={ViewportSize=Vector2.new(VW,VH)},GetServerTimeNow=function() return 1000 end}
CACHE["client/Actions"]={send=function(r,...) print("SEND",r,...) end}
CACHE["client/Prices"]={of=function(i) return i.robux end,load=function() end}
local data=require(path("shared/Data/Store")) for _,i in data.items do i.robloxId=1 end
local Screen=require(path("client/Screens/Store"))
local prof={passes={["lucky-charm"]=true},bought={},rebirths=0}
for _,t in {"Packs","Passes","Boosts","Pearls","Coins"} do
 local b=Instance.new("Frame") b.Size=UDim2.fromOffset(1672,941) b.BackgroundTransparency=1
 local s=Screen.build({body=b,args={tab=t},close=function() end,open=function() end}) s.render(prof) advance(clock+2) print("SHOT",t,dump(b)) end
