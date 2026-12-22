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
    if not actionOK then warn("[Arion v9.0.1-rc2] Accion PC no vinculada: "..tostring(actionError)) end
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

