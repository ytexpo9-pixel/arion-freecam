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
