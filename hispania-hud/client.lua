-- hispania-hud / cliente
-- Lee la vida del jugador, recibe del servidor el resto de datos y los pinta en la interfaz (NUI).

local visible = GetResourceKvpString('visible') ~= '0'
local health = 100
local stamina = 100
local armor = 0
local fallbackStamina = 100
local lastStaminaTick = GetGameTimer()
local lastJson = ''
local lastForce = 0

local state = {
    cash          = Config.Defaults.cash,
    bank          = Config.Defaults.bank,
    food          = Config.Defaults.food,
    thirst        = Config.Defaults.thirst,
    concentration = Config.Defaults.concentration,
    name          = '',
    id            = 0,
    charId        = nil,
    currency      = Config.Currency,
}

local function clamp(v, lo, hi)
    if v < lo then return lo end
    if v > hi then return hi end
    return v
end

-- Devuelve vida bruta, minimo y maximo usados para calcular el porcentaje.
local function readRawHealth()
    local ped = PlayerPedId()
    if not ped or ped == 0 then return nil end
    local ok, hp = pcall(GetEntityHealth, ped)
    if not ok or type(hp) ~= 'number' then return nil end
    local minH = Config.Health.min or 0
    local maxH = Config.Health.max
    if not maxH then
        local okM, m = pcall(GetEntityMaxHealth, ped)
        if okM and type(m) == 'number' and m > minH then maxH = m else maxH = minH + 100 end
    end
    return hp, minH, maxH
end

local function readHealth()
    local hp, minH, maxH = readRawHealth()
    if not hp then return health end
    return clamp(math.floor((hp - minH) / (maxH - minH) * 100 + 0.5), 0, 100)
end

local function serverId()
    local ok, id = pcall(function() return GetPlayerServerId(PlayerId()) end)
    if ok and type(id) == 'number' and id > 0 then return id end
    return state.id
end

local function payload()
    return {
        health        = health,
        stamina       = stamina,
        armor         = armor,
        concentration = state.concentration,
        thirst        = state.thirst,
        food          = state.food,
        cash          = state.cash,
        bank          = state.bank,
        name          = state.name ~= '' and state.name or 'Sin nombre',
        id            = serverId(),
        charId        = state.charId,
        currency      = state.currency,
        low           = Config.LowThreshold,
    }
end

-- Envia a la interfaz solo si algo cambio (o si se fuerza).
local function sendUI(force)
    local data = payload()
    local encoded = json.encode(data)
    if force or encoded ~= lastJson then
        lastJson = encoded
        SendNUIMessage({ action = 'update', data = data })
    end
end

local function sendVisible()
    SendNUIMessage({ action = 'visible', value = visible })
end

-- Datos que manda el servidor.
RegisterNetEvent('hispania-hud:update')
AddEventHandler('hispania-hud:update', function(d)
    if type(d) ~= 'table' then return end
    for k, v in pairs(d) do state[k] = v end
    sendUI(false)
end)

-- La pagina avisa cuando ha terminado de cargar.
RegisterNUICallback('ready', function(_, cb)
    if SetupHispaniaSpeedometer then SetupHispaniaSpeedometer() end
    sendVisible()
    sendUI(true)
    cb({ ok = true })
end)

-- Bucle principal: vida + reenvio periodico.
CreateThread(function()
    Wait(1500)
    TriggerServerEvent('hispania-hud:request')
    sendVisible()
    sendUI(true)
    while true do
        health = readHealth()
        local ped = PlayerPedId()
        local now = GetGameTimer()
        local dt = math.max(0.01, math.min((now - lastStaminaTick) / 1000, 1.0))
        lastStaminaTick = now
        -- Usa la native de resistencia si esta disponible; de lo contrario, estima consumo al sprintar.
        local nativeOk, nativeStamina = pcall(function() return GetPlayerSprintStaminaRemaining(PlayerId()) end)
        if nativeOk and type(nativeStamina) == 'number' then
            stamina = clamp(nativeStamina, 0, 100)
        else
            local sprinting = false
            pcall(function() sprinting = IsPedSprinting(ped) end)
            if sprinting then fallbackStamina = fallbackStamina - (Config.Stamina.sprintDrainPerSecond * dt)
            else fallbackStamina = fallbackStamina + (Config.Stamina.recoveryPerSecond * dt) end
            fallbackStamina = clamp(fallbackStamina, 0, 100)
            stamina = fallbackStamina
        end
        local armorOk, armorValue = pcall(function() return GetPedArmour(ped) end)
        armor = armorOk and clamp(tonumber(armorValue) or 0, 0, 100) or 0
        local inVehicle = false
        local okVehicle, vehicleValue = pcall(function() return IsPedInAnyVehicle(ped, false) end)
        if okVehicle then inVehicle = vehicleValue == true end
        if Config.VehicleRadarOnly then
            pcall(function() DisplayRadar(inVehicle) end)
        end
        SendNUIMessage({ action = 'vehicleState', value = inVehicle })
        local force = (now - lastForce) >= Config.HeartbeatMs
        if force then lastForce = now sendVisible() end
        sendUI(force)
        Wait(Config.UpdateMs)
    end
end)



-- Hispania Voice bridge: estado del micro recibido desde el recurso independiente.
RegisterNetEvent('hispania-hud:voiceState')
AddEventHandler('hispania-hud:voiceState', function(data)
    if type(data) ~= 'table' then return end
    SendNUIMessage({
        action = 'voiceState',
        talking = data.talking == true,
        connected = data.connected == true
    })
end)

-- Chat NUI: tecla T por defecto (editable desde la configuracion de teclas de FiveM).
RegisterCommand('hispania_chat', function()
    if not Config.Chat or Config.Chat.enabled == false then return end
    SetNuiFocus(true, true)
    SendNUIMessage({ action = 'chat:toggle', value = true })
    TriggerServerEvent('hispania-hud:chat:commands')
end, false)
RegisterKeyMapping('hispania_chat', 'Abrir chat de Hispania', 'keyboard', (Config.Chat and Config.Chat.defaultKey) or 't')

RegisterNetEvent('hispania-hud:chat:message')
AddEventHandler('hispania-hud:chat:message', function(message)
    if type(message) ~= 'table' then return end
    SendNUIMessage({ action = 'chat:message', data = message })
end)

RegisterNUICallback('chatSend', function(data, cb)
    local message = type(data) == 'table' and tostring(data.message or '') or ''
    local name, rest = message:match('^/(%S+)(.*)$')
    name = name and name:lower()
    if name and (Config.Chat.clientCommands or {})[name] then
        -- comando de cliente: cerramos el chat para que pueda tomar el control
        SetNuiFocus(false, false)
        SendNUIMessage({ action = 'chat:toggle', value = false })
        ExecuteCommand(name .. rest)
    elseif message:gsub('%s', '') ~= '' then
        TriggerServerEvent('hispania-hud:chat:send', message)
    end
    -- No liberar el foco al enviar: el chat sigue abierto para evitar el parpadeo.
    cb({ ok = true })
end)

RegisterNUICallback('chatClose', function(_, cb)
    -- Libera teclado y raton para devolver el control al jugador.
    SetNuiFocus(false, false)
    SetNuiFocusKeepInput(false)
    SendNUIMessage({ action = 'chat:toggle', value = false })
    cb({ ok = true })
end)

-- /hud abre el menu de configuracion; /hudtoggle muestra u oculta toda la interfaz.
RegisterCommand('hud', function()
    SetNuiFocus(true, true)
    SendNUIMessage({ action = 'settings:open' })
end, false)
RegisterCommand('hudtoggle', function()
    visible = not visible
    SetResourceKvp('visible', visible and '1' or '0')
    sendVisible()
end, false)
RegisterNUICallback('settingsClose', function(_, cb) SetNuiFocus(false, false); cb({ok=true}) end)

-- /hudvida: ayuda para calibrar la vida (mira la consola F8).
RegisterCommand('hudvida', function()
    local hp, minH, maxH = readRawHealth()
    print(('[hispania-hud] vida bruta=%s  min=%s  max=%s  porcentaje=%s%%'):format(
        tostring(hp), tostring(minH), tostring(maxH), tostring(readHealth())))
end, false)


-- Velocimetro integrado: todas las natives se protegen para que una native no disponible
-- en una build concreta no mate el hilo del HUD.
function SetupHispaniaSpeedometer()
    SendNUIMessage({
        type = 'setup',
        units = SpeedConfig.Units == 'mph' and 'mph' or 'kmh',
        position = SpeedConfig.Position or 'bottom-right',
        offsetX = tonumber(SpeedConfig.OffsetX) or 40,
        offsetY = tonumber(SpeedConfig.OffsetY) or 40,
        scale = tonumber(SpeedConfig.Scale) or 1.0,
        accent = SpeedConfig.Accent or '#ffc400',
        plate = tostring(SpeedConfig.Plate == nil and 'HISPANIA' or SpeedConfig.Plate):sub(1, 14),
    })
end

local function safeNative(fn, fallback, ...)
    local ok, value = pcall(fn, ...)
    if ok and value ~= nil then return value end
    return fallback
end

local function currentVehicle(ped)
    if not ped or ped == 0 then return 0 end
    if safeNative(IsEntityDead, false, ped) then return 0 end
    local checkOk, isInVehicle = pcall(IsPedInAnyVehicle, ped, false)
    if checkOk and not isInVehicle then return 0 end
    local veh = safeNative(GetVehiclePedIsIn, 0, ped, false)
    if not veh or veh == 0 then veh = safeNative(GetVehiclePedIsUsing, 0, ped) end
    if not veh or veh == 0 then return 0 end
    -- If IsPedInAnyVehicle is not exposed by this build, a valid vehicle handle is enough.
    if checkOk and isInVehicle ~= true then return 0 end
    if not SpeedConfig.Passengers then
        local seatFound = false
        for seat = -1, 14 do
            local occupant = safeNative(GetPedInVehicleSeat, 0, veh, seat)
            if occupant == ped then
                seatFound = true
                if seat ~= -1 then return 0 end
                break
            end
        end
        -- Si la build no informa los asientos, se asume conductor para no dejar el velocimetro apagado.
        if not seatFound then return veh end
    end
    return veh
end

CreateThread(function()
    Wait(500)
    SetupHispaniaSpeedometer()
    local interval = math.max(50, tonumber(SpeedConfig.UpdateMs) or 60)
    local wasShown = false
    while true do
        local ped = safeNative(PlayerPedId, 0)
        local veh = currentVehicle(ped)
        if veh ~= 0 then
            local speed = tonumber(safeNative(GetEntitySpeed, 0.0, veh)) or 0.0
            local top = tonumber(safeNative(GetVehicleEstimatedMaxSpeed, 55.0, veh)) or 55.0
            local engine = tonumber(safeNative(GetVehicleEngineHealth, 1000.0, veh)) or 1000.0
            local body = tonumber(safeNative(GetVehicleBodyHealth, 1000.0, veh)) or 1000.0
            local along = safeNative(GetEntitySpeedVector, nil, veh, true)
            local forward = type(along) == 'vector3' and along.y or (type(along) == 'table' and (along.y or along[2]) or 0.0)
            SendNUIMessage({ type = 'car', speed = speed, forward = tonumber(forward) or 0.0, top = top, engine = engine, body = body })
            wasShown = true
            Wait(interval)
        else
            if wasShown then
                SendNUIMessage({ type = 'hide' })
                wasShown = false
            end
            Wait(250)
        end
    end
end)


----------------------------------------------------------------------
-- Tienda VIP (la logica y los cobros siguen en el servidor de hispania-vip)
----------------------------------------------------------------------
local shopOpen = false

local function closeShop()
    if not shopOpen then return end
    shopOpen = false
    SetNuiFocus(false, false)
    TriggerEvent('vipcoins:hideHud', false)
end

RegisterNetEvent('vipcoins:shop', function(data)
    if not shopOpen then
        shopOpen = true
        SendNUIMessage({ action = 'chat:toggle', value = false })
        SetNuiFocus(true, true)
        TriggerEvent('vipcoins:hideHud', true)
    end
    SendNUIMessage({ action = 'vip:shop', data = data })
end)

RegisterNUICallback('vipBuy', function(d, cb)
    if type(d.id) == 'string' then TriggerServerEvent('vipcoins:uiBuy', d.id) end
    cb({ ok = true })
end)

RegisterNUICallback('vipSpawn', function(d, cb)
    closeShop()
    if type(d.id) == 'string' then TriggerServerEvent('vipcoins:uiSpawn', d.id) end
    cb({ ok = true })
end)

RegisterNUICallback('vipClose', function(_, cb) closeShop() cb({ ok = true }) end)

-- salida de emergencia desde F8 si el raton se queda capturado
RegisterCommand('vipclose', function()
    shopOpen = true
    closeShop()
    SendNUIMessage({ action = 'chat:toggle', value = false })
end, false)

AddEventHandler('onClientResourceStop', function(res)
    if res == GetCurrentResourceName() and shopOpen then SetNuiFocus(false, false) end
end)

----------------------------------------------------------------------
-- Consola: sugerencias, mensajes de otros scripts y errores
----------------------------------------------------------------------
local isConsoleAdmin = false

local function chatLine(kind, name, text)
    SendNUIMessage({ action = 'chat:message', data = { type = kind, name = name, id = 0, message = text } })
end

RegisterNetEvent('hispania-hud:chat:commandList', function(list, admin)
    isConsoleAdmin = admin == true
    SendNUIMessage({ action = 'chat:commands', data = list })
end)

-- Respuestas de cualquier script que use el chat estandar (VIP, admin, etc.)
RegisterNetEvent('chat:addMessage', function(m)
    local author, text = 'SERVIDOR', m
    if type(m) == 'table' then
        local args = m.args or {}
        if #args > 1 then author, text = tostring(args[1]), table.concat(args, ' ', 2)
        else text = args[1] end
    end
    if text ~= nil then chatLine('SYSTEM', author, tostring(text)) end
end)

-- Errores de scripts de cliente y NUI: solo para quien tenga ACE hispania.console
AddEventHandler('onClientScriptError', function(e)
    if not isConsoleAdmin then return end
    local where = e.file and (' (' .. e.file .. ':' .. tostring(e.line) .. ')') or ''
    chatLine('ERROR', tostring(e.resource), tostring(e.message) .. where)
end)

CreateThread(function()
    Wait(3000)
    TriggerServerEvent('hispania-hud:chat:commands') -- para saber si es admin
end)

AddEventHandler('onClientResourceStop', function(res)
    if res == GetCurrentResourceName() then SetNuiFocus(false, false) end
end)
