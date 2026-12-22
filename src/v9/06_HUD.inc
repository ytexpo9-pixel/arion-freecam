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

