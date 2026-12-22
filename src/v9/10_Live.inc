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

