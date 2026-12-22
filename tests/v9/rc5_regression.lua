-- Arion Freecam | texlua tests/mock.lua [Arion_Freecam.lua]
-- Simulation only. No rendering, physics or input hit testing. Rotations and
-- scheduling are simplified. Use a local trusted script, never fetched code.
table.clear=function(t)for k in pairs(t)do t[k]=nil end end
table.clone=function(t)local n={} for k,v in pairs(t)do n[k]=v end;return n end
TweenInfo={new=function()return {}end}
ColorSequence={new=function(...)return {...}end}
NumberSequence,NumberSequenceKeypoint,ColorSequenceKeypoint=ColorSequence,ColorSequence,ColorSequence

math.clamp=function(x,a,b) return math.min(b,math.max(a,x)) end
table.find=function(t,x) for k,v in ipairs(t) do if v==x then return k end end end
task={defer=function(f,...) f(...) end, delay=function(_,f,...) f(...) end}
warn=error
Enum=setmetatable({},{__index=function(t,k)
 local e=setmetatable({},{__index=function(m,n) m[n]={Name=n,Value=1};return m[n] end});t[k]=e;return e
end})
Enum.RenderPriority.Camera.Value=200
Enum.RenderPriority.Last.Value=2000
local function vec(x,y,z)
 x,y=x or 0,y or 0
 return setmetatable({X=x,Y=y,Z=z or 0,Magnitude=math.sqrt(x*x+y*y+(z or 0)^2)},
 {__sub=function(a,b)return vec(a.X-b.X,a.Y-b.Y,a.Z-b.Z)end,
 __add=function(a,b)return vec(a.X+b.X,a.Y+b.Y,a.Z+b.Z)end,
 __mul=function(a,b) if type(b)=="table" then return vec(a.X*b.X,a.Y*b.Y,a.Z*b.Z) end return vec(a.X*b,a.Y*b,a.Z*b) end,
 __div=function(a,b)return a*(1/b)end,
 __unm=function(a)return a*(-1)end,
 __index=function(a,k)
  if k=="Lerp" then return function(a,b,t)return a+(b-a)*t end end
  if k=="Unit" then return a/a.Magnitude end
  if k=="Dot" then return function(a,b)return a.X*b.X+a.Y*b.Y+a.Z*b.Z end end
 end})
end
Vector2={new=vec,zero=vec(0,0)}
Vector3=Vector2
Color3={fromRGB=vec,new=vec,fromHSV=vec}
UDim={new=function(s,o)return {Scale=s,Offset=o}end}
UDim2={new=function(a,b,c,d)return {X=UDim.new(a,b),Y=UDim.new(c,d)} end,
 fromOffset=function(x,y)return UDim2.new(0,x,0,y)end,fromScale=function(x,y)return UDim2.new(x,0,y,0)end}
local function frame(p,y,z)
 if type(p)=="number" then p=vec(p,y,z) end
 return setmetatable({Position=p or vec(0,0),LookVector=vec(0,0,-1),UpVector=vec(0,1),
 ToOrientation=function()return 0,0,0 end,VectorToWorldSpace=function(_,d)return d end,
 PointToWorldSpace=function(_,d)return p+d end,Lerp=function(a,b,t)return frame(a.Position:Lerp(b.Position,t))end},
 {__add=function(a,d)return frame(a.Position+d)end,__mul=function(a)return a end})
end
CFrame={new=frame,lookAt=frame,Angles=function()return frame()end,fromOrientation=function()return frame()end}
RaycastParams={new=function()return {}end}
OverlapParams=RaycastParams
local live=0
local function signal()
 local s={}
 function s:Connect(f)
  live=live+1
  local c={fn=f}
  function c:Disconnect() if self.fn then live=live-1;self.fn=nil end end
  table.insert(self,c);return c
 end
 function s:fire(...) for _,v in ipairs(self) do if v.fn then v.fn(...) end end end
 return s
end
local nodes={}
local function new(k)
 local n={ClassName=k,Visible=true,Enabled=true,AbsoluteSize=vec(360,720),AbsolutePosition=vec(0,0),
 BackgroundTransparency=0,TextTransparency=0,Transparency=0,CanvasPosition=vec(0,0)}
 for key in ("Activated InputBegan InputEnded InputChanged Destroying DescendantAdded DescendantRemoving ChildAdded ChildRemoved AncestryChanged RenderStepped CharacterRemoving CharacterAdded CharacterAppearanceLoaded PlayerAdded PlayerRemoving WindowFocusReleased Heartbeat Died"):gmatch("%S+") do n[key]=signal() end
 function n:IsA(c)return c==k or c=="BasePart" and k=="Part" end
 function n:GetChildren() local a={} for _,v in ipairs(nodes) do if v.Parent==self then table.insert(a,v) end end return a end
 function n:FindFirstChildOfClass(c)for _,v in ipairs(self:GetChildren())do if v:IsA(c) then return v end end end
 function n:FindFirstChild(c)for _,v in ipairs(self:GetChildren())do if v.Name==c then return v end end end
 function n:Destroy()self.Parent=nil end
 function n:GetPropertyChangedSignal(key)
   self.signals=self.signals or {}
   self.signals[key]=self.signals[key] or signal()
   return self.signals[key]
 end
 function n:IsDescendantOf(parent)
   local n=self.Parent
   while n do if n==parent then return true end; n=n.Parent end
   return false
 end
 function n:FindFirstAncestorOfClass(kind)
   local n=self.Parent
   while n do if n:IsA(kind) then return n end; n=n.Parent end
 end
 function n:GetPivot() return frame() end
 function n:GetDescendants()
  local out={}
  for _,v in ipairs(nodes) do if v:IsDescendantOf(self) then out[#out+1]=v end end
  return out
 end
 table.insert(nodes,n);return n
end
Instance={new=new}
local player,pg,hud,ch,part=new("Player"),new("PlayerGui"),new("ScreenGui"),new("Model"),new("Part")
pg.Parent=player;hud.Parent=pg;player.Character=ch;part.Parent=ch
part.Material=Enum.Material.Plastic;part.Reflectance=.12;part.Color=vec(20,30)
local run,uis,players=new("Run"),new("Input"),new("Players")
players.LocalPlayer=player;players.GetPlayers=function()return {player}end
uis.TouchEnabled=true;uis.GetFocusedTextBox=function()end
local bag=true
local disk,json
function isfile()return disk~=nil end
function readfile()return disk end
function writefile(_,v)disk=v end
local function deepcopy(t)
 if type(t)~="table" then return t end
 local n={} for k,v in pairs(t) do n[k]=deepcopy(v) end return n
end
local services={Players=players,UserInputService=uis,RunService=run,Lighting=new("Lighting"),
 TweenService={Create=function(_,obj,_,props)
  return {Completed=signal(),Play=function()for k,v in pairs(props)do obj[k]=v end end,Cancel=function()end}
 end},
 StarterGui={GetCoreGuiEnabled=function()return bag end,SetCoreGuiEnabled=function(_,_,x)bag=x end},
 ContextActionService={BindActionAtPriority=function(self,k,fn)assert(not self.action);self.action=fn end,UnbindAction=function(self)self.action=nil end},
 HttpService={JSONEncode=function(_,t)json=deepcopy(t);return "mock" end,JSONDecode=function(_,s)assert(s=="mock");return deepcopy(json)end}}
game={GetService=function(_,k)return services[k]end}
workspace=new("Workspace"); workspace.Spherecast=function()end
ch.Parent=workspace
local hum=new("Humanoid");hum.Parent=ch;hum.Health=100
part.MaterialVariant="alpha";part.CurrentPhysicalProperties={Density=10}
local function pump()
 for i=1,8 do run.Heartbeat:fire(.016) end
end
function run:BindToRenderStep(_,priority,fn) assert(not self.step);self.step=fn;self.priority=priority end
function run:UnbindFromRenderStep() self.step=nil end
local function camera()return {Parent=workspace,CameraSubject=hum,ViewportSize=vec(360,720),CFrame=frame(),Focus=frame(),FieldOfView=82,CameraType=Enum.CameraType.Custom}end
workspace.CurrentCamera=camera()
local f=assert(io.open(arg[1] or "Arion_Freecam.lua"))
local start=assert(load(f:read("*a").."\nreturn V,S,root,menu,sliders,launcher,refreshUI,layout,qReset,resetPanel,Camera,openPanel,look", "@Arion_Freecam.lua"))
f:close()
local V,S,root,menu,sliders,launcher,refresh,layout,_,reset,cam,open,look=start()
local function tap(k)assert(V.buttons[k],k).Activated:fire()end
local function undo()V.travel(false)end
local function redo()V.travel(true)end
local count=0
local function check(v,msg)assert(v,msg);count=count+1;print("OK",msg)end

-- RC5 regression tests execute the actual assembled Arion script against Roblox API mocks.
-- This is a deterministic simulation, NOT actual rendering or Roblox/Android runtime.
local function ck(condition,description)
    assert(condition,description)
    print('PASS',description)
end
local function tapCurrent(name)
    assert(V.buttons[name],name).Activated:fire()
end
-- GUI: visible scroll content must not overlap the footer on short screens.
for _,size in ipairs({vec(320,240),vec(360,800),vec(800,360),vec(1080,1920)}) do
    root.AbsoluteSize=size
    layout()
    local page=menu:FindFirstChild('PageSHADE')
    local bottom=page.Position.Y.Offset+page.Size.Y.Offset
    local footerTop=menu.Size.Y.Offset-43
    ck(bottom<=footerTop,'menu content does not overlap footer '..size.X..'x'..size.Y)
end
-- Shading: all loaded characters, late-spawned players, accessories and blocks.
tapCurrent('shading')
pump()
ck(V.settings.shading and part.Reflectance>.12,'local character shaded')
local remote=new('Player');remote.Name='Remote';remote.Character=new('Model');remote.Character.Parent=workspace
local rh=new('Humanoid');rh.Parent=remote.Character
local remoteBody=new('Part');remoteBody.Name='UpperTorso';remoteBody.Material=Enum.Material.Plastic
remoteBody.Reflectance=0;remoteBody.Color=vec(23,44);remoteBody.Parent=remote.Character
players.GetPlayers=function()return {player,remote} end
players.PlayerAdded:fire(remote)
pump()
ck(remoteBody.Reflectance>0,'new remote avatar shaded')
local hat=new('Accessory');hat.Parent=remote.Character
local handle=new('Part');handle.Name='Handle';handle.Material=Enum.Material.Plastic;handle.Reflectance=0;handle.Parent=hat
workspace.DescendantAdded:fire(handle)
pump()
ck(handle.Reflectance>0,'late accessory shaded')
local fresh=new('Model');fresh.Parent=workspace
local freshHum=new('Humanoid');freshHum.Parent=fresh
local freshBody=new('Part');freshBody.Name='Torso';freshBody.Reflectance=0;freshBody.Parent=fresh
remote.Character=fresh;remote.CharacterAdded:fire(fresh);remote.CharacterAppearanceLoaded:fire(fresh)
pump()
ck(freshBody.Reflectance>0,'respawn character shaded')
local block=new('Part');block.Parent=workspace;block.Name='Block';block.Material=Enum.Material.Plastic;block.Reflectance=0
workspace.DescendantAdded:fire(block)
pump()
ck(math.abs(block.Reflectance-.26)<.00001,'RC2 block reflection unchanged')
-- A part below the current strength threshold is not tracked yet.
-- Raising strength must still rescan and eventually shade that part.
V.settings.shadingPower=.1;V.sync()
local highBase=new('Part');highBase.Parent=workspace;highBase.Name='HighBase'
highBase.Reflectance=.20;highBase.Material=Enum.Material.Plastic
workspace.DescendantAdded:fire(highBase)
pump()
ck(math.abs(highBase.Reflectance-.20)<.00001,'low power respects original high reflectance')
V.settings.shadingPower=1;V.sync()
for i=1,24 do run.Heartbeat:fire(.016) end
ck(math.abs(highBase.Reflectance-.26)<.00001,'increased strength revisits previously unmodified blocks')
tapCurrent('shading')
for i=1,20 do run.Heartbeat:fire(.016) end
ck(part.Reflectance==.12 and freshBody.Reflectance==0 and block.Reflectance==0,'shading restoration')
-- Only a gesture that STARTS on the FOV knob may change the FOV.
local fovKnob=root:FindFirstChild('FOVFloating'):FindFirstChild('FOVTouchTarget'):FindFirstChild('FOVTrack'):FindFirstChild('FOVKnob')
local fovRail=root:FindFirstChild('FOVFloating'):FindFirstChild('FOVTouchTarget'):FindFirstChild('FOVTrack')
fovKnob.AbsolutePosition=vec(100,100);fovKnob.AbsoluteSize=vec(22,22)
fovRail.AbsolutePosition=vec(20,107);fovRail.AbsoluteSize=vec(200,8)
local initial=S.baseFov
local outside={UserInputType=Enum.UserInputType.Touch,Position=vec(45,110)}
fovRail.InputBegan:fire(outside); outside.Position=vec(155,110);uis.InputChanged:fire(outside);uis.InputEnded:fire(outside)
ck(S.baseFov==initial,'touch starting on FOV rail ignored')
local on={UserInputType=Enum.UserInputType.Touch,Position=vec(110,110)}
fovKnob.InputBegan:fire(on)
ck(S.baseFov==initial,'FOV touch without movement ignored')
local other={UserInputType=Enum.UserInputType.Touch,Position=vec(112,110)}
other.Position=vec(190,110);uis.InputChanged:fire(other)
ck(S.baseFov==initial,'other finger cannot hijack FOV')
on.Position=vec(145,110);uis.InputChanged:fire(on);uis.InputEnded:fire(on)
ck(S.baseFov~=initial,'drag originating on FOV knob changes FOV')
_G.__ArionFreecamV7Stop()
print('RC5 regression suite completed')
