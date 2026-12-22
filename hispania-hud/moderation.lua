-- Antispam, antienlaces y filtro de palabras (servidor). Se configura en Config.Moderation.
local last = {} -- [src] = hora del ultimo mensaje general aceptado

local ACCENTS = { ['á']='a',['é']='e',['í']='i',['ó']='o',['ú']='u',['ü']='u',['Á']='a',['É']='e',['Í']='i',['Ó']='o',['Ú']='u',['Ü']='u',['ñ']='n',['Ñ']='n' }
local LEET = { ['0']='o',['1']='i',['3']='e',['4']='a',['5']='s',['7']='t',['@']='a',['$']='s' }

local function plain(text)
    for a, b in pairs(ACCENTS) do text = text:gsub(a, b) end
    return text:lower()
end

-- "puuutaaa" -> "puta"
local function squeeze(w)
    local out, prev = {}, nil
    for c in w:gmatch('.') do
        if c ~= prev then out[#out + 1] = c end
        prev = c
    end
    return table.concat(out)
end

local function hasLink(text, M)
    local t = plain(text):gsub('%s*[%(%[]%s*dot%s*[%)%]]%s*', '.'):gsub('%s+punto%s+', '.')
    for _, ok in ipairs(M.allowedLinks or {}) do
        t = t:gsub((ok:lower():gsub('%p', '%%%0')), ' ')
    end
    if t:find('https?:') or t:find('www%.') or t:find('discord%.?gg') or t:find('%d+%.%d+%.%d+%.%d+') then return true end
    for tld in t:gmatch('[%w%-]%.(%a+)') do
        if M.tlds[tld] then return true end
    end
    return false
end

local function hasBadWord(text, M)
    local bad = {}
    for _, w in ipairs(M.badWords or {}) do bad[squeeze(plain(w))] = true end
    local t = plain(text):gsub('[013457@$]', LEET)
    local letters = '' -- junta "p u t a" o "p.u.t.a"
    for token in (t .. ' .'):gmatch('%S+') do
        for w in token:gmatch('%a+') do
            local s = squeeze(w)
            if bad[s] or (s:sub(-1) == 's' and bad[s:sub(1, -2)]) then return true end
        end
        local single = token:match('^(%a)%p?$')
        if single then letters = letters .. single
        else
            if bad[squeeze(letters)] then return true end
            letters = ''
        end
        local joined = token:gsub('%p', '')
        if bad[squeeze(joined)] then return true end
    end
    return false
end

-- Devuelve nil si el mensaje puede salir, o el motivo del bloqueo.
function ModerateChat(src, channel, text)
    local M = Config.Moderation
    if not M or not M.enabled or IsPlayerAceAllowed(src, 'hispania.chat.bypass') then return nil end
    if M.blockLinks and hasLink(text, M) then return 'No se permiten enlaces ni direcciones IP.' end
    if hasBadWord(text, M) then return 'Tu mensaje contiene lenguaje ofensivo.' end
    if M.generalChannels[channel] then
        local t = os.time()
        local left = (last[src] or 0) + M.cooldown - t
        if left > 0 then return ('Espera %d s para volver a hablar por el general.'):format(left) end
        last[src] = t
    end
    return nil
end

AddEventHandler('playerDropped', function() last[source] = nil end)
