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
    local onlyKnob=name=="FieldOfView"
    local function beginSlide(i)
        if pointer.slider or pointer.drag then return end
        if i.UserInputType==Input.Touch or i.UserInputType==Input.MouseButton1 then
            local touch=i.UserInputType==Input.Touch
            local startPoint=vec(i)
            local initialValue=item.value
            local activated=not touch
            local cancelled=false
            V.begin("slider")
            pointer.slider={input=i,mouse=not touch,
                update=function(p)
                    if onlyKnob then
                        if math.abs(p.X-startPoint.X)<3 then return end
                        item.set(initialValue+(p.X-startPoint.X)/math.max(1,rail.AbsoluteSize.X),true)
                        return
                    end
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
                    if not onlyKnob and not activated and not cancelled then
                        item.set((startPoint.X-rail.AbsolutePosition.X)/math.max(1,rail.AbsoluteSize.X),true)
                    end
                end}
            if not touch and not onlyKnob then pointer.slider.update(startPoint) end
        end
    end
    -- En Roblox el evento del hijo (rail/knob) no siempre llega al contenedor.
    if not onlyKnob then
        add(shell.InputBegan,beginSlide)
        add(rail.InputBegan,beginSlide)
        add(fill.InputBegan,beginSlide)
    end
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
local controlOpacitySlider=makeSlider(pages.UI,"ControlOpacity",40,.68,
    function(v) return string.format("Opacidad tactil  /  %d%%",math.floor(v*100+.5)) end,
    function(v) S.controlsOpacity=v end)
local cineOpacitySlider=makeSlider(pages.UI,"CineOpacity",60,.88,
    function(v) return string.format("Opacidad panel CINE  /  %d%%",math.floor(v*100+.5)) end,
    function(v) S.cineOpacity=v end)
local guiHint=text(pages.UI,"GuiHint",
    "Arrastra AR, cabecera, MOVER y CINE. F8 o doble toque en esquina izquierda para recuperar modo invisible.",
    dim(1,-8,0,58),px(0,0),51,11)
guiHint.TextWrapped=true;guiHint.LayoutOrder=70;guiHint.TextColor3=C.muted
local recover=button(root,"RecoverUI","",px(76,76),px(0,0),65)
recover.Visible=false;recover.TextTransparency=1;recover.BackgroundTransparency=1

