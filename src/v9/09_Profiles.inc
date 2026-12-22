do
local defaults={manualAvoid=false,liveY=0,lateCamera=false,liveKeys=false,reduceMotion=false,rainbow=true,liveSize=1,
    wide=false,breath=false,dolly=false,dynamic=false,people=false,blocks=false,peopleFinish=1,blocksFinish=1,peoplePower=1,blocksPower=1,
    opacity=1,view=1,frame=2,radius=16,height=5,spin=24,response=6,
    loopRoute=false,lead=.08,director=false,shotSeconds=6,holdShot=false,reverseShots=false,autoFrame=true,
    seconds=10,rate=1,ease=2,avoid=true,grid=false,center=false,margins=false}
defaults.lensShade=4;defaults.visionLook=1
defaults.vignette=false;defaults.ultraVision=false;defaults.dof=false
defaults.adaptive=true;defaults.autoFocus=true;defaults.focusDistance=18
defaults.vignettePower=.35;defaults.vignetteRadius=.9;defaults.vignetteSoft=.95
defaults.visionPower=.55;defaults.dofPower=.3
V.defaults=defaults
V.settings=clone(defaults)
V.slot=1
V.count=0
S.bag=false
S.profile="Libre"
S.drone=false
V.path="Arion_profiles_v9.json"
V.http=game:GetService("HttpService")
local ranges={}
local function control(page,key,title,order,fn)
    local b=row(pages[page],key,title,order)
    V.buttons[key]=b
    tap(b,fn)
    return b
end
local function slider(page,key,title,order,lo,hi,scale)
    local function value(v) return math.floor((lo+(hi-lo)*v)*scale+.5)/scale end
    ranges[key]={lo,hi}
    makeSlider(pages[page],key,order,(defaults[key]-lo)/(hi-lo),
        function(v) return title.."   "..tostring(value(v)) end,
        function(v) V.settings[key]=value(v) end)
end
local labels={}
local function switch(page,key,title,order)
    labels[key]=title
    control(page,key,title,order,function()
        V.settings[key]=not V.settings[key]
        if page=="SHADE" then V.sync() end
        refreshUI()
    end)
end
local function cycle(key,title,values,order)
    labels[key]={title,values}
    control("DRONE",key,title,order,function()
        V.settings[key]=V.settings[key]%#values+1
        refreshUI()
    end)
end
local home=pages.HOME
local info=section(home,"PERFILES",1)
local nameBox=make("TextBox",home,{Name="ProfileName",PlaceholderText="Nombre del perfil",Text="",
    ClearTextOnFocus=false,Size=dim(1,-5,0,38),BackgroundColor3=C.surface,TextColor3=C.text,
    TextSize=14,LayoutOrder=41,ZIndex=52})
rounded(nameBox,8)
local function capture()
    local data={locked=S.locked,drone=S.drone,settings=clone(V.settings),values={},smooth=S.smooth,hud=S.otherHUD,bag=S.bag,
        zoom=S.zoom,zoomValue=S.zoomValue,fov=S.fovOverlayOpen,quick=S.quickEnabled,aim=S.aim}
    for _,item in ipairs(sliders) do data.values[item.name]=item.value end
    return data
end
local function apply(name,data,live)
    if not Camera.start() then return end
    if not live then
        V.cancelMotion()
        V.clean=nil
        S.watch=nil;S.locked=false;S.mode=1;S.screen=nil
    end
    S.profile=name
    if data then
        local old=V.settings
        V.settings=clone(data.settings)
        for _,k in ipairs({"lateCamera","liveKeys","liveSize","liveY","reduceMotion","rainbow"}) do V.settings[k]=old[k] end
        for _,item in ipairs(sliders) do if item.name~="liveSize" and item.name~="liveY" then item.set(data.values[item.name],not ranges[item.name]) end end
        S.drone=data.drone;S.smooth=data.smooth;S.zoom=data.zoom;setZoom(data.zoomValue)
        S.aim=data.aim
        if not live then
            S.quickEnabled=data.quick;S.fovOverlayOpen=data.fov
            hideGameHUD(data.hud);V.inventory(data.bag)
            S.locked=data.locked and torso(S.target)~=nil
        elseif not V.play and not V.vehicle and not S.watch then
            S.locked=data.locked and torso(S.target)~=nil
        end
        S.panelOpen=false
    else
        local pro=name=="Cámara Pro"
        S.drone=not pro
        S.smooth=true;smoothSlider.set(pro and 1 or .8,true)
        S.zoom=false;setZoom(.5)
        fovSlider.set((120-70)/90,true)
        S.fovOverlayOpen=true;S.quickEnabled=false
        V.settings.opacity=.85
        for _,item in ipairs(sliders) do
            if item.name=="opacity" then item.set(.7,false) end
        end
        hideGameHUD(true);V.inventory(true)
        S.panelOpen=not pro
        if not pro then S.tab="DRONE";V.settings.view=1;V.settings.avoid=true;pages.DRONE.CanvasPosition=Vector2.zero end
    end
    V.sync();refreshUI()
end
