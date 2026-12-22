-- X. SALIDA / REEJECUCION IDÉMPOTENTE.
local function cleanup(fromDestroy)
    if R.closed then return end
    R.closed=true
    R.restoreOnRespawn=false
    Camera.stop()
    for _,t in pairs(V.animations) do pcall(function() t:Cancel() end) end
    pcall(V.clear);pcall(V.inventory,false)
    pcall(hideGameHUD,false)
    pcall(restoreLighting)
    for _,connection in ipairs(R.connections) do pcall(function() connection:Disconnect() end) end
    R.connections={}
    if registry.__ArionFreecamV7Stop then registry.__ArionFreecamV7Stop=nil end
    if not fromDestroy and gui.Parent then gui:Destroy() end
end
registry.__ArionFreecamV7Stop=function() cleanup(false) end
add(gui.Destroying,function() cleanup(true) end)

-- XI. PUBLICACION DE LA INTERFAZ ANTES DE ENCENDER LA CAMARA.
setZoom(.5)
refreshRoster()
refreshUI()
task.defer(function()
    if not R.closed and gui.Parent then layout();refreshUI() end
end)
notice("Interfaz lista; AR abre el panel, CINE muestra control flotante")
print("[Arion v9.0.2-rc3] GUI montada en: "..tostring(gui.Parent))
