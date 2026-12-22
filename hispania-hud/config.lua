Config = {}

-- Simbolo de moneda que se muestra delante de las cifras.
Config.Currency = '$'

-- Valores con los que empieza cada jugador al entrar (hasta que otro script los cambie).
Config.Defaults = {
    cash          = 0,    -- dinero en mano
    bank          = 0,    -- dinero en el banco
    food          = 100,  -- comida (0-100)
    thirst        = 100,  -- bebida (0-100)
    concentration = 100,  -- concentracion (0-100)
}

-- Como se convierte la vida del juego en un porcentaje.
-- min: valor de vida que cuenta como 0 %.
-- max: valor que cuenta como 100 %. Si lo dejas en nil se lee del juego.
-- Si la barra de vida no se ve bien, usa el comando /hudvida en el juego
-- (mira la consola F8) y ajusta estos dos numeros. Mas detalles en el README.
Config.Health = {
    min = 0,
    max = nil,
}

-- Cada cuantos milisegundos se comprueba la vida en el cliente.
Config.UpdateMs = 250

-- Cada cuantos milisegundos se reenvian todos los datos a la interfaz
-- (por si la pagina cargo tarde). No hace falta tocarlo.
Config.HeartbeatMs = 1000

-- Por debajo de este porcentaje el indicador parpadea.
Config.LowThreshold = 20

-- Comando para mostrar/ocultar el HUD (cada jugador lo recuerda).
Config.ToggleCommand = 'hud'

-- Necesidades propias del HUD (se reinician al reiniciar el servidor).
Config.Needs = {
    enabled = true,
    intervalSeconds = 300, -- cada 5 minutos
    foodDrain = 1,
    thirstDrain = 1,
}

-- Ocultar el radar a pie y mostrarlo dentro de un vehiculo.
Config.VehicleRadarOnly = true

-- Resistencia propia de respaldo si la native de stamina no esta disponible.
Config.Stamina = { sprintDrainPerSecond = 7.5, recoveryPerSecond = 11 }

-- Necesidades propias del HUD (se reinician al reiniciar el servidor).
Config.Needs = {
    enabled = true,
    intervalSeconds = 300, -- cada 5 minutos
    foodDrain = 1,
    thirstDrain = 1,
}

-- Ocultar el radar a pie y mostrarlo dentro de un vehiculo.
Config.VehicleRadarOnly = true

-- Resistencia propia de respaldo si la native de stamina no esta disponible.
Config.Stamina = { sprintDrainPerSecond = 7.5, recoveryPerSecond = 11 }

-- Chat integrado. La tecla se puede cambiar en Ajustes > Asignación de teclas de FiveM.
Config.Chat = {
    enabled = true,
    defaultKey = 't',
    proximity = 20.0,
    commands = {
        me = true, ['do'] = true, ooc = true,
        twt = true, anon = true, ayuda = true
    },
    helpOrder = { 'me', 'do', 'ooc', 'twt', 'anon', 'ayuda' }
}

----------------------------------------------------------------------
-- MENSAJES AUTOMATICOS DEL SERVIDOR (edita a tu gusto)
----------------------------------------------------------------------
Config.Announcements = {
    enabled  = true,
    interval = 60,         -- segundos entre mensajes (minimo 10)
    random   = true,      -- false = en orden
    author   = '🌴 HISPANIA RP 🌴',
    messages = {
        '⌨️ Utiliza la tecla T para abrir el chat.',
        '💬 ¡Únete a nuestro Discord para no perderte nada! 👉 bit.ly/HispaniaRP',
        '🗺️ Usa el mapa nativo (M) para marcar, y con la tecla K verás el mapa del servidor con blips y marcas 📍',
        '❓ Escribe /ayuda para ver la lista de comandos.',
        '🌍 Usa /twt para hablar en el chat global.',
        '🗣️ Usa /ooc para hablar fuera de personaje con los que tengas cerca.',
        '💎 Escribe /vipshop para ver la tienda VIP.',
    },
}

----------------------------------------------------------------------
-- CONSOLA DEL CHAT
----------------------------------------------------------------------
-- Descripciones que salen en las sugerencias (anade las de tus scripts).
Config.Chat.descriptions = {
    me = 'Accion de tu personaje', ['do'] = 'Describe una situacion', ooc = 'Fuera de personaje (cerca)',
    twt = 'Mensaje global', anon = 'Mensaje global anonimo', ayuda = 'Lista de comandos',
    vipshop = 'Abre la tienda VIP', vip = 'Tu saldo VIP', vipcar = '<id> Saca tu vehiculo VIP',
    vipbuy = '<id> Compra un articulo', vipgarage = 'Tus vehiculos VIP',
}
-- Comandos que viven en el CLIENTE: el servidor no los ve, asi que hay que listarlos aqui.
Config.Chat.clientCommands = {
    hud = 'Ajustes del HUD', hudtoggle = 'Ocultar o mostrar el HUD', hudvida = 'Calibrar la vida (F8)',
    viphud = 'Ocultar o mostrar el saldo VIP', viphuddebug = 'Diagnostico del HUD VIP',
    vipmodel = 'Modelo de tu vehiculo',
}
-- Comandos de consola: necesitan ACE para el jugador Y para el recurso (ver README).
Config.Chat.consoleCommands = { 'start', 'stop', 'restart', 'ensure', 'refresh' }

----------------------------------------------------------------------
-- MODERACION DEL CHAT
----------------------------------------------------------------------
Config.Moderation = {
    enabled = true,
    cooldown = 10,                                    -- segundos entre mensajes generales
    generalChannels = { twt = true, anon = true },    -- canales con espera
    blockLinks = true,
    allowedLinks = {},                                -- ej: { 'discord.gg/tuservidor' }
    tlds = { com=true, net=true, org=true, es=true, gg=true, io=true, me=true, tv=true, xyz=true, app=true, info=true, online=true, store=true, shop=true, ly=true },
    badWords = {                                      -- palabras completas; anade las tuyas
        'puta', 'puto', 'hijoputa', 'hijueputa', 'hdp', 'gilipollas', 'cabron', 'cabrona', 'maricon',
        'subnormal', 'retrasado', 'mongolo', 'imbecil', 'idiota', 'mierda', 'pendejo', 'zorra',
        'malparido', 'gonorrea', 'mamaguevo', 'joputa',
    },
}
