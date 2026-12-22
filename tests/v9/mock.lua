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
 local n={Offset=vec(0,0),ClassName=k,Visible=true,Enabled=true,AbsoluteSize=vec(360,720),AbsolutePosition=vec(0,0),
 BackgroundTransparency=0,TextTransparency=0,Transparency=0,CanvasPosition=vec(0,0)}
 for key in ("Activated InputBegan InputEnded InputChanged Destroying DescendantAdded DescendantRemoving ChildAdded ChildRemoved AncestryChanged RenderStepped CharacterRemoving CharacterAdded PlayerAdded PlayerRemoving WindowFocusReleased Heartbeat Died"):gmatch("%S+") do n[key]=signal() end
 function n:IsA(c)return c==k or c=="BasePart" and k=="Part" end
 function n:GetChildren() local a={} for _,v in ipairs(nodes) do if v.Parent==self then table.insert(a,v) end end return a end
 function n:FindFirstChildOfClass(c)for _,v in ipairs(self:GetChildren())do if v:IsA(c) then return v end end end
 function n:FindFirstChild(c)for _,v in ipairs(self:GetChildren())do if v.Name==c then return v end end end
 function n:Destroy()
  self.Parent=nil
  for _,v in ipairs(self.Activated) do v:Disconnect() end
 end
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
local disk,json,legacy,writes=nil,nil,false,0
function isfile(path)return disk~=nil and (legacy and path=="Arion_profiles_v8.json" or not legacy and path=="Arion_profiles_v9.json") end
function readfile()return disk end
function writefile(path,v)assert(path=="Arion_profiles_v9.json");legacy=false;writes=writes+1;disk=v end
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
local originalColor=part.Color
tap("people");pump();check(part.Reflectance>.12,"brillo")
check(part.CustomPhysicalProperties==nil and part.Color==originalColor,"sin escritura de física ni tinte")
undo();pump();check(part.Reflectance==.12,"restaurar brillo")
redo();tap("people");pump();check(part.Reflectance==.12,"apagar brillo")
local function setName(name)
 for _,v in ipairs(nodes)do if v.Name=="ProfileName" then v.Text=name end end
end
tap("peopleFinish");tap("blocksFinish");tap("blocksFinish")
check(V.settings.peopleFinish==2 and V.settings.blocksFinish==3,"aceite y caramelo")
setName("Toma")
tap("new");check(#V.profiles==1 and disk=="mock","guardar perfil")
tap("delete");check(#V.profiles==1,"confirmación")
tap("delete");undo();check(#V.profiles==1,"deshacer borrado")
local streamed=new("Part")
streamed.Parent=workspace;streamed.Material=Enum.Material.Plastic;streamed.Reflectance=.05
streamed.Color=vec(10,40,90)
tap("blocks")
workspace.DescendantAdded:fire(streamed);pump()
check(streamed.Reflectance>.05 and streamed.Material==Enum.Material.Plastic,"bloques en streaming")
streamed.Reflectance=.77;tap("blocks");pump()
check(streamed.Reflectance==.77,"respetar reflectancia del juego")
streamed.Parent=nil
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
tap("key");cam.pose.CFrame=frame(vec(8,0));S.pos=vec(8,0);tap("key");tap("play");for _=1,24 do run.step(.05) end
check(V.play and S.cam.CFrame.Position.X>0,"ruta")
tap("pause");check(V.play.paused,"pausa")
local w={KeyCode=Enum.KeyCode.W,UserInputType=Enum.UserInputType.Keyboard}
uis.InputBegan:fire(w,false);run.step(.02);uis.InputEnded:fire(w)
check(not V.play and S.active,"salida manual de ruta pausada")
tap("stop")
uis.WindowFocusReleased:fire();check(S.axis.Magnitude==0,"pérdida de foco")
local function swap(c)
 workspace.CurrentCamera=c
 workspace:GetPropertyChangedSignal("CurrentCamera"):fire()
 run.step(.02)
end
tap("Pro")
S.smooth=false
S.pos=vec(48,14,-2);run.step(.02)
local function near(a,b)return (a-b).Magnitude<.001 end
local p=S.cam.CFrame.Position
S.smooth=true -- El controlador externo no debe contaminar el suavizado.
swap(nil)
check(S.active and run.step,"espera sin CurrentCamera")
swap(camera())
check(S.cam==workspace.CurrentCamera and near(S.cam.CFrame.Position,p),"cámara reemplazada conserva pose")
tap("lateCamera");run.step(.02)
check(run.priority==Enum.RenderPriority.Last.Value,"prioridad tardía")
for _,fps in ipairs({15,30,60,120})do
 S.cam.CameraType=Enum.CameraType.Custom
 S.cam.CFrame=frame(vec(-500,0))
 run.step(1/fps)
 check(S.cam.CameraType==Enum.CameraType.Scriptable and near(S.cam.CFrame.Position,p),"escritor anterior a "..fps.." FPS")
end
tap("lateCamera");run.step(.02)
check(run.priority==201,"prioridad estándar")
uis.InputBegan:fire(w,false)
hum.Health=0;hum.Died:fire()
player.CharacterRemoving:fire(ch);player.Character=nil;ch.Parent=nil
run.step(.02)
check(S.active and not S.held.W and near(S.cam.CFrame.Position,p),"muerte libera entrada sin perder pose")
local old=ch
ch=new("Model");ch.Parent=workspace;player.Character=ch;player.CharacterAdded:fire(ch)
local newHum=new("Humanoid");newHum.Health=100;newHum.Parent=ch;newHum.Name="Humanoid"
ch.ChildAdded:fire(newHum)
run.step(.02)
check(S.active and S.cam.CameraType==Enum.CameraType.Scriptable,"respawn con Humanoid tardío")
uis.InputBegan:fire(w,false);run.step(.05);uis.InputEnded:fire(w)
check(not near(S.cam.CFrame.Position,p),"movimiento tras respawn")
cam.stop()
check(workspace.CurrentCamera.CameraSubject==newHum and not run.step,"salida al nuevo personaje")
local baseLive=live
for i=1,20 do
 assert(cam.start());run.step(.016);cam.stop()
 assert(not run.step and not services.ContextActionService.action and live==baseLive,"fuga ciclo "..i)
end
check(live==baseLive,"20 ciclos sin conexiones residuales")
assert(cam.start());run.step(.016)
local external=frame(vec(40,30,-50))
S.cam.CFrame=external;S.cam.FieldOfView=51
cam.stop()
check(workspace.CurrentCamera.CFrame==external and workspace.CurrentCamera.FieldOfView==51,"restauración respeta escrituras externas")
ch.Parent=nil;player.Character=old;old.Parent=workspace;hum.Health=100
workspace.CurrentCamera.CameraSubject=hum
tap("Pro");tap("people");pump()
V,S,root,menu=start()
check(#V.profiles==1 and V.disk,"recargar perfil desde almacenamiento simulado")
check(not run.step and hud.Enabled and bag and part.Reflectance==.12,"reejecución limpia")
tap("load");check(S.active and S.profile=="Toma","aplicar personalizado")
check(V.settings.peopleFinish==2 and V.settings.blocksFinish==3,"acabados persistidos")
for i=2,4 do
 V.settings.radius=i*8
 setName("Toma"..i);tap("new")
end
check(#V.profiles==4,"cuatro perfiles")
tap("liveKeys");tap("Clean")
for i=1,4 do
 root:FindFirstChild("Live"..i).Activated:fire();run.step(.016)
 check(S.profile==(i==1 and "Toma" or "Toma"..i) and S.mode==3 and not S.panelOpen and V.clean,"P"..i.." sin menú")
end
local friend=new("Player");friend.Name="Test";friend.Character=new("Model");friend.Character.Parent=workspace
local torso=new("Part");torso.Name="Torso";torso.Position=vec(4,3,12);torso.Parent=friend.Character
players.GetPlayers=function()return {player,friend}end
players.PlayerAdded:fire(friend)
local lock={UserInputType=Enum.UserInputType.Keyboard,KeyCode=Enum.KeyCode.L}
uis.InputBegan:fire(lock,true)
check(not S.locked,"respetar entrada procesada")
uis.InputBegan:fire(lock,false)
run.step(.016)
check(S.locked and S.target==friend and S.mode==3,"Quick Lock sin menú")
tap("vignette");tap("ultraVision");tap("dof");pump()
local shade=root:FindFirstChild("ArionVignette")
check(shade and not shade.Active and services.Lighting:FindFirstChild("ArionFocus") and services.Lighting:FindFirstChild("ArionDefinition"),"óptica combinada durante toma")
local layer=shade:GetChildren()[1]
for i=1,80 do run.Heartbeat:fire(.016) end
local before=layer.BackgroundTransparency
S.cam.FieldOfView=15
for i=1,80 do run.Heartbeat:fire(.016) end
check(layer.BackgroundTransparency<before,"viñeta sube con zoom")
for i=1,90 do run.Heartbeat:fire(1/15) end
check(V.quality==0,"reducir efectos con FPS bajos")
for i=1,900 do run.Heartbeat:fire(1/60) end
check(V.quality==2,"recuperación progresiva")
root:FindFirstChild("Live6").Activated:fire()
check(not S.locked and S.mode==3,"soltar Lock sin menú")
players.GetPlayers=function()return {player}end
players.PlayerRemoving:fire(friend)
V.settings.radius=12
check(V.profiles[4].data.settings.radius==32,"independencia de configuración")
uis.InputBegan:fire({KeyCode=Enum.KeyCode.F8,UserInputType=Enum.UserInputType.Keyboard},false)
check(S.mode==1 and S.panelOpen,"salida de emergencia F8")
_G.__ArionFreecamV7Stop()
check(live==0 and bag and hud.Enabled and not run.step,"cierre sin eventos activos")
local original=deepcopy(json)
local beforeWrites=writes
json.profiles[2].data.settings.peopleFinish=9
V,S=start()
check(#V.profiles==3 and V.profiles[2].name=="Toma3" and not V.disk,"aislar perfil v9 inválido")
V.persist();check(beforeWrites==writes,"archivo parcial intacto")
_G.__ArionFreecamV7Stop()
json=original;legacy=true;json.version=1
for _,p in ipairs(json.profiles) do
 local d=p.data;d.locked=nil
 local old={}
 for k in ("people blocks peopleFinish blocksFinish peoplePower blocksPower opacity view frame radius height spin response seconds rate ease avoid grid center margins"):gmatch("%S+")do old[k]=d.settings[k] end
 d.settings=old
 for k in pairs(d.values)do
   if k:match("^%l") and not old[k] then d.values[k]=nil end
 end
end
V,S=start()
check(#V.profiles==4 and V.disk and legacy and V.profiles[1].data.settings.lateCamera==false,"importar perfil v8 sin escribir")
tap("load");check(S.active and V.settings.peopleFinish==2 and V.settings.blocksFinish==3,"acabados de v8 migrados")
V.persist();check(not legacy and json.version==2,"guardar en v9 aparte")
_G.__ArionFreecamV7Stop()
disk="corrupto";V,S=start();check(not V.disk and #V.profiles==0 and disk=="corrupto","archivo inválido protegido")
_G.__ArionFreecamV7Stop()
print(count,"comprobaciones correctas")

