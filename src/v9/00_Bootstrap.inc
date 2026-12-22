-- ARION FREECAM v9.0.4-rc5 | Cámara Pro · Dron urbano
-- Cliente Roblox (Delta movil + PC). Sin grabacion, sin anclar al personaje.
-- Interfaz de pestañas, control CINE adaptable, Shading general y luz reversible,
-- reset/deshacer integral. F8 o doble toque esquina superior izquierda: recuperar.

-- I. ARRANQUE SEGURO: conservar la secuencia compatible con Lite v3 / v4B.
local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local CAS = game:GetService("ContextActionService")
local Run = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local player = Players.LocalPlayer
if not player then warn("[Arion v9.0.4-rc5] LocalPlayer no disponible"); return end
local pg = player:FindFirstChildOfClass("PlayerGui") or player:WaitForChild("PlayerGui", 8)
if not pg then warn("[Arion v9.0.4-rc5] PlayerGui no disponible"); return end

local registry = _G
pcall(function()
    if type(getgenv)=="function" then
        local g=getgenv()
        if type(g)=="table" then registry=g end
    end
end)
for _,key in ipairs({"__ArionFreecamV7Stop", "__ArionModularV4Stop", "__ArionFreecamV3Stop"}) do
    if type(registry[key])=="function" then pcall(registry[key]) end
end
for _,name in ipairs({"ArionFreecamFinal", "ArionFreecamModular", "ArionFreecamLite", "Arion Camera"}) do
    local old=pg:FindFirstChild(name)
    if old then pcall(function() old:Destroy() end) end
end

local R={connections={},closed=false,renderBound=false,moveBound=false,hidden={},
    restoreOnRespawn=false}
local S={
    active=false, speed=24, sensitivity=.005, smooth=true, smoothStrength=16,
    pos=nil, pitch=0, yaw=0, cam=nil, saved=nil, axis=Vector2.zero,
    rise=false, fall=false, held={}, cineHeld={},
    target=nil, watch=nil, locked=false, aim=1, offset=Vector3.new(0,3,12),
    zoom=false, zoomValue=.5, zoomFactor=1, baseFov=70, cinePanelOpen=true,
    light=0, darkness=0, lightBase=nil, grade=nil,
    mode=1, tab="HOME", panelOpen=false, quickEnabled=false, otherHUD=false,
    controlsOpacity=.68, quickOpacity=.9, cineOpacity=.88,
    fovOverlayOpen=false, snapshot=nil
}
local Input=Enum.UserInputType
local Keys=Enum.KeyCode
local rgb=Color3.fromRGB
local dim=UDim2.new
local px=UDim2.fromOffset
local C={
    bg=rgb(10,14,21), surface=rgb(17,24,34), elevated=rgb(32,43,58),
    button=rgb(29,39,53), line=rgb(62,83,102), accent=rgb(100,236,210),
    text=rgb(241,246,249), muted=rgb(169,184,198),
    on=rgb(13,101,91), off=rgb(104,47,59), focus=rgb(30,81,111)
}
local function add(signal,callback)
    local c=signal:Connect(callback)
    table.insert(R.connections,c)
    return c
end
local function make(kind,parent,props)
    local item=Instance.new(kind)
    for k,v in pairs(props or {}) do item[k]=v end
    item.Parent=parent
    return item
end
local function rounded(item,r)
    make("UICorner",item,{CornerRadius=UDim.new(0,r)})
end
local function panel(parent,name,size,pos,color,z,r)
    local obj=make("Frame",parent,{Name=name,Size=size,Position=pos,
        BackgroundColor3=color or C.surface,BorderSizePixel=0,ZIndex=z or 10})
    rounded(obj,r or 12)
    return obj
end
local function text(parent,name,value,size,pos,z,fontSize,bold)
    return make("TextLabel",parent,{Name=name,Text=value,Size=size,Position=pos,
        BackgroundTransparency=1,Font=bold and Enum.Font.GothamBold or Enum.Font.Gotham,
        TextColor3=C.text,TextSize=fontSize or 13,TextXAlignment=Enum.TextXAlignment.Left,
        TextTruncate=Enum.TextTruncate.AtEnd,ZIndex=z or 10})
end
local function button(parent,name,value,size,pos,z,color)
    local obj=make("TextButton",parent,{Name=name,Text=value,Size=size,Position=pos,
        BackgroundColor3=color or C.button,BorderSizePixel=0,TextColor3=C.text,
        Font=Enum.Font.GothamMedium,TextSize=13,TextTruncate=Enum.TextTruncate.AtEnd,
        AutoButtonColor=true,ZIndex=z or 10})
    rounded(obj,9)
    return obj
end
local function safe(callback)
    return function(...)
        if R.closed then return end
        local ok,err=pcall(callback,...)
        if not ok then warn("[Arion v9.0.4-rc5] "..tostring(err)) end
    end
end
-- Historial de sesión. Los perfiles persistentes solo usan valores escalares.
local V={past={},future={},profiles={},marks={},route={},changed={},buttons={},guides={}}
local function tap(obj,callback)
    return add(obj.Activated,safe(function()
        if V.pulse then V.pulse(obj) end
        if V.act and not V.skip[obj] then V.act(callback,obj.Name) else callback() end
    end))
end
V.skip={}
V.animations=setmetatable({},{__mode="k"})
function V.pulse(obj)
    if S.mode==3 or not V.settings or V.settings.reduceMotion or not TweenInfo then return end
    pcall(function()
        local scale=obj:FindFirstChildOfClass("UIScale") or make("UIScale",obj,{})
        if V.animations[obj] then V.animations[obj]:Cancel() end
        scale.Scale=.93
        local t=game:GetService("TweenService"):Create(scale,TweenInfo.new(.18,Enum.EasingStyle.Quad),{Scale=1})
        V.animations[obj]=t
        t:Play()
    end)
end

local function viewport()
    local size=workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize
    if not size or size.X<100 or size.Y<100 then size=Vector2.new(800,480) end
    return size
end
local function rootSize(root)
    local size=root.AbsoluteSize
    if size.X<100 or size.Y<100 then return viewport() end
    return size
end
local function clampPosition(root,obj,p)
    local s=rootSize(root)
    local scaling=obj:FindFirstChildOfClass("UIScale")
    local factor=scaling and scaling.Scale or 1
    local w=(s.X*obj.Size.X.Scale+obj.Size.X.Offset)*factor
    local h=(s.Y*obj.Size.Y.Scale+obj.Size.Y.Offset)*factor
    obj.Position=px(math.clamp(p.X,0,math.max(0,s.X-w)),
        math.clamp(p.Y,0,math.max(0,s.Y-h)))
end
local function findPos(root,obj)
    return obj.AbsolutePosition-root.AbsolutePosition
end
-- Canvas por contenido real de UIListLayout. El calculo manual queda solo
-- como respaldo cuando el layout aun no ha sido medido en Roblox/Delta.
local updatePageScroll
local function resizeCanvas(frame,padding)
    local height=0
    local list=frame:FindFirstChildOfClass("UIListLayout")
    if list and list.AbsoluteContentSize and list.AbsoluteContentSize.Y>0 then
        height=math.ceil(list.AbsoluteContentSize.Y)+16
    else
        local count=0
        height=12
        for _,child in ipairs(frame:GetChildren()) do
            if (child:IsA("Frame") or child:IsA("TextButton") or child:IsA("TextLabel") or child:IsA("TextBox")) and child.Visible then
                height=height+child.Size.Y.Offset+child.Size.Y.Scale*frame.AbsoluteSize.Y
                count=count+1
            end
        end
        height=math.ceil(height+math.max(0,count-1)*padding)
    end
    frame.CanvasSize=px(0,math.max(0,height))
    local position=frame.CanvasPosition
    local limit=math.max(0,height-frame.AbsoluteSize.Y)
    if position and position.Y>limit then
        frame.CanvasPosition=Vector2.new(position.X,limit)
    end
    if updatePageScroll then updatePageScroll() end
end
local function copy(t)
    if not t then return nil end
    local n={}
    for k,v in pairs(t) do n[k]=v end
    return n
end

