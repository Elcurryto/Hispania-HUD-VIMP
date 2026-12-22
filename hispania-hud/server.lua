-- hispania-hud / servidor
-- Guarda los datos del HUD de cada jugador en memoria y se los envia al cliente.
-- No guarda nada en base de datos: los scripts de banco, necesidades, personaje, etc.
-- son los que mandan, y usan los exports de abajo para actualizar el HUD.

local players = {}

local STATS = { food = true, thirst = true, concentration = true } -- 0 a 100
local MONEY = { cash = true, bank = true }                         -- enteros

local function clamp(v, lo, hi)
    if v < lo then return lo end
    if v > hi then return hi end
    return v
end

local function get(src)
    src = tonumber(src)
    if not src or not DoesPlayerExist(src) then return nil end
    if not players[src] then
        players[src] = {
            cash          = Config.Defaults.cash,
            bank          = Config.Defaults.bank,
            food          = Config.Defaults.food,
            thirst        = Config.Defaults.thirst,
            concentration = Config.Defaults.concentration,
            name          = 'Personaje sin cargar',
            id            = src,
            charId        = nil,
            currency      = Config.Currency,
        }
    end
    return players[src]
end

local function push(src)
    local d = players[src]
    if d then TriggerClientEvent('hispania-hud:update', src, d) end
end

local function setValue(src, key, value)
    local d = get(src)
    if not d then return false end
    value = tonumber(value)
    if not value then return false end
    if STATS[key] then
        value = clamp(value, 0, 100)
    elseif MONEY[key] then
        value = math.floor(value)
    else
        return false
    end
    d[key] = value
    push(tonumber(src))
    return true
end

local function addValue(src, key, amount)
    local d = get(src)
    amount = tonumber(amount)
    if not d or not amount then return false end
    return setValue(src, key, d[key] + amount)
end

-- ===== Exports =====
-- Dinero
exports('setCash',  function(src, v) return setValue(src, 'cash', v) end)
exports('addCash',  function(src, v) return addValue(src, 'cash', v) end)
exports('getCash',  function(src) local d = get(src) return d and d.cash or 0 end)
exports('setBank',  function(src, v) return setValue(src, 'bank', v) end)
exports('addBank',  function(src, v) return addValue(src, 'bank', v) end)
exports('getBank',  function(src) local d = get(src) return d and d.bank or 0 end)

-- Necesidades (0 a 100)
exports('setFood',          function(src, v) return setValue(src, 'food', v) end)
exports('addFood',          function(src, v) return addValue(src, 'food', v) end)
exports('setThirst',        function(src, v) return setValue(src, 'thirst', v) end)
exports('addThirst',        function(src, v) return addValue(src, 'thirst', v) end)
exports('setConcentration', function(src, v) return setValue(src, 'concentration', v) end)
exports('addConcentration', function(src, v) return addValue(src, 'concentration', v) end)

-- Personaje: nombre que se ve en el HUD e ID opcional del personaje (por ejemplo el de tu base de datos).
exports('setCharacter', function(src, name, charId)
    local d = get(src)
    if not d then return false end
    if type(name) == 'string' and name ~= '' then d.name = name:sub(1, 40) end
    d.charId = charId
    push(tonumber(src))
    return true
end)

-- Devuelve una copia de todos los datos del jugador (o nil si no esta conectado).
exports('getData', function(src)
    local d = get(src)
    if not d then return nil end
    local copy = {}
    for k, v in pairs(d) do copy[k] = v end
    return copy
end)

-- Vuelve a los valores por defecto (por ejemplo al cambiar de personaje).
exports('resetPlayer', function(src)
    src = tonumber(src)
    if not src then return false end
    players[src] = nil
    if not get(src) then return false end
    push(src)
    return true
end)


-- Integracion con el recurso de personajes. El framework debe enviar el nombre IC
-- cuando el personaje termine de cargar: TriggerEvent('hispania-hud:setCharacter', src, nombreCompleto, charId).
RegisterNetEvent('hispania-hud:setCharacter')
AddEventHandler('hispania-hud:setCharacter', function(name, charId)
    local src = source
    local d = get(src)
    if not d or type(name) ~= 'string' or name:gsub('%s', '') == '' then return end
    d.name = name:sub(1, 40)
    d.charId = charId
    push(src)
end)

-- ===== Eventos =====
RegisterNetEvent('hispania-hud:request')
AddEventHandler('hispania-hud:request', function()
    local src = source
    if get(src) then push(src) end
end)

AddEventHandler('playerDropped', function()
    players[source] = nil
end)

-- ===== Comando de pruebas (solo admins con ACE command.hudset) =====
-- Uso: /hudset <campo> <valor> [idJugador]
-- Campos: cash, bank, food, thirst, concentration, name, charId
local function reply(src, msg)
    if src == 0 then
        print('[hispania-hud] ' .. msg)
    else
        TriggerClientEvent('chat:addMessage', src, { args = { 'HUD', msg } })
    end
end

RegisterCommand('hudset', function(src, args)
    local field, value = args[1], args[2]
    local target = tonumber(args[3]) or src
    if not field or not value then
        return reply(src, 'Uso: /hudset <cash|bank|food|thirst|concentration|name|charId> <valor> [idJugador]')
    end
    if target == 0 then
        return reply(src, 'Desde la consola indica el ID del jugador al final.')
    end
    local ok = false
    if field == 'name' then
        ok = exports[GetCurrentResourceName()]:setCharacter(target, value, (get(target) or {}).charId)
    elseif field == 'charId' then
        local d = get(target)
        ok = d and exports[GetCurrentResourceName()]:setCharacter(target, d.name, tonumber(value)) or false
    else
        ok = setValue(target, field, value)
    end
    reply(src, ok and ('Hecho: ' .. field .. ' = ' .. value) or 'Campo o valor no valido, o jugador no conectado.')
end, true)




-- Integracion directa con BM Appearance (servidor).
-- BM emite characterSelected(source, citizenId) cuando el personaje entra al mundo.
local function syncBMCharacter(src)
    src = tonumber(src)
    if not src or not DoesPlayerExist(src) then return false end
    local ok, character = pcall(function()
        return exports.bm_appearance:GetSelectedCharacter(src)
    end)
    if not ok or type(character) ~= 'table' then return false end

    local first = tostring(character.first_name or character.firstname or '')
    local last = tostring(character.last_name or character.lastname or '')
    local fullName = (first .. ' ' .. last):gsub('^%s+', ''):gsub('%s+$', '')
    local citizenId = character.citizen_id or character.citizenId or character.charId
    if fullName == '' then return false end

    local d = get(src)
    if not d then return false end
    d.name = fullName:sub(1, 40)
    d.charId = citizenId
    push(src)
    print(('[hispania-hud] Personaje sincronizado para %s: %s (%s)'):format(src, d.name, tostring(citizenId or '?')))
    return true
end

AddEventHandler('bm_appearance:characterSelected', function(src, citizenId)
    -- El evento se dispara justo al seleccionar; el export puede estar disponible
    -- en el siguiente tick, por eso se reintenta brevemente.
    CreateThread(function()
        for attempt = 1, 10 do
            if syncBMCharacter(src) then return end
            Wait(500)
        end
        print(('[hispania-hud] No se pudieron leer datos BM Appearance del jugador %s'):format(tostring(src)))
    end)
end)

AddEventHandler('bm_appearance:characterDeselected', function(src)
    local d = get(src)
    if d then
        d.name = 'Personaje sin cargar'
        d.charId = nil
        push(src)
    end
end)

-- Recupera los personajes ya seleccionados si el HUD inicia después de BM Appearance.
AddEventHandler('onResourceStart', function(resource)
    if resource ~= GetCurrentResourceName() then return end
    CreateThread(function()
        Wait(1500)
        for _, player in ipairs(GetPlayers()) do
            syncBMCharacter(tonumber(player))
        end
    end)
end)


-- Chat de Hispania RP: canales globales y canales de proximidad.
local function chatMessage(target, kind, name, id, message)
    TriggerClientEvent('hispania-hud:chat:message', target, {
        type = kind, name = name or 'Jugador', id = tonumber(id) or 0,
        message = tostring(message or ''):sub(1, 240), time = os.date('%H:%M')
    })
end

local function chatBroadcast(kind, name, id, message)
    chatMessage(-1, kind, name, id, message)
end

local function nearbyRecipients(src, distance)
    local recipients = {}
    local sourcePed = GetPlayerPed(src)
    if sourcePed == 0 then return { src } end
    local sourceCoords = GetEntityCoords(sourcePed)
    for _, player in ipairs(GetPlayers()) do
        local id = tonumber(player)
        local ped = GetPlayerPed(id)
        if ped ~= 0 then
            local coords = GetEntityCoords(ped)
            if #(sourceCoords - coords) <= distance then
                recipients[#recipients + 1] = id
            end
        end
    end
    return recipients
end

local function sendHelp(src)
    local descriptions = {
        me = '/me [acción] - Acción de tu personaje (cercanía)',
        ['do'] = '/do [descripción] - Describe una situación (cercanía)',
        ooc = '/ooc [mensaje] - Fuera de personaje (cercanía)',
        twt = '/twt [mensaje] - Mensaje público (todo el servidor)',
        anon = '/anon [mensaje] - Mensaje público anónimo',
        ayuda = '/ayuda - Muestra esta lista'
    }
    local order = (Config.Chat and Config.Chat.helpOrder) or {'me','do','ooc','twt','anon','ayuda'}
    chatMessage(src, 'SYSTEM', 'HISPANIA', 0, 'Comandos disponibles:')
    for _, command in ipairs(order) do
        if Config.Chat and Config.Chat.commands and Config.Chat.commands[command] and descriptions[command] then
            chatMessage(src, 'SYSTEM', 'HISPANIA', 0, descriptions[command])
        end
    end
end

local function isConsoleCommand(name)
    for _, c in ipairs(Config.Chat.consoleCommands or {}) do
        if c == name then return true end
    end
    return false
end

-- Ejecuta un comando como el jugador, con SUS permisos.
function runCommand(src, name, line)
    local function say(kind, text) chatMessage(src, kind, 'CONSOLA', 0, text) end
    say('CMD', '> /' .. line)
    if isConsoleCommand(name) then
        if not IsPlayerAceAllowed(src, 'command.' .. name) then
            return say('ERROR', 'No tienes permiso para /' .. name)
        end
        print(('[hispania-hud] %s ejecuta: %s'):format(GetPlayerName(src) or src, line))
        ExecuteCommand(line)
        return say('OK', 'Enviado a la consola. El resultado sale en la consola del servidor.')
    end
    local ok, ran = pcall(ExecutePlayerCommand, src, line)
    if not ok then
        say('ERROR', 'Fallo al ejecutar: ' .. tostring(ran))
    elseif not ran then
        say('ERROR', 'El comando /' .. name .. ' no existe o no tienes permiso.')
    end
end

RegisterNetEvent('hispania-hud:chat:commands', function()
    local src = source
    local list, seen = {}, {}
    local function push(name, desc)
        name = tostring(name)
        if seen[name] or not name:match('^%a') or name == 'hispania_chat' then return end
        seen[name] = true
        list[#list + 1] = { name = name, desc = desc or (Config.Chat.descriptions or {})[name] or '' }
    end
    for name, on in pairs(Config.Chat.commands or {}) do if on then push(name) end end
    for name, desc in pairs(Config.Chat.clientCommands or {}) do push(name, desc) end
    for _, c in ipairs(Config.Chat.consoleCommands or {}) do
        if IsPlayerAceAllowed(src, 'command.' .. c) then push(c, 'Consola (admin)') end
    end
    for _, c in ipairs(GetRegisteredCommands()) do push(c.name, (Config.Chat.descriptions or {})[c.name] or c.resource) end
    table.sort(list, function(a, b) return a.name < b.name end)
    TriggerClientEvent('hispania-hud:chat:commandList', src, list, IsPlayerAceAllowed(src, 'hispania.console'))
end)

-- Mensajes automaticos
CreateThread(function()
    local A = Config.Announcements
    if not A or not A.enabled or #(A.messages or {}) == 0 then return end
    local i = 0
    while true do
        Wait(math.max(10, tonumber(A.interval) or 300) * 1000)
        i = A.random and math.random(#A.messages) or (i % #A.messages) + 1
        chatBroadcast('INFO', A.author or 'SERVIDOR', 0, A.messages[i])
    end
end)

RegisterNetEvent('hispania-hud:chat:send')
AddEventHandler('hispania-hud:chat:send', function(raw)
    local src = source
    if type(raw) ~= 'string' then return end
    raw = raw:gsub('[\r\n]', ' '):sub(1, 240)
    local command, body = raw:match('^/(%S+)%s*(.*)$')
    command = string.lower(command or 'twt')
    body = (body or raw):gsub('^%s+', ''):gsub('%s+$', '')

    local chatConfig = Config.Chat or {}
    local enabled = chatConfig.commands or {}
    -- /ayuda no lleva texto: debe procesarse antes de validar el cuerpo del mensaje.
    if command == 'ayuda' or command == 'comandos' then
        sendHelp(src)
        return
    end
    local kinds = { me='ME', ['do']='DO', ooc='OOC', twt='TWT', anon='ANON' }
    if not kinds[command] then
        runCommand(src, command, raw:sub(2))
        return
    end
    if enabled[command] == false or body == '' then
        chatMessage(src, 'ERROR', 'CONSOLA', 0, enabled[command] == false and 'Ese canal esta desactivado.' or ('Escribe un texto: /' .. command .. ' mensaje'))
        return
    end

    local blocked = ModerateChat(src, command, body)
    if blocked then
        chatMessage(src, 'ERROR', 'MODERACION', 0, blocked)
        return
    end

    local d = get(src)
    local playerName = (d and d.name and d.name ~= 'Personaje sin cargar' and d.name)
        or (GetPlayerName(src) or ('Jugador ' .. src))
    local id = src
    if command == 'anon' then
        playerName = 'Anónimo'
        id = 0
    end

    local messageType = kinds[command]
    if command == 'twt' or command == 'anon' then
        chatMessage(-1, messageType, playerName, id, body)
    else
        local distance = tonumber(chatConfig.proximity) or 20.0
        for _, recipient in ipairs(nearbyRecipients(src, distance)) do
            chatMessage(recipient, messageType, playerName, id, body)
        end
    end
end)
AddEventHandler('playerJoining', function()
    local id = source
    chatBroadcast('SYSTEM', 'HISPANIA', 0, (GetPlayerName(id) or 'Un jugador') .. ' se ha conectado.')
end)
AddEventHandler('playerDropped', function(reason)
    local id = source
    chatBroadcast('SYSTEM', 'HISPANIA', 0, (GetPlayerName(id) or 'Un jugador') .. ' ha salido del servidor.')
end)
AddEventHandler('playerDied', function(id, killer, weapon)
    local victim = GetPlayerName(id) or ('Jugador '..tostring(id))
    chatBroadcast('SYSTEM', 'HISPANIA', 0, victim .. ' ha muerto.')
end)


-- Necesidades automaticas del HUD. El sistema se puede sustituir desde otros recursos
-- usando los exports setFood/addFood/setThirst/addThirst.
if Config.Needs and Config.Needs.enabled then
    CreateThread(function()
        local interval = math.max(30, tonumber(Config.Needs.intervalSeconds) or 300) * 1000
        while true do
            Wait(interval)
            for src, d in pairs(players) do
                if DoesPlayerExist(src) then
                    d.food = clamp((tonumber(d.food) or 100) - (tonumber(Config.Needs.foodDrain) or 1), 0, 100)
                    d.thirst = clamp((tonumber(d.thirst) or 100) - (tonumber(Config.Needs.thirstDrain) or 1), 0, 100)
                    push(src)
                else
                    players[src] = nil
                end
            end
        end
    end)
end


-- Necesidades automaticas del HUD. El sistema se puede sustituir desde otros recursos
-- usando los exports setFood/addFood/setThirst/addThirst.
if Config.Needs and Config.Needs.enabled then
    CreateThread(function()
        local interval = math.max(30, tonumber(Config.Needs.intervalSeconds) or 300) * 1000
        while true do
            Wait(interval)
            for src, d in pairs(players) do
                if DoesPlayerExist(src) then
                    d.food = clamp((tonumber(d.food) or 100) - (tonumber(Config.Needs.foodDrain) or 1), 0, 100)
                    d.thirst = clamp((tonumber(d.thirst) or 100) - (tonumber(Config.Needs.thirstDrain) or 1), 0, 100)
                    push(src)
                else
                    players[src] = nil
                end
            end
        end
    end)
end
