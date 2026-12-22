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

