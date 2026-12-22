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

