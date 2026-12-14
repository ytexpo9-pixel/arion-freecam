-- Arion v8.0.0 | texlua tests/mock.lua
math.clamp=function(x,a,b) return math.min(b,math.max(a,x)) end
table.find=function(t,x) for k,v in ipairs(t) do if v==x then return k end end end
task={defer=function(f) f() end}
warn=error
Enum=setmetatable({},{__index=function(t,k)
 local e=setmetatable({},{__index=function(m,n) m[n]={Name=n,Value=1};return m[n] end});t[k]=e;return e
end})
local function vec(x,y,z)
 return setmetatable({X=x,Y=y,Z=z or 0,Magnitude=math.sqrt(x*x+y*y+(z or 0)^2)},
 {__sub=function(a,b)return vec(a.X-b.X,a.Y-b.Y,a.Z-b.Z)end,
 __add=function(a,b)return vec(a.X+b.X,a.Y+b.Y,a.Z+b.Z)end,
 __mul=function(a,b) if type(b)=="table" then return vec(a.X*b.X,a.Y*b.Y,a.Z*b.Z) end return vec(a.X*b,a.Y*b,a.Z*b) end,
 __index={Lerp=function(a,b,t)return a+(b-a)*t end}})
end
Vector2={new=vec,zero=vec(0,0)}
Vector3=Vector2
Color3={fromRGB=vec}
UDim={new=function(s,o)return {Scale=s,Offset=o}end}
UDim2={new=function(a,b,c,d)return {X=UDim.new(a,b),Y=UDim.new(c,d)} end,
 fromOffset=function(x,y)return UDim2.new(0,x,0,y)end,fromScale=function(x,y)return UDim2.new(x,0,y,0)end}
local function frame(p)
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
 for key in ("Activated InputBegan InputEnded InputChanged Destroying ChildAdded CharacterRemoving CharacterAdded PlayerAdded PlayerRemoving WindowFocusReleased Heartbeat Died"):gmatch("%S+") do n[key]=signal() end
 function n:IsA(c)return c==k or c=="BasePart" and k=="Part" end
 function n:GetChildren() local a={} for _,v in ipairs(nodes) do if v.Parent==self then table.insert(a,v) end end return a end
 function n:FindFirstChildOfClass(c)for _,v in ipairs(self:GetChildren())do if v:IsA(c) then return v end end end
 function n:FindFirstChild(c)for _,v in ipairs(self:GetChildren())do if v.Name==c then return v end end end
 function n:Destroy()self.Parent=nil end
 function n:GetPropertyChangedSignal()return signal()end
 function n:GetPivot() return frame() end
 n.GetDescendants=n.GetChildren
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
 StarterGui={GetCoreGuiEnabled=function()return bag end,SetCoreGuiEnabled=function(_,_,x)bag=x end},
 ContextActionService={BindActionAtPriority=function()end,UnbindAction=function()end},
 HttpService={JSONEncode=function(_,t)json=deepcopy(t);return "mock" end,JSONDecode=function(_,s)assert(s=="mock");return deepcopy(json)end}}
game={GetService=function(_,k)return services[k]end}
workspace={Spherecast=function()end}
function run:BindToRenderStep(_,_,fn) assert(not self.step);self.step=fn end
function run:UnbindFromRenderStep() self.step=nil end
local function camera()return {Parent=workspace,CFrame=frame(),Focus=frame(),FieldOfView=82,CameraType=Enum.CameraType.Custom}end
workspace.CurrentCamera=camera()
local f=assert(io.open("Arion_Freecam.lua"))
local start=assert(load(f:read("*a").."\nreturn V,S,root,menu,sliders,launcher,refreshUI,layout,qReset,resetPanel,Camera,openPanel,look"))
f:close()
local V,S,root,menu,sliders,launcher,refresh,layout,_,reset,cam,open,look=start()
local function tap(k)V.buttons[k].Activated:fire()end
local function undo()V.travel(false)end
local function redo()V.travel(true)end
local count=0
local function check(v,msg)assert(v,msg);count=count+1;print("OK",msg)end
check(not menu.Visible and launcher.Visible,"inicio compacto")
for _,size in ipairs({vec(320,568),vec(640,320),vec(280,400)})do
 root.AbsoluteSize=size;layout()
 check(menu.Position.X.Offset+menu.Size.X.Offset<=size.X and menu.Position.Y.Offset+menu.Size.Y.Offset<=size.Y,"panel "..size.X)
end
local touch={UserInputType=Enum.UserInputType.Touch,Position=vec(10,15)}
launcher.InputBegan:fire(touch);uis.InputEnded:fire(touch)
check(menu.Visible,"toque AR")
tap("Bag");check(not bag and hud.Enabled,"mochila independiente");undo()
tap("Pro")
check(S.active and S.smoothStrength==2 and S.baseFov==70 and not bag and not hud.Enabled and not menu.Visible and launcher.Visible and V.settings.opacity==.85,"Cámara Pro")
reset.Activated:fire();reset.Activated:fire()
check(#V.past==2 and bag and hud.Enabled,"doble RESET")
undo();check(S.active and not bag,"undo reset")
undo();check(not S.active and bag,"undo pro")
redo();redo();check(not S.active and bag,"redo doble")
undo();tap("Drone");check(#V.future==0 and S.tab=="DRONE","dron y rama nueva")
undo();check(S.profile=="Cámara Pro","undo dron")
redo();check(S.profile=="Dron urbano","redo dron")
local n=#V.past
local rail=sliders[1].rail
rail.InputBegan:fire(touch)
touch.Position=vec(190,15);uis.InputChanged:fire(touch)
touch.Position=vec(300,15);uis.InputChanged:fire(touch);uis.InputEnded:fire(touch)
check(#V.past==n+1 and S.speed>24,"slider táctil agrupado")
undo();check(S.speed==24,"restaurar velocidad")
tap("gloss");check(part.Reflectance>.12,"brillo")
undo();check(part.Reflectance==.12,"restaurar brillo")
redo();tap("gloss");check(part.Reflectance==.12,"apagar brillo")
for _,v in ipairs(nodes)do if v.Name=="ProfileName" then v.Text="Toma" end end
tap("new");check(#V.profiles==1 and disk=="mock","guardar perfil")
tap("delete");check(#V.profiles==1,"confirmación")
tap("delete");undo();check(#V.profiles==1,"deshacer borrado")
local vehicle=new("Part")
vehicle.CFrame=frame();vehicle.Position=vec(0,0);vehicle.AssemblyLinearVelocity=vec(0,0)
vehicle.IsDescendantOf=function(self)return self.Parent==workspace end
vehicle.GetConnectedParts=function()return {}end
vehicle.Parent=workspace
V.vehicle=vehicle
for i=1,4 do
 V.settings.view=i;run.step(.05)
 check(S.active and V.vehicle==vehicle and S.pos.Magnitude>0,"plano "..i)
end
workspace.Spherecast=function()return {Distance=2}end
local delta=vec(4,0);delta.Unit=vec(1,0)
local original=workspace.Spherecast
workspace.Spherecast=function(_,_,_,d)d.Unit=vec(1,0);return original() end
check(V.limit(vec(0,0),delta).X<2,"obstáculo")
workspace.Spherecast=function()end
vehicle.Parent=nil;run.step(.01);check(not V.vehicle and S.active,"salida de objetivo")
tap("key");S.cam.CFrame=frame(vec(8,0));tap("key");tap("play");run.step(.05)
check(V.play and S.cam.CFrame.Position.X>0,"ruta")
tap("pause");check(V.play.paused,"pausa");tap("stop")
uis.WindowFocusReleased:fire();check(S.axis.Magnitude==0,"pérdida de foco")
workspace.CurrentCamera=camera();run.step(.02);check(S.cam==workspace.CurrentCamera,"cambio de cámara")
player.CharacterRemoving:fire(ch);check(not S.active,"respawn libera cámara")
local hum=new("Humanoid");hum.Parent=ch;player.CharacterAdded:fire(ch)
check(workspace.CurrentCamera.CameraSubject==hum,"nuevo sujeto")
tap("Pro");tap("gloss")
V,S=start()
check(#V.profiles==1 and V.disk,"recargar perfil desde almacenamiento simulado")
check(not run.step and hud.Enabled and bag and part.Reflectance==.12,"reejecución limpia")
tap("load");check(S.active and S.profile=="Toma","aplicar personalizado")
_G.__ArionFreecamV7Stop()
check(live==0 and bag and hud.Enabled and not run.step,"cierre sin eventos activos")
disk="corrupto";V,S=start();check(not V.disk and #V.profiles==0 and disk=="corrupto","archivo inválido protegido")
_G.__ArionFreecamV7Stop()
print(count,"comprobaciones correctas")
