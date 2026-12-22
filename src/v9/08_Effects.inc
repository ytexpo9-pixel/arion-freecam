-- Shading general único, local, reversible. Conserva colores/materiales/texturas.
-- Los bloques mantienen la respuesta de RC2; los avatares tienen brillo controlado.
do
V.blockReflection=.26
V.characterReflection=.135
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
    local power=s.shadingPower
    local data=V.changed[part]
    if not s.shading or power<=0 or part.Transparency>=1 or not part:IsDescendantOf(workspace) then
        V.restoreMaterial(part)
        return
    end
    if data and part.Reflectance~=data.last then return end -- el juego retomó el control
    if data and group~=data.group then V.restoreMaterial(part);data=nil end
    local base=data and data.base or part.Reflectance
    -- Mantener intacta la reflectancia del escenario cuando la intensidad es 100%.
    -- Los personajes tienen un brillo moderado, sin sustituir piel, ropa o accesorios.
    local amount=V.blockReflection
    if group=="people" then
        amount=V.characterReflection
        if part.Name=="Head" then amount=.10 end
        if part:FindFirstAncestorOfClass("Accessory") then amount=.085 end
        if part.Name=="HumanoidRootPart" then V.restoreMaterial(part);return end
    end
    local value=math.max(base,amount*power)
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
    local button=V.buttons.shading
    if button then
        button.Text=V.settings.shading and "Shading general · ON" or "Shading general · OFF"
        button.BackgroundColor3=V.settings.shading and C.on or C.button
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
-- Prioridad a todas las partes de TODOS los avatares cargados en este cliente.
local function queueAvatar(character)
    if not enabled or not character or not character.Parent then return end
    for _,part in ipairs(character:GetDescendants()) do
        if part:IsA("BasePart") then V.queueMaterial(part) end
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
    local token=tostring(s.shading)..":"..tostring(s.shadingPower)
    if token==signature then return end
    signature=token
    resetQueue()
    enabled=s.shading and s.shadingPower>0
    if enabled then
        push(workspace:GetChildren())
        for _,other in ipairs(Players:GetPlayers()) do
            queueAvatar(other.Character)
        end
        if V.valid(V.vehicle) then V.queueMaterial(V.vehicle) end
    end
    batch()
    V.drawMaterialCounts()
end
-- Accesorios/ropa pueden aparecer después del Humanoid y del CharacterAdded.
local function watchCharacter(other)
    if other.Character then queueAvatar(other.Character) end
    add(other.CharacterAdded,function(character)
        queueAvatar(character)
    end)
    add(other.CharacterAppearanceLoaded,function(character)
        queueAvatar(character)
    end)
end
for _,other in ipairs(Players:GetPlayers()) do watchCharacter(other) end
add(Players.PlayerAdded,watchCharacter)
add(workspace.DescendantAdded,function(item)
    if not enabled then return end
    if item:IsA("Humanoid") and item.Parent then queueAvatar(item.Parent)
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
