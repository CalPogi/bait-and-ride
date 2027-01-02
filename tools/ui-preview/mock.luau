-- A stand-in for the parts of Roblox the menu pages use; run.py puts it in front of the real modules.
local clock=0
local queue={}
local os={clock=function() return clock end,time=function() return 0 end}
local task={delay=function(d,f) table.insert(queue,{t=clock+d,f=f}) end,spawn=function(f) end,wait=function() end,defer=function(f) f() end}
local function advance(to) while true do local bi for i,q in queue do if q.t<=to and (not bi or q.t<queue[bi].t) then bi=i end end if not bi then break end local q=table.remove(queue,bi) clock=math.max(clock,q.t) q.f() end clock=to end
local function signal() local s={h={}} function s:Connect(f) local c={f=f} table.insert(s.h,c) function c:Disconnect() local i=table.find(s.h,c) if i then table.remove(s.h,i) end end return c end function s:Once(f) local c c=s:Connect(function(...) c:Disconnect() f(...) end) return c end function s:Fire(...) for _,c in table.clone(s.h) do c.f(...) end end return s end
local V2={} V2.__index=V2 local Vector2={new=function(x,y) return setmetatable({X=x or 0,Y=y or 0,T="Vector2"},V2) end}
local C3={} C3.__index=C3 local Color3={}
function Color3.new(r,g,b) return setmetatable({R=r or 0,G=g or 0,B=b or 0,T="Color3"},C3) end
function Color3.fromRGB(r,g,b) return Color3.new(r/255,g/255,b/255) end
function Color3.fromHex(h) h=string.gsub(h,"#","") return Color3.fromRGB(tonumber(string.sub(h,1,2),16),tonumber(string.sub(h,3,4),16),tonumber(string.sub(h,5,6),16)) end
function C3:Lerp(o,t) assert(o,"Lerp nil") return Color3.new(self.R+(o.R-self.R)*t,self.G+(o.G-self.G)*t,self.B+(o.B-self.B)*t) end
local UDim={new=function(s,o) return {Scale=s,Offset=o,T="UDim"} end}
local U2={} local UDim2={}
function UDim2.new(a,b,c,d) if type(a)=="table" then return setmetatable({X=a,Y=b,T="UDim2"},U2) end return setmetatable({X=UDim.new(a or 0,b or 0),Y=UDim.new(c or 0,d or 0),T="UDim2"},U2) end
function UDim2.fromOffset(x,y) return UDim2.new(0,x,0,y) end function UDim2.fromScale(x,y) return UDim2.new(x,0,y,0) end
U2.__add=function(a,b) return UDim2.new(a.X.Scale+b.X.Scale,a.X.Offset+b.X.Offset,a.Y.Scale+b.Y.Scale,a.Y.Offset+b.Y.Offset) end
U2.__sub=function(a,b) return UDim2.new(a.X.Scale-b.X.Scale,a.X.Offset-b.X.Offset,a.Y.Scale-b.Y.Scale,a.Y.Offset-b.Y.Offset) end
local ColorSequenceKeypoint={new=function(t,v) return {t,v} end} local NumberSequenceKeypoint=ColorSequenceKeypoint
local function seq(a,b) if type(a)=="table" and not a.T then return {T="Seq",k=a} end return {T="Seq",k={{0,a},{1,b or a}}} end
local ColorSequence={new=seq} local NumberSequence={new=seq}
local Rect={new=function(...) return {T="Rect",...} end}
local function enum() return setmetatable({},{__index=function(t,k) local v=setmetatable({T="Enum",n=k},{__index=function(_,q) return {T="Enum",n=q} end}) rawset(t,k,v) return v end}) end
local Enum=enum()
local TweenInfo={new=function(t,s,d,r,rev,del) return {t=t,r=r or 0,del=del or 0} end}
local Random={new=function(seed) local r=seed or 5 local o={} local function n() r=(r*16807)%2147483647 return r/2147483647 end n() function o:NextNumber(a,b) if a then return a+(b-a)*n() end return n() end function o:NextInteger(a,b) return a+math.floor(n()*(b-a+1)) end return o end}
local typeof=function(v) if type(v)=="table" then return v.T or "table" end return type(v) end
local defaults={GuiObject={Size=UDim2.new(),Position=UDim2.new(),AnchorPoint=Vector2.new(),Visible=true,ZIndex=1,Rotation=0,BackgroundTransparency=0,BackgroundColor3=Color3.new(.64,.64,.64),ImageTransparency=0,ImageColor3=Color3.new(1,1,1)}}
local created=0
local Instance={} local IM={}
local gui={Frame=1,ScrollingFrame=1,TextButton=1,TextLabel=1,ImageLabel=1,ImageButton=1}
function Instance.new(c) created+=1 local o={_c=c,_k={},_p={},_a={},_s={}} for k,v in (gui[c] and defaults.GuiObject or {}) do o._p[k]=v end if c=="UIScale" then o._p.Scale=1 end o._p.Name=c return setmetatable(o,IM) end
local M={}
function M:GetChildren() return table.clone(self._k) end
function M:ClearAllChildren() for _,c in table.clone(self._k) do c:Destroy() end end
function M:Destroy() if self._d then return end self.Destroying:Fire() self:ClearAllChildren() self.Parent=nil self._d=true end
function M:IsA(c) return self._c==c or (c=="GuiObject" and gui[self._c]==1) end
function M:FindFirstChildOfClass(c) for _,k in self._k do if k._c==c then return k end end end
function M:FindFirstChild(n) for _,k in self._k do if k.Name==n then return k end end end
function M:WaitForChild(n) return self:FindFirstChild(n) or error("no child "..n) end
function M:SetAttribute(k,v) self._a[k]=v end function M:GetAttribute(k) return self._a[k] end
function M:GetPropertyChangedSignal(k) self._s["p"..k]=self._s["p"..k] or signal() return self._s["p"..k] end
function M:GetAttributeChangedSignal(k) self._s["a"..k]=self._s["a"..k] or signal() return self._s["a"..k] end
local evs={Destroying=1,Activated=1,MouseButton1Down=1,MouseButton1Up=1,MouseLeave=1,InputBegan=1}
IM.__index=function(o,k) if o._p[k]==nil and (k=="AbsoluteCanvasSize" or k=="CanvasPosition") then return Vector2.new(0,0) end if M[k] then return M[k] end if evs[k] then o._s[k]=o._s[k] or signal() return o._s[k] end return o._p[k] end
IM.__newindex=function(o,k,v) if rawget(o,"_d") and k~="Parent" then return end
 if k=="Parent" then local p=o._p.Parent if p then local i=table.find(p._k,o) if i then table.remove(p._k,i) end end o._p.Parent=v if v then if v._d then error("parent destroyed") end table.insert(v._k,o) end return end
 if v==nil then error("nil property "..k.." on "..o._c) end
 if type(v)=="number" and v~=v then error("NaN "..k) end
 o._p[k]=v local s=o._s["p"..k] if s then s:Fire() end end
local FREEZE=false
local TweenService={Create=function(_,obj,info,goal) local t={Completed=signal()} function t:Cancel() end function t:Play() if info.r==-1 then return end local function go() for k,v in goal do obj[k]=v end t.Completed:Fire() end if obj._d then return end task.delay(info.t+info.del,function() if not obj._d then go() end end) end return t end}
local TextService={GetTextSize=function(_,t,size) local w=0 for _,c in utf8.codes(t) do w+=(WIDTH[utf8.char(c)] or 0.55) end return Vector2.new(w*size/1.21,size) end}
local step=signal()
local player=Instance.new("Player") player:SetAttribute("DrawsRestricted",RESTRICT) local pg=Instance.new("PlayerGui") pg.Name="PlayerGui" pg.Parent=player
local services={TweenService=TweenService,TextService=TextService,GuiService={ReducedMotionEnabled=false,TopbarInset={Height=58}},Players={LocalPlayer=player},RunService={RenderStepped=step},ContentProvider={},SoundService={},AvatarEditorService={},HttpService={},UserInputService={PreferredInput="KeyboardAndMouse",GetPropertyChangedSignal=signal}}
local shared={}
services.ReplicatedStorage=setmetatable({},{__index=function() return path("shared") end})
local game={GetService=function(_,n) return services[n] or error("svc "..n) end}
function path(p) return setmetatable({_path=p},{__index=function(t,k) if k=="Parent" then return path(string.match(p,"^(.*)/[^/]+$") or "") end return path(p.."/"..k) end}) end
local MODS,CACHE={}, {}
local function require(p) local n=p._path if CACHE[n]==nil then CACHE[n]=(MODS[n] or error("no module "..n))(path(n)) end return CACHE[n] end
local function warn(...) print("WARN",...) end
local function js(v) local t=typeof(v)
 if t=="Instance" then return "null" elseif t=="Vector2" then return `[{v.X},{v.Y}]` elseif t=="Color3" then return `[{v.R*255},{v.G*255},{v.B*255}]` elseif t=="UDim2" then return `[{v.X.Scale},{v.X.Offset},{v.Y.Scale},{v.Y.Offset}]` elseif t=="UDim" then return `[{v.Scale},{v.Offset}]` elseif t=="Rect" then return `[{v[1]},{v[2]},{v[3]},{v[4]}]` elseif t=="Enum" then return `"{v.n}"` elseif t=="Seq" then local o={} for _,k in v.k do table.insert(o,`[{k[1]},{js(k[2])}]`) end return "["..table.concat(o,",").."]"
 elseif t=="string" then return '"'..string.gsub(string.gsub(v,"\\","\\\\"),'"','\\"')..'"' elseif t=="number" or t=="boolean" then return tostring(v) end return "null" end
local function dump(o) local a={} for k,v in o._p do if k~="Parent" then table.insert(a,`"{k}":{js(v)}`) end end local c={} for _,k in o._k do table.insert(c,dump(k)) end return `\{"c":"{o._c}","p":\{{table.concat(a,",")}\},"k":[{table.concat(c,",")}]}` end

if workspace==nil then workspace={} end
