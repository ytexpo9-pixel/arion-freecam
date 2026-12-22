-- Ejecutar texlua test_motion.lua Arion_Freecam.lua
local f=assert(io.open(arg[1]))
local src=f:read("*a");f:close()
local V={settings={view=1,director=true,shotSeconds=2}}
local S={axis={Magnitude=0},held={},cineHeld={}}
local function refreshUI() end
local Vector3={zero=0}
local function take(a,b)
    return src:sub(assert(src:find(a,1,true)),assert(src:find(b,1,true))-1)
end
local code=take("local function key(name)","-- Cámara automática")..
    take("function V.cancelMotion()","function V.track(p)")..
    take("function V.routeAxis(","function Camera.integrate(")
assert(load(code,"motion","t",setmetatable({V=V,S=S,Vector3=Vector3,refreshUI=refreshUI},{__index=_G})))()
for _,fps in ipairs({15,30,60,120}) do
    V.shotTime=0;V.shotIndex=0
    for i=1,4*fps+1 do V.directedView(1/fps) end
    assert(V.shotIndex==2)
    V.settings.holdShot=true
    for i=1,3*fps do assert(V.directedView(1/fps)==3) end
    V.settings.holdShot=false
    for i=0,fps do
        local x=i/fps
        assert(math.abs(V.routeAxis(0,1,2,3,x)-(1+x))<1e-8)
        local v=V.routeAxis(-1,25,24,66,x)
        assert(v>=24 and v<=25)
    end
end
for _,paused in ipairs({true,false}) do
    V.play={paused=paused}
    S.held.W=true
    assert(not V.auto({},.04) and V.play==nil)
end
print("Motion OK: 15/30/60/120 FPS, curva, director, bloqueo y cancelación")
