CACHE["client/Actions"]={send=function(r,...) print("SEND",r,...) end}
local dr=signal() CACHE["client/State"]={DrawResult=dr}
local Screen=require(path("client/Screens/Draws"))
local prof={pearls=5000,drawPity={rods=41,boards=12},spirits={["spirit-bubble-wisp"]=true},ownedRods={["rod-sakura"]=true},ownedRides={}}
local function shot(n,root) print("SHOT",n,dump(root)) end
local function click(root,text) local hit local function f(o) if o._c=="TextButton" then for _,k in o._k do if k._c=="TextLabel" and k.Text==text then hit=o end end end for _,k in o._k do if k._p.Visible~=false then f(k) end end end f(root) if not hit then error("no button "..text) end if not hit.Visible then error("hidden "..text) end hit.Activated:Fire() end
local function page(tab) local b=Instance.new("Frame") b.Size=UDim2.fromOffset(1672,941) b.BackgroundTransparency=1 local opened={} local s=Screen.build({body=b,args={tab=tab},close=function() end,open=function(n,a) print("OPEN",n,a.tab) end}) s.render(prof) return b,s end
for _,t in {"Spirits","Rods","Boards"} do local b=page(t) advance(clock+3) shot(t,b) if t=="Spirits" then click(b,"All odds") shot("odds7",b) click(b,"Close") end if t=="Rods" then click(b,"All odds") shot("odds",b) end if t=="Rods" then click(b,"Bag") click(b,"Close") click(b,"Draw ×10") click(b,"Draw ×10") end b:ClearAllChildren() end
if FULL then
prof.pearls=20 local b,s=page("Rods") advance(clock+1) click(b,"Draw ×1") shot("poor",b) prof.pearls=5000 s.render(prof)
local r={} for i,v in {1,2,1,3,1,1,5,2,1,4} do table.insert(r,{index=v,new=v>3,refund=v==3 and 20 or 0}) end
local function rev() return pg:FindFirstChild("DrawReveal") end
local function open(rr) local G=Instance.new G=nil dr:Fire("rods",rr) end
-- the gui's window size
local onew=Instance.new Instance={new=function(c) local o=onew(c) if c=="ScreenGui" then o._p.AbsoluteSize=Vector2.new(VW,VH) end return o end}
local t0=clock open(r) for _,t in {.3,.9,1.3,1.7,2.0,2.1,2.5,3.2,3.7,4.3} do advance(t0+t) step:Fire() shot("pull"..t,rev()) end
advance(t0+4.7) step:Fire() advance(clock+3) shot("one1",rev())
local tap=nil local function T() for _,k in rev()._k[1]._k do if k.Name=="Tap" then k.Activated:Fire() end end end
for i=2,10 do T() advance(clock+2) if i==4 or i==7 or i==10 then shot("one"..i,rev()) end end T() advance(clock+2) shot("all",rev())
click(rev(),"Again ×10") click(rev(),"OK") assert(rev()==nil)
open(r) click(rev(),"Skip") advance(clock+2) assert(#rev()._k==1) click(rev(),"OK")
open({r[7]}) advance(clock+4.7) step:Fire() advance(clock+2) shot("single",rev()) advance(clock+4) click(rev(),"Again ×1") click(rev(),"OK")
services.GuiService.ReducedMotionEnabled=true open(r) advance(clock+1) shot("calm",rev()) click(rev(),"Skip") click(rev(),"OK")
b:ClearAllChildren() dr:Fire("rods",r) assert(rev()==nil,"reveal after close") print("created",created) end
