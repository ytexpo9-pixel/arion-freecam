-- ARION FREECAM v9.0.0-rc1 | Cámara Pro · Dron urbano
-- Cliente Roblox (Delta movil + PC). Sin grabacion, sin anclar al personaje.
-- Interfaz de pestañas, dock rapido, control CINE independiente, luz reversible,
-- reset/deshacer integral. F8 o doble toque esquina superior izquierda: recuperar.

-- I. ARRANQUE SEGURO: conservar la secuencia compatible con Lite v3 / v4B.
local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local CAS = game:GetService("ContextActionService")
local Run = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local player = Players.LocalPlayer
if not player then warn("[Arion v9.0.0-rc1] LocalPlayer no disponible"); return end
local pg = player:FindFirstChildOfClass("PlayerGui") or player:WaitForChild("PlayerGui", 8)
if not pg then warn("[Arion v9.0.0-rc1] PlayerGui no disponible"); return end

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
        if not ok then warn("[Arion v9.0.0-rc1] "..tostring(err)) end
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
    local w=s.X*obj.Size.X.Scale+obj.Size.X.Offset
    local h=s.Y*obj.Size.Y.Scale+obj.Size.Y.Offset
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

-- II. GUI DE ALTA PRIORIDAD. La GUI no depende del estado de la camara.
local gui=make("ScreenGui",nil,{Name="ArionFreecamFinal",ResetOnSpawn=false,
    Enabled=true,DisplayOrder=800,ZIndexBehavior=Enum.ZIndexBehavior.Global})
local attached=false
for _,dest in ipairs({pg}) do
    local ok=pcall(function() gui.Parent=dest end)
    if ok and gui.Parent==dest then attached=true;break end
end
if not attached and type(gethui)=="function" then
    local ok,dest=pcall(gethui)
    if ok and dest then
        attached=pcall(function() gui.Parent=dest end) and gui.Parent==dest
    end
end
if not attached then warn("[Arion v9.0.0-rc1] No fue posible crear ScreenGui");return end
local root=make("Frame",gui,{Name="Root",Size=UDim2.fromScale(1,1),
    BackgroundTransparency=1,Active=false,ZIndex=1})
local look=make("Frame",root,{Name="LookArea",Size=UDim2.fromScale(1,1),
    BackgroundTransparency=1,Active=true,Visible=false,ZIndex=2})

-- Controles de movimiento tactil: bajos, discretos y fuera del centro.
local pad=panel(root,"MovePad",px(116,116),dim(0,14,1,-132),C.elevated,5,58)
pad.Active=true
local stick=panel(pad,"Stick",px(38,38),UDim2.fromScale(.5,.5),C.accent,6,19)
stick.AnchorPoint=Vector2.new(.5,.5)
stick.Active=true
local up=button(root,"Rise","SUBIR",px(62,46),dim(1,-76,1,-118),6)
local down=button(root,"Fall","BAJAR",px(62,46),dim(1,-76,1,-67),6)

local launcher=button(root,"ArionLauncher","AR",px(48,48),px(12,13),37,C.bg)
launcher:FindFirstChildOfClass("UICorner").CornerRadius=UDim.new(1,0)
make("UIStroke",launcher,{Color=C.accent,Thickness=2,ApplyStrokeMode=Enum.ApplyStrokeMode.Border})
launcher.TextSize=17
local quick=panel(root,"QuickDock",px(64,303),dim(1,-72,0,12),C.surface,31,11)
make("UIStroke",quick,{Color=C.line,Thickness=1,Transparency=.46})
local qHandle=text(quick,"QuickDrag","MOVER",px(56,25),px(5,4),33,10,true)
qHandle.Active=true
local qPower=button(quick,"QuickPower","CAM",px(54,42),px(5,34),33,C.off)
local qCinema=button(quick,"QuickCinema","CINE",px(54,42),px(5,81),33)
local qSmooth=button(quick,"QuickSmooth","SUAVE",px(54,42),px(5,128),33)
local qReset=button(quick,"QuickReset","RESET",px(54,42),px(5,175),33,C.off)
local qUndo=button(quick,"QuickUndo","UNDO",px(54,42),px(5,222),33)
local qMinimize=button(quick,"QuickFold","-",px(54,26),px(5,269),33)
-- Acceso FOV exterior, sin cambiar posiciones ni tamano del dock existente.
local qFov=button(root,"QuickFOV","FOV",px(60,42),dim(1,-138,0,12),36,C.focus)
qFov.TextSize=13

-- Solo una barra visible: sin tarjeta, titulo ni boton de cierre.
-- El boton FOV del dock es el unico interruptor; su aspecto no cambia.
local fovOverlay=make("Frame",root,{Name="FOVFloating",Size=px(320,44),
    Position=dim(.5,0,1,-16),BackgroundTransparency=1,BorderSizePixel=0,
    Visible=false,Active=true,ZIndex=43})
fovOverlay.AnchorPoint=Vector2.new(.5,1)
-- Zona tactil transparente de 44 px: mas facil de manejar que el rail de 8 px.
local fovTouch=make("Frame",fovOverlay,{Name="FOVTouchTarget",Size=dim(1,-16,1,0),
    Position=px(8,0),BackgroundTransparency=1,BorderSizePixel=0,Active=true,ZIndex=45})
local fovRail=panel(fovTouch,"FOVTrack",dim(1,-12,0,8),dim(0,6,.5,-4),C.line,46,4)
local fovKnob=panel(fovRail,"FOVKnob",px(22,22),UDim2.fromScale((120-70)/90,.5),C.accent,47,11)
fovKnob.AnchorPoint=Vector2.new(.5,.5)
-- Solo el carril y su perilla llevan borde: contraste ante escenas claras.
make("UIStroke",fovRail,{Color=C.bg,Thickness=2,Transparency=.15})
make("UIStroke",fovKnob,{Color=C.text,Thickness=1,Transparency=.28})
fovRail.Active=true;fovKnob.Active=true

-- Control cinematografico FLOTANTE, separado del panel de configuracion.
local cine=panel(root,"CinematicController",px(194,276),dim(1,-276,0,60),C.surface,38,12)
make("UIStroke",cine,{Color=C.line,Thickness=1,Transparency=.46})
local cineHandle=text(cine,"CinematicDrag","CINE  /  MOVER",px(145,27),px(10,4),41,12,true)
cineHandle.Active=true
local cineClose=button(cine,"CinematicHide","-",px(35,29),px(153,3),41)
local cineUp=button(cine,"CineUp","▲",px(50,42),px(72,40),41)
local cineLeft=button(cine,"CineLeft","◀",px(50,42),px(14,86),41)
local cineDown=button(cine,"CineDown","▼",px(50,42),px(72,86),41)
local cineRight=button(cine,"CineRight","▶",px(50,42),px(130,86),41)
local cineForward=button(cine,"CineForward","AVANZAR",px(82,37),px(9,137),41)
local cineBack=button(cine,"CineBack","RETROCEDER",px(87,37),px(98,137),41)
local cineZoomMinus=button(cine,"CineZoomMinus","ZOOM -",px(84,35),px(9,181),41)
local cineZoomPlus=button(cine,"CineZoomPlus","ZOOM +",px(87,35),px(98,181),41)
local cineZoomRail=panel(cine,"CineZoomTrack",px(164,7),px(15,240),C.line,40,4)
local cineZoomKnob=panel(cineZoomRail,"CineZoomKnob",px(22,22),UDim2.fromScale(.5,.5),C.accent,42,11)
cineZoomKnob.AnchorPoint=Vector2.new(.5,.5)
cineZoomRail.Active=true
cineZoomKnob.Active=true
local cineZoomLabel=text(cine,"CineZoomLabel","Zoom 0%  /  neutro",px(172,18),px(11,219),41,10)

-- Panel con pestañas: no hay que recorrer una unica lista interminable.
local menu=panel(root,"ArionPanel",px(304,458),px(69,11),C.bg,48,13)
menu.Visible=false
make("UIStroke",menu,{Color=C.line,Thickness=1,Transparency=.4})
local header=text(menu,"PanelDrag","ARION   /   9 RC1",dim(1,-92,0,35),px(12,5),51,14,true)
header.Active=true;header.TextColor3=C.accent
local mini=button(menu,"Minimize","-",px(34,34),dim(1,-80,0,5),52)
local close=button(menu,"Close","X",px(34,34),dim(1,-41,0,5),52,C.off)
local menuPower=button(menu,"MainPower","CAMARA APAGADA",dim(1,-20,0,38),px(10,44),51,C.off)
local tabs=panel(menu,"Tabs",dim(1,-16,0,76),px(8,88),C.surface,50,8)
local tabItems={}
local tabNames={{"HOME","PRO"},{"MOVE","MOV"},{"CINE","CINE"},{"DRONE","DRON"},{"LIGHT","LUZ"},{"SHADE","SHADING"},{"PLAYERS","LOCK"},{"UI","GUI"}}
for n,entry in ipairs(tabNames) do
    local b=button(tabs,"Tab"..entry[1],entry[2],dim(.25,-4,.5,-4),dim(((n-1)%4)*.25,1,math.floor((n-1)/4)*.5,1),52)
    b.TextSize=11
    tabItems[entry[1]]=b
end
local pages={}
for _,entry in ipairs(tabNames) do
    local page=make("ScrollingFrame",menu,{Name="Page"..entry[1],
        -- Reservar un pasillo tactil a la derecha: no cubre botones.
        Size=dim(1,-46,1,-181),Position=px(9,150),BackgroundTransparency=1,
        ScrollBarThickness=6,ScrollBarImageColor3=C.accent,BorderSizePixel=0,
        CanvasSize=px(0,0),AutomaticCanvasSize=Enum.AutomaticSize.None,
        ScrollingDirection=Enum.ScrollingDirection.Y,ScrollingEnabled=true,
        ClipsDescendants=true,Active=true,ZIndex=50,Visible=false})
    make("UIListLayout",page,{SortOrder=Enum.SortOrder.LayoutOrder,Padding=UDim.new(0,6)})
    pages[entry[1]]=page
end
-- Franja de desplazamiento INDEPENDIENTE de los botones del menu.
-- Tocar las flechas o arrastrar el indicador no altera otros controles.
local pageScrollZone=panel(menu,"PageScrollZone",px(22,89),dim(1,-30,0,150),C.surface,54,7)
pageScrollZone.Active=true
local pageScrollUp=button(pageScrollZone,"PageScrollUp","▲",dim(1,0,0,23),px(0,0),56,C.elevated)
local pageScrollTrack=panel(pageScrollZone,"PageScrollTrack",dim(1,-4,1,-52),px(2,26),C.line,55,5)
pageScrollTrack.Active=true
local pageScrollThumb=panel(pageScrollTrack,"PageScrollThumb",dim(1,0,0,24),px(0,0),C.accent,57,5)
pageScrollThumb.Active=true
local pageScrollDown=button(pageScrollZone,"PageScrollDown","▼",dim(1,0,0,23),dim(0,0,1,-23),56,C.elevated)
local function activeScrollPage()
    return pages[S.tab]
end
local function scrollLimit(page)
    return math.max(0,page.CanvasSize.Y.Offset-page.AbsoluteSize.Y)
end
updatePageScroll=function()
    local page=activeScrollPage()
    if not page then return end
    local range=scrollLimit(page)
    local travel=math.max(1,pageScrollTrack.AbsoluteSize.Y)
    local height=math.min(travel,math.max(18,travel*page.AbsoluteSize.Y/
        math.max(1,page.CanvasSize.Y.Offset)))
    pageScrollThumb.Size=dim(1,0,0,math.floor(height+.5))
    pageScrollThumb.Position=px(0,range>0 and math.floor((travel-height)*
        math.clamp(page.CanvasPosition.Y/range,0,1)+.5) or 0)
    pageScrollThumb.Visible=range>0
    pageScrollUp.TextTransparency=range>0 and 0 or .65
    pageScrollDown.TextTransparency=range>0 and 0 or .65
end
local function setPageScroll(y)
    local page=activeScrollPage()
    if not page then return end
    page.CanvasPosition=Vector2.new(0,math.clamp(y,0,scrollLimit(page)))
    updatePageScroll()
end
local status=text(menu,"Status","Listo",dim(1,-20,0,31),dim(0,11,1,-36),52,10)
status.TextColor3=C.muted
local function notice(msg)
    status.Text=tostring(msg)
    print("[Arion v9.0.0-rc1] "..tostring(msg))
end
local function row(page,name,value,order)
    local item=button(page,name,value,dim(1,-5,0,44),px(0,0),52)
    item.LayoutOrder=order
    return item
end
local function section(page,value,order)
    local title=text(page,"Section"..order,value,dim(1,-6,0,23),px(2,0),51,11,true)
    title.LayoutOrder=order
    title.TextColor3=C.muted
    return title
end

-- Control de opacidad que respeta transparencia original de cada elemento.
local baseVisual=setmetatable({},{__mode='k'})
local function fadeTree(obj,opacity)
    local function apply(item)
        if item:IsA("Frame") or item:IsA("TextButton") or item:IsA("TextLabel") then
            if not baseVisual[item] then
                baseVisual[item]={bg=item.BackgroundTransparency,
                    txt=(item:IsA("TextButton") or item:IsA("TextLabel")) and item.TextTransparency or nil}
            end
            local origin=baseVisual[item]
            item.BackgroundTransparency=origin.bg+(1-origin.bg)*(1-opacity)
            if origin.txt~=nil then item.TextTransparency=origin.txt+(1-origin.txt)*(1-opacity) end
        end
        if item:IsA("UIStroke") then
            if not baseVisual[item] then baseVisual[item]={stroke=item.Transparency} end
            local original=baseVisual[item].stroke
            item.Transparency=original+(1-original)*(1-opacity)
        end
        for _,child in ipairs(item:GetChildren()) do apply(child) end
    end
    apply(obj)
end

-- III. ILUMINACION FOTOGRAFICA: neutro = escena original, valores reversibles.
local function rememberLighting()
    if S.lightBase then return end
    S.lightBase={
        Brightness=Lighting.Brightness,
        ExposureCompensation=Lighting.ExposureCompensation,
        Ambient=Lighting.Ambient,
        OutdoorAmbient=Lighting.OutdoorAmbient
    }
end
local function restoreLighting()
    local old=S.lightBase
    if old then
        for k,v in pairs(S.lightOwned or {}) do
            pcall(function() if Lighting[k]==v then Lighting[k]=old[k] end end)
        end
        S.lightOwned=nil
    end
    if S.grade then pcall(function() S.grade:Destroy() end) end
    S.grade=nil; S.lightBase=nil
end
local function applyLighting()
    if S.light==0 and S.darkness==0 then
        restoreLighting()
        return
    end
    rememberLighting()
    local base=S.lightBase
    local lum=S.light/100
    local dark=S.darkness/100
    if not S.grade or not S.grade.Parent then
        S.grade=make("ColorCorrectionEffect",Lighting,{Name="ArionColorGradeV7",
            Enabled=true,Brightness=0,Contrast=0,Saturation=0})
    end
    local newBrightness=math.max(0,base.Brightness*(1+1.15*lum-.76*dark))
    local exposure=math.clamp(base.ExposureCompensation+2.8*lum-3.7*dark,-5,5)
    local black=rgb(0,0,0)
    S.lightOwned=S.lightOwned or {}
    local function set(key,value)
        pcall(function()
            local expected=S.lightOwned[key]
            if expected~=nil and Lighting[key]~=expected then return end
            Lighting[key]=value
            S.lightOwned[key]=Lighting[key]
        end)
    end
    set("Brightness",newBrightness)
    set("ExposureCompensation",exposure)
    set("Ambient",base.Ambient:Lerp(black,dark*.98))
    set("OutdoorAmbient",base.OutdoorAmbient:Lerp(black,dark*.98))
    S.grade.Brightness=math.clamp(.2*lum-.58*dark,-.85,.3)
    S.grade.Contrast=math.clamp(.12*math.abs(lum)+.24*dark,0,.5)
end

-- IV. CONTROLES DE VALOR: rail de gestos con actualizacion inmediata.
local sliders={}
local pointer={drag=nil,slider=nil,stick=nil,look=nil,lookAt=nil,mouseLook=false,
    zoom=nil,pageScroll=nil,lastRecoverTap=-10}
local refreshUI
local function vec(i) return Vector2.new(i.Position.X,i.Position.Y) end
local function makeSlider(page,name,order,initial,titleFormatter,onValue)
    local trigger=row(page,name,titleFormatter(initial),order)
    local shell=panel(page,name.."Shell",dim(1,-5,0,36),px(0,0),C.surface,51,8)
    shell.LayoutOrder=order+1; shell.Visible=false; shell.Active=true
    local rail=panel(shell,name.."Rail",dim(1,-26,0,7),dim(0,13,.5,-4),C.line,52,4)
    local knob=panel(rail,name.."Knob",px(20,20),UDim2.fromScale(initial,.5),C.accent,53,10)
    knob.AnchorPoint=Vector2.new(.5,.5)
    rail.Active=true;knob.Active=true
    local item={name=name,initial=initial,value=initial,shell=shell,
        rail=rail,knob=knob,trigger=trigger}
    local fill=panel(rail,"Progress",dim(initial,0,1,0),px(0,0),C.accent,52,4)
    knob.BackgroundColor3=C.text
    function item.set(v,notify)
        fill.Size=dim(math.clamp(v,0,1),0,1,0)
        v=math.clamp(v,0,1)
        item.value=v
        knob.Position=UDim2.fromScale(v,.5)
        trigger.Text=titleFormatter(v)
        if notify then
            onValue(v)
            if refreshUI then refreshUI() end
        end
    end
    local function beginSlide(i)
        if pointer.slider or pointer.drag then return end
        if i.UserInputType==Input.Touch or i.UserInputType==Input.MouseButton1 then
            local touch=i.UserInputType==Input.Touch
            local startPoint=vec(i)
            local activated=not touch
            local cancelled=false
            V.begin("slider")
            pointer.slider={input=i,mouse=not touch,
                update=function(p)
                    if touch and not activated then
                        local delta=p-startPoint
                        -- Un gesto vertical pertenece a la lista, no al FOV/slider.
                        if math.abs(delta.Y)>8 and math.abs(delta.Y)>math.abs(delta.X) then
                            cancelled=true
                            return
                        end
                        if math.abs(delta.X)<6 or math.abs(delta.X)<math.abs(delta.Y)*1.15 then return end
                        activated=true
                    end
                    item.set((p.X-rail.AbsolutePosition.X)/math.max(1,rail.AbsoluteSize.X),true)
                end,
                finish=function()
                    -- Un toque sin arrastrar sigue seleccionando el valor.
                    if not activated and not cancelled then
                        item.set((startPoint.X-rail.AbsolutePosition.X)/math.max(1,rail.AbsoluteSize.X),true)
                    end
                end}
            if not touch then pointer.slider.update(startPoint) end
        end
    end
    -- En Roblox el evento del hijo (rail/knob) no siempre llega al contenedor.
    add(shell.InputBegan,beginSlide)
    add(rail.InputBegan,beginSlide)
    add(fill.InputBegan,beginSlide)
    add(knob.InputBegan,beginSlide)
    tap(trigger,function()
        shell.Visible=not shell.Visible
        resizeCanvas(page,6)
    end)
    table.insert(sliders,item)
    return item
end
local function setZoom(v)
    S.zoomValue=math.clamp(v,0,1)
    local t=2*S.zoomValue-1
    S.zoomFactor=t>0 and 2^(-1.5*t) or 2^(-t)
    cineZoomKnob.Position=UDim2.fromScale(S.zoomValue,.5)
    cineZoomLabel.Text=string.format("Zoom: %+d%%",math.floor((S.zoomValue-.5)*200+.5))
end

section(pages.MOVE,"CAMARA Y MOVIMIENTO",1)
local speedSlider=makeSlider(pages.MOVE,"SpeedControl",10,(24-4)/116,
    function(v) return string.format("Velocidad  /  %d",math.floor(4+116*v+.5)) end,
    function(v) S.speed=math.floor(4+116*v+.5) end)
local sensitivitySlider=makeSlider(pages.MOVE,"SensitivityControl",20,.5,
    function(v) return string.format("Sensibilidad  /  %.1f",1+8*v) end,
    function(v) S.sensitivity=.001+.008*v end)
local smoothToggle=row(pages.MOVE,"SmoothToggle","Suavizado: ON",30)
-- A la derecha hay MAS suavizado: la tasa de seguimiento interna es inversa.
-- Conservamos la fisica original (2..30) para no alterar el comportamiento.
local smoothSlider=makeSlider(pages.MOVE,"SmoothStrength",40,(30-16)/28,
    function(v) return string.format("Intensidad suave  /  %d%%",math.floor(100*v+.5)) end,
    function(v) S.smoothStrength=math.floor(30-28*v+.5) end)
-- FOV invertido: izquierda = campo amplio (aleja), derecha = campo cerrado (acerca).
local fovSlider=makeSlider(pages.MOVE,"FieldOfView",50,(120-70)/90,
    function(v) return string.format("FOV base  /  %d",math.floor(120-90*v+.5)) end,
    function(v) S.baseFov=math.floor(120-90*v+.5) end)
local movementHint=text(pages.MOVE,"MoveHint",
    "PC: WASD / QE / boton derecho. Movil: pad y mirada.",
    dim(1,-8,0,34),px(0,0),51,11)
movementHint.TextWrapped=true;movementHint.LayoutOrder=60;movementHint.TextColor3=C.muted

section(pages.CINE,"CAMARA CINEMATOGRAFICA",1)
local cinemaToggle=row(pages.CINE,"CinemaToggle","Cine: OFF",10)
local cinemaShow=row(pages.CINE,"CinePanelToggle","Control flotante: MOSTRAR",20)
local cinemaHint=text(pages.CINE,"CinemaHelp",
    "Los controles CINE aparecen FUERA del panel. Mantener flechas para desplazar; ZOOM +/- o deslizar rail.",
    dim(1,-8,0,61),px(0,0),51,11)
cinemaHint.LayoutOrder=30;cinemaHint.TextWrapped=true;cinemaHint.TextColor3=C.muted
local zoomReset=row(pages.CINE,"ZoomReset","Restablecer zoom a neutro",40)

section(pages.LIGHT,"EXPOSICION Y SOMBRAS",1)
local brightnessSlider=makeSlider(pages.LIGHT,"LightExposure",10,.5,
    function(v) return string.format("Luz  /  %+d%%",math.floor((v-.5)*200+.5)) end,
    function(v) S.light=math.floor((v-.5)*200+.5);applyLighting() end)
local darknessSlider=makeSlider(pages.LIGHT,"Darkness",20,0,
    function(v) return string.format("Oscuridad  /  %d%%",math.floor(v*100+.5)) end,
    function(v) S.darkness=math.floor(v*100+.5);applyLighting() end)
local lightReset=row(pages.LIGHT,"ResetLight","Restaurar iluminacion original",30)
local lightHelp=text(pages.LIGHT,"LightHelp",
    "Luz neutral: 0%. Oscuridad neutral: 0%. Los cambios se restauran al reiniciar o cerrar.",
    dim(1,-8,0,62),px(0,0),51,11)
lightHelp.LayoutOrder=40;lightHelp.TextWrapped=true;lightHelp.TextColor3=C.muted

section(pages.PLAYERS,"SEGUIMIENTO Y OBJETIVOS",1)
local watchNav=panel(pages.PLAYERS,"WatchNavigation",dim(1,-5,0,42),px(0,0),C.surface,51,8)
watchNav.LayoutOrder=10
local prevPlayer=button(watchNav,"PreviousPlayer","<",px(43,39),px(2,1),52)
local watchPlayer=button(watchNav,"WatchPlayer","Ver jugador",dim(1,-98,0,39),px(49,1),52)
local nextPlayer=button(watchNav,"NextPlayer",">",px(43,39),dim(1,-45,0,1),52)
local pick=row(pages.PLAYERS,"ChoosePlayer","Seleccionar jugador",20)
local picker=panel(pages.PLAYERS,"PlayerPicker",dim(1,-5,0,174),px(0,0),C.surface,51,8)
picker.LayoutOrder=21;picker.Visible=false
local search=make("TextBox",picker,{Name="SearchPlayers",Text="",PlaceholderText="Buscar usuario...",
    ClearTextOnFocus=false,Size=dim(1,-10,0,39),Position=px(5,5),
    BackgroundColor3=C.elevated,TextColor3=C.text,PlaceholderColor3=C.muted,
    Font=Enum.Font.Gotham,TextSize=12,ZIndex=53})
rounded(search,7)
local playerList=make("ScrollingFrame",picker,{Name="PlayerList",
    Size=dim(1,-10,1,-52),Position=px(5,49),BackgroundTransparency=1,
    BorderSizePixel=0,ScrollBarThickness=5,CanvasSize=px(0,0),
    AutomaticCanvasSize=Enum.AutomaticSize.None,ScrollingEnabled=true,
    Active=true,ClipsDescendants=true,ZIndex=52})
make("UIListLayout",playerList,{SortOrder=Enum.SortOrder.LayoutOrder,
    Padding=UDim.new(0,3)})
local aimButton=row(pages.PLAYERS,"AimPart","Apuntar: Torso",30)
local lockButton=row(pages.PLAYERS,"LockPlayer","Activar lock",40)
local clearWatch=row(pages.PLAYERS,"StopWatching","Dejar de seguir jugador",50)

section(pages.UI,"INTERFAZ Y ACCESO RAPIDO",1)
local modeButton=row(pages.UI,"VisualMode","Interfaz: Completa",10)
local hudButton=row(pages.UI,"HideOtherGUI","Ocultar interfaces del juego",20)
local quickButton=row(pages.UI,"QuickEnabled","Barra rapida: ON",30)
local controlOpacitySlider=makeSlider(pages.UI,"ControlOpacity",40,.68,
    function(v) return string.format("Opacidad tactil  /  %d%%",math.floor(v*100+.5)) end,
    function(v) S.controlsOpacity=v end)
local quickOpacitySlider=makeSlider(pages.UI,"QuickOpacity",50,.9,
    function(v) return string.format("Opacidad barra rapida  /  %d%%",math.floor(v*100+.5)) end,
    function(v) S.quickOpacity=v end)
local cineOpacitySlider=makeSlider(pages.UI,"CineOpacity",60,.88,
    function(v) return string.format("Opacidad panel CINE  /  %d%%",math.floor(v*100+.5)) end,
    function(v) S.cineOpacity=v end)
local guiHint=text(pages.UI,"GuiHint",
    "Arrastra AR, cabecera, MOVER y CINE. F8 o doble toque en esquina izquierda para recuperar modo invisible.",
    dim(1,-8,0,58),px(0,0),51,11)
guiHint.TextWrapped=true;guiHint.LayoutOrder=70;guiHint.TextColor3=C.muted
local recover=button(root,"RecoverUI","",px(76,76),px(0,0),65)
recover.Visible=false;recover.TextTransparency=1;recover.BackgroundTransparency=1

-- V. MOTOR DE CAMARA (ejecuta solo si esta encendido).
local Camera={render="ArionFreecamV7Render",action="ArionFreecamV7Move"}
local touchVertical,holdCine={},{}
local function resetInputs()
    touchVertical,holdCine={},{}
    pointer.drag=nil
    pointer.stick=nil;pointer.look=nil;pointer.lookAt=nil;pointer.mouseLook=false
    pointer.slider=nil;pointer.zoom=nil
    pointer.pageScroll=nil
    S.axis=Vector2.zero;S.rise=false;S.fall=false
    S.held={};S.cineHeld={}
    stick.Position=UDim2.fromScale(.5,.5)
end
local function currentHumanoid(character)
    local hum=character and character:FindFirstChildOfClass("Humanoid")
    if hum and hum.Parent and (hum.Health==nil or hum.Health>0) then return hum end
    return nil
end
-- El sujeto pertenece al juego. Solo reparamos la referencia local caducada
-- al devolver una cámara normal, nunca un plano de espectador o una escena.
function Camera.repair(cam,retired,hum,localSubject)
    if not cam or workspace.CurrentCamera~=cam or cam.CameraType==Enum.CameraType.Scriptable then return end
    local subject=cam.CameraSubject
    if subject and subject~=retired and subject.Parent then return end
    if subject and subject.Parent and (not subject:IsA("Humanoid") or subject.Health>0)
        and subject.Parent~=R.removing and not (localSubject and subject==retired and subject.Parent~=player.Character) then return end
    if hum and hum.Parent~=R.removing then
        cam.CameraSubject=hum
    elseif not R.closed then
        R.restoreOnRespawn={cam=cam,retired=retired,localSubject=localSubject}
    end
end

local function restoreCurrent(allowRespawn)
    local cam,old=S.cam,S.saved
    S.cam=nil;S.saved=nil
    if not cam or not old then return end
    -- Solo devolver propiedades cuyo último valor sigue siendo nuestro.
    for _,key in ipairs(Camera.properties) do
        pcall(function()
            if old.written[key]~=nil and cam[key]==old.written[key] then cam[key]=old[key] end
        end)
    end
    if allowRespawn then
        pcall(Camera.repair,cam,old.subject,currentHumanoid(player.Character),old.localSubject)
    end
end
Camera.properties={"CFrame","Focus","FieldOfView","CameraType"}
local function attachCurrent()
    local cam=workspace.CurrentCamera
    if not cam then return false end
    R.restoreOnRespawn=false
    local old={subject=cam.CameraSubject,written={}}
    old.localSubject=old.subject and old.subject:IsA("Humanoid") and old.subject.Parent==player.Character
    for _,key in ipairs(Camera.properties) do old[key]=cam[key] end
    S.cam=cam;S.saved=old
    -- Una cámara nueva necesita su propia copia de restauración, no un nuevo plano.
    if not Camera.pose then
        Camera.pose={CFrame=old.CFrame,Focus=old.Focus,FieldOfView=old.FieldOfView}
        S.pos=old.CFrame.Position
        S.pitch,S.yaw=old.CFrame:ToOrientation()
    end
    return true
end
function Camera.publish(cam,key,value)
    local old=S.saved
    local before=cam[key]
    -- Conservar el último aporte de otro controlador para devolverlo al salir.
    if before~=old.written[key] then old[key]=before end
    if before~=value then cam[key]=value end
    old.written[key]=cam[key]
end
local function torso(p)
    local char=p and p.Character
    if not char then return nil end
    local obj=char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso")
        or char:FindFirstChild("HumanoidRootPart")
    return obj and obj.Position or nil
end
local function targetPosition(p)
    local char=p and p.Character
    if not char then return nil end
    if S.aim==2 then
        local head=char:FindFirstChild("Head")
        if head then return head.Position end
    elseif S.aim==3 then
        local lower=char:FindFirstChild("LowerTorso")
        if lower then return lower.Position end
        local classic=char:FindFirstChild("Torso")
        if classic then
            return classic.CFrame:PointToWorldSpace(Vector3.new(0,-classic.Size.Y*.3,0))
        end
    end
    return torso(p)
end
local function key(name)
    return S.held[name] and 1 or 0
end
local function cineKey(name)
    return S.cineHeld[name] and 1 or 0
end
-- Cámara automática. El objetivo manual es la pieza pulsada.
function V.valid(p)
    return p and p:IsA("BasePart") and p:IsDescendantOf(workspace)
end
function V.cancelMotion()
    V.vehicle=nil;V.play=nil;V.picking=nil;V.last=nil
    V.chassis=nil;V.connected=nil;V.arm=nil;V.velocity=Vector3.zero
end
function V.track(p)
    V.cancelMotion()
    V.vehicle=p
    S.cineHeld={}
    if not S.drone then S.profile="Dron urbano" end
    S.drone=true
    S.locked=false;S.watch=nil
    refreshUI()
end
function V.pick(i)
    local cam=workspace.CurrentCamera
    if not cam then return end
    local ray=cam:ScreenPointToRay(i.Position.X,i.Position.Y)
    local hit=workspace:Raycast(ray.Origin,ray.Direction*1500)
    local p=hit and hit.Instance
    if not V.valid(p) or p:IsA("Terrain") then notice("Elige una pieza");return end
    if V.picking=="auto" then
        local model=p:FindFirstAncestorOfClass("Model")
        p=(model and model:FindFirstChildWhichIsA("VehicleSeat",true)) or p.AssemblyRootPart or p
    end
    V.track(p)
end
function V.limit(origin,dest)
    local d=dest-origin
    if d.Magnitude<.01 or not V.settings.avoid then return dest end
    local q=RaycastParams.new()
    q.FilterType=Enum.RaycastFilterType.Exclude
    local ignore={}
    if player.Character then table.insert(ignore,player.Character) end
    if V.valid(V.vehicle) then
        table.insert(ignore,V.vehicle)
        if V.chassis then table.insert(ignore,V.chassis) end
        for _,p in ipairs(V.connected or {}) do table.insert(ignore,p) end
    end
    q.FilterDescendantsInstances=ignore
    q.RespectCanCollide=true
    local hit=workspace:Spherecast(origin,.32,d.Magnitude>1000 and d.Unit*1000 or d,q)
    if hit then return origin+d.Unit*math.max(0,hit.Distance-.18) end
    if d.Magnitude>1000 then return origin+d.Unit*1000 end
    return dest
end
function V.curve(x)
    if V.settings.ease==1 then return x end
    if V.settings.ease==2 then return x*x*(3-2*x) end
    return .5-.5*math.cos(math.pi*x)
end
-- Hermite monótono por eje. Tangente común en cada unión, sin salir
-- de la caja del segmento. No se reinicia la curva de tiempo en cada punto.
function V.routeAxis(a,b,c,d,t)
    local left,mid,right=b-a,c-b,d-c
    local m=left*mid>0 and 2*left*mid/(left+mid) or 0
    local n=mid*right>0 and 2*mid*right/(mid+right) or 0
    return b+t*(m+t*(3*mid-2*m-n+t*(m+n-2*mid)))
end
function V.sampleRoute(path,time,loop)
    local count=#path
    local u=time*(loop and count or count-1)
    local k=math.min(loop and count or count-1,1+math.floor(u))
    local f=u-k+1
    local l=k==count and 1 or k+1
    local a=path[k>1 and k-1 or (loop and count or 1)].Position
    local b,c=path[k].Position,path[l].Position
    local d=path[l<count and l+1 or (loop and 1 or count)].Position
    local axis=V.routeAxis
    local p=Vector3.new(axis(a.X,b.X,c.X,d.X,f),axis(a.Y,b.Y,c.Y,d.Y,f),axis(a.Z,b.Z,c.Z,d.Z,f))
    local pose=path[k]:Lerp(path[l],f)
    return pose+(p-pose.Position)
end
function V.directedView(dt)
    local s=V.settings
    if not s.director then V.shotTime=0;V.shotIndex=0;return s.view end
    if not s.holdShot then
        V.shotTime=(V.shotTime or 0)+dt
        if V.shotTime>=s.shotSeconds then
            V.shotTime=V.shotTime%s.shotSeconds
            V.shotIndex=((V.shotIndex or 0)+1)%4
        end
    end
    local n=V.shotIndex or 0
    if s.reverseShots then n=-n end
    return (s.view-1+n)%4+1
end
function V.interrupt()
    if V.vehicle or V.play then
        V.cancelMotion()
        refreshUI()
    end
end
function V.auto(cam,dt)
    if not V.vehicle and not V.play then return false end
    if S.watch or S.locked or S.axis.Magnitude>.12 or S.rise or S.fall
        or key("A")+key("D")+key("S")+key("W")+key("E")+key("Q")>0
        or cineKey("right")+cineKey("left")+cineKey("up")+cineKey("down")+cineKey("back")+cineKey("forward")>0 then
        V.interrupt()
        return false
    end
    local s,t=V.settings,V.play
    local cf,focus
    if t then
        if #V.route<2 then V.interrupt();return false end
        if t.paused then return true end
        if not t.start then t.start=cam.CFrame;t.intro=0;t.loop=s.loopRoute end
        if t.intro<1 then
            t.intro=math.min(1,t.intro+dt/.45)
            cf=t.start:Lerp(V.route[1],t.intro*t.intro*(3-2*t.intro))
        else
            t.time=t.time+dt*s.rate/s.seconds
            if t.loop then t.time=t.time%1 else t.time=math.min(1,t.time) end
            cf=V.sampleRoute(V.route,t.loop and t.time or V.curve(t.time),t.loop)
            if t.time>=1 then V.play=nil;refreshUI() end
        end
    elseif V.vehicle then
        if not V.valid(V.vehicle) then V.interrupt();notice("Objetivo perdido");return false end
        local obj=V.vehicle
        -- Filtrar el marco del vehículo antes de calcular la cámara.
        local v=obj.AssemblyLinearVelocity*Vector3.new(1,0,1)
        if V.last~=obj or (V.anchor-obj.Position).Magnitude>160 then
            V.last=obj
            V.shotTime=0;V.shotIndex=0;V.angle=0;V.viewNow=nil
            V.blendFrom=cam.CFrame;V.blendTime=0
            V.connected=obj:GetConnectedParts(true)
            V.chassis=nil
            if obj:IsA("VehicleSeat") then
                local model=obj:FindFirstAncestorOfClass("Model")
                if model and model:GetExtentsSize().Magnitude<150 then V.chassis=model end
            end
            V.anchor=obj.Position
            V.filtered=v
            V.moving=false
            V.arm=nil
            local front=obj.CFrame.LookVector*Vector3.new(1,0,1)
            V.heading=front.Magnitude>.05 and front or Vector3.new(0,0,-1)
        end
        V.filtered=V.filtered:Lerp(v,1-math.exp(-dt*7))
        local speed=V.filtered.Magnitude
        if speed>4 then V.moving=true elseif speed<1 then V.moving=false end
        if V.moving then
            local direction=V.filtered*(1/speed)
            local atan2=math.atan2 or math.atan
            local yaw=atan2(V.heading.X,-V.heading.Z)
            local delta=atan2(direction.X,-direction.Z)-yaw
            delta=(delta+math.pi)%(2*math.pi)-math.pi
            yaw=yaw+math.clamp(delta*(1-math.exp(-dt*s.response)),-3*dt,3*dt)
            V.heading=Vector3.new(math.sin(yaw),0,-math.cos(yaw))
        end
        local heading=V.heading*(1/V.heading.Magnitude)
        V.anchor=V.anchor:Lerp(obj.Position,1-math.exp(-dt*14))
        local aim=V.anchor
        local base=CFrame.lookAt(aim,aim+heading)
        local view=V.directedView(dt)
        if V.viewNow~=view then
            -- Mantener el radio al girar de frente a espalda. Interpolar los
            -- brazos cartesianos atravesaría el sujeto en cambios de 180°.
            V.viewNow=view
            V.orbitStart=V.angle
        end
        if view==4 then V.orbitStart=(V.orbitStart+dt*math.rad(s.spin))%(2*math.pi) end
        local goalAngle=view==4 and V.orbitStart or (view-1)*math.pi/2
        local turn=(goalAngle-V.angle+math.pi)%(2*math.pi)-math.pi
        V.angle=(V.angle+math.clamp(turn*(1-math.exp(-dt*s.response)),-4*dt,4*dt))%(2*math.pi)
        local a=V.angle
        local arm=base:PointToWorldSpace(Vector3.new(math.sin(a)*s.radius,s.height,math.cos(a)*s.radius))-aim
        V.arm=(V.arm or arm):Lerp(arm,1-math.exp(-dt*s.response))
        local pos=V.limit(aim,aim+V.arm)
        if (pos-aim).Magnitude<.1 then return true end
        -- Acercar de inmediato ante paredes y volver a abrir el plano gradualmente.
        V.arm=pos-aim
        local lookAt=aim+V.filtered*math.min(s.lead,s.radius*.25/math.max(1,speed))
        if (lookAt-pos).Magnitude<.01 then return true end
        local size=S.cam.ViewportSize
        local aspect=size and size.X/math.max(1,size.Y) or 1.78
        local fov=math.clamp(S.baseFov*(S.zoom and S.zoomFactor or 1),5,120)
        local tilt=math.atan((s.frame-2)*math.tan(math.rad(fov)*.5)*aspect/3)
        local flat=lookAt-pos
        if math.abs(flat.X)+math.abs(flat.Z)<.001 then lookAt=lookAt+Vector3.new(0,0,-.01) end
        cf=CFrame.lookAt(pos,lookAt)*CFrame.Angles(0,tilt,0)
        focus=lookAt
        if V.blendFrom then
            V.blendTime=math.min(1,V.blendTime+dt/.45)
            local f=V.blendTime
            cf=V.blendFrom:Lerp(cf,f*f*(3-2*f))
            local safe=V.limit(cam.CFrame.Position,cf.Position)
            cf=cf+(safe-cf.Position)
            if f>=1 then V.blendFrom=nil end
        elseif s.autoFrame and size and size.X>1 and size.Y>1 and S.cam.WorldToViewportPoint then
            local pixel,visible=S.cam:WorldToViewportPoint(lookAt)
            if visible and math.abs(pixel.X/size.X-(s.frame+1)/6)<.018 and math.abs(pixel.Y/size.Y-.5)<.018 then
                -- Dentro del margen, amortiguar microgiros sin frenar el movimiento.
                local prior=cam.CFrame+(pos-cam.CFrame.Position)
                cf=prior:Lerp(cf,1-math.exp(-dt*9))
            end
        end
    else return false end
    local pos=t and V.limit(cam.CFrame.Position,cf.Position) or cf.Position
    cf=cf+(pos-cf.Position)
    S.pos=pos
    S.pitch,S.yaw=cf:ToOrientation()
    cam.CFrame=cf
    cam.Focus=CFrame.new(focus or (pos+cf.LookVector*18))
    cam.FieldOfView=math.clamp(S.baseFov*(S.zoom and S.zoomFactor or 1),5,120)
    return true
end

-- Tanto manual como automático integran sobre la pose privada. Un controlador
-- previo del juego no desplaza el origen del suavizado entre fotogramas.
function Camera.integrate(cam,dt)
    if V.auto(cam,math.clamp(dt,0,.1)) then return end
    V.previous=cam.CFrame.Position
    local rotation=CFrame.fromOrientation(S.pitch,S.yaw,0)
    local cineX=cineKey("right")-cineKey("left")
    local cineY=cineKey("up")-cineKey("down")
    local cineZ=cineKey("back")-cineKey("forward")
    local dir=Vector3.new(
        S.axis.X+key("D")-key("A")+cineX,
        (S.rise and 1 or 0)-(S.fall and 1 or 0)+key("E")-key("Q")+cineY,
        S.axis.Y+key("S")-key("W")+cineZ
    )
    if dir.Magnitude>1 then dir=dir.Unit end
    local dtCap=math.min(math.max(dt,0),.075)
    local velocity=rotation:VectorToWorldSpace(dir)*S.speed
    if S.drone then
        V.velocity=(V.velocity or Vector3.zero):Lerp(velocity,1-math.exp(-V.settings.response*dtCap))
        velocity=V.velocity
    end
    local motion=velocity*dtCap
    local watchPos=torso(S.watch)
    if watchPos then
        S.offset=S.offset+motion
        S.pos=watchPos+S.offset
    else
        if S.watch then S.watch=nil end
        S.pos=S.pos+motion
    end
    local aim=S.locked and targetPosition(S.target) or watchPos
    if S.locked and not aim then S.locked=false end
    local goal=CFrame.new(S.pos)*rotation
    if aim and (aim-S.pos).Magnitude>.01 then
        goal=CFrame.lookAt(S.pos,aim)
        S.pitch,S.yaw=goal:ToOrientation()
    end
    local blend=S.smooth and (1-math.exp(-S.smoothStrength*dtCap)) or 1
    cam.CFrame=blend>=1 and goal or cam.CFrame:Lerp(goal,blend)
    if V.settings.avoid and (S.drone or V.settings.manualAvoid) then
        local at=V.limit(V.previous or cam.CFrame.Position,cam.CFrame.Position)
        if (at-cam.CFrame.Position).Magnitude>.001 then S.pos=at end
        cam.CFrame=cam.CFrame+(at-cam.CFrame.Position)
    end
    cam.Focus=CFrame.new(aim or (cam.CFrame.Position+cam.CFrame.LookVector*18))
    cam.FieldOfView=math.clamp(S.baseFov*(S.zoom and S.zoomFactor or 1),5,120)
end
function Camera.priority()
    if V.settings.lateCamera then return Enum.RenderPriority.Last.Value end
    return Enum.RenderPriority.Camera.Value+1
end
function Camera.bind()
    local priority=Camera.priority()
    if R.renderBound then
        if priority==Camera.boundPriority then return end
        Run:UnbindFromRenderStep(Camera.render)
        R.renderBound=false
    end
    Run:BindToRenderStep(Camera.render,priority,Camera.step)
    Camera.boundPriority=priority
    R.renderBound=true
end
local function updateCamera(dt)
    if Camera.boundPriority~=Camera.priority() and not Camera.rebinding then
        Camera.rebinding=true
        task.defer(function()
            Camera.rebinding=false
            if not S.active or R.closed then return end
            local ok,err=pcall(Camera.bind)
            if not ok then Camera.stop();warn("[Arion] Prioridad: "..tostring(err)) end
        end)
    end
    if workspace.CurrentCamera~=S.cam then
        restoreCurrent(false)
        if not attachCurrent() then return end
    end
    local cam,pose=S.cam,Camera.pose
    if not cam then return end
    Camera.integrate(pose,dt)
    local fov=pose.FieldOfView
    if V.lensFov then fov=V.lensFov(fov,dt) end
    if not S.active or S.cam~=cam or workspace.CurrentCamera~=cam then return end
    Camera.publish(cam,"CameraType",Enum.CameraType.Scriptable)
    Camera.publish(cam,"CFrame",pose.CFrame)
    Camera.publish(cam,"Focus",pose.Focus)
    Camera.publish(cam,"FieldOfView",math.clamp(fov,5,120))
end
function Camera.step(dt)
    if R.closed or not S.active then return end
    local good,errorMessage=pcall(updateCamera,dt)
    if not good then
        warn("[Arion] Motor de cámara: "..tostring(errorMessage))
        Camera.stop()
        notice("Cámara detenida: error de motor")
    end
end
function Camera.stop()
    V.vehicle=nil;V.play=nil;V.picking=nil;V.last=nil;V.arm=nil;V.chassis=nil;V.connected=nil;V.velocity=Vector3.zero
    if R.renderBound then
        pcall(function() Run:UnbindFromRenderStep(Camera.render) end)
        R.renderBound=false
    end
    if R.moveBound then
        pcall(function() CAS:UnbindAction(Camera.action) end)
        R.moveBound=false
    end
    S.active=false
    V.fovOut=nil;V.dolly=nil;V.lastEye=nil
    Camera.pose=nil
    restoreCurrent(true)
    pcall(resetInputs)
    if refreshUI and not R.closed then refreshUI() end
end
function Camera.start()
    if S.active then return true end
    local ok,attached=pcall(attachCurrent)
    if not ok or not attached then
        notice("Camara no disponible")
        Camera.stop()
        return false
    end
    local actionOK,actionError=pcall(function()
        CAS:BindActionAtPriority(Camera.action,function(_,state,input)
            if UIS:GetFocusedTextBox() then return Enum.ContextActionResult.Pass end
            local k=input.KeyCode.Name
            if k=="W" or k=="A" or k=="S" or k=="D" or k=="Q" or k=="E" then
                S.held[k]=(state==Enum.UserInputState.Begin or state==Enum.UserInputState.Change)
            end
            return Enum.ContextActionResult.Sink
        end,false,3100,Keys.W,Keys.A,Keys.S,Keys.D,Keys.Q,Keys.E,
        Enum.PlayerActions.CharacterForward,Enum.PlayerActions.CharacterBackward,
        Enum.PlayerActions.CharacterLeft,Enum.PlayerActions.CharacterRight,
        Enum.PlayerActions.CharacterJump)
    end)
    R.moveBound=actionOK
    if not actionOK then warn("[Arion v9.0.0-rc1] Accion PC no vinculada: "..tostring(actionError)) end
    local runOK,runErr=pcall(Camera.bind)
    if not runOK then
        notice("No se pudo iniciar: "..tostring(runErr))
        Camera.stop()
        return false
    end
    S.active=true
    if refreshUI then refreshUI() end
    notice("Cámara activa")
    return true
end

-- El ciclo del avatar no determina el de la cámara. Mantener ruta, plano,
-- controles y sesión, incluso si el juego tarda en reponer CurrentCamera.
add(player.CharacterRemoving,function(character)
    if R.closed then return end
    R.removing=character
    if S.active then
        if pointer.slider or pointer.zoom then pcall(V.finish) end
        resetInputs();V.velocity=Vector3.zero
    end
end)
add(player.CharacterAdded,function(character)
    R.removing=nil
    local pending=R.restoreOnRespawn
    if not pending or R.closed or S.active then return end
    task.defer(function()
        if R.closed or R.restoreOnRespawn~=pending then return end
        if not currentHumanoid(character) then
            pcall(function() character:WaitForChild("Humanoid",8) end)
        end
        if R.closed or R.restoreOnRespawn~=pending or S.active or player.Character~=character then return end
        R.restoreOnRespawn=false
        pcall(Camera.repair,pending.cam,pending.retired,currentHumanoid(character),pending.localSubject)
    end)
end)

-- VI. GUARDADO / RESTAURACION DE INTERFACES DEL JUEGO.
local function hideGameHUD(hidden)
    for element,value in pairs(R.hidden) do
        if hidden and S.screen and element~=S.screen then
            if element.Parent then element.Enabled=value end
            R.hidden[element]=nil
        end
    end
    if hidden then
        for _,element in ipairs(pg:GetChildren()) do
            if element:IsA("ScreenGui") and element~=gui and (not S.screen or S.screen==element) and R.hidden[element]==nil then
                R.hidden[element]=element.Enabled
                element.Enabled=false
            end
        end
    else
        for element,value in pairs(R.hidden) do
            pcall(function() if element.Parent then element.Enabled=value end end)
        end
        R.hidden={}
    end
    S.otherHUD=hidden
    if refreshUI then refreshUI() end
end
add(pg.ChildAdded,function(element)
    if S.otherHUD and element:IsA("ScreenGui") and element~=gui and (not S.screen or S.screen==element) and R.hidden[element]==nil then
        R.hidden[element]=element.Enabled
        element.Enabled=false
    end
end)

local roster={}
local function refreshRoster(leaving)
    roster={}
    for _,p in ipairs(Players:GetPlayers()) do
        if p~=player and p~=leaving then table.insert(roster,p) end
    end
    table.sort(roster,function(a,b) return a.Name:lower()<b.Name:lower() end)
    if S.target and not table.find(roster,S.target) then S.target=nil;S.locked=false end
    if S.watch and not table.find(roster,S.watch) then S.watch=nil end
    pick.Text=S.target and ("Objetivo: @"..S.target.Name) or "Seleccionar jugador"
    for _,child in ipairs(playerList:GetChildren()) do
        if child:IsA("TextButton") then child:Destroy() end
    end
    local needle=search.Text:lower()
    local visible=0
    for _,p in ipairs(roster) do
        if p.Name:lower():find(needle,1,true) then
            visible=visible+1
            local entry=button(playerList,"Player"..visible,"@"..p.Name,
                dim(1,-4,0,35),px(0,0),53)
            entry.LayoutOrder=visible
            -- Eventos de elementos dinamicos: al destruir el TextButton, se liberan.
            entry.Activated:Connect(safe(function()
                S.target=p
                pick.Text="Objetivo: @"..p.Name
                picker.Visible=false
                if refreshUI then refreshUI() end
            end))
        end
    end
    resizeCanvas(playerList,3)
    if refreshUI then refreshUI() end
end
local function watchStep(direction)
    if #roster==0 then notice("No hay jugadores para observar");return end
    if not S.active and not Camera.start() then return end
    local index=table.find(roster,S.watch) or (direction>0 and 0 or 1)
    S.locked=false;V.cancelMotion()
    S.watch=roster[(index-1+direction)%#roster+1]
    S.offset=Vector3.new(0,3,12)
    if refreshUI then refreshUI() end
end

local resetPanel=row(pages.UI,"ResetAll","RESET GENERAL",80)
local undoPanel=row(pages.UI,"UndoAll","DESHACER",90)
S.quickFolded=false
local function layout()
    local size=rootSize(root)
    local width=math.min(306,size.X-16)
    local height=math.min(488,size.Y-12)
    menu.Size=px(width,height)
    -- En pantallas estrechas deja el dock rapido libre en el borde derecho.
    if size.X<650 and menu.Position.X.Scale==0 and menu.Position.X.Offset==69 then
        menu.Position=px(8,11)
    end
    -- La pagina se adapta a la altura real, sin fijar 420 px en pantallas pequenas.
    local compact=height<348
    local top=compact and 162 or 188
    tabs.Size=dim(1,-16,0,compact and 70 or 96)
    local pageHeight=math.max(36,height-top-50)
    pageScrollZone.Position=dim(1,-30,0,top)
    for _,page in pairs(pages) do
        page.Position=px(9,top)
        page.Size=dim(1,-46,0,pageHeight)
        resizeCanvas(page,6)
    end
    pageScrollZone.Size=px(22,pageHeight)
    updatePageScroll()
    local function bound(obj)
        local p=obj.Position
        clampPosition(root,obj,Vector2.new(size.X*p.X.Scale+p.X.Offset,
            size.Y*p.Y.Scale+p.Y.Offset))
    end
    -- En portrait, el control FOV se eleva por encima del pad de movimiento.
    local portrait=size.X<520 and size.Y>size.X
    fovOverlay.Size=px(math.clamp(size.X-280,150,340),44)
    fovOverlay.Position=dim(.5,0,1,portrait and -145 or -16)
    bound(launcher);bound(menu);bound(quick);bound(cine)
end
local function modeName()
    return ({"Completa","Minima","Invisible"})[S.mode]
end
refreshUI=function()
    if R.closed then return end
    local invisible=S.mode==3
    local minimal=S.mode==2
    launcher.Visible=not invisible
    menu.Visible=S.panelOpen and not invisible
    quick.Visible=not invisible and S.quickEnabled
    -- FOV permanece al borde y no tapa los botones de cierre del panel en movil.
    qFov.Visible=not invisible and S.quickEnabled and (not S.panelOpen or rootSize(root).X>=620)
    fovOverlay.Visible=not invisible and S.fovOverlayOpen and not S.panelOpen
    quick.Size=px(64,S.quickFolded and 113 or 303)
    for _,b in ipairs({qCinema,qSmooth,qReset,qUndo}) do b.Visible=not S.quickFolded end
    qMinimize.Position=px(5,S.quickFolded and 80 or 269)
    qMinimize.Text=S.quickFolded and "+" or "-"
    recover.Visible=invisible
    local small=rootSize(root).X<620
    cine.Visible=S.active and S.zoom and S.cinePanelOpen and not invisible and (not S.panelOpen or not small)
    look.Visible=S.active
    local touch=S.active and UIS.TouchEnabled
    pad.Visible=touch;up.Visible=touch;down.Visible=touch
    fadeTree(pad,invisible and 0 or (minimal and math.min(S.controlsOpacity,.30) or S.controlsOpacity))
    fadeTree(up,invisible and 0 or (minimal and math.min(S.controlsOpacity,.30) or S.controlsOpacity))
    fadeTree(down,invisible and 0 or (minimal and math.min(S.controlsOpacity,.30) or S.controlsOpacity))
    fadeTree(quick,S.quickOpacity)
    fadeTree(qFov,S.quickOpacity)
    fadeTree(fovOverlay,S.quickOpacity)
    fadeTree(cine,S.cineOpacity)
    fovKnob.Position=UDim2.fromScale(fovSlider.value,.5)
    qFov.BackgroundColor3=S.fovOverlayOpen and C.on or C.focus
    local enabled=S.active
    qPower.Text=enabled and "CAM ON" or "CAM OFF"
    qPower.BackgroundColor3=enabled and C.on or C.off
    menuPower.Text=enabled and "CAMARA ACTIVADA" or "CAMARA APAGADA"
    menuPower.BackgroundColor3=enabled and C.on or C.off
    qCinema.Text=S.zoom and "CINE ON" or "CINE"
    qCinema.BackgroundColor3=S.zoom and C.on or C.button
    qSmooth.Text=S.smooth and "SUAVE" or "SECO"
    qSmooth.BackgroundColor3=S.smooth and C.focus or C.button
    qUndo.Text="UNDO"
    qUndo.TextSize=12
    qUndo.BackgroundColor3=V.backup and C.on or C.elevated
    qUndo.TextTransparency=V.backup and 0 or .6
    cinemaToggle.Text=S.zoom and "Cine: ON  /  desactivar" or "Cine: OFF  /  activar"
    cinemaShow.Text=S.cinePanelOpen and "Panel flotante: VISIBLE" or "Panel flotante: OCULTO"
    smoothToggle.Text=S.smooth and "Suavizado: ON" or "Suavizado: OFF"
    watchPlayer.Text=S.watch and ("@"..S.watch.Name) or "Ver jugador"
    lockButton.Text=S.locked and "Desactivar Lock Jugador" or "Activar Lock Jugador"
    aimButton.Text=({"Apuntar: Torso","Apuntar: Cabeza","Apuntar: Torso bajo"})[S.aim]
    hudButton.Text=S.otherHUD and "Mostrar interfaces del juego" or "Ocultar interfaces del juego"
    modeButton.Text="Interfaz: "..modeName()
    quickButton.Text=S.quickEnabled and "Barra rapida: ON" or "Barra rapida: OFF"
    undoPanel.Text=#V.past>0 and "DESHACER" or "DESHACER (sin registro)"
    for key,page in pairs(pages) do page.Visible=(S.tab==key) end
    pageScrollZone.Visible=menu.Visible
    if pointer.pageScroll and (not menu.Visible or pointer.pageScroll.tab~=S.tab) then
        pointer.pageScroll=nil
    end
    for key,tabButton in pairs(tabItems) do
        tabButton.BackgroundColor3=S.tab==key and C.accent or C.surface
        tabButton.TextColor3=S.tab==key and C.bg or C.muted
    end
    resizeCanvas(pages[S.tab],6)
    if V.draw then V.draw() end
    updatePageScroll()
end
local function setMode(value)
    S.mode=math.clamp(value,1,3)
    if S.mode~=1 then S.panelOpen=false end
    refreshUI()
end
local function openPanel(open)
    if open then V.picking=nil end
    S.panelOpen=open
    if not open then pointer.pageScroll=nil end
    refreshUI()
end
local function toggleCamera()
    if S.active then Camera.stop() else Camera.start() end
end
local function toggleCinema()
    if not S.active or not S.zoom then
        if not S.active and not Camera.start() then return end
        S.zoom=true;S.cinePanelOpen=true
        if rootSize(root).X<620 then S.panelOpen=false end
        notice("Cine activado. Arrastra CINE para mover el control")
    else
        S.zoom=false;S.cineHeld={}
        notice("Cine desactivado")
    end
    refreshUI()
end

-- VII. RESET INTEGRAL: captura antes de detener y deshacer simetrico.
local snapFields={"drone","profile","screen","panelOpen","fovOverlayOpen","speed","sensitivity","smooth","smoothStrength","baseFov",
    "controlsOpacity","quickOpacity","cineOpacity","light","darkness",
    "aim","locked","target","watch","offset","zoom","zoomValue",
    "mode","tab","quickEnabled","quickFolded","cinePanelOpen",
    "otherHUD","active","pos","pitch","yaw"}
local function captureSnapshot()
    local shot={sliderValues={},sliderOpen={},pickerOpen=picker.Visible,
        searchText=search.Text,lightBase=copy(S.lightBase),
        positions={launcher=launcher.Position,menu=menu.Position,
            quick=quick.Position,cine=cine.Position}}
    for _,field in ipairs(snapFields) do shot[field]=S[field] end
    for _,item in ipairs(sliders) do
        shot.sliderValues[item.name]=item.value
        shot.sliderOpen[item.name]=item.shell.Visible
    end
    return shot
end
local function clearSliders()
    for _,item in ipairs(sliders) do
        item.set(item.initial,false)
        item.shell.Visible=false
    end
end
local function clone(t)
    local n={}
    for k,v in pairs(t) do n[k]=v end
    return n
end
-- Las entradas del historial son inmutables. Solo se copian en profundidad al editar.
function V.deep(value)
    if type(value)~="table" then return value end
    local result={}
    for k,v in pairs(value) do result[k]=V.deep(v) end
    return result
end
function V.inventory(on)
    if on==S.bag then return end
    local ok=pcall(function()
        local service=game:GetService("StarterGui")
        local id=Enum.CoreGuiType.Backpack
        if on then V.oldBag=service:GetCoreGuiEnabled(id) end
        service:SetCoreGuiEnabled(id,not on and V.oldBag)
    end)
    if ok then S.bag=on else notice("Mochila no disponible") end
end
function V.persist()
    if not V.disk then return end
    local ok=pcall(function()
        local data=V.http:JSONEncode({version=2,profiles=V.profiles})
        assert(#data<200000)
        writefile(V.path,data)
        assert(readfile(V.path)==data)
    end)
    if not ok then V.disk=false;notice("Guardado solo en sesión") end
end
function V.capture()
    local a=captureSnapshot()
    a.settings=clone(V.settings)
    a.profiles=clone(V.profiles)
    a.frame=S.active and Camera.pose and Camera.pose.CFrame or nil
    a.focus=S.active and Camera.pose and Camera.pose.Focus or nil
    a.bag=S.bag
    a.vehicle=V.vehicle
    a.route=clone(V.route)
    a.marks=clone(V.marks)
    a.play=V.play and clone(V.play)
    a.angle=V.angle
    a.clean=V.clean
    a.slot=V.slot
    a.reset=V.reset
    a.scroll={}
    for k,p in pairs(pages) do a.scroll[k]=p.CanvasPosition end
    return a
end
function V.finish()
    local a=V.before
    V.before=nil
    if not a then return end
    if a.settings.peoplePower~=V.settings.peoplePower or a.settings.blocksPower~=V.settings.blocksPower then
        V.sync()
    end
    local b=V.capture()
    local function differs(x,y)
        for k,v in pairs(x) do if y[k]~=v then return true end end
        for k in pairs(y) do if x[k]==nil then return true end end
    end
    local dirty=false
    for _,k in ipairs(snapFields) do
        if k~="pos" and k~="pitch" and k~="yaw" and k~="panelOpen" and k~="tab" and a[k]~=b[k] then dirty=true end
    end
    for _,k in ipairs({"settings","profiles","positions","sliderValues","marks","route"}) do
        if differs(a[k],b[k]) then dirty=true end
    end
    if (V.action=="level" or V.action=="go1" or V.action=="go2" or V.action=="go3") and (a.frame~=b.frame or a.pitch~=b.pitch) then dirty=true end
    if V.priorBackup and not V.backup then dirty=true end
    if not dirty and a.bag==b.bag and a.vehicle==b.vehicle and a.clean==b.clean and a.reset==b.reset and a.slot==b.slot and (a.play~=nil)==(b.play~=nil) and (not a.play or a.play.paused==b.play.paused) then return end
    V.reset=V.action=="ResetAll" or V.action=="QuickReset" or V.action=="MasterReset"
    b.reset=V.reset
    local pair={a,b}
    if V.reset or V.action=="RestoreReset" or V.action=="QuickUndo" then
        pair.resetAction=true
        pair.beforeBackup=V.priorBackup
        pair.afterBackup=V.backup
        V.priorBackup=nil
    end
    table.insert(V.past,pair)
    if #V.past>40 then table.remove(V.past,1) end
    V.future={}
    refreshUI()
end
function V.begin(key)
    if not V.before then V.before=V.capture();V.action=key end
end
function V.act(fn,key)
    V.finish()
    if key~="delete" then V.confirm=nil end
    V.begin(key)
    local ok,err=pcall(fn)
    V.finish()
    if not ok then warn(err) end
end
function V.travel(redo)
    V.finish()
    local src,dst=V.past,V.future
    if redo then src,dst=dst,src end
    local pair=src[#src]
    if not pair then return end
    if pair.resetAction then
        if redo then V.backup=pair.afterBackup else V.backup=pair.beforeBackup end
    end
    V.restore(pair[redo and 2 or 1])
    table.insert(dst,table.remove(src))
    refreshUI()
    notice(redo and "Rehecho" or "Deshecho")
end
local function undoStep() V.travel(false) end
local function resetAll()
    if R.closed or V.reset then return end
    V.priorBackup=V.backup
    V.backup=V.before or V.capture()
    V.reset=true
    V.angle=0
    for _,page in pairs(pages) do page.CanvasPosition=Vector2.zero end
    S.screen=nil;V.inventory(false);V.clean=nil;S.profile="Libre";S.drone=false
    V.settings=clone(V.defaults);V.sync();S.fovOverlayOpen=false


    Camera.stop()
    hideGameHUD(false)
    restoreLighting()
    S.speed=24;S.sensitivity=.005;S.smooth=true;S.smoothStrength=16
    S.baseFov=70;S.light=0;S.darkness=0
    S.controlsOpacity=.68;S.quickOpacity=.9;S.cineOpacity=.88
    S.aim=1;S.locked=false;S.target=nil;S.watch=nil
    S.offset=Vector3.new(0,3,12);S.zoom=false;setZoom(.5)
    -- RESET cambia ajustes, no debe desplegar el panel si estaba cerrado.
    S.mode=1;S.tab="HOME";S.quickEnabled=false
    S.quickFolded=false;S.cinePanelOpen=true;picker.Visible=false
    search.Text=""
    clearSliders()
    launcher.Position=px(12,13)
    menu.Position=px(69,11)
    quick.Position=dim(1,-72,0,12)
    cine.Position=dim(1,-276,0,60)
    layout();refreshRoster();refreshUI()
    notice("Reset completo. UNDO restaura la sesion anterior")
end
function V.restoreReset()
    if not V.backup then notice("Sin RESET pendiente");return end
    local shot=clone(V.backup)
    -- Los recursos guardados después del reset siguen disponibles.
    shot.profiles=clone(V.profiles)
    shot.slot=V.slot
    shot.marks=clone(V.marks)
    shot.route=clone(V.route)
    if shot.play then shot.route=clone(V.backup.route) end
    V.priorBackup=V.backup
    V.backup=nil
    V.restore(shot)
    notice("Último RESET restaurado")
end
function V.restore(shot)
    V.clean=shot.clean;V.slot=shot.slot;V.reset=shot.reset;V.confirm=nil
    V.inventory(shot.bag)
    V.settings=clone(shot.settings)
    V.route=clone(shot.route);V.marks=clone(shot.marks)
    local save=#V.profiles~=#shot.profiles
    for i,p in ipairs(shot.profiles) do if p~=V.profiles[i] then save=true end end
    V.profiles=clone(shot.profiles)
    if save then V.persist() end
    V.angle=shot.angle


    Camera.stop()
    hideGameHUD(false)
    restoreLighting()
    for _,field in ipairs(snapFields) do S[field]=shot[field] end
    S.active=false -- Camera.start debe capturar otra vez la camara actual.
    for _,item in ipairs(sliders) do
        local v=shot.sliderValues[item.name]
        item.set(v~=nil and v or item.initial,false)
        item.shell.Visible=shot.sliderOpen[item.name] or false
    end
    search.Text=shot.searchText
    picker.Visible=shot.pickerOpen
    S.lightBase=nil
    if S.light~=0 or S.darkness~=0 then
        applyLighting()
    else
        restoreLighting()
    end
    setZoom(shot.zoomValue)
    launcher.Position=shot.positions.launcher
    menu.Position=shot.positions.menu
    quick.Position=shot.positions.quick
    cine.Position=shot.positions.cine
    layout()
    refreshRoster()
    if shot.active and Camera.start() then
        S.pos=shot.pos or S.pos
        S.pitch=shot.pitch;S.yaw=shot.yaw
        if shot.frame then Camera.pose.CFrame=shot.frame;Camera.pose.Focus=shot.focus end
        Camera.pose.FieldOfView=math.clamp(S.baseFov*(S.zoom and S.zoomFactor or 1),5,120)
        V.vehicle=V.valid(shot.vehicle) and shot.vehicle or nil
        V.play=shot.play and clone(shot.play)
    end
    if S.screen and S.screen.Parent~=pg then S.screen=nil end
    if shot.otherHUD then hideGameHUD(true) end
    V.sync()
    for k,v in pairs(shot.scroll) do pages[k].CanvasPosition=v end
    refreshUI()

end

-- Crystal: reflejo limitado. No cambiar Material (afecta al rozamiento),
-- variantes, texturas, propiedades físicas ni el color de las piezas.
do
V.finishes={{name="Vidrio",reflection=.46},{name="Aceite",reflection=.30},
    {name="Caramelo",reflection=.21}}
V.shadeCounts={people=0,blocks=0}
V.quality=2
local work,stream,pending={},{},{}
local enabled,signature=false,nil
local effects,outlines={},{}
local dirty=false
function V.restoreMaterial(part)
    local data=V.changed[part]
    if not data then return end
    V.changed[part]=nil
    V.shadeCounts[data.group]=V.shadeCounts[data.group]-1
    dirty=true
    pcall(function()
        if part.Reflectance==data.last then part.Reflectance=data.base end
    end)
end
function V.materialGroup(part)
    local ancestor=part.Parent
    while ancestor and ancestor~=workspace do
        if ancestor:IsA("Model") and ancestor:FindFirstChildOfClass("Humanoid") then return "people" end
        ancestor=ancestor.Parent
    end
    return "blocks"
end
function V.applyMaterial(part)
    local s=V.settings
    local group=V.materialGroup(part)
    local power=s[group.."Power"]
    local data=V.changed[part]
    if not s[group] or power<=0 or part.Transparency>=1 or not part:IsDescendantOf(workspace) then
        V.restoreMaterial(part)
        return
    end
    if data and part.Reflectance~=data.last then return end -- el juego retomó el control
    if data and group~=data.group then V.restoreMaterial(part);data=nil end
    local base=data and data.base or part.Reflectance
    local factor=group=="people" and 1.3 or 1
    local value=math.max(base,V.finishes[s[group.."Finish"]].reflection*power*factor)
    if value==base then V.restoreMaterial(part);return end
    if part.Reflectance~=value then part.Reflectance=value end
    if not data then
        data={base=base,group=group}
        V.changed[part]=data
        V.shadeCounts[group]=V.shadeCounts[group]+1
        dirty=true
    end
    data.last=part.Reflectance
end
function V.drawMaterialCounts()
    for _,group in ipairs({"people","blocks"}) do
        local button=V.buttons[group]
        if button then
            local name=group=="people" and "Personaje" or "Bloques"
            local state=V.settings[group] and ("ON · "..V.shadeCounts[group].." piezas") or "OFF"
            button.Text=name.." · "..state
            button.BackgroundColor3=V.settings[group] and C.on or C.button
        end
    end
end


local function resetQueue()
    work,stream,pending={},{},{}
end
local function push(items)
    if #items>0 then work[#work+1]={items=items,i=1} end
end
function V.queueMaterial(part)
    if enabled and not pending[part] then
        stream[#stream+1]=part
        pending[part]=true
    end
end
local function visit(part)
    if not part.Parent then return end
    if part:IsA("BasePart") and not part:IsA("Terrain") then V.applyMaterial(part) end
end
local function batch()
    local stop=os.clock()+.00035+.00025*V.quality
    for _=1,32+48*V.quality do
        if not enabled then
            local part=next(V.changed)
            if not part then break end
            V.restoreMaterial(part)
        elseif #stream>0 then
            local item=table.remove(stream)
            pending[item]=nil
            if item:IsA("Model") then push(item:GetChildren())
            elseif not pcall(visit,item) then V.restoreMaterial(item) end
        else
            local frame=work[#work]
            if not frame then break end
            local item=frame.items[frame.i]
            frame.i=frame.i+1
            if frame.i>#frame.items then work[#work]=nil end
            if item.Parent then
                if not pcall(visit,item) then V.restoreMaterial(item) end
                push(item:GetChildren())
            end
        end
        if os.clock()>=stop then break end
    end
end
function V.sync()
    local s=V.settings
    local token=table.concat({s.people and s.peoplePower or 0,s.blocks and s.blocksPower or 0,
        s.peopleFinish,s.blocksFinish},":")
    if token==signature then return end
    signature=token
    resetQueue()
    enabled=(s.people and s.peoplePower>0) or (s.blocks and s.blocksPower>0)
    if enabled then
        push(workspace:GetChildren())
        local subject=(S.locked and S.target) or S.watch or player
        if subject.Character then push(subject.Character:GetChildren()) end
        if V.valid(V.vehicle) then V.queueMaterial(V.vehicle) end
    end
    batch()
    V.drawMaterialCounts()
end
add(workspace.DescendantAdded,function(item)
    if not enabled then return end
    if item:IsA("Humanoid") and item.Parent then V.queueMaterial(item.Parent)
    elseif item:IsA("BasePart") then V.queueMaterial(item) end
end)
add(workspace.DescendantRemoving,function(item)
    if V.changed[item] then V.restoreMaterial(item) end
end)
local function release(t,key)
    if t[key] then t[key]:Destroy();t[key]=nil end
end
local function purge(t)
    for k in pairs(t) do release(t,k) end
end
function V.clear()
    enabled=false;signature=nil
    resetQueue()
    for part in pairs(V.changed) do V.restoreMaterial(part) end
    purge(effects);purge(outlines)
end

-- Viñeta sin descargas. Gradientes simétricos y diagonales con centro transparente.
local layers={}
local radius,soft,amount,lastZ
local function shade(s,cam,dist,dt,point)
    if not effects.shade then
        effects.shade=make("Frame",root,{Name="ArionVignette",Size=dim(1,0,1,0),
            BackgroundTransparency=1,Active=false,ZIndex=1})
        layers={};radius=nil;amount=0;lastZ=nil
        for i,angle in ipairs({0,90,45,135}) do
            local plane=make("Frame",effects.shade,{Size=dim(1,0,1,0),BorderSizePixel=0,
                BackgroundColor3=rgb(0,0,0),BackgroundTransparency=1,Active=false,ZIndex=1})
            layers[i]={plane=plane,gradient=make("UIGradient",plane,{Rotation=angle,Offset=Vector2.zero})}
        end
    end
    if radius~=s.vignetteRadius or soft~=s.vignetteSoft then
        radius=s.vignetteRadius;soft=s.vignetteSoft
        local width=.48-.24*radius
        local key=NumberSequenceKeypoint.new
        local middle=.5+.33*soft
        local seq=NumberSequence.new({key(0,0),key(width*.5,middle),key(width,1),
            key(1-width,1),key(1-width*.5,middle),key(1,0)})
        for _,v in ipairs(layers) do v.gradient.Transparency=seq end
    end
    local style=s.lensShade
    local z=math.clamp((90-cam.FieldOfView)/65,0,1)
    local near=dist and math.clamp((36-dist)/32,0,1) or 0
    local speed=math.min(1,math.abs(z-(lastZ or z))/math.max(dt,.001))
    lastZ=z
    local gain=style==1 and .62 or style==3 and 1.12 or .85
    if style>=4 then gain=.44+.74*(z+near-z*near)+(style==6 and .2*speed or 0) end
    local target=math.min(.8,s.vignettePower*gain)
    local alpha=1-math.exp(-6*dt)
    if math.abs(target-amount)>.001 then amount=amount+(target-amount)*alpha end
    local x,y=0,0
    if style==5 and point then
        local p,inView=cam:WorldToViewportPoint(point)
        if inView then
            x=math.clamp(p.X/math.max(cam.ViewportSize.X,1)-.5,-.09,.09)
            y=math.clamp(p.Y/math.max(cam.ViewportSize.Y,1)-.5,-.09,.09)
        end
    end
    for i,v in ipairs(layers) do
        local weight=i<=2 and (style==2 and .08 or .56) or (style==2 and 1 or .48)
        local value=1-weight*amount
        if math.abs(v.plane.BackgroundTransparency-value)>.0005 then v.plane.BackgroundTransparency=value end
        local off=v.gradient.Offset
        local offset=Vector2.new(x,y)
        if (offset-off).Magnitude>.0005 then v.gradient.Offset=off:Lerp(offset,alpha) end
    end
end
local looks={{.04,.02,.35},{.08,-.035,.51},{.11,.05,.67},{.12,.11,.95}}
local function vision(s,cam,primary)
    local preset=looks[s.visionLook]
    local power=s.visionPower
    effects.grade=effects.grade or make("ColorCorrectionEffect",Lighting,{Name="ArionDefinition"})
    effects.grade.Contrast=preset[1]*power
    effects.grade.Saturation=preset[2]*power
    local selected={}
    if primary and primary:IsDescendantOf(workspace) then selected[primary]=true end
    if V.quality>0 then
        local candidates={}
        for _,p in ipairs(Players:GetPlayers()) do
            local pos=torso(p)
            if pos and p.Character~=primary and p.Character:IsDescendantOf(workspace) then
                local d=(pos-cam.CFrame.Position).Magnitude
                if d<70 then table.insert(candidates,{d=d,obj=p.Character}) end
            end
        end
        table.sort(candidates,function(a,b) return a.d<b.d end)
        for i=1,math.min(#candidates,V.quality==2 and 3 or 1) do selected[candidates[i].obj]=true end
    end
    for obj in pairs(outlines) do if not selected[obj] then release(outlines,obj) end end
    for obj in pairs(selected) do
        local h=outlines[obj]
        if not h or not h.Parent then
            h=make("Highlight",workspace,{Name="ArionEdge",Adornee=obj,FillTransparency=1,
                DepthMode=Enum.HighlightDepthMode.Occluded})
            outlines[obj]=h
        end
        h.OutlineColor=s.visionLook==4 and rgb(21,19,33) or rgb(245,244,238)
        h.OutlineTransparency=1-power*preset[3]*(obj==primary and 1 or .72)
    end
end
local samples,time,low,high={},0,0,0
local function performance(dt,s)
    if not s.adaptive then V.quality=2;low=0;high=0 end
    time=time+dt
    samples[#samples+1]=dt
    if time<1 and #samples<512 then return end
    table.sort(samples)
    local n=#samples
    local fps=n/math.max(time,.001)
    local p95=samples[math.ceil(n*.95)]*1000
    local p99=samples[math.ceil(n*.99)]*1000
    if s.adaptive then
        low=(fps<(V.quality==2 and 38 or 25) or p95>55) and low+time or 0
        high=(fps>(V.quality==0 and 31 or 50) and p95<38) and high+time or 0
        if low>=2 then V.quality=math.max(0,V.quality-1);low=0 end
        if high>=6 then V.quality=math.min(2,V.quality+1);high=0 end
    end
    if V.statsLabel then
        V.statsLabel.Text=string.format("%.0f FPS · p95/99 %.0f/%.0f ms · Q%d",fps,p95,p99,V.quality)
    end
    samples={};time=0
end
local tickVision,counts=0,0
local function update(dt)
    local s=V.settings
    if not s or R.closed then return end
    performance(dt,s)
    if #work>0 or #stream>0 or (not enabled and next(V.changed)) then batch() end
    counts=counts+dt
    if dirty and counts>.2 then V.drawMaterialCounts();counts=0;dirty=false end
    local cam=S.active and S.cam
    if not cam or cam~=workspace.CurrentCamera or not (s.vignette or s.dof or s.ultraVision) then
        purge(effects);purge(outlines);V.currentFocusDistance=nil;tickVision=0
        return
    end
    dt=math.clamp(dt,0,.1)
    local subject=(S.locked and S.target) or S.watch
    local point,model
    if V.valid(V.vehicle) then
        point=V.vehicle.Position;model=V.vehicle:FindFirstAncestorOfClass("Model") or V.vehicle
    elseif subject and subject.Character then
        point=targetPosition(subject);model=subject.Character
    end
    local dist=point and (point-cam.CFrame.Position).Magnitude
    V.currentFocusDistance=dist
    if s.vignette then shade(s,cam,dist,dt,point) else release(effects,"shade") end
    if s.dof and (not s.autoFocus or dist) then
        local goal=math.clamp(s.autoFocus and dist or s.focusDistance,.1,500)
        local dof=effects.dof or make("DepthOfFieldEffect",Lighting,{Name="ArionFocus",FocusDistance=goal})
        effects.dof=dof
        dof.FocusDistance=dof.FocusDistance+(goal-dof.FocusDistance)*(1-math.exp(-8*dt))
        dof.InFocusRadius=math.clamp(dof.FocusDistance*.18,3,30)
        dof.NearIntensity=.28*s.dofPower;dof.FarIntensity=.62*s.dofPower
    else release(effects,"dof") end
    if s.ultraVision and s.visionPower>0 then
        tickVision=tickVision-dt
        if tickVision<=0 then vision(s,cam,model);tickVision=.25 end
    else purge(outlines);release(effects,"grade");tickVision=0 end
end
local fault=false
add(Run.Heartbeat,function(dt)
    if fault then return end
    local ok,err=pcall(update,dt)
    if not ok then
        fault=true
        warn("[Arion] Efectos suspendidos: "..tostring(err))
        V.clear()
    end
end)
end
do
local defaults={manualAvoid=false,liveY=0,lateCamera=false,liveKeys=false,reduceMotion=false,rainbow=true,liveSize=1,
    wide=false,breath=false,dolly=false,dynamic=false,people=false,blocks=false,peopleFinish=1,blocksFinish=1,peoplePower=1,blocksPower=1,
    opacity=1,view=1,frame=2,radius=16,height=5,spin=24,response=6,
    loopRoute=false,lead=.08,director=false,shotSeconds=6,holdShot=false,reverseShots=false,autoFrame=true,
    seconds=10,rate=1,ease=2,avoid=true,grid=false,center=false,margins=false}
defaults.lensShade=4;defaults.visionLook=1
defaults.vignette=false;defaults.ultraVision=false;defaults.dof=false
defaults.adaptive=true;defaults.autoFocus=true;defaults.focusDistance=18
defaults.vignettePower=.35;defaults.vignetteRadius=.9;defaults.vignetteSoft=.95
defaults.visionPower=.55;defaults.dofPower=.3
V.defaults=defaults
V.settings=clone(defaults)
V.slot=1
V.count=0
S.bag=false
S.profile="Libre"
S.drone=false
V.path="Arion_profiles_v9.json"
V.http=game:GetService("HttpService")
local ranges={}
local function control(page,key,title,order,fn)
    local b=row(pages[page],key,title,order)
    V.buttons[key]=b
    tap(b,fn)
    return b
end
local function slider(page,key,title,order,lo,hi,scale)
    local function value(v) return math.floor((lo+(hi-lo)*v)*scale+.5)/scale end
    ranges[key]={lo,hi}
    makeSlider(pages[page],key,order,(defaults[key]-lo)/(hi-lo),
        function(v) return title.."   "..tostring(value(v)) end,
        function(v) V.settings[key]=value(v) end)
end
local labels={}
local function switch(page,key,title,order)
    labels[key]=title
    control(page,key,title,order,function()
        V.settings[key]=not V.settings[key]
        if page=="SHADE" then V.sync() end
        refreshUI()
    end)
end
local function cycle(key,title,values,order)
    labels[key]={title,values}
    control("DRONE",key,title,order,function()
        V.settings[key]=V.settings[key]%#values+1
        refreshUI()
    end)
end
local home=pages.HOME
local info=section(home,"PERFILES",1)
local nameBox=make("TextBox",home,{Name="ProfileName",PlaceholderText="Nombre del perfil",Text="",
    ClearTextOnFocus=false,Size=dim(1,-5,0,38),BackgroundColor3=C.surface,TextColor3=C.text,
    TextSize=14,LayoutOrder=41,ZIndex=52})
rounded(nameBox,8)
local function capture()
    local data={locked=S.locked,drone=S.drone,settings=clone(V.settings),values={},smooth=S.smooth,hud=S.otherHUD,bag=S.bag,
        zoom=S.zoom,zoomValue=S.zoomValue,fov=S.fovOverlayOpen,quick=S.quickEnabled,aim=S.aim}
    for _,item in ipairs(sliders) do data.values[item.name]=item.value end
    return data
end
local function apply(name,data,live)
    if not Camera.start() then return end
    if not live then
        V.cancelMotion()
        V.clean=nil
        S.watch=nil;S.locked=false;S.mode=1;S.screen=nil
    end
    S.profile=name
    if data then
        local old=V.settings
        V.settings=clone(data.settings)
        for _,k in ipairs({"lateCamera","liveKeys","liveSize","liveY","reduceMotion","rainbow"}) do V.settings[k]=old[k] end
        for _,item in ipairs(sliders) do if item.name~="liveSize" and item.name~="liveY" then item.set(data.values[item.name],not ranges[item.name]) end end
        S.drone=data.drone;S.smooth=data.smooth;S.zoom=data.zoom;setZoom(data.zoomValue)
        S.aim=data.aim
        if not live then
            S.quickEnabled=data.quick;S.fovOverlayOpen=data.fov
            hideGameHUD(data.hud);V.inventory(data.bag)
            S.locked=data.locked and torso(S.target)~=nil
        elseif not V.play and not V.vehicle and not S.watch then
            S.locked=data.locked and torso(S.target)~=nil
        end
        S.panelOpen=false
    else
        local pro=name=="Cámara Pro"
        S.drone=not pro
        S.smooth=true;smoothSlider.set(pro and 1 or .8,true)
        S.zoom=false;setZoom(.5)
        fovSlider.set((120-70)/90,true)
        S.fovOverlayOpen=true;S.quickEnabled=false
        V.settings.opacity=.85
        for _,item in ipairs(sliders) do
            if item.name=="opacity" then item.set(.7,false) end
        end
        hideGameHUD(true);V.inventory(true)
        S.panelOpen=not pro
        if not pro then S.tab="DRONE";V.settings.view=1;V.settings.avoid=true;pages.DRONE.CanvasPosition=Vector2.zero end
    end
    V.sync();refreshUI()
end
-- V9 / Controles de toma. Los atajos no abren el panel ni cambian la visibilidad.
switch("MOVE","manualAvoid","Evitar obstáculos en libre",56)
switch("UI","lateCamera","Compatibilidad · cámara tardía",31)
switch("UI","liveKeys","Atajos de toma",32)
switch("UI","reduceMotion","Reducir movimiento",33)
switch("UI","rainbow","RGB · aro AR",34)
slider("UI","liveY","Altura de atajos",37,0,1,100)
slider("UI","liveSize","Escala rápida",35,1,1.3,100)
switch("CINE","wide","Gran angular",75)
switch("CINE","dolly","Dolly zoom · Lock",76)
switch("CINE","breath","Respiración de lente",77)
switch("CINE","dynamic","FOV dinámico",78)
control("CINE","clearLens","↺ Restablecer óptica",79,function()
    for _,key in ipairs({"wide","dolly","breath","dynamic","vignette","dof"}) do
        V.settings[key]=false
    end
    V.dolly=nil
    setZoom(.5)
    fovSlider.set((120-70)/90,true)
    V.sync()
    refreshUI()
end)
function V.lensFov(fov,dt)
    local cfg=V.settings
    dt=math.clamp(dt,0,.1)
    local pose=Camera.pose
    local pos=pose and pose.CFrame.Position or S.pos
    local speed=0
    if pos and V.lastEye and dt>0 then speed=math.min(60,(pos-V.lastEye).Magnitude/dt) end
    V.lastEye=pos
    if cfg.wide then fov=math.min(116,fov*1.24) end
    local subject=S.locked and S.target or S.watch
    local aim=subject and targetPosition(subject)
    if cfg.dolly and aim and pos then
        local distance=math.max(.5,(aim-pos).Magnitude)
        if not V.dolly or V.dolly.subject~=subject then
            V.dolly={subject=subject,distance=distance}
        end
        fov=math.deg(2*math.atan(math.tan(math.rad(fov*.5))*V.dolly.distance/distance))
    else V.dolly=nil end
    if cfg.dynamic then fov=fov+speed*.12 end
    if cfg.breath then fov=fov+.32*math.sin(os.clock()*1.8) end
    fov=math.clamp(fov,5,120)
    V.fovOut=(V.fovOut or fov)+(fov-(V.fovOut or fov))*(1-math.exp(-12*dt))
    return V.fovOut
end
function V.quickUse(i)
    if not S.active then return end
    if i<=4 then
        local p=V.profiles[i]
        if p then apply(p.name,p.data,true) end
    elseif i==5 then
        local start=table.find(roster,S.target) or 0
        for j=1,#roster do
            local candidate=roster[(start+j-1)%#roster+1]
            if torso(candidate) then
                V.cancelMotion()
                S.watch=nil
                S.target=candidate
                S.locked=true
                pick.Text="Objetivo: @"..candidate.Name
                break
            end
        end
    else
        S.locked=false
        S.watch=nil
        V.cancelMotion()
    end
    refreshUI()
end
do
    local buttons={}
    local keymap={One=1,Two=2,Three=3,Four=4,L=5,K=6}
    local ring=launcher:FindFirstChildOfClass("UIStroke")
    local timer=0
    local lastColor=false
    add(Run.Heartbeat,function(dt)
        timer=timer+dt
        if timer<.066 then return end
        timer=0
        if S.mode==1 and S.panelOpen and V.settings.rainbow and not V.settings.reduceMotion and V.quality~=0 and Color3.fromHSV then
            ring.Color=Color3.fromHSV(os.clock()%5/5,.58,1)
            lastColor=true
        elseif lastColor then ring.Color=C.accent;lastColor=false end
    end)
    function V.liveLayout()
        local clean=S.mode==3
        local size=rootSize(root)
        local span=math.clamp(math.floor((size.X-12)/6),46,math.floor(V.settings.liveSize*50))
        local y=size.X<6*span+156 and 80 or 8
        y=y+math.floor(math.max(0,size.Y-y-span-140)*V.settings.liveY)
        for i,b in ipairs(buttons) do
            b.Visible=S.active and V.settings.liveKeys and not S.panelOpen
            b.Size=px(span-2,span-2)
            b.Position=dim(.5,(i-4)*span,0,y)
            b.Active=b.Visible
            b.BackgroundColor3=(i==5 and S.locked or i<=4 and V.profiles[i] and V.profiles[i].name==S.profile) and C.on or C.bg
            fadeTree(b,clean and 0 or V.profiles[i]==nil and i<=4 and .35 or S.quickOpacity)
        end
    end
    for i,title in ipairs({"P1","P2","P3","P4","◎","×"}) do
        local idx=i
        local b=button(root,"Live"..i,title,px(46,46),px(0,0),36,C.bg)
        b:FindFirstChildOfClass("UICorner").CornerRadius=UDim.new(1,0)
        b.TextSize=i>4 and 22 or 14
        buttons[i]=b
        local gesture
        add(UIS.WindowFocusReleased,function() gesture=nil end)
        add(b.InputBegan,function(input)
            if input.UserInputType==Input.Touch and (not gesture or gesture.done) then
                gesture={id=input,at=vec(input),time=os.clock()}
            end
        end)
        add(UIS.InputChanged,function(input)
            if gesture and not gesture.done and gesture.id==input and (vec(input)-gesture.at).Magnitude>10 then gesture.cancel=true end
        end)
        add(UIS.InputEnded,function(input)
            if gesture and gesture.id==input then
                local current=gesture
                current.cancel=current.cancel or input.UserInputState==Enum.UserInputState.Cancel
                current.done=true
            end
        end)
        add(b.Activated,safe(function(input)
            if input and input.UserInputType==Input.Touch and gesture then
                if gesture.id~=input or gesture.cancel or (vec(input)-gesture.at).Magnitude>10 then return end
                if os.clock()-gesture.time>.55 then
                    if idx==5 then V.act(function() V.quickUse(6) end,"Release") end
                    return
                end
            end
            V.pulse(b)
            V.act(function() V.quickUse(idx) end,b.Name)
        end))
    end
    add(UIS.InputBegan,function(input,processed)
        if processed or not S.active or not V.settings.liveKeys or UIS:GetFocusedTextBox() then return end
        local idx=input.KeyCode and keymap[input.KeyCode.Name]
        if idx then V.act(function() V.quickUse(idx) end,"Live"..idx) end
    end)
end
control("HOME","Pro","Cámara Pro",2,function() apply("Cámara Pro") end)
control("HOME","Drone","Dron urbano",3,function() apply("Dron urbano") end)
control("HOME","Bag","Inventario",4,function() V.inventory(not S.bag);refreshUI() end)
control("HOME","Clean","Toma limpia",5,function()
    V.clean={hud=S.otherHUD,bag=S.bag,mode=S.mode,screen=S.screen}
    S.screen=nil
    hideGameHUD(true);V.inventory(true);setMode(3)
end)
function V.recover()
    if V.clean then
        local a=V.clean;V.clean=nil;S.screen=a.screen
        hideGameHUD(a.hud);V.inventory(a.bag)
    end
    S.mode=1;S.panelOpen=true;refreshUI()
end
local slot=control("HOME","Slot","Mis perfiles",40,function()
    V.slot=V.slot%math.max(1,#V.profiles)+1;V.confirm=nil;nameBox.Text="";refreshUI()
end)
V.skip[slot]=true
local function validName(n)
    return type(n)=="string" and #n<=32 and n:find("%S") and not n:find("%c") and n~="Cámara Pro" and n~="Dron urbano"
end
local function edit(op)
    local idx=V.slot
    local p=V.profiles[idx]
    local n=nameBox.Text:match("^%s*(.-)%s*$")
    if op~="new" and not p then notice("Primero guarda un perfil");return end
    if op=="load" then apply(p.name,p.data);return end
    if op=="delete" then
        if V.confirm~=p then V.confirm=p;refreshUI();notice("Toca Eliminar otra vez para confirmar");return end
        table.remove(V.profiles,idx);V.slot=1
        if S.profile==p.name then S.profile="Libre" end
    else
        if op=="update" then n=p.name end
        if not validName(n) then notice("Escribe un nombre de 1 a 32 bytes");return end
        for j,old in ipairs(V.profiles) do
            if old.name==n and (idx~=j or op=="new" or op=="copy") then notice("Nombre en uso");return end
        end
        if op=="new" or op=="copy" then idx=#V.profiles+1 end
        if idx>32 then notice("Máximo 32 perfiles");return end
        V.profiles[idx]={name=n,data=(op=="copy" or op=="rename") and V.deep(p.data) or capture()}
        if op=="new" or op=="update" or (op=="rename" and S.profile==p.name) then S.profile=n end
        V.slot=idx
    end
    V.confirm=nil;nameBox.Text="";V.persist();refreshUI()
end
for j,entry in ipairs({{"load","Aplicar selección"},{"new","Guardar nuevo"},{"update","Actualizar con ajustes actuales"},{"rename","Renombrar"},{"copy","Duplicar con otro nombre"},{"delete","Eliminar perfil"}}) do
    local op=entry[1]
    control("HOME",op,entry[2],41+j,function() edit(op) end)
end
local storage=section(home,"Solo sesión",39)
control("UI","BagUI","Inventario",21,function() V.inventory(not S.bag);refreshUI() end)
control("UI","Scope","Todas las interfaces",22,function()
    local screens={}
    for _,e in ipairs(pg:GetChildren()) do
        if e~=gui and e:IsA("ScreenGui") then table.insert(screens,e) end
    end
    S.screen=screens[(table.find(screens,S.screen) or 0)+1]
    if S.otherHUD then hideGameHUD(true) end
    refreshUI()
end)
slider("UI","opacity","Opacidad del menú",24,.5,1,100)
control("UI","Float","FOV flotante",28,function() S.fovOverlayOpen=not S.fovOverlayOpen end)
control("UI","Redo","REHACER",91,function() V.travel(true) end)
local back=button(menu,"Back","↶",px(36,30),dim(1,-87,1,-43),56)
local nextB=button(menu,"Next","↷",px(36,30),dim(1,-46,1,-43),56)
tap(back,undoStep);tap(nextB,function() V.travel(true) end)
for _,obj in ipairs({back,nextB,undoPanel,V.buttons.Redo,close,mini,recover}) do V.skip[obj]=true end
local master=button(menu,"MasterReset","RESET",dim(.23,-3,0,38),dim(0,8,1,-43),56,C.off)
local restore=button(menu,"RestoreReset","UNDO",dim(.23,-3,0,38),dim(.23,8,1,-43),56)
master.TextSize=11;restore.TextSize=11
tap(master,resetAll);tap(restore,V.restoreReset)
-- Mensajes en la cabecera, con espacio para los cuatro botones de pie.
status.Position=px(12,24);status.Size=dim(1,-100,0,18)
status.TextWrapped=false
header.Size=dim(1,-92,0,20)
back.Size=dim(.23,-3,0,38);back.Position=dim(.54 ,-5,1,-43)
nextB.Size=dim(.23,-3,0,38);nextB.Position=dim(.77 ,-5,1,-43)
back.Text="Deshacer";nextB.Text="Rehacer"
back.TextSize=11;nextB.TextSize=11
for i,group in ipairs({"people","blocks"}) do
    local key=group
    local order=i*10
    control("SHADE",key,key=="people" and "Personaje" or "Bloques",order,function()
        V.settings[key]=not V.settings[key]
        V.sync();refreshUI()
    end)
    control("SHADE",key.."Finish","Vidrio",order+1,function()
        local option=key.."Finish"
        V.settings[option]=V.settings[option]%#V.finishes+1
        V.sync();refreshUI()
    end)
    local powerKey=key.."Power"
    ranges[powerKey]={0,1}
    makeSlider(pages.SHADE,powerKey,order+2,1,
        function(v) return string.format("Intensidad   %d%%",math.floor(v*100+.5)) end,
        function(v) V.settings[powerKey]=v end)
end
do
    local function preset(key,title,values,order)
        labels[key]={title,values}
        control("SHADE",key,title,order,function()
            V.settings[key]=V.settings[key]%#values+1
            refreshUI()
        end)
    end
    section(pages.SHADE,"ÓPTICA · CÁMARA ACTIVA",30)
    switch("SHADE","vignette","Viñeta",31)
    preset("lensShade","Estilo",{"Soft","Esquinas","Cinema","Adaptable","Foco","Dinámica"},32)
    slider("SHADE","vignettePower","Intensidad",33,0,1,100)
    slider("SHADE","vignetteRadius","Radio",35,.45,1,100)
    slider("SHADE","vignetteSoft","Suavidad",37,0,1,100)
    switch("SHADE","dof","Profundidad de campo",40)
    switch("SHADE","autoFocus","Enfocar objetivo",41)
    slider("SHADE","focusDistance","Foco manual",42,1,200,1)
    slider("SHADE","dofPower","Desenfoque",44,0,1,100)
    switch("SHADE","ultraVision","Ultra Vision",47)
    preset("visionLook","Acabado",{"Natural","Cinema","Ultra","Anime"},48)
    slider("SHADE","visionPower","Definición",49,0,1,100)
    switch("SHADE","adaptive","Calidad adaptativa",52)
    V.statsLabel=section(pages.SHADE,"Rendimiento",53)
end
for j,mode in ipairs({"auto","manual"}) do
    local m=mode
    control("DRONE",m,j==1 and "Tocar vehículo" or "Elegir pieza manualmente",j,function()
        if Camera.start() then V.picking=m;openPanel(false) end
    end)
end
control("DRONE","release","Soltar objetivo",3,function() V.vehicle=nil;V.picking=nil;V.play=nil;V.last=nil;V.chassis=nil;V.connected=nil end)
cycle("view","Plano",{"Trasero","Paralelo","Frontal","Órbita"},4)
cycle("frame","Sujeto",{"Izquierda","Centro","Derecha"},5)
switch("DRONE","avoid","Evitar obstáculos",6)
slider("DRONE","radius","Radio",8,3,90,10)
slider("DRONE","height","Altura",10,1,45,10)
slider("DRONE","spin","Órbita °/s",12,-120,120,1)
slider("DRONE","response","Respuesta",14,1,18,10)
section(pages.DRONE,"RUTA",16)
control("DRONE","trackPlayer","Seguir jugador elegido",0,function()
    local char=S.target and S.target.Character
    local part=char and (char:FindFirstChild("HumanoidRootPart") or char:FindFirstChild("Torso"))
    if not V.valid(part) then notice("Elige un jugador disponible en Lock");return end
    if Camera.start() then V.track(part);openPanel(false) end
end)
switch("DRONE","autoFrame","Encuadre estable",7)
slider("DRONE","lead","Anticipación (s)",28,0,.35,100)
switch("DRONE","loopRoute","Bucle al iniciar",27)
section(pages.DRONE,"DIRECTOR",30)
switch("DRONE","director","Director automático",31)
switch("DRONE","holdShot","Mantener plano",32)
switch("DRONE","reverseShots","Orden inverso",33)
slider("DRONE","shotSeconds","Segundos por plano",34,2,30,1)
control("DRONE","editPoint","Reemplazar último punto",36,function()
    if not V.play and #V.route>0 and S.active and Camera.pose then V.route[#V.route]=Camera.pose.CFrame end
end)
local function current()
    if Camera.start() then return Camera.pose.CFrame end
end
control("DRONE","key","Añadir punto",17,function()
    local cf=current();if cf and not V.play then table.insert(V.route,cf) end
end)
control("DRONE","pop","Quitar último punto",18,function() if not V.play then table.remove(V.route) end end)
control("DRONE","play","Reproducir",19,function()
    if #V.route<2 then notice("Se necesitan dos puntos");return end
    if Camera.start() then
        V.cancelMotion();S.watch=nil;S.locked=false
        V.play={time=0,paused=false}
        openPanel(false)
    end
end)
control("DRONE","pause","Pausa",20,function() if V.play then V.play.paused=not V.play.paused end end)
control("DRONE","stop","Detener",21,function() V.play=nil end)
slider("DRONE","seconds","Duración (s)",22,1,120,1)
slider("DRONE","rate","Velocidad ×",24,.25,4,100)
cycle("ease","Curva",{"Uniforme","Suave","Coseno"},26)
for j=1,3 do
    local i=j
    control("CINE","save"..i,"Guardar marca "..i,60+2*i,function() V.marks[i]=current() end)
    control("CINE","go"..i,"Ir a marca "..i,61+2*i,function()
        local cf=V.marks[i]
        if cf and Camera.start() then
            V.play=nil;V.vehicle=nil;S.watch=nil;S.locked=false
            Camera.pose.CFrame=cf;S.pos=cf.Position;S.pitch,S.yaw=cf:ToOrientation()
        end
    end)
end
switch("CINE","grid","Tercios",50)
switch("CINE","center","Centro",51)
switch("CINE","margins","Márgenes seguros",52)
control("CINE","level","Nivelar horizonte",53,function() S.pitch=0 end)
local function line(k,x,y,w,h,dx,dy)
    local bar=make("Frame",root,{Name=k,Position=dim(x,0,y,0),Size=dim(w,dx,h,dy),
        BackgroundColor3=C.text,BackgroundTransparency=.45,BorderSizePixel=0,ZIndex=3})
    bar.AnchorPoint=Vector2.new(.5,.5)
    V.guides[bar]=k
end
for _,x in ipairs({1/3,2/3}) do line("grid",x,.5,0,1,1,0);line("grid",.5,x,1,0,0,1) end
for _,x in ipairs({.06,.94}) do line("margins",x,.5,0,.88,1,0);line("margins",.5,x,.88,0,0,1) end
line("center",.5,.5,0,0,15,1);line("center",.5,.5,0,0,1,15)
local function validate(data,template,parent)
    assert(type(data)=="table")
    for k,v in pairs(data) do
        assert(type(v)==type(template[k]))
        if type(v)=="table" then validate(v,template[k],k)
        elseif type(v)=="number" then
            local r=parent=='values' and {0,1} or ranges[k] or ({view={1,4},aim={1,3},frame={1,3},ease={1,3},peopleFinish={1,3},blocksFinish={1,3},lensShade={1,6},visionLook={1,4}})[k] or {0,1}
            assert(v>=r[1] and v<=r[2] and (r[1]~=1 or ranges[k] or v%1==0))
        end
    end
    for k in pairs(template) do assert(data[k]~=nil) end
end
if type(readfile)=="function" and type(writefile)=="function" and type(isfile)=="function" then
    V.disk=pcall(function()
        local path=isfile(V.path) and V.path or "Arion_profiles_v8.json"
        if not isfile(path) then return end
        local raw=readfile(path)
        assert(#raw<200000)
        local doc=V.http:JSONDecode(raw)
        assert((doc.version==1 or doc.version==2) and type(doc.profiles)=="table" and #doc.profiles<=32)
        for k in pairs(doc) do assert(k=="version" or k=="profiles") end
        local count=0
        for k in pairs(doc.profiles) do
            assert(type(k)=="number" and k%1==0 and k>0 and k<=32)
            count=count+1
        end
        for k=1,count do assert(doc.profiles[k]~=nil) end
        local seen={}
        local template=capture()
        local function migrate(data,base)
            for k,v in pairs(base) do
                if data[k]==nil then data[k]=V.deep(v)
                elseif type(v)=="table" then migrate(data[k],v) end
            end
        end
        for k,p in ipairs(doc.profiles) do
            local ok=pcall(function()
            assert(type(k)=="number" and k>=1 and k<=#doc.profiles and validName(p.name) and not seen[p.name])
            for field in pairs(p) do assert(field=="name" or field=="data") end

            local material=p.data.settings
            if material.gloss~=nil then
                local finish=material.oil and 2 or material.candy and 3 or 1
                local strength=material.strength
                material.people=material.gloss and material.people
                material.blocks=material.gloss and (material.blocks or material.floor)
                material.peopleFinish=finish;material.blocksFinish=finish
                material.peoplePower=strength;material.blocksPower=strength
                material.gloss=nil;material.oil=nil;material.candy=nil
                material.floor=nil;material.eco=nil;material.strength=nil
                p.data.values.strength=nil
                p.data.values.peoplePower=strength;p.data.values.blocksPower=strength
            end
            if doc.version==1 then migrate(p.data,template) end
            validate(p.data,template)
            end)
            if ok then
                seen[p.name]=true
                table.insert(V.profiles,p)
            else
                V.invalidProfiles=true
                print("[Arion] Perfil omitido en posición "..k)
            end
        end
        if V.invalidProfiles and path==V.path then error("Se protege el archivo dañado") end
    end)
end
function V.draw()
    V.liveLayout()
    local s=V.settings
    info.Text=string.format("%s · %d° · %d%%",S.profile,S.baseFov,S.smooth and math.floor((30-S.smoothStrength)/28*100+.5) or 0)
    storage.Text=V.disk and "Mis perfiles · local" or "Mis perfiles · solo sesión"
    local p=V.profiles[V.slot]
    V.buttons.delete.Text=p and V.confirm==p and "Confirmar eliminación" or "Eliminar perfil"
    slot.Text=p and (V.slot.."/"..#V.profiles.."   "..p.name.."   ›") or "Sin perfiles guardados"
    for k,title in pairs(labels) do
        local b=V.buttons[k]
        b.Text=type(title)=="table" and (title[1].." · "..title[2][s[k]]) or (title..(s[k] and " ON" or " OFF"))
        b.BackgroundColor3=s[k]==true and C.on or C.button
    end
    V.drawMaterialCounts()
    for _,key in ipairs({"people","blocks"}) do
        V.buttons[key.."Finish"].Text="Acabado · "..V.finishes[s[key.."Finish"]].name
    end
    V.buttons.key.Text="Añadir punto  ·  "..#V.route
    V.buttons.pause.Text=V.play and V.play.paused and "Continuar" or "Pausa"
    V.buttons.release.Text=V.vehicle and ("Soltar · "..V.vehicle.Name) or "Sin objetivo"
    V.buttons.Float.Text=S.fovOverlayOpen and "FOV flotante ON" or "FOV flotante OFF"
    V.buttons.Bag.Text=S.bag and "Inventario oculto" or "Inventario visible"
    V.buttons.Scope.Text=S.screen and ("Solo "..S.screen.Name) or "Todas las interfaces"
    V.buttons.BagUI.Text=V.buttons.Bag.Text
    restore.BackgroundColor3=V.backup and C.on or C.elevated
    restore.TextTransparency=V.backup and 0 or .6
    back.TextTransparency=#V.past>0 and 0 or .65
    nextB.TextTransparency=#V.future>0 and 0 or .65
    V.buttons.Redo.Text=#V.future>0 and "REHACER" or "Sin cambios para rehacer"
    for bar,key in pairs(V.guides) do bar.Visible=s[key] and S.mode~=3 end
    menu.BackgroundTransparency=1-s.opacity
    launcher.BackgroundColor3=S.active and C.on or C.bg
end
end

local function startDrag(handle,target,callback)
    handle.Active=true
    add(handle.InputBegan,function(i)
        if pointer.drag or pointer.slider then return end
        if i.UserInputType~=Input.Touch and i.UserInputType~=Input.MouseButton1 then return end
        V.begin("drag")
        pointer.drag={input=i,mouse=i.UserInputType==Input.MouseButton1,
            start=vec(i),origin=findPos(root,target),target=target,
            onTap=callback,moved=false}
    end)
end
local function updatePad(point)
    local origin=pad.AbsolutePosition+pad.AbsoluteSize/2
    local d=(point-origin)/40
    S.axis=d.Magnitude>1 and d.Unit or d
    stick.Position=dim(.5,S.axis.X*34,.5,S.axis.Y*34)
end
local function updateZoomPoint(point)
    local v=(point.X-cineZoomRail.AbsolutePosition.X)/math.max(1,cineZoomRail.AbsoluteSize.X)
    setZoom(v)
end

local function holdVertical(obj,name)
    add(obj.InputBegan,function(i)
        if i.UserInputType==Input.Touch or i.UserInputType==Input.MouseButton1 then
            if touchVertical[name] then return end
            S[name]=true
            touchVertical[name]=i
        end
    end)
    add(obj.InputEnded,function(i)
        if i==touchVertical[name] then
            S[name]=false;touchVertical[name]=nil
        end
    end)
end
holdVertical(up,"rise")
holdVertical(down,"fall")

local function cinePress(obj,name)
    add(obj.InputBegan,function(i)
        if i.UserInputType==Input.Touch or i.UserInputType==Input.MouseButton1 then
            if S.active and S.zoom and not holdCine[name] then
                S.cineHeld[name]=true
                holdCine[name]=i
            end
        end
    end)
    add(obj.InputEnded,function(i)
        if i==holdCine[name] then
            S.cineHeld[name]=nil;holdCine[name]=nil
        end
    end)
end
for _,entry in ipairs({{cineUp,"up"},{cineDown,"down"},
    {cineLeft,"left"},{cineRight,"right"},
    {cineForward,"forward"},{cineBack,"back"}}) do
    cinePress(entry[1],entry[2])
end
local function beginStick(i)
    if i.UserInputType==Input.Touch and not pointer.stick and S.active then
        pointer.stick=i;updatePad(vec(i))
    end
end
add(pad.InputBegan,beginStick)
add(stick.InputBegan,beginStick)
add(look.InputBegan,function(i)
    if UIS:GetFocusedTextBox() then return end
    if V.picking and (i.UserInputType==Input.Touch or i.UserInputType==Input.MouseButton1) then
        V.act(function() V.pick(i) end,"Pick")
        return
    end
    if i.UserInputType==Input.Touch and not pointer.look and not pointer.drag
        and not pointer.slider and S.active then
        pointer.look=i;pointer.lookAt=vec(i)
    end
end)
-- El deslizador externo y el interno usan el MISMO fovSlider.
local function beginFloatingFov(i)
    if pointer.slider or pointer.drag or pointer.zoom then return end
    if i.UserInputType~=Input.Touch and i.UserInputType~=Input.MouseButton1 then return end
    V.begin("slider")
    pointer.slider={input=i,mouse=i.UserInputType==Input.MouseButton1,
        update=function(point)
            local v=(point.X-fovRail.AbsolutePosition.X)/math.max(1,fovRail.AbsoluteSize.X)
            fovSlider.set(v,true)
        end}
    pointer.slider.update(vec(i))
end
for _,target in ipairs({fovTouch,fovRail,fovKnob}) do
    add(target.InputBegan,beginFloatingFov)
end
add(cineZoomRail.InputBegan,function(i)
    if i.UserInputType==Input.Touch or i.UserInputType==Input.MouseButton1 then
        V.begin("zoom")
        pointer.zoom={input=i,mouse=i.UserInputType==Input.MouseButton1}
        updateZoomPoint(vec(i))
    end
end)
add(cineZoomKnob.InputBegan,function(i)
    if i.UserInputType==Input.Touch or i.UserInputType==Input.MouseButton1 then
        V.begin("zoom")
        pointer.zoom={input=i,mouse=i.UserInputType==Input.MouseButton1}
        updateZoomPoint(vec(i))
    end
end)
local function inside(obj,p)
    local a,b=obj.AbsolutePosition,obj.AbsoluteSize
    return p.X>=a.X and p.X<=a.X+b.X and p.Y>=a.Y and p.Y<=a.Y+b.Y
end
-- Las listas usan el desplazamiento NATIVO de ScrollingFrame.
-- Solo la franja lateral captura gestos, sin interferir con los botones.
local function beginPageScroll(i,jump)
    if not menu.Visible or pointer.pageScroll or pointer.drag or pointer.slider then return end
    if i.UserInputType~=Input.Touch and i.UserInputType~=Input.MouseButton1 then return end
    local page=activeScrollPage()
    if not page or scrollLimit(page)<=0 then return end
    local point=vec(i)
    if jump then
        local travel=math.max(1,pageScrollTrack.AbsoluteSize.Y-pageScrollThumb.AbsoluteSize.Y)
        local offset=point.Y-pageScrollTrack.AbsolutePosition.Y-pageScrollThumb.AbsoluteSize.Y*.5
        setPageScroll(offset/math.max(1,travel)*scrollLimit(page))
    end
    pointer.pageScroll={input=i,mouse=i.UserInputType==Input.MouseButton1,
        startY=point.Y,fromY=page.CanvasPosition.Y,tab=S.tab}
end
add(pageScrollTrack.InputBegan,function(i) beginPageScroll(i,true) end)
add(pageScrollThumb.InputBegan,function(i) beginPageScroll(i,false) end)
tap(pageScrollUp,function() setPageScroll(activeScrollPage().CanvasPosition.Y-132) end)
tap(pageScrollDown,function() setPageScroll(activeScrollPage().CanvasPosition.Y+132) end)
for _,page in pairs(pages) do
    local list=page:FindFirstChildOfClass("UIListLayout")
    if list then
        add(list:GetPropertyChangedSignal("AbsoluteContentSize"),function()
            resizeCanvas(page,6)
        end)
    end
    add(page:GetPropertyChangedSignal("CanvasPosition"),updatePageScroll)
    add(page:GetPropertyChangedSignal("AbsoluteSize"),function() resizeCanvas(page,6) end)
end
local rosterLayout=playerList:FindFirstChildOfClass("UIListLayout")
if rosterLayout then
    add(rosterLayout:GetPropertyChangedSignal("AbsoluteContentSize"),function()
        resizeCanvas(playerList,3)
    end)
end
add(UIS.InputChanged,function(i)
    local point=vec(i)
    local dragPage=pointer.pageScroll
    if dragPage and dragPage.tab==S.tab and
        (dragPage.input==i or (dragPage.mouse and i.UserInputType==Input.MouseMovement)) then
        local travel=math.max(1,pageScrollTrack.AbsoluteSize.Y-pageScrollThumb.AbsoluteSize.Y)
        setPageScroll(dragPage.fromY+(point.Y-dragPage.startY)*scrollLimit(activeScrollPage())/travel)
        return
    end
    local d=pointer.drag
    if d and (d.input==i or (d.mouse and i.UserInputType==Input.MouseMovement)) then
        local delta=point-d.start
        if delta.Magnitude>7 then d.moved=true end
        if d.moved then clampPosition(root,d.target,d.origin+delta) end
        return
    end
    local s=pointer.slider
    if s and (s.input==i or (s.mouse and i.UserInputType==Input.MouseMovement)) then
        s.update(point);return
    end
    local z=pointer.zoom
    if z and (z.input==i or (z.mouse and i.UserInputType==Input.MouseMovement)) then
        updateZoomPoint(point);return
    end
    if pointer.stick==i then updatePad(point);return end
    if pointer.look==i and S.active then
        local delta=point-pointer.lookAt
        pointer.lookAt=point
        if delta.Magnitude>.5 then V.interrupt() end
        S.yaw=S.yaw-delta.X*S.sensitivity
        S.pitch=math.clamp(S.pitch-delta.Y*S.sensitivity,-1.54,1.54)
    elseif pointer.mouseLook and S.active and i.UserInputType==Input.MouseMovement then
        if i.Delta.Magnitude>.5 then V.interrupt() end
        S.yaw=S.yaw-i.Delta.X*S.sensitivity
        S.pitch=math.clamp(S.pitch-i.Delta.Y*S.sensitivity,-1.54,1.54)
    end
end)
add(UIS.InputEnded,function(i)
    local d=pointer.drag
    if d and (d.input==i or (d.mouse and i.UserInputType==Input.MouseButton1)) then
        pointer.drag=nil
        V.finish()
        if not d.moved and d.onTap then safe(d.onTap)() end
    end
    local s=pointer.slider
    if s and (s.input==i or (s.mouse and i.UserInputType==Input.MouseButton1)) then
        if s.finish then s.finish() end
        V.finish()
        pointer.slider=nil
    end
    if pointer.pageScroll and
        (pointer.pageScroll.input==i or
            (pointer.pageScroll.mouse and i.UserInputType==Input.MouseButton1)) then
        pointer.pageScroll=nil
    end
    local z=pointer.zoom
    if z and (z.input==i or (z.mouse and i.UserInputType==Input.MouseButton1)) then
        pointer.zoom=nil;V.finish()
    end
    if pointer.stick==i then
        pointer.stick=nil;S.axis=Vector2.zero;stick.Position=UDim2.fromScale(.5,.5)
    end
    if pointer.look==i then pointer.look=nil;pointer.lookAt=nil end
    for _,name in ipairs({"rise","fall"}) do
        if i==touchVertical[name] or (i.UserInputType==Input.MouseButton1 and touchVertical[name] and touchVertical[name].UserInputType==Input.MouseButton1) then
            S[name]=false;touchVertical[name]=nil
        end
    end
    for name,heldInput in pairs(holdCine) do
        if i==heldInput or (i.UserInputType==Input.MouseButton1 and heldInput.UserInputType==Input.MouseButton1) then
            S.cineHeld[name]=nil;holdCine[name]=nil
        end
    end
    if i.UserInputType==Input.MouseButton2 then pointer.mouseLook=false end
    if i.UserInputType==Input.Keyboard then S.held[i.KeyCode.Name]=nil end
end)
add(UIS.InputBegan,function(i,processed)
    if i.KeyCode==Keys.F8 and not UIS:GetFocusedTextBox() then
        V.act(function() if S.mode==3 then V.recover() else setMode(3) end end,"F8")
        return
    end
    if not S.active or UIS:GetFocusedTextBox() then return end
    if not processed and i.UserInputType==Input.MouseButton2 then pointer.mouseLook=true end
    if i.UserInputType==Input.Keyboard and not processed then
        local keyName=i.KeyCode.Name
        if keyName=="W" or keyName=="A" or keyName=="S" or keyName=="D"
            or keyName=="Q" or keyName=="E" then S.held[keyName]=true end
    end
end)
add(UIS.WindowFocusReleased,function()
    V.finish();pointer.drag=nil
    resetInputs()
    touchVertical.rise=nil;touchVertical.fall=nil;holdCine={}
end)
add(root:GetPropertyChangedSignal("AbsoluteSize"),function()
    V.finish();resetInputs()
    layout();refreshUI()
end)

-- IX. ENLACES DE LA INTERFAZ Y SUS ACCESOS RAPIDOS.
startDrag(launcher,launcher,function() openPanel(not S.panelOpen) end)
startDrag(header,menu,nil)
startDrag(qHandle,quick,nil)
startDrag(cineHandle,cine,nil)
tap(mini,function() openPanel(false) end)
tap(close,function() if registry.__ArionFreecamV7Stop then registry.__ArionFreecamV7Stop() end end)
tap(menuPower,toggleCamera)
tap(qPower,toggleCamera)
tap(qCinema,toggleCinema)
tap(cinemaToggle,toggleCinema)
tap(qSmooth,function() S.smooth=not S.smooth;refreshUI() end)
tap(qFov,function() S.fovOverlayOpen=not S.fovOverlayOpen;refreshUI() end)
tap(smoothToggle,function() S.smooth=not S.smooth;refreshUI() end)
tap(qReset,resetAll)
tap(qUndo,V.restoreReset)
tap(resetPanel,resetAll)
tap(undoPanel,undoStep)
tap(qMinimize,function() S.quickFolded=not S.quickFolded;refreshUI();layout() end)
tap(cinemaShow,function() S.cinePanelOpen=not S.cinePanelOpen;refreshUI() end)
tap(cineClose,function() S.cinePanelOpen=false;refreshUI() end)
tap(cineZoomMinus,function() setZoom(S.zoomValue-.075) end)
tap(cineZoomPlus,function() setZoom(S.zoomValue+.075) end)
tap(zoomReset,function() setZoom(.5);refreshUI() end)
for key,tabButton in pairs(tabItems) do
    local selected=key
    tap(tabButton,function() S.tab=selected;refreshUI() end)
end
tap(lightReset,function()
    S.light=0;S.darkness=0
    brightnessSlider.set(.5,false)
    darknessSlider.set(0,false)
    restoreLighting()
    refreshUI();notice("Iluminacion original restaurada")
end)
tap(modeButton,function() setMode(S.mode%3+1) end)
tap(hudButton,function() hideGameHUD(not S.otherHUD) end)
tap(quickButton,function()
    S.quickEnabled=not S.quickEnabled
    if not S.quickEnabled then S.fovOverlayOpen=false end
    refreshUI()
end)
tap(pick,function()
    picker.Visible=not picker.Visible
    resizeCanvas(pages.PLAYERS,6)
end)
tap(prevPlayer,function() watchStep(-1) end)
tap(nextPlayer,function() watchStep(1) end)
tap(watchPlayer,function()
    if S.watch then S.watch=nil;refreshUI() else watchStep(1) end
end)
tap(clearWatch,function() S.watch=nil;refreshUI() end)
tap(aimButton,function() S.aim=S.aim%3+1;refreshUI() end)
tap(lockButton,function()
    if not S.target then picker.Visible=true;notice("Selecciona un jugador");return end
    if not S.active and not Camera.start() then return end
    if not S.locked then S.watch=nil;V.cancelMotion() end
    S.locked=not S.locked
    refreshUI()
end)
tap(recover,function()
    local now=os.clock()
    if now-pointer.lastRecoverTap<.7 then
        pointer.lastRecoverTap=-10
        V.act(V.recover,"recover")
    else
        pointer.lastRecoverTap=now
    end
end)
add(search:GetPropertyChangedSignal("Text"),function() refreshRoster() end)
add(Players.PlayerAdded,function() refreshRoster() end)
add(Players.PlayerRemoving,function(p) refreshRoster(p) end)

-- X. SALIDA / REEJECUCION IDÉMPOTENTE.
local function cleanup(fromDestroy)
    if R.closed then return end
    R.closed=true
    R.restoreOnRespawn=false
    Camera.stop()
    for _,t in pairs(V.animations) do pcall(function() t:Cancel() end) end
    pcall(V.clear);pcall(V.inventory,false)
    pcall(hideGameHUD,false)
    pcall(restoreLighting)
    for _,connection in ipairs(R.connections) do pcall(function() connection:Disconnect() end) end
    R.connections={}
    if registry.__ArionFreecamV7Stop then registry.__ArionFreecamV7Stop=nil end
    if not fromDestroy and gui.Parent then gui:Destroy() end
end
registry.__ArionFreecamV7Stop=function() cleanup(false) end
add(gui.Destroying,function() cleanup(true) end)

-- XI. PUBLICACION DE LA INTERFAZ ANTES DE ENCENDER LA CAMARA.
setZoom(.5)
refreshRoster()
refreshUI()
task.defer(function()
    if not R.closed and gui.Parent then layout();refreshUI() end
end)
notice("Interfaz lista; AR abre el panel, CINE muestra control flotante")
print("[Arion v9.0.0-rc1] GUI montada en: "..tostring(gui.Parent))
