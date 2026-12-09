-- NUI bridge. The page owns which layers are open and reports focus/blur; this file applies it.
-- Other resources use: TriggerEvent/TriggerClientEvent('fr_ui:push', kind, data), 'fr_ui:notify', 'fr_ui:open'.
-- Page-local actions reach other resources as TriggerEvent('fr_ui:nui:<name>', data, cb).
local ready, queue, blurred = false, {}, false

local function send(kind, data)
    local msg = { type = kind, data = data }
    if ready then SendNUIMessage(msg) else queue[#queue + 1] = msg end
end

RegisterNetEvent('fr_ui:push', send)
RegisterNetEvent('fr_ui:notify', function(text, kind) send('notify', { text = text, kind = kind }) end)
RegisterNetEvent('fr_ui:open', function(layer, data) send('open', { layer = layer, data = data }) end)
RegisterNetEvent('fr_ui:close', function(layer) send('close', { layer = layer }) end)

RegisterNUICallback('ready', function(_, cb)
    ready = true
    cb({ strings = Config.Strings, accent = Config.Accent, mapImage = Config.MapImage, keys = Config.Keys })
    for _, m in ipairs(queue) do SendNUIMessage(m) end
    queue = {}
end)

RegisterNUICallback('focus', function(d, cb)
    SetNuiFocus(d.focus == true, d.focus == true)
    if d.blur ~= blurred then
        blurred = d.blur == true
        if blurred then TriggerScreenblurFadeIn(200.0) else TriggerScreenblurFadeOut(200.0) end
    end
    if type(d.closed) == 'string' then TriggerEvent('fr_ui:closed', d.closed) end
    cb(true)
end)

-- Server callbacks requested by the page. The server validates everything; this only forwards.
RegisterNUICallback('call', function(d, cb)
    if type(d.name) ~= 'string' or not d.name:match('^[%w_:]+$') then return cb(false) end
    CreateThread(function() cb(FR.await(d.name, d.data) or false) end)
end)

RegisterNUICallback('local', function(d, cb)
    if type(d.name) ~= 'string' or not d.name:match('^[%w_:]+$') then return cb(false) end
    local done = false
    TriggerEvent('fr_ui:nui:' .. d.name, d.data or {}, function(res)
        if not done then done = true; cb(res == nil and true or res) end
    end)
    SetTimeout(5000, function() if not done then done = true; cb(false) end end)
end)

RegisterNUICallback('sound', function(d, cb)
    local s = Config.Sounds[d.s]
    if s then PlaySoundFrontend(-1, s[1], s[2], true) end
    cb(true)
end)

-- Z (hold): expanded radar and cash/bank, like GTA Online's multiplayer info key.
RegisterCommand('+fr_info', function() SetBigmapActive(true, false); send('cashShow', true) end, false)
RegisterCommand('-fr_info', function() SetBigmapActive(false, false) end, false)
RegisterKeyMapping('+fr_info', 'Show big map and money', 'keyboard', 'Z')

RegisterCommand('fr_hub', function() send('toggle', { layer = 'hub' }) end, false)
RegisterKeyMapping('fr_hub', 'Open hub menu', 'keyboard', Config.Keys.hub)

-- Player list. New command name so the new default key (not TAB) applies to players who had the old one.
RegisterCommand('+fr_playerlist', function()
    CreateThread(function() send('scoreboard', FR.await('core:scoreboard')) end)
end, false)
RegisterCommand('-fr_playerlist', function() send('scoreboard', false) end, false)
RegisterKeyMapping('+fr_playerlist', 'Show player list', 'keyboard', Config.Keys.scoreboard)

AddEventHandler('onResourceStop', function(res)
    if res ~= GetCurrentResourceName() then return end
    SetNuiFocus(false, false)
    if blurred then TriggerScreenblurFadeOut(0.0) end
end)
