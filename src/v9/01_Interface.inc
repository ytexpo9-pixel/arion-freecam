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

