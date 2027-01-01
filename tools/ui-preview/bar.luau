-- the item bar of the HUD, both looks
workspace={CurrentCamera={ViewportSize=Vector2.new(VW,VH)},GetServerTimeNow=function() return 1000 end}
NumberRange={new=function(a,b) return {Min=a,Max=b or a} end}
local function vec(x,y,z) return {X=x,Y=y,Z=z} end Vector3={new=vec,zero=vec(0,0,0),one=vec(1,1,1)}
local P=require(path("client/Ui/HudParts"))
local ITEMS={{"rod-sakura","6 km",true},{"bait-worm","∞",true},{"bait-bread","10"},{"",""},{"coelacanth","84.9 kg"},{"salmon","14.9 kg"},{"bluefin-tuna","199 kg"},{"octopus","41.5 kg"},{"great-white","1961 kg"}}
for _,look in {"glass"} do
 local b=Instance.new("Frame") b.Size=UDim2.fromOffset(1672,941) b.BackgroundTransparency=1
 for i,m in ITEMS do local o,set=P.slot(i,1) o.Position=UDim2.fromOffset(290+(i-1)*106,800) o.Parent=b set(m[1],m[2],m[3]==true) end
 local o,set=P.bag(1) set("29/40") o.Position=UDim2.fromOffset(1262,786) o.Parent=b
 print("SHOT",look,dump(b))
end
