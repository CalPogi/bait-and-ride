workspace={CurrentCamera={ViewportSize=Vector2.new(VW,VH)},GetServerTimeNow=function() return 1000 end}
NumberRange={new=function(a,b) return {Min=a,Max=b or a} end}
local function vec(x,y,z) return {X=x,Y=y,Z=z} end Vector3={new=vec,zero=vec(0,0,0),one=vec(1,1,1)}
CACHE["client/Actions"]={send=function(r,...) print("SEND",r,...) end}
CACHE["client/Controllers/Settings"]={now={music=.6,sounds=.8,lowGraphics=false,shake=true},set=function() end}
local function board() local b=Instance.new("Frame") b.Size=UDim2.fromOffset(1672,941) b.BackgroundTransparency=1 return b end
local function shot(name,b) print("SHOT",name,dump(b)) end
local function page(name,args,as) local b=board() require(path("client/Screens/"..name)).build({body=b,args=args,close=function() end,open=function() end}) shot(as,b) end
services.UserInputService.InputEnded=signal()
page("Settings",nil,"settings")
page("Reveal",{item={speciesId="orca",uid="1",weightKg=3420,sizeId="Huge",mutation="Wet"},value=1,isNew=true},"catch")
local P=require(path("client/Ui/HudParts"))
local function play(name,weather,fish,touch)
 local b=board() local function put(o,x,y) o.Position=UDim2.fromOffset(x,y) o.Parent=b end
 put(P.sign("Shop","hud-ico-shop","red",1),340,48) put(P.sign("Tank","hud-ico-tank","green",1),580,48) put(P.sign("Sell","hud-ico-sell","yellow",1),822,48)
 for i,m in {{"bw-ico-coin","113M"},{"pearl","1.42K"}} do local f,t=P.money(m[1],1) t.Text=m[2] put(f,830+i*172,20) end
 local w,set=P.weather(1) set(weather.id,"2:10") put(w,1350,14) put(P.gear(1),1500,30)
 for i,m in {{"Index","bw-ico-index"},{"Daily","bw-ico-daily"},{"Rewards","bw-ico-rewards"}} do put(P.side(m[1],m[2],.95),14,70+i*140) end
 if fish and #fish>0 then local c=P.weatherCard(weather,fish,1,function() end) put(c,1096,154) end
 if not (touch and fish) then
 for i,m in {{"Pets","bw-ico-draws"},{"Rebirth","bw-ico-rebirth"},{"Store","hud-store"}} do put(P.side(m[1],m[2],.95),if touch then 1450 else 147,70+i*140) end end
 local C=require(path("client/Ui/Canvas")) local c=C.on(b) -- as Controllers/Run draws them
 if touch then for _,r in {{1452,"v3-run",.74},{1592,"v3-jump",.6}} do C.fit(c,"v3-round",r[1],862,124,124) C.fit(c,r[2],r[1],862,124*r[3],124*r[3]) end end
 shot(name,b)
end
local W=require(path("shared/Data/Weather")) local F=require(path("shared/Data/Fish"))
play("play",W.byId.sunny) play("storm",W.byId.storm,{F.byId["storm-swordfish"],F.byId.kraken}) play("blood",W.byId["blood-moon"],{F.byId["phoenix-fish"],F.byId["dragon-arowana"]}) play("touch",W.byId.sunny,nil,true)

for _,touch in {false,true} do local b=board() local C=require(path("client/Ui/Canvas"))
 local function put(o,x,y) o.Position=UDim2.fromOffset(x,y) o.Parent=b end
 local k=touch and .95 or .95
 for i,m in {{"Index","bw-ico-index"},{"Daily","bw-ico-daily"},{"Pets","pet-pup"},{"Draws","bw-ico-draws"},{"Events","lb-trophy"},{"Rewards","bw-ico-rewards"},{"Rebirth","bw-ico-rebirth"},{"Store","hud-store"}} do
  local c,r if touch then c,r=(i-1)%2+((i-1)//4)*2,((i-1)%4)//2 else c,r=(i-1)%2,(i-1)//2 end
  put(P.side(m[1],m[2],k),touch and c>1 and 1317+(c-2)*138 or 14+c*138,210+r*140) end
 put(P.sign("Shop","hud-ico-shop","red",1),340,48) put(P.sign("Tank","hud-ico-tank","green",1),580,48) put(P.sign("Sell","hud-ico-sell","yellow",1),822,48)
 for i,m in {{"bw-ico-coin","113M"},{"pearl","1.42K"}} do local f,t=P.money(m[1],1) t.Text=m[2] put(f,830+i*172,20) end
 local w,set=P.weather(1) set("sunny","2:10") put(w,1350,14) put(P.gear(1),1500,30)
 if touch then local c=C.on(b) for _,r in {{1452,"v3-run",.74},{1592,"v3-jump",.6}} do C.fit(c,"v3-round",r[1],862,124,124) C.fit(c,r[2],r[1],862,124*r[3],124*r[3]) end end
 shot(touch and "hud-touch" or "hud-pc",b) end
