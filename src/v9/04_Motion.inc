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

